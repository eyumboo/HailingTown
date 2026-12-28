extends Node2D
## 每个互动点都以玩家的站位为局部原点。只画现场状态，进度与开关条件由旅程提供。
const Stage := preload("res://ui/beetle_stage.gd")
const DARK := Color("142339")
const INK := Color("093241")
const RUST := Color("9d4d2a")
const BRASS := Color("e29039")
const GOLD := Color("ffd073")
const LIGHT := Color("fff8d6")
const RED := Color("ff6540")
const AQUA := Color("7fffee")
const BLUE := Color("557f9b")
const ICE := Color("8be7ff")
const MINT := Color("75f793")
const LOCK := Color("cebbfd")
const HUD := [Rect2(16,16,199,183),Rect2(220,15,1044,62),Rect2(976,80,286,58)]
static var _font: SystemFont
var id: String
var zone: String
var title: String
var person: Texture2D
var prop: Texture2D
var t := 0.0
var done := false
var sealed := false
var close := false
var _changed := -5.0


func _ready() -> void:
	if _font == null:
		_font = SystemFont.new()
		_font.font_names = ["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"]
		_font.font_weight = 700


func update_state(clock: float, feet: Vector2, complete: bool, locked: bool) -> void:
	var delta := feet-position
	t = clock
	if complete and not done and t > 0.0: _changed = clock
	done = complete
	sealed = locked
	close = delta.length_squared() < 78*78
	var high := 72 if id == "boss" else 39
	var behind := delta.y < -high
	z_index = 1 if behind else 0
	var overlap := absf(delta.x) < (170 if id == "boss" else 28)
	modulate.a = .54 if behind and overlap and delta.y > (-281 if id == "boss" else -108) else 1.0
	queue_redraw()


func _draw() -> void:
	var hue := MINT if done else (LOCK if sealed else GOLD)
	if id in ["back","next","extra"]:
		_gate()
		return
	if id == "boss":
		Stage.exhibit(self,Rect2(-210,-291,420,222),t)
		_nameplate(Vector2(0,-59),title,hue)
		return
	if person != null:
		_shadow(Vector2(0,-39),20)
		var bob := roundf(1.3*sin(t*2.7+position.x))
		draw_texture_rect(person,Rect2(-35,-106+bob,70,70),false)
		_nameplate(Vector2(0,-121),title,hue)
		if not done: _spark(Vector2(21,-85),4+roundi(sin(t*4)*2),GOLD)
		return
	_shadow(Vector2(0,-36),23)
	draw_set_transform(Vector2(0,-53))
	match id:
		"box": _chest()
		"cargo","log": _paper()
		"lever": _lever()
		"cart": _cart()
		"lift": _lift()
		"winch": _winch()
		"bell": _chime()
		"nest": _nest()
		"lens": _mirror()
		"core": _crystal()
		"ore":
			if done: _spark(Vector2.ZERO,6,AQUA)
			else: draw_texture_rect(prop,Rect2(-24,-25,48,44),false,Color(1.65,.82,.32,1))
		"hard","fuse","relay","power": _device()
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if not done or id != "box":
		var text := title
		if id == "box": text = "冰封补给箱" if sealed else "补给箱"
		if id == "power" and done: text = "已断电"
		if id == "hard" and sealed: text = "过载未开"
		_nameplate(Vector2(0,-99),text,hue)
	if t-_changed < 1.05:
		var f := (t-_changed)/1.05
		for i in 6:
			var p := Vector2.from_angle(i*TAU/6)*Vector2(47,30)*f
			_spark(p+Vector2(0,-51-31*f),roundi(4*(1-f))+1,AQUA)


func _gate() -> void:
	var shade := (RED if sealed else AQUA)
	var label := title
	if sealed and id == "extra":
		label = "锁住的侧线" if zone == "rust" else "封闭冰道"
	var offset := Vector2(0,-74)
	var side := -1 if id == "back" else 1
	if id == "extra": side = -1 if zone == "rust" else 1
	if zone in ["cold","loft"]:
		offset = Vector2(-99,-14)
		side = 1
	if zone == "yard" and id == "back": offset = Vector2(135,-62)
	if zone == "rust" and id == "extra": offset = Vector2(157,-23)
	if zone == "dock" and id == "extra": offset = Vector2(-107,7)
	offset.x = clampf(offset.x,87-position.x,1449-position.x)
	_nameplate(offset,label,shade,side)
	if sealed:
		draw_rect(Rect2(-27,-42,54,13),DARK)
		for j in 5:
			var p := Vector2(-20+9*j,-35)
			draw_line(p+Vector2(-3,4),p+Vector2(3,-4),GOLD,4)
	else:
		for i in 2:
			var f := fposmod(t*1.1+i*.5,1.0)
			var p := Vector2(0,-49+floorf(f*15))
			var shape := PackedVector2Array([p+Vector2(-8,0),p+Vector2(0,5),p+Vector2(8,0)])
			draw_polyline(shape,Color(DARK,1-f),5)
			draw_polyline(shape,Color(shade,1-f),3)


