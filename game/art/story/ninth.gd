extends RefCounted
## 第九道光 · 18 秒。灯塔的最后两扫、浪尖、船灯各有独立的时钟。
const Ink := preload("res://art/story/deer/rail_ink.gd")
const Sea := preload("res://art/story/crab.gd")
const Child := "ninth/count"
const Optics := "ninth/optics"
const NIGHT := Color("061330")
const ICE := Color("8efaff")
const WHITE := Color("e6ffff")
const WET := Color("c7c4ff")
const BRASS := Color("ffc367")
const ROCKS := Rect2(1031,678,495,213)
const SPRAY := Rect2(515,650,504,217)
const RING := Rect2(520,28,493,458)
const CAP := Rect2(16,570,454,423)
const BOAT := Rect2(1050,54,460,400)
const LENS := Vector2(640,339)
const EIGHT := Rect2(1084,3,377,469)
const NINE := Rect2(74,514,398,472)
const LEAD := [Rect2(141,15,292,487),Rect2(572,25,392,473),
	Rect2(114,521,291,492),Rect2(555,532,412,481)]
const BASE := [Vector2(261,488),Vector2(765,481),Vector2(265,1005),Vector2(766,1000)]
# 末镜的挥臂按肘缝分层。手和手腕绕实际的袖口转，留出几像素袖子覆盖接缝。
const WAVE := [
	[Rect2(1145,4,254,499),Vector2(1247,493),Vector2(1328,118),Vector2(1356,46)],
	[Rect2(1126,514,289,504),Vector2(1244,1010),Vector2(1336,632),Vector2(1367,547)],
	[Rect2(1126,513,312,503),Vector2(1270,1004),Vector2(1345,645),Vector2(1382,555)]]
var ink := Ink.new()
var sea := Sea.new()


func draw(c, t: float, hero: String) -> void:
	t = clampf(t,0.,18.)
	ink.view(c)
	if t<3.6: _shore(c,t,hero)
	elif t<7.8: _seven_eight(c,t)
	elif t<11.2: _through(c,t,false)
	elif t<13.45: _nine(c,t,hero)
	elif t<14.6: _through(c,t,true)
	else: _bye(c,t,hero)
	ink.finish(c,t,.08)


func _stones(c, t: float, washing: float) -> void:
	ink.sprite(c,Optics,ROCKS,Vector2(1281,744),Vector2(332,468),2.07,0.,true)
	ink.sprite(c,Optics,ROCKS,Vector2(1281,744),Vector2(815,542),1.79)
	var rim := Vector2(1000.+112.*sin(t*1.65),542.+13.*cos(t))
	ink.sprite(c,Optics,SPRAY,Vector2(763,792),rim,.7+.12*sin(t*2.6),.03,true,Color("cfcdff",.63))
	if washing>.01:
		sea._foam(c,t,522.,514.+58.*washing,411.,.46*washing)


