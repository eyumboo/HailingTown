extends RefCounted
## 回场后，飞行轨迹以双方实时中心为轴。任何轨迹在 q=1 都经过本次目标。
const Ink := preload("ink.gd")
const Book := preload("folio.gd")
const Crest := preload("crest.gd")
const Roster := preload("res://art/duel/roster.gd")
const Scenery := preload("scenery.gd")
const Limbs := preload("limbs.gd")
const Letter := preload("letterpress.gd")
const TRACKS := {2:4,6:5,8:2,10:3,11:5,16:3,19:2,24:3,26:3,28:2,29:2,35:6,36:5,40:3,41:2,42:2,47:2,51:3,53:5,55:2}


static func shot(c: Control, base: Transform2D, f: Book, t: float) -> void:
	var box := Letter.stage(f)
	var at := Vector2(box.x,box.y)
	Scenery.background(c,f,at,t)
	Limbs.draw(c,f,base,at,box.z,t)
	Scenery.front(c,f,at,t)
	Letter.print_title(c,f,base,t)


static func _arc(c: Control, f: Book, at: Vector2, radius: float, width: float, alpha: float, tilt:=0.0) -> void:
	var r := Vector2(radius,radius*.32)
	Ink.orbit(c,at,r,Color(f.dark,alpha*.68),width*1.62,0,TAU,tilt)
	Ink.orbit(c,at,r,Color(f.hot,alpha),width,0,TAU,tilt)
	Ink.orbit(c,at,r*.903,Color(f.light,alpha),width*.51,0,TAU,tilt)


static func _stream(c: Control, f: Book, path: PackedVector2Array, w: float, a: float) -> void:
	Ink.stroke(c,path,w*1.27,Color(f.dark,a*.75))
	Ink.stroke(c,path,w,Color(f.hot,a))
	Ink.stroke(c,path,w*.47,Color(f.light,a))


