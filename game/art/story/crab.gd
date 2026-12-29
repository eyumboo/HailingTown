extends RefCounted
## 第八道光 · 只按绝对秒采样。末两拍不能用循环的扫光补齐。
const CRAB := preload("res://art/duel/beacon.png")
const PIER := preload("res://ui/breakwater.png")
const CHILD := preload("crab/child.png")
const SEA := preload("crab/strait.png")
const TRAVELERS := preload("mother/travelers.png")
const ACTORS := [Rect2(163,6,202,497),Rect2(145,517,231,501)]
const PALMS := preload("prologue/palms.png")
const HANDS := [Rect2(490,93,507,390),Rect2(465,581,525,420)]
const I := Transform2D.IDENTITY
const FRAME := Rect2(0,0,1280,720)
const GOLD := Color("ffbd49")
const FOAM := Color("fffac9")
const GLASS := Vector2(941,210)
const BEATS := [3.2,4.,4.8,5.6,6.4,7.2,8.,10.4]
const CURRENT := [Vector2(399,870),Vector2(448,789),Vector2(498,715),Vector2(545,723),Vector2(578,674),
	Vector2(637,634),Vector2(688,647),Vector2(758,599),Vector2(833,550),Vector2(897,503),Vector2(939,366),GLASS]
const KID := [Rect2(177,0,349,830),Rect2(733,0,392,830),Rect2(1314,0,477,744)]
const EYES := [Vector2(368,186),Vector2(935,185),Vector2(1514,154)]
const BODY := [Vector2(434,0),Vector2(1254,0),Vector2(1254,1254),Vector2(0,1254),Vector2(0,1022),
	Vector2(213,1022),Vector2(361,954),Vector2(398,906),Vector2(419,850),Vector2(447,832),Vector2(452,767),Vector2(434,683)]
const PALM := [Vector2(0,550),Vector2(434,550),Vector2(451,765),Vector2(451,851),Vector2(415,867),Vector2(379,832),
	Vector2(333,908),Vector2(265,837),Vector2(266,814),Vector2(202,787),Vector2(145,770),Vector2(0,768)]
const PINCER := [Vector2(0,765),Vector2(147,770),Vector2(198,798),Vector2(258,827),Vector2(327,892),
	Vector2(377,826),Vector2(420,873),Vector2(408,926),Vector2(327,965),Vector2(246,1012),Vector2(205,1022),Vector2(0,1022)]


func draw(c, t: float, hero: String) -> void:
	t=clampf(t,0.,17.)
	c.draw_set_transform_matrix(I)
	if t<3.2: _pier(c,t,hero)
	elif t<8.34: _count(c,t,hero)
	elif t<12.6: _child(c,t)
	else: _horizon(c,t)
	c.draw_set_transform_matrix(I)


func _flash(c, at: Vector2, r: float, a: float) -> void:
	if a<.01: return
	for i in range(20,0,-1):
		c.draw_circle(at,r*.05*i,Color(GOLD,(.078-.00375*i)*a))
	for d: Vector2 in [Vector2(1,0),Vector2(0,.42)]:
		var v:=d*r
		var w:=v.orthogonal()*.04
		c.draw_colored_polygon(PackedVector2Array([at-v,at-w,at+v,at+w]),Color(FOAM,a))
	c.draw_circle(at,r*.062,Color(Color.WHITE,a))


func _rays(c, start: Vector2, end: Vector2, inner: float, outer: float, a: float) -> void:
	if a<.002: return
	var normal:=(end-start).normalized().orthogonal()
	for i in range(12,0,-1):
		var n:=normal*i/12.
		c.draw_colored_polygon(PackedVector2Array([start-n*inner,start+n*inner,end+n*outer,end-n*outer]),
			Color(FOAM.lerp(GOLD,float(i)/12.),a*(.18-i*.011)))


func _sea(c, t: float, horizon: float, speed:=0.) -> void:
	var drift:=32.+22.*sin(t*.32)
	c.draw_texture_rect_region(SEA,Rect2(0,0,1280,horizon+1.),Rect2(drift,0,1600,442))
	# 水线以下分带推进，近景的波峰比远景移动得快。
	var last:=441.
	for i in 52:
		var z:=(i+1.)/52.
		var y:=441.+z*471.-speed*68.*z*(1.-z)+z*sin(23.*z-t*2.8)*3.1
		var dx:=drift+z*12.*sin(z*22.-t*2.3)
		var dest:=Rect2(0,horizon+i*(720.-horizon)/52.,1280,(720.-horizon)/52.+.7)
		c.draw_texture_rect_region(SEA,dest,Rect2(dx,last,1600,y-last))
		last=y
	for i in 24:
		var p:=Vector2(31.+fmod(i*217.,1230.),28.+fmod(i*87.,horizon*.6))
		var a:=pow(maxf(0.,cos(i*1.96+t*2.1)),8.)
		if a>.05:
			c.draw_rect(Rect2(p-Vector2(3.,0.),Vector2(7.,1.)),Color(FOAM,a))
			c.draw_rect(Rect2(p-Vector2(0.,3.),Vector2(1.,7.)),Color(FOAM,a))


