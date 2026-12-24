extends SceneTree
## Walk between two encounters. Inputs and the first capture seed are fixed for repeatable footage.

var ui
var output := ""
var frame := 0
var step := 0
var time := 0
var errors := 0


func _initialize() -> void:
	root.set_meta("journey_file","")
	_play.call_deferred()


func _key(code: Key) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event,true)


func _next() -> void:
	step += 1
	time = 0


func _walk_to(id: String) -> void:
	var ex = ui.explorer
	var target: Vector2 = ex.coast.positions[id]
	var direction: Vector2 = ex.player.position.direction_to(target)
	ex._advance(direction,1.0/60)
	ex.camera.force_update_scroll()


func _run_frame() -> void:
	time += 1
	ui._process(1.0/60)
	if ui.duel != null:
		ui.duel.set_process(false)
		ui.duel._process(1.0/60)
	match step:
		0:
			if time == 44:
				_key(KEY_G)
				_next()
		1,7:
			if ui.duel != null:
				_next()
			elif time > 31: _walk_to("lamp" if step == 1 else "oat")
		2,8:
			if ui.duel.runner.phase != "choice": time = 0
			elif time == 12: _key(KEY_RIGHT)
			elif time == 20: _key(KEY_RIGHT)
			elif time == 48:
				if step == 8 and ui.duel.state.teams[0][0].id != "lamp": errors += 1
				_key(KEY_4)
				_next()
		3:
			if ui.duel.runner.phase != "choice": time = 0
			elif time == 47:
				var probe := RandomNumberGenerator.new()
				for seed_value in 100:
					probe.seed = seed_value
					if probe.randi_range(1,100) <= ui.duel.state.chance:
						ui.duel.runner._duel.rng.seed = seed_value
						break
				_key(KEY_C)
				_next()
		4:
			if ui.duel.runner.phase != "result": time = 0
			elif time == 72:
				_key(KEY_ENTER)
				_next()
		5:
			if time == 22:
				_key(KEY_P)
				_next()
		6:
			if time == 12: _key(KEY_DOWN)
			if time == 22: _key(KEY_DOWN)
			if time == 72: _key(KEY_ENTER)
			if time == 116:
				_key(KEY_ESCAPE)
				_next()
		9:
			if time == 60: _next()


func _play() -> void:
	if "--frames" in OS.get_cmdline_user_args():
		var base := ProjectSettings.globalize_path("res://../build/").simplify_path()
		if not OS.has_feature("editor"): base = OS.get_executable_path().get_base_dir().get_base_dir()
		output = base.path_join("trip-frames")
		if DirAccess.make_dir_recursive_absolute(output) != OK:
			quit(1)
			return
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	while step < 10 and frame < 1800:
		_run_frame()
		if output:
			await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg(output.path_join("%04d.jpg" % frame),0.98) != OK:
				errors += 1
		frame += 1
	if step != 10 or ui.journey.party[0].id != "lamp" or ui.duel.state.teams[1][0].id != "oat":
		errors += 1
	print("PRAIRIE-TRIP steps=",step," frames=",frame," errors=",errors)
	quit(1 if errors else 0)
