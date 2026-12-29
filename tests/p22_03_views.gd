extends SceneTree
## 直接走地图的 _draw，取真实脚底与两倍相机。--shots 在隔离窗口下另存验收帧。
const Probe := preload("p22_03.gd")
const Explorer := preload("res://core/explorer.gd")
const Life := preload("res://world/biology.gd")
const Presence := preload("res://world/rare_presence.gd")
const PICKS := [
	["meadow","oat","ex50","grain"],["shore","tide","ex06","pearl"],
	["boltisle","sky15","sky16","prism"],["shore","crag","ex10","stone"],
	["forest","ex04","ex11","maple"],["shore","ex19","ex31","call"],
]
var checks := 0
var errors := 0
var frames := 0
var saved := 0
var shots := false
var watched := {}
var seen := {}
var proof := {}
var output := ""
var stage := SubViewport.new()
var previous := PackedByteArray()


func _initialize() -> void:
	root.set_meta("journey_file","")
	shots = "--shots" in OS.get_cmdline_user_args()
	if shots:
		if DisplayServer.get_name()=="headless":
			quit(2)
			return
		output=ProjectSettings.globalize_path("user://ecology/")
		DirAccess.make_dir_recursive_absolute(output)
		print("SCREENS ",output)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<18: printerr("FAIL ",label)


func _run() -> void:
	stage.size=Vector2i(1280,720)
	stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	await _pairs()
	await _alarms()
	stage.canvas_transform=Transform2D.IDENTITY
	for zone: String in Probe.zones(): await _field(zone)
	_check(seen.size()==36 and seen.has_all(Life.SPECIAL.keys()),"36 族已走绘制路径")
	if shots: _sheet()
	print("P22_03_VIEWS checks=",checks," errors=",errors," scenes=",seen.size()," frames=",frames," screens=",saved)
	quit(int(errors>0))


func _frame(land) -> void:
	var before: Dictionary=land.positions.duplicate()
	var clock: float=land._clock
	land.queue_redraw()
	await process_frame
	await process_frame
	_check(before==land.positions and land._clock==clock,"绘制不改明雷或时钟")
	frames+=1


func _store(image: Image, title: String) -> void:
	var raw:=image.get_data()
	_check(raw!=previous,"画面应推进 "+title)
	previous=raw
	_check(not image.is_empty() and image.save_png(output+title+".png")==OK,title+" 实机帧")
	saved+=1


func _capture() -> Image:
	# 即使窗口被系统遮蔽，也由独立视口完成本次提交后再读取。
	RenderingServer.force_draw(false)
	return stage.get_texture().get_image()


## 在可站的 16px 网格中选取不惊动同伴且两端能入镜的观察点；回放时重新校验真实遭遇。
func _location(zone: String, id: String, peer: String) -> Vector2:
	var m=Probe.field(zone)
	var points: Array[Vector2]=[]
	for j in 160:
		m.advance(.05,Probe.FAR,true)
		if j%5==0 and j>=20 and j<130: points.append_array([m.positions[id],m.positions[peer]])
	var center: Vector2=m._nests[id].lerp(m._nests[peer],.5)
	var goal:=Vector2.INF
	var best:=INF
	for x in range(int(center.x)-288,int(center.x)+289,16):
		for y in range(int(center.y)-144,int(center.y)+145,16):
			var here:=Vector2(x,y)
			if not m._can_stand(here) or (m is Probe.SkyLand and m.gliding(here)): continue
			var window:=here.clamp(Vector2(320,180),Vector2(1216,844))
			var score:=window.distance_to(center)
			for p in points:
				var diff:=p-window
				score+=maxf(0,absf(diff.x)-274)*2.5 + maxf(0,absf(diff.y-22)-91)*4.0
				score+=maxf(0,151-here.distance_to(p))*12
			for key in m._nests:
				if key in m._traces.spots: continue
				score+=maxf(0,115-here.distance_to(m._nests[key]))*9
			if score<best:
				best=score
				goal=here
	m.free()
	return goal


func _pairs() -> void:
	for item in PICKS:
		var zone: String=item[0]
		var id: String=item[1]
		var other: String=item[2]
		var here:=_location(zone,id,other)
		var ex:=Explorer.new()
		stage.add_child(ex)
		ex.start("c2" if watched.size()%2 else "a1")
		ex.set_active(false)
		ex.visit_zone(zone,here,{},true)
		var m=ex.town
		_check(here.is_finite() and ex.player.position==here,"可站立 "+zone+" "+str(here))
		ex._face(here.direction_to(m.positions[id]))
		ex._stand()
		var passes := 0
		var hit := ""
		var joined := 0
		var minimum := INF
		for j in range(1,321):
			var contact: String=m.advance(.05,here,true)
			if not contact.is_empty(): hit=contact
			var members: Dictionary=m._biology.actors
			var paired: bool=members.has(id) and members[id].peer==other
			minimum = minf(minimum,minf(here.distance_to(m.positions[id]),here.distance_to(m.positions[other])))
			if paired: joined+=1
			if j%160 in [54,68,81,96,109,119]:
				if paired: passes+=1
				await _frame(m)
				if shots and j<160:
					_store(_capture(),"%s_%03d"%[item[3],j])
		print("WATCH ",zone," ",id," ",other," feet=",here," joined=",joined,"/320 shown=",passes,"/12 closest=",snappedf(minimum,.1)," encounter=",hit)
		_check(passes==12 and hit=="",id+" 两轮观察不遇敌")
		watched[id]=here
		m.hide()
		_check(m._biology.actors.is_empty(),"离场清理")
		ex.queue_free()
		await process_frame


