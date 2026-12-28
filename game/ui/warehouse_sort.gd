extends "res://ui/porcelain.gd"
## 仅对进入预览时可见的仓位重排。按确认前不会改动仓库。
signal closed(applied: bool)

const Collection := preload("../core/collection.gd")
const Roster := preload("../art/duel/roster.gd")
const CRITERIA := [3,1,2,4]
const LABELS := ["家族","等级","属性","阶段"]
const BACK := Rect2(962,73,150,48)
const REVERSE := Rect2(912,146,200,47)
const PREV := Rect2(171,577,124,50)
const NEXT := Rect2(433,577,124,50)
const APPLY := Rect2(844,577,268,50)
const PER_PAGE := 5
var trip
var snapshot: Array
var slots: Array[int]
var order: Array
var method := 0
var descending := false
var page := 0
var changes := 0
var notice := ""
var pointer := Vector2(-1,-1)
var done := false


func open(journey, visible_slots: Array[int], catalog: Collection) -> void:
	trip = journey
	snapshot = trip.storage.duplicate()
	slots = visible_slots.duplicate()
	slots.sort()
	method = maxi(0,CRITERIA.find(catalog.sort_by))
	descending = catalog.descending
	_preview()


func _preview() -> void:
	var sort := Collection.new()
	sort.sort_by = CRITERIA[method]
	sort.descending = descending
	var subset := []
	for i in slots: subset.append(snapshot[i])
	var indices := sort.slots(subset)
	order = range(snapshot.size())
	changes = 0
	for i in slots.size():
		order[slots[i]] = slots[indices[i]]
		if slots[i]!=order[slots[i]]: changes += 1
	page = 0
	notice = ""
	queue_redraw()


func _apply() -> void:
	if done or changes==0: return
	if snapshot.size()!=trip.storage.size():
		_stale()
		return
	for i in snapshot.size():
		if not is_same(snapshot[i],trip.storage[i]):
			_stale()
			return
	if trip.organize_storage(order):
		done = true
		closed.emit(true)
	else: _stale()


func _stale() -> void:
	notice = "仓库状态已改变，请返回后重新预览。"
	changes = 0
	queue_redraw()


func _tab(i: int) -> Rect2:
	return Rect2(171+182*i,146,171,47)


func _pages() -> int:
	return maxi(1,ceili(slots.size()/float(PER_PAGE)))


func handle(event: InputEvent) -> void:
	if done: return
	var key := KEY_NONE
	var click := false
	if event is InputEventMouseMotion:
		pointer = event.position
		queue_redraw()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.keycode
		pointer = Vector2(-1,-1)
	elif event is InputEventMouseButton and event.pressed and not event.double_click:
		pointer = event.position
		match event.button_index:
			MOUSE_BUTTON_LEFT: click = true
			MOUSE_BUTTON_RIGHT: key = KEY_ESCAPE
			MOUSE_BUTTON_WHEEL_UP: key = KEY_PAGEUP
			MOUSE_BUTTON_WHEEL_DOWN: key = KEY_PAGEDOWN
	else: return
	if key in [KEY_ESCAPE,KEY_L] or (click and BACK.has_point(pointer)):
		done = true
		closed.emit(false)
		return
	if key in [KEY_ENTER,KEY_KP_ENTER] or (click and APPLY.has_point(pointer)):
		_apply()
		return
	if key in [KEY_UP,KEY_PAGEUP] or (click and PREV.has_point(pointer)): page = posmod(page-1,_pages())
	elif key in [KEY_DOWN,KEY_PAGEDOWN] or (click and NEXT.has_point(pointer)): page = (page+1)%_pages()
	elif key == KEY_X or (click and REVERSE.has_point(pointer)):
		descending = not descending
		_preview()
	else:
		if click:
			for i in LABELS.size():
				if _tab(i).has_point(pointer): key = KEY_1+i
		if key >= KEY_1 and key <= KEY_4: method = key-KEY_1
		elif key in [KEY_RIGHT,KEY_TAB,KEY_LEFT]: method = posmod(method + (-1 if key==KEY_LEFT else 1),LABELS.size())
		else: return
		_preview()
	queue_redraw()


func _member(i: int, x: float, y: float) -> void:
	var member: Dictionary = snapshot[i]
	var image := Roster.texture(member.get("art",member.id))
	var extent := image.get_size()
	extent *= 48.0/maxf(extent.x,extent.y)
	draw_texture_rect(image,Rect2(Vector2(x,y)-extent/2,extent),false)
	var name_text := Collection.label(member)
	caption(name_text,Vector2(x+113,y-10),fit_px(name_text,163,17),TEXT)
	var detail := "%s  ·  %s" % [member.element,Collection.STAGES[Collection.stage(member)]]
	caption(detail,Vector2(x+113,y+12),14,SUB)
	caption("Lv.%d" % member.level,Vector2(x+237,y),17,TIDE)
	if member.get("favorite",false): star(Vector2(x+293,y),9,BRASS)
	if member.get("loan",false): badge(Rect2(x+314,y-13,47,26),"借用",SUN,14,RUST)


func _draw() -> void:
	if trip == null: return
	draw_rect(VIEW,SCRIM)
	shell(Rect2(137,47,1006,616))
	caption("仓库整理",Vector2(242,96),27,TEXT)
	caption("只调整当前筛选出的 %d 个仓位，不移除任何伙伴。" % slots.size(),Vector2(632,96),17,TIDE)
	command(BACK,"Esc","取消",false,BACK.has_point(pointer))
	for i in LABELS.size(): tab_key(_tab(i),"%d    %s" % [i+1,LABELS[i]],method==i,18)
	command(REVERSE,"X","倒序 ↓" if descending else "正序 ↑",false,REVERSE.has_point(pointer))
	caption("仓位",Vector2(218,220),16,SUB)
	caption("当前伙伴",Vector2(441,220),16,SUB)
	caption("整理后",Vector2(872,220),16,TIDE)
	for i in PER_PAGE:
		var n := page*PER_PAGE+i
		if n>=slots.size(): break
		var target := slots[n]
		var source: int = order[target]
		var y := 264+60*i
		plaque(Rect2(171,y-27,941,54),GLASS if source!=target else WASH,6)
		var number := str(target+1)
		caption(number,Vector2(218,y),fit_px(number,73,18),TEXT)
		_member(target,283,y)
		caption("→" if source!=target else "＝",Vector2(673,y),20,TIDE if source!=target else SUB)
		_member(source,717,y)
	divider(171,546,941)
	command(PREV,"","上一页",false,PREV.has_point(pointer),17)
	caption("%d / %d" % [page+1,_pages()],Vector2(364,601),17,SUB)
	command(NEXT,"","下一页",false,NEXT.has_point(pointer),17)
	if notice:
		caption(notice,Vector2(849,603),18,RUST)
	elif changes:
		caption("将调整 %d 个仓位" % changes,Vector2(700,602),17,TIDE)
		command(APPLY,"Enter","确认整理",true,APPLY.has_point(pointer))
	else: badge(Rect2(678,577,434,50),"当前仓位已经按此顺序排列",WASH,17,SUB)
