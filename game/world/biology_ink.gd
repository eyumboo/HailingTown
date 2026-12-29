extends RefCounted
## 野外小物都以地图的一格像素绘制。脚下用深色断边，空中用背光轮廓。
const INK := Color("26324c")
const BARK := Color("693e38")
const GOLD := Color("ffc254")
const HONEY := Color("fff3ad")
const MINT := Color("bafbee")
const SEA := Color("327c99")
const LEAF := Color("518341")
const LIME := Color("c9ed74")
const ROSE := Color("ff886c")
const FROST := Color("e7ffff")
const GEM := Color("7eddeb")
const SHADE := Color("162d4b70")
const PEACH := Color("ffab7e")
const SKY := Color("9a8aff")
const SUN := [ROSE,GOLD,LIME,GEM,SKY]
const FRUIT := ["....00.00.","....020320",".....0320.","..000100..",".03322330.","0322222210","0322222210","0222222110",".02222110.","..011110..","...0000..."]
const SHELL := ["...00000...","..0332330..",".032323230.","03232123230","02232123220","01222122210",".012212210.","..0111110..","...02220...","....000...."]
const GRAIN := ["......000....",".....03320...",".....03220...","..000022100..",".03320111330.",".03222113220.",".02221122210.","..011211110..",".00332222330.","..032212220..","...0112110...","....0120.....","...0120......","..0110......."]
const LEAFLET := [".....0.....","....030....",".0..030..0.",".0302300320",".032232220.","..0222220..","00322221100",".001221100.","...01110...","..00.10....","....00....."]
const ROCK := ["...0000...","..033320..",".03222220.","0322221120","0222211120",".01111110.","..000000.."]
const DROP := ["...00...","..0320..","..0320..",".032220.","03222210","02222210",".021110.","..0000.."]


static func pixel(c, p: Vector2, color: Color, w := 2, h := 2) -> void:
	c.draw_rect(Rect2(p.round(),Vector2(w,h)),color)


static func stamp(c, p: Vector2, rows: Array, mid: Color, dark := BARK, lit := HONEY, dir := 1) -> void:
	var origin := p.round()-Vector2(floorf(rows[0].length()*.5)*dir,floorf(rows.size()*.5))
	var inks := [INK,dark,mid,lit]
	for y in rows.size():
		var line: String = rows[y]
		var i := 0
		while i<line.length():
			var key := line.unicode_at(i)-48
			var j := i+1
			while j<line.length() and line.unicode_at(j)-48==key: j+=1
			if key>=0: pixel(c,origin+Vector2(i if dir>0 else 1-j,y),inks[key],j-i,1)
			i = j


static func oval(c, p: Vector2, x: float, y: float, col: Color) -> void:
	var r := maxi(1,roundi(y))
	for j in range(-r+1,r):
		var w := maxi(1,roundi(x*sqrt(1.0-pow(float(j)/r,2))))
		pixel(c,p+Vector2(-w,j),col,2*w,1)


static func stroke(c, a: Vector2, b: Vector2, tint: Color, width := 2.0) -> void:
	c.draw_line(a.round(),b.round(),tint,width)


static func fleck(c, at: Vector2, color: Color, r := 3) -> void:
	pixel(c,at-Vector2(r,0),color,2*r+1,1)
	pixel(c,at-Vector2(0,r),color,1,2*r+1)
	pixel(c,at-Vector2.ONE,Color(FROST,color.a),2,2)


static func petals(c, at: Vector2, spread: float, u: float, tint: Color, count := 6) -> void:
	if u<=0 or u>=1: return
	for i in count:
		var d := Vector2.from_angle(TAU*i/count+.31)
		var q := at+d*spread*u+Vector2(0,7*u*u)
		stroke(c,q,q+d*4.0,Color(INK,1-u*u),3)
		stroke(c,q,q+d*3.0,Color(tint,1-u*u),2)


static func arc(c, at: Vector2, rx: float, ry: float, start: float, end: float, tint: Color, thick := 1.5) -> void:
	var trail := PackedVector2Array()
	for i in 21:
		var p := (at+Vector2.from_angle(lerpf(start,end,i*.05))*Vector2(rx,ry)).round()
		if trail.is_empty() or p!=trail[-1]: trail.append(p)
	if trail.size()>1: c.draw_polyline(trail,tint,thick)


