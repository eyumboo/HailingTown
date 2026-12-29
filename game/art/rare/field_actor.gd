extends "fx/theatre.gd"
## 实战的镜头和命中都服从对战快照。展览馆的骨架、动作与现场道具复用，
## 练习靶、固定段数、默认目标、默认方位不带入实战。
const Catalog := preload("catalog.gd")
const INTRO_SECONDS := 1.5
const FIELD_SCALE := 1280.0 / 960.0
var to_stage: Transform2D
var to_field: Transform2D
var connected := false


static func appearance(unit: Dictionary) -> Dictionary:
	if not unit.get("rare",false): return {}
	return Catalog.get_form(unit.id,unit.get("stage",0))


static func facing(form: Dictionary, side: int) -> bool:
	return form.left == (side == 0)


static func dimensions(form: Dictionary) -> Vector2:
	var dim: Vector2 = form.rare.get_size()
	var ratio: float = 1.0 if form.count==1 else float(form.stage)/(form.count-1)
	var limit := Vector2(286,228) * lerpf(.85,1.,ratio)
	return (dim*minf(limit.x/dim.x,limit.y/dim.y)).round()


static func portrait(form: Dictionary) -> Rect2:
	var dim: Vector2 = form.rare.get_size()
	var len := roundf(minf(dim.x,dim.y)*(.64 if form.stage==0 else .50))
	var half := Vector2.ONE*len*.5
	var center: Vector2 = (dim*form.eye).clamp(half,dim-half)
	return Rect2((center-half).round(),Vector2.ONE*len)


func _match_hits(evt: Dictionary) -> void:
	hits = clampi(evt.get("hits",hits),1,8)
	connected = support or evt.get("damage",0)>0
	shock = 0.
	if connected:
		for i in hits: shock = maxf(shock,pulse(beat(i)-.014,beat(i),beat(i)+.095,p))


func prepare(form: Dictionary, unit_side: int, evt: Dictionary, progress: float,
		real_progress: float, seconds: float, detailed: bool) -> void:
	var mode := "idle"
	var age := fposmod((seconds+unit_side*.71)/3.2,1.)
	if not evt.is_empty():
		if unit_side==evt.side:
			if evt.get("ultimate",false):
				mode = "ultimate"
				age = real_progress
			elif evt.kind=="attack":
				mode = "signature" if evt.get("signature",false) else "attack"
				age = progress
			elif evt.kind in ["switch","relay"]:
				mode = "move"
				age = progress
		elif evt.kind=="attack" and evt.damage>0 and progress>=.42 and (not evt.ko or progress<.74):
			mode = "hurt"
			age = progress
	setup(form,mode,age)
	# 对战层负责移位、淡入和镜头。取消试映的全屏平移和推镜。
	cut = 0.
	if skill:
		_match_hits(evt)
		if not detailed: energy = 0.
	bind(form)
	# 坐标恒为面向右的 960×540，右方所有关节和弹道只镜像一次。
	to_field = Transform2D(0,Vector2(-FIELD_SCALE if unit_side else FIELD_SCALE,FIELD_SCALE),
		0,Vector2(1280 if unit_side else 0,0))
	to_stage = to_field.affine_inverse()


func bob() -> float:
	if act=="move": return minf(39.,maxf(0,foot.y-body.y-body_size.y*.5)*.55)
	return (9.+5.*sin(step) if sky else (1.-cos(step))*2.)


func paint_body(c: Control, camera: Transform2D, box: Rect2, tint: Color) -> void:
	if tint.a<.003: return
	item = c.get_canvas_item()
	var center := to_stage * box.get_center()
	var size_px := box.size / FIELD_SCALE
	var zoom := size_px.x / body_size.x
	for j in sprite.size():
		sprite[j] = center + (sprite[j]-body)*zoom
	body = center
	body_size = size_px
	foot = center+Vector2(0,size_px.y*.5)
	face_pos = attach(sight())
	source = attach(Vector2(.79,clampf(eye.y+.06,.33,.62)))
	c.draw_set_transform_matrix(camera * to_field)
	if energy>.001:
		if grade=="EX": grand(false)
		elif grade=="S": special(false)
		else: standard()
	image(atlas,sprite,coords,grid,tint)
	if tint.a>.85 and act in ["idle","move"]:
		for i in 4:
			var t := fposmod(p*2.+i*.777,1.)
			var offset := Vector2((.43+.10*sin(i+tick))*(1 if i%2 else -1),.51-t*.84)
			var r := (3.+i)*sin(PI*t)
			glint(body+offset*size_px,r,Color(bright,sin(PI*t)*.9),tick+i)
	flush()
	c.draw_set_transform_matrix(camera)


