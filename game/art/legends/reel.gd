extends "props.gd"
## 以四拍分镜驱动物件与伙伴。画面在前 346 像素内留足主体空间，下沿让给字幕。
const Tales:=preload("res://core/legends.gd")
const FRAME:=Rect2(0,0,960,420)
var beat:=0.
var beat_no:=0


func f(start:float,end:float)->float:
	return smoothstep(start,end,beat)


func paint(stage,canvas,box:Rect2,key:String,elapsed:float)->void:
	c=canvas
	s=stage
	t=elapsed
	beat=clampf(t/s.Ink.BEAT,0.,3.999)
	beat_no=floori(beat)
	var id:=key.trim_suffix("_rise")
	var data:Dictionary=Tales.SECOND[id] if key!=id else Tales.TALES.get(id,{"zone":"town","at":Vector2(815,659)})
	var twilight:=key in ["sun16","sun17","sun18","ember","sun19_rise","end"]
	var tone:=Color("596d99") if twilight else Color("a5c4cf")
	var cam:Vector2=data.at+Vector2(34.*beat_no-65.,-28)
	if key=="sun15_rise": cam.y=918.
	var zoom:float=[1.,1.23,1.12,1.04][beat_no]
	c.draw_set_transform(box.position,0.,box.size/FRAME.size)
	s._ground(c,FRAME,data.zone,cam,t,tone,zoom+.045*f(beat_no,beat_no+1.))
	s._motes(c,FRAME,t,GOLD if twilight else MILK)
	match key:
		"intro","end": _journal(key=="end")
		"sun15","sun15_rise": _whale(key!=id)
		"sun16": _keeper()
		"sun17": _dream()
		"sun18": _sky()
		"sun19","sun19_rise": _mirror(key!=id)
		"sun20": _crown()
		"ember": _coal()
		"tide": _crab()
		"bud01": _duet()
		"bud08": _shelter()
	var fade:=maxf(1.-f(0,.12),.74*f(3.87,4.))
	if fade>0: c.draw_rect(FRAME,Color(INK,fade))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	# 持有页面引用仅限当前绘制，避免演出和队伍跨旅行互相持有。
	c=null
	s=null


func _journal(last:bool)->void:
	var p:=Vector2(480,198)
	var page:=.6*(1.-f(0,.42)) if not last else .33*sin(TAU*.5*f(1.8,2.88))
	var wing:=page*145
	var left:=Vector2(181+wing,312-9*absf(sin(t*3)))
	var right:=Vector2(780-wing,312-6*sin(t*3.1))
	book(p,page)
	var a:=p-Vector2(83,7)
	if beat>.33 or last: paw(a,1.48,DEEP)
	pet("tide",left,210,205,true)
	pet("ember",right,212,194,false)
	if last:
		for j in 5:
			paw(p+Vector2(-112+51*j,47-9*(j%2)),.67,BRASS if j%2 else DEEP,PI if j<=2 else 0.)
		for i in 5:
			var q:=p+Vector2(46+80*float(i)/5.,-31+9*cos(i))
			glint(q,7+3*sin(5*t+i),GOLD)
		for i in 4:
			var v:=f(1.9+i*.11,2.7+i*.11)
			if v>0. and v<1.:
				c.draw_arc(p,88+v*160,PI+.34,TAU-.33,52,Color(FOAM,1.-v),4.)
		var pen:=p+Vector2(39+92*f(3.,3.68),11+6*sin(t*8))
		for i in int(25*f(3,3.68)):
			rect(p+Vector2(39+i*3.5,10+5*sin(i*.5)),Vector2(5,4),DEEP)
		if beat>2.9:
			line(pen,pen+Vector2(35,-82),COAL,9)
			line(pen,pen+Vector2(35,-82),GOLD,5)
			glint(pen,9)
		return
	for j in 3:
		var u:=f(.96+j*.13,1.38+j*.13)
		if u>0:
			var point:Vector2=(left+Vector2(63,-87)).lerp(p+Vector2(-23+44*j,15-27*(j%2)),u)
			oval(point-Vector2(0,sin(u*PI)*72),6,7,DEEP)
	flame(right-Vector2(85,45),f(1.27,1.65)*.84)
	for j in int(30*f(1.94,2.93)):
		var q:=p+Vector2(-46+j*6,-25-18*sin(j*.28))
		rect(q,Vector2(4,4),DEEP)
		if j%7==0: glint(q,8,BRASS)


