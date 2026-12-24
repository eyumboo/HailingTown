extends "res://ui/station_skin.gd"
## 探索时整理队伍与仓库，战斗时只选择换入者。

signal closed
signal changed
signal chosen(slot: int)

const Roster = preload("res://art/duel/roster.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const DETAILS := Rect2(802,514,216,45)
var detail

const TEAM := Rect2(84,62,250,54)
const BOX := Rect2(350,62,250,54)
const BACK := Rect2(1042,62,154,54)
const PRIMARY := Rect2(690,573,233,62)
const EXTRA := Rect2(944,573,202,62)
const PREV := Rect2(84,608,93,40)
const NEXT := Rect2(507,608,93,40)
const TYPES := {"水":"82dbfa","火":"ff9a65","风":"89edd9","土":"ffbc7e","雷":"ffe78d","木":"b5ed79"}
var journey
var team: Array
var active := -1
var box_mode := false
var index := 0
var exchange := -1
var note := ""


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func browse(progress) -> void:
	journey = progress
	team = progress.party
	queue_redraw()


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
	return floori(index / 6.0)


func _row(i: int) -> Rect2:
	return Rect2(84,129+i*79,516,72)


func _tab(book: bool) -> void:
	if active >= 0: return
	exchange = -1
	box_mode = book
	index = 0
	note = ""
	queue_redraw()


func _select(i: int) -> void:
	if i >= 0 and i < _group().size():
		index = i
		note = ""
		queue_redraw()


func _back() -> void:
	if exchange >= 0:
		var previous := exchange
		_tab(true)
		_select(previous)
	else:
		closed.emit()


func _accept() -> void:
	if _group().is_empty(): return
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
	if active >= 0 or exchange >= 0 or _group().is_empty(): return
	detail = preload("growth_view.gd").new()
	add_child(detail)
	detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail.show_unit(_group()[index])
	detail.changed.connect(changed.emit)
	detail.closed.connect(_dismiss)


func _dismiss() -> void:
	detail.queue_free()
	detail = null
	queue_redraw()


func handle_input(event: InputEvent) -> void:
	if detail != null:
		detail.handle(event)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		if BACK.has_point(pos): _back()
		elif DETAILS.has_point(pos): _inspect()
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
	elif key == KEY_X: _deposit()
	elif key in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]: _accept()
	elif key >= KEY_1 and key <= KEY_6:
		var target := _page()*6+key-KEY_1
		_select(target)
		if active >= 0 and index == target: _accept()
	elif not _group().is_empty():
		if key in [KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D]: _select((index+1)%_group().size())
		if key in [KEY_UP,KEY_W,KEY_LEFT,KEY_A]: _select(posmod(index-1,_group().size()))
		if key == KEY_PAGEUP: _select((_page()-1)*6)
		if key == KEY_PAGEDOWN: _select((_page()+1)*6)


func _button(rect: Rect2, label: String, focus := false, font_size := 20) -> void:
	panel(rect,GOLD if focus else BLUE,WHITE if focus else Color("6797aa"),false)
	caption(label,rect.get_center(),font_size,INK if focus else WHITE)


func _portrait(unit: Dictionary, at: Vector2, limit: Vector2) -> void:
	var art := Roster.texture(unit.id)
	var dimensions := art.get_size()
	dimensions *= minf(limit.x/dimensions.x,limit.y/dimensions.y)
	draw_texture_rect(art,Rect2(at-dimensions/2,dimensions),false,Color.WHITE if unit.hp else Color("94a7b5"))


func _draw() -> void:
	if team.is_empty(): return
	draw_rect(VIEW,Color("071b36bd"))
	panel(Rect2(55,39,1170,638),Color("102f48"),GOLD)
	var units := _group()
	if active >= 0:
		caption("选择出战队员",Vector2(211,90),28,PAPER)
		caption("换人消耗一次行动，各自保留 EP",Vector2(717,90),18,TEAL)
	elif exchange >= 0:
		caption("用 %s 与哪位队员交换？" % journey.storage[exchange].name,Vector2(354,90),24,PAPER)
	else:
		_button(TEAM,"出战队伍   %d / 6" % team.size(),not box_mode)
		_button(BOX,"仓库   %d    Tab" % journey.storage.size(),box_mode)
		caption("滨海草原  ·  已收集 %d / 6" % journey.collection().size(),Vector2(812,89),20,TEAL)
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
		caption(u.name,p+Vector2(160,24),20,WHITE)
		caption("Lv.%d" % u.get("level",1),p+Vector2(160,49),15,TEAL)
		diamond(p+Vector2(223,35),18,Color(TYPES[u.element]))
		caption(u.element,p+Vector2(223,35),16,INK)
		caption("%d / %d HP" % [u.hp,u.max_hp],p+Vector2(320,26),16,WHITE)
		draw_rect(Rect2(p+Vector2(261,42),Vector2(118,10)),INK)
		draw_rect(Rect2(p+Vector2(261,42),Vector2(118.0*u.hp/u.max_hp,10)),TEAL if u.hp*3>u.max_hp else GOLD)
		var tag := ""
		if u.hp <= 0: tag = "已倒下"
		elif active >= 0: tag = "在场" if active == slot else "%d EP" % u.ep
		elif slot == 0 and not box_mode: tag = "首发"
		caption(tag,p+Vector2(449,35),18,GOLD if u.hp else Color("ff9e91"))
	if units.size() > 6:
		_button(PREV,"上一页",false,16)
		_button(NEXT,"下一页",false,16)
		caption("%d / %d" % [_page()+1,ceili(units.size()/6.0)],Vector2(342,628),17,WHITE)
	else:
		caption("↑ ↓ 选择队员      Enter 确认",Vector2(342,627),18,PAPER)
	panel(Rect2(624,129,572,529),BLUE,Color("6cabb5"),false)
	if units.is_empty():
		bell(Vector2(912,309),4)
		caption("仓库里还没有精灵",Vector2(912,391),24,WHITE)
		caption("队伍满员后，新伙伴会自动来到这里。",Vector2(912,439),18,PAPER)
		return
	var u: Dictionary = units[index]
	var data: Array = Species.DATA[u.id]
	caption(u.name,Vector2(910,168),30,GOLD,title_face)
	_portrait(u,Vector2(910,291),Vector2(291,190))
	caption("%s属性      速度 %d      HP  %d / %d" % [u.element,u.speed,u.hp,u.max_hp],Vector2(910,412),19,TEAL)
	caption(data[6],Vector2(910,457),17,PAPER,regular)
	var names := PackedStringArray()
	if u.has("moves"):
		var available := Growth.skills(u)
		for move in u.moves: names.append(available[move].name)
	else: names = PackedStringArray(["撞击",data[4],"防御",data[5]])
	caption("  ·  ".join(names),Vector2(910,490),17,WHITE)
	if active < 0 and exchange < 0:
		_button(DETAILS,"I    详情与培养",false,18)
		var free := Growth.free_points(u)
		if free: caption("+%d 点" % free,Vector2(1078,537),16,GOLD)
	if note:
		plaque(Rect2(659,432,499,45),BLUE)
		caption(note,Vector2(910,454),18,GOLD)
	var action := "设为首发"
	var extra := "X  存入仓库"
	if active >= 0 or exchange >= 0:
		action = "确认换人" if active >= 0 else "确认交换"
		extra = "取消"
	elif box_mode:
		action = "交换队员" if team.size() >= 6 else "加入队伍"
		extra = "查看队伍"
	_button(PRIMARY,action,true,22)
	_button(EXTRA,extra)
