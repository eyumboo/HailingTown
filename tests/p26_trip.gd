extends SceneTree
## 模拟控制器输入，校验列传、沙海、临时旅行、真实战斗与结算，绝不读取玩家存档。
const Journey=preload("res://core/journey.gd")
const Layout=preload("res://world/amber/layout.gd")
const Tales=preload("res://core/legends.gd")
const Habitats=preload("res://core/habitats.gd")
var checks:=0
var errors:=0
var battles:=0
var ui
var file:="user://amber-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
var output:=""
var movie:="--record" in OS.get_cmdline_user_args()
var frames:=0


func _initialize()->void:
	seed(260018)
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
		push_error("P26 trip "+label)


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


func mark(label:String)->void:
	if movie: print("TAKE ",label," ",frames)


func redraw()->void:
	ui.queue_redraw()
	if ui.life.panel!=null:ui.life.panel.queue_redraw()


func shot(label:String)->void:
	if output=="": return
	redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(label+".png"))==OK,label)


func frame()->void:
	if not movie or output=="": return
	redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(output.path_join("%05d.jpg"%frames),.97)==OK,"capture")
	frames+=1


func tick(n:int,film:=false)->void:
	for i in n:
		ui._process(1./30)
		if film: await frame()


func stand(at:Vector2)->void:
	var ex=ui.explorer
	ex.player.position=at
	ex._follow_player()
	ex.camera.force_update_scroll()
	ui.message_time=0.
	ui.grace=1.4


func site(id:String)->void:
	stand(Layout.SITES[ui.journey.zone][id])
	check(ui._context()==id,"site "+id+" got "+ui._context())
	key(KEY_ENTER)


func film(page,label:String,n:int)->void:
	page.set_process(false)
	check(page.tab=="film" and page.clip==label,"movie "+label)
	for i in n:
		page._process(1./30)
		if i==32: await shot(label)
		await frame()
	if page.tab=="film": key(KEY_ESCAPE)


func legends()->void:
	key(KEY_F2)
	key(KEY_F6)
	var p=ui.life.panel
	var t=ui.journey
	check(p!=null and ui.testing.original!=null and t.zone=="shore","story trial")
	if p==null:return
	mark("intro")
	if p.tab=="film": await film(p,"intro",83)
	mark("tales")
	check(p.tab=="book" and p._id()=="sun15","whale chapter")
	await shot("tales")
	await tick(54,true)
	key(KEY_ENTER)
	check(p.tab=="puzzle","anchor puzzle")
	if p.tab!="puzzle":return
	mark("anchor")
	await shot("anchor")
	await tick(30,true)
	for turn in 24:
		if p.board.solved():break
		key(KEY_H)
		var k:int=p.board.hint
		if k<0:break
		key(KEY_1+k)
		if movie:await tick(6,true)
	check(p.board.solved() and Tales.joined(t,"sun15") and not Tales.done(t,"sun15"),"join first, then awaken")
	p._process(1.)
	mark("whale")
	await film(p,"sun15",173)
	key(KEY_ESCAPE)
	key(KEY_F)
	var g=ui.guide
	check(g!=null,"open guide")
	if not g:return
	key(KEY_C)
	await shot("grid")
	click(g._stamp(114).get_center())
	check(not g.progress and g.unit.id=="sun15","select 115")
	key(KEY_V)
	await shot("story-guide")
	key(KEY_M)
	check(ui.life.panel!=null and ui.life.panel._id()=="sun15","redirect to F6")
	if ui.life.panel:key(KEY_ESCAPE)
	key(KEY_F2)
	key(KEY_BACKSPACE)


func wild()->void:
	var t=ui.journey
	stand(ui.explorer.town.positions.sun02)
	ui.grace=0.
	ui._walk_world(1./60)
	var d=ui.duel
	check(d!=null and d.state.wild and d.arena=="sands" and d._return_location()=="返回落金沙丘" and d.state.teams[1][0].id=="sun02" and d.state.teams[1][0].level==33,"contact")
	if d==null:return
	d.set_process(false)
	# 固定战斗中的投铃序列，真实消耗回合和判定。
	var attempts:=0
	seed(180026)
	for step in 1500:
		if d.runner.phase=="result":break
		if d.runner.phase=="replace":d._choose_party(d.runner._duel.auto_reserve())
		elif d.runner.phase=="choice" and d.intro_left<=0:
			if not attempts: await shot("contact")
			key(KEY_C)
			attempts+=1
		d._process(.16)
	battles+=1
	print("BATTLE wild ",d.state.outcome," bells ",attempts)
	check(d.state.outcome=="caught","catch")
	key(KEY_ENTER)
	if ui.comic:key(KEY_ESCAPE)
	check(ui.mode==ui.Mode.WALK and t.zone=="sands" and t.storage.back().id=="sun02","return to sand, full party sends to storage")
	await process_frame


