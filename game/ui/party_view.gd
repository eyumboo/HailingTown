extends "res://ui/porcelain.gd"
## 探索时整理队伍与仓库，战斗时只选择换入者。

signal closed
signal changed
signal chosen(slot: int)
signal replay_requested(events: Array)

const Forms := preload("../core/forms.gd")
const Collection := preload("../core/collection.gd")
const Dialog := preload("collection_dialog.gd")
const Gear := preload("../core/gear.gd")
const Outfitter := preload("outfitter.gd")
const Presets := preload("party_presets.gd")
const WarehouseSort := preload("warehouse_sort.gd")
const GEAR := Rect2(648,145,158,44)
const REPLAY := Rect2(1014,145,158,44)

const Roster = preload("res://art/duel/roster.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const DETAILS := Rect2(802,514,179,45)
const APPEARANCE := Rect2(989,514,178,45)
const ADVICE := Rect2(653,514,141,45)
const Ultimate := preload("res://battle/ultimate.gd")
var detail

const TEAM := Rect2(84,62,178,54)
const BOX := Rect2(272,62,143,54)
const PRESETS := Rect2(551,62,146,54)
const LAB := Rect2(707,62,146,54)
const BACK := Rect2(1042,62,154,54)
const LOCK_BACK := Rect2(542,403,196,50)
const PRIMARY := Rect2(690,573,233,62)
const EXTRA := Rect2(944,573,202,62)
const PREV := Rect2(84,608,93,40)
const NEXT := Rect2(507,608,93,40)
const ORGANIZE := Rect2(84,130,139,41)
const FILTER_STAR := Rect2(229,130,118,41)
const DUPLICATES := Rect2(353,130,134,41)
const RESET := Rect2(493,130,107,41)
const FILTER_FORM := Rect2(84,177,191,36)
const SEARCH := Rect2(281,177,319,36)
const ARRANGE := Rect2(188,607,157,42)
const FAVORITE := Rect2(653,459,120,42)
const LOCK := Rect2(780,459,114,42)
const RENAME := Rect2(901,459,108,42)
const COMPARE := Rect2(1016,459,151,42)
const PIN := Rect2(863,67,169,44)
const TYPES := {"水":"82dbfa","火":"ff9a65","风":"89edd9","土":"ffbc7e","雷":"ffe78d","木":"b5ed79","冰":"a4edff","光":"ffec9e","暗":"cfacff","无":"eee5d2"}
var journey
var team: Array
var active := -1
var box_mode := false
var index := 0
var exchange := -1
var note := ""
var catalog := Collection.new()
var visible_slots: Array[int] = []
var pinned := {}
var dialog: Dialog
var outfitter: Outfitter
var preset_panel: Presets
var sort_panel: WarehouseSort
var duplicates := false
var families := {}
var lab
var pointer := Vector2(-100,-100)
var pressed_at := Vector2.ZERO
var drag_slot := -1
var drag_box := false
var dragging := false


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func browse(progress) -> void:
	journey = progress
	team = progress.party
	duplicates = false
	catalog.reset()
	pinned = {}
	_tab(false)


# slot 始终是原队伍或仓库的下标，和仓库当前页的格号无关。
func inspect_unit(storage: bool, slot: int) -> bool:
	if lab != null or preset_panel != null or sort_panel != null: return false
	if active >= 0 or journey == null or detail != null or dialog != null or outfitter != null: return false
	if not journey.dive.is_empty(): return false
	if slot < 0 or slot >= (journey.storage.size() if storage else team.size()): return false
	if storage and not catalog.matches(journey.storage[slot]): catalog.reset()
	if storage and duplicates and journey.family_counts()[journey.storage[slot].id]<2: duplicates = false
	_tab(storage)
	index = slot
	_inspect()
	return true


func switch_in(units: Array, current: int) -> void:
	team = units
	active = current
	for i in team.size():
		if i != active and team[i].hp > 0:
			index = i
			break
	queue_redraw()


func _group() -> Array:
	return journey.storage if box_mode else team


func _page() -> int:
	return floori(_position() / 6.0)


func _position() -> int:
	return maxi(0,visible_slots.find(index)) if box_mode else index


func _count() -> int:
	return visible_slots.size() if box_mode else team.size()


func _refresh(keep := true) -> void:
	visible_slots = catalog.slots(journey.storage)
	families = journey.family_counts()
	if duplicates:
		visible_slots = visible_slots.filter(func(i): return families[journey.storage[i].id]>1)
	if box_mode and (not keep or index not in visible_slots):
		index = visible_slots.front() if not visible_slots.is_empty() else 0
	queue_redraw()


func _row(i: int) -> Rect2:
	if box_mode: return Rect2(84+(i%3)*175,241+floori(i/3.0)*112,166,105)
	return Rect2(84,129+i*79,516,72)


func _bench(i: int) -> Rect2:
	return Rect2(84+i*87,505,81,88)


func _tab(book: bool) -> void:
	if active >= 0: return
	exchange = -1
	box_mode = book
	index = 0
	note = ""
	drag_slot = -1
	dragging = false
	if box_mode: _refresh(false)
	queue_redraw()


func _select(i: int) -> void:
	if i >= 0 and i < _count():
		index = visible_slots[i] if box_mode else i
		note = ""
		queue_redraw()


func _back() -> void:
	if exchange >= 0:
		var previous := exchange
		_tab(true)
		_select(visible_slots.find(previous))
	else:
		closed.emit()


func _accept() -> void:
	if _count() == 0: return
	if active >= 0:
		if index == active: note = "这位队员已在场上"
		elif team[index].hp <= 0: note = "已倒下，回镇后恢复"
		else: chosen.emit(index)
	elif exchange >= 0:
		if journey.withdraw(exchange,index):
			exchange = -1
			note = "已交换队员"
			changed.emit()
		else: note = "请保留一只可出战的精灵"
	elif box_mode:
		if team.size() == 6:
			exchange = index
			box_mode = false
			index = 0
		elif journey.withdraw(index):
			_tab(false)
			index = team.size()-1
			note = "已加入队伍"
			changed.emit()
	elif journey.lead(index):
		index = 0
		note = "已设为首发"
		changed.emit()
	else:
		note = "已倒下，回镇后恢复"
	queue_redraw()


func _deposit() -> void:
	if active >= 0 or box_mode or exchange >= 0: return
	if journey.deposit(index):
		index = mini(index,team.size()-1)
		note = "已存入仓库"
		changed.emit()
	else: note = "请保留一只可出战的精灵"
	queue_redraw()


func _inspect() -> void:
	if active >= 0 or exchange >= 0 or _count() == 0: return
	detail = preload("growth_view.gd").new()
	add_child(detail)
	detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail.show_unit(_group()[index],journey)
	detail.changed.connect(changed.emit)
	detail.gear_requested.connect(_open_gear)
	detail.closed.connect(_dismiss)


func _open_gear() -> void:
	if active >= 0 or exchange >= 0 or _count() == 0 or outfitter != null: return
	outfitter = Outfitter.new()
	add_child(outfitter)
	outfitter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outfitter.setup(journey,false,_group()[index])
	outfitter.changed.connect(changed.emit)
	outfitter.closed.connect(_close_gear)


func _close_gear() -> void:
	outfitter.queue_free()
	outfitter = null
	if detail != null: detail.queue_redraw()
	queue_redraw()


func _dismiss() -> void:
	detail.queue_free()
	detail = null
	if box_mode: _refresh()
	queue_redraw()


func _open_lab() -> void:
	lab = preload("res://ui/team_lab.gd").new()
	add_child(lab)
	lab.closed.connect(_close_lab)
	lab.open(journey,0 if box_mode else index)


func _close_lab() -> void:
	lab.hide()
	lab.queue_free()
	lab = null
	queue_redraw()


func _open_presets() -> void:
	preset_panel = Presets.new()
	add_child(preset_panel)
	preset_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preset_panel.changed.connect(_preset_changed)
	preset_panel.closed.connect(_close_presets)
	preset_panel.open(journey)


func _preset_changed(applied: bool) -> void:
	if applied:
		_tab(false)
		note = "已应用阵容 %d，未出战的伙伴已回到仓库。" % (preset_panel.slot+1)
	changed.emit()


func _close_presets() -> void:
	preset_panel.hide()
	preset_panel.queue_free()
	preset_panel = null
	queue_redraw()


func _open_sort() -> void:
	if visible_slots.size() < 2:
		note = "至少需要两位可见伙伴才能整理仓库。"
		queue_redraw()
		return
	sort_panel = WarehouseSort.new()
	add_child(sort_panel)
	sort_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sort_panel.closed.connect(_close_sort.bind(journey.storage[index]))
	sort_panel.open(journey,visible_slots,catalog)


func _close_sort(applied: bool, selected: Dictionary) -> void:
	sort_panel.hide()
	sort_panel.queue_free()
	sort_panel = null
	if applied:
		catalog.sort_by = 0
		catalog.descending = false
		for i in journey.storage.size():
			if is_same(journey.storage[i],selected):
				index = i
				break
		note = "已整理可见仓位，其他伙伴和阵容预设保持不变。"
		changed.emit()
	_refresh()


func _preview() -> void:
	if active >= 0 or exchange >= 0 or _count() == 0: return
	var member:Dictionary=_group()[index]
	var steps:=Forms.sequence(member.id)
	if member.get("rare",false):
		for step in steps: step.rare=true
	replay_requested.emit(steps)


func _favorite() -> void:
	if _count() == 0: return
	var unit: Dictionary = _group()[index]
	if not Collection.toggle_favorite(unit):
		note = "已锁定。请先按 K 解锁，再取消收藏。"
		queue_redraw()
		return
	note = ""
	if box_mode: _refresh()
	changed.emit()
	queue_redraw()


func _lock() -> void:
	if _count() == 0: return
	var unit: Dictionary = _group()[index]
	Collection.toggle_lock(unit)
	note = "已锁定收藏，仍可换位或存取。" if unit.locked else "已解锁，可按 F 取消收藏。"
	if box_mode: _refresh()
	changed.emit()
	queue_redraw()


func _open_dialog(kind: Dialog.Kind) -> void:
	if kind not in [Dialog.Kind.ORGANIZE, Dialog.Kind.SEARCH] and _count() == 0: return
	if kind == Dialog.Kind.COMPARE and (pinned.is_empty() or is_same(pinned,_group()[index])):
		pinned = _group()[index] if pinned.is_empty() else {}
		note = "" if pinned.is_empty() else "再选一位伙伴，按 C 对比。可跨队伍与仓库。"
		queue_redraw()
		return
	dialog = Dialog.new()
	add_child(dialog)
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog.closed.connect(_close_dialog)
	match kind:
		Dialog.Kind.ORGANIZE: dialog.organize(journey.storage,catalog,families if duplicates else {})
		Dialog.Kind.COMPARE: dialog.compare(pinned,_group()[index])
		Dialog.Kind.APPEARANCE: dialog.appearance(_group()[index], journey.hunt)
		Dialog.Kind.SEARCH:
			get_viewport().set_input_as_handled()
			dialog.search(catalog.query)
		Dialog.Kind.RENAME:
			get_viewport().set_input_as_handled()
			dialog.rename_unit(_group()[index])


func _close_dialog(apply: bool) -> void:
	if apply and dialog.kind == Dialog.Kind.ORGANIZE:
		catalog = dialog.draft
		_refresh(false)
	if apply and dialog.kind == Dialog.Kind.SEARCH:
		catalog.query = dialog.edit.text.strip_edges()
		_refresh(false)
	if apply and dialog.kind == Dialog.Kind.RENAME:
		var value := dialog.edit.text.strip_edges()
		if value != dialog.unit.get("nickname",""):
			dialog.unit.nickname = value
			if box_mode: _refresh()
			changed.emit()
	dialog.hide()
	dialog.queue_free()
	dialog = null
	note = ""
	queue_redraw()


func _reorder(slot: int, target: int) -> void:
	if slot == target: return
	var moved: Dictionary = team[slot]
	if not journey.move_party(slot,target):
		note = "请保留一只能出战的伙伴担任首发"
		return
	if not box_mode:
		for i in team.size():
			if is_same(team[i],moved): index = i
	note = "已调整队伍顺序"
	changed.emit()


func _drop(pos: Vector2) -> void:
	var page := _page()*6
	for i in 6:
		if box_mode and _bench(i).has_point(pos):
			if not drag_box:
				_reorder(drag_slot,mini(i,team.size()-1))
			elif i < team.size():
				_swap(i,drag_slot)
			elif journey.withdraw(drag_slot):
				_refresh()
				note = "已加入队伍"
				changed.emit()
			return
		if _row(i).has_point(pos):
			if not box_mode: _reorder(drag_slot,mini(i,team.size()-1))
			elif not drag_box:
				if page+i < visible_slots.size(): _swap(drag_slot,visible_slots[page+i])
				else: _store_dragged()
			return
	if not drag_box and BOX.has_point(pos): _store_dragged()


func _store_dragged() -> void:
	if not journey.deposit(drag_slot):
		note = "请保留一只可出战的精灵"
		return
	if box_mode: _refresh()
	else: index = mini(index,team.size()-1)
	note = "已存入仓库"
	changed.emit()


func _swap(slot: int, stored: int) -> void:
	if not journey.exchange_units(slot,stored):
		note = "请保留一只可出战的精灵"
		return
	index = stored
	_refresh()
	note = "已交换队员"
	changed.emit()


func _drag_input(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		pointer = event.position
		if drag_slot >= 0 and pointer.distance_to(pressed_at) > 7: dragging = true
		queue_redraw()
		return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer = event.position
		if not event.pressed:
			if dragging and drag_slot >= 0: _drop(pointer)
			elif box_mode and not drag_box and drag_slot >= 0 and _bench(drag_slot).has_point(pointer):
				var selected := drag_slot
				_tab(false)
				_select(selected)
			drag_slot = -1
			dragging = false
			queue_redraw()
			return true
		drag_slot = -1
		dragging = false
		pressed_at = pointer
		for i in 6:
			if box_mode and _bench(i).has_point(pointer) and i < team.size():
				drag_slot = i
				drag_box = false
				return true
			if _row(i).has_point(pointer) and _page()*6+i < _count():
				_select(_page()*6+i)
				drag_slot = index
				drag_box = box_mode
				return true
	if event is InputEventKey and event.pressed:
		var cancel: bool = dragging and event.keycode == KEY_ESCAPE
		drag_slot = -1
		dragging = false
		queue_redraw()
		return cancel
	return false


func _tools(event: InputEvent) -> bool:
	if _drag_input(event): return true
	var key := KEY_NONE
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.keycode if event.keycode else event.physical_keycode
		if box_mode and key == KEY_F and event.ctrl_pressed: key = KEY_SLASH
		if not box_mode and event.shift_pressed and key in [KEY_UP,KEY_DOWN]:
			_reorder(index,clampi(index+(-1 if key == KEY_UP else 1),0,team.size()-1))
			queue_redraw()
			return true
	if event is InputEventMouseButton and event.pressed:
		var pos: Vector2 = event.position
		if box_mode and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			_select((_page()+(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))*6)
			return true
		if event.button_index != MOUSE_BUTTON_LEFT: return false
		if PRESETS.has_point(pos): key = KEY_T
		elif ADVICE.has_point(pos): key = KEY_B
		elif LAB.has_point(pos): key = KEY_H
		elif GEAR.has_point(pos): key = KEY_E
		elif FAVORITE.has_point(pos): key = KEY_F
		elif LOCK.has_point(pos): key = KEY_K
		elif APPEARANCE.has_point(pos): key = KEY_Y
		elif RENAME.has_point(pos): key = KEY_N
		elif COMPARE.has_point(pos): key = KEY_C
		elif not pinned.is_empty() and PIN.has_point(pos):
			pinned = {}
			note = ""
			queue_redraw()
			return true
		elif box_mode:
			if ORGANIZE.has_point(pos): key = KEY_G
			elif SEARCH.has_point(pos): key = KEY_SLASH
			elif FILTER_FORM.has_point(pos): key = KEY_M
			elif FILTER_STAR.has_point(pos): key = KEY_V
			elif DUPLICATES.has_point(pos): key = KEY_U
			elif ARRANGE.has_point(pos): key = KEY_L
			elif RESET.has_point(pos): key = KEY_Z
	if key == KEY_T: _open_presets()
	elif key == KEY_B:
		_inspect()
		if detail: detail.show_advice()
	elif key == KEY_H: _open_lab()
	elif key == KEY_E: _open_gear()
	elif key == KEY_F: _favorite()
	elif key == KEY_K: _lock()
	elif key == KEY_Y: _open_dialog(Dialog.Kind.APPEARANCE)
	elif key == KEY_N: _open_dialog(Dialog.Kind.RENAME)
	elif key == KEY_C: _open_dialog(Dialog.Kind.COMPARE)
	elif box_mode and key == KEY_G: _open_dialog(Dialog.Kind.ORGANIZE)
	elif box_mode and key == KEY_SLASH: _open_dialog(Dialog.Kind.SEARCH)
	elif box_mode and key == KEY_M:
		catalog.appearance = (catalog.appearance+1) % Collection.FORMS.size()
		note = ""
		_refresh(false)
	elif box_mode and key == KEY_L: _open_sort()
	elif box_mode and key in [KEY_U,KEY_V,KEY_Z]:
		if key == KEY_V: catalog.favorites = not catalog.favorites
		elif key == KEY_U: duplicates = not duplicates
		else:
			catalog.reset()
			duplicates = false
		note = "显示队伍和仓库中共拥有至少两只的家族。" if duplicates else ""
		_refresh(false)
	else: return false
	return true


func handle_input(event: InputEvent) -> void:
	if active<0 and journey!=null and not journey.dive.is_empty():
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_P]:
			closed.emit()
		elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and LOCK_BACK.has_point(event.position):
			closed.emit()
		return
	if sort_panel != null:
		sort_panel.handle(event)
		return
	if lab != null:
		lab.handle_input(event)
		return
	if preset_panel != null:
		preset_panel.handle_input(event)
		return
	if outfitter != null:
		outfitter.handle(event)
		return
	if detail != null:
		detail.handle(event)
		return
	if dialog != null:
		dialog.handle(event)
		return
	if active < 0 and exchange < 0 and _tools(event): return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		if BACK.has_point(pos): _back()
		elif DETAILS.has_point(pos): _inspect()
		elif REPLAY.has_point(pos): _preview()
		elif PRIMARY.has_point(pos): _accept()
		elif EXTRA.has_point(pos):
			if active >= 0 or exchange >= 0: _back()
			elif box_mode: _tab(false)
			else: _deposit()
		elif TEAM.has_point(pos) and exchange < 0: _tab(false)
		elif BOX.has_point(pos) and exchange < 0: _tab(true)
		elif PREV.has_point(pos): _select((_page()-1)*6)
		elif NEXT.has_point(pos): _select((_page()+1)*6)
		else:
			for i in 6:
				if _row(i).has_point(pos): _select(_page()*6+i)
	if not (event is InputEventKey and event.pressed and not event.echo): return
	var key: Key = event.keycode
	if key in [KEY_ESCAPE,KEY_P]: _back()
	elif key == KEY_TAB and exchange < 0: _tab(not box_mode)
	elif key == KEY_I: _inspect()
	elif key == KEY_R: _preview()
	elif key == KEY_X: _deposit()
	elif key in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]: _accept()
	elif key >= KEY_1 and key <= KEY_6:
		var target := _page()*6+key-KEY_1
		_select(target)
		if active >= 0 and index == target: _accept()
	elif _count() > 0:
		var step := 3 if box_mode and key in [KEY_DOWN,KEY_UP,KEY_S,KEY_W] else 1
		if key in [KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D]: _select((_position()+step)%_count())
		if key in [KEY_UP,KEY_W,KEY_LEFT,KEY_A]: _select(posmod(_position()-step,_count()))
		if key == KEY_PAGEUP: _select((_page()-1)*6)
		if key == KEY_PAGEDOWN: _select((_page()+1)*6)


