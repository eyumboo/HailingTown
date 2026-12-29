extends SceneTree
## 模拟控制器输入，校验副本、临时旅行、外部入口、真实战斗与结算，绝不读取玩家存档。
const Journey=preload("res://core/journey.gd")
const Route=preload("res://ui/bloom_route.gd")
var checks:=0
var errors:=0
var battles:=0
var ui
var b
var h
var file:="user://bloom-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
var output:=""
var movie:="--record" in OS.get_cmdline_user_args()
var frames:=0


func _initialize()->void:
	seed(250017)
	root.set_meta("journey_file",file)
	root.set_meta("audio_file","")
	root.set_meta("review_file","")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): output=a.trim_prefix("--shots=")
	_test.call_deferred()


func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		push_error("P25 trip "+label)


func key(code:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code
		e.pressed=down
		root.push_input(e,true)


func click(p:Vector2)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=p
		e.pressed=down
		root.push_input(e,true)


func shot(label:String)->void:
	if output=="": return
	ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(label+".png"))==OK,label)


func frame()->void:
	if not movie or output=="": return
	ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(output.path_join("%05d.jpg"%frames),.97)==OK,"capture")
	frames+=1


func tick(n:int,film:=false)->void:
	for i in n:
		ui._process(1./30)
		if film: await frame()


func walk(site:String,film:=false)->void:
	click(b.sites[site])
	for t in 350:
		if b.path.is_empty(): break
		ui._process(1./30)
		if film: await frame()
	check(b.dialog==site and b.nearest()==site,"walk "+site+" "+str(b.room)+" actual "+b.dialog)
	if b.dialog!=site: print("BLOCKED ",site," at ",b.pos," target ",b.sites[site])


func fight(kind:String)->void:
	var d=ui.duel
	check(d!=null and b.pending==kind,"entered "+kind)
	if not d: return
	check(d.contest_id=="bloom_"+kind,"contest identifier")
	d.set_process(false)
	var captured:=false
	var open_clock:=0
	var pay_before:int=ui.journey.coins
	var first:bool=not ui.journey.marks.has("bloom_"+kind)
	for t in 4500:
		if d.runner.phase=="result": break
		if d.runner.phase=="replace": d._choose_party(d.runner._duel.auto_reserve())
		elif d.runner.phase=="choice" and d.intro_left<=0:
			if not captured:
				await shot("battle-"+kind)
				captured=true
				if kind=="boss":
					for s in 27:
						d._process(1./30)
						await frame()
			if not d.runner.submit_auto(): break
			d._sync()
		if kind=="boss" and open_clock<205:
			d._process(1./30)
			if open_clock==38: await shot("orchid")
			await frame()
			open_clock+=1
		else: d._process(.16)
	battles+=1
	print("BATTLE ",kind," ",d.state.outcome," ",d.summary)
	check(d.state.outcome=="won" and not d.summary.is_empty(),"outcome "+kind)
	check(ui.journey.marks.has("bloom_"+kind),"flag "+kind)
	var coins:int=ui.journey.coins
	check(coins-pay_before>=int(Route.PAY[kind] if first else 0),"pay "+kind)
	if kind!="elite": d.boss_finished.emit(d.state)
	else: d.trainer_finished.emit(d.state)
	check(ui.journey.coins==coins,"double reward "+kind)
	if not first: check(coins-pay_before==45,"repeat retains standard challenge coins only")
	key(KEY_ENTER)
	if ui.comic: key(KEY_ESCAPE)
	check(ui.duel==null and b.active and b.pending=="" and not ui.explorer._active,"return "+kind)
	await process_frame


