extends Node2D
## 重逢的航线。只在已解锁地区画景，沿用 1536×1024 世界坐标。
## 节点跟随地图销毁，门脚由旅行层校正。所有时间仅供表演，不推进故事或存档。
const Art := preload("res://art/life/sprites.gd")
const Roster := preload("res://art/duel/roster.gd")
const Forms := preload("res://core/forms.gd")
const BASE := Vector2(.5, 1)
const CENTER := Vector2(.5, .5)
const TOP := Vector2(.5, 0)
const HONEY := Color("ffb038")
const PEARL := Color("fffad4")
const SEA := Color("54fff2")
const FROTH := Color("d4ffff")
const ROSE := Color("ff89b4")
const ROOT := "res://art/afterglow/"
const ASSETS := {
	"platform":"res://art/isle/depot.png",
	"wind":"res://art/story/letters/tokens.png",
	"friends":"res://art/story/adopt/friends.png",
	"strait":"res://art/story/ninth/optics.png",
}
# 源图的独立透明取区。交通工具在原图格间留白处另行分行，避开下一行船旗。
const CUTS := {
	"town":["homes",Rect2(13,29,672,635)],
	"yard":["homes",Rect2(730,44,707,619)],
	"port":["homes",Rect2(1476,23,682,641)],
	"coach":["couriers",Rect2(34,99,708,329)],
	"engine":["couriers",Rect2(848,123,549,298)],
	"wagon":["couriers",Rect2(107,637,566,297)],
	"ship":["couriers",Rect2(794,507,662,456)],
	"tower":["coast",Rect2(65,15,397,482)],
	"shell":["coast",Rect2(534,67,412,394)],
	"reef":["coast",Rect2(1047,63,431,390)],
	"garden":["coast",Rect2(39,564,440,413)],
	"shoal":["coast",Rect2(562,620,374,258)],
	"lamp":["coast",Rect2(1125,528,300,453)],
	"look":["locals",Rect2(181,11,211,445)],
	"scope":["locals",Rect2(653,15,224,442)],
	"wave":["locals",Rect2(1140,10,252,447)],
	"lift":["locals",Rect2(97,488,352,506)],
	"hit":["locals",Rect2(568,552,380,443)],
	"rest":["locals",Rect2(1104,506,309,489)],
	"kite":["mementos",Rect2(52,63,464,406)],
	"bell":["mementos",Rect2(612,46,303,393)],
	"painting":["mementos",Rect2(1050,91,424,347)],
	# 故事里两块面包已分食。只取有大小爪印的箱身，留下空位。
	"seat":["mementos",Rect2(58,726,429,214)],
	"anvil":["mementos",Rect2(553,573,419,401)],
	"sister":["mementos",Rect2(1083,532,388,445)],
	"mill":["wind",Rect2(420,812,412,412)],
	"mail":["wind",Rect2(7,505,404,257)],
	"reply":["wind",Rect2(842,505,405,257)],
	"leaf":["wind",Rect2(420,0,412,405)],
	"sleep":["friends",Rect2(1037,92,471,353)],
	"paw":["friends",Rect2(525,39,460,409)],
	"ember":["friends",Rect2(34,57,413,391)],
	"boat":["strait",Rect2(1060,62,449,388)],
	"glass":["strait",Rect2(61,50,399,443)],
}
const GATES := {
	"town":"", "shore":"", "forest":"rec_done_ranger", "depot":"isle_boss",
	"yard":"rt_hangar_boss", "port":"bay_boss", "sanctum":"bay_boss", "plumetown":"sky_altar"
}
const DOOR_HEIGHT := {"town":140., "yard":150., "port":151.}
const DOOR_OFFSET := {"town":Vector2(0,-21), "yard":Vector2(0,-27), "port":Vector2(0,-24)}
var _zone := ""
var _door := Vector2.ZERO
var _clock := 0.
var _marks: Dictionary = {}
var _images: Dictionary[String, Texture2D] = {}
var _station_sign: RefCounted
var _under_signs := false
static var _bloom: GradientTexture2D