func _foam(c,t: float,center: float,level: float,width: float,strength: float) -> void:
	for i in 92:
		var s:=fposmod(.161*i+.46*t,1.)
		var dx:=(fposmod(i*819.31,100.)*.02-1.)*width
		var pos:=Vector2(center+dx,level+s*s*width*.42+sin(i*1.73+t*3.)*2.)
		var color:=GOLD.lerp(FOAM,.25*(i%5))
		c.draw_rect(Rect2(pos,Vector2(2.+s*21.,1.+s*3.)),Color(color,strength*sin(PI*s)*.84))


func _chunk(c, base: Transform2D, pts: Array, tint: Color) -> void:
	var uv:=PackedVector2Array()
	for pt: Vector2 in pts: uv.append(pt/CRAB.get_size())
	c.draw_set_transform_matrix(base)
	c.draw_polygon(PackedVector2Array(pts),PackedColorArray([tint]),uv,CRAB)


func _pier(c,t: float,hero: String) -> void:
	var drop:=smoothstep(.26,1.12,t)
	var rebound:=sin(clampf((t-.97)*6.,0.,PI))
	var tilt:=smoothstep(1.47,3.2,t)
	var scale:=.451+1.55*tilt*tilt
	var lamp:=Vector2(941.,112.+drop*36.-rebound*12.).lerp(Vector2(253,202),tilt)
	lamp.y+=sin(tilt*PI)*147.
	var base:=Transform2D(0.,Vector2.ONE*scale,0.,lamp-GLASS*scale)
	var dusk:=smoothstep(1.64,2.59,t)
	if dusk>.001: _sea(c,t,353.)
	if dusk<1.: c.draw_texture_rect(PIER,FRAME,false,Color(Color("e0deff"),1.-dusk))
	c.draw_set_transform_matrix(Transform2D(0.,Vector2(1.,.13),0.,Vector2(804,592)))
	c.draw_circle(Vector2.ZERO,256.,Color(Color("181937"),.53*(1.-smoothstep(1.5,2.19,t))))
	var close:=smoothstep(0.,.79,t)
	var hinge:=Vector2(413,848)
	var angle:=-.24*drop+.044*rebound
	var wrist:=base*Transform2D(angle,hinge-hinge.rotated(angle))
	var tint:=Color.WHITE.lerp(Color("c6c8f6"),dusk)
	_chunk(c,base,BODY,tint)
	_chunk(c,wrist,PALM,tint)
	var pivot:=Vector2(333,881)
	_chunk(c,wrist*Transform2D(close*.334,pivot-pivot.rotated(close*.334)),PINCER,tint)
	c.draw_set_transform_matrix(base)
	c.draw_rect(Rect2(852,167,181,79),Color(Color("121633"),.78*(1.-smoothstep(2.7,3.17,t))))
	c.draw_set_transform_matrix(I)
	# 钳尖触水，泡沫由两侧退回堤岸。
	var impact:=wrist*Vector2(148,989)
	for i in 72:
		var life:=(t-1.05-fmod(i*.014, .20))/.83
		if life<=0. or life>=1.: continue
		var direction:=float(i%2*2-1)
		var x:=direction*(31.+fmod(i*31.7,158.))*life
		var y:=life*(life-1.)*(153.+fmod(i*77.1,321.))
		var p:=(impact+Vector2(x,y)).round()
		var size:=1.+float(i%6)*(1.-life)
		c.draw_rect(Rect2(p,Vector2(size*1.6,size*1.2)),Color(Color("c9ffff"),1.-life*life))
		if i%4==0: c.draw_rect(Rect2(p+Vector2(3,-3),Vector2(4,4)),Color.WHITE)
	if tilt<.83:
		var step:=smoothstep(.51,1.16,t)
		var feet:=Vector2(286.-tilt*792.+12.*step,593.+tilt*443.-12.*sin(step*PI))
		var k:=.699+tilt*.61
		var src: Rect2=ACTORS[int(hero=="c2")]
		var pose:=Transform2D(-.052*step,Vector2(-k if t<.73 else k,k),0.,feet)
		if t>=.58 and t<.88: src=Rect2(630,515,258,505) if hero=="c2" else Rect2(632,5,247,502)
		c.draw_set_transform_matrix(pose)
		c.draw_texture_rect_region(TRAVELERS,Rect2(-src.size*Vector2(.5,1.),src.size),src,Color("e0ddff"))
		c.draw_set_transform_matrix(I)
	var charge:=smoothstep(1.08,2.93,t)*(CURRENT.size()-1.)
	for j in 12:
		var k:=charge-.11*j
		if k<=0.: continue
		var index:=mini(floori(k),CURRENT.size()-2)
		var p: Vector2=CURRENT[index].lerp(CURRENT[index+1],k-index)
		_flash(c,base*p,(j+1.)*.58+scale*(53.-j*3.),1.-j/12.)
	_flash(c,lamp,91.+scale*78.,smoothstep(2.79,3.18,t))


