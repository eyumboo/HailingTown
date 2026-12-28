extends RefCounted
## 炭鳞由背炉剥落，冲锋时在锋面咬合，触敌后按各自抛物线冷却。
const Ink := preload("ink.gd")
const Beast := preload("res://art/motion/ember_2.gd")
const Roster := preload("res://art/duel/roster.gd")
const EYE := Vector2(.845,.635)
const COLOR := Color("ff7b14")
const LAVA := Color("f72f0f")
const GOLD := Color("ffdc58")
const DARK := Color("210e21")


static func _coal(c: Control, at: Vector2, size: float, tilt: float, heat: float, alpha: float) -> void:
	if size<1 or alpha<.01: return
	var x := Vector2.from_angle(tilt)*size
	var y := x.orthogonal()*1.45
	var l := at-x
	var r := at+x*.82
	Ink.quad(c,l,at+y,r,at-y*.54,Color(DARK,alpha))
	Ink.tri(c,l,at+y,at,Color(Color("773033").lerp(LAVA,heat),alpha))
	Ink.tri(c,r,at+y,at,Color(Color("451d2b").lerp(COLOR,heat),alpha))
	c.draw_line(l,at+y,Color(LAVA.lerp(GOLD,heat),alpha),maxf(1,.13*size))
	c.draw_line(at+y,r,Color(COLOR,alpha),maxf(1,.11*size))


static func shot(c: Control, base: Transform2D, t: float) -> void:
	var wind := smoothstep(.04,.54,t)
	var dash := smoothstep(.61,1,t)
	var crash := Ink.pulse(.60,.74,.9,t)
	var foot := Vector2(359-49*wind+515*dash,595+22*wind-54*dash+5*crash*sin(t*101))
	Ink.grad(c,DARK,Color("a52317"))
	# 斜切的炉膛，背后的高速光带与前景煤片使用不同景深。
	var core := foot+Vector2(-60,-302)
	c.draw_circle(core,304+27*wind,LAVA)
	c.draw_circle(core,271+39*wind,COLOR)
	Ink.rays(c,core,67,192,1110,57,Color("f7430a"),.1*t)
	Ink.rays(c,core,42,236,946,34,Color("ffd744"),.053*t)
	Ink.tones(c,Vector2(-10,21),41,7,16,Color("1b091d66"),-.09)
	for i in 57:
		var y := (i*191)%960-135
		var x := fposmod(37*i-t*(730+i%8*110)-671*dash,1890)-270
		var d := Vector2(290+i%11*31,-43-i%11*5)
		Ink.spike(c,Vector2(x,y),Vector2(x,y)+d,2+5*(i%4),Color(GOLD,.38) if i%3 else Color(DARK,.45))
	# 眼睛格贴在构图右上沿。限制真实图集的 UV，避免带上初形。
	var eye := Roster.texture("ember_2") as AtlasTexture
	var edge := 858.0-62*wind+70*dash
	var panel := PackedVector2Array([Vector2(edge,0),Vector2(1280,0),Vector2(1280,211),Vector2(edge-156,305)])
	var uv := PackedVector2Array()
	for v in panel:
		var at := EYE+(v-Vector2(1070-65*t,121))/(2020+625*t)
		uv.append((eye.region.position+eye.region.size*at)/eye.atlas.get_size())
	c.draw_colored_polygon(panel,DARK)
	c.draw_polygon(panel,PackedColorArray([Color.WHITE]),uv,eye.atlas)
	var border := PackedVector2Array([panel[2],panel[3],panel[0]])
	c.draw_polyline(border,DARK,29)
	c.draw_polyline(border,GOLD,7)
	Ink.gleam(c,Vector2(1070-65*t,121),123*Ink.pulse(.14,.34,.56,t),Ink.PAPER,-.17,.25)
	Ink.quad(c,Vector2(0,644),Vector2(1280,463),Vector2(1280,720),Vector2(0,720),DARK)
	for i in 16:
		var v := Vector2(0,652+i*12)
		Ink.spike(c,v,v+Vector2(1240,-181),5,Color(LAVA,.54))
	# 被冲锋从画面右沿带走的铸铁字牌。
	var drift := 686*smoothstep(.673,1,t)
	var label := Transform2D(-.167,Vector2(977+drift,456))
	c.draw_set_transform_matrix(base*label)
	Ink.quad(c,Vector2(-298,-102),Vector2(450,-102),Vector2(500,111),Vector2(-340,111),DARK)
	for i in 16:
		var at := Vector2(-306+14*sin(12.4*i),-103+i*14)
		Ink.spike(c,at+Vector2(230,0),at-Vector2(i%4*5,0),20,DARK)
	c.draw_line(Vector2(-309,-101),Vector2(470,-101),COLOR,5)
	Ink.spike(c,Vector2(424,96),Vector2(-356,96),23,LAVA)
	Ink.spike(c,Vector2(372,98),Vector2(-339,95),8,GOLD)
	var local := .058+.142*wind+.22*dash
	var zoom := 2.13+.12*wind+.38*dash
	var root := base*Transform2D(-.058+.14*wind-.22*dash,Vector2.ONE*zoom,0,foot)
	Beast.draw(c,root,"signature",local,t*1.93,Color.WHITE)
	c.draw_set_transform_matrix(base)
	for i in 24:
		var age := fposmod(.18+t*.93+i*.74,1.0)
		var pos := Vector2(365-495*age+124*sin(i*2.1),395-age*(461+i%6*26))
		_coal(c,pos,6+i%11,i+age*4,1.0-age,1-smoothstep(.67,1,age))
	Ink.title(c,base,"熔炉暴走",label.origin,123,t,Ink.PAPER,LAVA,DARK,0,-.167,.21)
	Ink.credit(c,base,"炉脊巨獾",label*Vector2(0,146),GOLD,-.167)
	for i in 12:
		var u := fposmod(i*.317+.87*t,1)
		_coal(c,Vector2(1460-1740*u,681-i%5*27+122*u*u),10+i%3*7,i-u*6,.33+u*.6,.96)


