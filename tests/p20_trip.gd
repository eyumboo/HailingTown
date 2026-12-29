extends SceneTree
## 独立旅行档。仅测试角色定位用站点坐标，过门、调潮、交互、结算、读档走实际旅程。
const Journey = preload("res://core/journey.gd")
const Catalog = preload("res://art/rare/catalog.gd")
const Portrait = preload("res://ui/unit_portrait.gd")
const DT:=1.0/30
var ui
var path:="user://bay-trip-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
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
	if film: DirAccess.make_dir_recursive_absolute(out.path_join("bay-frames"))
	_run.call_deferred()


func _check(ok:bool, reason:String) -> void:
	checks+=1
	if ok: return
	push_error("P20 trip "+reason)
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
		if picture: _check(frame.save_png(out.path_join("Hailing-v0.2.13-"+name+".png"))==OK,name)
		if film:
			if frame.save_jpg(out.path_join("bay-frames/%05d.jpg"%frames),.94)!=OK: errors+=1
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



const L=preload("res://world/bay/layout.gd")
const H=preload("res://core/habitats.gd")


func _site(id:String,press:=true)->void:
	_stand(L.SITES[ui.journey.zone][id])
	_check(ui._context()==id,"站点交互 "+id)
	if press: _key(KEY_ENTER)


func _gate(z:String)->void:
	var here:String=ui.journey.zone
	_stand(L.LINKS[here][z][0])
	_key(KEY_ENTER)
	_check(ui.journey.zone==z and ui.explorer.player.position==L.LINKS[z][here][1],here+" → "+z)


func _turn(level:int)->void:
	for i in 4:
		if ui.bay.level(ui.journey)==level: return
		_site("valve")
	_check(false,"调潮")


func _match(id:String)->void:
	var d=ui.duel
	_check(d!=null,"开战 "+id)
	if d==null: return
	d.set_process(false)
	await _shot(id+"_intro",15)
	var portrait:=false
	var hit:=false
	for tick in 4000:
		if d.runner.phase=="result": break
		if d.runner.phase=="replace":
			d._choose_party(d.runner._duel.auto_reserve())
		elif d.runner.phase=="choice" and d.intro_left<=0:
			if not portrait:
				await _shot(id+"_choice",18)
				portrait=true
			_check(d.runner.submit_auto(),"自动选招")
			d._sync()
		if not hit and d.runner.phase=="action" and d.runner.event.side==1:
			hit=true
			await _shot(id+"_hit",16)
		d._process(.13)
	_check(d.runner.phase=="result" and d.state.outcome=="won",id+" 完整胜利 "+str(d.state.outcome))
	await _shot(id+"_won",22)
	print("BAY_FIGHT ",id," ",d.state.outcome," turns=",d.state.turns," ",d.summary)
	_check(ui.journey.marks.has("bay_"+id),id+" 实际结算")
	_key(KEY_ENTER)
	if ui.comic: _key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK,id+" 战后返回")


