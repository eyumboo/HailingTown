extends "res://ui/duel_field.gd"
## 统一对战界面。按键只由 Outing 转发，规则和时间由 Runner 管理。

signal return_requested
signal retry_requested
signal inspect_requested
## 声音由宿主播放。本层只负责在动作跨过命中点时发一次提示。
signal cue(key: String)
const DIVE_BACK := Rect2(820,413,151,62)
const DIVE_RESUME := Rect2(309,413,493,62)
const RETRY_BOX := Rect2(1018,417,221,52)
var contest_id := ""

var region := ""
var intro_left := 0.0
var rare_skin := false
var rare_intro_enabled := true
## 由旅行入口在已捕获过的家族进入普通野战时提供。珍稀战斗始终完整播放。
var quick_wild := false
var wild_assist:=false
var assist_time:=0.0
var sync_challenge:=false
var synced_level:=0
var via_book := false
var item_bag: Dictionary = {}
var arena_portrait: Texture2D
var support: Dictionary = {}
signal wild_finished(snapshot: Dictionary)
signal boss_finished(snapshot: Dictionary)
signal trainer_finished(snapshot: Dictionary)

const DeepSea = preload("res://ui/deep_sea.gd")
const SpecialPicker = preload("res://ui/special_picker.gd")
var ocean := preload("res://ui/battle_report.gd").new()
const PAUSE_BOX := DeepSea.PAUSE_BOX
const SPEED_BOX := DeepSea.SPEED_BOX
const CAPTURE := DeepSea.CAPTURE
const CHANGE_BELL := DeepSea.CHANGE_BELL
const BELLS := ["","net","lure"]
var bell_help := false
const ESCAPE := DeepSea.ESCAPE
const ITEMS := DeepSea.ITEMS_BOX
const RELAY := DeepSea.RELAY_BOX
const ULTIMATE := DeepSea.ULTIMATE
const SKIP_ULTIMATE := Rect2(1058,637,190,50)
var ultimate_move: Dictionary = {}
var ultimate_hint := false
const EXIT_WILD := Rect2(470,413,340,62)
const PREV_GAIN := Rect2(247,23,54,62)
const NEXT_GAIN := Rect2(979,23,54,62)
const MENU := ["继续对战", "重新开始", "回到海铃镇"]
const FINISH := ["再来一局", "回到海铃镇"]
const NUMBERS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]
const KEYPAD := [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5]
const ELEMENT_COLORS := {
	"暗":Color("c4a5ff"),"光":Color("ffe7a1"),"冰":Color("c4faff"),
	"风":Color("99ffe1"),"土":Color("f4ad75"),"雷":Color("ffeb73"),
	"火": Color("ff9263"), "水": Color("6cdcf8"), "木": Color("a6e27d"), "无": PAPER,
}
const QUIET := Color("afc4cf")
# 按展厅编号排列，每位代表一次玩家行动。只在画面上提示，绝不替玩家选招。
const TRIAL_EXAMPLES := [
	"4433","24","334","44","41","44","434","44","4434","44",
	"33334","4333","44","44","44","434","14","34","44","414",
	"34","1114","4111","412","1114","44","434","124","44","434",
	"4434","4","14","44","441","434","44","1433","42","444",
	"1434","443","44","4","14","1114","3334","44","134","1134",
]
# 倍速由本次运行内的对战共享，不写入旅行档。
static var battle_speed: int = 1
var example := ""
var example_step := 0
var selected := 1
var menu_index := 0
var hover_pause := false
var hover_speed := false
var warning_left := 0.0
var warning_reason := ""
var moves: Array
var switch_panel
var summary := ""
var xp_report := ""
var prize_report := ""
var unlock_report := ""
var route_report := ""
var level_gains := []
var gain_index := 0
const LOCATIONS := {"town":"小镇","meadow":"滨海草原","shore":"退潮石滩","forest":"海岸森林","vault":"潮钟遗窟",
	"train":"跨海列车","depot":"雾礁岛车站","magnet":"磁砂海岸","rail":"高架铁路","pump":"发电所泵房",
	"grid":"配电层","core":"深海机组","cavern":"磁晶暗洞"}
var trial_unit := {}
var audition := false
const RETURN_ROOM := Rect2(475,364,330,56)
const STAY_ROOM := Rect2(475,439,330,56)


func _reset_reports() -> void:
	if switch_panel!=null: _close_party()
	bay_field=null
	tools.reset()
	audition=false
	warning_left=0.0
	entry_left=0.0
	bell_help=false
	ultimate_hint=false
	intro_left=0.0
	rotor_angle=0.0
	_seen_features.clear()
	_seen_ultimates.clear()
	_ultimate_event={}
	_repeated_ultimate=false
	_rare_caster=null
	_featured_event={}
	_cut_elapsed=0.0
	summary=""
	xp_report=""
	prize_report=""
	unlock_report=""
	route_report=""
	level_gains.clear()
	gain_index=0


func start_motion(index: int) -> void:
	_reset_reports()
	is_arena = false
	audition = true
	arena = Motion.TERRAIN[index]
	runner.start_trainer(Motion.squad(index,5),Motion.squad(index+1,2))
	selected = 3
	_sync()


func start_boss(party: Array, hard := false) -> void:
	_reset_reports()
	is_arena = false
	runner.start_boss(party,hard)
	_begin_adventure()


func start_reactor(team: Array, hard := false, grounded := false) -> void:
	_reset_reports()
	is_arena = false
	arena = "core"
	runner.start_reactor(team,hard,grounded)
	_begin_adventure()
	if state.get("reactor",false) and not tools.prefs.simple:
		intro_left=Storm.INTRO_SECONDS


func start_beetle(team: Array, hard := false, weakened := false) -> void:
	_reset_reports()
	is_arena=false
	arena="hangar"
	clock=0
	runner.start_beetle(team,hard,weakened)
	_begin_adventure()
	if Rail.is_boss(state) and not tools.prefs.simple:
		intro_left=Rail.INTRO_SECONDS
		cue.emit("thunder")


func start_medusa(party: Array, hard := false, tide := 1) -> bool:
	if not runner.start_medusa(party,hard,tide): return false
	_reset_reports()
	is_arena = false
	arena = "sanctum"
	clock = 0
	selected = 1
	_begin_adventure()
	if not tools.prefs.simple:
		intro_left = Lamp.INTRO_SECONDS
		cue.emit("sonar")
	return true


