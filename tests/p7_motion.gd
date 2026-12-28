extends SceneTree
## 验收页、独立实战和原有冒险档的边界。可选 --shots 或 --frames 记录原生绘制。
const Motion = preload("res://ui/motion_set.gd")
const Room = preload("res://ui/motion_room.gd")
const DuelView = preload("res://ui/duel_view.gd")
const DT := 1.0/60
var ui
var room
var checks := 0
var errors := 0
var frames := 0
var args := OS.get_cmdline_user_args()
var shots := "--shots" in args
var film := "--frames" in args
var output := ""
var path := "user://motion-check-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	root.set_meta("journey_file",path)
	root.set_meta("review_file","")
	output = ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"): output = OS.get_executable_path().get_base_dir().get_base_dir()
	if film and DirAccess.make_dir_recursive_absolute(output.path_join("motion-frames"))!=OK:
		quit(1)
		return
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("motion " + reason)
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



func _record(n: int, label: String = "") -> void:
	for i in n:
		ui._process(DT)
		if ui.duel != null: ui.duel._process(DT)
		if ui.motion_room != null: room._process(DT)
		var shot := shots and i==n-1 and not label.is_empty()
		if film or shot:
			await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			if shot: _check(img.save_png(output.path_join("motion-"+label+".png"))==OK,"save "+label)
			if film and img.save_jpg(output.path_join("motion-frames/%05d.jpg"%frames),.97)!=OK:
				errors+=1
		frames+=1


func _until_choice() -> void:
	for i in 650:
		if ui.duel.runner.phase in ["choice","result"]: return
		ui.duel._process(.09)
	_check(false,"stalled")


func _rehearse(i: int) -> void:
	var art: String = Motion.IDS[i]
	_key(KEY_1+i)
	_check(room.selected==i and room.samples[i].art==art,"sample "+art)
	_check(room.samples[i].moves==[0,6,2,8],"four slots")
	for j in Room.CLIPS.size():
		_click(room._chip(j).get_center())
		_check(room.clip==j and room.playhead==0 and not room.paused,"clip "+str(j))
		for pos in [.1,.55,.87]:
			room._seek(room.duration*pos)
			await process_frame
		_check(room.current>=1 and room.current<Room.CLIPS.size(),"in range")
	_check(Motion._parts.has(art),"loaded joint rig "+art)
	_click(room._chip(1).get_center())
	_key(KEY_SPACE)
	var time: float = room.playhead
	room._process(.25)
	_check(room.paused and room.playhead==time,"hold")
	_key(KEY_PERIOD)
	_check(room.paused and is_equal_approx(room.playhead,time+DT),"step")
	_click(room.TRACK.get_center())
	_check(room.paused and is_equal_approx(room.playhead,room.duration*.5),"seek paused")
	_key(KEY_X)
	_check(room.rate==1,"speed increase")
	_key(KEY_X)
	_key(KEY_X)
	_check(Room.SPEEDS[room.rate]==.5,"slow track")
	_key(KEY_X)
	_key(KEY_R)
	_check(room.playhead==0 and not room.paused and room.rate==0,"replay")
	await _record(72,art+"-idle")
	_key(KEY_TAB)
	await _record(43,art+"-move")
	await _record(43)
	var stride: float = room.clock
	room._process(.17)
	_check(room.playhead<.2 and is_equal_approx(room.clock,stride+.17),"continuous motion loop "+art)
	_click(room._chip(8).get_center())
	await _record(39,art+"-intro")
	_check(room._feature()==art and room.runner.progress==0 and room._intro_progress()>.5,"comic "+art)
	await _record(42,art+"-windup")
	await _record(15,art+"-impact")
	_check(room.runner.progress>=.42,"impact "+art)
	await _record(48,art+"-end")