func cast(c: Control, camera: Transform2D, aim: Vector2) -> void:
	if not skill: return
	target = to_stage * aim
	point = body if support else target
	c.draw_set_transform_matrix(camera * to_field)
	if connected:
		if energy>.001:
			if grade=="EX": grand(true)
			elif grade=="S": special(true)
		exchange()
	elif p<hit:
		# 格挡、闪避不产生虚构的命中或后续弹道。
		motes()
		for j in hits: projectile(j)
	flush()
	c.draw_set_transform_matrix(camera)


func cutin(c, form: Dictionary, evt: Dictionary, progress: float) -> void:
	# 终极演出的首段保留原设计的眼部特写，施法后在真实战场命中。
	setup(form,"ultimate",progress)
	_match_hits(evt)
	if not bind(form): return
	mount(c,Rect2(0,0,1280,720))
	if evt.side:
		c.draw_set_transform(Vector2(1280,0),0,Vector2(-scale,scale))
	scenery()
	match grade:
		"A": standard()
		"S": special(false)
		"EX": grand(false)
	actor()
	motes()
	foreground()
	finish()
	c.caption(form.title+"   ·   "+evt.name,Vector2(640,641),33,bright,c.title_face,8,INK)


func reveal(c, form: Dictionary, elapsed: float, ability := "", side := 0) -> void:
	var found := ability.is_empty()
	var enter := smoothstep(0.,.22,elapsed)
	var leave := smoothstep(.79,1.,elapsed)
	var vis := enter-leave
	if vis<.003: return
	setup(form,"idle",elapsed*.6)
	if not bind(form): return
	item = c.get_canvas_item()
	# 主体与字卡相向入场。相遇时野生个体在右，专属演出由施法方向决定。
	var right: bool = found or side==1
	var dir := -1. if right else 1.
	# 专属面板夹在觉醒条下方和道具栏上方，保留两边操作提示。
	var y := 270. if found else 241.
	var h := (195. if found else 92.)*vis
	var pivot := Vector2(270.-91.*(1.-vis),y)
	var base := Transform2D(0.,Vector2(dir,1.)*FIELD_SCALE,0.,Vector2(1280 if right else 0,0))
	c.draw_set_transform_matrix(base)
	if found: rect(0,0,960,540,Color(INK,.60*vis))
	rect(0,y-h-6,960,2.,Color(second,vis))
	rect(0,y-h,960,h*2.,Color(dark,.99*vis))
	rect(0,y+h+4,960,2.,Color(second,vis))
	if vis>.06:
		for i in 24:
			var u := fposmod(i*.774+elapsed*.63,1.)
			var a := Vector2(960.-u*960.,y+h*.89*sin(i*7.23))
			spike(a,a+Vector2(126.+i*3.,-9.),2.+i%6,Color(hot,.24*vis*sin(PI*u)))
		var radius := h*.82
		glow(pivot,radius*1.5,Color(second,vis*.72))
		for i in 16:
			var angle := TAU*i/16.+tick*.36
			var distant := pivot+v(angle,h*.94)
			ring(pivot,radius,2.,Color(second,.68*vis),1.,angle,.267,7)
			spike(distant,pivot+v(angle,h*.62),7.,Color(hot,.39*vis))
			if i%3==0: glint(distant,9.*vis,Color(bright,vis),angle)
		var k := minf((421. if found else 322.)/body_size.x,1.80*h/body_size.y)
		k *= 1.+.036*sin(PI*elapsed)
		var anchor := pivot+Vector2(0.,vis*6.*sin(tick))
		for i in sprite.size():
			sprite[i] = anchor+(sprite[i]-body)*k
		image(atlas,sprite,coords,grid,Color(Color.WHITE,vis))
		var bar := 38. * vis
		quad(Vector2(484,y-bar),Vector2(913,y-bar),Vector2(887,y+bar),Vector2(458,y+bar),Color(INK,vis))
		for i in [-1,1]:
			var begin := Vector2(684.+i*129.,y)
			line(begin,begin+Vector2(i*63.,0.),1.5,Color(second,vis))
			glint(begin,8.,Color(PEARL,vis),tick)
	finish()
	var mid := Vector2((960.-684. if right else 684.)*FIELD_SCALE,y*FIELD_SCALE)
	var small: String = "珍 稀 形 态" if found else form.name+"  ·  "+form.title
	c.caption(small,mid-Vector2(0,92),27,Color(bright,vis))
	c.caption(form.title if found else ability,mid,53,Color(PEARL,vis),c.title_face)
	if found:
		c.caption(form.name,mid+Vector2(0,99),36,Color(ICE,vis))
		c.caption("空格   跳过",Vector2(1150,655),18,Color(PEARL,vis))
