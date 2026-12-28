extends "res://ui/porcelain.gd"
## 金币交易与穿戴共用目录。只有从装备工坊进入时，才能切回购买页。

signal changed
signal closed

const Gear := preload("../core/gear.gd")
const Icons := preload("gear_icons.gd")
const GearEffects := preload("../battle/gear_effects.gd")
const Collection := preload("../core/collection.gd")
const Roster := preload("../art/duel/roster.gd")
const ART := "res://art/life/sprites.gd"
const BACK := Rect2(1068,53,138,49)
const SWITCH := Rect2(536,53,210,49)
const BASE := Rect2(65,130,147,43)
const SPECIAL := Rect2(220,130,147,43)
const ISLAND := Rect2(375,130,147,43)
const ADVANCED := Rect2(530,130,148,43)
const STANDARD := Rect2(65,130,302,43)
const NEW_STOCK := Rect2(376,130,302,43)
const OWNER := Rect2(724,477,462,41)
const PREV := Rect2(721,143,54,65)
const TARGET := Rect2(785,143,338,65)
const NEXT := Rect2(1133,143,54,65)
const ACTION := Rect2(724,534,257,56)
const OTHER := Rect2(993,534,193,56)
const CANCEL := Rect2(417,424,209,51)
const CONFIRM := Rect2(655,424,209,51)
const PICK_BACK := Rect2(840,95,145,48)
const PICK_PREV := Rect2(296,563,180,47)
const PICK_NEXT := Rect2(804,563,180,47)
const PAGES := [0,10,20,26]
const SHOP_PAGE := 12
var trip
var shop := false
var at_smith := false
var index := 0
var target := 0
var members: Array = []
var owners := {}
var stock_ids: Array[int] = []
var buying := false
var choosing := false
var cursor := 0
var note := ""
var pointer := Vector2(-1,-1)
var sprites: Script


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if ResourceLoader.exists(ART): sprites = load(ART)


func setup(progress, in_shop: bool, unit: Dictionary = {}) -> void:
	trip = progress
	shop = in_shop
	at_smith = in_shop
	buying = false
	choosing = false
	note = ""
	stock_ids.clear()
	for i in Gear.IDS.size():
		if Gear.DATA[Gear.IDS[i]].price > 0: stock_ids.append(i)
	members = trip.party + trip.storage
	target = 0
	for i in members.size():
		if is_same(members[i],unit):
			target = i
			break
	_refresh()
	index = 0
	if not shop:
		if _worn() != "": index = Gear.index(_worn())
		else:
			for i in Gear.IDS.size():
				if trip.gear_bag.get(Gear.IDS[i],0) > 0:
					index = i
					break
	queue_redraw()


func _refresh() -> void:
	owners.clear()
	for id in Gear.IDS: owners[id] = []
	for i in members.size():
		var id: String = members[i].get("gear","")
		if owners.has(id): owners[id].append(i)


func _worn() -> String:
	return members[target].get("gear","") if not members.is_empty() else ""


func _id() -> String:
	return Gear.IDS[index]


func _where(i: int) -> String:
	return "队伍 %d" % (i+1) if i<trip.party.size() else "仓库 %d" % (i+1-trip.party.size())


func _cell(i: int) -> Rect2:
	if shop or index>=PAGES[3]: return Rect2(65+311*(i%2),182+79*floori(i/2.0),302,73)
	return Rect2(65+311*(i%2),185+93*floori(i/2.0),302,85)


func _pick_cell(i: int) -> Rect2:
	return Rect2(296+349*(i%2),162+131*floori(i/2.0),338,118)


func _select(i: int) -> void:
	index = posmod(i,Gear.IDS.size())
	if shop and index not in stock_ids: index = stock_ids[0]
	note = ""
	queue_redraw()


func _page_index() -> int:
	if shop: return floori(stock_ids.find(index)/float(SHOP_PAGE))
	for i in range(PAGES.size()-1,0,-1):
		if index>=PAGES[i]: return i
	return 0


func _page_items(page := -1) -> Array:
	if page<0: page = _page_index()
	if shop: return stock_ids.slice(page*SHOP_PAGE,(page+1)*SHOP_PAGE)
	return range(PAGES[page],PAGES[page+1] if page+1<PAGES.size() else Gear.IDS.size())


func _page(page: int) -> void:
	var pages := ceili(stock_ids.size()/float(SHOP_PAGE)) if shop else PAGES.size()
	var items := _page_items(posmod(page,pages))
	_select(items[mini(_page_items().find(index),items.size()-1)])


