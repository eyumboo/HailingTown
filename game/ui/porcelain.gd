extends "res://ui/station_skin.gd"
## 探索面板共用的瓷白底、海玻璃键帽、细阶梯角。旧版战斗控件沿用父类。
const CoastHud := preload("res://ui/coast_hud.gd")
const IVORY := CoastHud.IVORY
const FOAM := CoastHud.LIGHT
const GLASS := CoastHud.GLASS
const MINT := CoastHud.MINT
const RIM := CoastHud.RIM
const DEEP := CoastHud.DEEP
const TEXT := CoastHud.INK
const SUB := CoastHud.SUB
const ACCENT := CoastHud.ACCENT
const RUST := CoastHud.RUST
const PALE := Color("f3fbf7")
const LINE := Color("b0d9cf")
const WASH := Color("e4f0eb")
const TIDE := Color("0e6969")
const SUN := Color("ffe6d4")
const SPRING := Color("20aa8f")
const OCEAN := Color("529fc2")
const SCRIM := Color("06384baa")


func fit_px(value: String, width: float, px: int, font: Font = null) -> int:
	if not font: font = heavy
	while px > 13 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > width:
		px -= 1
	return px


func wash() -> void:
	draw_rect(VIEW, Color("caede5"))
	for i in 9:
		draw_rect(Rect2(0, i * 80, 1280, 80), Color("e5f7ee").lerp(Color("b8e5df"),i / 8.0))
	for row in 10:
		for col in 16:
			var at := Vector2(42 + col*86 + (row%2) * 43, 20 + row*78)
			draw_arc(at, 10, 0, PI, 8, Color("ffffff48"), 2)
			draw_arc(at + Vector2(20,0), 10, 0, PI, 8, Color("ffffff48"), 2)
			diamond(at+Vector2(10,-8),3,Color("ffffff88"))


# 同一块控件的描边和内衬共用阶梯宽度，避免 1 像素细边在转角断开。
func _bevel(box: Rect2, ink: Color, radius: int) -> void:
	var r := mini(radius, floori(minf(box.size.x,box.size.y)/2))
	if r < 4:
		plaque(box,ink,r)
		return
	var a := maxi(1,roundi(r*0.16))
	var b := roundi(r*0.40)
	var d := roundi(r*0.63)
	var x := box.position.x
	var w := box.size.x
	draw_rect(Rect2(x,box.position.y+r,w,box.size.y-r*2),ink)
	for top in [true,false]:
		var y := box.position.y if top else box.end.y
		var s := 1 if top else -1
		draw_rect(Rect2(x+r,y,w-2*r,s*a).abs(),ink)
		draw_rect(Rect2(x+d,y+s*a,w-2*d,s*(b-a)).abs(),ink)
		draw_rect(Rect2(x+b,y+s*b,w-2*b,s*(d-b)).abs(),ink)
		draw_rect(Rect2(x+a,y+s*d,w-2*a,s*(r-d)).abs(),ink)


func shell(box: Rect2, fill := IVORY) -> void:
	_bevel(Rect2(box.position + Vector2(0,5),box.size), Color("0b50573b"),13)
	_bevel(box,DEEP,13)
	_bevel(box.grow(-1),RIM,13)
	_bevel(Rect2(box.position + Vector2(2,1),box.size-Vector2(4,5)),FOAM,12)
	_bevel(Rect2(box.position + Vector2(4,4),box.size-Vector2(8,10)),fill,10)
	for x in [box.position.x+14,box.end.x-14]:
		diamond(Vector2(x,box.position.y+12),3,RIM)
		diamond(Vector2(x,box.end.y-14),3,RIM)


func tile(box: Rect2, selected := false, hover := false, fill := FOAM) -> void:
	var radius := 8 if box.size.y > 44 else 5
	_bevel(box,DEEP if selected else (RIM if hover else LINE),radius)
	_bevel(box.grow(-2 if selected else -1), GLASS if selected or hover else fill, radius)
	if selected:
		draw_rect(Rect2(box.position + Vector2(2,9), Vector2(4,box.size.y-18)), RIM)
		draw_rect(Rect2(box.position + Vector2(9,2), Vector2(box.size.x-18,2)), FOAM)


