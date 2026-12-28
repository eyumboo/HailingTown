extends Node2D
## 画面计时完全跟随本区的 advance。旧档直接显示当前地貌，沿用过图前的标记。
const Layout := preload("res://world/ridge_layout.gd")
const Art := preload("res://art/life/sprites.gd")
const SUN := Color("ffb447")
const GOLD := Color("ffe89b")
const SEA := Color("64ffe4")
const LIGHT := Color("deffff")
const ICE_COLOR := Color("9de8ff")
const RED := Color("ff613d")
const LAMPS := [
	Vector2(768,228), Vector2(1012,257), Vector2(1132,380), Vector2(1147,644),
	Vector2(1003,764), Vector2(536,763), Vector2(391,640), Vector2(403,380), Vector2(526,257)
]
static var _crossings := {
	"mine":["rt_mine_lift",Layout.LIFT.grow_individual(5,22,5,22),Rect2(24,64,1486,214)],
	"dock":["rt_dock_winch",Layout.WRECK.grow_individual(17,6,17,6),Rect2(300,320,256,655)],
	"cold":["rt_cold_lens",Layout.ICE_STEPS.grow_individual(10,7,10,7),Rect2(972,318,292,657)],
}
var c: CanvasItem = self
var t: float
var zone: String
var flags: Dictionary
var _deck: Sprite2D
static var _trim: ShaderMaterial


func setup(area: String) -> void:
	zone = area
	if not _crossings.has(zone): return
	if _trim == null:
		# 去除原画外沿浅淡的雾，保留灯笼、冰凌、海藻边缘。
		_trim = ShaderMaterial.new()
		_trim.shader = Shader.new()
		_trim.shader.code = "shader_type canvas_item; void fragment(){ COLOR.a = smoothstep(0.44,0.86,COLOR.a); }"
	var dest: Rect2 = _crossings[zone][1]
	var src: Rect2 = _crossings[zone][2]
	_deck = Sprite2D.new()
	_deck.texture = Art._sheet("res://art/ridge/crossings.png")
	_deck.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_deck.region_enabled = true
	_deck.region_rect = src
	_deck.position = dest.get_center()
	_deck.scale = dest.size/src.size
	_deck.material = _trim
	_deck.show_behind_parent = true
	add_child(_deck)


func update_state(progress: Dictionary, clock: float) -> void:
	t = clock
	flags = progress
	if _deck != null: _deck.visible = flags.has(_crossings[zone][0])
	queue_redraw()


func _draw() -> void:
	match zone:
		"yard": _yard(flags.has("rt_yard_cargo"))
		"rust": _rust(flags.has("rt_rust_lever"))
		"loft": _loft(flags.has("rt_loft_bell"))
		"mine": _mine(flags.has("rt_mine_lift"))
		"dock": _dock(flags.has("rt_dock_winch"))
		"cold": _cold(flags.has("rt_cold_lens"))
		"works": _works(flags.has("rt_works_relay"),flags.has("rt_works_power"))
		"hangar": _hangar(flags.has("rt_hangar_boss"))


func _glow(p: Vector2, tone: Color, r: float, energy := 1.0) -> void:
	for i in 5:
		c.draw_circle(p,roundf((1-i*.18)*r),Color(tone,(.045+.014*i)*energy))


func _spark(p: Vector2, tone: Color, r: float) -> void:
	p = p.round()
	var size := maxf(1,roundf(r))
	c.draw_rect(Rect2(p.x-size,p.y-1,size*2,2),tone)
	c.draw_rect(Rect2(p.x-1,p.y-size,2,size*2),tone)
	if r > 4: c.draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),LIGHT)


func _water(rect: Rect2, n: int, covered := Rect2()) -> void:
	for i in n:
		var f := sin(t*2.7+i*4.2)
		if f <= .1: continue
		var x := fposmod(i*89.0+31,rect.size.x)+sin(t*2.4+i)*4
		var y := fposmod(i*53.0+5,rect.size.y)
		var p := rect.position+Vector2(x,y).round()
		if covered.has_point(p): continue
		c.draw_rect(Rect2(p.x-6*f,p.y,12*f,2),Color(LIGHT,.7*f))
		if f > .9: _spark(p,LIGHT,5)


