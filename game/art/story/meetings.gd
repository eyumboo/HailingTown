extends RefCounted
## 四次路遇。坐标取进图时的脚下，所有动作只从绝对秒求得。
## 右侧给短演出，正中给主角，左侧给跟随伙伴和返程门牌。
const Art := preload("res://art/life/sprites.gd")
const Forms := preload("res://art/evolution/atlas.gd")
const DURATION := 6.0
const IDS := ["meadow","forest","yard","port"]
const LETTERS := "res://art/story/letters/tokens.png"
const CUT := {
	"mill":Rect2i(420,812,412,412), "letter":Rect2i(7,505,404,257),
	"wind":Rect2i(842,505,405,257), "bell":Rect2i(949,0,196,231),
	"silk":Rect2i(994,229,126,199), "leaf":Rect2i(420,0,412,405),
}
const INK := Color("242039")
const WOOD := Color("793738")
const COPPER := Color("cd612d")
const GOLD := Color("ffbc40")
const SUN := Color("ffea8c")
const MILK := Color("ffffeb")
const DEEP := Color("114b60")
const JADE := Color("207663")
const MINT := Color("75ecc7")
const SURF := Color("89f6ff")
const FOAM := Color("e9fffc")
static var _tiles := {}
var _c: Node2D
var _root := Transform2D.IDENTITY
var _t := 0.0
var _alpha := 0.0


func draw(c, id: String, at: Vector2, t: float, _hero: String) -> void:
	if t<=0.0 or t>=DURATION or id not in IDS: return
	_c=c
	_t=t
	_alpha=smoothstep(0.0,.42,t)*(1.0-smoothstep(5.35,DURATION,t))
	var anchor := at.round()
	anchor.y=clampf(anchor.y,78,988)
	# 靠右重播时把整组动作搬到身左，保留信封的铜羽方向和叶票左半的两个孔。
	if at.x>1430: anchor.x-=129.
	_root=Transform2D(0.0,anchor)
	_local()
	match id:
		"meadow": _wind_box()
		"forest": _chimes()
		"yard": _tickets()
		"port": _drift()
	_c.draw_set_transform_matrix(Transform2D.IDENTITY)
	_c=null


# 缩出只在两倍地图相机下使用的小图，避免从四百像素的图集直接旋转采样时闪烁。
static func _tile(key: String) -> Texture2D:
	if _tiles.has(key): return _tiles[key]
	if CUT.has(key):
		# 图集只读回一次，缓存保留六张小纹理，原图随调用结束释放。
		var sheet := Art._sheet(LETTERS).get_image()
		for id: String in CUT: _tiles[id]=_small(sheet.get_region(CUT[id]))
	elif key=="grub":
		_tiles[key]=_small(Forms.piece("ex42_0").get_image())
	else:
		_tiles[key]=_small(Art.prop(key).get_image())
	return _tiles[key]


static func _small(src: Image) -> Texture2D:
	var scale := 96.0/maxi(src.get_width(),src.get_height())
	src.resize(roundi(src.get_width()*scale),roundi(src.get_height()*scale),Image.INTERPOLATE_LANCZOS)
	src.generate_mipmaps()
	return ImageTexture.create_from_image(src)


func _local(p:=Vector2.ZERO, angle:=0.0, scale:=Vector2.ONE) -> void:
	_c.draw_set_transform_matrix(_root*Transform2D(angle,scale,0.0,p))


func _tint(color: Color, strength:=1.0) -> Color:
	return Color(color,color.a*clampf(_alpha*strength,0.0,1.0))


func _sprite(key: String, p: Vector2, width: float, angle:=0.0,
		pivot:=Vector2(.5,.5), stretch:=1.0, shade:=Color.WHITE) -> void:
	if width<=.05 or shade.a<=.0: return
	var tex := _tile(key)
	var size := Vector2(width,width/tex.get_size().aspect()*stretch)
	_local(p,angle)
	_c.draw_texture_rect(tex,Rect2(-size*pivot,size),false,_tint(shade))
	_local()


func _bar(a: Vector2,b: Vector2,hue: Color,width:=1.0) -> void:
	_c.draw_line(a,b,_tint(hue),width)


func _spot(p: Vector2,r: float,hue: Color) -> void:
	_c.draw_circle(p,r,_tint(hue))


