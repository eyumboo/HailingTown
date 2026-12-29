extends RefCounted
## 《亮起的站台》　17 秒。核心区与雾礁岛之间只让电流和来电穿过。
const Ink := preload("res://art/story/deer/rail_ink.gd")
const HALL := preload("res://art/reactor/hall.png")
const STAG := preload("res://art/reactor/stag.png")
const TIE := Vector2(1046,324)
const TICKET := TIE+Vector2(0,9)
const CHAISE := Vector2(931,455)
const MOUNTAIN := Vector2(946.8,253.6)
const WIRE := Color("fff69b")
const SKY := Color("82f9ff")
const MID := Vector2(640,360)
const BOARD_SCALE := .64
const TICKET_LENGTH := 79.
const SEAM := [Vector2(0,387),Vector2(432,385),Vector2(461,281),Vector2(518,296),
	Vector2(538,330),Vector2(605,297),Vector2(641,267),Vector2(642,320),
	Vector2(683,344),Vector2(730,308),Vector2(812,282),Vector2(897,274),
	Vector2(934,296),Vector2(936,376),Vector2(1536,382)]
var ink := Ink.new()


func _init() -> void:
	# 进入演出时一次备齐，避免贴票或收哨的第一帧再去解码图集。
	for key in ["isle/look","isle/platform","isle/station","deer/platform","deer/mice","deer/paws","deer/keeper"]:
		ink.tex(key)


func draw(c, t: float, hero: String) -> void:
	t = clampf(t,0.,17.)
	ink.view(c)
	if t<2.13: _core(c,t,hero)
	elif t<3.6: _wire(c,t)
	elif t<9.5: _platform(c,t)
	elif t<11.57: _route(c,t)
	elif t<12.4: _call(c,t,hero)
	else: _wait(c,t)
	ink.finish(c,t,smoothstep(3.9,5.77,t))


func _stag_part(c, shape: PackedVector2Array, pose: Transform2D, tint: Color) -> void:
	var uv := PackedVector2Array()
	for v in shape: uv.append(v/Vector2(1536,1024))
	c.draw_polygon(pose*shape,PackedColorArray([tint]),uv,STAG)


func _pivot(p: Vector2, a: float) -> Transform2D:
	return Transform2D(a,p-p.rotated(a))


func _stag(c, t: float) -> Vector2:
	var settle := smoothstep(.08,1.43,t)
	var bow := settle*.066+.012*sin(t*2)
	var base := Transform2D(-bow,Vector2(.538,.538),0.,Vector2(778,580))
	base.origin -= base.basis_xform(Vector2(928,993))
	var left := base*_pivot(Vector2(552,306),.132*settle)
	var right := base*_pivot(Vector2(680,305),-.081*settle)
	ink.shadow(c,Vector2(763,578),411)
	var shade := Color.WHITE.lerp(Color("d3d5f6"),smoothstep(1.3,2.,t))
	var far := PackedVector2Array(SEAM.slice(0,7))
	far.append_array(PackedVector2Array([Vector2(641,0),Vector2.ZERO]))
	_stag_part(c,far,left,shade)
	var near := PackedVector2Array(SEAM.slice(6))
	near.append_array(PackedVector2Array([Vector2(1536,0),Vector2(641,0)]))
	_stag_part(c,near,right,shade)
	var body := PackedVector2Array(SEAM)
	body.append_array(PackedVector2Array([Vector2(1536,1024),Vector2(0,1024)]))
	_stag_part(c,body,base,shade)
	for pin: Vector2 in [Vector2(555,302),Vector2(677,308)]:
		ink.glow(c,base*pin,66,Color("ffad29",.56-.27*settle))
	return left*Vector2(102,204)


func _arc(c, start: Vector2, end: Vector2, t: float, power: float) -> void:
	if power<.01: return
	var normal := (end-start).normalized().orthogonal()
	var line := PackedVector2Array()
	for i in 20:
		var d := i/19.
		var y := sin(floorf(t*25)*31+i*9.3)*sin(d*PI)*17.
		var p := start.lerp(end,d)+normal*y
		line.append((p*.5).round()*2.)
		if i in [4,9,13]:
			c.draw_line(p,p+normal*2*y,Color(WIRE,.74*power),2.)
	c.draw_polyline(line,Color("ff912d",.44*power),14.)
	c.draw_polyline(line,Color(WIRE,power),6.)
	c.draw_polyline(line,Color(Color.WHITE,power),2.)


