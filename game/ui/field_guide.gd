extends "res://ui/porcelain.gd"
## 普通条目只读当前旅行记录。珍稀页仅在玩家登记或暂停寻踪时写入旅行档。

signal closed
signal locate(id: String)
signal celebrate

const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Duel = preload("res://battle/duel.gd")
const Roster = preload("res://art/duel/roster.gd")
const Forms = preload("res://core/forms.gd")
const Ecology = preload("res://ui/ecology.gd")
const Habits = preload("res://world/habits.gd")
const Habitats = preload("res://core/habitats.gd")
const Routes := preload("guide_route.gd")
const Residents = Routes.Residents
const Jobs = preload("res://core/commissions.gd")
const Filters := preload("guide_filters.gd")
const Powers := preload("guide_powers.gd")
const Atlas := Routes.Atlas
const TrainingCard := preload("training_card.gd")
const HuntBook := preload("hunt_book.gd")
const NESTS := Routes.NESTS
const REGIONS := Habitats.ZONES
const MILESTONES := Jobs.MILESTONES
const TYPES := ["火", "水", "木", "雷", "冰", "风", "土", "光", "暗", "无"]
const COLORS := {
	"火":"ff986d", "水":"80d8ff", "木":"aadb77", "雷":"ffda65", "冰":"afeffc",
	"风":"73e6c4", "土":"eda971", "光":"fff1a8", "暗":"c1b1fc", "无":"d6e1dc",
}
const HINTS := Ecology.HINTS
# 编号模式保留最初四页。地区模式按主栖息地分组，两个目录始终共用图鉴编号。
const STARTS := [0, 6, 11, 16, 21, 27, 33, 38, 43, 48, 53, 58, 63, 68, 73, 78, 83, 88, 94, 100, 105, 110, 114]
const PREV := Rect2(48, 114, 60, 42)
const NEXT := Rect2(304, 114, 60, 42)
const BOOK := Rect2(419, 23, 89, 48)
const REGIONAL := Rect2(514, 23, 114, 48)
const FILTER := Rect2(634, 23, 96, 48)
const PROGRESS := Rect2(736, 23, 102, 48)
const TABLE := Rect2(844, 23, 111, 48)
const HUNT := Rect2(961, 23, 140, 48)
const BACK := Rect2(1107, 23, 129, 48)
const INFO := Rect2(625, 663, 157, 40)
const MAP := Rect2(794, 663, 158, 40)
const OPEN := Rect2(641, 573, 161, 48)
const NEXT_WILD := Rect2(640, 115, 162, 41)
const CHAIN := Rect2(778,315,132,36)
const TRAINING := Rect2(505,124,137,35)
const COLUMNS := 12
const GRID := Vector2(128, 184)
const STEP := Vector2(69, 44)
var seen := {}
var owned := {}
var index := 0
var page := 0
var stage := 0
var skill := 0
var skills: Array = []
var unit: Dictionary = {}
var chart := false
var attack := 0
var defense := 2
var zone := "town"
var regional := false
var progress := false
var cursor := 0
var notes := false
var chain := false
var filters: Array = Filters.ALL.duplicate()
var region_filter := ""
var ultimate_filter := ""
var levels := {}
var filter_panel: Filters
var training_card: TrainingCard
var hunt_book: HuntBook
var destination := ""
var _sightings := {}
var _loans := {}
var _adopted: Array = []
var _grove_open := false
var _pages := []
var _pointer := Vector2(-1, -1)
var _region_map: Texture2D
var _trip


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func browse(journey) -> void:
	# 借用个体只增加已见。正式获得的同族由旅行档去重，含仓库和已收养的伙伴。
	_trip = journey
	if hunt_book: _close_hunt()
	if training_card: _close_training()
	zone = journey.zone
	levels = Powers.levels([journey.party,journey.storage])
	_loans = {}
	for group in [journey.party, journey.storage]:
		for member in group:
			if member.get("loan",false): _loans[member.id] = true
	_adopted = journey.LOAN_IDS if journey.marks.has("adopted") else []
	_grove_open = journey.marks.has("rune3")
	_sightings = {}
	for room in Jobs.RARE:
		if not journey.marks.has("found_"+room): continue
		var state := "已完成" if journey.marks.has(room+"_wild") else "可探访"
		_sightings[Jobs.RARE[room]] = "%s奇遇  ·  %s" % [Jobs.ROOMS[room],state]
	var collection: Dictionary = journey.collection()
	owned = {}
	seen = {}
	for id in Species.WILD:
		if collection.has(id): owned[id] = true
		if owned.has(id) or _loans.has(id) or journey.seen.get(id,false): seen[id] = true
	chart = false
	progress = false
	notes = false
	chain = false
	filters = Filters.ALL.duplicate()
	region_filter = ""
	ultimate_filter = ""
	if filter_panel: _finish_filter(false)
	_order(false)
	_pointer = Vector2(-1,-1)
	var first := 0
	for i in Species.WILD.size():
		if seen.has(Species.WILD[i]):
			first = i
			break
	_select(first)


func _order(by_region: bool) -> void:
	regional = by_region
	_pages = []
	if regional:
		var groups := {}
		for id in Habitats.DATA:
			if not Filters.matches(id,seen,filters,region_filter,ultimate_filter,levels): continue
			var spot := Habitats.spot_in(id,_catalog_region(id))
			if not groups.has(spot): groups[spot] = []
			groups[spot].append(Species.WILD.find(id))
		for group in groups.values():
			for i in range(0,group.size(),6): _pages.append(group.slice(i,i+6))
	elif not _filtered():
		for i in STARTS.size():
			var end: int = STARTS[i+1] if i+1 < STARTS.size() else Species.WILD.size()
			_pages.append(range(STARTS[i],end))
	else:
		var entries := []
		for i in Species.WILD.size():
			if Filters.matches(Species.WILD[i],seen,filters,region_filter,ultimate_filter,levels): entries.append(i)
		for i in range(0,entries.size(),6): _pages.append(entries.slice(i,i+6))
	if not _update_page(): _select(_pages[0][0])


func _filtered() -> bool:
	return filters != Filters.ALL or not region_filter.is_empty() or not ultimate_filter.is_empty()


func _catalog_region(id:String) -> String:
	return region_filter if region_filter in Habitats.zones(id) else Habitats.zone(id)


