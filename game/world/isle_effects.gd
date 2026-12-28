extends RefCounted
## 动画和机关直接覆盖在原图相应部位。无独立计时器，暂停、换区都跟随 advance。
const DARK := Color("15223a")
const BRASS := Color("aa6031")
const GOLD := Color("ffb74a")
const LIGHT := Color("fff1ae")
const MINT := Color("42ffda")
const CORAL := Color("ff5639")
const FOAM := Color("c6ffff")
const SEA := Color("3bd6ff")
const COIL := Color("ce8cff")
const TEAL := Color("1e4054")
const WEST_CABLE := [
	Vector2(378,346), Vector2(378,440), Vector2(78,440),
	Vector2(78,649), Vector2(322,649), Vector2(322,805),
]
const EAST_CABLE := [
	Vector2(1158,346), Vector2(1158,440), Vector2(1458,440),
	Vector2(1458,649), Vector2(1215,649), Vector2(1215,786),
]
const RIM := [
	Vector2(768,260), Vector2(975,273), Vector2(1170,334), Vector2(1296,423),
	Vector2(1344,569), Vector2(1271,689), Vector2(1117,795), Vector2(418,795),
	Vector2(265,689), Vector2(191,569), Vector2(239,423), Vector2(366,334), Vector2(560,273),
]

var c: Node2D
var t: float
var marks: Dictionary
var _lift_unlock := -1.0
var _font := SystemFont.new()


func _init() -> void:
	_font.font_names = ["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	_font.font_weight = 700


func paint(canvas: Node2D, zone: String, flags: Dictionary, clock: float) -> void:
	c = canvas
	t = clock
	marks = flags
	match zone:
		"train": _train()
		"depot": _depot()
		"pump": _pump()
		"grid": _grid()
		"core": _core()
	_signs(zone)


func _sign(at: Vector2, text: String, tint := LIGHT, arrow := 0) -> void:
	# 搪瓷门牌与机柜铭牌。标在门楣或设备旁，角色走到互动点不会盖住操作部件。
	var half := ceili(_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x*.5)
	var trim := 8 if arrow else 0
	var box := Rect2(at.x-half-13-trim,at.y-15,2*(half+13+trim),30)
	c.draw_rect(Rect2(box.position+Vector2(1,3),box.size),Color("09152d88"))
	c.draw_rect(box,DARK)
	c.draw_rect(box.grow(-1),Color("bd8545"))
	c.draw_rect(box.grow(-3),Color("0a3343"))
	for dir in [-1,1]:
		var x: int = roundi(at.x)+dir*(half+trim+7)
		if dir == arrow:
			var p := Vector2(x-5*dir,at.y)
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(5*dir,0),p+Vector2(-3*dir,-7),p+Vector2(-3*dir,7)]),tint)
		else: c.draw_rect(Rect2(x-1,at.y-1,3,3),GOLD)
	c.draw_string(_font,at+Vector2(-half-arrow*trim,6),text,HORIZONTAL_ALIGNMENT_LEFT,-1,16,tint)


