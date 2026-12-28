extends SceneTree
## Integration in the real input layer, isolated migration file and review marks.

const Growth = preload("res://battle/growth.gd")
const Species = preload("res://battle/species.gd")
const Showcase = preload("res://battle/showcase.gd")
var ui
var journey
var checks := 0
var errors := 0
var path := ""
var args: PackedStringArray


func _initialize() -> void:
	args = OS.get_cmdline_user_args()
	var tag := str(OS.get_process_id())
	if args.size()>1 and args[0] in ["--read","--write"] and args[1].is_valid_int(): tag = args[1]
	path = "user://p4-integration-"+tag+".json"
	root.set_meta("journey_file",path)
	root.set_meta("review_file",path+".cfg")
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error("P4 UI "+label)


func _press(key: Key) -> void:
	for down in [true,false]:
		var input := InputEventKey.new()
		input.keycode = key
		input.pressed = down
		root.push_input(input,true)


func _click(pos: Vector2) -> void:
	for down in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = pos
		mouse.pressed = down
		root.push_input(mouse,true)


func _shot(label: String) -> void:
	if not "--shots" in args: return
	await process_frame
	await RenderingServer.frame_post_draw
	var out := ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"): out = OS.get_executable_path().get_base_dir().get_base_dir()
	_check(root.get_texture().get_image().save_png(out.path_join("p4-"+label+".png"))==OK,label)


func _wait() -> void:
	for i in 120:
		if ui.duel.runner.phase=="replace": _press(KEY_ENTER)
		if ui.duel.runner.phase in ["choice","result"]: return
		ui.duel._process(0.26)
	_check(false,"no action ready")


