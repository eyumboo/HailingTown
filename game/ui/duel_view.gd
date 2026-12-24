extends "res://ui/duel_field.gd"
## 练习赛界面。按键只由 Outing 转发，规则和时间由 Runner 管理。

signal return_requested
signal wild_finished(snapshot: Dictionary)
signal boss_finished(snapshot: Dictionary)

const PAUSE_BOX := Rect2(565, 84, 150, 43)
const CAPTURE := Rect2(879,504,238,44)
const ESCAPE := Rect2(1124,504,140,44)
const EXIT_WILD := Rect2(470,413,340,62)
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
const EP_CAPACITY := 5
const ACTION_BLUE := Color("78deff")
var selected := 1
var menu_index := 0
var hover_pause := false
var warning_left := 0.0
var moves: Array
var switch_panel
var summary := ""
var xp_report := ""
var trial_unit := {}


func start_boss(party: Array) -> void:
	runner.start_boss(party)
	_sync()


func start_trial(unit: Dictionary) -> void:
	trial_unit = unit
	_restart()


func _outcome_menu() -> Array:
	if state.trial: return ["再试一次","返回展厅"]
	return FINISH


func _pause_options() -> Array:
	if state.trial: return ["继续试战","再试一次","返回展厅"]
	return MENU


func start_wild(team: Array, id: String) -> void:
	runner.start_wild(team,id)
	_sync()


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_restart()


func _restart() -> void:
	if trial_unit.is_empty(): runner.reset()
	else: runner.start_trial(trial_unit)
	menu_index = 0
	selected = 1
	hover_pause = false
	warning_left = 0.0
	clock = 0.0
	_sync()


func _sync() -> void:
	state = runner.snapshot()
	moves = runner.options()
	queue_redraw()


func _process(delta: float) -> void:
	if runner.paused or runner.phase == "result" or switch_panel != null:
		return
	clock += delta
	warning_left = maxf(0.0, warning_left - delta)
	var phase := runner.phase
	runner.advance(delta)
	if phase == "charge" or phase != runner.phase:
		_sync()
		if runner.phase == "result" and state.wild:
			wild_finished.emit(state)
		if runner.phase == "result" and state.boss:
			boss_finished.emit(state)
		if phase != "choice" and runner.phase == "choice" and (selected == 4 or not moves[selected].enabled):
			# 换人后默认选中进攻，避免按确认键又换回刚退场的队员。
			selected = 1 if moves[1].enabled else 0
	else:
		queue_redraw()


func _submit(index: int) -> void:
	if state.trial and index == 4:
		return_requested.emit()
		return
	if runner.phase != "choice" or runner.paused:
		return
	if (state.wild or state.boss) and index == 4 and moves[4].enabled:
		_open_party()
		return
	if index < 5: selected = index
	if runner.submit(index):
		warning_left = 0.0
		_sync()
	else:
		warning_left = 1.3
		queue_redraw()


func _open_party() -> void:
	switch_panel = preload("party_view.gd").new()
	add_child(switch_panel)
	switch_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	switch_panel.switch_in(state.teams[0],state.active[0])
	switch_panel.closed.connect(_close_party)
	switch_panel.chosen.connect(_choose_party)


func _close_party() -> void:
	switch_panel.queue_free()
	switch_panel = null
	queue_redraw()


func _choose_party(slot: int) -> void:
	if runner.submit(4,slot):
		_close_party()
		_sync()


func _toggle_pause() -> void:
	runner.set_paused(not runner.paused)
	menu_index = 0
	hover_pause = false
	_sync()


func _menu_action() -> void:
	if state.wild or state.boss:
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
	var lift := 4 if runner.phase == "choice" and i == selected else 0
	return Rect2(22 + i * 250, 559-lift, 236, 101+lift)


func _menu_box(i: int) -> Rect2:
	return Rect2(452, (329 if runner.phase == "result" else 281) + i * 70, 376, 56)


