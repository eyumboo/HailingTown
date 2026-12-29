extends RefCounted
## 腹地十二族。专属、觉醒与简化档共用各族的身体特征，所有位置由本帧进度重算。
const Ink := preload("../art/ultimate/ink.gd")
const Atlas := preload("../art/tidal/atlas.gd")
const Forms := preload("../core/forms.gd")
const Ultimate := preload("../battle/ultimate.gd")
const Fx := preload("../battle/fx.gd")
const COLORS := {
	"bud01":[Color("13254a"),Color("158d9f"),Color("ffcf59"),Color("fff4bf")],
	"bud02":[Color("412344"),Color("bc325a"),Color("ff7790"),Color("c7ff9b")],
	"bud03":[Color("16183e"),Color("3449a5"),Color("ffae3b"),Color("fffbbe")],
	"bud04":[Color("142d42"),Color("21818b"),Color("95f066"),Color("eeffe7")],
	"bud05":[Color("192b39"),Color("348763"),Color("bacf4a"),Color("ffe2ad")],
	"bud06":[Color("401632"),Color("be3834"),Color("ff8124"),Color("fff6ab")],
	"bud07":[Color("201647"),Color("594aac"),Color("51e9fc"),Color("fff673")],
	"bud08":[Color("1d193e"),Color("544795"),Color("c0a0ff"),Color("fff7d8")],
	"bud09":[Color("10355a"),Color("0875bd"),Color("6bf3ef"),Color("ffe1fb")],
	"bud10":[Color("492432"),Color("b4562c"),Color("ffb751"),Color("ebffad")],
	"bud11":[Color("132654"),Color("3566ae"),Color("9af2ff"),Color("ffeaff")],
	"bud12":[Color("1d0e35"),Color("6d2a86"),Color("dc68ef"),Color("ffbea3")],
}


static func available(id: String) -> bool:
	return COLORS.has(id.trim_suffix("_2"))


## 战场的重炮与电痕追击在出招时才确定段数。图鉴单独播放时采用基础段数。
static func _hits(c: Control, key: String) -> int:
	var runner: Variant = c.get("runner")
	if runner != null and runner.event.get("family","")==key and runner.event.get("ultimate",false):
		return runner.event.get("hits",1)
	return Ultimate.DATA[key].get("hits",1)


static func signature(c: Control, id: String, e: Dictionary, t: float, src: Vector2, dst: Vector2) -> void:
	var end := .70 if e.get("ko",false) else .79
	if t <= 0 or t >= end or (t >= Fx.HIT and e.damage == 0): return
	var flight := smoothstep(.07,Fx.HIT,t)
	var age := Ink.phase(Fx.HIT,end,t)
	var fade := smoothstep(0,.12,t)*(1.-smoothstep(.18,1.,age))
	Cast.new(c,id,src,dst,1.,fade,e.get("side",0)).draw(flight,age,t,e.get("hits",1))


