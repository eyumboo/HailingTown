extends SceneTree
## --legacy 读取本专项隔离目录下的旧版测试档。--shots 以 1280×720 输出实机核稿。
const Journey := preload("res://core/journey.gd")
const Atlas := preload("res://art/tidal/atlas.gd")
const Forms := preload("res://core/forms.gd")
const Book := preload("res://ui/field_guide.gd")
const Clues := preload("res://world/field_clues.gd")
const Habits := preload("res://world/habits.gd")
const Guide := preload("res://ui/guide_route.gd")
const Groups := preload("res://ui/guide_filters.gd")
const Species := preload("res://battle/species.gd")
const Habitats := preload("res://core/habitats.gd")
const Explorer := preload("res://core/explorer.gd")
const Life := preload("res://ui/ecology.gd")
const Slots := preload("res://world/field_sites.gd")
const Duos := preload("res://core/pair_work.gd")
const Chapters := preload("res://core/reunions.gd")
const Trail := preload("res://world/rare_trail.gd")
const Walk := preload("res://world/rare_walk.gd")
const Catalog := preload("res://art/rare/catalog.gd")
const Bay := preload("res://world/bay/layout.gd")
const Aerial := preload("res://world/sky/layout.gd")
const ZONES := ["skytemple","cloudfield","sanctum","windgorge","mangrove","boltisle","belfry","flats","flats","invertwood","coral","windgorge"]
const FIRST := ["点金雏","莓珠仔","星豆鱼","弓尾豆","雾脚包","爆豆甲","锤头苗","白帆芽","映珠仔","转叶芽","雪眼芽","窥绒球"]
const GRID := 8
var checks := 0
var errors := 0
var walks := 0
var stages := 0
var samples := 0
var shots := false
var directory := ""
var ui
var j
var boards := {}


func _initialize() -> void:
	for key in ["journey_file","review_file","rare_review_file","audio_file"]: root.set_meta(key,"")
	call_deferred("_test")


