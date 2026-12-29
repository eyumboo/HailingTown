extends RefCounted
## 《风车面包》。只从绝对秒取姿态。信上两枚大小不同的爪印是收件人。
const Art := preload("res://art/life/sprites.gd")
const Wind := preload("res://art/story/letters.gd")
const DURATION := 20.0
const ROOT := "res://art/story/epilogue/"
const VIEW := Rect2(0,0,1280,720)
const HONEY := Color("ffcc69")
const PLUM := Color("34112c")
const IVORY := Color("fff6ca")
const PINCH := [Rect2(39,65,425,418),Rect2(25,553,439,448)]
const CAST := ["leads","baker","parcels","stamps","oven"]
const CUTS := [
	# a1、c2 各有招手、抚胸答话、伸出两根手指三种手势。
	Rect2(77,20,407,463),Rect2(584,20,320,461),Rect2(1101,20,355,462),
	Rect2(41,533,441,451),Rect2(559,536,349,449),Rect2(1062,536,393,448),
	Rect2(131,15,289,483),Rect2(625,17,290,481),Rect2(1091,18,344,480),
	Rect2(105,528,320,482),Rect2(523,527,439,483),Rect2(1085,530,391,480),
	Rect2(114,137,290,290),Rect2(528,174,480,221),Rect2(1073,60,403,413),
	Rect2(49,617,414,273),Rect2(552,633,431,249),Rect2(1062,629,434,256),
	Rect2(26,111,485,362),Rect2(534,112,469,363),Rect2(1096,64,423,374),
	Rect2(29,662,475,260),Rect2(541,640,467,232),Rect2(1109,583,358,350),
]
enum { WAVE, ANSWER, TWO, WAVE_C, ANSWER_C, TWO_C,
	WAIT, SURPRISE, LAUGH, CARRY, OFFER, DEPART,
	BUN, TRAY, PEN, PAPER, BOX, TIED, BASKET, CLOTH, PRESS, PALM, TICKET, WAX }
# 原画的腰线中心与手指接触点。角色换姿势时尽量锁住躯干。
const WAIST := [Vector2(236,472),Vector2(758,471),Vector2(1243,472),
	Vector2(269,975),Vector2(752,975),Vector2(1260,975),
	Vector2(281,490),Vector2(761,490),Vector2(1283,490),
	Vector2(288,1003),Vector2(819,1003),Vector2(1280,1002)]
const CONTACT := {PEN:Vector2(1077,453), PRESS:Vector2(1159,410), PALM:Vector2(223,771)}
var _art: Array[Texture2D] = []
var _desk: Texture2D
var _letter: Texture2D
var _palms: Texture2D
var _ink: Texture2D
var _wind := Wind.new()
var _c: CanvasItem
var _t := 0.0
var _female := false


func _load() -> void:
	if not _art.is_empty(): return
	for file in CAST: _art.append(Art._sheet(ROOT+file+".png"))
	_desk = Art._sheet("res://art/story/adopt/desk.png")
	_letter = Art._sheet("res://art/story/prologue/leaflet.png")
	_palms = Art._sheet("res://art/story/prologue/palms.png")
	_ink = Art._sheet("res://art/story/adopt/prints.png")
	# 信物、袖口、风车、霞光和蒸汽与上一片共用。
	_wind._load()


func draw(c, t: float, hero: String) -> void:
	_load()
	_t = clampf(t,0,DURATION)
	_c = c
	_female = hero == "c2"
	_wind._c = c
	_wind._t = _t
	_reset()
	if _t < 0.84:
		_meet()
	elif _t < 2.35:
		_reply(false)
	elif _t < 4.20:
		_meet()
	elif _t < 5.24:
		_oven()
	elif _t < 5.91:
		_serve()
	elif _t < 8.60:
		_give()
	elif _t < 9.46:
		_request()
	elif _t < 12.60:
		_unpack()
	elif _t < 16.80:
		_mail()
	elif _t < 18.1:
		_depart()
	else:
		_reply(true)
	_reset()
	_c.draw_texture_rect(_wind._shade,Rect2(-207,-114,1694,948),false,Color(PLUM,.41))
	_wind._motes(.62)
	_c = null
	_wind._c = null


func _reset() -> void:
	_c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _step(a: float, b: float) -> float:
	return smoothstep(a,b,_t)


