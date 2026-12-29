extends RefCounted
## 雾礁岛的两段后续沿用《一张叶子票》的车厢、时刻表与穿孔。
## 这里的锚点均为原画坐标。每一帧直接用秒数取样，不依赖上一帧的姿势。
const Art := preload("res://art/life/sprites.gd")
const VIEW := Rect2(0,0,1280,720)
const MID := Vector2(640,360)
const INK := Color("130f29")
const LIGHT := Color("fff7bb")
const AMBER := Color("ffbe56")
const BRASS := Color("b16b32")
const CLIPS := [
	Rect2(102,61,307,349),Rect2(538,74,423,309),Rect2(1089,50,384,366),
	Rect2(2,513,525,475),Rect2(555,501,428,487),Rect2(1035,493,481,495),
	Rect2(64,166,364,327),Rect2(501,69,463,414),Rect2(1016,53,494,441)]
const FEET := [
	Vector2(287,402),Vector2(765,358),Vector2(1260,406),
	Vector2(290,975),Vector2(787,977),Vector2(1285,977),
	Vector2(262,485),Vector2(736,470),Vector2(1279,484)]
const CONTACT := [
	Vector2(320,238),Vector2(923,254),Vector2(1452,160),
	Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,
	Vector2(296,418),Vector2(906,307),Vector2(1477,269)]
const GUARD := [
	Rect2(159,2,244,495),Rect2(633,6,234,491),Rect2(1130,2,243,495),
	Rect2(70,531,405,482),Rect2(622,522,326,491),Rect2(1100,520,288,493)]
const BOOTS := [Vector2(298,490),Vector2(756,490),Vector2(1255,490),
	Vector2(375,1005),Vector2(727,1005),Vector2(1226,1005)]
const LOOK := [
	Rect2(109,9,302,494),Rect2(619,6,272,497),Rect2(1130,2,250,501),
	Rect2(102,515,308,500),Rect2(576,515,313,500),Rect2(1084,525,292,490)]
const ARMS := [Rect2(13,30,382,373),Rect2(425,62,397,341),Rect2(838,44,410,359),
	Rect2(13,442,377,372),Rect2(423,465,399,349),Rect2(837,451,408,363)]
const TIPS := [Vector2(358,104),Vector2(645,155),Vector2(1233,67),
	Vector2(359,497),Vector2(645,562),Vector2(1233,474)]
const BOARD := Rect2(22,678,583,546)
const SLOT := Vector2(471,1100)
const CHEST := Rect2(650,136,599,372)
const BULB := Rect2(642,632,600,615)
const LEAF := Rect2(181,8,217,606)
const SPINE := Vector2(355,310)
const HOLES := [Vector2(262,221),Vector2(262,321)]
# 叶缘略有起伏。两面按每一段真实中脉合拢，右边不复制左侧的票孔。
const RIB := [Vector2(389,13),Vector2(367,81),Vector2(360,135),Vector2(359,190),
	Vector2(363,213),Vector2(356,251),Vector2(355,310),Vector2(358,342),
	Vector2(353,386),Vector2(352,447),Vector2(347,488),Vector2(340,535),
	Vector2(331,570),Vector2(326,603)]

var camera := Transform2D.IDENTITY
var _sheets: Dictionary[String,Texture2D] = {}
var _halo: GradientTexture2D
var _shade: GradientTexture2D
var _right: Array = []


func _init() -> void:
	_halo = _gradient(false)
	_shade = _gradient(true)
	# 同一个图集画右半叶，每个小片只改变叶背纹理的取样方向。
	for i in range(1,RIB.size()):
		var a: Vector2 = RIB[i-1]
		var b: Vector2 = RIB[i]
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		for p: Vector2 in [a,Vector2(181,a.y),Vector2(181,b.y),b]:
			var edge := a.x if p.y==a.y else b.x
			points.append(Vector2(edge*2-p.x-3,p.y)-SPINE)
			uv.append(p/1254.)
		_right.append([points,uv])


func _gradient(edges: bool) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0,.36,.66,1])
	var colors := PackedColorArray()
	for alpha: float in ([0.,0.,.08,.48] if edges else [1.,.51,.16,0.]):
		colors.append(Color(1,1,1,alpha))
	grad.colors = colors
	tex.gradient = grad
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(.5,.5)
	tex.fill_to = Vector2(1,1 if edges else .5)
	return tex


func tex(key: String) -> Texture2D:
	if not _sheets.has(key):
		_sheets[key] = Art._sheet("res://art/story/"+key+".png")
	return _sheets[key]


func view(c, center:=MID, zoom:=1.) -> void:
	camera = Transform2D(0,Vector2.ONE*zoom,0,MID-center*zoom)
	c.draw_set_transform_matrix(camera)


func restore(c) -> void:
	c.draw_set_transform_matrix(camera)


func finish(c, t: float, warmth:=1.) -> void:
	view(c)
	c.draw_texture_rect(_shade,VIEW,false,Color("220e2d"))
	for i in 32:
		var phase := fposmod(.251*i+t*(.05+.009*(i%6)),1.)
		var at := Vector2(fposmod(57.+i*263.+t*14.+25*sin(i+t*.83),1280.),680.-phase*618)
		var side := 2+i%3
		var tint := Color(Color("83c9fc").lerp(LIGHT,warmth),(.32+.21*sin(i+t*4))*sin(phase*PI))
		c.draw_rect(Rect2(at.floor(),Vector2.ONE*side),tint)


func glow(c, at: Vector2, r: float, tint: Color, aspect:=1.) -> void:
	if r<.2 or tint.a<.002: return
	var half := Vector2(r,r*aspect)
	c.draw_texture_rect(_halo,Rect2(at-half,half*2),false,tint)


