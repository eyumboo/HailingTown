extends RefCounted
## 花瓣保留剑尖方向；飞掠、两条追斩和回流的曲线使用三个不同的节拍。
const Ink := preload("ink.gd")
const Roster := preload("res://art/duel/roster.gd")
const DARK := Color("230f29")
const COLOR := Color("ff2752")
const PINK := Color("ff9b9d")
const PAPER := Color("fff3db")
const BLOOD := Color("bc0036")
const EYE := Vector2(.319,.67)


static func _petal(c: Control, pt: Vector2, size: float, turn: float, col: Color) -> void:
	if size<.8 or col.a<.006: return
	var v := Vector2.from_angle(turn)*size
	var w := v.orthogonal()*.46
	Ink.quad(c,pt-v,pt+w,pt+.74*v+w*.58,pt+v*.59,col)
	Ink.tri(c,pt-v,pt+v*.59,pt-w,Color(col.lerp(PINK,.57),col.a))
	Ink.tri(c,pt-w,pt+v*.59,pt+v*.88-w*.42,col)


static func _bloom(c: Control, pos: Vector2, radius: float, angle: float, alpha: float) -> void:
	for i in 6:
		var turn := angle+i*TAU/6
		_petal(c,pos+Vector2.from_angle(turn)*radius*.46,radius*.51,turn,Color(COLOR if i%2 else BLOOD,alpha))
	c.draw_circle(pos,radius*.18,Color(Color("ffcc66"),alpha))


static func _slash(c: Control, a: Vector2, b: Vector2, bend: float, u: float, w: float, alpha: float) -> void:
	if u<=0 or u>=1 or alpha<.008: return
	var v := b-a
	var mid := a.lerp(b,.5)+v.orthogonal().normalized()*bend
	var arc := Ink.bezier(a,mid-v*.16,mid+v*.16,b,pow(u,2.9),minf(1.0,3.3*u),24)
	var width := sin(PI*u)*w
	Ink.stroke(c,arc,width*1.42,Color(DARK,alpha))
	Ink.stroke(c,arc,width,Color(COLOR,alpha))
	Ink.stroke(c,arc,width*.39,Color(PAPER,alpha))


static func _bough(c: Control, start: Vector2, end: Vector2, angle: float, t: float) -> void:
	var delta := end-start
	var v := delta.orthogonal().normalized()
	var pts := Ink.bezier(start,start+delta*.43-v*64,start+delta*.61+v*112,end)
	for j in range(1,pts.size()):
		var thick := 1.0-float(j)/pts.size()
		c.draw_line(pts[j-1],pts[j],DARK,2+thick*19)
		if j%4!=2: continue
		var twig := pts[j]+delta*.12+v*((61 if j%8==2 else -38)+23*sin(j*2.29))
		Ink.spike(c,pts[j],twig,7,DARK)
		_bloom(c,twig,14+11*sin(7*j),j*.82+angle+.07*t,1)
		_bloom(c,twig+v*24,9,j+t*.1,1)


static func shot(c: Control, base: Transform2D, t: float) -> void:
	var rush := smoothstep(.64,1,t)
	var turn := -.18-.16*sin(t*PI)-.73*rush
	var start := 1-smoothstep(0,.214,t)
	var spot := Vector2(300+70*t+302*rush-185*start,336+64*t-165*rush)
	var size := .415+.044*t+.097*rush
	Ink.grad(c,PAPER,Color("ffd0c3"))
	# 三层墨山与云隙，移动量由远到近增加。
	for layer in 3:
		var prior := Vector2(-40,680)
		var tone := Color("e5afac").lerp(DARK,layer*.24)
		for j in range(-1,81):
			var mark := Vector2(j*23-(41+layer*83)*t,455+layer*95+52*sin(j*.31+layer)+27*cos(j*.74)+9*sin(j*11.72))
			Ink.quad(c,prior,mark,Vector2(mark.x,729),Vector2(prior.x,729),tone)
			prior=mark
	var moon := Vector2(419-37*t,311)
	c.draw_circle(moon,243+22*t,BLOOD)
	for i in 9:
		var x := 57+i%4*231-103*t
		var y := 99+i*37
		Ink.spike(c,Vector2(x,y),Vector2(x+135+i*32,y),6+(i%4)*4,Color(PAPER,.67 if i%3==1 else .22))
	_bough(c,Vector2(1299,-9),Vector2(663-66*t,155),.4,t)
	_bough(c,Vector2(-48,548),Vector2(346-176*t,712),1.3,t)
	for i in 53:
		var u := fposmod(.53*t+i*.317,1)
		var pos := Vector2(1405-1590*u,47+(i*193)%640+49*sin(i*7+u*9))
		_petal(c,pos,5+i%9,i+t*9,COLOR if i%2 else BLOOD)
	_slash(c,Vector2(-152,657),Vector2(1445,185),137,Ink.phase(-.01,.39,t),33,.88)
	# 字压在斜切黑墨上。收招时第二刀迎向下一个战场镜头。
	var mark := Vector2(980+398*smoothstep(.725,1,t),338)
	var dir := Transform2D(-.177,mark)
	c.draw_set_transform_matrix(base*dir)
	Ink.quad(c,Vector2(-281,-98),Vector2(502,-122),Vector2(430,92),Vector2(-365,104),DARK)
	for j in 25:
		var a := Vector2(400,10*j-121)
		Ink.spike(c,a,a-Vector2(685+84*sin(j*2.1),7),13+j%3*5,DARK)
	for j in 13:
		var v := Vector2(-512+131*sin(j*3.7),82+j*4)
		Ink.spike(c,v+Vector2(970,5),v,3,BLOOD)
	var tex := Roster.texture("ex45")
	for i in range(2,-1,-1):
		var frame := Transform2D(turn+.043*i,Vector2(-size,size),0,spot+Vector2(-61,20)*i*(.4+2*rush))
		c.draw_set_transform_matrix(base*frame)
		c.draw_texture_rect(tex,Rect2(-605,-588.5,1210,1177),false,Color.WHITE if i==0 else Color(BLOOD,.36-i*.09))
	c.draw_set_transform_matrix(base)
	var blade := spot+Vector2(596,576).rotated(turn)*size
	Ink.gleam(c,blade,46+37*sin(t*11),PAPER,turn+.78,.34)
	Ink.title(c,base,"血色花海",mark,129,t,PAPER,BLOOD,DARK,2,-.177,.126)
	Ink.credit(c,base,"绯花剑鳐",dir*Vector2(-35,175),PAPER,-.177)
	_slash(c,Vector2(11,858),Vector2(1511,-52),-114,Ink.phase(.708,1.02,t),84,1)
	for i in 15:
		var u := fposmod(i*.36+t*.91,1)
		var pt := Vector2(1362-1501*u,652+51*sin(14*u+i)-291*u*u)
		_petal(c,pt,13+i%7*2,t*10+i,COLOR if i%3 else DARK)


