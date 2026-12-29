extends SceneTree
## 主程序实测。只把人物移到脚底测试点，门、面板、发奖、存读和战斗都走正式入口。
const Journey := preload("res://core/journey.gd")
const L := preload("res://world/amber/layout.gd")
const S := preload("res://world/sky/layout.gd")
const ANSWERS := {"sands":[2],"bonefield":[3,1,2],"jadepool":[1,3],"sandrift":[2,1,2,3],"sunken":[2,1,3]}
var ui
var t
var a
var checks := 0
var errors := 0
var fights := 0
var path := "user://p26-04-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
var shots := "--shots" in OS.get_cmdline_user_args()


func _initialize() -> void:
	seed(260418)
	root.set_meta("journey_file",path)
	for key_name in ["review_file","rare_review_file","audio_file"]: root.set_meta(key_name,"")
	_run.call_deferred()


func check(ok: bool, text: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	push_error("P26_04 "+text)


func key(code: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		root.push_input(e,true)


func click(at: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.pressed = down
		root.push_input(e,true)


func shot(label: String) -> void:
	if not shots: return
	ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("user://trip_"+label+".png")==OK,label)


func stand(at: Vector2) -> void:
	var ex = ui.explorer
	check(ex._can_stand(at),t.zone+" 脚底 "+str(at))
	ex.player.position = at
	ex._follow_player()
	ex.camera.force_update_scroll()
	ui.message_time = 0
	ui.grace = 1.4


func site(id: String) -> void:
	stand(L.SITES[t.zone][id])
	check(ui.mode==ui.Mode.WALK and ui._context()==id,t.zone+" 互动 "+id+" 实际 "+ui._context())
	key(KEY_ENTER)


func reload_check() -> void:
	var data := Journey.new()
	data.restore(path)
	check(data.loaded and data.zone==t.zone and data.feet==ui.explorer.player.position,t.zone+" 存读位置 "+data.error)
	check(data.marks==t.marks and data.coins==t.coins and data.bag==t.bag,t.zone+" 存读时相与奖励")


func gate(to: String, allowed := true, auto := false) -> void:
	var z: String = t.zone
	stand(L.GATES[z][to][0])
	check(ui._context()==to,z+" 过门判定")
	if auto:
		ui.grace = 0.0
		check(ui._walk_world(0.016),z+" 自动触门")
	else: key(KEY_ENTER)
	if allowed:
		check(t.zone==to and ui.explorer.player.position==L.GATES[to][z][1],z+" → "+to)
		check(a.can_visit(t,to) and t.marks.has("visit_"+to),to+" 旅行落点")
	else:
		check(t.zone==z and ui.mode==ui.Mode.WALK and ui.message!="",z+" 拦截 "+to)


func _sandbox() -> void:
	var snapshot: Dictionary = t.marks.duplicate()
	key(KEY_F2)
	key(KEY_F9)
	check(ui.journey!=t and ui.journey.zone=="sands" and ui.journey.party.size()==6,"临时沙海")
	check(ui.journey.marks.has("amber_trial") and not a.can_visit(ui.journey,"hourtemple"),"临时沙海未直达")
	key(KEY_F2)
	key(KEY_F9)
	check(ui.journey.zone=="hourtemple" and a.count(ui.journey)==5 and not ui.journey.marks.has("amber_boss"),"临时神殿")
	key(KEY_F2)
	key(KEY_BACKSPACE)
	check(ui.journey==t and t.zone=="town" and t.marks==snapshot,"还原真实进度")


func _entry() -> void:
	key(KEY_F4)
	key(KEY_E)
	key(KEY_ENTER)
	check(ui.mode==ui.Mode.LIFE and t.zone=="town" and ui.life.panel.world==2,"未重启回风不能跨界")
	await shot("locked")
	key(KEY_ESCAPE)
	_sandbox()
	if errors>0: return
	for tag in ["rt_hangar_boss","bay_door","bay_boss","bay_portal","sky_door","sky_boss","visit_skydock","visit_skytemple"]:
		t.marks[tag] = true
	t.storage.append_array(t.party)
	t.party = []
	for id in ["sun01","sun06","sun07","sun09","sun10","sun12"]:
		t.party.append(ui.sky.fighter(id,40))
		t.discover(id)
	t.heal()
	key(KEY_F4)
	key(KEY_8)
	key(KEY_ENTER)
	stand(S.SITES.skytemple.altar)
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(t.marks.has("sky_altar") and not t.marks.has("amber_portal"),"群岛结局与第三界独立")
	if ui.film: key(KEY_ESCAPE)
	key(KEY_F4)
	key(KEY_E)
	key(KEY_ENTER)
	check(t.zone=="skytemple" and not t.marks.has("amber_portal"),"首次定位不绕过祭坛")
	stand(S.SITES.skytemple.altar)
	key(KEY_ENTER)
	await shot("cross")
	key(KEY_H)
	check(ui.film!=null and not t.marks.has("amber_portal"),"可重看回信")
	if ui.film: key(KEY_ESCAPE)
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(t.zone=="sands" and t.marks.has("amber_portal") and a.active(ui),"首次穿越")
	if errors>0: return
	site("portal")
	check(t.zone=="skytemple" and ui._context()=="altar","返回祭坛")
	click(ui.sky.ticket(ui).get_center())
	click(ui.life.panel._tab_box(2).get_center())
	click(ui.life.panel._cell(7).get_center())
	click(ui.life.panel.FLY.get_center())
	check(ui.life.panel.current==7 and t.zone=="skytemple" and not ui.life.panel.info.is_empty(),"锁定神殿")
	key(KEY_2)
	key(KEY_T)
	key(KEY_1)
	key(KEY_ENTER)
	check(t.zone=="sands" and a.pinned(t)=="moonwell","F4 重访和标记")
	reload_check()


func chest() -> void:
	var z: String = t.zone
	var bag: Dictionary = t.bag.duplicate()
	if z=="sands":
		t.bag.net = t.MAX_COUNT
		site("box")
		check(not t.marks.has(a.flag(z,"box")) and t.bag.get("tonic",0)==bag.get("tonic",0),"背包满不发半份")
		t.bag = bag.duplicate()
	site("box")
	check(t.marks.has(a.flag(z,"box")),z+" 宝箱")
	for k in a.LOOT[z]:
		check(t.bag.get(k,0)==bag.get(k,0)+a.LOOT[z][k],z+" "+k+" 数量")
	bag = t.bag.duplicate()
	site("box")
	check(t.bag==bag,z+" 领取一次")
	reload_check()


func dial() -> void:
	var z: String = t.zone
	site("box")
	check(not t.marks.has(a.flag(z,"box")),z+" 修复前现世锁箱")
	site("dial")
	if z=="sands":
		await shot("origin")
		key(KEY_ESCAPE)
		check(not a.past(t,z),"取消不改变时相")
		site("dial")
		stand(L.SITES.sands.portal)
		key(KEY_ENTER)
		check(not a.past(t,z) and ui.mode==ui.Mode.WALK,"离开站点后拒绝过期的确认")
		site("dial")
	key(KEY_ENTER)
	check(a.past(t,z) and ui.explorer.town.past() and ui._context()=="dial",z+" 站在过去")
	reload_check()
	if z=="sands":
		key(KEY_ENTER)
		key(KEY_H)
		check(not a.past(t,z) and not t.marks.has(a.flag(z,"dial")),"未修好可先回现世")
		site("dial")
		key(KEY_ENTER)
		key(KEY_G)
		check(t.zone=="town" and not a.can_visit(t,"moonwell"),"中途离开不解锁后区")
		key(KEY_F4)
		key(KEY_E)
		key(KEY_ENTER)
		check(t.zone==z and ui.explorer.town.past(),"跨界后仍在过去")
		stand(L.SITES.sands.dial)
	await shot(z+"_past")
	site("dial")
	var page = ui.life.panel
	check(page!=null and page.puzzle,z+" 打开机关")
	if page==null: return
	for n in ANSWERS[z]:
		if z=="sands":
			click(page._option(n-1).get_center())
			click(page.OK.get_center())
		else:
			key(KEY_1+n-1)
			key(KEY_ENTER)
	check(t.marks.has(a.flag(z,"dial")) and a.past(t,z) and ui.mode==ui.Mode.WALK,z+" 修复后留在过去")
	reload_check()
	if z in a.PAST_BOX: chest()
	if z in a.ELITES:
		site("box")
		check(not t.marks.has(a.flag(z,"box")),z+" 过去锁箱")
		await combat("elite")
	if z in ["jadepool","sunken"]:
		var target := "well" if z=="jadepool" else "bridge"
		site(target)
		check(ui.life.panel==null and not t.marks.has(a.flag(z,target)),z+" 必须回现世")
	site("dial")
	key(KEY_ENTER)
	check(not a.past(t,z) and not ui.explorer.town.past() and t.marks.has(a.flag(z,"dial")),z+" 回到现世")
	if z in a.ELITES:
		await combat("elite")
		chest()
	if z in ["jadepool","sunken"]:
		var target := "well" if z=="jadepool" else "bridge"
		site(target)
		key(KEY_ENTER)
		check(t.marks.has(a.flag(z,target)),z+" 完成现世互动")
	reload_check()


func market() -> void:
	var z: String = t.zone
	t.party[0].hp = 1
	site("shop")
	check(ui.life.panel!=null and t.party[0].hp==t.party[0].max_hp,z+" 补给和恢复")
	key(KEY_ESCAPE)
	site("board")
	await shot(z+"_board")
	key(KEY_ENTER)
	check(t.marks.has(a.flag(z,"board")),z+" 驿信")
	if z=="mirage":
		site("door")
		key(KEY_ENTER)
		check(t.marks.has("amber_door"),"双印打开镜门")
	chest()


func _auto(d) -> void:
	d.set_process(false)
	for tick in 4500:
		if d.runner.phase=="result": break
		if d.runner.phase=="replace": d._choose_party(d.runner._duel.auto_reserve())
		elif d.runner.phase=="choice" and d.intro_left<=0:
			if not d.runner.submit_auto(): break
			d._sync()
		d._process(0.16)
	fights += 1
	print("P26_04_BATTLE ",d.contest_id," ",d.state.outcome," turns=",d.state.turns," ",d.summary)


func defeat() -> void:
	var group: Array = t.party.duplicate()
	var coins: int = t.coins
	t.party = [ui.sky.fighter("sun01",1)]
	site("elite")
	key(KEY_ENTER)
	for attempt in 2:
		var d = ui.duel
		check(d!=null,"白骨荒原战败重试开战")
		if not d: return
		_auto(d)
		check(d.state.outcome=="lost" and d._can_retry(),"战败可重试")
		check(t.coins==coins and t.party[0].hp==t.party[0].max_hp and not t.marks.has("amber_elite_bonefield"),"失败恢复不发印")
		if attempt==0:
			key(KEY_R)
			check(ui.duel!=d and a.battle=="elite","战败原地重开")
		else: key(KEY_ENTER)
	t.party = group
	check(ui.duel==null and a.battle=="","重试后回地图")
	await process_frame


func combat(kind: String) -> void:
	var z: String = t.zone
	var tag: String = a.flag(z,kind)
	var first: bool = not t.marks.has(tag)
	if z=="bonefield" and first: await defeat()
	var coins: int = t.coins
	site("elite" if kind=="elite" else "boss")
	if kind=="hard": key(KEY_H)
	await shot(tag+("_past" if a.past(t,z) else ""))
	key(KEY_ENTER)
	var d = ui.duel
	check(d!=null and a.battle==kind and d.contest_id==tag,z+" 开战 "+kind)
	if d==null: return
	if kind=="elite":
		var gear: String = a.elite_team(ui,z)[0].gear
		check(d.arena==z and d.state.teams[1][0].gear==gear,z+" 时相阵容 "+gear)
	else:
		check(d.state.teams[1][0].id=="hour" and d.state.hard==(kind=="hard") and d.state.parts.size()==3,"沙漏与镰尾 "+kind)
	await shot(tag+"_field")
	_auto(d)
	check(d.state.outcome=="won" and d.summary!="" and t.marks.has(tag),"胜利结算 "+tag)
	var after: int = t.coins
	var pay: int = a.PAY[z if kind=="elite" else kind] if first else 0
	check(after-coins>=pay and after-coins<pay+200,tag+" 首胜与再战 "+str(after-coins))
	if kind=="elite": d.trainer_finished.emit(d.state)
	else: d.boss_finished.emit(d.state)
	check(t.coins==after,"重复回调不发钱 "+tag)
	key(KEY_ENTER)
	if ui.comic: key(KEY_ESCAPE)
	check(ui.duel==null and a.battle=="" and ui.mode==ui.Mode.WALK,"返回原地 "+tag)
	reload_check()
	await process_frame


func _temple() -> void:
	a.fight(ui,"hard")
	check(ui.duel==null,"未通关不挑战")
	site("altar")
	check(ui.life.panel==null and not t.marks.has("amber_altar"),"未首胜不结局")
	site("box")
	check(not t.marks.has("amber_box_hourtemple"),"未首胜不开箱")
	await combat("boss")
	if errors>0: return
	a.fight(ui,"hard")
	check(ui.duel==null,"须先寄出回信")
	chest()
	site("altar")
	await shot("ending")
	key(KEY_ENTER)
	check(t.marks.has("amber_altar") and a.count(t)==5,"归还最后一刻")
	await shot("after")
	await combat("hard")
	if errors==0: await combat("boss")
	reload_check()


func _trip() -> void:
	await _entry()
	if errors>0: return
	for i in a.ROUTES.size():
		var z: String = a.ROUTES[i]
		if i>0: gate(z)
		if errors>0: return
		print("P26_04_ROUTE ",z," ",a.objective(t))
		if z=="moonwell":
			check(a.pinned(t)=="","抵达清航标")
			gate("sands",true,true)
			gate("moonwell")
		if z in ["sunken","mirage"]:
			stand(L.SITES[z].tale)
			check(a.near(ui)=="","让出列传 "+z)
		if i<7: gate(a.ROUTES[i+1],false,i==1)
		if z in a.DIALS: await dial()
		elif z!="hourtemple": await market()
		else: await _temple()
		if errors>0: return
		await process_frame
	for z in a.ROUTES: check(t.marks.has("amber_box_"+z) and a.can_visit(t,z),z+" 完成")
	key(KEY_F4)
	await shot("complete")
	key(KEY_E)
	key(KEY_ENTER)
	check(t.zone=="town","三界切换回海铃镇")
	key(KEY_F4)
	key(KEY_E)
	key(KEY_8)
	key(KEY_ENTER)
	check(t.zone=="hourtemple" and t.marks.has_all(["amber_altar","amber_hard"]),"从海铃镇重访")
	reload_check()


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	ui.sound.audible = false
	ui.sound.stop_all()
	a = ui.amber
	key(KEY_2)
	key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	ui._process(0.01)
	if ui.film: key(KEY_ESCAPE)
	t = ui.journey
	await _trip()
	print("P26_04 checks=",checks," fights=",fights," errors=",errors)
	quit(1 if errors else 0)
