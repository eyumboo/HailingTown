extends SceneTree
## --shots 在渲染窗口下保存独立截图。通过与主流程相同的 handle 入口模拟按键和点击。
const Games := preload("res://ui/field_games.gd")
const Sites := preload("res://world/field_sites.gd")
const NEST := {"meadow":"ex50","magnet":"ex25","mangrove":"bay03","belfry":"bay06","cloudfield":"sky02","boltisle":"sky15"}
const FISH := {"shore":"ex07","magnet":"ex19","flats":"bay02"}
var page := Games.new()
var results: Array[String] = []
var cues: Array[String] = []
var errors := 0
var checks := 0
var saved := 0
var output := ""


func _initialize() -> void:
	if "--shots" in OS.get_cmdline_user_args():
		if DisplayServer.get_name() == "headless":
			quit(2)
			return
		output = ProjectSettings.globalize_path("user://field_games/")
		DirAccess.make_dir_recursive_absolute(output)
		print("SCREENS ",output)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _open(kind: String, place: String, species := "", claimed := false, fed := false) -> void:
	results.clear()
	cues.clear()
	page.open(kind,place,species,claimed,fed)
	_check(page.visible and page.is_processing(),place + " 启用")
	# 逐帧推进，输入与画面对应同一时刻。
	page.set_process(false)
	_check(page._props.get_size() == Vector2(1536,1024) and page._backdrop.get_size() == Vector2(1536,1024),place + " 贴图")


