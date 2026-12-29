extends "res://ui/porcelain.gd"
## 探索专用。排序与筛选先在草稿里试选，确认后才改变仓库视图。

signal closed(accepted: bool)

const Collection := preload("../core/collection.gd")
const Journey := preload("../core/journey.gd")
const Growth := preload("../battle/growth.gd")
const Roster := preload("../art/duel/roster.gd")
const Catalog := preload("../art/rare/catalog.gd")
enum Kind { ORGANIZE, RENAME, COMPARE, SEARCH, APPEARANCE }
const APPLY := Rect2(770,553,214,52)
const CANCEL := Rect2(562,553,184,52)
const RESET := Rect2(295,553,196,52)
const SAVE_NAME := Rect2(656,412,213,51)
const CANCEL_NAME := Rect2(411,412,213,51)
const COMPARE_BACK := Rect2(949,59,174,46)
const ROWS := ["排列方式", "排列方向", "等级", "属性", "种族", "进化阶段", "收藏状态",
	"定位", "天赋", "词条", "技能效果", "接力技能", "普通与珍稀"]
const ADVANCED := 7
var kind: Kind
var draft := Collection.new()
var cursor := 0
var choices := {}
var storage: Array
var duplicate_counts := {}
var unit: Dictionary
var other: Dictionary
var edit: LineEdit
var problem := ""
var form := {}
var revealed := false


func organize(source: Array, current: Collection, duplicates := {}) -> void:
	kind = Kind.ORGANIZE
	storage = source
	duplicate_counts = duplicates
	draft.sort_by = current.sort_by
	draft.descending = current.descending
	draft.filters = current.filters.duplicate()
	draft.favorites = current.favorites
	draft.appearance = current.appearance
	draft.query = current.query
	for field in Collection.FIELDS:
		var values := {}
		for member in storage:
			var value: Variant = Collection.value(member,field)
			if field == "effect":
				for effect in value: values[effect] = true
			elif field != "relay" or value != "": values[value] = true
		if current.filters.has(field): values[current.filters[field]] = true
		var keys := values.keys()
		if field in ["id","relay"]:
			keys.sort_custom(func(a,b): return Collection.title(field,a) < Collection.title(field,b))
		else: keys.sort()
		keys.push_front(null)
		choices[field] = keys
	queue_redraw()


func rename_unit(member: Dictionary) -> void:
	kind = Kind.RENAME
	unit = member
	_text_box(member.name,member.get("nickname",""),Journey.NICK_LIMIT)


func search(current: String) -> void:
	kind = Kind.SEARCH
	_text_box("输入原名、家族名或昵称",current,24)


func _text_box(placeholder: String, initial: String, limit: int) -> void:
	edit = LineEdit.new()
	add_child(edit)
	edit.position = Vector2(430,306)
	edit.size = Vector2(420,50)
	edit.max_length = limit
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.placeholder_text = placeholder
	edit.text = initial
	edit.clear_button_enabled = true
	edit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	edit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	edit.add_theme_font_override("font",heavy)
	edit.add_theme_font_size_override("font_size",24)
	edit.add_theme_color_override("font_color",TEXT)
	edit.add_theme_color_override("font_placeholder_color",SUB)
	edit.add_theme_color_override("caret_color",TIDE)
	edit.add_theme_color_override("selection_color",DEEP)
	edit.text_submitted.connect(func(_text): _save_name())
	edit.grab_focus()
	edit.select_all()
	queue_redraw()


func _save_name() -> void:
	if is_queued_for_deletion(): return
	var value := edit.text.strip_edges()
	if kind == Kind.RENAME and not Journey.valid_nickname(value):
		problem = "请使用单行文字，最多 %d 字。" % Journey.NICK_LIMIT
		queue_redraw()
		return
	closed.emit(true)


func compare(a: Dictionary, b: Dictionary) -> void:
	kind = Kind.COMPARE
	unit = a
	other = b
	queue_redraw()


func appearance(member: Dictionary, hunt) -> void:
	kind = Kind.APPEARANCE
	unit = member
	var stage: int = member.get("stage",0)
	form = Catalog.get_form(member.id,stage)
	# 沿用珍稀图鉴逐阶段公开的范围，查看外观不登记发现。
	revealed = member.get("rare",false) or hunt.caught.get(member.id,-1) >= stage \
		or (stage == 0 and hunt.seen.has(member.id))
	queue_redraw()


func _row(i: int) -> Rect2:
	return Rect2(137 if i < ADVANCED else 655,157+54*(i%ADVANCED),488,46)


func _step(direction: int) -> void:
	match cursor:
		0:
			draft.sort_by = posmod(draft.sort_by + direction, Collection.ORDER.size())
			draft.descending = draft.sort_by == 1
		1: draft.descending = not draft.descending
		6: draft.favorites = not draft.favorites
		12: draft.appearance = posmod(draft.appearance + direction, Collection.FORMS.size())
		_:
			var field: String = Collection.FIELDS[cursor-2 if cursor < ADVANCED else cursor-3]
			var keys: Array = choices[field]
			var choice := posmod(keys.find(draft.filters.get(field))+direction, keys.size())
			if choice == 0: draft.filters.erase(field)
			else: draft.filters[field] = keys[choice]
	queue_redraw()


func handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.keycode
		if edit and edit.has_ime_text(): return
		if key == KEY_ESCAPE:
			closed.emit(false)
			return
		if edit:
			if key in [KEY_ENTER,KEY_KP_ENTER]: _save_name()
			return
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or (kind == Kind.COMPARE and key == KEY_C) or (kind == Kind.APPEARANCE and key == KEY_Y):
			closed.emit(true)
			return
		if kind != Kind.ORGANIZE: return
		if key in [KEY_UP,KEY_W]: cursor = posmod(cursor-1,ROWS.size())
		if key in [KEY_DOWN,KEY_S,KEY_TAB]: cursor = (cursor+1)%ROWS.size()
		if key in [KEY_Q,KEY_E]:
			cursor = mini(cursor+ADVANCED,ROWS.size()-1) if cursor < ADVANCED else cursor-ADVANCED
		if key in [KEY_RIGHT,KEY_D]: _step(1)
		if key in [KEY_LEFT,KEY_A]: _step(-1)
		if key == KEY_R: draft.reset()
		queue_redraw()
	if not (event is InputEventMouseButton and event.pressed): return
	var pos: Vector2 = event.position
	if event.button_index != MOUSE_BUTTON_LEFT:
		if kind == Kind.ORGANIZE and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			for i in ROWS.size():
				if _row(i).has_point(pos):
					cursor = i
					_step(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		return
	match kind:
		Kind.RENAME, Kind.SEARCH:
			if SAVE_NAME.has_point(pos): _save_name()
			elif CANCEL_NAME.has_point(pos): closed.emit(false)
		Kind.COMPARE, Kind.APPEARANCE:
			if COMPARE_BACK.has_point(pos): closed.emit(false)
		Kind.ORGANIZE:
			if APPLY.has_point(pos): closed.emit(true)
			elif CANCEL.has_point(pos): closed.emit(false)
			elif RESET.has_point(pos):
				draft.reset()
				queue_redraw()
			else:
				for i in ROWS.size():
					if _row(i).has_point(pos):
						cursor = i
						_step(-1 if pos.x < _row(i).position.x+173 else 1)
						return


func _draw() -> void:
	draw_rect(VIEW,SCRIM)
	match kind:
		Kind.ORGANIZE: _draw_filters()
		Kind.RENAME, Kind.SEARCH:
			shell(Rect2(365,214,550,292))
			var searching := kind == Kind.SEARCH
			caption("搜索仓库" if searching else "为%s取昵称" % unit.name,Vector2(640,263),26,TEXT)
			tile(Rect2(410,301,460,60),true)
			var help := "可搜任一进化阶段的名字，留空清除搜索。" if searching else "最多 %d 字，留空恢复原名" % Journey.NICK_LIMIT
			caption(problem if problem else help,Vector2(640,384),17,RUST if problem else SUB)
			command(CANCEL_NAME,"Esc","取消")
			command(SAVE_NAME,"Enter","搜索" if searching else "保存",true)
		Kind.COMPARE: _draw_comparison()
		Kind.APPEARANCE: _draw_appearance()


func _draw_filters() -> void:
	shell(Rect2(103,49,1074,596))
	caption("整理仓库",Vector2(212,91),26,TEXT)
	var count := 0
	for member in storage:
		if not duplicate_counts.is_empty() and duplicate_counts.get(member.id,0)<2: continue
		if draft.matches(member): count += 1
	caption("↑ ↓ 选项     ← → 切换     Q / E 换列",Vector2(633,91),17,SUB)
	badge(Rect2(945,73,198,36),"符合  %d / %d" % [count,storage.size()],MINT,17)
	caption("排序与基础条件",Vector2(381,132),18,TIDE)
	caption("战术与技能",Vector2(899,132),18,TIDE)
	var values := [Collection.ORDER[draft.sort_by], "倒序" if draft.descending else "正序"]
	for field in Collection.FIELDS:
		var label := Collection.title(field,draft.filters.get(field))
		if field == "id" and draft.filters.has(field):
			var last := Collection.Forms.title(draft.filters.id,2)
			if last != label: label += "  →  "+last
		values.append(label)
	values.insert(6,"仅收藏" if draft.favorites else "全部")
	values.append(Collection.FORMS[draft.appearance])
	for i in ROWS.size():
		var rect := _row(i)
		tile(rect,cursor == i)
		var y := rect.get_center().y
		var x := rect.position.x
		caption(ROWS[i],Vector2(x+67,y),18,TEXT)
		cap(Rect2(x+130,y-15,36,30),"‹",false,21)
		caption(values[i],Vector2(x+301,y),fit_px(values[i],256,18),TIDE)
		cap(Rect2(x+438,y-15,36,30),"›",false,21)
	plaque(Rect2(655,481,488,46),WASH,8)
	caption("按已装备招式和当前接力筛选，未选接力时使用默认招式。",Vector2(899,504),15,SUB)
	command(RESET,"R","全部重置")
	command(CANCEL,"Esc","取消")
	command(APPLY,"Enter","应用",true)


func _draw_appearance() -> void:
	shell(Rect2(119,35,1042,645))
	caption("外观与来历",Vector2(246,82),26,TEXT)
	var title := "%s  ·  %s  ·  Lv.%d" % [Collection.label(unit),unit.name,unit.level] if unit.get("nickname","") else "%s  ·  Lv.%d" % [unit.name,unit.level]
	caption(title,Vector2(640,82),fit_px(title,525,22),TIDE)
	command(COMPARE_BACK,"Esc","返回")
	if form.is_empty():
		caption("暂无同族外观记录",Vector2(640,301),21,SUB)
	else:
		for side in 2:
			var rare := side == 1
			var chosen := rare == bool(unit.get("rare",false))
			var tint := SUN if rare else MINT
			var ink := RUST if rare else TIDE
			var x := 393 + side*494
			tile(Rect2(x-235,123,470,323),chosen,false,PALE)
			var label := "普通形态"
			if rare: label = "珍稀 · " + str(form.title) if revealed else "珍稀形态"
			caption(label,Vector2(x,156),fit_px(label,285,20),ink)
			if chosen: badge(Rect2(x+142,142,74,28),"当前",tint,15,ink)
			var portrait: Texture2D = form.rare if rare else form.normal
			var size := portrait.get_size()
			size *= minf(380.0/size.x,229.0/size.y)
			var at := Vector2(x,304)
			medallion(at,105,tint)
			var color := TEXT if rare and not revealed else Color.WHITE
			draw_texture_rect(portrait,Rect2(at-size/2,size),false,color)
			if rare and not revealed: caption("?",at,46,FOAM)
		var tip := str(form.story) if revealed else "与珍稀伙伴相遇可见初形，捕获并进化后可查看后续形态。"
		caption(tip,Vector2(640,474),fit_px(tip,940,18,regular),SUB,regular)
	divider(161,504,958)
	var record: Dictionary = unit.get("captured",{})
	if record.is_empty():
		var reason := "研究所借用伙伴，没有野外捕获记录。" if unit.get("loan",false) else "这位伙伴没有留下野外捕获记录。"
		caption(reason,Vector2(640,580),19,SUB)
	else:
		var labels := ["捕获地点","捕获日期","捕获等级"]
		var values := [Collection.capture_place(record.zone),record.date,"Lv.%d" % record.level]
		for i in 3:
			var x := 317 + i*323
			plaque(Rect2(x-151,532,302,109),WASH,8)
			caption(labels[i],Vector2(x,561),17,SUB)
			caption(values[i],Vector2(x,606),fit_px(values[i],277,24),TIDE)


func _draw_comparison() -> void:
	shell(Rect2(119,35,1042,645))
	caption("伙伴对比",Vector2(227,82),26,TEXT)
	caption("六维能力与个体值",Vector2(640,82),19,SUB)
	command(COMPARE_BACK,"Esc","返回")
	for side in 2:
		var member := unit if side == 0 else other
		var x := 354 if side == 0 else 926
		var ink := TIDE if side == 0 else RUST
		var tint := MINT if side == 0 else SUN
		var portrait := preload("unit_portrait.gd").texture(member)
		var size := portrait.get_size()
		size *= minf(134.0/size.x,107.0/size.y)
		medallion(Vector2(x-115,174),51,tint)
		draw_texture_rect(portrait,Rect2(Vector2(x-115,174)-size/2,size),false)
		var label := Collection.label(member)
		caption(label,Vector2(x+62,138),fit_px(label,220,24),TEXT)
		caption("%s  ·  Lv.%d" % [member.name,member.level],Vector2(x+62,174),17,SUB)
		badge(Rect2(x-56,193,236,32),member.element+"属性  ·  "+Growth.role_name(member),tint,16,ink)
		for i in 6:
			var y := 269 + i*42
			var best: int = maxi(unit.stats[i],other.stats[i])
			if side == 0: caption(Growth.STAT_NAMES[i],Vector2(640,y),19,TEXT)
			badge(Rect2(x-183,y-16,92,32),"个体  %d" % member.iv[i],tint,16,ink)
			bar(Rect2(x-72,y-6,176,12),float(member.stats[i])/maxi(1,best),SPRING if side == 0 else ACCENT)
			caption(str(member.stats[i]),Vector2(x+149,y),20,ink if member.stats[i] == best else SUB)
		divider(x-183,516,366)
		for i in 2:
			var item: Dictionary = member.talent if i == 0 else member["trait"]
			var y := 548 + i*58
			var enhanced: bool = i == 0 and item.get("enhanced",false)
			var tag := ("天赋+" if enhanced else "天赋") if i == 0 else "词条"
			badge(Rect2(x-181,y-16,66,32),tag,SUN if enhanced else tint,16,RUST if enhanced else ink)
			var text := "%s  ·  %s" % [item.name,item.desc]
			caption(text,Vector2(x+43,y),fit_px(text,277,17),TEXT)
