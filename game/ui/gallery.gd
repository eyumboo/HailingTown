extends "res://ui/station_skin.gd"
## 独立精灵验收厅。只改传入的 marks，试战、持久化和界面切换由上层处理。

signal closed()
signal changed()
signal replay_requested(events: Array)

const Forms := preload("../core/forms.gd")
const Roster := preload("../art/duel/roster.gd")
const REPLAY := Rect2(349,109,177,42)
signal trial_requested(index: int)

const COLUMNS := 10
const COUNT := 50
const ORIGIN := Vector2(29, 82)
const CELL := Vector2(115, 104)
const STRIDE := Vector2(123, 112)
const BACK := Rect2(1081, 13, 170, 47)
const NEXT_FEATURED := Rect2(576, 654, 156, 52)
const NEXT_PENDING := Rect2(740, 654, 174, 52)
const FIRST_BATCH := preload("res://battle/showcase.gd").FEATURED
const VIOLET := Color("63469c")
const LILAC := Color("d4c3ff")
const OPEN := Rect2(922, 654, 178, 52)
const TRIAL := Rect2(1108, 654, 143, 52)
const PREV := Rect2(50, 567, 165, 48)
const NEXT := Rect2(393, 567, 165, 48)
const CARD := Rect2(29, 86, 550, 544)
const INFO := Rect2(598, 86, 653, 544)
const NIGHT := Color("0a2035")
const SLATE := Color("193d56")
const LINE := Color("518397")
const MIST := Color("bcd3df")
const STATUS := ["待验收", "通过", "待改"]
const SEALS := [Color("d4e3ed"), Color("73ebbd"), Color("ff9d82")]
const TYPES := {
	"火": Color("ff976d"), "水": Color("73d9ff"), "木": Color("a6dc77"),
	"雷": Color("f8d256"), "冰": Color("a0eff1"), "风": Color("71debd"),
	"土": Color("e9b385"), "光": Color("ffe898"), "暗": Color("c9acf5"),
	"无": Color("c2c9df"),
}

var selected: int = 0
var detail := false
var viewing := -1
var _entries: Array = []
var _featured: Array[int] = []
var _marks: Dictionary = {}
var _pointer := Vector2(-1, -1)


func _ready() -> void:
	super()
	size = VIEW.size
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(entries: Array, marks: Dictionary, initial: int) -> void:
	_entries = entries
	_marks = marks
	# 只记录图册中标为本轮新稿的格位，顺序就是展厅编号顺序。
	_featured.clear()
	for i in entries.size():
		if entries[i].get("featured", false):
			_featured.append(i)
	selected = clampi(initial, 0, COUNT - 1)
	detail = false
	_pointer = Vector2(-1, -1)
	queue_redraw()


func _cell(i: int) -> Rect2:
	return Rect2(ORIGIN + Vector2(i % COLUMNS, floori(float(i) / COLUMNS)) * STRIDE, CELL)


func _mark_box(state: int) -> Rect2:
	return Rect2(629 + state * 201, 545, 188, 58)


func _status(i: int) -> int:
	var value := int(_marks.get(_entries[i].id, 0))
	return value if value in [1, 2] else 0


func _set_mark(state: int) -> void:
	if state == _status(selected):
		return
	_marks[_entries[selected].id] = state
	queue_redraw()
	changed.emit()


func _step(offset: int) -> void:
	viewing = -1
	selected = posmod(selected + offset, COUNT)
	queue_redraw()


func _next_featured() -> void:
	if _featured.is_empty():
		return
	# 从首批格也能继续按号前进，末尾回到第一份新稿。
	var next := _featured.bsearch(selected, false)
	viewing = -1
	selected = _featured[next % _featured.size()]
	queue_redraw()


func _pending_index() -> int:
	# 两批共用验收状态。缺失的记录与手动重置为 0 都表示待验收。
	for offset in range(1, COUNT + 1):
		var i := (selected + offset) % COUNT
		if _status(i) == 0:
			return i
	return -1


func _next_pending() -> void:
	var i := _pending_index()
	if i >= 0 and i != selected:
		viewing = -1
		selected = i
		queue_redraw()


func _first_batch(i: int) -> bool:
	return not _featured.is_empty() and i not in _featured and _entries[i].id in FIRST_BATCH


func _back() -> void:
	if detail:
		detail = false
		_pointer = Vector2(-1, -1)
		queue_redraw()
	else:
		closed.emit()


