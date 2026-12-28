extends RefCounted
## 深海远征。全部时钟来自宿主，暂停时声呐、涡流和碎片一起停下。
const INTRO_SECONDS := 2.55
const INK := Color("04182f")
const SURF := Color("60f7e4")
const FOAM := Color("dfffff")
const ORANGE := Color("ffc36b")
const DEEP := Color("298bec")
const CANVAS := Vector2(1280,720)
const FOOT := Vector2(1035,433)
const FRAME := Rect2(800,181,462,246)
const FOCUS := [Vector2(.650,.530),Vector2(.439,.395),Vector2(.182,.399)]
const BOONS := preload("res://core/dive_run.gd").BUFFS
static var _assets := {}


static func texture(id: String) -> Texture2D:
	if not _assets.has(id):
		var path:="res://art/abyss/"+id+".png"
		if not ResourceLoader.exists(path): return null
		_assets[id]=load(path)
	return _assets[id]


static func boon_line(active: Array) -> String:
	var names:=PackedStringArray()
	for id in active:
		if id in BOONS: names.append(BOONS[id][0])
	return "未携带远征强化" if names.is_empty() else "远征强化    "+"  ·  ".join(names)


static func _box() -> Rect2:
	var tex := texture("whale")
	if tex==null: return FRAME
	var ratio:=FRAME.size/tex.get_size()
	var size:=(tex.get_size()*minf(ratio.x,ratio.y)).round()
	return Rect2((FRAME.get_center()-size*.5).round(),size)


static func anchor(part: int) -> Vector2:
	var bounds := _box()
	return (bounds.position+bounds.size*FOCUS[clampi(part,0,2)]).round()


static func portrait(size: Vector2) -> Rect2:
	return Rect2(Vector2(52,0)*size/Vector2(1774,887),Vector2(530,530)*size/Vector2(1774,887))


static func _ripple(c, at: Vector2, radius: float, alpha: float, tint: Color, flat:=.31) -> void:
	if radius<2 or alpha<=.01: return
	var ring:=PackedVector2Array()
	for i in 49:
		var a:=TAU*i/48
		ring.append((at+Vector2(cos(a),flat*sin(a))*radius).round())
	c.draw_polyline(ring,Color(tint,.14*alpha),7)
	c.draw_polyline(ring,Color(tint,alpha),2)


static func _bubbles(c,clock: float, count: int, at: Vector2, spread: Vector2) -> void:
	for i in count:
		var age:=fposmod(i*.357+clock*(.082+.019*(i%5)),1)
		var offset:=Vector2(fposmod(i*.2357,1)-.5,-age)*spread
		offset.x+=sin(age*12+i)*11
		var position:=(at+offset).round()
		var radius:=1.5+i%5
		var opacity:=sin(age*PI)
		c.draw_arc(position,radius,0,TAU,12,Color(SURF,.54*opacity),1.3)
		c.draw_rect(Rect2(position-Vector2(.54,.66)*radius,Vector2(2,2)),Color(FOAM,.83*opacity))