func _button(rect: Rect2, label: String, focus := false, font_size := 20) -> void:
	panel(rect,GOLD if focus else BLUE,WHITE if focus else Color("6797aa"),false)
	caption(label,rect.get_center(),font_size,INK if focus else WHITE)


func _portrait(unit: Dictionary, at: Vector2, limit: Vector2, mark_at := Vector2.ZERO) -> void:
	var art := preload("unit_portrait.gd").texture(unit)
	var dimensions := art.get_size()
	dimensions *= minf(limit.x/dimensions.x,limit.y/dimensions.y)
	draw_texture_rect(art,Rect2(at-dimensions/2,dimensions),false,Color.WHITE if unit.hp else Color("94a7b5"))
	if unit.get("rare",false):
		if mark_at==Vector2.ZERO: mark_at=at+limit*Vector2(-0.38,-0.35)
		preload("unit_portrait.gd").mark(self,mark_at)


func _draw() -> void:
	if team.is_empty(): return
	if active >= 0:
		_draw_switch()
		return
	if not journey.dive.is_empty():
		draw_rect(VIEW,SCRIM)
		shell(Rect2(271,227,738,266))
		caption("远征途中暂时锁定队伍和装备",Vector2(640,285),24,TEXT)
		caption("请先结束本次远征，再整理仓库或调整配招。",Vector2(640,348),18,SUB)
		command(LOCK_BACK,"Esc","返回")
		return
	draw_rect(VIEW,SCRIM)
	shell(Rect2(55,39,1170,638))
	var units := _group()
	if exchange >= 0:
		caption("用 %s 与哪位队员交换？" % _member_name(journey.storage[exchange]),Vector2(354,90),24,TEXT)
	else:
		tab_key(TEAM,"出战队伍   %d / 6" % team.size(),not box_mode,19)
		tab_key(BOX,"仓库   %d" % journey.storage.size(),box_mode,19)
		hint("Tab","切换",Vector2(483,89),false,16)
		command(PRESETS,"T","阵容预设",false,PRESETS.has_point(pointer),17)
		command(LAB,"H","战队分析",false,LAB.has_point(pointer),17)
		if pinned.is_empty():
			caption("已收集  %d / %d" % [journey.collection().size(),Species.WILD.size()],PIN.get_center(),17,SUB)
		else:
			command(PIN,"","对比  %s  ×" % _member_name(pinned),false,PIN.has_point(pointer),16)
	command(BACK,"Esc","返回")
	if box_mode: _draw_storage()
	else: _draw_team()
	shell(Rect2(624,129,572,529),PALE)
	if _count() == 0:
		bell(Vector2(910,309),4)
		var empty := units.is_empty()
		caption("仓库里还没有精灵" if empty else "没有符合条件的伙伴",Vector2(910,391),24,TEXT)
		caption("队伍满员后，新伙伴会自动来到这里。" if empty else "按 Z 重置筛选，查看全部伙伴。",Vector2(910,439),18,SUB,regular)
		if note: badge(Rect2(659,475,502,32),note,SUN,17,RUST)
	else:
		_selected(units[index])
	if dragging and drag_slot >= 0:
		var unit: Dictionary = journey.storage[drag_slot] if drag_box else team[drag_slot]
		var at := pointer.clamp(Vector2(54,55),Vector2(1226,665))
		tile(Rect2(at-Vector2(43,43),Vector2(86,86)),true)
		_portrait(unit,at,Vector2(72,70))


