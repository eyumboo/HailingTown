extends SceneTree
## 本地地图验收。不创建 Journey 或用户档。-- --screen 额外在隔离 APPDATA 中保存画面。
const Explorer := preload("res://core/explorer.gd")
const Layout := preload("res://world/sky/layout.gd")
const Route := preload("res://world/route.gd")
const Habitats := preload("res://core/habitats.gd")
const Habits := preload("res://world/habits.gd")
const Land := preload("res://world/sky/land.gd")
const Terrain := preload("res://world/sky/terrain.gd")
var checks := 0
var errors := 0
var seen := {}
var routes := 0
var frames := 0
var screens := 0
var sites := 0
var links := 0
var screen := false


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, note: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=25: printerr("FAIL ",note)


func _run() -> void:
	screen = "--screen" in OS.get_cmdline_user_args()
	var ex := Explorer.new()
	root.add_child(ex)
	ex.start("a1")
	ex.set_active(false)
	_check(Layout.NAMES.size()==8 and Habitats.IDS.size()==120,"8 zones / 120 lines")
	var index := 0
	for zone: String in Layout.NAMES:
		var start: Vector2 = Layout.SPAWN[zone]
		var flags := {}
		ex.visit_zone(zone,start,{},false,{},flags)
		var land: Land = ex.town
		var points: Dictionary = Layout.SITES[zone].duplicate()
		sites += points.size()
		_check(land.spawn_position()==start and ex.player.position==start,zone+" spawn")
		_check(land.ground_texture and land.ground_texture.get_size()==Vector2(1536,1024),zone+" backdrop")
		_check(land.landmarks().size()==points.size()+land.positions.size(),zone+" markers")
		_check(Route.gates(zone)==Layout.gates(zone),zone+" map entry")
		points.launch = land.terrain.launch
		points.rift = land.terrain.rift
		for gate: Dictionary in Layout.gates(zone):
			links+=1
			var dest: String = gate.to
			_check(absi(index-Layout.NAMES.keys().find(dest))==1,zone+" no skip "+dest)
			points["to_"+dest]=gate.pos
			var back := false
			for reverse: Dictionary in Layout.gates(dest):
				if reverse.to!=zone: continue
				back = true
				points["from_"+dest]=reverse.arrival
				_check(reverse.arrival.distance_to(gate.pos)>100,zone+" clear landing from "+dest)
			_check(back,zone+" reciprocal "+dest)
		index+=1
		_check(land.positions.keys()==Habitats.members(zone),zone+" members")
		for id: String in land.positions:
			_check(not seen.has(id) and Habitats.zones(id)==[zone] and id in Habits.RHYTHM,zone+" "+id)
			seen[id]=true
			points[id]=land.positions[id]
			_check(land.area_at(points[id])==Habitats.spot(id),id+" spot title")
			for site: String in land.sites:
				_check(points[id].distance_to(points[site])>Habits.RHYTHM[id][0]+70,id+" margin "+site)
		var gust := land.terrain.branch.get_center()
		var main := land.terrain.rift
		for d in [-1,1]:
			_check(not land.can_walk(main+Vector2(0,d*65)),zone+" rift edge")
			_check(not land.can_walk(gust+Vector2(d*46,0)),zone+" branch edge")
		for prop in land.terrain.props:
			_check(not land.can_walk(prop.at),zone+" solid "+prop.kind)
		if points.has("beacon"):
			_check(not land.wind_open() and not land.can_walk(gust),zone+" closed")
			_check(not land.can_walk(points.box),zone+" hidden island")
			_validate_routes(land,points,false)
			ex.visit_zone(zone,gust,{},false,{},flags)
			_check(ex.player.position==start,zone+" invalid save recovered")
			flags["sky_beacon_"+zone]=true
		_check(land.wind_open() and land.gliding(gust),zone+" open")
		_check(land.gliding(main) and not land.gliding(start),zone+" air vs land")
		_validate_routes(land,points,true)
		for p: Vector2 in points.values():
			_check(ex._can_stand(p),zone+" feet "+str(p))
		_verify_wild(land)
		if screen:
			await _shot(ex,land.terrain.rift,"main")
			await _shot(ex,gust,"branch")
			for id: String in land.sites:
				if id=="box": continue
				await _shot(ex,land.sites[id]+Vector2(76,-17),id)
			if land.positions.size()>0:
				await _shot(ex,land.positions.values()[0]+Vector2(90,0),"field")
		print("P21-02 ",zone,"  ",land.positions.size()," nests  ",checks," checks  ",errors," failed")
	_check(links==14 and sites==22 and seen.size()==26 and seen.has_all(["bud01","bud02","bud04","bud06","bud10","bud12"]),"all gates/sites/nests")
	for i in range(1,21):
		var id := "sky%02d"%i
		var zone: String = "cloudfield" if i<=5 else ("invertwood" if i<=10 else ("windgorge" if i<=14 else ("boltisle" if i<=18 else "skytemple")))
		_check(Habitats.zone(id)==zone and Habitats.IDS[67+i]==id and id in seen,id+" field order")
	for hero in ["a1","c2"]:
		ex.start(hero)
		ex.set_active(false)
		_travel(ex,hero,60 if hero=="a1" else 30)
		_stations(ex,hero)
		ex.visit_zone("windgorge",Vector2(822,512),{},false)
		_check(ex._glider.visible,hero+" restored mid-flight")
		ex.visit_zone("town",ex.home.spawn_position(),{},false)
		_check(not ex._glider.visible and ex._sprite.position.y==-46,hero+" sail stowed")
		_check(ex.player.get_node("Shadow").scale==Vector2.ONE,hero+" shadow reset")
	ex.free()
	print("P21-02 ",checks," checks  ",errors," failed  ",sites," sites  ",links," gates  ",
		routes," paths  ",frames," steps  ",screens," screens")
	quit(1 if errors else 0)