func start_hour_boss(allies: Array, hard := false) -> bool:
	if not runner.start_hour_boss(allies,hard): return false
	_reset_reports()
	is_arena = false
	arena = "hourtemple"
	clock = 0
	selected = 1
	_begin_adventure()
	if not tools.prefs.simple:
		intro_left = Hour.INTRO_SECONDS
		cue.emit("sonar")
	return true


func start_orchid_boss(allies: Array, hard := false) -> bool:
	if not runner.start_orchid_boss(allies,hard): return false
	_reset_reports()
	is_arena = false
	arena = "orchid"
	clock = 0
	selected = 1
	_begin_adventure()
	if not tools.prefs.simple:
		intro_left=Orchid.INTRO_SECONDS
		cue.emit("sonar")
	return true


func start_sky_boss(allies: Array, hard := false) -> bool:
	if not runner.start_sky_boss(allies,hard): return false
	_reset_reports()
	is_arena = false
	arena = "skytemple"
	clock = 0
	selected = 1
	_begin_adventure()
	if not tools.prefs.simple:
		intro_left=Eclipse.INTRO_SECONDS
		cue.emit("fire")
	return true


func start_whale(team: Array, boons: Array=[], difficulty: int=0) -> bool:
	if not runner.start_whale(team,boons,difficulty): return false
	_start_dive_view()
	if not tools.prefs.simple:
		intro_left = Abyss.INTRO_SECONDS
		cue.emit("sonar")
	return true


func start_dive(team: Array, rivals: Array, boons: Array=[], difficulty: int=0) -> bool:
	if not runner.start_dive(team,rivals,boons,difficulty): return false
	_start_dive_view()
	return true


func _start_dive_view() -> void:
	_reset_reports()
	is_arena = false
	arena = "dive"
	clock = 0
	selected = 1
	_begin_adventure()


func _route_overlay() -> bool:
	return state.get("dive",false) or (contest_id=="sandbox" and (state.boss or state.trainer))


func _return_location() -> String:
	if _route_overlay(): return "返回测试" if contest_id=="sandbox" else "返回航线"
	if arena=="orchid": return "返回珊瑚墓园" if state.outcome=="lost" else "返回蜜脉巢室"
	if arena in AmberLayout.NAMES: return "返回"+AmberLayout.NAMES[arena]
	if arena in SkyLayout.NAMES: return "返回"+SkyLayout.NAMES[arena]
	if arena in Bay.NAMES: return "返回"+Bay.NAMES[arena]
	if arena in Rail.ZONES: return "返回"+Rail.ZONES[arena]
	var place: String=LOCATIONS.get(arena,"原处")
	return "返回"+(place if arena in ISLANDS else place.right(2))


func start_trial(unit: Dictionary) -> void:
	is_arena = false
	trial_unit = unit
	_restart()


func _outcome_menu() -> Array:
	if state.trial: return ["再试一次","返回展厅"]
	return FINISH if arena == "town" else ["再来一局",_return_location()]


func _pause_options() -> Array:
	if state.trial: return ["继续试战","再试一次","返回展厅"]
	return MENU if arena == "town" else ["继续对战","重新开始",_return_location()]


func start_vault(team: Array, kind: String, hard := false) -> void:
	_reset_reports()
	is_arena = false
	arena = "vault"
	runner.start_vault(team,kind,hard)
	_begin_adventure()


func start_trainer(team: Array, rivals: Array) -> void:
	_reset_reports()
	arena = contest_id if contest_id in ["meadow","shore"] else "forest"
	if is_arena:
		arena="arena"
		_load_arena()
	elif contest_id in Rail.ROOMS:
		arena=Rail.ROOMS[contest_id]
	elif region in ISLANDS or region in Rail.ZONES or region in Bay.NAMES or region in SkyLayout.NAMES or region in AmberLayout.NAMES:
		arena=region
	runner.start_trainer(team,rivals)
	_begin_adventure()


func start_wild(team: Array, id: String, level := 1, zone := "meadow", is_rare := false) -> void:
	_reset_reports()
	is_arena = false
	arena = zone if zone in AmberLayout.NAMES or zone in Rail.ZONES or zone in Bay.NAMES else (region if region in ISLANDS or region in Rail.ZONES or region in Bay.NAMES else zone)
	wild_assist=wild_assist and not is_rare
	assist_time=0.0
	runner.start_wild(team,id,level,is_rare)
	_begin_adventure()
	if state.wild and state.teams[1][0].get("rare",false):
		if rare_intro_enabled and not tools.prefs.simple: intro_left=RareActor.INTRO_SECONDS
		cue.emit("sonar")


func _begin_adventure() -> void:
	synced_level=preload("res://core/sync_challenge.gd").apply(runner,sync_challenge and contest_id!="sandbox")
	# 练习与展厅不绑定旅行背包。比赛时由赛事入口提供独立的库存副本。
	runner.bind_bag(item_bag)
	runner.enable_replacements(true)
	_sync()


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tools.load_settings(get_tree().root,self)
	_restart()


func _restart() -> void:
	_reset_reports()
	if trial_unit.is_empty(): runner.reset()
	else: runner.start_trial(trial_unit)
	example = TRIAL_EXAMPLES[int(trial_unit.id.substr(2))-1] if not trial_unit.is_empty() else ""
	example_step = 0
	menu_index = 0
	selected = 3 if not trial_unit.is_empty() else 1
	hover_pause = false
	hover_speed = false
	warning_left = 0.0
	clock = 0.0
	_sync()


func _sync() -> void:
	state = runner.snapshot()
	if _is_ultimate() and not is_same(runner.event,_ultimate_event):
		_ultimate_event=runner.event
		_repeated_ultimate=_seen_ultimates.has(runner.event.family)
		_seen_ultimates[runner.event.family]=true
	moves = runner.options()
	ultimate_move = {}
	if runner.phase=="choice" and DeepSea.has_ultimate(state):
		ultimate_move = runner.ultimate()
	support = {}
	if runner.phase=="choice" and not runner.paused and _show_support():
		support = SpecialPicker.previews(runner,state.teams[0].size())
	queue_redraw()


func _show_support() -> bool:
	return not audition and (state.wild or state.boss or state.trainer)


# 测试入口只更新本次战斗。不写入旅程或背包。
func fill_ultimate(side: int=0) -> bool:
	if not runner.fill_ultimate(side): return false
	_sync()
	return true


func _submit_ultimate() -> void:
	if runner.paused or runner.phase!="choice" or not DeepSea.has_ultimate(state): return
	if runner.submit_ultimate():
		ultimate_hint = false
		warning_left = 0
		_sync()
	else:
		ultimate_hint = true
		warning_reason = ultimate_move.get("reason","本家族暂未开放终极技")
		warning_left = 1.8
		queue_redraw()


