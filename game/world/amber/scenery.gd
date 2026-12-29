extends RefCounted
## 脚底站点与展示锚点分开，站到地标面前仍有对话、转身和跟随距离。
const Layout := preload("layout.gd")
const Strata := preload("strata.gd")
const Terrain := preload("terrain.gd")
const Backdrop := preload("backdrop.gd")
const Art := preload("res://art/life/sprites.gd")
const Dragon := preload("res://art/hourglass/actor.gd")
const SHEET := "res://art/amberland/fixtures.png"
const CUTS := {
	"dial":Rect2(42,67,333,296),"box":Rect2(472,76,301,261),"board":Rect2(876,37,328,334),
	"shop":Rect2(65,429,276,364),"bonefield":Rect2(451,413,329,380),"sandrift":Rect2(862,419,363,374),
	"well":Rect2(44,862,313,329),"altar":Rect2(484,829,273,369),"tale":Rect2(863,864,347,314)
}
const HEIGHT := {"dial":50,"box":32,"board":55,"shop":57,"elite":62,"well":58,"altar":69,"tale":45,
	"boss":113,"bridge":44,"portal":28,"door":106}
const TITLES := {"shop":"驿站补给","box":"琥珀宝箱","portal":"回风祭坛","dial":"日晷","door":"万镜城门",
	"well":"深泉","bridge":"渡桥","boss":"噬时沙龙","altar":"归时祭坛","tale":"精灵列传"}
const INK := Color("132644")
const GOLD := Color("ffd46c")
const ICE := Color("81ffe8")
const WHITE := Color("fffbe9")
const SHADOW := Color("625078")
const PAST_BOX := ["sands","jadepool","sunken"]
static var _font: SystemFont
static var _props: Texture2D
static var _guardian: Texture2D


static func title(z: String, id: String) -> String:
	match id:
		"board": return "月泉驿信" if z=="moonwell" else "王城水册"
		"elite": return "护骨者 · 砾音" if z=="bonefield" else "逐沙者 · 岚舟"
		"box": return "往昔宝箱" if z in PAST_BOX else "琥珀宝箱"
		_: return TITLES[id]


# 宽视野中地标会缩至原稿的约 1/8。若原资产未导入 mipmaps，只在首次使用时补一次。
static func _filtered(tex: Texture2D) -> Texture2D:
	var img:=tex.get_image()
	if img==null or img.has_mipmaps(): return tex
	if img.is_compressed() and img.decompress()!=OK: return tex
	if img.generate_mipmaps()!=OK: return tex
	return ImageTexture.create_from_image(img)


static func setup(z: String) -> Texture2D:
	if _font==null:
		_font=SystemFont.new()
		_font.font_names=["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"]
		_font.font_weight=700
		_props=_filtered(Art._sheet(SHEET))
	if z=="hourtemple" and _guardian==null: _guardian=_filtered(Dragon.texture())
	return Backdrop.texture(z)


static func paint(c, z: String, flags: Dictionary, t: float, feet: Vector2) -> void:
	Strata.paint(c,z,flags,t)
	var past := Layout.past(z,flags)
	for id: String in Layout.SITES[z]:
		var site: Vector2 = Layout.SITES[z][id]
		var at := Terrain.fixture(id,site)
		var done := Layout.done(z,id,flags)
		var phase := t+site.x*.022
		var ghost: bool = id=="box" and Layout.SITES[z].has("dial") and (z in PAST_BOX)!=past
		var tint := ICE if done else GOLD
		var h: float = HEIGHT[id]
		match id:
			"portal": _portal(c,at,t)
			"door": _door(c,t,done)
			"bridge":
				_tile(c,at,"altar",h,Color.WHITE if done else Color("c6e0ff"))
				_orbit(c,at-Vector2(0,23),19.,phase,tint)
			"boss":
				c._shadow(at,50)
				_orbit(c,at,72.,t,tint)
				var size:=_guardian.get_size()
				size=(size*minf(156./size.x,h/size.y)).round()
				var start:=(at-Vector2(.5*size.x,size.y+5.+3.*sin(2.*t))).round()
				c.draw_texture_rect(_guardian,Rect2(start,size),false)
			"box":
				if done:
					_tile(c,at,id,19.,Color("afa6a7"))
					c._glint(at-Vector2(0,15),3,ICE)
					continue
				if ghost:
					_tile(c,at,id,h,Color(.33,.32,.55,.52+.12*sin(phase*2.)))
					_orbit(c,at,25.,t,SHADOW)
				else: _tile(c,at,id,h)
			_:
				if id in ["shop","elite"]: h+=roundf(.9*sin(3.*phase))
				_tile(c,at,z if id=="elite" else id,h)
				match id:
					"dial": _dial(c,at,t,past,done)
					"altar": _orbit(c,at-Vector2(0,42),30.,phase,tint)
					"well":
						if done: _orbit(c,at-Vector2(0,21),22.,phase,ICE)
		# 列传菱标与追踪说明由 02 绘制。这里仅放置实体书台。
		if id=="tale": continue
		if not done and not ghost and id not in ["shop","boss","door","portal"]:
			c._glint(at-Vector2(0,h+4),3+roundi(sin(3*phase)),GOLD)
		if site.distance_to(feet)<=56.: continue
		var label := title(z,id)
		if id=="dial": label+=" · 过去" if past else " · 现世"
		if id=="elite" and done: label+=" · 胜"
		if id=="door" and done: label+=" · 已开"
		if ghost: label+=" · 残影"
		var p := at-Vector2(0,h+21)
		if id=="door": p=at+Vector2(-136,-12)
		if id=="boss": p=at+Vector2(121,-18)
		if id=="portal": p=at+Vector2(85,-15)
		if id=="box": p=at+Vector2(75,-14)
		if p.distance_to(feet-Vector2(0,26))<72.: p=at+Vector2(93,-16)
		_plate(c,p,label,tint)


