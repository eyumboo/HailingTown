extends RefCounted
## 分镜的公共画笔。point 和 brush 均为局部坐标，只有字体映射到屏幕之后才绘制。
const INK := Color("0b1024")
const PAPER := Color("fff8dc")
const SKY := Rect2(-48,-48,1376,816)
static var _type := {}


static func phase(a: float, b: float, v: float) -> float:
	return clampf((v-a)/(b-a),0,1)


static func pulse(a: float, b: float, d: float, v: float) -> float:
	return smoothstep(a,b,v)*(1.0-smoothstep(b,d,v))


static func grad(c: Control, top: Color, bottom: Color) -> void:
	c.draw_polygon(PackedVector2Array([Vector2(-8,-8),Vector2(1288,-8),Vector2(1288,728),Vector2(-8,728)]),
			PackedColorArray([top,top,bottom,bottom]))


static func tri(c: Control, a: Vector2, b: Vector2, d: Vector2, col: Color) -> void:
	c.draw_primitive(PackedVector2Array([a,b,d]),PackedColorArray([col,col,col]),PackedVector2Array())


static func quad(c: Control, a: Vector2, b: Vector2, d: Vector2, e: Vector2, col: Color) -> void:
	c.draw_primitive(PackedVector2Array([a,b,d,e]),PackedColorArray([col,col,col,col]),PackedVector2Array())


static func spike(c: Control, a: Vector2, b: Vector2, width: float, col: Color) -> void:
	var n := (b-a).normalized().orthogonal()*(width*.5)
	tri(c,a+n,a-n,b,col)


static func gleam(c: Control, center: Vector2, radius: float, col: Color, angle:=0.0, ratio:=.62) -> void:
	if radius<.6 or col.a<=.005: return
	var x := Vector2.from_angle(angle)*radius
	var y := x.orthogonal()*ratio
	for s in [-1,1]:
		tri(c,center-.19*y,center+x*s,center+.19*y,col)
		tri(c,center-.115*x,center+y*s,center+.115*x,col)


static func glow(c: Control, at: Vector2, radius: float, col: Color) -> void:
	if radius < 1 or col.a < .01: return
	for k in range(8,0,-1):
		var r := .125*k
		c.draw_circle(at,radius*r,Color(col,col.a*(.22-.18*r)))


# 在当前相机下直接取图集中的真身残像，不覆盖调用方的缩放、震动和位移。
static func echo(c: Control, sprite: AtlasTexture, at: Vector2, width: float, angle: float, mirror: bool, tint: Color) -> void:
	if tint.a<.01: return
	var region := sprite.region
	var dim := region.size*(width/region.size.x)
	var extent := sprite.atlas.get_size()
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
		pts.append(at+((corner-Vector2(.5,.5))*dim).rotated(angle))
		if mirror: corner.x=1.0-corner.x
		uv.append((region.position+region.size*corner)/extent)
	c.draw_polygon(pts,PackedColorArray([tint]),uv,sprite.atlas)


static func orbit(c: Control, at: Vector2, r: Vector2, col: Color, w: float, start:=0.0, span:=TAU, tilt:=0.0) -> void:
	if w<=.12 or col.a<.008 or span<.001 or r.x<.5: return
	var points := PackedVector2Array()
	var n := clampi(ceili(13*span),5,84)
	for i in n+1:
		points.append(at+(r*Vector2.from_angle(start+span*i/n)).rotated(tilt))
	c.draw_polyline(points,col,w,true)


# 在起止两端收尖的弧带，适合刀光和水流。两边共用每一截法线，不依赖槽点顺序。
static func stroke(c: Control, points: PackedVector2Array, w: float, col: Color) -> void:
	var n := points.size()-1
	if n<1 or w<.3 or col.a<.004: return
	var prev := Vector2.ZERO
	for i in range(1,n+1):
		var tangent := points[mini(i+1,n)]-points[i-1]
		var next := tangent.normalized().orthogonal()*w*sin(PI*i/n)*.5
		quad(c,points[i-1]+prev,points[i]+next,points[i]-next,points[i-1]-prev,col)
		prev = next


static func bezier(a: Vector2, b: Vector2, d: Vector2, e: Vector2, lo:=0.0, hi:=1.0, n:=32) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in n+1:
		points.append(a.bezier_interpolate(b,d,e,lerpf(lo,hi,float(i)/n)))
	return points