func _select_target(i: int) -> void:
	if members.is_empty(): return
	target = posmod(i,members.size())
	note = ""
	queue_redraw()


func _owner() -> int:
	var holders: Array = owners[_id()]
	if holders.is_empty(): return -1
	return holders[(holders.find(target)+1)%holders.size()]


func _switch() -> void:
	if not at_smith: return
	shop = not shop
	_select(index)


func _wear(id: String) -> void:
	if members.is_empty(): return
	var old := _worn()
	if trip.wear(members[target],id):
		_refresh()
		note = "已卸下%s，放回装备包。" % Gear.name_of(old) if id=="" else "已穿戴%s。" % Gear.name_of(id)
		if id!="" and old!="": note += "%s已放回。" % Gear.name_of(old)
		changed.emit()
	elif not trip.dive.is_empty(): note = "远征中暂时无法更换装备。"
	elif old!="" and trip.gear_bag.get(old,0)==trip.MAX_COUNT: note = "原装备数量超限，已保留当前穿戴。"
	elif id == "": note = "这位伙伴还未穿戴装备。"
	elif not owners[id].is_empty(): note = "没有闲置件。按 H 找到穿戴者，再按 X 卸下。"
	else: note = "暂无闲置装备，请查看上方获取途径。"
	queue_redraw()


func _action() -> void:
	if not shop:
		_wear("" if _worn() == _id() else _id())
		return
	var price: int = Gear.DATA[_id()].price
	if price <= 0: return
	if not trip.dive.is_empty(): note = "请先结束远征，再到工坊购买。"
	elif trip.coins < price: note = "还差 %d 金币。" % (price-trip.coins)
	elif trip.gear_bag.get(_id(),0)==trip.MAX_COUNT: note = "闲置数量已满，未扣金币。"
	else: buying = true
	queue_redraw()


func _can_remove() -> bool:
	return _worn()!="" and (shop or _worn()!=_id())


func _buy() -> void:
	if not buying or not shop or not at_smith: return
	buying = false
	if trip.buy_gear(_id()):
		note = "已购入%s。按 Tab 为伙伴穿戴。" % Gear.name_of(_id())
		changed.emit()
	else: note = "购买未完成，金币与库存未变。"
	queue_redraw()


func _choose_member() -> void:
	if members.is_empty(): return
	choosing = true
	cursor = target
	queue_redraw()


func handle(event: InputEvent) -> void:
	if trip == null: return
	if event is InputEventMouseMotion:
		pointer = event.position
		queue_redraw()
		return
	var key := KEY_NONE
	var click := false
	if event is InputEventMouseButton and event.pressed:
		pointer = event.position
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: key = KEY_PAGEDOWN
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP: key = KEY_PAGEUP
		elif event.button_index == MOUSE_BUTTON_LEFT and not event.double_click: click = true
		else: return
	elif event is InputEventKey and event.pressed and not event.echo:
		key = event.keycode
		pointer = Vector2(-1,-1)
	else: return
	var accept := key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if buying:
		if key == KEY_ESCAPE or (click and CANCEL.has_point(pointer)): buying = false
		elif accept or (click and CONFIRM.has_point(pointer)): _buy()
		queue_redraw()
		return
	var step := int(key in [KEY_RIGHT,KEY_D])-int(key in [KEY_LEFT,KEY_A])
	step += 2*(int(key in [KEY_DOWN,KEY_S])-int(key in [KEY_UP,KEY_W]))
	var page := int(key==KEY_PAGEDOWN)-int(key==KEY_PAGEUP)
	if choosing:
		if key in [KEY_ESCAPE,KEY_T] or (click and PICK_BACK.has_point(pointer)): choosing = false
		elif accept:
			_select_target(cursor)
			choosing = false
		elif step: cursor = posmod(cursor+step,members.size())
		else:
			if click and PICK_PREV.has_point(pointer): page = -1
			if click and PICK_NEXT.has_point(pointer): page = 1
			if page:
				var pages := ceili(members.size()/6.0)
				cursor = posmod(floori(cursor/6.0)+page,pages)*6
			elif click:
				for i in 6:
					var slot := cursor-cursor%6+i
					if slot < members.size() and _pick_cell(i).has_point(pointer):
						_select_target(slot)
						choosing = false
						break
		queue_redraw()
		return
	if key in [KEY_ESCAPE,KEY_U,KEY_E] or (click and BACK.has_point(pointer)): closed.emit()
	elif at_smith and (key == KEY_TAB or (click and SWITCH.has_point(pointer))): _switch()
	elif key == KEY_T or (click and TARGET.has_point(pointer)): _choose_member()
	elif key == KEY_Q or (click and PREV.has_point(pointer)): _select_target(target-1)
	elif key == KEY_R or (click and NEXT.has_point(pointer)): _select_target(target+1)
	elif key == KEY_H or (click and OWNER.has_point(pointer)):
		if _owner() >= 0: _select_target(_owner())
	elif accept or (click and ACTION.has_point(pointer)): _action()
	elif click and OTHER.has_point(pointer):
		if _can_remove(): _wear("")
		else: _choose_member()
	elif key == KEY_X: _wear("")
	elif step:
		_select(stock_ids[posmod(stock_ids.find(index)+step,stock_ids.size())] if shop else index+step)
	elif page or key==KEY_TAB:
		_page(_page_index()+(page if page else 1))
	elif click:
		if shop and STANDARD.has_point(pointer): _page(0)
		elif shop and NEW_STOCK.has_point(pointer): _page(1)
		elif not shop and BASE.has_point(pointer): _page(0)
		elif not shop and SPECIAL.has_point(pointer): _page(1)
		elif not shop and ISLAND.has_point(pointer): _page(2)
		elif not shop and ADVANCED.has_point(pointer): _page(3)
		else:
			var items := _page_items()
			for i in items.size():
				if _cell(i).has_point(pointer):
					_select(items[i])
					break


