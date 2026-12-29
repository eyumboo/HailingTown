extends RefCounted
## 留给你的那块面包 · 雾礁岛站，20 秒。两片从各自的缺口对到一起，接进主角手里。
const Ink := preload("res://art/story/deer/rail_ink.gd")
const Table := "bread/table"
const Platform := "deer/platform"
const BUN := Rect2(50,18,418,445)
const NOTCH := Vector2(286,236)
const PIECE := Rect2(615,90,312,320)
const TIP := Vector2(629,241)
const WRAP := Rect2(1030,18,489,432)
const SEAL := Vector2(1444,366)
const PAPER := Vector2(1273,227)
const PAWS := [Rect2(56,682,386,210),Rect2(559,684,368,209),Rect2(1067,681,404,212)]
const NAIL := [Vector2(432,758),Vector2(918,774),Vector2(1461,764)]
const RUN := [
	Rect2(97,7,291,431),Rect2(509,5,319,432),Rect2(942,21,305,417),
	Rect2(92,447,312,435),Rect2(514,443,333,435),Rect2(974,451,281,432)]
const SIT := [Rect2(145,5,272,493),Rect2(654,5,273,493),Rect2(122,510,295,507),Rect2(632,510,294,507)]
const SEAT := [Vector2(285,360),Vector2(795,360),Vector2(259,875),Vector2(772,875)]
const SHARE := [
	Rect2(189,11,464,480),Rect2(849,11,472,480),Rect2(206,508,444,499),Rect2(822,509,533,505)]
const TAIL := [Vector2(405,462),Vector2(1069,462),Vector2(421,983),Vector2(1135,983)]
const NOSE := [Vector2(345,188),Vector2(1005,204),Vector2(334,658),Vector2(965,683)]
const NIGHT := Color("171b35")
const GILT := Color("ffb956")
const CRUMB := Color("fff6b4")
# 从上一段相认的双人图沿大鼠手指、下巴和小鼠耳缘裁开。
const PARENT := [
	Vector2(276,512),Vector2(527,512),Vector2(527,987),Vector2(192,987),Vector2(192,803),
	Vector2(248,766),Vector2(241,741),Vector2(266,721),Vector2(304,742),Vector2(279,707),
	Vector2(267,683),Vector2(266,645),Vector2(272,624)]
var ink := Ink.new()


func draw(c, t: float, hero: String) -> void:
	t = clampf(t,0.,20.)
	ink.view(c)
	if t<3.8: _station(c,t,hero)
	elif t<7.6: _overhead(c,t,hero)
	elif t<11.3: _butterfly(c,t)
	elif t<12.46: _catch(c,t,hero)
	else: _trio(c,t,hero)
	ink.finish(c,t,.94)


func _platform(c, t: float) -> void:
	c.draw_texture_rect(ink.tex(Platform),Ink.VIEW,false)
	ink.lamp(c,Vector2(854,110),126.,t,-4.)
	ink.lamp(c,Vector2(146,138),167.,t,-4.)
	ink.glow(c,Vector2(1141,275),38.,Color(GILT,.36+.14*sin(t*2.3)))
	for i in 14:
		var shimmer := sin(2.*t+i*.74)
		var pos := Vector2(1129.+sin(i*3.+t)*7.,455.+i*5.)
		c.draw_rect(Rect2(pos,Vector2(14.+7.*shimmer,2)),Color(GILT,.28+.17*shimmer))


func _walk(c, t: float, hero: String, at: Vector2, h: float, ghost:=false) -> void:
	var stop := smoothstep(2.47,2.88,t)
	var idx := (3 if hero=="c2" else 0)+(2 if stop>.53 else floori(t*5.6)%2)
	var clip: Rect2 = RUN[idx]
	var gait := (1.-stop)*absf(sin(5.6*PI*t))
	var pin := Vector2(clip.get_center().x,clip.end.y-4.)
	ink.sprite(c,"prologue/stride",clip,pin,at-Vector2(0,.028*gait*h),h/clip.size.y,
		.024*sin(5.6*PI*t)*(1.-stop)+.011*sin(3.*t),false,Color("b0dfff",.63) if ghost else Color.WHITE)


