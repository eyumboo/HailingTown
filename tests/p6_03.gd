extends SceneTree
## 规则自测只用内存中的 Journey，无文件存取。
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Showcase = preload("res://battle/showcase.gd")
const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
const Trainer = preload("res://battle/trainer.gd")
const Journey = preload("res://core/journey.gd")
const Forms = preload("res://core/forms.gd")

# X 专属装在第二槽，G 防御装在第四槽，A 常规攻击。
const ROUTES := {
	"ex01":"XX", "ex14":"XGX", "ex16":"XGX", "ex29":"XGX", "ex50":"GGGX",
	"ex06":"XX", "ex07":"XGX", "ex10":"XGX", "ex25":"AAAXG", "ex31":"XXGX",
	"ex11":"GGGGX", "ex18":"GX", "ex26":"XAX", "ex38":"XGGG", "ex42":"XA",
}

var checks := 0
var failures := 0


func _initialize() -> void:
	seed(60309)
	for test: Callable in [_forms, _wild, _specials, _vault, _restrictions, _switches]:
		if test.call() != true:
			failures += 1
			printerr("未执行完毕 ", test.get_method())
	print("P6_03 checks=", checks, " failures=", failures)
	quit(0 if failures == 0 else 1)


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL ", message)


func _unit(id: String, level := 5, stage := 0) -> Dictionary:
	var u := Species.make(id)
	u.level = level
	u.iv = [1, 1, 1, 1, 1, 1]
	u["trait"] = {"name":"强力"}
	u.stage = stage
	Growth.ensure(u)
	u.hp = u.max_hp
	return u


func _next(d: Duel) -> int:
	for step in 100:
		var side := d.tick()
		if side >= 0: return side
	return -1


func _forms() -> bool:
	_check(Species.WILD.size() == 120 and Species.WILD.slice(6,21) == ROUTES.keys() and Forms.IN_FIELD.slice(0,15) == ROUTES.keys(), "三地首批投放顺序")
	_check(Species.DATA.size() == 122 and "warden" not in Species.DATA and "warden" not in Growth.PROFILES, "巨龟只属于副本")
	for id in Forms.NAMES:
		_check(id in Forms.IN_FIELD and id in Species.DATA and id in Growth.PROFILES, id + " 投放范围")
	var j := Journey.new()
	j.file_path = ""
	var titles := {}
	var art := {}
	for id in Species.WILD:
		var u := Species.make(id)
		Growth.ensure(u)
		_check(u.stage == 0 and u.name == Forms.title(id, 0) and u.name == Species.DATA[id][0] and u.art == Forms.art(id, 0), id + " 初形")
		titles[u.name] = true
		art[u.art] = true
		Growth.award(u, 486)
		_check(u.level == 10 and u.stage == 0 and Growth.equip(u, 1, 8) and Growth.free_points(u)==0, id + " 升级分点但由旅行处理进化")
		u.hp = 21
		var saved := u.duplicate(true)
		var prev: Array = u.stats.duplicate()
		for stage in range(1, Forms.count_for(id)):
			u.stage = stage
			Growth.ensure(u)
			_check(u.name == Forms.title(id, stage) and u.art == Forms.art(id, stage) and u.id == id, id + " 形态映射")
			_check(not titles.has(u.name) and not art.has(u.art), id + " 进化后使用独立名称和图像编号")
			titles[u.name] = true
			art[u.art] = true
			for stat in 6: _check(u.stats[stat] > prev[stat], id + " 阶段六维提升")
			prev = u.stats.duplicate()
			for key in ["iv", "trait", "points", "moves", "xp", "level", "hp"]:
				_check(u[key] == saved[key], id + " 保留 " + key)
			var repeated := u.duplicate(true)
			Growth.ensure(u)
			_check(repeated == u, id + " 避免重复加成")
		saved.hp = 0
		j.storage = [saved]
		j.evolutions.clear()
		j.collect_evolutions()
		var fixed_form:bool=id in ["sun15","sun16","sun18","sun19"]
		var first:int=0 if fixed_form else 1
		_check(saved.stage == first and saved.hp == 0 and j.evolutions.size() == first, id + " 10 级自动进化不复活")
		for level in range(10,20): Growth.award(saved,Growth.needed(level))
		j.collect_evolutions()
		_check(saved.level == 20 and saved.stage == (0 if fixed_form else Forms.count_for(id)-1) and saved.hp == 0 and j.evolutions.size() == saved.stage, id + " 20 级终形不复活")
		j.collect_evolutions()
		_check(j.evolutions.size() == saved.stage, id + " 演出不重入")
	_check(titles.size() == 344 and art.size() == 344, "全部 120 族 344 个冒险形态")
	return true


