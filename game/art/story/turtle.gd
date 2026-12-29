extends RefCounted
## 海峡那头的汽笛 · 遗窟、铁桥、停电站台交叉剪辑，主角没有跟车过海。
const PARTS := preload("turtle/parts.png")
const COACH := preload("turtle/coach.png")
const BRIDGE := preload("turtle/bridge.png")
const VAULT := preload("res://ui/vault_duel.png")
const DEPOT := preload("res://art/isle/depot.png")
const MOUSE := preload("res://art/evolution/C06.png")
const STEAM := preload("eclipse/clouds.png")
const TRAVELERS := preload("mother/travelers.png")
const ACTORS := [Rect2(163,6,202,497),Rect2(145,517,231,501)]
const FRAME := Rect2(0,0,1280,720)
const I := Transform2D.IDENTITY
const GOLD := Color("ffc052")
const WHITE := Color("fff6c9")
const WATER := Color("83fff0")
const SHELL := Rect2(8,0,693,627)
const HEAD := Rect2(708,25,516,573)
const FOOT := Rect2(48,665,556,576)
const BELL := Rect2(765,684,398,534)
const WHEELS := [Vector2(335,486),Vector2(451,486),Vector2(565,486)]
const EDGE := [Vector2(0,-24),Vector2(-3,-19),Vector2(-8,-15),Vector2(-9,-12),
	Vector2(-13,-10),Vector2(-14,-5),Vector2(-16,-3),Vector2(-15,4),
	Vector2(-12,10),Vector2(-9,13),Vector2(-4,16),Vector2(0,17),
	Vector2(-.8,12),Vector2(.4,10),Vector2(-1,6),Vector2(.5,2),
	Vector2(-1,-2),Vector2(.4,-4),Vector2(-.7,-8),Vector2(.3,-13),Vector2(-.65,-16)]
const HOLES := [Vector2(-9,-5),Vector2(-9,4)]
const FUR := [Vector2(276,1004),Vector2(294,995),Vector2(327,992),Vector2(345,988),Vector2(389,990),
	Vector2(425,1006),Vector2(456,1024),Vector2(474,1065),Vector2(425,1054),Vector2(396,1040),
	Vector2(391,1028),Vector2(373,1029),Vector2(355,1044),Vector2(335,1050),Vector2(322,1045),
	Vector2(299,1046),Vector2(297,1034),Vector2(278,1028)]
const HEAD_LIGHT := Vector2(144,354)


func draw(c,t: float,hero: String) -> void:
	t=clampf(t,0.,18.)
	c.draw_set_transform_matrix(I)
	if t<4.2: _sleep(c,t)
	elif t<5.64: _listen(c,t,hero)
	elif t<7.6: _match(c,t)
	elif t<8.97: _joint(c,t)
	elif t<11.6: _crossing(c,t)
	elif t<14.5: _platform(c,t)
	else: _ticket(c,t)
	c.draw_set_transform_matrix(I)


func _place(at: Vector2,from: Vector2,zoom: float,angle:=0.) -> Transform2D:
	return Transform2D(angle,Vector2.ONE*zoom,0.,at-from.rotated(angle)*zoom)


func _spot(c,p: Vector2,r: float,color: Color,a: float) -> void:
	if a<.002: return
	for i in range(16,0,-1):
		c.draw_circle(p,r*i/16.,Color(color,a*(.089-i*.0054)))
	c.draw_line(p-Vector2(r*.78,0),p+Vector2(r*.78,0),Color(WHITE,.61*a),2.)
	c.draw_circle(p,r*.062,Color(WHITE,a))


func _beam(c,a: Vector2,b: Vector2,start: float,end: float,power: float) -> void:
	var n:=(b-a).orthogonal().normalized()
	for i in range(13,0,-1):
		var d:=n*i/13.
		var start_pts:=[a-d*start,a+d*start,b+d*end,b-d*end]
		var base:=WHITE.lerp(GOLD,.07*i)
		var bright:=Color(base,power*(.14-.008*i))
		var fade:=Color(base,0.)
		c.draw_polygon(PackedVector2Array(start_pts),PackedColorArray([bright,bright,fade,fade]))