func _mat(c, at: Vector2, scale: float, tip: float) -> void:
	var pose := Transform2D(Vector2(scale,tip),Vector2(0.,scale*.26),at)
	c.draw_set_transform_matrix(ink.camera*pose)
	c.draw_texture_rect_region(ink.tex(Table),Rect2(WRAP.position-PAPER,WRAP.size),WRAP)
	ink.restore(c)


func _hold(c, at: Vector2, angle: float) -> void:
	var uv := PackedVector2Array()
	var points := PackedVector2Array()
	var tex := ink.tex("deer/mice")
	for p: Vector2 in PARENT:
		points.append(p-Vector2(370,916))
		uv.append(p/tex.get_size())
	c.draw_set_transform_matrix(ink.camera*Transform2D(angle,Vector2.ONE*.598,0,at))
	c.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,tex)
	ink.restore(c)


func _station(c, t: float, hero: String) -> void:
	var hop := smoothstep(1.16,1.97,t)
	var got := ink.pulse(t,.91,.23)
	var ease := smoothstep(.55,3.8,t)
	ink.view(c,Vector2(625.,364.).lerp(Vector2(688,403),ease),1.054+.137*ease)
	_platform(c,t)
	var approach := smoothstep(-.06,2.98,t)
	var mirror := Vector2(187.+161.*approach,383.)
	_walk(c,t,hero,mirror,104.,true)
	ink.glint(c,mirror+Vector2(20,-77),got*13.)
	ink.chest(c,Vector2(524,463),274.)
	ink.chest(c,Vector2(987,556),284.)
	var table := Vector2(761,525)
	ink.chest(c,table,316.)
	var press := ink.pulse(t,2.62,.34)
	var flutter := .029*sin(8.*t)*(1.-smoothstep(1.97,2.61,t))
	_mat(c,table-Vector2(0,9),.527,flutter)
	for side: int in [-1,1]:
		var p := table+Vector2(56.*side,-27.)
		ink.sprite(c,Table,BUN,NOTCH,p,.213,0.,side>0)
		ink.sprite(c,Table,PIECE,TIP,table+Vector2(3.*side,9.),.117,0.,side<0)
	var adult := Vector2(952.-18.*press,561.)
	ink.shadow(c,adult,121.)
	_hold(c,adult,-.24-.092*press)
	ink.glint(c,table+Vector2(90,5),8.*press)
	var little := Vector2(492.,457.).lerp(Vector2(585.,568.),hop)
	little.y-=153.*sin(PI*hop)+12.*got
	ink.shadow(c,Vector2(little.x,lerpf(461.,574.,hop)),81.-22.*sin(PI*hop))
	if hop<.02: ink.mouse(c,2,little,163.,true,.037+.093*got)
	elif hop<.97: ink.mouse(c,7,little,155.,false,.48*hop-.19)
	else:
		var land := ink.pulse(t,1.93,.18)
		ink.mouse(c,0,little,145.-17.*land+2.*sin(t*6.),true,-.054*land)
	var feet := Vector2(-117.+422.*approach,580.)
	ink.shadow(c,feet,165.)
	_walk(c,t,hero,feet,410.)
	ink.glow(c,Vector2(760,484),196.,Color(GILT,.20))


func _wood(c) -> void:
	c.draw_texture_rect_region(ink.tex(Platform),Ink.VIEW,Rect2(197,710,510,222),Color("ecc0a4"))
	c.draw_rect(Ink.VIEW,Color("431e22",.32))
	ink.glow(c,Vector2(584,347),690.,Color(GILT,.43))