func _point(pos: Vector2, click: bool) -> void:
	queue_redraw()
	if state.trial and click and not runner.paused and runner.phase != "result" and _move_box(4).has_point(pos):
		return_requested.emit()
		return
	if runner.phase == "result" or runner.paused:
		if state.wild or state.boss:
			if click and EXIT_WILD.has_point(pos): _menu_action()
			return
		for i in (_outcome_menu() if runner.phase == "result" else _pause_options()).size():
			if _menu_box(i).has_point(pos):
				menu_index = i
				if click: _menu_action()
				return
		return
	hover_pause = PAUSE_BOX.has_point(pos)
	if click and hover_pause:
		_toggle_pause()
	elif runner.phase == "choice":
		if state.boss and click:
			for i in 3:
				if _target_box(i).has_point(pos):
					_choose_target(i)
					return
		if state.wild and click and CAPTURE.has_point(pos): _submit(5)
		elif state.wild and click and ESCAPE.has_point(pos): _submit(6)
		for i in 5:
			if _move_box(i).has_point(pos):
				if i != selected: warning_left = 0.0
				selected = i
				if click: _submit(i)
				return


func handle_input(event: InputEvent) -> void:
	if switch_panel != null:
		switch_panel.handle_input(event)
		return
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
	queue_redraw()
	if state.trial and key in [KEY_T,KEY_5,KEY_KP_5]:
		return_requested.emit()
		return
	if key == KEY_ESCAPE:
		if result: return_requested.emit()
		else: _toggle_pause()
	elif result or runner.paused:
		if state.wild or state.boss:
			if confirm: _menu_action()
			return
		if step:
			menu_index = posmod(menu_index + step, FINISH.size() if result else MENU.size())
		elif result and key == KEY_R: _restart()
		elif confirm: _menu_action()
	elif runner.phase == "choice":
		if state.boss and key in [KEY_Q,KEY_W,KEY_E]:
			_choose_target([KEY_Q,KEY_W,KEY_E].find(key))
		elif step:
			warning_left = 0.0
			selected = posmod(selected + step, 5)
		elif state.wild and key == KEY_C: _submit(5)
		elif state.wild and key == KEY_F: _submit(6)
		elif confirm: _submit(selected)
		elif key in NUMBERS: _submit(NUMBERS.find(key))
		elif key in KEYPAD: _submit(KEYPAD.find(key))


func _target_box(i: int) -> Rect2:
	return Rect2(487,191+45*i,306,41)


func _targets() -> void:
	var current := _field_state()
	if runner.phase == "action": return
	for i in 3:
		var part: Dictionary = current.parts[i]
		var rect := _target_box(i)
		var on: bool = current.part == i
		var alive: bool = part.hp > 0
		var color := GOLD if on else (PAPER if alive else QUIET)
		panel(rect,Color("1c6277") if on else Color("0d2a42f5"),color,false)
		var y := rect.get_center().y
		key_hint(["Q","W","E"][i],part.name,Vector2(543,y),color)
		_bar(Rect2(595,y-5,93,10),float(part.hp)/part.max_hp,TEAL if i==0 else GOLD)
		caption("%d/%d" % [part.hp,part.max_hp] if alive else "已击破",Vector2(739,y),16,color)
	if current.charging:
		panel(Rect2(487,329,306,42),Color("993f32"),GOLD,false)
		caption("怒潮蓄力中，破塔或防御",Vector2(640,350),18,WHITE)


func _boss_overlay() -> void:
	draw_rect(VIEW,Color("06182fba"))
	var result := runner.phase == "result"
	var win: bool = state.winner == 0
	panel(Rect2(296,150,688,409),Color("102e46"),GOLD if win or not result else TEAL)
	bell(Vector2(640,199),3)
	var title := "首领战暂停"
	if result: title = "灯塔寄居蟹已平息" if win else "调整阵容，再战一次"
	caption(title,Vector2(640,257),34,GOLD,title_face)
	if result:
		caption(summary,Vector2(640,322),20,WHITE)
		caption(xp_report if win else "返回备战页后，可按 P 调整和培养伙伴。",Vector2(640,365),18,TEAL)
	else:
		caption("Q 本体    W 巨钳    E 灯塔",Vector2(640,310),20,WHITE)
		caption("破钳降低物理伤害，破塔可阻止蓄力攻击。",Vector2(640,357),18,TEAL)
	panel(EXIT_WILD,GOLD,WHITE)
	caption("返回备战" if result else "继续挑战",EXIT_WILD.get_center(),24,INK)
	key_hint("Enter","确认",Vector2(640,508))


func _choose_target(i: int) -> void:
	if runner.select_part(i):
		warning_left = 0.0
		_sync()