func _glint(p: Vector2, radius: float, color:=SUN) -> void:
	if radius<.48: return
	var q := p.round()
	_spot(q,radius*1.32,Color(color,.15))
	_bar(q-Vector2(0,radius),q+Vector2(0,radius),color,1.45)
	_bar(q-Vector2(radius*.74,0),q+Vector2(radius*.74,0),MILK,1.45)
	_spot(q,1.22,MILK)


func _shadow(p: Vector2, size: float, strength:=.3) -> void:
	_local(p,0.,Vector2(1.,.22))
	_spot(Vector2.ZERO,size,Color(INK,strength*.53))
	_spot(Vector2.ZERO,size*.76,Color(INK,strength*.73))
	_local()


func _pulse(when: float, width: float) -> float:
	return 1.0-smoothstep(0.0,width,absf(_t-when))


func _progress(lo: float,hi: float) -> float:
	return smoothstep(lo,hi,_t)


func _arc(p: Vector2, r: float, from: float, to: float, color: Color, w:=1.0) -> void:
	_c.draw_arc(p,r,from,to,13,_tint(color),w,true)


# 草原 · 带轮的风车匣。轴上有一个偏心销，每转一圈就提起一次锁扣。
func _wind_box() -> void:
	var roll := 1.0-_progress(.0,.96)+_progress(4.83,6.)
	var x := 61.+22.*roll
	# 三次扣响与 RoadScene 的 1.18、2.50、3.82 秒一致，信飞出后叶轮慢慢停住。
	var coast := clampf(_t-3.82,0.,1.6)
	var phase := (minf(_t,3.82)-1.18+coast*(1.-coast/3.2))*TAU/1.32
	var turn := 1.0
	for beat in [1.18,2.50,3.82]:
		if _t>=beat: turn=_t-beat
	var tap := exp(-turn*8.0)*sin(turn*15.0)
	var lift := 4.2*tap
	var body := Vector2(x,7.-lift-sin(roll*PI*3.)*1.5)
	var hub := body+Vector2(3,-43)
	_shadow(Vector2(x,13),21.)
	for i in 12:
		var f := fposmod(_t*.43+i*.618,1.)
		var p := Vector2(29.+72.*f,-55.+fposmod(i*23.1,70.)+sin(f*TAU+i)*4.)
		var len := 4.*sin(f*PI)
		_bar(p-Vector2(len,1),p+Vector2(len,0),Color(SUN,sin(f*PI)*.75),1.3)
	for i in [-1,1]:
		var wheel := Vector2(x+11.*i,7.)
		_spot(wheel,6.4,INK)
		_spot(wheel,5.1,COPPER)
		_spot(wheel,3.7,WOOD)
		for arm in 3:
			var ray := Vector2.RIGHT.rotated(roll*3.4+PI*arm/3.)*4.6
			_bar(wheel-ray,wheel+ray,GOLD,1.1)
		_spot(wheel,1.6,SUN)
	_bar(body,hub,INK,5.)
	_bar(body,hub,COPPER,3.)
	_bar(body-Vector2.RIGHT,hub-Vector2.RIGHT,SUN)
	_sprite("chest",body,31.,-.04*tap,Vector2(.5,.96))
	var pin := hub+Vector2.DOWN.rotated(phase)*7.
	var lock := body+Vector2(-3,-13.+3.*cos(phase)-lift)
	_sprite("mill",hub,35.,phase)
	_bar(pin,lock,WOOD,2.5)
	_bar(pin,lock,GOLD,1.1)
	_spot(pin,2.,WOOD)
	_spot(pin,1.15,MILK)
	_spot(lock,3.4,WOOD)
	_spot(lock,2.5,GOLD)
	_glint(lock,6.*exp(-turn*6.))
	for j in 5:
		var f := clampf(turn*1.55,0.,1.)
		var angle := .55+j*.51
		var q := lock+Vector2.from_angle(-angle)*f*23.+Vector2(0,9.*f*f)
		_glint(q,2.*sin(f*PI))
	# 第三次开合带出信纸，铜羽朝外。飞纸跟着风离开，不产生可捡物。
	if _t>3.82:
		var u := _progress(3.82,5.82)
		var p := Vector2(56,-11).bezier_interpolate(Vector2(22,-14),Vector2(36,-71),Vector2(91,-57),u)
		_sprite("letter",p,23.*_progress(3.82,4.15),-.53+u*1.03,Vector2(.5,.5),.85+.15*cos(15.*u))