func _adventure()->void:
	_key(KEY_2)
	_key(KEY_ENTER)
	var j=ui.journey
	_check(j.hero=="c2","女主")
	_key(KEY_K)
	_key(KEY_ENTER)
	_check(ui.mode==ui.Mode.LIFE and j.zone=="town","未解锁不放行")
	_key(KEY_V)
	_key(KEY_X)
	_key(KEY_ESCAPE)
	_check(not j.rare_intro and j.fast_wild,"野战设置")
	j.marks.rt_hangar_boss=true
	for id in ["bay04","bay07","bay03","bay01","bay05","bay09"]: j.storage.append(ui.bay.fighter(id,20))
	for k in 2: j.exchange_units(k,k)
	for k in 4: j.withdraw(2)
	j.heal()
	_check(j.party.size()==6 and j.party[0].id=="bay04","测试阵容")
	_key(KEY_K)
	_key(KEY_V)
	await _shot("chart",38)
	_key(KEY_ENTER)
	_check(j.zone=="port","天牛首胜连通")
	ui._set_view(true)
	ui.message_time=0
	_check(ui.explorer._can_stand(ui.explorer.player.position),"出生位置")
	await _shot("port",32)
	_site("board")
	await _shot("board",10)
	_key(KEY_ESCAPE)
	_site("shop")
	_check(ui.mode==ui.Mode.LIFE,"商店")
	_key(KEY_ESCAPE)
	for z in ui.bay.ROUTE:
		if z!="port": _gate(z)
		if errors: return
		ui.message_time=0
		await _shot(z+"_world",30)
		_key(KEY_M)
		_check(ui.mode==ui.Mode.MAP,z+" 地图")
		await _shot(z+"_map")
		_key(KEY_M)
		var expected:int=L.BOX_TIDE[z]
		_turn(expected)
		_site("box")
		var crystals:int=j.bag.crystal
		_site("box")
		_check(j.marks.has("bay_box_"+z) and crystals==j.bag.crystal,"宝箱仅一次 "+z)
		j.tide_left=2.25
		ui._save()
		var copy=Journey.new()
		copy.restore(path)
		_check(copy.loaded and copy.zone==z and copy.tide_left==2.25 and copy.tide_phase==j.tide_phase and copy.fast_wild and copy.rare_intro,"潮时与设置 "+z)
		ui._visit(copy.feet)
		_check(ui.explorer.player.position==copy.feet,z+" 桥面重载")
		if z=="flats":
			await _shot("bridge",14)
			_key(KEY_K)
			ui._process(10.0)
			_check(j.tide_left>1,"界面暂停潮钟")
			_key(KEY_ESCAPE)
		j.tide_left=.01
		ui._process(.11)
		_check(ui.explorer.player.position==L.ANCHOR[z] and ui.explorer._can_stand(ui.explorer.player.position),"收桥回岸 "+z)
		if z in L.SEAL_TIDE:
			_site("seal")
			_check(not j.marks.has("bay_seal_"+z),"错误潮位不触发 "+z)
			_turn(L.SEAL_TIDE[z])
			_site("seal")
			_check(j.marks.has("bay_seal_"+z),"潮印 "+z)
		if z=="coral":
			_site("elite")
			await _shot("guard",20)
			_key(KEY_ENTER)
			await _match("elite")
		if z=="arcade":
			_stand(L.LINKS.arcade.sanctum[0])
			_key(KEY_ENTER)
			_check(j.zone=="arcade","门未开不能进")
			_site("door")
			_check(j.marks.has("bay_door"),"开门")
		if z=="sanctum":
			_turn(0)
			_site("portal")
			_check(not j.marks.has("bay_portal"),"未通关不能记录星门")
			_site("boss")
			await _shot("medusa",32)
			_key(KEY_ENTER)
			await _match("boss")
			_site("portal")
			_check(j.marks.has("bay_portal"),"异界坐标")
			await _shot("portal",26)
			film=false
			_site("boss")
			_key(KEY_H)
			_key(KEY_ENTER)
			await _match("hard")
			var balance:int=j.coins
			_site("boss")
			_key(KEY_ENTER)
			await _match("boss")
			_check(j.coins==balance+32,"再战仅常规胜利金币，不重复发灯芯")
		if errors: return
	_key(KEY_K)
	_key(KEY_1)
	await _shot("unlocked")
	_key(KEY_ENTER)
	_check(j.zone=="port","航图返程")
	_site("board")
	_key(KEY_ENTER)
	_check(j.marks.has("bay_job_0") and j.marks.has("bay_job_1") and j.marks.has("bay_job_2"),"三个委托交付")
	var amount:int=j.coins
	_site("board")
	_key(KEY_ENTER)
	_check(j.coins==amount,"交付不重复")
	var saved=Journey.new()
	saved.restore(path)
	_check(saved.loaded and saved.marks==j.marks and saved.coins==amount and saved.zone=="port","正式进度重载")
	_site("ferry")
	_check(j.zone=="town","返航")
	var raw:=FileAccess.get_file_as_string(path)
	_key(KEY_F2)
	_key(KEY_0)
	_check(ui.journey!=j and ui.journey.zone=="port","临时港")
	_key(KEY_F2)
	_key(KEY_0)
	_check(ui.journey.zone=="sanctum","临时神殿")
	_key(KEY_F2)
	_key(KEY_BACKSPACE)
	_check(ui.journey==j and j.zone=="town" and FileAccess.get_file_as_string(path)==raw,"临时档不污染")


func _run()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	await _adventure()
	print("P20_TRIP checks=",checks," errors=",errors," frames=",frames)
	quit(1 if errors else 0)