## 觉醒真实命中点与场上落点使用同一个时刻。保护招式以出招者为中心。
static func paint(c: Control, id: String, p: float, side: int, source: Vector2, target: Vector2, small := false) -> void:
	var key := id.trim_suffix("_2")
	if not COLORS.has(key) or p <= 0. or p >= 1.: return
	var colors: Array = COLORS[key]
	var ward := key == "bud08"
	var dst := source if ward else target
	var sign_x := 1. if side == 0 else -1.
	var charge := smoothstep(0.,.075,p)*(1.-smoothstep(.50,.63,p))
	if not small:
		var shade := Ink.pulse(0.,.08,.18,p)+Ink.pulse(.48,.60,.75,p)
		if shade > .01: c.draw_rect(Ink.SKY,Color(colors[0],shade*.48))
	if charge > .01:
		for j in (6 if small else 14):
			var r := fposmod(j*.377+p*2.7,1.)
			var v := Vector2.from_angle((j*2.4+p*5.)*sign_x)
			var at := source+v*(31.+(1.-r)*149.)
			Ink.gleam(c,at,6.+10.*r,Color(colors[3],charge*sin(PI*r)),v.angle())
		Ink.orbit(c,source,Vector2(120,40),Color(colors[2],charge*.75),5.,p*9.,4.6,-sign_x*.25)
	if p < .50: return
	var flight := smoothstep(.515,.64,p)
	var age := Ink.phase(.64,.98,p)
	var a := smoothstep(.5,.56,p)*(1.-smoothstep(.36,1.,age))
	if a <= .005: return
	var cast := Cast.new(c,key,source,dst,1.20 if small else 1.75,a,side)
	cast.draw(flight,age,p,_hits(c,key))
	var flash := Ink.pulse(.595,.64,.84,p)
	Ink.glow(c,dst,125. if small else 202.,Color(colors[2],flash*.58))
	if p < .64: return
	if not ward:
		Ink.rays(c,dst,9 if small else 19,15.+age*95.,95.+age*142.,9.,
			Color(colors[3],flash*.87),age*sign_x,.8)
	for j in (1 if small else 3):
		Ink.orbit(c,dst+Vector2.DOWN*54,Vector2(87,28)*(1.+age*1.65+j*.17),
			Color(colors[2 if j%2 else 3],a*.73),4.-j,p*7.+j,TAU-.25)


## 镜头只在特写期间替换。题字采用战斗原有字刷，敌方镜像时仍从左向右读。
static func cutin(c: Control, id: String, p: float, side: int) -> void:
	var key := id.trim_suffix("_2")
	if p <= .08 or p >= .58 or not COLORS.has(key): return
	var t := Ink.phase(.08,.58,p)
	var base := Transform2D.IDENTITY if side == 0 else Transform2D(Vector2.LEFT,Vector2.DOWN,Vector2(1280,0))
	var colors: Array = COLORS[key]
	var ink: Color = colors[0]
	var mid: Color = colors[1]
	var hot: Color = colors[2]
	var lit: Color = colors[3]
	var open := smoothstep(0.,.10,t)
	var close := smoothstep(.88,1.,t)
	var a := open*(1.-close)
	var center := Vector2(370.-135.*(1.-open)+100.*close,350.+15.*cos(t*TAU))
	var stamp := Vector2(956.+150.*(1.-open),352.)
	c.draw_set_transform_matrix(base)
	Ink.grad(c,Color(ink,a),Color(mid,a))
	Ink.rays(c,center,29,210.,940.,48.,Color(hot,.2*a),t*.36,.83)
	Ink.orbit(c,center,Vector2.ONE*275,Color(lit,.8*a),5.,t,TAU-.3)
	Ink.orbit(c,center,Vector2.ONE*292,Color(hot,.8*a),13.,-t*2.4,4.4)
	Ink.glitter(c,center,Vector2(410,330),t,Color(lit,a),27)
	# 将本族纹样展开在终形背后，入场由眼位向完整身形拉开。
	var turn := sin(t*PI)
	var back := Cast.new(c,key,center-Vector2(190,0),center,3.6+turn,a*.93,0)
	back.draw(1.,t*.63,t,_hits(c,key))
	var tex := Atlas.texture(key,2)
	if tex and tex.region.has_area():
		var mirror := Atlas.left(key,2)
		var eye := Atlas.eye(key,2)
		if mirror: eye.x = 1.-eye.x
		var extent := tex.region.size
		var pull := 1.-smoothstep(.015,.23,t)
		var size := extent*((531.+31.*turn+353.*pull)/maxf(extent.x,extent.y))
		var at := center-(eye-Vector2(.5,.5))*size*pull
		var tilt := -.052*sin(t*TAU)
		Ink.echo(c,tex,at+Vector2(-15,16),size.x*1.03,tilt,mirror,Color(ink,.8*a))
		Ink.echo(c,tex,at+Vector2(-4,5),size.x*1.015,tilt,mirror,Color(lit,a))
		Ink.echo(c,tex,at,size.x,tilt,mirror,Color(Color.WHITE,a))
	Ink.orbit(c,center+Vector2(0,229),Vector2(324,56),Color(hot,.85*a),7.,.1,2.7,-.10)
	if t >= .065 and t < .95:
		for j in 15:
			var start := stamp+Vector2(-342,-86.+13.*j)
			Ink.spike(c,start,start+Vector2(728-42*(j%3),-64),34.,ink)
		Ink.spike(c,stamp-Vector2(314,99),stamp+Vector2(340,-157),8.,lit)
		Ink.spike(c,stamp+Vector2(317,79),stamp+Vector2(-304,137),7.,hot)
		Ink.title(c,base,Ultimate.DATA[key].name,stamp,110,t-.065,Ink.PAPER,mid,ink,0,-.091,.12)
		Ink.credit(c,base,Forms.title(key,2),stamp+Vector2(10,157),lit,-.091)
	if t > .85:
		var shutter := Ink.pulse(.85,.948,1.,t)
		for s: int in [-1,1]:
			var y := 360.+s*(460.-454.*shutter)
			var x := Vector2(-20,y+53.)
			var z := Vector2(1300,y-53.)
			Ink.quad(c,x,z,z+Vector2(0,s*540),x+Vector2(0,s*540),ink)
			c.draw_line(x,z,lit,6.)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