static func _support(c: Control, f: Book, src: Vector2, p: float, s: float, small: bool) -> void:
	var bloom := smoothstep(.527,.64,p)
	var power := Ink.pulse(.513,.64,.99,p)
	var hit := Ink.pulse(.59,.64,.808,p)
	var age := Ink.phase(.64,.995,p)
	var floor_at := src+Vector2(0,89)
	_arc(c,f,floor_at,31+bloom*128+age*70,7,power)
	Ink.glow(c,src,166,Color(f.hot,power*.77))
	match f.n:
		1:
			var glow := 119+74*bloom
			for j in 8:
				var v := Vector2.from_angle(j*PI/4+p*4)*Vector2(glow,83)
				Crest.draw(c,f,src+v,41*bloom,v.angle()+PI*.5,p,power)
			Ink.orbit(c,src,Vector2(179,139)*bloom,Color(f.light,power),9)
		54:
			for j in 9:
				var spike := floor_at+Vector2((j-4)*42,6*cos(j))
				var lean := .38*sin(j*.59-tan(age*.83)*6)
				Crest.draw(c,f,spike-Vector2(0,61*bloom),73*bloom,lean,p,power)
			_arc(c,f,src-Vector2(0,81*bloom),144,6,power)
		22:
			for j in range(-3,4):
				var stem := Vector2.from_angle(-PI*.5+j*.43)
				var bud := floor_at+stem*(98+71*bloom)
				Ink.spike(c,bud,floor_at,62*bloom,Color(f.hot,power))
				Ink.spike(c,bud,floor_at,30*bloom,Color(f.light,power))
			Crest.draw(c,f,src,125*bloom,0,p,power)
		27:
			for j in range(-2,3):
				var pos := src+Vector2(81*j,-186+bloom*87+19*j*j-91*age)
				Crest.draw(c,f,pos,73,.22*j,p,power)
				Ink.spike(c,pos,pos+Vector2(-27,189),16,Color(f.light,power*.66))
			Ink.orbit(c,src,Vector2(212,148),Color(f.hot,power),8,PI,PI)
		48:
			Crest.draw(c,f,src,125,PI*s*smoothstep(.54,.684,p),p,power)
			for j in 12:
				var v := Vector2.from_angle(j*PI/6-age*3)
				c.draw_line(src+v*135,src+v*151,Color(f.light,power),6)
				var pos := src+Vector2(18*sin(j*2.4),108-fposmod(j*33+p*623,200))
				Ink.gleam(c,pos,12*power,f.light)
			Ink.orbit(c,src,Vector2.ONE*143,Color(f.light,power),4)
		12:
			for j in (3 if small else 7):
				var spot := floor_at+Vector2(s*(j-1 if small else j-3)*(116 if small else 51),11*sin(j))
				var height := (36+25*(j%3))*(bloom+.69*age)
				var seed := spot-Vector2(0,221*(1-bloom)+height)
				Ink.gleam(c,seed,12*power,f.light,0,1.8)
				Crest.draw(c,f,spot-Vector2(0,height),height,.18*sin(j+p*22),p,power)
		23:
			for j in [-1,1]:
				var gate := src+Vector2(j*(218-144*bloom+55*age),17)
				Crest.draw(c,f,gate,123*bloom,-j*.317*(1-bloom),p,power)
				Ink.spike(c,gate+Vector2(0,94),gate-Vector2(0,159),22,Color(f.light,hit))
			Ink.orbit(c,src,Vector2(197,145)*bloom,Color(f.hot,power),8,PI*.97,PI*1.06)
		38:
			var last := src
			for j in 7:
				var theta := j*TAU/7+p*3*s
				var pos := src+Vector2.from_angle(theta)*Vector2(169,114)*(1.54-.58*bloom+.28*age)
				c.draw_line(last,pos,Color(f.light,power*.8),2.5)
				Ink.gleam(c,pos,(18+15*hit)*power,f.light,theta,1.3)
				last=pos
			Crest.draw(c,f,src-Vector2(0,216-182*bloom+127*age),73,p*.3,p,power)
		50:
			for j in (3 if small else 7):
				var q := Ink.phase(.53+j*.011,.8+j*.022,p)
				var pos := src+Vector2((j-3)*42*s,78-186*sin(PI*q))
				Crest.draw(c,f,pos,54*bloom,(j-3)*.33+p*.37,p,power)
				Ink.gleam(c,pos+Vector2(0,41),18*hit,f.light)
	Ink.gleam(c,src,74*hit,f.light,.21*s,1.29)
	Ink.glitter(c,src,Vector2(189,139),p*2.58,Color(f.light,power),8 if small else 26)