func setup(t, zone: String, door: Vector2) -> void:
	if zone != _zone:
		_images.clear()
		_clock = 0.
	_zone = zone
	_marks = t.marks
	_door = door if zone in DOOR_HEIGHT else Vector2.ZERO
	visible = zone in GATES and (t.boss_won if GATES[zone] == "" else _has(GATES[zone]))
	_order_yard()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if visible and _bloom == null:
		_bloom = GradientTexture2D.new()
		_bloom.fill = GradientTexture2D.FILL_RADIAL
		_bloom.fill_from = CENTER
		_bloom.fill_to = Vector2(1,.5)
		_bloom.width = 96
		_bloom.height = 96
		_bloom.gradient = Gradient.new()
		_bloom.gradient.offsets = PackedFloat32Array([0.,.25,.6,1.])
		_bloom.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.57),Color(1,1,1,.16),Color(1,1,1,0)])
	queue_redraw()


func _order_yard() -> void:
	# 货车应在旧站台底图和两块出口牌之间。只把自身画布放在旧场景环境层上，
	# 不移动外层节点或交互点，旅行层照常驱动本节点的 tick、可见性和释放。
	if not is_inside_tree(): return
	var parent := get_parent() as CanvasItem
	if parent == null: return
	if _under_signs:
		RenderingServer.canvas_item_set_parent(get_canvas_item(),parent.get_canvas_item())
		_under_signs = false
	if _zone != "yard" or not visible: return
	var map := parent if parent.has_method("landmarks") else parent.get_parent()
	if map == null: return
	for layer in map.get_children():
		if layer is CanvasItem and layer.get_script() == preload("res://world/ridge_ambient.gd"):
			RenderingServer.canvas_item_set_parent(get_canvas_item(),layer.get_canvas_item())
			_under_signs = true
			return


func tick(dt: float) -> void:
	if not visible or dt <= 0.: return
	var previous := floori(_clock*30.)
	_clock += dt
	if floori(_clock*30.) != previous: queue_redraw()


func _has(flag: String) -> bool:
	return _marks.get(flag, false)


func _draw() -> void:
	if not visible: return
	match _zone:
		"town": _workshop()
		"shore": _coast()
		"forest": _nest()
		"depot": _island()
		"yard": _freight()
		"port": _harbor()
		"sanctum": _temple()
		"plumetown": _clouds()


func _sheet(id: String) -> Texture2D:
	if not _images.has(id):
		_images[id] = Art._sheet(ASSETS.get(id, ROOT+id+".png"))
	return _images[id]


func _stamp(id: String, at: Vector2, high: float, pivot := BASE, angle := 0., mirror := false, ink := Color.WHITE) -> void:
	var frame: Array = CUTS[id]
	var area: Rect2 = frame[1]
	var size := area.size * (high / area.size.y)
	draw_set_transform(at.round(),angle,Vector2(-1 if mirror else 1,1))
	draw_texture_rect_region(_sheet(frame[0]),Rect2(-pivot*size,size),area,ink)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _shade(p: Vector2, w: float, h := 8.) -> void:
	draw_set_transform(p,0,Vector2(1,h/w))
	draw_circle(Vector2.ZERO,w*.5,Color("34203965"))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _light(at: Vector2, r: float, color: Color, energy := .74) -> void:
	if energy <= 0.: return
	draw_texture_rect(_bloom,Rect2(at.round()-Vector2.ONE*r,Vector2.ONE*(2*r)),false,Color(color,energy))


func _gleam(at: Vector2, size: float, tone := PEARL) -> void:
	var r := roundf(size)
	if r < 1: return
	var p := at.round()
	draw_rect(Rect2(p-Vector2(r,1),Vector2(r*2,2)),tone)
	draw_rect(Rect2(p-Vector2(1,r),Vector2(2,r*2)),tone)


func _fireflies(at: Vector2, width: float, rise: float, color: Color, amount: int) -> void:
	for i in amount:
		var f := fposmod(_clock*.27+i*.618,1.)
		var p := at + Vector2(.5*width*sin(i*5.4+f*.9)+sin(6.*f+i)*5.,-f*rise)
		var size := sin(f*PI)*(2.+float(i%3))
		_light(p,size*2.7,color,size*.14)
		_gleam(p,size,Color(color.lightened(.55),sin(f*PI)))