func _pulse(peak: float, radius: float) -> float:
	return 1.0-smoothstep(0.0,radius,absf(_t-peak))


func _sprite(id: int, pos: Vector2, size: float, angle:=0.0, tint:=Color.WHITE) -> void:
	if size<=0.0001 or tint.a<=.001: return
	var rect: Rect2 = CUTS[id]
	var pivot: Vector2 = WAIST[id] if id<12 else CONTACT.get(id,rect.get_center())
	_c.draw_set_transform(pos,angle,Vector2.ONE*size)
	_c.draw_texture_rect_region(_art[id/6],Rect2(rect.position-pivot,rect.size),rect,tint)
	_reset()


func _sky(zoom:=0.0) -> void:
	_wind._sky(zoom,1.97*_t,18+_t)
	_wind._leaves(8,.67,1.2)
	_wind._glow(Vector2(624,351),620,Color("3e112c48"),.62)
	# 近枝下铜铃的摆锤绕挂点旋转。
	var anchor := Vector2(59,38)
	_wind._sprite(Wind.BELL,anchor,.37,.18*sin(3.33*_t))
	_wind._sprite(Wind.BRANCH,Vector2(-49,91),.65,.07*sin(_t*1.8))


func _table(y: float) -> void:
	_c.draw_rect(Rect2(0,y-9,1280,16),Color("492039"))
	_c.draw_rect(Rect2(0,y-6,1280,5),HONEY)
	_c.draw_texture_rect_region(_desk,Rect2(0,y,1280,720-y),Rect2(280,342,1090,(720-y)*.85))
	for x in [125,1124]: _wind._star(Vector2(x,y-3),7,.7)


func _lead(pose: int, p: Vector2, size: float, tilt: float) -> void:
	_sprite(pose+(3 if _female else 0),p,size*(1.025 if _female else 1.0),tilt)


func _meet() -> void:
	var arrive := _step(0,.81)
	var greet := _step(2.43,3.42)
	_sky(.061*(1-greet))
	var step := absf(sin(PI*3*arrive))*17
	var feet := Vector2(-80+530*arrive-26*greet,611-step)
	_lead(WAVE if _t<2.8 else ANSWER,feet,1.12,.06*sin(_t*5.1)-.042*greet)
	var look := _step(.42,.84)
	var jump := _pulse(3.21,.28)
	var face := WAIT if _t<.67 else (SURPRISE if _t<3.17 else LAUGH)
	_sprite(face,Vector2(955-61*look,609-19*jump),1.13,.08*look-.08*greet+.026*sin(_t*5))
	_table(572)
	if _t>2.0:
		_sheet(Vector2(653,527),.46,.14)
		_wind._star(Vector2(717,565),12,_pulse(2.84,.32))


func _sheet(at: Vector2, size: float, angle: float) -> void:
	_c.draw_set_transform(at,angle,Vector2.ONE*size)
	_c.draw_texture_rect(_letter,Rect2(-207,-138,414,276),false)
	_reset()
	_wind._sprite(Wind.MILL,at+Vector2(-26,-5).rotated(angle)*size,.36*size,angle)