func _validate_routes(land: Land,points: Dictionary,open: bool) -> void:
	# 从真实落脚点洪泛，半格处也检查九点脚印。关风时验证所有可走点均在开箱半径之外。
	const STEP := 8
	var start := land.spawn_position().snapped(Vector2.ONE*STEP)
	var queue := [start]
	var used := {start:true}
	var index := 0
	var chest_range := INF
	while index<queue.size():
		var p: Vector2 = queue[index]
		index+=1
		chest_range = minf(chest_range,p.distance_to(points.box))
		for dir: Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			var q := p+dir*STEP
			if used.has(q): continue
			if not land._can_stand(q):
				used[q]=false
				continue
			if not land._can_stand(p+dir*STEP*.5): continue
			used[q]=true
			queue.append(q)
	if not open: _check(chest_range>110,land.zone+" no box from mainland")
	for id: String in points:
		var target: Vector2 = points[id].snapped(Vector2.ONE*STEP)
		var reached: bool = used.get(target,false)
		_check(reached==(open or id!="box"),land.zone+" reach "+id+" open="+str(open))
		routes+=1


func _verify_wild(land: Land) -> void:
	var start := land.spawn_position()
	var first := land.positions.duplicate()
	var max_d := {}
	for i in 360:
		var feet := start+Vector2(i*3.0,0)
		_check(land.advance(1.0/30,feet,true)=="",land.zone+" no forced road encounter")
		for id: String in land.positions:
			var pos: Vector2 = land.positions[id]
			var dist := pos.distance_to(first[id])
			max_d[id]=maxf(max_d.get(id,0),dist)
			_check(land._can_stand(pos) and dist<=Habits.RHYTHM[id][0]+.1,id+" valid roam")
	for id: String in land.positions:
		_check(max_d[id]>8,id+" moved")
		var p: Vector2 = land.positions[id]
		_check(land.advance(.01,p,true)==id,id+" real contact")
		land.hidden_for[id]=.05
		land.advance(.25,p,true)
		_check(not land.is_present(id),id+" wait to refill")
		land.advance(.25,start,false)
		_check(land.is_present(id),id+" respawn")


