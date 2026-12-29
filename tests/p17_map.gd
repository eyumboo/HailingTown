extends SceneTree
## 复用实机碰撞和移动，检查所有站位、额外奇遇、读档时的可变地形。
const Explorer := preload("res://core/explorer.gd")
const Map := preload("res://world/ridge.gd")
const Layout := Map.Layout
const Bay := preload("res://world/bay/land.gd")
const PORTS := {
	"yard":"back next box chief cargo nurse skill",
	"rust":"back next extra box lever cart scout skill",
	"loft":"back box bell nest skill skill2",
	"mine":"back next box lift foreman ore skill",
	"dock":"back next extra box winch guard skill",
	"cold":"back box lens core skill skill2",
	"works":"back next box fuse relay power elite skill",
	"hangar":"back box boss hard log skill",
}
const BARRIERS := {
	"yard":[Vector2(340,135),Vector2(350,572),Vector2(550,942)],
	"rust":[Vector2(808,267),Vector2(762,675),Vector2(122,724)],
	"loft":[Vector2(743,370),Vector2(949,477),Vector2(189,670)],
	"mine":[Vector2(760,422),Vector2(774,693),Vector2(1323,717)],
	"dock":[Vector2(790,118),Vector2(630,550),Vector2(887,826)],
	"cold":[Vector2(438,515),Vector2(1146,511),Vector2(756,118)],
	"works":[Vector2(796,822),Vector2(490,400),Vector2(1100,541)],
	"hangar":[Vector2(726,165),Vector2(768,542),Vector2(1109,836)],
}
const BRIDGES := {
	"mine":[Vector2(455,520),Vector2(1218,520)],
	"dock":[Vector2(760,423),Vector2(760,686)],
	"cold":[Vector2(1210,777),Vector2(1210,908)],
}
const STEP := 8.0
var ex := Explorer.new()
var checks := 0
var errors := 0
var routes := 0
var active := false
var shots := false


func _initialize() -> void:
	shots = OS.get_cmdline_user_args().has("--shots")
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors < 40: printerr("FAIL ",message)


func _tree(start: Vector2) -> Dictionary:
	# 为方向转弯保留两像素前视和一步误差，否则贴墙的最短路线会自动滑离拐点。
	var parents := {start:start}
	var queue: Array[Vector2] = [start]
	var head := 0
	while head < queue.size():
		var p := queue[head]
		head += 1
		for axis: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var q := p+axis*STEP
			if parents.has(q) or not _clear(q): continue
			parents[q] = p
			queue.append(q)
	return parents


func _clear(p: Vector2) -> bool:
	if not ex._can_stand(p): return false
	for d in [Vector2(-10,-5),Vector2(-10,5),Vector2(10,-5),Vector2(10,5),
			Vector2(0,-7),Vector2(0,7)]:
		if not ex.town.can_walk(p+d): return false
	return true


func _walk(land: Node2D, parents: Dictionary, target: Vector2, name: String) -> void:
	var spawn: Vector2 = land.spawn_position()
	var snapped := spawn+(target-spawn).snapped(Vector2.ONE*STEP)
	var label := "%s.%s %s"%[land.zone,name,"after" if active else "before"]
	_check(ex._can_stand(target),label+" blocked at "+str(target))
	if not parents.has(snapped):
		var near := spawn
		for p: Vector2 in parents:
			if p.distance_squared_to(target)<near.distance_squared_to(target): near = p
		snapped = near
	if snapped.distance_to(target)>14:
		_check(false,label+" nearest "+str(snapped))
		return
	var path: Array[Vector2] = [target]
	while snapped != spawn:
		path.push_back(snapped)
		snapped = parents[snapped]
	path.reverse()
	ex.player.position = spawn
	ex._stand()
	if land is Bay:
		var id: String = land.positions.keys()[0] if name not in land.positions and not land.positions.is_empty() else name
		if id not in Bay.Ecology.PLAN: id="bay03"
		ex.set_companion({"id":id,"stage":2 if active else 0,"rare":active},true,true)
	for goal in path:
		var motion := goal-ex.player.position
		if motion.length() < .002: continue
		ex._advance(motion,motion.length()/Explorer.MOVE_SPEED)
		if goal.distance_to(ex.player.position)>1.0 or not ex._can_stand(ex.player.position):
			_check(false,label+" interrupted "+str(ex.player.position)+" -> "+str(goal))
			return
	_check(ex.player.position.distance_to(target)<1.0,label+" missed")
	if land is Bay:
		_check(ex._can_stand(ex.companion.position),label+" companion")
		_check(ex.companion.position.distance_to(ex.player.position)<=54,label+" trail")
	routes += 1


