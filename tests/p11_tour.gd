extends SceneTree
## 在隔离存档中走过三间屋、两处支路、委托、研究和装备。
## --shots / --frames 仅用于记录实机画面，不改变战斗与进化结算。
const Journey = preload("res://core/journey.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const NPC = preload("res://world/residents.gd")
const Jobs = preload("res://core/commissions.gd")
const Gear = preload("res://core/gear.gd")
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
	root.set_meta("journey_file","user://townlife-test-"+tag+".json")
	root.set_meta("review_file","")
	shots = "--shots" in args
	film = "--frames" in args
	output = ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"):
		output = OS.get_executable_path().get_base_dir().get_base_dir()
	if film:
		if DirAccess.make_dir_recursive_absolute(output.path_join("townlife-frames")) != OK:
			quit(1)
			return
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("townlife " + reason)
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
			if picture: _check(rendered.save_png(output.path_join("townlife-"+label+".png"))==OK,label)
			if film and rendered.save_jpg(output.path_join("townlife-frames/%05d.jpg" % frames),0.97)!=OK:
				errors += 1
		frames += 1


func _choice() -> void:
	for i in 900:
		if ui.duel.runner.phase=="replace": _key(KEY_ENTER)
		if ui.duel.runner.phase in ["choice","result"]: return
		ui.duel._process(0.09)
	_check(false,"行动超时")


func _act() -> void:
	var d = ui.duel
	if d.state.vault=="boss" and d.state.charging and not d.state.teams[0][d.state.active[0]].guard and d.moves[2].enabled and d.runner.forecast()[0]==1:
		_key(KEY_3)
		return
	if d.state.boss:
		for target in [2,1,0]:
			if d.state.parts[target].hp > 0:
				_key([KEY_Q,KEY_W,KEY_E][target])
				break
	var best := -1
	var guard := -1
	for i in 4:
		var m: Dictionary = d.moves[i]
		if not m.enabled: continue
		if m.kind != "attack":
			guard = i
		elif best == -1 or m.damage > d.moves[best].damage:
			best = i
	if best == -1: best = guard
	_check(best!=-1,"有可行动的招式")
	if best!=-1: _key([KEY_1,KEY_2,KEY_3,KEY_4][best])


func _win() -> void:
	for i in 200:
		_choice()
		if ui.duel.runner.phase == "result": break
		_act()
	_check(ui.duel.state.outcome=="won","胜利")


func _unit(id: String,level: int) -> Dictionary:
	var u := Species.make(id)
	u.iv = [2,2,2,2,2,2]
	u["trait"] = {"name":"专注"}
	Growth.ensure(u)
	while u.level<level: Growth.award(u,Growth.needed(u.level))
	if level>=5: _check(Growth.equip(u,3,8),"解锁专属")
	return u


func _setup() -> void:
	journey.party.clear()
	for id in ["tide","oat","spark","crag","ex10","ember"]:
		journey.party.append(_unit(id,14))
	for id in ["reed","lamp","ex31","spark","ex42","ray"]:
		journey.storage.append(_unit(id,6))
	journey.collect_evolutions()
	journey.evolutions.clear()
	journey.heal()
	ui._save()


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


func _office() -> void:
	await _record(39,"town")
	await _steps(Vector2.LEFT,38)
	await _steps(Vector2.UP,25)
	await _record(37,"arrival")
	_check(life.nearby(ui).get("id","")=="station","步行前往钟楼")
	_key(KEY_ENTER)
	_check(life.room=="station","潮汐站入口")
	await _steps(Vector2.UP,78)
	await _record(31,"station")
	_check(life.props.nearby(ex.player.position)=="counter","步行至柜台")
	_key(KEY_ENTER)
	await _record(57,"host")
	_key(KEY_ENTER)
	_check(journey.marks.has("board") and life.panel.scene=="list","登记")
	_key(KEY_1)
	_key(KEY_ENTER)
	_key(KEY_2)
	_key(KEY_ENTER)
	await _record(79,"board")
	_check(journey.tracked=="watch" and journey.marks.has("job_prints"),"多委托和追踪")
	_key(KEY_4)
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK and life.room=="station","关委托簿")
	var copy:=Journey.new()
	copy.restore(journey.file_path)
	_check(copy.loaded and copy.zone=="town" and copy.feet.distance_to(life.at_door)<1,"存于门口")
	_inside("exit")
	_key(KEY_ENTER)
	_check(life.room=="" and ex.current_zone=="town","出门返回")
	_key(KEY_M)
	_check(ui.places[ui.chart_index].get("site","")=="smith","工坊标记")
	await _record(52,"map")
	_key(KEY_ESCAPE)


func _store() -> void:
	await _room("smith")
	_key(KEY_ENTER)
	_check(life.panel.shop,"装备工坊打开")
	await _record(70,"trade")
	_key(KEY_ENTER)
	_check(life.panel.buying and journey.coins==120,"待确认")
	_key(KEY_ENTER)
	_check(journey.coins==20 and journey.gear_bag.fang==1,"成交")
	_key(KEY_TAB)
	_key(KEY_ENTER)
	_check(journey.party[0].get("gear","")=="fang","穿戴")
	await _record(73,"wear")
	_key(KEY_ESCAPE)
	_key(KEY_Q)
	_check(life.panel.index==3,"定位当前委托")
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_check(journey.coins==65 and journey.marks.has("paid_dress"),"领取且去重")
	await _record(42,"paid")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_key(KEY_U)
	_key(KEY_X)
	_check(not journey.party[0].has("gear"),"卸下")
	_key(KEY_ENTER)
	_key(KEY_U)
	_check(ui.mode==ui.Mode.WALK and journey.party[0].get("gear","")=="fang","U 切换")
	_setup()
	_check(journey.grant(0,"bell") and journey.wear(journey.party[0],"bell"),"准备战斗样本")
	_key(KEY_Q)
	_key(KEY_1)
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)


