extends RefCounted
## 家族共用卡面。角色只从施法者当前形态取图，标题和色谱由招式决定。
const Roster = preload("../art/duel/roster.gd")
const Fx = preload("../battle/fx.gd")
const INK := Color("071a31")
const PAPER := Color("fff5df")


static func portrait(c: CanvasItem, base: Transform2D, art: String, u: float) -> void:
	var tex := Roster.texture(art)
	var size := tex.get_size()
	var zoom := minf(392/size.x,296/size.y)
	size *= zoom*(.91+.09*smoothstep(.06,.46,u)+.047*smoothstep(.69,.93,u))
	var middle := Vector2(277+58*(u-.5),318)
	c.draw_set_transform_matrix(base*Transform2D(0,Vector2(1 if art.get_slice("_",0) in ["ember","tide"] else -1,1),0,middle))
	c.draw_texture_rect(tex,Rect2(-size*.5,size),false)
	c.draw_set_transform_matrix(base)


static func paint(c, art: String, side: int, u: float, label: String, element: String, title: String) -> void:
	var pal: Array = Fx.PALETTES[element]
	var rim: Color = pal[3]
	var ink: Color = pal[0].lerp(INK,.62)
	var mid: Color = pal[2]
	var dir := 1.0 if side==0 else -1.0
	var slide := 1370*(smoothstep(.79,1,u)-pow(1-clampf(u/.19,0,1),3))
	var base := Transform2D(Vector2(dir,0),Vector2.DOWN,Vector2((1280 if side else 0)+slide*dir,0))
	c.draw_set_transform_matrix(base)
	c.draw_rect(Rect2(0,136,1280,358),INK)
	c.draw_rect(Rect2(0,143,1280,344),ink)
	c.draw_colored_polygon(PackedVector2Array([Vector2(0,143),Vector2(628,143),Vector2(355,487),Vector2(0,487)]),pal[1])
	for i in 53:
		var y := 155+(i*53)%324
		var x := fposmod(i*197-u*(630+(i%7)*159),1410)-470
		var w := 105+i*83%296
		var slope := -w*.075
		c.draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+w,y+slope),Vector2(x+w*.76,y+slope*.76+3+(i%4)*2)]),Color(rim,.42 if i%3 else .11))
	# 星芒、潮线与古铜罗盘由同一进度确定，支持暂停和任意拖动。
	var focus := Vector2(258+u*52,319)
	for i in 36:
		var ray := Vector2.from_angle(TAU*i/36+.27*u)
		var dist := 140+19*sin(i*3.27+u*5)
		c.draw_line(focus+ray*118,focus+ray*dist,Color(rim,.57),4.0 if i%3 else 8.0)
	for k in range(3):
		var turn := u*1.4+TAU*k/3
		c.draw_arc(focus,157,turn,turn+1.92,30,rim,3)
		c.star(focus+Vector2.from_angle(turn)*157,8,PAPER)
	c.draw_line(Vector2(623,143),Vector2(350,487),INK,13)
	c.draw_line(Vector2(638,143),Vector2(365,487),rim,5)
	c.draw_line(Vector2(651,143),Vector2(378,487),mid,5)
	portrait(c,base,art,u)
	for i in 8:
		var x := fposmod(i*237-u*298,1060)
		c.star(Vector2(85+x,170+int(i*147.4)%294),4+3*sin(u*9+i),rim)
	for y in [139,486]:
		c.draw_rect(Rect2(0,y,1280,5),rim)
	var tx := (880.0 if not side else 400.0)+dir*(slide+120*(1-smoothstep(.12,.35,u)))
	c.draw_set_transform(Vector2(tx,317),-.041*dir)
	c.plaque(Rect2(-185,-108,370,42),rim,8)
	c.caption("%s   /   %s系专属" % [label,element],Vector2(0,-87),23,INK,c.heavy)
	var font_size := mini(81,floori(591.0/maxi(1,title.length())))
	var w := font_size*(title.length()-1)
	for i in title.length():
		var drop := 1.0-smoothstep(.06+i*.037,.26+i*.037,u)
		var p := Vector2(i*font_size-w*.5,7-32*drop)
		c.caption(title[i],p+Vector2(5,6),font_size,mid,c.title_face,10,INK)
		c.caption(title[i],p,font_size,PAPER,c.title_face,4,INK)
	for s in [-1,1]:
		c.draw_line(Vector2(27*s,98),Vector2(202*s,98),rim,3)
		c.diamond(Vector2(217*s,98),6,mid)
	c.star(Vector2(0,98),12,rim)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

