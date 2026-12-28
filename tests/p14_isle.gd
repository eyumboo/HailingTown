extends SceneTree
## 以 Explorer 的九点脚底从出生点寻路，再用实际移动代码复走，覆盖中途存档的布尔标记。
const Isle := preload("res://world/isle.gd")
const Explorer := preload("res://core/explorer.gd")
const PORTS := {
	"train":["back","guest","forward"],
	"depot":["back","keeper","power","forward"],
	"pump":["back","intake","drain","relay","forward"],
	"grid":["back","west","east","grounded","elite","chest","forward"],
	"core":["back","boss","hard"],
}
const BLOCKED := {
	"train":[Vector2(151,374),Vector2(1014,804),Vector2(765,195),Vector2(764,461)],
	"depot":[Vector2(253,468),Vector2(1253,467),Vector2(821,789),Vector2(1167,274),Vector2(1060,407)],
	"pump":[Vector2(768,199),Vector2(768,778),Vector2(364,942)],
	"grid":[Vector2(1288,253),Vector2(322,821),Vector2(1216,798),Vector2(64,778),Vector2(768,561)],
	"core":[Vector2(768,525),Vector2(707,136),Vector2(1053,901),Vector2(185,240)],
}
const STEP := 12.0
var ex := Explorer.new()
var checks := 0
var errors := 0
var routes := 0
var draws := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	printerr("FAIL ",label)


func _enter(zone: String, marks: Dictionary) -> Isle:
	var land := Isle.new()
	land.zone = zone
	land.flags = marks
	land.draw.connect(func(): draws += 1)
	ex.enter_room(land,zone)
	return land


func _walk(land: Isle) -> void:
	var spawn := land.spawn_position()
	_check(ex._can_stand(spawn),land.zone+" spawn")
	_check(land.ground_texture != null and land.ground_texture.get_size() == Vector2(1536,1024),land.zone+" map")
	_check(land.positions.is_empty() and not land.is_present("ex01"),land.zone+" empty")
	for p: Vector2 in BLOCKED[land.zone]:
		_check(not land.can_walk(p),"%s blocked %s"%[land.zone,p])
	var queue: Array[Vector2] = [spawn]
	var parent := {spawn:spawn}
	var head := 0
	while head < queue.size():
		var p := queue[head]
		head += 1
		for d: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var next := p+d*STEP
			if parent.has(next) or not ex._can_stand(next): continue
			parent[next] = p
			queue.append(next)
	for id: String in PORTS[land.zone]:
		var label := land.zone+"/"+id
		_check(land.sites.has(id),label+" port")
		if not land.sites.has(id): continue
		var dest: Vector2 = land.sites[id]
		_check(ex._can_stand(dest) and land.area_at(dest) != "",label+" stand")
		var near := spawn+(dest-spawn).snapped(Vector2.ONE*STEP)
		_check(parent.has(near),label+" route")
		if not parent.has(near): continue
		var path: Array[Vector2] = [dest]
		while near != spawn:
			path.push_back(near)
			near = parent[near]
		path.reverse()
		ex.player.position = spawn
		var valid := true
		for p in path:
			var motion := p-ex.player.position
			if motion.length() < .01: continue
			ex._advance(motion,motion.length()/Explorer.MOVE_SPEED)
			if p.distance_to(ex.player.position) > 1.0 or not ex._can_stand(ex.player.position):
				valid = false
				break
		_check(valid and ex.player.position.distance_to(dest) < 1.0,label+" walk")
		routes += 1


func _press(land: Isle, id: String) -> void:
	_check(land.operate(id) != "","missing hint "+id)
	for key in land.flags:
		_check(land.flags[key] is bool and land.flags[key],"bad flag "+key)
	land.advance(.3,land.sites[id],false)


