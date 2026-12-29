extends RefCounted
## 巨兽腹地。整幅底图与脚底坐标 1:1，不改变宿主变换，也不接管人物、机关或进度。
const Art := preload("res://art/life/sprites.gd")
const LAYERS := ["shallows", "grove", "nest"]
const CYAN := Color("71ffeb")
const ICE := Color("e1ffff")
const HONEY := Color("ffce58")
const PEARL := Color("ffffbf")

# 瀑布起止和气囊、蜜滴尖端直接对齐原图。
const WATER := [
	Vector3(150,203,268), Vector3(196,171,237), Vector3(262,142,202), Vector3(398,141,205),
	Vector3(1022,165,217), Vector3(1074,176,234), Vector3(1123,209,262), Vector3(1162,236,282)
]
const SACS := [
	Vector2(56,303), Vector2(167,214), Vector2(244,166), Vector2(357,106),
	Vector2(954,122), Vector2(1018,156), Vector2(1130,43), Vector2(1215,301)
]
const DEW := [
	Vector2(377,61), Vector2(435,137), Vector2(464,112), Vector2(544,73),
	Vector2(815,102), Vector2(856,104), Vector2(963,157), Vector2(995,182)
]
# 西侧小叶与主叶的搭接面。
const FOLD := [
	Vector2(219,340),Vector2(243,335),Vector2(267,329),Vector2(299,333),
	Vector2(327,350),Vector2(338,371),Vector2(358,385),Vector2(335,389),
	Vector2(300,389),Vector2(271,382),Vector2(244,364),Vector2(236,351),Vector2(219,340)
]
static var _lip := PackedVector2Array(FOLD)
static var _uv := PackedVector2Array()
static var _images: Dictionary[int, Texture2D] = {}
static var _aura: GradientTexture2D


static func texture(room: int) -> Texture2D:
	if room < 0 or room >= LAYERS.size(): return null
	if not _images.has(room):
		_images[room] = Art._sheet("res://world/bloom/%s.png" % LAYERS[room])
	return _images[room]


static func draw_scene(c: CanvasItem, room: int, clock: float, marks: Dictionary) -> void:
	var base := texture(room)
	if base == null: return
	c.draw_texture(base,Vector2.ZERO)
	var free := marks.has("bloom_net")
	match room:
		0: _shallows(c,clock,marks)
		1: _grove(c,clock,marks)
		2: _nest(c,clock,free)
	# 略收叶面亮度，让浅色主角和标识也能从叶脉中分离出来。
	c.draw_rect(Rect2(0,0,1280,720),Color("052d4214"))
	_dust(c,clock,room,free)


static func _light(c: CanvasItem, p: Vector2, radius: Vector2, color: Color, amount: float) -> void:
	if amount <= .005: return
	if _aura == null:
		_aura = GradientTexture2D.new()
		_aura.fill = GradientTexture2D.FILL_RADIAL
		_aura.fill_from = Vector2(.5,.5)
		_aura.fill_to = Vector2(1,.5)
		_aura.width = 96
		_aura.height = 96
		_aura.gradient = Gradient.new()
		_aura.gradient.offsets = PackedFloat32Array([0.,.25,.6,1.])
		_aura.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.57),Color(1,1,1,.16),Color(1,1,1,0)])
	c.draw_texture_rect(_aura,Rect2(p-radius,radius*2),false,Color(color,amount))


static func _speck(c: CanvasItem, p: Vector2, color: Color, strength: float, size: int) -> void:
	if strength <= .05: return
	p = p.round()
	if size > 2:
		_light(c,p,Vector2.ONE*size*4,color,strength*.68)
		if strength > .76:
			c.draw_rect(Rect2(p-Vector2(1,5),Vector2(2,10)),Color(color,strength*.74))
			c.draw_rect(Rect2(p-Vector2(5,1),Vector2(10,2)),Color(color,strength*.74))
	c.draw_rect(Rect2(p-Vector2.ONE*floorf(size*.5),Vector2.ONE*size),Color(color.lightened(.43),strength))