func _reply(last: bool) -> void:
	var unfold := _step(.84,1.26)
	var drop := _step(18.14,19.22) if last else 0.0
	var paper := Vector2(633-223*drop,332+133*drop + 5*sin(3.3*_t))
	var angle := -.14+.10*unfold+.17*drop+.018*sin(_t*3.4)
	var size := 1.91-.80*drop
	_sky(.06*(1-drop))
	if last:
		_sprite(DEPART,Vector2(977,645+6*sin(_t*7)),1.18,.048*sin(_t*4))
		_table(579)
		_first_bun(Vector2(746,524),.48)
		_wind._star(Vector2(224,247),19,_pulse(19.16,.73))
	_wind._glow(paper,493,Color("38172faa"),.62)
	# 两半以中缝为轴展开。印记在展开后保持静止，远处的风车继续转。
	if unfold < .997:
		var letter := Rect2(Vector2.ZERO,_letter.get_size())
		for side in [-1,1]:
			var half := Rect2(letter.position,Vector2(letter.size.x/2,letter.size.y))
			if side>0: half.position.x += half.size.x
			var offset := Vector2(-207 if side<0 else 0.0,-138)
			_c.draw_set_transform(paper,angle,Vector2(.18+.82*unfold,1)*size)
			_c.draw_texture_rect_region(_letter,Rect2(offset,Vector2(207,276)),half, Color.WHITE.lerp(Color("f4bd93"),1-unfold) if side<0 else Color.WHITE)
		_reset()
		var squeeze := .18+.82*unfold
		_wind._sprite(Wind.MILL,paper+Vector2(-26*squeeze,-5).rotated(angle)*size,.36*size,angle,Color.WHITE,1,squeeze)
	else:
		_sheet(paper,size,angle)
	for side in [-1,1]:
		if last and side==1: continue
		var p := paper+Vector2((.18+.82*unfold)*184*side,48).rotated(angle)*size
		var pinch: Rect2 = PINCH[int(_female)]
		_c.draw_set_transform(p,.03*side,Vector2(-side,1)*451.0/pinch.size.y)
		_c.draw_texture_rect_region(_palms,Rect2(-pinch.size*Vector2(.962,.145),pinch.size),pinch)
		_reset()
	_wind._star(paper+Vector2(136,39).rotated(angle)*size,15,_pulse(1.49,.49))
	if last:
		_wind._leaves(5,.7,12)


func _oven() -> void:
	var pull := _step(4.2,5.23)
	var heat := .5+.16*sin(21*_t)+.13*cos(27*_t)
	_c.draw_texture_rect(_art[4],VIEW.grow(6+17*pull),false)
	_wind._glow(Vector2(633,251),496,Color(HONEY,heat),.42)
	for i in 34:
		var f := fposmod(i*.527+_t*(.75+.21*sin(i)),1)
		var p := Vector2(615+153*cos(1.33*i)+29*f*sin(4*_t+i),273-f*(121+85*sin(i)))
		_wind._star(p,1+3*absf(cos(i)),sin(PI*f))
	var scale := 1.11+1.28*pull
	var tray := Vector2(640,360+116*pull)
	_wind._glow(tray+Vector2(0,65)*scale,289*scale,Color("280b25ed"),.33)
	_sprite(TRAY,tray,scale)
	for i in 3:
		var p := tray+Vector2(137*(i-1),-23+6*sin(i))*scale
		_wind._glow(p+Vector2(0,29)*scale,84*scale,Color("2b0d22c2"),.52)
		_sprite(BUN,p,.432*scale,i*.8)
		_wind._steam(p-Vector2(0,54*scale),.74,i*3.)
		_wind._star(p+Vector2(-24,-42)*scale,11,_pulse(4.54+i*.16,.22))


func _serve() -> void:
	_sky(.08)
	var present := _step(5.24,5.85)
	var waist := Vector2(824-45*present,710+9*sin(8*_t))
	var offer := _t>5.53
	var tilt := .062*present
	_sprite(OFFER if offer else CARRY,waist,1.39,tilt)
	var bun := waist+(Vector2(-187,-149) if offer else Vector2(-72,-123)).rotated(tilt)*1.39
	_wind._steam(bun-Vector2(0,46),.9,.3)
	_table(633)


func _give() -> void:
	var pass_bun := _step(5.91,6.40)
	var bring := _step(6.36,7.90)
	var let_go := _step(6.11,7.19)
	var lift := sin(PI*pass_bun)
	_sky(.16-.12*bring)
	_c.draw_rect(VIEW,Color("3d12363a"))
	var bun := Vector2(783,302).lerp(Vector2(594,334),pass_bun)
	bun += Vector2(-74*bring, -48*lift - 26*bring + 5*sin(4*_t))
	var palm := Vector2(716+1080*let_go,473+263*let_go-40*lift)
	_sprite(PALM,palm,2.15,.065+.15*let_go)
	var reach := _step(5.89,6.12)
	var catch := Vector2(502-658*(1-reach),485+254*(1-reach)-42*lift)
	catch += Vector2(-88*bring,32*bring)
	_wind._sprite(Wind.CUP if _female else Wind.PALM,catch,2.34+.24*bring,-.10-.24*bring)
	_wind._glow(bun,277,Color(HONEY,.37))
	_sprite(BUN,bun,1.04+.34*bring,-.12+.25*pass_bun+.14*bring)
	_wind._steam(bun-Vector2(0,123+41*bring),.83,.7)
	_wind._star(bun+Vector2(83,-99),15,_pulse(6.1,.22))
	_wind._leaves(3,.95,3.8)


