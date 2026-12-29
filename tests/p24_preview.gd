extends "p24_trip.gd"
## 固定时步录制。复用综合测试的输入器和隔离存档，音轨来自正式游戏。
const RATE=30
const DT=1./RATE
var frames:=0
var takes:=[]
var full:="--record" in OS.get_cmdline_user_args()


func _capture(i:int)->void:
	if not full and i%RATE!=10: return
	if output=="": return
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	var shot:String=takes.back().id+"-%03d.png"%i
	if i%RATE==10: _check(pic.save_png(output.path_join(shot))==OK,shot)
	if full:
		_check(pic.save_jpg(output.path_join("%05d.jpg"%frames),.97)==OK,"jpg")
		frames+=1


func _take(id:String,title:String,length:int,theme:String,cues:=[])->void:
	takes.append({"id":id,"title":title,"seconds":length,"tracks":ui.sound.THEMES[theme],"cues":cues})
	print("CHAPTER ",id," ",frames)


func _menu(page:int,idx:int)->void:
	if h.panel==null: _key(KEY_F1)
	_key(KEY_1+page)
	h.panel._select(idx)
	_key(KEY_ENTER)
	if h.panel: h.panel.set_process(false)


func _test()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	ui.sound.audible=false
	ui.sound.stop_all()
	h=ui.homecoming
	_key(KEY_2)
	_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	ui._process(.01)
	if ui.film: _key(KEY_ESCAPE)
	_key(KEY_F2)
	_key(KEY_F1)
	j=ui.journey
	_take("log","重逢的航线 · 旅行簿",3,"town",[[1.5,"click"]])
	for i in 3*RATE:
		if i==45: h.panel._select(7)
		await _capture(i)
	_menu(2,8)
	for z in ["town","yard","port"]:
		if z!="town": _menu(2,8+Log.Doors.keys().find(z))
		var room=h.panel
		var name:String=Log.Doors[z][0]
		_take(z,name,3,"town",[[.3,"click"],[2.4,"confirm"]])
		for i in 3*RATE:
			if i==8: click(room.TARGET[z][0])
			room._process(DT)
			await _capture(i)
		_key(KEY_ESCAPE)
	_take("arrival","雾礁岛 · 列车重新进站",4,"train")
	ui._go("depot",Vector2(595,461))
	ui.grace=12
	ui.message_time=0
	ui.show_help=false
	ui._set_view(true)
	for i in 4*RATE:
		ui._process(DT)
		await _capture(i)
	for id in ["steam","rotor"]:
		_menu(3,Log.Pairs.IDS.find(id))
		var p=h.panel
		var duration:=6 if id=="steam" else 3
		var start:=63 if id=="steam" else 22
		var cues:Array=[[.44,"click"],[1.0,"click"],[1.52,"click"],[2.73,"water"],[4.28,"fire"],[5.25,"chest"]] if id=="steam" else [[1.36,"switch"],[2.29,"chest"]]
		_take(id,p.row.title,duration,"coast",cues)
		for i in duration*RATE:
			if id=="steam" and i in [13,30,46]: _key(KEY_W if i==46 else KEY_Q)
			if id!="steam" and i<start and not p.board.solved(): p._press(p.board.suggestion())
			if i==start:
				_check(p.board.solved(),"puzzle "+id)
				_key(KEY_ENTER)
			p._process(DT)
			await _capture(i)
		_key(KEY_ESCAPE)
	_key(KEY_F1)
	_key(KEY_7)
	_take("master","航线大师赛",3,"battle",[[1.,"click"],[2.,"click"]])
	for i in 3*RATE:
		if i==30: h.desk._select(6)
		if i==60: h.desk._select(0)
		await _capture(i)
	_key(KEY_ENTER)
	var d=ui.duel
	d.set_process(false)
	_take("match","属性限定 · 浪尖灭火队",5,"battle")
	for i in 5*RATE:
		if d.runner.phase=="choice" and d.intro_left<=0 and i>=22:
			if d.runner.submit_auto():
				takes.back().cues.append([i*DT,"skill"])
				d._sync()
		if d.runner.phase=="replace": d._choose_party(d.runner._duel.auto_reserve())
		d._process(DT)
		await _capture(i)
	for n in 2:
		var id:String=["ninth","bread"][n]
		ui.choice=n
		ui._film(id)
		var movie=ui.film
		movie.set_process(false)
		var duration:=int(movie.LENGTH[movie.reel])
		_take(id,movie.TITLES[movie.reel],duration,movie.theme(),movie._book(movie.reel).CUES[id])
		for i in duration*RATE:
			if i>0: movie._process(DT)
			await _capture(i)
		movie._process(.05)
	if output!="" and full:
		var f:=FileAccess.open(output.path_join("takes.json"),FileAccess.WRITE)
		f.store_string(JSON.stringify(takes,"  "))
		f.close()
	await process_frame
	print("P24_PREVIEW checks=%d errors=%d frames=%d takes=%d"%[checks,errors,frames,takes.size()])
	quit(int(errors!=0))
