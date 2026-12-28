extends SceneTree
## 全程只创建探索器和独立的区内计时表，无需打开冒险或验收存档。
const Explorer := preload("res://core/explorer.gd")
const Route := preload("res://world/route.gd")
const Habitats := preload("res://core/habitats.gd")
const INVITE := Route.TRAINER + Vector2(-51, 27)
const SITES := ["town", "meadow", "shore", "forest"]
const SPECIES := {"shore": ["crag", "ray", "spark"], "forest": ["oat", "reed", "lamp"]}
const ADDED := {
	"shore": ["ex06", "ex07", "ex10", "ex25", "ex31"],
	"forest": ["ex11", "ex18", "ex26", "ex38", "ex42"],
}
const DT := 1.0 / 60.0
var ex := Explorer.new()
var timers := {"town": {}, "meadow": {}, "shore": {}, "forest": {}}
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		if failures < 15: push_error(label)
		failures += 1


func _visit(zone: String, at: Vector2, won := false) -> void:
	ex.visit_zone(zone, at, timers[zone], won)
	_check(ex.current_zone == zone and ex.town.visible and ex.player.position == at, "区域落点 " + zone + str(at))
	_check(ex._can_stand(at) and ex.camera.position == at.round(), "脚底和镜头 " + str(at))
	_check(ex._slide_side == Vector2.ZERO and ex._sprite.frame_coords.x == 0, "换图停止滑动")
	if zone != "town": _check(is_same(ex.town.hidden_for, timers[zone]), "刷新表引用 " + zone)


func _transfers() -> void:
	_check(Route.gates("town")[0].pos == Vector2(1457, 521), "原镇东门")
	_check(Route.gates("meadow")[0].pos == Vector2(51, 437), "原草原西门")
	for i in SITES.size():
		var zone: String = SITES[i]
		var gates := Route.gates(zone)
		_check(gates.size() == (1 if i in [0, 3] else 2), "邻接数 " + zone)
		for gate: Dictionary in gates:
			_visit(zone, gate.pos)
			var origin := ex.town
			var dest: String = gate.to
			_check(absi(SITES.find(dest) - i) == 1, "相邻区域 " + zone)
			_visit(dest, gate.arrival)
			_check(not origin.visible, "隐藏上一张地图")
			for other in Route.gates(dest):
				_check(other.pos.distance_to(gate.arrival) >= 55, "不会立刻回传 " + dest)
			if dest != "town":
				for id in ex.town.positions:
					var point: Vector2 = ex.town.positions[id]
					var gap := point.distance_to(gate.arrival)
					_check(gap > (150 if Habitats.trace(id) else 135), "落脚远离明雷或痕迹 %s/%s %.1f" % [dest,id,gap])
	ex.visit(true, Vector2(130, 440), timers.meadow)
	_check(ex.town == ex.coast and ex.current_zone == "meadow", "旧草原接口")
	ex.visit(false, Route.gates("meadow")[0].arrival, timers.town)
	_check(ex.town == ex.home and not ex.coast.visible, "旧城镇接口")


func _gate_lock() -> void:
	_visit("forest", INVITE)
	_check(not ex._can_stand(Route.TRAINER) and ex.player.position.distance_to(Route.TRAINER) <= 93, "能在青岚身旁发起邀战")
	_check(not ex._can_stand(Route.GARDEN), "首胜前花径关闭")
	ex.visit_zone("forest", Route.GARDEN, timers.forest, false)
	_check(ex.player.position == ex.town.spawn_position(), "不合法旧坐标回安全点")
	var forest := ex.town
	_visit("forest", INVITE, true)
	_check(ex.town == forest and ex._can_stand(Route.GARDEN), "同一地图就地解锁")
	_visit("forest", Route.GARDEN, true)
	_check(ex.town.area_at(Route.GARDEN) == "听潮花径", "花径位置")
	_visit("forest", INVITE)
	_check(not ex._can_stand(Route.GARDEN), "新进度不继承解锁")