func _shore(c,t: float, hero: String) -> void:
	var rise := smoothstep(.12,2.05,t)
	var settle := smoothstep(.53,1.,t)
	var knee := smoothstep(1.06,1.62,t)
	var lift := 1.-smoothstep(.23,2.22,t)
	var cam := Vector2(452,486).lerp(Vector2(640,360),rise)
	ink.view(c,cam,1.82-.82*rise)
	sea._sea(c,t,326.,1.5*lift)
	_stones(c,t,lift)
	var who := (2 if hero=="c2" else 0)+(1 if knee>.54 else 0)
	var companion := Vector2(273+36*knee,564)
	ink.shadow(c,companion,190.,.88)
	var size := 1.05-.185*knee-.037*ink.pulse(t,1.59,.17)
	ink.sprite(c,"adopt/family",LEAD[who],BASE[who],companion,size,
		.026+.047*sin(PI*knee)+.009*cos(t*4.),true,WET)
	var at := Vector2(658.,571.-13.*(1.-settle)+5.*ink.pulse(t,1.,.09))
	ink.shadow(c,at,216.)
	var tremble := .043*sin(t*15.)*(1.-settle)+.006*cos(t*2.8)
	var scope := ink.sprite(c,Child,Rect2(45,8,446,481),Vector2(244,477),at,.928,tremble,false,Color("e5d0fc"))
	var glass := scope*Vector2(460.,69.+13.*(1.-settle)*sin(t*10.))
	ink.glow(c,glass,36.,Color(BRASS,.56))
	ink.glint(c,glass,5.+10.*ink.pulse(t,1.,.24),Ink.LIGHT)
	ink.glint(c,scope*Vector2(324,134),11.*ink.pulse(t,1.,.18))
	if lift>.001:
		var wave := Vector2(528.+650.*(1.-lift),634.-53.*(1.-lift))
		ink.sprite(c,Optics,SPRAY,Vector2(763,792),wave,1.72*lift+.36,.02,false,Color(WET,lift*.94))
		ink.sprite(c,Optics,SPRAY,Vector2(763,792),wave-Vector2(418.,-7.),1.09*lift+.32,
			-.045,true,Color(WET,lift*.76))


func _seven_eight(c, t: float) -> void:
	var count := 4. if t<4.8 else 5.6
	var light := ink.pulse(t,count,.49)
	var progress := smoothstep(3.6,7.8,t)
	var cross := smoothstep(count-.46,count+.46,t)
	sea._sea(c,t,366.,.42)
	var arch := Vector2(1170,330)
	if light>.005:
		sea._rays(c,Vector2(-32,92.+cross*190.),Vector2(1320,98.+cross*470.),4.,130.,light)
		ink.glow(c,arch,136.,Color(BRASS,light*.78))
	var tremble := .01*sin(3.*t)+.013*light
	var glass := Vector2(801.+46*progress,281.+3.*sin(4.*t))
	var close := ink.sprite(c,Child,Rect2(524,18,489,446),Vector2(986,210),
		glass,1.812+.11*progress,tremble,false,Color("b8a8dd").lerp(Color("ffead6"),light))
	var eye := close*Vector2(777,206)
	if light>.001:
		sea._rays(c,Vector2(-30,86.+200.*cross),glass,116.,19.,.55*light)
		ink.glow(c,eye,127.,Color(BRASS,.72*light))
		ink.glint(c,eye,14.*light)
		sea._flash(c,glass,113.*light,light)
	var reach := smoothstep(6.01,6.86,t)
	var caught := ink.pulse(t,6.85,.26)
	if reach>.001:
		var lid := Vector2(1465.,744.).lerp(Vector2(1057.,355.),reach)
		lid+=Vector2(-27.*caught+5.*sin(t*5.),-58.*sin(PI*reach)-7.*caught)
		ink.sprite(c,Optics,CAP,Vector2(365,680),lid,1.31,-.22+.095*reach,true,WET)
		ink.glint(c,lid+Vector2(-52,-70),8.*caught)


# 由船体的晃动矩阵计算桅灯和短倒影，船在浪后，回光保持常亮。
func _boat(c,t: float,at: Vector2,size: float,energy: float) -> Vector2:
	var level := at.y
	at.y+=sin(t*3.8)*11.*size
	var pose := ink.sprite(c,Optics,BOAT,Vector2(1276,436),at,size,
		.046*sin(t*2.5),false,Color("555c9c"))
	var lamp := pose*Vector2(1368,110)
	c.draw_set_transform_matrix(ink.camera*pose)
	c.draw_rect(Rect2(1349,96,39,27),NIGHT)
	ink.restore(c)
	var wake := maxf(.23,size)
	for j in 8:
		var x := at.x+(215.-j*47.)*size
		var y := at.y+sin(t*3.+j*.73)*4.*wake
		c.draw_rect(Rect2(x-46.*size,y-2.,55.*size,4.*wake),Color("5174b4",.64))
	if energy>.002:
		var r := (23.+72.*size)*energy
		ink.glow(c,lamp,1.66*r,Color(ICE,.62*energy))
		ink.glow(c,lamp,.52*r,Color(ICE,.99*energy))
		ink.glint(c,lamp,r*(.302+.19*ink.pulse(t,10.48,.31)),WHITE)
		ink.glow(c,lamp,r*.82,Color(ICE,.9*energy),.055)
		for j in 14:
			var rip := fposmod(.47*j+.85*t,1.)
			var w := (2.+13.*rip)*wake
			var y := level+wake*(5.+169.*rip)
			var x := lamp.x+sin(j*7.2+t*5.)*rip*21.*wake
			c.draw_rect(Rect2(x-w,y,2.*w,2.+wake),Color(WHITE,energy*(1.-rip)*.79))
	return lamp