static func _tile(c, foot: Vector2, key: String, height: float, shade:=Color.WHITE) -> void:
	var region: Rect2 = CUTS[key]
	var size := Vector2(roundf(height*region.size.aspect()),height)
	c._shadow(foot,size.x*.39)
	c.draw_texture_rect_region(_props,Rect2((foot-Vector2(size.x*.5,height)).round(),size),region,shade)


static func _orbit(c, at: Vector2, r: float, t: float, tint: Color) -> void:
	c.draw_set_transform(at,0,Vector2(1,.32))
	for j in 3:
		var a := t*.9+TAU*j/3.
		c.draw_arc(Vector2.ZERO,r,a,a+1.35,14,Color(INK,.55),4.)
		c.draw_arc(Vector2.ZERO,r,a,a+1.35,14,tint,2.)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _portal(c, at: Vector2, t: float) -> void:
	c.draw_set_transform(at,0,Vector2(1,.42))
	for i in 8:
		c.draw_circle(Vector2.ZERO,37-4*i,INK.lerp(Color("25dbef"),i/8.))
		var a:= i*.51-t*1.7
		c.draw_arc(Vector2.ZERO,35-4*i,a,a+PI,16,Color(WHITE,.65),2)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	_orbit(c,at,40.,t,GOLD)
	for i in 13:
		var u:=fposmod(t*.44+i*.618,1.)
		var point:=at+Vector2(sin(i*7.8+t)*30,-40*u+5*cos(i*7.8+t))
		c._glint(point,2,Color(WHITE,sin(u*PI)))


static func _dial(c, at: Vector2, t: float, past: bool, done: bool) -> void:
	var color:=ICE if past else GOLD
	var axis:=at-Vector2(0,27)
	var turn:=t*(-1. if past else 1.)
	_orbit(c,axis,32.,turn,color)
	for i in 9:
		var u:=fposmod(t*.5+i*.382,1.)
		var p:=axis+Vector2(cos(turn+i*12.8)*22,8.-u*46.)
		c.draw_rect(Rect2(p.round(),Vector2(2,3)),Color(color,sin(PI*u)))
	if done: c._glint(axis,4,ICE)


static func _door(c, t: float, done: bool) -> void:
	# 与王城镜门中央两扇玻璃的中缝重合。开启后透过镜门可见古都的拱廊倒影。
	if done:
		var arch:=PackedVector2Array([Vector2(704,282),Vector2(704,209),Vector2(715,191),
			Vector2(739,173),Vector2(756,168),Vector2(780,168),Vector2(797,173),Vector2(821,191),
			Vector2(832,209),Vector2(832,282)])
		var tex:=Backdrop.texture("sunken")
		var uv:=PackedVector2Array()
		for v: Vector2 in arch:
			uv.append(((v-Vector2(768,168))*1.64+Vector2(767,4.+2.*sin(t)))/tex.get_size())
		c.draw_colored_polygon(arch,Color("afffff"),uv,tex)
		c.draw_polyline(arch,ICE,1.5)
		for j in 9:
			var x:=725.+j*10.
			var pos:=Vector2(x+5.*cos(t+j),254.+24.*sin(j*4.4))
			c.draw_rect(Rect2(pos.round(),Vector2(9,1)),Color(WHITE,.6+.32*sin(3*t+j)))
	for side in [-1,1]:
		var x: float=768.+side*(63. if done else 4.)
		var hue := ICE if done else GOLD
		c.draw_line(Vector2(x,205),Vector2(x,284),Color(hue,.68),2.)
		for j in 6:
			var u:=fposmod(t*.35+j/6.,1.)
			var p:=Vector2(x+side*4*sin(u*11.),283.-84.*u)
			c._glint(p,2+j%2,Color(hue,sin(PI*u)))
	if done:
		for i in 12:
			var y:=278-i*6
			c.draw_rect(Rect2(710+i, y, 116-i*2,6),Color(ICE,.41-.028*i))


static func _plate(c, p: Vector2, label: String, color: Color) -> void:
	var width := ceilf(_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x*.5)
	p=p.round()
	var rect:=Rect2(p-Vector2(width*.5+8,11),Vector2(width+16,22))
	var screen: Rect2=c.get_canvas_transform()*rect
	if not Rect2(2,77,1276,543).encloses(screen): return
	if screen.intersects(Rect2(0,0,216,248)) or screen.intersects(Rect2(764,0,516,136)): return
	c.draw_rect(rect,Color(INK,.95))
	c.draw_rect(rect.grow(-1),color,false,1.)
	c.draw_set_transform(p,0,Vector2(.5,.5))
	c.draw_string(_font,Vector2(-width,10),label,HORIZONTAL_ALIGNMENT_LEFT,-1,26,WHITE)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