func _first_bun(pos: Vector2, scale: float) -> void:
	# 已经递给主角的一只单放在小托盘里，与篮中两只分开。
	_sprite(TRAY,pos+Vector2(0,49)*scale,.92*scale)
	_sprite(BUN,pos,scale,-.26)
	_wind._steam(pos-Vector2(0,92)*scale,.42,.4)


func _request() -> void:
	var two := _step(8.60,8.93)
	_sky(.096)
	_lead(ANSWER if _t<8.85 else TWO,Vector2(478+33*two,637-18*sin(two*PI)),1.26,.05*two)
	_sprite(SURPRISE,Vector2(993,644),1.22,-.045*sin(6*_t))
	_table(566)
	_first_bun(Vector2(236,529),.50)
	if _t>8.88:
		_wind._star(Vector2(767,314),10,_pulse(9.1,.25))


func _worktop() -> void:
	_c.draw_texture_rect_region(_desk,VIEW,Rect2(202,151,1307,735))
	_c.draw_rect(VIEW,Color("802d3419"))
	_wind._glow(Vector2(83,55),563,Color("ffef9971"))
	for i in 3:
		_wind._sprite(Wind.LEAF,Vector2(91+562*i,33+14*sin(i)),.21+.11*cos(i*4),.32*i+sin(_t)*.04)


func _unpack() -> void:
	_worktop()
	_first_bun(Vector2(173,132),.53)
	var basket := Vector2(942,382)
	var box := Vector2(367,424)
	_wind._glow(basket+Vector2(0,50),364,Color("390d29cb"),.68)
	_sprite(BASKET,basket,1.20)
	_wind._glow(box+Vector2(0,82),329,Color("421228b5"),.52)
	_sprite(BOX,box,1.23)
	var ticket := Vector2(486,154)
	_sprite(TICKET,ticket,.56,-.12)
	# 每块从篮中拿起、越过篮沿、放入对应一格；原来的那一块一直留在左上。
	for i in 2:
		var start := 10.22 + i*.98
		var u := _step(start,start+.94)
		var lift := sin(PI*u)
		var from := basket + Vector2(i*208-104,-8+6*i)
		var to := box + Vector2(i*214-107,-6)
		var bun := from.lerp(to,u) - Vector2(0,128*lift)
		_wind._glow(from.lerp(to,u)+Vector2(2,31),125+50*lift,Color(PLUM,.69-.43*lift),.57)
		if _t>=start and _t<start+.98:
			var hold := _step(start,start+.14)*(1.0-_step(start+.84,start+.98))
			var palm := bun+Vector2(38+148*(1-hold),70+720*(1-hold))
			_sprite(PALM,palm,1.80,1.04+.14*lift)
		_sprite(BUN,bun,.664+.13*lift,.24-i*.62-.24*lift)
		if u==1.0: _wind._star(to+Vector2(-50,-41),11,_pulse(start+.87,.22))
	# 手指描过桌面上的叶票，随后取面包的手从叶票上方经过。
	var trace := _step(9.46,10.18)
	if _t < 10.61:
		var local := Vector2(-107*cos(TAU*trace),-53*sin(TAU*trace)).rotated(-.12)
		var p := ticket+local+Vector2(-727,234)*_step(10.18,10.61)
		_wind._sprite(Wind.LIFT if _female else Wind.POINT,p,1.63,.15)
		_wind._star(ticket+local,8,sin(PI*trace))
	var uncover := _step(9.68,10.25)
	if uncover<1:
		var cloth := basket+Vector2(617*uncover,-443*uncover)
		_sprite(CLOTH,cloth,1.45,-.075+.44*uncover)
		var grab := _step(9.46,9.8)
		_wind._sprite(Wind.BAKER,cloth+Vector2(68+394*(1-grab),-87),1.15,-.31)


# 复用开场签印的墨色爪印。笔尖往返描出爪垫和脚趾。
func _print(p: Vector2, radius: float, progress: float) -> Vector2:
	if progress>0:
		var area := Rect2(p-Vector2(1,1.1)*radius,Vector2(2*progress,2.1)*radius)
		_c.draw_texture_rect_region(_ink,area,Rect2(73,76,714*progress,754),Color("ffbf85"))
	return p + Vector2(progress*2-1,-.53*sin(TAU*progress*1.5))*radius


