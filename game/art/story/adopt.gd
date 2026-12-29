extends RefCounted
## 《同一页上的脚印》 · 18 s。全部取样只依赖绝对秒数，卡片、回退和重播共用。
## 音效、字幕与播放状态交给 story_screen。摄像机在退出 draw 前还原。
const Art = preload("res://art/life/sprites.gd")
const LAB = preload("res://art/alcove/lab.png")
const HEROES = [preload("res://art/a1.png"),preload("res://art/c2.png")]
const FILES := ["host","family","friends","home","desk","sun","page","prints","touch"]
const DIR := "res://art/story/adopt/"
const VIEW := Rect2(0,0,1280,720)
const FIRST := 7.8
const SECOND := 11.3
const SHELL := 9.94
const CREAM := Color("fff4bc")
const BLACK := Color("261025")
const PAPER := Rect2(37,1,1600,906)
const INK := [Rect2(73,76,714,754),Rect2(963,58,752,790)]
const MARK := [Vector2(471,345),Vector2(803,340)]
const WEIGHT := Vector2(1052,148)
# 图集以像素实测包络取区。跃起帧按离地后的重心重新定位。
const RESEARCHER := [Rect2(149,14,412,695),Rect2(732,5,706,698),Rect2(1611,2,427,692)]
const LEAD := [
	Rect2(141,15,292,487),Rect2(572,25,392,473),Rect2(1078,45,406,452),
	Rect2(114,521,291,492),Rect2(555,532,412,481),Rect2(1067,555,435,458)]
const PARTNERS := [
	Rect2(34,57,413,391),Rect2(525,39,460,409),Rect2(1037,92,471,353),
	Rect2(59,579,395,372),Rect2(490,571,481,372),Rect2(1048,568,447,394)]
const REUNION := [
	Rect2(41,40,420,435),Rect2(511,36,518,386),Rect2(1070,63,380,396),
	Rect2(76,584,366,381),Rect2(473,551,520,394),Rect2(1099,573,397,392)]
const HANDS := [
	Rect2(133,7,294,479),Rect2(623,7,277,486),Rect2(1074,106,370,302),
	Rect2(124,523,303,466),Rect2(614,523,287,470),Rect2(1063,519,439,482)]
var _tex: Dictionary[String,Texture2D] = {}
var _cam := Transform2D.IDENTITY
var _light: GradientTexture2D
var _shade: GradientTexture2D


func _init() -> void:
	for name: String in FILES: _tex[name]=Art._sheet(DIR+name+".png")
	_light=_gradient([1.,.52,.13,0.],[0.,.29,.64,1.])
	_shade=_gradient([0.,0.,.09,.36],[0.,.42,.72,1.],true)


func _gradient(opacity: Array, offsets: Array, edges:=false) -> GradientTexture2D:
	var tex:=GradientTexture2D.new()
	var gradient:=Gradient.new()
	var values:=PackedColorArray()
	for a: float in opacity: values.append(Color(1.,1.,1.,a))
	gradient.colors=values
	gradient.offsets=PackedFloat32Array(offsets)
	tex.gradient=gradient
	tex.width=256
	tex.height=256
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(1.,1. if edges else .5)
	return tex


func draw(c, t: float, hero: String) -> void:
	t=clampf(t,0.,18.)
	var lead:=1 if hero=="c2" else 0
	if t<4.:
		_room(c,t,lead)
	elif t<7.2 or t>=14.:
		_answer(c,t,lead)
	else:
		_letter(c,t)
	_view(c,Transform2D.IDENTITY)
	c.draw_texture_rect(_shade,VIEW,false,Color("3d1729"))
	_dust(c,t)


func _view(c, camera: Transform2D) -> void:
	_cam=camera
	c.draw_set_transform_matrix(camera)


func _camera(focus: Vector2, scale: float) -> Transform2D:
	return Transform2D(0.,Vector2.ONE*scale,0.,VIEW.get_center()-focus*scale)