class Cast:
	var c: Control
	var id: String
	var src: Vector2
	var dst: Vector2
	var along: Vector2
	var up: Vector2
	var ink: Color
	var mid: Color
	var hot: Color
	var lit: Color
	var k: float
	var at: Vector2
	var q: float
	var age: float
	var t: float

	func _init(canvas: Control, key: String, source: Vector2, target: Vector2, scale: float, alpha: float, side: int) -> void:
		c = canvas
		id = key
		k = scale
		var line := target-source
		along = line.normalized() if line.length_squared() > 1. else (Vector2.RIGHT if side == 0 else Vector2.LEFT)
		up = along.orthogonal()*(-1. if along.x < 0. else 1.)
		src = source+along*minf(92.,line.length()*.18)
		dst = target
		var colors: Array = COLORS[key]
		ink = Color(colors[0],alpha)
		mid = Color(colors[1],alpha)
		hot = Color(colors[2],alpha)
		lit = Color(colors[3],alpha)

	func draw(flight: float, after: float, time: float, hits: int) -> void:
		q = flight
		age = after
		t = time
		at = src.lerp(dst,q)
		match id:
			"bud01": _dial()
			"bud02": _berries(hits)
			"bud03": _sun()
			"bud04": _spring()
			"bud05": _sling()
			"bud06": _cannon(hits)
			"bud07": _fins(hits)
			"bud08": _sail()
			"bud09": _returning()
			"bud10": _saw()
			"bud11": _crown()
			"bud12": _seeds()

	func _axis(a: float) -> Vector2:
		return along*cos(a)+up*sin(a)

	func _orb(pos: Vector2, radius: float) -> void:
		c.draw_circle(pos,(radius+2.)*k,ink)
		c.draw_circle(pos,radius*k,mid)
		c.draw_circle(pos+up*radius*k*.17,radius*k*.78,hot)
		c.draw_circle(pos+(up-along)*radius*k*.36,radius*k*.31,lit)

	func _ribbon(a: Vector2, b: Vector2, bend: float, w: float) -> void:
		var path := Ink.bezier(a,a.lerp(b,.26)+up*bend,a.lerp(b,.72)+up*bend,b,0,1,16)
		Ink.stroke(c,path,(w+4.)*k,ink)
		Ink.stroke(c,path,w*k,hot)
		Ink.stroke(c,path,w*k*.35,lit)

	func _dial() -> void:
		var r := (42.+age*47.)*k
		for j in 3:
			var p := at-along*(2-j)*28.*k*(1.-age)
			c.draw_circle(p,r,mid if j==2 else Color(mid,mid.a*.21),false,3.*k)
		for i in 12:
			var v := _axis(i*TAU/12.)
			c.draw_line(at+v*r*.76,at+v*r,lit if i%3 else hot,3.*k)
		var hand := _axis(q*5.8-age*8.)
		Ink.spike(c,at-hand*r*.18,at+hand*r*1.45,12.*k,hot)
		Ink.gleam(c,at,r*.54,lit,t*3.)

	func _berries(hits: int) -> void:
		var bounce := absf(sin(q*PI*hits))*64.*k
		var knot := at+up*bounce
		var gather := knot.lerp(src,smoothstep(.07,.93,age))
		for j in 6:
			var end := gather+_axis(j*TAU/6.+t*5.)*(23.+53.*sin(age*PI))*k
			_ribbon(gather,end,sin(t*16.+j)*23.*k,2.)
			_orb(end,10.+j%2*3.)
		_orb(gather,16.)

	func _sun() -> void:
		var r := (15.+19.*q+35.*age)*k
		for j in 5:
			var path := PackedVector2Array()
			for i in 12:
				var a := i/11.
				path.append(at+_axis(j*TAU/5.+a*2.5-t*6.)*r*(2.15-1.65*a))
			Ink.stroke(c,path,11.*k,hot)
			Ink.gleam(c,path[0],10.*k,lit,t)
		Ink.glow(c,at,r*2.5,hot)
		c.draw_circle(at,r,hot)
		c.draw_circle(at,r*.68,lit)
		Ink.gleam(c,at,r*1.76,lit,-t)

	func _spring() -> void:
		var reach := (36.+85.*q)*k
		var tail := at-along*reach
		for s: int in [-1,1]:
			var p := tail
			for i in 5:
				var v := tail.lerp(at,(i+1)/5.)+up*s*k*(19. if i%2 else 0.)
				c.draw_line(p,v,ink,9.*k)
				c.draw_line(p,v,hot,4.*k)
				p = v
			for j in 4:
				Ink.spike(c,at,at+_axis(s*(.34+.16*j))*(51.+56.*age)*k,8.*k,lit)
		Ink.spike(c,tail,at+along*39.*k,9.*k,lit)

	func _sling() -> void:
		var arc := sin(q*PI)*77.*k
		var bag := at+up*arc
		for s: int in [-1,1]:
			_ribbon(bag-along*119.*k+up*s*k*36.,bag,-s*50.*k,7.)
		for j in 9:
			var p := bag+_axis(j*2.4-t*2.)*(16.+(j%3)*8.+age*53.)*k
			c.draw_circle(p,(18.+j%3*4.)*k,Color(mid,mid.a*.53))
			_orb(p,3.+j%3)
		Ink.orbit(c,bag,Vector2(43,29)*k,lit,4.*k,t*8.,4.7,-.6)

	func _cannon(hits: int) -> void:
		var merge := smoothstep(.14,.67,q) if hits == 1 else 0.
		for s: int in [-1,1]:
			var p := at+up*s*k*(30.+15.*sin(PI*q))*(1.-merge)
			Ink.spike(c,p,p-along*k*146.,30.*k,mid)
			Ink.spike(c,p,p-along*k*94.,17.*k,hot)
			_orb(p,16.+merge*15.)
		if hits == 3:
			var core := at-along*k*32.*sin(PI*q)
			Ink.spike(c,core,core-along*k*155.,19.*k,lit)
			_orb(core,19.)
		for j in 8:
			var v := _axis(t*8.+j*TAU/8.)
			Ink.spike(c,at+v*24.*k,at+v*(48.+age*65.)*k,7.*k,lit)

	func _fins(hits: int) -> void:
		for s: int in [-1,1]:
			var rail := at+up*s*17.*k
			var tip := rail-along*75.*k+up*s*42.*k
			Ink.tri(c,rail+along*26.*k,tip,rail-along*49.*k,mid)
			Ink.spike(c,tip,rail+along*38.*k,9.*k,hot)
			var old := rail
			for j in 6:
				var next := old-along*19.*k+up*s*k*(-1. if j%2 else 1.)*(27.-j)
				c.draw_line(old,next,lit,4.*k)
				old = next
		if hits == 3:
			Ink.spike(c,at-along*111.*k,at+along*79.*k,16.*k,hot)
			Ink.spike(c,at-along*97.*k,at+along*91.*k,9.*k,lit)
			Ink.gleam(c,at,52.*k,lit,t*7.)
		var r := (47.+age*30.)*k
		for j in 4:
			c.draw_arc(dst,r,j*PI*.5+t,j*PI*.5+t+1.15,12,hot,3.*k)

	func _sail() -> void:
		var r := (39.+q*21.+age*19.)*k
		var shell := at.lerp(src,smoothstep(.05,.74,age))
		c.draw_circle(shell,r,Color(mid,mid.a*.27))
		for s: int in [-1,1]:
			var angle := t*5.+s*PI*.5
			c.draw_arc(shell,r,angle,angle+2.98,24,lit if s==1 else hot,k*5.)
			var tip := shell+_axis(angle)*r
			Ink.tri(c,tip,shell,shell+_axis(angle+1.25)*r*.8,lit if s==1 else ink)
			_orb(tip,7.)
		Ink.gleam(c,shell,r*.47,lit,t)

	func _returning() -> void:
		var v := smoothstep(.01,.91,age)
		var pearl := at.lerp(src,v)
		for s: int in [-1,1]:
			var p := pearl+up*s*(sin(PI*(q+v))*53.+13.)*k
			_ribbon(p+along*k*(-105.+v*210.),p,s*38.*k,11.)
			_orb(p,14.)
		Ink.orbit(c,pearl,Vector2(41,19)*k,lit,3.*k,t*6.,4.7,-.54)

	func _saw() -> void:
		var r := (51.+age*48.)*k
		for j in 12:
			var a := j*TAU/12.+t*10.
			Ink.tri(c,at+_axis(a)*r*.32,at+_axis(a+.53)*r,at+_axis(a+.34)*r*.58,lit if j%3==0 else hot)
		c.draw_circle(at,r*.51,mid,false,6.*k)
		var fruit := at+up*(1.-q)*88.*k
		_orb(fruit,19.)
		Ink.spike(c,fruit,fruit+up*34.*k,12.*k,lit)

	func _crown() -> void:
		for i in range(-4,5):
			var v := _axis(i*.49+PI*.5)
			var eye := at+v*(54.+11.*cos(t*7.+i)+age*45.)*k
			Ink.spike(c,at,eye+v*k*24.,12.*k,hot)
			c.draw_circle(eye,8.*k,lit)
			c.draw_circle(eye,4.*k,ink)
			if i%2==0: Ink.gleam(c,eye+v*19.*k,13.*k,lit,t)
		Ink.gleam(c,at,47.*k,lit,-.24)

	func _seeds() -> void:
		var return_to := at.lerp(src,smoothstep(.05,1.,age))
		for j in 8:
			var v := _axis(j*TAU/8.+t*4.)
			var seed := return_to+v*k*(32.+19.*sin(q*PI)+age*19.)
			c.draw_line(return_to,seed,hot,2.*k)
			for i in range(-2,3):
				Ink.spike(c,seed,seed+v.rotated(i*.32)*k*(21.-abs(i)*3.),4.*k,lit)
			_orb(seed,7.)
			c.draw_circle(seed,k*3.,ink)
		Ink.glow(c,return_to,38.*k,hot)