static func ripple(c, at: Vector2, u: float, r := 24.0, tint := MINT) -> void:
	if u<=.0 or u>=1.0: return
	var radius := 5+r*u
	var a := sin(PI*u)
	arc(c,at+Vector2.DOWN,radius,radius*.28,.06,2.98,Color(SEA,.75*a),2)
	arc(c,at,radius,radius*.28,.06,2.98,Color(tint,a),1.7)
	arc(c,at,radius,radius*.28,3.45,6.1,Color(tint,.76*a))


static func bubble(c, p: Vector2, r: float, alpha := 1.0) -> void:
	c.draw_circle(p.round(),r,Color(GEM,.3*alpha))
	arc(c,p,r,r,0,TAU,Color(SEA,.82*alpha),2)
	arc(c,p,r-.7,r-.7,2.8,5.7,Color(FROST,alpha),1.7)
	arc(c,p,r-.7,r-.7,.16,1.9,Color(MINT,alpha),1.5)
	pixel(c,p-Vector2(.45,.5)*r,Color(FROST,alpha))


static func leaf(c, foot: Vector2, tip: Vector2, width: float, tint: Color, edge := LEAF) -> void:
	var m := foot.lerp(tip,.57)
	var w := foot.direction_to(tip).orthogonal()*width
	if w.length_squared()<.5: return
	c.draw_colored_polygon(PackedVector2Array([foot,m-w,tip,m+w]),edge)
	c.draw_colored_polygon(PackedVector2Array([foot,m-w*.64,tip,m+w*.18]),tint)
	stroke(c,foot,tip,Color(HONEY,.6),1)


static func grass(c, at: Vector2, height: float, wind: float, tint := LIME) -> void:
	for i in range(-2,3):
		var p := at+Vector2(i*3,0)
		var q := p+Vector2(i*4+wind*2,-height*(1-.17*absi(i)))
		leaf(c,p,q,3.2,tint)


static func nest(c, center: Vector2, twigs: int, twig := GOLD) -> void:
	oval(c,center+Vector2(0,3),18,5,SHADE)
	oval(c,center,16,7,BARK)
	oval(c,center+Vector2(0,-1),11,4,Color("402d38"))
	for i in twigs:
		var a := float(i)*2.42
		var p := center+Vector2(cos(a)*14,sin(a)*5.2)
		var tip := Vector2(-sin(a)*6,3*cos(a))
		stroke(c,p-tip,p+tip,BARK,4)
		stroke(c,p-tip,p+tip,twig if i%2 else Color("dc8345"),2)
		if i%3==0: pixel(c,p,HONEY,3,1)


static func bird(c, p: Vector2, wing: float, dir: int) -> void:
	var head := p+Vector2(3*dir,-1)
	for k in [-1,1]:
		stroke(c,p,p+Vector2(-dir*8,k*2+1),INK,1.8)
	oval(c,p,5,3,INK)
	oval(c,p+Vector2(0,1),4,2,FROST)
	oval(c,head,3,3,INK)
	pixel(c,head+Vector2(dir,-1),FROST,1,1)
	pixel(c,head+Vector2(dir*4-1,0),GOLD,3,1)
	var tip := p+Vector2(-dir*7,wing*9-1)
	var elbow := p.lerp(tip,.54)+Vector2(4*dir,-2)
	stroke(c,p,elbow,INK,4.6)
	stroke(c,elbow,tip,INK,3)
	stroke(c,p,elbow,Color("5478db"),2.4)
	stroke(c,elbow,tip,GEM,1)


static func fish(c, p: Vector2, dir: int, shade: Color, t: float) -> void:
	var tail := p+Vector2(-dir*6,2*sin(t*9))
	stroke(c,p,tail,INK,3)
	for k in [-1,1]:
		stroke(c,tail,tail+Vector2(-dir*2,k*2),INK,2.5)
		stroke(c,tail,tail+Vector2(-dir*2,k*2),shade,1.3)
	oval(c,p,5,3,INK)
	oval(c,p,4,2,shade)
	pixel(c,p+Vector2(dir*2,-1),INK,1,2)
	pixel(c,p-Vector2(2,1),FROST,2,1)


static func bolt(c, start: Vector2, end: Vector2, t: float, tint := GOLD) -> void:
	var normal := start.direction_to(end).orthogonal()
	var p := start
	for j in range(1,8):
		var q := start.lerp(end,j/7.0)
		if j!=7: q+=normal*(4*sin(j*7.73+floorf(t*12)))
		stroke(c,p,q,Color(INK,.78),4)
		stroke(c,p,q,tint,2.5)
		stroke(c,p,q,FROST,1.0)
		p = q