func _update_page() -> bool:
	for i in _pages.size():
		if index in _pages[i]:
			page = i
			return true
	return false


func _filter() -> void:
	filter_panel = Filters.new()
	add_child(filter_panel)
	filter_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	filter_panel.closed.connect(_finish_filter)
	filter_panel.setup(seen,filters,TYPES,COLORS,region_filter,ultimate_filter,levels)
	queue_redraw()


func _open_hunt() -> void:
	hunt_book = HuntBook.new()
	add_child(hunt_book)
	hunt_book.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hunt_book.closed.connect(_close_hunt)
	hunt_book.celebrate.connect(celebrate.emit)
	if locate.has_connections(): hunt_book.locate.connect(locate.emit)
	hunt_book.browse(_trip,Species.WILD[cursor] if progress else unit.id)
	queue_redraw()


func _close_hunt() -> void:
	hunt_book.hide()
	hunt_book.queue_free()
	hunt_book = null
	queue_redraw()


func _training() -> void:
	if skills.is_empty() or chart or progress or training_card: return
	training_card=TrainingCard.new()
	add_child(training_card)
	training_card.closed.connect(_close_training)
	training_card.open(unit,true)
	queue_redraw()


func _close_training() -> void:
	training_card.hide()
	training_card.queue_free()
	training_card=null
	queue_redraw()


func _finish_filter(apply: bool) -> void:
	if apply:
		filters = filter_panel.values.duplicate()
		region_filter = filter_panel.region
		ultimate_filter = filter_panel.ultimate
		destination = ""
		chart = false
		progress = false
		_order(regional)
	filter_panel.hide()
	filter_panel.queue_free()
	filter_panel = null
	queue_redraw()


func _select(i: int) -> void:
	index = posmod(i, Species.WILD.size())
	if not _update_page():
		# 里程碑展示全图鉴，查阅筛选范围外的家族时恢复原目录。
		filters = Filters.ALL.duplicate()
		region_filter = ""
		ultimate_filter = ""
		_order(regional)
	unit = Species.make(Species.WILD[index])
	destination = ""
	stage = 0
	skills = []
	skill = 0
	if seen.has(unit.id):
		# 固定样本避免翻页时抽取新的个体值、消耗旅行中的随机序列。
		unit.iv = [0, 0, 0, 0, 0, 0]
		unit["trait"] = {"name":"强力"}
		Growth.ensure(unit)
		skills = Growth.skills(unit)
		skill = Growth.SIGNATURE_INDEX
	else: chain = false
	queue_redraw()


func _page_size() -> int:
	return _pages[page].size()


func _turn(direction: int) -> void:
	if chart: return
	_select(_pages[posmod(page + direction, _pages.size())][0])


func _show_form(i: int) -> void:
	if chart or skills.is_empty(): return
	stage = posmod(i, Forms.count_for(unit.id))
	unit.stage = stage
	Growth.ensure(unit)
	skills = Growth.skills(unit)
	queue_redraw()


func _show_chart(value: bool) -> void:
	progress = false
	if value == chart: return
	chart = value
	if value and not skills.is_empty():
		attack = TYPES.find(skills[skill].element)
		defense = TYPES.find(unit.element)
		for i in TYPES.size():
			if Duel.multiplier(TYPES[attack], TYPES[i]) > 1.0:
				defense = i
				break
	queue_redraw()


func _shelf(by_region: bool) -> void:
	chart = false
	progress = false
	if regional != by_region: _order(by_region)
	queue_redraw()


func _progress() -> void:
	chart = false
	progress = not progress
	cursor = index
	queue_redraw()


func _open_entry(i: int) -> void:
	progress = false
	_select(i)


func _next_missing() -> void:
	if owned.size()==Species.WILD.size(): return
	for i in Species.WILD.size():
		cursor = (cursor + 1) % Species.WILD.size()
		if not owned.has(Species.WILD[cursor]): break
	queue_redraw()


func _habitats(id: String) -> Array[String]:
	var places: Array[String] = []
	for area in Habitats.zones(id):
		places.append(Habitats.PARENT.get(area,area))
	return places


func _local_area(id:String) -> String:
	var areas:=Habitats.zones(id)
	if destination in areas: return destination
	if region_filter in areas: return region_filter
	if zone in areas: return zone
	return Habitats.zone(id)


func _alternate() -> void:
	if chart or progress: return
	var places:=_habitats(unit.id)
	if places.size()==2: _find(places[1] if _local_area(unit.id)==places[0] else places[0])


func _find(path := "") -> void:
	if chart or progress: return
	if unit.id in Habitats.TALES:
		locate.emit(unit.id)
		return
	var places := _habitats(unit.id)
	if path.is_empty():
		if not destination.is_empty():
			destination = ""
			queue_redraw()
			return
		# 隐藏区的定位目标是父区入口，向地图层传递原物种 ID。
		path = region_filter if region_filter in places else (zone if zone in places else places.front())
	if path not in places: return
	if path == zone and not locate.get_connections().is_empty():
		locate.emit(unit.id)
		return
	destination = path
	_region_map = Routes.sheet(path)
	queue_redraw()


func _toggle_notes() -> void:
	if skills.is_empty(): return
	notes = not notes or not destination.is_empty()
	chain = false
	destination = ""
	queue_redraw()


func _toggle_chain() -> void:
	if skills.is_empty(): return
	chain = not chain or not destination.is_empty()
	notes = false
	destination = ""
	queue_redraw()


func _base_stats() -> Array:
	# 统一使用 Lv.1、零个体值和零加点的样本。扣除占位词条，保留该族固定天赋。
	var stats: Array = unit.stats.duplicate()
	var bonus: Array = Growth.TRAITS[unit["trait"].name]
	if bonus[0] >= 0: stats[bonus[0]] -= bonus[1]
	return stats


func _card(i: int) -> Rect2:
	var spacing := mini(100,floori(406.0 / _page_size()))
	return Rect2(48, 165 + i * spacing, 316, spacing - 5)


func _form_box(i: int) -> Rect2:
	var width := floori(450.0 / Forms.count_for(unit.id))
	return Rect2(778 + i * width, 356, width - 8, 63)


