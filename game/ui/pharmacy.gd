extends "res://ui/porcelain.gd"
## 旅行药店。确认前只预览，确认时再次核对余额和堆叠，写盘失败则撤销本次交易。
signal closed

const Supplies := preload("../core/supplies.gd")
const Icons := preload("supply_icons.gd")
const BACK := Rect2(1052,48,149,49)
const MINUS := Rect2(730,377,66,47)
const PLUS := Rect2(1040,377,66,47)
const BUY := Rect2(766,535,304,57)
const CANCEL := Rect2(419,416,205,52)
const CONFIRM := Rect2(654,416,205,52)
var trip
var index := 0
var quantity := 1
var buying := false
var note := ""
var pointer := Vector2(-1,-1)


func _ready() -> void:
	super()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE


func open(journey) -> void:
	trip = journey
	buying = false
	_select(0)


func _row(i: int) -> Rect2:
	return Rect2(79,160+68*i,541,61)


func _id() -> String:
	return Supplies.SHOP[index]


func _price() -> int:
	return Supplies.DATA[_id()].price


func _limit() -> int:
	@warning_ignore("integer_division")
	return mini(trip.coins/_price(),trip.MAX_COUNT-Supplies.count(trip.bag,_id()))


func _select(i: int) -> void:
	index = posmod(i,Supplies.SHOP.size())
	quantity = 1
	note = ""
	queue_redraw()


func _adjust(step: int) -> void:
	quantity = clampi(quantity+step,1,maxi(1,_limit()))
	note = ""
	queue_redraw()


func _accept() -> void:
	var id := _id()
	if _limit() < quantity:
		buying = false
		note = "库存已满。" if Supplies.count(trip.bag,id) > trip.MAX_COUNT-quantity else "金币不足，请减少数量。"
	elif not buying:
		buying = true
	else:
		buying = false
		var balance: int = trip.coins
		var held: Variant = trip.bag.get(id)
		if not trip.buy_item(id,quantity):
			note = "无法购买，请检查金币和库存。"
		elif trip.save():
			note = "%s × %d 已放入背包。" % [Supplies.name_of(id),quantity]
			quantity = 1
		else:
			trip.coins = balance
			if held == null: trip.bag.erase(id)
			else: trip.bag[id] = held
			note = "存档失败，本次购买已取消，金币已退回。"
	queue_redraw()


func handle(event: InputEvent) -> void:
	if trip == null: return
	var key := KEY_NONE
	var click := false
	if event is InputEventMouseMotion:
		pointer = event.position
		queue_redraw()
		return
	elif event is InputEventKey and event.pressed and not event.echo:
		key = event.keycode
		pointer = Vector2(-1,-1)
	elif event is InputEventMouseButton and event.pressed and not event.double_click:
		pointer = event.position
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: key = KEY_UP
			MOUSE_BUTTON_WHEEL_DOWN: key = KEY_DOWN
			MOUSE_BUTTON_RIGHT: key = KEY_ESCAPE
			MOUSE_BUTTON_LEFT: click = true
	else: return
	var accept := key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if buying:
		if key == KEY_ESCAPE or (click and CANCEL.has_point(pointer)):
			buying = false
			queue_redraw()
		elif accept or (click and CONFIRM.has_point(pointer)): _accept()
		return
	if key == KEY_ESCAPE or (click and BACK.has_point(pointer)): closed.emit()
	elif accept or (click and BUY.has_point(pointer)): _accept()
	elif key in [KEY_UP,KEY_W]: _select(index-1)
	elif key in [KEY_DOWN,KEY_S]: _select(index+1)
	elif key in [KEY_LEFT,KEY_A] or (click and MINUS.has_point(pointer)): _adjust(-10 if event.shift_pressed else -1)
	elif key in [KEY_RIGHT,KEY_D] or (click and PLUS.has_point(pointer)): _adjust(10 if event.shift_pressed else 1)
	elif key == KEY_TAB: _select(5 if index < 5 else 0)
	elif key >= KEY_1 and key <= KEY_7: _select(key-KEY_1)
	elif click:
		for i in Supplies.SHOP.size():
			if _row(i).has_point(pointer): _select(i)