func _icon(i: int, at: Vector2, limit: float) -> void:
	if i >= 20:
		draw_texture_rect(Icons.icon(Gear.IDS[i]),Rect2(at-Vector2.ONE*limit/2,Vector2.ONE*limit),false)
		return
	if sprites != null:
		var tex: Texture2D = sprites.item(i)
		if tex:
			var size := tex.get_size()
			size *= limit/maxf(size.x,size.y)
			draw_texture_rect(tex,Rect2(at-size/2,size),false)
			return
	diamond(at,limit*0.37,RIM)
	diamond(at,limit*0.30,MINT)
	caption(Gear.DATA[Gear.IDS[i]].name.left(1),at,18,TEXT)


func _portrait(i: int, at: Vector2, limit: float) -> void:
	var member: Dictionary = members[i]
	var tex := Roster.texture(member.get("art",member.id))
	var size := tex.get_size()
	size *= limit/maxf(size.x,size.y)
	draw_texture_rect(tex,Rect2(at-size/2,size),false)


func _gold(at: Vector2) -> void:
	draw_circle(at,15,BRASS)
	draw_circle(at-Vector2(0,1),13,GOLD)
	draw_arc(at,10,0,TAU,32,BRASS,2)
	diamond(at,6,BRASS)
	star(at+Vector2(-8,-9),5,WHITE)


func _draw() -> void:
	if trip == null: return
	wash()
	shell(Rect2(39,30,1202,652))
	bell(Vector2(90,77),3)
	caption("装备工坊" if shop else "伙伴装备",Vector2(201,77),28,TEXT)
	caption("PgUp / PgDn  翻页" if at_smith else "每只伙伴限一件",Vector2(397,78),17,SUB)
	if at_smith: command(SWITCH,"Tab","去穿戴" if shop else "回到工坊",false,SWITCH.has_point(pointer))
	else: hint("PgUp / PgDn","换页",Vector2(634,78),false,16)
	_gold(Vector2(799,77))
	var balance := "%d 金币" % trip.coins
	caption(balance,Vector2(932,77),fit_px(balance,218,21),RUST)
	command(BACK,"Esc","返回",false,BACK.has_point(pointer))
	divider(65,114,1143)
	var page := _page_index()
	if shop:
		tab_key(STANDARD,"常备装备    ·    12",page==0,18)
		tab_key(NEW_STOCK,"进阶装备    ·    12",page==1,18)
	else:
		tab_key(BASE,"基础装备",page==0,18)
		tab_key(SPECIAL,"机制装备",page==1,18)
		tab_key(ISLAND,"雾礁装备",page==2,18)
		tab_key(ADVANCED,"进阶装备",page==3,18)
	var items := _page_items()
	for i in items.size(): _draw_cell(i,items[i])
	if not shop and page==2:
		plaque(Rect2(65,473,613,157),WASH,8)
		caption("雾礁岛  ·  装备线索",Vector2(371,508),20,TIDE)
		caption("线圈护符和磁砂靴可在工坊购买。",Vector2(371,551),17,TEXT)
		caption("另外四件来自岛上探索和深海机组的两种挑战。",Vector2(371,589),17,SUB)
	_draw_detail()
	if buying: _draw_confirm()
	if choosing: _draw_members()