func tab_key(box: Rect2, label: String, selected: bool, px := 20) -> void:
	_bevel(box,DEEP if selected else RIM,9)
	_bevel(box.grow(-1),RIM if selected else LINE,9)
	_bevel(Rect2(box.position+Vector2(2,1),box.size-Vector2(4,4)),MINT if selected else FOAM,9)
	draw_rect(Rect2(box.position + Vector2(10,2), Vector2(box.size.x-20,2)),Color("ffffffb0"))
	caption(label,box.get_center()-Vector2(0,1),fit_px(label,box.size.x-16,px),TEXT)


func cap(box: Rect2, key: String, main := false, px := 16) -> void:
	_bevel(box,RUST if main else RIM,5)
	_bevel(Rect2(box.position + Vector2(1,1),box.size - Vector2(2,3)),ACCENT if main else MINT,5)
	draw_rect(Rect2(box.position+Vector2(5,1),Vector2(box.size.x-10,1)),Color("ffffff9c"))
	caption(key,box.get_center()-Vector2(0,1),px,FOAM if main else TEXT,heavy,2 if main else 0,RUST)


func hint(key: String, label: String, at: Vector2, main := false, px := 18) -> void:
	var w := maxf(30,heavy.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x + 15)
	var tw := heavy.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var box := Rect2(roundf(at.x - (w+9+tw)/2), at.y-14, w, 29)
	cap(box, key, main)
	caption(label,Vector2(box.end.x+9+tw/2,at.y),px,TEXT)


func command(box: Rect2, key: String, label: String, main := false, hover := false, px := 18) -> void:
	_bevel(box,DEEP if main or hover else RIM,9)
	_bevel(box.grow(-1),RIM if main or hover else LINE,9)
	_bevel(Rect2(box.position+Vector2(2,1),box.size-Vector2(4,4)),GLASS if hover else FOAM,9)
	if key.is_empty():
		caption(label,box.get_center()-Vector2(0,1),fit_px(label,box.size.x-16,px),TEXT)
	else:
		hint(key,label,box.get_center()-Vector2(0,1),main,px)
	if main:
		for x in [box.position.x+12,box.end.x-12]:
			diamond(Vector2(x,box.get_center().y-1),3,RIM)


func badge(box: Rect2, label: String, tone := GLASS, px := 16, ink := TEXT) -> void:
	_bevel(box,tone,5)
	caption(label,box.get_center(),fit_px(label,box.size.x-8,px),ink)


func bar(box: Rect2, ratio: float, fill := SPRING) -> void:
	_bevel(box,Color("bad8d3"),3)
	_bevel(box.grow(-1),Color("e2efee"),2)
	var width := roundf((box.size.x-2)*clampf(ratio,0.0,1.0))
	if width <= 0: return
	var painted := Rect2(box.position+Vector2.ONE,Vector2(width,box.size.y-2))
	if width > 4: _bevel(painted,fill,2)
	else: draw_rect(painted,fill)
	if width > 7:
		draw_rect(Rect2(box.position+Vector2(3,2),Vector2(width-4,2)),Color("ffffff66"))


func divider(x: int, y: int, length_px: int) -> void:
	draw_rect(Rect2(x,y,length_px,1),LINE)
	draw_rect(Rect2(x,y+1,length_px,1),Color("ffffffce"))


func medallion(at: Vector2, radius: float, tone: Color) -> void:
	var ring := GLASS.lerp(tone,0.22)
	draw_circle(at,radius,ring)
	draw_arc(at,radius,0,TAU,80,LINE,2)
	draw_arc(at,radius-6,0,TAU,80,FOAM,2)
	for i in 16:
		var p := (at + Vector2.from_angle(TAU*i/16)*radius).round()
		diamond(p,4 if i%4 == 0 else 2,RIM)
	for s in [-1,1]:
		star(at + Vector2(radius*1.08*s,radius*s*0.48),6,RIM)
		star(at + Vector2(radius*1.17*s,-radius*s*0.28),4,FOAM)