func _ripple(c,p: Vector2,r: float,stretch: float,a: float) -> void:
	if r<1. or a<.01: return
	for k in 2:
		var line:=PackedVector2Array()
		for j in 65:
			var d:=Vector2.from_angle(j*TAU/64.)*r*(1.-.14*k)
			line.append(p+Vector2(d.x,d.y*stretch))
		c.draw_polyline(line,Color(WATER,a*(.89-.53*k)),2.5-.9*k,true)


func _cave(c,t: float,basis: Transform2D) -> void:
	c.draw_set_transform_matrix(basis)
	c.draw_texture_rect(VAULT,FRAME,false,Color("b7cbe4"))
	for i in 56:
		var down:=fposmod(t*203.+i*26.,84.)
		var offset:=Vector2(206.+fmod(i*17.9,29.),246.+down)
		if i%2: offset.x=1281.-offset.x
		c.draw_line(offset,offset+Vector2(0.,10.),Color(WATER,.42*sin(PI*down/84.)),1.+i%3)
	for i in 33:
		var bit:=Vector2(319.+fmod(131.*i+t*10.,448.),339.+fmod(i*37.1,50.))
		var fade:=maxf(.0,sin(t*2.7+i))
		c.draw_rect(Rect2(bit,Vector2(6.+(i%7)*2.,2.)),Color(WHITE,fade*.7))
	for i in 42:
		var bit:=Vector2(154.+fmod(i*47.3+t*47.,424.),fmod(i*153.4+t*39.,341.))
		c.draw_rect(Rect2(bit,Vector2.ONE*(i%3+1)),Color(WHITE,.38+.24*sin(i+t*5.)))
	c.draw_set_transform_matrix(I)


func _part(c,pose: Transform2D,rect: Rect2,tint:=Color.WHITE) -> void:
	c.draw_set_transform_matrix(pose)
	c.draw_texture_rect_region(PARTS,rect,rect,tint)
	c.draw_set_transform_matrix(I)


func _lid(c,head: Transform2D,t: float) -> void:
	var shut:=smoothstep(1.37,2.1,t)
	if shut<.01: return
	c.draw_set_transform_matrix(head)
	var upper:=PackedVector2Array()
	var lower:=PackedVector2Array()
	for j in 17:
		var f:=j/16.
		var x:=865.+65.*f
		var y:=205.-20.*f
		upper.append(Vector2(x,y-3.))
		lower.append(Vector2(x,y+(8.+22.*sin(f*PI))*shut))
	var lid:=PackedVector2Array(upper)
	for j in range(16,-1,-1): lid.append(lower[j])
	var uv:=PackedVector2Array()
	for p in lid: uv.append(Vector2(903.+(p.x-891.)*.81,339.+(p.y-199.)*.57)/PARTS.get_size())
	c.draw_polygon(lid,PackedColorArray([Color("d2967f")]),uv,PARTS)
	c.draw_polyline(upper,Color("491e28"),4.,true)
	c.draw_polyline(lower,Color("2e1727"),5.,true)
	c.draw_set_transform_matrix(I)


func _pendulum(c,base: Transform2D,at: Vector2,t: float,zoom: float) -> void:
	# 以钟环为轴，最后一次轻触后指数衰减。
	var phi:=.62*cos(4.18*t-.25)*exp(-.39*t)
	if t>=4.4: phi+=.08*sin(22.*(t-4.4))*exp(-6.*(t-4.4))
	var pose:=base*_place(at,Vector2(947,759),zoom,phi)
	_part(c,pose,BELL)
	_spot(c,pose*Vector2(916,1033),zoom*342.,GOLD,.34+.24*cos(phi*5.))


