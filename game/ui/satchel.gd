extends "res://ui/porcelain.gd"
## 道具从 Journey 的同一份状态读写。确认使用后由主场景保存并播放可能发生的进化。
signal closed
signal used

const Forms = preload("../core/forms.gd")
const Roster = preload("../art/duel/roster.gd")
const Supplies := preload("../core/supplies.gd")
const Icons := preload("supply_icons.gd")
const ITEMS := Supplies.IDS
const PAGES := [[0,1,2,3],[4,5,6],[7,8]]
const CATEGORIES := ["常用","进阶药品","捕获铃"]
const CRYSTAL_SOURCES := "灯塔寄居蟹首胜、拾取潮钟遗窟隐藏宝箱、潮钟巨龟首胜，各得 1 块潮晶。"
const TINT := [Color("ffe3d9"),Color("fff1c0"),Color("d0f4f3"),Color("ffe8c0"),
	Color("ffd8cc"),Color("c9f7e8"),Color("eae1ff"),Color("cbeefb"),Color("ffdcd5")]
const BACK := Rect2(1057,44,149,49)
const APPLY := Rect2(104,557,411,61)

var journey
var item := 0
var slot := 0
var targeting := false
var note := ""
var pointer := Vector2(-1,-1)
var pulse := 0.0


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if pulse <= 0: return
	pulse = maxf(0,pulse - delta*1.65)
	queue_redraw()


func _page() -> int:
	return 0 if item < 4 else (1 if item < 7 else 2)


func _tab(i: int) -> Rect2:
	return Rect2(98+i*146,111,132,38)


func _cell(i: int) -> Rect2:
	var n := i if i < 4 else (i-4 if i < 7 else i-7)
	return Rect2(98+n%2*219,159+floori(n/2.0)*163,204,151)


func _count(i: int) -> int:
	return Supplies.count(journey.bag,ITEMS[i])


func _single() -> bool:
	return ITEMS[item] in ["potion","revive","tonic","crystal"]


func _row(i: int) -> Rect2:
	return Rect2(588,160+77*i,594,70)


func _can(i: int) -> bool:
	if i < 0 or i >= journey.party.size() or _count(item) <= 0: return false
	var unit: Dictionary = journey.party[i]
	match item:
		0,4,5: return unit.hp > 0 and unit.hp < unit.max_hp
		1: return unit.hp == 0
		2:
			var required := Forms.crystal_level(unit.id,unit.get("stage",0))
			return required > 0 and unit.level >= required
	return false


func _first_target() -> int:
	for i in journey.party.size():
		if _can(i): return i
	return -1


func _crystal_block(unit: Dictionary) -> String:
	var required := Forms.crystal_level(unit.id,unit.get("stage",0))
	if unit.id in Forms.AWAKEN and unit.get("stage",0)==0: return "%s要完成列传才能觉醒，无需潮晶。" % unit.name
	if not required: return "%s已达终形，无需使用潮晶。" % unit.name
	return "%s至少要到 %d 级才能使用潮晶，还差 %d 级。" % [unit.name,required,required-unit.level]


func _prompt() -> String:
	if item == 2:
		if journey.bag.crystal <= 0: return "暂无潮晶。"
		for unit in journey.party:
			if (unit.id in Forms.AWAKEN and unit.get("stage",0)==0) or Forms.crystal_level(unit.id,unit.get("stage",0)) > unit.level:
				return _crystal_block(unit)
		return "队里的伙伴都已达到终形。"
	if _count(item) <= 0: return "库存不足，可到药店补充。" if item != 3 else "暂无宝箱。"
	return "队里没有倒下的伙伴。" if item == 1 else "队里没有需要治疗的伙伴。"