# 森林 · 月斑绒虫把一端丝线往下踩，另一端隔一拍才跟着响。
func _chimes() -> void:
	var arrive := _progress(.0,.9)*(1.-_progress(5.0,6.))
	var hop := _pulse(1.19,.34)+_pulse(3.26,.34)
	var bend := _pulse(1.55,.27)+_pulse(3.62,.27)
	var left := Vector2(45,-36.-5.*arrive+3.*bend)
	var right := Vector2(84,-39.-4.*arrive-1.5*bend)
	var twig := Vector2(100,-48.-8.*arrive)
	var end := Vector2(30,left.y+1.)
	_shadow(Vector2(77,10),25.,.3)
	# 长在旧树桩上的侧枝，树根始终贴着地面，横枝承住两串铃。
	_sprite("burrow",Vector2(88,15),29.,0.,Vector2(.5,1.))
	var base := Vector2(88,-5.)
	var knee := Vector2(95,-23.+1.2*bend)
	var fork := Vector2(90,-36.)
	for layer in 4:
		var tint: Color = [INK,WOOD,Color("a94d26"),Color("f7a944")][layer]
		var width: float = [9.,7.5,4.6,1.3][layer]
		var dx := Vector2(-.61*layer,0.)
		_bar(base+dx,knee+dx,tint,width)
		_bar(knee+dx,fork+dx,tint,width*.82)
		_bar(fork+dx,twig+dx,tint,width*.54)
	for n in 3:
		_bar(Vector2(88,-33.+n*2.),Vector2(95,-36.+n*2.),GOLD if n!=1 else COPPER,1.65)
	_sprite("herb",Vector2(92,-5),20.5,.13*sin(_t*3.),Vector2(.5,.94))
	_sprite("herb",Vector2(79,9),15.,-.42,Vector2(.5,.9))
	for hue in [INK,WOOD,GOLD]:
		var w := 4.6 if hue==INK else (3.3 if hue==WOOD else .82)
		var offset := Vector2(0,-1.) if hue==GOLD else Vector2.ZERO
		var prev := end+offset
		for point in [left,Vector2(62,-46.+bend),right,twig]:
			_bar(prev,point+offset,hue,w)
			prev=point+offset
	_bar(Vector2(63,-45),Vector2(69,-52),WOOD,2.6)
	var leaves := [Vector2(35,left.y-2.),Vector2(94,twig.y),Vector2(89,right.y-4.),Vector2(69,-53)]
	for i in leaves.size():
		_sprite("leaf",leaves[i],12.+i*.9,.91*i+sin(_t*3.+i)*.19,Vector2(.5,.5),.78,Color("ffd97d"))
	# 两次落脚，两个回答。铜铃与下方绸带的相位略错开。
	for i in 2:
		var origin := left if i==0 else right
		var angle := 0.
		var tassel := 0.
		for beat in [1.55,3.62]:
			var d: float = _t-beat-i*.63
			if d<=0.: continue
			var force := 1. if i==0 else -.95
			angle+=force*.48*sin(d*10.)*exp(-d*2.25)
			tassel+=force*.61*sin(d*10.-.78)*exp(-d*2.)
			if d<.75:
				var f := d/.75
				var face := 0. if i==0 else PI
				for k in 2:
					_arc(origin+Vector2(0,13),9.+f*15.+k*3.,face-.69,face+.69,Color(SUN if i==0 else SURF,1.-f),1.52)
				_glint(origin+Vector2(3,15),5.7*(1.-f))
		var tilt := angle+.042*sin(_t*4.2+i)
		var bead := origin+Vector2(0,17.).rotated(tilt)
		_sprite("silk",bead,9.,tilt+tassel,Vector2(.42,.03),1.0,Color.WHITE if i==0 else Color("ffd08c"))
		_sprite("bell",origin,16.,tilt,Vector2(.48,.035))
	var p := left+Vector2(6.+31.*(1.-arrive)+2.*sin(_t*5.),-9.*hop)
	_sprite("grub",p,21.+2.*bend,-.12+.13*hop,Vector2(.5,.94),1.-.1*bend)
	# 余音拖远，顺着汽笛的方向吹走两片树叶。
	for j in 2:
		var f := _progress(4.21+j*.23,5.8+j*.11)
		if f>0. and f<1.:
			var q := Vector2(37+60*f,-18.+j*17.-9.*sin(PI*f))
			_bar(q-Vector2(10.,.9),q,Color(FOAM,.67*sin(f*PI)),1.2)
			_sprite("leaf",q,9.*sin(f*PI),f*5.,Vector2(.5,.5),.75)


