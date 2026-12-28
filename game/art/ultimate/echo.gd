extends RefCounted
## 贝珠鸣响。由波前推动整层水，前后浪错一拍；场上的回声只向己方扩散。
const Ink := preload("ink.gd")
const Roster := preload("res://art/duel/roster.gd")
const EYE := Vector2(.823,.406)
const COLOR := Color("77ffe6")
const DARK := Color("072247")
const BLUE := Color("067ba4")
const PEARL := Color("fff7d6")
const CORAL := Color("f8a5a0")


static func _wave(c: Control, y: float, amplitude: float, phase: float, body: Color, edge: Color) -> void:
	var last := Vector2.ZERO
	var line := PackedVector2Array()
	for i in 97:
		var x := -32.0+14*i
		var theta := x*.009+phase
		var mark := Vector2(x,y+amplitude*(sin(theta)+.34*sin(theta*2+.65)))
		line.append(mark)
		if i:
			Ink.quad(c,last,mark,Vector2(mark.x,812),Vector2(last.x,812),body)
		last=mark
	c.draw_polyline(line,edge,5)
	for j in 3:
		var shift := Vector2(0,14+12*j)
		var path := PackedVector2Array()
		for mark in line: path.append(mark+shift)
		c.draw_polyline(path,Color(edge,.32-j*.09),3-j*.74)


static func _bubble(c: Control, center: Vector2, size: float, alpha: float) -> void:
	if size<1 or alpha<.02: return
	c.draw_circle(center,size,Color(COLOR,alpha*.12))
	c.draw_arc(center,size,0,TAU,24,Color(COLOR,alpha*.66),1.6,true)
	c.draw_arc(center,.8*size,3.5,4.6,8,Color(Color.WHITE,alpha),maxf(1,size*.16),true)
	c.draw_circle(center+Vector2(.37,.4)*size,.19*size,Color(CORAL,alpha*.86))


static func _shell(c: Control, at: Vector2, r: float, turn: float, open: float, alpha: float) -> void:
	if r<.6 or alpha<.01: return
	# 九片扇贝瓣相邻搭接，在底部同一点开合。
	var pivot := at+Vector2(0,r*.58).rotated(turn)
	for i in 9:
		var angle := turn+(i-4)*(.15+.095*open)
		var v := Vector2.from_angle(angle-PI*.5)
		var pt := pivot+v*r*(1.18-.023*(i-4)*(i-4))
		var w := v.orthogonal()*r*.179
		var tint := Color(CORAL.lerp(PEARL,1-absf(i-4)*.17),alpha)
		Ink.tri(c,pivot,pt-w,pt+w,tint)
		c.draw_circle(pt,.179*r,tint)
		c.draw_line(pivot,pt-w*.74,Color(DARK,alpha*.32),maxf(1,r*.046))
	c.draw_circle(at,r*.385,Color(CORAL,alpha))
	c.draw_circle(at-Vector2.ONE*(r*.04),r*.33,Color(Color.WHITE,alpha))
	Ink.gleam(c,at-Vector2(.15,.23)*r,r*.52,Color(PEARL,alpha),turn,1.3)


