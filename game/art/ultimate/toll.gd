extends RefCounted
## 潮钟在水下摆动。链节以相邻采样点的连线定向，绷紧后仅在交点回弹。
const Ink := preload("ink.gd")
const Roster := preload("res://art/duel/roster.gd")
const EYE := Vector2(.528,.347)
const DARK := Color("090d28")
const COLOR := Color("58ffb3")
const GLASS := Color("167c85")
const BRASS := Color("d4a257")
const LIGHT := Color("fff0ac")


static func _chain(c: Control, from: Vector2, to: Vector2, sag: float, width: float, shift: float, alpha: float) -> void:
	if alpha<=.015 or from.distance_squared_to(to)<100: return
	var rope := to-from
	var n := clampi(roundi(rope.length()/(2.64*width)),3,48)
	var rim := Color(BRASS,alpha)
	var shade := Color(DARK,alpha)
	for i in n:
		var t := (i+.5)/n
		var pos := from+rope*t+Vector2(0,sag*4*t*(1-t))
		var vel := rope+Vector2(0,4*sag*(1-2*t))
		var dir := vel.normalized()
		# 正面和侧面环交替。椭圆的中孔露出后景，窄边沿链条传递高光。
		var r := vel.length()/n*.69
		var near := .27 if i%2 else .94+.085*sin(shift+7*t)
		var lattice := dir.orthogonal()*width*near
		var loop := PackedVector2Array()
		for j in 17:
			var angle := j*PI/8
			loop.append(pos+dir*(r*cos(angle))+lattice*sin(angle))
		c.draw_polyline(loop,shade,width*.94)
		c.draw_polyline(loop,rim,width*.53)
		var shine := COLOR if (i+floori(shift))%6==0 else LIGHT
		c.draw_polyline(loop.slice(2,8),Color(shine,alpha),width*.21)
		c.draw_polyline(loop.slice(9,15),Color(GLASS,alpha*.71),width*.22)


static func _prism(c: Control, at: Vector2, r: float, a: float) -> void:
	var x := Vector2(.57*r,0)
	var y := Vector2(0,r)
	var pos := at-y*.13
	Ink.quad(c,at-x,pos,at+x,at-y,Color(Ink.PAPER,a))
	Ink.tri(c,at-x,pos,at+y,Color(COLOR,a))
	Ink.tri(c,at+x,pos,at+y,Color(GLASS,a))


static func _window(c: Control, center: Vector2, r: float, t: float) -> void:
	c.draw_circle(center,r+14,DARK)
	for i in 24:
		var a := i*PI/12+.031*sin(t*3)
		var v := Vector2.from_angle(a)
		var w := Vector2.from_angle(a+PI/12)
		var u := Vector2.from_angle(a+PI/24)
		var tip := center+u*r
		var lo := center+v*r*.58
		var hi := center+w*r*.58
		var tint := Color("196b79") if i%2 else Color("1b455f")
		Ink.quad(c,center,lo,tip,hi,tint)
		c.draw_line(lo,tip,BRASS,2)
		c.draw_line(hi,tip,BRASS,2)
		if i%2:
			var s := v.orthogonal()*12
			var mid := center+v*r*.829
			Ink.quad(c,mid-s,mid-v*33,mid+s,mid+v*33,COLOR)
	for rad in [r,r-9,r-35,r+12]:
		c.draw_arc(center,rad,0,TAU,108,BRASS if rad!=r-35 else GLASS,3,true)
	Ink.glow(c,center,r*.96,Color(COLOR,.73))


