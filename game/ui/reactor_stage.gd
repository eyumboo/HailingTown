extends RefCounted
## 机组首领独立绘制。只读当前画面和已结算事件，通过局部时间播放，暂停与重试不保留粒子。
const INTRO_SECONDS := 2.15
const STAG := Vector2(1536,1024)
const FOOT := Vector2(1052,458)
const BOX := Rect2(797,154,468,312)
const POINTS := [Vector2(724,570),Vector2(354,210),Vector2(1090,204)]
const ROOTS := [Vector2.ZERO,Vector2(551,294),Vector2(682,304)]
const TIPS := [Vector2.ZERO,Vector2(334,34),Vector2(1191,32)]
# 立绘上沿沿着耳尖和角根切开。共用贴图坐标，让两侧鹿角能独立折断。
const LEFT_EDGE := [Vector2(0,379),Vector2(356,379),Vector2(384,278),Vector2(515,283),Vector2(528,268)]
const RIGHT_EDGE := [Vector2(724,289),Vector2(815,277),Vector2(923,298),Vector2(962,390),Vector2(1536,390)]
const SEAM := [Vector2(559,265),Vector2(624,264),Vector2(682,265)]
const GOLD := Color("ffcf66")
const BLUE := Color("65e7fe")
const INK := Color("101839")
const WHITE := Color("fff7d1")
static var _pics := {}


static func texture(id: String) -> Texture2D:
	if not _pics.has(id):
		var path:="res://art/reactor/"+id+".png"
		_pics[id]=load(path)
	return _pics[id]


static func anchor(part: int) -> Vector2:
	return _at(POINTS[clampi(part,0,2)])


static func _at(point: Vector2) -> Vector2:
	return (BOX.position+BOX.size*(point/STAG)).round()


static func _bolt(c, a: Vector2, b: Vector2, moment: float, tint: Color, strength:=1.0, width:=2.0) -> void:
	if strength<.01: return
	var span:=a.distance_to(b)
	var n:=clampi(roundi(span/14),5,40)
	var side:=(b-a).orthogonal().normalized()
	var path:=PackedVector2Array([a.round()])
	var frame:=floorf(moment*18.0)
	for i in range(1,n):
		var u:=float(i)/n
		var jitter:=(sin(i*23.7+frame*3.43)+sin(i*5.42-frame*1.15)*.58)*sin(u*PI)
		path.append((a.lerp(b,u)+side*jitter*minf(span*.094,18)).round())
	path.append(b.round())
	c.draw_polyline(path,Color(tint,.19*strength),width*5.0)
	c.draw_polyline(path,Color(tint,.93*strength),width*2.3)
	c.draw_polyline(path,Color(WHITE,strength),width)


static func _shower(c, center: Vector2, u: float, tint: Color, radius: float) -> void:
	if u<=0 or u>=1: return
	for i in 23:
		var dir:=Vector2.from_angle(i*2.4)
		var route:=dir*radius*(.39+(i*31%13)*.05)
		var at:=center+route*u+Vector2.DOWN*radius*(1.6*u*u-.69*u)
		var tail:=at-(route+Vector2.DOWN*radius*(3.2*u-.69))*.068
		c.draw_line(at.round(),tail.round(),Color(tint,1-u),3+i%3)
		c.diamond(at,1.5+i%3,Color(WHITE,1-u))


