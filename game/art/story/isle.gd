extends RefCounted
## 一张叶子票 · 18 秒。玻璃只映出抱珠鼠自己。站灯、时刻表与左半票供后两片复用。
const Lens := preload("res://art/story/prologue/lens.gd")
const FILES := ["platform","door","cold","seek","station","look","guards"]
const LOOK := [
	Rect2(116,12,291,485),Rect2(623,4,257,495),Rect2(1136,4,235,495),
	Rect2(110,516,288,494),Rect2(584,516,297,495),Rect2(1096,525,288,486)]
const GUARD := [Rect2(63,9,484,838),Rect2(640,99,476,748),Rect2(1283,166,385,681)]
const MOUSE := [
	Rect2(41,124,408,290),Rect2(543,83,419,293),Rect2(1093,41,355,390),
	Rect2(104,522,317,407),Rect2(579,539,330,366),Rect2(1071,586,348,329)]
const NOSE := [Vector2(.90,.76),Vector2(.90,.61),Vector2(.867,.348),
	Vector2(.866,.465),Vector2(.793,.497),Vector2(.642,.567)]
const TICKET := Rect2(191,12,202,596)
const HOLES := [Vector2(262,221),Vector2(262,321)]
const CASE := Rect2(657,145,579,353)
const BOARD := Rect2(32,692,562,519)
const LAMP := Rect2(650,639,577,601)
const WALK := [Rect2(97,7,291,431),Rect2(509,5,319,432),Rect2(92,447,312,435),Rect2(514,443,333,435)]
const STAND := [Rect2(942,21,305,417),Rect2(974,451,281,432)]
const CENTER := Vector2(640,360)
const DARK := Color("12182d")
const BLUE := Color("b4e7ff")
const GOLD := Color("c18646")
const REFLECT := Color("bde2ff",.71)
const SKY := Color("dce4ff")
const FLIP := Vector2(-1,1)
const TRACK := Rect2(568,0,540,941)
var g := Lens.new("isle",FILES)


func _init() -> void:
	g.tex["stride"]=Lens.Art._sheet("res://art/story/prologue/stride.png")


func draw(c, t: float, hero: String) -> void:
	t=clampf(t,0.,17.4)
	var who:=int(hero=="c2")
	g.c=c
	if t<3.8:
		_arrive(t,who)
	elif t<7.8:
		_windows(t,who)
	elif t<10.:
		_alone(t)
	elif t<14.2:
		_wait(t,who)
	else:
		_dark(t,who)
	g.view()
	_mist(t)
	g.finish(Color("091022"))


func _mist(t: float) -> void:
	# 冷空气在两层景深里掠过，镜面特写另有附着在玻璃上的雨滴。
	var close:=t>=7.8 and t<10.
	for i in 39:
		var speed:=1.+float(i%3)
		var p:=Vector2(fposmod(119.*i-30.*t*speed,1280.),fposmod(i*429.+51.*t*speed,720.))
		var a:=.17+.11*sin(i*5.+t*3.)
		g.c.draw_line(p,p+Vector2(-1,2)*speed,Color(BLUE,a*(.52 if close else 1.)),1.)
	if close: return
	for i in 4:
		var x:=fposmod(379.*i-t*45.,1790.)-240.
		g.lit(Vector2(x,534.+38.*cos(i*2.+t)),Vector2(916.,207.),Color("addaff",.079))


func _leaf(p: Vector2, h: float, angle: float, turn:=1., light:=0., tint:=SKY) -> void:
	var img:=g.pose("station",TICKET,p,h,angle,Vector2(.72,.893),Vector2(turn,1.),tint)
	if light<=.001: return
	# 仅在透窗的时刻按实际原画两个孔心采光，不补另一半叶。
	for hole: Vector2 in HOLES:
		var center:=img*((hole-TICKET.position)/TICKET.size)
		var radius:=h*.021*sqrt(turn)
		g.lit(center,Vector2.ONE*radius*5.,Color(BLUE,.53*light))
		g.c.draw_circle(center,radius,Color("fffce3",light))
		g.glint(center,light*radius*1.6,Color("eeffff",light))


func _mouse(t: float, idx: int, feet: Vector2, h: float, tilt: float, flip:=false) -> void:
	var actor:=g.pose("seek",MOUSE[idx],feet,h,tilt,Lens.FEET,FLIP if flip else Vector2.ONE,SKY)
	var mouth: Vector2=actor*NOSE[idx]
	var droop:=.18*sin(t*9.4)
	if idx<2: droop+=.21*sin(t*20.)
	if idx==3:
		_leaf(mouth+Vector2(-14,0),h*.42,1.45+droop)
	else:
		var direction:=-1. if flip else 1.
		var angle:=2.07 if idx<2 else (2.38 if idx==5 else 1.98)
		_leaf(mouth,h*(.61 if idx<2 else .44),direction*(angle+droop))