func _sprite(c, sheet: String, src: Rect2, p: Vector2, size: Vector2, pivot:=Vector2(.5,.5),
		angle:=0., tint:=Color.WHITE) -> void:
	c.draw_set_transform_matrix(_cam*Transform2D(angle,p))
	c.draw_texture_rect_region(_tex[sheet],Rect2(-pivot*size,size),src,tint)
	c.draw_set_transform_matrix(_cam)


func _h(src: Rect2, height: float) -> Vector2:
	return Vector2(src.size.aspect()*height,height)


func _window(t: float, a: float, b: float, d: float) -> float:
	return smoothstep(a,a+d,t)*(1.-smoothstep(b-d,b,t))


func _pulse(t: float, at: float, radius: float) -> float:
	return 1.-smoothstep(0.,radius,absf(t-at))


func _glow(c, p: Vector2, size: Vector2, tint: Color) -> void:
	c.draw_texture_rect(_light,Rect2(p-size*.5,size),false,tint)


func _star(c, p: Vector2, r: float, tint: Color) -> void:
	if r<.8: return
	p=p.round()
	_glow(c,p,Vector2.ONE*r*4.,Color(tint,tint.a*.5))
	c.draw_rect(Rect2(p-Vector2(1,r),Vector2(2,r*2)),tint)
	c.draw_rect(Rect2(p-Vector2(.76*r,1),Vector2(1.52*r,2)),tint)
	c.draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),Color.WHITE)


func _dust(c, t: float) -> void:
	var time:=minf(t,17.)
	var amount: float=.35 if t>=7.2 and t<14. else 1.
	for i in 42:
		var layer:=float(i%3+1)
		var age:=time*(.056+layer*.018)+.618034*i
		var p:=Vector2(fposmod(31+491*i+time*layer*4.+sin(age*6.)*21.,1280.),
			fposmod(277*i-56.*age+cos(age*4.)*9.,720.))
		var a:=amount*.62*pow(sin(age*PI),2.)
		if a>.06:
			c.draw_rect(Rect2(p.round(),Vector2.ONE*(layer+1.)),Color(CREAM,a))
			if i%9==0: _glow(c,p,Vector2.ONE*20,Color(CREAM,.32*a))


func _windows(c, t: float, reverse: bool) -> void:
	# 斜入射的窗格光、海面细闪与前景浮尘分层。
	var side: float=-1. if reverse else 1.
	for j in 2:
		var x:=float([270,984][j])+side*(18.*sin(t*.54)-28.)
		var d:=side*322.
		for i in 3:
			var u:=x+side*84*i
			var beam:=PackedVector2Array([Vector2(u,-2),Vector2(u+56,-2),Vector2(u+d+84,724),Vector2(u+d,724)])
			var col:=Color(CREAM,.055+.022*sin(t*1.3+i))
			c.draw_polygon(beam,PackedColorArray([col,col,Color(CREAM,0),Color(CREAM,0)]))
	var x0:=900. if reverse else 240.
	_glow(c,Vector2(x0+48*sin(t*.43),16),Vector2(1150,788),Color("ffdf8f",.26+.04*sin(t*2.1)))
	c.draw_rect(VIEW,Color("f59d43",.055))


