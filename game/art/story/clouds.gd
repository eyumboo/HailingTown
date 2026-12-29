extends RefCounted
## 浮空群岛六次路遇。所有位置从入场脚底求出，不访问精灵实例、输入或任务进度。
const Art := preload("res://art/life/sprites.gd")
const Tidal := preload("res://art/tidal/atlas.gd")
const Wind := preload("res://art/story/letters.gd")
const DURATION := 6.0
const IDS := ["cloudfield","invertwood","windgorge","boltisle","skycity","skytemple"]
const HONEY := Color("ffca51")
const SUN := Color("fffbd9")
const MOSS := Color("275647")
const MINT := Color("b8f78e")
const RED := Color("9f3826")
const JADE := Color("56eac8")
const LIGHT := Color("b9fdff")
const INK := Color("282039")
static var _icons := {}
var _c: CanvasItem
var _origin := Transform2D.IDENTITY
var _t := 0.0
var _fade := 0.0


func draw(c, id: String, at: Vector2, t: float, _hero: String) -> void:
	if t<=0.0 or t>=DURATION or id not in IDS: return
	_c = c
	_t = t
	_fade = smoothstep(.0,.48,t)*(1.0-smoothstep(5.32,6.0,t))
	# 只占主角一侧。东口往西演出，西口往东演出，主角可随时走开。
	var side := -1.0 if at.x>1418 else 1.0
	var feet := Vector2(at.x,clampf(at.y,79,987)).round()
	_origin = Transform2D(0,Vector2(side,1),0,feet)
	_c.draw_set_transform_matrix(_origin)
	match id:
		"cloudfield": _meadow()
		"invertwood": _fern()
		"windgorge": _swing()
		"boltisle": _charge()
		"skycity": _deliver()
		"skytemple": _shelter()
	_c.draw_set_transform_matrix(Transform2D.IDENTITY)
	_c = null


func _step(a: float,b: float) -> float:
	return smoothstep(a,b,_t)


func _peak(at: float,span: float) -> float:
	return 1.0-smoothstep(0,span,absf(_t-at))


func _line(a: Vector2,b: Vector2,col: Color,w:=1.0) -> void:
	_c.draw_line(a.round(),b.round(),Color(col,col.a*_fade),w)


func _dot(p: Vector2,r: float,col: Color) -> void:
	if r<.3: return
	_c.draw_circle(p.round(),r,Color(col,col.a*_fade))


func _star(p: Vector2,r: float,col:=SUN) -> void:
	if r<.8: return
	_line(p-Vector2(0,r),p+Vector2(0,r),col)
	_line(p-Vector2(r,0),p+Vector2(r,0),col)
	_dot(p,1.5,col)


func _trail(p: Vector2,phase: float,col: Color) -> void:
	if phase<=0 or phase>=1: return
	for i in 6:
		var ray := Vector2.from_angle(TAU*i/6-.8)*Vector2(1,.68)
		_star(p+ray*(3+15*phase)-Vector2(0,11*phase),2.85*sin(PI*phase),col)


# 统一缩到在地图上足够的采样量，旋转细绳与羽毛时不丢失轮廓。
static func _icon(id: int) -> Texture2D:
	if not _icons.has(id):
		var src := Art._sheet("res://art/story/letters/tokens.png").get_image().get_region(Rect2i(Wind.REGIONS[id]))
		var size := 128.0/maxi(src.get_width(),src.get_height())
		src.resize(roundi(src.get_width()*size),roundi(src.get_height()*size),Image.INTERPOLATE_LANCZOS)
		_icons[id] = ImageTexture.create_from_image(src)
	return _icons[id]


func _sprite(tex: Texture2D,p: Vector2,w: float,angle: float,mirror:=false,a:=1.0) -> void:
	if tex==null or w<=0 or a<=0: return
	var ext := tex.get_size()*(w/maxf(tex.get_width(),tex.get_height()))
	_c.draw_set_transform_matrix(_origin*Transform2D(angle,Vector2(-1 if mirror else 1,1),0,p.round()))
	_c.draw_texture_rect(tex,Rect2(-.5*ext,ext),false,Color(1,1,1,a*_fade))
	_c.draw_set_transform_matrix(_origin)


func _pet(id: String,p: Vector2,w: float,angle: float,left:=true,opacity:=1.0) -> void:
	_sprite(Tidal.texture(id,0),p,w,angle,Tidal.left(id,0)!=left,opacity)


func _shadow(p: Vector2,w: float) -> void:
	_c.draw_set_transform_matrix(_origin*Transform2D(0,Vector2(1,.24),0,p.round()))
	_dot(Vector2.ZERO,w,Color(INK,.38))
	_c.draw_set_transform_matrix(_origin)