func _signs(zone: String) -> void:
	match zone:
		"train":
			_sign(Vector2(137,450),"海铃镇",LIGHT,-1)
			_sign(Vector2(1399,450),"雾礁岛",MINT,1)
		"depot":
			var power: bool = marks.get("isle_power",false)
			_sign(Vector2(490,215),"上车")
			_sign(Vector2(1378,167),"供电正常" if power else "站台电源",MINT if power else LIGHT)
			_sign(Vector2(1459,403),"磁砂海岸",MINT if power else LIGHT,1)
		"pump":
			var clear: bool = marks.get("isle_pump",false)
			var inlet: bool = marks.get("isle_intake",false)
			var outlets: bool = marks.get("isle_drain",false)
			_sign(Vector2(132,480),"高架铁路",LIGHT,-1)
			_sign(Vector2(1404,480),"配电层",MINT if clear else LIGHT,1)
			_sign(Vector2(249,302),"进水已关" if inlet else ("进水阀" if clear else "① 关进水"),MINT if inlet else LIGHT)
			_sign(Vector2(1334,302),"排水已开" if outlets else ("排水阀" if clear else "② 开排水"),MINT if outlets else LIGHT)
			_sign(Vector2(893,794),"旁路接通" if clear and not outlets else "旋转旁路",MINT if clear and not outlets else FOAM)
		"grid":
			var live: bool = marks.get("isle_grid",false)
			var lift: bool = live and marks.get("isle_elite",false)
			var west: bool = live or marks.get("isle_west",false)
			var east: bool = live or marks.get("isle_east",false)
			var grounded: bool = marks.get("isle_grounded",false)
			_sign(Vector2(464,219),"西闸已接" if west else "西闸",MINT if west else LIGHT,1)
			_sign(Vector2(1072,219),"东闸已接" if east else "东闸",MINT if east else LIGHT,-1)
			_sign(Vector2(768,178),"前往机组" if lift else ("守卫封锁" if live else "双闸供电"),MINT if lift else LIGHT)
			_sign(Vector2(1089,818),"已接地" if grounded else "接地削弱首领",MINT if grounded else FOAM,1)
			_sign(Vector2(566,902),"回泵房",LIGHT,1)
		"core":
			_sign(Vector2(179,423),"回配电层",LIGHT,-1)


func _glow(p: Vector2, radius: float, ink: Color, power := 1.0) -> void:
	for i in 6:
		c.draw_circle(p,roundf(radius*(1.0-i*.14)),Color(ink,power*(.04+.015*i)))


func _spark(p: Vector2, size: float, ink: Color) -> void:
	p = p.round()
	var w := roundi(size)
	c.draw_rect(Rect2(p.x-w,p.y-1,2*w,2),ink)
	c.draw_rect(Rect2(p.x-1,p.y-w,2,2*w),ink)
	if w > 4: c.draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),Color.WHITE)


func _lens(p: Vector2, ink: Color, r := 6) -> void:
	c.draw_circle(p,r+3,DARK)
	c.draw_circle(p,r+1,BRASS)
	c.draw_circle(p,r,ink)
	c.draw_circle(p-Vector2(1,2),2,LIGHT)
	_glow(p,r*3.4,ink,.75+.25*sin(t*4.0))


func _sea(box: Rect2, n: int) -> void:
	for i in n:
		var pulse := maxf(0,sin(i*5.3+t*2.6))
		if pulse < .18: continue
		var x := fposmod(i*107.0+12,box.size.x)+3*sin(t*2.2+i)
		var y := fposmod(i*39.0+7,box.size.y)
		var p := box.position+Vector2(x,y).round()
		var w := roundi(8*pulse)
		c.draw_rect(Rect2(p.x-w,p.y,2*w,2),Color(FOAM,.76*pulse))
		if pulse > .92: _spark(p,5,LIGHT)


func _bubbles(box: Rect2, n: int) -> void:
	for i in n:
		var f := fposmod(t*(.12+.03*(i%4))+i*.181,1.0)
		var p := box.end-Vector2(fposmod(i*71.0+27,box.size.x)+sin(f*10+i)*6,f*box.size.y)
		var r := 1+i%4
		var shade := sin(PI*f)
		c.draw_circle(p.round(),r,Color(SEA,.64*shade),false,1.0)
		c.draw_rect(Rect2(p.x-r,p.y-r,2,2),Color(FOAM,.95*shade))