# 货运站 · 站长剪票的回忆。左半打两孔，沿主脉分开，两张票向不同方向飘走。
const EDGE := [Vector2(0,-24),Vector2(3,-19),Vector2(8,-15),Vector2(9,-12),
	Vector2(13,-10),Vector2(14,-5),Vector2(16,-3),Vector2(15,4),
	Vector2(12,10),Vector2(9,13),Vector2(4,16),Vector2(0,17)]
const HOLES := [Vector2(-9,-5),Vector2(-9,4)]
const TIMES := [1.48,2.27]


func _half(at: Vector2, angle: float, sign_x: int) -> void:
	_local(at,angle,Vector2(sign_x,1))
	var points := PackedVector2Array(EDGE)
	_c.draw_colored_polygon(points,_tint(Color("b9db53") if sign_x<0 else Color("7ec34b")))
	var highlight := PackedVector2Array([Vector2(0,-22),Vector2(7,-13),Vector2(11,-7),
		Vector2(10,1),Vector2(6,8),Vector2(0,14)])
	_c.draw_colored_polygon(highlight,_tint(Color("e9ec79") if sign_x<0 else Color("b3da52")))
	# 叶肉的浅色沿叶脉生长，外沿用小面积冷色折面留住厚度。
	var back := PackedVector2Array([Vector2(13,-10),Vector2(16,-3),Vector2(15,4),
		Vector2(12,10),Vector2(4,16),Vector2(0,17),Vector2(10,6)])
	_c.draw_colored_polygon(back,_tint(Color("739932") if sign_x<0 else Color("418647")))
	for i in 5:
		var k := Vector2(1,11.-6.*i)
		var ray := Vector2(7.5-absf(i-2.)*1.5,-5.)
		var wedge := PackedVector2Array([k,k+ray,k+Vector2(0,-3.8)])
		_c.draw_colored_polygon(wedge,_tint(Color("fff49d") if sign_x<0 else Color("dce768")))
		_bar(k+Vector2(3,-1),k+Vector2(5,-1.3),Color("83a73a"))
	for i in points.size()-1:
		_bar(points[i],points[i+1],INK,2.6)
		_bar(points[i]-Vector2(.54,0),points[i+1]-Vector2(.54,0),GOLD,1.1)
	for j in 5:
		var vein := Vector2(1,13.-6.*j)
		_bar(vein,vein+Vector2(8.-absf(j-2.)*1.85,-6),Color("699035"),1.35)
		_bar(vein-Vector2.UP,vein+Vector2(6.-absf(j-2.)*1.45,-4),SUN,.84)
	_bar(Vector2(0,-23),Vector2(0,21),WOOD,1.6)
	_bar(Vector2(1,-19),Vector2(1,19),SUN,.9)
	if sign_x<0:
		for i in 2:
			if _t<TIMES[i]: continue
			var hp: Vector2=HOLES[i]
			hp.x=-hp.x
			_spot(hp,3.3,MILK)
			_spot(hp-Vector2(.4,.35),2.6,INK)
			_arc(hp,2.3,PI,TAU,COPPER,1.1)
	_local()