# 只在跨过标记时播放。跳过、多倍速长帧等情况只取当帧抵达的最后一个重音。
func _ultimate_cue(previous: float) -> void:
	var family: String=runner.event.family
	var p:=runner.progress
	if previous<ULTIMATE_HIT and p>=ULTIMATE_HIT:
		if runner.event.has("broken_part"): cue.emit("break")
		else:
			var tone:String={"水":"water","冰":"water","雷":"thunder","火":"fire","风":"switch","土":"hit"}.get(runner.event.element,"skill")
			if family=="ex44" or (runner.event.kind=="support" and tone=="skill"): tone="sonar"
			cue.emit(tone)
	elif _small_ultimate(): return
	elif previous<.48 and p>=.48: cue.emit("switch" if family!="ex44" else "water")
	elif previous<.08 and p>=.08: cue.emit("skill" if family!="tide" else "sonar")


func _impact_cue(event: Dictionary) -> void:
	match event.kind:
		"capture": cue.emit("capture")
		"switch", "relay": cue.emit("switch")
		"attack":
			if event.has("broken_part"): cue.emit("break")
			elif state.get("boss",false) and state.stage!=runner.before.stage: cue.emit("sonar")
			elif event.get("signature",false) or event.get("vortex",false): cue.emit("skill")
			else: cue.emit({"水":"water","火":"fire","雷":"thunder"}.get(event.element,"hit"))
		_: cue.emit("confirm")


func _process(delta: float) -> void:
	if not tools.page.is_empty() or runner.paused or runner.phase == "result" or switch_panel != null:
		return
	if intro_left>0:
		intro_left=maxf(0.0,intro_left-delta*(1 if state.wild else battle_speed))
		queue_redraw()
		return
	clock += delta
	warning_left = maxf(0.0, warning_left - delta)
	var phase := runner.phase
	if wild_assist and state.wild and phase in ["choice","replace"]:
		assist_time+=delta*battle_speed
		if assist_time>=0.65:
			assist_time=0.0
			if not runner.submit_auto():
				wild_assist=false
				if phase=="replace": _open_party()
			_sync()
		return
	# 一帧仍只推进一次。环境动画和提示计时沿用真实时间。
	var previous:=runner.progress
	var ultimate:=_is_ultimate()
	var quick: bool = quick_wild and state.wild and phase=="action" and state.outcome in ["won","caught","escaped"] and not state.teams[1][0].get("rare",false)
	_advance_stage(delta * battle_speed * (3.0 if quick else 1.0))
	if ultimate: _ultimate_cue(previous)
	elif phase=="action" and previous<IMPACT and runner.progress>=IMPACT:
		_impact_cue(runner.event)
	tools.feedback(delta,runner.event,phase=="action" and runner.progress>=(ULTIMATE_HIT if ultimate else IMPACT))
	if phase == "charge" or phase != runner.phase:
		if phase=="action": tools.append_event(runner.event,runner.before)
		_sync()
		if runner.phase=="replace" and not (wild_assist and state.wild): _open_party()
		if runner.phase=="result" and state.outcome in ["won","lost"]:
			cue.emit("win" if state.outcome=="won" else "lose")
		if runner.phase == "result" and state.wild:
			wild_finished.emit(state)
		if runner.phase == "result" and state.boss:
			boss_finished.emit(state)
		if runner.phase == "result" and state.trainer:
			trainer_finished.emit(state)
		if phase != "choice" and runner.phase == "choice" and (selected == 4 or not moves[selected].enabled):
			# 换人后默认选中进攻，避免按确认键又换回刚退场的队员。
			selected = 1 if moves[1].enabled else 0
	else:
		queue_redraw()


func _submit(index: int) -> void:
	bell_help = false
	if state.trial and index == 4:
		return_requested.emit()
		return
	if runner.phase != "choice" or runner.paused:
		return
	if (state.wild or state.boss or state.trainer) and index == 4 and moves[4].enabled:
		_open_party()
		return
	if index < 5: selected = index
	if runner.submit(index):
		if state.trial and example_step >= 0 and example_step < example.length():
			example_step = example_step+1 if example[example_step]==str(index+1) else -1
		warning_left = 0.0
		_sync()
	else:
		warning_reason = moves[index].reason if index>=0 and index<moves.size() else ""
		warning_left = 1.3
		queue_redraw()


func _open_party(action := "") -> void:
	if switch_panel!=null or runner.paused: return
	if not action.is_empty() and (runner.phase!="choice" or action not in support): return
	switch_panel = preload("reserve_picker.gd").new() if action.is_empty() else SpecialPicker.new()
	add_child(switch_panel)
	switch_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if action.is_empty(): switch_panel.setup(runner,state,ELEMENT_COLORS)
	else: switch_panel.open(runner,state,ELEMENT_COLORS,action,item_bag,support)
	switch_panel.closed.connect(_close_party)
	switch_panel.chosen.connect(_choose_party)


func _close_party() -> void:
	switch_panel.queue_free()
	switch_panel = null
	tools.pointer = Vector2(-1,-1)
	queue_redraw()


func _choose_party(slot: int) -> void:
	if switch_panel is SpecialPicker:
		if switch_panel.submit(slot):
			warning_left=0.0
			_close_party()
			_sync()
	elif runner.phase=="replace":
		if runner.replace_with(slot):
			_close_party()
			_sync()
			tools.add_line(0,state.teams[0][slot].name+" 补位出场")
			entry_left = ENTRY_SECONDS
			selected = 1 if moves[1].enabled else 0
	elif runner.submit(4,slot):
		_close_party()
		_sync()


func _toggle_pause() -> void:
	runner.set_paused(not runner.paused)
	menu_index = 0
	hover_pause = false
	hover_speed = false
	_sync()


func _cycle_speed() -> void:
	battle_speed = battle_speed % 4 + 1
	tools.save(self)
	queue_redraw()


func _cycle_bell() -> void:
	if not state.wild or runner.phase!="choice" or runner.paused: return
	var selected_bell:=BELLS.find(state.get("bell",""))
	for step in range(1,BELLS.size()+1):
		var key: String=BELLS[(selected_bell+step)%BELLS.size()]
		if not key.is_empty() and SpecialPicker.Supplies.count(item_bag,key)==0: continue
		if runner.set_bell(key): break
	warning_left=0.0
	bell_help=true
	_sync()