func _core(c, t: float, who: String) -> void:
	var fly := smoothstep(1.54,2.2,t)
	var focus := MID.lerp(Vector2(211,181),fly)
	ink.view(c,focus,1.+.029*t+fly*2.42)
	c.draw_texture_rect(HALL,Ink.VIEW,false)
	var contact := Vector2(197,198)
	c.draw_line(Vector2(-100,143),contact,Ink.INK,17.)
	c.draw_line(Vector2(-100,138),contact-Vector2(0,5),Ink.BRASS,3.)
	for i in 4:
		var p := contact-Vector2(i*12,i*3)
		c.draw_rect(Rect2(p-Vector2(6,21),Vector2(11,42)),Ink.INK)
		c.draw_rect(Rect2(p-Vector2(5,17),Vector2(8,33)),Color("6997b2"))
		c.draw_rect(Rect2(p-Vector2(5,16),Vector2(7,7)),SKY)
	var tip := _stag(c,t)
	var step := smoothstep(.25,.91,t)
	var foot := Vector2(258-59*step,553+5*step)
	ink.shadow(c,foot,105)
	ink.hero(c,who,1 if t<.32 else (0 if t<.72 else 2),foot,243-16*sin(step*PI),.029*sin(step*PI))
	var strike := smoothstep(.82,1.2,t)
	var spark := ink.pulse(t,1.23,.41)
	_arc(c,tip,tip.lerp(contact,strike),t,spark)
	ink.glint(c,tip,12+sin(t*20)*3+spark*12)
	ink.glint(c,contact,ink.pulse(t,1.25,.23)*52.)
	ink.glow(c,contact,241,Color(WIRE,.57*ink.pulse(t,1.28,.46)))
	if t>1.18:
		var energy := smoothstep(1.19,2.19,t)
		var p := contact.lerp(Vector2(-100,143),energy)
		c.draw_line(p,contact,Color(WIRE,.96),6.)
		ink.glint(c,p,33.)
		c.draw_rect(Ink.VIEW,Color("ffe0a0",.2*ink.pulse(t,1.23,.077)))


func _wire(c, t: float) -> void:
	# 跟拍穿过电杆和雨中的远山，最后一次闪光切到站台开关。
	var u := (t-2.13)/1.47
	var texture := ink.tex("deer/platform")
	c.draw_texture_rect_region(texture,Ink.VIEW,Rect2(984.+u*68.,144,499,379),Color("889fd0"))
	ink.glow(c,Vector2(220,170),410,Color("55d7ff",.32))
	for i in 4:
		var x := 1550.+i*718.-u*2960.
		c.draw_rect(Rect2(x-12,160,25,740),Ink.INK)
		c.draw_rect(Rect2(x-78,189,156,17),Ink.INK)
		for j in 3:
			c.draw_rect(Rect2(x-55+51*j,170,11,27),Ink.BRASS)
	for i in 3:
		var a := Vector2(-3,174+75*i)
		var b := Vector2(1284,332+83*i)
		c.draw_line(a,b,Color("0c1c3c"),10)
		if i==1:
			var p := a.lerp(b,.15+.75*u)
			c.draw_line(a,p,Color("ffbc3f"),5)
			_arc(c,p-Vector2(222,29),p,t,1.)
			ink.glint(c,p,36.+7.*sin(44.*t))
			ink.glow(c,p,203,Color(WIRE,.69),.55)
	for i in 17:
		var p := Vector2(fposmod(173*i-3580.*u,1450.),122.+i*32.)
		c.draw_line(p,p+Vector2(105,11),Color("94ecff",.26),2.+i%3)
	c.draw_rect(Ink.VIEW,Color(WIRE,.57*smoothstep(3.44,3.63,t)))


