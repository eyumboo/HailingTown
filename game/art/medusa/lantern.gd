extends RefCounted
## 五件取自一张透明原画。按锚点独立转动，腕足与卷灯的矩形相交，沿透明缝取多边形。

const BODY := preload("res://art/medusa/body.png")
const SHEET := preload("res://art/medusa/layers.png")
const FACE := Rect2(367,196,520,520)
const CAP := [Vector2(115,0),Vector2(774,0),Vector2(774,488),Vector2(115,488)]
const CORE := [Vector2(320,489),Vector2(570,489),Vector2(570,887),Vector2(320,887)]
const ARM := [Vector2(1110,130),Vector2(1341,130),Vector2(1341,800),Vector2(868,800),
	Vector2(868,454),Vector2(1034,454),Vector2(1110,400)]
const CURL := [Vector2(901,176),Vector2(1109,176),Vector2(1109,390),Vector2(1043,452),Vector2(901,452)]
const ECHO := [Vector2(1342,238),Vector2(1736,238),Vector2(1736,707),Vector2(1342,707)]
const GOLD := Color("ffcf65")
const AQUA := Color("86fee0")


static func _piece(c: CanvasItem,outline: Array,root: Vector2,at: Vector2,angle: float,scale: float,ink: Color,mirror := false) -> void:
	if ink.a < .01: return
	var rot := Transform2D(angle,Vector2(-scale if mirror else scale,scale),0.,at.round())
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for v: Vector2 in outline:
		points.append(rot*(v-root))
		uv.append(v/SHEET.get_size())
	c.draw_polygon(points,PackedColorArray([ink]),uv,SHEET)


static func _glow(c: CanvasItem,at: Vector2,radius: float,ink: Color) -> void:
	for i in range(5,0,-1):
		c.draw_circle(at,radius*i*.27,Color(ink,ink.a*(.17-.021*i)))


static func paint(c: CanvasItem,eyes: Vector2,t: float,arms: float,echoes: float,charge: float,
		sweep: float,ink: Color,hit := -1) -> Vector2:
	var beat := sin(t*2.7)
	var limb := Color(2.0,1.8,1.6,ink.a) if hit==1 else ink
	var amber := Color(ink,ink.a*arms)
	var echo_tint := Color(2.,2.,2.) if hit==2 else Color("96f5ff")
	var swing := sin(t*1.61)*.094*(1.+charge)
	for k in [-1,1]:
		var sign_x := float(k)
		var motion := sin(t*2.2+sign_x*1.6)
		var ghost := eyes+Vector2(158*sign_x,-48+8*motion)
		if echoes>.01:
			_glow(c,ghost,46,Color(AQUA,ink.a*echoes))
			_piece(c,ECHO,Vector2(1530,444),ghost,-.12*sign_x,.18,Color(echo_tint,.89*echoes*ink.a),k>0)
		# 向内的一对口腕在外腕被击破后继续维持浮力。
		_piece(c,ARM,Vector2(1280,160),eyes+Vector2(12*sign_x,-3),(.18+.08*motion)*sign_x,.212,ink.darkened(.18),k>0)
		if arms <= .01: continue
		var out := Color(limb,limb.a*arms)
		var base := eyes+Vector2(41*sign_x,4)
		var turn := (.085+.10*motion+.14*charge+.45*sweep)*-sign_x
		var wrist := base+Vector2(89*sign_x,70).rotated(turn)
		_piece(c,ARM,Vector2(1280,160),base,turn,.242,out,k>0)
		# 腕端小灯固定在卷曲的触点上，随外腕上扬。下方灯坠受重力向下回摆。
		_piece(c,CURL,Vector2(974,310),wrist,-.31*sign_x+motion*.11,.195,out,k>0)
		_piece(c,CORE,Vector2(444,498),base+Vector2(20*sign_x,74).rotated(turn),swing*.9,.115,amber)
		if charge>0.: _glow(c,wrist+Vector2(12*sign_x,12),20,Color(GOLD,charge*ink.a))
	var pivot := eyes+Vector2(0,12)
	var sun := pivot+Vector2(0,56).rotated(swing)
	_glow(c,sun,45,Color(GOLD,(.32+charge*.6)*ink.a))
	_piece(c,CORE,Vector2(444,495),pivot,swing,.288,ink)
	var cap := Color(2.05,1.8,1.5,ink.a) if hit==0 else ink
	_piece(c,CAP,Vector2(444,377),eyes,.022*beat+.071*sweep,.284,cap)
	if charge>.01:
		var glow := Color(GOLD,charge*ink.a)
		_glow(c,sun,30+beat*5,glow)
		_glow(c,eyes,19,glow)
	return sun