static func _dust(c: CanvasItem, t: float, room: int, free: bool) -> void:
	for i in (53 if free else 35):
		var u := fposmod(i*.38197+t*(.071+.009*(i%6)),1.)
		var x := fposmod(i*473.+room*83.,1240.)+20.+sin(u*5.+i)*16.
		var p := Vector2(x, 210.+fposmod(i*173.,490.)-178.*u)
		var color := CYAN if i%3 == 0 or (free and i%2 == 0) else HONEY
		_speck(c,p,color,sin(PI*u)*(.82+.16*sin(t*4.+i)),3 if i%4 == 0 else 2)


# 水纹只在落水点扩散，弧线分成前后两截，不与 04 的交互光圈重叠。
static func _wake(c: CanvasItem, p: Vector2, u: float, width: float, color: Color) -> void:
	var intensity := sin(PI*u)*(1.-u*.62)
	var rx := width*(.18+.82*u)
	for side: int in [-1,1]:
		var pts := PackedVector2Array()
		for j in 12:
			var a := (.11+j*.064)*PI + .42*u
			pts.append((p+Vector2(cos(a)*rx,sin(a)*rx*.22)*side).round())
		c.draw_polyline(pts,Color(color,intensity),1.6)


static func _fall(c: CanvasItem, pipe: Vector3, t: float, open: bool, span: float) -> void:
	var foot := Vector2(pipe.x,pipe.z)
	var n := 6 if open else 3
	for j in n:
		var f := fposmod(t*(1.17+.11*(j%3))+j*.38,1.)
		var p := Vector2(pipe.x+sin(j*15.)*(7 if open else 3),lerpf(pipe.y,pipe.z,f*f)).round()
		c.draw_rect(Rect2(p,Vector2(2,3+6*f)),Color(ICE,sin(PI*f)*.82))
		if open:
			var b := foot+Vector2((f*2.-1.)*(13+j%3*4),-sin(PI*f)*(4+j%4*2))
			c.draw_rect(Rect2(b.round(),Vector2(2,2)),Color(ICE,sin(PI*f)))
	_light(c,foot,Vector2(45,18),CYAN,.42 if open else .22)
	_wake(c,foot,fposmod(t*.82,1.),span,ICE)
	if open: _wake(c,foot,fposmod(t*.82+.5,1.),span*1.19,CYAN)


static func _mouth(c: CanvasItem, t: float, center: Vector2, open: bool) -> void:
	var wave := .5+.5*sin(t*2.25)
	if not open:
		_light(c,center-Vector2(0,15),Vector2(95,64),Color("002345"),.73)
		return
	_light(c,center,Vector2(84,42),CYAN,.32+.26*wave)
	for i in 11:
		var u := fposmod(t*.43+i*.297,1.)
		var p := center+Vector2(44*sin(i*24.+u*.4),-u*(24+i%4*5))
		_speck(c,p,ICE,sin(u*PI),2+i%2)


static func _shallows(c: CanvasItem, t: float, m: Dictionary) -> void:
	var left := m.has("bloom_0_left")
	var right := m.has("bloom_0_right")
	for i in WATER.size():
		_fall(c,WATER[i],t+i*.337,left if i<4 else right,23.)
	for side in 2:
		var open := left if side==0 else right
		var pool := Vector2(298,483) if side==0 else Vector2(890,589)
		_light(c,pool,Vector2(188,92),CYAN,.34+.08*sin(t*1.75) if open else .05)
		for i in (18 if open else 7):
			var u := fposmod(i*.317+t*(.23+.035*(i%4)),1.)
			var p := pool+Vector2(sin(i*9.1)*87+u*24-12,cos(i*7.)*27+3*sin(u*TAU))
			c.draw_rect(Rect2(p.round(),Vector2(2+9*sin(PI*u),2)),Color(ICE,sin(PI*u)*.77))
	_mouth(c,t,Vector2(638,146),left and right)