static func field(c: Control, p: float, src: Vector2, dst: Vector2, s: float, small: bool) -> void:
	var charge := Ink.pulse(0,.43,.615,p)
	if charge>0:
		for i in (6 if small else 14):
			var v := Vector2.from_angle(i*2.4+p)*Vector2(146,130)
			_coal(c,src+v*(1.3-.61*charge),12,p*4+i,charge,charge)
	if p<.515: return
	var drive := pow(Ink.phase(.548,.64,p),1.55)
	var head := src.lerp(dst,drive)+Vector2(0,-51*sin(PI*drive))
	var burn := Ink.pulse(.513,.621,.686,p)
	var forward := (dst-src).normalized()
	if burn>.02:
		Ink.glow(c,head,154,Color(COLOR,burn))
		for j in (8 if small else 23):
			var f := sin(j*2.1+p*31)
			var v := head+Vector2(0,f*58)
			var tail := v-forward*(110+fposmod(j*57+p*756,242))*burn
			Ink.spike(c,v,tail,54*burn,Color(LAVA,burn))
			Ink.spike(c,v,tail.lerp(v,.11),32*burn,Color(GOLD if j%2 else COLOR,burn))
		if not small:
			var ghost := Roster.texture("ember_2") as AtlasTexture
			var angle := (forward*s).angle()-.12*s*(1-drive)
			var at := head-forward*83
			Ink.echo(c,ghost,at-forward*47,232,angle,s<0,Color(1.8,.56,.18,burn*.47))
			Ink.echo(c,ghost,at,231+drive*23,angle,s<0,Color(1.9,1.3,.57,burn*.88))
		Ink.orbit(c,head,Vector2(42,89),Color(Ink.PAPER,burn),7,0,TAU,-.32*s)
		for i in 5:
			var at := head+Vector2(s*(29-absf(i-2)*9),(i-2)*28)
			_coal(c,at,24,1.14*s,.84,burn)
	if p<.64: return
	var u := Ink.phase(.64,.99,p)
	var shock := 1.0-pow(1-u,4)
	var a := 1-smoothstep(.07,.88,u)
	if a<.005: return
	Ink.orbit(c,dst,Vector2(55,107)*(1+shock),Color(COLOR,a),12*a,0,TAU,s*.29)
	Ink.rays(c,dst,17,16+shock*101,226,24,Color(GOLD,a),.22)
	for i in (8 if small else 24):
		var dir := Vector2.from_angle(2.4*i)
		var shift := dir*Vector2(291,212)*shock*(.56+.46*sin(i*6.94))+Vector2(68*s*shock,276*u*u-86*shock)
		var tip := dst+shift
		Ink.spike(c,tip,tip-shift*.55,16*a,Color(LAVA,a))
		_coal(c,tip,(12+i%15)*a,i+5*u,1-u,a)
	if u<.24: Ink.glow(c,dst,169,Color(Ink.PAPER,1-u/.24))
