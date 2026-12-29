extends SceneTree
## P5 冒险回归，包含旧档迁移、自动进化和分页图鉴。只读写由本进程生成的独立文件。

const Journey = preload("res://core/journey.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Duel = preload("res://battle/duel.gd")
const Guide = preload("res://ui/field_guide.gd")
const Forms = preload("res://core/forms.gd")
const Habitats = preload("res://core/habitats.gd")
const ORIGINAL := ["reed", "crag", "lamp", "oat", "ray", "spark", "ex01", "ex14", "ex16", "ex29", "ex50",
		"ex06", "ex07", "ex10", "ex25", "ex31", "ex11", "ex18", "ex26", "ex38", "ex42"]
const LOANS := {"ember":true, "tide":true}
var path := "user://p5-04-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
var checks := 0
var failures := 0
var closed_count := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(50004)
	for test: Callable in [_zones, _upgrade, _recovery, _trainer, _rejected, _unlocks, _guide]:
		if await test.call() != true:
			failures += 1
			printerr("测试未执行完 ", test.get_method())
		for ext in ["", ".bak", ".tmp", ".p3.bak", ".p4.bak", ".p5.bak"]:
			if FileAccess.file_exists(path + ext):
				DirAccess.remove_absolute(path + ext)
	print("P5_04 checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _read():
	var j := Journey.new()
	j.restore(path)
	return j


func _write(text: String, suffix := "") -> void:
	var f := FileAccess.open(path + suffix, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _zones() -> bool:
	var j = _read()
	_check(not j.loaded and j.zone == "town" and not j.meadow, "初次旅行")
	j.feet = Vector2(215.5, 347)
	j.meadow = true
	_check(j.zone == "meadow", "兼容旧草原写入")
	var lawn: Dictionary = j.cooldowns
	j.cooldowns = {"crag":25.0}
	_check(lawn == {"crag":25.0}, "赋值不打断场景的计时字典引用")
	j.travel_to("shore")
	j.meadow = true
	_check(j.zone == "shore" and j.meadow and j.cooldowns.is_empty(), "沿用野外判断，保持石滩")
	j.cooldowns.crag = 11.5
	var beach: Dictionary = j.cooldowns
	j.travel_to("forest")
	j.cooldowns.reed = 7.0
	var wood: Dictionary = j.cooldowns
	j.travel_to("unknown")
	_check(j.zone == "forest" and j.feet == Vector2(215.5, 347), "无效地图不换区，位置由场景维护")
	for id in ["ex00", "ex51", "bud", "kiln", "beacon", "warden", ""]:
		j.discover(id)
	_check(j.seen == LOANS and j.collection().is_empty(), "借用队员只记已见，首领与练习对手不登记")
	for id in ["ex01", "ex02", "ex45", "ember", "tide"]: j.discover(id)
	var sightings := LOANS.merged({"ex01":true, "ex02":true, "ex45":true})
	_check(j.seen == sightings and j.collection().is_empty(), "原有、新投放与隐藏区域家族只登记已见")
	j.discover("ray")
	j.discover("ray")
	j.storage.append(Species.make("oat", 3))
	j.party[1].hp = 1
	_check(j.save(), "森林保存")
	var other = _read()
	_check(other.loaded and other.zone == "forest" and other.feet == j.feet and other.meadow, "森林重载")
	_check(other.seen == sightings.merged({"ray":true, "oat":true}) and other.collection() == {"oat":true}, "见过与获得独立保留")
	_check(other.cooldowns == {"reed":7.0}, "森林计时")
	other.travel_to("shore")
	_check(other.cooldowns == {"crag":11.5} and other.party[1].hp == 1, "石滩计时，无免费恢复")
	other.travel_to("meadow")
	_check(other.cooldowns == {"crag":25.0}, "同物种跨图计时独立")
	other.meadow = false
	_check(other.zone == "town" and other.party[1].hp == other.party[1].max_hp, "旧接口设置回镇恢复")
	other.meadow = true
	_check(other.cooldowns.is_empty(), "旧接口回镇后清除计时")
	j.travel_to("town")
	_check(lawn.is_empty() and beach.is_empty() and wood.is_empty(), "回镇清空各地图持有的字典")
	_check(j.party[1].hp == j.party[1].max_hp and j.storage[0].hp == j.storage[0].max_hp, "回镇恢复")
	_check(j.feet == other.feet and j.save(), "切图不改脚点")
	var back = _read()
	for id in Journey.ZONES:
		back.travel_to(id)
		_check(back.cooldowns.is_empty(), "回镇持久清空 " + id)
	return true


func _legacy_v2() -> Dictionary:
	var old := Journey.new()
	var u: Dictionary = old.party[0]
	for lv in range(1, 20): Growth.award(u, Growth.needed(lv))
	Growth.refund(u)
	Growth.spend(u, 0)
	Growth.equip(u, 0, 4)
	Growth.equip(u, 1, 7)
	Growth.equip(u, 2, 5)
	Growth.equip(u, 3, 6)
	u.hp = u.max_hp
	old.storage = [Species.make("spark", 1)]
	var rows := old._pack(old.party)
	var box := old._pack(old.storage)
	for row in rows + box:
		row.erase("stage")
		row.erase("loan")
	return {"version":2, "hero":"c2", "wide":true, "meadow":false, "x":302, "y":410.5,
		"boss_won":true, "party":rows, "storage":box, "cooldowns":{}}


func _upgrade() -> bool:
	var v1 := JSON.stringify({"version":1, "hero":"a1", "wide":false, "meadow":true, "x":160, "y":480,
		"party":[["ember",40], ["crag",7]], "storage":[["lamp",72]], "cooldowns":{"ray":12.5}})
	_write(v1)
	var j = _read()
	_check(j.loaded and j.zone == "meadow" and j.cooldowns == {"ray":12.5}, "V1 草原冷却")
	_check(j.party[1].hp == 7 and j.seen == {"ember":true,"crag":true,"lamp":true}
			and j.collection() == {"crag":true,"lamp":true}, "V1 已获含仓库，借用只记已有个体")
	_check(not j.boss_won and not j.trainer_won and j.save(), "V1 直升 V10")
	_check(JSON.parse_string(FileAccess.get_file_as_string(path)).version == Journey.VERSION, "迁移写入当前版本号")
	_check(FileAccess.get_file_as_string(path+".p3.bak") == v1, "V1 独立原件")
	var legacy := _legacy_v2()
	var v2 := JSON.stringify(legacy)
	_write(v2)
	j = _read()
	var u: Dictionary = j.party[0]
	_check(j.loaded and j.zone == "town" and j.hero == "c2" and j.wide and j.feet == Vector2(302,410.5), "V2 地图位置")
	_check(j.boss_won and j.souvenir == "引潮灯芯" and not j.trainer_won and j.trainer_souvenir.is_empty(), "旧首胜独立")
	_check(j.seen == LOANS.merged({"spark":true}) and j.collection() == {"spark":true} and j.storage[0].hp == 1, "V2 仓库推断已见")
	_check(u.level == 20 and u.moves == [4,7,5,6] and u.points == legacy.party[0].points and u.points[0] == 1,
			"V2 高等级四槽与加点")
	_check(u.hp == legacy.party[0].hp and u.hp > 100 and u.max_hp == u.hp + 18 and u.stage == 2 and u.art == "ember_2",
			"V2 满级伙伴保留旧 HP，进化两段后上限增加")
	_check(j.evolutions == [{"id":"ember","from":0,"to":1},{"id":"ember","from":1,"to":2}], "旧档按顺序补齐进化")
	_check(u.iv == legacy.party[0].iv and u["trait"].name == legacy.party[0]["trait"], "原有词条和个体值")
	_check(j.unlock_report.is_empty() and Growth.equip(u, 1, 8), "高等级直接可配专属，不自动改槽")
	j.travel_to("shore")
	_check(j.save() and FileAccess.get_file_as_string(path+".bak") == v2, "V2 迁移时轮换")
	j.discover("crag")
	_check(j.save() and _read().party == j.party and _read().evolutions.is_empty(), "V10 保留索引 8 及原队伍，不重复演出")
	var coast := _legacy_v2()
	coast.merge({"version":3,"meadow":true,"zone":"forest","trainer_won":true,"seen":{"crag":true},
			"cooldowns":{"town":{},"meadow":{"reed":23.0},"shore":{"spark":58.0},"forest":{"lamp":45.0}}}, true)
	coast.party[0].moves = [4,8,5,6]
	coast.storage[0].level = 10
	var v3 := JSON.stringify(coast)
	_write(v3)
	j = _read()
	_check(j.loaded and j.zone == "forest" and j.cooldowns.lamp == 45.0 and j.trainer_won and j.boss_won, "V3 双首胜与森林进度")
	_check(j.party[0].moves == [4,8,5,6] and j.storage[0].stage == 1 and j.storage[0].hp == 1 and j.evolutions.size() == 3,
			"V3 仓库补进化，残血与已配专属保留")
	_check(j.seen == LOANS.merged({"crag":true,"spark":true}) and j.collection() == {"spark":true}
			and j.bag.chest == 1 and j.vault == Journey.INITIAL_VAULT, "V3 图鉴及初次补给")
	j.travel_to("shore")
	_check(j.cooldowns.spark == 58.0, "V3 稀有计时未截成 32 秒")
	j.use_item("chest")
	j.travel_to("vault")
	j.vault_action("bell_b")
	_check(j.save() and FileAccess.get_file_as_string(path+".bak") == v3, "V3 迁移时轮换")
	var upgraded = _read()
	_check(upgraded.loaded and upgraded.evolutions.is_empty() and upgraded.zone == "vault" and upgraded.vault.bell_b
			and upgraded.bag == j.bag and upgraded.bag.chest == 0 and upgraded.storage == j.storage, "V10 背包和机关恢复，迁移礼不重发")
	upgraded.travel_to("meadow")
	_check(upgraded.cooldowns.reed == 23.0 and upgraded.save(), "V10 草原计时仍独立")
	_check(FileAccess.get_file_as_string(path+".p3.bak") == v1 and FileAccess.get_file_as_string(path+".p4.bak") == v2
			and FileAccess.get_file_as_string(path+".p5.bak") == v3,
			"历代原件不随日常保存轮换")
	return true


func _recovery() -> bool:
	var v2 := JSON.stringify(_legacy_v2())
	_write(v2, ".bak")
	_write("{")
	var j = _read()
	_check(j.loaded and j.error.contains("备用") and j.save(), "从 V2 备用档升级")
	_check(FileAccess.get_file_as_string(path+".p4.bak") == v2, "备用档迁移留原件")
	j.travel_to("forest")
	j.discover("lamp")
	_check(j.save(), "V10 可继续写入")
	var good := FileAccess.get_file_as_string(path)
	for field in [{"zone":"island"}, {"meadow":false}, {"seen":[]}, {"trainer_won":1}, {"cooldowns":{"forest":[]}},
			{"bag":j.bag.merged({"potion":-1}, true)}, {"vault":j.vault.merged({"hidden":1}, true)}]:
		var bad: Dictionary = JSON.parse_string(good)
		bad.merge(field, true)
		_write(JSON.stringify(bad))
		_check(not j._load_file(path) and j.zone == "forest" and j.seen.has("lamp"), "损坏字段不部分套用 " + str(field))
	var recovered = _read()
	_check(recovered.loaded and recovered.error.contains("备用") and recovered.zone == "town" and not recovered.seen.has("lamp"),
			"V10 回退到上次完整记录")
	var original := FileAccess.get_file_as_string(path)
	_write("bad", ".bak")
	var broken = _read()
	_check(not broken.loaded and not broken.save() and FileAccess.get_file_as_string(path) == original, "主备损坏禁止覆盖")
	return true


func _fight(j, rivals: Array) -> Dictionary:
	var duel := Duel.new()
	if not duel.start_trainer(j.party, rivals): return {}
	for i in 800:
		if not duel.outcome.is_empty(): return duel.snapshot()
		var side := duel.tick()
		if side >= 0: duel.resolve(side, 0)
	return {}


func _total(u: Dictionary) -> int:
	var total: int = u.xp
	for level in range(1, u.level): total += Growth.needed(level)
	return total


func _trainer() -> bool:
	var j = _read()
	j.travel_to("forest")
	j.feet = Vector2(731, 522)
	j.cooldowns.reed = 5.0
	for u in j.party: u.hp = 1
	var enemy := Species.make("spark")
	Growth.award(enemy, 99999)
	enemy.hp = enemy.max_hp
	var loss := _fight(j, [enemy])
	_check(loss.outcome == "lost" and loss.used == [0,1], "真实训练师战全队倒下")
	_check(j.finish_trainer(loss).contains("恢复") and not j.trainer_won and j.trainer_souvenir == "", "战败不开放花径")
	_check(j.party.all(func(u):return u.hp == u.max_hp and _total(u) == 0), "战败全员恢复无经验")
	_check(j.zone == "forest" and j.feet == Vector2(731,522) and j.cooldowns.reed == 5.0, "训练师战原地恢复")
	var victory := _fight(j, [Species.make("lamp", 1), Species.make("ray", 1), Species.make("reed", 1)])
	_check(victory.outcome == "won" and victory.used == [0], "真实三对手训练师胜利")
	var text: String = j.finish_trainer(victory)
	_check(text.contains("青岚叶章") and text.contains("听潮花径") and j.trainer_won and not j.boss_won, "首次开放与纪念品")
	_check(_total(j.party[0]) == 48 and _total(j.party[1]) == 24 and j.last_report.contains("+48"), "参战 48 后备 24")
	_check(j.party.all(func(u):return u.hp == u.max_hp) and j.save(), "升级后恢复至新上限并保存")
	var second = _read()
	_check(second.trainer_won and second.trainer_souvenir == "青岚叶章" and second.souvenir.is_empty(), "重载后纪念品独立")
	var again := _fight(second, [Species.make("oat", 1)])
	_check(not second.finish_trainer(again).contains("青岚叶章") and second.trainer_won, "重复获胜不再发章")
	_check(_total(second.party[0]) == 96 and _total(second.party[1]) == 48, "复战继续得经验")
	for u in second.party: u.hp = 1
	second.finish_trainer(_fight(second, [enemy]))
	_check(second.trainer_won and second.last_report.is_empty() and _total(second.party[0]) == 96, "复战失败不撤销进度")
	return true


func _rejected() -> bool:
	var j = _read()
	j.party[0].hp = 75
	var before: Array = j.party.duplicate(true)
	var won := _fight(j, [Species.make("ray", 1)])
	_check(j.finish(won) == "" and j.finish_boss(won) == "", "训练师战不进入野外和首领结算")
	for change in [{"trainer":false}, {"trainer":1}, {"wild":true}, {"boss":true}, {"trial":true},
			{"outcome":""}, {"outcome":"caught"}, {"outcome":"escaped"}, {"winner":-1}, {"teams":[]},
			{"teams":[[], []]}, {"used":[]}, {"used":[5]}, {"used":"bad"}]:
		var bad := won.duplicate(true)
		bad.merge(change, true)
		_check(j.finish_trainer(bad) == "" and not j.trainer_won and j.party == before, "拒绝伪结算 " + str(change))
	var mismatch := won.duplicate(true)
	mismatch.teams[0][0].id = "crag"
	_check(j.finish_trainer(mismatch) == "" and j.party == before, "拒绝队伍不符")
	mismatch = won.duplicate(true)
	mismatch.teams[1][0].hp = 1
	_check(j.finish_trainer(mismatch) == "" and not j.trainer_won and j.party == before, "对面仍有可战成员不能取胜")
	var duel := Duel.new()
	duel.start_wild(j.party, "crag")
	_check(j.finish_trainer(duel.snapshot()) == "", "真实野外战隔离")
	duel.start_boss(j.party)
	_check(j.finish_trainer(duel.snapshot()) == "" and j.party == before, "真实首领隔离")
	return true


func _unlocks() -> bool:
	var threshold := 0
	for lv in range(1, 5): threshold += Growth.needed(lv)
	for mode in ["won", "caught", "trainer", "boss"]:
		var j = _read()
		j.travel_to("forest")
		for id in ["crag", "oat", "ray", "spark"]: j.party.append(Species.make(id))
		for u in j.party: Growth.award(u, threshold - 1)
		var state := {"teams":[j.party.duplicate(true), [Species.make("reed", 1)]], "used":[0,2,5], "outcome":"won"}
		if mode == "trainer":
			state.trainer = true
			state.teams[1][0].hp = 0
			j.finish_trainer(state)
		elif mode == "boss":
			state.boss = true
			j.finish_boss(state)
		else:
			state.wild = true
			state.outcome = mode
			j.finish(state)
			_check(j.seen.has("reed") and j.collection().has("reed") == (mode == "caught"), "野生已见或已获 " + mode)
		_check(j.unlock_report.begins_with("解锁专属技能 · ") and j.unlock_report.split("、").size() == 6, "六只同时解锁 " + mode)
		_check(j.evolutions.is_empty(), "5 级解锁和 6 级升级尚未触发进化 " + mode)
		for i in j.party.size():
			var u: Dictionary = j.party[i]
			var name: String = Growth.skills(u)[8].name
			# 差 1 经验到 5 级时，只有首领战参战者会直升 6 级。
			var expected_level := 6 if mode == "boss" and i in state.used else 5
			_check(u.stage==0 and u.name==Forms.title(u.id,0), "解锁时沿用初形 " + mode + u.id)
			_check(u.level == expected_level and u.moves == [0,1,2,3] and j.unlock_report.contains(u.name+"「"+name+"」"),
					"跨级仍解锁并保留四槽 " + mode + name)
		state = {"teams":[j.party.duplicate(true), [Species.make("lamp", 1)]], "outcome":"escaped", "wild":true}
		j.finish(state)
		_check(j.unlock_report.is_empty() and j.last_report.is_empty(), "下一场不残留 " + mode)
		state.outcome = "won"
		j.finish(state)
		_check(j.unlock_report.is_empty(), "过五级后不再提示 " + mode)
	# 距 10 级还差 50 点。首领战中参战者得 64，后备得 32。
	var team := Journey.new()
	for id in ["crag", "oat", "ray", "spark"]: team.party.append(Species.make(id))
	for lv in range(5, 10): threshold += Growth.needed(lv)
	for u in team.party: Growth.award(u, threshold - 50)
	var used := [0,2,5]
	team.finish_boss({"teams":[team.party.duplicate(true), [Species.make("reed", 1)]],
			"used":used, "outcome":"won", "boss":true})
	_check(team.evolutions.size() == 3 and team.unlock_report.is_empty(), "只有跨 10 级的参战者进化，不重发专属技")
	for i in team.party.size():
		var member: Dictionary = team.party[i]
		var stage := int(i in used)
		_check(member.level == 9 + stage and member.stage == stage and member.name == Forms.title(member.id,stage),
				"结算后按参战顺序更新形态 " + member.id)
		if stage:
			_check(team.evolutions[used.find(i)] == {"id":member.id,"from":0,"to":1}, "进化队列顺序 " + member.id)
	return true


# 复用图鉴实际绘制路径，按引擎选择的字体测量每个标签。
class Probe extends "res://ui/field_guide.gd":
	var labels: Array[String] = []
	var bounds: Array[Rect2] = []
	var collisions: Array[String] = []

	func _draw() -> void:
		labels.clear()
		bounds.clear()
		collisions.clear()
		super()

	func caption(value: String, center: Vector2, size_px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		if not face: face = heavy
		var extent := face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px)
		var box := Rect2(center - extent / 2, extent).grow(stroke)
		if not VIEW.encloses(box): collisions.append("出界 " + value)
		for i in bounds.size():
			if box.intersects(bounds[i]): collisions.append(labels[i] + " / " + value)
		bounds.append(box)
		labels.append(value)
		super(value, center, size_px, color, face, stroke, outline)


func _frame(g: Probe) -> void:
	g.queue_redraw()
	await process_frame
	await process_frame
	_check(not g.labels.is_empty() and g.collisions.is_empty(), "已绘制且文字无重叠 " + str(g.collisions))


func _key(g: Probe, code: Key, echo := false, down := true) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = down
	key.echo = echo
	g.handle_input(key)


func _click(g: Probe, at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.position = at
	mouse.button_index = button
	mouse.pressed = true
	g.handle_input(mouse)


func _guide() -> bool:
	var g := Probe.new()
	root.add_child(g)
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.closed.connect(func():closed_count += 1)
	var j = _read()
	g.browse(j)
	await _frame(g)
	var ids := ORIGINAL + ["ember","tide"]
	for n in range(1,51):
		var family := "ex%02d" % n
		if family not in ORIGINAL: ids.append(family)
	_check(ids.size() == 58 and ids.back() == "ex49", "原 58 族编号不变")
	for n in range(1,11): ids.append("bay%02d" % n)
	_check(ids.size() == 68 and ids.back() == "bay10", "保留遗湾十族编号")
	for n in range(1,21): ids.append("sky%02d" % n)
	_check(Species.WILD.slice(0,88) == ids and ids.size() == 88, "保留旧编号并追加浮空群岛二十族")
	for n in range(1,13): ids.append("bud%02d" % n)
	_check(Species.WILD.slice(0,100) == ids and ids.size()==100,"原 88 族后追加十二族")
	for n in range(1,21): ids.append("sun%02d" % n)
	_check(Species.WILD==ids and ids.size()==120 and Habitats.TALES==ids.slice(114),"原 100 族后追加沙海十四族和列传六族")
	_check(g.seen == LOANS and g.owned.is_empty() and g.unit.id == "ember" and g.labels.has("借用中"), "开局定位首只借用伙伴")
	g._select(0)
	await _frame(g)
	_check(g.labels.count("未见") == 6 and g.skills.is_empty() and not g.labels.has("苇笛鹭"), "初次未见不泄露精灵与技能")
	_check(g.labels.has("滨海草原 · 风车高坡") and g.labels.has("海岸森林 · 竹篱溪岸") and g.labels.has("退潮石滩"), "寻找栖息地和实际地貌")
	for id in Species.WILD:
		await _frame(g)
		if LOANS.has(id):
			_check(g.unit.id == id and g.labels.has("借用中") and g.skills.size() == 10, "借用伙伴可查招式 " + id)
		else:
			_check(g.unit.id == id and g.skills.is_empty() and g.labels.has(Guide.HINTS[id]), "未见专属线索 " + id)
		_key(g, KEY_S)
	_key(g, KEY_UP)
	_check(g.index == ids.size() - 1 and g.page == 22 and g.unit.id == "sun20", "目录跨二十三页环绕")
	_click(g, Vector2.ZERO, MOUSE_BUTTON_WHEEL_DOWN)
	_check(g.index == 0 and g.page == 0, "鼠标滚轮翻页")
	j.discover("lamp")
	j.storage = [Species.make("oat")]
	g.browse(j)
	await _frame(g)
	_check(g.index == 2 and g.labels.has("已见") and g.labels.has("已获") and g.labels.has("未见"), "首次定位已见，保留三种状态")
	_key(g, KEY_4)
	await _frame(g)
	_check(g.unit.id == "oat" and g.labels.has("已获得") and g.labels.has("盐穗牛"), "仓库成员自动标为已获")
	for id in Species.WILD: j.discover(id)
	var original: Array = j.party.duplicate(true)
	var original_box: Array = j.storage.duplicate(true)
	var sightings: Dictionary = j.seen.duplicate()
	seed(3715)
	var next := randi()
	seed(3715)
	g.browse(j)
	var page := 0
	var start := 0
	var sizes := [6,5,5,5,6,6,5,5,5,5,5,5,5,5,5,5,5,6,6,5,5,4,6]
	for i in Species.WILD.size():
		if i - start == sizes[page]:
			_click(g, Guide.NEXT.get_center())
			page += 1
			start = i
		_click(g, g._card(i - start).get_center())
		var id: String = Species.WILD[i]
		var region: String = Habitats.ZONES[Habitats.zone(id)]
		var places := [Habitats.route(id)]
		var maps := Guide.NESTS.merged(preload("res://world/bay/layout.gd").NESTS)
		maps.merge(preload("res://world/sky/layout.gd").NESTS)
		maps.merge(preload("res://world/amber/layout.gd").NESTS)
		for area in maps:
			if area!=places[0] and id in maps[area]: places.append(area)
		_check(g.page == page and g.index == i and g._page_size() == sizes[page] and g.unit.id == id
				and g._region(id) == region, "栖息地与名录 " + id)
		_check(g.skills.size() == 10 and g.skill == 8 and g.skills[8].signature and g.skills[8].level == 5, "专属技能默认选中 " + id)
		await _frame(g)
		_check(g.labels.has(g.unit.name) and g.labels.has(g.skills[8].info) and g.labels.has("列传限定" if id in Habitats.TALES else region)
				and g._habitats(id) == places, "物种详情及实际栖息地 " + id)
		for p in places.size():
			var place:String=places[p]
			var location:String=Habitats.ZONES[place]
			var habitat:=place
			if Habitats.zone(id) in Habitats.PARENT:
				habitat=Habitats.zone(id)
				location += "  ›  " + region
			var spot:=Habitats.spot_in(id,habitat)
			_check(spot!="" and habitat in Habitats.zones(id),"名录和实际地图一致 "+id+habitat)
			location += " · " + spot
			_check(g.labels.has(location), "栖息地按钮 " + id + location)
			if places.size()==2: _check(g.labels.has("主" if p==0 else "次"),"主次标注 "+id)
		var bio := ""
		var lines := 0
		for line in g.bounds.size():
			var box := g.bounds[line]
			if box.get_center().x == 999 and box.get_center().y in [222.0, 252.0]:
				_check(Rect2(787, 200, 424, 76).encloses(box), "物种介绍未触及立绘或边框 " + id)
				bio += g.labels[line]
				lines += 1
		var expected_bio:String=Species.DATA[id][6]
		if places[0] in ["magnet","rail"]: expected_bio=Guide.Ecology.FIELD_NOTES[places[0]][id]
		_check(lines == 2 and bio == expected_bio, "两行介绍原文完整 " + id)
		_check(g.skills[9].advanced and g.skills[9].level == 25, "高阶技能追加到第十招 " + id)
		for slot in 10:
			_click(g, g._chip(slot).get_center())
			_check(g.skill == slot, "点选招式 %s %d" % [id, slot])
			await _frame(g)
		_key(g, KEY_D)
		_check(g.skill == 0, "招式环绕 " + id)
		_key(g, KEY_A)
		_check(g.skill == 9, "向左环绕到高阶技能 " + id)
		_key(g, KEY_A)
		_key(g, KEY_R)
		await _frame(g)
		var next_stage := mini(1,Forms.count_for(id)-1)
		var label := "列传觉醒" if id in ["sun15","sun19"] else ("单一形态" if not next_stage else "Lv.%d" % Forms.threshold(id,0))
		_check(g.stage == next_stage and g.unit.art == Forms.art(id,next_stage) and g.labels.has(Forms.title(id,next_stage))
				and g.labels.has(label) and not g.labels.has("Lv.0"), "切换形态后显示名称及进化条件 " + id)
		_key(g, KEY_TAB)
		_check(g.chart and Guide.TYPES[g.attack] == g.unit.element, "专属跳转克制表 " + id)
		_click(g, Guide.BOOK.get_center())
		_check(not g.chart and g.unit.id == id and g.skill == 8 and g.page == page and g.stage == next_stage, "点回目录保留选中项 " + id)
		_click(g, g._form_box(0).get_center())
		_check(g.stage == 0 and g.unit.art == Forms.art(id,0), "点击回到初形 " + id)
	_check(randi() == next and j.party == original and j.storage == original_box and j.seen == sightings
			and j.seen.size() == 120 and j.evolutions.is_empty(), "查阅不修改队伍、仓库、进化记录或消耗随机数")
	_key(g, KEY_E)
	_key(g, KEY_2)
	_click(g, g._chip(5).get_center())
	_click(g, Guide.TABLE.get_center())
	_check(g.chart and g.page == 0 and g.unit.id == "crag" and g.skills[5].name == "潮钳"
			and Guide.TYPES[g.attack] == "水", "砾堡蟹潮钳按水招查表")
	await _frame(g)
	_check(g.labels.count("×1.5") == 14 and g.labels.count("×0.75") == 12 and g.labels.count("×1") == 74, "百格倍率分布")
	var strong := ["木、冰","火、土","水、土","水、风","风","木","火、雷","暗","光","—"]
	var weak := ["水、土","木、雷","火、风","土","火","雷、冰","水、木","—","—","—"]
	for row in 10:
		for col in 10:
			var atk: String = Guide.TYPES[row]
			var target: String = Guide.TYPES[col]
			var expected := 1.5 if strong[row].contains(target) else (0.75 if weak[row].contains(target) else 1.0)
			_click(g, g._cell(row, col).get_center())
			_check(g.attack == row and g.defense == col and Duel.multiplier(atk, target) == expected, "实际倍率 " + atk + target)
		_check(g._against(Guide.TYPES[row], 1.5) == strong[row] and g._against(Guide.TYPES[row], 0.75) == weak[row],
				"进攻摘要 " + Guide.TYPES[row])
		await _frame(g)
	_key(g, KEY_DOWN)
	_key(g, KEY_RIGHT)
	_check(g.attack == 0 and g.defense == 0, "属性环绕")
	var motion := InputEventMouseMotion.new()
	motion.position = g._cell(3, 6).get_center()
	g.handle_input(motion)
	await _frame(g)
	_check(g.labels.has("抵抗   ×0.75") and g._against("土", 1.5, true) == "水、木", "鼠标悬停雷打土，防守摘要")
	_key(g, KEY_ENTER)
	_check(not g.chart, "回车返回图鉴")
	_key(g, KEY_F, true)
	_key(g, KEY_F, false, false)
	_check(closed_count == 0, "忽略长按和释放")
	_key(g, KEY_F)
	_key(g, KEY_ESCAPE)
	_click(g, Guide.BACK.get_center())
	_click(g, Vector2.ZERO, MOUSE_BUTTON_RIGHT)
	_check(closed_count == 4, "键鼠各入口均触发关闭")
	g.queue_free()
	await process_frame
	return true