func _draw_cell(i: int, item: int) -> void:
	var box := _cell(i)
	var p := box.position
	var id: String = Gear.IDS[item]
	var gear: Dictionary = Gear.DATA[id]
	var idle: int = trip.gear_bag.get(id,0)
	var held: int = owners[id].size()
	tile(box,item==index,box.has_point(pointer))
	var tone := GLASS if item<PAGES[1] else (MINT if item>=PAGES[3] else SUN)
	var center := p+Vector2(47,box.size.y/2)
	var compact := box.size.y<80
	draw_circle(center,28 if compact else 32,tone)
	_icon(item,center,53 if compact else 57)
	var name_tag: String = gear.name
	caption(name_tag,p+Vector2(155,21 if compact else 26),19,TEXT)
	if shop:
		_gold(p+Vector2(106,49))
		caption("%d" % gear.price,p+Vector2(154,49),18,RUST if gear.price>trip.coins else TIDE)
		var label := "闲置 %d" % idle
		badge(Rect2(p+Vector2(189,36),Vector2(103,29)),label if idle<1000000 else "已持有",WASH,15,SUB)
	else:
		var label := "闲置 %d   ·   穿戴 %d" % [idle,held] if idle or held else "尚未获得"
		if idle>=1000000: label = "闲置 100万+   ·   穿戴 %d" % held
		caption(label,p+Vector2(189,50 if compact else 57),fit_px(label,205,16),TIDE if idle or held else SUB)
	if _worn() == id: badge(Rect2(p+Vector2(224,7),Vector2(66,26)),"当前",MINT,15,TIDE)