func _whale(rise:bool)->void:
	var haul:=f(1.2,3.22) if rise else f(1.02,1.68)
	var home:=f(2.04,3.36)
	var tide:=217.+sin(t*1.9)*4
	var hull:=Vector2(786-79*home,tide+104*(1.-home)+4*sin(3*t))
	var pup:=Vector2(328-91*haul+42*home,267+7*sin(t*3)-7*home)
	var grows:=f(1.88,2.38) if rise else 0.
	var toy:=Vector2(712-196*home,288+3*cos(4*t))
	if not rise: toy.y+=49*(1.-home)
	if rise: boat(hull,1.08,home)
	water(tide)
	var jaw:=pup+Vector2(69+56*grows,-46)
	if rise:
		for j in [-1,1]:
			cord(jaw+Vector2(0,8*j),hull+Vector2(-60,8*j),33*(1.-haul)+sin(4*t)*3)
	else:
		cord(jaw,toy-Vector2(33,3),44*(1.-haul))
		for j in range(3):
			var pulled:=f(.12+j*.32,.42+j*.32)
			if pulled<1.:
				var loop:=jaw+Vector2(15+j*28,13+pulled*54)
				c.draw_arc(loop,18-11*pulled,0.,TAU,24,COAL,7.)
				c.draw_arc(loop,18-11*pulled,0.,TAU,24,GOLD,3.)
	pet("sun15",pup,244+155*grows,162+61*grows,true,int(grows>.5))
	for j in 9:
		var edge:=pup+Vector2((j-4)*(16+5*grows),-5+4*sin(4*t+j*.7))
		rect(edge,Vector2(12+j%3*3,3),FOAM if j%2 else WAVE)
	burst(pup-Vector2(0,89),f(1.83,2.8) if rise else f(.92,1.52),170,FOAM)
	if rise or home>0: boat(toy,.45,home)
	for i in 5:
		var u:=fposmod(t*.55+i*.19,1.)
		bubble(pup+Vector2(-67+i*13,-37-u*107),sin(u*PI)*10)
	if rise and beat>3:
		for i in 2: burst(hull-Vector2(12,27),f(3.06+i*.31,3.39+i*.31),31)


func _keeper()->void:
	var bird:=Vector2(351+90*f(.03,.88)-154*f(2.8,3.75),304-8*absf(sin(4*t)))
	var close:=sin(PI*f(.76,1.39))+sin(PI*f(1.39,2.06))
	for i in 6:
		var q:=Vector2(691+(i%3)*76,109+int(i/3.)*84)
		rect(q-Vector2(25,31),Vector2(50,62),RIM)
		rect(q-Vector2(20,25),Vector2(40,50),NIGHT.lerp(GOLD,f(1.95+i*.12,2.2+i*.12)))
		rect(q-Vector2(2,25),Vector2(4,52),RIM)
		rect(q-Vector2(23,2),Vector2(46,4),RIM)
	lamp(Vector2(594,302),1.58,.31+f(1.,2.3)*.76)
	pet("sun16",bird+Vector2(27*close,8*close),275,241,true)
	for i in 2:
		var v:=f(1.08+i*.56,1.56+i*.56)
		var end:=Vector2(594+v*(111+i*33),177+123*v-35*sin(PI*v))
		for j in [-1,1]:
			line(end,end+Vector2(j*10,12),INK,6)
			oval(end+Vector2(j*10,12),5,5,COAL)
		burst(Vector2(590,174),v,58)
	if beat>2.7: flame(bird-Vector2(69,43),.86)


func _dream()->void:
	var branch:=Vector2(658,73)
	for i in 18:
		var p:=branch+Vector2(-236+i*23,21*sin(i*.35))
		oval(p,35,12,COAL)
		oval(p+Vector2(5,-17+5*cos(t+i)),34,16,WAVE if i%2 else MINT)
	var air:=f(.42,1.85)
	var center:=Vector2(645+15*sin(t*1.4),114+73*air)
	var rad:=46+78*air+4*sin(t*3.)
	pet("sun17",Vector2(287+42*air,308-3*sin(t*3.)),227,169,true)
	for j in 5:
		var u:=fposmod(t*.59+j*.2,1.)
		bubble(Vector2(386,201).lerp(center,u)-Vector2(0,sin(PI*u)*37),sin(PI*u)*9)
	c.draw_circle(center,rad,Color("24356fca"))
	for j in 12:
		var q:=center+Vector2.from_angle(j*2.4)*rad*(.37+.04*j)
		glint(q,4+2*sin(t*5+j),HONEY)
	if air>.1:
		for i in 13:
			var p:=center+Vector2(i*12-73,41+10*sin(t*2+i*.5))*air
			rect(p,Vector2(14,7),FOAM.lerp(SKY,.5+.3*sin(t*6.)))
		pet("sky15",center+Vector2(-32+f(2,3.8)*68,24),82*air,77*air,false)
	bubble(center,rad,LILAC)
	if beat>1.86: pet("sky15",Vector2(829,314-4*cos(t*2)),98,84,false)