func _sleep(c,t: float) -> void:
	var rest:=smoothstep(.14,2.18,t)
	var breath:=sin((t-2.)*3.25)*smoothstep(2.,3.1,t)
	var close:=smoothstep(.42,1.92,t)*(1.-smoothstep(2.34,3.91,t))
	var camera:=_place(Vector2(640,359),Vector2(640,359).lerp(Vector2(548,354),close),1.02+.88*close)
	_cave(c,t,camera)
	c.draw_set_transform_matrix(camera*Transform2D(0.,Vector2(1.,.14),0.,Vector2(871,541)))
	c.draw_circle(Vector2.ZERO,383.,Color("181b378c"))
	c.draw_set_transform_matrix(I)
	var y:=406.+rest*27.+breath*3.
	var back:=Transform2D(0.,Vector2(-.49,.49),0.,Vector2(1215.,-42.))
	_part(c,camera*back,FOOT,Color("9283a8"))
	_part(c,camera*_place(Vector2(677.,424.),Vector2(413,819),.36,.18-.18*rest),FOOT,Color("a5a4c0"))
	var shell:=_place(Vector2(899.,y-84.),Vector2(354,389),.83,-.047*rest)
	_part(c,camera*shell,SHELL)
	_part(c,camera*_place(Vector2(1090.,387.),Vector2(423,830),.48,.14+.23*rest),FOOT,Color("d6c8d4"))
	_part(c,camera*_place(Vector2(784.+22.*rest,421.),Vector2(405,823),.46,-.19+.29*rest),FOOT)
	_pendulum(c,camera,shell*Vector2(365,529),t,.203)
	var neck:=_place(Vector2(783.-37.*rest,y-18.+rest*29.),Vector2(1070,452),.858,-.025-.68*rest)
	var head:=camera*neck
	_part(c,head,HEAD)
	_lid(c,head,t)
	_spot(c,head*Vector2(900,201),88.,GOLD,.69*(1.-smoothstep(1.24,2.1,t)))
	# 钟纹与水纹交接，第二道涟漪晚半拍。
	c.draw_set_transform_matrix(camera)
	for i in 2:
		var s:=clampf((t-2.05-i*.34)/2.32,0.,1.)
		_ripple(c,Vector2(485.+i*170.,523.+16.*i),s*188.,.144,sin(PI*s))
	c.draw_set_transform_matrix(I)


func _listen(c,t: float,hero: String) -> void:
	var rise:=smoothstep(4.38,4.89,t)
	var cant:=-.22*rise+.1*smoothstep(5.14,5.56,t)
	_cave(c,t,_place(Vector2(640,360),Vector2(701,339),1.32))
	var src: Rect2=ACTORS[int(hero=="c2")]
	var actor:=_place(Vector2(338.+rise*42.,365.-14.*rise),Vector2(255.,154.+int(hero=="c2")*514.),1.91,.19+cant)
	c.draw_set_transform_matrix(actor)
	c.draw_texture_rect_region(TRAVELERS,src,src,Color("e5e5ff"))
	c.draw_set_transform_matrix(I)
	var key:=Vector2(998.,261.-54.*rise)
	_part(c,_place(key,Vector2(332,516),1.02,-.09),SHELL)
	_pendulum(c,I,key-Vector2(12,33),t,.63)
	for j in 3:
		var q:=clampf((t-4.4-j*.084)/.93,0.,1.)
		if q>0. and q<1.:
			c.draw_arc(key+Vector2(0,164),92.+q*441.,2.77,3.74,42,Color(WHITE,(1.-q)*.88),5.-q*4.,true)
	_spot(c,key+Vector2(-41,171),172.,GOLD,1.-smoothstep(4.4,4.87,t))