func _nameplate(at: Vector2, text: String, hue: Color, arrow := 0) -> void:
	var width := ceili(_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x*.5)
	var trim := 8 if arrow else 0
	var half := width+trim+11
	at.x = clampf(at.x,half+5-position.x,1531-position.x-half)
	# 在入口或靠近地图上缘时，把和小地图、工具栏重叠的名字移到实物旁。
	var screen := get_global_transform_with_canvas()
	var preferred := screen*Rect2(at.x-half,at.y-14,2*half,28)
	if not _clear(preferred):
		var side := -1 if screen.origin.x > 640 else 1
		var shifted := Vector2(side*(half+42),-28)
		var alternate := screen*Rect2(shifted.x-half,shifted.y-14,2*half,28)
		if not _clear(alternate): return
		at = shifted
	var box := Rect2(at.x-half,at.y-14,2*half,28)
	draw_rect(Rect2(box.position+Vector2(2,3),box.size),Color("10243f80"))
	draw_rect(box,DARK)
	draw_rect(box.grow(-1),LIGHT if close else hue)
	draw_rect(box.grow(-3),INK)
	draw_string(_font,at+Vector2(-width-trim*arrow,6),text,HORIZONTAL_ALIGNMENT_LEFT,-1,16,LIGHT if close else hue)
	if arrow:
		var p := at+Vector2((half-12)*arrow,0)
		draw_colored_polygon(PackedVector2Array([p+Vector2(5*arrow,0),p+Vector2(-3*arrow,-6),p+Vector2(-3*arrow,6)]),hue)


func _clear(rect: Rect2) -> bool:
	if not Rect2(4,5,1272,710).encloses(rect): return false
	for area: Rect2 in HUD:
		if rect.intersects(area): return false
	return true


func _shadow(p: Vector2, r: float) -> void:
	draw_set_transform(p,0,Vector2(1,.32))
	draw_circle(Vector2.ZERO,r,Color("10203866"))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _spark(p: Vector2, s: int, hue: Color) -> void:
	p = p.round()
	draw_rect(Rect2(p.x-s,p.y-1,2*s,2),hue)
	draw_rect(Rect2(p.x-1,p.y-s,2,2*s),hue)
	draw_rect(Rect2(p-Vector2.ONE,Vector2(2,2)),LIGHT)


func _panel(w: int, h: int) -> void:
	var box := Rect2(-w,-h,w*2,h*2)
	draw_rect(box,DARK)
	draw_rect(box.grow(-2),BRASS)
	draw_rect(box.grow(-4),INK)
	draw_rect(Rect2(-w+4,-h+2,w*2-8,2),LIGHT)
	for x in [-w+3,w-6]: draw_rect(Rect2(x,h-6,3,3),GOLD)


func _pin(p: Vector2, hue: Color, r := 5) -> void:
	draw_circle(p,r+3,DARK)
	draw_circle(p,r+1,BRASS)
	draw_circle(p,r,hue)
	draw_rect(Rect2(p-Vector2(2,3),Vector2(3,2)),LIGHT)


func _chest() -> void:
	if not done:
		draw_texture_rect(prop,Rect2(-27,-29,54,48),false)
		_spark(Vector2(16,-23),5+roundi(2*sin(t*4)),LIGHT)
	else:
		_panel(23,15)
		draw_rect(Rect2(-19,1,38,13),RUST)
		draw_rect(Rect2(-20,0,40,3),GOLD)
		for x in [-17,12]: draw_rect(Rect2(x,2,4,12),BRASS)
	if sealed: _frost()


func _frost() -> void:
	for x: int in [-22,-11,0,11,22]:
		var tip := -29+(x*x)*.033
		var shape := PackedVector2Array([Vector2(x-8,17),Vector2(x-6,tip),Vector2(x,tip-5),Vector2(x+7,16)])
		draw_colored_polygon(shape,Color("84d8ffc0"))
		draw_polyline(shape,ICE,2)


func _paper() -> void:
	_panel(20,19)
	draw_rect(Rect2(-13,-16,26,30),LIGHT)
	for y in [-9,-4,1,6]: draw_rect(Rect2(-8,y,13,2),RUST)
	draw_rect(Rect2(-6,-19,12,6),BRASS)
	_pin(Vector2(9,9),MINT if done else RED,4)


func _lever() -> void:
	draw_rect(Rect2(-23,2,46,14),DARK)
	draw_rect(Rect2(-20,5,40,7),BRASS)
	var p := Vector2(15 if done else -15,-19)
	draw_line(Vector2(0,8),p,DARK,10)
	draw_line(Vector2(0,8),p,LIGHT,4)
	_pin(p,MINT if done else RED,7)
	_pin(Vector2(0,6),RUST,4)