func final_battle()->void:
	var t=ui.journey
	check(t.zone=="hourtemple" and ui.amber.count(t)==5,"second shortcut")
	for i in range(8):
		var z:String=ui.amber.ROUTES[i]
		key(KEY_F4)
		if i==0:
			mark("atlas")
			await shot("atlas")
			await tick(42,true)
		key(KEY_1+i)
		key(KEY_ENTER)
		check(t.zone==z and ui.mode==ui.Mode.WALK,"chart "+z)
		if t.zone!=z:return
		var points={"sands":Layout.NESTS.sands.sun01,"moonwell":Layout.SITES.moonwell.shop,
			"bonefield":Layout.SITES.bonefield.elite,"jadepool":Layout.NESTS.jadepool.sun07,
			"sandrift":Layout.NESTS.sandrift.sun09,"mirage":Layout.SITES.mirage.door,
			"sunken":Layout.SITES.sunken.bridge,"hourtemple":Layout.SITES.hourtemple.boss}
		mark(z)
		var origin:Vector2=points[z]
		var delta:=Vector2.DOWN
		for direction in [Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT,Vector2.UP]:
			var clear:=true
			for n in 121:
				if not ui.explorer._can_stand(origin+direction*n):
					clear=false
					break
			if clear:
				delta=direction
				break
		stand(origin)
		for n in 20: ui.explorer._advance(delta,.025)
		stand(ui.explorer.player.position)
		await tick(2)
		for n in 33:
			ui.explorer._advance(-delta if n<23 else Vector2.ZERO,.023)
			ui.explorer.camera.force_update_scroll()
			await tick(1,true)
			if n==20:await shot(z)
		ui.explorer._advance(Vector2.ZERO,1./30)
		await tick(5,true)
		for id in ui.explorer.town.positions:check(id not in Habitats.TALES,"no limited wild")
	stand(Layout.SITES.hourtemple.boss)
	await tick(18,true)
	site("boss")
	await shot("gate")
	key(KEY_ENTER)
	var d=ui.duel
	check(d!=null and d.state.teams[1][0].id=="hour","dragon")
	if not d:return
	d.set_process(false)
	mark("boss")
	var shown:=false
	var stamp:=0
	for k in 4500:
		if d.runner.phase=="result": break
		if d.runner.phase=="replace": d._choose_party(d.runner._duel.auto_reserve())
		elif d.runner.phase=="choice" and d.intro_left<=0:
			if not shown:
				await shot("dragon")
				shown=true
				for f in 22:
					d._process(1./30)
					await frame()
			if not d.runner.submit_auto(): break
			d._sync()
		if stamp<239:
			d._process(1./30)
			if stamp==33:await shot("hour")
			await frame()
			stamp+=1
		else:d._process(.16)
	battles+=1
	print("BATTLE hour ",d.state.outcome," ",d.summary)
	check(d.state.outcome=="won" and t.marks.has("amber_boss"),"hour victory")
	key(KEY_ENTER)
	if ui.comic:key(KEY_ESCAPE)
	check(ui.duel==null and ui.amber.battle=="" and ui.mode==ui.Mode.WALK,"back from boss")
	site("altar")
	await shot("reply")
	key(KEY_ENTER)
	check(t.marks.has("amber_altar"),"ending")
	mark("reply")
	await tick(42,true)
	await process_frame


func _test()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	ui.sound.audible=false
	ui.sound.stop_all()
	await shot("title")
	key(KEY_2)
	key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	ui._process(.01)
	if ui.film: key(KEY_ESCAPE)
	for id in Tales.EXCLUSIVE:
		for rank in [1,10,20,40]:
			var stage:int=ui.testing.sample_stage(id,rank)
			check(stage==(int(rank>=10)+int(rank>=20) if id in ["sun17","sun20"] else 0),"sample "+id)
	var orig=ui.journey
	var marks:Dictionary=orig.marks.duplicate()
	var coins:int=orig.coins
	var old:=FileAccess.get_file_as_bytes(file)
	check(orig.hero=="c2" and not orig.marks.has("amber_portal"),"new slot")
	key(KEY_F1)
	key(KEY_END)
	check(ui.homecoming.panel.card.id=="amber" and not ui.homecoming.panel.card.open,"ninth chapter")
	await shot("journal")
	key(KEY_ESCAPE)
	key(KEY_F2)
	await shot("console")
	key(KEY_F9)
	var t=ui.journey
	check(t!=orig and t.zone=="sands" and t.party.size()==6 and t.party[0].id=="sun01","sandbox")
	if t==orig or t.zone!="sands":
		quit(1)
		return
	await tick(5)
	stand(Layout.SITES.sands.dial)
	await tick(45,true)
	site("dial")
	await shot("switch")
	key(KEY_ENTER)
	check(ui.amber.past(t,"sands"),"past")
	await tick(27,true)
	site("dial")
	await shot("dial")
	await tick(40,true)
	key(KEY_2)
	key(KEY_ENTER)
	check(t.marks.has(ui.amber.flag("sands","dial")),"first dial")
	await tick(27,true)
	await wild()
	key(KEY_F)
	key(KEY_G)
	var g=ui.guide
	if g:
		var f=g.filter_panel
		click(f._box(3,f.choices[3].find("world_amber")).get_center())
		check(f.count==16,"14 wild + 2 stories")
		await shot("filter")
		click(f.APPLY.get_center())
		check(g.unit.id=="sun01","number 101")
		key(KEY_V)
		mark("chain")
		await shot("chain")
		await tick(48,true)
		key(KEY_ESCAPE)
	key(KEY_F2)
	key(KEY_F9)
	if t.zone=="hourtemple":await final_battle()
	else:check(false,"temple trial")
	key(KEY_F2)
	key(KEY_BACKSPACE)
	check(ui.journey==orig and orig.zone=="town" and orig.marks==marks and orig.coins==coins,"back from sands")
	await legends()
	check(ui.journey==orig and orig.zone=="town" and orig.marks==marks and orig.coins==coins,"back from story")
	check(FileAccess.get_file_as_bytes(file)==old,"trial leaves saved bytes intact")
	print("P26_TRIP checks=",checks," errors=",errors," battles=",battles," frames=",frames)
	quit(int(errors!=0))