# 铜羽印和纸角在同一张纹理上，沿折痕翻开时同时变化透视与亮度。
func _unfold(c, t: float) -> void:
	var open := smoothstep(3.85,4.74,t)
	if open>=1.: return
	var fold := Vector2(1195.,227.)
	var zoom := 1.89
	var origin := Vector2(1067,269)
	var tex := ink.tex(Table)
	var flap := Rect2(fold.x,WRAP.position.y,WRAP.end.x-fold.x,WRAP.size.y)
	var u := -cos(PI*.5*open)
	var edge := .163*sin(PI*open)
	var flip := Transform2D(Vector2(u,-edge)*zoom,Vector2(0,zoom),origin)
	c.draw_set_transform_matrix(ink.camera*flip)
	c.draw_texture_rect_region(tex,Rect2(flap.position-fold,flap.size),flap,
		Color("f5c49e").lerp(Color.WHITE,open))
	ink.restore(c)
	var seal := flip*(SEAL-fold)
	ink.glint(c,seal,16.*ink.pulse(t,3.9,.31))
	_paw(c,0,seal+Vector2(55.+440.*pow(open,5.),26.),1.93,true,-.24)


func _paw(c, pose: int, tip: Vector2, size: float, right: bool, angle: float) -> void:
	ink.shadow(c,tip+Vector2(68.*(1 if right else -1),46.),size*105.,.36)
	ink.sprite(c,"deer/paws",PAWS[pose],NAIL[pose],tip,size,angle,right)


func _bun(c, at: Vector2, size: float, right: bool) -> void:
	ink.shadow(c,at+Vector2(0,169.*size),size*254.,.56)
	ink.sprite(c,Table,BUN,NOTCH,at,size,0.,right)


func _piece(c, tip: Vector2, size: float, flip: bool, angle:=0.) -> void:
	var middle := tip+Vector2((-1 if flip else 1)*166.*size,0.).rotated(angle)
	ink.shadow(c,middle+Vector2(0,117.*size),size*181.,.45)
	ink.sprite(c,Table,PIECE,TIP,tip,size,angle,flip)


func _overhead(c, t: float, hero: String) -> void:
	var match := smoothstep(4.93,6.4,t)
	var withdraw := smoothstep(6.4,7.59,t)
	var push := smoothstep(4.61,5.35,t)
	var focus := smoothstep(4.4,7.58,t)
	ink.view(c,Vector2(640,360.-27.*focus),1.+.118*focus)
	_wood(c)
	ink.sprite(c,Table,WRAP,PAPER,Vector2(640,269),1.89)
	for side: int in [-1,1]:
		var right := side==1
		var notch := Vector2(640.+side*249.,291.)
		var speed := smoothstep(4.93+.09*side,6.4,t)
		var tip := Vector2(640.+side*108.,485.).lerp(notch+Vector2(-14.*side,0),speed)
		tip+=Vector2(-57.*side,3.)*withdraw
		_bun(c,notch,.716,right)
		var spin := side*(.21*withdraw-.38*(1.-speed))
		_piece(c,tip,.411,right,spin)
		var hold := tip+Vector2(90.*-side,85.)+Vector2(side*125.,445.)*(1.-push+smoothstep(6.32,6.98,t))
		if push>.001: _paw(c,1,hold,1.36 if right else 1.22,right,side*1.14)
		ink.glint(c,notch,11.*ink.pulse(t,6.4,.25))
	_unfold(c,t)
	var offer := smoothstep(5.15,5.9,t)
	if offer>.001:
		var finger := Vector2(407.,360.).lerp(Vector2(831.,362.),smoothstep(6.1,7.0,t))
		finger+=Vector2(-445.,392.)*(1.-offer+pow(withdraw,3.))
		finger.y+=97.*sin(PI*match)
		ink.hand(c,hero,2,finger,1.34,-.44)


func _crumb(c, at: Vector2, r: float) -> void:
	c.draw_circle(at,r+1.,Color("a65528"))
	c.draw_circle(at,r,Color("ffb347"))
	c.draw_rect(Rect2(at-Vector2.ONE*.75*r,Vector2.ONE*.97*r),CRUMB)