func _room(c, t: float, lead: int) -> void:
	var arrival:=smoothstep(0.,1.06,t)
	var z:=smoothstep(-.4,4.4,t)
	_view(c,_camera(Vector2(758.+z*12.,345.-z*61.),1.06+.61*z))
	c.draw_texture(LAB,Vector2.ZERO,Color("fff0d9"))
	for pos in [Vector2(747,87),Vector2(831,69),Vector2(862,222),Vector2(575,262)]:
		_star(c,pos,6.*_pulse(t,fposmod(pos.x*.013,3.9),.34),CREAM)
	var lay:=smoothstep(.26,.88,t)
	var withdraw:=smoothstep(1.46,1.96,t)
	var pose:=0 if t<.64 else (1 if t<1.76 else 2)
	var frame: Rect2=RESEARCHER[pose]
	var factor:=.190
	var hand_y:=255.+lay*13.-withdraw*24.+sin(t*3.5)*1.4
	var origin:=Vector2(768.,hand_y)-Vector2(frame.size.x*.5,frame.size.y)*factor
	c.draw_texture_rect_region(_tex.host,Rect2(origin,frame.size*factor),frame)
	# 桌沿遮住腰身。再按图集的袖口与指尖切片把双手放回纸面前方。
	var worktop:=Rect2(690,243,150,43)
	c.draw_texture_rect_region(LAB,worktop,worktop,Color("fff0d9"))
	var leaf:=Vector2(768.,252.+lay*14.)
	var sheet_size:=Vector2(45.+107.*lay,26.+13.*lay)
	_sprite(c,"page",PAPER,leaf+Vector2(1,2),sheet_size,Vector2(.5,.5),0.,Color(BLACK,.32))
	_sprite(c,"page",PAPER,leaf,sheet_size)
	if pose<2:
		for hand: Rect2 in ([Rect2(263,540,217,164)] if pose==0 else [Rect2(735,547,169,156),Rect2(1272,547,167,156)]):
			var shift:=(hand.position-frame.position)*factor
			c.draw_texture_rect_region(_tex.host,Rect2(origin+shift,hand.size*factor),hand)
	_star(c,leaf+Vector2(-42.,-10.),_pulse(t,.84,.25)*7.,Color.WHITE)
	# 伙伴各自蹦上前。主角用原地图的朝上步态，在同一个脚底停稳。
	for i in 2:
		var side:=i*2-1
		var u:=smoothstep(.13+.18*i,1.54+.14*i,t)
		var jump:=absf(sin(u*3.*PI))
		var p:=Vector2(768+side*(155.-54.*u),492.-92.*u+4*i)
		var look:=smoothstep(2.5+.35*i,2.96+.35*i,t)
		_glow(c,p,Vector2(99,21),Color(BLACK,.46-jump*.16))
		var cut: Rect2=REUNION[i*3] if look<.55 else PARTNERS[i*3]
		var size:=_h(cut,73.+2.5*sin(t*4.+i)+3.*look)
		_sprite(c,"home" if look<.55 else "friends",cut,p-Vector2(0,jump*13.),size,Vector2(.5,.99),side*(.05*jump-.055*sin(look*PI)))
	var step:=int(floor(t*10.))%4 if arrival<1. else 0
	var feet:=Vector2(768,510.-90.*arrival)
	_glow(c,feet,Vector2(100,20),Color(BLACK,.46))
	var bob:=absf(sin(t*PI*5.))*2.5 if arrival<1. else sin(t*3.)*1.25
	c.draw_texture_rect_region(HEROES[lead],Rect2(feet-Vector2(55,106+bob),Vector2(110,110)),Rect2(48*step,144,48,48))
	_view(c,Transform2D.IDENTITY)
	_windows(c,t,false)


# 反打回到研究所的贝壳地毯。桌沿、跑跳的人物、后墙有各自的景深。
func _answer(c, t: float, lead: int) -> void:
	var final:=t>=14.
	var pull:=smoothstep(14.,15.34,t)
	var push:=smoothstep(4.5,7.25,t)
	var focus:=Vector2(640.-42.*push,360.)
	if final: focus=Vector2(640.,360.+9.*(1.-pull))
	var zoom: float=lerpf(1.064,1.,pull) if final else 1.+.10*push
	_view(c,_camera(focus,1.+(zoom-1.)*.32))
	c.draw_texture_rect(_tex.sun,VIEW.grow(26.),false,Color("ffe9d2"))
	var current:=minf(t,17.)
	for i in 12:
		var s:=fposmod(current*.53+i*.631,1.)
		var p:=Vector2(254.+(i%3)*307.+(i*79%161),114.+(i*37%34))
		c.draw_rect(Rect2(p,Vector2(3.+14.*s,1.8)),Color(CREAM,.78*sin(PI*s)))
	_view(c,_camera(focus,zoom))
	var squat:=smoothstep(4.08,4.86,t)
	var sway:=_pulse(t,14.98,.24)-_pulse(t,15.35,.29)
	var pose:=0 if t<4.56 else (2 if t>14.91 else 1)
	var body: Rect2=LEAD[lead*3+pose]
	var feet:=Vector2(640.+10.*sway,451.+9.*_pulse(t,4.57,.17)-17.*pull)
	var h:=382.-30.*squat-5.*pull-9.*_pulse(t,4.62,.18)-8.*_pulse(t,15.32,.21)
	var bend:=.044*sin(t*2.9)*_window(t,4.1,6.95,.38)+.046*sway
	var breath:=sin(4.3*t)*2.25
	var nod:=_pulse(t,4.92,.25)+_pulse(t,5.98,.21)+_pulse(t,16.1,.34)
	var center:=feet+Vector2(-10.*_pulse(t,5.47,.72),breath+4.*nod)
	_glow(c,feet,Vector2(440,62),Color(BLACK,.44))
	if pose==1:
		_offer(c,lead,body,center,h,bend,t)
	else:
		_sprite(c,"family",body,center,_h(body,h),Vector2(.5,.995),bend)
		if lead==1 and pose==2: _rim(c,body,center,h,bend)
	for i in 2:
		if final: _leap(c,i,t)
		else: _listen(c,i,t)
	_view(c,Transform2D.IDENTITY)
	_windows(c,t,true)
	# 转到纸面之前，前景先升入镜头。最后拉回，双印仍在字幕上沿之上。
	var edge: float=lerpf(450.,456.,pull) if final else 486.-28.*smoothstep(6.91,7.2,t)
	_table(c,edge,final,t)


