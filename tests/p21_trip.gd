extends SceneTree
## 独立旅行档。仅测试角色定位用站点坐标，过门、滑翔、交互、结算、读档走实际旅程。
const Journey = preload("res://core/journey.gd")
const Catalog = preload("res://art/rare/catalog.gd")
const Portrait = preload("res://ui/unit_portrait.gd")
const DT:=1.0/30
var ui
var path:="user://sky-trip-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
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
	if film: DirAccess.make_dir_recursive_absolute(out.path_join("sky-frames"))
	_run.call_deferred()


func _check(ok:bool, reason:String) -> void:
	checks+=1
	if ok: return
	push_error("P21 trip "+reason)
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
		if picture: _check(frame.save_png(out.path_join("Hailing-v0.2.14-"+name+".png"))==OK,name)
		if film:
			if frame.save_jpg(out.path_join("sky-frames/%05d.jpg"%frames),.94)!=OK: errors+=1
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



const L=preload("res://world/sky/layout.gd")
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


func _match(id:String)->void:
	var d=ui.duel
	_check(d!=null,"开战 "+id)
	if d==null: return
	d.set_process(false)
	if id in ["boss","hard"]:
		var bird:Dictionary=d.state.teams[1][0]
		_check(bird.name=="吞日神鸟" and bird.level==(40 if id=="hard" else 35),"神鸟两档 "+id)
		_check(d.state.parts.size()==3 and d.state.parts[1].name=="白昼翼" and d.state.parts[2].name=="黑夜翼","破翼选靶")
		_check(preload("res://art/sky_boss/actor.gd").texture().get_size().x>512,"神鸟立绘")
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
	print("SKY_FIGHT ",id," ",d.state.outcome," turns=",d.state.turns," ",d.summary)
	_check(ui.journey.marks.has("sky_"+id),id+" 实际结算")
	_key(KEY_ENTER)
	if ui.comic: _key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK,id+" 战后返回")