func _meadow() -> void:
	# 一颗小瓜从草穗间弹出来。蹦荚兔追两步，鼻尖把瓜顶高，再带着它钻回草里。
	var chase := _step(.45,2.34)
	var away := _step(4.55,5.92)
	var hop := absf(sin(chase*PI*2))*12+absf(sin(away*PI*2))*14
	var nudge := _peak(2.61,.23)
	var x := 86-31*chase+33*away
	var rabbit := Vector2(x,-7-hop+4*nudge)
	for i in 6:
		var stalk := Vector2(38+i*10,-46+cos(i*1.7)*3)
		var top := stalk+Vector2(3*sin(_t*3+i*.4),-9-3*cos(i))
		_line(stalk,top,MOSS,2)
		_line(top,top+Vector2(2,-5),HONEY,2)
		_dot(top+Vector2(1,-4),1.35,SUN)
	_shadow(Vector2(x,10),15-hop*.26)
	_pet("sky02",rabbit,34,.12*sin(chase*4*PI)-.22*nudge,away==0)
	var bounce := _step(.18,2.6)
	var arc := _step(2.51,4.31)
	var melon := Vector2(70-32*bounce+34*arc+22*away,
		5-absf(sin(PI*bounce*3))*17-53*sin(PI*arc)-7*arc-hop*.52)
	melon.x -= 10*_peak(2.95,.44)
	_dot(melon,6.5,INK)
	_dot(melon,5.2,Color("ed7226"))
	_line(melon-Vector2(0,4),melon+Vector2(0,3),HONEY,2)
	_line(melon-Vector2(1,5),melon+Vector2(3,-8),MOSS,2)
	_dot(melon+Vector2(3,-8),1.7,MINT)
	_trail(Vector2(42,2),_step(2.48,3.2),HONEY)


func _bough() -> void:
	for i in 4:
		var root := Vector2(92+i*2,-43+i)
		var fork := Vector2(84+i,-59+i)
		_line(root,fork,INK,3)
		_line(fork,Vector2(59,-65),INK,3)
		_line(root,fork,RED,1.6)
		_line(fork,Vector2(59,-65),RED,1.6)
		_dot(root,3.0,MOSS)
		_dot(root-Vector2.ONE,1.3,MINT)
	_sprite(_icon(Wind.BRANCH),Vector2(67,-59),62,.02*sin(_t*3),true)


func _fern() -> void:
	# 倒悬枝梢漏下一颗露珠。卷芽猞倒挂着探头，露珠碰到叶尖后逆风飞回树冠。
	var bend := _step(.32,1.78)-_step(4.25,5.81)
	var pivot := Vector2(61,-64)
	var angle := .10*sin(2.7*_t)+.29*bend
	var end := pivot+Vector2(0,21+9*bend).rotated(angle)
	_line(pivot,end,MOSS,3)
	_line(pivot+Vector2(1,0),end+Vector2(1,0),MINT)
	_bough()
	_pet("sky06",end,36,PI+angle-.23*_peak(3,.29),false,bend)
	for j in 3:
		var p := pivot+Vector2(24-j*5,8+16*j+4*cos(_t*2.2+j))
		_sprite(_icon(Wind.LEAF),p,11+2*j,-.35*j+.26*sin(_t*2+j))
	var fall := _step(.63,2.98)
	var rise := _step(3,4.73)
	var drop := Vector2(79,-53).lerp(Vector2(47,-9),fall*fall).lerp(Vector2(83,-64),rise)
	if rise<1:
		_dot(drop,4.0,INK)
		_dot(drop,3.0,JADE)
		_dot(drop-Vector2.ONE,1.35,SUN)
	_trail(Vector2(47,-11),_step(2.95,3.71),LIGHT)


func _swing() -> void:
	# 勾勾懒抓住藤钩摆荡。两次掠过最低点时卷起峡谷红叶。
	var pivot := Vector2(63,-68)
	var angle := -.58*cos((_t-.22)*3.08)
	var rope := 45.0+.9*cos(_t*6.16)
	var end := pivot+Vector2(0,rope).rotated(angle)
	_bough()
	var last := pivot
	for i in 9:
		var u := (i+1)/9.0
		var p := pivot.lerp(end,u)+Vector2(2*sin(6*u+_t),0)
		_line(last,p,MOSS,3)
		_line(last+Vector2.RIGHT,p+Vector2.RIGHT,MINT)
		if i%3==0:
			_dot(p+Vector2(3,1),2.1,MOSS)
			_dot(p+Vector2(4,0),1.4,MINT)
		last=p
	_pet("sky12",end+Vector2(0,8),33,.41*angle, sin((_t-.22)*3.08)<0)
	_shadow(Vector2(end.x,13),10+absf(angle)*5)
	for i in 6:
		var u := fposmod(_t*.43+i/6.0,1)
		var p := Vector2(31+61*u,16-17*u-8*sin(TAU*u+i))
		_sprite(_icon(Wind.LEAF),p,8+4*sin(PI*u),6*u+i,false,sin(PI*u))


