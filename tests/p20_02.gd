extends SceneTree
## 默认只在内存中生成地图，不打开任何旅行档；-- --screen 额外保存当前窗口画面。
const Land := preload("res://world/bay/land.gd")
const Layout := preload("res://world/bay/layout.gd")
const Atlas := preload("res://art/tidal/atlas.gd")
const Explorer := preload("res://core/explorer.gd")
var checks := 0
var errors := 0
var screens := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, note: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=42: printerr("FAIL ",note)


func _run() -> void:
	var screen := "--screen" in OS.get_cmdline_user_args()
	var quick := "--quick" in OS.get_cmdline_user_args()
	var counts := {}
	for zone: String in Layout.NAMES:
		var land := Land.new(zone)
		root.add_child(land)
		var sp := land.spawn_position()
		var text := zone+" "
		_check(land.ground_texture!=null and land.ground_texture.get_size()==Vector2(1536,1024),text+"texture")
		var marks: Dictionary = Layout.SITES[zone].duplicate()
		marks.anchor = Layout.ANCHOR[zone]
		marks.spawn = sp
		for id: String in land.positions:
			counts[id] = counts.get(id,0)+1
			marks[id] = land.positions[id]
			_check(Atlas.texture(id,0)!=null and Atlas.texture(id,0,true)!=null,text+"atlas "+id)
		for gate in Layout.gates(zone):
			marks["to_"+gate.to] = gate.pos
			for back in Layout.gates(gate.to):
				if back.to==zone: marks["from_"+gate.to] = back.arrival
		for level in 3:
			_check(land.set_tide(level,sp)==sp,text+"spawn")
			var target := Layout.landing(zone,level)
			marks.landing = target
			for id: String in marks:
				var expected := id!="box" or land.bridge_open()
				_check(land._can_stand(marks[id])==expected,text+str(level)+" "+id+" "+str(marks[id]))
			for j in range(int(land.anchor.y),int(target.y)+1):
				_check(land._can_stand(Vector2(land.anchor.x,j)),text+"bridge step "+str(j))
			if not land.bridge_open():
				_check(target.distance_to(land.sites.box)>48+18,text+"box range")
				_check(land.set_tide(level,land.sites.box)==land.anchor,text+"clear stale bridge")
			if not quick: _verify_paths(land,marks,level)
			for i in 48:
				land.advance(1.0/30.0,sp,false)
				for id: String in land.positions:
					_check(land._can_stand(land.positions[id]),text+id+" roam")
			if screen:
				await _shot(land,level,land.anchor+Vector2(0,58),"bridge")
		for id: String in land.positions:
			var p: Vector2 = land.positions[id]
			_check(land.advance(.01,p,true)==id,text+id+" encounter")
			land.hidden_for[id]=.06
			land.advance(.2,p,false)
			_check(not land.is_present(id),text+id+" no feet refill")
			land.advance(.2,Vector2(-100,-100),false)
			_check(land.is_present(id),text+id+" respawn")
		land.set_tide(Layout.BOX_TIDE[zone],sp)
		_check(land.set_tide((land.tide+1)%3,land.sites.box)==land.anchor,text+"tide landing")
		if screen:
			for id: String in land.sites:
				if id!="box": await _shot(land,land.tide,land.sites[id]+Vector2(88,0),id)
		print("02 ",zone," ",land.positions.size()," nests ",checks," checks ",errors," failures")
		land.free()
	var additions:=["bud03","bud05","bud07","bud08","bud09","bud11"]
	for id: String in counts:
		if id in additions: _check(counts[id]==1,id+" single habitat")
		else: _check(id.begins_with("bay") and counts[id]==2,id+" two habitats")
	_check(counts.size()==16 and counts.has_all(additions),"10 bay families and 6 additions")
	print("P20-02 ",checks," checks ",errors," failures ",screens," screens")
	quit(1 if errors else 0)


func _verify_paths(land, marks: Dictionary, level: int) -> void:
	# 从出生点按 8 像素栅格洪泛，脚底九点和中间半步都不能踩空。
	const STEP := 8
	var start: Vector2 = land.spawn_position().snapped(Vector2.ONE*STEP)
	var nodes := [start]
	var seen := {start:true}
	var head := 0
	while head<nodes.size():
		var p: Vector2 = nodes[head]
		head+=1
		for d: Vector2 in [Vector2.LEFT,Vector2.DOWN,Vector2.UP,Vector2.RIGHT]:
			var q := p+d*STEP
			if q in seen: continue
			if not land._can_stand(q):
				seen[q]=false
				continue
			if not land._can_stand(p+d*4): continue
			seen[q]=true
			nodes.append(q)
	for id: String in marks:
		if id=="box" and not land.bridge_open(): continue
		var near := false
		var aim: Vector2 = marks[id].snapped(Vector2.ONE*STEP)
		for dx in range(-1,2):
			for dy in range(-1,2):
				if seen.get(aim+Vector2(dx,dy)*STEP,false): near=true
		_check(near,land.zone+" path "+id+" tide "+str(level))


func _shot(land,level: int,p: Vector2,suffix: String) -> void:
	var cam := Camera2D.new()
	cam.limit_left=0
	cam.limit_top=0
	cam.limit_right=1536
	cam.limit_bottom=1024
	cam.zoom=Vector2(2,2)
	cam.position=p
	root.add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	land.advance(.05,p,false)
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("APPDATA")+"/%s_%d_%s.png"%[land.zone,level,suffix]
	_check(root.get_texture().get_image().save_png(path)==OK,path)
	screens+=1
	cam.free()
