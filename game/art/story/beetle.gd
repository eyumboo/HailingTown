extends RefCounted
## 《最后一位乘客》　21 秒。角下的乘客和磁轨天牛同时在画面中，尾灯始终在主角手里。
const Ink := preload("res://art/story/deer/rail_ink.gd")
const Body := preload("res://art/beetle/rail_body.gd")
const Room := preload("res://art/beetle/line_scenery.gd")
const MID := Vector2(640,360)
const TAIL := [Rect2(22,21,718,977),Rect2(785,21,723,977)]
const HANDLE := [Vector2(381,510),Vector2(1148,510)]
const LEAD := [Rect2(572,25,392,473),Rect2(555,532,412,481)]
const PAWS := [Rect2(56,682,386,210),Rect2(559,684,368,209),Rect2(1067,681,404,212)]
const NAIL := [Vector2(432,758),Vector2(918,774),Vector2(1461,764)]
const WOOD := Rect2(127,710,1400,220)
var ink := Ink.new()


func _init() -> void:
	Body.texture()
	for key in ["adopt/family","letters/arms","isle/station","isle/platform","isle/door",
			"deer/platform","deer/mice","deer/paws","deer/keeper","beetle/tail"]:
		ink.tex(key)


func draw(c, t: float, hero: String) -> void:
	t = clampf(t,0.,20.4)
	ink.view(c)
	if t<4.6: _passenger(c,t,hero)
	elif t<8.: _arrival(c,t)
	elif t<11.3: _join(c,t)
	elif t<16.4: _embrace(c,t)
	else: _seal(c,t,hero)
	if t>4.33 and t<4.94: _wipe(c,t)
	ink.finish(c,t,1.-.63*ink.pulse(t,0.,5.))


func _hangar(c, t: float) -> void:
	c.draw_set_transform_matrix(ink.camera*Transform2D(0,Vector2.ONE*1.34,0,Vector2(-218,-12)))
	Room.draw(c,"hangar",t*.46,false)
	ink.restore(c)
	ink.glow(c,Vector2(619,171),576,Color("236296",.24))
	for i in 9:
		var v := fposmod(.154*i+t*.105,1.)
		var p := Vector2(31+fmod(57.*i,181.),411.-v*164.)
		ink.glow(c,p,31+v*91,Color("ccaee6",.25*sin(PI*v)),.73)
		ink.glow(c,Vector2(1308-p.x,p.y),48+v*78,Color("ccb2f8",.28*sin(PI*v)),.72)


func _bow(c, t: float) -> Vector2:
	# 使用战斗原画的原生分件和触角枢轴，按落甲、垂角、松票的顺序放松。
	var settled := smoothstep(.25,2.19,t)
	var breath := sin(t*2.6)
	var base := Transform2D(0,Vector2.ONE*.607,0,Vector2(335,17))
	var shell := base*Body._pivot(Vector2(948,649),-.043*settled,Vector2(-6,21*settled+6*breath))
	var tone := Color.WHITE.lerp(Color("cdc8f4"),.54*settled)
	ink.shadow(c,Vector2(856,531),489)
	for leg in ["far","back","fore"]: Body._part(c,leg,base,tone)
	Body._part(c,"hull",shell,tone)
	for leg in ["hind","middle","near"]: Body._part(c,leg,base,tone)
	for i in 4:
		var q := smoothstep(.18+.11*i,1.29+i*.13,t)
		var pose := shell*Body._pivot(Body.JOINTS[i],-.072*(1.-q),
			Vector2(-16.*q,24.*q+(1.-q)*17.*sin(t*4+i)))
		Body._part(c,"plate"+str(i),pose,tone)
	var tip := Vector2.ZERO
	for i in 2:
		var angle := (-.507 if i==0 else .24)*settled+.022*breath
		var horn := shell*Body._pivot(Body.ROOTS[i],angle)
		Body._part(c,"left" if i==0 else "right",horn,tone)
		var point: Vector2 = horn*Body.TIPS[i]
		ink.glow(c,point,48,Color(Ink.AMBER,.55-.34*settled))
		if i==0: tip=point
	ink.glow(c,shell*Vector2(1110,463),79,Color("ffb248",.46-.17*settled))
	return tip