func _train(t: float, opened: bool, offset:=0.) -> void:
	var tex: Texture2D=g.tex.door if opened else g.tex.platform
	g.c.draw_texture_rect(tex,Rect2(offset,0,1672,941),false,Color("e0edff"))
	# 以同样的窗距延长车厢，横移中途不改变站台的速度。
	for i: int in [-1,0,1,2]:
		var x:=offset+(-515. if i==-1 else 1645.+i*540.)
		g.c.draw_texture_rect_region(g.tex.platform,Rect2(Vector2(x,0),TRACK.size),TRACK,Color("e0edff"))
	for i in 7:
		g.c.draw_texture_rect_region(g.tex.platform,Rect2(-500.+i*540.,941.,540.,186.),Rect2(568,824,540,117),Color("afbfda"))
	for i in 4:
		var x:=offset+298.+540.*i
		if i==1 and opened: continue
		for j in 9:
			var q:=fposmod(j*.413+t*(.24+.067*(j%4)),1.)
			var p:=Vector2(x-170.+fmod(277.*j,332.),318.+134.*q)
			g.c.draw_line(p-Vector2(0,11.+22.*q),p,Color(BLUE,.15),1.)
			g.c.draw_circle(p,1.5,Color("dcf6ff",.63))
		g.lit(Vector2(x+109.,315.),Vector2(392.,251.),Color("97ebff",.132))
	for i in 42:
		var p:=Vector2(42.+fmod(i*428.,2866.),798.+fposmod(i*47.,112.))
		var w:=4.+7.*(.5+.5*cos(i*64.+t*4.))
		g.c.draw_rect(Rect2(p,Vector2(w,1.5)),Color(BLUE,.38))


func _door(t: float, x: float) -> void:
	var part:=smoothstep(1.1,1.75,t)
	var span:=224.*(1.-part)
	if span<1.: return
	# 两扇门贴上同一辆车的烤漆与窗框。沿导轨平移，伸进车体的部分按原宽裁去。
	for side: int in [-1,1]:
		var seam:=x+side*(224.-span)
		var start:=seam-span if side<0 else seam
		var source:=836.-span if side<0 else 836.
		g.c.draw_texture_rect_region(g.tex.platform,Rect2(start,246,span,425),Rect2(source,243,span,394),Color("cfdbf1"))
		g.c.draw_line(Vector2(seam,246),Vector2(seam,673),DARK,8.)
		g.c.draw_line(Vector2(seam+3*side,249),Vector2(seam+3*side,665),GOLD,2.)
		if span<39.: continue
		var p:=Vector2(seam+side*24,508.)
		g.c.draw_line(p,p+Vector2(0,82),DARK,14.)
		g.c.draw_line(p,p+Vector2(0,82),GOLD,8.)
		g.c.draw_line(p-Vector2(2,0),p+Vector2(-2,82),Color("ffe8a9"),2.)
		for y in [0.,82.]:
			g.c.draw_circle(p+Vector2(0,y),8.,DARK)
			g.c.draw_circle(p+Vector2(0,y),6.,GOLD)


func _arrive(t: float, who: int) -> void:
	var stop:=1.-smoothstep(-.37,.84,t)
	var shake:=g.beat(t,.86,.12)
	var approach:=smoothstep(1.27,2.41,t)
	var run:=smoothstep(1.94,3.97,t)
	var track:=smoothstep(2.46,4.26,t)
	var focus:=Vector2(801.+612.*track,590.+76.*track-3.*shake)
	g.view(focus,.884+.085*approach+.23*track,CENTER)
	_train(t,true,-209.*stop)
	var foot:=Vector2(796.+90.*approach,661.+49.*smoothstep(1.63,1.93,t)+80.*smoothstep(2.05,2.39,t))
	var h:=335.+81.*approach+sin(t*5.)*2.
	g.ground(foot+Vector2(6,2),118.,.62)
	var step:=sin(approach*TAU)*.04
	if t>=1.1 and t<2.45:
		g.pose("look",LOOK[who*3],foot,h,step,Lens.FEET,Vector2.ONE,Color("8b9ec4").lerp(SKY,approach))
	elif t>=2.45:
		g.pose("stride",STAND[who],foot,h-27.-18.*g.beat(t,2.51,.135),.03*run,Lens.FEET,Vector2.ONE,SKY)
	_door(t,835.-209.*stop)
	var x:=463.+903.*run
	g.ground(Vector2(x,817),82.,.76)
	if t<1.92:
		var anticipation:=g.beat(t,1.85,.23)
		_mouse(t,4,Vector2(x,814),153.+3.*sin(t*7.)-16.*anticipation,.043*sin(t*6.))
	else:
		_sprint(t,Vector2(x,814.),1.)


