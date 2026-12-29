extends SceneTree
## 输入走主界面，所有战斗由对战引擎逐回合推进。--shots 只在隔离目录输出画面。
const Tales:=preload("res://core/legends.gd")
const Stage:=preload("res://art/legends/stage.gd")
const Reel:=preload("res://art/legends/reel.gd")
var ui
var t
var checks:=0
var errors:=0
var battles:=0
var films:={}
var frames:=0
var shots:=false
var fast:=false
var dir:=""


func _initialize()->void:
	seed(261802)
	for k in ["journey_file","review_file","rare_review_file","audio_file"]: root.set_meta(k,"")
	shots="--shots" in OS.get_cmdline_user_args()
	fast="--quick" in OS.get_cmdline_user_args()
	dir=OS.get_environment("APPDATA").replace("\\","/")
	if not dir.contains("/.tools/runtime-p26") or (shots and DisplayServer.get_name()=="headless"):
		push_error("P26_02_TRIP use temporary APPDATA, screenshots require display")
		quit(1)
		return
	call_deferred("_test")


func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<25: push_error("P26_02_TRIP "+what)


func key(code:Key)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	ui._input(e)


func click(p:Vector2)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=p
	e.pressed=true
	ui._input(e)


func photo(name:String)->void:
	if not shots:return
	ui.queue_redraw()
	if ui.life.panel:ui.life.panel.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	frames+=1
	check(pic.get_size()==Vector2i(1280,720) and pic.save_png(dir.path_join(name+".png"))==OK,"实机 "+name)


func _film(label:String)->void:
	var p=ui.life.panel
	check(p!=null and p.tab=="film" and p.clip==label,"正片 "+label)
	if not p or p.tab!="film":return
	p.set_process(false)
	films[label]=true
	var before:Dictionary=t.marks.duplicate()
	p._process(.1)
	key(KEY_SPACE)
	var at:float=p.film_time
	p._process(.2)
	check(p.film_time==at,label+" 暂停")
	key(KEY_RIGHT)
	check(p.film_time>at,label+" 跳句")
	key(KEY_LEFT)
	for i in 4:
		p.film_time=i*Stage.Ink.BEAT+1.7
		check(p.stage.line(label,p.film_time)==Stage.Ink.LINES[label][i],label+" 字幕")
		if not fast or i==2: await photo(label+"-"+str(i))
	if shots:
		var id:=label.trim_suffix("_rise")
		var event:Dictionary=Tales.SECOND[id] if id!=label else Tales.TALES.get(id,{"zone":"town"})
		check(p.stage.maps.get(event.zone)!=null,label+" 地图镜头 "+event.zone)
	key(KEY_SPACE)
	check(not p.paused and before==t.marks,label+" 重播不结算")
	key(KEY_ENTER)


func _open(id:String)->bool:
	key(KEY_F6)
	var p=ui.life.panel
	if not p:
		check(false,id+" 无目录")
		return false
	p.set_process(false)
	click(p._row(Tales.IDS.find(id)).get_center())
	check(p._id()==id and p.tab=="book",id+" 鼠标选篇")
	return true


func _go(id:String)->bool:
	if not _open(id): return false
	var p=ui.life.panel
	var info:=Tales.row(t,id)
	if ui.legend.pin(t)!=id: key(KEY_F)
	check(ui.legend.pin(t)==id and ui.legend.objective(ui)!="",id+" 追踪")
	if ui.legend.near(ui)==id:
		key(KEY_ESCAPE)
	else:
		click(p.START.get_center())
	if ui.mode!=ui.Mode.WALK:
		check(false,id+" 跳转失败 "+str(p.note))
		return false
	check(t.zone==info.zone and ui.explorer._can_stand(info.at) and ui.explorer.player.position.distance_to(info.at)<.1,id+" 脚底")
	check(ui.legend.near(ui)==id and ui._context()=="legend",id+" 互动优先级")
	check(ui.homecoming.near(ui).is_empty() and ui._old_site()=="" and ui.field.near(ui)<0,id+" 不抢旧互动")
	if ui.life.residents:
		check(ui.life.residents.nearby(info.at).is_empty(),id+" 原居民")
	if "positions" in ui.explorer.town:
		for family in ui.explorer.town.positions:
			check(family not in Tales.EXCLUSIVE,id+" 无野外限定")
	ui.explorer._follow_player()
	ui.explorer.camera.force_update_scroll()
	ui.message_time=0.
	if shots and not fast:
		await photo("site-"+id+("_rise" if info.awake else ""))
		key(KEY_M)
		await photo("map-"+id)
		key(KEY_ESCAPE)
	key(KEY_ENTER)
	if ui.life.panel==null:
		check(false,id+" 没有现场页面")
		return false
	ui.life.panel.set_process(false)
	return true


