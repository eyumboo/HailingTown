extends SceneTree
## 模拟普通巨龟已胜，从潮汐站进岛，全程使用真实界面输入。测试定位各点，另有步行通路检查。
## --shots / --frames 仅用于记录实机画面，不改变战斗与进化结算。
const Journey = preload("res://core/journey.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const NPC = preload("res://world/residents.gd")
const Jobs = preload("res://core/commissions.gd")
const Gear = preload("res://core/gear.gd")
const Places = preload("res://core/cup.gd")
const Cup = preload("res://core/cup.gd")
const Pointer = preload("res://ui/bell_pointer.gd")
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
	seed(141414)
	tag = str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	root.set_meta("journey_file","user://isle-test-"+tag+".json")
	root.set_meta("review_file","")
	shots = "--shots" in args
	film = "--frames" in args
	output = ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"):
		output = OS.get_executable_path().get_base_dir().get_base_dir()
	if film:
		if DirAccess.make_dir_recursive_absolute(output.path_join("isle-frames")) != OK:
			quit(1)
			return
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("isle " + reason)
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
		if ui.explorer and ui.mode==ui.Mode.WALK: ui.explorer.camera.force_update_scroll()
		if ui.bag_panel!=null: ui.bag_panel._process(DT)
		if life.props!=null: life.props._process(DT)
		var picture := shots and i==count-1 and not label.is_empty()
		if film or picture:
			await process_frame
			await RenderingServer.frame_post_draw
			var rendered := root.get_texture().get_image()
			if picture: _check(rendered.save_png(output.path_join("isle-"+label+".png"))==OK,label)
			if film and rendered.save_jpg(output.path_join("isle-frames/%05d.jpg" % frames),0.97)!=OK:
				errors += 1
		frames += 1


func _choice() -> void:
	for i in 950:
		if ui.duel.runner.phase=="replace": _key(KEY_ENTER)
		if ui.duel.runner.phase in ["choice","result"]: return
		ui.duel._process(0.09)
	_check(false,"行动超时")


func _press_best() -> void:
	var options:Array=ui.duel.runner.options()
	var pick:=-1
	for i in 4:
		if not options[i].enabled: continue
		if pick<0 or options[i].get("damage",0)>options[pick].get("damage",0): pick=i
	if pick<0: return
	_key(KEY_1+pick as Key)


func _play() -> void:
	for i in 150:
		_choice()
		if ui.duel.runner.phase=="result": return
		_press_best()
	_check(false,"无法结束对战")


func _skip_comic() -> void:
	for i in 180:
		if ui.comic==null: return
		_key(KEY_ENTER)
		if ui.comic: ui.comic._process(0.5)


func _move(at:Vector2) -> void:
	ex.player.position=at
	ex._follow_player()
	ex.camera.reset_smoothing()
	ex.camera.force_update_scroll()
	ui.grace=3
	ui._process(DT)


func _use(id:String) -> void:
	var world=ex.town
	_check(id in world.sites,"交互点 "+id)
	_move(world.sites[id])
	_check(ex._can_stand(ex.player.position),"交互点可走 "+journey.zone+" "+id)
	_check(ui._context()==id,"交互命中 "+journey.zone+" "+id)
	_key(KEY_ENTER)


func _roam(where:String) -> void:
	_check(journey.zone==where and ui.mode==ui.Mode.WALK and ex.current_zone==where,"抵达 "+where)
	_check(ex._can_stand(ex.player.position),"出生点 "+where)
	_check(not ui.places.is_empty(),"地图标记 "+where)
	var saved:=Journey.new()
	ui._save()
	saved.restore(journey.file_path)
	_check(saved.loaded and saved.zone==where and saved.feet.distance_to(ex.player.position)<1.0,"复读 "+where)


func _arrive() -> void:
	_key(KEY_ENTER)
	ex=ui.explorer
	ex.set_physics_process(false)
	_key(KEY_M)
	_key(KEY_T)
	_key(KEY_9)
	_key(KEY_ENTER)
	_check(ui.routes!=null,"岛上未解锁不通行")
	_key(KEY_7)
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_check(life.room=="station","潮汐站")
	_key(KEY_T)
	_key(KEY_ENTER)
	_check(ui.rail.card!=null and not ui.rail.card.available,"未胜巨龟不能登车")
	_key(KEY_ESCAPE)
	journey.trainer_won=true
	for k in ["bell_a","bell_b","elite","boss"]: journey.vault[k]=true
	for id in ["ex11","ex23","ex31","ex45"]: journey.party.append(Species.make(id))
	for i in journey.party.size():
		journey.party[i]=Cup.player(journey.party[i],true)
		journey.discover(journey.party[i].id)
	journey.heal()
	journey.grant(700)
	_key(KEY_T)
	await _record(68,"ticket")
	_key(KEY_ENTER)
	_roam("train")
	_use("guest")
	await _record(90,"train")
	_use("forward")
	_roam("depot")
	_use("forward")
	_check(journey.zone=="depot","失电门")
	_use("keeper")
	_check(journey.marks.has("isle_letter"),"支线交付")
	var balance:int=journey.coins
	_use("keeper")
	_check(journey.coins==balance,"支线勿重复")
	_use("power")
	_check(journey.marks.has("isle_power"),"开启快旅")
	await _record(68,"depot")
	_key(KEY_O)
	_check(life.panel!=null,"站台药店")
	await _record(60,"shop")
	_key(KEY_ESCAPE)
	_use("forward")
	_roam("magnet")
	await _record(52,"coast")
	_use("cache")
	_check(journey.bag.tonic==2 and journey.bag.lure==1,"海岸箱")
	_use("cache")
	_check(journey.bag.lure==1,"箱子不重复")
	_use("cave")
	_check(life.room=="cavern","暗洞")
	await _record(51,"cave")
	for id in ["left","right","hull","hull"]:
		_move(ex.town.POINTS[id])
		_check(ex._can_stand(ex.player.position),"暗洞可达 "+id)
		_key(KEY_ENTER)
	_check(journey.gear_bag.get("shade")==1,"潜艇暗格")
	_check(ui.dive.page=="port" and ui.dive.chart.options.is_empty(),"待机组复电再出航")
	_key(KEY_ESCAPE)
	await _record(43,"sub")
	_key(KEY_ESCAPE)
	_roam("magnet")
	_use("rival")
	_key(KEY_P)
	_check(ui.mode==ui.Mode.PARTY,"邀战备战")
	_key(KEY_ESCAPE)
	_check(ui.rail.card!=null,"返回邀战")
	await _record(45,"rival")
	_key(KEY_ENTER)
	_play()
	_check(ui.duel.state.outcome=="won" and journey.marks.has("isle_magnet_rival"),"海岸岩叔")
	_key(KEY_ENTER)
	_use("east")
	_roam("rail")
	_use("east")
	_check(journey.zone=="rail","道岔未通")
	_use("switch")
	await _record(68,"rail")
	_use("cache")
	_check(journey.bag.get("group")==1,"高架箱")
	_use("rival")
	_key(KEY_ENTER)
	_play()
	_check(journey.marks.has("isle_rail_rival"),"望川")
	_key(KEY_ENTER)
	_use("east")
	_roam("pump")
	_use("forward")
	_check(journey.zone=="pump","泵房未通")
	_use("relay")
	await _record(67,"pump")
	_use("relay")
	_check(journey.marks.has("isle_pump"),"旁路完成")
	_use("forward")
	_roam("grid")
	_use("west")
	_use("east")
	_use("east")
	_check(journey.marks.has("isle_grid"),"电闸通电")
	await _record(60,"grid")
	_use("chest")
	_check(journey.gear_bag.get("valve")==1,"隐藏装备")
	_use("grounded")
	_check(journey.marks.has("isle_grounded"),"接地")
	_use("forward")
	_check(journey.zone=="grid","精英未胜")
	_use("elite")
	_key(KEY_ENTER)
	_play()
	_check(journey.marks.has("isle_elite"),"守闸精英")
	_key(KEY_ENTER)
	_use("forward")
	_roam("core")
	await _record(73,"core")
	_use("hard")
	_key(KEY_ENTER)
	_check(ui.rail.card!=null and not ui.rail.card.available,"困难未解锁")
	_key(KEY_ESCAPE)
	_use("boss")
	await _record(60,"brief")
	_key(KEY_ENTER)
	_check(ui.duel.state.reactor and ui.duel.state.grounded,"接入首领")
	await _record(61,"arrival")
	await _record(72,"stag")
	_choice()
	_key(KEY_W)
	await _record(41,"horn")
	_check(ui.duel.state.teams[1][0].id=="reactor","机组首领身份")
	_press_best()
	await _record(35,"fight")
	_choice()
	if ui.duel.runner.phase=="choice": _key(KEY_Q)
	_play()
	_check(ui.duel.state.outcome=="won" and journey.gear_bag.get("axle")==1 and journey.marks.has("isle_boss"),"首胜奖励")
	await _record(45,"win")
	_key(KEY_B)
	await _record(66,"report")
	_key(KEY_ESCAPE)
	_key(KEY_ENTER)
	_use("hard")
	_key(KEY_ENTER)
	_check(ui.duel.state.hard,"困难模式")
	_choice()
	# 依次击破护体左角、增伤右角，再压低本体。断角后自动切回本体。
	for target in [KEY_W,KEY_E]:
		for i in 14:
			_choice()
			if ui.duel.runner.phase=="result": break
			var slot:=1 if target==KEY_W else 2
			if ui.duel.state.parts[slot].hp<=0: break
			_key(target)
			_press_best()
	_play()
	print("hard: ",ui.duel.state.outcome," ",ui.duel.summary," ",ui.duel.state.teams[1][0].hp," ",journey.gear_bag)
	_check(journey.marks.has("isle_hard") and journey.gear_bag.get("surge")==1,"困难首胜")
	_key(KEY_ENTER)
	_key(KEY_M)
	_key(KEY_T)
	_key(KEY_H)
	await _record(78,"atlas")
	_key(KEY_0)
	_key(KEY_ENTER)
	_roam("magnet")
	_key(KEY_F)
	_key(KEY_G)
	await _record(60,"filter")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	journey=ui.journey
	life=ui.life
	await _arrive()
	_key(KEY_F2)
	_check(ui.console!=null,"打开控制台")
	await _record(58,"console")
	_key(KEY_3)
	await _record(53,"trial")
	_key(KEY_ENTER)
	_check(ui.journey!=journey and ui.journey.party[0].level==15,"测试副本")
	_key(KEY_F2)
	_key(KEY_BACKSPACE)
	_check(ui.testing.original==null and ui.journey==journey and journey.zone=="magnet","恢复原档")
	print("P14_TOUR checks=",checks," errors=",errors," frames=",frames)
	quit(0 if errors==0 else 1)