func _match(c,t: float) -> void:
	var stretch:=smoothstep(6.3,7.54,t)
	for i in 68:
		var z:=i/68.
		var offset:=2.*sin(z*39.+4.*t)
		c.draw_texture_rect_region(VAULT,Rect2(0,z*720.,1280,11.3),Rect2(738.+offset,684.+z*98.,187.,1.63))
	for i in 85:
		var s:=fposmod(i*.517+t*.49,1.)
		var p:=Vector2(fmod(i*97.+t*23.,1280.),fmod(i*213.5,720.))
		c.draw_rect(Rect2(p,Vector2(16.+s*24.,4.)),Color(WATER,.48*sin(PI*s)))
	# 从同一条水纹上下半弧里抽出平行轨道。接缝特写沿这两条线接切。
	var rail:=smoothstep(6.92,7.59,t)
	var speed:=(t-7.6)*593.
	for j in 12:
		var x:=fposmod(j*144.+speed,1648.)-174.
		c.draw_rect(Rect2(x,281,64,304),Color(Color("342237"),.88*rail))
		c.draw_rect(Rect2(x+5,283,51,287),Color(Color("b06439"),.77*rail))
	for index in 2:
		var r:=(112.+(t-5.64)*99.-index*67.)*(1.+stretch*4.5)
		for sign_y: float in [-1.,1.]:
			var points:=PackedVector2Array()
			for j in 81:
				var a:=PI*j/80.
				var y:=lerpf(348.+sin(a)*r*.4*sign_y,431.+83.*sign_y,stretch)
				points.append(Vector2(640.+cos(a)*r,y))
			var alpha:=1.-index*stretch
			c.draw_polyline(points,Color(WHITE,alpha),6.+14.*stretch)
			c.draw_polyline(points,Color(GOLD,alpha*.79),3.+8.*stretch)
			c.draw_polyline(points,Color(WHITE,alpha),2.+2.*stretch)
	_spot(c,Vector2(252.+901.*stretch,348.),78.,WHITE,.82*stretch)


func _wheel(c,base: Transform2D,p: Vector2,phi: float,tint:=Color.WHITE) -> void:
	var uv:=PackedVector2Array()
	var corners:=PackedVector2Array()
	# 绕轮轴转动，保持上方车架和轴瓦静止。
	for i in 36:
		var d:=Vector2.from_angle(i*TAU/36.)*49.
		uv.append((p+d)/COACH.get_size())
		corners.append(p+d.rotated(phi))
	c.draw_set_transform_matrix(base)
	c.draw_polygon(corners,PackedColorArray([tint]),uv,COACH)


func _train(c,base: Transform2D,miles: float,t: float,detail: bool) -> void:
	c.draw_set_transform_matrix(base)
	var cab:=Rect2(25,150,783,419)
	c.draw_texture_rect_region(COACH,cab,cab)
	if not detail:
		for j in 2:
			var car:=Rect2(808.+656.*j,171.,656.,403.)
			var sway:=Vector2(0.,1.9*sin(t*11.-j*2.14))
			c.draw_texture_rect_region(COACH,Rect2(car.position+sway,car.size),car)
	var phi:=-miles/54.
	for p: Vector2 in WHEELS: _wheel(c,base,p,phi)
	var rod:=Vector2.from_angle(phi)*26.
	var a: Vector2=WHEELS[0]+rod
	var b: Vector2=WHEELS[2]+rod
	c.draw_line(Vector2(235,464),a,Color("281929"),17.)
	c.draw_line(Vector2(235,464),a,GOLD,9.)
	c.draw_line(a,b,Color("2f1a24"),18.)
	c.draw_line(a,b,Color("b8632c"),13.)
	c.draw_line(a-Vector2(0,3),b-Vector2(0,3),WHITE,4.)
	for p: Vector2 in WHEELS:
		c.draw_circle(p+rod,9.,Color("5a3021"))
		c.draw_circle(p+rod,6.,GOLD)
		c.draw_circle(p+rod,3.,WHITE)
	c.draw_set_transform_matrix(I)
	if detail: return
	for i in 21:
		var life:=fposmod(t*.61+i/21.,1.)
		var start:=Vector2(251,186)
		var offset:=Vector2(pow(life,1.21)*1359.,-life*292.-sin(PI*life)*149.+sin(i*1.63+t*4.)*11.)
		var pos:=base*(start+offset)
		var size:=Vector2(123.+511.*life,59.+173.*life)*base.get_scale().x
		var chip:=Rect2(8,9,1516,330)
		c.draw_texture_rect_region(STEAM,Rect2(pos-size*Vector2(.28,.55),size),chip,Color(1.31,1.59,1.63,.88*(1.-life)))
	var lamp:=base*HEAD_LIGHT
	_beam(c,lamp,lamp+Vector2(-584.,86.),8.,73.,.52)
	_spot(c,lamp,77.,WHITE,.99)


