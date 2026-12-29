extends RefCounted
## 《风羽镇的回信》　21 秒。坐标以 1280×720 为准，所有姿态只取决于传入时间。
const Art := preload("res://art/life/sprites.gd")
const FULL := Rect2(0, 0, 1280, 720)
const MID := Vector2(640, 360)
const HONEY := Color("ffcf72")
const DAY := Color("fffbd9")
const SUN := Color("ff8f36")
const PLUM := Color("301532")
const GIFT := Color("fff2c5")
const SKIN := Color("ffffff")

# 原画图集。以原图坐标作枢轴，换手势时保持指尖与物件的接触位置。
enum { FEATHER, LEAF, BELL, LETTER, OPEN, WIND, BRANCH, MILL, SIGNET,
	PINCH, PALM, POINT, RIBBON, CUP, LIFT, BUN, HALF_L, HALF_R,
	ALTAR, BAKER, ROOF, CLOUD }
const REGIONS := [
	Rect2(25,6,390,403), Rect2(420,0,412,405), Rect2(949,0,196,428),
	Rect2(7,505,404,257), Rect2(427,420,394,364), Rect2(842,505,405,257),
	Rect2(0,888,417,272), Rect2(420,812,412,412), Rect2(838,811,409,410),
	Rect2(13,30,382,373), Rect2(425,62,397,341), Rect2(838,44,410,359),
	Rect2(13,442,377,372), Rect2(423,465,399,349), Rect2(837,451,408,363),
	Rect2(8,830,391,412), Rect2(420,835,333,407), Rect2(837,835,409,407),
	Rect2(10,65,748,414), Rect2(895,30,618,450), Rect2(17,550,740,436), Rect2(768,635,756,250)
]
const PIVOTS := [
	Vector2(46,392), Vector2(637,209), Vector2(1042,15),
	Vector2(207,635), Vector2(626,643), Vector2(1045,635),
	Vector2(16,1120), Vector2(625,1019), Vector2(1044,1019),
	Vector2(358,104), Vector2(645,155), Vector2(1233,67),
	Vector2(359,497), Vector2(645,562), Vector2(1233,474),
	Vector2(276,949), Vector2(718,950), Vector2(853,950),
	Vector2(385,187), Vector2(906,45), Vector2(19,982), Vector2(1146,758)
]
const TONES := [Color("fff9db"), Color("ffd2ab"), Color("ffe5bf"), Color("f2edff"), Color("c1f8ff")]
const PATH := "res://art/story/letters/"
var _sheets: Array[Texture2D] = []
var _town: Texture2D
var _temple: Texture2D
var _sunset: Texture2D
var _light: GradientTexture2D
var _shade: GradientTexture2D
var _c: CanvasItem
var _t := 0.0
var _female := false


func _load() -> void:
	if not _sheets.is_empty(): return
	for name in ["tokens", "arms", "flourish"]:
		_sheets.append(Art._sheet(PATH+name+".png"))
	_sunset = Art._sheet(PATH+"sunset.png")
	_town = Art._sheet("res://art/sky_world/plumetown.png")
	_temple = Art._sheet("res://art/sky_world/skytemple.png")
	_light = _falloff(false)
	_shade = _falloff(true)


func _falloff(inverted: bool) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0.0, 0.16, 0.4, 0.72, 1.0])
	var samples := [1.0, 0.79, 0.36, 0.08, 0.0]
	if inverted: samples = [0.0, 0.0, 0.02, 0.32, 1.0]
	var colors := PackedColorArray()
	for a in samples: colors.append(Color(1,1,1,a))
	texture.gradient.colors = colors
	texture.width = 384
	texture.height = 384
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(.5,.5)
	texture.fill_to = Vector2(1,.5)
	return texture


func draw(c, t: float, hero: String) -> void:
	_load()
	_t = clampf(t, 0.0, 21.0)
	_c = c
	_female = hero == "c2"
	_reset()
	if _t < 4.0:
		_offering()
	elif _t < 8.62:
		_twig()
	elif _t < 12.6:
		_roofs()
	elif _t < 16.2:
		_answer()
	else:
		_bread()
	if _t >= 2.68 and _t < 5.65: _maple()
	if _t >= 8.0 and _t < 12.6: _homeward()
	# 逆光压暗边缘，给主角与邮印留下足够的对比。
	_reset()
	_c.draw_texture_rect(_shade, Rect2(-209,-114,1698,948), false, Color(PLUM,.35))
	_c = null


