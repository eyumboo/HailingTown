extends SceneTree
## 由选角页真实转发按键与鼠标，独立检查验收记录。可选 --write 编号 再 --read 编号。
const Room := preload("res://ui/rare_room.gd")
const AFTER_TWO := [342,1,1] # 344 个阶段中，已通过、待修改各一格。
var outer
var checks := 0
var errors := 0
var dest := ""
var path := ""
var phase := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--shots" in args:
		args.erase("--shots")
		if DisplayServer.get_name()=="headless":
			quit(2)
			return
		dest = ProjectSettings.globalize_path("user://rare-room-shots")
		DirAccess.make_dir_recursive_absolute(dest)
	var suffix := "%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	if not args.is_empty():
		if args.size()!=2 or args[0] not in ["--write","--read"] or not args[1].is_valid_int():
			quit(2)
			return
		phase = args[0]
		suffix = args[1]
	path = "user://p18-04-trip-%s" % suffix
	if FileAccess.file_exists(path+".cfg")!=(phase=="--read"):
		quit(2)
		return
	root.set_meta("journey_file",path+".json")
	root.set_meta("review_file",path+".old")
	root.set_meta("rare_review_file",path+".cfg")
	root.set_meta("audio_file","")
	_run.call_deferred()


func _key(code: Key, unicode := 0) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.pressed = down
		e.keycode = code
		e.unicode = unicode
		root.push_input(e,true)


func _click(box: Rect2) -> void:
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = box.get_center()
		root.push_input(e,true)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _shot(label: String) -> void:
	await process_frame
	await process_frame
	if dest=="": return
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	_check(shot and shot.get_size()==Vector2i(1280,720) and shot.save_png(dest+"/"+label+".png")==OK,"截图 "+label)


func _run() -> void:
	if change_scene_to_file("res://main.tscn")!=OK:
		quit(1)
		return
	await scene_changed
	outer = current_scene.get_node("Interface/Outing")
	if outer.sound!=null: outer.sound.audible = false
	_check(await _travel()==true,"运行至返回选角页")
	_check(not FileAccess.file_exists(path+".json") and not FileAccess.file_exists(path+".old")
			and not FileAccess.file_exists(path+".old.wave1") and not FileAccess.file_exists(path+".old.wave2"),
			"不建立或覆盖其他档案")
	if dest!="": print("P18_04_SHOTS ",dest)
	print("P18_04_TRIP checks=%d errors=%d"%[checks,errors])
	quit(0 if errors==0 else 1)


func _travel() -> bool:
	if outer.mode!=outer.Mode.SELECT: return false
	_key(KEY_R)
	var room: Room = outer.rare_room
	if not room: return false
	room.set_process(false)
	_check(room.ids.size()==120 and room.review.keys.size()==344 and room.ids[68]=="sky01" and room.ids[87]=="sky20" and room.ids[88]=="bud01" and room.ids[99]=="bud12" and room.ids[100]=="sun01" and room.ids[119]=="sun20",
			"实机入口 120 族 344 阶段")
	if phase=="--read":
		var before := FileAccess.get_file_as_string(path+".cfg")
		_check(room.review.counts()==AFTER_TWO and room.form.id=="ember" and room.stage==1
				and room.review.note("ember_1")=="走动时尾部偏高2","独立进程重读阶段与备注")
		_key(KEY_ESCAPE)
		return outer.rare_room==null and FileAccess.get_file_as_string(path+".cfg")==before
	_check(room.family==0 and room.stage==2 and room.review.marks.is_empty(),"从选角页 R 进入默认终形")
	await _shot("compare")
	if dest!="":
		for i in [1,2,3]:
			room.select_family(i)
			await _shot("compare-%02d"%(i+1))
		room.select_family(0)
	_key(KEY_TAB)
	await _shot("picker")
	_key(KEY_8)
	_key(KEY_8)
	_check(room.form.id=="sky20" and room.stage==2 and room.form.ready and room.form.normal and room.form.rare,
			"两位族号可直达浮空末族，普通珍稀均已接入")
	_key(KEY_TAB)
	_key(KEY_1)
	_key(KEY_0)
	_key(KEY_0)
	_check(room.form.id=="bud12" and room.stage==2 and room.form.ready and room.form.normal and room.form.rare,"三位族号直达腹地末族")
	_key(KEY_TAB)
	_key(KEY_1)
	_key(KEY_0)
	_key(KEY_ENTER)
	_check(room.family==9 and room.mode=="compare","两位族号 10 可立即确认")
	_key(KEY_TAB)
	_key(KEY_0)
	_key(KEY_5)
	_check(room.form.id=="ex50" and room.stage==1,"直达已选第五族")
	await _shot("pair")
	_key(KEY_Q)
	_key(KEY_ENTER)
	_check(room.mode=="zoom" and room.form.id=="ex44","单次切族再放大")
	await _shot("zoom")
	_click(room._zoom_tab(0))
	_click(Room.PLUS)
	_click(Room.PLUS)
	_check(room.stage==0 and room.magnification==2,"放大页鼠标切换初形再放大")
	await _shot("zoom-detail")
	_click(room._zoom_tab(2))
	_key(KEY_ESCAPE)
	_key(KEY_V)
	_click(room._action_box(5))
	_click(Room.SCRUB)
	_check(room.action=="ultimate" and not room.playing,"终极试映定位")
	await _shot("ultimate")
	_key(KEY_DOWN)
	room._process(1.6)
	_key(KEY_SPACE)
	_check(room.action=="map" and room.elapsed>1 and not room.playing,"切至地图跟随并暂停")
	await _shot("map")
	_key(KEY_R)
	_check(room.elapsed==0.0 and room.playing,"试映 R 重播，不打开第二个展馆")
	_key(KEY_ESCAPE)
	_check(outer.rare_room==room and room.mode=="compare","从试映返回")
	_key(KEY_TAB)
	_key(KEY_0)
	_key(KEY_1)
	var can_mark: bool = room.form.ready and room.forms[1].ready
	if can_mark:
		_key(KEY_1)
		_click(room._card(1))
		_key(KEY_2)
		_key(KEY_M,109)
		await process_frame
		await process_frame
		if not room.editor: return false
		_check(room.editor.edit.text=="" and room.editor.edit.has_focus(),"M 不进入意见正文")
		room.editor.edit.insert_text_at_caret("走动时尾部偏高")
		_key(KEY_2,50)
		await _shot("note")
		_key(KEY_ENTER)
		_check(room.editor==null and room.mode=="compare" and room.review.note("ember_1")=="走动时尾部偏高2",
				"输入意见时数字不改标记，回车不穿透")
		_check(room.review.counts()==AFTER_TWO,"只改当前阶段")
		room._process(3.0)
		await _shot("marked")
	elif phase!="": return false
	_click(Room.BACK)
	_check(outer.rare_room==null and outer.mode==outer.Mode.SELECT,"鼠标退出返回原入口")
	_click(outer.RARE_KEY)
	if not outer.rare_room: return false
	if can_mark:
		var again: Room = outer.rare_room
		_check(again.review.counts()==AFTER_TWO and again.stage==1 and again.review.note("ember_1")=="走动时尾部偏高2",
				"点击再次入馆，断点、标记和意见保留")
	_key(KEY_ESCAPE)
	return outer.rare_room==null and outer.mode==outer.Mode.SELECT
