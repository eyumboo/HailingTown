extends SceneTree
## 真实玩家入口、首胜回调、地图与存档。使用高等级测试队、预置区域通行条件，战斗正常跑到结算。
const Ridge=preload("res://core/ridge_story.gd")
const Journey=preload("res://core/journey.gd")
const Route=preload("res://world/route.gd")
var ui
var j
var checks:=0
var errors:=0
var battles:=0
var shown:=[]
var output:=""
var trip:="user://story-route-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]


func _initialize()->void:
	seed(2300415)
	root.set_meta("journey_file",trip)
	root.set_meta("audio_file","")
	root.set_meta("review_file","")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): output=a.trim_prefix("--shots=")
	_test.call_deferred()


func _check(pass_:bool,msg:String)->void:
	checks+=1
	if pass_: return
	errors+=1
	push_error("P23 route "+msg)


func _key(k:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.pressed=down
		root.push_input(e,true)


func _photo(title:String)->void:
	if output=="": return
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	_check(pic.save_png(output.path_join(title+".png"))==OK,title)


func _watch(id:String,skip:bool)->void:
	ui._process(1./60.)
	var film=ui.film
	_check(film!=null,"missing "+id)
	if not film: return
	film.set_process(false)
	_check(not film.preview and film.IDS[film.reel]==id and film.hero=="c2","right film "+id)
	_check(not ui.explorer._active and ui.course.current=="","freeze and no double text "+id)
	_check(FileAccess.file_exists(trip),"saved before "+id)
	var feet:Vector2=ui.explorer.player.position
	var stamp:float=ui.clock
	var marks:Dictionary=j.marks.duplicate(true)
	var coins:int=j.coins
	var resume=ui.mode
	_key(KEY_F5)
	_key(KEY_F2)
	_key(KEY_SPACE)
	ui._process(.2)
	film._process(.2)
	_check(ui.slot_view==null and ui.console==null and ui.clock==stamp and film.paused and film.sec==0,"modal "+id)
	_key(KEY_SPACE)
	film._process(2.6)
	film.controls=0.
	await _photo("route-"+id)
	if skip: _key(KEY_ESCAPE)
	else: film._process(film.LENGTH[film.reel])
	_check(ui.film==null and ui.mode==resume and ui.explorer._active==(resume==ui.Mode.WALK),"resume "+id)
	if not skip: marks["view16_"+id]=true
	_check(ui.explorer.player.position==feet and marks==j.marks and coins==j.coins,"no duplicate outcome "+id)
	ui._process(.02)
	_check(ui.film==null and ui.course.current=="","no loop "+id)
	shown.append(id)
	await process_frame


func _fight(id:String)->void:
	j.heal()
	match id:
		"crab":
			ui._challenge()
			ui._challenge_boss()
		"turtle":
			j.vault.bell_a=true
			j.vault.bell_b=true
			j.vault.elite=true
			ui._go("vault",Route.VAULT_WEST)
			ui._create_duel()
			ui.duel.start_vault(j.party,"boss")
			ui.duel.trainer_finished.connect(ui._settle_vault.bind(j.party.duplicate()))
		"deer":
			ui._go("core",ui.rail.Line.START)
			ui.rail.fight(ui,"boss")
		"beetle":
			for row in Ridge.STEPS:
				if row[1]=="boss": break
				j.marks[Ridge._key(row[0],row[1])]=true
			ui._go("hangar",Vector2(365,515))
			ui.ridge.fight(ui,"boss")
		"mother":
			j.marks.bay_door=true
			ui._go("sanctum",ui.bay.Layout.SPAWN.sanctum)
			ui.bay.fight(ui,"boss")
	var d=ui.duel
	_check(d!=null,id+" entered")
	if not d: return
	d.set_process(false)
	for tick in 4000:
		if d.runner.phase=="result": break
		if d.runner.phase=="replace":
			d._choose_party(d.runner._duel.auto_reserve())
		elif d.runner.phase=="choice" and d.intro_left<=0:
			if not d.runner.submit_auto(): break
			d._sync()
		d._process(.18)
	_check(d.state.outcome=="won" and ui.course.victories(j)[id],"real win "+id)
	_check(ui.course.pending==id and ui.film==null,"wait for results "+id)
	_key(KEY_ENTER)
	if ui.comic:
		ui._process(.1)
		_check(ui.film==null,"evolution precedes film")
		_key(KEY_ESCAPE)
	await _watch(id,battles%2==1)
	battles+=1
	if ui.mode==ui.Mode.BRIEF: _key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK and ui.explorer._active,"resumed exploration "+id)
	ui.course.before=ui.course.victories(j)
	ui.course.battle_end(j)
	_check(ui.course.pending=="","rematch "+id)
	await process_frame


func _test()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	ui.sound.audible=false
	ui.sound.stop_all()
	_key(KEY_2)
	_key(KEY_ENTER)
	j=ui.journey
	ui.explorer.set_physics_process(false)
	_check(not ui.compact_story and j.hero=="c2","new journey")
	await _watch("prologue",true)
	_key(KEY_V)
	ui._process(.01)
	_check(ui.course.current=="prologue" and ui.film==null,"V reviews dialogue only")
	_key(KEY_F2)
	_key(KEY_F4)
	ui._process(.1)
	_check(ui.film==null and ui.testing.original==j,"temporary jump")
	_key(KEY_F2)
	_key(KEY_BACKSPACE)
	_check(ui.journey==j and ui.film==null,"restore original")
	for id in ["sky01","sky07","sky11","sky15","sky17","sky20"]:
		j.storage.append(ui.sky.fighter(id,40))
	for k in 2: j.exchange_units(k,k)
	for k in 4: j.withdraw(2)
	_check(j.party.size()==6,"test party")
	await _fight("crab")
	await _fight("turtle")
	ui._go("depot",ui.rail.Line.START)
	await _watch("isle",false)
	await _fight("deer")
	await _fight("beetle")
	await _fight("mother")
	j.marks.bay_portal=true
	ui._go("skydock",ui.sky.Layout.SPAWN.skydock)
	await _watch("skydock",true)
	ui._go("plumetown",ui.sky.Layout.SPAWN.plumetown)
	_check(ui.course.pending=="","no ending until altar")
	ui._go("skytemple",ui.sky.Layout.SPAWN.skytemple)
	j.marks.sky_altar=true
	ui._go("plumetown",ui.sky.Layout.SPAWN.plumetown)
	await _watch("epilogue",false)
	for z in ["skydock","plumetown","depot"]:
		ui._go(z,Vector2(256,512))
		ui._process(.03)
		_check(ui.film==null and ui.course.pending=="","return "+z)
	ui._save()
	var saved:=Journey.new()
	saved.restore(trip)
	_check(saved.loaded and saved.hero=="c2" and saved.marks.has("story_bread"),"reload")
	_check(ui.course.victories(saved)==ui.course.victories(j),"boss progress")
	_check(shown==["prologue","crab","turtle","isle","deer","beetle","mother","skydock","epilogue"],"new route")
	await process_frame
	print("P23_ROUTE checks=%d errors=%d battles=%d movies=%d"%[checks,errors,battles,shown.size()])
	quit(1 if errors else 0)