func _board(c) -> void:
	# 接《一张叶子票》末镜，从另一侧看同一座双脚铜架。
	for x in [821,1068]:
		var p := Vector2(x,371)
		var foot := Vector2(x,568)
		c.draw_line(p,foot,Ink.INK,23.)
		c.draw_line(p,foot,Color("305358"),16.)
		c.draw_line(p-Vector2(4,0),foot-Vector2(4,0),Color("7a8d80"),3.)
		c.draw_rect(Rect2(foot-Vector2(26,6),Vector2(52,13)),Ink.INK)
		c.draw_rect(Rect2(foot-Vector2(18,10),Vector2(36,6)),Ink.BRASS)
	ink.sprite(c,"isle/station",Ink.BOARD,Ink.SLOT,TIE,BOARD_SCALE)
	var pose := ink.ticket_pose(TICKET,TICKET_LENGTH,PI*.5)
	for h: Vector2 in Ink.HOLES: ink.peg(c,pose*h,2.2)


func _base(c, t: float) -> void:
	var lit := smoothstep(4.44,5.64,t)
	c.draw_set_transform_matrix(ink.camera*Transform2D(0,Vector2(-1,1),0,Vector2(1280,0)))
	c.draw_texture_rect(ink.tex("isle/platform"),Ink.VIEW,false,Color("6473a0").lerp(Color("fcd0ac"),lit))
	ink.restore(c)
	c.draw_rect(Ink.VIEW,Color("141136",.1))
	_board(c)
	for i in 4:
		var x: float = [180.,474.,734.,1134.][i]
		ink.lamp(c,Vector2(x,151 if i!=3 else 83),140. if i!=3 else 124.,t,4.6+.247*i)
	ink.chest(c,Vector2(244,436),239.)
	ink.chest(c,Vector2(708,505),137.)
	ink.chest(c,CHAISE,235.)


func _switch(c, t: float) -> void:
	var p := Vector2(415,270)
	var start := smoothstep(3.79,3.9,t)
	c.draw_line(p-Vector2(0,270),p,Ink.INK,13.)
	var panel := Rect2(p-Vector2(54,76),Vector2(108,152))
	c.draw_rect(panel.grow(4),Ink.INK)
	c.draw_set_transform_matrix(ink.camera*Transform2D(PI*.5,p))
	c.draw_texture_rect_region(ink.tex("isle/station"),Rect2(-81,-54,162,108),Rect2(399,1052,145,99))
	ink.restore(c)
	for i in 4:
		c.draw_line(p+Vector2(8,25+4*i),p+Vector2(29,25+4*i),Color("081d27"),2)
		c.draw_line(p+Vector2(8,26+4*i),p+Vector2(29,26+4*i),Color("4a6958"),1)
	for x in [-35,35]:
		for y in [-52,52]: ink.peg(c,p+Vector2(x,y),4)
	var q := p+Vector2(-22,-30)
	var bolt := p+Vector2(-22,29)
	var hi := bolt.lerp(q,start)
	var lever := bolt+Vector2(0,-59).rotated((1.-start)*1.1)
	c.draw_line(q,p-Vector2(22,63),Ink.AMBER,6.)
	c.draw_line(bolt,lever,Ink.INK,14)
	c.draw_line(bolt,lever,Ink.AMBER,7)
	ink.peg(c,bolt,10)
	c.draw_circle(lever,11,Color("c13425"))
	c.draw_circle(lever-Vector2(2,3),5,Color("ff9955"))
	ink.glint(c,hi,ink.pulse(t,3.91,.16)*21.)
	c.draw_circle(p+Vector2(22,-24),9,Color("344863").lerp(SKY,start))
	ink.glow(c,p+Vector2(22,-24),48,Color(SKY,.61*start))