static func _way(n: int, q: float, j: int) -> Vector2:
	# 横轴为路程比例，纵轴为离开连线的屏幕高度。
	var h := sin(q*PI)
	match n:
		32: return Vector2(q+.26*h,-127*sin(q*PI*.91)*h)
		33: return Vector2(q,89*h+13*sin(q*TAU*4))
		34: return Vector2(q,109*pow(maxf(0,h),.36))
		35: return Vector2(q,92*h+h*(j-3)*27+12*sin(8*PI*q))
		36: return Vector2(q,(j-2)*63*absf(2*absf(q-.5)-1))
		37: return Vector2(q,-69*h-18*sin(q*PI*3))
		39: return Vector2(q+.11*h,h*94*cos(PI*q))
		40: return Vector2(q,(57*j-79)*h+51*sin(q*TAU))
		41: return Vector2(q if not j else minf(1.29,1+.29*h),(-93 if j else 72)*h)
		42: return Vector2(q,(-123 if j==1 else 123)*h*h)
		43: return Vector2(q,77*h*sin(q*2.6))
		46: return Vector2(q,-134*h*absf(cos(q*PI*4)))
		47: return Vector2(q+.12*h*sin(q*TAU),(1 if j else -1)*h*117*cos(q*TAU))
		49: return Vector2(q,22*sin(q*TAU*3)*(1-q))
		11: return Vector2(q+.09*h*(j-1),-h*(77+27*j))
		13: return Vector2(q,115*h+24*sin(PI*q*5))
		14: return Vector2(q,absf(sin(q*PI*3))*74)
		15: return Vector2(q,-87*h+41*sin(q*TAU))
		16: return Vector2(q+cos(q*11+2*j)*h*.09,h*129*sin(q*11+2*j))
		17: return Vector2(q,68*sin(q*PI*5)-71*h)
		19: return Vector2(q,h*(1 if j else -1)*(61+24*sin(41*q)))
		20: return Vector2(q+.05*sin(q*TAU),sin(3*PI*q)*42)
		21: return Vector2(pow(q,2.18),-14*h)
		24: return Vector2(q+.21*h,-h*(62+46*j))
		25: return Vector2(q,84*h-44*absf(sin(q*3*PI)))
		28: return Vector2(q,(-1 if j else 1)*(41*sin(q*PI*3)+77*h))
		29: return Vector2(q+.43*h*j,(j*2-1)*107*h)
		30: return Vector2(sqrt(q),-165*h+11*sin(q*TAU*4))
		2: return Vector2(q,(-167+47*j)*h)
		3: return Vector2(sqrt(q),143*h)
		4: return Vector2(q,(-132+51*cos(q*TAU))*h)
		5: return Vector2(q*q,-129*h)
		6: return Vector2(q,(23*j-53)*h+sin(q*TAU*2)*39)
		7: return Vector2(q,-absf(sin(q*PI*3))*(44+98*q))
		8: return Vector2(q,(96 if j else -96)*sin(q*TAU))
		9: return Vector2(q+.16*h,97*h)
		10: return Vector2(pow(q,1.63+j*.21),(j-1)*139*h)
		51: return Vector2(q,82*sin(q*TAU+j*2.1)*h-54*h)
		52: return Vector2(q+.17*h,-126*h)
		53: return Vector2(q,(j-2)*84*h+21*sin(PI*q*3))
		55: return Vector2(q,(119 if j else -119)*sin(q*TAU*1.5))
		56: return Vector2(q,-absf(sin(q*TAU))*149+21*sin(q*PI*8))
		26: return Vector2(q,(j-1)*143*h-54*h)
		31: return Vector2(q,68*h-57*sin(q*TAU))
	return Vector2(q,0)


static func _travel(c: Control, f: Book, p: float, src: Vector2, dst: Vector2, s: float, small: bool) -> void:
	var number: int = TRACKS.get(f.n,1)
	if small: number=1
	for j in number:
		var a := Ink.pulse(.514,.612,.705,p)
		var q := Ink.phase(.524-.012*j,.64,p)
		var trail := PackedVector2Array()
		for i in 23:
			var age := lerpf(maxf(0,q-.63),q,i/22.0)
			var v := _way(f.n,age,j)
			trail.append(src.lerp(dst,v.x)+Vector2(0,v.y))
		var end := trail[-1]
		var turn := (end-trail[-2]).angle()
		var width := 49.0 if number==1 else 27.0
		if f.n in [9,13,20,21,24,34,43,49]: width=13
		if f.n in [2,11,14,35,53]: width=8
		_stream(c,f,trail,width,a)
		if not small and f.act in [Book.Act.飞掠,Book.Act.冲撞,Book.Act.轮转,Book.Act.跃起,Book.Act.俯冲] and j==0:
			var sprite := Roster.texture(f.art) as AtlasTexture
			var tilt := turn+(PI if s<0 else 0.0)
			if f.act==Book.Act.轮转: tilt+=TAU*q*s
			Ink.echo(c,sprite,end-Vector2(64*s,0),182,tilt,s>0,Color(1.35,1.29,1.06,a*.82))
		var angle := turn+.45*s
		if f.n in [21,30,36,49]: angle=turn
		if f.n in [25,33,47]: angle=TAU*q*s
		Crest.draw(c,f,end,62 if number==1 else 43,angle,p*3,a)
		Ink.gleam(c,end,33*a,f.light,turn,.67)


