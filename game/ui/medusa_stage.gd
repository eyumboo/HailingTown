extends RefCounted
## 潮汐神殿。战斗阶段和动作由命中前后的快照决定。

const Body := preload("res://art/medusa/lantern.gd")
const TEMPLE := preload("res://art/bay/temple.png")
const INTRO_SECONDS := 2.65
const EYES := Vector2(1036,307)
const FOOT := Vector2(1036,455)
const GOLD := Color("ffd574")
const JADE := Color("72f9d9")
const VIOLET := Color("baa0ff")
const DARK := Color("082036")


static func is_boss(state: Dictionary) -> bool:
	return not state.get("medusa",{}).is_empty()


static func anchor(part: int) -> Vector2:
	return [EYES,Vector2(903,375),Vector2(1194,259)][clampi(part,0,2)]


static func background(c: CanvasItem,clock: float,alert: bool,opening := false) -> void:
	c.draw_texture_rect(TEMPLE,Rect2(0,0 if opening else -38,1280,720),false,Color("92acce") if alert else Color("cce2fa"))
	for i in 24:
		var p := fposmod(clock*.095+i*.3819,1.)
		var pos := Vector2(38+(i*189)%1200+10*sin(clock+i),440-410*p)
		c.draw_circle(pos,1.6+i%4,Color(JADE,.6*sin(p*PI)),false,1.2)


static func intro(c, p: float) -> void:
	var t := p*INTRO_SECONDS
	background(c,t,false,true)
	var open := smoothstep(.22,.76,p)
	c.draw_rect(Rect2(0,0,1280,720),Color(DARK,.83-.45*open))
	var size := lerpf(1780.,643.,open)
	var eye := Vector2(640+175*open,351-46*open)
	c.draw_texture_rect(Body.BODY,Rect2(eye-Vector2(.5,.40)*size,Vector2.ONE*size),false,Color("284a61").lerp(Color.WHITE,smoothstep(0.,.24,p)))
	var slit := 20+128*smoothstep(0.,.18,p)+310*smoothstep(.24,.58,p)
	for k in [-1,1]:
		var a := Vector2(0,403+k*slit)
		var b := Vector2(1280,304+k*slit)
		c.draw_colored_polygon(PackedVector2Array([a,b,b+Vector2(0,800*k),a+Vector2(0,800*k)]),DARK)
		c.draw_line(a,b,GOLD,4.)
	if p>.42:
		var x := 278.-410.*(1.-smoothstep(.42,.68,p))
		c.plaque(Rect2(x-220,240,440,198),Color("052538f1"),12)
		c.draw_line(Vector2(x-200,242),Vector2(x+200,242),JADE,3.)
		c.caption("潮汐神殿    /    "+c.state.medusa.water,Vector2(x,281),21,JADE)
		c.caption("千腕灯母",Vector2(x,341),52,c.WHITE,c.title_face)
		c.caption(("困难" if c.state.hard else "普通")+"    Lv.%d"%c.state.teams[1][0].level,Vector2(x,401),22,GOLD)
	c.panel(Rect2(1056,641,193,51),Color("091328dd"),GOLD,false)
	c.key_hint("Space","跳过",Vector2(1152,666),c.WHITE)


static func _lightning(c: CanvasItem,a: Vector2,b: Vector2,t: float,alpha: float) -> void:
	if alpha < .01: return
	var path := PackedVector2Array([a])
	var normal := (b-a).normalized().orthogonal()
	for i in range(1,13):
		var f := i/13.
		var zig := 17.*sin(2.17*i+floorf(t*21.)*1.32)*sin(f*PI)
		path.append((a.lerp(b,f)+normal*zig).round())
	path.append(b)
	c.draw_polyline(path,Color(VIOLET,.40*alpha),11.)
	c.draw_polyline(path,Color(GOLD,alpha),5.)
	c.draw_polyline(path,Color(Color.WHITE,alpha),2.)


static func _shards(c: CanvasItem,origin: Vector2,p: float,color: Color) -> void:
	if p<=0 or p>=1: return
	for i in 17:
		var d := Vector2.from_angle(2.399*i)
		var at := origin+d*(42+i%5*14)*p+Vector2.DOWN*p*(83*p-32)
		c.draw_line(at,at+d*(9+i%7),Color(color,1.-p),2+i%4)