func _chain_card(i: int) -> Rect2:
	var width := 840.0/Forms.count_for(unit.id)
	return Rect2(410+width*i,435,width-24,189)


func _chip(i: int) -> Rect2:
	return Rect2(410 + (i % 2) * 240, 435 + floori(i / 2.0) * 38, 234, 34)


func _habitat_box(i: int) -> Rect2:
	var width := 450.0 / _habitats(unit.id).size()
	return Rect2(778 + i * width,276,width-6,34)


func _stamp(i: int) -> Rect2:
	return Rect2(52 + (i % COLUMNS)*63, 163 + floori(float(i)/COLUMNS)*40, 60, 37)


func _cell(row: int, col: int) -> Rect2:
	return Rect2(GRID + Vector2(col, row) * STEP, STEP - Vector2(4, 4))


func _point(at: Vector2) -> void:
	var pos := ((at - GRID) / STEP).floor()
	if pos.x < -1 or pos.y < -1 or pos.x >= TYPES.size() or pos.y >= TYPES.size(): return
	if pos.y >= 0: attack = int(pos.y)
	if pos.x >= 0: defense = int(pos.x)
	queue_redraw()


func _navigate(vertical: int, horizontal: int) -> void:
	if progress:
		# 上下沿本列回绕，兼容未满的尾行。
		if vertical:
			var col := cursor % COLUMNS
			var rows := ceili(float(Species.WILD.size()-col)/COLUMNS)
			cursor = col + COLUMNS*posmod(floori(float(cursor)/COLUMNS) + vertical,rows)
		else: cursor = posmod(cursor + horizontal,Species.WILD.size())
	elif chart:
		attack = posmod(attack + vertical, TYPES.size())
		defense = posmod(defense + horizontal, TYPES.size())
	elif vertical != 0:
		var row: int = _pages[page].find(index) + vertical
		if row < 0: _select(_pages[page-1].back())
		elif row >= _page_size(): _turn(1)
		else: _select(_pages[page][row])
	elif not destination.is_empty() and _habitats(unit.id).size()>1:
		_alternate()
	elif chain and destination.is_empty():
		_show_form(stage+horizontal)
	elif not skills.is_empty():
		skill = posmod(skill + horizontal, skills.size())
		notes = false
		chain = false
		destination = ""
	queue_redraw()