func _stage() -> int:
	return viewing if viewing >= 0 else Forms.count_for(_entries[selected].id) - 1


func shown_art() -> String:
	return Forms.art(_entries[selected].id,_stage())


func shown_name() -> String:
	var entry: Dictionary = _entries[selected]
	return Forms.title(entry.id,_stage()) if viewing >= 0 and entry.id in Forms.NAMES else entry.name


func _stage_box(i: int) -> Rect2:
	var total := Forms.count_for(_entries[selected].id)
	return Rect2(304 - 81 * total + 162 * i,436,154,100)


func _replay() -> void:
	var id: String = _entries[selected].id
	var steps := Forms.sequence(id)
	if not steps.is_empty(): replay_requested.emit(steps)


func _open() -> void:
	viewing = -1
	detail = true
	_pointer = Vector2(-1, -1)
	queue_redraw()


func handle(event: InputEvent) -> void:
	if _entries.size() != COUNT or not is_visible_in_tree():
		return
	if event is InputEventMouseMotion:
		_mouse(event.position, false)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT: _mouse(event.position, true)
			MOUSE_BUTTON_RIGHT: _back()
			MOUSE_BUTTON_WHEEL_UP: _step(-1 if detail else -COLUMNS)
			MOUSE_BUTTON_WHEEL_DOWN: _step(1 if detail else COLUMNS)
	elif event is InputEventKey and event.pressed:
		_pointer = Vector2(-1, -1)
		var key: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
		if event.echo and key not in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_A, KEY_D, KEY_W, KEY_S]:
			return
		match key:
			KEY_ESCAPE: _back()
			KEY_LEFT, KEY_A, KEY_PAGEUP: _step(-1)
			KEY_RIGHT, KEY_D, KEY_PAGEDOWN: _step(1)
			KEY_UP, KEY_W: _step(-1 if detail else -COLUMNS)
			KEY_DOWN, KEY_S: _step(1 if detail else COLUMNS)
			KEY_HOME: _step(-selected)
			KEY_END: _step(COUNT - 1 - selected)
			KEY_N: _next_featured()
			KEY_U: _next_pending()
			KEY_0, KEY_KP_0: _set_mark(0)
			KEY_1, KEY_KP_1: _set_mark(1)
			KEY_2, KEY_KP_2: _set_mark(2)
			KEY_TAB:
				if detail:
					viewing = (_stage()+1) % Forms.count_for(_entries[selected].id)
					queue_redraw()
			KEY_R:
				if detail: _replay()
			KEY_T: trial_requested.emit(selected)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if detail:
					trial_requested.emit(selected)
				else:
					_open()


func _mouse(pos: Vector2, click: bool) -> void:
	_pointer = pos
	queue_redraw()
	if BACK.has_point(pos):
		if click: _back()
	elif TRIAL.has_point(pos):
		if click: trial_requested.emit(selected)
	elif not _featured.is_empty() and NEXT_FEATURED.has_point(pos):
		if click: _next_featured()
	elif NEXT_PENDING.has_point(pos):
		if click: _next_pending()
	elif detail:
		if not click: return
		for i in Forms.count_for(_entries[selected].id):
			if _stage_box(i).has_point(pos):
				viewing = i
				return
		if REPLAY.has_point(pos):
			_replay()
		elif PREV.has_point(pos):
			_step(-1)
		elif NEXT.has_point(pos):
			_step(1)
		else:
			for state in STATUS.size():
				if _mark_box(state).has_point(pos):
					_set_mark(state)
					return
	elif OPEN.has_point(pos):
		if click: _open()
	else:
		for i in COUNT:
			if _cell(i).has_point(pos):
				selected = i
				if click: _open()
				return


func _draw() -> void:
	draw_rect(VIEW, NIGHT)
	if _entries.size() != COUNT:
		return
	_header()
	if detail:
		_detail()
	else:
		for i in COUNT:
			_tile(i)
	_footer()