func _butterfly(c, t: float) -> void:
	var join := smoothstep(7.67,8.5,t)
	var brace := ink.pulse(t,9.49,.58)
	var effort := ink.pulse(t,9.14,.54)
	var slide := smoothstep(9.85,10.69,t)
	var release := smoothstep(10.5,11.3,t)
	ink.view(c,Vector2(640.,368.-57.*join+102.*slide),1.08+.18*join)
	_wood(c)
	var shift := Vector2(0.,89.*slide-8.*brace)
	var at := Vector2(640.+13.*effort,322.)+shift
	ink.sprite(c,Table,WRAP,PAPER,Vector2(640.,287.)+shift,2.68,.034*effort-.01*brace)
	for side: int in [-1,1]:
		var right := side>0
		_bun(c,Vector2(640.+side*516.,216.)+shift,1.03,right)
		var tip := at+Vector2(side*(2.+297.*(1.-join)),(1.-join)*(51.+side*24.))
		var spin := side*PI*(1.-join)
		var end := tip+Vector2(side*170.,0.).rotated(spin)
		var hold := end.lerp(tip+Vector2(67.*side,-77.),brace if right else .44*effort)
		hold.x+=side*(23.+501.*release)
		hold.y-=13.+slide*56.
		var pose := 0 if right and brace>.45 else 1
		_paw(c,pose,hold,1.69 if right else 1.48,right,-.079*side+.23*side*slide)
		_piece(c,tip,.65,not right,spin)
	ink.glint(c,at,16.*ink.pulse(t,8.5,.33))
	for j in 9:
		var land := smoothstep(8.43,8.89+j*.028,t)
		if land<=.01: continue
		var crumb := at+Vector2((38.*j-146.)*land,(25.+21.*sin(j*3.8))+108.*land-98.*sin(land*PI))
		_crumb(c,crumb,1.+j%3)


func _catch(c,t: float,hero: String) -> void:
	_wood(c)
	var pick := smoothstep(11.26,11.91,t)
	var rise := smoothstep(11.91,12.55,t)
	ink.sprite(c,Table,WRAP,PAPER,Vector2(666,171),2.01,.01)
	var receive := Vector2(649.,335.).lerp(Vector2(568.,236.),rise)
	var hand := receive+Vector2(-615.,401.)*(1.-pick)
	ink.hand(c,hero,1,hand,1.85,-.093)
	for side: int in [-1,1]:
		var tip := receive+Vector2(2.*side,-26.-117.*(1.-pick))
		_piece(c,tip,.51,side<0,.058*side)
		var p := tip+Vector2(side*(123.+518.*rise),-71.-75.*rise)
		_paw(c,1,p,1.72,side>0,.24*side)
	ink.glint(c,receive-Vector2(0,28),15.*ink.pulse(t,11.94,.23))


func _guest(c, index: int, at: Vector2, size: float, angle: float, small: bool) -> Transform2D:
	ink.shadow(c,at+Vector2(0,5),size*260.,.74)
	return ink.sprite(c,"bread/guests",SHARE[index],TAIL[index],at,size,angle,small)


