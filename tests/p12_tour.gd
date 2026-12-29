extends SceneTree
## 在隔离存档中复测借用、委托、同族栖息地、收养、静观、隐藏区域和正式战斗。
## --shots / --frames 仅用于记录实机画面，不改变战斗与进化结算。
const Journey = preload("res://core/journey.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const NPC = preload("res://world/residents.gd")
const Jobs = preload("res://core/commissions.gd")
const Gear = preload("res://core/gear.gd")
const Places = preload("res://core/habitats.gd")
var life
const DT := 1.0/60.0
var ui
var ex
var journey
var errors := 0
var checks := 0
var shots := false
var film := false
var output := ""
var frames := 0
var tag := ""
var args := OS.get_cmdline_user_args()


func _initialize() -> void:
	seed(4218)
	tag = str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	root.set_meta("journey_file","user://habitats-test-"+tag+".json")
	root.set_meta("review_file","")
	shots = "--shots" in args
	film = "--frames" in args
	output = ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"):
		output = OS.get_executable_path().get_base_dir().get_base_dir()
	if film:
		if DirAccess.make_dir_recursive_absolute(output.path_join("habitats-frames")) != OK:
			quit(1)
			return
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("habitats " + reason)
		errors += 1


func _key(key: Key) -> void:
	for down in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.pressed = down
		root.push_input(ev,true)


func _click(at: Vector2) -> void:
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.pressed = down
		root.push_input(ev,true)


func _record(count: int, label := "") -> void:
	if film and label: print("SHOT ",frames," ",label)
	for i in count:
		ui._process(DT)
		if ui.comic != null:
			ui.comic.set_process(false)
			ui.comic._process(DT)
		if ui.duel != null: ui.duel._process(DT)
		if ui.bag_panel!=null: ui.bag_panel._process(DT)
		if life.props!=null: life.props._process(DT)
		var picture := shots and i==count-1 and not label.is_empty()
		if film or picture:
			await process_frame
			await RenderingServer.frame_post_draw
			var rendered := root.get_texture().get_image()
			if picture: _check(rendered.save_png(output.path_join("habitats-"+label+".png"))==OK,label)
			if film and rendered.save_jpg(output.path_join("habitats-frames/%05d.jpg" % frames),0.97)!=OK:
				errors += 1
		frames += 1


func _choice() -> void:
	for i in 900:
		if ui.duel.runner.phase=="replace": _key(KEY_ENTER)
		if ui.duel.runner.phase in ["choice","result"]: return
		ui.duel._process(0.09)
	_check(false,"行动超时")


func _spot(id:String, offset:=Vector2.ZERO) -> void:
	for place in NPC.sites(journey.zone):
		if place.id!=id: continue
		if offset==Vector2.ZERO:
			for delta in [Vector2(0,49),Vector2(-45,12),Vector2(48,6),Vector2(0,-46)]:
				if ex._can_stand(place.pos+delta) and life.residents.nearby(place.pos+delta).get("id","")==id:
					offset=delta
					break
		ui._visit(place.pos+offset)
		ui.grace=300
		ui.message_time=0
		ui._process(DT)
		_check(ui.mode==ui.Mode.WALK and life.nearby(ui).get("id","")==id,"interaction "+id)
		return
	_check(false,"地点未找到 "+id)


func _inside(key:String) -> void:
	var pt:Vector2=life.props.pins[key]
	# 从互动点南侧靠近，保留立绘或道具的展示空间。
	for delta in [Vector2(0,82),Vector2(-64,34),Vector2(64,34),Vector2.ZERO]:
		if key=="exit": delta=Vector2(0,-34)
		if ex._can_stand(pt+delta):
			ex.player.position=pt+delta
			break
	ex._follow_player()
	ex.camera.force_update_scroll()
	ex.set_companion(journey.party[0],journey.following,true)
	_check(life.props.nearby(ex.player.position)==key,"触发 "+key)


func _steps(direction:Vector2,steps:int) -> void:
	for i in steps:
		ex._advance(direction,DT)
		ex.camera.force_update_scroll()
		await _record(1)


func _room(id:String) -> void:
	_spot(id,Vector2(0,26))
	_key(KEY_ENTER)
	_check(life.room==id and ex.current_zone==id,"进入 "+id)
	await _steps(Vector2.UP,45)
	await _record(38,id)
	if id in Jobs.STAFF:
		_inside("counter")
		_key(KEY_ENTER)
		_check(life.panel!=null and life.panel.scene=="talk","柜台 "+id)


func _go_to(spot: Vector2, distance:=0.0) -> void:
	var choice:=spot
	if distance>0:
		for i in 24:
			var p:Vector2=spot+Vector2.DOWN.rotated(i*PI/12)*distance
			if not ex._can_stand(p): continue
			var clear:=true
			for id in ex.town.positions:
				if ex.town.is_present(id) and ex.town.positions[id].distance_to(p)<62:
					clear=false
					break
			if clear:
				choice=p
				break
	_check(ex._can_stand(choice),"可站立 "+str(choice))
	ex.player.position=choice
	ex._follow_player()
	ex.camera.force_update_scroll()
	ui.message_time=0
	ui.grace=3.0


func _loan() -> void:
	_key(KEY_K)
	_key(KEY_V)
	_click(ui.FOLIO.get_center())
	_click(ui.MOTION_ROOM.get_center())
	_check(ui.mode==ui.Mode.SELECT and ui.gallery==null and ui.motion_room==null,"选角页无旧入口")
	await _record(64,"arrival")
	_key(KEY_ENTER)
	ex=ui.explorer
	ex.set_physics_process(false)
	_key(KEY_K)
	_check(ui.mode==ui.Mode.LIFE and life.panel.tab=="map","航图开放，出海尚未解锁")
	_key(KEY_ESCAPE)
	_key(KEY_V)
	_key(KEY_B)
	_check(ui.mode==ui.Mode.WALK and ui.duel==null,"探索隐藏验收与训练")
	_check(journey.collection().is_empty() and journey.party[0].loan and journey.party[1].loan,"两只借用开局")
	_key(KEY_ESCAPE)
	await _record(47,"menu")
	_click(ui.MATCH_KEY.get_center())
	_check(ui.mode==ui.Mode.BOOK,"旧练习位置换成挑战手册")
	_key(KEY_ESCAPE)
	_key(KEY_Q)
	_key(KEY_A)
	_check(life.panel.scene=="adopt","委托簿预览")
	_key(KEY_ENTER)
	_check(ui.mode==ui.Mode.MAP and ui.places[ui.chart_index].site=="lab" and not journey.marks.has("adopt_start"),"城内找研究所")
	_key(KEY_ESCAPE)
	await _room("lab")
	await _record(67,"researcher")
	_key(KEY_A)
	await _record(90,"adoption")
	_key(KEY_ENTER)
	_check(journey.marks.has("adopt_start") and journey.tracked=="adopt","接取收养")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_check(life.room=="" and ui.mode==ui.Mode.WALK,"离开研究所")


func _stamps() -> void:
	_key(KEY_G)
	_key(KEY_M)
	_check(ui.places[ui.chart_index].species=="ember","草原目标")
	await _record(64,"meadow")
	_key(KEY_E)
	var second:int=ui.chart_index
	_key(KEY_Q)
	_check(ui.chart_index!=second and ui._map_line(ui.chart_index).has_area(),"分页按钮")
	_key(KEY_ESCAPE)
	for id:String in ["ember","tide"]:
		if id=="tide": _key(KEY_L)
		var pos:Vector2=ex.town.NESTS[id]
		_go_to(pos,112)
		await _record(34,id)
		_check(not journey.marks.has("adopt_"+id),"短暂停步不足")
		await _record(48,id+"-prints")
		_check(journey.marks.has("adopt_"+id),"足迹 "+id)
		var saved:=Journey.new()
		saved.restore(journey.file_path)
		_check(saved.loaded and saved.tracked=="adopt" and saved.marks.has("adopt_"+id) and saved.party[0].loan,"重读委托 "+id)
	_key(KEY_Q)
	_key(KEY_A)
	await _record(62,"prints")
	_key(KEY_ENTER)
	_check(not journey.marks.has("adopted") and ui.mode==ui.Mode.MAP,"远程不能签字")
	_key(KEY_ESCAPE)
	_key(KEY_G)
	await _room("lab")
	_key(KEY_A)
	var old:Array=journey.party.duplicate(true)
	await _record(72,"sign")
	_key(KEY_ENTER)
	await _record(95,"signed")
	_check(ui.film!=null and ui.film.reel==0,"正式签字后播放同一页上的脚印")
	if ui.film!=null: _key(KEY_ESCAPE)
	_check(journey.marks.has("adopted") and journey.collection().size()==2 and journey.tracked=="","正式收养")
	_check(not journey.adopt_pair() and Jobs.count(journey,"prints")==0,"不重复，不冒充捕获")
	for i in 2:
		old[i].loan=false
		_check(journey.party[i]==old[i],"只转换所有权")
	var saved:=Journey.new()
	saved.restore(journey.file_path)
	_check(saved.loaded and saved.party==journey.party and saved.marks.has("adopted"),"正式收养重读")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_check(life.room=="" and ui.mode==ui.Mode.WALK,"签字后返回")


func _tracks() -> void:
	_key(KEY_G)
	var id:="ex39"
	_go_to(ex.town.NESTS[id],85)
	_key(KEY_F)
	ui.guide._select(Species.WILD.find(id))
	_key(KEY_B)
	_check(ui.guide.regional and ui.guide.unit.id==id,"按地貌")
	await _record(71,"clues")
	_key(KEY_M)
	_check(ui.mode==ui.Mode.MAP and ui.places[ui.chart_index].species==id,"按足迹找")
	await _record(58,"trailmap")
	_key(KEY_ESCAPE)
	ui.grace=6
	await _record(33,"tracks")
	_check(not ex.town.is_present(id) and not journey.seen.has(id),"未现身不提前登记")
	await _record(67,"emerge")
	_check(ex.town.is_present(id) and journey.seen.has(id),"停步现身")
	_go_to(ex.town.positions[id])
	ui.grace=0
	ui._process(.001)
	var d=ui.duel
	d.set_process(false)
	_choice()
	_check(d.state.wild and d.state.teams[1][0].id==id,"注视后接触")
	await _record(70,"battle")
	var probe:=RandomNumberGenerator.new()
	for i in 256:
		probe.seed=i
		if probe.randi_range(1,100)<=d.state.chance:
			d.runner._duel.rng.seed=i
			break
	_key(KEY_C)
	await _record(50,"capture")
	_choice()
	await _record(73,"result")
	_check(d.state.outcome=="caught" and journey.coins==180 and journey.marks.has("catalog_3"),"捕获触发三族奖励")
	_key(KEY_ENTER)
	if ui.comic!=null: _key(KEY_ESCAPE)
	_key(KEY_F)
	ui.guide._select(Species.WILD.find(id))
	_key(KEY_I)
	await _record(75,"ecology")
	_key(KEY_C)
	await _record(82,"progress")
	_key(KEY_ESCAPE)
	if ui.mode==ui.Mode.GUIDE: _key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK,"图鉴返回")


