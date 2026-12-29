extends RefCounted
## 蜜脉巢室。花茎的亮点逐颗对应已吸取的 EP，落花与失去供能在命中帧同步。
const Actor := preload("actor.gd")
const INTRO_SECONDS := 2.8
const CORE := Vector2(1030,346)
const FOOT := Vector2(1028,468)
const GOLD := Actor.GOLD
const PINK := Actor.PINK
const MINT := Actor.MINT
const INK := Color("102435")
const PEARL := Color("fff8d4")
static var _bg: Texture2D


static func is_boss(s: Dictionary) -> bool:
	return not s.get("orchid",{}).is_empty()


static func anchor(part: int, charging := false) -> Vector2:
	if part==1: return Vector2(1091,333) if charging else Vector2(1105,303)
	if part==2: return Vector2(933,242)
	return Vector2(1009,357)


static func _scenery(c: CanvasItem, clock: float, tint: Color, calm: bool) -> void:
	if not _bg: _bg = Actor.Art._sheet("res://art/orchid/arena.png")
	c.draw_texture_rect(_bg,Rect2(0,0,1280,720),false,tint)
	if calm: return
	for i in 36:
		var f := fposmod(.096*clock+i*.3819,1.)
		var pos := Vector2((i*313)%1290+32.*sin(f*TAU+i),536.-503.*f)
		var hue := GOLD if i%3 else MINT
		Actor.spark(c,pos,1.1+.48*(i%3),hue,.72*sin(PI*f))


static func background(c,clock: float) -> void:
	var frame: Dictionary = c._field_state()
	var tint := Color("baf3e1") if frame.orchid.stored==0 else Color("ffdfad")
	if frame.charging: tint=Color("af9aba")
	_scenery(c,clock,tint,c.tools.prefs.simple)


static func _burst(c: CanvasItem, at: Vector2, p: float, hue: Color, radius := 1.) -> void:
	if p<=0. or p>=1.: return
	for i in 21:
		var v := Vector2.from_angle(i*2.399)
		var pos := at + radius*(v*(43.+i%6*19)*p+Vector2.DOWN*p*(96*p-32))
		var tip := v.rotated(p*3.7)*(6.+i%7)*radius
		var w := tip.orthogonal()*.45
		var tint := hue.lerp(PEARL,(i%5)*.12)
		c.draw_colored_polygon(PackedVector2Array([pos-tip,pos-w,pos+tip*.76,pos+tip*.53+w,pos+w]),Color(tint,1.-p))
		c.draw_line(pos-tip*.82,pos+tip*.5,Color(PEARL,1.-p),1.)


static func intro(c,p: float) -> void:
	var clock := INTRO_SECONDS*p
	var pull := smoothstep(.09,.57,p)
	var bloom := smoothstep(.21,.54,p)
	var reveal := smoothstep(.12,.45,p)
	_scenery(c,clock,Color("174142").lerp(Color("9adabe"),reveal),false)
	c.draw_rect(Rect2(0,0,1280,720),Color(INK,.31-.11*reveal))
	# 从发亮的蜜囊拉远，护叶先张，花托随后展开。
	var at := Vector2(739,391).lerp(Vector2(885,365),pull)
	var scale := lerpf(2.46,.771,pull)
	var tint := Color("6d9d8f").lerp(Color.WHITE,reveal)
	var cup := Actor.paint(c,at,clock,scale,bloom,smoothstep(.05,.31,p),1.-bloom,0,.7*(1.-pull),-1,tint,false)
	if p>.23 and p<.72:
		var age := (p-.23)/.49
		Actor.spark(c,cup,25.,GOLD,sin(PI*age))
		_burst(c,cup,age,PINK,2.1)
	if p>.33:
		var x := 245.-527.*(1.-smoothstep(.33,.58,p))
		c.plaque(Rect2(x-211,229,422,237),Color("092732f4"),13)
		for y in [232,463]:
			c.draw_line(Vector2(x-190,y),Vector2(x+190,y),GOLD,2.)
			c.diamond(Vector2(x,y),8,GOLD)
		c.caption("巨兽腹地    ·    蜜脉巢室",Vector2(x,273),22,MINT)
		c.caption("悬蜜双生兰",Vector2(x,343),56,PEARL,c.title_face)
		c.caption(("挑战" if c.state.hard else "普通")+"    Lv.%d"%c.state.teams[1][0].level,Vector2(x,416),23,GOLD)
	c.panel(Rect2(1056,641,193,51),Color("092732ee"),GOLD,false)
	c.key_hint("Space","跳过",Vector2(1152,666),PEARL)


