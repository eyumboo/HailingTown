extends RefCounted
## 噬时沙龙。地图用全身图，战斗按盘身、龙颈、镰尾、时环、沙漏独立绑定。
const Art := preload("res://art/life/sprites.gd")
const FACE := Rect2(432,2,431,431)
const GOLD := Color("ffd36d")
const MINT := Color("77f6fc")
const PEARL := Color("fff5c7")
const CORE := Vector2(27,-145)
const CLOCK := Vector2(-131,-151)
const BLADE := Vector2(171,-147)
const NECK := [Vector2(64,0),Vector2(960,0),Vector2(960,1090),Vector2(64,1090)]
const COIL := [Vector2(0,1100),Vector2(1024,1100),Vector2(1024,1536),Vector2(0,1536)]
const FRONT := [Vector2(267,1350),Vector2(504,1359),Vector2(694,1318),Vector2(694,1536),Vector2(267,1536)]
const TAIL := [Vector2(625,46),Vector2(1254,46),Vector2(1254,1252),Vector2(424,1252),Vector2(424,787),Vector2(699,635),Vector2(699,278),Vector2(625,203)]
const RING := [Vector2(0,0),Vector2(625,0),Vector2(625,211),Vector2(645,219),Vector2(645,639),Vector2(364,639),Vector2(348,676),Vector2(284,676),Vector2(266,644),Vector2(0,644)]
const GLASS := [Vector2(40,670),Vector2(170,670),Vector2(231,650),Vector2(279,675),Vector2(396,675),Vector2(396,1246),Vector2(40,1246)]
static var _portrait: Texture2D
static var _parts: Texture2D
static var _clock: Texture2D


static func texture() -> Texture2D:
	if not _portrait: _portrait=Art._sheet("res://art/hourglass/body.png")
	return _portrait


static func draw_fit(c: CanvasItem,box: Rect2) -> void:
	var size := texture().get_size()
	size *= minf(box.size.x/size.x,box.size.y/size.y)
	c.draw_texture_rect(texture(),Rect2(box.get_center()-size*.5,size),false)


static func _piece(c: CanvasItem,src: Texture2D,outline: Array,pivot: Vector2,base: Vector2,
		angle: float,scale: Vector2,ink: Color) -> void:
	var basis := Transform2D(angle,scale,0.,base)
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	for p: Vector2 in outline:
		vertices.append(basis*(p-pivot))
		uv.append(p/src.get_size())
	c.draw_polygon(vertices,PackedColorArray([ink]),uv,src)


static func glint(c: CanvasItem,at: Vector2,r: float,hue: Color,a: float) -> void:
	if a<=.01: return
	c.draw_circle(at,r,Color(hue,.19*a))
	c.draw_circle(at,r*.53,Color(hue,.31*a))
	c.draw_line(at-Vector2.RIGHT*r,at+Vector2.RIGHT*r,Color(hue,a),1.6)
	c.draw_line(at-Vector2.UP*r*1.34,at+Vector2.UP*r*1.34,Color(hue,a),1.6)
	c.draw_circle(at,r*.29,Color(PEARL,a))


static func dial(c: CanvasItem,at: Vector2,size: float,t: float,warn: float,turn: float,
		ink: Color,calm:=false) -> void:
	if not _clock: _clock=Art._sheet("res://art/hourglass/clock.png")
	var a := ink.a
	var spin := PI*turn
	var scale := Vector2.ONE*size
	var hue := GOLD.lerp(MINT,warn)
	c.draw_circle(at,51.*size,Color("101d42",.83*a))
	if warn>0. and not calm:
		for i in 20:
			var d := Vector2.from_angle(i*TAU/20.-t*1.7)
			var r := 64.+cos(i*7.7+t*3.)*8.
			c.draw_line(at+d*56.*size,at+d*r*size,Color(hue,.86*a*warn),2.2*size)
	_piece(c,_clock,RING,Vector2(323,340),at,-spin*2.-(.0 if calm else t*.32),scale*.22,ink)
	_piece(c,_clock,GLASS,Vector2(230,895),at,spin,scale*.139,ink)
	if not calm:
		glint(c,at,6.*size,hue,(.65+.28*cos(7.*t))*a)
		for j in 5:
			var f := fposmod(1.25*t+.2*j,1.)
			var p := Vector2(4.*sin(t+j)*sin(f*PI),(f-.47)*69.*(1.-2.*warn))
			c.draw_circle(at+p.rotated(spin)*size,1.6*size,Color(hue,a*sin(f*PI)))


## 原点是落地中心。镰尾沿根部旋转，龙首探咬时盘身收紧。返回颚尖供沙流对齐。
static func paint(c: CanvasItem,at: Vector2,size: float,t: float,glass: float,tail: float,
		warn: int,jab: float,slash: float,turn: float,hit: int,ink: Color,calm: bool) -> Vector2:
	if not _parts: _parts=Art._sheet("res://art/hourglass/parts.png")
	if not _clock: _clock=Art._sheet("res://art/hourglass/clock.png")
	var breath := 0. if calm else sin(2.32*t)
	var sway := 0. if calm else sin(2.02*t-.68)
	var flash := Color(1.73,1.7,1.36,ink.a)
	var main := flash if hit==0 else ink
	var root := at+Vector2(-34,-39)*size
	var tilt := -.068*jab+.018*sway
	var throat := root+Vector2(-44.*jab,5.*jab+2.7*breath)*size
	var headsize := Vector2.ONE*size*.246
	var mouth := throat+(Vector2(205,287)-Vector2(354,934)).rotated(tilt)*headsize
	var coil_scale := Vector2(.353-.016*jab,.246+.009*breath)*size
	var coil_at := at+Vector2.LEFT*16.*size
	var pivot := Vector2(512,1499)
	if tail>0.:
		var blade := flash if hit==2 else ink
		blade.a *= tail
		var angle := -.43*slash+.035*breath+.04*(1.-tail)
		var foot := at+Vector2(90,-43)*size
		var scale := Vector2.ONE*size*.191
		_piece(c,_clock,TAIL,Vector2(572,1100),foot,angle,scale,blade)
		if warn==2 and not calm:
			glint(c,foot+(Vector2(929,190)-Vector2(572,1100)).rotated(angle)*scale,13.*size,MINT,tail*ink.a)
	_piece(c,_parts,COIL,pivot,coil_at,0.,coil_scale,main)
	_piece(c,_parts,NECK,Vector2(354,934),throat,tilt,headsize,main)
	_piece(c,_parts,FRONT,pivot,coil_at,0.,coil_scale,main)
	if glass>0.:
		var tone := flash if hit==1 else ink
		tone.a *= glass
		var center := at+(CLOCK+Vector2(0.,3.6*sway))*size
		dial(c,center,size*(.64+.36*glass),t,1. if warn==1 else 0.,turn,tone,calm)
		if warn==1 and not calm:
			for i in 32:
				var f := fposmod(.86*t+i*.03125,1.)
				var p := center.lerp(mouth,f)+Vector2(sin(f*12.)*9.,-cos(f*8.)*15.)*size*sin(f*PI)
				c.draw_circle(p,(1.25+.41*(i%4))*size,Color(GOLD,sin(f*PI)*ink.a))
	if not calm:
		var eye := throat+(Vector2(289,204)-Vector2(354,934)).rotated(tilt)*headsize
		glint(c,eye,(4.3+2.4*breath+4.*jab)*size,MINT,ink.a)
	return mouth