func _rim(c, body: Rect2, center: Vector2, h: float, bend: float) -> void:
	# 女主低头时的镜框与笑眼同轴，随呼吸、歪头一起移动。
	var face:=_cam*Transform2D(bend,Vector2.ONE*h/body.size.y,0.,center)
	face=face*Transform2D(0.,-body.size*Vector2(.5,.995))
	c.draw_set_transform_matrix(face*Transform2D(-.33,Vector2(188,147)))
	var metal:=Color("52283a")
	c.draw_line(Vector2(-44,-5),Vector2(-54,-9),metal,3.)
	c.draw_line(Vector2(43,-6),Vector2(57,-9),metal,3.)
	c.draw_arc(Vector2(0,4),7.,-2.52,-.62,8,metal,2.5)
	for i in [-1,1]:
		var eye:=Vector2(i*24,0)
		c.draw_arc(eye,19.5,0.,TAU,24,metal,2.6)
		c.draw_arc(eye,19.5,.5,1.63,8,Color("975245"),1.7)
		c.draw_arc(eye,16.8,-2.76,-2.18,6,Color("fff1badf"),1.9)
	c.draw_set_transform_matrix(_cam)


func _offer(c, lead: int, body: Rect2, center: Vector2, h: float, angle: float, t: float) -> void:
	# 两个角色的袖口和马尾留白不同。以图集上的肘关节为轴，分别抬手，
	# 让主角的手停在自己身边，始终由伙伴完成按印。
	var local:=Transform2D(angle,Vector2.ONE*h/body.size.y,0.,center)
	local=local*Transform2D(0.,-body.position-body.size*Vector2(.5,.995))
	var base:=_cam*local
	var band:=Rect2(654,256,218,87) if not lead else Rect2(650,751,237,72)
	var x:=body.position.x
	var y:=band.position.y
	var left:=band.position.x
	var right:=band.end.x
	c.draw_set_transform_matrix(base)
	for part: Rect2 in [
			Rect2(x,body.position.y,body.size.x,y-body.position.y),band,
			Rect2(x,band.end.y,body.size.x,body.end.y-band.end.y)]:
		c.draw_texture_rect_region(_tex.family,part,part)
	for i in 2:
		var elbow:=Vector2(left if i==0 else right,band.get_center().y)
		var cuff:=13. if not lead else 7.
		var part:=Rect2(x,y,left-x+cuff,band.size.y) if not i else Rect2(right-cuff,y,body.end.x-right+cuff,band.size.y)
		var lift:=smoothstep(4.55+.065*i,4.94+.065*i,t)
		var offer:=.34*(1.-lift)-.11*_pulse(t,5.02+.07*i,.18)
		offer+=.076*sin(5.2*t+i*2.2)-.18*_pulse(t,6.48+.26*i,.35)
		if t>=14.: offer=-.28*smoothstep(14.22,14.88,t)
		var joint:=Transform2D((2*i-1)*offer,elbow)*Transform2D(0.,-elbow)
		c.draw_set_transform_matrix(base*joint)
		c.draw_texture_rect_region(_tex.family,part,part)
	c.draw_set_transform_matrix(_cam)