static func intro(c, t: float) -> void:
	var image:=texture("arrival")
	c.draw_rect(c.VIEW,INK)
	if not image: return
	# 第一个镜头是原画的金色鲸眼。声呐扫过后拉开视野，最终保留完整原稿构图。
	var pull:=smoothstep(.22,.60,t)
	var scale:=lerpf(2.42,1.0,pull)
	var size:=CANVAS*scale
	var position:=(Vector2(590,325)-size*Vector2(.265,.284))*(1-pull)
	position=position.clamp(CANVAS-size,Vector2.ZERO).round()
	var eye:=(position+size*Vector2(.265,.284)).round()
	var rotor:=(position+size*Vector2(.448,.397)).round()
	var reveal:=smoothstep(.04,.26,t)
	c.draw_texture_rect(image,Rect2(position,size),false,Color(.19,.39,.52).lerp(Color.WHITE,reveal))
	if t<.53:
		var aperture:=smoothstep(.0,.49,t)
		var upper:=Vector2(0,344-aperture*357)
		var lower:=Vector2(0,403+aperture*457)
		var slope:=Vector2(1280,-122)
		c.draw_colored_polygon(PackedVector2Array([Vector2(0,-180),Vector2(1280,-180),upper+slope,upper]),INK)
		c.draw_colored_polygon(PackedVector2Array([lower,lower+slope,Vector2(1280,930),Vector2(0,930)]),INK)
		for point in [upper,lower]: c.draw_line(point,point+slope,SURF,4)
		var ping:=smoothstep(.02,.46,t)
		_ripple(c,eye,540*ping,1-ping,SURF,1)
		c.star(eye,20*sin(ping*PI),ORANGE)
	if t>.31:
		for i in 3:
			var phase:=fposmod((t-.31)*1.73+i*.33,1)
			_ripple(c,rotor,160*phase,(1-phase)*pull,ORANGE,1)
		_bubbles(c,t*5,38,Vector2(650,641),Vector2(1250,640))
	if t>.45:
		var slide:=roundf(657*(1-smoothstep(.45,.64,t)))
		var right:=Vector2(1280+slide,471)
		var top:=right-Vector2(526,0)
		var bot:=top+Vector2(-83,174)
		c.draw_colored_polygon(PackedVector2Array([top,right,right+Vector2(0,174),bot]),Color("051d35ee"))
		c.draw_line(top,bot,SURF,7)
		c.draw_line(top+Vector2(10,0),bot+Vector2(10,0),SURF,2)
		c.draw_line(top,right,SURF,2)
		c.draw_line(bot,right+Vector2(0,174),SURF,2)
		var x:=1004+slide
		c.caption("深海远征     /     终航",Vector2(x,504),19,SURF)
		c.caption("深渊涡轮鲸",Vector2(x,558),55,FOAM,c.title_face,5,INK)
		c.caption("水属性    ·    Lv.%d    ·    涡轮  /  鸣囊"%c.state.teams[1][0].level,Vector2(x,617),19,ORANGE)
	c.plaque(Rect2(927,659,330,42),Color("06203beb"),8)
	c.caption("空格 / 点击跳过    ·    X   %d×"%c.battle_speed,Vector2(1092,680),17,FOAM)
	if t>.93: c.draw_rect(c.VIEW,Color(INK,smoothstep(.93,1,t)))


static func background(c, clock: float) -> void:
	var hall:=texture("hall")
	if hall: c.draw_texture_rect(hall,c.VIEW,false)
	else: c.draw_texture_rect(c.BREAKWATER,c.VIEW,false,Color(.32,.62,.82))
	var stage: int=c._field_state().stage
	var tint:=DEEP if stage==1 else Color("57459f")
	c.draw_rect(c.VIEW,Color(tint,.08 if stage==1 else .24))
	_bubbles(c,clock,43,Vector2(640,516),Vector2(1245,465))
	for i in 3:
		var age:=fposmod(clock*.52+.33*i,1)
		_ripple(c,FOOT,205*age,.67*(1-age),SURF,.135)


static func _focus(c, point: Vector2, radius: float, tint: Color) -> void:
	for pos: Vector2 in [Vector2.ONE,-Vector2.ONE,Vector2(-1,1),Vector2(1,-1)]:
		var end:=point+pos*radius
		var line:=PackedVector2Array([end-Vector2(pos.x*10,0),end,end-Vector2(0,pos.y*10)])
		c.draw_polyline(line,INK,7)
		c.draw_polyline(line,tint,3)


static func _rotor(c, center: Vector2, speed: float, flash: float, power: bool) -> void:
	var shape:=_box().size
	var radius:=shape.x*.091
	var light: Color=ORANGE if power else SURF
	# 轮毂的转动独立于整条鲸。沿原画内圈取样，外沿的金色框留在船身上。
	var outline:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in 48:
		var direction:=Vector2.from_angle(TAU*i/48)
		outline.append(center+direction*Vector2(.84,1)*radius)
		uv.append(FOCUS[1]+direction.rotated(-speed)*Vector2(.84,1)*radius/shape)
	c.draw_polygon(outline,PackedColorArray([Color.WHITE]),uv,texture("whale"))
	for i in 8:
		var angle:=speed+TAU*i/8
		var line:=PackedVector2Array()
		for j in 8:
			var t:=float(j)/7
			var point:=Vector2.from_angle(angle+1.21*t-.73*t*t)
			line.append((center+point*Vector2(.88,1)*radius*(.23+.73*t)).round())
		c.draw_polyline(line,Color(light,.10+.13*flash),4)
		c.draw_polyline(line,Color(FOAM,.13+.14*flash),1.7)
	for i in 3:
		c.draw_circle(center,(1+i)*(.18+.11*flash)*radius,Color(light,.23-.053*i))
	c.star(center,7+7*flash,FOAM)