func _member_name(u: Dictionary) -> String:
	return u.nickname if u.get("nickname", "") != "" else Forms.title(u.id, 0)


func _draw_team() -> void:
	for i in 6:
		var slot := i
		var r := _row(i)
		if slot >= team.size():
			plaque(r,WASH,8)
			caption("空位",r.get_center(),16,SUB,regular)
			continue
		var u: Dictionary = team[slot]
		var focus := index == slot
		var p := r.position
		tile(r,focus,r.has_point(pointer))
		cap(Rect2(p+Vector2(12,22),Vector2(28,28)),str(i+1))
		_portrait(u,p+Vector2(78,36),Vector2(61,56),p+Vector2(103,14))
		if u.get("favorite",false): _star(p+Vector2(47,13))
		if u.get("locked",false): _padlock(p+Vector2(47,57))
		var title := _member_name(u)
		caption(title,p+Vector2(167,23),fit_px(title,109,20),TEXT)
		var loan: bool = u.get("loan", false)
		var level := "Lv.%d" % u.get("level",1)
		if loan: level += " · 借用"
		caption(level,p+Vector2(167,49),fit_px(level,109,16),RUST if loan else SUB)
		badge(Rect2(p+Vector2(227,20),Vector2(34,32)),u.element,Color(TYPES[u.element]),17)
		caption("%d / %d HP" % [u.hp,u.max_hp],p+Vector2(341,25),16,TEXT)
		bar(Rect2(p+Vector2(278,43),Vector2(126,10)),float(u.hp)/u.max_hp,SPRING if u.hp*3>u.max_hp else ACCENT)
		if u.hp <= 0:
			badge(Rect2(p+Vector2(417,20),Vector2(76,32)),"已倒下",SUN,16,RUST)
		elif slot == 0 and not box_mode:
			badge(Rect2(p+Vector2(422,20),Vector2(65,32)),"首发",MINT,17)
		if focus: diamond(p+Vector2(503,36),5,DEEP)
	if exchange < 0:
		hint("Shift + ↑ ↓","排序",Vector2(188,628),false,16)
		caption("拖动调整顺序，拖至仓库存入",Vector2(457,628),16,SUB)
	else:
		hint("↑ ↓","选择伙伴",Vector2(243,628))
		hint("Enter","确认",Vector2(438,628))