func _rim(c, radius: float, a: float) -> void:
	if a<=0. or radius>780.: return
	c.draw_arc(LENS,(radius+1019.)*.5,-.01,TAU+.01,128,Color(NIGHT,a),1020.-radius)
	ink.sprite(c,Optics,RING,Vector2(768,255),LENS,radius/147.,0.,false,Color("aaa6d3",a))
	ink.glow(c,LENS+Vector2(-.67,-.59)*radius,.44*radius,Color(WHITE,.14*a),.31)


func _through(c,t: float,second: bool) -> void:
	var steady := smoothstep(7.8,8.82,t)
	var power := smoothstep(10.365,10.438,t)
	var arch := Vector2(.8*(1488.-32.-22.*sin(t*.32)),353.)
	var zoom := 6.12 if second else 5.26+.22*steady
	var eye := Vector2(LENS.x+42.*(1.-steady)+sin(t*3.)*6.,397.-(389.-arch.y)*zoom+6.*cos(t*3.6))
	c.draw_rect(Ink.VIEW,NIGHT)
	c.draw_set_transform(eye-arch*zoom,0,Vector2.ONE*zoom)
	sea._sea(c,t,389.,.65)
	ink.restore(c)
	c.draw_rect(Ink.VIEW,Color("101139",.24))
	var drift := (t-10.)*13.
	var origin := Vector2(602.+drift,432.+5.*cos(t*2.3))
	_boat(c,t,origin,.603 if second else .493,power)
	var roll := ink.pulse(t,8.03,.54)
	var steep := ink.pulse(t,10.27,.65)
	var wave := Vector2(527.+57.*(t-8.),598.-121.*roll-71.*steep)
	ink.sprite(c,Optics,SPRAY,Vector2(763,792),wave,1.48+.21*roll,.016,false,Color("939cd4"))
	if roll>.001:
		ink.glint(c,wave+Vector2(80,-83),21.*ink.pulse(t,8.,.15))
		for j in 18:
			var f := (t-7.94-fmod(.034*j,.08))/.57
			if f<0. or f>1.: continue
			var p := Vector2(598.+(j*17.-138.)*f,400.+f*(157.*f-79.-j*3.))
			c.draw_rect(Rect2(p,Vector2.ONE*(2.+j%4)),Color(Ink.LIGHT,1.-f))
	_rim(c,300.+4.*sin(t*3.),1.)


