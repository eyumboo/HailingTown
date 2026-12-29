extends SceneTree
## 通过真实入口切换试映与主线，按可重放的游戏时钟导出。未传 --render 不写图像。
const Catalog=preload("res://art/story/script.gd")
var ui
var checks:=0
var errors:=0
var output:=""
var record:=false
var frames:=0
var shots:=0
var trip:="user://stage-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]


func _initialize()->void:
	seed(220715)
	root.set_meta("journey_file",trip)
	root.set_meta("audio_file","")
	root.set_meta("review_file","")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--render="): output=a.trim_prefix("--render=")
		if a=="--record": record=true
	if output!="": DirAccess.make_dir_recursive_absolute(output)
	_test.call_deferred()


func _check(pass_:bool,msg:String)->void:
	checks+=1
	if pass_: return
	errors+=1
	push_error("P22 stage "+msg)


func _key(k:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.pressed=down
		root.push_input(e,true)


func _shot(title:String)->void:
	if output=="": return
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	_check(pic.get_size()==Vector2i(1280,720),"viewport")
	if title!="":
		_check(pic.save_png(output.path_join(title+".png"))==OK,title)
		shots+=1
	if record and ui.film!=null and ui.film.reel>=0:
		_check(pic.save_jpg(output.path_join("%05d.jpg"%frames),.975)==OK,"frame")
		frames+=1


func _test()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	await _shot("title")
	_key(KEY_T)
	var movie=ui.film
	movie.set_process(false)
	if ui.sound.audible and record:
		# 离线录屏只按画面时钟计算事件。音轨由同一 CUES 表同步混流。
		ui.sound.audible=false
		ui.sound.stop_all()
	_check(movie.preview and movie.reel==-1 and movie.hero=="a1","进入试映")
	await _shot("menu")
	await _shot("index")
	_key(KEY_TAB)
	_check(movie.hero=="c2" and ui.choice==0,"试映选角独立")
	_key(KEY_Q)
	_key(KEY_1)
	_check(movie.reel==1,"单片")
	_key(KEY_SPACE)
	movie._process(3.)
	_check(movie.paused and movie.sec==0,"暂停")
	_key(KEY_RIGHT)
	_check(movie.sec==3.,"前进")
	_key(KEY_R)
	_check(not movie.paused and movie.sec==0,"重播")
	_key(KEY_ESCAPE)
	_check(movie.reel==-1,"返回选片")
	# 录制原样板时只遍历前三个固定片号。完整连播见 p23_reels。
	movie.playlist=[1,2]
	movie.play(0,true)
	var markers:=[[1.,5.3,8.6,12.7,16.1],[2.,4.7,8.,11.9,16.7],[1.7,5.7,9.5,14.,19.]]
	for i in 3:
		_check(movie.reel==i and movie.playlist.size()==2-i,"顺次播放")
		for line in Catalog.LINES[movie.IDS[i]]:
			_check(line[0]<line[1] and line[1]<=movie.LENGTH[i] and line[3].length()<=38,"台词与入点")
		for s in Catalog.CUES[movie.IDS[i]]: _check(s[1] in ui.sound.CUES and s[0]<movie.LENGTH[i],"音效合法")
		var ticks:=int(movie.LENGTH[i]*30)
		for j in ticks:
			var mark:=""
			for h in markers[i].size():
				if j==roundi(markers[i][h]*30): mark="%s-%d"%[movie.IDS[i],h+1]
			if j>0:
				movie._process(1./30.)
			if record or mark!="": await _shot(mark)
		movie._process(.04)
	_check(movie.reel==-1,"连播返回")
	_key(KEY_ESCAPE)
	_check(not FileAccess.file_exists(trip) and ui.film==null and ui.mode==ui.Mode.SELECT,"试映不写档")
	_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	_check(ui.course.current=="prologue","新档序章")
	await _shot("prologue")
	_key(KEY_V)
	_check(ui.course.line==1,"对白快进")
	for i in 3: _key(KEY_V)
	_check(ui.course.current=="","收起")
	_key(KEY_F2)
	_key(KEY_F4)
	_key(KEY_F2)
	_key(KEY_F4)
	var t=ui.journey
	_check(t.zone=="skytemple" and ui.testing.original!=null,"临时队伍")
	ui.explorer.player.position=ui.sky.Layout.SITES.skytemple.boss
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_check(ui.film!=null and ui.film.reel==1 and ui.duel==null,"确认挑战时播放")
	_key(KEY_ESCAPE)
	_check(ui.film==null and ui.duel!=null and ui.duel.contest_id=="sky_boss","跳过衔接战斗")
	_check(not ui.testing.original.marks.has("film_eclipse"),"未写入正式旅行")
	if ui.sound.audible:
		ui.sound.audible=false
		ui.sound.stop_all()
		await create_timer(.2,true,false,true).timeout
	await process_frame
	print("P22_STAGE checks=%d errors=%d frames=%d shots=%d"%[checks,errors,frames,shots])
	quit(1 if errors else 0)
