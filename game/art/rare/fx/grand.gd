extends "elements.gd"
## EX 独立镜头。先画随技能展开的环境，角色出场之后再画振动、抛射或收束。
func grand(front: bool) -> void:
	if not skill: return
	var a := energy if not front else pulse(hit-.084,hit+.016,hit+.296,p)
	if a<.002: return
	var c := point if front else body
	var w := (1. if ult else .72)*(.79+.21*growth)
	var r := (127.+73.*cut+24.*charge)*w
	if front: r=(70.+128.*smoothstep(hit-.06,hit+.245,p))*w
	match id:
		"ember": _caldera(c,r,a,front)
		"tide": _garden(c,r,a,front)
		"ex26": _orchid(c,r,a,front)
		"ex44": _bell(c,r,a,front)
		"ex50": _granary(c,r,a,front)
		"ex18": _gong(c,r,a,front)
		"ex38": _rain(c,r,a,front)
		"ex42": _eclipse(c,r,a,front)


# 熔岩沿柱状黑曜石的剖面爬升，打击后裂缝向两侧扩散。
func _caldera(c: Vector2,r: float,a: float,front: bool) -> void:
	if not front:
		var rim := Vector2(c.x,422.)
		glow(c,1.8*r,Color(hot,.86*a))
		for i in range(-5,6):
			var base := rim+Vector2(i*r*.327,17.*cos(i))
			var height := (1.87-.68*absf(sin(i*2.634+1.)))*r
			var tip := base+Vector2(i*r*.169,-height)*a
			var edge := Vector2(r*.209,0)
			quad(base-edge,tip-edge,tip+edge,base+edge,Color(INK,a))
			quad(tip-edge,tip+Vector2(0,-r*.35*a),tip+edge,tip+Vector2(0,r*.116),Color("812e3a",a))
			spike(tip+edge,base+edge,r*.211,Color(hot,a))
			line(tip-edge,tip-Vector2(0,r*.35*a),3.5,Color(second,a))
			var vein := base.lerp(tip,fposmod(p*.45+.72*i,1.))
			line(vein,vein+Vector2(14,-16),4,Color(second,a))
			line(vein+Vector2(14,-16),vein+Vector2(6,-31),3,Color(hot,a))
		ring(c,r*1.12,9.,Color(second,a*.8),1.,tick,PI*1.8,27)
		return
	for side in [-1.,1.]:
		var last := Vector2(c.x,417.)
		for j in range(1,9):
			var e := Vector2(c.x+side*j*r*.21,412.+sin(j*4.)*16.)
			line(last,e,17.,Color(hot,.8*a))
			line(last,e,5.,Color(bright,a))
			spike(e,e+Vector2(side*j*4.,-r*(.5+.36*sin(j)))*a,24,Color(hot,.7*a))
			last=e
	for j in 13:
		var pos := c+v(j*2.4,r*(.72+.37*sin(j)))+Vector2(0,(1.-a)*95.)
		jewel(pos,j+tick*2.,r*.15,Color("401f33",a))
		line(pos,pos+v(j+tick*2.,r*.126),3.,Color(hot,a))


func coral(root_at: Vector2,h: float,side: float,a: float,col: Color) -> void:
	var k := root_at
	for j in range(1,6):
		var tip := k+Vector2(side*(.129+.09*sin(j*2.+tick)),-.211)*h
		line(k,tip,h*(.108-.013*j),Color(INK,a))
		line(k,tip,h*(.076-.009*j),Color(col,a))
		var arm := tip+Vector2(side*(.172 if j%2 else -.15),-.09)*h
		line(tip,arm,h*.049,Color(col,a))
		var bud := arm+Vector2(0,-h*.127)
		line(arm,bud,h*.041,Color(col,a))
		disc(bud,h*.036,Color(bright,a),1.,7)
		k=tip


func _garden(c: Vector2,r: float,a: float,front: bool) -> void:
	if not front:
		for i in 5:
			var root_at := Vector2(c.x-260.+132.*i,0.)
			spike(root_at,root_at+Vector2(-113.+33.*sin(tick),475.),65.,Color(ICE,.15*a))
		for side in [-1.,1.]:
			for i in 3:
				var b := Vector2(c.x+side*r*(.47+.38*i),451.)
				coral(b,r*(1.27+.33*sin(i+1.))*a,side,a,second if i%2==0 else hot)
			swirl(c,r*1.4,tick*1.3+side*1.57,r*.114,Color(hot,.68*a),.96)
		return
	for j in 15:
		var u := fposmod(j*.29+p*2.37,1.)
		var q := Vector2(c.x+sin(j*2.48+u*.7)*r*1.45,458.-u*397.)
		var alpha := a*sin(u*PI)
		disc(q,9.+j%5,Color(hot,alpha*.38))
		ring(q,9.+j%5,2.1,Color(ICE,alpha))
		glint(q+Vector2(3,-4),7.,Color(PEARL,alpha))
	for k in 3:
		var at := Vector2(c.x,439.-k*r*.32)
		ring(at,r*1.4,7.,Color(hot,a*.65),.23,0.,PI,33,-.17+.13*k)
		ring(at,r*1.4+9.,3.,Color(ICE,a*.77),.23,.24,2.01,22,-.17+.13*k)