func _passenger(c, t: float, hero: String) -> void:
	var follow := smoothstep(1.07,2.79,t)
	ink.view(c,MID.lerp(Vector2(482,369),follow),1.+.81*follow)
	_hangar(c,t)
	var tip := _bow(c,t)
	var c2 := hero=="c2"
	var at := Vector2(142,569)
	var size := 292.
	var src: Rect2 = LEAD[1 if c2 else 0]
	ink.shadow(c,at,143)
	var pose := ink.sprite(c,"adopt/family",src,src.get_center()+Vector2(0,src.size.y*.49),
		at,size/src.size.y,-.02*sin(3.*t))
	var palm := pose*(Vector2(934,790) if c2 else Vector2(926,306))
	var light := palm-Vector2(2,54+3*sin(t*2.4))
	_tail(c,light,113.,.025*sin(t*3.4),0.)
	ink.glow(c,light,52,Color("f95329",.63*(1.-smoothstep(.01,.87,t))))
	if t<1.86: return
	var catch_up := smoothstep(2.18,3.44,t)
	var from := tip+Vector2(5,32)
	var foot := Vector2(671,523).lerp(Vector2(519,537),catch_up)
	foot.y -= sin(catch_up*PI)*47.
	ink.shadow(c,Vector2(foot.x,534),121.)
	# 先现票尖，后见一对耳朵；天牛仍留在后方呼吸。
	var reach := smoothstep(2.52,3.29,t)
	var id := 6 if catch_up<.15 else (7 if catch_up<.76 else 8)
	var h := lerpf(134.,216.,reach)
	var paw := Vector2(414,411)
	if t>=2.18:
		paw = ink.mouse(c,id,foot,h,true,.025*sin(t*3.),
			Color("595381").lerp(Color.WHITE,smoothstep(2.2,2.99,t)))
	var fall := smoothstep(2.13,3.27,t)
	var to := Vector2(414,421).lerp(paw,smoothstep(3.12,3.32,t))
	var ticket := from.lerp(to,fall)+Vector2(29*sin(PI*fall),10*sin(2*PI*fall))
	var height := 118.*smoothstep(1.86,2.045,t)
	var angle := lerpf(.49,-.8,fall)+.36*sin(PI*fall*2.)
	ink.glow(c,ticket,74.,Color(Ink.AMBER,.47*ink.pulse(t,2.09,.44)))
	ink.leaf(c,ticket,height,true,angle)
	ink.glint(c,ticket+Vector2(7,-14),13.*ink.pulse(t,2.07,.21))
	if t>3.25:
		ink.glint(c,foot+Vector2(-25,-132),5.*ink.pulse(t,3.71,.26))


func _wipe(c, t: float) -> void:
	# 一扇超近景的黄铜窗框扫过，遮住换场。
	ink.view(c)
	var x := 1280.-(t-4.33)*4820.
	c.draw_texture_rect_region(ink.tex("isle/platform"),Rect2(x,-78,1660,876),Rect2(64,176,495,362))
	ink.glow(c,Vector2(x+241,311),273,Color(Ink.LIGHT,.39),2.3)


func _car(c, t: float, slide: float, open: float) -> void:
	var train := ink.tex("isle/platform")
	var tone := Color("ffdcbd")
	for i in 2:
		var x := slide+1280*i
		var bump := ink.pulse(t,5.1,.08)*5.
		c.draw_texture_rect(train,Rect2(x,bump,1280,720),false,tone)
		if i==1:
			c.draw_rect(Rect2(x-5,0,10,546),Ink.INK)
	if open<.001: return
	var source := ink.tex("isle/door")
	var frame := Rect2(451,0,377,548)
	c.draw_texture_rect_region(source,frame,Rect2(frame.position*source.get_size()/Ink.VIEW.size,
		frame.size*source.get_size()/Ink.VIEW.size),tone)
	ink.glow(c,Vector2(644,398),211,Color("ffbf67",.23*open),1.31)
	for dir in [-1,1]:
		var w := (1.-open)*188.5
		if w<.2: continue
		var x: float = 639.5+dir*188.5*open-(w if dir<0 else 0.)
		var uv := Rect2(639.5-w if dir<0 else 639.5,0,w,548)
		uv.position *= train.get_size()/Ink.VIEW.size
		uv.size *= train.get_size()/Ink.VIEW.size
		c.draw_texture_rect_region(train,Rect2(x,0,w,548),uv,tone)
		c.draw_rect(Rect2(x+(w-8 if dir<0 else 0),52,8,484),Ink.BRASS)