static func _slash(c: Control, f: Book, dst: Vector2, angle: float, bend: float, time: float, w:=51.0) -> void:
	var q := clampf(time,0,1)
	if q==0 or q==1: return
	var x := Vector2.from_angle(angle)
	var y := x.orthogonal()*bend
	var path := Ink.bezier(dst-x*293,dst-x*81+y,dst+x*96+y,dst+x*285,pow(q,2.4),minf(1,3*q))
	_stream(c,f,path,w*sin(PI*q),1)


static func _blast(c: Control, f: Book, pos: Vector2, time: float, r: float, flat:=1.0) -> void:
	var q := clampf(time,0,1)
	if q<=0 or q>=1: return
	var alpha := 1.0-q
	var reach := sqrt(q)*r
	Ink.glow(c,pos,reach,Color(f.hot,alpha))
	Ink.rays(c,pos,13,reach*.24,reach,19*alpha,Color(f.light,alpha),q*.39,flat)
	Ink.orbit(c,pos,Vector2(reach,reach*flat),Color(f.hot,alpha),12*alpha)
	Ink.gleam(c,pos,alpha*minf(103,r),f.light,-.23,.83)


static func _fork(c: Control, f: Book, start: Vector2, end: Vector2, step: int, strength: float) -> void:
	if strength<.04: return
	var nodes := PackedVector2Array([start])
	var perp := (end-start).orthogonal().normalized()
	for i in range(1,11):
		nodes.append(start.lerp(end,i/11.0)+perp*24*sin(i*9.4+step+i*.24)*cos(4.78*i-step))
	nodes.append(end)
	c.draw_polyline(nodes,Color(f.mid,strength),18)
	c.draw_polyline(nodes,Color(f.hot,strength),10)
	c.draw_polyline(nodes,Color(f.light,strength),4)


static func _gird(c: Control, f: Book, dst: Vector2, u: float, a: float) -> void:
	for j in 6:
		var pos := dst+Vector2(41*sin(u*7+j),j*42-107)
		Ink.orbit(c,pos,Vector2(132-58*u,28),Color(f.light,a),7,0,TAU,j*.19-.49)
	Crest.draw(c,f,dst,146,sin(8*u)*.1,u,a)