func _falls(x: int, y: int, width: int, height: int) -> void:
	for j in 15:
		var f := fposmod(t*(1.4+.06*(j%4))+j*.23,1.0)
		var color := Color(LIGHT,.68*sin(PI*f))
		c.draw_rect(Rect2(x+j*width/15.0,y+height*f,2,7+j%12),color)


func _mist(origin: Vector2, length: float, radius: float) -> void:
	for i in 7:
		var f := fposmod(t*.52+i/7.0,1.0)
		var p := origin+Vector2(8*sin(f*6)+24*f,-length*f)
		c.draw_circle(p.round(),roundf(2+radius*f),Color(LIGHT,.32*(1-f)))


func _swirl(p: Vector2, radius: Vector2, count: int, speed: float, tint: Color) -> void:
	for i in count:
		var angle := i*TAU/count+speed*t
		var v := Vector2.from_angle(angle)
		var k := p+v*radius
		var end := p+Vector2.from_angle(angle+.075)*radius
		c.draw_line(k.round(),end.round(),Color(tint,.6),3)
		_spark(k,tint,3)


func _yard(dispatch: bool) -> void:
	_water(Rect2(432,928,814,85),28)
	_mist(Vector2(251,85),96,18)
	_swirl(Vector2(768,445),Vector2(112,83),12,.35 if dispatch else .075,SEA if dispatch else GOLD)
	for i in 12:
		var f := fposmod(t*.095+i*.083,1.0)
		var p := Vector2(691+f*432+cos(i*16.0)*83,146+f*351+sin(f*15)*16)
		c.draw_rect(Rect2(p.round(),Vector2(5,3)),Color(RED,sin(f*PI)))


func _rust(ready: bool) -> void:
	_falls(817,42,37,74)
	_falls(812,132,41,100)
	_water(Rect2(753,284,40,117),8)
	_water(Rect2(710,630,50,107),9)
	_water(Rect2(720,860,66,132),10)
	for x: int in [477,1001]:
		for y: int in [394,509]:
			var p := Vector2(x,y)
			c.draw_rect(Rect2(p-Vector2(6,5),Vector2(12,10)),SEA if ready else RED)
			_glow(p,SEA if ready else RED,32,.71+.29*sin(t*4))
	if ready:
		for i in 10:
			var x := 403+fposmod(t*146+i*72,730)
			_spark(Vector2(x,465),GOLD,4)


func _loft(ringing: bool) -> void:
	for x: int in [48,141,1456]: _falls(x,303,16,122)
	for x: int in [180,372,1176,1313]: _falls(x,800,14,74)
	for i in 33:
		var f := fposmod(t*.086+i*.33,1.0)
		var p := Vector2(1541-f*1594,125+fposmod(i*83.0,758)+sin(14*f+i)*27+f*51)
		var petal := Color("ffe7ec") if i%2 == 0 else Color("ff92bd")
		c.draw_line(p.round(),p.round()+Vector2(5,roundf(sin(t*4+i)*3)),petal,3)
	if ringing:
		for i in 7:
			var f := fposmod(t*.28+i*.145,1.0)
			_spark(Vector2(513+f*693,202-14*sin(f*5+1.5)),GOLD,4+sin(t*3+i))


func _mine(raised: bool) -> void:
	_glow(Vector2(182,796),SUN,98,.76+.2*sin(8*t)+.04*sin(17*t))
	for i in 28:
		var f := fposmod(i*.22+t*.49,1.0)
		var p := Vector2(146+(i*37)%68+sin(i+f*9)*7,805-f*(50+i*2))
		c.draw_rect(Rect2(p.round(),Vector2(3,4)),Color(GOLD,1-f))
	for p: Vector2 in [Vector2(430,116),Vector2(1260,113),Vector2(1363,728),Vector2(317,450)]:
		_glow(p,RED,63,.59+.25*sin(2*t+p.x))
		_spark(p,LIGHT,3+3*sin(1.9*t+p.x))
	for x in [728,809]:
		var top := 343.0+fposmod(t*47,39.0)
		for i in 8:
			var y := top+i*39
			if raised and y > 463 and y < 572: continue
			c.draw_rect(Rect2(x-2,y,5,7),GOLD)
	if raised: _gangway()


