extends RefCounted
## 永恒沙漏神殿。记录的受击在沙漏翻转后逐条回流；断尾和碎表在各自命中帧生效。
const Actor := preload("actor.gd")
const INTRO_SECONDS := 2.72
const FOOT := Vector2(1018,465)
const GOLD := Actor.GOLD
const MINT := Actor.MINT
const PEARL := Actor.PEARL
const INK := Color("102447")
const EDGE := Color("ff8345")
static var _arena: Texture2D


static func is_boss(s: Dictionary) -> bool:
	return not s.get("hour",{}).is_empty()


static func anchor(part: int) -> Vector2:
	if part==1: return FOOT+Actor.CLOCK
	if part==2: return FOOT+Actor.BLADE
	return FOOT+Actor.CORE


static func _scene(c: CanvasItem,t: float,shade: Color,still: bool) -> void:
	if not _arena: _arena=Actor.Art._sheet("res://art/hourglass/arena.png")
	c.draw_texture_rect(_arena,Rect2(-44,-47,1368,770),false,shade)
	if still: return
	for i in 34:
		var f := fposmod(.24*t+.618*i,1.)
		var p := Vector2(f*1390.-50.,440.-(i*29)%295+sin(i+t*2.)*9.)
		var d := Vector2(4.+i%6,sin(t+i)*1.4)
		c.draw_line(p,p+d,Color(PEARL,.84*sin(PI*f)),1.7)


static func background(c,t: float) -> void:
	var s: Dictionary=c._field_state()
	var tone: Color = [Color.WHITE,Color("c7dbff"),Color("aeafed"),Color("ffbf94")][s.stage]
	if s.charging: tone=tone.lerp(Color("6177ad") if s.hour.step==1 else Color("cb966e"),.48)
	_scene(c,t,tone,c.tools.prefs.simple)


static func _shards(c: CanvasItem,at: Vector2,p: float,hue: Color,r:=1.) -> void:
	if p<=0. or p>=1.: return
	for i in 18:
		var u := Vector2.from_angle(i*2.399)
		var pos := at + r*(u*(52.+i%5*18)*p+Vector2.DOWN*p*(120.*p-43.))
		var tip := u.rotated(p*4.1)*(6.+i%8)*r
		var w := tip.orthogonal()*.48
		var tint := hue.lerp(PEARL,.24*(i%4))
		c.draw_colored_polygon(PackedVector2Array([pos-tip,pos-w,pos+tip*.64,pos+w]),Color(tint,1.-p))
		c.draw_line(pos-tip*.8,pos+tip*.54,Color(PEARL,1.-p),1.5)


static func intro(c,p: float) -> void:
	var t := p*INTRO_SECONDS
	var reveal := smoothstep(.12,.56,p)
	_scene(c,t,Color("465888").lerp(Color("d5e2fc"),reveal),false)
	c.draw_rect(Rect2(0,0,1280,720),Color(INK,.65-.47*reveal))
	# 沙漏独立翻转后退至龙颈前，晶鳞从扬沙里浮现。
	var pull := smoothstep(.12,.62,p)
	var foot := Vector2(972,790).lerp(Vector2(866,585),pull)
	var size := lerpf(2.88,1.67,pull)
	var tint := Color("27437e").lerp(Color.WHITE,reveal)
	tint.a = smoothstep(.14,.38,p)
	if p>.14:
		Actor.paint(c,foot,size,t,0.,1.,0,.63*(1.-pull),0.,0.,-1,tint,false)
	var at := Vector2(640,358).lerp(foot+Actor.CLOCK*size,pull)
	Actor.dial(c,at,lerpf(3.6,size,pull),t,1.-pull,smoothstep(.01,.34,p)*2.,Color.WHITE)
	if p<.5:
		for i in 44:
			var u := Vector2.from_angle(TAU*i/44.-4.*p)
			var offset := (345.+(i%4)*23.)*(1.-smoothstep(.02,.49,p))
			c.draw_line(at+u*offset,at+u*(offset+11.),Color(GOLD,.83*(1.-pull)),3.)
	if p>.24 and p<.64: _shards(c,at,(p-.24)/.4,GOLD,1.7)
	if p>.35:
		var x := 272.-561.*(1.-smoothstep(.35,.6,p))
		c.plaque(Rect2(x-217,218,434,243),Color("10234bf5"),14)
		for y in [221,458]:
			c.draw_line(Vector2(x-192,y),Vector2(x+192,y),GOLD,2.3)
			c.diamond(Vector2(x,y),8,GOLD)
		c.caption("琥珀沙海    ·    永恒沙漏神殿",Vector2(x,266),21,MINT)
		c.caption("噬时沙龙",Vector2(x,337),58,PEARL,c.title_face)
		c.caption(("强化" if c.state.hard else "普通")+"    Lv.40",Vector2(x,408),23,GOLD)
	c.panel(Rect2(1056,641,193,51),Color("10234bef"),GOLD,false)
	c.key_hint("Space","跳过",Vector2(1152,666),PEARL)