func _header() -> void:
	draw_rect(Rect2(0, 0, 1280, 71), BLUE)
	draw_rect(Rect2(0, 69, 1280, 2), BRASS)
	draw_rect(Rect2(0, 68, 1280, 1), GOLD)
	diamond(Vector2(52, 35), 29, LINE)
	diamond(Vector2(52, 35), 26, INK)
	bell(Vector2(52, 35), 2)
	_text("精灵验收厅", Vector2(95, 35), 230, 32, PAPER, title_face)
	var ordinal := _featured.find(selected)
	if ordinal >= 0:
		plaque(Rect2(271, 18, 129, 34), VIOLET, 7)
		star(Vector2(287, 35), 6, LILAC)
		caption("新稿 %d/%d" % [ordinal + 1, _featured.size()], Vector2(346, 35), 17, WHITE)
	elif _first_batch(selected):
		plaque(Rect2(271, 18, 129, 34), INK, 7)
		star(Vector2(287, 35), 6, GOLD)
		caption("首批精灵", Vector2(346, 35), 17, GOLD)
	var totals := [0, 0, 0]
	for i in COUNT:
		totals[_status(i)] += 1
	for i in STATUS.size():
		var x := 428 + i * 188
		_seal(Vector2(x, 35), i)
		_text(STATUS[i], Vector2(x + 22, 35), 78, 19, SEALS[i])
		caption("%02d" % totals[i], Vector2(x + 117, 35), 23, WHITE)
		if i < 2:
			draw_rect(Rect2(x + 155, 22, 1, 26), LINE)
	if not detail:
		key_hint("0/1/2", "标记", Vector2(1008, 35), MIST)
	_button(BACK, "Esc", "回到总览" if detail else "返回")


func _footer() -> void:
	draw_rect(Rect2(0, 645, 1280, 75), BLUE)
	draw_rect(Rect2(0, 645, 1280, 2), LINE)
	if not _featured.is_empty():
		var hover := NEXT_FEATURED.has_point(_pointer)
		panel(NEXT_FEATURED, VIOLET if hover else Color("44346f"), WHITE if hover else LILAC, false)
		key_hint("N", "下一个新稿", NEXT_FEATURED.get_center())
	var pending := _pending_index()
	if pending == -1 or pending == selected:
		panel(NEXT_PENDING, SLATE, LINE, false)
		caption("全部已标记" if pending == -1 else "仅当前待验收", NEXT_PENDING.get_center(), 18, MIST)
	else:
		var hover := NEXT_PENDING.has_point(_pointer)
		panel(NEXT_PENDING, SEA if hover else INK, WHITE if hover else TEAL, false)
		key_hint("U", "下一个待验收", NEXT_PENDING.get_center())
	if detail:
		key_hint("← →", "切换精灵", Vector2(103, 680))
		key_hint("0 / 1 / 2", "验收标记", Vector2(324, 680))
		_text("试战不影响冒险存档", Vector2(930, 680), 164, 18, MIST, regular)
	else:
		var entry: Dictionary = _entries[selected]
		var state := _status(selected)
		diamond(Vector2(51, 682), 23, TYPES.get(entry.element, PAPER))
		caption(entry.element, Vector2(51, 682), 18, INK)
		_text("%02d  %s" % [selected + 1, entry.name], Vector2(90, 681), 184, 22, WHITE)
		_seal(Vector2(302, 681), state)
		_text(STATUS[state], Vector2(322, 681), 80, 18, SEALS[state])
		key_hint("WASD", "选择", Vector2(478, 681))
		_button(OPEN, "Enter", "查看详情", true)
	_button(TRIAL, "T", "试战", detail)


func _tile(i: int) -> void:
	var entry: Dictionary = _entries[i]
	var box := _cell(i)
	var p := box.position
	var focus := i == selected
	var color: Color = TYPES.get(entry.element, PAPER)
	var tint := Color("fff4d9").lerp(color, 0.26)
	if focus:
		plaque(box.grow(3), GOLD, 10)
		plaque(box.grow(1), WHITE, 9)
	plaque(box, GOLD if focus else LINE, 8)
	plaque(box.grow(-1), GOLD if focus else SLATE, 7)
	# 画面和名签分开，四角预留编号与验收章，不裁掉羽冠或长尾。
	plaque(Rect2(p + Vector2(2, 2), Vector2(111, 76)), tint, 6)
	draw_rect(Rect2(p + Vector2(2, 70), Vector2(111, 9)), tint)
	draw_rect(Rect2(p + Vector2(2, 76), Vector2(111, 3)), color)
	_portrait(entry, Rect2(p + Vector2(22, 5), Vector2(71, 69)))
	caption("%02d" % (i + 1), p + Vector2(13, 14), 14, INK)
	if _first_batch(i):
		# 仅五只首批精灵带侧签，右上角的章只表达用户验收状态。
		plaque(Rect2(p + Vector2(4, 28), Vector2(17, 36)), INK, 4)
		caption("首", p + Vector2(12, 39), 13, GOLD)
		caption("批", p + Vector2(12, 54), 13, GOLD)
	_seal(p + Vector2(103, 14), _status(i), true)
	_centered(entry.name, p + Vector2(57, 91), 103, 17, INK if focus else WHITE)