func _verify(land: Map) -> void:
	var z := land.zone
	var spawn := land.spawn_position()
	_check(ex._can_stand(spawn) and ex.player.position==spawn,z+" spawn "+str(spawn))
	_check(land.ground_texture != null and land.ground_texture.get_size()==Vector2(1536,1024),z+" texture")
	_check(land.positions.is_empty() and not land.is_present("ex01"),z+" no extra nests")
	_check(land.landmarks().size()==land.sites.size(),z+" pins")
	for p: Vector2 in BARRIERS[z]: _check(not land.can_walk(p),z+" leaked "+str(p))
	var all := land.sites.duplicate()
	for id in PORTS[z].split(" "): _check(all.has(id),z+" port "+id)
	all.wild = Layout.SIGHTINGS[z]
	var tree := _tree(spawn)
	_check(tree.size()>1000,z+" reachable area "+str(tree.size()))
	for id: String in all:
		var target: Vector2 = all[id]
		_check(land.area_at(target)!="",z+" district")
		for other: String in all:
			if other <= id: continue
			_check(target.distance_to(all[other])>105,z+" proximity "+id+" "+other)
		_walk(land,tree,target,id)
	if BRIDGES.has(z):
		_check(land._ambient != null and land._ambient._deck != null and land._ambient._deck.visible == active,z+" bridge sprite")
		var a: Vector2 = BRIDGES[z][0]
		var b: Vector2 = BRIDGES[z][1]
		_check(ex._can_stand((a+b)*.5)==active,z+" unlock")
		if active:
			_walk(land,tree,b,"new_path")
			for i in 41: _check(ex._can_stand(a.lerp(b,i/40.0)),z+" bridge "+str(i))
	ex.player.position = spawn
	ex._follow_player()
	ex.camera.force_update_scroll()


func _coast(hero: String) -> int:
	var planned := 0
	active = hero=="c2"
	ex.start(hero)
	ex.set_active(false)
	for z: String in Bay.Layout.NAMES:
		ex.visit_zone(z,Bay.Layout.SPAWN[z],{},true)
		var land: Bay = ex.town
		var spawn := land.spawn_position()
		land.set_tide(Bay.Layout.BOX_TIDE[z],spawn)
		var tree := _tree(spawn)
		var aims := land.sites.duplicate()
		aims.merge(land._nests)
		for gate in Bay.Layout.gates(z):
			aims["gate_"+gate.to]=gate.pos
			for reverse in Bay.Layout.gates(gate.to):
				if reverse.to==z: aims["arrival_"+gate.to]=reverse.arrival
		for name: String in aims:
			var p: Vector2 = aims[name]
			_walk(land,tree,p,name)
			planned+=1
		# 整座潮桥都能走到宝箱；其余潮位只能走到临时平台。
		for level in 3:
			land.set_tide(level,spawn)
			var dest := Bay.Layout.landing(z,level)
			ex.player.position=land.anchor
			ex.set_companion({"id":"bay01","stage":1,"rare":active},true,true)
			ex._advance(Vector2.DOWN,land.anchor.distance_to(dest)/Explorer.MOVE_SPEED)
			_check(dest.distance_to(ex.player.position)<1,z+" crossing "+str(level))
			_check(ex._can_stand(ex.companion.position),z+" crossing companion "+str(level))
			ex._advance(Vector2.UP,land.anchor.distance_to(dest)/Explorer.MOVE_SPEED)
			_check(land.anchor.distance_to(ex.player.position)<1,z+" return "+str(level))
		await process_frame
	return planned


func _run() -> void:
	root.add_child(ex)
	for id in Map.CAST:
		var face := Map.portrait(id) as AtlasTexture
		_check(face!=null and face.atlas!=null and face.get_size()==Vector2(512,512),"portrait "+id)
	for hero in ["a1","c2"]:
		active = hero=="c2"
		ex.start(hero)
		ex.camera.zoom = Vector2.ONE
		ex.set_active(false)
		for z: String in PORTS:
			var marks := {}
			if active:
				for id in PORTS[z].split(" "): marks["rt_"+z+"_"+id]=true
			var copy := marks.duplicate()
			ex.visit_zone(z,Vector2(-100,-100),{},true,{},marks)
			var land: Map = ex.town
			_check(is_same(marks,land.flags),z+" marks")
			_verify(land)
			_check(land.advance(.172,ex.player.position,true)=="",z+" combat")
			await process_frame
			land.advance(1.4,ex.player.position,false)
			await process_frame
			if shots:
				await RenderingServer.frame_post_draw
				var file := "user://%s-%s.png"%[hero,z]
				_check(root.get_texture().get_image().save_png(file)==OK,file)
			_check(land.flags==copy,z+" changed progress")
	_check(routes==129,"route count "+str(routes))
	var bay_routes := 0
	for hero in ["a1","c2"]: bay_routes+=await _coast(hero)
	_check(routes==129+bay_routes,"all routes "+str(routes))
	print("P17_MAP checks=%d errors=%d routes=%d"%[checks,errors,routes])
	ex.free()
	quit(1 if errors else 0)