func _star(at: Vector2) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at+Vector2.UP.rotated(i*PI/5)*(10 if i%2==0 else 5))
	draw_colored_polygon(points,Color("ffb531"))
	points.append(points[0])
	draw_polyline(points,Color("aa6214"),1.3,true)


func _padlock(at: Vector2) -> void:
	draw_arc(at-Vector2(0,2),4.5,PI,TAU,12,TIDE,2.5,true)
	plaque(Rect2(at-Vector2(7,2),Vector2(14,10)),TIDE,2)
	draw_circle(at+Vector2(0,2),1.7,FOAM)


func _draw_storage() -> void:
	command(ORGANIZE,"G","排序筛选",false,ORGANIZE.has_point(pointer),16)
	tab_key(FILTER_STAR,"V  仅收藏",catalog.favorites,16)
	tab_key(DUPLICATES,"U  重复家族",duplicates,16)
	command(RESET,"Z","重置",false,RESET.has_point(pointer),17)
	command(FILTER_FORM,"M","形态 · "+Collection.FORMS[catalog.appearance],catalog.appearance!=0,FILTER_FORM.has_point(pointer),16)
	var search_text := "搜索原名或昵称"
	if catalog.query != "":
		search_text = catalog.query.left(12) + ("…" if catalog.query.length() > 12 else "")
	command(SEARCH,"/",search_text,catalog.query!="",SEARCH.has_point(pointer),16)
	var tags := PackedStringArray()
	var key: String = Collection.ORDER[catalog.sort_by] if catalog.sort_by else "仓位"
	tags.append(key + (" ↓" if catalog.descending else " ↑"))
	if duplicates: tags.append("重复家族")
	for field in Collection.FIELDS:
		if catalog.filters.has(field): tags.append(Collection.title(field,catalog.filters[field]))
	tags.append("共 %d 只" % _count())
	var summary := "  ·  ".join(tags)
	if heavy.get_string_size(summary,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x > 504:
		summary = "%s  ·  已设 %d 项筛选  ·  共 %d 只" % [tags[0],catalog.filters.size(),_count()]
	caption(summary,Vector2(342,226),fit_px(summary,504,15),SUB)
	for i in 6:
		var r := _row(i)
		var n := _page()*6+i
		if n >= _count():
			tile(r,false,dragging and r.has_point(pointer),WASH)
			diamond(r.get_center(),4,LINE)
			continue
		var u: Dictionary = journey.storage[visible_slots[n]]
		var p := r.position
		var title := _member_name(u)
		tile(r,index == visible_slots[n],r.has_point(pointer))
		_portrait(u,p+Vector2(60,40),Vector2(64,62),p+Vector2(17,51))
		cap(Rect2(p+Vector2(8,8),Vector2(23,23)),str(i+1),false,14)
		if u.get("favorite",false): _star(p+Vector2(145,17))
		if u.get("locked",false): _padlock(p+Vector2(119,16))
		if u.get("loan",false): badge(Rect2(p+Vector2(74,5),Vector2(36,20)),"借用",SUN,14,RUST)
		caption("Lv.%d" % u.level,p+Vector2(124,35),15,TEXT)
		badge(Rect2(p+Vector2(92,47),Vector2(68,22)),u.element+" · "+Collection.STAGES[Collection.stage(u)],Color(TYPES[u.element]),14)
		caption(title,p+Vector2(83,81),fit_px(title,149,17),TEXT)
		bar(Rect2(p+Vector2(18,94),Vector2(130,6)),float(u.hp)/u.max_hp,SPRING if u.hp*3>u.max_hp else ACCENT)
	caption("出战队伍", Vector2(131,481),18,TEXT)
	caption("拖至队员交换，拖至空位入队",Vector2(463,481),16,SUB)
	for i in 6:
		var r := _bench(i)
		var p := r.position
		tile(r,dragging and r.has_point(pointer),r.has_point(pointer),WASH if i >= team.size() else FOAM)
		if i >= team.size():
			caption("空位",r.get_center(),16,SUB)
			continue
		var u: Dictionary = team[i]
		_portrait(u,p+Vector2(41,34),Vector2(61,52))
		caption("Lv.%d" % u.level if u.hp else "倒下",p+Vector2(41,70),15,SUB if u.hp else RUST)
		if u.get("favorite",false): _star(p+Vector2(67,13))
	var pages := maxi(1,ceili(_count()/6.0))
	if _page() > 0: command(PREV,"","上一页",false,PREV.has_point(pointer),16)
	else: badge(PREV,"上一页",WASH,16,SUB)
	if _page()+1 < pages: command(NEXT,"","下一页",false,NEXT.has_point(pointer),16)
	else: badge(NEXT,"下一页",WASH,16,SUB)
	command(ARRANGE,"L","整理仓位",false,ARRANGE.has_point(pointer),17)
	caption("%d / %d" % [_page()+1,pages],Vector2(425,628),18,SUB)


func _selected(u: Dictionary) -> void:
	var tone := Color(TYPES[u.element])
	var title := _member_name(u)
	caption(title,Vector2(910,165),fit_px(title,187,28),TEXT)
	var origin: String = u.name+"   ·   " if title != u.name else ""
	var phase: String = origin+Collection.STAGES[Collection.stage(u)]+"   ·   Lv.%d" % u.get("level",1)
	caption(phase,Vector2(910,195),fit_px(phase,190,16),SUB)
	if exchange < 0:
		command(GEAR,"E",Gear.name_of(u.get("gear","")) if u.get("gear","") else "穿戴装备",false,GEAR.has_point(pointer),16)
		command(REPLAY,"R","进化预览",false,false,17)
	medallion(Vector2(910,277),69,tone)
	_portrait(u,Vector2(910,277),Vector2(239,130))
	if box_mode and families.get(u.id,0)>1:
		badge(Rect2(1044,241,123,31),"同族 %d 只" % families[u.id],GLASS,16,TIDE)
		caption("含出战队伍",Vector2(1105,300),15,SUB)
	if u.get("loan",false):
		badge(Rect2(659,218,116,32),"借用伙伴",SUN,17,RUST)
		caption("喷泉北侧研究所",Vector2(717,271),16,TIDE)
		caption("找研究员按 A",Vector2(717,296),16,TIDE)
		caption("查看收养委托",Vector2(717,321),16,TIDE)
	elif u.get("rare",false):
		badge(Rect2(659,239,116,32),"珍稀伙伴",SUN,17,RUST)
		caption(preload("unit_portrait.gd").Catalog.Source.STORY[u.id][0],Vector2(717,294),17,TIDE)
	else:
		badge(Rect2(659,261,116,32),"正式伙伴",MINT,17,TIDE)
	badge(Rect2(679,350,84,32),u.element+"属性",tone,17)
	caption("速度  %d" % u.speed,Vector2(855,366),18,TEXT)
	caption("HP   %d / %d" % [u.hp,u.max_hp],Vector2(1040,366),18,TEXT)
	divider(661,389,497)
	var data: Array = Species.DATA[u.id]
	var description: String = data[6]
	if u.get("stage",0) > 0: description = "初形记录   " + description
	var ultimate:=Ultimate.info(u.id)
	if not ultimate.is_empty():
		var state:="已解锁" if u.get("level",1)>=Ultimate.LEVEL else "Lv.%d 解锁"%Ultimate.LEVEL
		description="终极技  %s   ·   %s   ·   %s"%[ultimate.name,ultimate.role,state]
	if note:
		badge(Rect2(659,393,502,30),note,SUN,17,RUST)
	else:
		caption(description,Vector2(910,408),fit_px(description,527,17,regular),SUB,regular)
	var names := PackedStringArray()
	if u.has("moves"):
		var available := Growth.skills(u)
		for move in u.moves: names.append(Growth.skill_label(available[move]))
	else: names = PackedStringArray(["撞击",data[4],"防御",data[5]])
	var label := "  ·  ".join(names)
	caption(label,Vector2(910,438),fit_px(label,512,17),TEXT)
	if exchange < 0:
		var marked: bool = u.get("favorite",false)
		command(FAVORITE,"F","已收藏" if marked else "收藏",marked,FAVORITE.has_point(pointer),16)
		var locked: bool = u.get("locked",false)
		command(LOCK,"K","解锁" if locked else "锁定",locked,LOCK.has_point(pointer),16)
		command(RENAME,"N","昵称",false,RENAME.has_point(pointer),16)
		var action_label := "选作对比" if pinned.is_empty() else ("取消对比" if is_same(u,pinned) else "查看对比")
		command(COMPARE,"C",action_label,not pinned.is_empty(),COMPARE.has_point(pointer),16)
		var free := Growth.free_points(u)
		command(DETAILS,"I","详情与培养" if not free else "培养  +%d 点" % free,false,DETAILS.has_point(pointer),17)
		command(ADVICE,"B","推荐配招",false,ADVICE.has_point(pointer),16)
		command(APPEARANCE,"Y","外观与来历",false,APPEARANCE.has_point(pointer),17)
	var action := "设为首发"
	if box_mode: action = "交换队员" if team.size() >= 6 else "加入队伍"
	if exchange >= 0: action = "确认交换"
	command(PRIMARY,"Enter",action,true,false,20)
	if exchange >= 0: command(EXTRA,"Esc","取消")
	elif box_mode: command(EXTRA,"Tab","查看队伍")
	else: command(EXTRA,"X","存入仓库")


# 战斗换人沿用原版绘制与信息布局，不使用探索配色。
func _draw_switch() -> void:
	draw_rect(VIEW,Color("071b36bd"))
	panel(Rect2(55,39,1170,638),Color("102f48"),GOLD)
	var units := _group()
	caption("选择出战队员",Vector2(211,90),28,PAPER)
	caption("换人消耗一次行动，各自保留 EP",Vector2(717,90),18,TEAL)
	_button(BACK,"Esc  返回")
	for i in 6:
		var slot := 6*_page()+i
		var r := _row(i)
		var p := r.position
		if slot >= units.size():
			plaque(r,Color("173c55"),8)
			caption("—",r.get_center(),20,Color("577389"))
			continue
		var u: Dictionary = units[slot]
		var focus := index == slot
		panel(r,Color("205773") if focus else BLUE,GOLD if focus else Color("50748a"),false)
		caption(str(i+1),p+Vector2(25,35),17,GOLD if focus else WHITE)
		_portrait(u,p+Vector2(75,36),Vector2(66,55))
		caption(u.name,p+Vector2(160,24),mini(20,floori(89.0/u.name.length())),WHITE)
		caption("Lv.%d" % u.get("level",1),p+Vector2(160,49),15,TEAL)
		diamond(p+Vector2(223,35),18,Color(TYPES[u.element]))
		caption(u.element,p+Vector2(223,35),16,INK)
		caption("%d / %d HP" % [u.hp,u.max_hp],p+Vector2(320,26),16,WHITE)
		draw_rect(Rect2(p+Vector2(261,42),Vector2(118,10)),INK)
		draw_rect(Rect2(p+Vector2(261,42),Vector2(118.0*u.hp/u.max_hp,10)),TEAL if u.hp*3>u.max_hp else GOLD)
		var tag := ""
		if u.hp <= 0: tag = "已倒下"
		else: tag = "在场" if active == slot else "%d EP" % u.ep
		caption(tag,p+Vector2(449,35),18,GOLD if u.hp else Color("ff9e91"))
	if units.size() > 6:
		_button(PREV,"上一页",false,16)
		_button(NEXT,"下一页",false,16)
		caption("%d / %d" % [_page()+1,ceili(units.size()/6.0)],Vector2(342,628),17,WHITE)
	else:
		caption("↑ ↓ 选择队员      Enter 确认",Vector2(342,627),18,PAPER)
	panel(Rect2(624,129,572,529),BLUE,Color("6cabb5"),false)
	var u: Dictionary = units[index]
	var data: Array = Species.DATA[u.id]
	caption(u.name,Vector2(910,168),30,GOLD,title_face)
	_portrait(u,Vector2(910,291),Vector2(291,190))
	caption("%s属性      速度 %d      HP  %d / %d" % [u.element,u.speed,u.hp,u.max_hp],Vector2(910,412),19,TEAL)
	caption(data[6],Vector2(910,457),mini(17,floori(535.0/maxi(1,data[6].length()))),PAPER,regular)
	var names := PackedStringArray()
	if u.has("moves"):
		var available := Growth.skills(u)
		for move in u.moves: names.append(Growth.skill_label(available[move]))
	else: names = PackedStringArray(["撞击",data[4],"防御",data[5]])
	var lineup := "  ·  ".join(names)
	caption(lineup,Vector2(910,490),fit_px(lineup,512,17),WHITE)
	if note:
		plaque(Rect2(659,432,499,45),BLUE)
		caption(note,Vector2(910,454),18,GOLD)
	_button(PRIMARY,"确认换人",true,22)
	_button(EXTRA,"取消")