static func draw(c,t: float,clock: float) -> Vector2:
	var frame: Dictionary = c._field_state()
	var info: Dictionary = frame.medusa
	var e: Dictionary = c.runner.event
	var attack: bool = c.runner.phase=="action" and e.kind=="attack"
	var taking: bool = attack and e.side==0
	var own: bool = attack and e.side==1
	var after := clampf((t-c.IMPACT)/(1.-c.IMPACT),0.,1.)
	var pulse := sin(PI*t) if own else 0.
	var pos := EYES + Vector2(0,4.5*sin(clock*2.7))
	var tint := Color.WHITE
	var arms := 1. if info.armed else 0.
	var echoes := 1. if info.echo else 0.
	var charge := 1. if frame.charging else 0.
	var hit := -1
	if taking and t>=c.IMPACT:
		if after<.14 and e.damage>0: hit=e.part
		pos.x+=10.*sin(after*TAU)*(1.-after)
		if e.get("broken_part",0)>0:
			if e.part==1: arms=1.-smoothstep(0.,.48,after)
			else: echoes=1.-smoothstep(0.,.48,after)
			_shards(c,anchor(e.part),after,JADE if e.part==1 else VIOLET)
		if info.echo and not c.runner.before.medusa.echo: echoes=smoothstep(.0,.36,after)
		if e.ko:
			tint.a=1.-smoothstep(.2,.82,after)
			pos.y+=37.*(1.-tint.a)
	elif own:
		if e.name=="引潮蓄雷": charge=smoothstep(.02,c.IMPACT,t)
		elif e.name=="千灯雷暴": charge=1.-smoothstep(c.IMPACT,.7,t)
		pos+=Vector2(-26*pulse,-20*pulse)
	elif frame.parts[0].hp==0: tint.a=0.
	if tint.a<.01: return EYES
	c._shadow(FOOT,121.,tint.a)
	var sun := Body.paint(c,pos,clock,arms,echoes,charge,pulse,tint,hit)
	if charge>0.:
		for j in 3:
			var rot := clock*3.7+j*TAU/3.
			c.draw_arc(sun,35+4*sin(clock*4.1),rot,rot+1.65,13,Color(GOLD,charge),3.)
		if not c.tools.prefs.simple:
			for d in [-1,1]: _lightning(c,sun,pos+Vector2(109*d,5),clock+.14*d,charge*.87)
	if c.runner.phase=="choice" and c.tools.page.is_empty():
		var at := anchor(frame.part)
		for i in 4:
			var a := i*PI*.5+.16
			var r := 26.+1.8*sin(clock*4.)
			c.draw_arc(at,r,a,a+1.12,8,DARK,6.)
			c.draw_arc(at,r,a,a+1.12,8,GOLD if frame.part else JADE,2.7)
	if own and e.name=="回廊叠影": return anchor(2)
	return sun


static func strike(c,origin: Vector2,target: Vector2,t: float,clock: float) -> void:
	var title: String = c.runner.event.name
	var wind := smoothstep(.09,c.IMPACT,t)
	var f := clampf((t-c.IMPACT)/(1.-c.IMPACT),0.,1.)
	var power := wind*(1.-smoothstep(.23,.8,f))
	if title=="千灯雷暴":
		_lightning(c,origin,origin.lerp(target,wind),clock,power)
		for i in [-1,0,1]:
			var start := target+Vector2(i*102,-330)
			_lightning(c,start,start.lerp(target,wind),clock+.12*i,power)
	elif title=="引潮蓄雷":
		_lightning(c,origin,origin.lerp(target,wind),clock,power*.64)
	elif title=="千腕卷浪":
		for i in [-1,1]:
			var wave := PackedVector2Array()
			for j in 22:
				var u := j/21.
				var point := origin.lerp(target,u*wind)
				point.y+=sin(u*TAU*1.5-8.*t)*62.*sin(u*PI)*i
				wave.append(point)
			c.draw_polyline(wave,Color("167d96",power),17.)
			c.draw_polyline(wave,Color(JADE,power),7.)
	elif title=="回廊叠影":
		for d in [-1,1]:
			var center := anchor(2) if d>0 else Vector2(878,259)
			c.draw_circle(center.lerp(target,wind),22,Color(VIOLET,power),false,6.)
	if t>=c.IMPACT: _shards(c,target,f,GOLD if c.runner.event.element=="雷" else JADE)


static func announcement(c,e: Dictionary) -> void:
	if e.ko: return
	var msg := ""
	if e.get("interrupted",false): msg="蓄雷中断 · 灯芯暗淡"
	elif e.get("broken_part",0)==1: msg="触手折断 · 落雷减弱"
	elif e.get("broken_part",0)==2: msg="幻象消散 · 减伤解除"
	elif c.state.stage!=c.runner.before.stage: msg="雷暴将至 · 连续蓄雷" if c.state.stage==3 else "幻象现身 · 本体减伤一半"
	elif c.state.charging and not c.runner.before.charging: msg="蓄雷 · 下一击千灯雷暴"
	elif e.get("mirrored",0)>0: msg="幻象抵消 %d"%e.mirrored
	if msg.is_empty(): return
	c.plaque(Rect2(490,239,300,47),Color("071934f5"),9)
	c.caption(msg,Vector2(640,263),19,GOLD if c.state.charging else JADE)