static func shot(c: Control, base: Transform2D, t: float) -> void:
	var breath := sin(t*PI)
	var toll := Ink.pulse(.31,.52,.82,t)
	var lock := smoothstep(.68,.965,t)
	var hub := Vector2(442+34*t,348-14*breath+31*lock)
	var zoom := .472+.026*t+.058*lock
	var turn := -.24*cos(5*t)+.09*lock
	var bell := Transform2D(turn,Vector2.ONE*zoom,0,hub)
	Ink.grad(c,Color("09112f"),Color("0d524f"))
	for i in 11:
		var x := i*148-132+52*t
		c.draw_rect(Rect2(x,-6,116,736),Color("151232"))
		c.draw_line(Vector2(x+15,0),Vector2(x+15,720),Color("34345a"),4)
		c.draw_line(Vector2(x+22,0),Vector2(x+22,720),Color("484262"),2)
	_window(c,Vector2(476+20*t,263),304+25*breath,t)
	for i in 3:
		var point := Vector2(100+i*223,-10)
		Ink.quad(c,point,point+Vector2(48,0),point+Vector2(359,752),point+Vector2(167,752),Color(COLOR,.061))
	Ink.glitter(c,Vector2(536,334),Vector2(736,431),t*.53,Color(COLOR,.82),48)
	var anchor := bell*Vector2(0,-547)
	_chain(c,Vector2(426,-190),anchor,22,15,9*t,1)
	# 摆到最低点时两条链索失去余量，锁扣向边缘拉直。
	for sign_x in [-1,1]:
		var joint := bell*Vector2(462*sign_x,-16)
		var end := Vector2(478+670*sign_x,36+71*sign_x)
		_chain(c,end,joint,(1-lock)*(148+54*sin(t*5+sign_x)),12,t*19,1)
		var bead := joint.lerp(end,.54)
		Ink.gleam(c,bead+Vector2(0,142*(1-lock)),15*toll,LIGHT)
	c.draw_set_transform_matrix(base*bell)
	c.draw_texture_rect(Roster.texture("ex44"),Rect2(-627,-613,1254,1226),false)
	c.draw_set_transform_matrix(base)
	var gem := bell*Vector2(43,170)
	Ink.glow(c,gem,73+85*toll,Color(COLOR,.62+.35*toll))
	Ink.gleam(c,gem,26+44*toll,Color(Ink.PAPER,.81),-.21,1.36)
	for j in 3:
		var u := Ink.phase(.37+j*.1,.83+j*.1,t)
		if u>0 and u<1:
			Ink.orbit(c,gem,Vector2(755,208)*u,Color(COLOR,.95*(1-u)),8*(1-u),0,TAU,turn*.8)
	for k in 2:
		var shift := k*196.0
		_chain(c,Vector2(-88,540+shift-97*lock),Vector2(860,740-shift+85*lock),56-48*lock,17-5*k,27*t,.96)
	# 竖排拓碑，先右列再左列。敌方出手时保持阅读次序。
	var name := Vector2(1014+66*(1.0-smoothstep(0,.34,t)),334)
	var size := 134
	var flow := name-Vector2(197,0)
	Ink.quad(c,flow+Vector2(-46,456),flow+Vector2(11,-380),flow+Vector2(408,-380),flow+Vector2(337,456),Color("090e27ef"))
	for x in [-166,155]:
		c.draw_line(name+Vector2(x-31,425),name+Vector2(x+32,-393),BRASS,3)
		c.draw_line(name+Vector2(x-23,425),name+Vector2(x+40,-393),GLASS,2)
	c.draw_line(name-Vector2(0,264),name+Vector2(0,227),Color("746148"),3)
	_prism(c,name-Vector2(0,264),21,1)
	_prism(c,name+Vector2(0,227),13,1)
	var handed := base.x.x
	Ink.title(c,base,"深海",name+Vector2(77*handed,-67),size,t,LIGHT,GLASS,DARK,1,0,0,true)
	Ink.title(c,base,"寂静",name+Vector2(-77*handed,57),size,t-.088,Color("dcffed"),GLASS,DARK,1,0,0,true)
	Ink.credit(c,base,"沉钟水母",name+Vector2(-17,274),COLOR)
	for j in 9:
		var xy := Vector2(81+j*74,740-fposmod(j*197+249*t,810))
		_prism(c,xy,8+j%4*5,.65)


static func field(c: Control, p: float, src: Vector2, dst: Vector2, s: float, small: bool) -> void:
	var call := Ink.pulse(0,.493,.685,p)
	Ink.glow(c,src,126,Color(COLOR,call*.91))
	for j in 3:
		var phase := fposmod(p*2+j*.33,1)
		Ink.orbit(c,src+Vector2(0,77*phase),Vector2(182,36)*phase,Color(COLOR,(1-phase)*call),4)
	if p<.476: return
	var advance := smoothstep(.505,.64,p)
	var lock := Ink.pulse(.58,.64,.753,p)
	var a := Ink.pulse(.486,.627,.998,p)
	if a<.01: return
	var radius := 46+176*(1-advance)-12*lock
	Ink.orbit(c,dst,Vector2.ONE*radius,Color(COLOR,a),3)
	if p<.641:
		_chain(c,src,src.lerp(dst,advance),65*s*(1-advance),6,p*28,a)
	for j in (2 if small else 4):
		var axis := Vector2.from_angle(.57 if j%2 else -.57)
		if j>=2: axis = axis.orthogonal()
		var length := 151+72*(1-advance)+22*lock
		var mid := dst+Vector2(275*(1-advance)*s,0)
		var r := 5.3 if j<2 else 3.4
		_chain(c,mid-axis*length,mid+axis*length,(1-advance)*87+(1-lock)*12,r,37*p,a if j<2 else .47*a)
	if p<.625: return
	c.draw_circle(dst,29+11*lock,Color(DARK,a))
	c.draw_arc(dst,32+10*lock,0,TAU,28,Color(BRASS,a),4)
	_prism(c,dst,30+6*lock,a)
	Ink.gleam(c,dst,97*lock,Color(Ink.PAPER,a),0,.48)
	for i in 13:
		var u := Ink.phase(.64,.989,p)
		var pos := dst+Vector2.from_angle(i*2.4)*(84+u*105)+Vector2(0,u*u*58)
		_prism(c,pos,(4+i%6)*a,a)