func _picture(id: String, at: Vector2, side: int) -> void:
	draw_texture_rect(Icons.icon(id),Rect2(at-Vector2.ONE*side/2,Vector2.ONE*side),false)


func _draw() -> void:
	if trip == null: return
	wash()
	shell(Rect2(45,26,1190,661))
	bell(Vector2(101,73),3)
	caption("旅行药店",Vector2(219,73),29,TEXT)
	hint("Tab","药品 / 捕获铃",Vector2(468,73),false,17)
	badge(Rect2(716,48,308,49),"持有  %d 金币" % trip.coins,SUN,20,RUST)
	command(BACK,"Esc","返回",false,BACK.has_point(pointer))
	divider(79,110,1123)
	caption("补给品",Vector2(280,135),17,SUB)
	caption("单价",Vector2(403,135),17,SUB)
	caption("背包库存",Vector2(532,135),17,SUB)
	for i in Supplies.SHOP.size():
		var rect := _row(i)
		var key: String = Supplies.SHOP[i]
		var data: Dictionary = Supplies.DATA[key]
		var y := rect.get_center().y
		tile(rect,index == i,rect.has_point(pointer))
		cap(Rect2(93,y-13,27,26),str(i+1),i==index,15)
		_picture(key,Vector2(163,y),49)
		caption(data.name,Vector2(280,y),20,TEXT)
		caption("%d" % data.price,Vector2(403,y),19,RUST if trip.coins < data.price else TIDE)
		var held := str(Supplies.count(trip.bag,key))
		caption(held,Vector2(532,y),fit_px(held,161,17),SUB)
	caption("↑ ↓ 选购      ← → 调整数量      按住 Shift 每次调整 10 件",Vector2(350,648),16,SUB)
	_detail()
	if buying: _confirm()


func _detail() -> void:
	shell(Rect2(644,129,557,528),PALE)
	var id := _id()
	var data: Dictionary = Supplies.DATA[id]
	medallion(Vector2(751,219),59,MINT if index < 5 else SUN)
	_picture(id,Vector2(751,219),106)
	caption(data.name,Vector2(993,191),28,TEXT)
	var usage := "旅行与战斗" if index < 4 else ("战斗中使用" if index == 4 else "野生对战中投掷")
	badge(Rect2(867,224,251,38),usage,GLASS,17,TIDE)
	caption(data.desc,Vector2(922,309),fit_px(data.desc,490,18,regular),TEXT,regular)
	divider(681,341,480)
	command(MINUS,"","−",false,MINUS.has_point(pointer),26)
	command(PLUS,"","＋",false,PLUS.has_point(pointer),26)
	var amount := "购买  %d 件" % quantity
	caption(amount,Vector2(918,401),fit_px(amount,226,21),TEXT)
	var total := quantity*_price()
	var cost := "合计   %d 金币" % total
	caption(cost,Vector2(918,459),fit_px(cost,446,23),RUST)
	var rest := "购后余额  %d" % (trip.coins-total) if trip.coins >= total else "还差 %d 金币" % (total-trip.coins)
	caption(rest,Vector2(918,498),fit_px(rest,430,17),SUB)
	command(BUY,"Enter","购买",quantity<=_limit(),BUY.has_point(pointer),20)
	var text := note if note else "确认后立即保存，取消不会扣款。"
	caption(text,Vector2(922,621),fit_px(text,475,17),RUST if note else TIDE)


func _confirm() -> void:
	draw_rect(VIEW,SCRIM)
	shell(Rect2(346,176,588,339))
	caption("确认购买",Vector2(640,224),26,TEXT)
	_picture(_id(),Vector2(464,296),82)
	var goods := "%s  × %d" % [Supplies.name_of(_id()),quantity]
	caption(goods,Vector2(697,275),fit_px(goods,355,21),TEXT)
	caption("花费 %d 金币" % (quantity*_price()),Vector2(697,315),18,RUST)
	var balance := "金币  %d  →  %d" % [trip.coins,trip.coins-quantity*_price()]
	badge(Rect2(388,355,504,40),balance,GLASS,18,TIDE)
	command(CANCEL,"Esc","取消")
	command(CONFIRM,"Enter","确定购买",true)