func _spar(i: int) -> void:
	_key(KEY_1+i)
	if i%2: _key(KEY_T)
	else: _click(room.DUEL.get_center())
	var d = ui.duel
	d.set_process(false)
	_check(d.audition and d.state.trainer and d.state.teams[0].size()==5,"independent match")
	_until_choice()
	_check(d.state.teams[0][0].art==Motion.IDS[i],"lead")
	_check(d.moves[3].name==Motion.MOVES[i] and d.moves[3].enabled,"signature ready")
	var expected: int = d.moves[3].damage
	_key(KEY_4)
	_check(d.runner.phase=="action" and d._feature()==Motion.IDS[i],"sample attack "+str(i))
	_check(d.runner.event.damage==expected and d.runner.event.side==0,"prediction")
	d._process(.19)
	var pos: float = d._intro_progress()
	_key(KEY_ESCAPE)
	d._process(1)
	_check(d.runner.paused and pos==d._intro_progress() and d.runner.progress==0,"pause cut")
	_key(KEY_ESCAPE)
	d._process(.4)
	_check(d._intro_progress()>pos and d.runner.progress==0,"resume cut")
	d._process(.38)
	_check(d._intro_progress()==1.0 and d.runner.progress>0,"resume attack")
	d._process(.4)
	_check(d.runner.progress>=d.IMPACT,"impact reached")
	await process_frame
	_until_choice()
	_check(d.runner.phase=="choice","next choice")
	_key(KEY_5)
	_check(d.switch_panel!=null,"switch")
	_key(KEY_2)
	_check(d.switch_panel==null and d.state.active[0]==1,"bench replacement")
	_key(KEY_T)
	_check(ui.mode==ui.Mode.MOTION and ui.duel==null and room.selected==i,"return after practice")
	await process_frame


func _finish_battle() -> void:
	_key(KEY_5)
	_key(KEY_T)
	var d = ui.duel
	d.set_process(false)
	_until_choice()
	await _record(58,"duel")
	_key(KEY_4)
	await _record(36,"duel-comic")
	await _record(60,"duel-impact")
	await _record(42)
	_key(KEY_X)
	_key(KEY_X)
	_check(DuelView.battle_speed==3,"3x")
	for j in 150:
		_until_choice()
		if d.runner.phase=="result": break
		if d.moves[3].enabled: _key(KEY_4)
		elif d.moves[1].enabled: _key(KEY_2)
		else: _key(KEY_1)
	_check(d.runner.phase=="result" and d.state.winner in [0,1] and d.summary.is_empty(),"finish without rewards")
	_key(KEY_ENTER)
	_check(ui.mode==ui.Mode.MOTION and ui.comic==null,"return after result")


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	await _record(72,"title")
	_click(ui.MOTION_ROOM.get_center())
	room = ui.motion_room
	room.set_process(false)
	_check(ui.mode==ui.Mode.MOTION and room.samples.size()==5,"open")
	for i in 5: await _rehearse(i)
	for i in 5: await _spar(i)
	await _finish_battle()
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.SELECT and not FileAccess.file_exists(path),"no title save")
	_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	var original := FileAccess.get_file_as_string(path)
	_check(not original.is_empty(),"isolated travel save")
	_key(KEY_K)
	room = ui.motion_room
	room.set_process(false)
	_key(KEY_RIGHT)
	_key(KEY_TAB)
	_key(KEY_T)
	_check(DuelView.battle_speed==3,"remember speed")
	_key(KEY_X)
	_key(KEY_ESCAPE)
	_click(ui.duel.RETURN_ROOM.get_center())
	_check(ui.mode==ui.Mode.MOTION and room.selected==1,"mouse leave pause")
	_click(room.BACK.get_center())
	_check(ui.mode==ui.Mode.WALK and ui.explorer._active,"walk resumed")
	_check(FileAccess.get_file_as_string(path)==original and ui.marks.is_empty(),"immutable travel and gallery")
	await process_frame
	print("P7-UI checks=",checks," errors=",errors," frames=",frames)
	quit(1 if errors else 0)
