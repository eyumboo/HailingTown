extends SceneTree
## 仅对本次生成的测试文件读写。由项目根目录运行，APPDATA 指向 .tools/runtime。
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Journey = preload("res://core/journey.gd")
const Duel = preload("res://battle/duel.gd")

var checks := 0
var failures := 0
var path := "user://p4-04-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	seed(420041)
	for test: Callable in [_species, _growth, _field, _roster, _boss, _migration, _invalid]:
		if test.call() != true:
			failures += 1
			printerr("未执行完毕 ", test.get_method())
		for suffix in ["", ".bak", ".tmp", ".p3.bak"]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(path + suffix)
	print("P4_04 checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _unit(id: String) -> Dictionary:
	var u := Species.make(id)
	Growth.ensure(u)
	return u


func _species() -> bool:
	for id in Species.DATA:
		var u := _unit(id)
		var original := u.duplicate(true)
		Growth.ensure(u)
		_check(u == original and u.hp == Species.DATA[id][2] and u.max_hp == u.hp, id + " Lv1 HP 与重复初始化")
		_check(u.stats.size() == 6 and u.iv.size() == 6 and u.speed == u.stats[5], id + " 六维")
		_check(u.talent == _unit(id).talent and u["trait"].size() == 2, id + " 固定天赋与单词条")
		var all := Growth.skills(u)
		_check(all[1].name == Species.DATA[id][4] and all[3].name == Species.DATA[id][5], id + " 原技能")
		_check(all.all(func(m): return m.name.length() <= 5 and m.kind in ["attack", "guard"]), id + " 技能格式")
		_check(Growth.valid_moves(u, u.moves) and u.moves.get_typed_builtin() == TYPE_INT, id + " 初始技能槽")
	var ember := Species.make("ember")
	ember.iv = [0, 0, 0, 0, 0, 0]
	ember["trait"] = {"name": "省力"}
	Growth.ensure(ember)
	var base: Array = ember.stats.duplicate()
	_check(ember.stats[1] == 29 and Growth.skills(ember)[3].cost == 3, "炭火实际加物攻，省力降低招式费用")
	for key in Growth.TRAITS:
		if key == "省力": continue
		ember["trait"] = {"name": key}
		Growth.ensure(ember)
		var effect: Array = Growth.TRAITS[key]
		_check(ember.stats[effect[0]] == base[effect[0]] + effect[1] and Growth.skills(ember)[3].cost == 4, key)
	ember.iv.fill(3)
	Growth.ensure(ember)
	_check(ember.stats[1] == 32 and ember.max_hp == 100, "个体值参与六维，初始生命兼容")
	var special := {"id": "beacon"}
	Growth.ensure(special)
	_check(special.size() == 1 and Growth.skills(special).is_empty(), "不生成首领养成信息")
	return true


func _growth() -> bool:
	var u := _unit("reed")
	Growth.award(u, -5)
	Growth.award(u, Growth.needed(1) - 1)
	_check(u.level == 1 and Growth.free_points(u) == 0 and not Growth.spend(u, 0), "经验未满不升级")
	_check(not Growth.equip(u, 1, 4) and not Growth.equip(u, -1, 0), "锁定技能与无效槽位")
	Growth.award(u, Growth.needed(2) + 4)
	_check(u.level == 3 and u.xp == 3 and Growth.free_points(u) == 0, "连续升级余量与每级三点自动分配")
	Growth.refund(u)
	var base: Array = u.stats.duplicate()
	for i in 6:
		_check(Growth.spend(u, i) and u.stats[i] > base[i], "六维加点 %d" % i)
	_check(not Growth.spend(u, 2) and not Growth.spend(u, 6), "点数不可超支")
	Growth.refund(u)
	Growth.refund(u)
	_check(u.stats == base and Growth.free_points(u) == 6, "重复洗点不叠加")
	_check(Growth.equip(u, 0, 5) and u.moves == [5, 1, 2, 3], "防御可作为唯一零耗技能")
	_check(Growth.equip(u, 0, 4) and Growth.equip(u, 2, 4) and u.moves == [2, 1, 4, 3], "免费攻击替换及换位")
	_check(not Growth.equip(u, 1, 1000) and not Growth.equip(u, 1, -1), "不存在的技能")
	u.hp = 0
	Growth.award(u, 999999)
	Growth.award(u, 10)
	_check(u.level == 40 and u.xp == 0 and u.hp == 0 and Growth.free_points(u) == 6, "满级封顶，保留洗点所得且不复活")
	_check(Growth.equip(u, 1, 7), "高级技能可用")
	return true


func _xp(u: Dictionary) -> int:
	var total: int = u.xp
	for level in range(1, u.level): total += Growth.needed(level)
	return total


func _field() -> bool:
	var j := Journey.new()
	var duel := Duel.new()
	duel.start_wild(j.party, "crag")
	var probe := RandomNumberGenerator.new()
	for n in 1000:
		probe.seed = n
		if probe.randi_range(1, 100) <= 25:
			duel.rng.seed = n
			break
	for i in 20:
		if duel.tick() == 0: break
	_check(duel.resolve(0, 5).get("caught", false), "通过正式规则捕获")
	var state := duel.snapshot()
	var rival: Dictionary = state.teams[1][0]
	_check(j.finish(state).contains("加入队伍") and j.party.size() == 3, "新队员入队")
	var recruit: Dictionary = j.party[2]
	_check(recruit.iv == rival.iv and recruit["trait"] == rival["trait"] and not recruit.has("ep"), "保留捕获个体，清除临时 EP")
	_check(_xp(j.party[0]) == Journey.CATCH_XP and _xp(j.party[1]) * 2 == Journey.CATCH_XP and _xp(recruit) == 0,
		"参战全额、队内未上场减半，新入队不补发")
	duel.start_wild(j.party, "lamp")
	state = duel.snapshot()
	state.outcome = "won"
	state.used = [0, 2]
	state.teams[0][0].hp = 0
	j.finish(state)
	_check(j.party[0].id == "tide" and _xp(j.party[0]) * 2 == Journey.CATCH_XP + Journey.WIN_XP, "先分配经验再轮换首发")
	_check(j.party[1].hp == 0 and _xp(j.party[1]) == Journey.CATCH_XP + Journey.WIN_XP, "倒下参战者保留全额")
	_check(_xp(recruit) == Journey.WIN_XP and j.last_report.contains("升级"), "主动或被动换上的队员获得全额")
	duel.start_wild(j.party, "oat")
	state = duel.snapshot()
	state.outcome = "escaped"
	var old := j.party.duplicate(true)
	j.finish(state)
	_check(j.last_report.is_empty() and j.party == old and j.cooldowns.oat == 7.0, "逃跑无奖励")
	j.meadow = true
	state.outcome = "lost"
	j.finish(state)
	_check(not j.meadow and j.party.all(func(u): return u.hp == u.max_hp), "野外战败回镇")
	return true


func _roster() -> bool:
	var j := Journey.new()
	for id in ["reed", "lamp", "crag", "oat"]: j.party.append(_unit(id))
	var rival := _unit("ray")
	Growth.award(rival, 486)
	Growth.refund(rival)
	Growth.equip(rival, 0, 4)
	for i in 27: _check(Growth.spend(rival, 1 if i==0 else 2), "高等级捕获样本加点")
	rival.hp = 17
	# 捕获时已过首个进化等级。比较进化后的派生数值，同时逐项核对原始成长记录。
	var original := rival.duplicate(true)
	var expected := original.duplicate(true)
	expected.stage = 1
	Growth.ensure(expected)
	var state := {"teams": [j.party.duplicate(true), [rival]], "wild": true, "used": [0], "outcome": "caught"}
	_check(j.finish(state).contains("仓库") and j.party.size() == 6 and j.storage.size() == 1, "满队捕获送入仓库")
	var stored: Dictionary = j.storage[0]
	expected.loan = false
	expected.captured = {"zone":j.zone,"level":original.level,"date":Time.get_date_string_from_system()}
	_check(stored == expected and stored.stage == 1 and stored.art == "ray_1" and stored.max_hp > original.max_hp,
			"按进化后形态重算面板")
	for key in ["id", "level", "xp", "iv", "points", "trait", "moves", "hp"]:
		_check(stored[key] == original[key], "满队保留捕获成长数据 " + key)
	_check(stored.moves[0] == 4 and stored.points[1] == 1 and stored.hp == 17, "保留自选配招、加点与残血")
	_check(rival == original and j.evolutions == [{"id":"ray", "from":0, "to":1}], "仅仓库副本进化一次")
	rival.iv.fill(99)
	_check(j.storage[0].iv != rival.iv, "捕获数据深拷贝")
	_check(j.withdraw(0, 3) and j.lead(3) and j.party[0].moves[0] == 4, "满队交换并首发")
	_check(j.deposit(0) and j.withdraw(1) and j.party[5].hp == 17, "存取不重置 HP")
	for i in range(1, 6): j.party[i].hp = 0
	_check(not j.deposit(0) and not j.lead(1), "队伍保留健康首发")
	return true


func _boss() -> bool:
	var j := Journey.new()
	j.restore(path)
	j.meadow = true
	j.feet = Vector2(534, 321)
	j.party = [_unit("spark"), _unit("oat"), _unit("tide")]
	for u in j.party: u.hp = 1
	var duel := Duel.new()
	duel.start_boss(j.party)
	for i in 100:
		var side := duel.tick()
		if side != -1: duel.resolve(side, 2 if side == 0 else duel.choose_ai())
		if not duel.outcome.is_empty(): break
	var loss := duel.snapshot()
	_check(loss.outcome == "lost" and loss.used == [0, 1, 2], "真实击倒与自动替补直至战败")
	j.finish_boss(loss)
	_check(j.meadow and j.feet == Vector2(534, 321) and j.party.all(func(u): return u.hp == u.max_hp), "首领战败原地恢复")
	_check(not j.boss_won and j.souvenir.is_empty() and j.last_report.is_empty(), "失败不发首胜奖励")
	for u in j.party: Growth.award(u, 330)
	j.heal()
	duel.start_boss(j.party)
	for i in 600:
		var side := duel.tick()
		if side == -1: continue
		if side == 1:
			duel.resolve(1, duel.choose_ai())
		else:
			var opts := duel.options(0)
			duel.resolve(0, 3 if opts[3].enabled else (1 if opts[1].enabled else 0))
		if not duel.outcome.is_empty(): break
	var victory := duel.snapshot()
	_check(victory.outcome == "won", "规则层实战胜利")
	var entrants := j.party.duplicate()
	_check(j.finish_boss(victory).contains("引潮灯芯") and j.boss_won and j.save(), "首次通关与保存")
	for i in entrants.size():
		var reward := Journey.BOSS_XP if i in victory.used else Journey.BOSS_XP >> 1
		_check(_xp(entrants[i]) == 330 + reward, "首领奖励按实际出场结算 %d" % i)
	var loaded := Journey.new()
	loaded.restore(path)
	_check(loaded.boss_won and loaded.souvenir == "引潮灯芯" and loaded.party == j.party, "重载保留纪念品与成长")
	var again := {"boss": true, "outcome": "won", "teams": [loaded.party.duplicate(true), victory.teams[1]], "used": [0]}
	_check(not loaded.finish_boss(again).contains("引潮灯芯") and loaded.boss_won, "再次挑战不重复发纪念品")
	var old := loaded.party.duplicate(true)
	again.trial = true
	_check(loaded.finish_boss(again).is_empty() and loaded.party == old, "展厅隔离")
	duel.reset()
	_check(loaded.finish(duel.snapshot()).is_empty() and loaded.party == old, "练习赛隔离")
	return true


func _write(text: String, suffix := "") -> void:
	var file := FileAccess.open(path + suffix, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _migration() -> bool:
	var old := JSON.stringify({"version": 1, "hero": "c2", "wide": true, "meadow": true,
		"x": 731.5, "y": 540.25, "party": [["reed", 38], ["ember", 0], ["tide", 98]],
		"storage": [["crag", 117], ["reed", 76]], "cooldowns": {"ray": 12.5}})
	_write(old)
	var j := Journey.new()
	j.restore(path)
	_check(j.loaded and j.hero == "c2" and j.wide and j.meadow and j.feet == Vector2(731.5, 540.25), "迁移保留主角和地图")
	_check(j.party[0].hp == 38 and j.party[1].hp == 0 and j.storage[0].hp == 117 and j.storage.size() == 2, "旧档队伍仓库与残血")
	_check(j.cooldowns.ray == 12.5 and not j.boss_won and j.party[0].level == 1, "旧档初始化养成与冷却")
	_check(FileAccess.get_file_as_string(path) == old and j.save() and FileAccess.get_file_as_string(path + ".bak") == old, "首次写回保留原档")
	var u: Dictionary = j.party[0]
	Growth.award(u, 100000)
	Growth.refund(u)
	_check(Growth.spend(u, 0), "高等级洗点后手动分配")
	Growth.equip(u, 0, 4)
	u.hp = u.max_hp
	_check(u.hp > 85 and j.save(), "高等级生命超出旧上限仍能保存")
	var restored := Journey.new()
	restored.restore(path)
	_check(restored.loaded and restored.party == j.party and restored.storage == j.storage, "全量读回成长，个体和词条不重抽")
	var healthy := FileAccess.get_file_as_string(path)
	u.points[0] = 118
	_check(not j.save() and FileAccess.get_file_as_string(path) == healthy, "非法新数据不能覆盖健康存档")
	_write("{")
	restored.restore(path)
	_check(restored.loaded and restored.error.contains("备用") and restored.party[0].hp == 38, "主档损坏回退上一份健康存档")
	_check(restored.save(), "从备份恢复后可重新保存")
	return true


func _invalid() -> bool:
	var j := Journey.new()
	j.restore(path)
	_check(j.save(), "新建测试档")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var original := j.party.duplicate(true)
	for invalid in [{"level": 41}, {"level": 1.5}, {"xp": 30}, {"hp": 101}, {"hp": 0},
			{"iv": [0, 0, 0, 0, 0, -1]}, {"points": [0, 0, 0, 0, 1, 0]}, {"trait": "未知"},
			{"moves": [0, 0, 2, 3]}, {"moves": [0, 1, 2, 4]}, {"id": "beacon"},
			{"level": 5, "moves": [1, 6, 3, 5]}, {"level": 2, "points": [1, 1, 1, 1, 0, 0]}]:
		var bad := data.duplicate(true)
		bad.party[0].merge(invalid, true)
		_write(JSON.stringify(bad))
		_check(not j._load_file(path) and j.party == original, "拒绝非法字段 %s" % str(invalid))
	_write("{")
	_write("[]", ".bak")
	j.restore(path)
	_check(not j.loaded and not j.save() and FileAccess.get_file_as_string(path) == "{", "主备皆损坏禁止覆盖")
	return true