func _reset() -> void:
	_c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _step(start: float, finish: float) -> float:
	return smoothstep(start, finish, _t)


func _sprite(id: int, p: Vector2, scale: float, angle := 0.0, tint := SKIN,
		v := 1.0, h := 1.0) -> void:
	if scale < .0001 or tint.a <= .0001: return
	var rect: Rect2 = REGIONS[id]
	_c.draw_set_transform(p, angle, Vector2(h,v)*scale)
	_c.draw_texture_rect_region(_sheets[0 if id < PINCH else 1 if id < ALTAR else 2],
		Rect2(rect.position-PIVOTS[id],rect.size),rect,tint)
	_reset()


func _glow(p: Vector2, radius: float, tint: Color, aspect := 1.0) -> void:
	if radius <= .01 or tint.a < .001: return
	var size := Vector2(radius, radius*aspect)
	_c.draw_texture_rect(_light,Rect2(p-size,size*2),false,tint)


func _star(p: Vector2, size: float, a: float) -> void:
	if a < .03: return
	_glow(p,size*2.2,Color(HONEY, a*.62))
	var d := Vector2(size*.14,size)
	for j in 2:
		_c.draw_rect(Rect2(p-d,d*2),Color(DAY,a))
		d = Vector2(d.y,d.x)
	_c.draw_rect(Rect2(p-Vector2.ONE*size*.33,Vector2.ONE*size*.66),Color(DAY,a))


func _motes(strength := 1.0) -> void:
	for i in 47:
		var phase := i*3.637
		var f := fposmod(i*.3485+_t*(.065+fposmod(phase,.067)),1.0)
		var x := fposmod(i*273.481+_t*31.0+45.0*sin(phase+f*3.0),1370.0)-42.0
		var p := Vector2(x,720.0-770.0*f)
		var a := sin(f*PI)*(.6+.39*sin(phase+4.0*_t))*strength
		if i%4 == 0: _star(p,3.1+fposmod(phase,3.5),a)
		else:
			_glow(p,8,Color(HONEY,a*.7))
			_c.draw_rect(Rect2(p,Vector2(3,3)),Color(DAY,a))


func _leaves(amount: int, speed: float, offset := 0.0) -> void:
	for i in amount:
		var phase := float(i)*13.27+offset
		var scale := .017+.088*fposmod(phase*.33,1.0)
		var f := fposmod(phase+_t*speed*(.12+scale),1.0)
		var p := Vector2(-130.0+1540.0*f,
			fposmod(phase*476.0,695.0)+sin(phase+f*6.0)*67.0-45.0*f)
		_sprite(LEAF,p,scale,phase+f*9.0,Color(1,1,1,.82),.3+.7*absf(sin(f*9.5+phase)))


func _temple_floor(tilt: float) -> void:
	# 取神殿东侧的石面。切掉战前仍有黑日的天空。
	_c.draw_texture_rect_region(_temple,FULL,Rect2(828-tilt*23,239-tilt*168,624,351))
	_c.draw_rect(FULL,Color("40193a54"))
	_glow(Vector2(130,22),815,Color("ffe4a990"),.87)
	_glow(Vector2(660,660),750,Color("51204490"),.6)


func _circle(p: Vector2, scale: float, aspect: float, phase: float, color: Color, span: float, width: float) -> void:
	_c.draw_set_transform(p,0,Vector2(1,aspect))
	_c.draw_arc(Vector2.ZERO,scale,phase,phase+span,86,color,width,true)
	_reset()


