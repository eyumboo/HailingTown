extends RefCounted
## 悬蜜双生兰。地图及战报用全身图，交战时单独驱动花冠、护叶、宿主和蜜囊。
const Art := preload("res://art/life/sprites.gd")
const FACE := Rect2(26,363,496,496)
const POD := Rect2(115,35,484,584)
const BLOOM := Rect2(600,33,650,584)
const HEAD := Rect2(20,661,574,496)
const LEAF := Rect2(647,722,593,421)
const GOLD := Color("ffbf42")
const MINT := Color("89ffe0")
const PINK := Color("ff6589")
static var _portrait: Texture2D
static var _sheet: Texture2D


static func texture() -> Texture2D:
	if not _portrait:
		_portrait = Art._sheet("res://art/orchid/body.png")
	return _portrait


static func draw_fit(c: CanvasItem, box: Rect2) -> void:
	var whole := texture()
	var size := whole.get_size()
	size *= minf(box.size.x / size.x, box.size.y / size.y)
	c.draw_texture_rect(whole, Rect2(box.get_center() - size * .5, size), false)


static func _piece(c: CanvasItem, box: Rect2, pivot: Vector2, base: Vector2, angle: float,
		scale: float, ink: Color) -> void:
	var basis := Transform2D(angle,Vector2.ONE*scale,0.,base)
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	for point: Vector2 in [box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)]:
		vertices.append(basis*(point-pivot))
		uv.append(point/_sheet.get_size())
	c.draw_polygon(vertices,PackedColorArray([ink]),uv,_sheet)


static func spark(c: CanvasItem, at: Vector2, r: float, hue: Color, a: float) -> void:
	if a < .01: return
	for i in range(4,0,-1):
		c.draw_circle(at,r*i,Color(hue,.21*a))
	c.draw_circle(at,r,Color("fffad6",a))
	c.draw_line(at-Vector2.UP*r*2.,at+Vector2.UP*r*2.,Color("fff7b3",a),1.7)


## 蜜囊为基准，蜷起的颈、护叶和花托各有单独的枢轴。储能沿实际花茎回流。
static func paint(c: CanvasItem, at: Vector2, clock: float, scale: float, bloom: float, leaf: float,
		warn: float, stored: int, jab: float, hit: int, tint: Color, calm: bool) -> Vector2:
	if not _sheet:
		_sheet = Art._sheet("res://art/orchid/parts.png")
	var sway := 0. if calm else sin(clock*2.68)
	var pulse := 0. if calm else sin(clock*3.12-.7)
	var roll := sway*.023-jab*.095
	var basis := Transform2D(roll,Vector2.ONE*scale,0.,at)
	var pod := Vector2(356,299)
	var throat := basis*(Vector2(233,405)-pod)
	var cup := basis*(Vector2(542-36*warn,193+77*warn)-pod)
	var flash := Color(1.95,1.48,1.4,1.)
	if leaf > 0.:
		var tone := flash if hit==2 else tint
		tone.a *= leaf
		_piece(c,LEAF,Vector2(1175,1083),basis*(Vector2(512,213)-pod),roll-.18+.072*pulse,
			scale*(.64+.1*leaf),tone)
		_piece(c,LEAF,Vector2(1175,1083),basis*(Vector2(396,271)-pod),roll-.07+.064*sway-.28*(1.-leaf),
			scale*(.64+.29*leaf),tone)
	_piece(c,HEAD,Vector2(544,960),throat,roll+.045*pulse-.19*jab+.045*warn,
		scale*.831,flash if hit==0 else tint)
	_piece(c,POD,pod,at,roll,scale,flash if hit==0 else tint)
	if bloom > 0.:
		var tone := flash if hit==1 else tint
		tone.a *= bloom
		_piece(c,BLOOM,Vector2(934,317),cup,roll+.036*pulse-.36*warn+.78*(1.-bloom),
			scale*(.42+.59*bloom+.063*warn),tone)
		if warn>0.:
			spark(c,cup,(19.+4.*pulse)*scale,GOLD,warn*tone.a)
			if not calm:
				for i in 9:
					var phase := fposmod(clock*.9+.618*i,1.)
					var dir := Vector2.from_angle(clock*.85+TAU*i/9.)
					spark(c,cup+dir*scale*(234.-212.*phase),4.3*scale,PINK,warn*tone.a*sin(PI*phase))
	if stored>0:
		var stem := [Vector2(530,105),Vector2(477,176),Vector2(373,253),Vector2(254,310),Vector2(183,420)]
		for j in stored:
			var f := 4.*fposmod((0. if calm else .85*clock)+float(j)/stored,1.)
			var drop: Vector2 = stem[int(f)].lerp(stem[int(f)+1],f-int(f))
			spark(c,basis*(drop-pod),13.*scale,GOLD,tint.a)
	if not calm:
		for i in 3:
			var root: Vector2 = [Vector2(143,560),Vector2(225,603),Vector2(278,564)][i]
			var f := fposmod(clock*.79+.38*i,1.)
			var bead := basis*(root-pod)+Vector2(0,smoothstep(.48,1.,f)*scale*77.)
			spark(c,bead,scale*(3.+6.*minf(1.,f*2.)),GOLD,(1.-smoothstep(.66,1.,f))*tint.a)
	return cup