func _wave_tail(c, body: Vector2, h: float, angle: float, t: float) -> void:
	# 尾部绕尾根向外摆，给浪花獭一点等待和回应的时间。
	var cut: Rect2=PARTNERS[3]
	var base:=_cam*Transform2D(angle,Vector2.ONE*h/cut.size.y,0.,body)
	base=base*Transform2D(0.,-cut.position-cut.size*Vector2(.5,.99))
	var root:=Vector2(355,819)
	var wave:=.05+.046*sin(t*5.1)+.105*_pulse(t,6.46,.34)
	c.draw_set_transform_matrix(base*Transform2D(wave,root)*Transform2D(0.,-root))
	var tail:=Rect2(289,579,165,252)
	c.draw_texture_rect_region(_tex.friends,tail,tail)
	c.draw_set_transform_matrix(base)
	for part: Rect2 in [Rect2(59,579,230,234),Rect2(59,813,395,138)]:
		c.draw_texture_rect_region(_tex.friends,part,part)
	c.draw_set_transform_matrix(_cam)


func _listen(c, i: int, t: float) -> void:
	var side:=i*2-1
	var turn:=smoothstep(5.07+.22*i,5.61+.22*i,t)
	var ready:=smoothstep(6.03+.55*i,6.6+.54*i,t)
	var hop:=sin(PI*ready)
	var raise: bool=ready>.54 and i==0
	var frame:=i*3+int(raise)
	var cut: Rect2=PARTNERS[frame]
	var p:=Vector2(640.+side*(335.-26.*turn-36.*ready),446.+i*4.)
	var size: float=203.-6.*sin(PI*turn)-7.*_pulse(t,6.13+i*.55,.13)+10.*ready
	_glow(c,p,Vector2(291,42),Color(BLACK,.45-.15*hop))
	var angle:=side*(.083*sin(PI*turn)-.058*ready+.016*sin(t*5.1+i))
	var body:=p+Vector2(0,2.5*sin(5.*t+i)-16.*hop)
	if i==0:
		_sprite(c,"friends",cut,body,_h(cut,size),Vector2(.5,.99),angle)
		_sparks(c,body+Vector2(-36,-149),t,1.)
	else:
		_wave_tail(c,body,size,angle,t)
		_star(c,body+Vector2(-55,-88),_pulse(t,5.74,.37)*8.,CREAM)


func _leap(c, i: int, t: float) -> void:
	# 先蹬地，再走抛物线。第二个伙伴慢半步，落地后各有一次轻轻的回弹。
	var side:=2*i-1
	var start:=14.42+i*.33
	var u:=clampf((t-start)/.62,0.,1.)
	var spring:=4.*u*(1.-u)
	var squash:=_pulse(t,start-.09,.15)+_pulse(t,start+.65,.14)
	var settle:=_pulse(t,start+.87,.22)
	var curl:=smoothstep(start+.54,start+1.28,t)
	var p:=Vector2(640.+side*(305.-134.*u-31.*curl-11.*settle),447.-14.*curl)
	var air:=u>.06 and u<.91
	var takeoff:=u<=.06 and i==0
	var index:=i*3+(1 if air else 2)
	var cut: Rect2=PARTNERS[2] if takeoff else REUNION[index]
	var h:=190.+4.*i-10.*squash+6.*settle
	if air: h=161.
	if takeoff: h=156.-9.*squash
	var angle:=side*(.15*sin(TAU*u)+.095*curl-.07*settle)
	_glow(c,p,Vector2(240.-spring*36.,40.),Color(BLACK,.5-.25*spring))
	var body:=p+Vector2(0,1.9*sin(t*4.7+i)-spring*(97.+i*11.)-9.*settle)
	_sprite(c,"friends" if takeoff else "home",cut,body,_h(cut,h),Vector2(.5,.988),angle)
	if t<16.78 and i==0:
		_sparks(c,body+Vector2(-56,-153),t,1.-smoothstep(15.96,16.78,t))
	if i==1 and air:
		for j in 5:
			var r:=fposmod(j*.382+u,1.)
			var q:=body+Vector2(100+67*r,-98.+j*7.+48.*r*r)
			_drop(c,q,(1.-r)*6.)