func _check(ok: bool, what: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=25: push_error("P25_02 "+what)


func _test() -> void:
	var args:=OS.get_cmdline_user_args()
	shots="--shots" in args
	directory=OS.get_environment("APPDATA").replace("\\","/")
	if shots or "--legacy" in args:
		if not directory.is_absolute_path() or not directory.contains("/.tools/"):
			push_error("截屏和旧档验证只允许临时 APPDATA")
			quit(1)
			return
		if shots and DisplayServer.get_name()=="headless":
			push_error("截屏需要图形驱动")
			quit(1)
			return
	if "--legacy" in args: _legacy()
	_catalog()
	await _walks()
	await _field()
	print("P25_02 checks=",checks," errors=",errors," stages=",stages," walks=",walks," poses=",samples," shots=",shots)
	quit(0 if errors==0 else 1)


func _legacy() -> void:
	var old := Journey.new()
	old.restore(directory.path_join("v16-before.json"))
	_check(old.VERSION==17 and old.loaded and old.error=="" and old.seen.size()==88,"V16 老档")
	_check(old.hero=="c2" and old.zone=="mangrove" and old.feet==Vector2(636,505) and old.tide_phase==2,"原地图位置")
	_check(old.coins==4621 and old.marks.size()==10 and old.cooldowns=={"bay03":9.25},"金额、标记和本区冷却")
	for i in 120:
		_check(old.seen.has(Habitats.IDS[i])==(i<88),"目击 "+str(i))
	_check(old.marks.has_all(["field_boltisle_nest","field_coral_tablet","pair_done_sprout","field_coral_shell","rec_done_ranger"]),"原标志")
	for id: String in Habitats.IDS.slice(88): old.discover(id)
	old.file_path=directory.path_join("v17-after.json")
	_check(old.save(),"另存 120 族目击")
	var read:=Journey.new()
	read.restore(old.file_path)
	_check(read.loaded and old.seen==read.seen and old.marks==read.marks and old.cooldowns==read.cooldowns,"120 族重读")
	print("V16 88 -> ",read.seen.size()," old marks=",read.marks.size())


func _catalog() -> void:
	_check(Habitats.IDS.size()==120 and Habitats.DATA.size()==120 and Species.WILD==Habitats.IDS,"总数和原编号")
	_check(Habits.RHYTHM.size()==120 and Life.HINTS.size()==120 and Life.RECORDS.size()==120,"线索、节律与家族")
	var hints:={}
	var seen:={}
	var book:=Book.new()
	root.add_child(book)
	book.hide()
	var view:=Journey.new()
	book.browse(view)
	for id: String in Habitats.IDS:
		_check(not hints.has(Life.HINTS[id]) and Life.HINTS[id].length()<=19,id+" 线索")
		hints[Life.HINTS[id]]=true
		_check(Life.RECORDS[id].size()==Forms.count_for(id) and Habits.gait(id)!="",id+" 阶段和步态")
		for text: Array in Life.RECORDS[id]:
			stages+=1
			var lines:=book._bio_lines(text[2])
			_check(not seen.has(text[2]) and "".join(lines)==text[2] and lines[0].right(1) in ["，","。"],id+" 独立观察和断行")
			seen[text[2]]=true
			for s: String in lines: _check(book.regular.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<=414,id+" 文字宽度")
	_check(stages==344,"344 份记录")
	for i in 12:
		var id: String=Habitats.IDS[88+i]
		var z: String=ZONES[i]
		var sky:=z in Aerial.NAMES
		_check(id=="bud%02d"%(i+1) and Forms.title(id,0)==FIRST[i] and Species.DATA[id][0]==FIRST[i],id+" 对应")
		_check(Habitats.zones(id)==[z] and not Habitats.trace(id) and Life.RECORDS[id].size()==3,id+" 常规明雷")
		_check(Groups.matches(id,{},Groups.ALL,"world_sky")==sky and Groups.matches(id,{},Groups.ALL,"world_coast")!=sky,id+" 世界筛选")
		_check(Journey.Hunt.valid_site(z,id) and not Journey.Hunt.valid_site("town",id),id+" 珍稀寻踪")
		var found:=0
		for area: String in Habitats.ZONES:
			if id in Habitats.members(area): found+=1
		_check(found==1,id+" 唯一巢位")
	_check(Forms.title("bud",0)=="芽冠鹿","保留旧 bud")
	book.free()


func _grid(land) -> AStarGrid2D:
	var grid:=AStarGrid2D.new()
	grid.region=Rect2i(Vector2i.ZERO,Vector2i(1536,1024)/GRID)
	grid.cell_size=Vector2(GRID,GRID)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			if not land._can_stand(Vector2(x,y)*GRID): grid.set_point_solid(Vector2i(x,y))
	return grid


func _travel(world, start: Vector2, nest: Vector2) -> bool:
	var z:String=world.current_zone
	var land=world.town
	if not boards.has(z): boards[z]=_grid(land)
	var grid:AStarGrid2D=boards[z]
	var path:=grid.get_point_path(Vector2i((start/GRID).round()),Vector2i((nest/GRID).round()))
	if path.is_empty(): return false
	path.append(nest)
	for at in path:
		var step:Vector2=at-world.player.position
		if step.length()<.01: continue
		var speed:=Explorer.MOVE_SPEED
		if z in Aerial.NAMES: speed*=land.wind_speed(world.player.position,step.normalized())
		world._advance(step,step.length()/speed)
		if not world._can_stand(world.player.position) or world.player.position.distance_to(at)>3.: return false
	return world.player.position.distance_to(nest)<.1


func _posing(id: String, land, p: Vector2) -> void:
	for stage in 3:
		var form:=Catalog.get_form(id,stage)
		if form.is_empty():
			_check(false,id+" 缺图集")
			continue
		_check(form.normal==Atlas.texture(id,stage) and form.rare==Atlas.texture(id,stage,true) and
			not form.normal.region.intersects(form.rare.region),id+" 普通与珍稀")
		var ok:=true
		for i in 192:
			var pose:=Trail.sample(form,i*Trail.CYCLE/192)
			var camera:=Walk._view(pose,Vector2(896,504))
			if pose.origin!=p or camera.size!=Vector2(448,252): ok=false
			for at: Vector2 in [pose.wild.feet,pose.pair.pet,pose.pair.leader]:
				if not land._can_stand(at) or (pose.zone in Aerial.NAMES and land.gliding(at)): ok=false
				if not camera.has_point(at) or not camera.has_point(at-Vector2(0,55)): ok=false
			samples+=1
		_check(ok,id+" 第 "+str(stage)+" 阶取景碰撞和缩放")


func _location(land,z: String,id: String,p: Vector2) -> void:
	var sky:=z in Aerial.NAMES
	var layout=Aerial if sky else Bay
	_check(land._can_stand(p) and land.area_at(p)==Habitats.spot(id) and Guide.point(id,z)==p,id+" 真实落点和图鉴")
	var clearance:=INF
	var anchors:Array=land.sites.values()
	anchors.append(land.spawn_position())
	for row in Slots.SITES[z]: anchors.append(row[1])
	for duo in Duos.SITES.values():
		if duo.zone==z: anchors.append(duo.at)
	for story in Chapters.STORIES.values():
		for stop in story.steps:
			if stop.zone==z: anchors.append(stop.at)
	for gate in layout.gates(z):
		anchors.append(gate.pos)
		for reverse in layout.gates(gate.to):
			if reverse.to==z: anchors.append(reverse.arrival)
	for q:Vector2 in anchors: clearance=minf(clearance,p.distance_to(q))
	var radius:float=Habits.RHYTHM[id][0]
	_check(clearance>radius+70.,id+" 旧站点距离 "+str(clearance))
	for other: String in land.positions:
		if other==id: continue
		_check(p.distance_to(land._nests[other])>radius+Habits.RHYTHM[other][0]+20,id+" 不挤占 "+other)
	print("NEST ",id," ",z," ",p," margin=",snappedf(clearance-radius,.1))
	_posing(id,land,p)
	for level in (1 if sky else 3):
		if not sky: _check(land.set_tide(level,p)==p,id+" 潮位 "+str(level))
		var valid:=true
		var reach:=0.
		var rests:=false
		for i in 450:
			land.advance(1./30.,land.spawn_position(),true)
			var now:Vector2=land.positions[id]
			var dist:=now.distance_to(p)
			reach=maxf(reach,dist)
			rests=rests or land.activity(id)==Habits.RHYTHM[id][3]
			if not land._can_stand(now) or dist>radius+.1 or (sky and land.gliding(now)): valid=false
		_check(valid and reach>8 and rests,id+" 活动范围与休息 "+str(level))
		_check(land.advance(.01,land.positions[id],true)==id,id+" 可接战")
		land.hidden_for[id]=.1
		land.advance(.25,p,true)
		_check(not land.is_present(id),id+" 留在原地不刷新")
		land.advance(.25,land.spawn_position(),true)
		_check(land.is_present(id),id+" 离开可刷新")


func _walks() -> void:
	var world:=Explorer.new()
	root.add_child(world)
	for hero in ["a1","c2"]:
		world.start(hero)
		world.set_physics_process(false)
		for id: String in Habitats.IDS.slice(88,100):
			var z:=Habitats.zone(id)
			world.visit_zone(z,Vector2(-100,-100),{},true)
			var land=world.town
			var p: Vector2=land._nests[id]
			if _travel(world,world.player.position,p): walks+=1
			else: _check(false,id+hero+" 出生点实走")
			if hero=="a1": _location(land,z,id,p)
			if shots and hero=="c2":
				for d in [Vector2(-107,24),Vector2(110,24),Vector2(-88,-54),Vector2(88,-54),Vector2(0,95)]:
					if world._can_stand(p+d):
						world.player.position=p+d
						world._face(-d.normalized())
						break
				for tick in 45: land.advance(1./30.,world.player.position,false)
				_check(land._biology.actors.has(id),id+" 巢边生态绘制")
				world._follow_player()
				world.camera.force_update_scroll()
				await _photo(id)
	_check(walks==24,"两主角从出生点实走 24 次")
	world.free()


func _photo(key: String) -> void:
	if not shots: return
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	_check(pic.get_size()==Vector2i(1280,720) and pic.save_png(directory.path_join(key+".png"))==OK,"截图 "+key)


func _key(key: Key) -> void:
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=key
	ui._input(event)


func _click(where: Vector2) -> void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=where
	ui._input(e)


func _arrive(z: String, kind: String) -> void:
	var p:=Vector2.ZERO
	for row:Array in Slots.SITES[z]:
		if row[0]==kind: p=row[1]
	ui._go(z,p)
	ui.course.reset()
	ui.message_time=0.
	ui.explorer.player.position=p
	ui.explorer._follow_player()
	ui.explorer.camera.force_update_scroll()
	ui.field.tick(ui,.01)
	_check(p!=Vector2.ZERO and ui.explorer._can_stand(p) and ui._context()=="field",z+" "+kind+" 原入口")


func _trail(z: String, id: String) -> void:
	_arrive(z,"trail")
	_key(KEY_ENTER)
	_check(ui.field.layer.track==id,z+" 追踪")
	ui.explorer.player.position=ui.explorer.town.positions[id]
	ui.field.tick(ui,.01)
	_check(j.marks.has("field_"+z+"_trail") and ui.field.layer.track=="",z+" 找到原物种")


func _nest(z: String, id: String) -> void:
	_arrive(z,"nest")
	_key(KEY_ENTER)
	var panel=ui.field.page
	if panel==null:
		_check(false,z+" 寻巢未打开")
		return
	_check(panel.species==id and panel.phase=="observe",z+" 初访")
	_key(KEY_3)
	_check(panel._message==Clues.FINDINGS[id][2],z+" 落叶")
	await _photo(z+"-observe")
	_key(KEY_3)
	_check(panel._seen.size()==1,z+" 同一处不能重复")
	_click(panel.SPOTS[0])
	_check(panel.phase=="feed" and panel._message==Clues.FINDINGS[id][0],z+" 鼠标选第二处")
	await _photo(z+"-feed")
	_key(KEY_ESCAPE)
	_check(not j.marks.has("field_"+z+"_nest"),z+" 取消不发奖")
	_key(KEY_ENTER)
	_key(KEY_2)
	_check(ui.field.page._message==Clues.FINDINGS[id][1],z+" 羽毛")
	_key(KEY_1)
	_key(KEY_ENTER)
	_check(j.marks.has("field_"+z+"_nest"),z+" 已投喂")
	var bag:Dictionary=j.bag.duplicate()
	_key(KEY_ENTER)
	_check(ui.field.page.phase=="lure" and ui.field.page._fed,z+" 回访保留诱出")
	await _photo(z+"-return")
	_key(KEY_ESCAPE)
	_check(bag==j.bag,z+" 不重复发奖")


func _field() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	ui.sound.audible=false
	ui.sound.stop_all()
	ui._embark()
	ui.explorer.set_physics_process(false)
	ui.show_help=false
	ui._set_view(false)
	j=ui.journey
	var clue:=Clues.nest_line("ex50",j.marks,0)
	await _nest("meadow","ex50")
	_trail("meadow","oat")
	_check(Clues.nest_line("ex50",j.marks,0)!=clue,"先看软巢再追蹄印")
	_arrive("meadow","nest")
	_key(KEY_ENTER)
	await _photo("meadow-found")
	_key(KEY_ESCAPE)
	_arrive("shore","rock")
	for i in 3: _key(KEY_ENTER)
	_check(j.marks.has("field_shore_rock"),"潮纹石开箱")
	var before:=ui.field._groove(j) as String
	var bag:Dictionary=j.bag.duplicate()
	_trail("shore","crag")
	_arrive("shore","rock")
	ui.explorer.player.position+=Vector2(44,0)
	ui.explorer._face(Vector2.LEFT)
	_key(KEY_ENTER)
	_check(ui.field._groove(j)!=before and j.bag.tonic==bag.tonic,"浅槽随旧印记变化")
	await _photo("shore-growth")
	j.marks.pair_done_sprout=true
	await _nest("mangrove","bay03")
	var clues:={}
	for phase in [0,1,2,3]:
		j.tide_phase=phase
		_arrive("mangrove","nest")
		ui.explorer.town.set_tide(ui.bay.level(j),ui.explorer.player.position)
		_key(KEY_ENTER)
		var panel=ui.field.page
		_check(panel._tide==ui.bay.level(j) and panel._flags.has("pair_done_sprout"),"取真实水位")
		clues[Clues.nest_line("bay03",panel._flags,panel._tide)]=true
		await _photo("tide"+str(phase))
		_key(KEY_ESCAPE)
		var at:Vector2=Duos.SITES.sprout.at+Vector2(43,0)
		ui.explorer.player.position=at
		ui.explorer._face(Vector2.LEFT)
		ui.explorer._follow_player()
		ui.explorer.camera.force_update_scroll()
		ui.field.tick(ui,.01)
		_check(ui.explorer._can_stand(at) and ui._context()=="return16" and ui.homecoming.near(ui).get("id","")=="sprout","原苗床回访 "+str(phase))
		await _photo("bed"+str(phase))
	_check(clues.size()==3,"三潮与回落平潮")
	await _nest("boltisle","sky15")
	j.marks.sky_altar=true
	for k in ["shell","tablet"]:
		_arrive("coral",k)
		_key(KEY_ENTER)
		_check(j.marks.has("field_coral_"+k),"珊瑚墓园原奖励 "+k)
		var old:Dictionary=j.bag.duplicate()
		_key(KEY_ENTER)
		_check(old==j.bag,"旧奖励不重复 "+k)
	var gate:Vector2=ui.homecoming.Log.BloomRoute.LANDING
	ui.explorer.player.position=gate
	_check(ui.explorer._can_stand(gate) and ui.homecoming.near(ui).get("kind","")=="bloom","干礁入口独立")
	var land=ui.explorer.town
	for id:String in ui.explorer.town._nests:
		var gap:float=gate.distance_to(land._nests[id])-Habits.RHYTHM[id][0]
		_check(gap>(70. if id=="bud11" else land.CONTACT),"干礁落脚点避开 "+id)
	# 旧巢的活动半径是宽松上限。沿干礁实际交互圈驻足，逐潮检查护巢反应是否侵入。
	for tide in 3:
		_check(land.set_tide(tide,gate)==gate,"干礁三潮落脚 "+str(tide))
		var nearest:=INF
		for i in 8:
			var q:Vector2=gate+Vector2.from_angle(TAU*i/8.)*(ui.homecoming.DISTANCE-1.)
			if not land._can_stand(q):continue
			for frame in 120:
				if land.advance(1./30.,q,true)!="": nearest=0.
				for point:Vector2 in land.positions.values():
					nearest=minf(nearest,point.distance_to(gate))
		_check(nearest>ui.homecoming.DISTANCE+land.CONTACT and nearest<INF,"干礁整圈可交互 "+str(nearest))
		print("LANDING tide=",tide," nearest=",snappedf(nearest,.1))
	_check(j.file_path.is_empty(),"不接触正常存档")
	current_scene.queue_free()
	await process_frame