func _offering() -> void:
	var lift := _step(3.02,4.21)
	var zoom := 1.21+.09*_step(.1,2.8)
	var center := Vector2(668.0-51.0*lift,313+457*lift)
	_temple_floor(lift)
	_leaves(4,.31)
	_glow(center+Vector2(0,291),635,Color("2d1229ce"),.27)
	_sprite(ALTAR,center,zoom)
	var pulse := _step(2.38,2.71)
	var wave := _step(2.43,3.54)
	var dt := maxf(0,_t-2.4)
	var ring := 275*zoom
	if pulse>0:
		_glow(center,330+260*wave,Color(HONEY,.75*pulse),.49)
		for i in 2:
			var phase := PI*i+2.2*dt
			_circle(center,ring,.35,phase,Color(SUN,pulse*.6),PI*pulse,25)
			_circle(center,ring,.35,phase,Color(DAY,pulse),PI*pulse,8)
			_star(center+Vector2(cos(phase),.35*sin(phase))*ring,16,pulse)
		for i in 3:
			var f := clampf(dt*.97-i*.17,0,1)
			_circle(center,ring+430*f,.35,-PI,Color(GIFT,sin(f*PI)*.9),TAU,5-3*f)
	var put := _step(.12,1.63)
	var quill := center+Vector2(-151,56)
	quill += Vector2(-286,21).lerp(Vector2.ZERO,put)+Vector2(0,-49*sin(put*PI))
	var tremor := .065*sin(dt*41)*exp(-3.5*dt)-.14*wave
	var rot := .14+.23*put+tremor+.013*sin(5*_t)
	var hover := Vector2(8,17+65*(1.0-put))
	_sprite(FEATHER,quill+hover,.79,rot,Color(PLUM,.12+.22*put))
	_sprite(FEATHER,quill,.79,rot)
	var pull := _step(1.55,2.48)
	if pull < 1.0:
		var p := quill+Vector2(-660*pull,254*pull-27*sin(pull*PI))
		_sprite(PINCH if not _female else RIBBON,p,1.67,-.08-.15*pull)
	if pulse>0:
		for i in 54:
			var f := clampf(dt*(.72+.29*sin(i*.61))-.13*fposmod(i*.768,1),0,1)
			var a := i*2.4+f*.87
			var r := ring*(.11+fposmod(.75*i*.81,.9)+.33*f)
			var p := center+Vector2(r*cos(a),.35*r*sin(a)-f*f*584)
			_star(p,2.5+6.5*fposmod(i*.23,1),sin(f*PI)*pulse)
		_glow(quill+Vector2(278,-300).rotated(rot),180,Color(DAY,.6*pulse))
		_glow(center,900,Color(DAY,.28*sin(PI*wave)),.36)
	_motes(.7)


func _maple() -> void:
	# 同一片叶子跨切点从神殿带到屋檐，随气流翻面。
	var f := clampf((_t-2.68)/2.97,0,1)
	var p := Vector2(-132,549).bezier_interpolate(Vector2(935,208),
		Vector2(40,46),Vector2(1490,372),f)
	var size := .17+.33*sin(PI*f)
	_glow(p,220*size,Color(SUN,.47))
	_sprite(LEAF,p,size,f*6.2-.4,SKIN,.29+.7*absf(sin(2.9*PI*f+.48)))

func _sky(push: float, mill_angle: float, clouds: float) -> void:
	var k := 1.0+push
	var rect := Rect2(MID*(1.0-k),FULL.size*k)
	_c.draw_texture_rect(_sunset,rect,false)
	var hub := rect.position+Vector2(224,247)*k
	_sprite(MILL,hub,.514*k,mill_angle)
	_glow(rect.position+Vector2(117,212)*k,75*k,Color(HONEY,.43+.19*sin(_t*4.0)))
	_glow(rect.position+Vector2(1110,137)*k,340*k,Color(GIFT,.28))
	for i in 3:
		var x := fposmod(clouds*(45+i*12)+i*475,2270)-525
		var p := Vector2(x,392+86*i+12*sin(_t+i))
		_sprite(CLOUD,p,.75+i*.14,0,Color(1,.96,.92,.28+i*.12),.7)


func _eave() -> void:
	var sweep := _step(4.34,5.85)
	if sweep >= 1.0: return
	var origin := Vector2(-16-916*sweep,169-254*sweep)
	var bell := origin+Vector2(460,-37)
	var sway := .36*sin((_t-4.14)*5.2)*_step(4.0,4.6)
	_sprite(BELL,bell,.925,sway)
	_sprite(ROOF,origin,1.10)
	_star(bell+Vector2(51,173).rotated(sway),10,.85*_step(4.04,4.64))