func _menu_action() -> void:
	if state.wild or state.boss or state.trainer:
		if runner.phase == "result": return_requested.emit()
		else: _toggle_pause()
		return
	if runner.phase == "result":
		if menu_index == 0:
			_restart()
		else:
			return_requested.emit()
		return
	match menu_index:
		0: _toggle_pause()
		1: _restart()
		2: return_requested.emit()


func _move_box(i: int) -> Rect2:
	return DeepSea.move_box(i)


func _menu_box(i: int) -> Rect2:
	return Rect2(452, (329 if runner.phase == "result" else 281) + i * 70, 376, 56)


func _point(pos: Vector2, click: bool) -> void:
	queue_redraw()
	if state.trial and click and not runner.paused and runner.phase != "result" and _move_box(4).has_point(pos):
		return_requested.emit()
		return
	if runner.phase == "result" or runner.paused:
		if audition:
			if click and RETURN_ROOM.has_point(pos): return_requested.emit()
			elif click and STAY_ROOM.has_point(pos) and runner.paused: _toggle_pause()
			return
		if state.wild or state.boss or state.trainer:
			if click and runner.paused and _route_overlay():
				if DIVE_BACK.has_point(pos): return_requested.emit()
				elif DIVE_RESUME.has_point(pos): _toggle_pause()
				return
			if click and RETRY_BOX.has_point(pos):
				if _can_retry(): retry_requested.emit()
				elif state.outcome=="caught": inspect_requested.emit()
				return
			if click and level_gains.size()>1:
				if PREV_GAIN.has_point(pos): _select_gain(-1)
				elif NEXT_GAIN.has_point(pos): _select_gain(1)
			if click and EXIT_WILD.has_point(pos): _menu_action()
			return
		for i in (_outcome_menu() if runner.phase == "result" else _pause_options()).size():
			if _menu_box(i).has_point(pos):
				menu_index = i
				if click: _menu_action()
				return
		return
	hover_pause = PAUSE_BOX.has_point(pos)
	hover_speed = SPEED_BOX.has_point(pos)
	if click and hover_pause:
		_toggle_pause()
	elif click and hover_speed:
		_cycle_speed()
	elif runner.phase == "choice":
		if click and DeepSea.has_ultimate(state):
			if ULTIMATE.has_point(pos):
				_submit_ultimate()
				return
			if DeepSea.RIVAL_ULTIMATE.has_point(pos):
				tools.page="ultimate"
				return
		if click and not support.is_empty() and (ITEMS.has_point(pos) or RELAY.has_point(pos)):
			_open_party("potion" if ITEMS.has_point(pos) else "relay")
			return
		if state.boss and click:
			for i in 3:
				if _target_box(i).has_point(pos):
					_choose_target(i)
					return
		if state.wild and click and CHANGE_BELL.has_point(pos): _cycle_bell()
		elif state.wild and click and CAPTURE.has_point(pos): _submit(5)
		elif state.wild and click and ESCAPE.has_point(pos): _submit(6)
		for i in 5:
			if _move_box(i).has_point(pos):
				if i != selected: warning_left = 0.0
				selected = i
				if click: _submit(i)
				return


func handle_input(event: InputEvent) -> void:
	if state.get("wild",false) and not runner.paused and runner.phase!="result" and switch_panel==null and tools.page.is_empty():
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F7:
			wild_assist=not wild_assist and not state.teams[1][0].get("rare",false)
			assist_time=0.
			if runner.phase=="replace" and not wild_assist: _open_party()
			queue_redraw()
			return
		if wild_assist and ((event is InputEventKey and event.pressed and event.keycode not in [KEY_X,KEY_SPACE]) or (event is InputEventMouseButton and event.pressed)):
			wild_assist=false
			if runner.phase=="replace": _open_party()
	if intro_left>0 and not runner.paused:
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_SPACE,KEY_ENTER,KEY_KP_ENTER: intro_left=0.0
				KEY_X: _cycle_speed()
				KEY_ESCAPE: _toggle_pause()
		elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			intro_left=0.0
		queue_redraw()
		return
	if switch_panel != null:
		switch_panel.handle_input(event)
		return
	if _in_cutin() and tools.page.is_empty() and event is InputEventMouse:
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and SKIP_ULTIMATE.has_point(event.position):
			_process(3.0)
		return
	if tools.handle(event,self): return
	if event is InputEventMouse or (event is InputEventKey and event.pressed):
		bell_help=false
		ultimate_hint=false
	if event is InputEventMouseMotion:
		_point(event.position, false)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_point(event.position, true)
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key: Key = event.keycode
	var result := runner.phase == "result"
	var confirm := key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	var step := 0
	if key in [KEY_A, KEY_LEFT, KEY_UP, KEY_W]: step = -1
	if key in [KEY_D, KEY_RIGHT, KEY_DOWN, KEY_S, KEY_TAB]: step = 1
	hover_pause = false
	hover_speed = false
	queue_redraw()
	if runner.paused and _route_overlay() and key==KEY_T:
		return_requested.emit()
		return
	if audition and key==KEY_T:
		return_requested.emit()
		return
	if state.trial and key in [KEY_T,KEY_5,KEY_KP_5]:
		return_requested.emit()
		return
	if key == KEY_ESCAPE:
		if result: return_requested.emit()
		else: _toggle_pause()
	elif result or runner.paused:
		if state.wild or state.boss or state.trainer:
			if confirm: _menu_action()
			elif result and key==KEY_R and _can_retry(): retry_requested.emit()
			elif result and key==KEY_I and state.outcome=="caught": inspect_requested.emit()
			elif result and step and level_gains.size()>1: _select_gain(step)
			return
		if step:
			menu_index = posmod(menu_index + step, FINISH.size() if result else MENU.size())
		elif result and key == KEY_R: _restart()
		elif confirm: _menu_action()
	elif key == KEY_X:
		_cycle_speed()
	elif key == KEY_SPACE and runner.phase in ["charge","action"]:
		# Runner 每次仅推进当前阶段，决策、替补选择和结算仍会停下。
		_process(3.0)
	elif runner.phase == "choice":
		if state.boss and key in [KEY_Q,KEY_W,KEY_E]:
			_choose_target([KEY_Q,KEY_W,KEY_E].find(key))
		elif key==KEY_U: _submit_ultimate()
		elif key==KEY_I: _open_party("potion")
		elif key==KEY_R: _open_party("relay")
		elif step:
			warning_left = 0.0
			selected = posmod(selected + step, 5)
		elif state.wild and key == KEY_C: _submit(5)
		elif state.wild and key == KEY_B: _cycle_bell()
		elif state.wild and key == KEY_F: _submit(6)
		elif confirm: _submit(selected)
		elif key in NUMBERS: _submit(NUMBERS.find(key))
		elif key in KEYPAD: _submit(KEYPAD.find(key))


