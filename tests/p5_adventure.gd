extends SceneTree
## 测试专用进度。从新档经两张新增地图和视图、抓四只、实战升 5 级，再用六人队挑战青岚。
## --write / --read 分进程测试。--shots 和 --frames 用于录制实际窗口，跳过重复练级及败局。

const Route = preload("res://world/route.gd")
const Growth = preload("res://battle/growth.gd")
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
var swapped := false


func _initialize() -> void:
	seed(4218)
	tag = str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	if args.size()>=2 and args[0] in ["--write","--read"] and args[1].is_valid_int():
		tag = args[1]
	root.set_meta("journey_file","user://coast-test-"+tag+".json")
	root.set_meta("review_file","")
	shots = "--shots" in args
	film = "--frames" in args
	output = ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"):
		output = OS.get_executable_path().get_base_dir().get_base_dir()
	if film:
		if DirAccess.make_dir_recursive_absolute(output.path_join("coast-frames")) != OK:
			quit(1)
			return
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("coast " + reason)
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


func _record(count: int, label := "", move := Vector2.ZERO) -> void:
	if label and film: print("CHAPTER ",frames," ",label)
	for i in count:
		if move != Vector2.ZERO: ex._advance(move,DT)
		ui._process(DT)
		if ui.duel != null:
			ui.duel._process(DT)
			var event: Dictionary = ui.duel.runner.event
			if event.get("kind")=="switch" and event.side==1: swapped = true
		var pic := shots and i==count-1 and not label.is_empty()
		if film or pic:
			await process_frame
			await RenderingServer.frame_post_draw
			var rendered := root.get_texture().get_image()
			if pic: _check(rendered.save_png(output.path_join("coast-"+label+".png"))==OK,label)
			if film and rendered.save_jpg(output.path_join("coast-frames/%05d.jpg" % frames),0.96)!=OK:
				errors += 1
		frames += 1
	if move != Vector2.ZERO: ex._advance(Vector2.ZERO,DT)


func _place(at: Vector2) -> void:
	_check(ex._can_stand(at),"walkable at "+str(at))
	ex.player.position = at
	ex._follow_player()
	ex.camera.force_update_scroll()


func _gate(to: String) -> void:
	for gate in ui.gates:
		if gate.to != to: continue
		_place(gate.pos)
		ui.grace = 0
		ui._process(DT)
		_check(journey.zone==to and ex.player.position==gate.arrival,"door to "+to)
		return
	_check(false,"no door "+to)


func _choice() -> void:
	for i in 400:
		var d = ui.duel
		if d.runner.phase=="replace": _key(KEY_ENTER)
		if d.runner.phase in ["choice","result"]: return
		d._process(0.155)
		if d.runner.event.get("kind")=="switch" and d.runner.event.side==1:
			swapped = true
	_check(false,"turn timed out")


func _wild(id: String,level: int) -> void:
	_check(ui.mode == ui.Mode.WALK and not journey.cooldowns.has(id), "fresh encounter "+id)
	_place(ex.town.positions[id])
	ui.grace = 0
	ui._process(DT)
	_check(ui.mode == ui.Mode.DUEL and ui.duel.state.wild,"field battle "+id)
	var d = ui.duel
	d.set_process(false)
	_check(d.arena==journey.zone and d.state.teams[1][0].id==id and d.state.teams[1][0].level==level,"enemy "+id)
	_check(journey.seen.has(id),"discover before catch "+id)
	_choice()


func _attack() -> void:
	var moves: Array = ui.duel.moves
	var best := 0
	for i in 4:
		if moves[i].enabled and moves[i].kind=="attack" and moves[i].damage>moves[best].damage:
			best = i
	_key([KEY_1,KEY_2,KEY_3,KEY_4][best])


func _train(id: String) -> void:
	_wild(id,1)
	for i in 26:
		if ui.duel.runner.phase=="result": break
		_attack()
		_choice()
	_check(ui.duel.state.outcome=="won","prairie victory "+id)
	_key(KEY_ENTER)
	_key(KEY_G)
	_key(KEY_G)