func _punch_base(slide: float, press: float) -> void:
	# 套着铁箍的漆木底座，叶柄从中间送进，分票时让开轨道。
	var shadow := Color("1b253c")
	var rail := Color("386070")
	var face := Color("a3c7b7")
	var p := Vector2(66,10.+press)
	_local(p,0.,Vector2(1.,.9+.1*press))
	_c.draw_rect(Rect2(-25,-6,47,10),_tint(shadow))
	_c.draw_rect(Rect2(-23,-8,44,7),_tint(WOOD))
	_c.draw_rect(Rect2(-24,-6,45,3),_tint(COPPER))
	_c.draw_rect(Rect2(-22,-7,41,1),_tint(SUN))
	for x in [-21,17]:
		_c.draw_rect(Rect2(x-3,-6,6,8),_tint(GOLD))
		_c.draw_rect(Rect2(x-3,1,6,2),_tint(COPPER))
		_spot(Vector2(x,-2),1.7,WOOD)
		_spot(Vector2(x,-2.5),.84,MILK)
	for x in [-12,-8,-4,0,4,8,12]:
		_c.draw_rect(Rect2(x-1,-4,2,6),_tint(shadow))
		_c.draw_rect(Rect2(x-1,-4,1,5),_tint(rail))
	for i in [-1,1]:
		var gap := 4.+slide*8.
		var a := Vector2(i*gap,-6.)
		var b := Vector2(i*(gap+4.),-12.+slide*4.)
		_bar(a,b,shadow,6.)
		_bar(a,b,rail,4.)
		_bar(a-Vector2.RIGHT,b-Vector2.RIGHT,face,1.2)
		_spot(a,2.3,GOLD)
	_local()


func _tickets() -> void:
	var flutter := _progress(0.,1.04)
	var split := _progress(3.66,4.57)
	var fly := _progress(4.57,6.)
	var tap := _pulse(TIMES[0],.13)+_pulse(TIMES[1],.13)
	var paper := Vector2(66.+13.*(1.-flutter),-23.-15.*(1.-flutter)+1.7*tap)
	var tilt := -.48*(1.-flutter)
	_shadow(Vector2(65,12),26.-14.*fly,.25)
	_punch_base(split,tap)
	# 先看黄铜钳的砧座。钳口在两次咬合之间顺着叶缘移动。
	var clamp_in := _progress(.65,1.31)*(1.-_progress(2.56,3.12))
	var jaw := Vector2(57.,-28.+9.*_progress(1.68,2.1))
	var post := jaw+Vector2(-19.+4.*clamp_in,10.+21.*(1.-clamp_in))
	if clamp_in>0.:
		_bar(Vector2(45,6),post,Color(INK,clamp_in),6.)
		_bar(Vector2(45,6),post,Color(DEEP,clamp_in),4.)
		_bar(Vector2(44,6),post-Vector2.RIGHT,Color(MINT,clamp_in),1.)
		_bar(post,jaw,INK,6.*clamp_in)
		_bar(post,jaw,COPPER,3.*clamp_in)
	for side in [-1,1]:
		var p := paper+Vector2(side*(12.*split+5.*fly),side*6.*split+fly*(18.*side-9.))
		_half(p,tilt+side*(.22*split+.34*fly),side)
	if clamp_in>0.:
		var end := jaw+Vector2(0,-9.+11.*tap)
		var handle := post+Vector2(-7.,-7.+tap*6.)
		for tint in [INK,COPPER,GOLD]:
			var width := 6.5 if tint==INK else (4.5 if tint==COPPER else 1.5)
			_bar(handle,post,Color(tint,clamp_in),width)
			_bar(post,end,Color(tint,clamp_in),width)
		_spot(post,4.*clamp_in,INK)
		_spot(post,2.5*clamp_in,SUN)
		_spot(handle,3.6*clamp_in,WOOD)
		_spot(handle,2.65*clamp_in,Color("de4533"))
		_spot(handle+Vector2(-.75,-.75),1.23*clamp_in,MILK)
		_spot(end,3.8*clamp_in,WOOD)
		_spot(end,2.6*clamp_in,GOLD)
		_glint(end,5.*tap)
	for i in 2:
		var d: float = (_t-TIMES[i])/.79
		if d<=0. or d>1.: continue
		var chip: Vector2 = paper+HOLES[i]+Vector2(23.*d,-17.*sin(d*PI)+15.*d)
		_spot(chip,2.6*(1.-d),JADE)
		_spot(chip,1.95*(1.-d),SUN)
	# 剪子沿着叶脉从下向上，两刃四次咬合后两票才分离。
	var cutting := clampf((_t-2.82)/.94,0.,1.)
	if cutting>0. and cutting<1.:
		var open := .045+.41*pow(sin(cutting*4.*PI),2)
		var axle := Vector2(66,8.-43.*cutting)
		var strength := minf(1.,minf(cutting,1.-cutting)*9.)
		for side in [-1,1]:
			var dir := Vector2.UP.rotated(open*side)
			var pt := axle+dir*13.
			_bar(axle,pt,Color(INK,strength),3.)
			_bar(axle,pt,Color(FOAM,strength),1.6)
			_bar(axle,axle-dir*5.,Color(COPPER,strength),2.)
			_arc(axle-dir*8.,3.,0.,TAU,Color(INK,strength),3.)
			_arc(axle-dir*8.,3.,0.,TAU,Color(GOLD,strength),1.5)
		_spot(axle,1.8,SUN)
		_glint(axle+Vector2(0,-11),strength*(5.-open*10.))
	_glint(Vector2(66,-38),5.*_pulse(3.87,.32))


