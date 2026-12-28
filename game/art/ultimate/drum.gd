extends RefCounted
## 先吸气，再击颊鼓，双掌随着落雷同时着地。鼓皮的变形只沿鼓轴。
const Ink := preload("ink.gd")
const Frog := preload("res://art/motion/ex18.gd")
const EYE := Vector2(.397,.47)
const DARK := Color("0e1245")
const COLOR := Color("ffce29")
const SKY := Color("39daff")
const MILK := Color("fffde5")
const RED := Color("ed481b")


static func _bolt(c: Control, a: Vector2, b: Vector2, step: int, width: float, alpha: float) -> void:
	if width<.16 or alpha<.01: return
	var path := PackedVector2Array([a])
	var axis := (b-a).orthogonal().normalized()
	var span := minf(53,a.distance_to(b)*.14)
	for i in range(1,10):
		var t := float(i)/10
		var node := a.lerp(b,t)+axis*span*(sin(4.2*i+step*71)*.77+sin(i*1.67+step*13.0)*.43)
		path.append(node)
		if i==4 or i==7:
			var tip := node+axis*span*(1.5 if i==4 else -1.1)+(b-a)*.13
			Ink.spike(c,node,tip,1.9*width,Color(SKY,alpha))
	path.append(b)
	c.draw_polyline(path,Color(Color("2745ee"),.49*alpha),4*width)
	c.draw_polyline(path,Color(SKY,alpha),2*width)
	c.draw_polyline(path,Color(MILK,alpha),width)


static func _drum(c: Control, center: Vector2, r: float, height: float, t: float) -> void:
	var down := center+Vector2(0,r*.44)
	for d in 20:
		var left := (d*.1-1)*r
		var right := left+r*.1
		var tint := Color("a12417") if d%2 else RED
		Ink.quad(c,center+Vector2(left,0),center+Vector2(right,0),down+Vector2(right,0),down+Vector2(left,0),tint)
	for j in 4:
		var y := center.y+r*.124*j
		c.draw_line(Vector2(center.x-r,y),Vector2(center.x+r,y),DARK,6)
		var rim := r*(1.0+j*.006)
		Ink.orbit(c,Vector2(center.x,y),Vector2(rim,height),COLOR,6,0,PI)
	var last := center+Vector2(r,0)
	for j in range(1,65):
		var pt := center+Vector2.from_angle(j*TAU/64)*Vector2(r,height)
		Ink.tri(c,last,center,pt,Color("f7af27"))
		last=pt
	Ink.orbit(c,center,Vector2(r,height),DARK,19)
	Ink.orbit(c,center,Vector2(r-4,height-3),MILK,5)
	Ink.orbit(c,center,Vector2(r*.88,height*.84),RED,6)
	for i in 40:
		var mark := center+Vector2.from_angle(TAU*i/40)*Vector2(r+3,height+1)
		c.draw_circle(mark,5,COLOR)
	for i in 3:
		Ink.orbit(c,center,Vector2(r*.7,height*.7),DARK,9,t+i*TAU/3,1.31)


static func shot(c: Control, base: Transform2D, t: float) -> void:
	var clap := Ink.pulse(.25,.414,.56,t)
	var leap := smoothstep(.385,.728,t)
	var drop := pow(Ink.phase(.704,.945,t),2)
	var shake := 5*sin(t*144)*(clap+drop)
	var step := floori(17*t)
	Ink.grad(c,Color("162f91"),DARK)
	var at := Vector2(640+shake,326)
	c.draw_circle(at,303,COLOR)
	c.draw_circle(at,272,Color("fc8421"))
	Ink.rays(c,at,46,246,1081,95,Color("456fff"),t*.066)
	Ink.rays(c,at,39,172,934,48,Color("101558"),t*.066)
	Ink.rays(c,at,34,332,720,33,MILK,t*.12)
	Ink.tones(c,Vector2(0,6),30,8,16,Color("92edff55"),-.1)
	Ink.tones(c,Vector2(875,583),29,12,15,Color("92edff77"),-.12)
	for i in 8:
		var a := Vector2.from_angle(i*TAU/8+.41)
		_bolt(c,at+a*186,at+a*850,step+17*i,5+3*clap,.92)
	# 构图两端的鼓槌形闪电，中央留给腾空的双掌。
	for s in [-1,1]:
		var o := Vector2(640,358)
		var v := Vector2(1.0*s,1)
		var p0 := o+Vector2(494,-389)*v
		var p1 := o+Vector2(282,55)*v
		var p2 := o+Vector2(412,-33)*v
		var p3 := o+Vector2(254,370)*v
		var shape := PackedVector2Array([p0,p1,p2,p3])
		c.draw_polyline(shape,DARK,53)
		c.draw_polyline(shape,COLOR,30)
		c.draw_polyline(shape,MILK,8)
	var desk := Vector2(640+shake,583+clap*13)
	_drum(c,desk,375+32*drop,97-13*drop,2.0*t)
	var foot := Vector2(641+shake,563-65*leap+110*drop+17*clap)
	var zoom := 1.88+.14*clap+.15*leap+.085*drop
	var clip := .025+.26*smoothstep(.0,.415,t)+.051*leap+.08*drop
	var pose := base*Transform2D(-.084*sin(t*5),Vector2.ONE*zoom,0,foot)
	Frog.draw(c,pose,"signature",clip,2*t,Color.WHITE)
	c.draw_set_transform_matrix(base)
	for s in [-1,1]:
		var hit := foot+Vector2(131*s,-256)
		Ink.gleam(c,hit,122*clap,MILK,.24*s,.73)
		if drop>.05:
			_bolt(c,hit,desk+Vector2(180*s,-18),step+s,6*drop,1)
			Ink.gleam(c,desk+Vector2(180*s,-18),142*drop,MILK,.16*s,.55)
	for i in 2:
		var r := Ink.phase(.376+.07*i,.77+.07*i,t)
		if r>0 and r<1:
			Ink.orbit(c,at,Vector2.ONE*(209+560*r),Color(MILK,1-r),17*(1-r))
	Ink.title(c,base,"万雷",Vector2(193,244+shake),161,t,MILK,RED,DARK,0,-.21,.19)
	Ink.title(c,base,"震鼓",Vector2(1084,457-shake),159,t-.057,COLOR,RED,DARK,0,-.21,.19)
	Ink.credit(c,base,"雷鼓熊蛙",Vector2(207,386),MILK,-.21)