func _sprint(t: float, feet: Vector2, scale: float) -> void:
	var bounce:=absf(sin(15.*t))
	var idx:=int(bounce>.61)
	_mouse(t,idx,feet-Vector2(0,22.*bounce*scale),scale*(136.+6.*bounce),.09*sin(30.*t))
	for i in 11:
		var q:=fposmod(4.*t+.341*i,1.)
		var p:=feet+Vector2(-37.-q*(86.+i*5.),-102.*q*(1.-q))*scale
		g.c.draw_circle(p,2.5*(1.-q),Color("d4f6ff",1.-q))

func _windows(t: float, who: int) -> void:
	var hop:=clampf((t-5.86)/.54,0.,1.)
	var run:=smoothstep(4.83,6.36,t)
	var again:=smoothstep(6.78,7.86,t)
	var jump:=clampf((t-7.19)/.75,0.,1.)
	var x:=1353.+614.*run+436.*again
	var focus:=Vector2(1288.+154.*smoothstep(3.80,4.97,t)+536.*run+375.*again,
		662.-25.*smoothstep(3.8,4.53,t)-130.*hop-57.*jump)
	var zoom:=1.12+.165*g.beat(t,4.53,.65)+.34*jump
	g.view(focus,zoom,CENTER)
	_train(t,true)
	if t<4.61:
		# 沿前三秒的镜位把主角送出画面，避免车门切回车窗。
		var edge:=Vector2(886.-216.*smoothstep(3.8,4.56,t),790.)
		g.ground(edge,118.,.62)
		g.pose("stride",STAND[who],edge,388.,.03,Lens.FEET,Vector2.ONE,SKY)
	# 箱盖是第二次起跳的着地面。横向的冲量延续到第三扇车窗前。
	g.ground(Vector2(2100,815),219.,.8)
	g.pose("station",CASE,Vector2(2100,819),237.,0.,Lens.FEET,Vector2.ONE,Color("a7b9df"))
	var y:=810.-196.*hop
	g.ground(Vector2(x,y),94.,.61-.33*sin(hop*PI))
	if t<4.07:
		_sprint(t,Vector2(x,810.),1.04)
	elif t<4.96:
		var reach:=smoothstep(4.07,4.4,t)-smoothstep(4.76,4.96,t)
		var toes:=g.beat(t,4.4,.13)
		_mouse(t,2,Vector2(x,810.-14.*toes),182.+57.*reach+.75*sin(t*5.),-.14*reach)
	elif t<5.86:
		_sprint(t,Vector2(x,810.),1.04-.12*g.beat(t,5.84,.145))
	elif t<6.4:
		_mouse(t,1,Vector2(x,y-524.*hop*(1.-hop)),160.,-.51+.67*hop)
	elif t<6.95:
		var up:=smoothstep(6.4,6.57,t)
		if t<6.54:
			_mouse(t,0,Vector2(x,614.),134.-20.*g.beat(t,6.45,.07),.03)
		else:
			_mouse(t,3,Vector2(x,614.),224.*up+.5,-.04*cos(t*12.))
	elif t<7.19:
		_sprint(t,Vector2(x,614.),.998)
	else:
		var p:=Vector2(x,614.-480.*jump*(1.-jump)-42.*jump)
		if jump<.49:
			_mouse(t,1,p,152.,-.53+.47*jump)
		else:
			_mouse(t,3,p,207.+11.*jump,-.061+.082*jump)
	# 两窗间的铁柱擦过前景。
	var post_x:=1658.+.25*(1658.-focus.x)
	if post_x>focus.x-707. and post_x<focus.x+707.:
		_pillar(post_x)


func _pillar(x: float) -> void:
	# 整段取自雾礁岛的铆钉和青铜蒙皮。
	for i in 7:
		var y:=float(i)*165.
		g.c.draw_texture_rect_region(g.tex.platform,Rect2(x-27.,y,54.,165.),Rect2(545,64,48,118),Color("3a4e62"))
	g.c.draw_line(Vector2(x-28,0),Vector2(x-28,1120),DARK,7.)
	g.c.draw_line(Vector2(x+26,0),Vector2(x+26,1120),DARK,4.)
	g.c.draw_line(Vector2(x+20,0),Vector2(x+20,1120),Color("908071"),2.)