func _draw() -> void:
	_draw_field()
	for side in 2:
		_status(side)
	panel(Rect2(512, 14, 256, 62), BLUE, GOLD)
	bell(Vector2(550, 45), 2)
	var title := "滨海草原" if state.wild else "海滨练习赛"
	if state.trial: title = "展厅试战"
	if state.boss: title = "狂潮 · 二阶段" if _field_state().stage == 2 else "防波堤 · 首领"
	caption(title, Vector2(661, 45), 26, PAPER, title_face)
	panel(PAUSE_BOX, SEA if hover_pause else BLUE, WHITE if hover_pause else GOLD, false)
	key_hint("Esc", "暂停", PAUSE_BOX.get_center())
	if state.boss: _targets()
	_commands()
	if runner.paused or runner.phase == "result":
		if state.boss: _boss_overlay()
		elif state.wild: _wild_overlay()
		else: _overlay()


func _bar(box: Rect2, value: float, tint: Color) -> void:
	draw_rect(box.grow(2), INK)
	draw_rect(box, Color("37556b"))
	var fill := Rect2(box.position, Vector2(roundf(box.size.x*value), box.size.y))
	draw_rect(fill, tint)
	draw_rect(Rect2(fill.position, Vector2(fill.size.x, 2)), tint.lightened(0.36))


func _status(side: int) -> void:
	var unit := _visible_unit(side)
	var slot := _visible_slot(side)
	var p := Vector2(20 if side == 0 else 840, 14)
	var accent := TEAL if side == 0 else Color("ffab82")
	var bar: int = state.bars[side]
	panel(Rect2(p, Vector2(420, 116)), BLUE, GOLD if bar == 100 else accent)
	plaque(Rect2(p+Vector2(16,12),Vector2(58,29)), accent, 6)
	var tag := "我方" if side == 0 else ("野生" if state.wild else "对手")
	if unit.has("level"): tag = "Lv.%d" % unit.level
	if state.boss and side == 1: tag = "首领"
	caption(tag, p+Vector2(45,26), 16, INK)
	caption(unit.name, p+Vector2(125,25), mini(23,floori(94.0 / unit.name.length())), WHITE)
	diamond(p+Vector2(189,27), 18, ELEMENT_COLORS[unit.element])
	caption(unit.element, p+Vector2(189,26), 16, INK)
	caption("行动", p+Vector2(239,26), 16, WHITE)
	_bar(Rect2(p+Vector2(264,21),Vector2(87,11)),bar/100.0,ACTION_BLUE)
	caption("就绪" if bar == 100 else "%d%%" % bar,p+Vector2(380,26),16,ACTION_BLUE)
	var hp := _display_hp(side, slot)
	var ratio := float(hp)/float(unit.max_hp)
	var health := Color("65e4ab") if ratio > 0.45 else (GOLD if ratio > 0.22 else Color("ff765c"))
	caption("HP", p+Vector2(36,58), 18, WHITE)
	var track := Rect2(p+Vector2(62,51),Vector2(238,16))
	_bar(track,ratio,health)
	if runner.phase == "action" and runner.progress >= IMPACT:
		var lost: int = runner.before.teams[side][slot].hp - hp
		if lost > 0:
			var end := roundf(track.size.x * ratio)
			var tail := roundf(track.size.x * lost / unit.max_hp)
			var fade := 1.0 - smoothstep(0.6,0.8,runner.progress)
			draw_rect(Rect2(track.position+Vector2(end,0),Vector2(tail,16)), Color(1,0.46,0.29,fade))
	caption("%d / %d" % [hp,unit.max_hp], p+Vector2(355,58), 18, WHITE)
	_energy(p,side,slot)


func _energy(p: Vector2, side: int, slot: int) -> void:
	var ep: int = state.teams[side][slot].ep
	var previous := ep
	var flash := 0.0
	if runner.phase == "action":
		previous = runner.before.teams[side][slot].ep
		flash = 1.0 - smoothstep(0.0,0.28,runner.progress)
	caption("EP",p+Vector2(36,89),21,GOLD)
	for i in EP_CAPACITY:
		var at := p+Vector2(62+i*48,80)
		var cell := Rect2(at,Vector2(46,20))
		plaque(cell.grow(2),INK,5)
		if i < ep:
			plaque(cell,Color("d8872c"),4)
			plaque(Rect2(at,Vector2(46,17)),Color("ffbf3f"),4)
			draw_rect(Rect2(at+Vector2(4,1),Vector2(38,4)),Color("fff2a4"))
			diamond(at+Vector2(23,10),6,Color("fff8cc"))
		else:
			plaque(cell,Color("41637a"),4)
			plaque(cell.grow(-2),Color("1a334c"),3)
			if i < previous and flash > 0:
				plaque(cell,Color(1,0.68,0.16,flash),4)
				star(at+Vector2(23,10),9*flash,Color(1,1,0.92,flash))
	caption("%d / %d" % [ep,EP_CAPACITY],p+Vector2(355,89),22,GOLD)