func _research() -> void:
	await _room("lab")
	_key(KEY_I)
	_key(KEY_RIGHT)
	await _record(54,"judge")
	_check(life.panel.scene=="judge" and life.panel.preview==1,"鉴定伙伴")
	_key(KEY_ESCAPE)
	_key(KEY_ENTER)
	_check(ui.mode==ui.Mode.GUIDE,"研究所图鉴")
	_key(KEY_I)
	await _record(71,"guide")
	_key(KEY_ESCAPE)
	if ui.mode==ui.Mode.GUIDE: _key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK and life.room=="lab","图鉴返回")
	_key(KEY_ESCAPE)
	_spot("cafe")
	_key(KEY_ENTER)
	await _record(59,"cafe")
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_check(journey.tracked=="leaves","激活咖啡师委托")
	await _record(53,"resident")
	_key(KEY_ESCAPE)
	_key(KEY_G)
	_key(KEY_M)
	_check(ui.places[ui.chart_index].get("site","")=="herb1","地图追踪")
	_key(KEY_ESCAPE)
	for i in range(1,4):
		_spot("herb"+str(i))
		if i==2: await _record(46,"grass")
		_key(KEY_ENTER)
		_check(journey.marks.has("herb"+str(i)),"取得香草")
	_key(KEY_Q)
	_key(KEY_ENTER)
	_check(journey.gear_bag.get("bud",0)==1,"收到春芽种子")
	await _record(53,"gift")
	_key(KEY_ESCAPE)
	# 校验静观必须停步，且不同家族各计一次。
	var originals:Dictionary=ex.town.positions.duplicate()
	for i in 3:
		ex.town.positions[Species.WILD[i]]=ex.player.position+Vector2(0,145)
	for i in 8: life.observe(ui,.1)
	_check(Jobs.count(journey,"watch")==0,"静观不足一秒")
	for i in 7: life.observe(ui,.1)
	_check(Jobs.count(journey,"watch")==3,"静观三种精灵")
	ex.town.positions.assign(originals)
	_key(KEY_L)
	for tag in ["buoy1","buoy2","buoy3","letter"]:
		_spot(tag)
		_key(KEY_ENTER)
		_check(journey.marks.has(tag),"处理物件 "+tag)


func _caverns() -> void:
	await _room("grotto")
	_inside("treasure")
	await _record(42,"cache")
	_key(KEY_ENTER)
	_check(journey.gear_bag.get("anchor",0)==1 and not life.props.offered("treasure"),"洞穴宝箱")
	_inside("secret")
	ui.message_time=0
	await _record(49,"rare")
	_key(KEY_ENTER)
	var d=ui.duel
	d.set_process(false)
	_choice()
	_check(d.state.wild and d.state.teams[1][0].id=="spark","特殊遭遇")
	_key(KEY_H)
	await _record(55,"effects")
	_key(KEY_ESCAPE)
	_check(d.tools.page.is_empty() and not d.runner.paused,"关闭状态")
	await _record(40,"battle")
	_key(KEY_1)
	await _record(42,"hit")
	_win()
	await _record(31,"result")
	_key(KEY_B)
	await _record(68,"stats")
	_key(KEY_ESCAPE)
	if ui.mode==ui.Mode.DUEL: _key(KEY_ENTER)
	_check(life.room=="grotto" and journey.marks.has("grotto_wild"),"战后留在支路")
	_key(KEY_ESCAPE)
	_key(KEY_L)
	_spot("grove")
	_key(KEY_ENTER)
	_check(life.room=="" and journey.marks.has("met_rune"),"秘境未解锁")
	_key(KEY_Q)
	if life.panel.tab==0: _key(KEY_TAB)
	_key(KEY_5)
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	_spot("rune2")
	_key(KEY_ENTER)
	_check(not journey.marks.has("rune2"),"乱序不解锁")
	for id in ["rune1","rune2","rune3"]:
		_spot(id)
		if id=="rune1": await _record(51,"woods")
		_key(KEY_ENTER)
		_check(journey.marks.has(id),"点亮 "+id)
	await _room("grove")
	_inside("treasure")
	_key(KEY_ENTER)
	await _record(56,"secret")
	_check(journey.gear_bag.get("thorn",0)==1 and Jobs.status(journey,"wood")=="可领取","宝箱解锁")
	_key(KEY_ESCAPE)
	_key(KEY_Q)
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	_check(journey.marks.has("paid_wood"),"秘境奖励")
	_key(KEY_U)
	_key(KEY_TAB)
	await _record(54,"inventory")
	_key(KEY_ESCAPE)
	ui._save()
	var saved:=Journey.new()
	saved.restore(journey.file_path)
	_check(saved.loaded and saved.marks==journey.marks and saved.coins==journey.coins and saved.gear_bag==journey.gear_bag and saved.party[0].get("gear","")=="bell","保存并重读")


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	journey=ui.journey
	life=ui.life
	_key(KEY_ENTER)
	ex=ui.explorer
	ex.set_physics_process(false)
	await _office()
	await _store()
	await _research()
	await _caverns()
	print("P11_tour checks=",checks," errors=",errors," frames=",frames)
	quit(0 if errors==0 else 1)