func _target_box(i: int) -> Rect2:
	return Rect2(487,191+45*i,306,41)


func _dive_overlay() -> void:
	draw_rect(VIEW,Color("02142bc4"))
	var result := runner.phase=="result"
	var win: bool = state.winner==0
	var whale: bool = state.get("whale",false)
	var tone := GOLD if win or not result else TEAL
	panel(Rect2(277,125,726,435),Color("0b2943"),tone)
	var sandbox := contest_id=="sandbox"
	var target := "深渊涡轮鲸" if whale else (contest_title if not contest_title.is_empty() and not sandbox else "守卫")
	if sandbox and (state.boss or state.vault=="boss"): target=state.teams[1][0].name
	var title := "挑战暂停"
	if result:
		title = ("巨鲸已平息" if whale else "航路已打通") if win else "挑战失利"
		if sandbox: title="模拟胜利" if win else "模拟失利"
	caption(("开发者测试    /    " if sandbox else "深海远征    /    ")+target,Vector2(640,168),20,TEAL)
	caption(title,Vector2(640,225),37,tone,title_face)
	if result:
		var line:=summary if not summary.is_empty() else ("模拟对战结束" if sandbox else ("准备继续前行" if win else "本次远征结束"))
		caption(line,Vector2(640,295),_fit_line(line,662,21),WHITE)
		var detail:=xp_report if not xp_report.is_empty() else "共行动 %d 次"%state.turns
		caption(detail,Vector2(640,342),_fit_line(detail,655,18),TEAL)
		panel(EXIT_WILD,GOLD,WHITE)
		key_hint("Enter",_return_location(),EXIT_WILD.get_center(),INK)
		caption("L  最近行动    ·    B  战斗统计",Vector2(640,515),17,PAPER)
		return
	if whale:
		caption("Q 本体       W 涡轮       E 鸣囊",Vector2(640,282),22,WHITE)
		caption("破涡轮可解除护流、阻止旋涡。击破鸣囊可阻止吸能。",Vector2(640,324),18,TEAL)
	else:
		caption("测试战斗不影响正式存档。" if sandbox else "下场延续本队剩余生命和补给。",Vector2(640,287),21,WHITE)
		caption("按 5  换人     ·     I  用药     ·     R  接力",Vector2(640,324),18,TEAL)
	var augments: String="模拟对战" if sandbox else Abyss.boon_line(state.get("boons",[]))
	caption(augments,Vector2(640,370),_fit_line(augments,652,17),GOLD)
	panel(DIVE_RESUME,GOLD,WHITE)
	key_hint("Enter","继续挑战",DIVE_RESUME.get_center(),INK)
	panel(DIVE_BACK,BLUE,TEAL)
	key_hint("T",_return_location(),DIVE_BACK.get_center(),TEAL)
	caption("Esc  继续战斗",Vector2(640,515),17,PAPER)


func _boss_overlay() -> void:
	draw_rect(VIEW,Color("06182fba"))
	var result := runner.phase == "result"
	var win: bool = state.winner == 0
	panel(Rect2(296,150,688,409),Color("102e46"),GOLD if win or not result else TEAL)
	bell(Vector2(640,199),3)
	var title := "首领战暂停"
	var reactor: bool=state.get("reactor",false)
	var sky := Eclipse.is_boss(state)
	var orchid := Orchid.is_boss(state)
	var hour := Hour.is_boss(state)
	if result: title = state.teams[1][0].name+"已平息" if win else "调整阵容，再战一次"
	elif sky or orchid or hour: title=state.teams[1][0].name+"  ·  挑战暂停"
	elif Lamp.is_boss(state): title="千腕灯母  ·  挑战暂停"
	elif Rail.is_boss(state): title="磁轨天牛  ·  挑战暂停"
	elif reactor: title = "轰雷巨鹿  ·  挑战暂停"
	caption(title,Vector2(640,257),34,GOLD,title_face)
	if result:
		caption(summary,Vector2(640,322),_fit_line(summary,642,20),WHITE)
		var loss := "回到机组后，可按 P 调整和培养伙伴。" if reactor else "返回备战页后，可按 P 调整和培养伙伴。"
		if Rail.is_boss(state): loss="可在地下维修区切断电源，削弱开场磁甲。" if not state.beetle.weakened else "预告冲锋时打断触角，或在撞击前防御。"
		if Lamp.is_boss(state): loss="蓄雷时击破触手或幻象可打断。也可以提前防御。"
		if sky: loss="击破白昼翼解除减伤，击破黑夜翼削弱日蚀。蓄力时可打断或防御。"
		if orchid: loss="花冠垂下时防御可保住 EP。击破悬花可截断供能，清空储能。"
		if hour: loss="优先击破沙漏，阻止生命回溯。镰尾蓄势时可以断尾或防御。"
		caption(xp_report if win else loss,Vector2(640,365 if prize_report.is_empty() else 355),_report_size(640,18),TEAL)
	elif hour:
		caption("Q 本体      W 沙漏      E 镰尾",Vector2(640,303),21,WHITE)
		caption("沙漏会恢复本体最近两次受击损失的生命。本战最多回溯 %d 次。"%(3 if state.hard else 2),Vector2(640,339),18,TEAL)
		caption("击破沙漏可阻止回溯。镰尾发亮时，击破镰尾或防御追斩。",Vector2(640,375),17,GOLD)
	elif orchid:
		caption("Q 本体      W 悬花      E 护叶",Vector2(640,303),21,WHITE)
		caption("花冠垂下时防御可挡住吸取。吸走的 EP 越多，下次挥藤越重。",Vector2(640,339),18,TEAL)
		caption("击破悬花可截断供能并清空储能，击破护叶可解除本体减伤。",Vector2(640,375),17,GOLD)
	elif sky:
		caption("Q 本体      W 白昼翼      E 黑夜翼",Vector2(640,303),21,WHITE)
		caption("日蚀蓄力时击破任一翼，或对本体造成 %d 点伤害可打断。"%state.sky_boss.threshold,Vector2(640,339),18,TEAL)
		caption("白昼翼护体，黑夜翼增强日蚀。全蚀阶段蓄力转暗，结束转光。",Vector2(640,375),17,GOLD)
	elif Lamp.is_boss(state):
		caption("Q 本体      W 触手      E 幻象",Vector2(640,303),21,WHITE)
		caption("蓄雷时击破部位，或对本体造成 %d 点伤害可打断。"%state.medusa.threshold,Vector2(640,339),18,TEAL)
		caption("击破触手削弱落雷，击破幻象解除减伤。"+["低潮触手较脆","平潮水位平稳","高潮落雷增强"][state.medusa.tide],Vector2(640,375),17,GOLD)
	elif Rail.is_boss(state):
		caption("Q 本体    W 左触角    E 右触角",Vector2(640,303),21,WHITE)
		caption("磁甲保护本体，冲锋蓄力时击断任一触角可打断。",Vector2(640,339),18,TEAL)
		caption("电源已切断 · 开场磁甲削弱" if state.beetle.weakened else "电源接通 · 可在地下维修区切断",Vector2(640,375),17,GOLD)
	elif reactor:
		caption("Q 本体    W 左角降防    E 右角降攻",Vector2(640,303),20,WHITE)
		caption("引雷时击断任一角可打断蓄力。"+("狂雷阶段单角仍可引雷。" if state.hard else ""),Vector2(640,339),18,TEAL)
		caption("已接地 · 鹿角变脆，蓄力放慢，落雷减伤" if state.grounded else "未接地 · 可在配电层修复接地机关",Vector2(640,375),17,GOLD)
	else:
		caption("Q 本体    W 巨钳    E 灯塔",Vector2(640,310),20,WHITE)
		caption("破钳降低物理伤害，破塔可阻止蓄力攻击。",Vector2(640,357),18,TEAL)
	panel(EXIT_WILD,GOLD,WHITE)
	var back: String="返回手册" if via_book else (_return_location() if hour or orchid or sky or reactor or Rail.is_boss(state) or Lamp.is_boss(state) else "返回备战")
	caption(back if result else "继续挑战",EXIT_WILD.get_center(),24,INK)
	key_hint("Enter","确认",Vector2(640,508))