func _wild() -> bool:
	# 本回归按最早的三个五只分组复现原捕获路径。新增分布见 p12_03。
	for i in ROUTES.size():
		var id: String = Forms.IN_FIELD[i]
		var region := floori(i / 5.0)
		var j := Journey.new()
		j.file_path = ""
		j.zone = ["meadow","shore","forest"][region]
		j.party = [_unit("spark", 8, 2)]
		var d := Duel.new()
		d.start_wild(j.party, id, region + 1)
		var before := d.snapshot()
		var rival: Dictionary = before.teams[1][0]
		_check(before.vault == "" and not before.trainer and rival.level == region + 1 and rival.stage == 0, id + " 分区初形")
		_check(rival.art == id + "_0" and rival.hp == rival.max_hp and not rival.has("motif"), id + " 野战无专属状态")
		for s in 100:
			d.rng.seed = s
			if d.rng.randi_range(1, 100) <= d.chance():
				d.rng.seed = s
				break
		_check(_next(d) == 0 and d.resolve(0, 5).caught, id + " 可捕获")
		_check(j.finish(d.snapshot()).contains("加入队伍") and j.party[1].id == id, id + " 实际入队")
		var u: Dictionary = j.party[1]
		_check(u.iv == rival.iv and u.art == rival.art and not Growth.equip(u, 1, 8), id + " 保留个体，未达等级")
		var sample := Showcase.sample(int(id.substr(2)) - 1)
		var untouched := sample.duplicate(true)
		var skill: Dictionary = Growth.skills(u)[8]
		var original: Dictionary = sample.trial_moves[3]
		_check(skill.signature and skill.level == 5 and skill.cost == 3 and skill.name == original.name and skill.power == original.power and skill.physical == original.physical, id + " 原专属")
		_check(not d.start_trainer(j.party, [sample]) and Growth.skills(sample).is_empty(), id + " 展厅样本不能入队")
		Growth.award(sample, 999)
		Growth.refund(sample)
		_check(not Growth.equip(sample, 3, 8) and sample == untouched, id + " 展厅样本排除养成")
	return true


func _specials() -> bool:
	for id in ROUTES:
		var u := _unit(id, 5, 1 if Forms.count_for(id) == 3 else 0)
		_check(Growth.equip(u, 1, 8) and Growth.equip(u, 3, 2), id + " 专属与防御换槽")
		if id in ["ex38", "ex50"]: u.hp -= 40
		var d := Duel.new()
		d.start_trainer([u], [_unit("crag", 10, 1)])
		var path := []
		var hits := []
		for key in ROUTES[id]:
			var side := _next(d)
			while side == 1:
				var old := d.snapshot()
				var expected: int = d.options(1)[0].damage
				if old.teams[1][0].has("seal"):
					_check(not d.options(1)[2].enabled and not d.options(1)[3].enabled and d.resolve(1,2).is_empty() and d.snapshot() == old, id + " 封招拒绝")
				var hit := d.resolve(1, 0)
				hits.append(hit)
				_check(hit.damage == expected and not d.snapshot().teams[1][0].has("seal"), id + " 敌方实伤与解除")
				side = _next(d)
			if side != 0: return false
			var slot: int = {"A":0,"X":1,"G":3}[key]
			var before := d.snapshot()
			var option: Dictionary = d.options(0)[slot]
			_check(option == d.options(0)[slot] and before == d.snapshot(), id + " 预览只读")
			_check(option.enabled and option.get("signature", false) == (slot == 1), id + " 实际槽位")
			if not option.enabled: return false
			var event := d.resolve(0, slot)
			var state := d.snapshot()
			var after: Dictionary = state.teams[0][0]
			_check(event.damage == option.get("damage", 0) and before.teams[1][0].hp - state.teams[1][0].hp == event.damage, id + " 实伤")
			_check(after.hp - before.teams[0][0].hp == option.heal and after.ep == before.teams[0][0].ep - option.cost, id + " 回复与消耗")
			if slot == 1:
				_check(event.signature and event.text.contains(option.cue) and option.description.contains(str(event.damage)), id + " 专属战报")
			path.append({"u":after, "f":state.teams[1][0], "m":option, "e":event})
		_check(_effect(id, path, hits), id + " 个性机制")
		_check(not u.has("motif") and u.moves == [0,8,3,2], id + " 无持久战斗状态")
		d.start_trainer(d.snapshot().teams[0], [_unit("oat")])
		var fresh: Dictionary = d.snapshot().teams[0][0]
		_check(fresh.actions == 0 and fresh.casts == 0 and not fresh.has("rock") and not fresh.has("anchor"), id + " 再战清空")
	return true


