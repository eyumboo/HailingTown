extends SceneTree
## Run both the real entry scene and the exported game via --script. Add -- --shots for renders.

var ui
var view
var checks := 0
var failed := 0
var images: Dictionary = {}


func _initialize() -> void:
	root.set_meta("journey_file","")
	_play.call_deferred()


func _check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)


func _key(code: Key) -> void:
	for down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		root.push_input(key,true)


func _click(pos: Vector2) -> void:
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = pos
		click.pressed = down
		root.push_input(click,true)


func _snap(label: String) -> void:
	if label in images or not "--shots" in OS.get_cmdline_user_args(): return
	images[label] = true
	await process_frame
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../build/").simplify_path()
	if not OS.has_feature("editor"):
		folder = OS.get_executable_path().get_base_dir().get_base_dir()
	var output := folder.path_join("duel-" + label + ".png")
	_check(root.get_texture().get_image().save_png(output) == OK,"capture " + label)


func _play() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	for i in 2:
		_key(KEY_1 if i == 0 else KEY_2)
		_key(KEY_ENTER)
		await process_frame
		var ex = ui.explorer
		ex._advance(Vector2.LEFT,0.04)
		if i == 1: _key(KEY_Z)
		var position: Vector2 = ex.player.position
		var zoom: Vector2 = ex.camera.zoom
		await _snap("town")
		if i == 0: _key(KEY_B)
		else:
			_click(ui.MENU_KEY.get_center())
			_click(ui.MATCH_KEY.get_center())
		view = ui.duel
		if view == null:
			push_error("failed to enter duel")
			quit(1)
			return
		# Advance only at specified times while still dispatching real input to the scene.
		view.set_process(false)
		_check(ui.mode == ui.Mode.DUEL and not ex.visible and not ex._active, "town frozen")
		var initial: Dictionary = view.runner.snapshot()
		_check(initial.turns == 0 and initial.ticks == 0 and initial.winner == -1,"new match")
		_key(KEY_M)
		_key(KEY_B)
		_key(KEY_Z)
		_check(ui.duel == view and ex.camera.zoom == zoom,"town inputs isolated")
		_check(await _play_match(true) == 0, "win with both heroes")
		if i == 0: _key(KEY_R)
		else: _click(view._menu_box(0).get_center())
		_check(view.runner.snapshot() == initial and view.runner.event.is_empty(),"rematch after win")
		_check(await _play_match(false) == 1,"loss with both heroes")
		if i == 0:
			_key(KEY_ENTER)
			_check(view.runner.snapshot() == initial, "rematch after loss")
			view._process(1.0)
			_key(KEY_LEFT)
			_key(KEY_ENTER)
			_check(view.runner.event.name == "撞击","select move with arrow keys")
			_click(view.PAUSE_BOX.get_center())
			_key(KEY_DOWN)
			_key(KEY_ENTER)
			_check(view.runner.snapshot() == initial and not view.runner.paused,"restart via pause")
			_key(KEY_ESCAPE)
			_click(view._menu_box(2).get_center())
		else:
			_key(KEY_ESCAPE)
		await process_frame
		_check(ui.duel == null and ui.mode == ui.Mode.WALK and ex.visible and ex._active,"back to town")
		_check(ui.choice == i and ex.player.position == position and ex.camera.zoom == zoom,"preserve hero, position and zoom")
		_key(KEY_M)
		_check(ui.mode == ui.Mode.MAP,"map works after battle")
		_key(KEY_M)
		_key(KEY_B)
		_check(ui.duel.runner.snapshot() == initial,"re-enter via town")
		_key(KEY_ESCAPE)
		_key(KEY_UP)
		_key(KEY_ENTER)
		_check(ui.mode == ui.Mode.WALK,"leave new match immediately")
		_key(KEY_ESCAPE)
		_key(KEY_DOWN)
		_key(KEY_ENTER)
		_check(ui.mode == ui.Mode.SELECT,"select next hero")
	print("DUEL-PLAYTEST ", checks, " checks, ", failed, " failed")
	quit(1 if failed else 0)


func _play_match(offense: bool) -> int:
	var runner = view.runner
	var count := 0
	var switched := false
	var saw_empty := false
	for i in 200:
		match runner.phase:
			"charge","thinking": view._process(0.8)
			"choice":
				var state: Dictionary = runner.snapshot()
				view._process(15.0)
				_check(state == runner.snapshot(), "selection stops combat time")
				if count == 0: await _snap("choice")
				if state.active == [1,1]: await _snap("reserve")
				if offense and not view.moves[3].enabled and not saw_empty:
					_key(KEY_4)
					saw_empty = true
					_check(runner.phase == "choice" and state == runner.snapshot(),"insufficient EP keeps turn")
					await _snap("low-ep")
				if not offense:
					_key(KEY_3)
				elif state.active == [0,1] and view.moves[4].enabled:
					_click(view._move_box(4).get_center())
					switched = true
				elif view.moves[3].enabled:
					_key(KEY_4)
				elif view.moves[1].enabled:
					_click(view._move_box(1).get_center())
				else:
					_key(KEY_1)
				_check(runner.phase == "action","input launches action")
			"action":
				count += 1
				var outcome: Dictionary = runner.event
				var after: Dictionary = runner.snapshot()
				var label: String = outcome.element if outcome.kind == "attack" else outcome.kind
				var duration := 1.1 if outcome.ko else 0.8
				_key(KEY_4)
				_click(view._move_box(0).get_center())
				_check(after == runner.snapshot() and count == after.turns,"no double submit")
				view._process(duration*0.28)
				var victim: int = 1 - outcome.side
				var slot: int = runner.before.active[victim]
				_check(view._display_hp(victim,slot) == runner.before.teams[victim][slot].hp,"hold hp until impact")
				await _snap("launch-" + label)
				if count == 1:
					_key(KEY_ESCAPE)
					var t: float = runner.progress
					await _snap("pause")
					view._process(9.0)
					_key(KEY_1)
					_check(runner.paused and t == runner.progress and after == runner.snapshot(),"frozen mid animation")
					_key(KEY_ESCAPE)
				view._process(duration*0.26)
				await _snap("impact-" + label)
				view._process(duration*0.15)
				_check(view._display_hp(victim,slot) == after.teams[victim][slot].hp,"hp after hit")
				if outcome.replaced:
					_check(view._visible_slot(victim) == slot,"outgoing unit during knockout")
				view._process(duration*0.21)
				_check(view._visible_slot(victim) == after.active[victim],"incoming unit after hit")
				view._process(duration*0.12)
			"result":
				var final: Dictionary = runner.snapshot()
				_check(count == final.turns and final.winner >= 0,"one action per animation")
				if offense: _check(switched and saw_empty,"exercised switch and EP gate")
				await _snap("win" if offense else "loss")
				print("hero ",ui.choice," winner=",final.winner," actions=",count)
				return final.winner
	return -1