# 兰瓣从身后开扇，五刀分别留下交错的花瓣和剑痕。
func _orchid(c: Vector2,r: float,a: float,front: bool) -> void:
	if not front:
		for j in 9:
			var angle := -PI*.5+(j-4.)*(.12+.325*charge)
			var len := r*(1.23+.25*cos(j*PI))
			leaf(c,angle,len,len*.236,Color(second,a*.78))
			leaf(c,angle,len*.96,len*.211,Color(hot,a*.86))
			spike(c,c+v(angle,len*.883),len*.196,Color(bright,a*.87))
			line(c,c+v(angle,len*.79),2.4,Color("a91c55",a))
			disc(c+v(angle,len*.92),5.,Color(PEARL,a),1.,5)
		return
	for j in hits:
		var e := pulse(beat(j)-.042,beat(j),beat(j)+.126,p)
		if e>.01: strike(c+Vector2(0,23.-9*j),-.91+j*.48,164.,e)
	for i in 19:
		var ang := i*2.4
		var pos := c+v(ang,r*(.93+.23*sin(i)))+Vector2(7.*sin(i+tick*2.),(1.-a)*58.)
		leaf(pos,ang+tick*2.,21.+i%5,8.,Color(hot if i%3 else bright,a))
		if i%6==0: flower(pos,ang,22.,Color(hot,a))


func chain(start: Vector2,end: Vector2,a: float,col: Color,n := 9) -> void:
	var angle := (end-start).angle()
	var r := start.distance_to(end)/n*.63
	for j in n:
		var pos := start.lerp(end,(j+.5)/n)
		ring(pos,r,3.8,Color(col,a),.54 if j%2 else .23,0.,TAU,10,angle)
		ring(pos,r,1.3,Color(bright,a),.54 if j%2 else .23,.26,1.91,5,angle)


func _bell(c: Vector2,r: float,a: float,front: bool) -> void:
	if not front:
		var rise := c-Vector2(0,1.13*r)
		for side in [-1.,1.]:
			var edge := c+Vector2(side*1.43*r,.67*r)
			chain(Vector2(480.+side*339.,0),edge,a,hot,13)
			var shoulder := rise+Vector2(side*r*.64,r*.19)
			quad(rise,shoulder,edge,c+Vector2(0,r*.64),Color("493459",a))
			line(shoulder,edge,7.,Color(hot,a))
			line(rise,shoulder,7.,Color(hot,a))
		for j in 4:
			ring(c+Vector2(0,(.55+j*.086)*r),r*(1.43+.045*j),5.,Color(hot,a),.147)
		ring(rise,r*.21,8.,Color(second,a))
		return
	for side in [-1.,1.]:
		var offset := Vector2(side*r*.91,r*.47)
		chain(c-offset,c+offset,a,hot,13)
		for j in 3:
			var k := fposmod(j*.33+p*3.,1.)
			ring(c,(k+.26)*r,5.,Color(second,a*(1.-k)),.68,0.,TAU,32,.23*side)


# 栗壳外刺向外翻开，金色谷粒抛起再按弧线落入堡垒。
func _granary(c: Vector2,r: float,a: float,front: bool) -> void:
	if not front:
		for j in 17:
			var ang := PI+(j*.0625*PI)
			var tip := c+v(ang,r*1.2)
			var d := v(ang+PI*.5,r*.147)
			var out := tip+v(ang,r*(.27+.1*cos(j)))
			face(PackedVector2Array([tip-d,tip+d,out]),Color(second,a))
			line(tip-d,out,3.,Color(bright,a))
			quad(tip-d,tip+d,tip+d-v(ang,r*.475),tip-d-v(ang,r*.475),Color("7d3632",a))
			if j%2==1: leaf(tip,ang+PI,34.,11.,Color(hot,a))
		ring(c,r*1.214,9.,Color(hot,a),1.,PI,PI,32)
		for side in [-1.,1.]:
			var base := Vector2(c.x+side*r*1.16,451.)
			var tip := base+Vector2(-side*r*.155,-r*1.33)
			line(base,tip,6.,Color(hot,a))
			for j in 7:
				for k in [-1.,1.]:
					leaf(base.lerp(tip,.28+.105*j),-PI*.5+k*.69,36.,10.,Color(bright,a))
		return
	for i in 21:
		var t := clampf((p-hit+.06-(i%4)*.013)*3.64,0.,1.)
		var side := 1. if i%2 else -1.
		var pouch := c+Vector2(side*body_size.x*.275,body_size.y*.16)
		var pos := pouch+Vector2(side*(.72+.37*cos(2.4*i))*163.*t,-sin(t*PI)*(119.+i%7*19.)+121.*t)
		jewel(pos,t*8.+i,15.,Color(hot,a))
		if i%4==0: glint(pos,25.,Color(PEARL,a),t)