static func field(c: Control, p: float, src: Vector2, dst: Vector2, s: float, small: bool) -> void:
	var v := Vector2(s,1)
	var wind := Ink.pulse(0,.385,.61,p)
	for i in (7 if small else 19):
		var angle := i*TAU/19+p*7
		var pt := src+Vector2.from_angle(angle)*Vector2(148,73)*(1.28-.35*wind)
		_petal(c,pt,13*wind,angle+1.5,COLOR)
	if p<.482: return
	var delta := dst-src
	_slash(c,src-delta*.19,dst+delta*.27,113*s,Ink.phase(.528,.69,p),67,1)
	# 刀尖先抵达对侧，残影顺着圆弧向前穿出。敌侧的纵向上扬与我方一致。
	if not small and p<.689:
		var texture := Roster.texture("ex45") as AtlasTexture
		var alpha := Ink.pulse(.54,.604,.689,p)
		for k in range(2,-1,-1):
			var f := Ink.phase(.544,.67,p-.011*k)
			var pos := src.lerp(dst,1.42*f)+Vector2(0,-74*sin(f*PI))
			var tilt := (delta*s).angle()+s*(-1.01+.38*f)
			var tint := Color(1.5,1.12,.96,alpha*.92) if not k else Color(COLOR,alpha*(.49-.1*k))
			Ink.echo(c,texture,pos,206-12*k,tilt,s>0,tint)
	for i in 3:
		var u := Ink.phase(.56+i*.033,.724+i*.046,p)
		if u<=0 or u>=1: continue
		var axis := Vector2.from_angle([-.71,.87,-.265][i])*v
		_slash(c,dst-axis*353,dst+axis*330,31*s*(1 if i%2 else -1),u,57-i*6,1)
	for i in (8 if small else 33):
		var k := fposmod(i*.338,1)
		var dt := Ink.phase(.614+k*.051,.849+k*.125,p)
		var a := TAU*i*.382
		var dir := Vector2.from_angle(a)
		var pos := dst+dir*(23+206*sqrt(dt))*Vector2(1,.77)+Vector2(0,138*dt*dt)
		_petal(c,pos,(8+i%13)*sin(PI*pow(dt,.53)),a+7*dt,COLOR if i%4 else PAPER)
	Ink.gleam(c,dst,204*Ink.pulse(.62,.64,.74,p),PAPER,-.71*s,.33)
	# 抽离花瓣，逆向飞回施术者；与最后一刀错开。
	if p<.68: return
	for i in (3 if small else 7):
		var age := Ink.phase(.681+.012*i,.88+.014*i,p)
		if age<=0 or age>=1: continue
		var mid := src.lerp(dst,.5)+Vector2(0,(-148 if i%2 else 119)+11*i)
		var path := Ink.bezier(dst,mid+delta*.25,mid-delta*.25,src,maxf(0,age-.29),age,14)
		Ink.stroke(c,path,8,Color(COLOR,.94))
		_petal(c,path[-1],14,age*7.4+i,PINK)
		Ink.gleam(c,path[-1],13,PAPER)
	var pulse := Ink.pulse(.843,.924,1,p)
	Ink.glow(c,src,118,Color(COLOR,pulse))
	Ink.gleam(c,src,78*pulse,PINK,0,1.15)