func _table(c, edge: float, final: bool, t: float) -> void:
	var depth:=727.-edge
	c.draw_rect(Rect2(0,edge-5,1280,6),Color("6e3825"))
	c.draw_texture_rect_region(_tex.desk,Rect2(0,edge,1280,depth),Rect2(0,0,1672,depth*1.38))
	c.draw_rect(Rect2(0,edge,1280,3),Color("ffd886"))
	var width:=602.+(451.-edge)*2.+(122.*(1.-smoothstep(14.,15.34,t)) if final else 0.)
	var h:=width*.255
	var center:=Vector2(640,edge+14.+h*.5)
	# 近端略宽，保持原印迹在纸面的相对距离。
	var far:=width*.44
	var near:=width*.53
	var corners:=PackedVector2Array([center+Vector2(-far,-h*.5),center+Vector2(far,-h*.5),
		center+Vector2(near,h*.5),center+Vector2(-near,h*.5)])
	_paper_face(c,corners)
	if final:
		for i in 2:
			var at:=center+Vector2((i*2-1)*.165*width,-.017*h)
			_sprite(c,"prints",INK[i],at,Vector2(.174*width,.368*h),Vector2(.5,.5),.056*(1-i*2))
		_shell(c,center+Vector2(width*.395,-.34*h),width*.135,.29)
		_star(c,center+Vector2(width*.383,-.41*h),_pulse(t,14.45,.4)*8.,CREAM)
	_sprite(c,"touch",HANDS[5],center+Vector2(-width*.626,10),Vector2(96,136),Vector2(.5,.5),-1.17)


func _sparks(c,p: Vector2,t: float,strength: float) -> void:
	_glow(c,p,Vector2(153,136),Color("ff751e",strength*(.22+.065*sin(16.*t))))
	for i in 9:
		var u:=fposmod(t*(1.11+i*.01)+i*.61,1.)
		var q:=p+Vector2(-42.+i*8.+7.*sin(i*91.+u*5.),7.-54.*u)
		c.draw_rect(Rect2(q.round(),Vector2(3,5)),Color("ffab31",strength*sin(PI*u)))


# 正俯视手记。局部坐标固定在纸面，落点、笔迹、纸折与压角用同一套变换。
func _letter(c,t: float) -> void:
	var to_right:=smoothstep(8.15,10.06,t)
	var show_both:=smoothstep(11.82,12.81,t)
	var hold:=1.-show_both
	var focus:=Vector2(640.+hold*(-69.+136.*to_right),360.-32.*hold)
	var shake:=_impact(t-FIRST)*7.+_impact(t-SECOND)*4.
	var view:=_camera(focus+Vector2(shake*.42,shake),1.024+.135*hold)
	_view(c,view)
	c.draw_texture_rect(_tex.desk,VIEW.grow(3.),false)
	var angle:=-.044+.004*_impact(t-FIRST)
	var paper:=Transform2D(angle,Vector2(640.,350.))
	_view(c,view*paper*Transform2D(0.,Vector2(-640,-350)))
	var flap:=smoothstep(FIRST,FIRST+.18,t)*(1.-smoothstep(SHELL-.15,SHELL+.01,t))
	var lift:=flap*(.58+.34*_pulse(t,8.,.27)+.08*cos((t-8.)*10.))
	_page(c,lift)
	for i in 2:
		var d:=t-(FIRST if not i else SECOND)
		if d<0.: continue
		var bleed:=smoothstep(.03,.64,d)
		var tint:=Color("514853").lerp(Color("a19ba2"),bleed) if not i else Color("83e2ff").lerp(Color.WHITE,bleed)
		tint.a=.97 if not i else .91
		var size:=Vector2(192,191)*(1.+bleed*.042)
		_sprite(c,"prints",INK[i],MARK[i],size,Vector2(.5,.5),.16 if not i else -.135,tint)
		if not i: _cinders(c,d)
		else: _splash(c,d)
	var quill:=Vector2(137,451)+Vector2(-7.,4.)*smoothstep(7.8,8.1,t)
	_sprite(c,"touch",HANDS[5],quill+Vector2(7,11),Vector2(235,272),Vector2(.5,.5),-.99,Color(BLACK,.36))
	_sprite(c,"touch",HANDS[5],quill,Vector2(235,272),Vector2(.5,.5),-.99-.039*_impact(t-FIRST))
	_weight(c,t)
	if t<9.03: _sign(c,0,t-FIRST)
	if t>=10.39 and t<12.52: _sign(c,1,t-SECOND)
	_view(c,Transform2D.IDENTITY)
	_glow(c,Vector2(375+102*sin(t*.94),-41),Vector2(1300,900),Color("ffda84",.21))
	_star(c,Vector2(646,179),_pulse(t,13.24,.47)*9.,CREAM)