func _train() -> void:
	# 远海留在窗框里，桥梁腹杆、栏杆和斜投到走廊上的阴影随车速掠过。
	var speed := 234.0
	for x: int in [252,598,939,1285]:
		_sea(Rect2(x-106,192,202,22),9)
		var left := x-111
		var right := x+111
		for y in range(132,216,3):
			var rise := y-132
			var margin := maxi(0,17-floori(rise*.35))
			var base := fposmod(-t*speed-left,439.0)
			for shift: float in [base,base+rise*1.4+9.0,base-rise*1.4-9.0]:
				var pos := left+roundi(fposmod(shift+10,439.0))-10
				var l := maxi(left+margin,pos)
				var r := mini(right-margin,pos+(10 if shift == base else 5))
				if r <= l: continue
				c.draw_rect(Rect2(l,y,r-l,3),Color("455e74"))
				c.draw_rect(Rect2(l,y,mini(2,r-l),3),Color("9bc6cf"))
		c.draw_rect(Rect2(left,209,222,7),Color("41677d"))
		c.draw_rect(Rect2(left,209,222,2),Color("cdf8ff"))
		for i in 4:
			var post := left+roundi(fposmod(-t*speed-left+i*55.0,220.0))
			c.draw_rect(Rect2(post,211,2,3),Color("83adc3"))
	for x: int in [248,591,939,1286]:
		for i in 6:
			var drift := sin(t*1.8+i)*3.0
			var pos := Vector2(x+drift+sin(t*.9+15*i)*39,435+i*7)
			c.draw_rect(Rect2(pos.round(),Vector2(4,2)),Color(LIGHT,.38+.33*sin(t*2+i)))
	for i in 6:
		var x := roundf(439*i-fmod(t*speed,439.0))
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(x,423),Vector2(x+22,423),Vector2(x-84,752),Vector2(x-122,752),
		]),Color("24193221"))
	for i in 3:
		var f := fposmod(t*.54+i/3.0,1.0)
		c.draw_circle(Vector2(611+sin(f*8)*5,265-31*f).round(),2+f*4,Color(LIGHT,.45*(1-f)))


func _depot() -> void:
	var active: bool = marks.get("isle_power",false)
	var lamp_ink := MINT if active else CORAL
	_sea(Rect2(342,811,162,160),18)
	_sea(Rect2(729,863,360,106),26)
	_sea(Rect2(1062,773,264,112),15)
	_sea(Rect2(420,4,300,51),11)
	for p: Vector2 in [Vector2(871,55),Vector2(875,118)]:
		_lens(p,lamp_ink,8)
	for x in [1351,1370,1387,1405]:
		var y := 251 if active else 283
		c.draw_rect(Rect2(x-2,251,5,35),DARK)
		c.draw_rect(Rect2(x-1,252,2,32),BRASS)
		_lens(Vector2(x,y),lamp_ink,4)
	for p: Vector2 in [Vector2(394,350),Vector2(1254,348),Vector2(1266,211)]:
		if active: _glow(p,49,GOLD,.94+.06*sin(t*3))
		else: c.draw_rect(Rect2(p.x-7,p.y-11,15,22),Color("263345b5"))
	# 从车门去供电箱，亮灯后改指木桥。
	if active:
		_flow([Vector2(1300,480),Vector2(1510,480)],MINT,130)
	else:
		_flow([Vector2(520,467),Vector2(1156,467),Vector2(1156,412),Vector2(1334,412),Vector2(1356,368)],GOLD,150)
	# 失修站棚外的落瓣。
	for i in 7:
		var f := fposmod(t*.11+i*.14,1.0)
		var p := Vector2(931+f*185+37*sin(7*f+i),309+220*f)
		c.draw_rect(Rect2(p.round(),Vector2(5,3)),Color(Color("ff9366"),sin(PI*f)))


func _flow(points: Array, ink: Color, speed: float, gap := 138.0) -> void:
	var carry := fposmod(t*speed,gap)
	for i in range(1,points.size()):
		var a: Vector2 = points[i-1]
		var b: Vector2 = points[i]
		var length := a.distance_to(b)
		var dir := a.direction_to(b)
		while carry < length:
			var p := (a+dir*carry).round()
			c.draw_line(p-dir*12,p,Color(DARK,.72),6)
			c.draw_line(p-dir*10,p,ink,3)
			_spark(p,3,LIGHT)
			carry += gap
		carry -= length