static func intro(c, p: float) -> void:
	c.draw_rect(c.VIEW,INK)
	var image:=texture("arrival")
	if not image: return
	var now:=p*INTRO_SECONDS
	if p<.31:
		# 第一格只亮起双眼与角根，斜切框随电弧张开。
		var open:=smoothstep(.0,.15,p)
		var eye:=Vector2(669-82*open,347)
		var span:=Vector2(2740,1542)
		var focus:=eye-span*Vector2(.393,.34)
		c.draw_texture_rect(image,Rect2(focus,span),false,Color(.32,.44,.78).lerp(Color.WHITE,open))
		var upper:=Vector2(0,406-190*open)
		var lower:=Vector2(0,427+157*open)
		var angle:=Vector2(1280,-143)
		c.draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(1280,0),upper+angle,upper]),INK)
		c.draw_colored_polygon(PackedVector2Array([lower,lower+angle,Vector2(1280,720),Vector2(0,720)]),INK)
		c.draw_line(upper,upper+angle,GOLD,4)
		c.draw_line(lower,lower+angle,GOLD,4)
		_bolt(c,eye-Vector2(160,107),eye+Vector2(180,-109),now,GOLD,open,3)
		c.draw_line(eye-Vector2(158*open,0),eye+Vector2(106*open,0),Color(WHITE,.86*open),3)
		c.star(eye,14*open,GOLD)
	else:
		# 第二格完整展示鹿角和机房。所有时钟都来自本次开场，场地尚未开始读条。
		var u:=smoothstep(.31,.87,p)
		var size:=Vector2(1280,720)*(1.055-.055*u)
		var box:=Rect2(Vector2(640-size.x*.5,0),size)
		c.draw_texture_rect(image,box,false)
		var pulse:=.68+.29*sin(21*now)
		var core:=box.position+size*Vector2(.406,.266)
		_bolt(c,core+Vector2(-61,6),core+Vector2(59,0),now,GOLD,pulse)
		for i in 2:
			var tip:=box.position+size*(Vector2(.125,.187) if i==0 else Vector2(.827,.2))
			var end:=tip+Vector2(-154 if i==0 else 184,-129)
			_bolt(c,tip,end,now+i,BLUE,pulse,2.5)
		var hoof:=box.position+size*Vector2(.299,.79)
		_bolt(c,hoof,hoof+Vector2(-14,90),now,GOLD)
		_shower(c,hoof+Vector2(-14,90),clampf((p-.33)*2.05,0,1),GOLD,146)
		var slide:=roundf(588*(1.0-smoothstep(.31,.48,p)))
		var top:=Vector2(782+slide,477)
		var bottom:=top+Vector2(-101,167)
		c.draw_colored_polygon(PackedVector2Array([top,top+Vector2(646,0),bottom+Vector2(747,0),bottom]),Color("091630f2"))
		c.draw_line(top,bottom,GOLD,6)
		c.draw_line(top+Vector2(11,0),bottom+Vector2(11,0),GOLD,2)
		c.draw_line(top,top+Vector2(600,0),GOLD,3)
		c.draw_line(bottom,bottom+Vector2(600,0),GOLD,3)
		var level: int=c.state.teams[1][0].level
		var label: String="困难挑战" if c.state.hard else "首领挑战"
		c.caption("深海机组     /     "+label,Vector2(1010+slide,505),19,BLUE)
		c.caption("轰雷巨鹿",Vector2(1010+slide,557),50,WHITE,c.title_face,4,INK)
		var safety: String="接地已修复" if c.state.grounded else "未接地"
		c.caption("雷属性     ·     Lv.%d     ·     %s"%[level,safety],Vector2(1010+slide,615),20,GOLD)
	var flash:=smoothstep(.25,.31,p)-smoothstep(.31,.43,p)
	if flash>0: c.draw_rect(c.VIEW,Color(WHITE,.72*flash))
	c.plaque(Rect2(962,660,300,43),Color("0b193ae5"),8)
	c.caption("空格 / 点击跳过     ·     X   %d×"%c.battle_speed,Vector2(1112,681),17,WHITE)
	if p>.93: c.draw_rect(c.VIEW,Color(INK,.92*smoothstep(.93,1,p)))


static func _piece(c, sprite: Texture2D, outline: Array, tint: Color, offset: Vector2) -> void:
	var uv:=PackedVector2Array()
	var points:=PackedVector2Array()
	for v: Vector2 in outline:
		uv.append(v/STAG)
		points.append(_at(v)+offset)
	c.draw_polygon(points,PackedColorArray([tint]),uv,sprite)


static func _antlers(c, state: Dictionary, sprite: Texture2D, tint: Color, offset: Vector2) -> void:
	var left: bool=state.parts[1].hp>0
	var right: bool=state.parts[2].hp>0
	if left and right:
		c.draw_texture_rect(sprite,Rect2(BOX.position+offset,BOX.size),false,tint)
		return
	var points: Array=([Vector2(0,0),Vector2(572,0),Vector2(557,230)] if left else LEFT_EDGE)+SEAM
	points+=([Vector2(708,253),Vector2(733,203),Vector2(728,0),Vector2(1536,0)] if right else RIGHT_EDGE)
	points+=[STAG,Vector2(0,1024)]
	_piece(c,sprite,points,tint,offset)


static func _fracture(c, sprite: Texture2D, part: int, u: float) -> void:
	var direction:= -1 if part==1 else 1
	var outline: Array=[Vector2.ZERO,Vector2(555,0),Vector2(551,256),Vector2(510,281),Vector2(384,276),Vector2(350,370),Vector2(0,370)]
	if part==2: outline=[Vector2(736,0),Vector2(1536,0),Vector2(1536,385),Vector2(957,379),Vector2(927,289),Vector2(788,276),Vector2(715,280)]
	var offset:=Vector2(direction*67*u,169*u*u-64*u).round()
	_piece(c,sprite,outline,Color(1.3,1.18,.83,1.0-smoothstep(.08,.72,u)),offset)
	_shower(c,anchor(part),u,GOLD,94)
	_shower(c,_at(ROOTS[part]),u,BLUE,62)


static func _reticle(c, point: Vector2, r: int, tint: Color) -> void:
	for dir: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2.ONE]:
		var edge:=point+dir*r
		var corner:=PackedVector2Array([edge-Vector2(12*dir.x,0),edge,edge-Vector2(0,12*dir.y)])
		c.draw_polyline(corner,INK,7)
		c.draw_polyline(corner,tint,3)