func _mail_line(origin: Vector2, count: int, spacing: float, s: float, offset: float) -> void:
	for i in count:
		var index := offset+i*1.0
		var phase := 6.37*index+sin(3.21*index)
		var f := clampf((_t-8.03-.33*fposmod(index*.631,1))/.97,0,1)
		var anchor := origin+Vector2(i*spacing,24*sin(index*.711))
		var length := 59+fposmod(index*.471,1)*110
		var swing := .13*sin(phase+_t*2.01)+.15*_step(6.3,7.98)
		var tip := anchor+Vector2(length*sin(swing),length*cos(swing))
		var angle := -.2*cos(phase+_t*2.47)-swing+f*1.2
		var size := s*(.63+.5*fposmod(index*.321,1))
		var p := tip+Vector2(0,114*size).rotated(angle)
		p += Vector2(670*f*f,-263*f+53*sin(f*PI*2))
		if f<.1:
			_c.draw_line(anchor,tip,Color("7a302aff"),3)
			_c.draw_line(anchor+Vector2.RIGHT,tip+Vector2.RIGHT,HONEY,1.3)
		_sprite(WIND if i%3 else LETTER,p,size,angle,TONES[int(index)%5],1-.39*f)
		if f<.1:
			_c.draw_circle(tip,4,Color("ad2830"))
			_c.draw_circle(tip-Vector2.ONE,1.7,DAY)


func _twig() -> void:
	var into := _step(4.02,5.99)
	var bend := _step(6.75,7.96)
	var free := _step(7.99,8.52)
	var reach := _step(5.91,6.88)
	var base := Vector2(-25-939*(1.0-into)-172*free,503+161*(1.0-into))
	var rad := -.13*bend+.018*sin(_t*3.1)+.19*free
	var tip := base+Vector2(378,-152).rotated(rad)*1.68
	_sky(.23-.12*into,0,_t)
	_c.draw_rect(FULL,Color("46163f3a"))
	_mail_line(Vector2(39,-40),10,133,.232,23)
	_mail_line(Vector2(102,-131),5,190,.355,13)
	_leaves(9,.77)
	_sprite(BRANCH,Vector2(105,-14),1.52,.31)
	_sprite(BRANCH,Vector2(878,-9),1.53,.55)
	_glow(Vector2(655,342),520,Color("39123585"),.66)
	var p := Vector2(719-939*(1.0-into),336+161*(1.0-into)-31*bend+8.0*sin(_t*3.1))
	if _t < 8.0:
		_sprite(LETTER,p,.84,-.11+.06*sin(_t*2.34)-.04*bend)
		_glow(p+Vector2(-37,0),154,Color(HONEY,.12))
	_sprite(BRANCH,base,1.68,rad)
	if reach>0:
		var touch := tip+Vector2(0,8)+Vector2(771*(1.0-reach)+590*free,217*(1.0-reach)+365*free)
		_sprite(BAKER,touch,1.36,-.02+.068*bend)
		_star(tip,8.7,sin(bend*PI)*.9)
	if _t>8.0:
		_glow(Vector2(650,258),600,Color(GIFT,.5*sin(PI*free)),.68)
		_leaves(12,1.51,3.9)
	_eave()
	_motes()


func _flock(time: float, count: int, near: bool) -> void:
	for i in count:
		var seed := float(i)*.618034
		var lane := fposmod(seed,1.0)
		var speed := (.214+.17*fposmod(seed*4.23,1))*(1.23 if near else .79)
		var x := fposmod(time*speed+seed*1.83,1)
		var phi := seed*28.37+time*(3.1+lane)
		var y := 290-157*x+72*sin(x*TAU+time*.59)+sin(phi)*38.0
		y += (lane-.5)*(200+109*sin(x*6.46))
		if near: y += 227+137*cos(i*2.7)+sin(x*TAU)*89
		var p := Vector2(x*1740-230,y)
		var scale := .057+.137*fposmod(seed*4.63,1)
		if near: scale = .227+.146*fposmod(seed*8.35,1)
		var angle := -.12+.46*cos(phi*.86)
		var flip := .37+.63*absf(sin(phi*.94))
		var tint: Color = TONES[i%5]
		if not near: tint.a = .71+.19*lane
		# 逆行的铜羽印是这组镜头的主角。近景信群避让它的轨迹。
		tint.a *= .17+.83*smoothstep(95.,278.,p.distance_to(_path(_t)))
		_sprite(WIND,p,scale,angle,tint,flip)


