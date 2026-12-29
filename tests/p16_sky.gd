extends SceneTree
## 从潜艇开往新地图，实际结算普通战与巨鲸。只在脚本内使用满级小队、场景寻路与自动战斗。
const Trip=preload("res://core/test_trip.gd")
const Run=preload("res://core/dive_run.gd")
const DT:=1.0/60
var ui
var checks:=0
var errors:=0
var shots:=false
var movie:=false
const Journey=preload('res://core/journey.gd')
var journey
var frames:=0
var output:=""
var args:=OS.get_cmdline_user_args()
var path:=""


func _initialize() -> void:
	seed(160016)
	path="user://starfield-%s-%s.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	root.set_meta("journey_file",path)
	root.set_meta("review_file","")
	shots="--shots" in args
	movie="--film" in args
	output=ProjectSettings.globalize_path("res://../build").simplify_path() if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().get_base_dir()
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("awake " + reason)
		errors += 1


func _key(key: Key) -> void:
	for down in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.pressed = down
		root.push_input(ev,true)


func _click(at: Vector2) -> void:
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.pressed = down
		root.push_input(ev,true)


func _shot(label:String) -> void:
	if not shots: return
	await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(output.path_join("awake-"+label+".png"))==OK,label)


func _fight() -> bool:
	var battle=ui.duel
	if battle==null: return false
	battle.set_process(false)
	battle.cue.disconnect(ui._cue)
	for i in 1800:
		if battle.runner.phase=="result": break
		if battle.runner.phase=="replace":
			_key(KEY_ENTER)
			continue
		if battle.runner.phase=="choice":
			if not battle.runner.submit_auto(): return false
			battle._sync()
		battle._process(3.0)
	print("SKY_FIGHT phase=",battle.runner.phase," outcome=",battle.state.outcome," foe=",battle.state.teams[1][0].hp," page=",ui.dive.page)
	if battle.runner.phase!="result": return false
	var success:bool=battle.state.outcome=="won"
	battle.cue.connect(ui._cue)
	_key(KEY_ENTER)
	return success


func _visit(id:String) -> void:
	var site=ui.dive.site
	_check(site.walk_to(id),"能走到 "+id)
	site._camera()
	_key(KEY_ENTER)


func _draw_card() -> void:
	var d:Dictionary=journey.dive
	_check(ui.dive.page=="draft" and d.pick,"阶段强化")
	var choices:=Run.draft(d)
	var slot:=0
	for id in ["breaker","edge","cell","shell","ram","focus","medic","camp","sparkle","pulse"]:
		if id in choices:
			slot=choices.find(id)
			break
	_key(KEY_1+slot as Key)
	var loaded:=Journey.new()
	loaded.restore(path)
	_check(loaded.dive==d and d.boons.size()==d.step and d.difficulty==1,"困难远征续档")
	_check(loaded.loaded and loaded.party==journey.party and loaded.party[0].moves.has(9),"续档保留满级队和高阶招")
	_check(ui.dive.page=="route" and ui.dive.chart.difficulty==1,"返回航线")


func _trip() -> void:
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	journey=ui.journey
	journey.storage.append_array(journey.party)
	journey.party=Trip.cast_team(2)
	for unit in journey.party:
		_check(unit.level==40 and unit.stage==Trip.Growth.Forms.count_for(unit.id)-1 and unit.talent.enhanced,"满级终形 "+unit.id)
		_check(Trip.Growth.skills(unit).size()==10 and Trip.Growth.skills(unit)[8].get("upgraded",false),"十招与专属强化 "+unit.id)
	_check(Trip.Growth.equip(journey.party[0],1,9),"出航前装备第十招")
	journey.marks.isle_cave=true
	journey.marks.isle_boss=true
	journey.trainer_won=true
	for key in ["bell_a","bell_b","elite","boss"]: journey.vault[key]=true
	ui._go("magnet",Vector2(518,263))
	_key(KEY_ENTER)
	ui.explorer.player.position=ui.rail.cave.POINTS.hull
	ui.explorer._follow_player()
	_key(KEY_ENTER)
	_check(ui.dive.page=="port","进入港口")
	if ui.dive.page!="port": return
	_key(KEY_RIGHT)
	_check(ui.dive.chart.difficulty==1,"选择困难")
	seed(15008)
	_key(KEY_ENTER)
	var before:Array=journey.party.duplicate(true)
	var funds:int=journey.coins
	_key(KEY_ENTER)
	_check(await _fight(),"前哨战")
	_check(ui.dive.page=="draft","前哨战后可选强化")
	if ui.dive.page!="draft": return
	_draw_card()
	_key(KEY_ENTER)
	var ruins=ui.dive.site
	_check(ruins.index==0 and ruins.auto_complete(),"沉船出口")
	_draw_card()
	for step in [2,4]:
		var options:Array=Run.route(journey.dive)[step]
		var code:String=options[0]
		for id in ["rest","event","cache"]:
			if id in options:
				code=id
				break
		_key(KEY_1+options.find(code) as Key)
		_check(ui.dive.page=="event","支路事件")
		_key(KEY_1)
		_draw_card()
		if step!=2: continue
		await _shot("fork")
		_key(KEY_2)
		var site=ui.dive.site
		_check(site!=null and site.index==2,"进入星砂天井")
		if site==null or site.index!=2: return
		site.set_process(false)
		await _shot("sky")
		_visit("chest")
		_key(KEY_1)
		_visit("story")
		_key(KEY_2)
		_visit("west")
		_visit("east")
		_visit("dial")
		_check(site.dialog=="dial" and not site.unlocked(),"启动星盘")
		var route:Array=site.SKY_CHARTS[site.sky_chart].stroke
		_key(KEY_1+route[0] as Key)
		_key(KEY_BACKSPACE)
		_check(site.stroke.is_empty(),"星盘撤销")
		for i in route.size():
			if i==route.size()-1: await _shot("dial")
			_key(KEY_1+route[i] as Key)
		_check(site.unlocked(),"点亮星盘")
		await _shot("solved")
		_visit("exit")
		_check(journey.dive.relics==2 and journey.dive.path[3]=="sky","新图奖励入船")
		_draw_card()
	_key(KEY_ENTER)
	_check(ui.duel.state.whale and ui.duel.state.teams[1][0].level==19,"困难巨鲸")
	var won:=await _fight()
	_check(won and ui.dive.page=="result" and journey.dive.is_empty(),"困难航次正常结束")
	if not won: return
	await _shot("result")
	var last:Dictionary=ui.dive.last
	var d:Dictionary=last.run
	var base:int=d.coins+80+60+Run.benefit(d)
	_check(last.paid==base+base/2+200 and journey.coins==funds+last.paid,"首胜不重复加成")
	_key(KEY_ENTER)
	var restored:=Journey.new()
	restored.restore(path)
	var saved:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(saved.version==17 and Journey.VERSION==17 and restored.loaded and restored.party==before,"V17 归航后满级原队与十招读回")
	_check(restored.dive_stats.get("hard_wins",0)==1 and restored.marks.has("dive_whale") and restored.coins==journey.coins,"重启奖励")
	_check(ui.mode==ui.Mode.WALK and before==journey.party,"原队归岸不改个体")


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	await _trip()
	if ui.sound!=null:
		ui.sound.stop_all()
		if DisplayServer.get_name()!="headless":
			OS.delay_msec(220)
			await process_frame
	print("P16_SKY checks=",checks," errors=",errors)
	quit(0 if errors==0 else 1)
