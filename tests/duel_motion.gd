extends SceneTree
## 以 60 帧推进实战并检查镜头、命中帧和重置。图形模式追加 -- --frames 可输出逐帧预览。

const RATE := 60
const KEYS := [KEY_4,KEY_2,KEY_5,KEY_2,KEY_2,KEY_2]
var folder := ""
var frame := 0
var view
var errors := 0


func _initialize() -> void:
	root.set_meta("journey_file","")
	_play.call_deferred()


func _check(value: bool, label: String) -> void:
	if not value:
		if errors < 5: push_error(label)
		errors += 1


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)


func _play() -> void:
	if "--frames" in OS.get_cmdline_user_args():
		var base := ProjectSettings.globalize_path("res://../build/").simplify_path()
		if not OS.has_feature("editor"): base = OS.get_executable_path().get_base_dir().get_base_dir()
		folder = base.path_join("duel-frames")
		if DirAccess.make_dir_recursive_absolute(folder) != OK:
			push_error("Unable to create output directory")
			quit(1)
			return
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var ui = current_scene.get_node("Interface/Outing")
	_key(KEY_ENTER)
	_key(KEY_B)
	view = ui.duel
	view.set_process(false)
	var runner = view.runner
	var selected := 0
	var wait_frames := 0
	var impact_frames := 0
	var last_time := 0.0
	var kinds: Dictionary = {}
	while frame < 30*RATE:
		view._process(1.0/RATE)
		var camera: Transform2D = view._field_camera()
		if runner.phase == "action" and runner.event.kind == "attack":
			kinds[runner.event.element] = true
			var t: float = view._effect_time()
			_check(t >= last_time, "animation played backwards")
			_check((t < view.IMPACT) == (runner.progress < view.IMPACT), "impact out of sync")
			if t == view.IMPACT: impact_frames += 1
			last_time = t
			# 短暂的命中震动不能让场地外的像素进入画面。
			var rect := camera*Rect2(0,-36,1280,720)
			_check(rect.grow(0.51).encloses(Rect2(0,0,1280,495)),"field edge exposed")
		else:
			_check(camera == Transform2D.IDENTITY,"camera failed to settle")
			last_time = 0.0
		if runner.phase == "choice":
			wait_frames += 1
			if selected >= KEYS.size(): break
			if wait_frames == 8:
				# 先移动到招式，便于录屏时看清预览。
				var pointer := InputEventMouseMotion.new()
				pointer.position = view._move_box(KEYS[selected]-KEY_1).get_center()
				root.push_input(pointer,true)
			if wait_frames >= (60 if selected == 0 else 35):
				_key(KEYS[selected])
				selected += 1
				wait_frames = 0
		if runner.phase == "result":
			wait_frames += 1
			if wait_frames > 45: break
		if folder:
			await process_frame
			await RenderingServer.frame_post_draw
			var path := folder.path_join("%04d.jpg" % frame)
			_check(root.get_texture().get_image().save_jpg(path,0.98)==OK,"frame capture")
		frame += 1
	print("演示行动 ",runner.snapshot().turns," 玩家选招 ",selected," 胜方 ",runner.snapshot().winner)
	_check(runner.phase == "result" and runner.snapshot().winner == 0, "expected win")
	_check(runner.snapshot().turns == 9 and selected == KEYS.size(), "turn order changed")
	_check(kinds.has_all(["火","木","水"]) and impact_frames >= 8, "missing elemental hit")
	_key(KEY_R)
	_check(view._field_camera() == Transform2D.IDENTITY and view._effect_time() == 0,"replay carries effects")
	print("DUEL-MOTION frames=",frame," held=",impact_frames," errors=",errors)
	quit(1 if errors else 0)