func _travel(ex,hero: String,hz: int) -> void:
	var flags := {}
	var route := Layout.NAMES.keys()
	for direction in [1,-1]:
		var start: Vector2 = Layout.SPAWN.skydock if direction==1 else Vector2(1340,512)
		for zone: String in route:
			ex.visit_zone(zone,start,{},false,{},flags)
			ex.set_companion({"id":"reed","stage":0},true,true)
			var land: Land = ex.town
			_check(ex.player.position==start,hero+" "+zone+" true arrival")
			var next := route.find(zone)+1
			var end := Vector2(1330,512) if direction==1 else Vector2(102,512)
			if next<route.size():
				for gate in Layout.gates(zone):
					if gate.to!=route[next]: continue
					end=gate.pos
					start=gate.arrival
			if direction==1:
				var anchor := land.terrain.launch
				_walk(ex,Vector2(anchor.x,512),hz)
				if land.sites.has("beacon"):
					_walk(ex,land.sites.beacon,hz)
					_walk(ex,anchor,hz)
					for i in 25: ex._advance(Vector2.DOWN,1.0/hz)
					_check(ex.player.position.y<Terrain.BRINK and not ex._glider.visible,zone+" stop before void")
					flags["sky_beacon_"+zone]=true
				_walk(ex,land.sites.box,hz)
				_check(not ex._glider.visible,zone+" landed")
				_walk(ex,Vector2(anchor.x,512),hz)
			_walk(ex,end,hz)
			_check(not ex._glider.visible,zone+" arrived")
		route.reverse()
	# 在裂隙里急停、贴边并回头。从来向退回时绝不能掉出气流。
	var center := Vector2(Layout.RIFT.skydock,512)
	ex.visit_zone("skydock",center,{},false)
	ex.set_companion({},false)
	for i in hz:
		ex._advance(Vector2.ZERO,1.0/hz)
	_check(ex.player.position==center and ex._glider.visible,hero+" hover")
	for i in hz: ex._advance(Vector2.UP,1.0/hz)
	_check(ex._can_stand(ex.player.position) and ex.player.position.y>=466,hero+" edge")
	_walk(ex,center,hz)
	_walk(ex,center+Vector2.RIGHT*32,hz)
	_walk(ex,center-Vector2.RIGHT*125,hz)


func _stations(ex,hero: String) -> void:
	# 两种角色均从东西主路垂直进出全部非宝箱站点及巢穴。宝箱往返由 _travel 覆盖。
	for zone: String in Layout.NAMES:
		var points: Dictionary = Layout.SITES[zone].duplicate()
		points.erase("box")
		points.merge(Layout.NESTS[zone])
		for id: String in points:
			var target: Vector2 = points[id]
			var cross := Vector2(target.x,512)
			if id=="portal": cross = Layout.SPAWN.skydock
			ex.visit_zone(zone,cross,{},false)
			ex.set_companion({"id":"reed","stage":0},true,true)
			_check(ex.player.position==cross,hero+" standing on road "+zone+" "+id)
			_walk(ex,target,60,false)
			_walk(ex,cross,60,false)


func _walk(ex,target: Vector2,hz: int,encounters := true) -> void:
	var land: Land = ex.town
	var before: Vector2 = ex.player.position
	var airborne := false
	var speed := 0.0
	var valid := true
	for i in range(hz*12):
		var p: Vector2 = ex.player.position
		if target.distance_to(p)<.08: break
		var dir := p.direction_to(target)
		var delta := minf(1.0/hz,p.distance_to(target)/(Explorer.MOVE_SPEED*land.wind_speed(p,dir)))
		ex._advance(dir,delta)
		var dist := p.distance_to(ex.player.position)
		if dist<.0001: break
		frames+=1
		airborne = airborne or ex._glider.visible
		speed = maxf(speed,dist/delta)
		valid = valid and ex._can_stand(ex.player.position)
		if ex.companion.visible: valid = valid and ex._can_stand(ex.companion.position)
		if land.advance(delta,ex.player.position,encounters)!="": valid=false
	var detail := land.zone+" "+str(before)+" to "+str(target)+" reached "+str(ex.player.position)
	_check(ex.player.position.distance_to(target)<.1,detail)
	_check(valid,detail+" feet / companion / encounters")
	if (before.x-land.terrain.rift.x)*(target.x-land.terrain.rift.x)<0 or (before.y-764)*(target.y-764)<0:
		_check(airborne and speed>Explorer.MOVE_SPEED*1.28,detail+" wind boost")
	routes+=1


func _shot(ex,p: Vector2,label: String) -> void:
	ex.player.position=p
	ex._stand()
	ex._follow_player()
	ex.camera.force_update_scroll()
	ex.town.advance(.08,p,false)
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("APPDATA")+"/%s_%s.png"%[ex.current_zone,label]
	_check(root.get_texture().get_image().save_png(path)==OK,path)
	screens+=1