func _mirror(c,at: Vector2,k: float,phase: float,a: float) -> void:
	var pose:=Transform2D(0.,Vector2.ONE*k,0.,at-GLASS*k)
	c.draw_set_transform_matrix(pose)
	c.draw_texture_rect(CRAB,Rect2(Vector2.ZERO,CRAB.get_size()),false,Color("c7c1ee"))
	# 菲涅耳镜条贴在灯罩里面，外框保持静止。
	for i in 3:
		var x:=fposmod(phase*241.+i*64.,192.)-96.
		var w:=minf(11.,maxf(0.,94.-absf(x)))
		var pair:=Vector2(941+x,209)
		c.draw_rect(Rect2(pair-Vector2(w,36),Vector2(w*2.,72.)),Color(FOAM,.37))
		c.draw_rect(Rect2(pair-Vector2(1,36),Vector2(2,72)),Color(Color.WHITE,.72))
	c.draw_set_transform_matrix(I)
	_flash(c,at,112.+98.*a,.46+.51*a)


func _catch_light(c,hero: String,phase: float,glow: float,t: float) -> void:
	# 切换成主角自己的视角。入镜的是完整的手掌和衣袖，扫光在离开时从指尖滑落。
	var row:=int(hero=="c2")
	var src: Rect2=HANDS[row]
	var shift:=Vector2(0.,-58.*glow+6.*sin(phase*TAU))
	var k:=1.32+.078*sin((t-5.6)*1.4)
	var wrist:=Vector2(1074.,557.)+shift
	var pose:=Transform2D(.15-.13*glow,Vector2(-k,k),0.,wrist)
	var joint:=Vector2(675.,263.+row*504.)
	var palm:=pose*(Vector2(842.,175.+row*501.)-joint)
	var tint:=Color("827bb2").lerp(Color("fff7cf"),.2+.8*glow)
	c.draw_set_transform_matrix(pose)
	# 指尖宽于袖口，沿轮廓留出余量同时避开图集右下方的火花。
	var edge:=PackedVector2Array([src.position,Vector2(src.end.x,src.position.y),
		Vector2(src.end.x,src.position.y+181.),Vector2(846.,src.position.y+181.),
		Vector2(846.,src.end.y),Vector2(src.position.x,src.end.y)])
	var uv:=PackedVector2Array()
	for i in edge.size():
		uv.append(edge[i]/PALMS.get_size())
		edge[i]-=joint
	c.draw_polygon(edge,PackedColorArray([tint]),uv,PALMS)
	c.draw_set_transform_matrix(I)
	_flash(c,palm+Vector2(-209.*phase,-9.),147.,glow)
	for i in 8:
		var s:=clampf(phase*1.64,0.,1.)
		var offset:=Vector2(-s*(173.+i*14.),-sin(PI*s)*(44.+float((i*53)%70)))
		c.draw_rect(Rect2((palm+offset).round(),Vector2(6,5)),Color(FOAM,sin(PI*s)*.83))


func _count(c,t: float,hero: String) -> void:
	var n:=clampi(floori((t-3.2+.00001)/.8),0,6)
	var phase: float=t-BEATS[n]
	var glow:=1.-smoothstep(.04,.51,phase)
	var zoom:=smoothstep(3.2,5.16,t)
	var lamp:=Vector2(253.-36.*zoom,202.-39.*zoom)
	_sea(c,t,353.)
	_mirror(c,lamp,2.001-1.03*zoom,phase,glow)
	var at:=Vector2(1490.-771.*smoothstep(0.,.51,phase),212.+302.*smoothstep(.0,.46,phase))
	if t>=5.6:
		at=Vector2(917.-274.*phase,366.+444.*phase)
	_rays(c,lamp,at,24.,130.,glow)
	_foam(c,t,at.x-225.,345.,190.,glow)
	if t>=5.6:
		_catch_light(c,hero,phase,glow,t)
	else:
		var src: Rect2=ACTORS[int(hero=="c2")]
		var tint:=Color("908ac9").lerp(Color("fff1c3"),.12+.76*glow)
		var neck:=Vector2(254.,153.+float(int(hero=="c2"))*515.)
		var base:=Transform2D(-.031+.028*glow,Vector2(-1.84,1.84),0.,
			Vector2(1082.+238.*(1.-smoothstep(3.2,3.69,t)),433.+6.*sin(t*4.)-12.*glow))
		c.draw_set_transform_matrix(base)
		c.draw_texture_rect_region(TRAVELERS,Rect2(src.position-neck,src.size),src,tint)
		c.draw_set_transform_matrix(I)