func _joint(c,t: float) -> void:
	var seconds:=t-8.3
	var travel:=seconds*562.
	var k:=1.79
	var bounce:=clampf(seconds/.24,0.,1.)
	var y:=514.-sin(PI*bounce)*10.
	var cam:=_place(Vector2(629.,y),Vector2(335.,539.),k)
	# 近景贴轮追拍。石拱与铁轨用桥原画的同一条接缝，中央接缝在 8.3 秒下穿前轮。
	c.draw_texture_rect_region(BRIDGE,Rect2(0,0,1280,514),Rect2(113.,154.,832.,348.),Color("c4d8ee"))
	for i in 3:
		var x:=fposmod(i*821.+travel*k,2463.)-821.
		c.draw_texture_rect_region(BRIDGE,Rect2(x,510.,822.,395.),Rect2(33.,505.,460.,166.),Color("c6bed1"))
	c.draw_rect(Rect2(0.,510.,1280.,7.),WHITE)
	c.draw_rect(Rect2(0.,518.,1280.,5.),GOLD)
	var joint:=Vector2(629.+travel*k,514.)
	c.draw_rect(Rect2(joint-Vector2(5,6),Vector2(10,31)),Color("272538"))
	c.draw_rect(Rect2(joint-Vector2(42,-7),Vector2(84,25)),Color("565162"))
	for j in [-25,25]: c.draw_circle(joint+Vector2(j,17.),6.,GOLD)
	_train(c,cam,travel,t,true)
	if seconds>=0. and seconds<.42:
		_spot(c,Vector2(628.,512.),134.,GOLD,1.-smoothstep(0.,.32,seconds))
		for i in 34:
			var f:=seconds/.42
			var p:=Vector2(631.+(140.+i*7.)*f,511.+f*(f-1.)*fmod(i*135.,537.))
			c.draw_line(p,p+Vector2(12.+i%3*9.,-3.),Color(WHITE,1.-f),1.+i%4)


func _crossing(c,t: float) -> void:
	var progress:=(t-8.97)/2.63
	var v:=progress*255.
	var zoom:=1.13-.285*smoothstep(0.,.46,progress)
	var camera:=_place(Vector2(640,399),Vector2(905.-v*.51,510.),zoom)
	c.draw_set_transform_matrix(camera)
	c.draw_texture_rect(BRIDGE,Rect2(Vector2.ZERO,BRIDGE.get_size()),false)
	for i in 98:
		var where:=Vector2(64.+fmod(i*73.+t*36.,1515.),777.+fmod(i*14.1,137.))
		var a:=maxf(.0,sin(t*4.6+i*1.68))
		c.draw_rect(Rect2(where,Vector2(5.+i%7,1.+i%4)),Color(WATER,.86*a))
	for i in 8:
		var p:=Vector2(39.+230.5*i,746.)
		for j in 9:
			var f:=fposmod(t*1.43+j/9.,1.)
			var at:=p+Vector2((j%2*2.-1.)*f*(51.+j*6.),f*(f-1.)*(98.+j*11.))
			c.draw_rect(Rect2(at,Vector2(6,4)),Color(Color.WHITE,.9*sin(PI*f)))
	c.draw_set_transform_matrix(I)
	var dist:=progress*1375.
	var engine:=_place(Vector2(1098.-dist,511.+.93*sin(t*23.)),Vector2(56,542),.49)
	_train(c,camera*engine,dist/.49,t,false)
	var sun:=camera*Vector2(376,273)
	_spot(c,sun,158.,GOLD,.77)