static func rays(c: Control, at: Vector2, n: int, start: float, reach: float, width: float, col: Color, spin: float, flat:=1.0) -> void:
	for i in n:
		var v := Vector2.from_angle(i*TAU/n+spin+.035*sin(9.4*i))*Vector2(1,flat)
		var len0 := start*(1+.23*sin(i*43.15))
		var len1 := len0+reach*(.66+.33*cos(i*38.87))
		spike(c,at+v*len1,at+v*len0,width*(.66+.31*sin(i*42.4)),col)


static func tones(c: Control, at: Vector2, cols: int, rows: int, pitch: float, col: Color, slope:=0.0) -> void:
	for j in rows:
		for i in cols:
			var size := pitch*(.55-.48*float(j)/rows)
			var mark := at+pitch*Vector2(i+.5*(j%2),j+slope*i)
			if SKY.has_point(mark):
				c.draw_rect(Rect2(mark.round(),Vector2.ONE*size),col)


static func glitter(c: Control, center: Vector2, radius: Vector2, t: float, col: Color, count: int) -> void:
	for i in count:
		var u := fposmod(t+i*.382,1.0)
		var point := center+Vector2.from_angle(i*2.4+t*.34)*radius*(.58+.39*sin(i*39.1)+u*.16)
		gleam(c,point,(4+i%11)*sin(u*PI),col,.24*u,1.32)


static func _face(style: int) -> Font:
	if not _type.has(style):
		var system := SystemFont.new()
		var fonts := PackedStringArray()
		match style:
			0: fonts = PackedStringArray(["Noto Sans SC","Microsoft YaHei","Noto Sans CJK SC"])
			1: fonts = PackedStringArray(["Noto Serif SC","STZhongsong","Noto Serif CJK SC","SimSun"])
			2: fonts = PackedStringArray(["STKaiti","KaiTi","Noto Serif CJK SC","SimSun"])
		system.font_names=fonts
		system.font_weight = 900 if style!=2 else 700
		system.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		var variation := FontVariation.new()
		variation.base_font=system
		variation.variation_embolden=.53 if style==2 else .22
		_type[style]=variation
	return _type[style]


static func text(c: Control, word: String, center: Vector2, size: int, col: Color, font: Font, edge:=0, ink:=INK) -> void:
	var width := font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var pen := (center+Vector2(-.5*width,(font.get_ascent(size)-font.get_descent(size))*.5)).round()
	if edge>0: c.draw_string_outline(font,pen,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,edge,ink)
	c.draw_string(font,pen,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)


# 先映射标题中心，再逐字排字。反方出招时只反转镜头和斜度，保留汉字方向与阅读顺序。
static func title(c: Control, base: Transform2D, word: String, center: Vector2, size: int,
		t: float, fill: Color, rim: Color, ink: Color, style: int, angle:=0.0, tilt:=0.0, vertical:=false) -> void:
	var font := _face(style)
	var sign_x := base.x.x
	var letters := Transform2D(angle*sign_x,base*center)
	for i in word.length():
		var delay := i*.028
		var rise := 1-smoothstep(delay,.146+delay,t)
		var overshoot := pulse(.045,.14,.23,t-delay)
		var shift := float(i)-(word.length()-1)*.5
		var pin := Vector2(0,shift*size*1.03) if vertical else Vector2(shift*size*1.03,0)
		var slide := (Vector2(0,-1) if vertical else Vector2(sign_x,-.2))*rise*110
		if style!=1: pin.y += (2*(i%2)-1)*size*.033
		var scale := 1.0+.16*overshoot+.23*rise
		var pose := Transform2D(.08*rise,Vector2.ONE*scale,0,pin+slide)
		pose.y.x = -tilt*scale
		c.draw_set_transform_matrix(letters*pose)
		var alpha := 1.0-rise
		var stroke_size := maxi(2,roundi(size*.064))
		text(c,word[i],Vector2(3,8),size,Color(rim,alpha),font,stroke_size+2,Color(ink,alpha))
		text(c,word[i],Vector2.ZERO,size,Color(fill,alpha),font,stroke_size,Color(ink,alpha))
	c.draw_set_transform_matrix(base)


static func credit(c: Control, base: Transform2D, name: String, center: Vector2, col: Color, angle:=0.0) -> void:
	c.draw_set_transform(base*center,angle*base.x.x)
	for s in [-1,1]:
		c.draw_line(Vector2(s*93,0),Vector2(s*154,0),col,2)
		gleam(c,Vector2(s*90,0),8,col,0,1.5)
		gleam(c,Vector2(s*162,0),4,col)
	text(c," ".join(name.split("")),Vector2.ZERO,27,col,_face(0),6)
	c.draw_set_transform_matrix(base)