func _try_defeat()->void:
	# 以临时旅行中的一级单人队挑战盛放，检查重赛和退回干礁。
	var t=ui.journey
	var before:int=t.coins
	t.party.clear()
	t.party.append(ui.sky.fighter("bud06",1))
	await walk("boss")
	key(KEY_ENTER)
	for attempt in 2:
		var d=ui.duel
		if d==null:
			check(false,"missing lost battle")
			return
		d.set_process(false)
		for step in 600:
			if d.runner.phase=="result": break
			if d.runner.phase=="choice" and d.intro_left<=0:
				if not d.runner.submit_auto(): break
				d._sync()
			d._process(.16)
		check(d.state.outcome=="lost" and d._can_retry(),"defeat")
		check(t.coins==before and t.party[0].hp==t.party[0].max_hp,"defeat and heal")
		if attempt==0:
			key(KEY_R)
			check(ui.duel!=d and b.active and b.pending=="hard","retry in nest")
		else: key(KEY_ENTER)
	check(ui.duel==null and not b.active and ui.explorer._active and ui._context()=="return16","return to dry reef after loss")
	key(KEY_ENTER)
	check(b.active and b.room==2 and t.marks.has("bloom_net"),"deepest room after loss")


func _test()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	ui.sound.audible=false
	ui.sound.stop_all()
	b=ui.bloom
	h=ui.homecoming
	key(KEY_2)
	key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	ui._process(.01)
	if ui.film: key(KEY_ESCAPE)
	var orig=ui.journey
	var coins:int=orig.coins
	check(orig.hero=="c2" and not Route.entry(orig).open,"locked")
	key(KEY_F1)
	key(KEY_END)
	key(KEY_UP)
	check(h.panel.card.kind=="bloom" and not h.panel.card.open,"book locked")
	key(KEY_ESCAPE)
	key(KEY_F2)
	await shot("console")
	key(KEY_F7)
	await tick(6)
	var t=ui.journey
	check(t!=orig and t.zone=="coral" and b.active and b.room==0,"test entry")
	if not b.active:
		print("ENTRY ",ui.mode," ",t.zone," ",ui.explorer.player.position," ",h.points)
		quit(1)
		return
	check(t.party.size()==6 and t.storage.size()>=6,"two teams")
	check(t.party[0].id=="bud06" and t.seen.has("bud12"),"new team")
	await shot("shallows")
	key(KEY_P)
	check(ui.team_panel!=null and b.active,"party")
	await shot("party")
	key(KEY_ESCAPE)
	key(KEY_I)
	check(ui.bag_panel!=null and b.active,"bag")
	key(KEY_ESCAPE)
	check(not ui.explorer._active and ui.mode==ui.Mode.WALK,"pause movement")
	key(KEY_ESCAPE)
	check(not b.active and ui.explorer._active and ui._context()=="return16","landing")
	for tide in 3:
		ui.explorer.town.set_tide(tide,ui.explorer.player.position)
		check(ui.explorer._can_stand(h.locate(Route.entry(t)).at),"dry reef "+str(tide))
	ui.message_time=0.
	await shot("gate")
	if movie: print("TAKE reef ",frames)
	await tick(48,true)
	key(KEY_F1)
	key(KEY_1)
	key(KEY_END)
	key(KEY_UP)
	check(h.panel.card.open and h.panel.card.kind=="bloom","open chapter")
	await shot("chapter")
	key(KEY_T)
	check(h.pin.get("kind")=="bloom" and h.pin.at!=Vector2.ZERO,"track")
	key(KEY_ENTER)
	check(b.active and b.room==0,"enter from coast")
	if movie: print("TAKE side ",frames)
	await tick(22,true)
	await walk("left",true)
	await shot("dial")
	key(KEY_LEFT)
	await tick(13,true)
	key(KEY_ENTER)
	check(t.marks.has("bloom_0_left"),"valve one")
	await tick(20,true)
	await walk("chest")
	key(KEY_ENTER)
	check(t.marks.has("bloom_chest_0"),"box 1")
	await walk("right")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	await walk("next")
	key(KEY_ENTER)
	check(b.room==1,"grove")
	if movie: print("TAKE grove ",frames)
	await tick(15,true)
	await shot("grove")
	await walk("right",true)
	await tick(35,true)
	await shot("gust")
	key(KEY_ENTER)
	await tick(20,true)
	await walk("left")
	await tick(35)
	key(KEY_ENTER)
	await tick(32,true)
	await shot("bridge")
	await walk("chest")
	key(KEY_ENTER)
	await walk("elite")
	key(KEY_ENTER)
	await fight("elite")
	if not b.active:
		quit(1)
		return
	await walk("next")
	key(KEY_ENTER)
	check(b.room==2,"nest")
	if movie: print("TAKE nest ",frames)
	await tick(17,true)
	await shot("nest")
	await walk("chest")
	key(KEY_ENTER)
	await walk("boss",true)
	await tick(12,true)
	key(KEY_ENTER)
	if movie: print("TAKE boss ",frames)
	await fight("boss")
	if not b.active:
		quit(1)
		return
	if movie: print("TAKE net ",frames)
	await walk("net",true)
	for turn in 3:
		await tick(27,true)
		key(KEY_ENTER)
	if movie: print("TAKE song ",frames)
	if movie and output!="":
		for n in 3:
			var clip:=preload("res://ui/bloom_call.gd").call_sound(n)
			check(clip.save_to_wav(output.path_join("call%d.wav"%n))==OK,"audio")
	await tick(67,true)
	await shot("song")
	await tick(96,true)
	check(t.marks.has("bloom_net") and b.effect!="song","ending")
	await walk("boss")
	key(KEY_ENTER)
	await fight("hard")
	check(t.marks.has("bloom_hard"),"hard mode")
	if not b.active:
		quit(1)
		return
	await walk("boss")
	key(KEY_ENTER)
	await fight("hard")
	await _try_defeat()
	key(KEY_ESCAPE)
	check(h.pin.is_empty() and not b.active and ui.explorer._active,"automatic unpin")
	for i in 3: check(t.marks.has("bloom_chest_%d"%i),"chest "+str(i))
	key(KEY_F)
	key(KEY_C)
	ui.guide.cursor=99
	ui.guide.queue_redraw()
	await shot("collection")
	key(KEY_ESCAPE)
	if ui.guide: key(KEY_ESCAPE)
	key(KEY_F2)
	key(KEY_BACKSPACE)
	check(ui.journey==orig and not b.active and ui.journey.coins==coins and not orig.marks.has("bloom_net"),"test isolation")
	# 与临时旅行分开验证真实档未挖和挖过星贝都可以入场、保存机关与中途退出。
	ui._go("coral",Route.LANDING)
	check(h.near(ui).get("kind","")!="bloom","no shortcut before altar")
	t=orig
	t.marks.sky_altar=true
	t.marks.bay_portal=true
	t.marks.bay_boss=true
	t.marks.rt_hangar_boss=true
	t.marks.bay_door=true
	t.marks[preload("res://world/field_detail.gd").key("coral","shell")]=true
	ui._enter_map()
	var dest:Vector2=h.locate(Route.entry(t)).at
	ui.explorer.player.position=dest
	key(KEY_ENTER)
	check(b.active,"regular save gate")
	await walk("left")
	key(KEY_LEFT)
	key(KEY_ENTER)
	await walk("right")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	check(b.active and b.room==1,"mid-run restore")
	ui._save()
	var read:=Journey.new()
	read.restore(t.file_path)
	check(read.loaded and read.hero=="c2" and read.zone=="coral" and read.feet.distance_to(dest)<2.,"disk position")
	check(read.marks.has("bloom_0_left") and read.marks.has("bloom_0_right") and not read.marks.has("bloom_elite"),"disk marks")
	check(not read.marks.has("bloom_trial") and not read.marks.has("bloom_net"),"sandbox does not write")
	print("P25_TRIP checks=%d errors=%d battles=%d frames=%d"%[checks,errors,battles,frames])
	quit(int(errors!=0))