func _cart() -> void:
	for x in [-14,14]: _pin(Vector2(x,13),BLUE,6)
	_panel(25,13)
	for y in [-8,0]: draw_rect(Rect2(-20,y,40,6),RUST)
	for x in [-16,12]: draw_rect(Rect2(x,-10,4,20),GOLD)
	_pin(Vector2(0,-1),MINT if done else GOLD,5)


func _winch() -> void:
	_panel(24,20)
	var center := Vector2(0,-2)
	for i in 6:
		var d := Vector2.from_angle(i*TAU/6+(t*.17 if done else 0))
		draw_line(center,center+d*20,GOLD,4)
	draw_arc(center,15,0,TAU,24,BRASS,4)
	_pin(center,MINT if done else RED)


func _lift() -> void:
	_panel(20,19)
	for i in 2:
		var y := 7-i*11+roundi(2*sin(t*3))
		draw_polyline(PackedVector2Array([Vector2(-9,y+2),Vector2(0,y-4),Vector2(9,y+2)]),AQUA if done else GOLD,3)


func _chime() -> void:
	draw_rect(Rect2(-16,-25,5,42),DARK)
	draw_rect(Rect2(-15,-24,2,40),BRASS)
	draw_rect(Rect2(-18,-25,39,5),GOLD)
	for i in 3:
		var x := -3+i*9
		var drop := Vector2(x+roundf(4*sin(t*2+i)),i*4)
		draw_line(Vector2(x,-21),drop,DARK,2)
		draw_rect(Rect2(drop-Vector2(4,12),Vector2(7,14)),BRASS)
		draw_rect(Rect2(drop-Vector2(2,12),Vector2(2,12)),LIGHT)
		draw_rect(Rect2(drop+Vector2(-1,3),Vector2(3,8)),AQUA if done else RED)
	if done:
		var f := fmod(t,1.4)/1.4
		draw_arc(Vector2(8,-2),19+14*f,-.8,.8,12,Color(AQUA,1-f),2)


func _nest() -> void:
	for i in 5:
		var tint := [DARK,BRASS,RUST,GOLD,DARK][i] as Color
		draw_arc(Vector2(0,-16+i*3),24-i,0,PI,20,tint,6)
	for p in [Vector2(-8,-6),Vector2(1,-12),Vector2(9,-5)]:
		draw_circle(p,7,LIGHT)
		draw_circle(p-Vector2(1,2),2,BLUE)
	if not done and not sealed:
		draw_set_transform(Vector2(12,-64),.3,Vector2(.45,.4))
		_paper()
	if done: _spark(Vector2(0,-12),5,MINT)


func _mirror() -> void:
	draw_rect(Rect2(-3,-4,6,23),RUST)
	draw_rect(Rect2(-13,13,26,5),BRASS)
	draw_set_transform(Vector2(0,-59),PI/4 if done else -PI/4,Vector2(.63,1))
	draw_circle(Vector2.ZERO,21,DARK)
	draw_circle(Vector2.ZERO,18,GOLD)
	draw_circle(Vector2.ZERO,15,ICE)
	draw_line(Vector2(-9,-4),Vector2(3,-12),LIGHT,4)
	_spark(Vector2(7,4),6,LIGHT)


func _crystal() -> void:
	var p := Vector2(0,roundf(3*sin(t*3)))
	var shade := ICE if not done else AQUA
	if done: _spark(p,9,shade)
	else:
		var points := PackedVector2Array([p+Vector2(0,-25),p+Vector2(15,-6),p+Vector2(0,17),p+Vector2(-15,-6)])
		draw_colored_polygon(points,shade)
		draw_line(points[0],points[2],LIGHT,3)
		draw_polyline(points,BLUE,2)
	if sealed: _frost()


func _device() -> void:
	_panel(21,21)
	var ink := MINT if done else (LOCK if sealed else GOLD)
	match id:
		"relay":
			for i in 9:
				var lit := done or (i+floori(t*2))%3 == 0
				draw_rect(Rect2(-13+(i%3)*10,-13+floori(i/3.0)*10,7,7),ink if lit else BLUE)
		"fuse":
			if done: return
			draw_line(Vector2(-9,10),Vector2(9,-10),LIGHT,8)
			for d in [-1,1]: draw_circle(Vector2(-9*d,10*d),5,BRASS)
		"power","hard":
			var shape := PackedVector2Array([Vector2(3,-15),Vector2(-11,2),Vector2(-1,2),Vector2(-4,16),Vector2(12,-3),Vector2(1,-3)])
			draw_colored_polygon(shape,BLUE if done and id == "power" else ink)