func _catch(id: String,level: int,record := false) -> void:
	var size: int = journey.party.size()
	_wild(id,level)
	if record:
		_key(KEY_2)
		await _record(24,"hit-"+id)
		_choice()
		await _record(53,"battle-"+id)
	# 挑选能捕获的测试种子，仍由普通键盘输入、游戏内捕获判定和实际结算触发入队。
	var probe := RandomNumberGenerator.new()
	for i in 1000:
		probe.seed = i
		if probe.randi_range(1,100)<=ui.duel.state.chance:
			ui.duel.runner._duel.rng.seed = i
			break
	_key(KEY_C)
	if record: await _record(40,"bell-"+id)
	_choice()
	_check(ui.duel.state.outcome=="caught" and journey.party.size()==size+1,"recruit "+id)
	_check(journey.party[-1].id==id and journey.party[-1].level==level,"keep encounter level")
	if record: await _record(72,"joined-"+id)
	if size==5:
		_check(ui.duel.unlock_report.contains("炭鳞暴冲"),"unlock report")
		await _record(95,"unlock")
	_key(KEY_ENTER)
	if ui.get("comic") != null:
		_key(KEY_ESCAPE)
		_check(journey.party[0].stage==1 and ui.comic==null,"finish first evolution")
	_check(journey.cooldowns.has(id) and ui.mode==ui.Mode.WALK,"encounter cooldown")
	_check(journey.cooldowns.get(id)==(64.0 if id=="spark" else 32.0),"local rarity "+id)


func _equip() -> void:
	_key(KEY_P)
	_key(KEY_I)
	_key(KEY_TAB)
	var detail = ui.team_panel.detail
	_check(detail.skills.size()==10 and detail.skills[8].signature and detail.skills[8].level==5
			and detail.skills[9].advanced and detail.skills[9].level==25, "skill book")
	_key(KEY_4)
	for i in 5: _key(KEY_DOWN)
	_check(detail.pick==8,"select signature")
	_key(KEY_ENTER)
	if journey.party[0].level<5:
		_check(journey.party[0].moves==[0,1,2,3] and detail.tip.contains("Lv.5"),"skill locked before five")
	else:
		_check(journey.party[0].moves==[0,1,2,8],"equip skill in fourth slot")
		await _record(48,"equipped")
		_key(KEY_DOWN)
		_key(KEY_UP)
		await _record(70,"signature")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK,"return from moves")


func _invite() -> void:
	_check(ui._near_trainer(),"close to ranger")
	_key(KEY_ENTER)
	_check(ui.mode==ui.Mode.INVITE and ui.trainer_card.rivals.size()==3, "preview")
	_key(KEY_P)
	_check(ui.mode==ui.Mode.PARTY and not ui.trainer_card.visible,"manage before trainer")
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.INVITE and ui.trainer_card.visible,"back to invitation")


func _fight() -> void:
	_key(KEY_ENTER)
	ui.duel.set_process(false)
	_choice()
	var d = ui.duel
	_check(d.state.trainer and d.state.teams[0].size()==6 and d.state.teams[1].size()==3,"trainer teams")
	_check(not d.state.boss and not d.state.wild and not d.state.trial and d.moves.size()==5,"separate mode")
	var turns: int = d.state.turns
	_key(KEY_C)
	_key(KEY_F)
	_check(d.runner.phase=="choice" and d.state.turns==turns,"no capture or escape")
	_key(KEY_ESCAPE)
	d._process(2)
	_check(d.runner.paused and d.state.turns==turns,"pause")
	_key(KEY_ENTER)


func _lose() -> void:
	_fight()
	for i in 160:
		if ui.duel.runner.phase=="result": break
		_key(KEY_3)
		_choice()
	_check(ui.duel.state.outcome=="lost" and not journey.trainer_won and journey.trainer_souvenir=="","loss, no reward")
	_check(journey.party.all(func(u):return u.hp==u.max_hp),"recover")
	_key(KEY_ENTER)
	_check(ui.mode==ui.Mode.WALK and ui._near_trainer() and not ex._can_stand(Route.GARDEN),"retry by the ranger")


