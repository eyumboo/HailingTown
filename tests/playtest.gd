extends SceneTree
## Exercises the same entry point as the Windows export. -- --shots enables viewport captures.

var ui
var captured := false
var checks := 0
var failures := 0


func _initialize() -> void:
	root.set_meta("journey_file","")
	_play.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _snap(label: String) -> void:
	await process_frame
	await process_frame
	if not captured:
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var folder := ProjectSettings.globalize_path("res://../build/")
	if not OS.has_feature("editor"):
		folder = OS.get_executable_path().get_base_dir().get_base_dir()
	var filename := folder.path_join(label + ".png").simplify_path()
	_check(img.save_png(filename) == OK, "capture " + label)


func _key(key: Key) -> void:
	for down in [true, false]:
		_send_key(key, down)


func _send_key(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _click(button: MouseButton, pointer: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.position = pointer
		event.pressed = down
		root.push_input(event, true)


func _play() -> void:
	captured = "--shots" in OS.get_cmdline_user_args()
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	await _snap("01-selection")
	if "--title" in OS.get_cmdline_user_args():
		quit(failures)
		return
	_check(ui.mode == ui.Mode.SELECT, "start screen")
	var path_a := []
	var path_b := []
	for hero in ["a1", "c2"]:
		if hero == "c2":
			_key(KEY_RIGHT)
			await _snap("02-selection-c2")
		_key(KEY_ENTER)
		await process_frame
		var ex = ui.explorer
		_check(ui.mode == ui.Mode.WALK and ex.player != null, "spawn " + hero)
		var body: Sprite2D = ex.player.get_node("Body")
		_check(body.texture.resource_path.ends_with(hero + ".png"), "sheet " + hero)
		var origin: Vector2 = ex.player.position
		_check(ex._can_stand(origin), "valid spawn")
		_click(MOUSE_BUTTON_WHEEL_DOWN, Vector2(500,310))
		_check(ex.camera.zoom == Vector2(2,2), "wheel down ignored")
		await _snap("03-"+hero)
		_key(KEY_Z)
		_click(MOUSE_BUTTON_WHEEL_UP, Vector2(500,310))
		_check(ex.camera.zoom == Vector2.ONE, "wide view")
		await _snap("03-wide-"+hero)
		_key(KEY_Z)
		_check(ex.camera.zoom == Vector2(2,2) and ex.player.position == origin, "zoom in")
		_key(KEY_M)
		_check(ui.mode == ui.Mode.MAP and not ex._active, "map pauses movement")
		await _snap("04-chart")
		_send_key(KEY_D, true)
		for tick in 3: await physics_frame
		_check(ex.player.position == origin, "map blocks key input")
		_key(KEY_ESCAPE)
		for tick in 6: await physics_frame
		_send_key(KEY_D, false)
		_check(ex.player.position.x > origin.x and body.frame_coords.y == 2, "hold D while walking")
		_send_key(KEY_LEFT, true)
		for tick in 9: await physics_frame
		_send_key(KEY_LEFT, false)
		_check(ex.player.position.x < origin.x and body.frame_coords.y == 1, "move left")
		await physics_frame
		_check(body.frame_coords.x == 0, "stand after releasing the keys")
		ex.start(hero)
		# Walk to the station from the plaza without teleporting.
		var path: Array = path_a if hero == "a1" else path_b
		for course in [[Vector2.LEFT,106], [Vector2.UP,106]]:
			for i in course[1]:
				ex._advance(course[0], 1.0/168.0)
				path.append(ex.player.position)
				_check(ex._can_stand(ex.player.position), "inside footpath")
		await process_frame
		await process_frame
		_check(ex.player.position == Vector2(658,338), "reach station")
		_key(KEY_E)
		_check(ui.mode==ui.Mode.WALK and ex.town==ex.home and ex._active,"no scenery popup")
		for key in [KEY_SPACE, KEY_ENTER]:
			_key(key)
			_check(ui.mode==ui.Mode.WALK and ex._active and ui.life.room=="station","enter station")
			_key(KEY_ESCAPE)
			_check(ex.town==ex.home and ex.player.position==Vector2(658,338) and ui.mode==ui.Mode.WALK,"leave at station door")
		_click(MOUSE_BUTTON_LEFT, Vector2(640,665))
		_check(ui.mode == ui.Mode.WALK and ex._active, "no scenery click")
		await _snap("05-station")
		_key(KEY_ESCAPE)
		await _snap("06-pause")
		_check(ui.mode == ui.Mode.PAUSE and not ex._active, "pause")
		_key(KEY_DOWN)
		_key(KEY_ENTER)
		await process_frame
		_check(ui.mode == ui.Mode.SELECT, "choose again")
	_check(path_a == path_b, "same journey")
	# Pointer input should also select a character and enter the town.
	_click(MOUSE_BUTTON_LEFT, Vector2(485,290))
	await process_frame
	_check(ui.choice==0 and ui.mode==ui.Mode.WALK, "click card")
	# Check each marker, including areas where the camera stops at the shore.
	var ex = ui.explorer
	# Stand behind a lamp and at three tight turns, checking the foreground and limits.
	var fixtures := {"lamp": Vector2(509, 448), "terrace": Vector2(100,315), "turn": Vector2(762,900)}
	for label in fixtures:
		ex.player.position = fixtures[label]
		_check(ex._can_stand(ex.player.position), "standing at " + label)
		ex._follow_player()
		ex.camera.force_update_scroll()
		await _snap("09-" + label)
		var in_front: bool = ex.town._lamp_fronts.any(func(node): return node.visible)
		_check(in_front == (label=="lamp"), "lamp occlusion " + label)
	for i in ui.places.size():
		var at: Vector2 = ui.places[i].pos
		_check(ex._can_stand(at), "map label %s" % ui.places[i].title)
		ex.player.position = at
		ex._follow_player()
		ex.camera.force_update_scroll()
		await _snap("07-point-%d" % i)
		_key(KEY_E)
		_check(ui.mode == ui.Mode.WALK and ex._active, "uninterrupted walking %d" % i)
	_key(KEY_M)
	_check(ui.chart_index==ui.places.size()-1 and ui.places[ui.chart_index].pos==ex.player.position, "map opens on nearest place")
	await _snap("08-beach-map")
	print("PLAYTEST ", checks, " checks, ", failures, " failed")
	quit(1 if failures else 0)