func _commands() -> void:
	draw_rect(Rect2(0,495,1280,225), INK)
	draw_rect(Rect2(0,498,1280,3), GOLD)
	draw_rect(Rect2(0,501,1280,51), Color("153c55"))
	var phase: String = {"choice":"我方行动", "thinking":"对手思考", "charge":"行动蓄力",
		"action":"对手行动" if runner.event.get("side") == 1 else "我方行动", "result":"比赛结束"}[runner.phase]
	var ready := runner.phase == "choice"
	plaque(Rect2(24,509,123,34), GOLD if ready else TEAL, 7)
	caption(phase,Vector2(85,525),20,INK)
	var report := "行动条蓄满即可出招，选择时战斗暂停。"
	if state.wild: report = "野生精灵的 HP 越低，潮铃捕获率越高。"
	if state.boss: report = "选择攻击部位，无需消耗行动。"
	if state.trial: report = "按 4 试用专属招式，本场不影响冒险进度。"
	if not runner.event.is_empty():
		report = runner.event.text
		if runner.phase == "action" and runner.progress < (0.79 if runner.event.kind=="capture" else IMPACT):
			var e := runner.event
			var user: Dictionary = runner.before.teams[e.side][runner.before.active[e.side]]
			if e.kind == "capture": report = "潮铃正在共鸣……"
			elif e.kind == "escape": report = "准备撤离……"
			else: report = "%s准备换人" % user.name if e.kind == "switch" else "%s使出%s" % [user.name,e.name]
	caption(report,Vector2(510,525),mini(20,floori(698.0/maxi(1,report.length()))),WHITE)
	if state.wild:
		panel(CAPTURE,SEA if ready else BLUE,GOLD if ready else QUIET,false)
		panel(ESCAPE,BLUE,WHITE if ready else QUIET,false)
		key_hint("C","潮铃捕获  %d%%" % state.chance,CAPTURE.get_center(),GOLD if ready else QUIET)
		key_hint("F","逃跑",ESCAPE.get_center(),WHITE if ready else QUIET)
	elif state.boss:
		var hints := ["本体倒下即获胜","破钳后物理威力减半","破塔后无法发动怒潮"]
		caption(hints[_field_state().part],Vector2(1065,525),19,GOLD)
	elif state.trial:
		var n: int = state.teams[0][0].actions+1
		if runner.phase == "action" and runner.event.side == 0: n -= 1
		caption("试战   ·   第 %d 次行动" % n,Vector2(1065,525),18,TEAL)
	else:
		caption("火 克 木     木 克 水     水 克 火",Vector2(1080,525),17,PAPER)
	for i in 5:
		_move_card(i, moves[i], ready)
	var move: Dictionary = moves[selected]
	var detail: String = move.description
	if state.trial and selected == 3:
		detail += "   " + preload("res://battle/showcase.gd").EFFECTS[trial_unit.motif]
	if move.kind == "switch": detail += "   ·   消耗本次行动，保留各自 EP"
	if ready and not move.enabled:
		if move.kind == "switch":
			detail = "没有可换上场的队员"
		else:
			var missing: int = move.cost - _visible_unit(0).ep
			detail = "还差 %d EP    " % missing + detail
	if not ready: detail = "行动条蓄满即可出招，出战精灵随战斗时间恢复 EP"
	if state.trial and selected == 4: detail = "返回原来的格子，冒险队伍和存档不受影响"
	var color := GOLD if warning_left > 0 else PAPER
	caption(detail,Vector2(354,691),mini(18,floori(675.0/maxi(1,detail.length()))),color)
	key_hint("1–4" if state.trial else "1–5","直接出招",Vector2(797,691))
	key_hint("← →","选择",Vector2(990,691))
	key_hint("Enter","确认",Vector2(1167,691))