func _habitats(zone: String) -> void:
	_visit(zone, Route.gates(zone)[0].pos)
	var world := ex.town
	var sites: Array = world.landmarks()
	var original: Array = SPECIES[zone] + ADDED[zone]
	var expected := original.duplicate()
	for id in Habitats.members(zone):
		if id not in original: expected.append(id)
	var ids: Array = world.positions.keys()
	_check(ids.slice(0, original.size()) == original, "保留原八处栖息地顺序 " + zone)
	_check(world.positions.has_all(expected) and ids.size() == expected.size()
			and sites.map(func(s): return s.get("species", "")) == ids, "栖息地无重复、遗漏或额外标记 " + zone)
	for spot: Dictionary in sites:
		var id: String = spot.species
		var nest: Vector2 = spot.pos
		_check(world.positions.has(id) and world.NESTS.get(id) == nest, "物种与栖息点一致 " + id)
		_check(ex._can_stand(nest) and world.area_at(nest).length() <= 5, "栖息地落脚 " + id)
		# 原三种与草原同种，保留各自的反应和跨区刷新检查。所有家族都参与下方活动范围检查。
		if id not in SPECIES[zone]: continue
		world.positions[id] = nest
		var near := nest + Vector2(64, 0)
		if not ex._can_stand(near): near = nest - Vector2(64, 0)
		_check(ex._can_stand(near), "有可接近的方向 " + id)
		_check(world.advance(DT, near, true).is_empty(), "远处不误触 " + id)
		var distance := near.distance_to(world.positions[id])
		_check(distance > 64 if id in ["ray", "reed"] else distance < 64, "避让或靠近 " + id)
		_check(world.advance(DT, world.positions[id], false).is_empty(), "保护时间内不触发 " + id)
		_check(world.advance(DT, world.positions[id], true) == id, "接触遇敌 " + id)
		timers[zone][id] = 0.1
		_check(world.advance(0.2, nest, true).is_empty() and timers[zone].has(id), "不在脚下刷新 " + id)
		_visit("meadow", Vector2(130, 440))
		_check(ex.coast.positions.has(id) and not ex.coast.hidden_for.has(id), "同种跨区独立 " + id)
		_visit(zone, Route.gates(zone)[0].pos)
		_check(ex.town == world and timers[zone].has(id), "再次进入保留局部计时")
		world.advance(DT, ex.player.position, true)
		_check(not timers[zone].has(id), "远离后重新出现 " + id)
	var spans := {}
	for tick in 720:
		var feet := Vector2(768 + 515 * sin(tick * 0.019), 495 + 215 * cos(tick * 0.027))
		world.advance(DT, feet, false)
		for spot: Dictionary in sites:
			var at: Vector2 = world.positions[spot.species]
			var d := at.distance_to(spot.pos)
			spans[spot.species] = maxf(spans.get(spot.species, 0.0), d)
			_check(ex._can_stand(at) and d <= 105, "活动区越界 " + spot.species + str(at))
	for id in spans:
		if Habitats.trace(id):
			_check(not world.is_present(id) and spans[id] == 0, "经过痕迹时没有个体漫游 " + id)
		else:
			_check(world.is_present(id) and spans[id] > 20, "个体可活动 " + id)
	print(zone, " radius=", spans)


func _walk(target: Vector2) -> void:
	var from := ex.player.position
	var legal := true
	for frame in 760:
		var old := ex.player.position
		var towards := target - old
		if towards.length() < 0.01: break
		ex._advance(towards, minf(DT, towards.length() / Explorer.MOVE_SPEED))
		if not ex._can_stand(ex.player.position) or old.distance_to(ex.player.position) > 2.802:
			legal = false
			break
		if old == ex.player.position: break
	_check(legal and ex.player.position.distance_to(target) < 0.01,
		"%s 由 %s 走到 %s，实际 %s" % [ex.current_zone, from, target, ex.player.position])
	ex._advance(Vector2.ZERO, DT)


func _there_and_back(points: Array) -> void:
	var start := ex.player.position
	for at in points: _walk(at)
	for i in range(points.size() - 2, -1, -1): _walk(points[i])
	_walk(start)


func _paths() -> void:
	# 每一段都调用正式控制器实走，只有到门口才切换区域。
	var east: Dictionary = Route.gates("town")[0]
	_visit("town", ex.home.spawn_position())
	var street := [Vector2(1020, 433), Vector2(1020, 376), Vector2(1143, 376),
		Vector2(1143, 531), Vector2(1321, 531), Vector2(1354, 494), Vector2(1394, 492)]
	for at in street: _walk(at)
	_walk(east.pos)
	_visit("meadow", east.arrival)
	east = Route.gates("meadow")[1]
	_walk(east.pos)
	_visit("shore", east.arrival)
	var shore := ex.town
	_there_and_back([Vector2(380, 512), shore.NESTS.crag])
	_there_and_back([Vector2(510, 512), Vector2(510, 815), Vector2(688, 817), Vector2(758, 805), shore.NESTS.ray])
	_there_and_back([Vector2(964, 512), shore.NESTS.spark, Vector2(935, 220),
		Vector2(726, 201), Vector2(711, 173), Vector2(652, 141), Vector2(580, 140)])
	east = Route.gates("shore")[1]
	_walk(east.pos)
	_visit("forest", east.arrival)
	var forest := ex.town
	_there_and_back([Vector2(480, 474), forest.NESTS.oat])
	_there_and_back([Vector2(758, 474), forest.NESTS.reed])
	_walk(INVITE)
	_check(ex.player.position.distance_to(Route.TRAINER) <= 93, "从主路走到邀战范围")
	_there_and_back([forest.NESTS.lamp])
	_walk(Vector2(1100, 472))
	ex._advance(Vector2.RIGHT, 1.4)
	var stop := ex.player.position
	_check(stop.x > 1160 and stop.x < forest.FLOWER_PATH.position.x, "未胜时无法撞开花径")
	_visit("forest", stop, true)
	_walk(Route.GARDEN)
	_walk(Route.gates("forest")[0].pos)
	for zone in ["forest", "shore", "meadow"]:
		var west: Dictionary = Route.gates(zone)[0]
		_visit(west.to, west.arrival, true)
		if west.to != "town": _walk(Route.gates(west.to)[0].pos)
	_check(ex.town == ex.home, "沿原路回镇")
	for i in range(street.size() - 2, -1, -1): _walk(street[i])
	_walk(ex.home.spawn_position())