func _platform(c, t: float) -> void:
	var pull := smoothstep(4.04,4.78,t)
	var follow := smoothstep(5.61,7.17,t)
	var close := smoothstep(7.15,8.21,t)
	var retreat := smoothstep(8.56,9.52,t)
	var center := Vector2(419,266).lerp(Vector2(425,316),pull)
	center = center.lerp(Vector2(895,366),follow).lerp(Vector2(1016,337),close)
	center = center.lerp(Vector2(947,318),retreat)
	var zoom := lerpf(3.95,1.54,pull)+follow*.17+close*2.33-retreat*2.05
	ink.view(c,center,zoom)
	_base(c,t)
	_switch(c,t)
	if t<5.75:
		# 玻璃内先是垂着耳朵的自己，灯亮后比本尊慢半拍消散。
		var gloom := t<4.97
		var opacity := .47*(1.-smoothstep(5.09,5.7,t))
		ink.mouse(c,6 if gloom else 0,Vector2(272,355),119,false,0.,Color(.52,.84,1,opacity))
		var glimmer := Vector2(90+243.*smoothstep(4.56,5.15,t),218)
		c.draw_line(glimmer,glimmer-Vector2(67,-133),Color(.87,1,1,.17*ink.pulse(t,4.9,.36)),8.)
	if t<7.01:
		var feet := Vector2(216,436)
		var id := 6 if t<4.9 else 0
		var tilt := -.048*sin(t*3)
		var h := 143.
		if t>5.18:
			var turn := smoothstep(5.18,5.65,t)
			feet += Vector2(turn*70.,-sin(turn*PI)*53.)
			if turn<.94: id = 7
		if t>=5.65:
			var u := clampf((t-5.65)/1.36,0.,1.)
			var hops := u*3.
			var jump := absf(sin(hops*PI))
			var ground := lerpf(436.,558.,minf(1.,hops))-53.*maxf(0.,hops-2.)
			feet = Vector2(286+422*u,ground-jump*82)
			ink.shadow(c,Vector2(feet.x,ground),90.-22.*jump)
			id = 1 if jump>.19 else 6
			h = 127. if id==1 else 137.
			tilt = -.14*sin(hops*TAU)
		var p := ink.mouse(c,id,feet,h,t<5.18,tilt)
		ink.leaf(c,p,84,false,.67+.14*sin(t*10.))
	else:
		_press(c,t)


func _press(c, t: float) -> void:
	var leap := smoothstep(7.01,7.54,t)
	var press := smoothstep(7.49,7.8,t)
	var land := smoothstep(8.24,8.87,t)
	var feet := Vector2(708,505).lerp(Vector2(920,455),leap)
	feet += Vector2(26*press-31*land,-110.*sin(PI*leap)-7*ink.pulse(t,7.84,.17))
	ink.shadow(c,Vector2(feet.x,455),92.-46.*sin(PI*leap))
	var id := 1 if leap<.83 else (2 if t<8.51 else 0)
	var h := 143. if id!=2 else 194.
	var tilt := -.19*sin(PI*leap)+.047*ink.pulse(t,7.83,.15)
	var tip: Vector2 = Ink.CONTACT[id]-Ink.FEET[id]
	var paw: Vector2 = feet+tip.rotated(tilt)*(h/Ink.CLIPS[id].size.y)
	var at := (paw+Vector2(7,4)).lerp(TICKET,press)
	var angle := lerpf(.63,PI*.5,press)
	if id!=2: ink.mouse(c,id,feet,h,false,tilt)
	if t>=7.8: _fixed_ticket(c,t)
	else:
		ink.leaf(c,at+Vector2(2,3),TICKET_LENGTH,false,angle,Color(Ink.INK,.54))
		ink.leaf(c,at,TICKET_LENGTH,false,angle)
	if id==2:
		# 起跳时用嘴衔票，踮起脚以后用两爪按住票面。
		ink.mouse(c,id,feet,h,false,tilt)


func _fixed_ticket(c, t: float) -> void:
	ink.leaf(c,TICKET+Vector2(1.5,2.),TICKET_LENGTH,false,PI*.5,Color(Ink.INK,.77))
	ink.leaf(c,TICKET,TICKET_LENGTH,false,PI*.5)
	var pose := ink.ticket_pose(TICKET,TICKET_LENGTH,PI*.5)
	for i in 2:
		var peg: Vector2 = pose*Ink.HOLES[i]
		ink.peg(c,peg,2.2)
		ink.glint(c,peg,ink.pulse(t,7.84+i*.14,.22)*9.)