func _choose_target(i: int) -> void:
	if runner.select_part(i):
		warning_left = 0.0
		_sync()
	elif runner.phase=="choice" and i>0 and i<state.parts.size() and state.parts[i].hp==0:
		warning_reason=state.parts[i].name+"已击破，请改选其他部位"
		if Lamp.is_boss(state) and i==2 and state.stage==1: warning_reason="本体剩七成生命时，幻象才会出现"
		warning_left=1.3
		queue_redraw()


func _draw() -> void:
	if intro_left>0 and not runner.paused:
		if state.wild:
			_draw_field()
			draw_rect(Rect2(0,684,1280,36),INK)
			RareActor.new().reveal(self,RareActor.appearance(state.teams[1][0]),1.-intro_left/RareActor.INTRO_SECONDS)
		elif Rail.is_boss(state): Rail.intro(self,1.0-intro_left/Rail.INTRO_SECONDS)
		elif Lamp.is_boss(state): Lamp.intro(self,1.0-intro_left/Lamp.INTRO_SECONDS)
		elif Eclipse.is_boss(state): Eclipse.intro(self,1.0-intro_left/Eclipse.INTRO_SECONDS)
		elif Orchid.is_boss(state): Orchid.intro(self,1.0-intro_left/Orchid.INTRO_SECONDS)
		elif Hour.is_boss(state): Hour.intro(self,1.0-intro_left/Hour.INTRO_SECONDS)
		elif state.get("whale",false): Abyss.intro(self,1.0-intro_left/Abyss.INTRO_SECONDS)
		else: Storm.intro(self,1.0-intro_left/Storm.INTRO_SECONDS)
		return
	_draw_field()
	ocean.draw(self)
	if not runner.paused and runner.phase!="result" and not _in_cutin() and tools.page.is_empty():
		if state.wild and not state.teams[1][0].get("rare",false):
			panel(Rect2(554,153,172,32),INK,TEAL if wild_assist else BLUE,false)
			caption("F7   "+("接管战斗" if wild_assist else "本场自动"),Vector2(640,169),16,GOLD if wild_assist else PAPER)
		elif synced_level>0:
			panel(Rect2(554,153,172,32),INK,TEAL,false)
			caption("同步挑战   Lv.%d"%synced_level,Vector2(640,169),16,GOLD)
	if _in_cutin():
		if _rare_caster:
			var form := RareActor.appearance(_visible_unit(runner.event.side))
			RareActor.new().cutin(self,form,runner.event,runner.progress)
		else: ultimate_fx.cutin(self,runner.event.family,runner.progress,runner.event.side)
		if contest_title!="终极技试映":
			panel(SKIP_ULTIMATE,Color("051b30df"),GOLD,false)
			key_hint("Space","跳过演出",SKIP_ULTIMATE.get_center(),WHITE)
	if runner.paused or runner.phase == "result":
		if _route_overlay(): _dive_overlay()
		elif state.boss: _boss_overlay()
		elif state.wild: _wild_overlay()
		elif state.trainer: _trainer_overlay()
		else: _overlay()
		if runner.phase=="result" and (not unlock_report.is_empty() or not route_report.is_empty()): _unlocked()
		if runner.phase == "result" and not level_gains.is_empty(): _training_banner()
		_after_fight_buttons()
	tools.draw(self)


func _can_retry() -> bool:
	if _route_overlay(): return false
	return runner.phase=="result" and state.outcome=="lost" and not audition and (state.boss or (state.trainer and (state.vault=="" or state.hard)))


func _after_fight_buttons() -> void:
	if runner.phase=="result":
		if not prize_report.is_empty():
			var y := 385 if (state.wild or state.boss or state.trainer) and not audition else 480
			var px := _fit_line(prize_report,658 if is_arena else 486,18)
			caption(prize_report,Vector2(640,y),px,GOLD)
		panel(tools.RESULT_LOG,BLUE,TEAL,false)
		key_hint("L","最近行动",tools.RESULT_LOG.get_center(),TEAL)
		if tools.has_stats(state):
			panel(tools.STATS,BLUE,GOLD,false)
			key_hint("B","战斗统计",tools.STATS.get_center(),GOLD)
			ocean.draw_highlights(self)
	if _can_retry():
		panel(RETRY_BOX,BLUE,TEAL,false)
		key_hint("R","重赛" if is_arena else "直接重试",RETRY_BOX.get_center(),TEAL)
	if state.outcome=="caught":
		panel(RETRY_BOX,BLUE,TEAL,false)
		key_hint("I","查看新伙伴",RETRY_BOX.get_center(),TEAL)