static func _energy(c, state: Dictionary, offset: Vector2, clock: float, alpha: float) -> void:
	var charge: bool=state.charging
	var bright:=.68+.32*sin(clock*(13.0 if charge else 4.0))
	var tone:=BLUE if state.grounded else GOLD
	for i in [1,2]:
		var core:=_at(ROOTS[i])+offset
		if state.parts[i].hp<=0:
			c.draw_circle(core,10,Color(INK,.84*alpha))
			c.draw_polyline(PackedVector2Array([core+Vector2(-6,-5),core+Vector2(3,-1),core+Vector2(-2,3),core+Vector2(5,7)]),Color(BLUE,alpha),2)
			continue
		c.draw_circle(core,16+7*bright,Color(tone,.17*alpha))
		c.star(core,6+4*bright,Color(WHITE,alpha))
		if charge:
			var tip:=_at(TIPS[i])+offset
			_bolt(c,tip+Vector2(-70 if i==1 else 70,-75),core,clock+i,tone,bright*alpha)
			_bolt(c,core,anchor(i)+offset,clock,tone,alpha)
			for j in 3:
				var start:=clock*2.2+j*TAU/3
				c.draw_arc(core,29+bright*6,start,start+1.35,13,Color(WHITE,alpha),3)
	if state.horns==2 and not state.staggered:
		_bolt(c,_at(ROOTS[1])+offset,_at(ROOTS[2])+offset,clock,tone,alpha)
	if charge or state.stage==2:
		for i in 26:
			var u:=fposmod(i*.357+clock*(.59+.12*(i%4)),1)
			var at:=FOOT+Vector2(183 if i%2 else -183,-20-u*(100+i*39%168))
			at.x+=26*sin(i+u*4)
			c.star(at,2+i%4,Color(tone,alpha*sin(u*PI)))


static func draw(c, t: float, clock: float) -> Vector2:
	var state: Dictionary=c._field_state()
	var run=c.runner
	var attack: bool=run.phase=="action" and run.event.kind=="attack"
	var cast: bool=attack and run.event.side==1
	var offset:=Vector2.ZERO
	var tint:=Color.WHITE
	var target: int=state.part if run.phase=="choice" else -1
	if cast:
		var lunge:=smoothstep(.15,.38,t)-smoothstep(.45,.82,t)
		offset=Vector2(-32*lunge,-21*sin(lunge*PI)).round()
	elif attack:
		target=run.event.get("part",0)
		if t>=c.IMPACT:
			var u:=clampf((t-c.IMPACT)/.24,0,1)
			offset=Vector2(14*sin(PI*u)*(1-u),0).round()
			tint=Color(2.4,2.06,1.7).lerp(Color.WHITE,smoothstep(0,.47,u))
			if run.event.ko:
				tint.a=1-smoothstep(.53,c.REPLACE,t)
				offset.y+=roundf((1.0-tint.a)*29)
	elif state.parts[0].hp<=0:
		tint.a=0
	var sprite:=texture("stag")
	if tint.a>.01 and sprite:
		c._shadow(FOOT,141,tint.a)
		if state.charging: c._ripples(FOOT,fposmod(clock*1.52,1.0),188)
		_antlers(c,state,sprite,tint,offset)
		_energy(c,state,offset,clock,tint.a)
		if attack and run.event.has("broken_part") and t>=c.IMPACT and not c.tools.prefs.simple:
			_fracture(c,sprite,run.event.broken_part,(t-c.IMPACT)/(1.0-c.IMPACT))
		if target>=0 and state.parts[target].hp>0:
			var radius:=roundi((33 if target==0 else 26)+sin(5*clock)*2)
			_reticle(c,anchor(target)+offset,radius,GOLD)
	if cast and run.event.physical: return _at(Vector2(402,787))+offset
	return _at(Vector2(614,291))+offset


static func strike(c, origin: Vector2, target: Vector2, t: float, clock: float) -> void:
	var full: bool=c.runner.before.charging
	var tint:=BLUE if c.state.grounded else GOLD
	var power:=smoothstep(.11,c.IMPACT,t)-smoothstep(c.IMPACT,.67,t)
	if power<=0: return
	if full:
		for i in [1,2]:
			if c.runner.before.parts[i].hp>0:
				_bolt(c,_at(ROOTS[i]),Vector2(714+i*131,37),clock+i,tint,power,3)
		if t>=c.IMPACT:
			for i in [-1,0,1]:
				_bolt(c,target+Vector2(i*147,-397),target,clock+i,tint,power,4 if i==0 else 2)
			c.draw_circle(target,76*power,Color(WHITE,.30*power))
			_shower(c,target,1-power,GOLD,108)
	elif c.runner.event.element=="雷":
		_bolt(c,origin,origin.lerp(target,smoothstep(.16,c.IMPACT,t)),clock,tint,power)


static func announcement(c, event: Dictionary) -> void:
	var note: String=""
	if event.has("broken_part"):
		var name: String=c.state.parts[event.broken_part].name
		note=name+"断裂"+(" · 引雷中断" if event.interrupted else " · "+("护甲瓦解" if event.broken_part==1 else "攻击减弱"))
	elif c.state.stage>c.runner.before.stage: note="狂雷阶段"+(" · 单角仍可引雷" if c.state.hard and c.state.horns else "")
	elif c.state.charging and not c.runner.before.charging: note="引雷蓄力 · 断角或防御"
	if not note.is_empty():
		c.plaque(Rect2(461,248,358,52),Color("111938ed"),9)
		c.caption(note,Vector2(640,274),23,GOLD)
