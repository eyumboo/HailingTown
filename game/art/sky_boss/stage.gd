extends RefCounted
## 苍穹神殿。只读战斗快照，部位瞄准、光暗形态与实际命中使用同一帧。

const Bird := preload("actor.gd")
const ARENA := preload("arena.png")
const INTRO_SECONDS := 2.8
const CORE := Vector2(1036,324)
const FOOT := Vector2(1036,460)
const ANCHORS := [CORE,Vector2(929,286),Vector2(1143,286)]
const INK := Color("20102b")
const GOLD := Color("ffd783")
const IVORY := Color("fff5da")
const DUSK := Color("e7abff")
const FIRE := Color("fd7258")


static func is_boss(s: Dictionary) -> bool:
	return not s.get("sky_boss",{}).is_empty()


static func anchor(part: int) -> Vector2:
	return ANCHORS[clampi(part,0,2)]


static func _leaves(c: CanvasItem,clock: float,dark: bool) -> void:
	for i in 23:
		var p := fposmod(.085*clock+i*.3819,1.)
		var at := Vector2(fposmod((i*317)%1360+335.*p+27.*sin(p*8.+i),1360.)-40.,500.*p-18.)
		var a := 1.3+1.5*sin(i+clock*2.)
		var v := Vector2.from_angle(a)*(3.+i%4)
		var w := v.orthogonal()*(.08+.46*absf(sin(1.3*clock+i)))
		var tint := (DUSK if dark else GOLD) if i%3 else FIRE
		c.draw_colored_polygon(PackedVector2Array([at-v,at-w,at+v,at+w]),Color(tint,.9*sin(PI*p)))


static func background(c,clock: float) -> void:
	var frame: Dictionary = c._field_state()
	var dark: bool = frame.sky_boss.dark
	var tint := Color("a4a2ec") if dark else Color("fff2e1")
	if frame.charging: tint=tint.lerp(Color("926696"),.57)
	c.draw_texture_rect(ARENA,Rect2(0,-24,1280,720),false,tint)
	if frame.stage==3:
		c.draw_rect(Rect2(0,-24,1280,720),Color("41144a",.14 if dark else .08))
	if not c.tools.prefs.simple: _leaves(c,clock,dark)


static func intro(c,p: float) -> void:
	var time := INTRO_SECONDS*p
	var reveal := smoothstep(.14,.66,p)
	c.draw_texture_rect(ARENA,Rect2(0,0,1280,720),false,Color("645084").lerp(Color("ffedd7"),reveal))
	c.draw_rect(Rect2(0,0,1280,720),Color(INK,.65-.46*reveal))
	_leaves(c,time,false)
	if p<.34:
		var r := 152.+67.*smoothstep(0.,.34,p)
		Bird.eclipse(c,Vector2(640,360),r,time,1.,1.-smoothstep(.21,.34,p))
		var light := smoothstep(.08,.22,p)-smoothstep(.22,.34,p)
		c.draw_line(Vector2(0,360),Vector2(1280,360),Color(GOLD,light),3.)
	if p>.19:
		var pull := smoothstep(.25,.67,p)
		var center := Vector2(719,448).lerp(Vector2(837,331),pull)
		var tint := Color("371631").lerp(Color.WHITE,smoothstep(.19,.39,p))
		tint.a=smoothstep(.19,.27,p)
		Bird.paint(c,center,time,lerpf(4.2,1.67,pull),1.,1.,false,1.-pull,.32*(1.-pull),tint,-1,false)
	if p>.44:
		var x := 282.-497.*(1.-smoothstep(.44,.66,p))
		c.plaque(Rect2(x-209,223,418,220),Color("20102bf4"),13)
		for d in [-1,1]:
			c.draw_line(Vector2(x-194,333+107*d),Vector2(x+194,333+107*d),GOLD,2.)
			c.diamond(Vector2(x,333+107*d),8,GOLD)
		c.caption("苍穹神殿    ·    日蚀之主",Vector2(x,268),22,GOLD)
		c.caption("吞日神鸟",Vector2(x,332),58,IVORY,c.title_face)
		c.caption(("天穹" if c.state.hard else "普通")+"    Lv.%d"%c.state.teams[1][0].level,Vector2(x,397),23,GOLD)
	c.panel(Rect2(1056,641,193,51),Color("20102bee"),GOLD,false)
	c.key_hint("Space","跳过",Vector2(1152,666),IVORY)


static func _feathers(c: CanvasItem,at: Vector2,p: float,hue: Color) -> void:
	if p<=0. or p>=1.: return
	for i in 15:
		var v := Vector2.from_angle(i*2.399)
		var pos := at+v*(45+i%5*18)*p+Vector2.DOWN*p*(99*p-35)
		var tip := v.rotated(p*3.)*(8.+i%7)
		var width := tip.orthogonal()*.21
		var poly := PackedVector2Array([pos-tip,pos-width,pos+tip,pos+width])
		c.draw_colored_polygon(poly,Color(hue,1.-p))
		c.draw_line(pos-tip*.6,pos+tip,Color(IVORY,1.-p),1.)