func _branches() -> void:
	_key(KEY_L)
	_key(KEY_F)
	ui.guide._select(Species.WILD.find("ex44"))
	_key(KEY_M)
	_check(ui.mode==ui.Mode.MAP and ui.places[ui.chart_index].get("site","")=="grotto","定位到北崖入口")
	_key(KEY_ESCAPE)
	await _room("grotto")
	_go_to(Vector2(768,489))
	await _record(86,"grotto-whale")
	_go_to(Vector2(1169,494))
	await _record(85,"jelly")
	_key(KEY_ENTER)
	ui.duel.set_process(false)
	_choice()
	_check(ui.duel.state.teams[1][0].id=="ex44","岸边遇幽铃水母")
	_key(KEY_F)
	_choice()
	_check(ui.duel.state.outcome=="escaped","逃脱")
	await _record(22)
	_key(KEY_ENTER)
	_check(life.room=="grotto" and not journey.marks.has("grotto_wild"),"隐藏区返回")
	_key(KEY_ESCAPE)
	_key(KEY_L)
	for i in [1,2,3]:
		_spot("rune"+str(i))
		_key(KEY_ENTER)
		if ui.mode==ui.Mode.LIFE: _key(KEY_ESCAPE)
	_check(journey.marks.has("rune3"),"循石碑开林门")
	await _room("grove")
	_go_to(Vector2(525,663))
	await _record(81,"grove-herd")
	_go_to(Vector2(831,500))
	await _record(85,"grove-wing")
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK and journey.seen.has("ex36") and journey.seen.has("ex23"),"记录林中生灵")


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	journey=ui.journey
	life=ui.life
	await _loan()
	await _stamps()
	await _tracks()
	await _branches()
	print("P12_TOUR checks=",checks," errors=",errors," frames=",frames)
	quit(0 if errors==0 else 1)