func _wake(at: Vector2, reach: float, tone: Color, count := 6) -> void:
	for i in count:
		var f := fposmod(.61*_clock+i*.617,1.)
		var p := at+Vector2(sin(_clock*2.+i*5.5)*reach*.34,27*f)
		var size := roundf(reach*(.14+.52*sin(f*PI))*(.8+.2*cos(i*3.)))
		draw_rect(Rect2(p.round()-Vector2(size*.5,0),Vector2(size,2)),Color(tone,.72*sin(f*PI)))


func _steam(from: Vector2, height: float, wind: float, power := 1.) -> void:
	for i in 7:
		var f := fposmod(_clock*.79+i/7.,1.)
		var p := from+Vector2(wind*f*f+sin(i*3.+f*6.)*3.,-f*height)
		var radius := 3.+f*9.
		draw_circle(p.round(),radius,Color(.8,.93,1.,.45*power*(1-f)))
		draw_circle((p-Vector2(1,3)).round(),radius*.75,Color(1.,.99,.95,.65*power*(1-f)))


func _facade() -> Vector2:
	var foot: Vector2 = _door + DOOR_OFFSET[_zone]
	var high: float = DOOR_HEIGHT[_zone]
	_shade(foot-Vector2(0,3),high*1.1,22.)
	_stamp(_zone,foot,high)
	_light(foot-Vector2(0,high*.23),high*.19,HONEY,.36+.11*sin(_clock*3.1))
	return foot


# 镇上风轮回转，师傅收了最后一锤，打瞌睡的炭团獾才肯抬爪。
func _workshop() -> void:
	if _has("rec_done_address"):
		var turn := .5-.5*cos(_clock*.95)
		var end := Vector2(1257,399) if _has("rec_address_fountain") else Vector2(984,317)
		var letter := Vector2(931,248).lerp(end,turn)-Vector2(0,88*sin(turn*PI))
		_stamp("reply" if sin(_clock*.95)>0 else "mail",letter,17,CENTER,.27*sin(_clock*2.))
		_fireflies(letter,20,14,HONEY,3)
	if _door == Vector2.ZERO: return
	var foot := _facade()
	var done := _has("room16_done_town")
	var vane := foot-Vector2(0,128)
	_steam(foot-Vector2(36,114),37.,-34.)
	if done:
		_stamp("mill",vane,34,CENTER,_clock*2.3)
		var tip := foot+Vector2(108+19*sin(_clock*1.1),-199+12*cos(_clock*1.45))
		var line := PackedVector2Array()
		for i in 15:
			var u := i/14.
			line.append(vane.lerp(tip,u)+Vector2(0.,(21.+4*sin(_clock*3.))*sin(u*PI)))
		draw_polyline(line,Color("784038cb"),1.75,true)
		_stamp("kite",tip,49,Vector2(.34,.31),.39+.17*sin(_clock*1.9))
	var beat := fposmod(_clock,4.8)
	var striker := foot+Vector2(-78,0)
	_shade(striker,33)
	var struck := beat<.29 or (beat>=.94 and beat<1.23)
	var windup := beat<1.23 or beat>4.1
	if struck:
		_stamp("hit",striker,47,Vector2(.386,1))
	elif windup:
		_stamp("lift",striker,57,BASE,-.04*sin(beat*7.))
	else:
		_stamp("rest",striker,53,BASE,.025*sin(beat*3.))
	var anvil := striker+Vector2(21,4)
	_shade(anvil,23)
	_stamp("anvil",anvil,19)
	var dt := beat if beat<.94 else beat-.94
	var source := anvil-Vector2(0,17)
	if dt < .46:
		var f := dt/.46
		_light(source,36.,HONEY,1.-f)
		for i in 7:
			var v := Vector2.from_angle(PI+PI*(i+.5)/7.)*(22.+i%3*9.)
			_gleam(source+v*f+Vector2(0,26*f*f),3.*(1.-f),PEARL if i%2 else HONEY)
	var pet := foot+Vector2(56,1)
	var hop := maxf(0.,sin((beat-1.06)*PI/.56)) if beat<1.62 else 0.
	_shade(pet,29)
	if beat>2.76 and beat<4.45:
		_stamp("sleep",pet,23+sin(beat*6.),BASE,0,true)
	else:
		_stamp("paw" if beat>.94 and beat<2.23 else "ember",pet-Vector2(0,hop*12.),31,BASE,-.1*hop,true)