static func draw(c,t: float,clock: float) -> Vector2:
	var frame: Dictionary = c._field_state()
	var info: Dictionary = frame.sky_boss
	var e: Dictionary = c.runner.event
	var attack: bool = c.runner.phase=="action" and e.kind=="attack"
	var calm: bool = c.tools.prefs.simple
	var core := CORE+Vector2(0.,4.2*sin(clock*3.55-.51))
	var day := 1. if frame.parts[1].hp else 0.
	var night := 1. if frame.parts[2].hp else 0.
	var charge := 1. if frame.charging else 0.
	var pulse := 0.
	var hit := -1
	var tint := Color.WHITE
	if attack and e.side==0 and t>=c.IMPACT:
		var p := clampf((t-c.IMPACT)/(1.-c.IMPACT),0.,1.)
		if p<.18 and e.damage>0: hit=e.part
		if not calm: core+=Vector2(12.*sin(p*TAU)*(1.-p),-5.*sin(p*PI))
		if e.get("broken_part",0)>0:
			if e.part==1: day=1.-smoothstep(.0,.6,p)
			else: night=1.-smoothstep(.0,.6,p)
			if not calm: _feathers(c,anchor(e.part),p,GOLD if e.part==1 else DUSK)
		if e.ko:
			tint.a=1.-smoothstep(.12,.84,p)
			core.y+=37.*(1.-tint.a)
			if not calm: _feathers(c,CORE,p,IVORY)
	elif attack and e.side==1:
		pulse=sin(PI*t)
		if e.name=="日蚀蓄力": charge=smoothstep(.02,c.IMPACT,t)
		elif e.name=="吞天日蚀": charge=1.-smoothstep(c.IMPACT,.74,t)
		if not calm:
			var reach := 115. if e.name=="掠日金爪" else 29.
			core+=Vector2(-reach*(smoothstep(.09,c.IMPACT,t)-smoothstep(.43,.86,t)),-18.*pulse)
	elif frame.parts[0].hp==0: return CORE
	c._shadow(FOOT,119.,tint.a)
	Bird.paint(c,core,clock,.846,day,night,info.dark,charge,pulse,tint,hit,calm)
	if c.runner.phase=="choice" and c.tools.page.is_empty():
		var at := anchor(frame.part)
		var hue := DUSK if frame.part==2 else GOLD
		for i in 4:
			var a := i*PI*.5+.16
			var r := 26.+1.7*sin(clock*4.)
			c.draw_arc(at,r,a,a+1.12,8,INK,6.)
			c.draw_arc(at,r,a,a+1.12,8,hue,2.7)
	return core


static func strike(c,origin: Vector2,target: Vector2,t: float,clock: float) -> void:
	var e: Dictionary = c.runner.event
	var wind := smoothstep(.05,c.IMPACT,t)
	var age := clampf((t-c.IMPACT)/(1.-c.IMPACT),0.,1.)
	var power := wind*(1.-smoothstep(.17,.78,age))
	var hue := GOLD if e.element=="光" else DUSK
	if e.name=="吞天日蚀":
		var sun := target+Vector2(0,-116.+79.*wind)
		Bird.eclipse(c,sun,34.+54.*wind+53.*age,clock,1.,power)
		for i in 7:
			var d := Vector2.from_angle(TAU*i/7.+clock*.71)
			var at := sun+d*(205.*(1.-wind)+162.*age)
			c.draw_line(at,sun.lerp(target,wind),Color(FIRE,.46*power),8.)
			c.draw_line(at,sun.lerp(target,wind),Color(IVORY,.85*power),2.)
	elif e.name=="日蚀蓄力":
		for i in 10:
			var dir := Vector2.from_angle(TAU*i/10.+clock*1.82)
			var a := origin+dir*(176.-141.*wind)
			c.draw_line(a,a+dir*44.,Color(GOLD,power),4.)
	elif e.name=="掠日金爪":
		for i in [-1,0,1]:
			var a := target+Vector2(89+i*35,-130)
			var b := a+Vector2(-169,251)*wind
			c.draw_line(a,b,Color(FIRE,.75*power),15.)
			c.draw_line(a,b,Color(IVORY,power),5.)
	else:
		for i in [-1,1]:
			var at: Vector2 = origin.lerp(target,wind)+Vector2.UP*91.*sin(PI*wind)*i
			c.draw_arc(at,41.,1.83,4.45,18,Color(hue,power),8.)
			c.draw_arc(at,45.,1.93,4.35,18,Color(IVORY,power),2.)
	if t>=c.IMPACT: _feathers(c,target,age,hue)


static func announcement(c,e: Dictionary) -> void:
	if e.ko: return
	var line := ""
	if e.get("interrupted",false): line="日蚀中断 · 趁机进攻"
	elif e.get("broken_part",0)==1: line="白昼翼已破 · 解除减伤"
	elif e.get("broken_part",0)==2: line="黑夜翼已破 · 日蚀减弱"
	elif c.state.stage!=c.runner.before.stage: line="全蚀 · 光暗交替" if c.state.stage==3 else "暮影 · 神鸟转暗"
	elif c.state.charging and not c.runner.before.charging: line="日蚀蓄力 · 可打断或防御"
	elif e.get("solar_absorbed",0)>0: line="白昼翼抵消 %d"%e.solar_absorbed
	if line.is_empty(): return
	c.plaque(Rect2(490,239,300,47),Color("291529f5"),9)
	c.caption(line,Vector2(640,263),19,DUSK if c.state.sky_boss.dark else GOLD)