func _roofs() -> void:
	var f := clampf((_t-8.62)/3.98,0,1)
	var pan := f*.7+.3*smoothstep(.0,1.0,f)
	var zoom := 1.99-.66*pan
	var from := Vector2(521*pan,19-19*pan)
	_c.draw_texture_rect_region(_town,FULL,Rect2(from,FULL.size/zoom))
	var pivot := (Vector2(179,213)-from)*zoom
	if pivot.x > -243:
		_sprite(SIGNET,pivot,zoom*.526,0,Color("957867"))
		_sprite(MILL,pivot,zoom*.545,_t*2.4)
	_c.draw_rect(FULL,Color("38103530"))
	_glow(Vector2(198+885*pan,0),789,Color("fff0b854"))
	_sprite(CLOUD,Vector2(1400-389*f,357-230*f),1.24,0,Color(1,1,1,.55))
	_flock(_t-8.62,89,false)
	_leaves(27,1.75)
	var eave := Vector2(2620-3980*pan,1056-111*sin(PI*pan))
	_sprite(ROOF,eave,1.19,0,SKIN,1,-1)
	_sprite(ROOF,eave-Vector2(4,0),1.19)
	_flock(_t-8.62,9,true)
	_motes()
	# 一封近景飞信遮住硬切的前沿。
	var wipe := (_t-8.62)/.52
	if wipe<1.0: _sprite(WIND,Vector2(624+1825*wipe,320-446*wipe),3.6-2.78*wipe,-.34)


func _path(t: float) -> Vector2:
	var a := Vector2(719,298)
	var b := Vector2(990,199)
	var d := Vector2(357,317)
	var e := Vector2(827,394)
	var h := Vector2(741,148)
	if t < 8.94:
		return a.bezier_interpolate(Vector2(799,305),Vector2(1063,339),b,clampf((t-8.0)/.94,0,1))
	if t < 10.41:
		return b.bezier_interpolate(Vector2(907,18),Vector2(263,99),d,(t-8.94)/1.47)
	if t < 11.66:
		return d.bezier_interpolate(Vector2(461,560),Vector2(1178,503),e,(t-10.41)/1.25)
	return e.bezier_interpolate(Vector2(512,295),Vector2(523,105),h,(t-11.66)/.94)


func _homeward() -> void:
	var p := _path(_t)
	var turn := _step(8.0,9.38)
	var close := _step(11.62,12.6)
	var scale := .84-.19*turn+.48*close
	var angle := -.16+.51*sin((_t-8.0)*3.29)*(1.0-close)+.37*close
	var flip := 1-.28*pow(sin((_t-8.0)*3.29),4)*turn*(1-close)
	_glow(p,353*scale,Color(HONEY,.72))
	for j in 3:
		var prev := p
		for i in range(1,32):
			var f := float(i)/32.0
			var lag := _t-f*(.85+.16*j)
			if lag<8: break
			var tail := _path(lag)+Vector2(0,22*f*(1-j)+3*sin(17*f+j))
			_c.draw_line(prev,tail,Color(GIFT,.75*(1-f)),(4-j)*(1-f)+.7,true)
			if j==0 and i%5==1: _star(tail,7.2-3*f,.8*(1-f))
			prev = tail
	_sprite(LETTER,p,scale,angle,Color(1.09,1.13,1.14),flip)
	_star(p+Vector2(-56,-31).rotated(angle)*scale,9.5*scale,.74+.22*sin(_t*7.0))
	# 由枝头转到屋脊时，近景信封遮满画幅。
	var wipe := (_t-8.62)/.52
	if wipe<0.0 and wipe>-.95:
		_sprite(WIND,Vector2(624+2111*wipe,320-446*wipe),3.6+2.9*wipe,-.34)

