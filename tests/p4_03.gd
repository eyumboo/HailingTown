extends SceneTree
## 只运行规则与流程，无场景、存档或贴图依赖。

const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Boss = preload("res://battle/boss.gd")
const Journey = preload("res://core/journey.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	for test: Callable in [_wild, _parts, _runner, _trial, _balance]:
		if test.call() != true:
			failures += 1
			printerr("测试未完成 ", test.get_method())
	print("P4_03 checks=", checks, " failures=", failures)
	quit(0 if failures == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _unit(id: String, level := 5) -> Dictionary:
	var unit := Species.make(id)
	unit.level = level
	unit.iv = [1, 1, 1, 1, 1, 2]
	unit["trait"] = {"name": "强力"}
	Growth.ensure(unit)
	unit.hp = unit.max_hp
	return unit


func _next(d: Duel) -> int:
	for step in 100:
		var side := d.tick()
		if side >= 0 or d.snapshot().winner != -1:
			return side
	return -1


func _wild() -> bool:
	var d := Duel.new()
	var initial := d.snapshot()
	_check(initial.used == [0] and initial.parts.is_empty() and not initial.boss and not initial.trial, "练习默认值")
	var lead := _unit("spark")
	lead["trait"] = {"name": "省力"}
	Growth.ensure(lead)
	_check(Growth.equip(lead, 0, 4) and Growth.equip(lead, 1, 6), "新招配置")
	lead.hp = 1
	var party := [lead, _unit("ember"), _unit("tide"), _unit("reed"), _unit("lamp"), _unit("oat")]
	var untouched := party.duplicate(true)
	d.start_wild(party, "crag")
	_check(_next(d) == 0 and d.snapshot().wild and d.options(0).size() == 7, "野战开局")
	var moves := d.options(0)
	var skills := Growth.skills(lead)
	_check(moves[0].name == skills[4].name and moves[1].name == skills[6].name, "读取已配置招式")
	_check(moves[3].cost == skills[3].cost and moves[3].cost == 3, "读取省力消耗")
	var enemy: Dictionary = d.snapshot().teams[1][0]
	_check(enemy.has_all(["iv", "stats", "talent", "trait", "moves"]), "野生精灵成长字段")
	_check(d.resolve(0, 0).damage == moves[0].damage, "特攻伤害预览")
	# 砾堡蟹速度 8 时与磁砂蚤第二次满条同一步，玩家先选。
	if _next(d) == 0:
		d.resolve(0, 2)
	_check(_next(d) == 1 and d.resolve(1, d.choose_ai()).replaced, "自动替补")
	_check(d.snapshot().used == [0, 1] and _next(d) == 0, "首发与替补均计参战")
	_check(d.resolve(0, 4, 0).is_empty() and d.snapshot().used == [0, 1], "拒绝换入倒下者")
	_check(d.resolve(0, 4, 5).kind == "switch" and d.snapshot().used == [0, 1, 5], "指定第六位入场")
	for i in 3:
		if _next(d) != 1: break
		d.resolve(1, d.choose_ai())
	_check(d.resolve(0, 6).kind == "escape" and d.snapshot().outcome == "escaped", "野战逃离")
	_check(party == untouched, "不回写传入队伍")
	d.start_wild([_unit("spark")], "crag")
	_next(d)
	var before: Dictionary = d.snapshot().teams[1][0]
	for seed_value in 1000:
		d.rng.seed = seed_value
		if d.rng.randi_range(1, 100) <= d.chance():
			d.rng.seed = seed_value
			break
	_check(d.resolve(0, 5).caught and d.snapshot().outcome == "caught", "野战可捕获")
	_check(d.snapshot().teams[1][0] == before, "捕获结算保留成长个体")
	var trip := Journey.new()
	trip.file_path = ""
	trip.party = [_unit("spark"), _unit("oat")]
	d.start_wild(trip.party, "ray")
	for i in 16:
		var side := _next(d)
		if side == -1: break
		d.resolve(side, 1 if side == 0 else d.choose_ai())
	_check(d.snapshot().outcome == "won" and not trip.finish(d.snapshot()).is_empty(), "野战胜利结算")
	_check(trip.party[0].xp > 0 and trip.party[0].xp == 2 * trip.party[1].xp, "参战经验与队内经验比例")
	d.reset()
	_check(d.snapshot() == initial, "野战后练习重置")
	return true


func _parts() -> bool:
	var b := Boss.new()
	var first := b.move()
	_check(first.name == "巨钳横扫" and first.physical, "普通物理攻击")
	b.take_hit(Boss.MAX_HP >> 1)
	_check(b.stage == 1 and b.body.hp * 2 == Boss.MAX_HP, "恰好半血不变招")
	b.take_hit(1)
	var second := b.move()
	_check(b.stage == 2 and second.name == "裂礁连钳" and second.power > first.power, "低于半血变招")
	b.select_part(1)
	b.take_hit(b.parts[1].hp)
	_check(b.part == 0 and not b.select_part(1) and 2 * b.move().power == second.power, "破钳物理减半")
	b.finish_action()
	_check(b.move().name == "引潮微光" and not b.charging, "预告弱攻击")
	b.finish_action()
	_check(b.charging and b.move().name == "灯塔怒潮", "下一次为重招")
	b.select_part(2)
	b.take_hit(b.parts[2].hp)
	_check(not b.charging and b.move().name != "灯塔怒潮", "即时打断")
	for i in 6:
		b.finish_action()
		_check(not b.charging and b.move().name.length() <= 5, "破塔后不再蓄力")
	return true


func _runner() -> bool:
	var r := Runner.new()
	var party := [_unit("oat"), _unit("spark"), _unit("tide")]
	var untouched := party.duplicate(true)
	r.start_boss(party)
	var initial := r.snapshot()
	_check(initial.boss and not initial.wild and not initial.trial and initial.teams[1][0].id == "beacon", "首领模式")
	_check(initial.parts.map(func(p): return p.name) == ["本体", "巨钳", "灯塔"], "目标顺序")
	var copy := r.snapshot()
	copy.parts[1].hp = 0
	copy.used.append(5)
	_check(r.snapshot() == initial, "部位与参战名单隔离")
	r.advance(5.0)
	var pending := r.snapshot()
	_check(r.phase == "choice" and r.options().size() == 5 and not r.submit(5) and not r.submit(6), "禁止捕获和逃跑")
	r.set_paused(true)
	_check(not r.select_part(1) and r.snapshot() == pending, "暂停冻结选部位")
	r.set_paused(false)
	_check(not r.select_part(-1) and not r.select_part(3) and r.select_part(2), "选择灯塔")
	pending.part = 2
	_check(r.snapshot() == pending, "选部位不消耗行动")
	var preview: int = r.options()[1].damage
	_check(r.options()[1].description.contains("灯塔"), "招式说明包含当前目标")
	_check(r.submit(1) and r.event.part == 2 and r.event.damage == preview, "打击部位与预览相同")
	_check(r.snapshot().parts[2].hp == initial.parts[2].hp - preview and r.snapshot().parts[0] == initial.parts[0], "部位耐久独立")
	for i in 16:
		if r.phase == "choice":
			if r.snapshot().charging:
				break
			r.submit(2)
		r.advance(5.0)
	_check(r.phase == "choice" and r.snapshot().charging and r.event.name == "引潮微光", "预警后留出玩家行动")
	var tower: int = r.options()[1].damage
	r.select_part(0)
	_check(r.options()[1].damage > tower and r.select_part(2), "选择目标后伤害即时更新")
	_check(r.submit(1) and r.event.damage == tower and r.event.part == 2 and not r.event.ko, "破塔不等同击倒")
	_check(not r.snapshot().charging and r.snapshot().part == 0 and r.snapshot().winner == -1, "破塔后自动回本体")
	r.advance(5.0)
	_check(not r.select_part(2), "已毁目标不可再选")
	r.advance(5.0)
	r.advance(5.0)
	_check(r.event.side == 1 and r.event.name != "灯塔怒潮", "重招已取消")
	r.start_boss(party)
	_check(initial == r.snapshot() and r.event.is_empty() and party == untouched, "重挑战复位")
	return true


func _trial() -> bool:
	var r := Runner.new()
	var player := {
		"id": "ex50", "name": "试战单位", "element": "火", "guard": false,
		"hp": 108, "max_hp": 108, "level": 5, "speed": 15, "stats": [108, 68, 30, 24, 35, 15],
		"trial_moves": [
			{"kind":"attack", "name":"试击", "power":20, "cost":0, "physical":true, "element":"无"},
			{"kind":"attack", "name":"试波", "power":20, "cost":1, "physical":false, "element":"无"},
			{"kind":"guard", "name":"守势", "power":0, "cost":0, "physical":false, "element":"无"},
			{"kind":"attack", "name":"试焰", "power":45, "cost":3, "physical":false, "element":"火"},
		],
	}
	var untouched := player.duplicate(true)
	for winner in [0, 1, 0]:
		r.start_trial(player)
		var view := r.snapshot()
		_check(view.trial and not view.wild and not view.boss and view.parts.is_empty() and not r.select_part(1), "试战模式")
		r.advance(5.0)
		var moves := r.options()
		_check(moves.size() == 5 and not moves[4].enabled and not r.submit(5) and not r.submit(6), "试战无替补、捕获或逃跑")
		_check(moves[0].damage == 40 and moves[1].damage == 20 and moves[3].name == "试焰", "试战使用物攻与特攻")
		for step in 100:
			if r.phase == "result": break
			if r.phase == "choice":
				var index := 2 if winner == 1 else (3 if r.options()[3].enabled else 0)
				_check(r.submit(index), "试战提交")
			r.advance(5.0)
		_check(r.phase == "result" and r.snapshot().winner == winner and player == untouched, "试战胜负与再战隔离")
	r.reset()
	_check(not r.snapshot().trial and r.snapshot().teams[0][0].id == "ember", "退回原练习赛")
	return true


func _fight(party: Array, order: Array) -> Dictionary:
	var d := Duel.new()
	d.start_boss(party)
	var heavy := 0
	for turn in 120:
		var side := _next(d)
		if side < 0: break
		var state := d.snapshot()
		var index := d.choose_ai()
		if side == 0:
			for part in order:
				if state.parts[part].hp > 0:
					d.select_part(part)
					break
			var moves := d.options(0)
			index = 3 if moves[3].enabled else (1 if moves[1].enabled else 0)
		var move: Dictionary = d.options(side)[index]
		var event := d.resolve(side, index)
		_check(event.kind == "attack" and move.enabled and event.damage == move.damage, "无非法行动，伤害符合预览")
		if event.name == "灯塔怒潮": heavy += 1
		var after := d.snapshot()
		_check(after.parts[0].hp == after.teams[1][0].hp, "本体与首领血条同步")
		if after.winner != -1:
			_check(d.tick() == -1 and not d.select_part(0) and d.snapshot() == after, "终局冻结")
			print("Lv", party[0].level, " ", party[0].name, " targets=", order, " ", after.outcome,
				" turns=", after.turns, " heavy=", heavy, " hp=", after.teams[0].map(func(u): return u.hp))
			return after
	return {}


func _balance() -> bool:
	var trip := Journey.new()
	trip.file_path = ""
	trip.party = [_unit("ember", 1), _unit("tide", 1)]
	var lost := _fight(trip.party, [0])
	_check(lost.outcome == "lost" and lost.used == [0, 1], "未培养队伍可败退")
	trip.finish_boss(lost)
	_check(not trip.boss_won and trip.party.all(func(u): return u.hp == u.max_hp), "失败恢复")
	for level in [5, 8]:
		var party := [_unit("oat", level), _unit("spark", level), _unit("tide", level)]
		var won := _fight(party, [2, 1, 0])
		_check(won.outcome == "won" and won.stage == 2 and won.parts.all(func(p):return p.hp == 0), "养成队破塔、破钳后取胜")
		var direct := _fight(party, [0])
		var hp := func(team): return team.reduce(func(n,u): return n+u.hp,0)
		_check(won.used.size()<=direct.used.size() and hp.call(won.teams[0])>hp.call(direct.teams[0]), "破坏部位后出战人数不增加、全队剩余生命更多")
		trip.party = party.duplicate(true)
		var message := trip.finish_boss(won)
		_check(trip.boss_won and message.contains("引潮灯芯") == (level == 5), "仅首胜发纪念品")
	var neutral := _fight([_unit("ember", 8), _unit("tide", 8), _unit("reed", 8)], [2, 1, 0])
	_check(neutral.outcome == "won", "不依赖木雷队员也可击败首领")
	return true
