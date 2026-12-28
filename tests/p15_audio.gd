extends SceneTree
## 用独立的用户配置验证场景切换、音效、声音设置和回读。--shots 仅供图形验收。
const Music := preload("res://audio/soundscape.gd")
const Mixer := preload("res://audio/mixer.gd")
var checks := 0
var errors := 0
var ui
var closed := false


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL  ",label)


func _key(code: Key, shift := false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	e.shift_pressed = shift
	ui.handle(e)


func _click(at: Vector2, pressed := true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = at
	ui.handle(e)


func _drag(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	ui.handle(e)


func _run() -> void:
	var fn := "user://check-mix-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.set_meta("audio_file", fn)
	var audio := Music.new()
	root.add_child(audio)
	audio.set_process(false)
	check(audio.settings_path == fn and audio.levels == Music.DEFAULTS,"设置文件隔离")
	check(not audio.muted and not audio.error and audio.bank.is_empty(),"按需加载")
	check(audio.effects.size()==7,"效果音池")
	check(audio.audible == (DisplayServer.get_name() != "headless"),"静默渲染")
	for scene in ["town","wild","forest","coast","train","dive","battle","boss","town"]:
		audio.scene(scene)
		audio._process(1.4)
		var pair: Array = Music.THEMES[scene]
		check(audio.current == scene,"场景 "+scene)
		check(audio.themes.size() == (1 if pair[1] == "" else 2),"清理过渡 "+scene)
		for id in pair:
			if id == "": continue
			var row: Dictionary = audio.themes[id]
			check(row.player.stream is AudioStreamOggVorbis and row.player.stream.loop, id+" 循环")
			check(row.player.stream.get_length() > 15.0,id+" 长度")
			check(row.mix == 1.0 and row.target == 1.0,id+" 完整淡入")
			check(absf(row.player.volume_linear-audio.gain(row.channel))<.0002,id+" 音量")
			check(row.player.playing==audio.audible,id+" 播放状态")
		check(audio.effects.size()==7,"切换不增加音效池")
	check(audio.bank.size()==9,"五首主题和四套环境")
	audio.scene("wild")
	audio._process(0.18)
	check(audio.themes.town.mix < 1.0 and audio.themes.town.mix > 0.0,"切歌时渐弱")
	check(audio.themes.wild.mix < 1.0 and audio.themes.wild.mix > 0.0,"切歌时渐强")
	var wild = audio.themes.wild.player
	audio.scene("coast")
	audio._process(1.4)
	check(audio.themes.wild.player == wild and audio.themes.has("sea"),"野外只更换环境")
	audio.scene("boss")
	audio.scene("town")
	audio.scene("dive")
	audio.scene("battle")
	audio._process(1.3)
	check(audio.themes.keys()==["battle"],"同帧连续切图无遗留")
	audio.scene("none")
	check(audio.current=="battle","未知场景忽略")
	var count := 0
	for key in Music.CUES:
		audio.play_cue(key)
		count += 1
		check(audio.play_count == count, key+" 触发")
		audio.play_cue(key)
		check(audio.play_count == count, key+" 同帧去重")
		check(audio.bank[key] is AudioStreamWAV and audio.bank[key].get_length() > 0.04,key+" 音效时长")
		check(audio.bank[key].loop_mode==AudioStreamWAV.LOOP_DISABLED,key+" 单次播放")
	audio.play_cue("bad")
	check(audio.play_count==count and audio.bank.size()==25,"无效音效跳过")
	audio._process(0.2)
	audio.play_cue("click")
	check(audio.play_count==count+1,"冷却恢复")
	check(not FileAccess.file_exists(fn),"正常播音不写文件")
	for i in range(4):
		audio.set_level(i,-22)
		check(audio.levels[i] == 0,"下限")
		audio.set_level(i,105)
		check(audio.levels[i] == 100,"上限")
	audio.set_level(0,0)
	for i in range(1,4):
		check(audio.gain(i)==0.0,"总音量零")
	audio.reset()
	audio.scene("dive")
	audio._process(1.3)
	ui = Mixer.new()
	root.add_child(ui)
	ui.closed.connect(func():closed=true)
	ui.open(audio)
	check(ui.disc_index == 4 and ui.selected == 0,"设置打开")
	await process_frame
	await process_frame
	if "--shots" in OS.get_cmdline_user_args() and audio.audible:
		await RenderingServer.frame_post_draw
		var folder: String = OS.get_cmdline_user_args()[-1]
		check(root.get_texture().get_image().save_png(folder.path_join("p15-mixer.png")) == OK,"导出声音界面")
	_key(KEY_DOWN)
	_key(KEY_LEFT)
	_key(KEY_RIGHT,true)
	check(audio.levels[1]==66 and audio.levels[2]==62,"键盘音量微调")
	_key(KEY_E)
	check(audio.current=="town","切换试听")
	_key(KEY_Q)
	check(audio.current=="dive","返回当前场景")
	_key(KEY_M)
	check(audio.muted and audio.gain(1)==0 and audio.gain(2)==0 and audio.gain(3)==0,"静音")
	count = audio.play_count
	_key(KEY_SPACE)
	check(audio.play_count==count,"静音抑制新音效")
	_key(KEY_R)
	check(not audio.muted and audio.levels==Music.DEFAULTS,"重置声音")
	var pos: Vector2 = ui._slider(3).get_center()
	_click(pos)
	check(audio.levels[3]==50,"单击音效")
	_drag(pos+Vector2(75,0))
	check(audio.levels[3]==75,"拖动")
	_click(pos+Vector2(380,0),false)
	check(audio.levels[3]==100 and ui.dragging==-1,"越界释放")
	_click(ui.MUTE.get_center())
	check(audio.muted,"鼠标静音")
	_click(ui.RESET.get_center())
	check(not audio.muted and audio.levels==Music.DEFAULTS,"重置")
	_key(KEY_LEFT)
	check(audio.levels[3]==77,"独立调整音效")
	_key(KEY_M)
	_key(KEY_E)
	_key(KEY_ESCAPE)
	check(closed and not audio.error and FileAccess.file_exists(fn),"按 Esc 保存并返回")
	ui.queue_free()
	await process_frame
	check(audio.current=="dive","关闭试听恢复")
	audio.stop_all()
	check(audio.themes.is_empty() and audio.bank.is_empty(),"释放场景")
	for player in audio.effects:
		check(not player.playing and player.stream==null,"停止独立声道")
	var read := Music.new()
	root.add_child(read)
	check(read.levels==[85,70,62,77] and read.muted,"重启读取音量和静音")
	read.toggle()
	check(read.gain(3)>0.0,"取消静音恢复")
	read.flush()
	audio.queue_free()
	read.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		var done := Time.get_ticks_msec()+200
		while Time.get_ticks_msec()<done: await process_frame
	print("P15_AUDIO checks=%d errors=%d" % [checks,errors])
	quit(0 if errors==0 else 1)