func _answer() -> void:
	_temple_floor(.39)
	_sprite(ALTAR,Vector2(642,413),1.49)
	_sprite(FEATHER,Vector2(442,470),1.0,.39)
	_c.draw_rect(FULL,Color("32142c73"))
	_leaves(9,.78)
	var catch := _step(12.6,12.94)
	var raise := _step(13.06,13.96)
	var open := _step(13.96,14.5)
	var push := _step(15.0,16.2)
	var bounce := sin(PI*_step(12.88,13.23))
	var hand := Vector2(293,635).lerp(Vector2(392,468),catch)
	hand += Vector2(15*raise-363*push,18*bounce-26*raise+405*push)
	_sprite(CUP if _female else PALM,hand,1.94,-.13-.24*raise)
	var scale := 1.13+.24*catch+.14*raise+1.66*push
	var p := Vector2(741,148).lerp(Vector2(646,320),catch)
	p += Vector2(-6*raise,18*bounce+34*raise+17*open+129*push)
	var angle := .21-.39*catch+.18*raise
	_glow(p,327*scale,Color(HONEY,.24))
	if open < .53:
		# 破开封蜡，封口先被揭起，再露出内页。
		_sprite(LETTER,p,scale,angle,SKIN,1-.18*open)
		_sprite(SIGNET,p+Vector2(-95,26).rotated(angle)*scale,.1*scale*_step(13.04,13.41),angle,SKIN)
	else:
		var flap := (open-.53)/.47
		var lift := .62+.38*flap
		_sprite(OPEN,p,scale,angle,SKIN,lift)
		var mark := p-Vector2(0,(48.0+7.4*push)*scale*lift)
		var diameter := (118.0+13.0*push)*scale
		_sprite(SIGNET,mark,diameter/380,0,SKIN,lift)
		_glow(mark,diameter*.85,Color(HONEY,.2))
		_star(mark+Vector2(-.336,-.31)*diameter,12.0+11*push,.4+.6*push)
	if _t>13.26 and _t<14.99:
		# 右手挑开封口，掀起纸角后松手。
		var touch := _step(13.26,13.97)
		var leave := _step(14.34,14.99)
		var top := p+Vector2(47-36*open,29-211*open)
		top += Vector2(788*(1-touch+leave),277*(1-touch)+257*leave)
		_sprite(LIFT if _female else POINT,top,1.98,.08+.08*open,SKIN,1,-1)
		_star(top,7,sin(PI*open))
	_motes(.78)


func _distant_letters() -> void:
	for i in 26:
		var f := fposmod(i*.389+_t*.097,1.0)
		var phase := float(i)*2.41
		var p := Vector2(290+f*898,126+sin(f*TAU+phase*.13)*52+sin(phase)*28+115*f)
		var size := (.09-.065*f)*(.78+.22*sin(phase))
		_sprite(LETTER,p,size,-.17+.34*sin(phase+_t*3),Color(1,.92,.85,sin(PI*f)),.74)


func _steam(origin: Vector2, strength: float, phase: float) -> void:
	for j in 3:
		var prev := origin
		for i in 20:
			var f := float(i)/20.0
			var a := sin(PI*f)*strength*(.28+.09*sin(_t*4.0+j))
			var p := origin+Vector2(j*28-27+f*35*sin(f*6.6-_t*3.0+phase+j)+f*f*48,-f*(125+23*j))
			_glow(p,23+31*f,Color(DAY,.41*a))
			if i>0: _c.draw_line(prev,p,Color(DAY,a),3+6*f,true)
			prev = p


func _bread() -> void:
	var pull := _step(16.2,18.6)
	var part := _step(17.46,18.59)
	var ease := _step(18.19,19.8)
	var time := _t-16.2
	_sky(.132*(1-pull),.91*pow(time,1.58),time+31)
	_distant_letters()
	_leaves(12,.55,6.1)
	var center := Vector2(640,325+45*pull+55*ease+2*sin(time*3.3))
	var whole := 1.82-.29*pull
	if _t<17.46:
		_sprite(BUN,center,whole,-.29+.095*sin(time*2.55))
		if _t>16.68:
			var grab := _step(16.68,17.46)
			var edge := center+Vector2(87+570*(1-grab),-42+177*(1-grab))
			_sprite(BAKER,edge,1.14,.25-.13*grab)
		_steam(center-Vector2(0,145),.42,0)
	else:
		var left := center+Vector2(55-122*part,-23*part)
		var right := center+Vector2(-44+49*_step(17.46,17.76)+131*part,7+6*part)
		var size := 1.56-.18*ease
		_sprite(HALF_R,right,size,.24+.09*part)
		_sprite(HALF_L,left,size,-.26-.14*part)
		_glow((left+right)*.5,166,Color(HONEY,.61*sin(part*PI)))
		_steam(left+Vector2(-49,-94),.56+.24*part,0)
		_steam(right+Vector2(43,-109),.48+.26*part,1.8)
		for i in 22:
			var f := clampf((_t-17.66-.21*sin(i*.731))/1.0,0,1)
			var p := center+Vector2((32+166*f)*sin(i*5.611),-56*cos(i*1.7)-f*149+487*f*f)
			var s := 3.0+2*cos(i*7.31)
			_c.draw_rect(Rect2(p,Vector2(s,s*1.52)),Color(HONEY,sin(f*PI)))
			_glow(p,13,Color(DAY,.44*sin(f*PI)))
	_motes(.88)