func _play_step(id:String,clip:String)->void:
	if not await _go(id):return
	var p=ui.life.panel
	check(p.tab=="puzzle" and p.board.clip==clip,clip+" 现场机关")
	if p.tab!="puzzle": return
	await photo("puzzle-"+clip)
	var before:Dictionary=t.marks.duplicate()
	key(KEY_H)
	click(p._move(p.board.hint).get_center())
	key(KEY_Z)
	check(p.board.history.size()==0,clip+" 撤回")
	key(KEY_BACKSPACE)
	for i in 24:
		if p.board.solved():break
		key(KEY_H)
		var j:int=p.board.hint
		if j<0:break
		if i%2==0:click(p._move(j).get_center())
		else:key([KEY_1,KEY_2,KEY_3][j])
	check(p.board.solved() and before!=t.marks,clip+" 机关完成")
	p._process(1.)
	await _film(clip)
	if p.tab=="film" and p.clip=="end": await _film("end")
	var n:int=t.party.size()+t.storage.size()
	var items:Dictionary=t.bag.duplicate()
	key(KEY_T if clip.ends_with("_rise") else KEY_R)
	check(p.tab=="film" and p.clip==clip,clip+" 回看片段")
	key(KEY_ESCAPE)
	check(n==t.party.size()+t.storage.size() and items==t.bag,clip+" 回看无奖励")
	key(KEY_ESCAPE)


func _battle(id:String,win:bool)->void:
	var d=ui.duel
	check(d!=null and ui.legend.battle==id,id+" 进入珍稀战")
	if not d:return
	d.set_process(false)
	var n:int=t.party.size()+t.storage.size()
	check(d.state.trainer and not d.state.wild and d.state.teams[1].back().get("rare",false),id+" 非野战稀有对手")
	for tick in 5600:
		if d.runner.phase=="result":break
		if d.runner.phase=="replace": d._choose_party(d.runner._duel.auto_reserve())
		elif d.runner.phase=="choice" and d.intro_left<=0:
			if not d.runner.submit_auto():break
			d._sync()
		d._process(.2)
	battles+=1
	print("BATTLE ",id," ",d.state.outcome," ",d.summary)
	check(d.state.outcome==("won" if win else "lost") and d.summary!="",id+" 正确胜负")
	check(Tales.rare(t,id)==win and t.party.size()+t.storage.size()==n+int(win),id+" 珍稀结算")
	d.trainer_finished.emit(d.state)
	check(t.party.size()+t.storage.size()==n+int(win),id+" 重复信号无奖励")
	if win:
		key(KEY_ENTER)
		if ui.comic:key(KEY_ESCAPE)
		check(ui.duel==null and ui.legend.battle=="" and Tales.row(t,id).complete,id+" 回到现场")
		await process_frame


func _challenge(id:String)->void:
	if not await _go(id):return
	var p=ui.life.panel
	check(p.tab=="challenge",id+" 独立挑战")
	await photo("rare-"+id)
	var party:Array=t.party
	if id=="sun15":t.party=[ui.sky.fighter("ember",1)]
	click(p.BATTLE.get_center())
	if id=="sun15":
		await _battle(id,false)
		if not ui.duel:return
		t.party=party
		key(KEY_R)
	await _battle(id,true)


func _test()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	ui.sound.audible=false
	ui.sound.stop_all()
	ui._embark()
	ui.explorer.set_physics_process(false)
	ui.course.reset()
	ui.show_help=false
	t=ui.journey
	if shots:
		for id:String in Tales.EXCLUSIVE:
			for form in Tales.Forms.count_for(id):
				var normal:=Stage.Roster.texture(Tales.Forms.art(id,form))
				var rare:=Stage.Atlas.texture(id,form,true)
				check(normal!=null and rare!=null and normal!=rare,id+" 普通和珍稀图集 "+str(form))
	key(KEY_F6)
	await _film("intro")
	var p=ui.life.panel
	if not p:
		quit(1)
		return
	click(p._row(4).get_center())
	key(KEY_ENTER)
	check(p.tab=="book" and t.zone=="town" and p.note!="","禁止越区")
	key(KEY_ESCAPE)
	key(KEY_F1)
	if ui.homecoming.panel:
		click(ui.homecoming.panel.LEGENDS.get_center())
	check(ui.life.panel!=null and ui.homecoming.panel==null,"F1 旅行簿点击入口")
	key(KEY_ESCAPE)
	for family in Tales.EXCLUSIVE:
		ui._field_guide()
		ui.guide._select(t.Species.WILD.find(family))
		key(KEY_M)
		check(ui.guide==null and ui.life.panel!=null and ui.life.panel._id()==family,family+" 图鉴 M 键指定篇目")
		key(KEY_ESCAPE)
	var original=t
	var saved:Dictionary=t.marks.duplicate()
	key(KEY_F2)
	key(KEY_F6)
	t=ui.journey
	check(t!=original and ui.testing.original==original and ui.life.panel!=null,"F2 → F6 临时旅行")
	if errors:
		quit(1)
		return
	p=ui.life.panel
	p.set_process(false)
	await photo("shelf")
	key(KEY_ESCAPE)
	for id:String in Tales.IDS:
		await _play_step(id,id)
		if errors:break
		if id in Tales.AWAKEN: await _play_step(id,id+"_rise")
		if errors:break
		if id in Tales.EXCLUSIVE: await _challenge(id)
		if errors:break
		await process_frame
	check(Tales.count(t)==10 and films.size()==14 and battles==7,"正篇、尾声与挑战")
	if not errors:
		_open("sun19")
		await photo("complete")
		key(KEY_ESCAPE)
		ui.testing.finish(ui)
		check(ui.journey==original and ui.journey.marks==saved and ui.journey.storage.is_empty(),"还原旅行")
	print("P26_02_TRIP checks=",checks," errors=",errors," films=",films.size()," battles=",battles," frames=",frames)
	quit(int(errors>0))