func _detail() -> void:
	var entry: Dictionary = _entries[selected]
	var color: Color = TYPES.get(entry.element, PAPER)
	_showcase(entry, color)
	panel(INFO, BLUE, LINE, false)
	_text(shown_name(), Vector2(630, 137), 423, 38, GOLD, title_face)
	plaque(Rect2(1087, 116, 130, 42), color, 8)
	caption("%s属性" % entry.element, Vector2(1152, 137), 20, INK)
	_divider(181)
	_text("意象", Vector2(630, 219), 68, 20, TEAL)
	_paragraph(entry.theme, Rect2(708, 205, 504, 49), 21, WHITE, heavy)
	_paragraph(entry.lore, Rect2(630, 260, 588, 89), 20, PAPER, regular)
	_divider(360)
	_text("专属技能", Vector2(630, 397), 96, 20, TEAL)
	_text(entry.skill, Vector2(734, 396), 479, 25, WHITE)
	_paragraph(entry.effect, Rect2(630, 423, 588, 76), 19, PAPER, regular)
	_text("验收状态", Vector2(630, 518), 108, 18, MIST)
	draw_rect(Rect2(733, 518, 483, 1), LINE)
	for i in STATUS.size():
		var chosen := i == _status(selected)
		var r := _mark_box(i)
		var accent: Color = SEALS[i]
		panel(r, accent if chosen else INK, WHITE if r.has_point(_pointer) else (accent if chosen else LINE), false)
		var label := INK if chosen else WHITE
		plaque(Rect2(r.position + Vector2(18, 14), Vector2(30, 30)), label, 5)
		caption(str(i), r.position + Vector2(33, 29), 17, accent if chosen else INK)
		caption(STATUS[i], r.position + Vector2(102, 29), 21, label)
		if chosen:
			diamond(r.position + Vector2(162, 29), 6, INK)


func _showcase(entry: Dictionary, color: Color) -> void:
	panel(CARD, BLUE, GOLD, false)
	var window := Rect2(39, 96, 530, 456)
	var tint := PAPER.lerp(color, 0.28)
	plaque(window, tint, 10)
	# 嵌金画框、双色底座和稀疏星芒。中心留给精灵的完整轮廓。
	for dx in [-1, 1]:
		for dy in [-1, 1]:
			var corner := window.get_center() + Vector2(dx * 242, dy * 205)
			draw_rect(Rect2(corner + Vector2(-maxi(0, dx * 38), 0), Vector2(38, 3)), BRASS)
			draw_rect(Rect2(corner + Vector2(0, -maxi(0, dy * 38)), Vector2(3, 38)), BRASS)
			diamond(corner + Vector2(-dx * 11, -dy * 11), 5, BRASS)
		star(Vector2(304 + dx * 217, 272 + dx * 46), 11, Color("fffcf0"))
		star(Vector2(304 + dx * 198, 287 + dx * 46), 5, BRASS)
		star(Vector2(304 + dx * 206, 406 + dx * 34), 7, WHITE)
	if entry.id in Forms.NAMES:
		var in_world: bool = entry.id in Forms.IN_FIELD
		caption("野外可捕获" if in_world else "验收厅限定",Vector2(156,130),19,INK)
		_button(REPLAY,"R","进化回放")
		_portrait({"id":shown_art(),"texture":Roster.texture(shown_art())}, Rect2(66,155,476,244))
		caption("Tab 切换形态    ·    试招沿用家族专属技",Vector2(304,416),16,INK)
		for i in Forms.count_for(entry.id):
			var box := _stage_box(i)
			var chosen := i == _stage()
			panel(box, GOLD if chosen else (SEA if box.has_point(_pointer) else SLATE), INK, false)
			_portrait({"id":Forms.art(entry.id,i),"texture":Roster.texture(Forms.art(entry.id,i))}, Rect2(box.position+Vector2(26,5),Vector2(102,65)))
			_centered(Forms.title(entry.id,i),box.position+Vector2(77,82),138,19,INK if chosen else WHITE)
	else:
		_portrait(entry, Rect2(88, 132, 432, 365))
	_button(PREV, "←", "上一只")
	_button(NEXT, "→", "下一只")
	caption("%02d  /  50" % (selected + 1), Vector2(304, 591), 23, GOLD)