# 第八次金色扫光过后，远船桅灯才给出青白色回信。
func _coast() -> void:
	var done := _has("rec_done_ninth")
	var t := fposmod(_clock,10.)
	var foot := Vector2(637,752)
	_stamp("tower",foot,127)
	var lens := foot+Vector2(2,-91)
	var sweep := fposmod(t,.85)/.85
	var pulse := pow(sin(sweep*PI),2) if t<6.8 else 0.
	_light(lens,54.,HONEY,.45+.5*pulse)
	_gleam(lens,5.+pulse*9.)
	if pulse>.01:
		var angle := .54+sweep*1.45 if int(t/.85)%2==0 else 1.99-sweep*1.45
		var ray := Vector2.from_angle(angle)
		var side := ray.orthogonal()
		var points := PackedVector2Array([lens-side*3,lens+ray*224-side*46,lens+ray*224+side*46,lens+side*3])
		var near := Color(PEARL,.7*pulse)
		var far := Color(PEARL,0.)
		draw_polygon(points,PackedColorArray([near,far,far,near]))
		_light(lens+ray*128.,40.,HONEY,pulse*.39)
	var ship := Vector2(538+30*sin(_clock*.31),897+3.*sin(_clock*2.1))
	var tilt := .03*cos(_clock*1.75)
	_shade(ship,79,10)
	_stamp("boat",ship,73,BASE,tilt)
	_wake(ship,97,FROTH,5)
	var return_light := smoothstep(7.45,7.83,t)*(1.-smoothstep(8.82,9.5,t)) if done else 0.
	if return_light>0.:
		var mast := ship+Vector2(16,-64).rotated(tilt)
		_light(mast,43,SEA,return_light)
		_gleam(mast,return_light*11.,FROTH)
		_light(ship+Vector2(16,11),23,SEA,.85*return_light)
		_wake(ship+Vector2(16,0),24*return_light,FROTH,8)
	# 有交互时主角身旁的男孩由旅行层负责。去找船长时才让他到礁边练习。
	var waiting := _has("rec_step_ninth_0") and not _has("rec_step_ninth_1") and not done
	if waiting:
		var boy := Vector2(396,746)
		var jump := maxf(0.,sin((t-6.87)*TAU)) if t>=6.87 and t<7.37 else 0.
		_shade(boy,26)
		_stamp("look" if t<1. or t>8.6 else ("scope" if t<6.87 else "wave"),boy-Vector2(0,10*jump),44)
	else:
		_stamp("glass",Vector2(394,737),39)
		var sibling := Vector2(431,753)
		var rise := maxf(0.,sin((t-7.82)*TAU)) if t>=7.82 and t<8.32 and done else 0.
		_shade(sibling,22)
		_stamp("sister",sibling-Vector2(0,9*rise),40,Vector2(.416,1),.05*sin(_clock*1.8))
		_gleam(sibling+Vector2(17,-32-9*rise),return_light*5.,FROTH)