static func draw(c,t: float,clock: float) -> Vector2:
	var frame: Dictionary = c._field_state()
	var e: Dictionary = c.runner.event
	var attack: bool = c.runner.phase=="action" and e.kind=="attack"
	var calm: bool = c.tools.prefs.simple
	var at := CORE+Vector2(0.,0. if calm else 4.5*sin(clock*2.68))
	var flower := 1. if frame.parts[1].hp>0 else 0.
	var leaf := 1. if frame.parts[2].hp>0 else 0.
	var warn := 1. if frame.charging else 0.
	var tint := Color.WHITE
	var hit := -1
	var jab := 0.
	if attack and e.side==0 and t>=c.IMPACT:
		var age := clampf((t-c.IMPACT)/(1.-c.IMPACT),0.,1.)
		if age<.18 and e.damage>0: hit=e.part
		if not calm: at+=Vector2(10.*sin(age*TAU)*(1.-age),-4.*sin(age*PI))
		if e.get("broken_part",0)>0:
			if e.part==1:
				flower=1.-smoothstep(.0,.6,age)
				warn=flower if c.runner.before.charging else 0.
			else: leaf=1.-smoothstep(.0,.6,age)
			if not calm: _burst(c,anchor(e.part,c.runner.before.charging),age,PINK if e.part==1 else MINT)
		if e.ko:
			tint.a=1.-smoothstep(.13,.82,age)
			at.y+=50.*(1.-tint.a)
			if not calm: _burst(c,CORE,age,GOLD,1.5)
	elif attack and e.side==1:
		if e.has("orchid_drain"):
			warn=1.-smoothstep(.69,.95,t)
		elif c.state.charging:
			warn=smoothstep(.61,.99,t)
		if not calm:
			jab=smoothstep(.1,c.IMPACT,t)-smoothstep(.44,.82,t)
			var reach := 18. if e.has("orchid_drain") else (79. if e.get("orchid_spent",0)>0 else 50.)
			at+=Vector2(-reach*jab,-3.*sin(PI*t))
	elif frame.parts[0].hp==0: return CORE
	c._shadow(FOOT,122.,tint.a)
	var cup := Actor.paint(c,at,clock,.407,flower,leaf,warn,frame.orchid.stored,jab,hit,tint,calm)
	if c.runner.phase=="choice" and c.tools.page.is_empty():
		var target := cup if frame.part==1 else anchor(frame.part)
		var hue := MINT if frame.part==2 else GOLD
		for i in 4:
			var a := i*PI*.5+.16
			var r := 26.+1.7*sin(clock*4.)
			c.draw_arc(target,r,a,a+1.12,8,INK,6.)
			c.draw_arc(target,r,a,a+1.12,8,hue,2.7)
	return cup if e.has("orchid_drain") else at+Vector2(-74,71)


static func _vine(c: CanvasItem, start: Vector2, stop: Vector2, bend: float, flow: float,
		alpha: float, honey: bool) -> void:
	var knots := PackedVector2Array()
	var hue := GOLD if honey else MINT
	for i in 35:
		var f := float(i)/34.
		var at := start.lerp(stop,f)+Vector2.UP*(bend+22.*sin(flow+f*TAU))*sin(PI*f)
		knots.append(at)
	c.draw_polyline(knots,Color("0e3533",alpha),11.)
	c.draw_polyline(knots,Color("3ba477",alpha),7.)
	c.draw_polyline(knots,Color(hue,alpha),3.)
	for i in range(4,33,4):
		var stem := knots[i]
		var point := stem+(knots[i]-knots[i-1]).normalized().rotated(1.1 if i%8 else -1.1)*15.
		c.draw_colored_polygon(PackedVector2Array([knots[i-1],stem,point]),Color(hue,alpha))


static func strike(c,origin: Vector2,target: Vector2,t: float,clock: float) -> void:
	var e: Dictionary = c.runner.event
	var wind := smoothstep(.05,c.IMPACT,t)
	var age := clampf((t-c.IMPACT)/(1.-c.IMPACT),0.,1.)
	var power := wind*(1.-smoothstep(.42,.86,age))
	if e.has("orchid_drain"):
		var blocked: bool = e.orchid_blocked
		var tip := target+Vector2.RIGHT*(64. if blocked else 0.)
		for signum in [-1,1]:
			_vine(c,origin,origin.lerp(tip,wind),signum*wind*54.,clock*7.,power*.74,true)
		if blocked:
			c.draw_arc(target,68.,-1.32,1.32,36,Color(MINT,power),9.)
			c.draw_arc(target,77.,-1.32,1.32,36,Color(PEARL,power),3.)
			if age>0.: _burst(c,tip,age,MINT,.8)
		elif age>0.:
			for i in e.orchid_drain:
				var f := smoothstep(.033*i,.73+.038*i,age)
				var dot: Vector2 = tip.lerp(origin,f)+Vector2.UP*(86.-43.*i)*sin(PI*f)
				Actor.spark(c,dot,9.,GOLD,1.-f*f)
				c.diamond(dot,6.,Color(PEARL,1.-f*f))
		return
	var count: int = 1+mini(e.get("orchid_spent",0),3)
	for i in count:
		var lift := 1. if i%2==0 else -1.
		var tip := origin.lerp(target+Vector2(-42,27*lift),wind)
		var bend := (92.+17.*i)*lift*wind if lift>0. else -40.*wind
		_vine(c,origin,tip,bend,clock*11.+i*2.7,power,count>1)
	if age>0.: _burst(c,target,age,GOLD if count>1 else MINT)


static func announcement(c,e: Dictionary) -> void:
	if e.ko: return
	var line := ""
	var hue := GOLD
	if e.get("broken_part",0)==1:
		line="悬花脱落 · 供能中断"
		hue=MINT
	elif e.get("broken_part",0)==2: line="护叶已破 · 解除减伤"
	elif e.get("orchid_blocked",false):
		line="挡下吸取 · 保住 EP"
		hue=MINT
	elif e.has("orchid_drain"):
		line="吸走 %d EP · 挥藤增强"%e.orchid_drain if e.orchid_drain>0 else "吸取落空 · 挥藤未增强"
	elif c.state.charging and not c.runner.before.charging:
		line="悬花下垂 · 即将吸能"
		hue=PINK
	elif c.state.stage!=c.runner.before.stage: line=c.state.orchid.phase+" · 花茎震颤"
	elif e.get("leaf_absorbed",0)>0: line="护叶抵消 %d"%e.leaf_absorbed
	if line.is_empty(): return
	c.plaque(Rect2(490,239,300,47),Color("092732f5"),9)
	c.caption(line,Vector2(640,263),19,hue)
