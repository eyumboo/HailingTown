extends SceneTree
## 定级队伍走真实结算、翻页、手动重配、只保留防御和灯塔首胜，使用独立测试档。
## --shots / --frames 仅用于记录实机画面，不改变战斗与进化结算。
const Journey = preload("res://core/journey.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const DT := 1.0/60.0
var ui
var ex
var journey
var errors := 0
var checks := 0
var shots := false
var film := false
var output := ""
var frames := 0
var tag := ""
var args := OS.get_cmdline_user_args()


func _initialize() -> void:
	seed(4218)
	tag = str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	root.set_meta("journey_file","user://training-test-"+tag+".json")
	root.set_meta("review_file","")
	shots = "--shots" in args
	film = "--frames" in args
	output = ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"):
		output = OS.get_executable_path().get_base_dir().get_base_dir()
	if film:
		if DirAccess.make_dir_recursive_absolute(output.path_join("training-frames")) != OK:
			quit(1)
			return
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("training " + reason)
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


func _record(count: int, label := "") -> void:
	if film and label: print("SHOT ",frames," ",label)
	for i in count:
		ui._process(DT)
		if ui.comic != null:
			ui.comic.set_process(false)
			ui.comic._process(DT)
		if ui.duel != null: ui.duel._process(DT)
		if ui.bag_panel!=null: ui.bag_panel._process(DT)
		var picture := shots and i==count-1 and not label.is_empty()
		if film or picture:
			await process_frame
			await RenderingServer.frame_post_draw
			var rendered := root.get_texture().get_image()
			if picture: _check(rendered.save_png(output.path_join("training-"+label+".png"))==OK,label)
			if film and rendered.save_jpg(output.path_join("training-frames/%05d.jpg" % frames),0.97)!=OK:
				errors += 1
		frames += 1


func _choice() -> void:
	for i in 900:
		if ui.duel.runner.phase=="replace": _key(KEY_ENTER)
		if ui.duel.runner.phase in ["choice","result"]: return
		ui.duel._process(0.09)
	_check(false,"行动超时")


func _act() -> void:
	var d = ui.duel
	if d.state.boss:
		for target in [2,1,0]:
			if d.state.parts[target].hp > 0:
				_key([KEY_Q,KEY_W,KEY_E][target])
				break
	var best := -1
	var guard := -1
	for i in 4:
		var m: Dictionary = d.moves[i]
		if not m.enabled: continue
		if m.kind != "attack":
			guard = i
		elif best == -1 or m.damage > d.moves[best].damage:
			best = i
	if best == -1: best = guard
	_check(best!=-1,"有可行动的招式")
	if best!=-1: _key([KEY_1,KEY_2,KEY_3,KEY_4][best])


func _win() -> void:
	for i in 80:
		_choice()
		if ui.duel.runner.phase == "result": break
		_act()
	_check(ui.duel.state.outcome=="won","胜利")


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	journey = ui.journey
	_key(KEY_ENTER)
	ex = ui.explorer
	ex.set_physics_process(false)
	journey.party.clear()
	# 两只同种精灵，分别按参战和落后追赶结算，另一名后备恰好越过专属技门槛。
	# 首发距 10 级差 1 点，末位 18 级中形留待首胜后使用潮晶。
	for spec in [["spark",485],["crag",155],["spark",107],["oat",336],["tide",1326]]:
		var u := Species.make(spec[0])
		u.iv = [1,1,1,1,1,1]
		u["trait"] = {"name":"专注"}
		Growth.ensure(u)
		Growth.award(u,spec[1])
		journey.party.append(u)
	journey.collect_evolutions()
	_check(journey.party[0].level==9 and journey.party[0].stage==0 and journey.party[4].level==18
			and journey.party[4].stage==1,"首发在进化前一级，末位处于可用潮晶的中形")
	journey.evolutions.clear()
	journey.heal()
	_key(KEY_G)
	ui.grace = 45
	ui.message_time = 0
	ui._start_match("reed")
	var d = ui.duel
	d.set_process(false)
	_choice()
	await _record(40,"wild")
	_act()
	await _record(48,"strike")
	_win()
	_check(d.level_gains.size()==3,"三只升级")
	_check(d.xp_report.contains("参战+32 后备+16 追赶+24") and d.unlock_report.contains("专属"),"经验及解锁")
	if d.level_gains.size()!=3:
		print(d.xp_report," ",d.level_gains)
		quit(1)
		return
	_check(d.level_gains[0].level==10 and d.level_gains[0].was==9 and d.level_gains[0].art==d.state.teams[0][0].art,"首发")
	await _record(105,"gains")
	_key(KEY_RIGHT)
	_check(d.gain_index==1 and d.level_gains[1].level==5,"键盘翻页")
	await _record(60,"gains-next")
	_click(d.NEXT_GAIN.get_center())
	_check(d.gain_index==2 and d.level_gains[2].level==4,"鼠标翻页至同种后备")
	await _record(52,"gains-last")
	_key(KEY_ENTER)
	_check(ui.comic!=null,"自然进化")
	await _record(225,"evolve")
	await _record(45)
	if ui.comic!=null: _key(KEY_ESCAPE)
	_key(KEY_P)
	_key(KEY_I)
	var v = ui.team_panel.detail
	var lead: Dictionary = journey.party[0]
	_check(Growth.free_points(lead)==0 and lead.stage==1,"进化保持投资")
	await _record(85,"stats")
	_key(KEY_R)
	_check(Growth.free_points(lead)==27,"免费洗点")
	await _record(54,"refund")
	_key(KEY_2)
	_key(KEY_ENTER)
	_check(lead.points[1]==1 and Growth.free_points(lead)==26,"手动保留物攻")
	await _record(38)
	_key(KEY_A)
	_check(lead.points[1]==1 and Growth.free_points(lead)==0,"一键补满")
	await _record(70,"auto")
	_key(KEY_TAB)
	_click(v._skill_box(8).get_center())
	_key(KEY_ENTER)
	_check(lead.moves==[8,1,2,3],"防御可作为唯一免费招")
	await _record(75,"equipped")
	_key(KEY_3)
	_click(v._skill_box(5).get_center())
	_key(KEY_ENTER)
	_check(lead.moves==[8,1,2,3] and v.tip.contains("0 EP"),"拦截四招全收费")
	await _record(81,"moves")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_key(KEY_I)
	_key(KEY_4)
	_key(KEY_ENTER)
	_check(journey.bag.crystal==0 and journey.bag.chest==0 and journey.bag.revive==2,"普通宝箱")
	await _record(62,"box")
	_key(KEY_I)
	var order := journey.party.duplicate(false) as Array
	_key(KEY_J)
	await _record(55,"challenge")
	_key(KEY_ENTER)
	d = ui.duel
	d.set_process(false)
	_choice()
	if not d.moves[0].enabled:
		_key(KEY_3)
		_choice()
	_check(d.moves[0].enabled,"专属技可用")
	_key(KEY_1)
	await _record(40,"special")
	await _record(57,"impact")
	_win()
	_check(journey.boss_won and journey.bag.crystal==1,"首胜潮晶")
	var upgraded := 0
	for i in order.size():
		var old: Dictionary = d.state.teams[0][i]
		if order[i].level <= old.level: continue
		var page: Dictionary = d.level_gains[upgraded]
		_check(page.was==old.level and page.level==order[i].level and page.name==old.name,"倒下与换首发后按原顺序显示")
		upgraded += 1
	_check(upgraded==d.level_gains.size() and upgraded>0,"升级人数")
	await _record(110,"reward")
	_key(KEY_ENTER)
	if ui.comic!=null: _key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_key(KEY_I)
	_key(KEY_3)
	_key(KEY_ENTER)
	var bag = ui.bag_panel
	for i in journey.party.size():
		if bag.slot==4: break
		_key(KEY_DOWN)
	var last: Dictionary = journey.party[4]
	var level: int = last.level
	_check(bag.slot==4 and level==18 and last.stage==1,"提前两级可用")
	await _record(100,"crystal")
	_key(KEY_ENTER)
	_check(journey.bag.crystal==0 and last.stage==2 and last.level==level and ui.comic!=null,"只跨一阶，不改等级")
	await _record(218,"advance")
	await _record(67,"after")
	var saved := Journey.new()
	saved.restore(journey.file_path)
	_check(saved.loaded and saved.boss_won and saved.bag.crystal==0 and saved.party[4].stage==2,"存档进化")
	for i in journey.party.size():
		var unit: Dictionary = journey.party[i]
		_check(saved.party[i].moves==unit.moves and saved.party[i].points==unit.points and saved.party[i].hp==unit.hp,"首发调整后按当前队列读回配招、投入与体力")
	_check(lead.moves==[8,1,2,3] and lead.points[1]==1,"升阶和重排均不影响手动选择")
	print("P9-TOUR checks=",checks," errors=",errors," frames=",frames)
	quit(0 if errors==0 else 1)