func _plate(center: Vector2, half_width: int, half_height: int) -> void:
	var box := Rect2(center-Vector2(half_width,half_height),Vector2(half_width*2,half_height*2))
	c.draw_rect(Rect2(box.position+Vector2(2,6),box.size),Color("102030b8"))
	c.draw_rect(box,DARK)
	c.draw_rect(box.grow(-2),BRASS)
	c.draw_rect(box.grow(-4),GOLD)
	c.draw_rect(box.grow(-7),TEAL)
	c.draw_rect(box.grow(-9),DARK)
	c.draw_rect(Rect2(box.position+Vector2(5,3),Vector2(box.size.x-10,2)),LIGHT)
	for x in [-1,1]:
		for y in [-1,1]:
			var p := center+Vector2(x*(half_width-6),y*(half_height-6))
			c.draw_circle(p,3,BRASS)
			c.draw_circle(p-Vector2.ONE,1.5,LIGHT)


func _rotor(center: Vector2, size: Vector2, speed: float, ink: Color) -> void:
	# 逐片扫过叶片，轮毂、管道和前面的栏杆保持静止。
	for i in 11:
		var angle := i*TAU/11+t*speed
		var p := center+Vector2.from_angle(angle)*size*.65
		var q := center+Vector2.from_angle(angle-.15)*size*.78
		var r := center+Vector2.from_angle(angle-.22)*size*.94
		var line := PackedVector2Array([p.round(),q.round(),r.round()])
		c.draw_polyline(line,Color(ink,.18),7)
		c.draw_polyline(line,Color(ink,.48),2)


func _pump() -> void:
	var open: bool = marks.get("isle_pump",false)
	var intake: bool = marks.get("isle_intake",false)
	var drain: bool = marks.get("isle_drain",false)
	var relay: bool = open and not drain
	var wire := 0.0 if relay else (-PI/4 if marks.get("isle_turn",false) else -PI/2)
	_rotor(Vector2(768,232),Vector2(123,112),1.75 if open else .25,FOAM)
	_bubbles(Rect2(350,64,72,69),7)
	_bubbles(Rect2(1115,64,72,69),7)
	for x in [368,1167]:
		_sea(Rect2(x-95,920,190,65),22)
		for i in 12:
			var f := fposmod(t*(1.8 if open else .8)+i*.16,1.0)
			var p := Vector2(x-18+i*3,894+f*57)
			c.draw_rect(Rect2(p.round(),Vector2(2,7)),Color(FOAM,sin(f*PI)))
	for side in 2:
		var wheel := Vector2(134 if side == 0 else 1403,238)
		var done := intake if side == 0 else drain
		var color := MINT if done else GOLD
		if open and relay and not done: color = SEA
		for i in 6:
			var spoke := Vector2.from_angle(i*TAU/6+(.42 if done else 0))
			c.draw_line(wheel+spoke*9,wheel+spoke*25,Color(color,.7),3)
		c.draw_arc(wheel,29,0,TAU,32,color,3)
		_lens(wheel,color,6)
		var x := 297 if side == 0 else 1235
		var pipe := [Vector2(x,310),Vector2(x,478),Vector2(566 if side == 0 else 970,478)]
		if side == 0 and intake: pipe.reverse()
		if done or not open: _flow(pipe,color,100)
		_lens(Vector2(x,321),color)
	# 旁路双触点的接线片从竖直到斜向、水平，接通后只显示稳定电流。
	var center := Vector2(768,794)
	_plate(center,46,30)
	var accent := MINT if relay else GOLD
	for side in [-1,1]:
		c.draw_line(center+Vector2(17*side,0),center+Vector2(33*side,0),accent,5)
		_lens(center+Vector2(31*side,0),accent,4)
	c.draw_circle(center,21,BRASS)
	c.draw_circle(center,18,TEAL)
	var arm := Vector2.from_angle(wire)*17.0
	c.draw_line(center-arm,center+arm,DARK,10)
	c.draw_line(center-arm,center+arm,accent,6)
	_lens(center,accent,4)
	if not open:
		if not intake:
			_flow([Vector2(211,572),Vector2(245,449),Vector2(245,366)],GOLD,110)
		else:
			_flow([Vector2(396,508),Vector2(1280,508),Vector2(1280,376)],SEA,137)
		_flow([Vector2(538,596),Vector2(688,596),Vector2(768,682),Vector2(768,748)],GOLD,105)
	else:
		_flow([Vector2(822,596),Vector2(1422,596)],MINT,165)
	_glow(Vector2(1508,575),69,MINT if open else CORAL)
	for y in [547,638]: _lens(Vector2(1452,y),MINT if open else CORAL)