static func shot(c: Control, base: Transform2D, t: float) -> void:
	var rise := smoothstep(.01,.63,t)
	var crest := Ink.pulse(0,.56,1.22,t)
	var pos := Vector2(308+89*t+32*t*t,442-131*crest)
	var zoom := .91+.11*rise+.025*t*t
	var turn := -.21+.42*t*t
	var body := Transform2D(turn,Vector2.ONE*zoom,0,pos)
	var pearl := body*Vector2(151,72)
	Ink.grad(c,Color("115297"),Color("42d5c1"))
	for i in 13:
		var upper := Vector2(27+i*125+42*sin(t*2+i),-10)
		var low := upper+Vector2(-279+38*cos(t*5+i),752)
		Ink.quad(c,upper,upper+Vector2(21+i%5*12,0),low+Vector2(115,0),low,Color(COLOR,.052+.04*sin(t*5+i)))
	# 海面月轮。生效时贝珠与月轮的波峰相交。
	var moon := Vector2(388+57*t,292)
	Ink.glow(c,moon,397,Color(COLOR,.85))
	c.draw_circle(moon,241+42*rise,Color("c5ffec"))
	for j in 4:
		Ink.orbit(c,moon,Vector2.ONE*(250+42*rise+j*12),Color(PEARL,.95-j*.15),2)
	for i in 32:
		var xy := Vector2(fposmod(i*121.7,1270)+10,fposmod(833-i*156.2-300*t,784)-37)
		_bubble(c,xy,4+i%6*4,.62)
	_wave(c,505,33,2.9*t,BLUE,COLOR)
	_wave(c,578,48,1+4.4*t,Color("1289ae"),Color("aafaff"))
	for j in 4:
		var u := fposmod(t*1.42+j*.25,1.0)
		Ink.orbit(c,pearl,Vector2.ONE*(51+564*u),Color(PEARL,(1-u)*.76),2+5*(1-u))
	var otter := Roster.texture("tide_2")
	c.draw_set_transform_matrix(base*body)
	c.draw_texture_rect(otter,Rect2(-323.5,-272.5,647,545),false)
	c.draw_set_transform_matrix(base)
	# 胸口贝珠的高光随起跳转动，尾端浪花落进前景。
	Ink.glow(c,pearl,89,Color(COLOR,.92))
	Ink.gleam(c,pearl,29+12*cos(t*19),Color.WHITE,t*1.4,1.4)
	for j in 15:
		var u := fposmod(t*.86+j*.33,1.0)
		var a := Vector2(44+j*43,682)
		var mark := a+Vector2(135*u,-(108+j%6*25)*sin(u*PI))
		_bubble(c,mark,6+j%5*4,.9*sin(u*PI))
	_wave(c,652-19*sin(t*PI),25,8*t,Color("09598c"),COLOR)
	_wave(c,705-31*t,38,-6*t,DARK,PEARL)
	# 半透明声场，标题固定在扇贝和珍珠下方。
	var panel := Vector2(1001+22*(1-rise),348)
	c.draw_circle(panel,246,Color("06234bdc"))
	for j in 3:
		Ink.orbit(c,panel,Vector2.ONE*(252+8*j),PEARL if j==0 else COLOR,3 if j==0 else 1,.28*t+j,TAU-.26*j)
	Ink.glitter(c,panel,Vector2(266,247),t,COLOR,22)
	_shell(c,panel+Vector2(0,-130),62,sin(t*7)*.1,rise,1.0)
	Ink.title(c,base,"潮汐回响",panel+Vector2(0,0),108,t,PEARL,BLUE,DARK,1,-.032)
	Ink.credit(c,base,"回澜巨獭",panel+Vector2(0,109),COLOR,-.032)
	for j in 3:
		Ink.orbit(c,panel+Vector2(0,141),Vector2(53+j*22,9+j*7),Color(COLOR,.8-j*.18),2)


static func field(c: Control, p: float, src: Vector2, _dst: Vector2, s: float, small: bool) -> void:
	var at := src+Vector2(26*s,19)
	var sound := Ink.pulse(0,.59,.855,p)
	var shine := Ink.pulse(.54,.64,.765,p)
	Ink.glow(c,at,83+73*shine,Color(COLOR,sound))
	Ink.gleam(c,at,21+95*shine,Color(PEARL,sound),.28,1.22)
	for i in (5 if small else 14):
		var a := fposmod(i*.27+p*1.34,1)
		var bubble := src+Vector2(143*cos(7*i+1.2*p),113-264*a)
		_bubble(c,bubble,6+i%14,sin(a*PI)*sound)
	if p<.51: return
	var radius := 58+112*smoothstep(.51,.7,p)
	for i in (2 if small else 5):
		var angle := i*TAU/(2 if small else 5)+s*3*(p-.64)-1.2
		var pos := src+Vector2.from_angle(angle)*Vector2(radius,radius*.59)
		_shell(c,pos,24+shine*7,.26*sin(angle),sound,Ink.pulse(.51,.64,.861,p))
	for i in 3:
		var u := Ink.phase(.56+.062*i,.857+.062*i,p)
		if u<=0 or u>=1: continue
		var r := 21+251*u
		var color := Color(COLOR if i!=1 else PEARL,sin(PI*u)*.96)
		Ink.orbit(c,at+Vector2(0,62-100*u),Vector2(r,r*.32),color,6-4*u)
		Ink.orbit(c,at,Vector2.ONE*r,Color(color,color.a*.46),2)
	if p<.64: return
	var fall := Ink.phase(.64,.988,p)
	for j in (5 if small else 15):
		var spot := src+Vector2(cos(j*2.4)*154,82-j%4*27-(164+j%6*18)*fall)
		var size := (8+j%6*2)*sin(PI*fall)
		if size<1: continue
		var col := Color(PEARL if j%3 else COLOR,1.0-fall)
		if j%2: Ink.gleam(c,spot,size,col,.16,1.41)
		else:
			for a in [Vector2.RIGHT,Vector2.DOWN]:
				c.draw_line(spot-a*size,spot+a*size,col,size*.65)