func _gangway() -> void:
	# 桥面跟碰撞区域重合，手扶栏、灯和投影露在外侧。
	for y in [486,555]:
		for x in [508,680,873,1050]:
			_glow(Vector2(x,y),SUN,24,.66+.24*sin(t*4+x))


func _dock(raised: bool) -> void:
	_water(Rect2(536,466,484,180),29,Layout.WRECK.grow(10) if raised else Rect2())
	_water(Rect2(564,816,403,169),25)
	_water(Rect2(33,843,319,156),14)
	_swirl(Vector2(1256,251),Vector2(28,21),5,.35,GOLD)
	if not raised:
		c.draw_rect(Layout.WRECK,Color("07355648"))
		return
	# 被绞盘拖起的铁皮车顶，两端恰好搭在对岸的木栈道上。
	for x in [706,814]:
		for i in 5:
			var p := Vector2(x,462+i*48)
			var f := fposmod(t*.68+i*.17+x,1)
			c.draw_arc(p,3+10*f,0,TAU,16,Color(LIGHT,.72*(1-f)),2)


func _cold(focused: bool) -> void:
	_water(Rect2(353,486,103,142),15)
	_water(Rect2(1052,496,151,130),13)
	_swirl(Vector2(768,463),Vector2(138,87),11,.36,SEA if focused else ICE_COLOR)
	_glow(Vector2(768,144),LIGHT,109,.44+.21*sin(t*2.5))
	for i in 12:
		var x := 220+fposmod(i*211.0,1100.0)
		var y := 104+(i*27)%212
		_spark(Vector2(x,y),LIGHT,3+sin(t*3+i)*3)
	if not focused: return
	var points := PackedVector2Array([Vector2(303,155),Vector2(575,338),Vector2(767,136),Vector2(1322,202)])
	c.draw_polyline(points,Color(SEA,.27),6)
	c.draw_polyline(points,Color(LIGHT,.7),2)
	for i in 8:
		var p := Vector2(1209+21*(-1 if i%2 else 1),786+i*17)
		_spark(p,LIGHT,3+2*sin(t*3+i))


func _works(live: bool, cut: bool) -> void:
	var color := SEA if live else SUN
	for p: Vector2 in [Vector2(1269,173),Vector2(1365,91),Vector2(1460,175)]:
		var r := 29.0 if p.x > 1420 else 63.0
		_swirl(p,Vector2(r,r),10,(-.52 if p.x == 1269 else .52) if live else .12,color)
	for p: Vector2 in [Vector2(49,389),Vector2(465,60),Vector2(1096,60),Vector2(1421,385)]:
		_glow(p,color,46,.64+.23*sin(t*4))
	_swirl(Vector2(793,910),Vector2(75,75),10,.18 if cut else .89,SEA if cut else SUN)
	_glow(Vector2(221,978),SUN,135,.65+.16*sin(9*t))
	if live:
		for i in 8:
			var x := 374+fposmod(i*98+t*224,788)
			c.draw_rect(Rect2(x,465,7,2),SEA)


func _hangar(stopped: bool) -> void:
	var tint := SEA if stopped else RED
	for i in LAMPS.size():
		var p: Vector2 = LAMPS[i]
		_glow(p,tint,46,.76+.23*sin(t*3.5-i*.7))
		c.draw_circle(p,6,tint)
		_spark(p,LIGHT,3+sin(t*3.5-i*.7)*2)
	_swirl(Vector2(769,532),Vector2(263,203),22,.08 if stopped else .32,SEA if stopped else GOLD)
	_mist(Vector2(177,226),138,21)
	for i in 33:
		var f := fposmod(t*.15+i*.14,1.0)
		var origin := Vector2(369+fposmod(i*217.0,843.0),208)
		var p := origin+Vector2(6*sin(i+f*9),-f*197)
		c.draw_circle(p.round(),i%4+1,Color(LIGHT,.68*sin(f*PI)),false,1)