func _adventure()->void:
	_key(KEY_2)
	_key(KEY_ENTER)
	var j=ui.journey
	_key(KEY_F4)
	_key(KEY_ENTER)
	_check(ui.mode==ui.Mode.LIFE and j.zone=="town","未定位星门")
	_key(KEY_H)
	_check(not j.marks.has("legacy_sync"),"不能提前同步")
	_key(KEY_ESCAPE)
	_key(KEY_F2)
	_key(KEY_F4)
	_check(ui.journey!=j and ui.journey.zone=="skydock","临时航线")
	if errors: return
	_key(KEY_F2)
	_key(KEY_F4)
	_check(ui.journey.zone=="skytemple","临时神殿")
	_key(KEY_F2)
	_key(KEY_BACKSPACE)
	_check(ui.journey==j and j.zone=="town" and not j.marks.has("bay_portal"),"临时进度退出")
	for flag in ["rt_hangar_boss","bay_boss","bay_door","bay_portal"]: j.marks[flag]=true
	for id in ["sky01","sky07","sky11","sky15","sky17","sky20"]: j.storage.append(ui.sky.fighter(id,37))
	for k in 2: j.exchange_units(k,k)
	for k in 4: j.withdraw(2)
	j.heal()
	_key(KEY_F4)
	_key(KEY_H)
	_key(KEY_V)
	_check(j.marks.has_all(["wild_assist","legacy_sync"]),"设置开启")
	_key(KEY_8)
	_key(KEY_ENTER)
	_check(j.zone=="town","未开门不直达")
	_key(KEY_3)
	_key(KEY_T)
	_check(ui.sky.pinned(j)=="cloudfield" and "星落平台" in ui.sky.objective(j),"首次航标")
	_key(KEY_1)
	await _shot("chart")
	_key(KEY_ENTER)
	_check(j.zone=="skydock","首次出发")
	if errors: return
	ui._set_view(true)
	_site("portal")
	_check(j.zone=="sanctum","往返旧世界")
	_stand(ui.bay.Layout.SITES.sanctum.portal)
	_key(KEY_ENTER)
	_check(j.zone=="skydock","星门穿越")
	for z in ui.sky.ROUTES:
		if z!="skydock": _gate(z)
		if errors: return
		if z=="cloudfield": _check(ui.sky.pinned(j)=="","抵达后自动恢复主线")
		if z=="plumetown":
			_check("云牧草原" in ui.sky.objective(j),"提示下一站")
			_check(ui.life.panel!=null,"风邮局来信")
			await _shot("letter")
			_key(KEY_ENTER)
			_check(j.marks.has("sky_intro"),"接主线")
		var png:String="res://art/sky_world/"+z+".png"
		_check(ResourceLoader.exists(png),"正式场景入包 "+z)
		if ResourceLoader.exists(png):
			var art:Texture2D=load(png)
			_check(art.get_size()==Vector2(1536,1024) and ui.explorer.town.ground_texture==art,"场景实装 "+z)
			_check(preload("res://ui/guide_route.gd").sheet(z)==art,"航图与行走共享 "+z)
		ui.message_time=0
		await _shot(z+"_world",4)
		_key(KEY_M)
		_check(ui.mode==ui.Mode.MAP,"本区地图 "+z)
		await _shot(z+"_map")
		_key(KEY_M)
		if z in ui.sky.BEACONS:
			_site("beacon")
			_key(KEY_ENTER)
			_check(not j.marks.has("sky_beacon_"+z) and ui.mode==ui.Mode.LIFE,"风标朝向错误")
			_key(KEY_RIGHT)
			_key(KEY_RIGHT)
			if z=="cloudfield": await _shot("calibrate")
			_key(KEY_ENTER)
			_check(j.marks.has("sky_beacon_"+z) and ui.explorer.town.wind_open(),"风标解开")
		_site("box")
		var nets:int=j.bag.net
		_site("box")
		_check(j.marks.has("sky_box_"+z) and nets==j.bag.net,"宝箱一次 "+z)
		var copy=Journey.new()
		copy.restore(path)
		_check(copy.loaded and copy.zone==z and copy.feet==ui.explorer.player.position and copy.marks.has_all(["wild_assist","legacy_sync"]),"跨区存读 "+z)
		if z=="boltisle":
			_site("elite")
			await _shot("keeper")
			_key(KEY_ENTER)
			await _match("elite")
		if z=="skycity":
			_site("door")
			_check(not j.marks.has("sky_door"),"未夺冠不开门")
			_stand(L.LINKS.skycity.skytemple[0])
			_key(KEY_ENTER)
			_check(j.zone=="skycity","拦截绕行")
			_site("duel")
			await _shot("crown")
			_key(KEY_ENTER)
			await _match("duel")
			_site("door")
			_check(j.marks.has("sky_door"),"打开神殿")
		if z=="skytemple":
			_site("altar")
			_check(not j.marks.has("sky_altar"),"未胜不能开启祭坛")
			if "--before-boss" in OS.get_cmdline_user_args(): break
			_site("boss")
			await _shot("temple")
			_key(KEY_ENTER)
			_check(ui.film!=null and ui.film.reel==1,"初遇神鸟播放吞日")
			if ui.film!=null: _key(KEY_ESCAPE)
			await _match("boss")
			_site("altar")
			await _shot("ending")
			_key(KEY_ENTER)
			_check(j.marks.has("sky_altar"),"祭坛回信")
			_check(ui.film!=null and ui.film.reel==2,"重启祭坛播放回信")
			if ui.film!=null: _key(KEY_ESCAPE)
			_site("boss")
			_key(KEY_H)
			_key(KEY_ENTER)
			await _match("hard")
			var gold:int=j.coins
			_site("boss")
			_key(KEY_ENTER)
			await _match("boss")
			_check(j.coins==gold+32,"再战不重领")
		if errors: return
	j.storage.append(ui.sky.fighter("sky02",22))
	j.storage.append(ui.sky.fighter("sky03",25))
	_key(KEY_F4)
	_key(KEY_2)
	await _shot("unlocked")
	_key(KEY_ENTER)
	_check(j.zone=="plumetown","传送已访问区域")
	_site("board")
	await _shot("board")
	_key(KEY_ENTER)
	_check(j.marks.has_all(["sky_job_0","sky_job_1"]),"收集委托与风标")
	if not "--before-boss" in OS.get_cmdline_user_args(): _check(j.marks.has("sky_job_2"),"归来委托")
	var coins:int=j.coins
	_site("board")
	_key(KEY_ENTER)
	_check(j.coins==coins,"委托不重复")
	_key(KEY_F4)
	_key(KEY_TAB)
	await _shot("world-switch")
	_key(KEY_ENTER)
	_check(j.zone=="town","传回海铃镇")
	var saved=Journey.new()
	saved.restore(path)
	_check(saved.loaded and saved.marks==j.marks and saved.coins==j.coins and saved.zone=="town","通关重载")


func _run()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	await _adventure()
	print("P21_TRIP checks=",checks," errors=",errors," frames=",frames)
	quit(1 if errors else 0)