func _breaker(center: Vector2, direction: Vector2, target: Vector2) -> void:
	var ink := MINT if direction == target else GOLD
	_plate(center,38,29)
	c.draw_circle(center,21,BRASS)
	c.draw_circle(center,19,TEAL)
	var normal := direction.orthogonal()
	for size in [10,6]:
		var shade := DARK if size == 10 else ink
		c.draw_line(center-direction*13,center+direction*11,shade,size)
		for side in [-1,1]:
			c.draw_line(center+direction*13,center+normal*side*10,shade,size)
	_lens(center+target*28,ink,4)


func _elevator(open: bool) -> void:
	if not open:
		_lift_unlock = -1
		return
	if _lift_unlock < 0: _lift_unlock = t
	var gap := roundf(47.0*smoothstep(0,.68,t-_lift_unlock))
	if gap <= 0: return
	# 外壳与门楣沿用原画，门扇向门框内收，露出笼厢、吊索和梯内踏板。
	var texture: Texture2D = c.get("ground_texture")
	c.draw_rect(Rect2(716,186,104,144),DARK)
	c.draw_rect(Rect2(718,200,100,96),TEAL)
	c.draw_rect(Rect2(718,299,100,31),BRASS)
	for i in 8:
		var x := 721+i*13
		c.draw_rect(Rect2(x,201,3,95),DARK)
		c.draw_rect(Rect2(x,300,2,28),GOLD)
	c.draw_rect(Rect2(718,254,100,6),BRASS)
	c.draw_rect(Rect2(718,254,100,2),GOLD)
	c.draw_rect(Rect2(742,194,52,4),MINT)
	_glow(Vector2(768,196),38,MINT)
	for side in [-1,1]:
		var left := 716.0 if side < 0 else 768.0+gap
		var dest := Rect2(left,186,52-gap,144)
		c.draw_texture_rect_region(texture,dest,Rect2(left-gap*side,186,52-gap,144))
	_flow([Vector2(768,457),Vector2(768,302)],MINT,81,56)


func _ground_switch(active: bool, grounded: bool) -> void:
	var ink := MINT if grounded else (GOLD if active else Color("6394a5"))
	var p := Vector2(1216,818)
	_plate(p,40,29)
	p.x -= 12
	c.draw_rect(Rect2(p.x-2,p.y-15,4,16),ink)
	for i in 3:
		c.draw_rect(Rect2(p.x-14+4*i,p.y+i*6,28-8*i,3),ink)
	c.draw_rect(Rect2(1231,799,9,36),TEAL)
	_lens(Vector2(1235,829 if grounded else 807),ink,7)
	if grounded:
		for i in 3:
			var f := fposmod(t*1.1+i/3.0,1.0)
			c.draw_rect(Rect2(1203,846+f*40,25,3),Color(MINT,1-f))


func _hatch(power: bool) -> void:
	var p := Vector2(322,827)
	c.draw_rect(Rect2(p.x-42,p.y-16,84,32),DARK)
	c.draw_rect(Rect2(p.x-40,p.y-14,80,28),TEAL)
	for i in 9: c.draw_rect(Rect2(p.x-34+i*8,p.y-10,4,20),DARK)
	if not power: return
	var opened: bool = marks.get("isle_chest",false)
	var lid := 780 if opened else 796
	_plate(Vector2(p.x,lid+11),30,14)
	if opened: c.draw_rect(Rect2(297,795,50,20),DARK)
	c.draw_rect(Rect2(291,810,62,26),DARK)
	c.draw_rect(Rect2(294,813,56,18),BRASS)
	c.draw_rect(Rect2(294,813,56,4),GOLD)
	for x in [298,339]:
		c.draw_rect(Rect2(x,811,7,22),GOLD)
		c.draw_rect(Rect2(x+2,811,2,20),LIGHT)
	_lens(Vector2(322,816),TEAL if opened else MINT,5)
	if not opened:
		_glow(Vector2(322,799),53,GOLD,.5+.3*sin(t*4))
		_spark(Vector2(345,794),5+3*sin(t*4),LIGHT)