static func _impact(c: Control, f: Book, src: Vector2, dst: Vector2, p: float, s: float, small: bool) -> void:
	var u := Ink.phase(.64,.986,p)
	var out := 1.0-pow(1-u,3)
	var a := 1-smoothstep(.12,1,u)
	var hit := 1.0-smoothstep(.0,.26,u)
	match f.n:
		32:
			for j in range(-2,3):
				var time := clampf(1.7*u+.35-.18*abs(j),0,1)
				var pos := dst+Vector2(76*j,-129+183*time)
				Crest.draw(c,f,pos,84,.09*j,p,a)
				Ink.spike(c,pos,pos-Vector2(21,196),47,Color(f.light,a*.69))
			_arc(c,f,dst+Vector2(0,91),265*out,11,a)
		33:
			Crest.draw(c,f,dst,64+87*out,11*u*s,p,a)
			for j in 9:
				var radial := Vector2.from_angle(TAU*j/9+u)
				Ink.spike(c,dst+radial*86,dst+radial*(112+168*out),44,Color(f.hot,a))
		34:
			var floor_at := dst+Vector2(0,68)
			for j in 4:
				_arc(c,f,floor_at,91+j*49-43*u,6,a)
			for j in [-1,1]:
				var at := floor_at+Vector2(46*j,61-137*out)
				Ink.spike(c,at,at-Vector2(28*j,156),55,Color(f.light,a))
				Ink.spike(c,at,at-Vector2(66*j,158),31,Color(f.hot,a))
		35:
			for j in 9:
				var rad := j*TAU/9+u*.68
				var pos := dst+Vector2.from_angle(rad)*Vector2(172,96)*(1.23-.9*out)
				Crest.draw(c,f,pos,44,rad+PI,p,a)
			for j in 3: _blast(c,f,dst+Vector2((j-1)*77,0),u*2+.17-.42*j,112)
		36:
			var tones := [Color("ff5663"),Color("ffad29"),Color("fff177"),Color("70ffad"),Color("57d6ff"),Color("a59aff")]
			for j in 6:
				var dir := Vector2(s*361,(j-2.5)*81)
				Ink.spike(c,dst,dst+dir,35,Color(tones[j],a))
			_slash(c,f,dst,-.2*s,0,u*1.2+.25,52)
			_slash(c,f,dst,.18*s,0,u*1.2-.17,52)
		37:
			Crest.draw(c,f,dst,119+65*out,u,p,a)
			Ink.rays(c,dst,25,91,158,18,Color(f.light,a),u*.7)
			Ink.orbit(c,src,Vector2(146,118),Color(f.hot,Ink.pulse(.09,.61,1,u)),8)
		39:
			for side in [-1,1]:
				var gate := dst+Vector2(side*(147+49*u),0)
				Ink.orbit(c,gate,Vector2(46,138),Color(f.light,a),13,0,TAU,.23*side)
				Ink.orbit(c,gate,Vector2(36,118),Color(f.hot,a),8)
			var end := dst+Vector2(185*s*out,-74*out)
			Ink.echo(c,Roster.texture(f.art),end,167,-.21*s,s>0,Color(f.light,a))
			_slash(c,f,dst,-.3*s,0,u+.21,54)
		40:
			for j in 3:
				var dt := u*1.69+.05-j*.34
				var from := dst+Vector2((j-1)*91,-64+absf(j-1)*31)
				Crest.draw(c,f,from,64,.25*sin(u*21+j),u,a)
				_blast(c,f,from+Vector2(0,74),dt,171,.57)
		41:
			for j in [-1,1]:
				var at := dst+Vector2(j*(201-311*out),-67*sin(u*PI))
				Ink.echo(c,Roster.texture(f.art),at,191,.11*j,j<0,Color(f.dark if j<0 else f.hot,a))
				_slash(c,f,dst,j*.86,11,1.64*u+.06-j*.16,48)
		42:
			c.draw_circle(dst,137,Color(f.dark,a*.89))
			Ink.orbit(c,dst,Vector2.ONE*(132+7*sin(u*7)),Color(f.light,a),6)
			Crest.draw(c,f,dst,116,0,u,a)
			for j in 8:
				var mark := dst+Vector2.from_angle(j*TAU/8+u)*142
				Ink.spike(c,mark,mark+Vector2(0,99),13,Color(f.hot,a))
		43:
			var end := dst.lerp(src,smoothstep(.07,.93,u))
			for j in 21:
				var q := j*.047
				var link := src.lerp(end,q)+Vector2(0,sin(PI*q)*(73-58*out))
				Ink.orbit(c,link,Vector2(17,7 if j%2 else 12),Color(f.light,a),4)
			Crest.draw(c,f,end,87,.27*sin(u*PI*4),u,a)
			Ink.glow(c,end,136,Color(f.hot,a))
		46:
			for j in 4:
				var beat := u*3+.1-.66*j
				if beat<0 or beat>1: continue
				var pos := dst+Vector2(41*(j-1.5),26*sin(j*4))
				Crest.draw(c,f,pos-Vector2(0,84*beat),94 if j==3 else 62,-.14*s,beat,1-beat)
				_blast(c,f,pos,beat,216 if j==3 else 101)
		47:
			for j in [-1,1]:
				var angle: float = u*TAU+j*PI*.5
				var ring := Vector2(166,67)
				var pos := dst+(ring*Vector2.from_angle(angle)).rotated(j*.66)
				Ink.orbit(c,dst,ring,Color(f.light,a),8,0,TAU,j*.66)
				c.draw_circle(pos,33,Color(f.hot,a))
				Ink.gleam(c,pos,24*a,f.light)
				_blast(c,f,dst,u*2-j*.31,143)
		49:
			var thread := dst+Vector2((.5+out)*162*s,0)
			_stream(c,f,Ink.bezier(src,src+Vector2(314*s,-186),dst-Vector2(153*s,-142),thread),17,a)
			Ink.spike(c,dst-Vector2(161*s,0),dst+Vector2(427*s,0),19,Color(f.light,a))
			Crest.draw(c,f,thread,86,0 if s>0 else PI,p,a)
		13:
			for j in range(-3,4):
				var base := dst+Vector2(44*j,107)
				var to := dst+Vector2(j*24,-139*out)
				_stream(c,f,Ink.bezier(base,base+Vector2(97,-52),to+Vector2(-86,16),to),32,a)
			Crest.draw(c,f,dst,132,-.14*s,p,a)
		14:
			for j in 7:
				var rad := TAU*j/7
				var thorn := dst+Vector2.from_angle(rad)*Vector2(196,102)*(1-.39*out)
				Crest.draw(c,f,thorn,46,rad+u*3,u,a)
				Ink.spike(c,thorn,thorn.lerp(dst,.63),19,Color(f.light,a))
		15:
			for j in 9:
				var pos := dst+Vector2(132*sin(j*2.4+u),-138+u*216+73*cos(j*3))
				Crest.draw(c,f,pos,27+j*2,sin(u+j),u,a)
			_arc(c,f,dst,178-61*out,5,a,.29*s)
		16:
			for j in 3:
				var v := Vector2.from_angle(TAU*j/3+u*4)
				_fork(c,f,dst+v*228,dst-v*71,floori(u*21)+j,a)
				_blast(c,f,dst+v*67,u*2+.13-.37*j,101)
		17:
			for j in 5:
				var aim := dst+Vector2(s*59*(j-2),91-43*j)
				_fork(c,f,aim+Vector2(-111*s,-93),aim,j+floori(u*12),a)
				_arc(c,f,aim,66-31*out,7,a,-.62*s)
		19:
			for j in [-1,1]:
				var grip := dst+Vector2(s*j*(149-89*out),0)
				Crest.draw(c,f,grip,94,PI if j==1 else 0,p,a)
				_fork(c,f,grip-Vector2(0,151),grip+Vector2(0,131),floori(p*58),a)
		20:
			var pos := dst.lerp(src,out*.71)
			_fork(c,f,src,pos,floori(u*33),a)
			for j in 3: Ink.orbit(c,dst.lerp(pos,.32*j),Vector2(46,117),Color(f.light,a),5)
			Crest.draw(c,f,pos,72,0 if s>0 else PI,p,a)
		21:
			for j in 3:
				Ink.orbit(c,dst,Vector2.ONE*(32+out*117+j*19),Color(f.hot,a),4,PI*j+u,4.95)
			_slash(c,f,dst,0,0,u+.33,34)
			Crest.draw(c,f,dst+Vector2(248*s*out,0),91,0 if s>0 else PI,p,a)
		24:
			_gird(c,f,dst,u,a)
		25:
			for j in 3:
				var pos := dst+Vector2(s*(j-1)*66,-sin(j*4)*39)
				_blast(c,f,pos,u*2.1+.12-.43*j,139)
				Crest.draw(c,f,pos,52+33*j,s*6*u,p,a)
		28:
			for k in [-1,1]:
				_slash(c,f,dst,.63*k*s,-63*k,u*1.31+.26+.2*k,61)
				for j in 4:
					var pos := dst+Vector2(k*(47+129*out),-96+51*j)
					Ink.spike(c,pos,dst+Vector2(k*11,0),26,Color(f.light if j%2 else f.hot,a))
		29:
			var pos := dst.lerp(src,smoothstep(.15,.98,u))
			var ghost := Roster.texture(f.art) as AtlasTexture
			for k in [-1,1]:
				var tail := Vector2(0,k*111*sin(u*PI))
				_stream(c,f,Ink.bezier(dst,dst+tail*2,pos+tail*1.3,pos+tail),32,a)
				Ink.echo(c,ghost,pos+tail,145,0,s<0,Color(f.light if k>0 else f.hot,a))
			_blast(c,f,dst,u*1.48+.11,131)
		30:
			for j in 4:
				var rad := .785+PI*.5*j+u*2
				var axis := Vector2.from_angle(rad)
				Ink.spike(c,dst+axis*236,dst+axis*49,32,Color(f.light,a))
			Crest.draw(c,f,dst,109,-.42*s,p,a)
		2:
			for j in 4:
				var pos := dst+Vector2.from_angle(j*2.44)*j*37
				_blast(c,f,pos,u*2.4+.17-.41*j,117)
		3:
			for j in 5:
				var x := dst+Vector2(41*(j-2),100)
				var end := x-Vector2(44*sin(3*p+j),191+201*out+53*cos(j))
				Ink.spike(c,x,end,78,Color(f.hot,a))
				Ink.orbit(c,end+Vector2(0,87),Vector2.ONE*(33+38*u),Color(f.light,a),12)
		4:
			for j in [-1,1]:
				for k in 4:
					var v := Vector2(j*(137+54*out),k*35-104)
					Ink.spike(c,dst+v,dst,37,Color(f.hot if k%2 else f.light,a))
			_blast(c,f,dst,u+.11,191)
		5:
			Crest.draw(c,f,dst-Vector2(0,47+91*out),126,.34*s+u,p,a)
			_arc(c,f,dst+Vector2(0,79),276*out,13,a)
			Ink.rays(c,dst,19,24+26*out,256,38,Color(f.light,a),.41,.62)
		6:
			for j in 5:
				var pos := dst.lerp(src,smoothstep(0,.68,u-.051*j))
				pos.y-=98*sin(u*10-j*.79)
				Crest.draw(c,f,pos,36,.3*sin(9*u),u,a)
			_arc(c,f,src,164,7,Ink.pulse(.26,.71,1,u))
		7:
			_slash(c,f,dst,-1.19*s,36,u*1.6+.17,68)
			for j in 6:
				var q := minf(1,u*1.8)
				var pos := dst+Vector2((j-3)*38,-169*sin(PI*q)+111*q)
				Ink.orbit(c,pos,Vector2.ONE*(15+4*j),Color(f.light,a),5)
		8:
			for j in 2:
				_blast(c,f,dst+Vector2(12*j,0),1.67*u+.08-j*.52,248,.68)
			for j in 8:
				var v := Vector2.from_angle(j*PI/4+.26*u)
				Ink.spike(c,dst+v*(53+94*out),dst+v*266,46,Color(f.hot,a))
		9:
			var claw := dst+Vector2(s*87*sin(u*PI),104-271*out)
			_stream(c,f,Ink.bezier(dst+Vector2(44,174),dst+Vector2(-98,147),dst-Vector2(78,65),claw),37,a)
			Crest.draw(c,f,claw,111,-1.28*s-u,p,a)
		10:
			for j in 3:
				var pos := dst+Vector2((j-1)*41*s,51*sin(j*4))
				var dt := 2.0*u+.085-j*.44
				if dt>0 and dt<1:
					Crest.draw(c,f,pos,90*sqrt(1-dt),.12*j,u,a)
					_blast(c,f,pos,dt,169 if j==2 else 111)
		11:
			_slash(c,f,dst,1.03*s,-55,u+.21,81)
			for j in 5: Crest.draw(c,f,dst+Vector2((j-2)*56,-178+234*out),44,.62*j+u,p,a)
		51:
			for j in 3:
				var wave := clampf(u*1.55-j*.26,0,1)
				var pos := dst+Vector2((262*wave-77)*s,-77*wave)
				Ink.orbit(c,pos,Vector2(41,126)*(.59+wave),Color(f.light,a),10*(1-wave),0,TAU,.21*s)
		52:
			var pos := dst-Vector2(0,65-118*out)
			Crest.draw(c,f,pos,164,0,p,a)
			_blast(c,f,dst+Vector2(0,85),u+.12,259,.31)
		53:
			for j in 5:
				var pos := dst+Vector2.from_angle(TAU*j/5+u)*Vector2(138,98)
				Ink.spike(c,pos,dst,23,Color(f.hot,a))
				Crest.draw(c,f,pos,42,-u*3,u,a)
		55:
			for j in [-1,1]: _slash(c,f,dst,j*.47*s,73*j,u*1.45+.08+j*.19,66)
			_arc(c,f,dst,232*out,8,a,.21*s)
		56:
			for j in 5:
				var pos := dst+Vector2(-162+69*j,-235)
				_fork(c,f,pos,dst+Vector2((j-2)*41,61),floori(p*59)+j,a)
		26:
			for j in 3:
				var blade := Vector2.from_angle(j*.6-1.24)*Vector2(s,1)
				var age := Ink.phase(.59+j*.034,.753+j*.041,p)
				var line := Ink.bezier(dst-blade*322,dst-blade*47+blade.orthogonal()*69,dst+blade*55,dst+blade*319,age*age,minf(1,age*4))
				_stream(c,f,line,57*sin(PI*age),a)
		31:
			for j in range(-3,4):
				var foot := dst+Vector2(j*53*s,103)
				var spike := foot-Vector2(44*s,(118+134*out)*(1-.16*abs(j)))
				Ink.spike(c,foot,spike,76,Color(f.dark,a))
				Ink.spike(c,foot,spike,53,Color(f.hot,a))
				Crest.draw(c,f,spike,46,1.2*out,p,a)
	Ink.glow(c,dst,143*hit,Color(f.hot,hit))
	# 刺击沿受力方向留下狭长的亮线，封印只照亮外圈，给中心锁扣留出可读空间。
	match f.n:
		9,13,14,20,24,33,37,39,40,42,43,47:
			for j in 4:
				var angle := j*PI*.5+.44+u
				var pos := dst+Vector2.from_angle(angle)*(78+36*out)
				Ink.gleam(c,pos,37*hit,f.light,angle,.88)
		2,3,8,10,16,19,25,35,46,56:
			Ink.rays(c,dst,11,31,133*hit,23,Color(f.light,hit),.43,.73)
		7,11,21,26,28,29,30,36,41,49,55:
			Ink.gleam(c,dst,182*hit,f.light,0.0 if f.n in [21,36,49] else -.54*s,.27)
		_:
			Ink.gleam(c,dst,103*hit,f.light,-.32*s,.81)
	for j in (4 if small else 11):
		var v := Vector2.from_angle(j*2.4+.37*f.n)
		var pos := dst+v*Vector2(231,165)*out*(.7+.32*cos(j*6.79))
		Ink.spike(c,pos,pos.lerp(dst,.58),12,Color(f.light,a))
		if j%2==0 and u>.016: Crest.draw(c,f,pos,(21+j)*a,j+s*4*u,p,a*smoothstep(.016,.11,u))


static func field(c: Control, f: Book, p: float, src: Vector2, target: Vector2, s: float, small: bool) -> void:
	var wind := Ink.pulse(0,.34,.605,p)
	if wind>.01:
		for j in (3 if small else 7):
			var theta := j*2.4+p*6*s
			var pos := src+Vector2.from_angle(theta)*Vector2(153,97)*(1.38-.42*wind)
			Crest.draw(c,f,pos,14+19*wind,theta,p,wind)
		Ink.glow(c,src,135,Color(f.hot,.49*wind))
	if p<.513: return
	if f.support:
		_support(c,f,src,p,s,small)
	else:
		if p<.72: _travel(c,f,p,src,target,s,small)
		if p>=.64: _impact(c,f,src,target,p,s,small)
