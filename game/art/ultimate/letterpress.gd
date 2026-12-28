extends RefCounted
## 题字排版由镜框决定，左右换手只换取景方向，竖排仍按从右到左读。
const Ink := preload("ink.gd")
const Book := preload("folio.gd")
const Crest := preload("crest.gd")
const T := Book.Type


static func stage(f: Book) -> Vector3:
	match f.layout:
		T.对开: return Vector3(640,361,534)
		T.横卷: return Vector3(639,281,479)
		T.竖轴: return Vector3(468,369,568)
		T.双列: return Vector3(415,372,570)
		T.方印: return Vector3(399,371,562)
		_: return Vector3(363,355,547)


static func _brush(c: Control, f: Book, wide: int, paper: Color) -> void:
	for j in 27:
		var p := Vector2(-wide+22*sin(j*2.7),j*8-103)
		Ink.spike(c,p,p+Vector2(wide*2+126,0),22+j%4*4,paper)
		Ink.spike(c,Vector2(wide+54,j*8-103),p-Vector2(27,0),15,paper)
	for sign_y in [-1,1]:
		c.draw_line(Vector2(-wide,sign_y*101),Vector2(wide+146,sign_y*101),f.hot,4)
		Ink.spike(c,Vector2(wide,sign_y*114),Vector2(-wide-115,sign_y*116),9,f.light)


static func print_title(c: Control, f: Book, base: Transform2D, t: float) -> void:
	var name := f.title
	var ink := f.dark
	var hot := f.hot
	var lit := f.light
	var pale := Ink.PAPER
	var center := Vector2(965+42*(1-smoothstep(0,.21,t)),354)
	var size := mini(124,504/name.length())
	var roll := smoothstep(.8,1,t)
	var sign_x := base.x.x
	var cut := ceili(name.length()*.5)
	var lift := 16*sin(t*TAU)
	match f.layout:
		T.斜锋,T.破墨:
			var rice := f.layout==T.破墨
			var tag := Transform2D(.089 if rice else -.187,center+Vector2(436*roll,44 if rice else 55))
			c.draw_set_transform_matrix(base*tag)
			_brush(c,f,280,pale if rice else ink)
			c.draw_set_transform_matrix(base)
			Ink.title(c,base,name,tag.origin,size,t,ink if rice else pale,hot,pale if rice else ink,2 if rice else 0,tag.get_rotation(),.16)
			Ink.credit(c,base,f.species,tag*Vector2(-6,158),pale,tag.get_rotation())
			Crest.draw(c,f,tag*Vector2(0,-180+lift),64,-.21,t)
		T.弧章,T.花窗:
			var window := f.layout==T.花窗
			center.y+=lift*.41
			if window:
				for j in 8:
					c.draw_circle(center+Vector2.from_angle(j*PI/4)*187,88,lit)
				for j in 8: c.draw_circle(center+Vector2.from_angle(j*PI/4)*187,83,ink)
			c.draw_circle(center,247,Color(ink,.97))
			for j in 3:
				var start := j*1.2+t
				Ink.orbit(c,center,Vector2.ONE*(242+12*j),lit if j==0 else hot,4 if j==0 else 2,start,TAU-.2*j)
				Ink.gleam(c,center+Vector2.from_angle(start)*(242+12*j),14,lit,t)
			Crest.draw(c,f,center+Vector2(0,-131),68,sin(4*t)*.164,t)
			Ink.title(c,base,name,center,mini(size,108),t,pale,f.mid,ink,1,-.041)
			Ink.credit(c,base,f.species,center+Vector2(0,119),lit,-.041)
			for j in 3: Ink.gleam(c,center+Vector2((j-1)*32,165),11 if j==1 else 6,hot,t*.5,1.5)
		T.对开:
			for j in 2:
				var spot := Vector2(201,203+lift) if j==0 else Vector2(1071,455-lift)
				var part := name.substr(0,cut) if j==0 else name.substr(cut)
				var tag := Transform2D(-.21,spot)
				c.draw_set_transform_matrix(base*tag)
				Ink.quad(c,Vector2(-192,-109),Vector2(216,-79),Vector2(162,115),Vector2(-218,94),Color(ink,.92))
				Ink.spike(c,Vector2(-209,86),Vector2(211,131),15,lit)
				c.draw_set_transform_matrix(base)
				Ink.title(c,base,part,spot,mini(159,321/part.length()),t-j*.054,pale if not j else lit,f.mid,ink,0,-.205,.166)
			Ink.credit(c,base,f.species,Vector2(213,352+lift),pale,-.2)
		T.双列,T.竖轴:
			var dual := f.layout==T.双列
			center=Vector2(1002,333)
			var pad := 216 if dual else 159
			c.draw_rect(Rect2(center.x-pad,-8,2*pad,738),Color(ink,.92))
			for j in [-1,1]:
				var x: float = center.x+j*(pad-13)
				c.draw_line(Vector2(x,-15),Vector2(x,740),hot,4)
				c.draw_line(Vector2(x-j*9,-15),Vector2(x-j*9,740),lit,1)
			if dual:
				Ink.title(c,base,name.substr(0,cut),center+Vector2(78*sign_x,-72),139,t,lit,f.mid,ink,1,0,0,true)
				Ink.title(c,base,name.substr(cut),center+Vector2(-78*sign_x,83),139,t-.1,pale,f.mid,ink,1,0,0,true)
				c.draw_line(center-Vector2(0,241),center+Vector2(0,242),hot,3)
				Crest.draw(c,f,center-Vector2(0,231),44,t*.6,t)
			else:
				Ink.title(c,base,name,center,116,t,pale,f.mid,ink,2,0,.09,true)
				Crest.draw(c,f,center-Vector2(0,278),39,t,t)
			Ink.credit(c,base,f.species,center+Vector2(0,276),lit)
		T.横卷:
			var tag := Transform2D(-.037,Vector2(650,586))
			c.draw_set_transform_matrix(base*tag)
			for s in [-1,1]:
				Ink.spike(c,Vector2(300*s,0),Vector2(728*s,0),176,ink)
				Ink.spike(c,Vector2(341*s,0),Vector2(655*s,0),114,hot)
			c.draw_rect(Rect2(-363,-82,726,173),ink)
			c.draw_rect(Rect2(-356,-76,712,159),lit,false,3)
			c.draw_set_transform_matrix(base)
			Ink.title(c,base,name,tag.origin,126,t,pale,f.mid,ink,2,-.037,.13)
			Ink.credit(c,base,f.species,Vector2(210,414),pale,-.17)
			for s in [-1,1]: Crest.draw(c,f,tag*Vector2(s*391,0),57,.2*s,t)
		T.方印:
			var tag := Transform2D(-.121,center)
			c.draw_set_transform_matrix(base*tag)
			c.draw_rect(Rect2(-225,-224,450,448),ink)
			for j in 3: c.draw_rect(Rect2(-223,-222,446,444).grow(-j*11),hot if j!=1 else lit,false,4)
			c.draw_line(Vector2(-183,0),Vector2(183,0),hot,2)
			c.draw_set_transform_matrix(base)
			for j in 2:
				var line := name.substr(0,cut) if j==0 else name.substr(cut)
				Ink.title(c,base,line,tag*Vector2(0,187*j-96),mini(153,340/line.length()),t-.047*j,pale if not j else lit,f.mid,ink,0,-.121,.105)
			Crest.draw(c,f,tag*Vector2(0,-222),51,.18,t)
			Ink.credit(c,base,f.species,tag*Vector2(-62,268),pale,-.121)