func _alone(t: float) -> void:
	# 从背后越肩对焦。远处是空座，眼睛与耷拉的耳朵都在玻璃里面。
	var bow:=smoothstep(8.21,8.62,t)
	var shift:=smoothstep(7.8,9.86,t)
	var y:=285.+9.*shift
	var crop:=Rect2(1143.+6.*shift,y,462.,260.)
	g.view()
	g.c.draw_texture_rect_region(g.tex.platform,Lens.SCREEN,crop,Color("6c859f"))
	var reflection:=Vector2(832.+14.*shift,500.+45.*bow)
	var idx:=4 if t<8.42 else 5
	g.lit(reflection-Vector2(0,206),Vector2(760,570),Color("80cbeb",.26))
	g.pose("seek",MOUSE[idx],reflection,410.-22.*bow,-.045+.099*bow,Lens.FEET,FLIP,REFLECT)
	for i in 26:
		var phase:=fposmod(i*.914+.066*t,1.)
		var p:=Vector2(fposmod(i*393.,1250.),70.+399.*phase)
		g.c.draw_line(p,p-Vector2(-1,26),Color(BLUE,.13),1.2)
		g.c.draw_circle(p,1.8,Color(BLUE,.46))
	# 把玻璃以外的车体重新叠在反射前面，窗框本身不反光。
	var sill:=(472.-y)*720./260.
	g.c.draw_texture_rect_region(g.tex.platform,Rect2(0,sill,1280,720.-sill),
		Rect2(crop.position.x,472.,462.,crop.end.y-472.),Color("9caecc"))
	for i: int in [0,1,2]:
		var x:=311.+267.*i-86.*shift
		var half:=94. if i==1 else 11.
		g.strip([Vector2(x,63),Vector2(x+half,63),Vector2(x+half-228,sill),Vector2(x-228,sill)],Color("e1ffff",.074))
	g.lit(Vector2(548,410),Vector2(647,492),Color("ceffff",.24+.07*sin(t*4.)))
	var back:=Vector2(311.+61.*shift,775.+71.*bow)

	# 票叶绕纵轴翻过去，始终保留左半叶的断边，穿孔透进窗后的冷天光。
	var turn:=smoothstep(8.27,8.96,t)
	var scale:=.075+.925*absf(cos(PI*turn))
	var side:=Color("b4a16c").lerp(Color("fffedd"),turn)
	var at:=Vector2(516.+41.*shift,419.+56.*bow)
	var angle:=1.34+.14*turn-.14*sin(PI*turn)
	_leaf(at,307.,angle,scale,smoothstep(8.64,8.94,t),side)
	g.pose("seek",MOUSE[3],back,570.-39.*bow,.17-.099*bow,Lens.FEET,Vector2.ONE,Color("8fa4d8"))
	g.glint(Vector2(834.,407.),8.*g.beat(t,9.04,.16),BLUE)


func _wait(t: float, who: int) -> void:
	var approach:=smoothstep(10.2,11.38,t)
	var kneel:=smoothstep(11.79,12.93,t)
	var lean:=g.beat(t,11.75,.82)
	var track:=smoothstep(10.61,13.98,t)
	var focus:=Vector2(998.+128.*track,586.+58.*track)
	g.view(focus,.966+.276*track,CENTER)
	_train(t,true)
	var x:=838.-652.*smoothstep(9.97,12.13,t)
	var boots:=Vector2(x,760.+32.*approach)
	g.ground(boots,97.)
	if t>10.28:
		var step:=floori((t-10.28)*5.3)%2
		g.pose("stride",WALK[who*2+step],boots-Vector2(0,absf(18.*sin(16.65*(t-10.28)))),388.,0.,Lens.FEET,FLIP,Color("bcccef"))
	else:
		g.pose("look",LOOK[who*3+2],boots,397.,
		.018*sin(t*7.),Lens.FEET,FLIP,Color("bcccef"))
	# 招手时伸向车门。看懂小乘客在等下车的人，值班员放下手，蹲到它身边。
	var pose:=0 if t<11.18 else (1 if t<12.38 else 2)
	var h:=484.-45.*lean-128.*kneel+4.*sin(t*5.)
	var foot:=Vector2(1394.-47.*approach-39.*kneel,779.)
	g.ground(foot,139.)
	var angle:=-.052*lean-.025*sin(t*5.)*(1.-kneel)
	g.pose("guards",GUARD[pose],foot,h,angle,Vector2([.62,.59,.48][pose],1.),Vector2.ONE,SKY)
	var mouse:=Vector2(1066.-35.*approach,795.)
	g.ground(mouse,92.)
	if t<10.84:
		_mouse(t,2,mouse,211.-23.*approach,.035*sin(9.*t),true)
	elif t<11.92:
		_mouse(t,5,mouse,163.+2.*sin(t*5.),.03*lean,true)
	else:
		_mouse(t,4,mouse,176.+3.*sin(t*6.),-.035*sin(4.*t),true)