func _arrival(c, t: float) -> void:
	var approach := smoothstep(5.43,6.99,t)
	var meeting := smoothstep(7.,8.,t)
	ink.view(c,Vector2(554+43*approach,366+39*meeting),1.18+.13*approach+.23*meeting)
	var slide := -843.*pow(1.-smoothstep(4.19,6.73,t),1.35)
	var open := smoothstep(6.99,7.45,t)
	_car(c,t,slide,open)
	var step := smoothstep(7.06,7.63,t)
	var parent := Vector2(648+slide+64*step,360+183*step)
	if parent.x>-60.:
		var h := lerpf(157.,216.,step)
		var reflection := Color("b9c7dd").lerp(Color.WHITE,open)
		var jaw := ink.mouse(c,0,parent,h,true,.054*sin(t*6.),reflection)
		ink.leaf(c,jaw+Vector2(-16,25),95.,true,-.83)
		if step<.02:
			var g := Vector2(605+slide,197)
			c.draw_line(g,g+Vector2(-86,156),Color(.9,1,1,.17*(1.-open)),14.)
		if step>.1: ink.shadow(c,Vector2(parent.x,546),113.,.79*step)
	for i in 2: ink.lamp(c,Vector2(347+549*i,114),147,t,0.)
	ink.chest(c,Vector2(271,457),206.)
	var u := smoothstep(5.86,7.91,t)
	var jump := absf(sin(PI*u*2.))
	var small := Vector2(273+225*u,456+98*minf(1.,u*2.)-87*jump)
	var frame := 0 if t<5.86 or u>.97 else (7 if u<.34 else 1)
	var p := ink.mouse(c,frame,small,166. if frame==0 else 147.,false,-.169*sin(TAU*u*2.))
	ink.leaf(c,p+Vector2(14,26),95.,false,.75)
	if u>.36: ink.shadow(c,Vector2(small.x,558),97.,.87-.39*jump)
	if t>5.4: ink.glint(c,Vector2(367,294),9.*ink.pulse(t,5.74,.24))


func _join(c, t: float) -> void:
	var join := smoothstep(8.02,8.8,t)
	var release := smoothstep(8.9,10.06,t)
	var breath := smoothstep(9.73,11.3,t)
	ink.view(c,Vector2(640,359-29*breath),1.+.09*breath)
	c.draw_texture_rect_region(ink.tex("deer/platform"),Ink.VIEW,WOOD,Color("ce9979"))
	c.draw_rect(Ink.VIEW,Color("340d27",.31))
	ink.glow(c,Vector2(618,300),682,Color("ffbd61",.63),.87)
	for i in 9:
		var at := Vector2(125+i*172-23*t,fmod(i*147.,558.)+76)
		ink.glow(c,at,94.,Color("ffe9a4",.17+.076*sin(t*3.+i)),.053)
	var center := Vector2(640,330)
	var size := 458.-41*join
	for right in [true,false]:
		var sign_x := 1 if right else -1
		var air := 1.-join
		var pivot := center+Vector2(sign_x*193.*air,(27 if right else -57)*air-21*sin(PI*join))
		var tilt := (-.43 if right else .38)*air
		var shadow := pivot+Vector2(8,13+53*air)
		ink.leaf(c,shadow,size,right,tilt,Color(Ink.INK,.46))
		ink.leaf(c,pivot,size,right,tilt,Color("fff6d9") if right else Color.WHITE)
	var streak := smoothstep(8.74,9.67,t)
	ink.glint(c,center+Vector2(10*(2*streak-1),165-332*streak),22.*sin(streak*PI))
	ink.glow(c,center,123.,Color("ffe276",.37*ink.pulse(t,8.84,.27)),1.74)
	for right in [false,true]:
		var sign_x := 1 if right else -1
		var tip := center+Vector2(sign_x*(91.+176.*(1.-join)+382*release),75 if right else 4)
		var id := 1 if t<8.9 else 0
		var angle := (-.147 if right else .129)+sign_x*.18*release
		var scale := 1.49 if not right else 1.93
		ink.shadow(c,tip+Vector2(sign_x*64,71),241,.63)
		ink.sprite(c,"deer/paws",PAWS[id],NAIL[id],tip,scale,angle,right)
	# 大鼠眼泪落在木板上，水纹绕过已经合拢的叶子。
	var fall := smoothstep(9.81,10.31,t)
	var ring := smoothstep(10.31,11.2,t)
	var drop := Vector2(837.,418.-387*(1.-fall*fall))
	if t>9.81 and t<10.31:
		ink.glow(c,drop,32.,Color("a5ffff",.76),1.8)
		c.draw_circle(drop,8.,Color("91e3fa"))
		c.draw_circle(drop-Vector2(3,4),3.,Color.WHITE)
	if ring>0. and ring<1.:
		for scale in [1.,.67]:
			c.draw_arc(drop,2.+ring*57.*scale,0.,TAU,40,Color("f6f9dc",.84*(1.-ring)),2.)
		ink.glint(c,drop,19.*ink.pulse(t,10.39,.2))