func _grid() -> void:
	var power: bool = marks.get("isle_grid",false)
	var west: bool = power or marks.get("isle_west",false)
	var east: bool = power or marks.get("isle_east",false)
	var grounded: bool = marks.get("isle_grounded",false)
	var lift: bool = power and marks.get("isle_elite",false)
	var east_dir := Vector2.DOWN if marks.get("isle_east_turn",false) else Vector2.RIGHT
	_breaker(Vector2(464,308),Vector2.RIGHT if west else Vector2.UP,Vector2.RIGHT)
	_breaker(Vector2(1072,308),Vector2.LEFT if east else east_dir,Vector2.LEFT)
	for x: int in [132,313,498,964,1126,1326]:
		_bubbles(Rect2(x,35,74,139),6)
	for x: int in [207,1328]:
		var side := -1 if x < 700 else 1
		var connected := west if side < 0 else east
		var ink := MINT if connected else GOLD
		var a := Vector2(768+side*257,318)
		var b := Vector2(768+side*104,318)
		c.draw_line(a,b,DARK,7)
		c.draw_line(a,b,ink,2)
		_flow([a,b],ink,85,65)
		_lens(b,ink)
		if connected: _flow(WEST_CABLE if side < 0 else EAST_CABLE,MINT,159)
		_glow(Vector2(x,198),61,MINT if grounded else COIL,.7+.3*sin(t*4))
		if not grounded and fmod(t+x,2.0) < .35:
			var bolt := PackedVector2Array()
			for j in 10:
				bolt.append(Vector2(x-42+j*9,154-20*sin(j*.35)+sin(j*13.3+t*26)*6).round())
			c.draw_polyline(bolt,Color(COIL,.4),7)
			c.draw_polyline(bolt,FOAM,2)
	if not power:
		for side in [-1,1]:
			if (side < 0 and west) or (side > 0 and east): continue
			var dx: int = side*304
			_flow([Vector2(768,786),Vector2(768+dx,674),Vector2(768+dx,430)],GOLD,133)
	_lens(Vector2(768,151),MINT if lift else CORAL,10)
	_elevator(lift)
	_hatch(power)
	_ground_switch(power,grounded)


func _core() -> void:
	var calm: bool = marks.get("isle_grounded",false)
	var lamp_ink := MINT if calm else COIL
	for x in [346,437,552,648,805,905,1045,1147]:
		_bubbles(Rect2(x,42,62,146),7)
	for side in [-1,1]:
		var x: int = 768+side*674
		_rotor(Vector2(768+side*583,154),Vector2(60,103),side*(.5 if calm else 1.4),LIGHT)
		for i in 4:
			var f := fposmod(t*.64+i*.25,1.0)
			c.draw_rect(Rect2(x-13,476-f*75,26,3),Color(lamp_ink,sin(f*PI)))
		_glow(Vector2(x,472),42,lamp_ink)
		_bubbles(Rect2(744+side*493,882,48,121),9)
	for i in RIM.size():
		var wave := .5+.5*cos(i*TAU/RIM.size()-t*2.2)
		_glow(RIM[i],36,lamp_ink,wave)
		if wave > .76: _spark(RIM[i],wave*9,LIGHT)
	for i in 16:
		var a := TAU*i/16+t*(.19 if calm else .41)
		var p := Vector2(768,529)+Vector2.from_angle(a)*Vector2(276,139)
		_spark(p,3,lamp_ink)