func _run() -> void:
	seed(5620)
	if not "--read" in args:
		var legacy := FileAccess.open(path,FileAccess.WRITE)
		legacy.store_string(JSON.stringify({"version":1,"hero":"c2","meadow":true,"wide":true,
			"x":130,"y":440,"party":[["ember",84],["tide",98]],"storage":[["lamp",61]],"cooldowns":{}}))
		legacy.close()
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	journey = ui.journey
	_check(journey.loaded and ui.choice == 1 and journey.meadow,"migration or resume")
	if "--read" in args:
		_press(KEY_V)
		_check(ui.gallery.selected==49 and ui.marks.size()==50 and ui.marks.ex01==1 and ui.marks.ex50==2,"marks persisted")
		for i in 50:
			_check(ui.marks.get(Showcase.id_for(i),0)==1+i%2,"mark after restart "+str(i+1))
		_press(KEY_ESCAPE)
		_press(KEY_ENTER)
		_check(journey.boss_won and journey.souvenir=="引潮灯芯","reward persisted")
		_check(journey.storage[0].id=="lamp" and journey.storage[0].hp==93,"storage persisted")
		var hero: Dictionary = journey.party.filter(func(u):return u.id=="oat")[0]
		_check(hero.level>=6 and hero.points[1]>=1 and Growth.free_points(hero)==14 and hero.moves[0]==4,"build persisted")
		_check(journey.hero=="c2" and journey.feet==Vector2(130,440),"map persisted")
		_finish()
		return
	await _shot("title")
	var before := FileAccess.get_file_as_string(path)
	_click(ui.FOLIO.get_center())
	_check(ui.mode == ui.Mode.GALLERY,"title gallery")
	await _shot("gallery")
	_press(KEY_ENTER)
	for i in 50:
		var entry: Dictionary = ui.gallery._entries[i]
		var tex: AtlasTexture = entry.texture
		_check(ui.gallery.selected==i and ui.gallery.detail and tex.get_width()>160 and tex.get_height()>150 and Rect2(Vector2.ZERO,tex.atlas.get_size()).encloses(tex.region),"frame "+str(i))
		_press(KEY_1 if i%2==0 else KEY_2)
		if i in [1,29,37,45]: await _shot("detail-%02d" % (i+1))
		_press(KEY_T)
		ui.duel.set_process(false)
		_wait()
		_check(ui.duel.state.trial and ui.duel.state.teams[0][0].id==entry.id and ui.duel.moves[3].name==entry.skill,"trial "+str(i))
		var damage: int = ui.duel.moves[3].damage
		_press(KEY_4)
		_check(ui.duel.runner.event.name==entry.skill and ui.duel.runner.event.damage==damage,"ability "+str(i))
		ui.duel._process(0.36)
		if i in [1,29,37,45]: await _shot("strike-%02d" % (i+1))
		_wait()
		if i==0:
			_check(ui.duel.state.teams[0][0].actions==1,"trial counter")
			for n in 9:
				if ui.duel.runner.phase=="result": break
				_press(KEY_4 if ui.duel.moves[3].enabled else KEY_1)
				_wait()
			_check(ui.duel.runner.phase=="result","trial end")
			_press(KEY_R)
			_check(ui.duel.state.trial and ui.duel.state.turns==0,"trial restart")
		if i==0:
			_press(KEY_ESCAPE)
			_press(KEY_UP)
			_press(KEY_ENTER)
		elif i%2==0: _click(ui.duel._move_box(4).get_center())
		else: _press(KEY_5)
		_check(ui.mode == ui.Mode.GALLERY and ui.gallery.selected==i and ui.gallery.detail,"return from trial "+str(i))
		if i<49: _press(KEY_RIGHT)
		await process_frame
	_press(KEY_ESCAPE)
	await _shot("review")
	_press(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.SELECT and FileAccess.get_file_as_string(path)==before,"trial isolated")
	_press(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	_check(journey.party[0].hp==84 and journey.storage[0].hp==61,"old HP preserved")
	_check(FileAccess.get_file_as_string(path+".bak")==before,"upgrade backup")
	await _shot("walk")
	ui._start_match("oat")
	ui.duel.set_process(false)
	_wait()
	for i in 10:
		if ui.duel.runner.phase=="result": break
		_press(KEY_4 if ui.duel.moves[3].enabled else KEY_2 if ui.duel.moves[1].enabled else KEY_1)
		_wait()
	_check(ui.duel.state.outcome=="won" and journey.party[0].level==2 and journey.party[1].xp==16,"win experience")
	await _shot("xp")
	_press(KEY_ENTER)
	_press(KEY_P)
	await _shot("party")
	_click(ui.team_panel.DETAILS.get_center())
	var u: Dictionary = journey.party[0]
	_check(Growth.free_points(u)==0,"new points auto assigned")
	_press(KEY_R)
	_press(KEY_DOWN)
	_press(KEY_ENTER)
	_check(u.points[1]==1 and Growth.free_points(u)==2,"add point")
	_press(KEY_R)
	_check(u.points[1]==0 and Growth.free_points(u)==3,"reset")
	_press(KEY_TAB)
	_press(KEY_ENTER)
	_press(KEY_DOWN)
	_press(KEY_ENTER)
	_check(u.moves[0]==1 and u.moves[1]==0,"swap equipped moves")
	_click(ui.team_panel.detail._skill_box(4).get_center())
	_press(KEY_ENTER)
	_check(u.moves[0]==4,"equip special")
	_press(KEY_ESCAPE)
	_press(KEY_ESCAPE)
	_press(KEY_J)
	_check(ui.mode==ui.Mode.BRIEF,"open challenge")
	_press(KEY_ENTER)
	ui.duel.set_process(false)
	_wait()
	_press(KEY_5)
	_press(KEY_2)
	_wait()
	_check(ui.duel.state.used.has(1),"boss switch")
	for i in 85:
		if ui.duel.runner.phase=="result": break
		if ui.duel.state.charging and i<6: await _shot("charge")
		_press(KEY_1)
		_wait()
	_check(ui.duel.state.outcome=="lost" and journey.party.all(func(p):return p.hp==p.max_hp) and not journey.boss_won,"lose and heal")
	await _shot("loss")
	_press(KEY_ENTER)
	_press(KEY_P)
	_check(ui.mode==ui.Mode.PARTY,"manage before retry")
	_press(KEY_ESCAPE)
	# Deterministic party for the tactical victory route. Only this isolated test roster is seeded.
	journey.party.clear()
	for id in ["oat","spark","tide"]:
		var guest := Species.make(id)
		guest.iv=[1,1,1,1,1,2]
		guest["trait"]={"name":"强力"}
		Growth.ensure(guest)
		Growth.award(guest,210)
		guest.hp=guest.max_hp
		journey.party.append(guest)
	_press(KEY_P)
	_press(KEY_I)
	_press(KEY_R)
	_press(KEY_2)
	_press(KEY_ENTER)
	await _shot("growth")
	_press(KEY_TAB)
	_click(ui.team_panel.detail._skill_box(5).get_center())
	_press(KEY_ENTER)
	_check(journey.party[0].moves==[5,1,2,3],"defend as sole free action")
	_click(ui.team_panel.detail._skill_box(4).get_center())
	_press(KEY_ENTER)
	await _shot("moves")
	_press(KEY_ESCAPE)
	_press(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.BRIEF and journey.party[0].moves[0]==4,"return brief with new skills")
	await _shot("brief")
	_click(ui.challenge.FIGHT.get_center())
	ui.duel.set_process(false)
	_wait()
	_check(ui.duel.state.boss and ui.duel.moves.size()==5 and not ui.duel.state.wild,"boss without capture")
	_click(ui.duel._target_box(1).get_center())
	_check(ui.duel.state.part==1,"mouse claw")
	_press(KEY_E)
	_check(ui.duel.state.part==2,"keyboard tower")
	await _shot("boss")
	var stage_two := false
	for n in 40:
		var d = ui.duel
		if d.runner.phase=="result": break
		if d.state.stage==2 and not stage_two:
			await _shot("enraged")
			stage_two=true
		_press(KEY_E if d.state.parts[2].hp>0 else KEY_W if d.state.parts[1].hp>0 else KEY_Q)
		_press(KEY_4 if d.moves[3].enabled else KEY_2 if d.moves[1].enabled else KEY_1)
		d._process(0.36)
		if n==0: await _shot("impact")
		_wait()
	_check(stage_two and ui.duel.state.outcome=="won" and ui.duel.state.parts.all(func(p):return p.hp==0),"break both and win")
	_check(journey.boss_won and journey.souvenir=="引潮灯芯" and ui.duel.summary.contains("引潮灯芯"),"reward")
	await _shot("win")
	_press(KEY_ENTER)
	if ui.get("comic") != null: _press(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.BRIEF,"return to challenge after evolution")
	_press(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK and journey.meadow,"leave to same map")
	_check(FileAccess.get_file_as_string(path+".p3.bak")==before,"archive unchanged")
	_finish()


func _finish() -> void:
	journey.file_path=""
	if not "--write" in args and not "--keep" in args:
		for ext in ["",".bak",".tmp",".cfg",".cfg.wave1",".cfg.wave2",".p3.bak"]:
			if FileAccess.file_exists(path+ext): DirAccess.remove_absolute(path+ext)
	print("P4-UI checks=",checks," errors=",errors)
	quit(1 if errors else 0)