func _gong(c: Vector2,r: float,a: float,front: bool) -> void:
	if not front:
		for j in 12:
			var pos := Vector2(83.*j,76.+26.*sin(j+tick))
			disc(pos,109.,Color(INK,.7*a),.57,10)
			spike(pos+Vector2(8,55),pos+Vector2(-53,242.),3.,Color(ICE,a*.39))
		for side in [-1.,1.]:
			var center := c+Vector2(side*r,-r*.18)
			disc(center,r*.67,Color("b45626",a))
			for i in 6:
				ring(center,r*(.66-.093*i),5.-.43*i,Color(hot,a*(.87-i*.085)))
			disc(center,r*.19,Color(bright,a))
			bolt(Vector2(center.x+side*81.,47.),center,8.,Color(second,a),floorf(p*37.))
		return
	for j in range(-1,2):
		bolt(Vector2(c.x+j*91.,4.),c,14.-absf(j)*5.,Color(hot,a),j+floorf(p*42.))
		ring(c,r*(.83+j*.18),6.,Color(second,a),.61)
	for i in 7:
		var angle := TAU*i/7.
		bolt(c+v(angle,r*.38),c+v(angle,r*1.33),5.,Color(hot,a),i*2.+floorf(p*31.))


func _rain(c: Vector2,r: float,a: float,front: bool) -> void:
	if not front:
		var last := Vector2.ZERO
		for j in 9:
			var ang := -PI+j*.125*PI
			var pos := c+v(ang,r*1.39)*Vector2(1.23,.77)
			if j>0: line(last,pos,2.9,Color(second,a))
			glint(pos,29.,Color(bright,a),tick*.2)
			var end := pos+Vector2(13.*sin(tick+j),29.+19.*absf(sin(j*2.4)))
			line(pos,end,2.1,Color(hot,a))
			spike(end,end+Vector2.UP*24.,37.,Color(hot,a))
			ring(end,18.,3.,Color(PEARL,a),.35)
			jewel(end+Vector2.DOWN*13.,PI*.5,9.,Color(second,a))
			last=pos
		return
	for i in 14:
		var k := fposmod(i*.278+p*2.5,1.)
		var pos := Vector2(c.x+cos(i*2.4)*213.,74.+k*359.)
		var col := Color(hot,a*sin(PI*k))
		spike(pos,pos+Vector2(0,-73),6.,col)
		glint(pos,23.,col)
		ring(Vector2(pos.x,431.),17.+k*24.,3.,Color(second,a*pow(k,3)),.28)


func _eclipse(c: Vector2,r: float,a: float,front: bool) -> void:
	if not front:
		rect(0,0,960,540,Color(INK,a*.68))
		for side in [-1.,1.]:
			var pos := c+Vector2(side*r*.97,-r*.325)
			var iris := r*.465
			var lid := .22+.56*smoothstep(0.,.8,charge)
			var crimson := Color("ff603e",a)
			glow(pos,iris*1.74,crimson)
			disc(pos,iris,Color(INK,a))
			ring(pos,iris,12.,crimson,1.,tick,TAU)
			ring(pos,iris*.87,2.,Color(second,a))
			disc(pos,iris*.51,Color(hot,a),lid)
			disc(pos,iris*.13,Color(INK,a),2.4)
			for i in 12:
				var u: float = i*PI/6.+tick*side*.32
				spike(pos+v(u,iris),pos+v(u,iris*1.43),9.,crimson)
		return
	for j in 7:
		var x := c.x+(j-3)*41.
		var extent := 370.+51.*sin(j*4.)
		spike(Vector2(x,0),Vector2(x,extent*a),51.,Color(dark,.94*a))
		line(Vector2(x,0),Vector2(x,extent*a),2.,Color(hot,a*.7))
	ring(c,r*.81,10.,Color("ff5438",a))
	swirl(c,r,3.7*tick,r*.277,Color(INK,a))