func _platform(c,t: float) -> void:
	var x:=smoothstep(11.6,14.5,t)
	var pass_light:=smoothstep(11.83,13.44,t)
	var camera:=_place(Vector2(640,360),Vector2(1081.-201.*x,275.+102.*x),1.54+.72*x)
	c.draw_set_transform_matrix(camera)
	c.draw_texture_rect(DEPOT,Rect2(Vector2.ZERO,DEPOT.get_size()),false,Color("404573"))
	# 雾礁岛仍停电。车前灯只扫过月台砖和木箱边缘。
	c.draw_set_transform_matrix(I)
	var center:=Vector2(1697.-796.*pass_light,210.+94.*x)
	var end:=Vector2(1007.-1482.*pass_light,840.)
	var rail_y:=center.y+201.
	for i in 3:
		c.draw_texture_rect_region(BRIDGE,Rect2(640.*i-265.*x,rail_y,641.,47.),Rect2(55.,504.,363.,26.),Color("685571"))
	c.draw_rect(Rect2(0,rail_y,1280,4),Color("9f8b84"))
	var cab:=_place(center,HEAD_LIGHT,1.08)
	c.draw_set_transform_matrix(cab)
	var region:=Rect2(27,149,776,426)
	c.draw_texture_rect_region(COACH,region,region,Color("8d7f9a"))
	for p: Vector2 in WHEELS: _wheel(c,cab,p,-pass_light*796./58.,Color("8d7f9a"))
	c.draw_set_transform_matrix(I)
	_beam(c,center,end,15.,419.,.94)
	var mouse_basis:=_place(Vector2(597.,704.-122.*smoothstep(12.3,13.42,t)+23.*smoothstep(13.93,14.48,t)),
		Vector2(311,924),.692,.075*sin(t*5.1))
	var lamp:=smoothstep(12.45,13.51,t)
	var mouse_tint:=Color("2c3153").lerp(Color("dfbfba"),lamp)
	c.draw_set_transform_matrix(mouse_basis)
	c.draw_texture_rect_region(MOUSE,Rect2(89,718,420,467),Rect2(89,718,420,467),mouse_tint)
	c.draw_set_transform_matrix(I)
	# 只让两只耳尖露出石栏，下一段才见到小乘客。
	var top:=574.-24.*x
	var stone:=Color("313057").lerp(Color("957d74"),lamp)
	c.draw_texture_rect_region(DEPOT,Rect2(0,top,1280.,231.),Rect2(662,622,418,76),stone)
	c.draw_rect(Rect2(0,top,1280,5),Color(WHITE,.43*lamp))
	_spot(c,center,198.,WHITE,.86)
	for i in 48:
		var p:=Vector2(112.+fmod(i*70.+t*51.,1217.),201.+fmod(i*53.2-t*17.,379.))
		var local:=(p.y-center.y)/maxf(end.y-center.y,1.)
		var d:=absf(p.x-lerpf(center.x,end.x,local))
		if d<326.*local: c.draw_rect(Rect2(p,Vector2(2.+i%4,2.)),Color(WHITE,.71))


func _leaf(c,pose: Transform2D,lit: float,t: float) -> void:
	# 沿用车站剪票回忆中同一片金绿左半叶。双孔只接收过路车灯。
	c.draw_set_transform_matrix(pose)
	var contour:=PackedVector2Array(EDGE)
	c.draw_colored_polygon(contour,Color("b9db53"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-1,-21),Vector2(-7,-13),Vector2(-11,-7),
		Vector2(-10,1),Vector2(-6,8),Vector2(-1,14)]),Color("e9ec79"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-13,-10),Vector2(-16,-3),Vector2(-15,4),
		Vector2(-12,10),Vector2(-4,16),Vector2(0,17),Vector2(-10,6)]),Color("739932"))
	for i in 5:
		var start:=Vector2(-1,12.-6.*i)
		var finish:=start+Vector2(-8.+absf(i-2.)*1.85,-6)
		c.draw_line(start,finish,Color("699035"),1.45)
		c.draw_line(start+Vector2(0,1),finish+Vector2(0,1),Color("fff8a1"),.76)
		for j in 3:
			var center:=start.lerp(finish,.19+.23*j)
			c.draw_line(center,center+Vector2(-1,1),Color("fff294"),.4)
	for i in EDGE.size():
		var a: Vector2=EDGE[i]
		var b: Vector2=EDGE[(i+1)%EDGE.size()]
		c.draw_line(a,b,Color("553532"),1.08)
		c.draw_line(a-Vector2(.07,0),b-Vector2(.07,0),GOLD,.52)
	c.draw_line(Vector2(-.9,-19),Vector2(-.9,16),Color("fff99e"),.86)
	for i in 2:
		var p: Vector2=HOLES[i]
		var light:=smoothstep(15.14+i*.34,15.88+i*.34,t)
		c.draw_circle(p,3.1,Color("fff7ce"))
		c.draw_circle(p,2.62,Color("4b3230"))
		c.draw_circle(p+Vector2(.09,.18),2.29,Color("4f434e").lerp(WHITE,light*.94))
		c.draw_arc(p,2.44,PI,TAU,27,Color("af663b"),.36)
	c.draw_set_transform_matrix(I)
	for i in 2:
		var p: Vector2=pose*HOLES[i]
		var power:=smoothstep(15.14+i*.34,15.88+i*.34,t)*lit
		_beam(c,p,p+Vector2(-396,157),13.,39.,.58*power)
		_spot(c,p,97.,GOLD,power)