static func _slam(c: Control, at: Vector2, p: float, step: int) -> void:
	# 颊鼓蓄起的雷光凝成两道掌影。蹼端碰到地面后回弹，掌印向外传成鼓波。
	var fall := Ink.phase(.555,.64,p)
	var bounce := Ink.phase(.64,.743,p)
	var strength := Ink.pulse(.56,.632,.743,p)
	if strength<.02: return
	for i in 2:
		var sign_x := 2*i-1
		var palm := at+Vector2(sign_x*(131-49*fall+44*bounce),-269*(1-fall*fall)-75*sin(PI*bounce))
		var size := Vector2(148,116)*(.77+.23*fall)
		var axis := Vector2(sign_x*54,-251)
		Ink.spike(c,palm,palm+axis,131,Color(SKY,strength*.63))
		Ink.spike(c,palm,palm+axis,98,Color(MILK,strength*.82))
		_bolt(c,palm+axis,palm,step+3*i,5,strength)
		Ink.glow(c,palm,111,Color(COLOR,strength))
		c.draw_texture_rect_region(Frog.PARTS,Rect2(palm-size*.5,size),Frog.PALM[i],Color(1.26,1.62,1.55,.92*strength))
		if bounce>0:
			var joint := at+Vector2(82*sign_x,54)
			Ink.gleam(c,joint,78*(1-bounce),MILK,.21*sign_x,.73)
			Ink.orbit(c,joint,Vector2(59,19)*(1+1.6*bounce),Color(COLOR,strength),7*(1-bounce))


static func field(c: Control, p: float, src: Vector2, dst: Vector2, s: float, small: bool) -> void:
	var step := floori(p*43)
	var warm := Ink.pulse(.0,.46,.61,p)
	for sign_x in [-1,1]:
		var spot := src+Vector2(49*sign_x,1)
		Ink.orbit(c,spot,Vector2.ONE*(22+warm*19),Color(COLOR,warm),4)
		if warm>.09:
			_bolt(c,spot,spot+Vector2(77*sign_x,-59+33*sin(p*61)),step,2,warm)
	if p<.48: return
	var hit := Ink.pulse(.596,.64,.784,p)
	var ready := Ink.phase(.50,.64,p)
	var ground := dst+Vector2(0,72)
	for i in 3:
		var a := fposmod(i*.366+p*3.12,1.0)
		Ink.orbit(c,ground,Vector2(146,37)*(1-a*.78),Color(COLOR,(1-a)*ready*(1-smoothstep(.63,.7,p))),4)
	var aimed := dst+Vector2(0,-356*(1-ready*ready))
	if p<.765:
		_bolt(c,dst+Vector2(29*s,-423),aimed,step,6+8*hit,Ink.pulse(.51,.64,.765,p))
		if not small: _slam(c,dst+Vector2(0,18),p,step)
	if p<.64: return
	var out := Ink.phase(.64,.97,p)
	var alpha := 1-smoothstep(.18,.96,out)
	Ink.glow(c,dst,109,Color(COLOR,hit))
	Ink.gleam(c,dst,99*hit,MILK,-.17*s,.91)
	for i in (4 if small else 10):
		var v := Vector2.from_angle(i*2.4)*Vector2(287,159)
		_bolt(c,dst+v*(.35+out*.38),dst+v*(.62+.65*out),step+i,4*alpha,alpha)
	for i in 3:
		var u := Ink.phase(.64+i*.04,.89+i*.04,p)
		if u==0 or u==1: continue
		var r := Vector2(375,78)*sqrt(u)
		Ink.orbit(c,ground,r,Color(SKY,1-u),13*(1-u))
		Ink.orbit(c,ground,r*.91,Color(COLOR,1-u),5)