func _nine(c, t: float, hero: String) -> void:
	sea._sea(c,t,395.,.4)
	var nine := t>=11.6
	var glint := ink.pulse(t,11.65,.36)
	var offer := smoothstep(12.15,12.98,t)
	var start := Vector2(571.,276.).lerp(Vector2(383.,260.),offer)
	start.y+=5.*sin(t*3.)-16.*glint
	var face := ink.sprite(c,Child,NINE if nine else EIGHT,
		Vector2(275,686) if nine else Vector2(1291,175),start,
		1.66-.045*offer+.1*glint,-.036-.038*glint+.048*offer,false,Color("eedbfe"))
	for eye: Vector2 in ([Vector2(244,684),Vector2(308,678)] if nine else [Vector2(1267,176),Vector2(1328,166)]):
		ink.glint(c,face*eye,6.+5.*glint,ICE)
	if nine:
		ink.glint(c,face*Vector2(434,765),19.*glint,WHITE)
	if offer>.001:
		var scope := ink.sprite(c,Optics,Rect2(51,37,421,464),Vector2(224,223),
			Vector2(1110,964).lerp(Vector2(942,475),offer),1.42,.07-.16*offer,true,WET)
		var hold := scope*Vector2(139,151)
		var get_it := smoothstep(12.65,13.41,t)
		ink.hand(c,hero,0,hold+Vector2(487,298)*(1.-get_it),1.13,.07,true)
		ink.glint(c,scope*Vector2(426,116),13.*offer,ICE)


func _wave(c, index: int, at: Vector2, size: float, elbow: float, lean: float) -> void:
	var region: Rect2 = WAVE[index][0]
	var feet: Vector2 = WAVE[index][1]
	var joint: Vector2 = WAVE[index][2]
	var cat := Child if index==2 else "bread/seated"
	var split := joint-Vector2(23,0)
	var tex := ink.tex(cat)
	var base := ink.camera*Transform2D(lean,Vector2.ONE*size,0,at)
	var inked := Color("b5b4ed") if index==2 else Color("a5a6e0")
	c.draw_set_transform_matrix(base)
	var left := Rect2(region.position,Vector2(split.x-region.position.x,region.size.y))
	var right := Rect2(split,region.end-split)
	for clip: Rect2 in [left,right]:
		c.draw_texture_rect_region(tex,Rect2(clip.position-feet,clip.size),clip,inked)
	var arm := Rect2(Vector2(split.x,region.position.y),Vector2(region.end.x-split.x,split.y-region.position.y+9.))
	c.draw_set_transform_matrix(base*Transform2D(elbow,joint-feet))
	c.draw_texture_rect_region(tex,Rect2(arm.position-joint,arm.size),arm,inked)
	ink.restore(c)


func _bye(c, t: float, hero: String) -> void:
	var widen := smoothstep(14.6,15.21,t)
	var last := smoothstep(16.4,17.86,t)
	var fly := smoothstep(15.06,15.88,t)
	var jump := sin(fly*PI)
	var light := Vector2(1034.+32.*(t-15.),352.)
	var center := light.lerp(Ink.MID,widen).lerp(Vector2(683,305),last)
	ink.view(c,center,1.+3.*(1.-widen)+.29*last)
	sea._sea(c,t,347.,.76)
	_boat(c,t,light,.135-.016*(t-14.6),1.)
	_stones(c,t,0.)
	var high := Vector2(305.,586.)
	var low := Vector2(662.,572.-jump*115.)
	ink.shadow(c,high,168.)
	ink.shadow(c,Vector2(659,575),111.-42.*jump)
	var who := int(hero=="c2")
	if t<15.37:
		ink.sprite(c,"mother/travelers",Sea.ACTORS[who],Vector2(272,489+515*who),high,1.04,.016,false,WET)
	else:
		var lift := smoothstep(15.37,15.69,t)
		_wave(c,who,high,1.06,.58*(1.-lift)+.259*sin(10.*t),.013*sin(5.*t))
	if t<15.2:
		ink.sprite(c,Child,Rect2(621,505,267,503),Vector2(702,998),low,.745,
			.013+.075*ink.pulse(t,15.07,.18),false,WET)
	elif t<15.62:
		ink.sprite(c,"crab/child",Sea.KID[2],Vector2(1535,733),low,.514,.076*sin(10.*t),false,WET)
	else:
		_wave(c,2,low,.779,.33*sin(t*13.),.024*cos(t*6.))
	ink.view(c)
	if widen<1.: _rim(c,300.+535.*widen,1.-widen*widen)