func _paw(c,basis: Transform2D) -> void:
	var uv:=PackedVector2Array()
	c.draw_set_transform_matrix(basis)
	var fur:=PackedVector2Array(FUR)
	for j in 2:
		var finer:=PackedVector2Array()
		for i in fur.size():
			var a:=fur[i]
			var b:=fur[(i+1)%fur.size()]
			finer.append(a.lerp(b,.21))
			finer.append(a.lerp(b,.79))
		fur=finer
	for pt in fur: uv.append(pt/MOUSE.get_size())
	c.draw_polygon(fur,PackedColorArray([Color.WHITE]),uv,MOUSE)
	fur.append(fur[0])
	c.draw_polyline(fur,Color("2d1534"),1.42,true)
	c.draw_set_transform_matrix(I)


func _ticket(c,t: float) -> void:
	t=minf(t,17.4)
	var catch:=smoothstep(14.50,14.8,t)
	var settle:=sin(PI*clampf((t-14.8)/.36,0.,1.))
	var lit:=smoothstep(14.65,15.93,t)
	var wind:=(1.-smoothstep(15.,17.38,t))*sin((t-14.8)*15.)
	var dolly:=smoothstep(15.05,17.37,t)
	var world:=_place(Vector2(640,360),Vector2(640.-48.*dolly,360.),1.+.153*dolly)
	c.draw_set_transform_matrix(world)
	c.draw_texture_rect_region(DEPOT,FRAME,Rect2(565,366,417,235),Color("484876").lerp(Color("ac8267"),.62*lit))
	c.draw_set_transform_matrix(I)
	_beam(c,Vector2(1288.,-17.),Vector2(-52.,623.),52.,194.,.24+.33*lit)
	for j in 17:
		var f:=fposmod(j*.163+t*.61,1.)
		var p:=Vector2(1320.-f*1580.,fmod(j*43.4,611.)+117.*f)
		c.draw_line(p,p+Vector2(34.,-9.),Color(WHITE,.33*(1.-dolly)),1.+j%3)
	var stop:=Vector2(747.+228.*(1.-catch),361.-109.*(1.-catch)+13.*settle)
	var angle:=.79+1.19*(1.-catch)+.048*wind
	var leaf:=world*Transform2D(angle,Vector2(17.,13.2+wind*.94),0.,stop)
	var shadow:=PackedVector2Array()
	for p: Vector2 in EDGE: shadow.append(leaf*p+Vector2(-42.,27.)*(1.-.52*catch))
	c.draw_colored_polygon(shadow,Color("251b32a5"))
	_leaf(c,leaf,lit,t)
	var paw:=world*_place(stop+Vector2(94.+122.*(1.-catch),-38.-273.*(1.-catch)),Vector2(312.,1021.),3.88,-.61+.062*settle)
	_paw(c,paw)