func _embrace(c, t: float) -> void:
	var push := smoothstep(13.05,15.66,t)
	var hit := ink.pulse(t,11.65,.183)
	var nest := smoothstep(13.41,14.76,t)
	var focus := Vector2(656,354).lerp(Vector2(785,371),push)
	ink.view(c,focus-Vector2(0,6*hit),1.12+.56*push+.045*hit)
	# 相机降到舞台前沿，车轮和站台的交界仍在抱珠鼠身后。
	var backdrop := ink.tex("isle/platform")
	c.draw_texture_rect(backdrop,Rect2(0,-106,1280,720),false,Color("a77f79"))
	c.draw_texture_rect_region(backdrop,Rect2(0,614,1280,108),Rect2(0,836,1672,105),Color("a77f79"))
	c.draw_rect(Ink.VIEW,Color("1b163c",.31+.19*push))
	ink.lamp(c,Vector2(283,107),138,t,0.)
	ink.lamp(c,Vector2(1021,113),177,t,0.)
	ink.glow(c,Vector2(820,354),429.,Color("ffb758",.57+.18*push))
	ink.glow(c,Vector2(384,520),212.,Color(Ink.AMBER,.37),.33)
	var guard := Vector2(381.-111*push,542)
	var pose := 1 if t<11.98 else (0 if t<12.7 else (1 if t<13.21 else 2))
	ink.shadow(c,guard,128)
	ink.keeper(c,pose,guard,426,.016*sin(3.4*t),Color.WHITE.lerp(Color("8f7497"),push))
	var home := Vector2(786,489)
	ink.shadow(c,home,212.)
	if t<11.5:
		var leap := smoothstep(11.3,11.54,t)
		ink.mouse(c,8,home+Vector2(90,0),296,true,-.11*leap)
		ink.mouse(c,1,Vector2(517+148*leap,498-103*sin(1.93*leap)),213,false,-.34+.23*leap)
	else:
		var id := 3 if t<11.6 else (4 if t<13.81 else 5)
		var sway := sin(3.31*(t-11.6))
		home += Vector2(19*hit+6*sway,10*hit-4*sin(4*t)+6*nest)
		var tilt := .074*hit-.041*nest+.019*sway
		ink.mouse(c,id,home,338-29*nest-14*hit,false,tilt)
		if id==5:
			var wet := home+Vector2(23,-184).rotated(tilt)
			ink.glint(c,wet,6*ink.pulse(t,14.62,.37))
			ink.glow(c,wet,13.,Color("b3fcff",.37))
	# 两片叶子一直在前景，冲过来时被气流带动后又落下。
	var ticket := Vector2(645+19*hit,502-13*hit)
	ink.shadow(c,ticket,81.)
	ink.leaf(c,ticket,117.,true,1.27-.11*hit)
	ink.leaf(c,ticket,117.,false,1.27-.11*hit)
	for i in 12:
		var d := clampf((t-11.59)*1.18,0.,1.)
		var p := home+Vector2.from_angle(-2.91+.23*i)*(113.+187.*d)
		p.y -= 99.-86.*d*d
		ink.glint(c,p,(6.+i%4)*sin(PI*d))
	if push>0.:
		for i in 8:
			var p := Vector2(475+fmod(101.*i,564.),181+fmod(83*i+t*14.,377.))
			ink.glow(c,p,20.+i*4,Color("ffe6ab",.33*push))


