extends RefCounted
## 招式切入镜头。角色和速度线按出手方向翻转，字始终正向。
const Motion = preload("motion_set.gd")
const Roster = preload("../art/duel/roster.gd")
const Fx = preload("../battle/fx.gd")
const INK := Color("08132b")
const PAPER := Color("fff4d7")
const FULL := Transform2D.IDENTITY
# 眼睛按当前形态裁切。没有标注焦点的形态只用自身立绘。
const YOUNG_EYES := {
	"ray":Vector2(.326,.665), "reed":Vector2(.364,.427),
	"crag":Vector2(.399,.460), "spark":Vector2(.329,.55)
}


static func paint(c, art: String, side: int, u: float, clock: float, caster: Dictionary) -> void:
	if u<=0.0 or u>=1.0: return
	var species: String = caster.id
	var i := Motion.FAMILY.find(species)
	var unit_name: String = caster.name
	var element: String = caster.element
	var title := Motion.signature_name(species)
	var layered: bool = i>=0 and art==Motion.IDS[i]
	if not layered and not art in YOUNG_EYES:
		preload("family_comic.gd").paint(c,art,side,u,unit_name,element,title)
		return
	var palette: Array = Fx.PALETTES[element]
	var enter := 1.0-pow(1-clampf(u/.19,0,1),3)
	var leave := smoothstep(.80,1,u)
	var light: Color = palette[3]
	var hue: Color = palette[2]
	var shadow: Color = palette[0].lerp(INK,.54)
	var shift := -1320*(1-enter)+1320*leave
	var direction := 1.0 if side==0 else -1.0
	var base := Transform2D(Vector2(direction,0),Vector2.DOWN,Vector2((1280 if side else 0)+direction*shift,0))
	c.draw_set_transform_matrix(base)
	c.draw_rect(Rect2(0,138,1280,356),INK)
	c.draw_rect(Rect2(0,146,1280,340),shadow)
	# 稀疏网点、两束不同速度的流线，保留招式名的干净背景。
	for row in 11:
		for col in range(16):
			var xx := col*19+row%2*9
			c.draw_circle(Vector2(xx,163+row*30),5.8-col*.32,Color(hue,.31))
	for k in 33:
		var y := 155+k*10
		var x := fposmod(k*143.0-u*(340+57*(k%6)),600)-90
		var width := 38+(k*79)%180
		var stroke := PackedVector2Array([Vector2(x,y),Vector2(x+width,y-6),Vector2(x+width*.8,y+2)])
		c.draw_colored_polygon(stroke,Color(light,.16 if k%3 else .52))
	var f := smoothstep(.04,.41,u)
	var edge := 561.0-54*f
	# 独立眼部切格，UV 始终限制在这一只的原画区域。
	var points := PackedVector2Array([Vector2(edge,151),Vector2(1280,151),Vector2(1280,292),Vector2(edge-97,350)])
	c.draw_colored_polygon(points,hue)
	var tex := Roster.texture(art) as AtlasTexture
	var focus: Vector2 = Motion.FOCUS[i] if layered else YOUNG_EYES[art]
	var span := Vector2(.54-.117*f if layered else .77-.13*f,.0)
	span.y = span.x * tex.region.size.x / tex.region.size.y * .231
	focus.x += (u-.52)*.095 if i==0 else (.52-u)*.071
	focus = focus.clamp(span*.5,Vector2.ONE-span*.5)
	var coords := PackedVector2Array()
	for point in points:
		var offset: Vector2 = (point - Vector2(851,246)) / Vector2(880,215)
		if i!=0: offset.x *= -1
		var uv := (focus+offset*span).clamp(Vector2(.004,.004),Vector2(.996,.996))
		coords.append((tex.region.position+tex.region.size*uv)/tex.atlas.get_size())
	c.draw_polygon(points,PackedColorArray([Color.WHITE]),coords,tex.atlas)
	c.draw_polyline(PackedVector2Array([points[2],points[3],points[0]]),INK,20)
	c.draw_polyline(PackedVector2Array([points[2],points[3],points[0]]),PAPER,6)
	c.draw_line(Vector2(edge-128,356),Vector2(edge-27,148),hue,9)
	var beam := smoothstep(.25,.56,u)
	if beam>0 and beam<1:
		var x := lerpf(570,1300,beam)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x,157),Vector2(x+40,157),Vector2(x-45,289),Vector2(x-110,289)]),Color(1,1,1,.21))
	for j in 7:
		var x := 365+fposmod(j*123.0-473*u,860)
		c.draw_line(Vector2(x,473),Vector2(x+78,468),hue if j%3 else light,2+(j%3))
	# 立绘一侧使用战斗中的同一套关节，先收势再扑向镜头。
	var size := 1.15 + .13*enter + .13*smoothstep(.48,.93,u)
	var pos := Vector2(249+u*57,472)
	var root := base*Transform2D(-.045+.05*u,Vector2.ONE*size,0,pos)
	if layered:
		Motion.body(c,art,root,"signature",.03+.24*u,clock)
	else:
		preload("family_comic.gd").portrait(c,base,art,u)
	c.draw_set_transform_matrix(base)
	for j in 11:
		var angle := j*2.22+.2*u
		var point := pos-Vector2(0,138)+Vector2.from_angle(angle)*Vector2(200,135)
		c.star(point,3.0+4*absf(sin(u*9+j)),light)
	c.draw_rect(Rect2(0,139,1280,5),hue)
	c.draw_rect(Rect2(0,486,1280,6),light)
	var drift := 165*(1-smoothstep(.07,.33,u))
	var tx := (898 if not side else 382)+direction*(shift+drift)
	c.draw_set_transform(Vector2(tx,394),-.048*direction)
	c.plaque(Rect2(-372,-23,196,51),light,6)
	c.caption(unit_name,Vector2(-274,2),27,INK,c.heavy)
	c.caption(title,Vector2(76,1),78,Color(hue,.74),c.title_face,9,INK)
	c.caption(title,Vector2(72,-4),78,PAPER,c.title_face,4,INK)
	c.star(Vector2(311,0),14+6*sin(PI*u),light)
	c.diamond(Vector2(341,-11),6,hue)
	c.draw_set_transform_matrix(FULL)
