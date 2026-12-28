extends SceneTree
## Uses only a separate, disposable save. Optional -- --write ID / --read ID test across app launches.

var ui
var progress
var checks := 0
var failures := 0
var file := ""
var shots := false
var flags: PackedStringArray


func _initialize() -> void:
	flags = OS.get_cmdline_user_args()
	var tag := str(OS.get_process_id())
	if flags.size() > 1 and flags[0] in ["--write","--read"] and flags[1].is_valid_int():
		tag = flags[1]
	file = "user://prairie-test-"+tag+".json"
	root.set_meta("journey_file",file)
	shots = "--shots" in flags
	_play.call_deferred()


func _check(value: bool, title: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(title)


func _key(code: Key) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event,true)


func _click(pos: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = pos
	click.pressed = true
	root.push_input(click,true)


func _snap(label: String) -> void:
	if not shots: return
	await process_frame
	await RenderingServer.frame_post_draw
	var base := ProjectSettings.globalize_path("res://../build/").simplify_path()
	if not OS.has_feature("editor"): base = OS.get_executable_path().get_base_dir().get_base_dir()
	_check(root.get_texture().get_image().save_png(base.path_join("p3-"+label+".png"))==OK,label)


func _open() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	progress = ui.journey


func _start() -> void:
	_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	_check(ui.mode == ui.Mode.WALK and ui.explorer._can_stand(ui.explorer.player.position),"spawn or resume")


func _wait() -> void:
	# A faster opponent may knock out all six 1-HP units before control returns.
	for i in 200:
		if ui.duel.runner.phase=="replace": _key(KEY_ENTER)
		if ui.duel.runner.phase in ["choice","result"]: return
		ui.duel._process(0.1)
	_check(false,"player did not regain control")


func _contact(species: String) -> void:
	var ex = ui.explorer
	ex.player.position = ex.coast.positions[species]
	ex._follow_player()
	ex.camera.force_update_scroll()
	ui.grace = 0.0
	ui._process(0.001)
	_check(ui.mode == ui.Mode.DUEL and ui.duel.state.wild,"wild contact "+species)
	ui.duel.set_process(false)
	_check(ui.duel.state.teams[1][0].id == species,"right species")
	_wait()


func _roll(success: bool) -> void:
	# Choose a reproducible seed, then take the ordinary input and RNG path.
	var probe := RandomNumberGenerator.new()
	for i in 1000:
		probe.seed = i
		if (probe.randi_range(1,100) <= ui.duel.state.chance) == success:
			ui.duel.runner._duel.rng.seed = i
			return
	_check(false,"missing RNG case")


func _reset_wilds() -> void:
	_key(KEY_G)
	_check(not progress.meadow and progress.party.all(func(u):return u.hp==u.max_hp),"free healing")
	_key(KEY_G)
	_check(progress.meadow,"return to meadow")


func _play() -> void:
	await _open()
	if "--read" in flags:
		await _verify_save()
		_finish()
		return
	_check(not progress.loaded,"isolated new journey")
	_key(KEY_2)
	_start()
	var ex = ui.explorer
	_check(ex._can_stand(ui.EAST),"town exit is walkable")
	ex.player.position = Vector2(1422,520)
	ex._advance(Vector2.RIGHT,0.135)
	ui._process(1.6)
	_check(progress.meadow,"walk across town boundary")
	_check(ex._can_stand(ex.coast.EXIT),"meadow exit is walkable")
	_check(not ex._can_stand(Vector2(224,736)) and not ex._can_stand(Vector2(1400,189)) and not ex._can_stand(Vector2(640,980)),"pond, mill, sea blocked")
	for p in ex.coast.landmarks(): _check(ex._can_stand(p.pos),"walkable habitat "+p.title)
	_check(_connected(ex),"walkable path to each species")
	var first: Dictionary = ex.coast.positions.duplicate()
	for i in 120: ui._process(1.0/60)
	for id in first:
		if preload("res://core/habitats.gd").trace(id):
			_check(first[id]==ex.coast.positions[id] and not ex.coast.is_present(id),"distant trace "+id)
			continue
		_check(first[id] != ex.coast.positions[id] and ex._can_stand(ex.coast.positions[id]),"roams "+id)
	_key(KEY_M)
	await _snap("map")
	_key(KEY_M)
	_key(KEY_Z)
	ui._process(2)
	await _snap("prairie")
	_key(KEY_Z)
	ex._advance(Vector2.LEFT,0.45)
	ui._process(0.02)
	_check(not progress.meadow,"walk back to town")
	_click(ui.MENU_KEY.get_center())
	_click(ui.ROAD_KEY.get_center())
	ui._process(2)
	await _snap("arrival")
	for step in 130:
		ex._advance(ex.player.position.direction_to(ex.coast.positions.lamp),1.0/60)
		ui._process(1.0/60)
		if ui.mode == ui.Mode.DUEL: break
	_check(ui.mode == ui.Mode.DUEL,"walking into roaming snail")
	if ui.duel == null:
		_finish()
		return
	ui.duel.set_process(false)
	var contact: Vector2 = ex.player.position
	_wait()
	_check(ui.duel.state.chance == 25,"full HP chance")
	await _snap("encounter")
	_key(KEY_2)
	_wait()
	_check(ui.duel.state.chance > 25,"damaged creature easier to catch")
	_roll(false)
	_key(KEY_C)
	_wait()
	_check(ui.duel.runner.phase == "choice" and progress.party.size() == 2 and ui.duel.state.turns >= 3,"failed capture costs turn")
	_click(ui.duel.ESCAPE.get_center())
	_wait()
	_check(ui.duel.state.outcome == "escaped" and progress.party[0].hp < 100,"escape keeps spent HP")
	_key(KEY_ESCAPE)
	ui._process(0.2)
	_check(ui.mode == ui.Mode.WALK and ex.player.position == contact,"no immediate rematch")
	_reset_wilds()
	for id in ["reed","crag","lamp","oat","ray","spark"]:
		_contact(id)
		var size_before: int = progress.party.size()+progress.storage.size()
		if id == "reed":
			_key(KEY_2)
			_wait()
			await _snap("reed")
		_roll(true)
		_click(ui.duel.CAPTURE.get_center())
		ui.duel._process(0.58)
		if id == "reed": await _snap("capture")
		_wait()
		ui.duel._process(2.0)
		_check(ui.duel.state.outcome == "caught" and ui.duel.runner.phase == "result","caught "+id)
		_check(progress.party.size()+progress.storage.size()==size_before+1 and progress.party.size()<=6,"grant once and respect capacity")
		if id == "ray": await _snap("sent")
		_key(KEY_ENTER)
		if ui.comic != null:
			_key(KEY_ESCAPE)
			_check(ui.comic == null and ui.mode == ui.Mode.WALK,"close evolution before walking")
		if id == "reed":
			_key(KEY_P)
			_key(KEY_3)
			_key(KEY_ENTER)
			_check(progress.party[0].id == "reed","make caught unit leader")
			_key(KEY_P)
		if id != "spark": _reset_wilds()
	_check(progress.party.size()==6 and progress.storage.size()==2,"auto storage")
	_check(progress.collection().size()==6,"collected all species")
	_key(KEY_P)
	await _snap("team")
	_key(KEY_TAB)
	await _snap("storage")
	_key(KEY_ENTER)
	_key(KEY_2)
	_key(KEY_ENTER)
	_check(progress.party[1].id == "ray" and progress.storage[0].id == "ember","exchange from full team")
	_key(KEY_X)
	_check(progress.party.size()==5,"deposit")
	_key(KEY_TAB)
	_key(KEY_3)
	_key(KEY_ENTER)
	_check(progress.party.size()==6 and progress.party[5].id == "ray","withdraw")
	_key(KEY_ESCAPE)
	_reset_wilds()
	_contact("crag")
	_check(ui.duel.state.teams[0][0].id=="reed","new lead enters wild combat")
	_key(KEY_4)
	ui.duel._process(0.21)
	await _snap("wind")
	_wait()
	_key(KEY_5)
	_key(KEY_1)
	_check(ui.duel.switch_panel != null,"cannot switch to active")
	await _snap("switch")
	_key(KEY_6)
	_check(ui.duel.state.active[0]==5 and ui.duel.switch_panel==null,"switch to slot six")
	_wait()
	await _snap("new-member")
	_key(KEY_F)
	_wait()
	_key(KEY_ENTER)
	_reset_wilds()
	_contact("lamp")
	for turn in 20:
		if ui.duel.runner.phase == "result": break
		_key(KEY_2)
		_wait()
	_check(ui.duel.state.outcome == "won","defeat wild without capture")
	_key(KEY_ENTER)
	_reset_wilds()
	for u in progress.party: u.hp = 1
	_contact("spark")
	for turn in 20:
		if ui.duel.runner.phase == "result": break
		_key(KEY_3)
		_wait()
	_check(ui.duel.state.outcome == "lost" and not progress.meadow,"wipe returns town")
	_key(KEY_ENTER)
	_check(progress.party.size() == 6 and progress.party.all(func(u):return u.hp==u.max_hp),"defeat loses no units")
	_key(KEY_G)
	_contact("oat")
	_key(KEY_1)
	_wait()
	_key(KEY_F)
	_wait()
	_key(KEY_ENTER)
	_key(KEY_Z)
	ex.player.position = Vector2(730,540)
	ui._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(progress.error.is_empty() and progress.loaded,"save succeeded")
	if not "--write" in flags:
		await _open()
		await _verify_save()
	_finish()


func _verify_save() -> void:
	_check(progress.loaded and ui.choice==1 and progress.meadow,"resume heroine in meadow")
	await _snap("resume")
	_start()
	_check(ui.explorer.player.position == Vector2(730,540) and ui.wide_view,"saved map position and zoom")
	_check(progress.party.size()==6 and progress.storage.size()==2 and progress.party[0].id=="reed","saved roster")
	_check(progress.collection().size()==6 and progress.party[0].hp < progress.party[0].max_hp,"saved HP and collection")
	var units: Array = progress.party.duplicate(true)
	_key(KEY_B)
	_key(KEY_ESCAPE)
	_key(KEY_UP)
	_key(KEY_ENTER)
	_check(progress.party==units and progress.meadow,"practice does not alter adventure")
	ui._save()
	var broken := FileAccess.open(file,FileAccess.WRITE)
	broken.store_string("{")
	broken.close()
	var recovery = ui.Journey.new()
	recovery.restore(file)
	_check(recovery.loaded and recovery.collection().size()==6 and recovery.error != "", "backup recovery")


func _connected(ex) -> bool:
	var queue := [Vector2(130,440)]
	var visited := {queue[0]:true}
	var i := 0
	while i < queue.size():
		var at: Vector2 = queue[i]
		i += 1
		for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			var next: Vector2 = at+dir*10
			if visited.has(next) or not ex._can_stand(next): continue
			visited[next] = true
			queue.append(next)
	for place in ex.coast.landmarks():
		if not visited.has(place.pos.snapped(Vector2(10,10))): return false
	return true


func _finish() -> void:
	ui.journey.file_path = ""
	if not "--write" in flags:
		for ext in ["",".bak",".tmp"]:
			if FileAccess.file_exists(file+ext): DirAccess.remove_absolute(file+ext)
	print("PRAIRIE checks=",checks," errors=",failures)
	quit(1 if failures else 0)