func _tail(c, at: Vector2, h: float, angle: float, turn: float) -> Transform2D:
	var id := 0 if turn<.5 else 1
	var src: Rect2 = TAIL[id]
	var pin: Vector2 = HANDLE[id]
	var scale := h/977.
	var side := sin(turn*PI)
	var width := maxf(.036,absf(cos(turn*PI)))
	var facing := 1 if id==0 else -1
	var hinge := Transform2D(angle,at)
	c.draw_set_transform_matrix(ink.camera*hinge)
	if side>.01:
		# 旋转到窄面时仍有包铜边和厚度。背面为独立铜羽、贝灯压纹原画。
		var dx := .128*side*h
		var w := width*.62*h
		for i in 13:
			var y := .524*h*i/12.
			var half := .5*w*sqrt(maxf(0.,1.-pow((i-6.)/6.5,2.)))+dx
			c.draw_rect(Rect2(-half,y-.22*h,2.*half,.048*h),Color("194052"))
			c.draw_rect(Rect2(-half,y-.22*h,.36*dx,.048*h),Ink.BRASS)
		for i in [-1,1]:
			c.draw_rect(Rect2(dx*i-.013*h,-.169*h,.026*h,.47*h),Ink.AMBER)
	var pose := hinge*Transform2D(0,Vector2(scale*width,scale),0,Vector2(side*facing*.094*h,0))
	c.draw_set_transform_matrix(ink.camera*pose)
	c.draw_texture_rect_region(ink.tex("beetle/tail"),Rect2(src.position-pin,src.size),src)
	ink.restore(c)
	pose.origin -= pose.basis_xform(pin)
	return pose


func _seal(c, t: float, hero: String) -> void:
	_hangar(c,t)
	c.draw_rect(Ink.VIEW,Color("0b1431",.74))
	ink.glow(c,Vector2(689,348),598,Color("fcb05f",.38),.83)
	var turn := smoothstep(16.43,17.1,t)
	var lift := smoothstep(17.19,19.6,t)
	var h := 455.+102*lift
	var at := Vector2(641-13*lift,318-16*sin(PI*turn)-4*lift)
	var angle := -.082+.125*sin(PI*turn)+.052*lift
	var palm := at+Vector2(-42,h*.465)
	ink.hand(c,hero,1,palm,2.22,-.157)
	var lamp := _tail(c,at,h,angle,turn)
	if turn>.95:
		var shine := smoothstep(16.97,17.67,t)
		var gild := Vector2(958,687).lerp(Vector2(1199,371),shine)
		var lantern := lamp*Vector2(1251,630)
		ink.glint(c,lamp*gild,27.*sin(PI*shine))
		ink.glow(c,lantern,125.,Color(Ink.AMBER,.56*smoothstep(17.69,18.61,t)))
		ink.glint(c,lantern,10.*ink.pulse(t,19.03,.48))
		for i in 3:
			var stamp := lamp*Vector2(1177+56*i,706-19*i)
			ink.glint(c,stamp,10.*ink.pulse(t,18.47+.29*i,.23))
	var turn_hand := smoothstep(16.88,17.44,t)
	var touch := smoothstep(17.57,18.66,t)*(1.-smoothstep(19.37,20.34,t))
	var point := at+Vector2(h*.307,-10+67*turn_hand)
	point += Vector2(550*turn_hand-599*touch,116*turn_hand-97*touch)
	if t<17.3:
		ink.hand(c,hero,0,point,1.99,-.25,true)
	elif touch>.01:
		ink.hand(c,hero,2,point,1.77,-.13,true)