func _route(c, t: float) -> void:
	var a := TIE+Vector2(-31,0)
	var joint := Vector2(976,324)
	var b := MOUNTAIN+Vector2(26,15)
	var reach := smoothstep(9.58,10.88,t)
	var focus := a.lerp(joint,minf(1.,2.*reach)).lerp(b,maxf(0.,2.*reach-1.))
	var reveal := smoothstep(10.69,11.57,t)
	ink.view(c,focus.lerp(MOUNTAIN,reveal),5.46+2.72*reveal)
	_base(c,t)
	_fixed_ticket(c,t)
	for offset in [-2.1,2.1]:
		c.draw_line(a+Vector2(0,offset),joint+Vector2(-offset,offset),Ink.BRASS,1.7)
		c.draw_line(joint+Vector2(-offset,offset),b-Vector2(offset,0),Ink.BRASS,1.7)
	for i in 7:
		var p := a.lerp(joint,i/7.)
		var q := joint.lerp(b,i/7.)
		c.draw_line(p-Vector2(0,3.6),p+Vector2(0,3.6),Ink.AMBER,1.)
		c.draw_line(q-Vector2(3.6,0),q+Vector2(3.6,0),Ink.AMBER,1.)
	ink.glint(c,focus,4.5*(1.-reveal))
	ink.glow(c,MOUNTAIN,49,Color(Ink.AMBER,.43*reveal))
	ink.glint(c,MOUNTAIN-Vector2(6,10),ink.pulse(t,11.23,.31)*6.1)


func _call(c, t: float, who: String) -> void:
	ink.view(c,Vector2(513,320),1.34)
	c.draw_texture_rect(HALL,Ink.VIEW,false,Color("979acd"))
	_stag(c,1.6)
	var p := Vector2(364,588)
	ink.hero(c,who,2,p,419,.018*sin(t*9.))
	var ear := p+Vector2(78,-273)+Vector2(0,-16*smoothstep(11.57,11.86,t))
	c.draw_rect(Rect2(ear-Vector2(14,22),Vector2(27,48)),Ink.INK)
	c.draw_rect(Rect2(ear-Vector2(10,18),Vector2(19,26)),SKY)
	ink.glow(c,ear,67,Color(SKY,.3))
	for i in 3:
		var r := fposmod(t*1.51+i*.33,1.)
		c.draw_arc(ear,21+46*r,-1.,.2,16,Color(SKY,1.-r),3.)


func _wait(c, t: float) -> void:
	var join := smoothstep(13.06,14.61,t)
	var together := smoothstep(14.59,16.68,t)
	ink.view(c,Vector2(719+69*join,410+31*together),1.43+.29*together)
	_base(c,t)
	_fixed_ticket(c,t)
	var p := Vector2(541+132*join,575)
	var pose := 1 if t<12.8 else 2
	if t>=13.11: pose = 3
	if t>=14.6: pose = 4 if sin((t-14.6)*5.5)>.0 else 5
	var walking := sin(join*PI)*sin(6*PI*join)
	p += Vector2(-104*sin(join*PI),-absf(walking)*9)
	ink.shadow(c,p,139)
	ink.keeper(c,pose,p,363. if pose<3 else (315. if pose==3 else 326.),.022*walking)
	if pose==3:
		ink.glow(c,p-Vector2(37,2),55,Color("ebb079",.23*absf(walking)),.19)
	var sway := sin((t-14.6)*5.5)
	var mouse := Vector2(911,456)
	ink.shadow(c,mouse,99)
	if t<13.16:
		ink.mouse(c,6,mouse,147,true,.025)
	else:
		var hop := ink.pulse(t,13.39,.23)
		# 重心绕抱珠的双爪摆动，脚底和靴子一前一后荡起。
		var angle := .137*together*sway
		var swing := Vector2(-7*together*sway,hop*38+6*absf(sway))
		ink.mouse(c,7 if hop>.03 else 0,mouse-swing,160,true,angle)