func _sky()->void:
	var light:=4+f(2.23,2.61)
	var center:=Vector2(665,185)
	wheel(center,114,(-1.+f(.48,1.79))*TAU,5,4 if light<4.7 else 5)
	var actor:=Vector2(294+57*f(.55,1.),297-4*sin(t*3))
	pet("sun18",actor,306,257,true)
	var start:=actor+Vector2(3,-107)
	for i in 5:
		var d:=Vector2.from_angle(i*TAU/5-PI/2)
		var q:=center+d*91
		if i<4:
			var reach:=f(.9+.21*i,1.21+.21*i)
			if reach>0: line(q,q.lerp(start,reach),Color(FOAM,.25+.45*reach),2)
		else:
			var reach:=f(1.95,2.61)
			jewel(start.lerp(q,reach)-Vector2(0,74*sin(reach*PI)),14,MINT)
			burst(q,f(2.46,3.),86)
	if beat>2.8:
		for i in 9:
			var p:=Vector2(139+i*81,322+7*sin(i))
			jewel(p,4+6*f(2.8+i*.1,3.+i*.1))


func _mirror(rise:bool)->void:
	var walk:=f(.17,1.84)
	var join:=f(1.95,2.86)
	var main:=Vector2(272+193*walk,287-12*absf(sin(t*4.)))
	var twin:=Vector2(913-main.x+123*(1.-walk),289-11*absf(sin(t*4.-.8)))
	for j in 7:
		var p:=Vector2(191+98*j,312+7*cos(j*PI))
		paw(p,1.,COAL if j%2 else INK,.5*PI)
		var g:=f(.16+.24*j,.35+.24*j)
		if g>0: glint(p,7.,HONEY)
	if rise:
		var fade:=1.-smoothstep(1.74,2.18,beat)
		if fade>0:
			for i in 4: line(Vector2(489+5*i,64),Vector2(443+5*i,292),Color(LILAC,.33*fade),3)
		for i in 27:
			var u:=fposmod(.39*t+.23*i,1.)
			var at:=Vector2(162+i*24,321).lerp(main-Vector2(33,162),u)
			glint(at-Vector2(0,74*sin(u*PI)),2+i%4,HONEY)
		pet("sun19",twin,233,181,false,0,.72*(1.-join))
		burst(main-Vector2(0,100),f(2.24,3.09),180,LILAC)
	else:
		pet("sun19",Vector2(683,296),185,153,false,0,.25+.08*sin(t*2))
		if beat>2: bubble(main+Vector2(-65,-139),11+4*sin(t*3),GOLD)
	pet("sun19",main,247+121*join*int(rise),184+61*join*int(rise),true,int(rise and join>.56))
	if rise and join>.83:
		for j in [-1,1]: paw(Vector2(444+j*29,314),.9,Color(LILAC,.87))


func _crown()->void:
	var origin:=Vector2(468,191)
	for j in 24:
		var p:=Vector2(42+fposmod(t*275+j*33,836),90+(j*31)%188)
		rect(p,Vector2(32,2),Color(GOLD.lerp(MILK,.6),.53))
	pet("sun20",origin+Vector2(-169+162*f(0.,.82),78-37*absf(sin(7*t))*(1.-f(0,.77))),217,170,true)
	for j in 9:
		var angle:float=j*PI/6.-PI/6
		var p:=origin+Vector2.from_angle(angle)*Vector2(218,108)
		var h:=f(.42+.09*j,1.+.09*j)
		if j==0: h=f(3.,3.64)
		if h<.02:continue
		var span:=72*h
		c._bevel(Rect2(p-Vector2(31,span),Vector2(62,span+7)),COAL,7)
		c._bevel(Rect2(p-Vector2(26,span-5),Vector2(52,span)),BRASS,5)
		jewel(p-Vector2(0,span),12)
	for j in 2:
		var u:=f(1.4+j*.36,2.54+j*.33)
		pet("sun02",Vector2(871+16*j-(311+24*j)*u,177+23*j-9*absf(sin(t*6))),66,62,false)
		if u<1: paw(Vector2(889+24*j-u*200,173+22*j),.57,BRASS)
	burst(Vector2(641,140),f(3.19,3.94),76)


