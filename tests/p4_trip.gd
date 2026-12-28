extends SceneTree
## Fresh adventure check with ordinary encounters, no direct level or victory changes.
## Optional movie records selected stretches from the running scene at 60 frames/s.

var ui
var output := ""
var frames := 0
var errors := 0
var hunts := 0
var attempts := 0
var seed_id := 411


func _initialize() -> void:
	root.set_meta("journey_file","")
	if "--frames" in OS.get_cmdline_user_args():
		var base := ProjectSettings.globalize_path("res://../build/").simplify_path()
		if not OS.has_feature("editor"): base = OS.get_executable_path().get_base_dir().get_base_dir()
		output = base.path_join("p4-frames")
		if DirAccess.make_dir_recursive_absolute(output)!=OK:
			quit(1)
			return
	_run.call_deferred()


func _tap(code: Key) -> void:
	for pressed in [true,false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.pressed = pressed
		root.push_input(k,true)


func _record(count: int) -> void:
	for step in count:
		ui._process(1.0/60.0)
		if ui.duel != null: ui.duel._process(1.0/60.0)
		if output:
			await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg(output.path_join("%04d.jpg" % frames),0.97)!=OK:
				errors += 1
		frames += 1


func _await_input() -> void:
	for i in 160:
		if ui.duel.runner.phase=="replace": _tap(KEY_ENTER)
		if ui.duel.runner.phase in ["choice","result"]: return
		ui.duel._process(0.18)
	errors += 1


func _cove(id: String) -> bool:
	if ui.journey.meadow: _tap(KEY_G)
	_tap(KEY_G)
	# Walking between the same two maps is skipped. Contact still goes through exploration.
	ui._process(0.02)
	ui.explorer.player.position = ui.explorer.coast.positions[id]
	ui.grace = 0.0
	ui._process(0.001)
	if ui.duel == null or ui.duel.state.teams[1][0].id != id:
		print("Missing encounter ",id," in mode ",ui.mode," meadow=",ui.journey.meadow," at ",ui.explorer.player.position)
		return false
	ui.duel.set_process(false)
	ui.duel.runner._duel.rng.seed = seed_id
	seed_id += 1
	_await_input()
	return true


func _collect(id: String) -> bool:
	for visit in 12:
		if not _cove(id): return false
		for n in 24:
			if ui.duel.runner.phase=="result": break
			_tap(KEY_1 if n==0 else KEY_C)
			if n: attempts += 1
			_await_input()
		var caught: bool = ui.duel.state.outcome=="caught"
		_tap(KEY_ENTER)
		if caught: return true
	return false


func _raise_team() -> bool:
	_tap(KEY_P)
	_tap(KEY_3)
	_tap(KEY_ENTER)
	_tap(KEY_ESCAPE)
	if ui.journey.party[0].id!="oat": return false
	for n in 16:
		if ui.journey.party[3].level>=5: break
		if not _cove("ray"): return false
		for j in 10:
			if ui.duel.runner.phase=="result": break
			_tap(KEY_4 if ui.duel.moves[3].enabled else KEY_2 if ui.duel.moves[1].enabled else KEY_1)
			_await_input()
		if ui.duel.state.outcome!="won": return false
		hunts += 1
		_tap(KEY_ENTER)
	_tap(KEY_G)
	return ui.journey.party[0].level>=5 and ui.journey.party[3].level>=5


func _play() -> bool:
	_tap(KEY_V)
	await _record(86)
	_tap(KEY_RIGHT)
	_tap(KEY_ENTER)
	await _record(81)
	_tap(KEY_1)
	await _record(25)
	_tap(KEY_RIGHT)
	await _record(56)
	_tap(KEY_T)
	ui.duel.set_process(false)
	_await_input()
	_tap(KEY_RIGHT)
	_tap(KEY_RIGHT)
	await _record(38)
	_tap(KEY_4)
	await _record(57)
	_tap(KEY_5)
	_tap(KEY_ESCAPE)
	await _record(30)
	_tap(KEY_ESCAPE)
	_tap(KEY_2)
	_tap(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	print("Start mode ",ui.mode," meadow ",ui.journey.meadow)
	if not _collect("oat") or not _collect("spark"): return false
	if not _raise_team(): return false
	print("Road team ",ui.journey.party.map(func(u):return [u.name,u.level]))
	_tap(KEY_P)
	await _record(61)
	_tap(KEY_I)
	await _record(44)
	_tap(KEY_DOWN)
	for i in 6:
		_tap(KEY_ENTER)
		await _record(7)
	_tap(KEY_TAB)
	await _record(36)
	_tap(KEY_1)
	for i in 4:
		_tap(KEY_DOWN)
		await _record(8)
	_tap(KEY_ENTER)
	await _record(42)
	_tap(KEY_ESCAPE)
	_tap(KEY_ESCAPE)
	_tap(KEY_J)
	await _record(100)
	_tap(KEY_ENTER)
	ui.duel.set_process(false)
	await _record(52)
	_await_input()
	var tower := false
	var claw := false
	var storm := false
	for n in 56:
		var d = ui.duel
		if d.runner.phase=="result": break
		var target := 2 if d.state.parts[2].hp>0 else 1 if d.state.parts[1].hp>0 else 0
		if target == 2: tower=true
		if target == 1: claw=true
		var rage: bool = d.state.stage==2 and not storm
		if rage: storm=true
		_tap([KEY_Q,KEY_W,KEY_E][target])
		var preview: bool = n<3 or rage or d.state.parts[0].hp<65
		if preview: await _record(36 if n==0 or rage else 20)
		_tap(KEY_4 if d.moves[3].enabled else KEY_2 if d.moves[1].enabled else KEY_1)
		if preview: await _record(50)
		_await_input()
		if d.state.stage==1 and n==0: await _record(23)
	await _record(94)
	return tower and claw and storm and ui.journey.boss_won and ui.duel.state.outcome=="won"


func _run() -> void:
	seed(149)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	if not await _play(): errors += 1
	print("P4-TRIP attempts=",attempts," hunts=",hunts," frames=",frames," errors=",errors)
	quit(1 if errors else 0)
