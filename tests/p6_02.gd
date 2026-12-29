extends SceneTree
## 用隔离的地图实例与内存状态模拟 00 的 Enter 和 04 的结算，不创建用户存档。
const Explorer := preload("res://core/explorer.gd")
const Route := preload("res://world/route.gd")
const Meadow := preload("res://world/meadow.gd")
const Vault := preload("res://world/vault.gd")
const Habitats := preload("res://core/habitats.gd")
# 保留逐图顺序快照，另对照实际 NESTS 和主次栖地，避免两张表一起漏族。
const GROUPS := {
	"meadow": ["reed", "crag", "lamp", "oat", "ray", "spark", "ex01", "ex14", "ex16", "ex29", "ex50",
			"ember", "ex02", "ex17", "ex37", "ex35", "ex39"],
	"shore": ["crag", "ray", "spark", "ex06", "ex07", "ex10", "ex25", "ex31",
			"tide", "ex08", "ex19", "ex03", "ex21"],
	"forest": ["oat", "reed", "lamp", "ex11", "ex18", "ex26", "ex38", "ex42",
			"ex04", "ex30", "ex13", "ex12", "ex15", "ex32", "ex41"],
	"magnet": ["ex20", "ex33", "ex34", "ex19", "ex09", "ex48", "ex22", "ex25", "ex39", "ex31", "ex08"],
	"rail": ["ex16", "ex28", "ex49", "ex17", "ex46", "ex05", "ex29", "ex47", "ex37", "ex02", "ex50"],
}
const DT := 1.0 / 60.0
const HUB := Vector2(402, 485)
const BELLS := {
	"bell_a": [Vector2(375, 400), Vector2(359, 363), Vector2(305, 318), Vault.POINTS.bell_a],
	"bell_b": [Vector2(371, 574), Vector2(348, 614), Vector2(306, 664), Vector2(306, 724),
		Vector2(353, 750), Vector2(353, 824), Vault.POINTS.bell_b],
}
var ex := Explorer.new()
var checks := 0
var failures := 0
var state := {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures < 24: push_error(label)


func _visit(at: Vector2) -> void:
	ex.visit_zone("vault", at, {}, true, state)
	_check(ex.current_zone == "vault" and is_same(ex.town.vault_state, state), "使用当前副本进度")
	_check(ex.town.positions.is_empty() and ex.town.hidden_for.is_empty(), "不产生野战")


func _walk(target: Vector2) -> void:
	var start := ex.player.position
	var legal := true
	for frame in 600:
		var old := ex.player.position
		var offset := target - old
		if offset.length() < 0.01: break
		ex._advance(offset, minf(DT, offset.length() / Explorer.MOVE_SPEED))
		if not ex._can_stand(ex.player.position) or old.distance_to(ex.player.position) > 2.802 or old == ex.player.position:
			legal = false
			break
		if ex.town.advance(DT, ex.player.position, true) != "":
			legal = false
			break
	_check(legal and ex.player.position.distance_to(target) < 0.01,
		"实走 %s → %s，实际 %s" % [start, target, ex.player.position])
	ex._advance(Vector2.ZERO, DT)


func _interact(id: String) -> void:
	var at := ex.player.position
	_check(ex.town.interaction(at) == id, "交互 " + id)
	state[id] = true
	_check(ex.town.advance(DT, at, true).is_empty(), "副本无自动战斗")
	_check(ex.town.interaction(at) == ("boss" if id == "boss" else ""), "仅首领可重复 " + id)
	_check(ex._can_stand(at), "机关不会夹住主角 " + id)
	await process_frame


func _excursion(path: Array, id: String) -> void:
	var start := ex.player.position
	for at in path: _walk(at)
	await _interact(id)
	for i in range(path.size() - 2, -1, -1): _walk(path[i])
	_walk(start)


func _reachability(at: Vector2, step: int) -> Dictionary:
	var origin := at.snapped(Vector2.ONE * step)
	var queue := [origin]
	var visited := {origin:true}
	var index := 0
	while index < queue.size():
		var p: Vector2 = queue[index]
		index += 1
		for d in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
			var next: Vector2 = p + d * step
			if visited.has(next) or not ex._can_stand(next): continue
			visited[next] = true
			queue.append(next)
	return visited


func _vault_masks() -> void:
	for mask in 8:
		state = {"bell_a":bool(mask & 1), "bell_b":bool(mask & 2),
			"elite": bool(mask & 4), "hidden":false, "boss":false}
		var copy := state.duplicate()
		_visit(Route.VAULT_WEST)
		var land := ex.town
		var options := _reachability(Route.VAULT_WEST, 8)
		for id in Vault.POINTS:
			var at: Vector2 = Vault.POINTS[id]
			var unlocked: bool = (id != "boss" or mask == 7) and (id != "hidden" or (mask & 3) == 3)
			_check(ex._can_stand(at) == unlocked and options.has(at.snapped(Vector2(8, 8))) == unlocked,
				"状态 %d 真实通路 %s" % [mask, id])
			var expected: String = id if unlocked and not state[id] else ""
			_check(land.interaction(at) == expected, "状态 %d 交互 %s" % [mask, id])
			_check(land.interaction(at - Vector2(74, 0)) == expected, "交互边缘 " + id)
			_check(land.interaction(at - Vector2(74.1, 0)) == "", "交互范围外 " + id)
			_check(land.area_at(at).length() <= 5, "区域名 " + id)
		_check(land.landmarks().size() == 4, "地图不泄露未开的宝箱")
		_check(options.has(Route.gates("vault")[0].pos.snapped(Vector2(8,8))), "可回森林")
		_check(land.ground_texture.get_size() == Vector2(1536, 1024), "正式遗窟底图")
		_check(not Geometry2D.triangulate_polygon(land._hub.points).is_empty(), "岔路轮廓")
		_check(land._fixtures.elite._sprite == Meadow.Roster.texture("ex31"), "精英使用终形")
		_check(land._fixtures.boss._sprite != null and land._fixtures.boss._sprite == Meadow.Roster.texture("warden"), "巨龟贴图")
		for at in [Vector2(441, 191), Vector2(425, 676), Vector2(842, 523),
				Vector2(902, 450), Vector2(927, 723), Vector2(756, 532), Vector2(1174, 801),
				Vault.BASE.bell_a, Vault.BASE.bell_b, Vault.BASE.boss, Vault.BASE.hidden]:
			_check(not land.can_walk(at), "水面或实体 " + str(at))
		var stop := 1536 if mask == 7 else (663 if not state.elite else (791 if not state.bell_a else 906))
		for y in [471, 485, 499]:
			_visit(Vector2(572, y))
			ex._advance(Vector2.RIGHT, 3.0)
			var x := ex.player.position.x
			_check((x > 1040 if mask == 7 else x < stop and x > stop - 9), "封印阻挡 %d %s" % [mask, ex.player.position])
		_visit(Vault.POINTS.boss)
		_check(ex.player.position == (Vault.POINTS.boss if mask == 7 else Route.VAULT_WEST), "旧落点安全回退")
		_check(state == copy, "地图只读进度")
		await process_frame


func _tour(first_elite: bool) -> void:
	state = {"bell_a":false, "bell_b":false, "elite":false, "boss":false, "hidden":false}
	ex.visit_zone("forest", Route.GARDEN, {}, true)
	_check(ex.player.position == Route.GARDEN, "由开放花径入场")
	_visit(Route.VAULT_WEST)
	_walk(HUB)
	if first_elite: await _excursion([Vault.POINTS.elite], "elite")
	var order := ["bell_b", "bell_a"] if first_elite else ["bell_a", "bell_b"]
	for id in order:
		await _excursion(BELLS[id], id)
		_check(not ex._can_stand(Vault.POINTS.hidden) if id == order[0] else ex._can_stand(Vault.POINTS.hidden), "双钟唤醒浮石")
	# 离开、读档和重新入场均不得改变机关引用。
	var before := state.duplicate()
	ex.visit_zone("forest", Route.GARDEN, {}, true)
	_visit(HUB)
	_check(ex.player.position == HUB and state == before, "重返副本")
	await _excursion([Vector2(492, 560), Vector2(526, 620), Vector2(526, 744), Vault.POINTS.hidden], "hidden")
	_check(ex.town.landmarks().size() == 5, "宝箱位置已记录")
	if not first_elite: await _excursion([Vault.POINTS.elite], "elite")
	_walk(Vector2(1162, 485))
	_walk(Vault.POINTS.boss)
	await _interact("boss")
	_walk(Vector2(1162, 485))
	var exit_gate: Dictionary = Route.gates("vault")[0]
	_walk(exit_gate.pos)
	ex.visit_zone(exit_gate.to, exit_gate.arrival, {}, true)
	_check(ex.current_zone == "forest" and ex.player.position == exit_gate.arrival, "回到森林")
	_check(ex.player.position.distance_to(Route.GARDEN) > 89, "不立即重返副本")
	_visit(Vault.POINTS.boss)
	_check(ex.town.interaction(ex.player.position) == "boss", "通关再战")
	ex.visit_zone("vault", Vault.POINTS.boss, {}, true)
	_check(ex.player.position == Route.VAULT_WEST, "新进度不复用旧开关")


func _keyboard_route() -> void:
	# 限定四个按键方向，单帧 2.8 像素，按脚底进入交互范围即可确认。
	state = {}
	_visit(Route.VAULT_WEST)
	for leg in [
		[Vector2.RIGHT, 72], [Vector2.UP, 46], [Vector2.LEFT, 23], [Vector2.UP, 46, "bell_a"],
		[Vector2.DOWN, 46], [Vector2.RIGHT, 23], [Vector2.DOWN, 92],
		[Vector2.LEFT, 21], [Vector2.DOWN, 46, "bell_b"],
		[Vector2.UP, 46], [Vector2.RIGHT, 21], [Vector2.UP, 22],
		[Vector2.RIGHT, 40], [Vector2.DOWN, 26], [Vector2.RIGHT, 14],
		[Vector2.DOWN, 41], [Vector2.RIGHT, 90, "hidden"],
		[Vector2.LEFT, 90], [Vector2.UP, 41], [Vector2.LEFT, 14], [Vector2.UP, 50],
		[Vector2.RIGHT, 52, "elite"], [Vector2.RIGHT, 205, "boss"],
		[Vector2.LEFT, 400],
	]:
		for i in leg[1]:
			ex._advance(leg[0], DT)
			ex.town.advance(DT, ex.player.position, true)
		_check(ex._can_stand(ex.player.position), "方向键落点 " + str(ex.player.position))
		if leg.size() > 2: await _interact(leg[2])
	_check(ex.player.position.distance_to(Route.gates("vault")[0].pos) < 25, "按键原路回门 " + str(ex.player.position))


func _wilds() -> void:
	var unique := {}
	var locations := 0
	for zone in GROUPS:
		var timers := {}
		var gates:=Route.gates(zone)
		if gates.is_empty(): ex.visit_zone(zone,Vector2.ZERO,timers,false)
		var origin: Vector2 = ex.town.sites.west if gates.is_empty() else gates[0].pos
		ex.visit_zone(zone, origin, timers, false)
		var land := ex.town
		var options := _reachability(origin, 8)
		var ids: Array = land.positions.keys()
		locations += ids.size()
		var members:=Habitats.members(zone)
		_check(ids == GROUPS[zone] and ids == land.NESTS.keys() and ids.size()==members.size()
				and land.positions.has_all(members), "主栖息地与跨区次栖息地顺序 " + zone)
		var sites: Array = land.landmarks().filter(func(s): return s.has("species"))
		_check(sites.size() == ids.size(), "图鉴定位 " + zone)
		for i in ids.size():
			var id: String = ids[i]
			var at: Vector2 = land.NESTS[id]
			unique[id] = true
			_check(sites[i].species == id and sites[i].pos == at and sites[i].title == Meadow.Species.DATA[id][0], "名称与地图位置 " + id)
			_check(options.has(at.snapped(Vector2(8, 8))) and ex._can_stand(at), "可达栖息地 " + id + str(at))
			_check(Meadow.SIZES.has(id) and Meadow.field_texture(id) != null and
				Meadow.field_texture(id) == Meadow.Roster.texture(id + "_0" if id.begins_with("ex") else id), "野外仅初形 " + id)
			var traced:=Habitats.trace_in(id,zone)
			_check(zone in Habitats.zones(id) and land.area_at(at)==Habitats.spot_in(id,zone)
					and land._traces.spots.has(id)==traced,zone+" 图鉴地貌与观察方式 "+id)
			if traced:
				var premature := false
				for tick in 59:
					if land.advance(DT, at, true) != "" or land.is_present(id): premature = true
				_check(not premature, "未停足一秒不能接触 " + id)
				for tick in 2: land.advance(DT, at, false)
			else:
				land.positions[id] = at
			var contact: Vector2 = land.positions[id]
			_check(land.is_present(id) and ex._can_stand(contact) and land.advance(DT, contact, false) == ""
					and land.advance(DT, contact, true) == id, "遇敌 " + id)
			timers[id] = 0.2
			_check(land.advance(0.5, at, true) == "" and timers.has(id), "脚下不刷新 " + id)
			land.advance(DT, origin, false)
			_check(not timers.has(id) and land.is_present(id) != traced, "刷新为常驻个体或痕迹 " + id)
		var spans := {}
		for tick in 540:
			var feet := Vector2(768 + 514 * sin(tick * 0.023), 480 + 298 * cos(tick * 0.039))
			land.advance(DT, feet, false)
			for id in ids:
				var at: Vector2 = land.positions[id]
				var distance := at.distance_to(land.NESTS[id])
				spans[id] = maxf(spans.get(id, 0), distance)
				_check(ex._can_stand(at) and distance <= 105, "生态活动边界 " + id)
		for id in ids:
			if Habitats.trace_in(id,zone):
				_check(spans[id] == 0 and not land.is_present(id), "经过痕迹不触发 " + id)
			else:
				_check(spans[id] > 12, "活动 " + id)
		print(zone, " ", ids.size(), " habitats, range ", spans)
		await process_frame
	_check(locations == 67 and unique.size() == 50 and Meadow.Species.WILD.size() == 120
			and Meadow.Species.WILD.all(func(id): return unique.has(id) == (id not in Habitats.TALES and Habitats.zones(id).any(func(z): return z in GROUPS))),
			"五张野图共 50 族 67 个点，隐藏区、遗湾、浮空、沙海与列传另计")


func _run() -> void:
	root.add_child(ex)
	ex.set_physics_process(false)
	ex.start("a1")
	await _wilds()
	await _vault_masks()
	for hero in ["a1", "c2"]:
		ex.start(hero)
		await _tour(hero == "c2")
		await _keyboard_route()
	ex.free()
	print("P6-02: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