func _win() -> void:
	swapped = false
	_fight()
	var d = ui.duel
	_check(d.moves[3].signature and d.moves[3].enabled and d.moves[3].multiplier==1.5,"equipped move vs wood")
	_key(KEY_RIGHT)
	_key(KEY_RIGHT)
	await _record(69,"preview")
	_key(KEY_4)
	_check(d.runner.event.signature and d.runner.event.name=="炭鳞暴冲","signature cast")
	await _record(14,"cast")
	await _record(10,"impact")
	await _record(86,"rival-swap")
	_choice()
	_check(swapped,"ranger changes on unfavorable matchup")
	await _record(67,"counter")
	_key(KEY_5)
	_check(d.switch_panel!=null,"open reserve roster")
	await _record(68,"choose")
	_key(KEY_6)
	_check(d.switch_panel==null and d.state.active[0]==5 and d.state.used.has(5),"choose slot six")
	await _record(65,"relay")
	_choice()
	for i in 80:
		if d.runner.phase=="result": break
		_attack()
		if i<2: await _record(62,"duel-"+str(i))
		elif d.state.winner==0: await _record(65,"finish")
		_choice()
	_check(d.state.outcome=="won" and journey.trainer_won and journey.trainer_souvenir=="青岚叶章","reward "+d.summary)
	_check(d.state.teams[1].all(func(u):return u.hp==0) and journey.party.all(func(u):return u.hp==u.max_hp),"all enemies down, party healed")
	_check(d.summary.contains("听潮花径") and ex._can_stand(Route.GARDEN),"new path")
	var after := JSON.stringify(journey.party)
	await _record(110,"reward")
	_check(after==JSON.stringify(journey.party),"single settlement")
	_key(KEY_ENTER)
	if ui.get("comic") != null: _key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK and ui._near_trainer(),"return to forest")

func _continue() -> void:
	_check(journey.loaded and journey.zone=="forest" and journey.hero=="c2","continue forest")
	_key(KEY_ENTER)
	if ui.get("comic") != null: _key(KEY_ESCAPE)
	ex = ui.explorer
	ex.set_physics_process(false)
	_check(ex.town.garden_open and journey.trainer_won and ex.player.position==Route.GARDEN,"arrive inside unlocked garden")
	_check(journey.party.size()==6 and journey.party[0].moves[3]==8 and journey.party[0].level>=5,"new skills saved")
	_check(journey.collection().size()==4 and ["spark","ray","oat","lamp","crag","reed"].all(func(id):return journey.seen.has(id)),"sightings retained")
	_gate("shore")
	_gate("meadow")
	_gate("town")
	_check(journey.zone=="town","walk west to town")
	_key(KEY_G)
	_key(KEY_L)
	_key(KEY_L)
	_check(journey.zone=="forest" and ex._can_stand(Route.GARDEN),"shortcut and permanent gate")
	_place(Route.TRAINER+Vector2(0,49))
	_invite()
	_fight()
	for i in 80:
		if ui.duel.runner.phase=="result": break
		_attack()
		_choice()
	_check(ui.duel.state.outcome=="won" and "再次" in ui.duel.summary and "获得" not in ui.duel.summary,"repeat challenge")
	_key(KEY_ENTER)
	if ui.get("comic") != null: _key(KEY_ESCAPE)
	var before: Dictionary = journey.seen.duplicate()
	_key(KEY_V)
	_check(ui.gallery!=null and ui.gallery._entries.size()==50,"gallery remains 50")
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK and journey.zone=="forest" and journey.seen==before,"gallery isolated")