# 贝灯港 · 一道卷起的潮水把瓶子托上来。信件一前一后兜圈，顺风往遗湾深处飞。
func _ripple(p: Vector2, f: float) -> void:
	_local(p,0.,Vector2(1.,.31))
	_arc(Vector2.ZERO,7.+29.*f,.22,PI-.25,Color(DEEP,.67*(1.-f)),3.4)
	_arc(Vector2.ZERO,7.+29.*f,.22,PI-.25,Color(FOAM,1.-f),1.8)
	_arc(Vector2.ZERO,7.+26.*f,PI+.2,TAU-.55,Color(SURF,1.-f),2.)
	_local()


func _drift() -> void:
	var sea := Vector2(65,12)
	var rise := _progress(.14,1.19)
	var take := _progress(4.5,5.94)
	var buoy := sin((_t-1.19)*4.7)*exp(-maxf(0.,_t-1.19)*.55)
	var bottle := sea+Vector2(-4.+4.*sin(_t*2.2)+21.*take,1.-23.*rise-6.*buoy-34.*take)
	var size := (11.+16.*rise)*(1.-take*.45)
	_shadow(sea,28.,.18)
	_local(sea,0.,Vector2(1.,.32))
	_spot(Vector2.ZERO,25.+2.*buoy,Color("1058839a"))
	_spot(Vector2.ZERO,21.+2.*buoy,Color("19d0d595"))
	_spot(Vector2(-3,2),16.,Color("1a7189b5"))
	_local()
	for i in 3:
		var f := fposmod(_t*.68+i*.333,1.)
		_ripple(sea+Vector2(0,-1.+i),f)
	# 按远近分层，信封翻面时换成另一面的风车印。
	for layer in 2:
		if layer==1:
			_sprite("bottle",bottle,size,-.51+buoy*.31+.19*sin(_t*3.)+take*.49)
			_glint(bottle+Vector2(-6,-4),4.*_pulse(1.04,.25))
		for i in 3:
			var u := clampf((_t-.36*i)/5.18,0.,1.)
			if u<=0. or u>=1.: continue
			var angle := TAU*u*1.13-i*2.09
			var z := sin(angle)
			if (z>=0.)!=(layer==1): continue
			var swing := Vector2(22.*cos(angle),14.*z-10.*sin(u*PI))
			var p := Vector2(65,-24)+swing
			var enter := smoothstep(0.,.34,u)
			var leave := smoothstep(.72,1.,u)
			p=Vector2(88-i*17,-61).lerp(p,enter)
			p=p.lerp(Vector2(92,-62+6*i),leave)
			var flip := cos(angle+.36)
			var w := (22.+7.*z)*(1.-.47*leave)
			var slope := .42*cos(angle)+.28*leave
			var tilt := .33+.67*absf(flip)
			var key := "letter" if flip<0. else "wind"
			_sprite(key,p+Vector2(.4,1.15),w+1.7,slope,Vector2(.5,.5),tilt,Color("34203fc9"))
			_sprite(key,p,w,slope,Vector2(.5,.5),tilt)
			_glint(p+Vector2(-2,0),2.54*maxf(0.,z*absf(flip)))
	for i in 12:
		var f := fposmod(_t*(.52+i*.013)+i*.618,1.)
		var r := (1.1+i%3*.57)*sin(PI*f)
		var p := sea+Vector2((26.+6.*sin(i*1.4+_t*3.))*(1 if i%2 else -1),-48.*f)
		if r<.44: continue
		_spot(p,r,Color(DEEP,.55))
		_arc(p,r,0.,TAU,SURF,.88)
		_spot(p-Vector2(.4,.65)*r,.74,MILK)