func _slides() -> void:
	for trace in [
		["shore", Vector2(874, 251), Vector2.DOWN, 48, 89],
		["forest", Vector2(320, 538), Vector2.DOWN, 43, 74],
		["forest", Route.TRAINER + Vector2(-40, 0), Vector2.RIGHT, 32, 62],
		["forest", Route.TRAINER + Vector2(40, 0), Vector2.LEFT, 32, 62],
		["forest", Route.TRAINER + Vector2(-6, -42), Vector2.DOWN, 35, 66],
		["forest", Route.TRAINER + Vector2(6, -42), Vector2.DOWN, 35, 66],
	]:
		var start: Vector2 = trace[1]
		var dir: Vector2 = trace[2]
		_visit(trace[0], start)
		var lateral := 0.0
		var legal := true
		for tick in trace[3]:
			var before := ex.player.position
			ex._advance(dir, DT)
			var step := ex.player.position - before
			if not ex._can_stand(ex.player.position) or step.length() > 2.802 or step.length() < 0.01 or step.dot(dir) < -0.001:
				legal = false
			var side := dir.cross(ex.player.position - start)
			if absf(side) > absf(lateral): lateral = side
		var end := ex.player.position
		_check(legal and (end - start).dot(dir) > trace[4] and absf(lateral) > 5, "绕过石块或青岚 %s → %s" % [start, end])
		if dir == Vector2.DOWN and start.y == Route.TRAINER.y - 42:
			_check((start.x - Route.TRAINER.x) * (end.x - Route.TRAINER.x) > 0, "从青岚较近一侧通过")
	_visit("forest", Vector2(549, 478), true)
	ex._advance(Vector2.RIGHT, 130 * DT)
	_check(ex.player.position.distance_to(Route.TRAINER) <= 93 and ex.player.position.y == 478, "主路到邀战范围")
	ex._advance(Vector2.RIGHT, 163 * DT)
	_check(ex.player.position.distance_to(Route.GARDEN) < 66 and ex.player.position.y == 478, "主路一直向东进入花径")


func _contours() -> void:
	for zone in SPECIES:
		_visit(zone, Route.gates(zone)[0].pos, true)
		var world := ex.town
		_check(world.ground_texture.resource_path.ends_with("/%s.png" % zone), "正式底图 " + zone)
		_check(world.ground_texture.get_size() == Vector2(1536, 1024), "底图尺寸 " + zone)
		for shape in [world._ground] + world._blocks:
			_check(not Geometry2D.triangulate_polygon(shape.points).is_empty(), "轮廓交叉 " + str(shape.points[0]))
		for x in range(0, 1536, 4):
			_check(not world.can_walk(Vector2(x, 889)), "不能进入南侧海洋")
		var blocked := [Vector2(517, 241), Vector2(1298, 302), Vector2(982, 713),
			Vector2(252, 730), Vector2(668, 351), Vector2(409, 53)]
		if zone == "forest":
			blocked = [Vector2(321, 582), Vector2(279, 263), Vector2(1187, 386),
				Vector2(493, 124), Vector2(741, 751), Vector2(1108, 297)]
			_check(world._ranger.resource_path.ends_with("/ranger.png"), "青岚图像")
		for at in blocked:
			_check(not world.can_walk(at), zone + " 岩石、树根、潮池 " + str(at))
		await process_frame
		await process_frame


func _run() -> void:
	root.add_child(ex)
	ex.set_physics_process(false)
	for hero in ["a1", "c2"]:
		ex.start(hero)
		_transfers()
		_gate_lock()
		_paths()
		_slides()
		_check(ex.get_child_count() == 6, "重复访问不重复建图")
	for zone in SPECIES:
		_habitats(zone)
	await _contours()
	ex.free()
	print("P5-02: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
