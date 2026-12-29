extends SceneTree
## 只用战斗副本，测试属性、专属配招、训练师轮换与分区等级。
const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
const Growth = preload("res://battle/growth.gd")
const Species = preload("res://battle/species.gd")
const Trainer = preload("res://battle/trainer.gd")
const Showcase = preload("res://battle/showcase.gd")

const ELEMENTS := "火水木雷冰风土光暗无"
# 独立按方案抄表，列序同上，+ 为克制，- 为抵抗。
const CHART := [
	".-+.+.-...", "+.--..+...", "-+...-+...", ".+...+-...", "-....+....",
	"..+--.....", "+--+......", "........+.", ".......+..", "..........",
]
var checks := 0
var failures := 0


func _initialize() -> void:
	seed(50308)
	for test: Callable in [_chart, _skills, _signature, _switches, _ai, _matches, _modes]:
		if test.call() != true:
			failures += 1
			printerr("未执行完毕 ", test.get_method())
	print("P5_03 checks=", checks, " failures=", failures)
	quit(0 if failures == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _unit(id: String, level := 5, special := false) -> Dictionary:
	var u := Species.make(id)
	u.iv = [0, 0, 0, 0, 0, 0]
	u["trait"] = {"name":"强力"}
	u.level = level
	Growth.ensure(u)
	u.hp = u.max_hp
	if special: Growth.equip(u, 3, 8)
	return u


func _next(d: Duel) -> int:
	for step in 100:
		var side := d.tick()
		if side >= 0: return side
	return -1


func _chart() -> bool:
	var counts := {1.5:0, 0.75:0, 1.0:0}
	for row in 10:
		for col in 10:
			var m := Duel.multiplier(ELEMENTS[row], ELEMENTS[col])
			var code: String = CHART[row][col]
			_check(m == {"+":1.5, "-":0.75, ".":1.0}[code], ELEMENTS[row] + "→" + ELEMENTS[col])
			counts[m] += 1
	_check(counts == {1.5:14, 0.75:12, 1.0:74}, "完整 100 组")
	# 副属性招式对变更后的当前属性，不能取双方种族表默认值。
	var d := Duel.new()
	var u := _unit("ember")
	Growth.equip(u, 1, 5)
	for i in 10:
		var rival := _unit("crag")
		rival.element = ELEMENTS[i]
		d.start_trainer([u], [rival])
		_check(_next(d) == 0, "副属性先手")
		var option: Dictionary = d.options(0)[1]
		var event := d.resolve(0, 1)
		_check(option.element == "土" and option.multiplier == Duel.multiplier("土", rival.element), "按招式属性")
		_check(event.multiplier == option.multiplier and event.damage == option.damage, "倍率与伤害一致")
	return true


func _skills() -> bool:
	var names := {}
	for id in Species.DATA:
		var u := _unit(id, 4)
		u.moves.assign([4, 5, 1, 3])
		var old: Array = u.moves.duplicate()
		var skills := Growth.skills(u)
		var species: Array = Species.DATA[id]
		var known := ["撞击", species[4], "防御", species[5], "气浪", Growth.PROFILES[id][6], "凝能波", "破阵冲"]
		_check(skills.size() == 10 and skills.slice(0, 8).map(func(m):return m.name) == known, id + " 原索引")
		_check(skills.map(func(m):return m.level) == [1,1,1,1,2,3,5,8,5,25], id + " 等级")
		var s: Dictionary = skills[8]
		_check(s.signature and s.name.length() <= 5 and not s.info.is_empty() and not names.has(s.name), id + " 独有招式")
		names[s.name] = true
		_check(not Growth.equip(u, 2, 8) and u.moves == old, id + " 4级未解锁")
		Growth.award(u, Growth.needed(4))
		_check(u.level == 5 and u.moves == old and Growth.equip(u, 2, 8) and u.moves == [4,5,8,3], id + " 自动解锁不覆盖")
		var d := Duel.new()
		d.start_trainer([u], [_unit("crag")])
		_check(d.options(0)[2].get("signature", false) and d.options(0)[2].name == s.name, id + " 专属可换槽")
		u.level = 4
		d.start_trainer([u], [_unit("crag")])
		_check(not d.options(0).any(func(m):return m.get("signature", false)) and u.moves[2] == 8, id + " 拒绝越级配置且不回写")
	_check(names.size() == Species.DATA.size() and Growth.skills(Showcase.sample(0)).is_empty(), "所有冒险物种独立于展厅样本")
	return true


func _signature() -> bool:
	for id in Species.DATA:
		var d := Duel.new()
		var hero := _unit(id, 5, true)
		if id == "ember": hero.hp = hero.max_hp >> 1
		if id == "tide": hero.hp -= 40
		var rival := _unit("reed" if id == "kiln" else "crag")
		d.start_trainer([hero], [rival])
		var idle: Dictionary = d.options(0)[3]
		if id == "kiln":
			_check(_next(d) == 1 and d.resolve(1, 2).kind == "guard", "先让对手防御")
		if id == "lamp":
			_check(_next(d) == 0 and d.resolve(0, 2).kind == "guard", "蓄满能量")
			_check(_next(d) == 1 and d.resolve(1, 0).kind == "attack", "承受攻击")
		_check(_next(d) == 0, id + " 轮到我方")
		var before := d.snapshot()
		var move: Dictionary = d.options(0)[3]
		_check(move.enabled and move.signature and move.info == Growth.skills(hero)[8].info, id + " 配招与预览")
		var ending := "%d" % move.damage
		var effects := {"bud05":"震退 · 敌方行动条退25%","bud09":"追风 · 自身行动条+12%","bud11":"震退 · 敌方行动条退30%",
			"sun02":"获得10点护盾，不叠加","sun03":"震退 · 敌方行动条退28%","sun05":"震退 · 敌方行动条退18%",
			"sun11":"灼伤 · 敌方后2次攻击−15%","sun14":"震退 · 敌方行动条退25%","sun15":"震退 · 敌方行动条退20%",
			"sun19":"追风 · 自身行动条+12%","sun20":"破绽 · 敌方后2次受击+15%"}
		if id in effects:
			_check(move.get("tactic_text","") == effects[id], id + " 预览附加效果")
			ending += " · " + effects[id]
		_check(move == d.options(0)[3] and before == d.snapshot() and move.description.ends_with(ending), id + " 重复预览")
		var event := d.resolve(0, 3)
		var after := d.snapshot()
		var user: Dictionary = after.teams[0][0]
		_check(event.signature and event.text.contains(move.cue) and event.multiplier == move.multiplier, id + " 专属战报")
		_check(event.damage == move.damage and event.damage == rival.hp - after.teams[1][0].hp, id + " 实际扣血")
		_check(event.heal == user.hp - before.teams[0][0].hp and event.shield == user.guard and user.ep == before.teams[0][0].ep - move.cost, id + " 生命与EP")
		var power: int = move.power
		match id:
			"ember":
				_check(power == 49, "半血炭鳞")
				d.start_trainer([_unit(id, 5, true)], [rival])
				_check(d.options(0)[3].power == 31, "满血炭鳞")
			"tide":
				_check(event.heal == roundi(event.damage / 2.0) and event.heal > 0, "贝心实伤恢复")
			"bud":
				_check(event.damage == roundi(32 * 1.5 * (20 + hero.stats[3]) / (20 + rival.stats[4] * 0.5)), "满血忽略半特防")
				hero.hp -= 1
				d.start_trainer([hero], [rival])
				_check(d.options(0)[3].damage < event.damage, "受伤后不再穿透")
			"kiln":
				_check(idle.power == 32 and power == 42 and event.damage > idle.damage and not after.teams[1][0].guard, "陶角破盾")
			"reed":
				_check(event.hits == 3 and event.damage == 3 * roundi(12.0 * (20 + hero.stats[3]) / (20 + rival.stats[4])), "苇哨分段取整")
			"crag":
				_check(event.damage == 34 and hero.stats[2] != hero.stats[1], "物防对物防")
			"lamp":
				_check(idle.power == 28 and before.teams[0][0].ep == 5 and power == 48, "按扣费前EP聚焰")
			"oat":
				var hit := _next(d)
				var amount: int = d.options(1)[0].damage
				_check(hit == 1 and user.guard and d.resolve(1,0).damage == amount and not d.snapshot().teams[0][0].guard, "防御仅生效一次")
				_check(d.options(1)[0].damage > amount, "防御实减伤")
			"ray":
				_check(idle.cost == 3 and before.bars[1] > 50 and move.cost == 1, "掠影按对方进度减费")
			"spark":
				_check(power == 44, "速度差加成")
				d.start_trainer([hero], [_unit("spark")])
				_check(d.options(0)[3].power == 26, "同速无加成")
	return true


func _switches() -> bool:
	var r := Runner.new()
	var party := [_unit("ember"), _unit("spark"), _unit("bud"), _unit("lamp"), _unit("crag"), _unit("tide")]
	party[3].hp = 0
	var rivals := Trainer.team()
	var untouched := [party, rivals].duplicate(true)
	_check(r.start_trainer(party, rivals), "训练师入口")
	var first := r.snapshot()
	_check(first.trainer and not first.wild and not first.trial and not first.boss and first.used == [0], "训练师标记")
	_check(not r.start_trainer([], rivals) and not r.start_trainer(party, []) and not r.start_trainer(party, party + rivals), "人数边界")
	_check(not r.start_trainer(party, [Showcase.sample(0)]) and r.snapshot() == first, "拒绝展厅队员，不重置现有对战")
	r.advance(3.0)
	var before := r.snapshot()
	_check(r.phase == "choice" and r.options().size() == 5 and not before.has("chance"), "无捕获逃跑")
	_check(not r.submit(5) and not r.submit(6) and not r.select_part(1), "拒绝非训练师指令")
	for bad in [0, 3, 6, -2]:
		_check(not r.submit(4, bad) and r.snapshot() == before, "拒绝无效替补")
	_check(r.submit(4, 5) and r.event.kind == "switch" and r.snapshot().active[0] == 5 and r.snapshot().used == [0, 5], "切换到第六只")
	for step in 40:
		if r.phase == "choice": break
		r.advance(4.0)
	_check(r.submit(4, 0) and r.snapshot().used == [0, 5], "参战去重")
	_check([party, rivals] == untouched, "对战副本隔离")
	r.set_paused(true)
	r.start_trainer(party, rivals)
	_check(not r.paused and r.snapshot() == first and r.event.is_empty() and r.before.is_empty(), "再战清空")
	party[0].hp = 0
	rivals[0].hp = 0
	r.start_trainer(party, rivals)
	_check(r.snapshot().active == [1, 1] and r.snapshot().used == [1], "双方跳过倒下的首发")
	for rival in rivals: rival.hp = 0
	r.start_trainer(party, rivals)
	_check(r.phase == "result" and r.snapshot().outcome == "won", "对手全倒")
	for u in party: u.hp = 0
	r.start_trainer(party, Trainer.team())
	_check(r.phase == "result" and r.snapshot().outcome == "lost" and r.snapshot().used.is_empty(), "我方全倒")
	return true


func _ai() -> bool:
	var rivals := Trainer.team()
	_check(rivals.map(func(u):return u.level) == [4, 4, 5] and rivals[0].element == "木" and rivals[2].moves[3] == 8, "青岚阵容")
	for u in rivals:
		_check(u.id in Species.WILD and u.hp == u.max_hp and Growth.valid_moves(u, u.moves), "可捕获物种与有效配招")
	var d := Duel.new()
	var team := [rivals[0], rivals[2], rivals[1]]
	d.start_trainer([_unit("ember"), _unit("spark")], team)
	_check(_next(d) == 0 and d.resolve(0, 2).kind == "guard" and _next(d) == 1, "引导主动换人")
	var before := d.snapshot()
	_check(d.choose_ai() == 4 and d.choose_ai() == 4 and d.snapshot() == before, "受克主动换人，重复决策不耗状态")
	_check(d.resolve(1, 4).kind == "switch" and d.snapshot().active[1] == 2, "优先派水反制火，跳过雷")
	_check(_next(d) == 0 and d.resolve(0, 4, 1).kind == "switch", "玩家反制")
	_check(_next(d) == 1 and d.choose_ai() != 4, "不能连续换人")
	team[0].hp = 1
	d.start_trainer([_unit("ember")], team)
	_check(_next(d) == 0 and d.resolve(0, 0).replaced and d.snapshot().active[1] == 2, "倒下后派出克制替补")
	_check(d.snapshot().used == [0], "敌换人不影响我方经验")
	var weak := _unit("ember")
	weak.hp = 1
	d.start_trainer([weak], Trainer.team())
	_check(_next(d) == 0 and d.resolve(0, 2).kind == "guard" and _next(d) == 1 and d.choose_ai() == 0, "可击倒时优先免费攻击")
	var ace: Dictionary = Trainer.team()[2]
	Growth.equip(ace, 2, 8)
	d.start_trainer([_unit("ray")], [ace])
	_check(_next(d) == 1 and d.choose_ai() == 2, "AI 能读第三槽专属")
	var move: Dictionary = d.options(1)[2]
	var event := d.resolve(1, d.choose_ai())
	_check(event.signature and event.name == "磁砂蹬射" and event.multiplier == 1.5 and event.damage == move.damage, "敌方使用专属且倍率相符")
	return true


func _matches() -> bool:
	var strong := []
	var weak := []
	for i in 6:
		strong.append(_unit("crag", 8, true))
		weak.append(_unit("spark", 1))
	var field := [_unit("ember", 5, true), _unit("spark", 5, true), _unit("crag", 5, true)]
	for matchup in [[strong, weak, 0], [weak, strong, 1], [[_unit("ember", 1)], Trainer.team(), 1],
			[strong, Trainer.team(), 0], [field, Trainer.team(), 0]]:
		var r := Runner.new()
		r.start_trainer(matchup[0], matchup[1])
		var switches := 0
		var last_turn := -1
		for step in 900:
			if r.phase == "result": break
			if r.phase == "choice":
				var menu := r.options()
				var pick := 0
				for i in 4:
					if menu[i].enabled and menu[i].get("damage", 0) > menu[pick].get("damage", 0): pick = i
				if not r.submit(pick): return false
			else:
				r.advance(4.0)
			if r.phase == "action" and last_turn != r.before.turns:
				last_turn = r.before.turns
				if r.event.kind == "switch" and r.event.side == 1: switches += 1
				if r.event.kind == "attack":
					var side: int = 1 - r.event.side
					var slot: int = r.before.active[side]
					_check(r.before.teams[side][slot].hp - r.snapshot().teams[side][slot].hp == r.event.damage, "逐击结算")
		var end := r.snapshot()
		print("trainer ", matchup[0].size(), "v", matchup[1].size(), " ", end.outcome, " turns=", end.turns, " switches=", switches, " used=", end.used)
		_check(r.phase == "result" and end.winner == matchup[2] and end.outcome == ("won" if end.winner == 0 else "lost"), "全场胜负")
		_check(end.teams[1 - matchup[2]].all(func(u):return u.hp == 0), "全队倒下才结束")
		_check(switches < matchup[1].size() and end.turns < 160, "主动轮换次数有上限")
		if end.winner == 1: _check(end.used == range(matchup[0].size()), "我方被动替补全部计入参战")
	return true


func _modes() -> bool:
	var r := Runner.new()
	var party := [_unit("tide", 5, true)]
	r.start_trainer(party, Trainer.team())
	for level in [1, 2, 3]:
		if level == 1: r.start_wild(party, "crag")
		else: r.start_wild(party, "crag", level)
		var state := r.snapshot()
		var enemy: Dictionary = state.teams[1][0]
		_check(state.wild and not state.trainer and enemy.level == level and enemy.hp == enemy.max_hp, "分区等级与满血")
		_check(enemy.max_hp == 121 + (level - 1) * 6 + (enemy.iv[0] if level > 1 else 0), "按成长计算")
		r.advance(4.0)
		_check(r.options().size() == 7 and r.submit(3) and r.event.signature and r.event.multiplier == 1.5, "野战保留专属和捕获逃跑")
	r.start_boss(party)
	_check(r.snapshot().boss and not r.snapshot().trainer and r.select_part(2), "切换首领")
	r.advance(4.0)
	_check(r.options()[3].description.contains("灯塔") and r.submit(3) and r.event.part == 2 and r.event.heal == 0, "专属目标与回复上限")
	r.start_trial(Showcase.sample(0))
	_check(r.snapshot().trial and not r.snapshot().trainer and not r.options()[3].get("signature", false), "展厅独立")
	r.reset()
	_check(not r.snapshot().trainer and not r.snapshot().trial and r.snapshot().turns == 0, "回到练习赛")
	return true