# 在每一栏中按标点折行，数值、百分号和 EP、HP 单位保持在一起。
func _effect_lines(text: String) -> PackedStringArray:
	var result := PackedStringArray()
	while regular.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>203:
		var split := 1
		while split<text.length() and regular.get_string_size(text.left(split+1),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=203:
			split += 1
		var pause := text.left(split).rfind("，")
		if pause>=5:
			split = pause+1
		elif text[split]=="，":
			split -= 1
		elif text.unicode_at(split)<128 and text[split]!=" ":
			while split>1 and text.unicode_at(split-1)<128: split -= 1
		result.append(text.left(split).strip_edges())
		text = text.substr(split).strip_edges()
	result.append(text)
	return result


func _compare(unit: Dictionary, key: String, label: String, right: bool, speed: bool) -> void:
	var x := 1080 if right else 828
	var box := Rect2(x-114,220,228,220)
	tile(box,right,false,FOAM)
	var tone := MINT if right else WASH
	badge(Rect2(x-43-(52 if speed else 0),230,86,28),label,tone,16,TIDE)
	if speed:
		# 与战斗开场共用取整和上下限。仅操作副本，绝不叠加到存档内的速度。
		var sample := unit.duplicate(true)
		sample.gear = key
		GearEffects.new().register(0,sample,true)
		caption("速度 %d" % sample.speed,Vector2(x+49,244),16,TIDE if sample.speed>=unit.speed else RUST)
	var center := Vector2(x,298)
	medallion(center,31,tone)
	if key.is_empty():
		diamond(center,16,LINE)
		diamond(center,12,FOAM)
		star(center,7,RIM)
	else:
		_icon(Gear.index(key),center,58)
	caption(Gear.name_of(key),Vector2(x,348),19,TEXT)
	var desc: String = Gear.DATA[key].desc if key else "无装备加成"
	var lines := _effect_lines(desc)
	for i in lines.size():
		caption(lines[i],Vector2(x,395+22*i-11*(lines.size()-1)),16,SUB,regular)


func _draw_detail() -> void:
	shell(Rect2(696,126,516,530),PALE)
	if members.is_empty(): return
	var id := _id()
	var data: Dictionary = Gear.DATA[id]
	var held: Array = owners[id]
	var idle: int = trip.gear_bag.get(id,0)
	var unit: Dictionary = members[target]
	command(PREV,"","‹ Q",false,PREV.has_point(pointer),17)
	command(NEXT,"","R ›",false,NEXT.has_point(pointer),17)
	tile(TARGET,false,TARGET.has_point(pointer))
	_portrait(target,Vector2(829,175),57)
	var title := Collection.label(unit)
	caption(title,Vector2(970,162),fit_px(title,189,19),TEXT)
	var where := "%s   ·   Lv.%d" % [_where(target),unit.level]
	caption(where,Vector2(970,189),fit_px(where,189,16),SUB)
	cap(Rect2(1079,161,30,28),"T")
	var old := _worn()
	var removing := not shop and old==id
	var speed := id in ["feather","ballast"] or old in ["feather","ballast"]
	_compare(unit,old,"当前",false,speed)
	_compare(unit,"" if removing else id,"卸下后" if removing else ("同款" if old==id else "穿戴后"),true,speed)
	draw_circle(Vector2(954,330),15,DEEP)
	caption("→",Vector2(954,330),18,FOAM)
	var source := "来源  ·  %s    闲置 %d 件    穿戴 %d 件" % [data.source,idle,held.size()]
	caption(source,Vector2(954,458),fit_px(source,468,16),TIDE)
	if held.is_empty():
		badge(OWNER,"暂无穿戴者",WASH,16,SUB)
	else:
		var who: int = target if target in held else held.front()
		var current := "%s  %s" % [_where(who),Collection.label(members[who])]
		tile(OWNER,false,OWNER.has_point(pointer))
		cap(Rect2(737,484,31,28),"H")
		var line := "穿戴者  %s   ·   %d / %d" % [current,held.find(who)+1,held.size()]
		caption(line,Vector2(975,497),fit_px(line,400,17),TEXT)
	var action := "卸下当前" if removing else ("替换" if old else "穿戴")
	if shop: action = "购买  %d 金币" % data.price
	var available: bool = trip.coins>=data.price and idle<trip.MAX_COUNT if shop else removing or idle>0
	command(ACTION,"X" if removing else "Enter",action,available and trip.dive.is_empty(),ACTION.has_point(pointer),18)
	if _can_remove(): command(OTHER,"X","卸下当前",false,OTHER.has_point(pointer))
	else: command(OTHER,"T","选择伙伴",false,OTHER.has_point(pointer))
	var tip := "Q / R 切换伙伴   ·   T 选择队伍或仓库伙伴"
	if not shop and not idle and not removing: tip = "按 H 定位穿戴者，再按 X 卸下。" if held else "尚未获得，请查看上方获取途径。"
	if not trip.dive.is_empty(): tip = "远征中暂时无法购买或更换装备。"
	if note: tip = note
	caption(tip,Vector2(955,622),fit_px(tip,457,16),RUST if note else SUB)


func _draw_confirm() -> void:
	draw_rect(VIEW,SCRIM)
	shell(Rect2(362,180,556,331))
	var data: Dictionary = Gear.DATA[_id()]
	caption("确认购买",Vector2(640,223),26,TEXT)
	_icon(index,Vector2(518,296),74)
	caption("%s  ×1" % data.name,Vector2(693,281),22,TEXT)
	caption("花费 %d 金币" % data.price,Vector2(693,315),18,RUST)
	var summary := "金币   %d   →   %d" % [trip.coins,trip.coins-data.price]
	badge(Rect2(406,358,468,41),summary,GLASS,19,TIDE)
	command(CANCEL,"Esc","取消")
	command(CONFIRM,"Enter","确认购买",true)


func _draw_members() -> void:
	draw_rect(VIEW,SCRIM)
	shell(Rect2(263,68,754,582))
	caption("选择伙伴",Vector2(366,118),25,TEXT)
	hint("Enter","选定",Vector2(645,118))
	command(PICK_BACK,"Esc","取消")
	for i in 6:
		var slot := cursor-cursor%6+i
		var box := _pick_cell(i)
		if slot >= members.size():
			tile(box,false,false,WASH)
			continue
		tile(box,cursor==slot,box.has_point(pointer))
		var u: Dictionary = members[slot]
		var label := Collection.label(u)
		_portrait(slot,box.position+Vector2(60,58),88)
		caption(label,box.position+Vector2(213,27),fit_px(label,200,20),TEXT)
		var line := "%s  ·  Lv.%d" % [_where(slot),u.level]
		caption(line,box.position+Vector2(213,58),fit_px(line,196,16),SUB)
		badge(Rect2(box.position+Vector2(123,76),Vector2(181,29)),Gear.name_of(u.get("gear","")),GLASS,16,TIDE)
	command(PICK_PREV,"PgUp","上一页",false,false,16)
	command(PICK_NEXT,"PgDn","下一页",false,false,16)
	caption("%d / %d" % [floori(cursor/6.0)+1,ceili(members.size()/6.0)],Vector2(640,587),18,TEXT)