func _alarms() -> void:
	for item in [["meadow","ex14","warning"],["cloudfield","sky05","orchid"],["mangrove","bay09","reef"]]:
		var ex:=Explorer.new()
		stage.add_child(ex)
		ex.start("c2")
		ex.set_active(false)
		ex.visit_zone(item[0],Vector2.ZERO,{},true)
		var m=ex.town
		var id: String=item[1]
		var home: Vector2=m._nests[id]
		# 只从能站的邻近地面靠近，静止时有足够间距，不碰到明雷。
		var here := Vector2.INF
		for radius in [64,55,46,38]:
			for j in 16:
				var p: Vector2=home+(Vector2.DOWN.rotated(j*TAU/16)*float(radius)).round()
				if m._can_stand(p) and (id!="bay09" or p.x<=home.x):
					here=p
					break
			if here.is_finite(): break
		_check(here.is_finite(),id+" 脚下地面")
		if not here.is_finite():
			ex.queue_free()
			await process_frame
			continue
		ex.player.position=here
		ex._face(here.direction_to(home))
		ex._stand()
		ex._follow_player()
		ex.camera.force_update_scroll()
		var hit:=""
		for j in range(1,37):
			var contact: String=m.advance(.05,here,true)
			if contact!="": hit=contact
			if j not in [3,14,24,34]: continue
			await _frame(m)
			if shots: _store(_capture(),"%s_%03d"%[item[2],j])
			if j==24:
				var actors: Dictionary=m._biology.actors
				if id=="ex14": _check(actors.ex01.fold>.9 and actors.lamp.fold>.5,"哨声传到两个邻居")
				else: _check(actors[id].fold>.75 and m.is_present(id),id+" 伪装不改变现身")
		print("ALERT ",id," feet=",here," encounter=",hit)
		_check(hit=="",id+" 靠近观察不接触")
		ex.queue_free()
		await process_frame


func _field(zone: String) -> void:
	var land=Probe.field(zone)
	land.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	stage.add_child(land)
	land.scale=Vector2(2,2)
	for j in 48:
		if land is Probe.Bay and j%16==0: land.set_tide(j/16,land.anchor)
		for k in 4: land.advance(1.0/24,Probe.FAR,true)
		var pick := ""
		for id: String in land._biology.actors:
			if not Life.SPECIAL.has(id): continue
			seen[id]=true
			var a: Life.Actor=land._biology.actors[id]
			if not shots or proof.has(id) or pick!="": continue
			if id in ["ex26","sky05","bay09"] and a.fold<.8: continue
			if a.phase>=.29 and a.phase<=.74: pick=id
		if pick!="": land.position=Vector2(640,420)-land.positions[pick].round()*2
		await _frame(land)
		if shots and pick!="":
			var image:=_capture()
			proof[pick]=image.get_region(Rect2i(548,288,184,164))
	# 靠近触发警戒，同时覆盖珍稀镜向、原图层复位及不残留上一帧。
	for id: String in land.positions:
		if not land.is_present(id): continue
		var p: Vector2=land.positions[id]
		var rare:=Presence.sprite(id,0).duplicate()
		rare.event=false
		rare.spotted=land._clock
		land._rare.visible[id]=rare
		for k in 9: land.advance(.04,p+Vector2(54,0),true)
		land.position=Vector2(640,420)-land.positions[id].round()*2
		await _frame(land)
		_check(land._biology.actors[id].alert and land._rare.visible[id].tex==rare.tex,"靠近与珍稀同屏 "+id)
		land._rare.visible.erase(id)
	land.queue_free()
	await process_frame


func _sheet() -> void:
	var sheet:=Image.create(184*6,164*6,false,Image.FORMAT_RGBA8)
	var distinct: Array[PackedByteArray]=[]
	for index in Life.SPECIAL.size():
		var id: String=Life.SPECIAL.keys()[index]
		_check(proof.has(id),"缺验收帧 "+id)
		if not proof.has(id): continue
		var part: Image=proof[id]
		part.convert(Image.FORMAT_RGBA8)
		var raw:=part.get_data()
		_check(not distinct.has(raw),"重复的旧画面 "+id)
		distinct.append(raw)
		sheet.blit_rect(part,Rect2i(0,0,184,164),Vector2i(index%6*184,floori(index/6.0)*164))
	_store(sheet,"all36")