func _impact(age: float) -> float:
	if age<0. or age>.41: return 0.
	return sin(age*46.)*exp(-age*12.)


func _paper_face(c, corners: PackedVector2Array, fold:=0.) -> void:
	var shadow:=corners.duplicate()
	for i in shadow.size(): shadow[i]+=Vector2(6,11)
	var start:=PAPER.position/_tex.page.get_size()
	var span:=PAPER.size/_tex.page.get_size()
	var uv:=PackedVector2Array([start])
	if fold>0.:
		uv.append(start+Vector2(span.x*(1.-fold/936.),0))
		uv.append(start+Vector2(span.x,span.y*fold/526.))
	else: uv.append(start+Vector2(span.x,0))
	uv.append(start+span)
	uv.append(start+Vector2(0,span.y))
	c.draw_polygon(shadow,PackedColorArray([Color(BLACK,.31)]),uv,_tex.page)
	c.draw_polygon(corners,PackedColorArray([Color.WHITE]),uv,_tex.page)


func _page(c,lift: float) -> void:
	var corner:=Vector2(1108,87)
	var fold:=131.*lift
	if fold<1.:
		_paper_face(c,PackedVector2Array([Vector2(172,87),corner,Vector2(1108,613),Vector2(172,613)]))
		return
	var a:=corner+Vector2(-fold,0)
	var b:=corner+Vector2(0,fold)
	_paper_face(c,PackedVector2Array([Vector2(172,87),a,b,Vector2(1108,613),Vector2(172,613)]),fold)
	# 信首的贝壳徽章高于信纸上边约 20 像素，折起的纸角从真实纸边起算。
	if fold<23.: return
	a+=Vector2(20.,20.)
	b+=Vector2(-2.,-2.)
	# 对角线是纸张的折轴，背面受光，阴影随翘起高度分离。
	var tip:=corner+Vector2(-(fold-20.)*.93,fold*.9+2.)
	var shade:=tip+Vector2(-fold*.05,fold*.16)
	c.draw_colored_polygon(PackedVector2Array([a,b,shade]),Color("79320f",.29))
	c.draw_polygon(PackedVector2Array([a,b,tip]),PackedColorArray([Color("ffe3a0"),Color("e79752"),Color("fff8cf")]))
	c.draw_line(a,b,Color("fff4ba"),3.)


func _shell(c,p: Vector2,w: float,angle: float,high:=0.) -> void:
	var size:=Vector2(w,w*.78)
	_sprite(c,"touch",HANDS[2],p+Vector2(4.+.21*high,7.+.41*high),size,Vector2(.5,.5),angle,Color(BLACK,.35))
	_sprite(c,"touch",HANDS[2],p-Vector2(0,high),size,Vector2(.5,.5),angle)