func _adventure() -> void:
	_check(not journey.loaded,"test isolation")
	_key(KEY_2)
	await _record(52,"start")
	_key(KEY_ENTER)
	ex = ui.explorer
	ex.set_physics_process(false)
	_check(journey.zone=="town" and journey.party.size()==2,"start")
	await _record(54,"town",Vector2.RIGHT)
	_click(ui.MENU_KEY.get_center())
	_click(ui.GUIDE_KEY.get_center())
	_check(ui.mode==ui.Mode.GUIDE and ui.guide.seen.size()==2 and ui.guide.seen.has_all(["ember","tide"]) and ui.guide.owned.is_empty(),"new guide")
	_key(KEY_F)
	await _equip()
	_key(KEY_G)
	_train("lamp")
	_train("oat")
	_check(journey.party[0].level==2 and not journey.trainer_won,"field experience")
	_place(Vector2(1218,504))
	ui.grace=0
	ui.message_time=0
	await _record(22,"prairie")
	await _record(58,"arrive",Vector2.RIGHT)
	_check(journey.zone=="shore" and ex.town.ground_texture.resource_path.ends_with("shore.png"),"walk to shore")
	_key(KEY_M)
	await _record(88,"shore-map")
	_key(KEY_M)
	_key(KEY_Z)
	await _record(150,"tide-pools",Vector2.RIGHT)
	_key(KEY_Z)
	await _catch("spark",2,true)
	var snapshot = ui.Journey.new()
	snapshot.restore(journey.file_path)
	_check(snapshot.zone=="shore" and snapshot.cooldowns.get("spark")==64.0,"rare timer on disk")
	await _catch("ray",2)
	_check(journey.seen.has("ray") and journey.collection().has("spark"),"stone shore catch")
	_gate("forest")
	_gate("shore")
	_check(journey.cooldowns.has("ray"),"separate cooldown")
	_key(KEY_G)
	_key(KEY_G)
	_key(KEY_L)
	_click(ui.MENU_KEY.get_center())
	_click(ui.EAST_KEY.get_center())
	_check(journey.zone=="forest" and journey.cooldowns.is_empty(),"forest via mouse")
	_key(KEY_L)
	_check(ui.mode==ui.Mode.MAP and ui.places[ui.chart_index].pos==Route.TRAINER,"finder")
	await _record(82,"forest-map")
	_key(KEY_M)
	await _record(104,"forest",Vector2.RIGHT)
	await _catch("reed",3,true)
	await _catch("oat",3)
	_check(journey.party.size()==6 and journey.party[0].level==5,"party leveled")
	_check(journey.party[0].moves==[0,1,2,3],"unlock does not overwrite")
	_key(KEY_F)
	_key(KEY_6)
	_check(ui.guide.skill==8 and ui.guide.owned.size()==4,"guide signature")
	await _record(97,"guide")
	_key(KEY_TAB)
	_key(KEY_LEFT)
	_key(KEY_RIGHT)
	_check(ui.guide.chart,"attribute table")
	await _record(104,"elements")
	_key(KEY_ESCAPE)
	await _equip()
	_check(not ex._can_stand(Route.GARDEN),"closed before challenge")
	_place(Route.TRAINER+Vector2(-60,27))
	_invite()
	_lose()
	ui.message_time=0
	_place(Vector2(549,478))
	await _record(130,"ranger",Vector2.RIGHT)
	_invite()
	await _record(122,"lineup")
	await _win()
	ui.message_time=0
	await _record(163,"gate",Vector2.RIGHT)
	_check(ex.player.position.distance_to(Route.GARDEN)<66 and ui.area=="听潮花径","walk into flower path")
	_place(Route.GARDEN)
	await _record(66,"garden")
	var marker: Vector2 = ex.get_global_transform_with_canvas()*Route.GARDEN-Vector2(0,52)
	_check(ui.area=="听潮花径" and ui._covers_player(marker,Vector2(216,40)),"hide reached marker")
	ui._save()
	_check(journey.error.is_empty() and journey.loaded and journey.feet==Route.GARDEN,"save in flower path")
	print("Test roster ",journey.party.map(func(u):return u.name+" Lv."+str(u.level)),"  seen=",journey.seen)


func _open() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	journey = ui.journey


func _run() -> void:
	await _open()
	if "--read" in args: _continue()
	else:
		await _adventure()
		if "--write" not in args:
			await _open()
			_continue()
	await process_frame
	print("P5-UI checks=",checks," errors=",errors," frames=",frames)
	quit(1 if errors else 0)