static func _cracked(c,center: Vector2,part: int) -> void:
	var r:=_box().size.x*(.083 if part==1 else .043)
	if part==1:
		c.draw_circle(center,r,Color(INK,.64))
		c.draw_circle(center,r*.89,Color(INK,.44))
	else:
		for k in 4:
			var a:=center+Vector2(-20+k*9,-8+k*1)
			c.draw_line(a,a+Vector2(15,18),Color(INK,.36),6)
	for i in 5:
		var dir:=Vector2.from_angle(i*2.4)
		var kink:=dir.orthogonal()
		var span:=dir*r
		var path:=PackedVector2Array([center,center+span*.5+kink*4,center+span*.63-kink*2,center+span])
		c.draw_polyline(path,INK,4.5)
		c.draw_polyline(path,Color(SURF,.72),1.4)
	c.draw_circle(center,9,INK)
	for a in [-1,1]: c.draw_line(center+Vector2(-4,-4*a),center+Vector2(4,4*a),ORANGE,2)


static func _break(c, part: int, age: float) -> void:
	var point:=anchor(part)
	var light:=ORANGE if part==1 else SURF
	_ripple(c,point,163*sqrt(age),1-age,light,.88)
	for i in 25:
		var dir:=Vector2.from_angle(i*2.4)
		var travel:=dir*(63+(i*71)%82)
		var body:=(point+travel*age+Vector2.DOWN*age*(132*age-45)).round()
		var tilt:=Vector2.from_angle(i*1.32+age*5)
		var r:=float((i%4)+2)
		var across:=tilt.orthogonal()*r
		c.draw_colored_polygon(PackedVector2Array([body-tilt*r*2,body+across,body+tilt*r*2,body-across]),Color(FOAM if i%3 else light,1-age))
		c.draw_line(body,body-travel*.08,Color(light,1-age),2)


static func _depth(c, at: Vector2, age: float) -> void:
	# 鲸背光线被切开，向场外扩散的三道压力波提示进入深层。
	for i in 3:
		var elapsed:=clampf((age-.09*i)/.78,0,1)
		_ripple(c,at,860*elapsed,1-elapsed,SURF,.58+.08*i)
	_bubbles(c,age*4,64,Vector2(835,505),Vector2(880,329))
	var glow:=.22*(1-smoothstep(.02,.65,age))
	if glow>0: c.draw_rect(c.VIEW,Color(SURF,glow))