func _charge() -> void:
	# 晶角羔把两点微光连到浮晶上，弧光沿导线汇合再散开。
	var charge := _step(1.0,2.66)*(1-_step(3.55,5.29))
	var foot := Vector2(69,12)
	var head := foot+Vector2(0,-21-7*_peak(2.76,.29))
	_shadow(foot,16)
	_pet("sky16",head,40,-.095*cos(2.4*_t))
	for side in [-1,1]:
		var gem := Vector2(64+26*side,-37-11*charge+4*cos(3*_t+side))
		var size := 6+2*charge
		for j in 2:
			var color := INK if j==0 else (LIGHT if side==1 else JADE)
			var r := size-1.5*j
			_c.draw_colored_polygon(PackedVector2Array([gem+Vector2(0,-r),gem+Vector2(.64*r,0),
				gem+Vector2(0,r),gem-Vector2(.64*r,0)]),Color(color,_fade))
		_star(gem,3+charge,SUN)
		if charge>.02:
			var cap := Vector2(64,-62)
			var previous := gem
			for i in 9:
				var f := (i+1)/9.0
				var p := gem.lerp(cap,f)+Vector2(0,sin(f*PI)*4*sin(i*13+floorf(_t*15.)))
				_line(previous,p,Color(INK,.71*charge),3)
				_line(previous,p,Color(LIGHT,charge))
				previous=p
	_star(Vector2(64,-62),7*charge)
	_trail(Vector2(64,-55),_step(2.63,3.41),HONEY)


func _deliver() -> void:
	# 城门的风铃轮流轻响，信封离地绕过第二只铃，又落在铜羽印旁。
	var first := _peak(1.33,1.04)
	var second := _peak(3.75,1.07)
	_shadow(Vector2(64,-4),37)
	# 门柱和铜钉固定横梁，信经过时两串流苏错开摆动。
	for x in [31,97]:
		_line(Vector2(x,-68),Vector2(x,-4),INK,6)
		_line(Vector2(x,-68),Vector2(x,-4),RED,4)
		_line(Vector2(x-1,-67),Vector2(x-1,-7),HONEY)
		for y in [-55,-11,-6]:
			_line(Vector2(x-4,y),Vector2(x+4,y),INK,4)
			_line(Vector2(x-3,y),Vector2(x+3,y),HONEY,2)
		_dot(Vector2(x,-70),5,INK)
		_dot(Vector2(x,-70),4,HONEY)
		_dot(Vector2(x-1,-71),1.5,SUN)
	_line(Vector2(33,-66),Vector2(95,-66),INK,4)
	_line(Vector2(33,-67),Vector2(95,-67),HONEY,1)
	for i in 2:
		var intensity := first if i==0 else second
		var base := Vector2(44+39*i,-66)
		var angle := (.12+.39*intensity)*sin(_t*8+i)
		var pos := base+Vector2(0,17).rotated(angle)
		_sprite(_icon(Wind.BELL),pos,36,angle)
		_trail(pos+Vector2(0,9),_step(1.36+2.39*i,2.1+2.39*i),HONEY)
	var u := _step(1.22,3.75)
	var v := _step(3.75,5.26)
	var note := Vector2(45,-5).lerp(Vector2(82,-23),u)-Vector2(10*sin(PI*u),17*sin(PI*u))
	note = note.lerp(Vector2(59,-6),v)+Vector2(12*sin(v*PI),0)
	_shadow(Vector2(note.x,1),12)
	_sprite(_icon(Wind.LETTER),note,26,.45*sin(7.0*_t)*(u-v)+.1)
	_star(note-Vector2(0,2),5*_peak(5.21,.53))


func _shelter() -> void:
	# 棉抱仔从廊柱后探出。它抱住风里的一小团绒羽，缩回原位。
	var enter := _step(.42,1.91)-_step(4.76,5.97)
	var catch := _step(2.35,3.21)
	var cub := Vector2(87-21*enter,-3-9*enter-6*_peak(2.9,.42))
	_shadow(Vector2(cub.x,9),14)
	_pet("sky20",cub,38,-.21*_peak(3.07,.52)+.12*sin(3*_t),true,.13+.87*enter)
	var feather := Vector2(42,-64).bezier_interpolate(Vector2(118,-56),Vector2(7,-39),cub+Vector2(-12,6),_step(.22,3.0))
	_sprite(_icon(Wind.FEATHER),feather,24-5*catch,.71*sin(_t*4)*(1-catch)+.43*catch)
	_trail(cub+Vector2(-10,1),_step(3.05,3.84),SUN)
