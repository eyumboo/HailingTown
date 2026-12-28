extends SceneTree
## 由 tools/verify_reviews.ps1 在各版真实程序里启动。只通过游戏按键写入隔离的临时验收记录。
const FIRST := [10,11,18,44,45]
const START_AT := [1,10,18,44,1,50]
var step: int
var errors := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or not args[0].is_valid_int() or not args[1].is_valid_int():
		quit(2)
		return
	step = int(args[0])
	root.set_meta("journey_file","")
	root.set_meta("review_file","user://test-history-"+args[1]+".cfg")
	_run.call_deferred()


func _tap(code: Key) -> void:
	for down in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.pressed = down
		root.push_input(ev,true)


func _check(ok: bool, message: String) -> void:
	if ok: return
	errors += 1
	push_error(message)


func _expected(number: int) -> int:
	var old := 1 if number % 2 else 2
	match step:
		0: return 0
		1: return 0 if number in FIRST else old
		2: return 3-old if number in FIRST else 0
		3: return 3-old if number in FIRST and number!=44 else old
		4: return 0 if number in [1,5] else old
		5:
			if number==18: return 0
			return old if number==44 else 3-old
	return -1


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var ui := current_scene.get_node("Interface/Outing")
	# 首次到 0.1.7 时停留在选角页，让主线程逐帧读完立绘。最后一次则立即进厅。
	if step==2:
		for frame in 80: await process_frame
		_check(ui.portraits_ready==50,"选角页预载")
	_tap(KEY_V)
	var hall = ui.gallery
	_check(hall.selected+1==START_AT[step],"上次浏览位置")
	_check(hall._entries[0].name==("抱烬小熊猫" if step in [2,5] else "绒烬鼬"),"第二批版本")
	_check(hall._entries[17].name==("云砧象" if step in [0,4] else "雷鼓熊蛙"),"第一批版本")
	_tap(KEY_HOME)
	for number in range(1,51):
		_check(hall.selected==number-1 and hall._status(number-1)==_expected(number),"标记 %02d" % number)
		match step:
			0: _tap(KEY_1 if number%2 else KEY_2)
			1:
				if number in FIRST: _tap(KEY_2 if number%2 else KEY_1)
			2:
				if number not in FIRST: _tap(KEY_2 if number%2 else KEY_1)
				if number==44: _tap(KEY_2)
			3:
				if number in [1,5,18]: _tap(KEY_0)
			4:
				if number in [2,10]: _tap(KEY_0)
		_tap(KEY_RIGHT)
	if step<5:
		_tap(KEY_HOME)
		for offset in (START_AT[step+1]-1): _tap(KEY_RIGHT)
	_tap(KEY_ESCAPE)
	if step==5 and not errors:
		var path: String = root.get_meta("review_file")
		for suffix in ["",".wave1",".wave2"]:
			if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("REVIEW step=%d checked=50 errors=%d" % [step,errors])
	quit(1 if errors else 0)