func _trainer_overlay() -> void:
	draw_rect(VIEW,Color("071b34b6"))
	var result := runner.phase == "result"
	var win: bool = state.winner == 0
	var tone := GOLD if win or not result else TEAL
	panel(Rect2(277,125,726,435),Color("102e46"),tone)
	if is_arena:
		_arena_overlay(result,win,tone)
		return
	if audition:
		caption("动作验收    /    样板试战",Vector2(640,168),19,TEAL)
		caption(("试战胜利" if win else "试战结束") if result else "试战暂停",Vector2(640,232),37,tone,title_face)
		caption("试战使用独立队伍，冒险档与展厅标记保持不变。",Vector2(640,302),20,PAPER)
		panel(RETURN_ROOM,GOLD,WHITE)
		key_hint("T","返回动作验收",RETURN_ROOM.get_center(),INK)
		if not result:
			panel(STAY_ROOM,BLUE,TEAL)
			key_hint("Esc","继续试战",STAY_ROOM.get_center())
		return
	var who: String = {"elite":"守桥精英","boss":"潮钟巨龟"}.get(state.get("vault",""),"青岚")
	var subtitle := "潮钟遗窟   /   " + who if arena == "vault" else "海岸森林   /   巡林人青岚"
	if arena in ISLANDS:
		who="岛上训练师"
		subtitle=LOCATIONS[arena]+"   /   "+who
	if arena in Rail.ZONES:
		who={"rust":"巡路员","dock":"守卫","works":"精英"}.get(arena,"训练师")
		subtitle=Rail.ZONES[arena]+"   /   "+who
	if not contest_title.is_empty():
		who = contest_title
		subtitle = (LOCATIONS[arena] if arena in ISLANDS else "训练师对战")+"  /  "+who
	if state.hard: subtitle = "困难挑战  /  潮钟巨龟"
	caption(subtitle,Vector2(640,168),_fit_line(subtitle,670,19),TEAL)
	var title := "挑战暂停"
	if result: title = "战胜了"+who if win else "挑战失利"
	caption(title,Vector2(640,226),_fit_line(title,665,38),tone,title_face)
	if result:
		caption(summary,Vector2(640,292),mini(21,floori(668.0/maxi(1,summary.length()))),WHITE)
		var retry := "全队已恢复，回到遗窟入口。机关和战果保留。" if arena == "vault" and not state.hard else "调整首发和招式后，可以原地再战。"
		caption(xp_report if win else retry,Vector2(640,339),_report_size(662,18),TEAL)
	else:
		caption("双方各派一只精灵出战，全部倒下的一方落败。",Vector2(640,292),21,WHITE)
		caption("我方行动时可按 5 换人，保留各自 EP。",Vector2(640,339),18,TEAL)
	panel(EXIT_WILD,GOLD,WHITE)
	caption(("返回手册" if via_book else _return_location()) if result else "继续对战",EXIT_WILD.get_center(),24,INK)
	key_hint("Enter","确认",Vector2(640,514))


func _arena_overlay(result: bool, win: bool, tone: Color) -> void:
	var x:=720 if arena_portrait else 640
	var title: String="比赛胜利" if win else "本场惜败"
	var rival: String=contest_title if not contest_title.is_empty() else "参赛训练师"
	if arena_portrait:
		var size_px:=arena_portrait.get_size()
		size_px=(size_px*minf(154.0/size_px.x,146.0/size_px.y)).round()
		draw_texture_rect(arena_portrait,Rect2((Vector2(389,221)-size_px*.5).round(),size_px),false)
	var event_name:="航线大师赛" if contest_id=="masters" else "海铃杯"
	if result and contest_id=="masters" and win and summary.begins_with("对战取胜，接力未达标"): title="接力未达标"
	caption(event_name+"    ·    %d 对 %d"%[state.teams[0].size(),state.teams[1].size()],Vector2(x,168),20,TEAL)
	caption(title if result else "比赛暂停",Vector2(x,217),36,tone,title_face)
	caption(rival,Vector2(x,267),_fit_line(rival,480,21),WHITE)
	var line: String=summary if result else "双方各派一只伙伴出战，全部倒下的一方落败。"
	if line.is_empty(): line="双方共行动 %d 次。"%state.turns
	var detail: String=xp_report if result else "5 换人    ·    R 接力    ·    I 使用道具"
	if detail.is_empty(): detail="返回赛事页查看战况。" if win else "可按 R 重赛，或返回赛事页调整阵容。"
	caption(line,Vector2(640,311),_fit_line(line,658,20),WHITE)
	caption(detail,Vector2(640,350),_fit_line(detail,658,18),TEAL)
	panel(EXIT_WILD,GOLD,WHITE)
	caption("返回赛事" if result else "继续比赛",EXIT_WILD.get_center(),24,INK)
	key_hint("Enter","确认",Vector2(640,514))


# 这里显示本战实际分配的点数，不把自然成长、进化增幅或此前加点算在内。
func show_training(lineup: Array) -> void:
	level_gains.clear()
	gain_index = 0
	for i in mini(lineup.size(),state.teams[0].size()):
		var now: Dictionary = lineup[i]
		var old: Dictionary = state.teams[0][i]
		if now.level <= old.level: continue
		var gains := PackedStringArray()
		for stat in Motion.Growth.STAT_NAMES.size():
			var delta: int = now.points[stat]-old.points[stat]
			if delta>0: gains.append("%s +%d"%[Motion.Growth.STAT_NAMES[stat],delta])
		if gains.is_empty(): continue
		# 保留本场出战时的形象，新形态在结算后的进化分镜中首次亮相。
		var new_move:=""
		if old.level<DeepSea.Ultimate.LEVEL and now.level>=DeepSea.Ultimate.LEVEL:
			new_move=DeepSea.Ultimate.DATA.get(old.id,{}).get("name","")
		level_gains.append({"name":old.name,"art":old.art,"role":Motion.Growth.role_name(now),
			"id":old.id,"stage":old.get("stage",0),"rare":old.get("rare",false),
			"was":old.level,"level":now.level,"gains":gains,"ultimate":new_move})
	queue_redraw()


func _select_gain(step: int) -> void:
	gain_index = posmod(gain_index+step,level_gains.size())
	queue_redraw()