func _child(c,t: float) -> void:
	var beat:=float(BEATS[7])
	var pose:=0 if t<9.16 else (1 if t<beat else 2)
	var lift:=smoothstep(9.16,9.64,t)
	var bounce:=clampf((t-beat)/.84,0.,1.)
	var height:=4.*bounce*(1.-bounce)
	var close:=smoothstep(11.04,11.81,t)
	var eye: Vector2=EYES[pose]
	var center:=Vector2(595.+lift*29.,238.-lift*28.+20.*smoothstep(10.24,10.4,t))
	if pose==2: center+=Vector2(31.*bounce,-98.*height)
	center.y+=3.*sin(4.*t)
	center=center.lerp(Vector2(521.,301.),close)
	var s:=.641+.089*lift+1.96*close
	var angle:=-.048*height-.039*lift
	var basis:=Transform2D(angle,Vector2.ONE*s,0.,center-eye.rotated(angle)*s)
	var through:=smoothstep(10.39,10.56,t)*(1.-smoothstep(10.86,11.59,t))
	var warmth:=smoothstep(10.39,10.65,t)
	var tint:=Color("9d97d3").lerp(Color("fff5dc"),warmth)
	_sea(c,t,366.+close*118.)
	if close<1.:
		c.draw_texture_rect_region(PIER,Rect2(0,552.+close*122.,1280,219.),Rect2(78,604,1458,271),Color("585691"))
		c.draw_set_transform_matrix(Transform2D(0.,Vector2(1.,.097),0.,Vector2(center.x-18.,629.+22.*lift)))
		c.draw_circle(Vector2.ZERO,102.-height*33.,Color("171637b1"))
		c.draw_set_transform_matrix(I)
	var fingers:=basis*Vector2(1727,77)
	if pose==2:
		_rays(c,fingers+Vector2(901,-210),fingers+Vector2(-1066,249),44.,127.,.82*through)
		_foam(c,t,909.,365.,321.,through)
	c.draw_set_transform_matrix(basis)
	var region: Rect2=KID[pose]
	c.draw_texture_rect_region(CHILD,region,region,tint)
	c.draw_set_transform_matrix(I)
	if pose!=2: return
	_flash(c,fingers,233.,through)
	var catch:=smoothstep(10.51,10.86,t)*(1.-.54*smoothstep(12.14,12.59,t))
	for p: Vector2 in [Vector2(1513,151),Vector2(1568,138)]:
		var glint:=basis*(p+Vector2(-4.+10.*smoothstep(10.97,12.31,t),1.))
		_flash(c,glint,s*(19.+6.*sin(t*6.)),catch)
		c.draw_rect(Rect2(glint,Vector2(3.,2.)*s),Color(FOAM,catch))
	# 把眼内的长反光带到下一个贴海镜头。
	_rays(c,center+Vector2(-688,-11),center+Vector2(993,21),5.,38.,.81*smoothstep(12.29,12.6,t))


func _horizon(c,t: float) -> void:
	var p:=smoothstep(12.6,16.94,t)
	var horizon:=283.+p*43.
	var reach:=1.-pow(1.-p,2.5)
	_sea(c,t,horizon,reach)
	var x:=644.+249.*(1.-p)*sin(1.75*(t-12.6))
	var y:=horizon+244.*(1.-reach)
	var point:=Vector2(x,y)
	var strength:=1.-.50*smoothstep(16.51,17.,t)
	_rays(c,Vector2(101.,784.),point,153.-121.*p,3.,.42*(1.-p))
	_flash(c,point,226.-179.*reach,strength)
	_foam(c,t,x,y,312.-136.*reach,.92*strength)
	for i in 59:
		var z:=fposmod(i*.23+t*(.45-.30*p),1.)
		var fade:=sin(PI*z)
		var drift:=(i%2*2.-1.)*(13.+fmod(i*5.7,65.))
		var a:=point+Vector2(drift*z*4.,z*z*(473.-252.*p))
		var b:=a+Vector2(drift*.21,21.*z)*(1.-reach)
		c.draw_line(a,b+Vector2(3.+7.*z,0.),Color(FOAM,.86*fade),1.+z*2.)
	var seal:=smoothstep(15.73,16.48,t)
	_rays(c,Vector2(427.,horizon),Vector2(893.,horizon),2.,2.,seal*.61)
	_flash(c,Vector2(833.,horizon+97.+sin(t*4.)*2.),43.,seal)
