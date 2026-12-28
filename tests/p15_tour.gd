extends SceneTree
## 真实菜单和战斗输入，模拟已胜巨鹿，两个探索区均调用场景寻路抵达。
const Journey = preload("res://core/journey.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Run = preload("res://core/dive_run.gd")
const Jobs = preload("res://core/commissions.gd")
const Gear = preload("res://core/gear.gd")
const Places = preload("res://core/cup.gd")
const Cup = preload("res://core/cup.gd")
const Pointer = preload("res://ui/bell_pointer.gd")
var life
const DT := 1.0/60.0
var ui
var ex
var journey
var errors := 0
var checks := 0
var shots := false
var film := false
var movie := false
var output := ""
var frames := 0
var tag := ""
var args := OS.get_cmdline_user_args()


func _initialize() -> void:
	seed(141414)
	tag = str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	root.set_meta("journey_file","user://dive-test-"+tag+".json")
	root.set_meta("review_file","")
	shots = "--shots" in args
	film = "--frames" in args
	movie = "--film" in args
	output = ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"):
		output = OS.get_executable_path().get_base_dir().get_base_dir()
	if film:
		if DirAccess.make_dir_recursive_absolute(output.path_join("dive-frames")) != OK:
			quit(1)
			return
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("dive " + reason)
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


func _record(count:int,label:="") -> void:
	if movie and not label.is_empty(): print("SHOT ",frames," ",label)
	if ui.duel: ui.duel.set_process(false)
	if ui.dive.site: ui.dive.site.set_process(false)
	if ui.dive.chart: ui.dive.chart.set_process(false)
	for i in count:
		ui._process(DT)
		if ui.duel and not ui.mixer: ui.duel._process(DT)
		if ui.dive.site: ui.dive.site._process(DT)
		if ui.dive.chart and ui.dive.chart.visible: ui.dive.chart._process(DT)
		if ui.mode==ui.Mode.WALK: ex.camera.force_update_scroll()
		var picture:=shots and i==count-1 and not label.is_empty()
		if movie or film or picture:
			await process_frame
			if picture or film:
				await RenderingServer.frame_post_draw
				var rendered:=root.get_texture().get_image()
				if picture: _check(rendered.save_png(output.path_join("dive-"+label+".png"))==OK,label)
				if film and rendered.save_jpg(output.path_join("dive-frames/%05d.jpg"%frames),0.96)!=OK: errors+=1
		frames+=1


func _ready_turn() -> void:
	for i in 1500:
		var phase:String=ui.duel.runner.phase
		if phase in ["choice","result"]: return
		if phase=="replace": _key(KEY_ENTER)
		ui.duel._process(0.08)
	_check(false,"对战行动超时")


func _press_best() -> void:
	var actions:Array=ui.duel.runner.options()
	var chosen:=-1
	for i in 4:
		if not actions[i].enabled: continue
		if chosen<0 or actions[i].get("damage",0)>actions[chosen].get("damage",0): chosen=i
	if chosen>=0: _key(KEY_1+chosen as Key)
	else: _check(false,"无可用动作")


func _fight_to_end() -> void:
	var v=ui.duel
	# 略过的回合不让多次打击声挤在同一帧。
	v.cue.disconnect(ui._cue)
	for i in 250:
		_ready_turn()
		if v.runner.phase=="result": break
		if v.state.whale:
			if v.state.parts[1].hp>0: _key(KEY_W)
			elif v.state.parts[2].hp>0: _key(KEY_E)
			else: _key(KEY_Q)
		_press_best()
	v.cue.connect(ui._cue)
	_check(v.runner.phase=="result","结束对战")
	if v.state.outcome=="won": ui._cue("win")


func _take() -> void:
	var d:Dictionary=journey.dive
	_check(ui.dive.page=="draft" and d.pick,"强化页")
	var choices:=Run.draft(d)
	var i:=0
	for name in ["edge","breaker","cell","pulse","shell","hunter","tide","nerve"]:
		if name in choices:
			i=choices.find(name)
			break
	var step:int=d.step
	_key(KEY_1+i as Key)
	_check(ui.dive.page=="route" and d.boons.size()==step,"强化生效")
	var reopened:=Journey.new()
	reopened.restore(journey.file_path)
	_check(reopened.loaded and not reopened.dive.is_empty() and reopened.dive.boons==d.boons and reopened.dive.hp==d.hp and Run.route(reopened.dive)==Run.route(d),"读档恢复本局")


func _travel(id:String) -> void:
	var site=ui.dive.site
	_check(site.walk_to(id),"步行到 "+id)
	_check(site.nearby()==id,"交互距离 "+id)
	site._camera()
	_key(KEY_ENTER)


func _site(i:int) -> void:
	_key(KEY_ENTER)
	var site=ui.dive.site
	_check(site!=null and site.index==i,"可移动地图 "+str(i))
	if site==null: return
	if i==0:
		_key(KEY_ESCAPE)
		_check(ui.dive.chart.visible and journey.dive.step==1,"离开未完成地点")
		_key(KEY_ENTER)
		site=ui.dive.site
	site._go_to("chest")
	await _record(83,"ruins" if i==0 else "station")
	_travel("chest")
	_check(site.dialog=="chest","宝物选项")
	if i==0: await _record(60,"chest")
	_key(KEY_1)
	_travel("story")
	if i==1: await _record(65,"story")
	_key(KEY_2)
	_travel("west")
	_travel("east")
	if not site.unlocked(): _key(KEY_ENTER)
	_check(site.unlocked(),"机关")
	await _record(58,"bell" if i==0 else "lens")
	_travel("exit")
	_check(ui.dive.site==null and journey.dive.relics==i+1,"回到航线")
	_take()


func _voyage() -> void:
	_key(KEY_ENTER)
	ex=ui.explorer
	ex.set_physics_process(false)
	for id in ["ex11","ex23","ex31","ex45"]: journey.party.append(Species.make(id))
	for i in journey.party.size(): journey.party[i]=Cup.player(journey.party[i],true)
	journey.trainer_won=true
	for k in ["bell_a","bell_b","elite","boss"]: journey.vault[k]=true
	for k in ["isle_power","isle_grid","isle_rail_switch","isle_elite","isle_pump","isle_boss"]: journey.marks[k]=true
	ui._go("magnet",Vector2(518,263))
	_key(KEY_ENTER)
	_check(life.room=="cavern","进入潜艇洞")
	for id in ["left","right","hull"]:
		ex.player.position=ui.rail.cave.POINTS[id]
		ex._follow_player()
		_key(KEY_ENTER)
	_check(journey.marks.has("isle_cave"),"已修复")
	await _record(63,"dock")
	_key(KEY_ENTER)
	_check(ui.dive.page=="port","打开航图")
	_key(KEY_P)
	_check(ui.mode==ui.Mode.PARTY,"出发前调整队伍")
	_key(KEY_ESCAPE)
	_check(ui.dive.page=="port" and ui.dive.chart.visible,"返回出航")
	await _record(65,"port")
	var before:Array=journey.party.duplicate(true)
	var bag:Dictionary=journey.bag.duplicate()
	var coins:int=journey.coins
	seed(15008)
	_key(KEY_ENTER)
	_check(journey.dive.step==0 and journey.dive_stats.runs==1,"启航")
	_key(KEY_ESCAPE)
	_check(ui.dive.page=="leave","撤离确认")
	if not movie: await _record(5,"leave")
	_key(KEY_ESCAPE)
	_check(ui.dive.page=="route","取消撤离")
	await _record(66,"route")
	_key(KEY_ENTER)
	_check(ui.duel!=null and ui.duel.state.trainer,"前哨")
	_ready_turn()
	_press_best()
	await _record(35,"fight")
	_fight_to_end()
	_check(ui.duel.state.outcome=="won" and not journey.dive.is_empty() and journey.dive.step==1,"前哨结算")
	if journey.dive.is_empty() or journey.dive.step!=1: return
	_key(KEY_ENTER)
	await _record(80,"draft")
	_take()
	await _site(0)
	var forks:Array=Run.route(journey.dive)[2]
	var branch:=forks.find("event")
	if branch<0: branch=forks.find("cache")
	await _record(70,"fork")
	_click(ui.dive.chart.option_box(branch).get_center())
	_check(ui.dive.page=="event","事件岔路")
	await _record(65,"event")
	_key(KEY_2)
	_take()
	await _site(1)
	forks=Run.route(journey.dive)[4]
	branch=forks.find("rest")
	if branch<0: branch=forks.find("cache")
	_key(KEY_1+branch as Key)
	_check(ui.dive.page=="event","补给")
	_key(KEY_1)
	_take()
	_check(journey.dive.step==5 and journey.dive.boons.size()==5,"进入终点")
	await _record(54,"deep")
	_key(KEY_ENTER)
	const Effects=preload("res://battle/dive_boons.gd")
	var combat:Array=journey.dive.boons.filter(func(k): return k in Effects.IDS or k in Effects.EXTRA)
	_check(ui.duel.state.whale and ui.duel.state.boons==combat,"鲸战只接收战斗强化")
	await _record(82,"whale-intro")
	_ready_turn()
	_key(KEY_W)
	await _record(71,"whale")
	_check(ui.duel.state.parts[1].name=="涡轮","涡轮选择")
	_press_best()
	await _record(38,"strike")
	for i in 16:
		_ready_turn()
		if ui.duel.runner.phase=="result" or ui.duel.state.parts[1].hp==0: break
		_key(KEY_W)
		_press_best()
		await _record(32)
	if ui.duel.runner.phase=="choice": _key(KEY_E)
	_check(ui.duel.state.parts[1].hp==0,"破坏涡轮")
	await _record(54,"break")
	_fight_to_end()
	print("P15 whale ",ui.duel.state.outcome," ",ui.duel.summary," hp=",ui.duel.state.teams[1][0].hp)
	_check(journey.dive.is_empty() and journey.dive_stats.get("wins")==1 and journey.marks.has("dive_whale"),"远征通关")
	_check(journey.party==before and journey.bag.get("net")==bag.get("net",0)+1 and journey.coins>coins,"保留原队，只收奖励")
	await _record(40,"win")
	_key(KEY_ENTER)
	_check(ui.dive.page=="result","结果")
	await _record(76,"result")
	_key(KEY_ENTER)
	_check(ui.mode==ui.Mode.WALK and ui.dive.chart==null,"回洞")
	_key(KEY_ESCAPE)
	_check(life.room=="","回到磁砂海岸")
	var reloaded:=Journey.new()
	reloaded.restore(journey.file_path)
	_check(reloaded.dive.is_empty() and reloaded.dive_stats.get("wins")==1 and reloaded.marks.has("dive_whale"),"重启不重复结算")


func _extras() -> void:
	if ui.sound!=null:
		_key(KEY_F3)
		_check(ui.mixer!=null,"声音设置")
		await _record(67,"mixer")
		_key(KEY_F3)
		_check(ui.mixer==null,"关闭混音")
	var path:String=journey.file_path
	var sha:=FileAccess.get_sha256(path)
	_key(KEY_F2)
	_key(KEY_4)
	_check(ui.simulator!=null and ui.testing.original==journey,"模拟队伍")
	if ui.simulator==null: return
	_key(KEY_F)
	_key(KEY_TAB)
	_key(KEY_RIGHT)
	_key(KEY_DOWN)
	_key(KEY_LEFT)
	_key(KEY_DOWN)
	_key(KEY_RIGHT)
	_key(KEY_DOWN)
	_key(KEY_RIGHT)
	_check(ui.simulator.teams[1][0].level==19 and ui.simulator.teams[1][0].gear!="" and Growth.valid_moves(ui.simulator.teams[1][0],ui.simulator.teams[1][0].moves),"模拟对手")
	await _record(65,"sim")
	_key(KEY_B)
	_check(ui.duel.state.whale and ui.duel.contest_id=="sandbox","自定挑战")
	_fight_to_end()
	_key(KEY_ENTER)
	_check(ui.simulator!=null,"返回配置")
	_key(KEY_ENTER)
	_check(ui.duel.state.trainer and ui.duel.state.teams[1][0].level==19,"模拟对战参数")
	_fight_to_end()
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	_key(KEY_2)
	_click(ui.console._cell(7).get_center())
	_check(ui.dive.page=="port","测试直达")
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	_key(KEY_2)
	_check(ui.dive.page=="result" and ui.journey.dive_stats.get("retreats")==1,"测试主动返航")
	_key(KEY_ENTER)
	_key(KEY_F2)
	_key(KEY_BACKSPACE)
	_check(ui.journey==journey and not journey.dive_stats.has("retreats") and FileAccess.get_sha256(path)==sha,"正式档隔离")
	_key(KEY_P)
	_key(KEY_I)
	_key(KEY_K)
	await _record(54,"loadout")
	for i in 3: _key(KEY_ESCAPE)


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	journey=ui.journey
	life=ui.life
	await _voyage()
	if errors==0: await _extras()
	if ui.sound!=null:
		ui.sound.stop_all()
		if not movie and DisplayServer.get_name()!="headless":
			OS.delay_msec(150)
			await process_frame
	print("P15_TOUR checks=",checks," errors=",errors," frames=",frames)
	quit(0 if errors==0 else 1)