func _effect(id: String, path: Array, hits: Array) -> bool:
	var a: Dictionary = path.front()
	var z: Dictionary = path.back()
	match id:
		"ex01": return a.u.guard and z.e.heal > 0 and z.u.ward == 10
		"ex14": return a.u.trap and z.m.bonus.extra == 18 and z.u.trap
		"ex16": return a.e.hits == 1 and z.e.hits == 3 and z.e.damage == a.e.damage * 3
		"ex29": return a.u.anchor == a.u.hp and z.u.hp == a.u.hp and z.e.heal > 0
		"ex50": return path[2].u.grain == 3 and z.m.power == 47 and z.e.heal == 18 and z.u.grain == 0
		"ex06": return a.u.ward == roundi(a.e.damage / 2.0) and a.u.layers == 1 and hits[0].text.contains("护层余0")
		"ex07": return a.u.evade and hits[0].damage == 0 and z.m.power == a.m.power + 11
		"ex10": return a.u.guard and z.m.power == a.m.power * 2 and not z.e.shield
		"ex25": return path[3].m.power == 49 and z.u.rolls == 0
		"ex31": return a.u.rock == 1 and z.u.rock == 3 and hits[0].text.contains("岩层减伤")
		"ex11": return z.m.bonus.pierce and z.m.power == 39
		"ex18": return a.u.charged and not z.u.charged and z.m.power == 54
		"ex26": return a.m.bonus.half_armor and not z.m.bonus.half_armor and z.u.guard
		"ex38": return a.e.heal == 10 and path[1].e.heal == 10 and path[2].e.heal == 10 and z.e.heal == 0
		"ex42": return a.f.seal == "night" and not z.f.has("seal")
	return false


func _vault() -> bool:
	for kind in ["elite", "boss"]:
		for level in [1, 5, 8]:
			var j := Journey.new()
			j.file_path = ""
			j.zone = "vault"
			j.vault.bell_a = true
			j.vault.bell_b = true
			j.vault.elite = kind == "boss"
			j.party = [_unit("ember", 1)]
			if level > 1:
				var stage := 1 if level == 5 else 2
				j.party = [_unit("tide", level, stage), _unit("oat", level, stage), _unit("ex10", level, stage)]
				for u in j.party: Growth.equip(u, 3, 8)
			var untouched := j.party.duplicate(true)
			var r := Runner.new()
			r.start_vault(j.party, kind)
			var initial := r.snapshot()
			var lead: Dictionary = initial.teams[1][0]
			_check(initial.trainer and not initial.wild and not initial.boss and not initial.trial and initial.vault == kind, "副本标记")
			_check(initial.parts.is_empty() and not initial.has("chance") and r.options().size() == 5 and not r.select_part(1), "无捕获逃跑、无部位")
			if kind == "elite":
				_check(lead.id == "ex31" and lead.name == "织岩鲤" and lead.stage == 2 and lead.art == "ex31" and initial.teams[1].size() == 2, "守门阵容")
			else:
				_check(lead.id == "warden" and lead.name == "潮钟巨龟" and lead.element == "土" and initial.teams[1].size() == 1, "潮钟巨龟")
			var moves := []
			var warnings := 0
			for step in 400:
				if r.phase == "result": break
				var state := r.snapshot()
				if state.winner == -1: _check(not state.vault_hint.is_empty(), "持续提示战况")
				if r.phase == "choice":
					_check(not r.submit(5) and not r.submit(6), "拒绝捕获与逃离")
					var choices := r.options()
					var index := 0
					for i in 4:
						if choices[i].enabled and choices[i].get("damage", 0) > choices[index].damage: index = i
					if state.charging and level > 1:
						_check(state.vault_hint.contains("沉钟地裂") and state.vault_hint.contains("防御"), "大招前预告")
						warnings += 1
						index = 2
					if not r.submit(index): return false
					_check(r.event.damage == choices[index].get("damage", 0), "副本实伤")
				else:
					var ai := r.phase == "thinking"
					r.advance(4.0)
					if ai:
						_check(r.phase == "action", "副本 AI 可行动")
						moves.append(r.event.name)
						if r.event.name == "沉钟地裂": _check(r.before.charging and not r.snapshot().charging, "重击消耗蓄力")
			var end := r.snapshot()
			print("vault=", kind, " Lv", level, " ", end.outcome, " turns=", end.turns, " used=", end.used, " enemy=", moves)
			_check(r.phase == "result" and end.outcome == ("won" if level > 1 else "lost"), "实战结果 " + kind + str(level))
			_check(end.used.has(0) and end.vault_hint.is_empty() and not end.charging and j.party == untouched, "参战与副本隔离")
			if kind == "boss" and level > 1:
				_check(warnings >= 1 and "沉钟地裂" in moves and "回潮连撞" in moves and end.stage == 2, "完整蓄力和变招")
			if kind == "elite" and level > 1:
				_check("梭鳞石浪" in moves and "假眼垂幕" in moves, "精英专属参战")
			r.set_paused(true)
			r.start_vault(j.party, kind)
			_check(r.snapshot() == initial and not r.paused and r.event.is_empty(), "副本重试")
			_check(j.finish_trainer(end).is_empty() and j.finish_boss(end).is_empty() and j.finish(end).is_empty(), "不串入其他结算")
			_check(not j.finish_vault(end).is_empty() and j.vault[kind] == (level > 1), "副本结算")
			if level == 1: _check(j.party[0].hp == j.party[0].max_hp, "战败恢复")
	return true