func _nest() -> void:
	# 学徒送回的是幼虫，三只依次从原花径探出头，不新增相遇点。
	var larva := Roster.texture(Forms.art("ex42",0))
	var leaves := Art.prop("herb")
	for i in 3:
		var p := Vector2(1326+i*31,407+sin(i*1.6)*10)
		var peek := smoothstep(-.5,.7,sin(_clock*1.65-i*.93))
		var high := 24.+(6. if i==1 else 0.)
		var size := Vector2(larva.get_size().aspect(),1.)*high
		_shade(p,32.)
		draw_set_transform(p+Vector2(0.,3.-peek*12.),-.11*peek,Vector2(-1 if i==0 else 1,1))
		draw_texture_rect(larva,Rect2(-size*BASE,size),false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		draw_texture_rect(leaves,Rect2(p+Vector2(-18,-22),Vector2(38,31)),false)
	_fireflies(Vector2(1360,392),93,38,HONEY,6)


# 雾礁岛的车厢仍停在原楼梯轴线。用空轨和原景中的站棚分别作后、前景。
func _island() -> void:
	var bed := _sheet("rail")
	var patch := Rect2(0,0,694,368)
	draw_texture_rect_region(bed,patch,patch)
	var time := fposmod(_clock+.87,18.)
	var arrive := smoothstep(0.,4.4,time)*(1.-smoothstep(12.9,17.45,time))
	var x := roundf(lerpf(-628.,-2.,arrive))
	var stopped := time>=4.4 and time<=12.9
	var step := smoothstep(4.36,4.88,time)*(1.-smoothstep(12.49,12.91,time))
	var coach := Rect2(x,18,626,291)
	draw_texture_rect_region(_sheet("couriers"),coach,CUTS.coach[1])
	for offset in [117,210,307,402,549]:
		_light(Vector2(x+offset,139 if offset<500 else 128),39.,HONEY,.32+.12*sin(_clock*3.+offset))
	if _has("rec_done_seat"):
		_passenger(6,Vector2(x+309,194),49.)
		var wheel := _has("rec_seat_wheels")
		var jug := Vector2(x+331,193)
		var bump := absf(sin(_clock*6.)) if wheel else .5+.5*cos(_clock*2.)
		draw_texture_rect(Art.prop("bottle"),Rect2(jug-Vector2(8,23+bump*3),Vector2(16,24)),false)
		_gleam(jug-Vector2(4,18),bump*5.,PEARL if wheel else FROTH)
	if step>0.:
		var stairs := Rect2(454,302,74,roundf(30*step))
		draw_texture_rect_region(_sheet("platform"),Rect2(455,302,71,stairs.size.y),stairs)
	if stopped:
		_light(Vector2(493,309),52.,HONEY,.48)
		_steam(Vector2(595,293),33,21,.51)
	# 车轮、梯子都在月台上方。棚顶的斜边不应截出车身色块。
	var roof := PackedVector2Array([Vector2(0,314),Vector2(28,314),Vector2(53,282),
		Vector2(104,270),Vector2(155,278),Vector2(385,278),Vector2(380,300),
		Vector2(413,324),Vector2(413,356),Vector2(0,356)])
	_cover(bed,roof)
	# 保留旧站台的上车提示。即使列车在路上，原入口依然可用。
	if _station_sign == null:
		_station_sign = preload("res://world/isle_effects.gd").new()
		_station_sign.c = self
	_station_sign._sign(Vector2(490,215),"上车")
	_light(Vector2(870,55),28.,SEA if not stopped else HONEY)
	_light(Vector2(875,119),25.,HONEY if not stopped else SEA)
	for p in [Vector2(394,350),Vector2(1254,348),Vector2(1266,211)]:
		_light(p,51.,HONEY,.7+.08*cos(_clock*3.))
		_gleam(p,6.)
	for p in [Vector2(1072,201),Vector2(1219,200)]:
		_stamp("lamp",p,43,TOP,.055*sin(_clock*2.+p.x))
		_light(p+Vector2(0,26),45.,HONEY)
	if _has("rec_done_bell"): _station_bell()
	if _has("rec_done_bread"):
		for i in 6:
			var at := Vector2(656.+i*15,431+sin(i*2.7)*4.+i*4.)
			_track(at,i%2==0,Color("8d50379e"))
		var box := Vector2(768,463)
		_shade(box,64,12)
		_stamp("seat",box,31)
		_stamp("mail",box-Vector2(0,30),13,CENTER,-.08)
		_gleam(box+Vector2(-17,-11),3.+2.*sin(_clock*2.4))


func _passenger(index: int, at: Vector2, high: float) -> void:
	var person := Art.person(index)
	var src := person.get_size()*Vector2(1,.53)
	var size := Vector2(src.aspect(),1.)*high
	draw_texture_rect_region(person,Rect2(at-size*BASE,size),Rect2(Vector2.ZERO,src))


func _station_bell() -> void:
	var t := fposmod(_clock,5.2)
	var p := Vector2(1146,197)
	var angle := 0.
	# 两响，歇一拍，再一响。桥洞回声只留一圈很轻的亮边。
	for start: float in [0.,.59,1.77]:
		var dt := t-start
		if dt<0. or dt>1.3: continue
		angle += .54*exp(-3.1*dt)*sin(12.*dt)
		for side in [-1,1]:
			var a := 0. if side==1 else PI
			draw_arc(p+Vector2(0,35),22.+dt*27.,a-.58,a+.58,14,Color(PEARL,.8*exp(-2.45*dt)),2.,true)
		_light(p+Vector2(0,39),55.,HONEY,exp(-4*dt))
	_stamp("bell",p,46,TOP,angle)


func _track(p: Vector2, left: bool, tone: Color) -> void:
	draw_circle(p,2.8,tone)
	for i in 3:
		draw_circle(p+Vector2((5-abs(i-1))*(1 if left else -1),(i-1)*3),1.25,tone)


# 货运站的两段轨道被站房和货棚挡住，同一列车在两侧窗口依次经过。
static func train_x(time: float) -> float:
	var cycle := fposmod(time+3.8,19.)
	return roundf(lerpf(1516.,154.,smoothstep(.2,6.8,cycle)*(1.-smoothstep(12.1,18.7,cycle))))


func _track_piece(id: String, x: float, width: float, tunnel: Rect2) -> void:
	var src: Rect2 = CUTS[id][1]
	var h := roundf(width/src.size.aspect())
	var dst := Rect2(x,192-h,width,h)
	var part := dst.intersection(tunnel)
	if not part.has_area(): return
	var ratio := src.size/dst.size
	draw_texture_rect_region(_sheet("couriers"),part,Rect2(src.position+(part.position-dst.position)*ratio,part.size*ratio))


func _cover(tex: Texture2D, contour: PackedVector2Array) -> void:
	var uv := PackedVector2Array()
	for p in contour: uv.append(p/tex.get_size())
	draw_polygon(contour,PackedColorArray([Color.WHITE]),uv,tex)


func _loading_bay() -> void:
	# 让火车从布棚和站房后穿行，车窗与箱子边缘顺着屋顶轮廓消失。
	_cover(_sheet("yardbed"),PackedVector2Array([
		Vector2(617,199),Vector2(619,94),Vector2(632,99),Vector2(655,104),
		Vector2(682,92),Vector2(702,65),Vector2(729,65),Vector2(729,199)]))
	_cover(_sheet("yardbed"),PackedVector2Array([
		Vector2(1238,73),Vector2(1279,73),Vector2(1286,102),Vector2(1305,101),
		Vector2(1334,151),Vector2(1330,161),Vector2(1320,165),Vector2(1320,194),Vector2(1238,194)]))


func _freight() -> void:
	var patch := Rect2(158,0,403,198)
	draw_texture_rect_region(_sheet("yardbed"),patch,patch)
	var x := train_x(_clock)
	var staff := _has("rec_done_empty")
	var bells := _has("room16_done_yard")
	var moving := absf(train_x(_clock+.07)-x)>1.
	for aperture: Rect2 in [Rect2(117,7,585,187),Rect2(1242,58,265,136)]:
		_track_piece("engine",x,197,aperture)
		_track_piece("wagon",x+194,148,aperture)
		if staff:
			_track_piece("coach",x+339,181,aperture)
			for i in 3:
				var pos := Vector2(x+374+i*27,158)
				if aperture.grow(-10.).has_point(pos): _passenger([9,2,5][i],pos,13.)
		if bells and aperture.grow(-13.).has_point(Vector2(x+273,116)):
			_stamp("bell",Vector2(x+273,120),25,BASE,.14*sin(_clock*6.))
		if aperture.grow(-7.).has_point(Vector2(x+28,132)): _light(Vector2(x+28,132),25.,HONEY)
	_loading_bay()
	if x<542:
		_steam(Vector2(x+46,90),73.,31. if moving else 15.)
		# 连杆按轮周长转动，停靠时锁定，不随呼吸相位滑动。
		var rod := Vector2(x+73,176)+Vector2.from_angle(x/15.)*7.
		for color: Color in [Color("6b3727"),Color("f9b357")]:
			draw_line(rod,Vector2(minf(618,rod.x+68),rod.y),color,4. if color.r<.6 else 2.)
	if _door == Vector2.ZERO: return
	var foot := _facade()
	var signal_at := foot-Vector2(79,67 if not moving else 57)
	_light(signal_at,27.,ROSE if not moving else SEA)
	draw_circle(signal_at,3.,Color("ffcab0") if not moving else FROTH)
	if staff:
		_light(foot-Vector2(0,84),32,HONEY,.55+.15*sin(_clock*2.))
		_stamp("bell",foot+Vector2(46,-57),24,TOP,.16*sin(_clock*3.9))
	if bells:
		_stamp("mail",foot+Vector2(76,-34),14,CENTER,.19)
		_gleam(foot+Vector2(79,-35),3.+sin(_clock*3.))


func _coral(at: Vector2, height: float, pink: bool, mirrored := false) -> void:
	_shade(at-Vector2(0,height*.087),height*.91,height*.19)
	_stamp("garden" if pink else "reef",at,height,BASE,.019*sin(_clock*2.+at.x),mirrored)
	_light(at-Vector2(0,height*.52),height*.61,ROSE if pink else SEA,.33+.075*sin(_clock*2.+at.x))
	_fireflies(at-Vector2(0,height*.43),height*.77,height*.74,ROSE if pink else SEA,5)
	_wake(at-Vector2(0,12),height*.79,FROTH,4)


func _fish(at: Vector2, reach: float, high: float, phase: float) -> void:
	var t := _clock*.61+phase
	var pos := at+Vector2(reach*sin(t),13*cos(2*t)+3*sin(t*5.))
	_stamp("shoal",pos,high,CENTER,.15*sin(4.*t),cos(t)<0.,Color("ccfaffeb"))


func _pearl(p: Vector2, radius: float, phase: float) -> void:
	var energy := .5+.5*sin(_clock*2.4-phase)
	_light(p,radius,SEA,.52+.37*energy)
	_light(p,radius*.46,HONEY,.69)
	_gleam(p,4.+energy*7.,FROTH)


func _harbor() -> void:
	for p in [Vector2(164,109),Vector2(785,202),Vector2(1386,148)]:
		_pearl(p,64.,p.x*.004)
	for x in [315,598,958,1194,1434]:
		_light(Vector2(x,562),37,HONEY,.58+.25*sin(_clock*2.+x*.015))
		_wake(Vector2(x,711),29.,PEARL,3)
	_stamp("shell",Vector2(307,644),94)
	_stamp("shell",Vector2(1201,644),94,BASE,0,true)
	_pearl(Vector2(320,590),31.,.2)
	_pearl(Vector2(1188,590),31.,1.7)
	_coral(Vector2(288,753),105,false)
	_coral(Vector2(362,755),77,true,true)
	_coral(Vector2(1201,749),93,true)
	_coral(Vector2(1271,759),76,false,true)
	_fish(Vector2(449,793),116.,42.,0.)
	_fish(Vector2(1060,815),120.,32.,1.7)
	if _has("room16_done_port"):
		_coral(Vector2(528,741),65,false,true)
		_coral(Vector2(997,750),83,true,true)
		_coral(Vector2(1055,746),53,false)
	if _door == Vector2.ZERO: return
	var foot := _facade()
	for side in [-1,1]:
		_light(foot+Vector2(side*33,-61),31.,HONEY)
	_pearl(foot-Vector2(0,143),38.,2.1)
	if _has("room16_done_port"):
		_fireflies(foot-Vector2(0,78),91,60,SEA,14)


func _temple() -> void:
	_pearl(Vector2(522,204),64.,0.)
	_pearl(Vector2(1015,204),64.,1.7)
	# 恢复的灯流沿殿墙向两侧走，中央留给首领、星界门与台阶。
	for side in [-1,1]:
		var center := Vector2(769,0)
		var i := 0
		for d: Vector2 in [Vector2(353,251),Vector2(492,345),Vector2(520,561),
				Vector2(380,699),Vector2(175,794)]:
			var p := center+Vector2(side*d.x,d.y)
			var power := .5+.5*sin(_clock*2.4-i*1.12)
			_light(p,49.,ROSE if i%2==0 else SEA,.37+.58*power)
			_gleam(p,3.+7.*power)
			i += 1
	_coral(Vector2(166,414),112,false)
	_coral(Vector2(1377,420),130,true,true)
	_coral(Vector2(161,705),116,true)
	_coral(Vector2(1412,694),90,false,true)
	_coral(Vector2(397,860),102,false,true)
	_coral(Vector2(1095,852),98,true)
	_fish(Vector2(248,895),77.,43.,1.7)
	_fish(Vector2(1375,318),52.,38.,.3)
	if _has("rec_done_mirror"):
		var easel := Vector2(983,312)
		_shade(easel,88.)
		_stamp("painting",easel,80)
		# 小观众游到树梢便翻过身，和支线回访文字呼应。
		var time := fposmod(_clock,7.)
		var roll := smoothstep(1.5,2.5,time)+smoothstep(4.6,5.6,time)
		var fish := easel+Vector2(48*cos(TAU*time/7.),-71-17*sin(time*1.35))
		draw_set_transform(fish,PI*roll,Vector2(-1,1))
		draw_texture_rect_region(_sheet("coast"),Rect2(-17,-9,34,18),Rect2(665,621,269,139))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		_fireflies(easel-Vector2(0,17),79.,76.,HONEY,5)


func _clouds() -> void:
	# 只替换轮轴附近的静态扇叶，轮毂和《风车面包》里的铜羽图案一致。
	var patch := Rect2(68,119,211,192)
	draw_texture_rect_region(_sheet("still"),patch,patch)
	var hub := Vector2(179,214)
	_stamp("mill",hub+Vector2(3,5),195,CENTER,.66*_clock,false,Color("28132b65"))
	_stamp("mill",hub,195,CENTER,.66*_clock)
	_light(hub,31.,HONEY,.53)
	var mast := Vector2(879,354)
	var ship := Vector2(1027.+15.*sin(_clock*.39),391.+8.*cos(_clock*.41)+3.*sin(_clock*1.69))
	var angle := .043*sin(_clock*1.26)
	var stern := ship+Vector2(-46,12).rotated(angle)
	var rope := PackedVector2Array()
	for i in 13:
		var u := i/12.
		rope.append(mast.lerp(stern,u)+Vector2(0.,(34.+6.*cos(_clock*1.8))*sin(PI*u)))
	draw_polyline(rope,Color("732e25"),3.,true)
	draw_polyline(rope,Color("ffc078"),1.,true)
	_stamp("ship",ship,103,CENTER,angle)
	for lamp: Vector2 in [Vector2(-36,38),Vector2(44,38),Vector2(63,23)]:
		_light(ship+lamp.rotated(angle),26.,HONEY,.62+.12*cos(_clock*3.))
	_light(mast,39.,HONEY)
	_fireflies(stern,46.,43.,PEARL,7)
	# 远处航线走云海，避开风道、宝箱小岛与浮桥。
	var far := Vector2(70.+fposmod(_clock*29.+423.,1038.),880.+39*sin(_clock*.31))
	var opacity := smoothstep(78.,183.,far.x)*(1.-smoothstep(856.,1017.,far.x))
	_stamp("ship",far,56,CENTER,.06*cos(_clock*1.41),false,Color(1.,.92,1.,.78*opacity))
	if _has("rec_done_address"):
		var u := fposmod(_clock*.16,1.)
		var letter := Vector2(578,345).lerp(stern,u)-Vector2(0,61*sin(PI*u))
		_stamp("mail",letter,17,CENTER,.3*sin(_clock*4.),false,Color(1,1,1,minf(1.,sin(u*PI)*5.)))
	if _has("rec_done_bread"):
		var reply := Vector2(342,328)
		_stamp("reply",reply,16,CENTER,-.14)
		_track(reply-Vector2(9,1),true,Color("823831"))
		_fireflies(reply,37.,27.,HONEY,4)