static func draw(c, t: float, clock: float) -> Vector2:
	var sprite:=texture("whale")
	var scene: Dictionary=c._field_state()
	var r=c.runner
	var attack: bool=r.phase=="action" and r.event.kind=="attack"
	var cast: bool=attack and r.event.side==1
	var hit: bool=attack and not cast and t>=c.IMPACT
	var off:=Vector2(0,4.5*sin(clock*2.2))
	var tint:=Color.WHITE
	if cast:
		var dive:=smoothstep(.10,c.IMPACT,t)-smoothstep(.39,.88,t)
		off+=Vector2(-84,-28)*dive
	elif hit:
		var push:=smoothstep(c.IMPACT,.4,t)-smoothstep(.43,.74,t)
		off+=Vector2(11,-12)*push
		tint=Color(1.9,1.63,1.48).lerp(Color.WHITE,smoothstep(c.IMPACT,.49,t))
		if r.event.ko:
			tint.a=1-smoothstep(.51,.85,t)
			off.y+=(1-tint.a)*37
	elif scene.teams[1][0].hp<=0: return anchor(0)
	off=off.round()
	var hub:=anchor(1)+off
	var throat:=anchor(2)+off
	if scene.charging:
		for i in 4:
			var pulse:=fposmod(i*.25+clock*.77,1.0)
			_ripple(c,hub,189*(1-pulse),sin(pulse*PI),ORANGE,.86)
	if not sprite: return hub
	var box:=_box()
	box.position+=off
	c.draw_texture_rect(sprite,box,false,tint)
	if tint.a>.83:
		var powered: bool=scene.charging or scene.stage==2
		var flash:=.52+.46*sin(clock*(12 if powered else 5))
		if scene.parts[1].hp>0:
			_rotor(c,hub,c.rotor_angle,flash,powered)
		else: _cracked(c,hub,1)
		if scene.parts[2].hp>0:
			for i in 2:
				var ring:=fposmod(clock*.94+.5*i,1)
				_ripple(c,throat,6+27*ring,(1-ring)*.89,SURF,.81)
		else: _cracked(c,throat,2)
		if r.phase=="choice":
			var mark: int=scene.part
			_focus(c,anchor(mark)+off,34+6*flash if mark!=1 else 48+5*flash,ORANGE if scene.charging else SURF)
	if hit:
		var age:=clampf((t-c.IMPACT)/(1-c.IMPACT),0,1)
		if r.event.has("broken_part"):
			_break(c,r.event.broken_part,age)
		elif scene.stage!=r.before.stage:
			_depth(c,hub,age)
	return throat if cast and r.event.has("ep_drain") else hub


static func strike(c, source: Vector2, target: Vector2, t: float) -> void:
	var e: Dictionary=c.runner.event
	var after:=clampf((t-c.IMPACT)/(1-c.IMPACT),0,1)
	if e.get("vortex",false):
		var center:=source.lerp(target,smoothstep(.04,c.IMPACT,t))
		var width: float=90+104*sin(PI*t)
		for i in 7:
			var draw:=PackedVector2Array()
			for j in 20:
				var u:=float(j)/19
				var a:=t*19+TAU*i/7-2.3*u
				var xy:=Vector2(cos(a),.59*sin(a))*width*(.22+.78*u)
				draw.append((center+xy+Vector2.DOWN*(.47-u)*150).round())
			var alpha: float=sin(PI*t)
			c.draw_polyline(draw,Color(DEEP,.29*alpha),15)
			c.draw_polyline(draw,Color(SURF,.75*alpha),6)
			c.draw_polyline(draw,Color(FOAM,.97*alpha),2)
		if after>0: _ripple(c,target,215*sqrt(after),1-after,SURF,.78)
	elif e.has("ep_drain"):
		if after<=0:
			_ripple(c,source,78*sin(PI*t),.8,SURF,.87)
		elif e.ep_drain>0:
			var pulse:=sin(after*PI)
			for i in 10:
				var u:=clampf(after*1.45-i*.048,0,1)
				var at:=target.lerp(source,u)+Vector2.UP*143*sin(PI*u)*(.35+i*.06)
				c.draw_circle(at,10*pulse,Color(ORANGE,.39))
				c.diamond(at,5*pulse,FOAM)
			c.caption("吸取 %d EP"%e.ep_drain,Vector2(286,388-after*31),22,Color(ORANGE,pulse),c.heavy,4,INK)
	elif not e.get("physical",false):
		_ripple(c,source,140*sin(PI*t),.82,SURF,.95)


static func announcement(c, e: Dictionary) -> void:
	var title:=""
	var edge:=SURF
	if e.has("broken_part"):
		title="涡轮破裂" if e.broken_part==1 else "鸣囊破裂"
		title+="  ·  "+("旋涡中断" if e.get("interrupted",false) else ("护流解除" if e.broken_part==1 else "吸能停止"))
		edge=ORANGE
	elif c.state.stage!=c.runner.before.stage:
		title="二阶段  ·  巨鲸潜入深层"
	if title.is_empty(): return
	var p:=smoothstep(c.IMPACT,c.IMPACT+.12,c.runner.progress)
	var center:=Vector2(640,291+8*(1-p))
	c.panel(Rect2(center-Vector2(160,27),Vector2(320,54)),INK,edge,false)
	c.caption(title,center,21,FOAM)