func _status() -> String:
	if item == 2 and journey.bag.crystal <= 0:
		return note + "   " + CRYSTAL_SOURCES if note else CRYSTAL_SOURCES
	if note: return note
	if targeting: return "方向键选择伙伴    ·    Esc 取消选择"
	if item == 2: return CRYSTAL_SOURCES
	if item >= 7: return "在野生对战中切换捕获铃。每次实际投掷消耗一个特殊铃，用尽后改用普通潮铃。"
	if item == 6: return "出战伙伴受到负面状态时，可在战斗的道具菜单使用。"
	if item == 5: return "群体回血药只作用于当前队伍，不影响仓库。"
	if item == 3: return "战斗外开箱    ·    道具自动堆叠"
	return "旅行和战斗均可使用    ·    道具自动堆叠"


func _select(index: int) -> void:
	item = index
	targeting = false
	note = ""
	queue_redraw()


func _accept() -> void:
	if ITEMS[item] in Supplies.BATTLE_ONLY: return
	if not targeting and _single():
		var first := _first_target()
		if first >= 0:
			slot = first
			targeting = true
			note = ""
		else:
			note = _prompt()
		queue_redraw()
		return
	# 点击队员和方向键切换都可选到未达等级的伙伴，确认时重新检查。
	if item == 2 and not _can(slot):
		if slot < 0 or slot >= journey.party.size():
			targeting = false
			note = "请重新选择伙伴。"
		elif journey.bag.crystal <= 0:
			targeting = false
			note = _prompt()
		else:
			note = _crystal_block(journey.party[slot])
			targeting = _first_target() >= 0
		queue_redraw()
		return
	var before := _count(item)
	note = journey.use_item(ITEMS[item],slot if targeting else -1)
	if _count(item) < before:
		pulse = 1.0
		targeting = false
		used.emit()
	queue_redraw()


func _back() -> void:
	if targeting: _select(item)
	else: closed.emit()


