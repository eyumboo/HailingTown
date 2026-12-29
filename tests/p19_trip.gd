extends SceneTree
## 在独立旅行档中用真实输入覆盖研究所、完整野战、入队、寻踪、存盘与控制台隔离。
const Journey = preload("res://core/journey.gd")
const Catalog = preload("res://art/rare/catalog.gd")
const Portrait = preload("res://ui/unit_portrait.gd")
const DT:=1.0/30
var ui
var path:="user://hunt-trip-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
var shots:="--shots" in OS.get_cmdline_user_args()
var film:="--film" in OS.get_cmdline_user_args()
var frames:=0
var errors:=0
var checks:=0
var out:=""


func _initialize() -> void:
	seed(121942)
	root.set_meta("journey_file",path)
	root.set_meta("review_file","")
	root.set_meta("audio_file","")
	root.set_meta("rare_review_file","")
	out=ProjectSettings.globalize_path("res://../build").simplify_path() if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().get_base_dir()
	if film: DirAccess.make_dir_recursive_absolute(out.path_join("hunt-frames"))
	_run.call_deferred()


func _check(ok:bool, reason:String) -> void:
	checks+=1
	if ok: return
	push_error("P19 trip "+reason)
	errors+=1


func _key(k:Key) -> void:
	for pressed in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.pressed=pressed
		root.push_input(e,true)


func _shot(name:String, ticks:int=1) -> void:
	for i in ticks:
		ui._process(DT)
		if ui.duel!=null: ui.duel._process(DT)
		if ui.comic!=null:
			ui.comic.set_process(false)
			ui.comic._process(DT)
		var picture:=shots and i==ticks-1 and name!=""
		if not picture and not film: continue
		await process_frame
		await RenderingServer.frame_post_draw
		var frame:=root.get_texture().get_image()
		if picture: _check(frame.save_png(out.path_join("Hailing-v0.2.12-"+name+".png"))==OK,name)
		if film:
			if frame.save_jpg(out.path_join("hunt-frames/%05d.jpg"%frames),.94)!=OK: errors+=1
			frames+=1


func _stand(pos:Vector2) -> void:
	var ex=ui.explorer
	_check(ex._can_stand(pos),"站位 "+str(pos))
	ex.player.position=pos
	ex._follow_player()
	ex.camera.force_update_scroll()
	ui.grace=5.0
	ui.message_time=0


func _wait_action() -> void:
	for i in 800:
		if ui.duel.runner.phase in ["choice","result"] and ui.duel.intro_left<=0: return
		await _shot("")
	_check(false,"战斗阶段超时")


func _adventure() -> void:
	_key(KEY_ENTER)
	var j=ui.journey
	var ex=ui.explorer
	ui.life.enter_room(ui,"lab")
	_key(KEY_R)
	_check(ui.mode==ui.Mode.GUIDE and ui.guide._lab,"研究所 R 打开珍稀手册")
	ui.guide._jump("ember")
	_key(KEY_ENTER)
	_check(j.hunt.target=="ember" and j.hunt.rate("ember")==2,"借用不阻止寻踪")
	await _shot("research",54)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK and ui.life.room=="","退出研究所")
	# 测试夹具只指定本次异动地区，不修改捕获计算和结算。
	j.hunt.start_event("ember")
	_key(KEY_G)
	_check(j.zone=="meadow" and j.hunt.is_event("meadow","ember"),"事件抵达")
	_stand(ex.town.positions.ember+Vector2(100,16))
	await _shot("field",51)
	_check(j.hunt.seen.has("ember") and not j.hunt.caught.has("ember"),"世界接近只记发现")
	_key(KEY_R)
	_check(ui.guide.id=="ember","优先打开事件")
	await _shot("compare",62)
	_key(KEY_R)
	_stand(ex.town.positions.ember)
	ui.grace=0
	ui._process(.001)
	if ui.duel==null:
		_check(false,"接触开战")
		return
	var d=ui.duel
	d.set_process(false)
	_check(d.state.wild and d.state.teams[1][0].get("rare",false) and not d.state.teams[0][0].get("rare",false),"同族普通与珍稀同屏")
	await _shot("arrival",23)
	await _wait_action()
	await _shot("duel",35)
	_check(d.state.chance<100 and d.state.chance>0,"普通铃正常成功率")
	var probe:=RandomNumberGenerator.new()
	for i in 512:
		probe.seed=i
		if probe.randi_range(1,100)<=d.state.chance:
			d.runner._duel.rng.seed=i
			break
	_key(KEY_C)
	await _shot("bell",12)
	await _wait_action()
	await _shot("catch",44)
	_check(d.state.outcome=="caught" and j.party.size()==3,"真实投铃成功")
	if d.state.outcome!="caught": return
	_key(KEY_ENTER)
	if ui.comic!=null: _key(KEY_ESCAPE)
	_check(j.hunt.event.is_empty() and j.hunt.caught.get("ember")==0,"记录阶段，结束异动")
	_check(j.party[2].rare and j.party[0].loan and not j.party[0].get("rare",false),"借用与新伙伴并存")
	_check(Portrait.texture(j.party[2])==Catalog.get_form("ember",0).rare,"队伍珍稀肖像")
	_key(KEY_P)
	_key(KEY_DOWN)
	_key(KEY_DOWN)
	_check(ui.team_panel.index==2,"捕获后选择新伙伴")
	await _shot("party",47)
	_key(KEY_R)
	_check(ui.comic!=null,"珍稀回放")
	await _shot("evolution",68)
	if ui.comic!=null: _key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_check(j.party[2].stage==0 and j.hunt.caught.ember==0,"进化预览不点亮图鉴")
	_check(j.lead(2),"设为首发")
	ui._switch(ui.Mode.WALK)
	ui._save()
	await _shot("follow",40)
	var resumed:=Journey.new()
	resumed.restore(path)
	_check(resumed.loaded and resumed.hunt.caught.get("ember")==0 and resumed.party[0].get("rare",false),"真实存档恢复首发")
	_key(KEY_F)
	_key(KEY_H)
	_check(ui.mode==ui.Mode.GUIDE,"普通图鉴入口")
	_key(KEY_ESCAPE)
	if ui.mode==ui.Mode.GUIDE: _key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK,"图鉴返回")
	_key(KEY_R)
	_key(KEY_C)
	await _shot("awards",41)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK,"里程碑返回")


func _sandbox() -> void:
	var original=ui.journey
	var before:Dictionary=original.hunt.pack()
	var raw:=FileAccess.get_file_as_string(path)
	_key(KEY_F2)
	_key(KEY_3)
	_key(KEY_RIGHT)
	_key(KEY_9)
	_check(ui.testing.original==original and ui.journey.hunt.is_event("shore","crag"),"控制台定向事件")
	_check(raw==FileAccess.get_file_as_string(path),"测试副本无写入")
	for id in Catalog.ORDER:
		ui.journey.hunt.record({"id":id,"stage":Journey.Forms.count_for(id)-1,"rare":true})
	_key(KEY_R)
	_key(KEY_C)
	_key(KEY_ENTER)
	_check(ui.constellation!=null,"58 族纪念入口")
	if ui.constellation!=null:
		await _shot("memorial",15)
		_key(KEY_E)
		_check(ui.constellation.current==1,"星图切换")
		_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_key(KEY_F2)
	_key(KEY_BACKSPACE)
	_check(ui.journey==original and ui.testing.original==null and ui.journey.hunt.pack()==before,"返回正式档")


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	await _adventure()
	film=false
	if not errors: await _sandbox()
	print("P19_TRIP checks=",checks," errors=",errors," frames=",frames)
	quit(1 if errors else 0)