func _trio(c,t: float,hero: String) -> void:
	var sit := smoothstep(13.02,13.53,t)
	var move := smoothstep(12.52,13.26,t)
	var thump := ink.pulse(t,13.52,.18)
	var bite := ink.pulse(t,16.63,.49)
	var brush := ink.pulse(t,17.7,.58)
	var nod := ink.pulse(t,18.46,.42)
	var watch := t>=15.8
	var zoom := smoothstep(15.8,17.31,t)-smoothstep(17.97,18.96,t)
	var lift := smoothstep(14.09,14.91,t)
	var seat := Vector2(309.,459.)
	var small := Vector2(629.+21.*move+12.*brush,497.-4.*cos(t*4.))
	var big := Vector2(827.+117.*move-86.*brush,505.+3.*sin(t*4.))
	if watch:
		ink.view(c,Vector2(640.+86.*zoom,360.-25.*zoom),1.+.167*zoom)
	else:
		var wide := smoothstep(12.66,13.84,t)
		ink.view(c,Vector2(648.-8.*wide,398.-38.*wide),1.23-.23*wide)
	_platform(c,t)
	ink.chest(c,seat,384.)
	ink.chest(c,Vector2(684,491),371.)
	ink.chest(c,Vector2(1007,497),363.)
	if t<13.07:
		var pat := ink.pulse(t,12.76,.17)+ink.pulse(t,13.,.11)
		ink.glow(c,seat,133.,Color(GILT,.44))
		ink.mouse(c,2,small,222.,true,-.53-.22*pat)
		ink.glint(c,seat+Vector2(145.,-9.),9.*pat)
	else:
		var nibble := bite>.37
		var idx := (2 if hero=="c2" else 0)+int(nibble)
		ink.shadow(c,seat,174.)
		var down := seat+Vector2(-199.,-139.)*(1.-sit)+Vector2(1.,16.*thump+2.*sin(t*3.8))
		ink.sprite(c,"bread/seated",SIT[idx],SEAT[idx],down,1.04+.018*bite,.065*(1.-sit)+.011*sin(t*3.),true)
	if lift<.41:
		if t>=13.07: ink.mouse(c,7 if lift>.01 else 0,small,216.,true,-.047*thump)
		ink.mouse(c,0,big,279.,true,.015*sin(t*5.))
		_mat(c,Vector2(814,500),.741,.013)
		_bun(c,Vector2(746.,470.).lerp(small-Vector2(33,92),lift),.319,false)
		_bun(c,Vector2(890.,451.).lerp(big-Vector2(25,117),lift),.397,true)
	else:
		var idx := 1 if bite>.37 else (2 if t<15.35 or nod>.31 else 0)
		var taller := 1 if bite>.37 else (3 if brush>.18 else (2 if t<15.46 or nod>.49 else 0))
		var rise := 44.*(1.-lift)
		small.y+=rise+8.*bite-8.*nod
		big.y+=rise+10.*bite+8.*brush
		var tiny := _guest(c,idx,small,.471,.045*bite+.015*sin(t*4.)-.057*brush,true)
		var nose: Vector2 = tiny*NOSE[idx]
		var flick := smoothstep(17.63,18.19,t)
		if t>16.58 and flick<1.:
			_crumb(c,nose+Vector2(-36.*flick,152.*flick*flick-59.*flick)-Vector2(0,6.),8.-3.*flick)
		var large := _guest(c,taller,big,.621,-.033*bite+.016*cos(t*4.)-.022*brush,false)
		if taller==3: ink.glint(c,large*Vector2(855,711),8.*ink.pulse(t,17.68,.18))
	if watch:
		ink.view(c)
		_glass(c,t)


func _glass(c,t: float) -> void:
	var leave := smoothstep(17.96,19.,t)
	if leave>=1.: return
	var x := 1327.*leave
	var pane := Rect2(52.+x,51,1176,525)
	var atlas := ink.tex(Platform)
	c.draw_rect(pane,Color("326696",.18))
	for i in 2:
		var start := Vector2(273.+x+810.*i+24.*sin(t*1.6),51.)
		for j in 2:
			var offset := Vector2(47.,0.)*j
			c.draw_line(start+offset,start+offset+Vector2(-172,525),Color("c2f1ff",.095),39.-28.*j)
	# 窗沿用原车厢四边的铜铆钉。车驶离时，透过玻璃看到的身影保持在原位置。
	c.draw_texture_rect_region(atlas,Rect2(x,0,1280,52),Rect2(151,331,520,24))
	c.draw_texture_rect_region(atlas,Rect2(x,575,1280,145),Rect2(151,508,520,52))
	c.draw_texture_rect_region(atlas,Rect2(x,51,53,525),Rect2(151,355,22,153))
	c.draw_texture_rect_region(atlas,Rect2(x+1227.,51,53,525),Rect2(649,355,22,153))
	ink.glow(c,Vector2(x+42.,329),45.,Color("b7f7ff",.14),7.)
