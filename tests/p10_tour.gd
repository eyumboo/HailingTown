extends SceneTree
## 隔离进度下验证挑战手册、五战、补位、演出偏好、仓库与快速重试。
## --shots / --frames 仅用于记录实机画面，不改变战斗与进化结算。
const Journey = preload("res://core/journey.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const NPC = preload("res://world/field_rivals.gd")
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
	root.set_meta("journey_file","user://tactics-test-"+tag+".json")
	root.set_meta("review_file","")
	shots = "--shots" in args
	film = "--frames" in args
	output = ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"):
		output = OS.get_executable_path().get_base_dir().get_base_dir()
	if film:
		if DirAccess.make_dir_recursive_absolute(output.path_join("tactics-frames")) != OK:
			quit(1)
			return
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("tactics " + reason)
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
			if picture: _check(rendered.save_png(output.path_join("tactics-"+label+".png"))==OK,label)
			if film and rendered.save_jpg(output.path_join("tactics-frames/%05d.jpg" % frames),0.97)!=OK:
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
	if d.state.vault=="boss" and d.state.charging and not d.state.teams[0][d.state.active[0]].guard and d.moves[2].enabled and d.runner.forecast()[0]==1:
		_key(KEY_3)
		return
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
	for i in 160:
		_choice()
		if ui.duel.runner.phase == "result": break
		_act()
	_check(ui.duel.state.outcome=="won","胜利")


func _unit(id: String,level: int) -> Dictionary:
	var u := Species.make(id)
	u.iv = [2,2,2,2,2,2]
	u["trait"] = {"name":"专注"}
	Growth.ensure(u)
	while u.level<level: Growth.award(u,Growth.needed(u.level))
	if level>=5: _check(Growth.equip(u,3,8),"解锁专属")
	return u


func _setup() -> void:
	journey.party.clear()
	for id in ["tide","oat","spark","crag","ex10","ember"]:
		journey.party.append(_unit(id,14))
	for id in ["reed","lamp","ex31","spark","ex42","ray"]:
		journey.storage.append(_unit(id,6))
	journey.collect_evolutions()
	journey.evolutions.clear()
	journey.heal()
	ui._save()


func _field(id: String) -> void:
	ui._visit(NPC.point(id)+Vector2(57,48))
	_check(ex.camera.position.distance_to(NPC.point(id))<94,"镜头跟随至训练师身旁")
	ui.grace = 100
	ui.message_time = 0
	ui._process(DT)
	_check(ui._near_trainer() and ui.places.any(func(p):return p.has("trainer")),"附近与地图标注 "+id)
	await _record(55,id)
	_key(KEY_M)
	ui.chart_index = ui._nearest_place(NPC.point(id))
	_check(ui.places[ui.chart_index].get("trainer",false),"地图定位")
	if id=="meadow": await _record(46,"marked")
	_key(KEY_ESCAPE)
	_key(KEY_ENTER)
	_check(ui.mode==ui.Mode.INVITE and ui.encounter==id,"自然接触训练师")
	await _record(68,id+"-card")
	_key(KEY_P)
	_check(ui.mode==ui.Mode.PARTY,"预览中整队")
	_key(KEY_ESCAPE)
	_key(KEY_ENTER)
	var d = ui.duel
	d.set_process(false)
	_choice()
	_check(d.contest_id==id and d.arena==id and d.state.trainer and not d.state.hard,"区域和对手")
	if id=="meadow":
		var initial: Dictionary = d.runner.snapshot()
		_key(KEY_5)
		_check(d.switch_panel!=null,"主动换入")
		await _record(76,"reserve")
		_key(KEY_ESCAPE)
		_check(d.runner.snapshot()==initial,"取消换人无代价")
		_key(KEY_5)
		_key(KEY_3)
		_check(d.state.active[0]==2 and d.state.bars[0]==50 and d.state.turns==initial.turns+1,"半条入场")
		await _record(57,"switch")
		_choice()
		_key(KEY_2)
		await _record(55,"strike")
	_win()
	_check(journey.records[id]==1 and not journey.trainer_won and journey.bag.crystal==0,"野外胜场隔离")
	_key(KEY_ENTER)
	_check(ui.mode==ui.Mode.WALK and journey.zone==id,"保留区域")


func _replace_test() -> void:
	# 濒危首发必然先倒下。替补预览、取消、确认和战后经验均从真实状态读取。
	for u in journey.party: u.hp=1
	_key(KEY_N)
	_key(KEY_5)
	_key(KEY_ENTER)
	var d = ui.duel
	d.set_process(false)
	for i in 500:
		if d.runner.phase=="choice": _key(KEY_1)
		if d.runner.phase=="replace": break
		d._process(.1)
	_check(d.runner.phase=="replace" and d.switch_panel!=null,"倒下后停表待选")
	var frozen: Dictionary = d.runner.snapshot()
	_key(KEY_ESCAPE)
	_key(KEY_1)
	_check(d.runner.snapshot()==frozen and d.switch_panel!=null,"不可跳过必选或派出倒下者")
	await _record(60,"replace")
	_key(KEY_4)
	_check(d.switch_panel==null and d.state.active[0]==3 and d.state.bars[0]==0 and d.state.used==[0,3],"免费补位不偷加进度")
	for j in 80:
		_choice()
		if d.runner.phase=="result": break
		_key(KEY_1)
	_check(d.state.outcome=="lost" and journey.records.turtle==0,"战败不记胜场")
	_check(journey.party.all(func(u):return u.hp==u.max_hp),"战败原地恢复")
	_key(KEY_R)
	_check(ui.duel!=null and ui.duel!=d and ui.duel.state.turns==0,"重试从新对战开始")
	ui.duel.set_process(false)


func _advance() -> void:
	# 仅预设普通通关标记，五场新胜场及纪念品全部靠实战获取。
	journey.trainer_won=true
	journey.boss_won=true
	for k in journey.vault: journey.vault[k]=true
	ui._save()
	_key(KEY_N)
	var book = ui.book
	_check(book!=null and book.available(2) and book.available(4),"首胜解锁")
	_key(KEY_3)
	await _record(75,"book")
	_key(KEY_ENTER)
	_check(ui.trainer_card.rivals.size()==6,"青岚进阶六人")
	await _record(79,"ranger")
	_key(KEY_ENTER)
	var d = ui.duel
	d.set_process(false)
	_choice()
	_check(d.contest_id=="qinglan" and d.state.teams[1].size()==6,"进阶阵容开战")
	await _record(48,"qinglan")
	_win()
	_check(journey.records.qinglan==1 and journey.bag.crystal==0,"青岚进阶奖励")
	_key(KEY_ENTER)
	_check(ui.book==book and book.visible,"进阶战返回手册")
	_click(book.row(3).get_center())
	_click(book.GO.get_center())
	d = ui.duel
	d.set_process(false)
	_choice()
	_check(d.state.hard and d.state.parts.size()==3,"困难灯塔")
	_key(KEY_W)
	var weaker: int = d.moves[1].damage
	_key(KEY_Q)
	_check(d.moves[1].damage<weaker and d.state.teams[1][0].linked,"巨钳保护本体")
	_key(KEY_E)
	await _record(73,"crab")
	_win()
	_check(journey.records.crab==1 and not d.state.teams[1][0].linked,"解体后首胜")
	_key(KEY_ENTER)
	_key(KEY_N)
	await _replace_test()
	d = ui.duel
	_choice()
	_check(d.state.hard and d.state.teams[1][0].guard and d.runner.forecast().size()==4,"潮盾与行动预判")
	_key(KEY_2)
	await _record(57,"foam")
	_choice()
	if not d.moves[3].enabled:
		_key(KEY_1)
		_choice()
	_check(d.moves[3].enabled,"储能足够后可选贝心回潮")
	for i in 5:
		if d.selected==3: break
		_key(KEY_RIGHT)
	await _record(84,"battle")
	_key(KEY_4)
	_check(d.runner.phase=="action" and d.runner.event.get("signature",false),"录像包含专属技真实动作")
	await _record(42,"signature")
	await _record(72,"turtle-hit")
	_choice()
	_key(KEY_L)
	var t: Dictionary = d.runner.snapshot()
	_check(d.tools.page=="log" and not d.tools.entries.is_empty(),"已完成行动记录")
	await _record(60,"log")
	_check(t==d.runner.snapshot(),"查看记录期间冻结")
	_key(KEY_TAB)
	_key(KEY_1)
	_key(KEY_2)
	_key(KEY_3)
	_key(KEY_4)
	await _record(60,"settings")
	_key(KEY_5)
	_check(not d.tools.prefs.shake and not d.tools.prefs.numbers and d.battle_speed==2,"独立调整设置")
	_key(KEY_ESCAPE)
	var third := false
	var alert := false
	for turn in 160:
		_choice()
		if d.runner.phase=="result": break
		if not alert and d.state.charging:
			alert = true
			await _record(40,"warning")
		if not third and d.state.stage==3:
			third = true
			await _record(45,"surge")
		_act()
	_check(d.state.outcome=="won" and third and alert and journey.records.turtle==1,"三阶段潮钟与首胜")
	_check(journey.bag.crystal==0 and journey.records.values().all(func(v):return v==1),"五处独立首胜且不加潮晶")
	await _record(70,"win")
	_key(KEY_ENTER)
	_key(KEY_N)


func _capture() -> void:
	ui._start_match("ex07")
	var d = ui.duel
	d.set_process(false)
	_key(KEY_SPACE)
	_check(d.runner.phase=="choice" and d.tools.entries.is_empty(),"跳过开场读条后停在选招")
	_choice()
	_check(d.battle_speed==2 and not d.tools.prefs.shake and not d.tools.prefs.numbers,"跨战斗设置")
	_key(KEY_O)
	_key(KEY_1)
	_key(KEY_2)
	_key(KEY_3)
	_key(KEY_4)
	_key(KEY_5)
	_key(KEY_5)
	_key(KEY_5)
	_key(KEY_O)
	_check(not d.tools.prefs.simple and d.tools.prefs.shake and d.tools.prefs.numbers and d.tools.prefs.freeze and d.battle_speed==1,"单项恢复设置")
	await _record(34,"wild")
	var size: int = journey.storage.size()
	var rng := RandomNumberGenerator.new()
	for i in 200:
		rng.seed = i
		if rng.randi_range(1,100)<=d.state.chance:
			d.runner._duel.rng.seed = i
			break
	_key(KEY_C)
	_key(KEY_SPACE)
	_check(d.runner.phase=="result" and d.tools.entries.size()==1,"跳过捕获演出只结算一次")
	_choice()
	_check(d.state.outcome=="caught" and journey.storage.size()==size+1,"满队捕获")
	await _record(50,"catch")
	_key(KEY_I)
	var team = ui.team_panel
	_check(team!=null and team.box_mode and team.index==size and team.detail!=null,"查看新入仓精灵")
	_key(KEY_ESCAPE)
	_key(KEY_F)
	_key(KEY_N)
	team.dialog.edit.insert_text_at_caret("潮音")
	_key(KEY_ENTER)
	_check(team.dialog==null and journey.storage[size].nickname=="潮音","捕获入库后改名")
	_key(KEY_C)
	_key(KEY_PAGEUP)
	await _record(83,"storage")
	_key(KEY_C)
	_check(team.dialog!=null,"对比")
	await _record(85,"compare")
	_key(KEY_ESCAPE)
	_key(KEY_G)
	_check(team.dialog!=null,"筛选")
	await _record(52,"filters")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	if ui.mode==ui.Mode.PARTY: _key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK,"返回野外")
	var saved := Journey.new()
	saved.restore(journey.file_path)
	_check(saved.loaded and saved.records==journey.records and saved.storage[size].favorite and saved.storage[size].id=="ex07" and saved.storage[size].nickname=="潮音","五战、昵称、收藏与捕获入档")


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	journey = ui.journey
	_key(KEY_ENTER)
	ex=ui.explorer
	ex.set_physics_process(false)
	_setup()
	_click(ui.BOOK_KEY.get_center())
	_key(KEY_4)
	_key(KEY_ENTER)
	_check(ui.mode==ui.Mode.BOOK and ui.duel==null and not ui.book.available(3),"未获普通首胜时锁定")
	_key(KEY_ESCAPE)
	_key(KEY_G)
	await _field("meadow")
	_key(KEY_L)
	await _field("shore")
	await _advance()
	await _capture()
	print("P10-TOUR checks=",checks," errors=",errors," frames=",frames)
	quit(0 if errors==0 else 1)