func _restrictions() -> bool:
	var d := Duel.new()
	var moth := _unit("ex42", 8, 2)
	Growth.equip(moth, 1, 8)
	d.start_vault([moth], "boss")
	for step in 12:
		var side := _next(d)
		if side == 1:
			d.resolve(1, d.choose_ai())
		elif d.snapshot().charging:
			break
		else:
			d.resolve(0, 2)
	_check(d.snapshot().charging and d.snapshot().ready == 0 and d.resolve(0, 1).signature, "蓄力时垂幕")
	_check(not d.snapshot().charging and d.snapshot().vault_hint.contains("打断"), "封住地裂")
	for step in 3:
		if _next(d) != 0: break
		d.resolve(0, 2)
	_check(d.choose_ai() == 0 and not d.resolve(1, d.choose_ai()).is_empty(), "封招后改用普通攻击")
	var fast := _unit("spark", 8)
	fast.moves.assign([2,3,7,0])
	Growth.spend(moth, 5)
	Growth.spend(moth, 5)
	d.start_trainer([moth], [fast])
	_check(_next(d) == 0 and d.resolve(0, 1).signature and _next(d) == 1, "抢先封招")
	_check(d.choose_ai() == 3 and d.resolve(1, 3).name == "撞击", "仅第四槽能动时不堵死行动")
	var party := [_unit("tide"), _unit("oat"), _unit("ex31")]
	d.start_vault(party, "elite")
	_check(_next(d) == 0 and d.resolve(0, 4, 2).kind == "switch" and d.snapshot().used == [0, 2], "副本指定换人")
	d.start_trainer(party, Trainer.team())
	_check(d.snapshot().vault.is_empty() and d.snapshot().vault_hint.is_empty() and d.snapshot().trainer, "普通训练师隔离")
	d.start_boss([moth])
	_check(d.snapshot().boss and d.snapshot().vault == "" and d.select_part(2) and _next(d) == 0 and d.options(0)[1].description.contains("灯塔"), "灯塔部位与专属预告")
	d.start_trial(Showcase.sample(30))
	_check(d.snapshot().trial and d.snapshot().vault == "" and d.options(0)[3].name == "梭鳞石浪", "原展厅独立")
	d.reset()
	_check(d.snapshot().vault == "" and not d.snapshot().trainer and not d.snapshot().trial, "回到练习赛")
	return true


func _switches() -> bool:
	var d := Duel.new()
	var fish := _unit("ex31", 8, 2)
	Growth.equip(fish, 3, 8)
	var team := [fish, fish.duplicate(true)]
	d.start_trainer(team, [_unit("crag", 10)])
	for step in 3:
		for turn in 4:
			if _next(d) == 0: break
			d.resolve(1, 0)
		match step:
			0: _check(d.resolve(0, 3).signature, "首发叠甲")
			1: _check(d.resolve(0, 4, 1).kind == "switch", "换上同种伙伴")
			2: _check(d.resolve(0, 4, 0).kind == "switch", "原首发复上")
		var state := d.snapshot()
		_check(state.teams[0][0].rock == 1 and state.teams[0][0].actions == 1, "换人不重复触发专属")
		_check(not state.teams[0][1].has("rock") and state.teams[0][1].actions == 0, "同族独立计数")
	var restored: Array = d.snapshot().teams[0]
	Growth.equip(restored[0], 3, 3)
	d.start_vault(restored, "boss")
	var first: Dictionary = d.snapshot().teams[0][0]
	_check(not first.has("rock") and not first.has("motif") and not d.options(0)[3].get("signature", false), "卸下专属无残留")
	var boss: Dictionary = d.snapshot().teams[1][0]
	_check(not Growth.supports(boss) and not d.start_trainer(team, [boss]), "不可将巨龟存为队员")
	d.start_wild(team, "warden")
	_check(d.snapshot().vault == "boss" and not d.snapshot().wild, "巨龟不能转入捕获模式")
	d.start_vault(team, "elite")
	_check(d.snapshot().vault == "elite" and not d.snapshot().charging and d.snapshot().turns == 0, "连续挑战状态独立")
	return true