func _weight(c, t: float) -> void:
	if t<9.14: return
	var drop:=smoothstep(9.14,SHELL,t)
	var pick:=smoothstep(10.02,10.49,t)
	var p:=WEIGHT+Vector2(397.,-140.)*(1.-drop)
	var lift:=51.*sin(PI*drop)+6.*_pulse(t,10.02,.079)
	var angle:=.28+.62*(1.-drop)+.18*_impact(t-SHELL)
	_shell(c,p,137.,angle,lift)
	if pick<1.:
		# 用另一只前爪把贝壳推到纸角。松手后贝壳留在原地。
		var paw:=p+Vector2(44.,-72.-lift)+Vector2(203.,-278.)*pick
		_sprite(c,"touch",HANDS[4],paw+Vector2(7,10),Vector2(154,320),Vector2(.5,.8),.52,Color(BLACK,.29))
		_sprite(c,"touch",HANDS[4],paw,Vector2(154,320),Vector2(.5,.8),.52)
	_star(c,p+Vector2(-17,-28),_pulse(t,10.37,.34)*13.,Color.WHITE)


func _sign(c, i: int, age: float) -> void:
	# 先亮爪心，翻腕收指，掌背落下。在纸面静压片刻才向外后退，印在爪下显现。
	var side:=i*2-1
	var entry:=smoothstep(-.89,-.53,age)
	var press:=smoothstep(-.143,0.,age)
	var leave:=smoothstep(.38,1.12,age)
	var up:=(1.-press)+smoothstep(.26,.55,age)
	var contact: Vector2=MARK[i]
	var p:=contact+Vector2(side*126.,474.)*(1.-entry+leave)
	p+=Vector2(side*(24.+6.*sin(12.*age)),(-34.+5.*sin(9.*age)))*up
	p.y+=8.*_impact(age)
	var angle:=PI-side*(.17+.1*up-.065*leave+.021*_impact(age))
	var palm:=age<-.142
	var frame: Rect2=HANDS[i*3+(0 if palm else 1)]
	var roll:=_pulse(age,-.143,.085)
	var size:=Vector2(326.+21.*up-112.*roll+15.*_pulse(age,.046,.095),655.+62.*up)
	var pivot:=Vector2(.5,.683)
	var shade:=p+Vector2(3+up*18.,7.+up*40.)
	_sprite(c,"touch",frame,shade,size,pivot,angle,Color(BLACK,.24+.17*(1.-up)))
	_sprite(c,"touch",frame,p,size,pivot,angle)
	if i==1 and palm:
		_drop(c,p+Vector2(-81,-34),8.)
		_drop(c,p+Vector2(-76,-9),4.5)


func _cinders(c,age: float) -> void:
	if age>1.06: return
	for j in 27:
		var u:=clampf(age/(.40+.085*(j%8)),0.,1.)
		var dir:=Vector2.from_angle(j*2.4)
		var p:=MARK[0]+dir*(98.+(32.+j*17%79)*(1.-pow(1.-u,3.)))
		p.y-=sin(u*PI)*(j%4)*14.
		var tint:=Color("672f18") if j%3 else Color("ff9c23")
		c.draw_rect(Rect2(p.round(),Vector2.ONE*(2+j%5)),Color(tint,1.-u))


func _drop(c,p: Vector2,r: float) -> void:
	if r<.6: return
	c.draw_circle(p+Vector2(r*.17,r*.38),r,Color("62432742"))
	c.draw_circle(p,r,Color("288cc1e0"))
	c.draw_circle(p+Vector2(0,-r*.1),r*.82,Color("9dedff"))
	c.draw_circle(p+Vector2(-r*.32,-r*.41),r*.33,Color.WHITE)


func _splash(c, age: float) -> void:
	for j in 14:
		var dir:=Vector2.from_angle(j*2.391)
		var u:=clampf(age/(.37+.04*(j%7)),0.,1.)
		var radius:=float(4+j*11%8)
		var p:=MARK[1]+dir*(92.+(j*23%75+40.)*(2.-u)*u)
		var roll:=smoothstep(.45,1.23,age)
		p+=Vector2(13*roll*dir.x,roll*float(j%3)*17.)
		var air:=sin(PI*u)*(16.+(j*19)%79)
		if air>.5: _glow(c,p,Vector2(24,12),Color(BLACK,.24))
		p.y-=air
		_drop(c,p,radius*(1.-smoothstep(.51,.98,age)*.72))
		if j==4: _star(c,p,_pulse(age,.63,.18)*9.,Color.WHITE)