func _training_banner() -> void:
	var entry: Dictionary = level_gains[gain_index]
	var multiple := level_gains.size()>1
	panel(Rect2(237,12,806,84),Color("102e46"),TEAL,false)
	if not entry.get("ultimate","").is_empty():
		panel(Rect2(22,12,200,84),Color("332d3b"),GOLD,false)
		caption("终极技已解锁",Vector2(122,37),17,GOLD)
		key_hint("U",entry.ultimate,Vector2(122,69),WHITE)
	var tex := UnitPortrait.texture(entry)
	var size := tex.get_size()
	size *= minf(74.0/size.x,62.0/size.y)
	draw_texture_rect(tex,Rect2((Vector2(344,54)-size*.5).round(),size.round()),false)
	if entry.get("rare",false): UnitPortrait.mark(self,Vector2(376,26))
	caption(entry.name,Vector2(461,38),21,GOLD if entry.get("rare",false) else PAPER)
	caption("Lv.%d → %d"%[entry.was,entry.level],Vector2(461,70),18,TEAL)
	draw_line(Vector2(543,27),Vector2(543,81),Color("41768d"),2)
	caption(entry.role,Vector2(613,38),19,WHITE)
	caption("自动加点",Vector2(613,69),16,GOLD)
	var gains: PackedStringArray = entry.gains
	var split := gains.size() if gains.size()<=3 else ceili(gains.size()/2.0)
	for i in gains.size():
		var count := split if i<split else gains.size()-split
		var x := 824.0+(float(i%split)-(count-1)*.5)*96
		var y := 54 if gains.size()<=3 else (38 if i<split else 70)
		caption(gains[i],Vector2(x,y),19,TEAL)
	if multiple:
		panel(PREV_GAIN,BLUE,TEAL,false)
		panel(NEXT_GAIN,BLUE,TEAL,false)
		caption("←",PREV_GAIN.get_center(),23,WHITE)
		caption("→",NEXT_GAIN.get_center()-Vector2(0,10),23,WHITE)
		caption("%d / %d"%[gain_index+1,level_gains.size()],NEXT_GAIN.get_center()+Vector2(0,15),14,GOLD)


func _report_size(limit: float, preferred: int) -> int:
	return _fit_line(xp_report,limit,preferred)


func _fit_line(text: String, limit: float, preferred: int) -> int:
	var size := preferred
	while size>12 and heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>limit:
		size -= 1
	return size


func _unlocked() -> void:
	if unlock_report.is_empty():
		panel(Rect2(271,583,738,92),INK,GOLD)
		caption(route_report,Vector2(640,629),_fit_line(route_report,680,22),GOLD)
		return
	# 可同时有多名伙伴跨过 5 级。按名字分行，避免盖住结算与返回按钮。
	var growth:=unlock_report.begins_with("成长突破")
	var names := unlock_report.trim_prefix("解锁专属技能 · ").trim_prefix("成长突破 · ").split("、")
	var middle := ceili(names.size() / 2.0) if names.size() > 3 else names.size()
	var both:=not route_report.is_empty()
	panel(Rect2(271,573,738,135 if both else 121),INK,GOLD)
	if both: caption(route_report,Vector2(640,596),_fit_line(route_report,680,21),GOLD)
	var y:=625 if both else 603
	caption(("成长突破" if growth else "专属技能已解锁")+"    ·    P 队伍 › I 培养 › Tab 配招",Vector2(640,y),19,TEAL if both else GOLD)
	var top:="   ".join(names.slice(0,middle))
	caption(top,Vector2(640,y+(30 if middle<names.size() else 45)),_fit_line(top,690,19),WHITE)
	if middle < names.size():
		var rest:="   ".join(names.slice(middle))
		caption(rest,Vector2(640,y+58),_fit_line(rest,690,19),WHITE)


func _wild_overlay() -> void:
	draw_rect(VIEW,Color("071b34a6"))
	var result := runner.phase == "result"
	if result and state.outcome == "caught":
		var guest: Dictionary = state.teams[1][0]
		var form := RareActor.appearance(guest)
		var tex := UnitPortrait.texture(guest)
		panel(Rect2(337,106,606,443),BLUE,GOLD)
		caption("捕获成功" if form.is_empty() else "珍稀捕获",Vector2(640,152),32,GOLD,title_face)
		for d in [-1,1]:
			star(Vector2(640+d*98,151),11,GOLD)
			star(Vector2(640+d*121,149),6,WHITE)
		var size := tex.get_size()*minf(192.0/tex.get_width(),146.0/tex.get_height())
		var offset := 0 if prize_report.is_empty() else 1
		draw_texture_rect(tex,Rect2(Vector2(640,255-offset*12)-size/2,size),false)
		var title: String = guest.name if form.is_empty() else guest.name+" · "+form.title
		caption("%s   ·   %s属性" % [title,guest.element],Vector2(640,348-offset*20),21,ELEMENT_COLORS[guest.element])
		caption(summary,Vector2(640,386-offset*29),19,WHITE)
	else:
		panel(Rect2(358,157,564,388),BLUE,GOLD)
		bell(Vector2(640,210),3)
		var title := "对战暂停"
		if result: title = {"escaped":"成功脱离","lost":"队伍已返回海铃镇","won":"野外战斗胜利"}[state.outcome]
		caption(title,Vector2(640,266),34,GOLD,title_face)
		caption(summary if result else "我方行动时，按 C 尝试捕获，按 F 逃跑。",Vector2(640,330),20,WHITE)
	if result and xp_report:
		caption(xp_report,Vector2(640,511),_report_size(525,17),TEAL)
	var label := "继续战斗"
	if result: label = "返回海铃镇" if state.outcome == "lost" else _return_location()
	panel(EXIT_WILD,GOLD,WHITE)
	caption(label,EXIT_WILD.get_center(),24,INK)
	if not result or not xp_report: key_hint("Enter","确认",Vector2(640,506))


func _overlay() -> void:
	draw_rect(VIEW,Color("071b34aa"))
	var result := runner.phase == "result"
	var win: bool = state.winner == 0
	var color := GOLD if win or not result else TEAL
	panel(Rect2(375,146,530,428),BLUE,color)
	bell(Vector2(640,195),3)
	var title := "对战暂停"
	if result: title = ("试战胜利" if state.trial else "练习赛胜利") if win else "本场惜败"
	caption(title,Vector2(640,245),37,color,title_face,3)
	if result:
		caption("共行动 %d 次   ·   %s" % [state.turns,runner.event.text],Vector2(640,292),18,WHITE)
	var items := _outcome_menu() if result else _pause_options()
	for i in items.size():
		var box := _menu_box(i)
		var current := i == menu_index
		panel(box,GOLD if current else BLUE,WHITE if current else Color("729aa2"))
		caption(items[i],box.get_center(),23,INK if current else WHITE)
		if current:
			for side in [-1,1]: diamond(box.get_center()+Vector2(150*side,0),6,BRASS)
	if result:
		key_hint("R", "再战", Vector2(550,510))
		key_hint("Esc", "返回" if state.trial else "返回", Vector2(727,510))
	else:
		key_hint("Esc", "继续", Vector2(640,534))