func _resume(land: Isle) -> Isle:
	# 存档会把 marks 解析成新的 Dictionary，不能依赖旧地图上的临时计数器。
	var marks: Dictionary = JSON.parse_string(JSON.stringify(land.flags))
	return _enter(land.zone,marks)


func _run() -> void:
	root.add_child(ex)
	ex.start("a1")
	ex.set_active(false)
	for zone: String in PORTS:
		var land := _enter(zone,{})
		_walk(land)
		_check(land.operate("nothing") == "" and land.flags.is_empty(),zone+" invalid")
		_check(land.advance(.2,land.spawn_position(),true) == "",zone+" encounter")
		await process_frame
		land.advance(.13,land.spawn_position(),true)
		await process_frame
	var records := {}
	var station := _enter("depot",records)
	_press(station,"power")
	_check(records.get("isle_power",false),"writes shared dictionary")
	await process_frame
	var pump := _enter("pump",{})
	_press(pump,"drain")
	_check(pump.flags.is_empty(),"drain before intake")
	_press(pump,"intake")
	await process_frame
	pump = _resume(pump)
	_press(pump,"drain")
	_check(pump.flags.get("isle_pump",false) and not pump.flags.has("isle_relay"),"drain route")
	await process_frame
	pump = _enter("pump",{})
	_press(pump,"relay")
	_check(not pump.flags.has("isle_pump"),"half turn")
	await process_frame
	pump = _resume(pump)
	_press(pump,"relay")
	_check(pump.flags.get("isle_pump",false) and not pump.flags.has("isle_drain"),"relay route")
	var saved := pump.flags.duplicate()
	for id in ["relay","intake","drain"]: _press(pump,id)
	_check(saved == pump.flags,"pump stays open")
	await process_frame
	for order: Array in [["west","east","east"],["east","east","west"],["east","west","east"]]:
		var grid := _enter("grid",{})
		_press(grid,"grounded")
		_check(grid.flags.is_empty() and grid.landmarks().size() == 6,"hidden hatch")
		for i in order.size():
			_press(grid,order[i])
			_check(grid.flags.get("isle_grid",false) == (i==2),"grid step "+str(i))
			await process_frame
			grid = _resume(grid)
		_check(grid.landmarks().size() == 7,"visible hatch")
		_check(grid.landmarks().back().tag == "守卫","elite pending")
		grid.flags.isle_elite = true
		_check(grid.landmarks().back().tag == "可通","lift unlock")
		grid.advance(.1,grid.sites.forward,false)
		await process_frame
		_press(grid,"grounded")
		_check(grid.flags.get("isle_grounded",false),"grounded")
		grid.flags.isle_chest = true
		grid.advance(.9,grid.sites.grounded,false)
		await process_frame
		saved = grid.flags.duplicate()
		for id in ["west","east","grounded"]: _press(grid,id)
		_check(saved == grid.flags,"stable switches")
	_enter("core",{"isle_grounded":true})
	await process_frame
	await process_frame
	# 第二种选角走真实 visit_zone，重复进入时复用地图但重新绑定 marks。
	ex.start("c2")
	ex.set_active(false)
	for zone: String in PORTS:
		ex.visit_zone(zone,Vector2(-100,-100),{},true,{},records)
		var first: Isle = ex.town
		_check(ex.player.position == first.spawn_position(),zone+" fallback spawn")
		_check(is_same(records,first.flags),zone+" shared progress")
		_walk(first)
		var other := {"isle_power":true,"isle_pump":true,"isle_grid":true,"isle_elite":true}
		ex.visit_zone(zone,first.sites.back,{},true,{},other)
		_check(first == ex.town and is_same(other,first.flags),zone+" rebind")
		_check(ex.player.position == first.sites.back,zone+" return")
		await process_frame
	_check(draws > 0,"scene draw")
	print("P14_ISLE checks=%d errors=%d routes=%d draws=%d"%[checks,errors,routes,draws])
	ex.free()
	quit(1 if errors != 0 else 0)