func _key(code: Key, echo := false, pressed := true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.echo = echo
	event.pressed = pressed
	page.handle(event)


func _click(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var move := InputEventMouseMotion.new()
	move.position = point
	page.handle(move)
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = true
	page.handle(event)


func _tick(until: String) -> void:
	for frame in 360:
		if page.phase == until: return
		page._process(1.0/60)
	_check(false, "超时 %s → %s" % [page.phase, until])


func _shot(label: String) -> void:
	page.queue_redraw()
	await process_frame
	await process_frame
	if output.is_empty(): return
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	_check(shot.get_size() == Vector2i(1280,720) and shot.save_png(output+label+".png") == OK,label+" 截图")
	saved += 1


func _closed(value: String) -> void:
	_key(KEY_SPACE)
	_click(Vector2(1060,572))
	_key(KEY_ESCAPE)
	page._process(1.0)
	_check(results == [value] and not page.visible and not page.is_processing(),"只提交一次 "+value)


func _fish() -> void:
	_open("fish","西潮池钓点","ex07")
	await _shot("01_ready")
	_key(KEY_SPACE, true)
	_key(KEY_ENTER, false, false)
	_check(page.phase == "ready","键盘重复与松开无效")
	_click(Vector2(422,332))
	_check(page.phase == "cast","点水面抛线")
	_tick("wait")
	await _shot("02_wait")
	_key(KEY_SPACE)
	_check(page.phase == "miss" and results.is_empty(),"提前起竿")
	await _shot("03_miss")
	_key(KEY_ENTER)
	_tick("bite")
	_check(cues.has("sonar") and cues.has("water"),"入水、咬钩提示")
	_tick("miss")
	_check(results.is_empty(),"超时无结算")
	_click(Games.ACT.get_center())
	_tick("bite")
	page._process(0.32)
	await _shot("04_bite")
	_click(Vector2(555,422))
	_closed("fish")
	_open("fish","沉船坞钓点","",true)
	_click(Games.ASSIST.get_center())
	_key(KEY_SPACE)
	_tick("bite")
	page._process(10.0)
	_check(page.phase == "bite","辅助模式不限时")
	_key(KEY_ENTER)
	_closed("fish")


func _bells() -> void:
	_open("bell","余音风铃")
	_key(KEY_1)
	_check(page.phase == "listen" and page._matched == 0,"示范中不会误输入")
	page._process(0.63)
	await _shot("05_listen")
	_click(Games.REPLAY.get_center())
	_check(page._beat == -1,"点重听")
	cues.clear()
	_tick("play")
	_check(cues.size() == 4,"四次铃声")
	for i in 4: _check(cues[i] == Games.CHIMES[page.order[i]],"声音与亮铃一致")
	_key(KEY_H)
	var wrong: int = (page.order[0]+1)%3
	_key(KEY_1 + wrong)
	_check(page._matched == 0 and results.is_empty() and cues.back() == "cancel","错拍可重试")
	await _shot("06_wrong")
	_key(KEY_R)
	_key(KEY_SPACE)
	_check(page.phase == "play" and page._assist,"键盘重听、跳过并保留视觉提示")
	_key(KEY_1 + page.order[0])
	_key(KEY_1 + (page.order[1]+1)%3)
	_check(page._matched == 0 and results.is_empty(),"中间错拍从第一拍重新开始")
	for i in 4:
		if i == 2:
			page._process(20)
			await _shot("07_play")
		_click(Vector2(215+217*page.order[i],315))
	_closed("bell")


func _nest() -> void:
	_open("nest","暖绒云巢","sky02")
	await _shot("08_search")
	_click(Games.SPOTS[0]-Vector2(0,61))
	_key(KEY_1)
	_check(page._seen.size() == 1 and page.phase == "observe" and results.is_empty(),"观察同一处不重复计数")
	await _shot("09_seen")
	_click(Games.SPOTS[1])
	_check(page.phase == "feed" and results.is_empty(),"必须主动投喂")
	_click(Games.SPOTS[1])
	_check(results.is_empty(),"连点同一线索不会误投喂")
	await _shot("10_feed")
	_click(Games.ACT.get_center())
	_closed("feed")
	_open("nest","暖绒云巢","sky02",true,true)
	_check(page.phase == "lure" and page._portrait != null,"回访直接诱出")
	await _shot("11_lure")
	_key(KEY_SPACE)
	_closed("lure")
	_open("nest","空巢")
	_key(KEY_KP_1)
	_key(KEY_KP_2)
	_check(page._portrait == null and page.phase == "feed","空 ID 不虚构物种")
	await _shot("12_items")
	_key(KEY_ESCAPE)
	_closed("")
	_open("nest","麦穗软巢","ex50")
	_key(KEY_2)
	_key(KEY_3)
	_click(Games.BASKET.get_center())
	_closed("feed")


func _each_site() -> void:
	var found := {"fish":0,"bell":0,"nest":0}
	for zone in Sites.SITES:
		for row in Sites.SITES[zone]:
			var kind: String = row[0]
			if kind not in found: continue
			found[kind] += 1
			match kind:
				"fish":
					_open(kind,row[2],FISH.get(zone,""),true)
					_key(KEY_ENTER)
					_tick("bite")
					_key(KEY_SPACE)
					_closed("fish")
				"bell":
					_open(kind,row[2],"",true)
					_tick("play")
					for index in page.order: _key(KEY_1+index)
					_closed("bell")
				"nest":
					_open(kind,row[2],NEST[zone])
					_key(KEY_RIGHT)
					_key(KEY_ENTER)
					_key(KEY_ENTER)
					_check(page.phase == "feed" and page._portrait != null,row[2]+" 实际物种")
					_key(KEY_ENTER)
					_closed("feed")
					for visit in 2:
						_open(kind,row[2],NEST[zone],true,true)
						_click(Vector2(436,350))
						_closed("lure")
	_check(found == {"fish":4,"bell":4,"nest":6},"14 个站点 "+str(found))


func _run() -> void:
	root.add_child(page)
	page.done_action.connect(func(result: String): results.append(result))
	page.cue.connect(func(key: String): cues.append(key))
	await _fish()
	await _bells()
	await _nest()
	_each_site()
	_open("fish","西潮池钓点","ex07")
	_key(KEY_ENTER)
	_tick("bite")
	_click(Games.LEAVE.get_center())
	_closed("")
	_open("bell","长绸风铃")
	_click(Vector2.ZERO,MOUSE_BUTTON_RIGHT)
	_closed("")
	_open("nest","钟楼羽巢","bay06",true,true)
	_key(KEY_ESCAPE)
	_closed("")
	# 实时运行一轮，确认实际引擎自动推进计时，直到明示咬钩。
	_open("fish","沉船坞钓点")
	page.set_process(true)
	_key(KEY_H)
	_key(KEY_SPACE)
	while page.phase != "bite" and page._clock < 5:
		await process_frame
	_check(page.phase == "bite","引擎逐帧推进")
	_key(KEY_ENTER)
	_closed("fish")
	page.queue_free()
	await process_frame
	print("P22_GAMES checks=",checks," errors=",errors," screens=",saved)
	quit(int(errors>0))