func _coal()->void:
	var ember:=Vector2(487,298)
	for i in 9: oval(ember+Vector2(-112+26*i,5*cos(i*3)),24,13,INK.lerp(COAL,f(0.,1.2)))
	var warmth:=f(.47,1.84)
	for j in 4:
		var q:=ember+Vector2(24*j-42,-17+3*cos(t*4+j))
		oval(q,19,10,RED.lerp(GOLD,warmth))
		flame(q,(.22+.84*warmth)*(1.+j*.19))
	var dad:=Vector2(264+82*warmth-111*f(2.63,3.56),307-9*absf(sin(t*2.5)))
	pet("ember",dad,249,200,true)
	for j in 3:
		var q:=Vector2(631+87*j,286-13*absf(sin(t*3+j)))
		oval(q,60,16,RIM)
		pet("sky15",q,65+36*warmth,80+10*warmth,false,0,.15+.85*f(1.67,2.41))
	for j in 2:
		var q:=dad+Vector2(73+j*66,6)
		if j==0: q.y-=61*f(2.92,3.74)
		oval(q,28,12,COAL)
		oval(q-Vector2(0,4),25,10,BRASS)
		for i in 3: rect(q-Vector2(12-i*9,10),Vector2(4,11),HONEY)


func _crab()->void:
	var level:=f(.2,1.45)
	water(319-level*61)
	pet("tide",Vector2(274+54*f(.13,1.1),302-6*sin(t*2)),214,189,true)
	var come:=f(1.,1.88)
	var pick:=f(2.,2.92)
	var p:=Vector2(502+277*pick,299-11*absf(sin(t*5)))
	pet("crag",p,113*come,91*come,true)
	for i in 3:
		var at:=Vector2(594+97*i,301)
		var lift:=0.
		if i==2: lift=37*f(2.74,3.16)
		shell(at-Vector2(0,lift),.9,[GOLD,MINT,BRASS][i])
		if i!=2: glint(at-Vector2(7,24),6+3*sin(t*5+i))
	var take:=f(3.,3.8)
	shell(Vector2(486-95*take,290-83*take),1.-.35*take,REDWOOD)


func _duet()->void:
	var steps:=f(.11,.88)*3.-f(1.,1.85)+f(2.22,3.73)*2.
	for j in range(2):
		for i in 5:
			var p:=Vector2(316+i*91,281+j*27)
			rect(p-Vector2(18,8),Vector2(36,16),INK)
			rect(p-Vector2(15,5),Vector2(30,10),GOLD if i<=floori(steps) else BRASS)
		var progress:=steps if j==0 else steps*f(1.74,2.91)
		var q:=Vector2(316+progress*91,275+j*27)
		glint(q,13+3*cos(t*5),HONEY)
	pet("bud01",Vector2(227,282-8*sin(t*2)),281,226,true,2)
	pet("bud01",Vector2(795,274-13*absf(sin(t*3))),126,115,false,0,f(1.21,2.53))
	for j in 8:
		var u:=fposmod(t*.36+j*.21,1.)
		var p:=Vector2(376+218*u,192-89*u+sin(j*4)*30)
		if j%2 and beat>2.3: p.x=1060.-p.x
		line(p,p-Vector2(0,19),INK,5)
		oval(p-Vector2(4,0),8,5,INK)
		oval(p-Vector2(4,1),6,4,HONEY)
	burst(Vector2(674,273),f(3.42,3.97),74)


func _shelter()->void:
	var bring:=f(.4,1.82)
	var open:=f(2.88,3.55)
	water(291+42*bring-102*open)
	var p:=Vector2(333+99*bring,288+7*cos(t*2))
	var center:=Vector2(646-55*bring,203)
	for j in [-1,1]:
		cord(p+Vector2(58,0),center+Vector2(j*89,48-39*bring),28+8*sin(t+j),NIGHT)
	var size:=48+42*bring
	bubble(center,size,FOAM)
	pet("bud08",p,268,231,true,2)
	pet("bud03",center+Vector2(190*open,39+5*cos(3*t)),120,85,false,0,f(1.2,2.16))
	for i in 8:
		var u:=fposmod(t*.42+i*.12,1.)
		var q:=Vector2(664+24*i,294-153*u)
		if open>0.: q.x-=271*open*u
		bubble(q,11*sin(u*PI),MILK)