func _mail() -> void:
	_worktop()
	var slide := _step(12.6,13.4)
	var box := Vector2(367,424).lerp(Vector2(340,322),slide)
	var size := 1.23+.089*slide
	_wind._glow(box+Vector2(0,49),408,Color("431129ce"),.71)
	_sprite(BOX,box,size)
	for i in 2:
		_sprite(BUN,box+Vector2(i*214-107,-6),.664,.24-i*.62)
	var lid := _step(12.66,13.34)
	var cover := box+Vector2(0,-673*(1-lid))
	_sprite(TIED,cover,size+.055*(1-lid),-.17*(1-lid))
	if _t<13.67:
		_wind._sprite(Wind.BAKER,cover+Vector2(198,9)+Vector2(923,-178)*_step(13.20,13.67),1.39,-.62)
	_wind._star(box-Vector2(0,5),15,_pulse(13.34,.20))
	var tuck := _step(15.87,16.72)
	var paper := Vector2(920,329+640*(1-_step(12.96,13.64))).lerp(box+Vector2(118,-41),tuck)
	var zoom := 1.42-.82*tuck
	_sprite(PAPER,paper,zoom)
	var one := _step(13.59,13.99)
	var two := _step(14.03,14.43)
	var leaf := _step(14.43,14.94)
	var start := paper+Vector2(-84,-36)*zoom
	var small := paper+Vector2(41,-34)*zoom
	var point := start
	var target := _print(start,48*zoom,one)
	if one>0: point=target
	if _t>13.99: point = point.lerp(small,_step(13.99,14.03))
	target = _print(small,36*zoom,two)
	if two>0: point=target
	var green := paper+Vector2(-54,59)*zoom
	if leaf>0:
		# 叶票从茎到尖逐渐显形。
		var region: Rect2 = CUTS[TICKET]
		var base := green-region.size*.155*zoom
		region.size.x*=leaf
		_c.draw_texture_rect_region(_art[3],Rect2(base,region.size*.31*zoom),region)
		point = green+Vector2(-68+136*leaf,0)*zoom
	if _t>=13.35 and _t<15.27:
		var reach := 1.0-_step(13.35,13.63)+_step(14.93,15.27)
		var nib := point+Vector2(667,-145)*reach
		_sprite(PEN,nib,1.47,.23+.046*sin(_t*33))
		_wind._star(nib,5,1-reach)
	var seal := paper+Vector2(121,55)*zoom
	if _t>=15.50:
		_sprite(WAX,seal,.24*zoom)
		_wind._star(seal-Vector2(19,22),13,_pulse(15.81,.34))
	if _t>=15 and _t<16.11:
		var raised := 1.0-_step(15,15.5)+_step(15.64,16.11)
		_sprite(PRESS,seal+Vector2(337*raised,-332*raised),.99+.32*raised,.12*raised)
		if _t>=15.5:
			var ring := _step(15.5,15.88)
			_c.draw_arc(seal,36+68*ring,0,TAU,52,Color(IVORY,.81*(1-ring)),3)
	if tuck>0:
		var pinch := paper+Vector2(166*zoom,-89*zoom)
		_wind._sprite(Wind.BAKER,pinch,1.41,-.19)
		_wind._star(pinch,8,.85*sin(PI*tuck))


func _depart() -> void:
	_sky(.04)
	var up := _step(16.8,17.22)
	var laugh := 5*sin(11*_t)
	_lead(ANSWER if _t<17.55 else WAVE,Vector2(494,607+laugh),1.13,.045*sin(_t*4))
	var pivot := Vector2(953-43*up,661-61*up+4*sin(5*_t))
	var tilt := .07-.082*up+.033*sin(_t*4)
	_sprite(DEPART,pivot,1.12,tilt)
	var corner := pivot + Vector2(88,-163).rotated(tilt)
	_sprite(PAPER,corner,.13,-.34+.16*sin(13*_t))
	_sprite(WAX,corner+Vector2(12,3),.034)
	_wind._star(corner,9,_pulse(17.43,.36))
	_table(577)
	_first_bun(Vector2(617,533),.44)
	_wind._leaves(6,1.23,6.7)