func _dark(t: float, who: int) -> void:
	var pull:=smoothstep(14.32,14.54,t)-smoothstep(14.64,14.93,t)
	var reveal:=smoothstep(14.41,16.67,t)
	var turn:=smoothstep(15.27,15.86,t)
	var x:=452.+26.*turn
	var focus:=Vector2(511,205).lerp(CENTER,reveal)
	# 从没亮的灯退到海峡，窗外唯一的亮处来自云层。
	var zoom:=2.08-1.08*reveal
	focus.y=maxf(focus.y,360./zoom)
	g.view(focus,zoom,CENTER)
	g.c.draw_texture_rect(g.tex.cold,Lens.SCREEN,false)
	for i in 45:
		var p:=Vector2(377.+fposmod(i*171.,852.),446.+fposmod(i*37.,86.))
		var q:=pow(maxf(0.,cos(i*.98+t*3.9)),4.)
		g.c.draw_rect(Rect2(p,Vector2(13.*q+1.,2.)),Color(BLUE,.47*q))
	for i in 5:
		g.lit(Vector2(496.+148.*i+13.*t,216.+17.*sin(t*.7+i)),Vector2(390,81),Color("c3e6f7",.118))
	_board()
	var lamp_root:=Vector2(524,54)
	var sway:=sin(4.*t)*.025+.10*pull
	g.c.draw_line(lamp_root-Vector2(0,54),lamp_root,DARK,6.)
	g.c.draw_line(lamp_root-Vector2(1,54),lamp_root-Vector2(1,0),GOLD,2.)
	var lamp:=g.pose("station",LAMP,lamp_root,122.,sway,Vector2(.5,.075),Vector2.ONE,Color("7f91bc"))
	var top:=lamp*Vector2(.738,.635)
	var height:=386.-42.*pull
	var foot:=Vector2(x,556.)
	var hero: Rect2=LOOK[who*3+1]
	var pinch:=Vector2(.885,.095) if who==0 else Vector2(.896,.073)
	var grip:=foot+(pinch-Lens.FEET)*Vector2(hero.size.aspect(),1.)*height
	var end:=grip
	if t>=14.92:
		var age:=t-14.92
		var damp:=exp(-1.64*age)
		end=top+Vector2(27.*sin(11.*age)*damp,91.-19.*sin(age*18.)*damp)
		end=grip.lerp(end,smoothstep(14.92,15.1,t))
	g.c.draw_line(top,end,DARK,5.)
	g.c.draw_line(top,end,Color("a17251"),2.)
	g.c.draw_circle(end,8.,DARK)
	g.c.draw_circle(end,5.,GOLD)
	g.ground(foot,93.,.83)
	if t<14.97:
		g.pose("look",hero,foot,height,0.,Lens.FEET,Vector2.ONE,SKY)
	elif t<15.52:
		g.pose("stride",STAND[who],foot,374.+3.*cos(t*5.),-.035,Lens.FEET,Vector2.ONE,SKY)
	else:
		g.pose("look",LOOK[who*3+2],foot,382.+3.*cos(t*5.),.01*sin(t*5.),Lens.FEET,Vector2.ONE,SKY)
	g.ground(Vector2(687,562),80.)
	_mouse(t,4,Vector2(687,562),167.+3.*cos(t*5.),-.08*turn)


func _board() -> void:
	# 站台立架上的时刻表。后续两片共用右下角这个插槽。
	for x in [94.,276.]:
		var p:=Vector2(x,317.)
		g.c.draw_line(p,p+Vector2(0,216),DARK,19.)
		g.c.draw_line(p,p+Vector2(0,214),Color("305358"),11.)
		g.c.draw_line(p-Vector2(3,0),p+Vector2(-3,211),Color("7a8d80"),3.)
		g.c.draw_rect(Rect2(x-20.,524,40,10),DARK)
		g.c.draw_rect(Rect2(x-13.,516,26,6),Color("937558"))
	g.pose("station",BOARD,Vector2(185,293),247.,0.,Lens.CENTER,Vector2.ONE,Color("b7caec"))
