extends RefCounted
## 像素地标和机关近景共用形状。入口、机关和已完成的站点不只用颜色区分。
const DARK := Color("072838")
const SEA := Color("087988")
const AQUA := Color("6cead9")
const ICE := Color("d6fff6")
const SUN := Color("ffda7d")
const BERRY := Color("fa8150")
const PURPLE := Color("735393")
const CREAM := Color("fff5d4")
const MOSS := Color("468656")
const LEAF := Color("b5f488")
const DIAL := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]


static func oval(c, p: Vector2, r: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 20: points.append((p+Vector2.from_angle(i*TAU/20)*r).round())
	c.draw_colored_polygon(points,color)


static func halo(c, p: Vector2, r: Vector2, color: Color, width := 2.0) -> void:
	var points := PackedVector2Array()
	for i in 33: points.append((p+Vector2.from_angle(i*TAU/32)*r).round())
	c.draw_polyline(points,color,width)


static func arrow(c, p: Vector2, dir: Vector2, scale: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for v in [Vector2(-1,-0.25),Vector2(0,-0.25),Vector2(0,-0.68),Vector2(1,0),
			Vector2(0,0.68),Vector2(0,0.25),Vector2(-1,0.25)]:
		pts.append((p+dir*v.x*scale+dir.rotated(PI/2)*v.y*scale).round())
	c.draw_colored_polygon(pts,color)


static func leaf(c, root: Vector2, tip: Vector2, width: float, color := LEAF) -> void:
	var d := tip-root
	var normal := d.normalized().rotated(PI/2)*width
	var a := root+d*0.24+normal*0.76
	var b := root+d*0.63+normal
	var f := root+d*0.40-normal*0.70
	var e := root+d*0.79-normal*0.46
	var outline := PackedVector2Array([root,a,b,tip,e,f,root])
	c.draw_colored_polygon(outline,color)
	c.draw_polyline(outline,DARK,maxf(1.0,width*0.20))
	c.draw_colored_polygon(PackedVector2Array([root,a,b,tip]),color.darkened(0.20))
	c.draw_line(root,tip,color.lightened(0.28),maxf(1.0,width*0.15))


static func pearl(c, p: Vector2, r: float, color: Color) -> void:
	c.draw_circle(p,r+maxf(1.0,r*0.15),DARK)
	c.draw_circle(p,r,color.darkened(0.29))
	c.draw_circle(p-Vector2(0.06,0.16)*r,r*0.82,color)
	c.draw_circle(p-Vector2(0.29,0.42)*r,maxf(1.0,r*0.24),CREAM)


static func spore(c, p: Vector2, s: float, t: float, open: bool) -> void:
	var off := Vector2(0,roundf(sin(t*3)*1.6*s))
	for i in [-1,1]:
		leaf(c,p,p+Vector2(i*23,-14)*s,7*s)
		leaf(c,p,p+Vector2(i*13,-22)*s,6*s,MOSS.lightened(0.35))
	var b := p-Vector2(0,22*s)+off
	pearl(c,b,13*s,BERRY if not open else AQUA)
	pearl(c,b+Vector2(0,-12*s),5*s,SUN)
	for i in [-1,1]: pearl(c,b+Vector2(i*9,5)*s,6*s,SUN if not open else ICE)
	for i in 4:
		var q := fposmod(0.5*t+i*0.25,1.0)
		c.star(b+Vector2(sin(t*2.2+i*3)*10,-10-26*q)*s,(1.2+1.6*sin(q*PI))*s,Color(SUN,1.0-q*0.8))


static func sluice(c, p: Vector2, s: float, dir: int, open: bool) -> void:
	for i in range(-2,3):
		var d := Vector2.UP.rotated(i*0.52)
		var tip := p+d*(19-absi(i)*2)*s
		c.draw_line(p,tip,DARK,10*s)
		c.draw_line(p,tip,AQUA if open else SUN,6*s)
		c.draw_circle(tip,5*s,DARK)
		c.draw_circle(tip,3*s,AQUA if open else CREAM)
	c.draw_circle(p,12*s,DARK)
	c.draw_circle(p,10*s,SEA)
	arrow(c,p,DIAL[dir],8*s,ICE)


static func shell(c, p: Vector2, s: float, open: bool) -> void:
	# 宝箱是系有金扣的双壳贝。
	var b := p-Vector2(0,14*s)
	var h := 25 if open else 15
	for i in range(-2,3):
		var a := b+Vector2(7*i,-h+abs(i)*3)*s
		c.draw_line(b,a,DARK,12*s)
		c.draw_circle(a,6*s,DARK)
		c.draw_line(b,a,PURPLE,9*s)
		c.draw_circle(a,4*s,Color("dca6ea"))
		c.draw_line(b,a,Color("f4d1e9"),2*s)
	if open: oval(c,b-Vector2(0,3*s),Vector2(17,6)*s,DARK)
	oval(c,b+Vector2(0,5*s),Vector2(21,11)*s,DARK)
	oval(c,b+Vector2(0,5*s),Vector2(18,8)*s,PURPLE)
	c.draw_line(b-Vector2(19*s,0),b+Vector2(19*s,0),SUN,4*s)
	pearl(c,b+Vector2(0,3*s),6*s,SEA if open else SUN)


static func badge(c, p: Vector2, s: float, done: bool) -> void:
	for i in [-1,1]:
		for j in 3:
			leaf(c,p+Vector2(0,3+3*j)*s,p+Vector2((27-3*j)*i,-18+11*j)*s,6*s,LEAF if done else SUN)
	var face := PackedVector2Array()
	for v in [Vector2(-16,-17),Vector2(0,-24),Vector2(16,-17),Vector2(13,5),Vector2(0,18),Vector2(-13,5),Vector2(-16,-17)]:
		face.append(p+v*s)
	c.draw_colored_polygon(face,DARK)
	c.draw_polyline(face,AQUA if done else BERRY,3*s)
	c.diamond(p-Vector2(0,4*s),10*s,AQUA if done else SUN)
	c.diamond(p-Vector2(0,4*s),5*s,ICE if done else BERRY)


static func eggs(c, p: Vector2, s: float, t: float, floating: float, knot := 0) -> void:
	var b := p-Vector2(0,6*s)
	oval(c,b,Vector2(31,11)*s,Color("093149b0"))
	halo(c,b,Vector2(30,10)*s,AQUA,2*s)
	for i in 3:
		var q := b+Vector2(13*(i-1),-8+5*(i%2))*s
		var buoy := 13+sin(3*t+i*1.9)*3
		q -= Vector2(0,buoy*floating*s)
		oval(c,q,Vector2(8,11)*s,DARK)
		oval(c,q,Vector2(7,10)*s,CREAM)
		pearl(c,q+Vector2(0,2)*s,4*s,SUN)
	if floating >= 1.0: return
	var line := Color("c28a61",1.0-floating)
	for i in range(-2,3):
		var a := b+Vector2(i*11,-26+abs(i)*3)*s
		var d := b+Vector2(i*10,3-abs(i))*s
		for j in [-1,1]:
			var target := d+Vector2(j*12,0)*s
			c.draw_line(a,target,Color(DARK,1.0-floating),3*s)
			c.draw_line(a,target,line,1.5*s)
	if knot == 0:
		for i in [-1,1]: pearl(c,b+Vector2(i*19,-20)*s,5*s,PURPLE)
	if knot < 2: pearl(c,b-Vector2(0,27*s),6*s,BERRY)