func handle_input(event: InputEvent) -> void:
	if unit.is_empty(): return
	if hunt_book:
		hunt_book.handle_input(event)
		return
	if training_card:
		training_card.handle(event)
		return
	if filter_panel:
		filter_panel.handle_input(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.keycode if event.keycode else event.physical_keycode
		match key:
			KEY_F, KEY_ESCAPE, KEY_BACKSPACE: closed.emit()
			KEY_H: _open_hunt()
			KEY_TAB: _show_chart(not chart)
			KEY_ENTER, KEY_KP_ENTER:
				if progress: _open_entry(cursor)
				else: _show_chart(not chart)
			KEY_B: _shelf(not regional)
			KEY_G: _filter()
			KEY_C: _progress()
			KEY_UP, KEY_W: _navigate(-1, 0)
			KEY_DOWN, KEY_S: _navigate(1, 0)
			KEY_LEFT, KEY_A: _navigate(0, -1)
			KEY_RIGHT, KEY_D: _navigate(0, 1)
			_:
				if progress:
					if key == KEY_N: _next_missing()
				elif not chart:
					match key:
						KEY_Q, KEY_PAGEUP: _turn(-1)
						KEY_E, KEY_PAGEDOWN: _turn(1)
						KEY_R: _show_form(stage + 1)
						KEY_V: _toggle_chain()
						KEY_U: _training()
						KEY_I: _toggle_notes()
						KEY_M: _find()
						KEY_X: _alternate()
						_:
							if KEY_1 <= key and key < KEY_1 + _page_size():
								_select(_pages[page][key - KEY_1])
	elif event is InputEventMouseMotion:
		_pointer = event.position
		if chart: _point(_pointer)
		else: queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_RIGHT: closed.emit()
			MOUSE_BUTTON_WHEEL_UP: _navigate(-1, 0)
			MOUSE_BUTTON_WHEEL_DOWN: _navigate(1, 0)
			MOUSE_BUTTON_LEFT: _click(event.position)


func _click(at: Vector2) -> void:
	if BACK.has_point(at): closed.emit()
	elif HUNT.has_point(at): _open_hunt()
	elif BOOK.has_point(at): _shelf(false)
	elif REGIONAL.has_point(at): _shelf(true)
	elif FILTER.has_point(at): _filter()
	elif PROGRESS.has_point(at): _progress()
	elif TABLE.has_point(at): _show_chart(true)
	elif chart: _point(at)
	elif progress:
		if NEXT_WILD.has_point(at): _next_missing()
		elif OPEN.has_point(at): _open_entry(cursor)
		else:
			for i in Species.WILD.size():
				if _stamp(i).has_point(at):
					_open_entry(i)
					return
	elif PREV.has_point(at): _turn(-1)
	elif NEXT.has_point(at): _turn(1)
	elif INFO.has_point(at):
		if skills.is_empty(): _progress()
		else: _toggle_notes()
	elif MAP.has_point(at): _find()
	elif CHAIN.has_point(at): _toggle_chain()
	elif TRAINING.has_point(at): _training()
	else:
		for i in _page_size():
			if _card(i).has_point(at):
				_select(_pages[page][i])
				return
		var places := _habitats(unit.id)
		for i in places.size():
			if _habitat_box(i).has_point(at):
				_find(places[i])
				return
		for i in Forms.count_for(unit.id):
			if _form_box(i).has_point(at): _show_form(i)
		if chain and destination.is_empty():
			for i in Forms.count_for(unit.id):
				if _chain_card(i).has_point(at): _show_form(i)
		elif not notes and destination.is_empty():
			for i in skills.size():
				if _chip(i).has_point(at):
					skill = i
					queue_redraw()
					return


func _draw() -> void:
	if filter_panel or training_card or hunt_book: return
	wash()
	shell(Rect2(24,10,1232,77))
	bell(Vector2(58,47),2)
	caption("冒险图鉴",Vector2(142,46),28,TEXT,title_face)
	badge(Rect2(209,27,99,40),"已见  %d / %d" % [seen.size(), Species.WILD.size()],GLASS,16)
	badge(Rect2(314,27,99,40),"已获  %d / %d" % [owned.size(), Species.WILD.size()],MINT,16)
	tab_key(BOOK, "编号名录", not (chart or progress or regional), 18)
	tab_key(REGIONAL, "B  按栖息地", regional and not (chart or progress), 18)
	tab_key(FILTER,"G 已筛选" if _filtered() else "G 筛选",_filtered(),18)
	tab_key(PROGRESS, "C  里程碑", progress, 18)
	tab_key(TABLE, "属性克制表", chart, 18)
	command(HUNT,"H","珍稀图鉴",true,HUNT.has_point(_pointer),17)
	command(BACK,"F","返回冒险",false,BACK.has_point(_pointer),17)
	if unit.is_empty(): return
	shell(Rect2(34,658,1212,52))
	if chart:
		_draw_chart()
		hint("↑ ↓", "选招式属性", Vector2(163, 684))
		hint("← →", "选目标属性", Vector2(462, 684))
		hint("Tab", "返回图鉴", Vector2(769, 684), true)
	elif progress:
		_draw_progress()
		hint("↑ ↓ ← →", "选择", Vector2(142,684))
		if owned.size() < Species.WILD.size(): hint("N", "找未收集", Vector2(375,684))
		else: caption("已全部收集",Vector2(375,684),18,TIDE)
		hint("Enter", "查看条目", Vector2(610,684), true)
		hint("C", "返回图鉴", Vector2(867,684))
	else:
		_draw_book()
		_draw_keys()
	hint("Esc", "返回", Vector2(1174, 684))


func _draw_keys() -> void:
	hint("Q E", "换地貌" if regional else "翻页", Vector2(112,684))
	hint("↑ ↓", "选精灵", Vector2(253,684))
	if not skills.is_empty():
		hint("R", "看形态", Vector2(397,684))
		var action := "选形态" if chain and destination.is_empty() else "切技能"
		if not destination.is_empty() and _habitats(unit.id).size()>1: action="换地点"
		hint("← →",action,Vector2(546,684))
		var show_notes := notes and destination.is_empty()
		command(INFO,"I","技能表" if show_notes else "生态与六维",true,INFO.has_point(_pointer))
	else:
		hint("B", "按编号浏览" if regional else "按栖息地浏览", Vector2(468,684))
		command(INFO,"C","收集进度",false,INFO.has_point(_pointer))
	var local:bool = zone in _habitats(unit.id) and (region_filter in Filters.WORLDS or region_filter=="" or Habitats.PARENT.get(region_filter,region_filter)==zone)
	var label := "收起路线" if not destination.is_empty() else ("地图定位" if local else "查栖息地")
	command(MAP,"M",label,skills.is_empty(),MAP.has_point(_pointer))
	if _habitats(unit.id).size()>1: hint("X","换地点",Vector2(1039,684))
	else: hint("Tab","查克制",Vector2(1039,684))


func _draw_book() -> void:
	shell(Rect2(34, 98, 344, 548))
	tab_key(PREV, "‹ Q", false,18)
	tab_key(NEXT, "E ›", false,18)
	var shelf := Habitats.spot_in(unit.id,_catalog_region(unit.id)) if regional else "按编号"
	var title := "%s   %d / %d" % [shelf, page+1, _pages.size()]
	if not _filtered():
		caption(title, Vector2(206, 135), fit_px(title,182,19), TEXT)
	else:
		var criteria := Filters.summary(filters,region_filter,ultimate_filter)
		if ultimate_filter and heavy.get_string_size(criteria,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>181:
			criteria="终极 · %s  等筛选"%ultimate_filter
		caption(criteria,Vector2(206,123),fit_px(criteria,181,16),TIDE)
		caption(title,Vector2(206,146),fit_px(title,181,16),TEXT)
	for row in _page_size():
		var i: int = _pages[page][row]
		var id: String = Species.WILD[i]
		var box := _card(row)
		var y := box.get_center().y
		var focus := i == index
		var known := seen.has(id)
		var found := owned.has(id)
		tile(box,focus,box.has_point(_pointer))
		caption("%02d" % (i + 1), Vector2(73,y),17,TIDE if focus else SUB)
		if known: _portrait(Forms.art(id,0),Vector2(124,y),55,FOAM)
		else: _unknown(Vector2(124,y),19,23)
		var name_text := Forms.title(id,0) if known else "未知精灵"
		caption(name_text, Vector2(213,y-12),fit_px(name_text,112,19),TEXT)
		var area := _catalog_region(id)
		var detail:String = Growth.role_name({"id":id}) if filters!=Filters.ALL else REGIONS[area]
		if region_filter in Habitats.ZONES and not regional:
			detail = "主栖息地" if Habitats.zone(id)==area else "次栖息地"
		if regional:
			if Habitats.trace_in(id,area): detail = "静观痕迹"
			elif Habitats.zone(id) in Habitats.PARENT: detail = "靠近互动"
			else: detail = "直接接触"
		if id in Habitats.TALES: detail="列传限定"
		if known and ultimate_filter:
			detail = Powers.Ultimate.info(id).name
			if ultimate_filter in ["待培养","已解锁"]: detail+="  Lv.%d"%levels[id]
		caption(detail,Vector2(213,y+14),fit_px(detail,116,16,regular),TIDE if ultimate_filter else SUB,regular)
		var tone := MINT if found else (GLASS if known else WASH)
		if _loans.has(id) and not found: tone = SUN
		badge(Rect2(280,y-16,68,32),_status(id),tone,16,TEXT if known else SUB)
	_field_brief()
	shell(Rect2(390, 98, 856, 548))
	_illustration()
	_profile()
	if not destination.is_empty(): _draw_route()
	elif skills.is_empty(): _clues()
	elif chain: _draw_chain()
	elif notes: _draw_notes()
	else: _moves()


func _region(id: String) -> String:
	return REGIONS[Habitats.zone(id)]


func _status(id: String) -> String:
	if owned.has(id): return "已获"
	if _loans.has(id): return "借用"
	return "已见" if seen.has(id) else "未见"


func _field_brief() -> void:
	var id: String = unit.id
	var area := _local_area(id)
	var title:String = REGIONS[area]+"  ·  "+Habitats.spot_in(id,area)
	var action := "接触后进入战斗，削弱后按 C 捕获"
	if id in Habitats.TALES:
		title="列传 · "+Habitats.TALE_TITLES[id]
		action="按 M 查看相遇故事与专属挑战"
	if Habitats.trace_in(id,area):
		action = "走近痕迹，停下脚步约 1 秒"
	elif area in Habitats.PARENT:
		action = "进入%s后，靠近精灵按 Enter" % _region(id)
		if area=="grove" and not _grove_open: action = "先按叶、花、果的顺序触碰林中石碑"
	elif area!=Habitats.zone(id):
		title = REGIONS[area]+"也有同族"
		action = "%s · 直接接触，削弱后按 C 捕获"%Habitats.spot_in(id,area)
	elif _loans.has(id):
		action = "完成研究所委托可收养借用伙伴"
	elif _adopted.has(id):
		action = "已收养同行伙伴，野外还有同族"
	tile(Rect2(48,574,316,56),false,false,SUN if Habitats.trace_in(id,area) else PALE)
	caption(title,Vector2(206,589),fit_px(title,299,17),TIDE)
	caption(action,Vector2(206,614),fit_px(action,300,16,regular),TEXT,regular)


func _portrait(id: String, center: Vector2, extent: float, tint: Color) -> void:
	var texture := Roster.texture(id)
	if texture == null: return
	var size_px := texture.get_size()
	size_px = (size_px * extent / maxf(size_px.x, size_px.y)).round()
	draw_texture_rect(texture, Rect2((center - size_px * 0.5).round(), size_px), false, tint)


func _unknown(center: Vector2, radius: float, px: int) -> void:
	draw_circle(center,radius,LINE)
	draw_circle(center,radius-2,PALE)
	caption("?",center,px,SUB)


func _illustration() -> void:
	var known := not skills.is_empty()
	var accent := Color(COLORS[unit.element]) if known else WASH
	var center := Vector2(580, 263)
	tile(Rect2(410,117,340,302),false,false,PALE.lerp(accent,0.11))
	medallion(center,103,accent)
	for side in [-1,1]:
		for i in 4:
			var p := center + Vector2(side*151, 19*i-30)
			draw_line(p,p-Vector2(side*(10 if i==2 else 5),0),RIM,2)
	badge(Rect2(420,127,80,30),"No. %02d" % (index + 1),MINT,16)
	if known:
		var art := Forms.art(unit.id,stage)
		draw_set_transform(center+Vector2(0,100),0,Vector2(1,0.10))
		draw_circle(Vector2.ZERO,78,Color("267d8029"))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		_portrait(art,center+Vector2(0,5),198,Color("09495442"))
		_portrait(art,center,198,FOAM)
		var featured:=not TrainingCard.Ultimate.info(unit.id).is_empty()
		command(TRAINING,"U","终极与推荐" if featured else "推荐配招",featured,TRAINING.has_point(_pointer),15)
		badge(Rect2(648,127,92,30),Growth.role_name(unit),FOAM,17,TIDE)
		var record: Array = Ecology.RECORDS[unit.id][stage]
		badge(Rect2(417,374,104,34),"身高  %.2f m" % record[0],FOAM,16)
		badge(Rect2(525,374,111,34),"体重  %.1f kg" % record[1],FOAM,16)
		badge(Rect2(640,374,103,34),"野外·"+Powers.NAMES[unit.element],accent,15,TEXT)
	else:
		_unknown(center,69,78)
		caption("尚未记录形态",Vector2(580,391),17,SUB)


func _bio_lines(text: String) -> Array:
	# 介绍区固定两行。优先在句末分行，单句按逗号两侧的实际字宽选断点。
	var cut := text.length() >> 1
	var best := INF
	for i in range(1, text.length()):
		if text[i-1] not in ["。", "，"]: continue
		var left := regular.get_string_size(text.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var right := regular.get_string_size(text.substr(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var width := maxf(left, right)
		if width > 424: continue
		if text[i-1] == "。":
			cut = i
			break
		if width < best:
			cut = i
			best = width
	return [text.left(cut), text.substr(cut)]


func _profile() -> void:
	var known := not skills.is_empty()
	var x := 999
	var name_text: String = unit.name if known else "未知精灵"
	caption(name_text,Vector2(866,151),fit_px(name_text,184,33),TEXT)
	if known: badge(Rect2(972,130,85,42),unit.element+"系",Color(COLORS[unit.element]),20)
	var status := "已获得" if owned.has(unit.id) else ("已见过" if known else "未见过")
	if stage > 0: status = "本族已获" if owned.has(unit.id) else "本族已见"
	if _loans.has(unit.id):
		status = "已获同族" if owned.has(unit.id) else "借用中"
	elif _adopted.has(unit.id):
		status = "已收养"
	badge(Rect2(1084,130,134,42),status,MINT if known else WASH,19)
	divider(776,191,446)
	if known and stage == 0:
		var lines := _bio_lines(Ecology.description(unit.id,_local_area(unit.id),Species.DATA[unit.id][6]))
		for i in lines.size():
			caption(lines[i],Vector2(x,222+i*30),fit_px(lines[i],424,20,regular),TEXT,regular)
	elif known:
		var previous := Forms.title(unit.id,stage-1)
		var level := Forms.threshold(unit.id,stage-1)
		var at := "%s达到 Lv.%d 时自动进化。" % [previous,level]
		if unit.id in Forms.AWAKEN: at=previous+"在列传结局中觉醒。"
		var goal := Forms.threshold(unit.id,stage)
		var route := "本族最终形态" if goal == 0 else "Lv.%d 进化为%s" % [goal,Forms.title(unit.id,stage+1)]
		caption(at,Vector2(x,222),fit_px(at,424,20,regular),TEXT,regular)
		caption(route,Vector2(x,252),fit_px(route,424,20),TIDE)
	else:
		caption("寻踪线索",Vector2(x,221),19,TIDE)
		var clue: String = Ecology.clue(unit.id,_local_area(unit.id))
		caption(clue,Vector2(x,254),fit_px(clue,424,20,regular),TEXT,regular)
	var habitats := _habitats(unit.id)
	var areas := Habitats.zones(unit.id)
	for i in habitats.size():
		var box := _habitat_box(i)
		var area:String=areas[i]
		var active := area == _local_area(unit.id)
		tile(box,active,box.has_point(_pointer),Color("e0f4f9") if area in ["shore","magnet"] else PALE)
		var role := "主" if i==0 else "次"
		var width := 28 if areas.size()>1 else 64
		badge(Rect2(box.position+Vector2(8,4),Vector2(width,26)),role if areas.size()>1 else ("列传" if unit.id in Habitats.TALES else "栖息地"),TIDE if i==0 else OCEAN,16,FOAM)
		var location:String = "%s · %s"%[REGIONS[area],Habitats.spot_in(unit.id,area)]
		if area in Habitats.PARENT: location = REGIONS[habitats[i]]+"  ›  "+location
		var label_box:=box.grow_individual(-width-12,0,-28,0)
		caption(location,label_box.get_center(),fit_px(location,label_box.size.x,17),TIDE)
		caption("›",box.end-Vector2(17,18),20,TIDE)
	if not known:
		caption("完成专属故事即可与这位伙伴同行。" if unit.id in Habitats.TALES else "靠近精灵后，可查阅本族各形态与技能。",Vector2(x,353),19,SUB,regular)
		caption("点选列传或按 M 查看故事" if unit.id in Habitats.TALES else "点选栖息地或按 M 寻找踪迹",Vector2(x,390),18,TIDE)
		return
	var talent := "天赋  %s   ·   %s" % [unit.talent.name,unit.talent.desc]
	var active_chain := chain and destination.is_empty()
	tab_key(CHAIN,"V  技能表" if active_chain else "V  进化链",active_chain,17)
	caption(talent,Vector2(1066,333),fit_px(talent,299,17),SUB)
	for i in Forms.count_for(unit.id):
		var box := _form_box(i)
		var title := Forms.title(unit.id,i)
		var unlock := ("单一形态" if Forms.count_for(unit.id)==1 else "初形") if i == 0 else ("列传觉醒" if unit.id in Forms.AWAKEN else "Lv.%d" % Forms.threshold(unit.id,i-1))
		tile(box,i==stage,box.has_point(_pointer))
		caption(unlock,box.get_center()-Vector2(0,14),15,TIDE if i==stage else SUB)
		caption(title,box.get_center()+Vector2(0,11),fit_px(title,box.size.x-12,18),TEXT)


func _draw_chain() -> void:
	for i in Forms.count_for(unit.id):
		var box := _chain_card(i)
		var x := box.get_center().x
		tile(box,stage==i,box.has_point(_pointer),PALE)
		_portrait(Forms.art(unit.id,i),Vector2(x,492),97,FOAM)
		caption(Forms.title(unit.id,i),Vector2(x,559),21,TEXT)
		var level := "单一形态" if Forms.count_for(unit.id)==1 else "初始形态"
		if i>0:
			level = "Lv.%d 自然进化   ·   Lv.%d 可用潮晶" % [Forms.threshold(unit.id,i-1),Forms.crystal_level(unit.id,i-1)]
			if unit.id in Forms.AWAKEN: level="完成列传后觉醒"
			caption("›",Vector2(box.position.x-12,529),27,TIDE)
		badge(Rect2(box.position.x+10,582,box.size.x-20,30),level,MINT if stage==i else WASH,16,TIDE)


func _clues() -> void:
	tile(Rect2(410,435,816,189),false,false,PALE)
	var steps := ["寻找踪迹","记录发现","结为伙伴"]
	var hints := ["前往标记的栖息地","靠近精灵解锁图鉴","削弱后按 C 捕获"]
	if unit.id in Habitats.TALES:
		steps=["翻开列传","循迹相遇","结为伙伴"]
		hints=["按 M 查看列传","跟随故事寻找线索","完成约定后加入"]
	elif Habitats.trace_in(unit.id,_local_area(unit.id)):
		steps[1] = "静候现身"
		hints[1] = "靠近痕迹，站定约 1 秒"
	elif Habitats.zone(unit.id) in Habitats.PARENT:
		hints[0] = "按 M 查找"+_region(unit.id)+"入口"
		hints[1] = "进门后靠近精灵按 Enter"
	for i in 3:
		var x := 546 + i*272
		if i < 2: draw_line(Vector2(x+23,472),Vector2(x+249,472),LINE,2)
		diamond(Vector2(x,472),22,MINT if i==0 else WASH)
		caption(str(i+1),Vector2(x,471),18,TEXT)
		caption(steps[i],Vector2(x,514),21,TEXT)
		caption(hints[i],Vector2(x,548),17,SUB,regular)
	badge(Rect2(432,578,772,35),_next_reward(),GLASS,17,TIDE)


func _moves() -> void:
	for i in skills.size():
		var box := _chip(i)
		var special: bool = skills[i].get("signature",false)
		tile(box,i==skill,box.has_point(_pointer),SUN if special else FOAM)
		var at := box.get_center()
		caption("Lv.%d" % skills[i].level,at-Vector2(80,0),15,SUB,regular)
		caption(skills[i].name,at+Vector2(19,0),fit_px(skills[i].name,143,18),TEXT)
		if special: star(box.end - Vector2(11,10),5,RUST)
	var move: Dictionary = skills[skill]
	var special: bool = move.get("signature",false)
	var x := 1062
	tile(Rect2(898,435,328,189),false,false,PALE)
	var title := ("专属 · " if special else "高阶 · " if move.get("advanced",false) else "") + str(move.name)
	caption(title,Vector2(x,464),fit_px(title,302,21),RUST if special else TEXT)
	var kind := "物攻" if move.physical else "特攻"
	var desc := "%s系  ·  %s  ·  威力 %d  ·  %d EP" % [move.element,kind,move.power,move.cost]
	if move.kind == "guard": desc = "防御  ·  0 EP"
	caption(desc,Vector2(x,503),fit_px(desc,305,17),TIDE)
	divider(914,525,296)
	var info := "所有属性均为普通伤害"
	if special: info = move.info
	elif move.has("tactic") or move.get("advanced",false): info = move.description
	elif move.kind == "guard": info = "下次受击伤害减半，换人解除"
	elif move.element != "无": info = "克制目标  " + _against(move.element,1.5)
	caption(info,Vector2(x,552),fit_px(info,304,17,regular),TEXT,regular)
	caption("Lv.%d 解锁  ·  在培养中配招" % move.level,Vector2(x,595),16,SUB,regular)


func _draw_notes() -> void:
	tile(Rect2(410,435,362,189),false,false,PALE)
	caption("基础六维",Vector2(482,462),20,TEXT)
	caption("Lv.1 基准  ·  含固定天赋",Vector2(658,463),16,SUB,regular)
	var stats := _base_stats()
	# 生命、速度和攻防的量级不同，各自在同一尺度上跨形态比较。
	for i in stats.size():
		var x := 430 + (i % 2)*171
		var y := 504 + floori(i/2.0)*42
		var scale_max := 150.0 if i==0 else (18.0 if i==5 else 40.0)
		caption(Growth.STAT_NAMES[i],Vector2(x+20,y),17,SUB)
		bar(Rect2(x+45,y-6,66,13),stats[i]/scale_max,OCEAN if i in [2,4] else SPRING)
		caption(str(stats[i]),Vector2(x+133,y),19,TEXT)
	tile(Rect2(784,435,442,189),false,false,FOAM)
	badge(Rect2(801,448,115,29),"习性观察",GLASS,17,TIDE)
	var field_note: String = _sightings.get(unit.id,("伙伴动作   " if unit.id in Habitats.TALES else "野外常见动作   ")+Habits.RHYTHM[unit.id][3])
	caption(field_note,Vector2(1073,462),fit_px(field_note,254,17),TIDE)
	var lines := _bio_lines(Ecology.RECORDS[unit.id][stage][2])
	for i in lines.size():
		caption(lines[i],Vector2(1005,499+i*26),fit_px(lines[i],414,18,regular),TEXT,regular)
	divider(803,546,403)
	var goal := Forms.threshold(unit.id,stage)
	var from_stage := stage if goal else stage-1
	var condition := "Lv.%d  自动进化为%s" % [goal,Forms.title(unit.id,stage+1)] if goal else "已是本族最终形态"
	var crystal := Forms.crystal_level(unit.id,from_stage)
	var rule := "Lv.%d 起可用 1 块潮晶提前进化" % crystal
	if not goal: rule = "%s可在 Lv.%d 使用潮晶进化至此" % [Forms.title(unit.id,from_stage),crystal]
	if unit.id in Forms.AWAKEN:
		condition="列传觉醒   ·   "+Forms.title(unit.id,1) if stage==0 else "已是本族最终形态"
		rule="完成《"+Habitats.TALE_TITLES[unit.id]+"》即可觉醒"
	elif Forms.count_for(unit.id)==1:
		condition="单一形态"
		rule="只在列传中结为伙伴，无需潮晶"
	caption(condition,Vector2(1005,567),18,TIDE)
	caption(rule,Vector2(1005,599),fit_px(rule,414,17,regular),SUB,regular)


func _directions() -> String:
	return Routes.directions(_trip,zone,destination)


func _route_point() -> Vector2:
	return Routes.point(unit.id,destination)


func _draw_route() -> void:
	tile(Rect2(410,435,816,189),false,false,PALE)
	var map_area := Rect2(426,451,234,156)
	plaque(map_area.grow(4),DEEP,5)
	draw_texture_rect(_region_map,map_area,false)
	var point := _route_point()
	if point.is_finite():
		var mark := map_area.position + map_area.size * point / Vector2(1536,1024)
		draw_circle(mark,15,Color("ffffff8c"))
		diamond(mark,12,TEXT)
		diamond(mark,9,ACCENT)
		diamond(mark,4,FOAM)
	var area := _local_area(unit.id)
	var rare := Species.is_scarce(destination,unit.id)
	var x := 945
	caption(REGIONS[destination],Vector2(760,470),23,TEXT)
	var behavior: String = Habits.RHYTHM[unit.id][3]
	badge(Rect2(839,454,147,32),"常见动作  "+behavior,GLASS,17,TIDE)
	var delay := int(Species.respawn_seconds(destination,unit.id))
	var interval := ("稀有  ·  " if rare else "")+"约 %d 秒再出现" % delay
	badge(Rect2(997,454,202,32),interval,SUN if rare else WASH,16,RUST if rare else SUB)
	divider(688,502,512)
	var path := _directions()
	caption(path,Vector2(x,532),fit_px(path,511,19),TEXT)
	var tip := "抵达后，回到本条目按 M 可定位精灵。"
	if Habitats.zone(unit.id) in Habitats.PARENT:
		tip = "橙色标记是%s入口，进门后靠近精灵按 Enter。" % _region(unit.id)
	elif Habitats.trace_in(unit.id,area):
		tip = "找到标记附近的痕迹，等静观进度条走完。"
	var bio:String=Ecology.site_note(unit.id,area) if not skills.is_empty() and stage>0 else ""
	if bio!="": caption(bio,Vector2(x,565),fit_px(bio,510,17,regular),TIDE,regular)
	caption(tip,Vector2(x,596 if bio!="" else 577),fit_px(tip,511,17,regular),SUB,regular)


func _next_reward() -> String:
	for target in MILESTONES:
		if owned.size() < target:
			return "再收集 %d 个新家族  ·  达到 %d 族可得 %d 金币" % [target-owned.size(),target,MILESTONES[target]]
	return "所有家族已集齐"


func _draw_progress() -> void:
	shell(Rect2(34,98,792,548))
	caption("家族收集册",Vector2(143,136),26,TEXT,title_face)
	caption("已获 %d / %d 族" % [owned.size(),Species.WILD.size()],Vector2(297,137),18,TIDE)
	bar(Rect2(378,129,103,15),float(owned.size())/Species.WILD.size())
	if owned.size() < Species.WILD.size():
		command(NEXT_WILD,"N","找未收集",false,NEXT_WILD.has_point(_pointer))
	else:
		badge(NEXT_WILD,"已集齐 %d 族" % owned.size(),MINT,19,TIDE)
	for i in Species.WILD.size():
		var box := _stamp(i)
		var at := box.get_center()
		var id: String = Species.WILD[i]
		var found := owned.has(id)
		var known := seen.has(id)
		var fill := GLASS if found else (FOAM if known else WASH)
		if i==cursor: _bevel(box.grow(2),ACCENT,9)
		tile(box,i==cursor,box.has_point(_pointer),fill)
		caption("%02d" % (i+1),at+Vector2(-16,-10),12,TIDE if found else SUB)
		if found: star(at+Vector2(-21,2),7,TIDE)
		elif _loans.has(id): diamond(at+Vector2(-21,2),6,ACCENT)
		if known:
			_portrait(Forms.art(id,0),at+Vector2(9,-7),25,FOAM)
			var title := Forms.title(id,0)
			caption(title,at+Vector2(0,9),fit_px(title,58,13),TEXT)
		else:
			caption("未见",at+Vector2(11,6),13,SUB)
	# 120 族占满 12 × 10 格，图例放在进度条右侧。
	star(Vector2(500,137),7,TIDE)
	caption("已获",Vector2(525,137),15,TIDE)
	diamond(Vector2(557,137),6,ACCENT)
	caption("借用中",Vector2(591,137),15,SUB)
	var selected: String = Species.WILD[cursor]
	var label := Forms.title(selected,0) if seen.has(selected) else "未知精灵"
	badge(Rect2(53,580,67,34),_status(selected),MINT if owned.has(selected) else GLASS,17,TIDE)
	caption("No. %02d   %s" % [cursor+1,label],Vector2(230,597),20,TEXT)
	var place_text:=_region(selected)+"  ·  "+Habitats.spot(selected)
	caption(place_text,Vector2(475,597),fit_px(place_text,280,18),TIDE)
	command(OPEN,"Enter","查阅",true,OPEN.has_point(_pointer))
	_rewards()


func _rewards() -> void:
	shell(Rect2(840,98,406,548))
	caption("收集里程碑",Vector2(1043,136),26,TEXT,title_face)
	var y := 179
	for target in MILESTONES:
		var done: bool = owned.size() >= target
		var body := Rect2(860,y-17,366,34)
		tile(body,false,false,GLASS if done else FOAM)
		diamond(Vector2(896,y),15,DEEP if done else LINE)
		diamond(Vector2(896,y),12,MINT if done else FOAM)
		if done: star(Vector2(896,y),7,TIDE)
		caption("%d 族" % target,Vector2(954,y),20,TEXT)
		badge(Rect2(1000,y-16,115,32),"%d 金币" % MILESTONES[target],SUN,18,RUST)
		var status := "已达成" if done else "还差 %d" % (target-owned.size())
		caption(status,Vector2(1169,y),17,TIDE if done else SUB)
		y += 38
	divider(866,587,352)
	caption("首次达成后自动发放金币",Vector2(1043,601),18,TIDE)
	caption("借用只计已见，收养或捕获后计入已获。",Vector2(1043,627),16,SUB,regular)


func _against(element: String, factor: float, incoming := false) -> String:
	var result := []
	for other in TYPES:
		var value := Duel.multiplier(other, element) if incoming else Duel.multiplier(element, other)
		if value == factor: result.append(other)
	return "、".join(result) if result else "—"


func _draw_chart() -> void:
	shell(Rect2(34,98,802,548))
	caption("招式 ↓",Vector2(89,159),17,TEXT)
	caption("目标当前属性 →",Vector2(211,121),18,TEXT)
	badge(Rect2(389,107,124,28),"克制 ×1.5",MINT,16)
	badge(Rect2(533,107,134,28),"抵抗 ×0.75",SUN,16,RUST)
	badge(Rect2(691,107,117,28),"普通 ×1",WASH,16,SUB)
	for i in TYPES.size():
		_axis(i,_cell(i,-1),attack==i)
		_axis(i,_cell(-1,i),defense==i)
	for row in TYPES.size():
		for col in TYPES.size():
			var box := _cell(row,col)
			var focus := row==attack and col==defense
			var value := Duel.multiplier(TYPES[row],TYPES[col])
			var fill := MINT if value>1.0 else (SUN if value<1.0 else WASH)
			var ink := TEXT if value>1.0 else (RUST if value<1.0 else SUB)
			if focus:
				plaque(box.grow(2),TEXT,5)
				fill = ACCENT
				ink = TEXT
			elif row==attack or col==defense:
				plaque(box.grow(1),DEEP,4)
				if value==1.0: fill=GLASS
			plaque(box,fill,4)
			caption("×"+str(value).trim_suffix(".0"),box.get_center(),16,ink)
	_matchup()


func _axis(i: int, box: Rect2, selected: bool) -> void:
	badge(box,TYPES[i],TIDE if selected else Color(COLORS[TYPES[i]]),21,FOAM if selected else TEXT)


func _matchup() -> void:
	var move: String = TYPES[attack]
	var target: String = TYPES[defense]
	var factor := Duel.multiplier(move,target)
	var grade := "克制" if factor>1.0 else ("抵抗" if factor<1.0 else "普通")
	var mark := TIDE if factor>1.0 else (RUST if factor<1.0 else TEXT)
	shell(Rect2(852,98,394,548))
	caption("招式属性",Vector2(951,145),19,SUB)
	caption("目标属性",Vector2(1147,145),19,SUB)
	_axis(attack,Rect2(898,167,106,52),false)
	_axis(defense,Rect2(1094,167,106,52),false)
	draw_line(Vector2(1024,193),Vector2(1073,193),DEEP,3)
	draw_polyline(PackedVector2Array([Vector2(1060,181),Vector2(1074,193),Vector2(1060,205)]),DEEP,3)
	caption(grade+"   ×"+str(factor).trim_suffix(".0"),Vector2(1049,266),32,mark)
	for i in 2:
		var element := move if i==0 else target
		var y := 311+i*139
		divider(884,y,330)
		caption(("用%s属性招式" if i==0 else "对手是%s属性") % element,Vector2(1049,y+26),21,TEXT)
		for j in 2:
			var title := ["克制目标","抵抗目标"] if i==0 else ["弱点招式","抵抗招式"]
			var factor_row := 1.5 if j==0 else 0.75
			var line := y+66+j*35
			caption(title[j],Vector2(963,line),18,SUB,regular)
			var list := _against(element,factor_row,i==1)
			caption(list,Vector2(1133,line),fit_px(list,173,19),TIDE if j==0 else RUST)
	caption("招式属性可以与精灵自身属性不同",Vector2(1049,611),16,SUB,regular)