static func _grove(c: CanvasItem, t: float, m: Dictionary) -> void:
	var left := m.has("bloom_1_left")
	var right := m.has("bloom_1_right")
	for i in SACS.size():
		var phase := sin(t*1.6-i*1.2)*.5+.5
		var active := left if i<4 else right
		var p: Vector2 = SACS[i]
		_light(c,p,Vector2(92,80),PEARL if active else CYAN,phase*(.39 if active else .22))
		_speck(c,p,HONEY,phase,4)
	# 使用井内的两道气流。下缘的地面与上方桥心一直断开，飘光不越过叶缘。
	for side: int in [-1,1]:
		var open := left if side<0 else right
		for i in (24 if open else 11):
			var u := fposmod(t*(.137+i%5*.021)+i*.618,1.)
			var x := 635.+side*(199+37*sin(u*7.+i)+47*u+sin(t*1.5+i)*9)
			var p := Vector2(x,455-181*u)
			_speck(c,p,HONEY if open and i%3==1 else CYAN,sin(PI*u),2+i%3)
		var breath := (.5+.5*cos(t*1.78+.48*side))
		_light(c,Vector2(635+side*203,386),Vector2(111,140),CYAN,.07+.17*breath)
	_mouth(c,t,Vector2(636,149),m.has("bloom_elite"))



# 巢室西侧的小叶与主叶有一道窄卷边，用同一张底图中央的叶脉铺出弯折的搭接面。
static func _fold(c: CanvasItem, t: float) -> void:
	if _uv.is_empty():
		for p in _lip:
			_uv.append((p+Vector2(248,85))/Vector2(1280.,720.))
	var shade := Transform2D(0.,Vector2(0,5))
	c.draw_colored_polygon(shade*_lip,Color("42531eab"))
	c.draw_polyline(_lip,Color("727b23"),4.)
	c.draw_colored_polygon(_lip,Color.WHITE,_uv,texture(2))
	c.draw_polyline(_lip,Color("e6e95b"),1.7)
	var spine := PackedVector2Array([Vector2(220,341),Vector2(255,346),Vector2(276,350),
		Vector2(304,365),Vector2(322,378),Vector2(355,385)])
	c.draw_polyline(spine,Color("fded77a0"),3.)
	_light(c,Vector2(285,358),Vector2(73,31),HONEY,.07+.035*sin(t*2.))


static func _nest(c: CanvasItem, t: float, free: bool) -> void:
	_fold(c,t)
	for i in DEW.size():
		var p: Vector2 = DEW[i]
		var f := fposmod(t*(.176+i%4*.016)+i*.643,1.)
		_light(c,p,Vector2(33,39),HONEY,.15+.35*f)
		if f < .73: continue
		var k := (f-.73)/.27
		var q := (p+Vector2(0,k*k*(195+i%4*16))).round()
		var tint := Color(HONEY,1.-k*k)
		c.draw_rect(Rect2(q-Vector2(1,4),Vector2(3,8)),tint)
		c.draw_rect(Rect2(q-Vector2(3,0),Vector2(7,4)),tint)
		c.draw_rect(Rect2(q,Vector2(2,3)),Color(PEARL,tint.a))
	_light(c,Vector2(638,160),Vector2(261,117),HONEY,.22+.095*sin(t*1.56))
	_fall(c,Vector3(1100,258,328),t,free,43)
	if not free: return
	# 解网之后，冷色水光沿壳底扩展，并照亮远侧原本干涸的叶尖。
	_light(c,Vector2(1090,363),Vector2(157,63),CYAN,.39+.13*sin(t*2.6))
	for i in 3:
		var u := fposmod(t*.23+i/3.,1.)
		_wake(c,Vector2(1102,356),u,115.,ICE)
		var q := Vector2(1050,370).lerp(Vector2(135,413),u)+Vector2(0,sin(u*PI)*83)
		_light(c,q,Vector2(205,59),CYAN,.28*sin(u*PI))
		for j in 9:
			_speck(c,q+Vector2(sin(j*8.1)*52,cos(t*2.5+j)*13),ICE,sin(u*PI)*.85,2+j%2)