func handle(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		pointer = event.position
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_back()
			return
		if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			_select(PAGES[posmod(_page()+(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1),PAGES.size())][0])
			return
		if event.button_index != MOUSE_BUTTON_LEFT or event.double_click: return
		var pos: Vector2 = event.position
		if BACK.has_point(pos):
			closed.emit()
			return
		for i in PAGES.size():
			if _tab(i).has_point(pos):
				_select(PAGES[i][0])
				return
		for i in PAGES[_page()]:
			if _cell(i).has_point(pos):
				_select(i)
				return
		if APPLY.has_point(pos):
			_accept()
			return
		if not _single(): return
		for i in journey.party.size():
			if _row(i).has_point(pos):
				slot = i
				targeting = true
				_accept()
				return
	elif event is InputEventKey and event.pressed and not event.echo:
		pointer = Vector2(-1,-1)
		var key: int = event.keycode
		if key == KEY_I: closed.emit()
		elif key == KEY_ESCAPE: _back()
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: _accept()
		elif key >= KEY_1 and key <= KEY_9: _select(key-KEY_1)
		elif key in [KEY_Q,KEY_E,KEY_TAB,KEY_PAGEUP,KEY_PAGEDOWN]:
			var direction := -1 if key in [KEY_Q,KEY_PAGEUP] else 1
			_select(PAGES[posmod(_page()+direction,PAGES.size())][0])
		else:
			var offset := 0
			if key in [KEY_LEFT,KEY_A]: offset = -1
			if key in [KEY_RIGHT,KEY_D]: offset = 1
			if key in [KEY_UP,KEY_W]: offset = -1 if targeting else -2
			if key in [KEY_DOWN,KEY_S]: offset = 1 if targeting else 2
			if offset == 0: return
			if targeting:
				slot = posmod(slot+offset,journey.party.size())
				note = ""
				queue_redraw()
			else:
				var cells: Array = PAGES[_page()]
				if cells.size() == 2: offset = signi(offset)
				_select(cells[posmod(cells.find(item)+offset,cells.size())])


func _draw() -> void:
	draw_rect(VIEW,SCRIM)
	shell(Rect2(60,27,1160,643))
	draw_set_transform(Vector2(112,69),0,Vector2(1.5,1.5))
	CoastHud.bag(self,Vector2.ZERO)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	caption("旅行背包",Vector2(228,68),32,TEXT)
	badge(Rect2(350,51,152,36),"容量   ∞   无限",GLASS,17,TIDE)
	caption("随行伙伴",Vector2(643,72),24,TEXT)
	badge(Rect2(724,53,83,36),"%d / 6" % journey.party.size(),GLASS,18,TIDE)
	divider(94,101,1091)
	diamond(Vector2(558,101),5,RIM)
	draw_rect(Rect2(557,111,1,508),LINE)
	command(BACK,"Esc","返回",false,BACK.has_point(pointer))
	hint("Q / E","分类",Vector2(930,71),false,16)
	for i in PAGES.size(): tab_key(_tab(i),CATEGORIES[i],_page()==i,17)
	if item == 2:
		caption("当前伙伴",Vector2(739,128),17,SUB)
		caption("下一形态",Vector2(897,128),17,SUB)
		caption("潮晶条件",Vector2(1075,128),17,SUB)
	else:
		var tip := "选择使用对象" if targeting else ("宝箱可以直接打开" if item == 3 else "点击伙伴可直接使用")
		if item == 5: tip = "全队治疗预览  ·  倒下的伙伴不受影响"
		if ITEMS[item] in Supplies.BATTLE_ONLY: tip = "仅限战斗中使用"
		caption(tip,Vector2(880,128),18,TIDE if targeting else SUB)
	for i in PAGES[_page()]: _item(i)
	if _page() == 1:
		plaque(_cell(3),WASH,8)
		caption("药品补给",Vector2(419,373),19,TIDE)
		caption("可在药店购买",Vector2(419,413),16,SUB)
	elif _page() == 2:
		plaque(Rect2(98,322,423,151),WASH,8)
		bell(Vector2(169,396),4)
		caption("普通潮铃  ·  无限",Vector2(357,367),20,TIDE)
		caption("野生对战中可随时选用",Vector2(357,403),16,SUB)
		caption("捕获率最高为 100%",Vector2(357,434),16,SUB)
	for i in 6: _unit(i)
	var info: String = Supplies.DATA[ITEMS[item]].desc
	caption(info,Vector2(310,500 if item == 2 else 515),fit_px(info,432,18,regular),TEXT,regular)
	var crystal_ready := item == 2 and _first_target() >= 0
	if item == 2:
		var detail := "进化后保留等级与招式。"
		if crystal_ready: detail += "点击符合条件的伙伴即可使用。"
		caption(detail,Vector2(310,531),fit_px(detail,432,16,regular),SUB,regular)
	var action := "打开宝箱" if item == 3 else ("确认使用" if targeting else "选择伙伴")
	if item == 5: action = "全队治疗"
	if ITEMS[item] in Supplies.BATTLE_ONLY:
		badge(APPLY,"战斗中使用" if item == 6 else "野生对战中投掷",WASH,18,TIDE)
	elif item == 2 and not crystal_ready:
		badge(APPLY,"暂无潮晶" if journey.bag.crystal <= 0 else "暂无符合条件的伙伴",WASH,19,SUB)
	elif item == 2 and targeting and not _can(slot):
		hint("↑ ↓","改选伙伴",APPLY.get_center(),false,18)
	else:
		command(APPLY,"Enter",action,true,APPLY.has_point(pointer),20)
	var status := _status()
	caption(status,Vector2(640,643),fit_px(status,1040,17),RUST if note else SUB)


func _item(i: int) -> void:
	var r := _cell(i)
	var active := i == item
	var ink: Color = TINT[i]
	tile(r,active,r.has_point(pointer))
	var at := r.position
	cap(Rect2(at+Vector2(13,13),Vector2(27,27)),str(i+1),false,15)
	# 大库存把完整数量独占一行，避免缩到看不清或挤到物品名。
	var count := "× %d" % _count(i)
	var wide := heavy.get_string_size(count,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x > 78
	var radius := 30 if wide else 46
	var side := radius * (2.1 + (sin(pulse*PI)*0.25 if active else 0.0))
	var center := at + Vector2(102,73 if wide else 61)
	var rect := Rect2(center-Vector2.ONE*side/2,Vector2.ONE*side)
	var title := Supplies.name_of(ITEMS[i])
	draw_circle(center,radius,ink)
	draw_texture_rect(Icons.icon(ITEMS[i]),rect,false,Color.WHITE if _count(i) else Color("ffffff80"))
	if wide:
		caption(title,at+Vector2(102,24),17,TEXT)
		badge(Rect2(at+Vector2(7,110),Vector2(190,32)),count,ink,17)
	else:
		caption(title,at+Vector2(55,126),fit_px(title,90,20),TEXT)
		badge(Rect2(at+Vector2(102,110),Vector2(86,32)),count,ink,18)
	if active and pulse > 0:
		for j in 8:
			var v := Vector2.from_angle(TAU*j/8)
			star(center+v*(radius-4+23*(1-pulse)),7*pulse,RIM)


func _unit(i:int) -> void:
	var r := _row(i)
	var at := r.position
	var focus := i == slot and targeting
	var on: bool = i < journey.party.size()
	if not on:
		plaque(r,WASH,8)
		caption("空位",r.get_center(),16,SUB,regular)
		return
	var usable := _can(i)
	tile(r,focus,r.has_point(pointer) and _single())
	var u: Dictionary = journey.party[i]
	var tex := preload("unit_portrait.gd").texture(u)
	if tex:
		var extent := tex.get_size() * (55.0 / maxf(tex.get_width(),tex.get_height()))
		draw_texture_rect(tex,Rect2(at+Vector2(46,34)-extent/2,extent),false)
	caption(u.name,at+Vector2(151,23),fit_px(u.name,138,19),TEXT)
	caption("Lv.%d" % u.level,at+Vector2(151,49),16,SUB)
	if focus: diamond(at+Vector2(574,35),6,DEEP)
	if item == 2:
		_crystal_row(u,at,usable)
		return
	caption("%d / %d HP" % [u.hp,u.max_hp],at+Vector2(309,24),17,TEXT)
	bar(Rect2(at+Vector2(231,43),Vector2(156,10)),float(u.hp)/u.max_hp,SPRING if u.hp>u.max_hp*0.25 else ACCENT)
	var desc := "倒下" if u.hp==0 else ("健康" if u.hp==u.max_hp else "受伤")
	if usable:
		var amount := 150 if item == 4 else (40 if item == 5 else 50)
		desc = ("复活   " if item == 1 else "") + "+%d HP" % (ceili(u.max_hp/2.0) if item==1 else mini(amount,u.max_hp-u.hp))
	if usable:
		badge(Rect2(at+Vector2(414,18),Vector2(145,34)),desc,MINT,17)
	else: caption(desc,at+Vector2(487,35),fit_px(desc,145,17),SUB)


func _crystal_row(u: Dictionary, at: Vector2, usable: bool) -> void:
	var stage: int = u.get("stage",0)
	var required := Forms.crystal_level(u.id,stage)
	var box := Rect2(at+Vector2(414,18),Vector2(145,34))
	if not required:
		caption("列传觉醒" if stage==0 and u.id in Forms.AWAKEN else "已达终形",at+Vector2(309,35),17,SUB)
		badge(box,"无需潮晶",WASH,16,SUB)
		return
	var next := Forms.title(u.id,stage+1)
	caption(next,at+Vector2(309,23),fit_px(next,159,18),TEXT)
	caption("%d 级自动进化" % Forms.threshold(u.id,stage),at+Vector2(309,49),16,SUB)
	if u.level < required:
		badge(box,"需达到 %d 级" % required,SUN,16,RUST)
	elif usable:
		badge(box,"%d 级起可用" % required,MINT,17,TIDE)
	else:
		badge(box,"%d 级起 · 缺潮晶" % required,WASH,16,SUB)
