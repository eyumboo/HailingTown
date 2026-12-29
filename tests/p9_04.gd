extends SceneTree
## 源码和成品共用。使用单次运行生成的独立路径，不打开玩家旅行档。

const Journey = preload("res://core/journey.gd")
const Forms = preload("res://core/forms.gd")
const Growth = preload("res://battle/growth.gd")
const Species = preload("res://battle/species.gd")
const Duel = preload("res://battle/duel.gd")
const FILES := ["", ".tmp", ".bak", ".p3.bak", ".p4.bak", ".p5.bak", ".p6.bak"]
var path := "user://p9-04-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
var checks := 0
var errors := 0


func _initialize() -> void:
	seed(904)
	for suffix in FILES:
		if FileAccess.file_exists(path + suffix):
			quit(1)
			return
	for test: Callable in [_forms, _rewards, _experience, _route, _captures, _migration,
			_recovery, _moves, _limits]:
		if test.call() != true:
			errors += 1
			printerr("未执行完 ", test.get_method())
		for suffix in FILES:
			if FileAccess.file_exists(path + suffix):
				_check(DirAccess.remove_absolute(path + suffix) == OK, "清理本次测试 " + suffix)
	print("P9_04 checks=%d errors=%d" % [checks, errors])
	quit(0 if errors == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ", label)


func _read() -> Journey:
	var j := Journey.new()
	j.restore(path)
	return j


func _write(text: String, suffix := "") -> void:
	var file := FileAccess.open(path + suffix, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _unit(id: String, level := 1) -> Dictionary:
	var unit := Species.make(id)
	unit.level = level
	unit.iv = [1, 0, 3, 2, 1, 0]
	unit["trait"] = {"name":"强力"}
	Growth.ensure(unit)
	return unit


func _xp(unit: Dictionary) -> int:
	var total: int = unit.xp
	for level in range(1, unit.level): total += Growth.needed(level)
	return total


# 从实际开战快照构造结算，精确控制参战者、等级差和胜负。
func _state(j: Journey, kind: String, outcome := "won", level := 1) -> Dictionary:
	var duel := Duel.new()
	match kind:
		"wild": duel.start_wild(j.party, "ex01", level)
		"beacon": duel.start_boss(j.party)
		"trainer": duel.start_trainer(j.party, [_unit("reed", 5)])
		"elite", "boss": duel.start_vault(j.party, kind)
	var state := duel.snapshot()
	state.outcome = outcome
	state.winner = 1 if outcome == "lost" else 0
	if outcome in ["won", "lost"]:
		for unit in state.teams[1 - state.winner]: unit.hp = 0
	return state


func _forms() -> bool:
	var ids := Forms.LOCAL.keys() + Forms.NAMES.keys()
	_check(ids.size() == 120, "当前家族数量")
	for id in ids:
		if id in ["sun15","sun16","sun18","sun19"]:
			var story := _read()
			var unit := _unit(id,40)
			story.party = [unit]
			story.bag.crystal = 1
			story.collect_evolutions()
			var report := story.use_item("crystal",0)
			_check(Forms.count_for(id)==(2 if id in ["sun15","sun19"] else 1) and Forms.threshold(id,0)==0 and Forms.crystal_level(id,0)==0,id+" 非等级进化")
			_check(unit.stage==0 and story.evolutions.is_empty() and story.bag.crystal==1 and report.contains("列传")== (id in ["sun15","sun19"]),id+" 满级不可用潮晶")
			continue
		var steps := [10] if Forms.count_for(id) == 2 else [10, 20]
		for i in steps.size():
			_check(Forms.threshold(id, i) == steps[i] and Forms.crystal_level(id, i) == steps[i] - 2,
					"%s 第 %d 阶的自动与提前进化" % [id,i])
		_check(Forms.threshold(id, steps.size()) == 0 and Forms.crystal_level(id, steps.size()) == 0,
				"终形无下一阶 " + id)
		_check(id in Species.DATA, "可生成对应家族 " + id)
		if id not in Species.DATA: continue
		var j := _read()
		var early := _unit(id)
		var natural := _unit(id)
		natural.hp = 0
		j.party = [early]
		j.storage = [natural]
		j.bag.crystal = 3
		for i in steps.size():
			var goal: int = steps[i]
			early.level = goal - 3
			early.xp = 7
			Growth.ensure(early)
			var before := early.duplicate(true)
			var note := j.use_item("crystal", 0)
			_check(note.contains("Lv.%d" % (goal - 2)) and early == before and j.bag.crystal == 3 - i
					and j.evolutions.size() == 2 * i, "差三级拒绝且不扣 " + id)
			early.level += 1
			j.use_item("crystal", 0)
			_check(early.level == goal - 2 and early.stage == i + 1 and early.xp == 7 and early.hp == before.hp
					and early.points == before.points and j.bag.crystal == 2 - i, "一晶一段，不改经验或点数 " + id)
			j.use_item("crystal", 0)
			_check(j.evolutions.size() == 2 * i + 1 and j.bag.crystal == 2 - i, "连续使用不跨阶 " + id)
			natural.level = goal - 1
			j.collect_evolutions()
			_check(natural.stage == i, "未到自然等级 " + id)
			natural.level += 1
			j.collect_evolutions()
			j.collect_evolutions()
			_check(natural.stage == i + 1 and natural.hp == 0 and j.evolutions.size() == 2 * i + 2
					and j.evolutions.back() == {"id":id,"from":i,"to":i+1}, "仓库达标不复活且仅演出一次 " + id)
	var j := _read()
	j.bag.crystal = 1
	j.party = [_unit("bud", 20)]
	for slot in [-1, 0, 1]: j.use_item("crystal", slot)
	_check(j.bag.crystal == 1 and j.evolutions.is_empty(), "错误目标与无进化路线不扣除")
	j.bag.crystal = 0
	j.party = [_unit("tide", 8)]
	j.use_item("crystal", 0)
	_check(j.bag.crystal == 0 and j.party[0].stage == 0, "无晶无法进化")
	return true


func _open(j: Journey, label: String) -> void:
	var before := j.bag.duplicate()
	var note := j.use_item("chest")
	_check(j.bag.potion == before.potion + 2 and j.bag.revive == before.revive + 1
			and j.bag.chest == before.chest - 1 and j.bag.crystal == before.crystal
			and not note.contains("潮晶"), label + "仅药品")


func _rewards() -> bool:
	var j := _read()
	_check(j.bag.chest == 1 and j.bag.crystal == 0, "开局补给")
	_open(j, "开局箱")
	j.travel_to("meadow")
	j.finish(_state(j, "wild", "caught"))
	_open(j, "捕获箱")
	j.finish(_state(j, "wild"))
	j.finish_trainer(_state(j, "trainer"))
	_check(j.bag.crystal == 0 and j.bag.chest == 0 and j.trainer_won, "野战与训练师无潮晶")
	var wrong := _state(j, "beacon")
	wrong.used = [j.party.size()]
	_check(j.finish_boss(wrong).is_empty() and j.finish_boss(_state(j,"wild")).is_empty()
			and not j.boss_won, "异常参战槽与野战不进入灯塔首胜")
	j.finish_boss(_state(j, "beacon", "lost"))
	_check(not j.boss_won and j.bag.crystal == 0, "灯塔战败不发")
	var note := j.finish_boss(_state(j, "beacon"))
	_check(j.boss_won and j.bag.crystal == 1 and note.contains("引潮灯芯") and note.contains("潮晶")
			and j.save(), "灯塔首胜给纪念品与潮晶")
	j = _read()
	_check(not j.finish_boss(_state(j, "beacon")).contains("潮晶") and j.bag.crystal == 1, "灯塔读档再战")
	_check(j.vault_action("hidden").is_empty() and not j.vault.hidden, "遗窟外不能拾取")
	j.travel_to("vault")
	note = j.vault_action("hidden")
	_check(j.vault.hidden and j.bag.crystal == 2 and j.bag.chest == 1 and note.contains("潮晶")
			and j.save(), "隐藏奖励直接入包")
	j = _read()
	j.vault_action("hidden")
	_check(j.bag.crystal == 2 and j.bag.chest == 1, "读档重复拾取无效")
	_open(j, "隐藏箱附带普通箱")
	_check(j.finish_vault(_state(j, "boss")).is_empty() and not j.vault.boss, "未解机关不可领奖")
	j.vault_action("bell_a")
	j.vault_action("bell_b")
	j.finish_vault(_state(j, "elite", "lost"))
	_check(not j.vault.elite and j.bag.crystal == 2 and j.bag.chest == 0, "精英战败无奖励")
	j.finish_vault(_state(j, "elite"))
	j.finish_vault(_state(j, "elite"))
	_check(j.vault.elite and j.bag.crystal == 2 and j.bag.chest == 1, "精英仅给普通箱一次")
	_open(j, "精英箱")
	j.finish_vault(_state(j, "boss", "lost"))
	_check(not j.vault.boss and j.bag.crystal == 2 and j.bag.chest == 0, "巨龟战败无奖励")
	note = j.finish_vault(_state(j, "boss"))
	_check(j.vault.boss and j.bag.crystal == 3 and j.bag.chest == 2 and note.contains("潮晶")
			and j.save(), "巨龟首胜给两个普通箱和一块潮晶")
	j = _read()
	j.finish_vault(_state(j, "boss"))
	j.finish_vault(_state(j, "boss", "lost"))
	_check(j.vault.boss and j.bag.crystal == 3 and j.bag.chest == 2, "巨龟重读后胜负均不再发")
	for i in 2: _open(j, "巨龟附带普通箱")
	_check(j.save() and _read().bag.crystal == 3, "集齐三处后重读")
	return true


func _experience() -> bool:
	for kind in ["wild", "caught", "trainer", "beacon", "elite", "boss"]:
		var j := _read()
		j.zone = "vault" if kind in ["elite", "boss"] else "forest"
		j.vault.bell_a = true
		j.vault.bell_b = true
		j.vault.elite = kind == "boss"
		j.party = [_unit("ember", 9), _unit("tide", 2), _unit("crag", 8), _unit("reed", 7), _unit("lamp", 17)]
		j.storage = [_unit("oat")]
		j.party[0].xp = Growth.needed(9) - 1
		j.party[0].points[1] = 2
		j.collect_evolutions()
		j.evolutions.clear()
		var entrants := j.party.duplicate()
		var before := entrants.map(_xp)
		var idle := Growth.free_points(entrants[0])
		var state := _state(j, "wild", "caught") if kind == "caught" else _state(j, kind)
		state.used = [0, 1]
		state.teams[0][0].hp = 0
		var full: int = {"wild":32,"caught":24,"trainer":48}.get(kind, 64)
		match kind:
			"wild", "caught": j.finish(state)
			"trainer": j.finish_trainer(state)
			"beacon": j.finish_boss(state)
			"elite", "boss": j.finish_vault(state)
		var awards := [full, full, full >> 1, (full * 3) >> 2, full >> 1]
		for i in entrants.size():
			_check(_xp(entrants[i]) == before[i] + awards[i], "%s 槽 %d 按开战时等级结算" % [kind, i])
		_check(_xp(j.storage[0]) == 0 and entrants[0].stage == 1 and entrants[0].level == 10
				and Growth.free_points(entrants[0]) == idle and entrants[0].points[1] >= 2, kind + " 不动仓库和旧分配")
		_check(j.last_report.contains("追赶+%d" % awards[3]) and j.last_report.contains("后备+%d" % awards[2])
				and j.last_report.contains("自动加点"), kind + " 追赶、普通及自动加点提示")
	var j := _read()
	j.party = [_unit("ember", 2), _unit("tide", 40), _unit("ray", 38), _unit("lamp", 39), _unit("oat", 35)]
	var won := _state(j, "wild")
	won.used = [0, 1]
	j.finish(won)
	_check(j.party[1].level == 40 and j.party[1].xp == 0 and j.party[2].xp == 24 and j.party[3].xp == 16,
			"最高参战者可为中途换上的满级成员")
	_check(j.party[4].xp == 32 and j.last_report.contains("带练+32"), "落后满级队员五级的后备获得全部经验")
	var before := j.party.duplicate(true)
	for outcome in ["escaped", "lost"]:
		j.finish(_state(j, "wild", outcome))
		_check(j.party.map(_xp) == before.map(_xp) and j.last_report == "" and j.unlock_report == "",
				outcome + " 不发经验或残留报告")
	j.party = [_unit("ember", 4)]
	j.party[0].xp = Growth.needed(4) - 1
	j.evolutions.clear()
	j.finish_boss(_state(j, "beacon"))
	var lead: Dictionary = j.party[0]
	_check(lead.level == 6 and Growth.free_points(lead) == 9 and lead.moves == [0,1,2,3]
			and j.unlock_report.contains(Forms.title("ember",0) + "「" + Growth.skills(lead)[8].name + "」")
			and lead.stage == 0 and j.evolutions.is_empty(), "连升两级只分配新增六点，解锁保留四槽与初形")
	j.party = [_unit("ex01",19), _unit("tide",18), _unit("reed",17)]
	j.party[0].xp = Growth.needed(19) - 1
	j.collect_evolutions()
	j.evolutions.clear()
	j.finish(_state(j, "wild"))
	var skin := preload("res://ui/station_skin.gd").new()
	skin._ready()
	var width := skin.heavy.get_string_size(j.last_report, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	skin.free()
	_check(j.last_report.contains("抱烬小熊猫") and width <= 525, "三档经验与长名字升级提示适配野战结算")
	_check(j.evolutions == [{"id":"ex01","from":1,"to":2}], "升到 20 级只演出一次终形进化")
	return true


func _route() -> bool:
	var j := _read()
	var lead: Dictionary = j.party[0]
	for i in 3: j.finish(_state(j, "wild"))
	for i in 3: j.finish(_state(j, "wild", "caught"))
	_check(_xp(lead) == 168 and lead.level == 5 and lead.stage == 0 and not j.unlock_report.is_empty(),
			"三胜三捕先学专属技")
	j.finish_trainer(_state(j, "trainer"))
	_check(_xp(lead) == 216 and lead.level == 6 and lead.stage == 0 and j.unlock_report.is_empty(),
			"训练师胜利后仍是初形，专属技不重复提示")
	for i in 3: j.finish(_state(j, "wild"))
	j.finish(_state(j, "wild", "caught"))
	_check(_xp(lead) == 336 and lead.level == 8 and lead.stage == 0 and Forms.crystal_level(lead.id,0) == 8,
			"再三胜一捕达到首次潮晶门槛")
	j.travel_to("vault")
	j.vault_action("bell_a")
	j.vault_action("bell_b")
	j.finish_vault(_state(j, "elite"))
	j.finish_vault(_state(j, "boss"))
	j.travel_to("forest")
	j.finish(_state(j, "wild", "caught"))
	_check(_xp(lead) == 488 and lead.level == 10 and lead.stage == 1 and Growth.free_points(lead) == 0,
			"精英与巨龟胜利后再捕一次，自然进化到中形")
	_check(j.evolutions == [{"id":"ember","from":0,"to":1}], "10 级仅进一段")
	var crystals: int = j.bag.crystal
	for i in 27: j.finish(_state(j, "wild"))
	_check(_xp(lead) == 1352 and lead.level == 18 and lead.stage == 1 and Forms.crystal_level(lead.id,1) == 18,
			"18 级达到第二次用晶门槛，仍可等待自然进化")
	for i in 8: j.finish(_state(j, "wild"))
	_check(_xp(lead) == 1608 and lead.level == 20 and lead.stage == 2 and Growth.free_points(lead) == 0
			and j.bag.crystal == crystals, "20 级自然终形，未消耗潮晶")
	var lead_events := j.evolutions.filter(func(event): return event.id == lead.id)
	_check(lead_events == Forms.sequence(lead.id), "分离后备升级事件后，首发进化顺序完整")
	return true


func _captures() -> bool:
	for full in [false, true]:
		var j := _read()
		j.party = [_unit("ember", 5), _unit("tide", 2)]
		if full:
			for id in ["reed","crag","lamp","ray"]: j.party.append(_unit(id))
		j.storage.clear()
		j.evolutions.clear()
		var state := _state(j, "wild", "caught", 20)
		var rival: Dictionary = state.teams[1][0]
		rival.hp = 17
		rival.moves.assign([2,1,3,8])
		rival.points[4] = 2
		var copy := rival.duplicate(true)
		var expected := rival.duplicate(true)
		Growth.auto_spend(expected)
		var note := j.finish(state)
		var recruit: Dictionary = j.storage.back() if full else j.party.back()
		_check(note.contains("仓库" if full else "加入队伍") and note.contains("自动加点")
				and recruit.level == 20 and recruit.xp == 0 and recruit.hp == 17, "新成员不分本次经验")
		_check(rival == copy and recruit.points == expected.points and recruit.iv == copy.iv
				and recruit.moves == copy.moves and Growth.free_points(recruit) == 0, "只分配新成员的空闲点")
		_check(Growth.free_points(j.party[0]) == 12 and Growth.free_points(j.party[1]) == 3
				and j.evolutions == [{"id":"ex01","from":0,"to":1},{"id":"ex01","from":1,"to":2}],
				"旧伙伴余点不动，高等级新成员进化分段入队")
		_check(j.save(), "捕获后保存")
		var restored := _read()
		_check(restored.party == j.party and restored.storage == j.storage and restored.evolutions.is_empty(),
				"捕获后重读无重复加点和演出")
	return true


# 直接构造各代字段，避免用当前保存器伪造旧格式。
func _legacy(version: int) -> Dictionary:
	var data := {"version":version,"hero":"c2","meadow":true,"wide":true,"x":312.5,"y":244,
			"party":[["ember",71],["reed",0]],"storage":[["ray",17]],"cooldowns":{"crag":12.5}}
	if version == 1: return data
	data.boss_won = true
	var lead := {"id":"ember","hp":71,"level":4,"xp":3,"iv":[1,2,3,0,1,0],"trait":"强力",
			"points":[2,1,0,0,0,0],"moves":[4,3,2,5]}
	var reserve := lead.duplicate(true)
	reserve.merge({"id":"reed","hp":0,"level":1,"points":[0,0,0,0,0,0],"moves":[0,1,2,3]}, true)
	var stored := lead.duplicate(true)
	stored.merge({"id":"ray","hp":17,"level":20,"xp":0,"moves":[4,5,6,7]}, true)
	data.party = [lead, reserve]
	data.storage = [stored]
	if version == 2: return data
	data.zone = "forest"
	data.cooldowns = {"town":{},"meadow":{"crag":12.5},"shore":{},"forest":{"lamp":12.0}}
	data.trainer_won = true
	data.seen = {"spark":true}
	stored.moves = [4,8,6,7]
	if version == 3: return data
	lead.stage = 1
	reserve.stage = 2
	stored.stage = 2
	data.following = false
	data.cooldowns.vault = {}
	data.vault = {"bell_a":true,"bell_b":true,"elite":true,"hidden":true,"boss":true}
	data.bag = {"potion":8,"revive":3,"crystal":4,"chest":2,"future":14}
	return data


func _migration() -> bool:
	var archives := {}
	for version in range(1,5):
		var data := _legacy(version)
		var text := JSON.stringify(data)
		var archive := ".p%d.bak" % (version + 2)
		archives[archive] = text
		_write(text)
		var j := _read()
		var label := "V%d " % version
		_check(j.loaded and j.error.is_empty() and j.hero == "c2" and j.feet == Vector2(312.5,244) and j.wide
				and j.following == (version < 4), label + "主角、镜头与跟随")
		_check(j.boss_won == (version >= 2) and j.trainer_won == (version >= 3) and j.party[1].hp == 0
				and j.storage[0].hp == 17 and j.seen.has("ray"), label + "纪念品、HP 与图鉴")
		if version >= 2:
			_check(j.party[0].points == data.party[0].points and Growth.free_points(j.party[0]) == 6
					and j.party[0].moves == data.party[0].moves and j.storage[0].level == 20
					and j.storage[0].moves == data.storage[0].moves and j.storage[0].stage == 2, label + "点数与四槽保留")
		if version >= 3:
			_check(j.zone == "forest" and j.cooldowns.lamp == 12 and j.seen.has("spark"), label + "分区、冷却与已见")
		if version < 4:
			_check(j.bag == Journey.START_BAG and j.bag.crystal == 0, label + "初次补给不参与旧箱折算")
		else:
			_check(j.party[0].stage == 1 and j.party[1].stage == 2 and j.evolutions.is_empty(),
					"旧档低等级中形和终形不回退")
			_check(j.vault == data.vault and j.bag == {"potion":8,"revive":3,"crystal":6,"chest":2,"future":14},
					"已领进度和现有潮晶保留，每箱补一块")
			j.restore(path)
			_check(j.bag.crystal == 6 and FileAccess.get_file_as_string(path) == text, "首次保存前重复恢复不改原档")
			j.finish(_state(j, "wild", "caught"))
			_check(j.bag.chest == 3 and j.bag.crystal == 6, "首次保存前新获得的普通箱不折算")
		_check(j.save() and JSON.parse_string(FileAccess.get_file_as_string(path)).version == Journey.VERSION,
				label + "保存到当前版本")
		var current: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		_check(current.positions[j.zone] == [float(data.x),float(data.y)] and current.cooldowns.has_all(Journey.ZONES),
				label + "迁移位置和分区")
		_check(current.bag.has_all(Journey.START_BAG.keys()) and current.bag.size() == (5 if version == 4 else 4),
				label + "仅保留原有库存键")
		var loaded := _read()
		_check(loaded.loaded and loaded.party == j.party and loaded.storage == j.storage
				and loaded.bag == j.bag and loaded.vault == j.vault and loaded.evolutions.is_empty(),
				label + "读回不重发、不重演")
		_open(loaded, label + "迁移后开箱")
		_check(loaded.save() and _read().bag == loaded.bag, label + "再次保存没有额外潮晶")
		if version == 4:
			loaded.finish_boss(_state(loaded, "beacon"))
			loaded.travel_to("vault")
			loaded.vault_action("hidden")
			loaded.finish_vault(_state(loaded, "boss"))
			_check(loaded.bag.crystal == 6 and loaded.bag.chest == 2, "迁移前已领的三处均不再发")
		for suffix in archives:
			_check(FileAccess.get_file_as_string(path + suffix) == archives[suffix], label + "原件保留 " + suffix)
	return true


func _recovery() -> bool:
	var data := _legacy(4)
	data.bag.chest = 0
	data.boss_won = false
	data.vault = Journey.INITIAL_VAULT.duplicate()
	var good := JSON.stringify(data)
	_write("{")
	_write(good, ".bak")
	var j := _read()
	_check(j.loaded and j.error.contains("备用") and j.bag.crystal == 4 and not j.boss_won,
			"从健康 V4 备用档恢复，没有未开箱则不补")
	j.finish_boss(_state(j, "beacon"))
	j.travel_to("vault")
	j.vault_action("hidden")
	_check(j.bag.crystal == 6 and j.save() and _read().bag == j.bag, "未领的首胜与隐藏箱仍可领取")
	_check(FileAccess.get_file_as_string(path + ".p6.bak") == good and FileAccess.get_file_as_string(path + ".bak") == good,
			"主档损坏后保留健康原件")
	_write(JSON.stringify(_legacy(4)))
	_check(_read().save() and FileAccess.get_file_as_string(path + ".p6.bak") == good, "不覆盖第一次备份")
	return true


func _moves() -> bool:
	var j := _read()
	j.party = [_unit("tide", 8)]
	j.storage = [_unit("ray", 5)]
	for unit in [j.party[0], j.storage[0]]:
		unit.moves.assign([2,1,3,8])
	_check(j.save(), "防御为唯一 0 EP 技能时允许保存")
	var copy := _read()
	_check(copy.loaded and copy.party == j.party and copy.storage == j.storage, "队伍和仓库均保留防御四槽")
	var duel := Duel.new()
	duel.start_wild(copy.party, "crag")
	_check(duel.snapshot().teams[0][0].moves == [2,1,3,8], "战斗启动不替换合法配招")
	var safe := FileAccess.get_file_as_string(path)
	for invalid in [[1,3,5,8], [2,1,2,8], [2,1,3,9], [2,1,3,10], [2,1,3]]:
		j.party[0].moves.assign(invalid)
		_check(not j.save() and FileAccess.get_file_as_string(path) == safe, "不覆盖健康存档 " + str(invalid))
	j.party[0] = _unit("tide", 24)
	j.collect_evolutions()
	_check(not Growth.equip(j.party[0], 3, 9), "24 级高阶招尚未解锁")
	j.party[0].xp = Growth.needed(24) - 1
	j.finish(_state(j, "wild"))
	_check(j.party[0].level == 25 and j.unlock_report.contains("高阶技能") and Growth.equip(j.party[0], 3, 9),
			"升至 25 级后可配第十招")
	_check(j.save() and _read().party[0].moves == [0,1,2,9], "高阶配招正常存读")
	return true


func _limits() -> bool:
	var data := _legacy(4)
	for bad in [-1, 1.5, 9007199254740992, "001", "1", "9223372036854775808", "99999999999999999999", null]:
		data.bag.chest = bad
		var raw := JSON.stringify(data)
		_write(raw)
		var broken := _read()
		_check(not broken.loaded and not broken.save() and FileAccess.get_file_as_string(path) == raw,
				"不接受损坏或非精确堆叠 " + str(bad))
	data.bag.crystal = "9223372036854775807"
	data.bag.chest = 1
	var raw := JSON.stringify(data)
	_write(raw)
	var invalid := _read()
	_check(not invalid.loaded and not invalid.save() and FileAccess.get_file_as_string(path) == raw,
			"旧权益相加溢出时保留原件")
	data.bag.crystal = 4
	data.bag.chest = "9223372036854775803"
	_write(JSON.stringify(data))
	var edge := _read()
	_check(edge.loaded and edge.bag.crystal == Journey.MAX_COUNT and edge.bag.chest == Journey.MAX_COUNT - 4,
			"超大旧箱数能折算至整数上界，原箱保留")
	data.bag.crystal = 9007199254740991
	data.bag.chest = 2
	_write(JSON.stringify(data))
	var j := _read()
	_check(j.loaded and j.bag.crystal == 9007199254740993 and j.save(), "旧箱折算跨越 JSON 精确区间")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(saved.bag.crystal == "9007199254740993" and _read().bag == j.bag, "超大数写作十进制字符串并精确恢复")
	j.bag.crystal = Journey.MAX_COUNT
	j.bag.chest = Journey.MAX_COUNT
	j.bag.potion = Journey.MAX_COUNT - 1
	j.bag.revive = 9007199254740991
	_check(j.save() and _read().bag == j.bag, "64 位整数上界与 JSON 精确整数上界")
	var before := j.bag.duplicate()
	j.use_item("chest")
	_check(j.bag == before, "开箱不能完整发药时保留整箱")
	j.zone = "vault"
	j.vault.hidden = false
	j.vault_action("hidden")
	_check(not j.vault.hidden and j.bag == before, "隐藏奖励超限不提前标记领取")
	j.bag.potion -= 1
	_open(j, "极限数量开箱")
	_check(j.save() and _read().bag == j.bag and j.bag.potion == Journey.MAX_COUNT, "极限数量增减后仍可保存")
	return true