func _portrait_rect(size_px: Vector2, box: Rect2) -> Rect2:
	var fitted := (size_px * minf(box.size.x / size_px.x, box.size.y / size_px.y)).round()
	return Rect2((box.get_center() - fitted / 2).round(), fitted)


func _portrait(entry: Dictionary, box: Rect2) -> void:
	var art := entry.texture as Texture2D
	if not art or art.get_width() <= 0 or art.get_height() <= 0:
		diamond(box.get_center(), 10, LINE)
		return
	var dest := _portrait_rect(art.get_size(), box)
	if detail and box.size.y > 120:
		# 矮宽或细长的图都以实际轮廓下缘为基准，底座不悬空。
		var base_y := dest.end.y - 3
		var radius := clampf(dest.size.x * 0.44, 95, 177)
		for row in range(-6, 7):
			var half := roundf(radius * sqrt(1.0 - row * row / 48.0))
			var shade := Color("1f3d5721") if row < 5 else Color("9f5d2440")
			draw_rect(Rect2(box.get_center().x - half, base_y + row * 2, half * 2, 2), shade)
	draw_texture_rect(art, dest, false)


func _seal(center: Vector2, state: int, small := false) -> void:
	if state == 0:
		var ink := Color("607687") if small else SEALS[0]
		diamond(center, 7 if small else 9, ink)
		diamond(center, 4 if small else 6, PAPER if small else BLUE)
		return
	diamond(center, 10 if small else 13, INK)
	diamond(center, 8 if small else 11, SEALS[state])
	if state == 1:
		for i in 4:
			draw_rect(Rect2(center + Vector2(i - 5, i - 1), Vector2(3, 3)), INK)
		for i in 6:
			draw_rect(Rect2(center + Vector2(i - 2, 2 - i), Vector2(3, 3)), INK)
	else:
		draw_rect(Rect2(center + Vector2(-1, -5), Vector2(3, 6)), INK)
		draw_rect(Rect2(center + Vector2(-1, 3), Vector2(3, 3)), INK)


func _button(r: Rect2, key: String, label: String, primary := false) -> void:
	var hover := r.has_point(_pointer)
	var fill := GOLD if primary else (SEA if hover else INK)
	panel(r, fill, WHITE if hover else (GOLD if primary else LINE), false)
	var key_width := maxf(31, heavy.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 15)
	var line_width := regular.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var start := r.get_center().x - (key_width + 10 + line_width) / 2
	var ink := INK if primary else WHITE
	plaque(Rect2(start, r.get_center().y - 14, key_width, 28), ink, 5)
	caption(key, Vector2(start + key_width / 2, r.get_center().y), 16, fill)
	caption(label, Vector2(start + key_width + 10 + line_width / 2, r.get_center().y), 18, ink)


func _divider(y: float) -> void:
	draw_rect(Rect2(631, y, 584, 1), LINE)
	diamond(Vector2(631, y), 4, GOLD)
	diamond(Vector2(1215, y), 4, GOLD)


func _text(value: String, left: Vector2, width: float, px: int, ink: Color, face: Font = null) -> void:
	if not face: face = heavy
	var size_px := _fit(value, width, px, face)
	var extent := face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px)
	caption(value, left + Vector2(extent.x / 2, 0), size_px, ink, face)


func _centered(value: String, center: Vector2, width: float, px: int, ink: Color) -> void:
	caption(value, center, _fit(value, width, px, heavy), ink)


func _fit(value: String, width: float, px: int, face: Font) -> int:
	while px > 10 and face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	return px


func _paragraph(value: String, box: Rect2, px: int, ink: Color, face: Font) -> void:
	var paragraph := _flow(value, box.size, px, face)
	paragraph.draw(get_canvas_item(), box.position, ink)


func _flow(value: String, bounds: Vector2, px: int, face: Font) -> TextParagraph:
	var paragraph := TextParagraph.new()
	paragraph.width = bounds.x
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	for font_size in range(px, 12, -1):
		paragraph.clear()
		paragraph.add_string(value, face, font_size)
		if paragraph.get_size().y <= bounds.y:
			return paragraph
	paragraph.max_lines_visible = maxi(1, floori(bounds.y / face.get_height(13)))
	paragraph.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return paragraph