func glint(c, p: Vector2, r: float, tint:=LIGHT) -> void:
	if r<1: return
	glow(c,p,r*2.6,Color(tint,.54))
	for v in [Vector2(1,.16),Vector2(.14,1.3),Vector2(.37,.39)]:
		c.draw_rect(Rect2((p-v*r).round(),(v*r*2.).ceil()),tint)


func shadow(c, at: Vector2, radius: float, strength:=.85) -> void:
	glow(c,at,radius,Color(INK,strength),.18)


func pulse(t: float, beat: float, width: float) -> float:
	return 1.-smoothstep(0.,width,absf(t-beat))


func sprite(c, key: String, clip: Rect2, pin: Vector2, at: Vector2, scale: float,
		angle:=0., flip:=false, tint:=Color.WHITE) -> Transform2D:
	var pose := Transform2D(angle,Vector2(-scale if flip else scale,scale),0,at)
	c.draw_set_transform_matrix(camera*pose)
	c.draw_texture_rect_region(tex(key),Rect2(clip.position-pin,clip.size),clip,tint)
	restore(c)
	pose.origin -= pose.basis_xform(pin)
	return pose


func mouse(c, id: int, feet: Vector2, h: float, flip:=false, angle:=0., tint:=Color.WHITE) -> Vector2:
	var region: Rect2 = CLIPS[id]
	var pose := sprite(c,"deer/mice" if id<6 else "deer/paws",region,FEET[id],feet,
		h/region.size.y,angle,flip,tint)
	return pose*CONTACT[id]


func keeper(c, pose: int, p: Vector2, h: float, tilt:=0., tint:=Color.WHITE) -> void:
	var clip: Rect2 = GUARD[pose]
	sprite(c,"deer/keeper",clip,BOOTS[pose],p,h/clip.size.y,tilt,false,tint)


func hero(c, who: String, pose: int, p: Vector2, h: float, angle:=0.) -> void:
	var region: Rect2 = LOOK[pose+(3 if who=="c2" else 0)]
	sprite(c,"isle/look",region,region.get_center()+Vector2(0,region.size.y*.49),p,h/region.size.y,angle)


func hand(c, who: String, pose: int, at: Vector2, scale: float, angle: float, flip:=false) -> void:
	var index := pose+(3 if who=="c2" else 0)
	sprite(c,"letters/arms",ARMS[index],TIPS[index],at,scale,angle,flip)


func chest(c, at: Vector2, w: float) -> void:
	shadow(c,at+Vector2(0,w*.53),w*.72)
	sprite(c,"isle/station",CHEST,Vector2(948,193),at,w/CHEST.size.x)


func lamp(c, at: Vector2, h: float, t: float, on: float) -> void:
	var phase := t*2.75+at.x*.017
	var tilt := .038*sin(phase)+.07*pulse(t,on+.1,.24)
	var energy := smoothstep(on-.03,on+.06,t)*(1.-.65*pulse(t,on+.11,.047))
	var root := at-Vector2(0,h*.68)
	c.draw_line(root-Vector2(0,440),root,INK,6.)
	c.draw_line(root-Vector2(1,440),root,BRASS,2.)
	var pose := sprite(c,"isle/station",BULB,Vector2(941,680),root,h/614.,tilt,
		false,Color("6c75aa").lerp(Color.WHITE,energy))
	var lamp_pos := pose*Vector2(940,1082)
	if energy<.001: return
	var amount := energy*(.97+.03*sin(t*6.))
	glow(c,lamp_pos,h*1.96,Color("ff9e3c",.51*amount))
	glow(c,lamp_pos,h*.36,Color(AMBER,.9*amount))
	glow(c,lamp_pos,h*.17,Color(LIGHT,amount),1.29)
	glow(c,lamp_pos,h*.77,Color(LIGHT,.48*amount),.045)
	glow(c,Vector2(at.x,578),h*1.98,Color("ffad55",.31*amount),.17)


func ticket_pose(at: Vector2, h: float, angle:=0.) -> Transform2D:
	var tr := Transform2D(angle,Vector2.ONE*(h/588.),0,at)
	tr.origin -= tr.basis_xform(SPINE)
	return tr


func leaf(c, at: Vector2, h: float, right:=false, angle:=0., tint:=Color.WHITE) -> void:
	if h<1.: return
	if not right:
		sprite(c,"isle/station",LEAF,SPINE,at,h/588.,angle,false,tint)
		return
	c.draw_set_transform_matrix(camera*Transform2D(angle,Vector2.ONE*(h/588.),0,at))
	var atlas := tex("isle/station")
	for strip: Array in _right:
		c.draw_polygon(strip[0],PackedColorArray([tint]),strip[1],atlas)
	# 取叶肉覆盖背面原本的孔边，不能让深色孔缘在复原时看成另两处穿孔。
	for i in 2:
		var p := Vector2(102,-89) if i==0 else Vector2(91,11)
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		for j in 12:
			var offset := Vector2.from_angle(j*PI/6.)*25
			points.append(p+offset)
			uv.append((HOLES[i]+Vector2(4,50)+offset*Vector2(-1,.89))/1254.)
		c.draw_polygon(points,PackedColorArray([tint]),uv,atlas)
	restore(c)


func peg(c, pos: Vector2, r: float) -> void:
	c.draw_circle(pos+Vector2(1,2),r*1.18,INK)
	c.draw_circle(pos,r,BRASS)
	c.draw_circle(pos-Vector2.ONE*r*.15,r*.75,AMBER)
	c.draw_circle(pos-Vector2.ONE*r*.39,r*.3,LIGHT)