func _move_card(i: int, move: Dictionary, ready: bool) -> void:
	var box := _move_box(i)
	var focus := ready and i == selected
	if state.trial and i == 4:
		panel(box,SEA if focus else BLUE,GOLD if focus else TEAL,false)
		key_hint("5","返回展厅",box.get_center()+Vector2(0,-15),TEAL if not focus else GOLD)
		caption("继续验收",box.get_center()+Vector2(0,20),17,PAPER)
		return
	var enabled: bool = move.enabled
	var accent: Color = ELEMENT_COLORS[move.element]
	if move.kind == "guard": accent = TEAL
	if move.kind == "switch": accent = Color("cdb4ff")
	if not enabled: accent = Color("92aabb")
	if focus: box.size.y -= 4
	var bg := Color("1a4963") if enabled else Color("1a344a")
	if focus: bg = Color("266179") if enabled else Color("414c55")
	panel(box,bg,GOLD if focus else accent.darkened(0.24),false)
	var p := box.position
	plaque(Rect2(p+Vector2(16,14),Vector2(29,29)),GOLD if focus else accent,5)
	caption(str(i+1),p+Vector2(30,28),18,INK)
	caption(move.name,p+Vector2(117,31),22 if move.name.length()>4 else 24,WHITE if enabled else QUIET)
	var badge: String = move.element
	if move.kind == "guard": badge = "守"
	if move.kind == "switch": badge = "换"
	diamond(p+Vector2(199,31),20,accent)
	caption(badge,p+Vector2(199,30),17,INK)
	if move.kind == "switch":
		if state.wild or state.boss or state.trial:
			var count := 0
			for j in state.teams[0].size():
				if j != state.active[0] and state.teams[0][j].hp > 0: count += 1
			caption("%d 只可换" % count if count else "无可换队员",p+Vector2(118,71),18,accent)
			return
		var reserve: Dictionary = state.teams[0][1 - state.active[0]]
		caption(reserve.name if reserve.hp else "已倒下",p+Vector2(118,71),18,accent)
		return
	var sub := "普通"
	if move.kind == "guard": sub = "减伤 50%"
	elif move.multiplier > 1: sub = "克制 ×1.5"
	elif move.multiplier < 1: sub = "抵抗 ×0.75"
	var cost_color := GOLD if enabled else QUIET
	if ready and not enabled: cost_color = Color("ffad91")
	caption("%d EP" % move.cost,p+Vector2(58,71),18,cost_color)
	draw_rect(Rect2(p+Vector2(108,61),Vector2(2,22)),Color("547289"))
	caption(sub,p+Vector2(163,71),17,accent)


func _wild_overlay() -> void:
	draw_rect(VIEW,Color("071b34a6"))
	var result := runner.phase == "result"
	if result and state.outcome == "caught":
		var guest: Dictionary = state.teams[1][0]
		var tex := Roster.texture(guest.id)
		panel(Rect2(337,106,606,443),BLUE,GOLD)
		caption("捕获成功",Vector2(640,152),32,GOLD,title_face)
		for d in [-1,1]:
			star(Vector2(640+d*98,151),11,GOLD)
			star(Vector2(640+d*121,149),6,WHITE)
		var size := tex.get_size()*minf(192.0/tex.get_width(),146.0/tex.get_height())
		draw_texture_rect(tex,Rect2(Vector2(640,255)-size/2,size),false)
		caption("%s   ·   %s属性" % [guest.name,guest.element],Vector2(640,348),21,ELEMENT_COLORS[guest.element])
		caption(summary,Vector2(640,386),19,WHITE)
	else:
		panel(Rect2(358,157,564,388),BLUE,GOLD)
		bell(Vector2(640,210),3)
		var title := "对战暂停"
		if result: title = {"escaped":"成功脱离","lost":"队伍已返回海铃镇","won":"野外战斗胜利"}[state.outcome]
		caption(title,Vector2(640,266),34,GOLD,title_face)
		caption(summary if result else "我方行动时，按 C 尝试捕获，按 F 逃跑。",Vector2(640,330),20,WHITE)
	if result and xp_report:
		caption(xp_report,Vector2(640,511),17,TEAL)
	var label := "继续战斗"
	if result: label = "返回海铃镇" if state.outcome == "lost" else "返回草原"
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
		key_hint("Esc", "返回" if state.trial else "回镇", Vector2(727,510))
	else:
		key_hint("Esc", "继续", Vector2(640,534))