static func draw(c,t: float,clock: float) -> Vector2:
	var s: Dictionary=c._field_state()
	var e: Dictionary=c.runner.event
	var attack: bool=c.runner.phase=="action" and e.kind=="attack"
	var calm: bool=c.tools.prefs.simple
	var at := FOOT
	var glass := 1. if s.parts[1].hp>0 else 0.
	var tail := 1. if s.parts[2].hp>0 else 0.
	var warn: int=s.hour.step if s.charging else 0
	var ink:=Color.WHITE
	var hit:=-1
	var jab:=0.
	var slash:=0.
	var turn:=0.
	if attack and e.side==0 and t>=c.IMPACT:
		var age:=clampf((t-c.IMPACT)/(1.-c.IMPACT),0.,1.)
		if e.damage>0 and age<.19: hit=e.part
		if not calm: at+=Vector2(12.*sin(age*TAU)*(1.-age),-4.*sin(age*PI))
		if e.get("broken_part",0)>0:
			if e.part==1: glass=1.-smoothstep(.0,.64,age)
			else: tail=1.-smoothstep(.0,.64,age)
			if not calm: _shards(c,anchor(e.part),age,GOLD if e.part==1 else MINT)
		if e.ko:
			ink.a=1.-smoothstep(.18,.88,age)
			at.y+=40.*(1.-ink.a)
			if not calm: _shards(c,anchor(0),age,GOLD,1.6)
	elif attack and e.side==1 and not calm:
		var drive:=smoothstep(.1,c.IMPACT,t)-smoothstep(.46,.92,t)
		if e.has("rewound"):
			turn=smoothstep(.06,.66,t)*2.
			jab=-.29*drive
		elif e.get("scythe",false):
			slash=drive
			jab=.3*drive
		else:
			jab=drive
			at.x-=drive*(60. if e.name=="沙海噬咬" else 17.)
	elif s.parts[0].hp==0: return FOOT
	c._shadow(FOOT,161.,ink.a)
	var mouth := Actor.paint(c,at,1.,clock,glass,tail,warn,jab,slash,turn,hit,ink,calm)
	if c.runner.phase=="choice" and c.tools.page.is_empty():
		var target:=anchor(s.part)
		var hue:=MINT if s.part==2 else GOLD
		for i in 4:
			var angle:=i*PI*.5+.16
			var r:=31.+1.6*sin(clock*4.)
			c.draw_arc(target,r,angle,angle+1.15,10,INK,6.)
			c.draw_arc(target,r,angle,angle+1.15,10,hue,2.8)
	return mouth


static func strike(c,origin: Vector2,target: Vector2,t: float,clock: float) -> void:
	var e: Dictionary=c.runner.event
	var wind:=smoothstep(.035,c.IMPACT,t)
	var age:=clampf((t-c.IMPACT)/(1.-c.IMPACT),0.,1.)
	var power:=wind*(1.-smoothstep(.36,.82,age))
	if e.has("rewound"):
		var center:=anchor(1)
		for i in 22:
			var dir:=Vector2.from_angle(i*2.399-t*4.)
			var offset:=45.+(1.-wind)*155.
			c.draw_line(center+dir*offset,center+dir*(offset+18.),Color(MINT,power),1.8)
		for i in 2:
			var arc:=clock*2.6+PI*i
			c.draw_arc(center,86.-11.*age,arc,arc+2.14,35,Color(PEARL,power),3.)
		if e.rewound>0 and age>0.:
			for i in 24:
				var f:=smoothstep(i*.012,.65+i*.012,age)
				var p:=center.lerp(origin,f)+Vector2(28.*cos(i*.68),43.*sin(i*.68))*sin(f*PI)
				Actor.glint(c,p,4.,GOLD,sin(f*PI))
		var dose:=center.lerp(target,wind)
		Actor.glint(c,dose,22.,MINT,power)
	elif e.get("scythe",false):
		var start:=anchor(2)+Vector2(-56,-20)
		var tip:=start.lerp(target,wind)+Vector2.UP*62.*sin(wind*PI)
		for i in 3:
			var at:=tip+Vector2(i*37+12,i*14-46)
			var r:=66.+13.*i
			var edge:=PackedVector2Array()
			var inner:=PackedVector2Array()
			for k in 23:
				var dir:=Vector2.from_angle(1.32+k*.132)
				var width:float=sin(PI*k/22.)*(13.-i*2.)
				edge.append(at+dir*r)
				inner.append(at+dir*(r-width))
			inner.reverse()
			c.draw_polyline(edge,Color(INK,power),4.3)
			c.draw_polyline(inner,Color(PEARL,power),2.8)
			var crescent:=edge+inner
			c.draw_colored_polygon(crescent,Color(MINT if i%2 else GOLD,power))
		if age>0.: _shards(c,target,age,MINT,1.25)
	else:
		var flow:=origin.lerp(target,wind)
		for i in 38:
			var a:=clock*10.+i*2.399
			var pos:=origin.lerp(flow,i/38.)+Vector2(11.*sin(a),cos(a)*(8.+i*.8))
			c.draw_line(pos,pos+Vector2.RIGHT*(11.+i%11),Color(EDGE if i%3 else GOLD,power),3.)
		Actor.glint(c,flow,22.,GOLD,power)
		if age>0.: _shards(c,target,age,GOLD)


static func announcement(c,e: Dictionary) -> void:
	if e.ko: return
	var line:=""
	var hue:=GOLD
	if e.get("broken_part",0)==1: line="沙漏破碎 · 回溯停止"
	elif e.get("broken_part",0)==2: line="镰尾折断 · 追斩停止"
	elif e.has("rewound"):
		line="回溯 · 恢复 %d HP"%e.rewound if e.rewound>0 else "沙漏落空 · 未恢复"
		hue=MINT
	elif e.get("scythe",false): return
	elif c.state.charging and not c.runner.before.charging:
		line="逆砂聚集 · 即将回溯" if c.state.hour.step==1 else "镰尾发亮 · 即将追斩"
	elif c.state.stage!=c.runner.before.stage: line=c.state.hour.phase+" · 攻势增强"
	if line.is_empty(): return
	c.plaque(Rect2(490,239,300,47),Color("10234bf5"),9)
	c.caption(line,Vector2(640,263),19,hue)
