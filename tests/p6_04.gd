extends SceneTree
## 只用本进程专属的旅行档，不启动游戏入口或读写验收标记。

const Journey = preload("res://core/journey.gd")
const Forms = preload("res://core/forms.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Duel = preload("res://battle/duel.gd")
const Route = preload("res://world/route.gd")
const Roster = preload("res://art/duel/roster.gd")
const Guide = preload("res://ui/field_guide.gd")
const Habitats = preload("res://core/habitats.gd")
const TWO_STAGE := ["ex03","ex07","ex15","ex17","ex25","ex27","ex34","ex39","ex41","ex50"]
const EXTENSIONS := ["", ".tmp", ".bak", ".p3.bak", ".p4.bak", ".p5.bak"]
var path := "user://journey-test-06-04-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
var checks := 0
var failures := 0
var closed_count := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(604)
	for suffix in EXTENSIONS:
		if FileAccess.file_exists(path + suffix):
			quit(1)
			return
	for test: Callable in [_legacy, _broken, _items, _forms, _rewards, _vault, _guide]:
		if await test.call() != true:
			failures += 1
			printerr("未执行完 ", test.get_method())
		for suffix in EXTENSIONS:
			if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(path + suffix)
	print("P6_04 checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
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
	unit.loan = false
	unit.level = level
	unit.iv = [1, 0, 3, 2, 1, 0]
	unit["trait"] = {"name":"强力"}
	Growth.ensure(unit)
	return unit


func _old(version: int) -> Dictionary:
	var data := {"version":version, "x":345.25, "y":411, "hero":"c2", "wide":true, "meadow":true,
		"party":[["ember",71],["reed",0]], "storage":[["ray",21]], "cooldowns":{"crag":12.5}}
	if version == 1: return data
	data.boss_won = true
	var high := {"id":"ember","level":20,"iv":[1,0,3,2,1,0],"trait":"强力","hp":207,
		"points":[2,1,0,0,0,0],"xp":0,"moves":[4,5,6,7]}
	var reserve := high.duplicate(true)
	reserve.merge({"id":"reed", "hp":0}, true)
	var stored := high.duplicate(true)
	stored.merge({"id":"ray","level":10,"hp":21,"moves":[4,1,2,3]}, true)
	data.party = [high, reserve]
	data.storage = [stored]
	if version == 2: return data
	data.party[0].moves = [4,5,8,7]
	data.zone = "forest"
	data.trainer_won = true
	data.seen = {"lamp":true}
	data.cooldowns = {"town":{}, "meadow":{"crag":12.5}, "shore":{"spark":61.25}, "forest":{"lamp":44.0}}
	return data


func _legacy() -> bool:
	var originals := {}
	for v in [1,2,3]:
		var data := _old(v)
		var text := JSON.stringify(data)
		_write(text)
		var j := _read()
		_check(j.loaded and j.hero == "c2" and j.wide and j.feet == Vector2(345.25,411), "V%d 主角及位置" % v)
		_check(j.bag == Journey.START_BAG and j.vault == Journey.INITIAL_VAULT, "迁移赠送一次")
		_check(j.boss_won == (v >= 2) and j.trainer_won == (v >= 3), "保留旧首胜")
		_check(j.seen.has("reed") and j.seen.has("ray") and j.party[1].hp == 0, "已获及倒下队员")
		if v >= 2:
			_check(j.party[0].stage == 2 and j.storage[0].stage == 1 and j.evolutions.size() == 5, "旧队伍及仓库递进")
			_check(j.party[0].moves == data.party[0].moves and j.party[0].hp == 207 and j.storage[0].hp == 21,
					"旧配招和生命值")
			_check(j.party[0].iv == data.party[0].iv and j.party[0].points == data.party[0].points, "成长不重置")
		if v == 3:
			_check(j.zone == "forest" and j.cooldowns.lamp == 44.0 and j.seen.has("lamp"), "森林稀有计时及已见")
			j.travel_to("shore")
			_check(j.cooldowns.spark == 61.25, "石滩稀有计时")
			j.travel_to("meadow")
		_check(j.cooldowns.crag == 12.5, "草原计时")
		j.use_item("chest")
		_check(j.save() and FileAccess.get_file_as_string(path+".bak") == text, "备份旧原件")
		originals[".p%d.bak" % (v+2)] = text
		j.discover("ex01")
		_check(j.save(), "常规轮换")
		var copy := _read()
		_check(copy.loaded and copy.evolutions.is_empty() and copy.party == j.party and copy.storage == j.storage,
				"迁移后重启不重播进化")
		_check(copy.positions == j.positions and copy.positions[copy.zone] == copy.feet, "重启保留各分区位置")
		_check(copy.bag == j.bag and copy.bag.chest == 0 and copy.bag.crystal == 0, "重启不重复发初始物品")
		for suffix in originals:
			_check(FileAccess.get_file_as_string(path+suffix) == originals[suffix], "归档不随轮换改变 " + suffix)
	return true


func _broken() -> bool:
	var raw := JSON.stringify(_old(3))
	_write("{")
	_write(raw, ".bak")
	var j := _read()
	_check(j.loaded and j.error.contains("备用") and j.save(), "损坏主档从 V3 备用档升级")
	_check(FileAccess.get_file_as_string(path + ".p5.bak") == raw, "保留备用原件")
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(good.version == Journey.VERSION and not good.has("evolutions"), "当前存档不保存演出队列")
	_check(good.positions.forest == [345.25,411.0] and good.cooldowns.has_all(Journey.ZONES)
			and good.bag.size() == 4, "V3 迁移只补已知位置、全部冷却分区及原四种物品")
	for bad in [{"stage":-1}, {"stage":0.5}, {"stage":3}, {"id":"warden"}, {"id":"ex51"}, {"id":"ex49","loan":true}]:
		var data := good.duplicate(true)
		data.party[0].merge(bad, true)
		_write(JSON.stringify(data))
		_check(not j._load_file(path) and j.party[0].stage == 2, "拒绝错误物种或阶段 " + str(bad))
	for bad in [{"potion":-1}, {"crystal":true}, {"revive":0.3}, {"chest":"999"}, {"key":[] },
			{"tonic":-1}, {"group":true}, {"cleanse":0.5}, {"net":"1"}, {"lure":[] }]:
		var data := good.duplicate(true)
		data.bag.merge(bad, true)
		_write(JSON.stringify(data))
		_check(not j._load_file(path) and j.bag == Journey.START_BAG, "拒绝损坏背包 " + str(bad))
	for bad in [{"boss":true}, {"elite":1}, {"hidden":[]}, {"bell_b":null}]:
		var data := good.duplicate(true)
		data.vault.merge(bad, true)
		_write(JSON.stringify(data))
		_check(not j._load_file(path) and j.vault == Journey.INITIAL_VAULT, "拒绝损坏遗窟进度")
	_write("[]", ".bak")
	var last := FileAccess.get_file_as_string(path)
	var broken := _read()
	_check(not broken.loaded and not broken.save() and FileAccess.get_file_as_string(path) == last, "主备损坏不覆盖")
	return true


func _items() -> bool:
	var j := _read()
	var other := Journey.new()
	var initial := j.bag.duplicate()
	for attempt in [["potion",0], ["potion",-1], ["revive",0], ["revive",6], ["crystal",1], ["missing",0]]:
		_check(not j.use_item(attempt[0], attempt[1]).is_empty() and j.bag == initial, "无效目标不扣物品 " + str(attempt))
	j.use_item("chest")
	_check(j.bag.chest == 0 and j.bag.potion > initial.potion and j.bag.revive > initial.revive and j.bag.crystal == 0,
			"开箱只补充药品")
	_check(other.bag == initial, "各旅行档背包不共享")
	j.party[0].hp = 13
	j.party.append(_unit("reed"))
	j.party[2].hp = 0
	j.use_item("potion", 0)
	_check(j.party[0].hp == 63, "回血药回 50")
	j.use_item("potion", 0)
	_check(j.party[0].hp == j.party[0].max_hp, "生命上限")
	var count: int = j.bag.potion
	j.use_item("potion", 2)
	_check(j.party[2].hp == 0 and j.bag.potion == count, "回血药不复活")
	j.use_item("revive", 2)
	_check(j.party[2].hp == 43 and j.bag.revive == initial.revive, "奇数生命复活向上取整")
	j.bag.crystal = 1
	j.use_item("crystal", 0)
	_check(j.party[0].stage==0 and j.bag.crystal==1 and j.evolutions.is_empty(), "1 级不能提前进化")
	for lv in range(1, 8): Growth.award(j.party[0], Growth.needed(lv))
	j.use_item("crystal", 0)
	_check(j.party[0].level == 8 and j.party[0].stage == 1 and j.bag.crystal == 0, "潮晶提前一段")
	_check(j.evolutions == [{"id":"ember", "from":0, "to":1}], "进化事件格式")
	j.bag.crystal = 2
	j.use_item("crystal", 0)
	_check(j.party[0].stage==1 and j.bag.crystal==2, "8 级无法连进两段")
	for lv in range(8, 18): Growth.award(j.party[0], Growth.needed(lv))
	j.use_item("crystal", 0)
	j.use_item("crystal", 0)
	_check(j.party[0].level == 18 and j.party[0].stage == 2 and j.bag.crystal == 1 and j.evolutions.size() == 2, "满阶不消耗")
	for i in 300: j.bag["kind%d" % i] = i + 999999
	j.bag.chest = 9007199254740993
	_check(j.save(), "背包不设格数与堆叠上限")
	var copy := _read()
	_check(copy.loaded and copy.bag == j.bag and copy.bag.chest is int and copy.party == j.party, "大数量及材料进化持久化")
	for region in Journey.ZONES:
		copy.travel_to(region)
		copy.party[0].hp -= 1
		copy.use_item("chest")
		copy.use_item("potion", 0)
		_check(copy.party[0].hp == copy.party[0].max_hp and copy.zone == region, "跨区使用 " + region)
	return true


func _forms() -> bool:
	var j := _read()
	var total := 0
	for id in Species.WILD:
		var u := _unit(id, 3)
		u.hp = 0
		j.storage.append(u)
		j.collect_evolutions()
		_check(u.stage == 0, "未达等级 " + id)
		if id in ["sun15","sun16","sun18","sun19"]:
			u.level = 40
			Growth.ensure(u)
			j.collect_evolutions()
			_check(Forms.count_for(id)==(2 if id in ["sun15","sun19"] else 1) and u.stage==0 and u.hp==0 and j.evolutions.size()==total,"列传觉醒和单形态不随等级进化 "+id)
			continue
		var steps := 1 if id in TWO_STAGE else 2
		_check(Forms.count_for(id) == steps + 1, "形态数量 " + id)
		for i in steps:
			var goal := 10 if i == 0 else 20
			u.level = goal - 1
			j.collect_evolutions()
			_check(u.stage == i, "临界等级前不进化 " + id)
			u.level = goal
			j.collect_evolutions()
			total += 1
			_check(u.stage == i+1 and u.hp == 0 and u.name == Forms.title(id,i+1) and u.art == Forms.art(id,i+1),
					"按等级更名换图，不复活 " + id)
			_check(j.evolutions.back() == {"id":id,"from":i,"to":i+1}, "逐段排队 " + id)
		j.collect_evolutions()
		_check(j.evolutions.size() == total and u.moves == [0,1,2,3], "重复收集不重复演出 " + id)
	_check(total == 222 and j.storage.size() == 120, "120 族按等级进化共 222 次")
	_check(j.save() and _read().storage == j.storage and _read().evolutions.is_empty(), "全形态队伍存读")
	return true


func _rewards() -> bool:
	for kind in ["won", "caught", "escaped", "lost", "trainer", "boss"]:
		var j := Journey.new()
		j.travel_to("shore")
		var level := 9
		j.party[0] = _unit("tide",level)
		j.party[0].xp = Growth.needed(level) - 1
		var enemy := _unit("ex31",20)
		enemy.hp = 17
		for id in ["reed", "spark", "crag", "oat"]: j.party.append(_unit(id))
		if kind == "boss":
			j.party[1] = _unit("tide",4)
			j.party[1].xp = Growth.needed(4) - 1
		var start := j.bag.duplicate()
		var state := {"outcome":"won", "used":[0], "teams":[j.party.duplicate(true), [enemy]]}
		if kind == "trainer":
			enemy.hp = 0
			state.trainer = true
			j.finish_trainer(state)
		elif kind == "boss":
			state.boss = true
			j.finish_boss(state)
		else:
			state.wild = true
			state.outcome = kind
			j.finish(state)
		if kind in ["escaped", "lost"]:
			_check(j.bag == start and j.evolutions.is_empty(), "逃跑战败无掉落")
			continue
		_check(j.party[0].stage == 1 and j.evolutions[0].id == "tide", "结算自动进化 " + kind)
		if kind == "boss":
			_check(j.party[0].level == 10 and j.party[1].level == 5 and j.party[1].stage == 0
					and j.unlock_report.contains(j.party[1].name+"「贝心回潮」")
					and j.party[0].moves == [0,1,2,3] and j.party[1].moves == [0,1,2,3],
					"同时触发参战者进化和后备解锁，按个体提示名称且四槽不变")
		if kind == "caught":
			_check(j.bag.crystal == 0 and j.bag.chest == start.chest + 1 and j.storage[0].stage == 2 and j.evolutions.size() == 3,
					"满队捕获高等级精灵，入仓补齐形态并补给")
			_check(j.storage[0].hp == 17 and j.storage[0].iv == enemy.iv and enemy.stage == 0, "入仓保留生命、个体，战斗副本不变")
		elif kind == "won":
			_check(j.bag.potion == start.potion + 1, "击败获得补给")
		elif kind=="boss":
			start.crystal += 1
			_check(j.bag==start,"灯塔首胜只新增一块潮晶")
		else:
			_check(j.bag==start,"青岚不发野外掉落")
	return true


func _fight(j: Journey, kind: String) -> Dictionary:
	var duel := Duel.new()
	if not duel.start_vault(j.party, kind): return {}
	for step in 3000:
		if duel.outcome != "": return duel.snapshot()
		var side := duel.tick()
		if side < 0: continue
		if side == 1:
			duel.resolve(1, duel.choose_ai())
		else:
			var choices := duel.options(0)
			var best := 0
			for slot in [1,3]:
				if choices[slot].enabled and choices[slot].damage > choices[best].damage: best = slot
			duel.resolve(0, best)
	return {}


func _vault() -> bool:
	var j := _read()
	j.trainer_won = true
	_check(j.vault_action("hidden").is_empty() and not j.vault.hidden, "非遗窟不触发机关")
	j.travel_to("vault")
	j.feet = Vector2(200,300)
	var shared := j.vault
	var before: int = j.bag.chest
	j.vault_action("hidden")
	j.vault_action("hidden")
	_check(shared.hidden and j.bag.crystal==1 and j.bag.chest == before + 1, "隐藏宝箱只能拿一次")
	j.vault_action("bell_b")
	j.vault_action("bell_b")
	_check(shared.bell_b and not shared.bell_a and j.save(), "先敲第二钟，重复交互不关闭")
	var loaded := _read()
	_check(loaded.zone == "vault" and loaded.feet == j.feet and loaded.vault == shared, "遗窟存档恢复")
	j = loaded
	for u in j.party: u.hp = 1
	var loss := _fight(j, "elite")
	_check(loss.outcome == "lost" and j.finish_trainer(loss).is_empty(), "精英失败不进入青岚结算")
	_check(j.finish_vault(loss).contains("入口") and j.feet == Route.VAULT_WEST and j.zone == "vault",
			"落败回遗窟起点")
	_check(j.party.all(func(u):return u.hp == u.max_hp) and not j.vault.elite and j.vault.hidden and j.vault.bell_b,
			"落败恢复，机关及拾取进度保留")
	j.party = [_unit("ex10", 17), _unit("oat", 17), _unit("tide", 17), _unit("ex11",17)]
	j.collect_evolutions()
	j.heal()
	j.party[0].hp -= 10
	var won := _fight(j, "elite")
	_check(won.outcome == "won" and won.vault == "elite", "精英战实战获胜")
	_check(j.finish(won) == "" and j.finish_boss(won) == "" and j.finish_trainer(won) == "", "隔离野战、旧首领与青岚")
	var bad := won.duplicate(true)
	bad.vault = ""
	_check(j.finish_vault(bad) == "", "普通训练师不能触发副本结算")
	_check(j.finish_vault(won).contains("宝箱") and j.vault.elite and j.bag.chest == before + 2, "精英首胜发奖")
	_check(j.seen.has("ex31") and j.seen.has("ex42") and not j.collection().has("ex31"), "精英出场只记已见")
	_check(j.party[0].hp == won.teams[0][0].hp and j.party[0].hp < j.party[0].max_hp, "精英胜利保留战损")
	var after := j.party.duplicate(true)
	_check(j.finish_vault(won) == "" and j.party == after and j.bag.chest == before + 2, "精英重复结算无奖励")
	var final := _fight(j, "boss")
	_check(final.outcome == "won" and final.teams[1][0].id == "warden", "最终首领实战获胜")
	_check(j.finish_vault(final) == "" and not j.vault.boss, "机关未全开，不能提前结算")
	j.vault_action("bell_a")
	_check(j.finish_vault(final).contains("首次") and j.vault.boss and j.bag.crystal==2 and j.bag.chest == before + 4, "双钟与精英齐备，首领首胜")
	_check(not j.boss_won and j.trainer_won and not j.seen.has("warden") and j.save(), "新旧首领进度隔离")
	var reloaded := _read()
	_check(reloaded.vault == j.vault and reloaded.bag == j.bag and reloaded.party == j.party, "副本通关后重启")
	reloaded.heal()
	var again := _fight(reloaded, "boss")
	_check(reloaded.finish_vault(again).contains("再次") and reloaded.bag == j.bag, "复战无重复首胜奖")
	reloaded.vault_action("hidden")
	_check(reloaded.bag == j.bag, "重启后无法重复领箱")
	return true


class Probe extends "res://ui/field_guide.gd":
	var labels: Array[String] = []
	var bounds: Array[Rect2] = []
	var problems: Array[String] = []

	func _draw() -> void:
		labels.clear()
		bounds.clear()
		problems.clear()
		super()

	func caption(value: String, center: Vector2, size_px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		if not face: face = heavy
		var extent := face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px)
		var box := Rect2(center - extent * 0.5, extent).grow(stroke)
		if not VIEW.encloses(box): problems.append("出界 " + value)
		if center.x == 999 and center.y in [222.0, 252.0, 254.0] and box.size.x > 424:
			problems.append("介绍过宽 " + value)
		if center.x == 1062 and box.size.x > 306: problems.append("技能过宽 " + value)
		for i in bounds.size():
			if box.intersects(bounds[i]): problems.append(labels[i] + " / " + value)
		bounds.append(box)
		labels.append(value)
		super(value, center, size_px, color, face, stroke, outline)


func _frame(g: Probe) -> void:
	g.queue_redraw()
	await process_frame
	await process_frame
	_check(not g.labels.is_empty() and g.problems.is_empty(), "图鉴文字布局 " + g.unit.id + str(g.problems))


func _key(g: Probe, code: Key) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = code
	g.handle_input(e)


func _click(g: Probe, box: Rect2) -> void:
	var e := InputEventMouseButton.new()
	e.pressed = true
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = box.get_center()
	g.handle_input(e)


func _guide() -> bool:
	var g := Probe.new()
	root.add_child(g)
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.closed.connect(func(): closed_count += 1)
	var j := Journey.new()
	for zone in Journey.ZONES:
		j.travel_to(zone)
		g.browse(j)
		await _frame(g)
		_check(g.seen == {"ember":true,"tide":true} and g.owned.is_empty() and g.labels.has("已见  2 / 120")
				and g.labels.has("已获  0 / 120") and g.labels.has("借用中"), "跨区初始图鉴 " + zone)
		_key(g, KEY_F)
	_check(closed_count == Journey.ZONES.size(), "各地图关闭图鉴")
	var all := Habitats.IDS
	_check(Species.WILD == all and all.size() == 120 and Guide.STARTS == [0,6,11,16,21,27,33,38,43,48,53,58,63,68,73,78,83,88,94,100,105,110,114], "120 族与分页编号")
	g._select(0)
	for id in all:
		await _frame(g)
		var loan: bool = id in ["ember","tide"]
		if loan:
			_check(g.unit.id == id and g.skills.size() == 10 and g.labels.has("借用中"), "已见的借用伙伴 " + id)
		else:
			_check(g.unit.id == id and g.skills.is_empty() and g.labels.has(Guide.HINTS[id]), "未见线索 " + id)
		_key(g, KEY_R)
		_check(g.stage == int(loan), "只有已见的借用伙伴可查看进化图 " + id)
		_key(g, KEY_DOWN)
		j.discover(id)
	j.discover("ex51")
	j.discover("warden")
	j.storage = [_unit("ex10")]
	g.browse(j)
	_check(g.seen.size() == 120 and g.seen.has_all(all) and g.owned == {"ex10":true}, "只展示正式家族")
	_key(g, KEY_Q)
	_check(g.page == 22 and g.unit.id == "sun15", "向前翻页环绕")
	_click(g, Guide.NEXT)
	_check(g.page == 0 and g.unit.id == "reed", "鼠标翻页环绕")
	_key(g, KEY_E)
	_key(g, KEY_5)
	_check(g.unit.id == "ex50", "页内数字选项")
	_click(g, Guide.PREV)
	var rendered := 0
	seed(600004)
	var expected := randi()
	seed(600004)
	for page in Guide.STARTS.size():
		_check(g.page == page and g._page_size() == (6 if page in [0,4,5,17,18,22] else 4 if page==21 else 5), "每页数量")
		for row in g._page_size():
			_click(g, g._card(row))
			var id: String = all[Guide.STARTS[page]+row]
			var region: String = Habitats.ZONES[Habitats.zone(id)]
			_check(g.unit.id == id and g._region(id) == region and g.skill == 8, "名录编号及栖息地 " + id)
			var places := Habitats.zones(id)
			var routes := g._habitats(id)
			_check(places.size() in [1,2] and places.front() == Habitats.zone(id)
					and routes.size() == places.size(), "主次栖息地数量与顺序 " + id)
			for stage in Forms.count_for(id):
				_click(g, g._form_box(stage))
				await _frame(g)
				_check(g.stage == stage and g.unit.art == Forms.art(id, stage) and g.labels.has(Forms.title(id,stage)),
						"形态图名 " + id + str(stage))
				_check(g.labels.has("列传限定" if id in Habitats.TALES else region) and g.labels.has(g.skills[8].info), "分布和专属 " + id)
				if stage == 0:
					for i in places.size():
						var area: String = places[i]
						var route: String = Habitats.PARENT.get(area,area)
						var spot := Habitats.spot_in(id,area)
						var location := "%s · %s" % [Habitats.ZONES[area],spot]
						if route != area: location = Habitats.ZONES[route]+"  ›  "+location
						_check(routes[i] == route and not spot.is_empty() and g.labels.has(location),
								"栖息地入口和地貌 " + id + " " + area)
				var texture := Roster.texture(g.unit.art)
				_check(texture != null and texture.get_width() > 0 and texture.get_height() > 0, "图像存在 " + g.unit.art)
				rendered += 1
			_key(g, KEY_R)
			_check(g.stage == 0, "R 循环回初形 " + id)
			_check(g.skills.size() == 10 and g.skills[9].advanced and g.skills[9].level == 25, "十招含高阶 " + id)
			for n in 10:
				_click(g, g._chip(n))
				await _frame(g)
				_check(g.skill == n, "技能点选 " + id + str(n))
			_key(g, KEY_R)
			_key(g, KEY_TAB)
			_check(g.chart and Guide.TYPES[g.attack] == g.unit.element, "进入克制表 " + id)
			_click(g, Guide.BOOK)
			_check(g.stage == mini(1,Forms.count_for(id)-1) and g.index == all.find(id), "从克制表返回原形态")
		_key(g, KEY_PAGEDOWN)
	_check(rendered == 344 and g.page == 0 and j.storage[0].stage == 0 and j.evolutions.is_empty(), "344 种形态预览不改存档")
	_check(randi() == expected, "图鉴预览不重抽个体值")
	_key(g, KEY_TAB)
	await _frame(g)
	_check(g.labels.count("×1.5") == 14 and g.labels.count("×0.75") == 12 and g.labels.count("×1") == 74, "十属性矩阵回归")
	g.queue_free()
	await process_frame
	return true
