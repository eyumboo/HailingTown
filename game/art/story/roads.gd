extends RefCounted
## 路上六秒。坐标以进图时的脚底为原点，镜头和主角可随时走开。
## 所有动作按绝对秒采样，既不修改地图的精灵，也不持有输入、进度或计时器。
const Art := preload("res://art/life/sprites.gd")
const Tidal := preload("res://art/tidal/atlas.gd")
const SHEET := "res://art/story/roads/cast.png"
# 沿用当地精灵初形，按默认二倍镜头预缩放。区域间留出透明像素，旋转时不串色。
const CAST := {
	"ex07":Rect2(3,3,50,54), "ex39":Rect2(83,3,72,50),
	"ex17":Rect2(163,3,50,52), "ex33":Rect2(243,3,52,46),
	"ex28":Rect2(323,3,46,48), "ex34":Rect2(3,75,68,44),
	"ex48":Rect2(83,75,42,60), "bay06":Rect2(163,75,72,50),
	"bay03":Rect2(243,75,62,54), "bay08":Rect2(323,75,56,50),
}
static var _cast: Dictionary[String,AtlasTexture] = {}
const DURATION := 6.0
const IDS := ["shore","vault","train","magnet","rail","pump","grid","rust",
	"loft","mine","dock","flats","mangrove","coral"]
const INK := Color("18253e")
const WOOD := Color("662f32")
const COPPER := Color("c36632")
const AMBER := Color("ffab38")
const GOLD := Color("ffdf74")
const IVORY := Color("fff8d5")
const RED := Color("f34b35")
const ROSE := Color("ff9180")
const PINK := Color("ffd1c6")
const DEEP := Color("1e415d")
const STEEL := Color("73899a")
const BLUE := Color("357ab8")
const SEA := Color("1aabb7")
const AQUA := Color("5af5e2")
const ICE := Color("dffffd")
const PLUM := Color("694299")
const LILAC := Color("cc9eff")
const MOSS := Color("10554b")
const JADE := Color("37a362")
const LIME := Color("b0ed63")

var _c
var _at := Vector2.ZERO
var _side := 1.0
var _narrow := false
var _t := 0.0
var _alpha := 1.0


func _init() -> void:
	if not _cast.is_empty(): return
	var sheet := Art._sheet(SHEET)
	for id in CAST:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = CAST[id]
		frame.filter_clip = true
		_cast[id] = frame


func draw(c, id: String, at: Vector2, t: float, _hero: String) -> void:
	if t<=0.0 or t>=DURATION or id not in IDS: return
	_c = c
	_at = at.round()
	_at.y = clampf(_at.y,78,988)
	_narrow = at.x<106 or at.x>1430 or at.y<78 or at.y>988
	# 珊瑚墓园进门右侧是泥盔鲎的栖息点。地图贴边时优先朝有余量的一侧。
	_side = -1.0 if at.x>1430 or (id=="coral" and at.x>=106) else 1.0
	_t = t
	_alpha = smoothstep(0,.42,t)*(1.0-smoothstep(5.36,DURATION,t))
	_local()
	match id:
		"shore": _shore()
		"vault": _vault()
		"train": _train()
		"magnet": _magnet()
		"rail": _rail()
		"pump": _pump()
		"grid": _grid()
		"rust": _rust()
		"loft": _loft()
		"mine": _mine()
		"dock": _dock()
		"flats": _flats()
		"mangrove": _mangrove()
		"coral": _coral()
	_c.draw_set_transform_matrix(Transform2D.IDENTITY)
	_c = null


func _local(p:=Vector2.ZERO, angle:=0.0, scale:=Vector2.ONE) -> void:
	_c.draw_set_transform(_at+p.round()*Vector2(_side,1),angle*_side,Vector2(_side,1)*scale)


func _u(start: float, end: float) -> float:
	return clampf((_t-start)/(end-start),0,1)


func _ease(start: float, end: float) -> float:
	return smoothstep(start,end,_t)


func _air(u: float) -> float:
	return 4*u*(1-u)


func _box(p: Vector2, w: float, h: float, col: Color) -> void:
	if w>=.5 and h>=.5:
		_c.draw_rect(Rect2(p.round(),Vector2(roundf(w),roundf(h))),Color(col,col.a*_alpha))


func _line(a: Vector2, b: Vector2, col: Color, w:=1.0) -> void:
	_c.draw_line(a.round(),b.round(),Color(col,col.a*_alpha),w)


func _disc(p: Vector2, r: float, col: Color) -> void:
	if r>=.5: _c.draw_circle(p.round(),roundf(r),Color(col,col.a*_alpha))


func _star(p: Vector2, r: float, col:=GOLD) -> void:
	if r<1: return
	r = roundf(r)
	_box(p-Vector2(r,1),2*r+1,2,col)
	_box(p-Vector2(1,r),2,2*r+1,col)
	_box(p-Vector2.ONE,2,2,Color.WHITE)


func _glow(p: Vector2, r: float, col: Color, power: float) -> void:
	if power<=.01: return
	for i in 4:
		_disc(p,r*(1-.18*i),Color(col,power*(.055+.03*i)))


func _rivet(p: Vector2) -> void:
	_box(p-Vector2(2,2),4,4,INK)
	_box(p-Vector2(1,2),2,3,AMBER)
	_box(p-Vector2(1,2),2,1,IVORY)


func _shadow(p: Vector2, r: float) -> void:
	_box(p-Vector2(r,1),2*r,3,Color(INK,.3))
	_box(p-Vector2(r*.68,2),r*1.36,5,Color(INK,.25))


func _ripple(p: Vector2, u: float, w: float, col:=ICE) -> void:
	if u<=0 or u>=1: return
	var half := w*sqrt(u)
	var tone := Color(col,1-u*u)
	for d: int in [-1,1]:
		var edge := p+Vector2(0,d*half*.26)
		_line(edge+Vector2(-half*.56,0),edge+Vector2(half*.56,0),tone,2)
		for x: int in [-1,1]:
			_line(p+Vector2(x*half,0),edge+Vector2(x*half*.56,0),tone)


func _spray(p: Vector2, u: float, col: Color, extent:=17.0, height:=17.0) -> void:
	if u<=0 or u>=1: return
	for i in 8:
		var x := (1.0 if i%2 else -1.0)*(.42+.18*floorf(i*.5))
		var k := minf(1,u*(1.0+.1*(i%3)))
		if k>=1: continue
		var q := p+Vector2(x*extent*k,-height*_air(k)*(.5+.24*(i%3)))
		_box(q,2,3 if i%3 else 2,Color(col,1-k*k))
		_box(q,1,1,IVORY)


func _actor(id: String, feet: Vector2, height: float, right: bool, tilt:=0.0, tint:=Color.WHITE) -> void:
	var tex := _cast[id]
	var left := Tidal.left(id,0) if id.begins_with("bay") else true
	var size := (tex.get_size()*minf(height/tex.get_height(),36.0/tex.get_width())).round()
	_local(feet,tilt,Vector2(-1 if right==left else 1,1))
	_c.draw_texture_rect(tex,Rect2(Vector2(-roundf(size.x*.5),-size.y),size),false,Color(tint,tint.a*_alpha))
	_local()


# 跳浪鱼在两道浪尖之间顶起一颗珠子。回落时，珠子比它晚半拍入水。
func _shore() -> void:
	var a := Vector2(81,7)
	var b := Vector2(43,2)
	var out := _u(.64,1.82)
	var back := _u(3.04,4.53)
	var wet := .28+.72*_ease(0,.52)*(1-_ease(4.9,5.85))
	for p: Vector2 in [a,b]:
		_shadow(p,15*wet)
		for j in range(-3,4):
			var half := wet*(18-absf(j)*2+sin(_t*3+p.x+j))
			var edge := p+Vector2(-half,j*2)
			_box(edge,2*half,2,Color(SEA if j<2 else BLUE,.82))
			_box(edge+Vector2(0,1),3,1,ICE)
			_box(edge+Vector2(half*(1+.69*sin(p.x+j+_t*4)),0),4,1,AQUA)
		_box(p-Vector2(9*wet,1),16*wet,1,ICE)
	for event in [[a,.6],[b,1.79],[b,2.47],[b,3.0],[a,4.49],[a,5.05]]:
		var start: float = event[1]
		_ripple(event[0],_u(start,start+.88),20)
		_spray(event[0],_u(start,start+.51),AQUA)
	var base := a.lerp(b,out-back)
	if _t>.54 and _t<4.68:
		var lift := 28*_air(out)+40*_air(back)
		_shadow(base,10-.12*lift)
		var tilt := .34*sin(PI*2*(_t-.6)) if lift<1 else .51*sin(PI*2*(out-back))
		_actor("ex07",base-Vector2(0,lift),27,_t>2.47,tilt,Color(1,1,1,_ease(.54,.74)*(1-_ease(4.49,4.68))))
	if _t>2.0 and _t<5.05:
		var k := _u(3.37,5.05)
		var pearl := base+Vector2(8,-22*_ease(2,2.84)-40*_air(back))
		if k>0: pearl = Vector2(59,-48).lerp(a,k)-Vector2(0,36*_air(k))
		_glow(pearl,9,GOLD,_air(k))
		_disc(pearl,5,WOOD)
		_disc(pearl,4,AMBER)
		_disc(pearl-Vector2.ONE,3,GOLD)
		_star(pearl-Vector2(2,2),2+2*_air(k),IVORY)


# 水滴叩响一青一橙两口小钟，回声顺地砖相遇。没有改变遗窟的开关状态。
func _vault() -> void:
	for i in 2:
		var x := (41.0 if not i else 84.0) if _narrow else (-80.0 if not i else 80.0)
		var at := Vector2(x,-37)
		var tone := AQUA if not i else AMBER
		var pulse := 1.28+1.04*i
		var age := maxf(0,_t-pulse)
		var echo := maxf(0,_t-3.74-i*.27)
		var swing := sin(age*14)*exp(-age*2)+.67*sin(echo*14)*exp(-echo*2.6)
		_shadow(Vector2(x,1),14)
		var fall := _u(pulse-.7,pulse)
		if fall>0 and fall<1:
			var drop := Vector2(x,-73+31*fall*fall)
			_disc(drop,3,tone)
			_box(drop-Vector2(1,4),2,4,ICE)
		var energy := absf(swing)
		_glow(at+Vector2(0,11),20 if _narrow else 24,tone,energy)
		_local(at,.48*swing)
		_line(Vector2(0,-12),Vector2.ZERO,WOOD,3)
		_line(Vector2(-1,-10),Vector2(-1,-5),GOLD)
		_disc(Vector2.ZERO,5,INK)
		_disc(Vector2.ZERO,4,AMBER)
		_disc(Vector2.ZERO,2,WOOD)
		_disc(Vector2(0,10),9,INK)
		_disc(Vector2(0,10),8,COPPER)
		_box(Vector2(-9,10),19,7,INK)
		_box(Vector2(-8,10),16,6,COPPER)
		_box(Vector2(4,6),3,9,WOOD)
		_box(Vector2(-5,5),4,10,GOLD)
		_box(Vector2(-4,5),2,3,IVORY)
		_box(Vector2(-8,9),17,3,DEEP)
		_box(Vector2(-7,9),15,1,tone)
		for d in [-1,1]: _box(Vector2(d*5-1,12),2,2,IVORY)
		_box(Vector2(-11,15),23,6,INK)
		_box(Vector2(-13,17),27,4,INK)
		_box(Vector2(-12,17),25,2,AMBER)
		_box(Vector2(-9,16),17,1,GOLD)
		_disc(Vector2(5*swing,22),4,WOOD)
		_disc(Vector2(5*swing,22),3,tone)
		_star(Vector2(0,10),2+energy*3,tone)
		_local()
		_spray(at,_u(pulse,pulse+.6),tone)
		for dt in [0.,.28]:
			_ripple(Vector2(x,0),_u(pulse+dt,pulse+dt+1.17),20,tone)
		var dest := Vector2(62 if _narrow else 0,20)
		for j in 7:
			var k := _u(pulse+.13*j,3.78+.08*j)
			if k>0 and k<1:
				var q := Vector2(x,0).lerp(dest,k)+Vector2(0,7*sin(PI*k))
				_disc(q,2 if j else 3,Color(tone,1-.09*j))
		_glow(dest,13,tone,_air(_u(3.7,4.85)))
		_star(dest,6*_air(_u(3.7,4.85)),tone)
		_ripple(Vector2(x,0),_u(3.74+.27*i,5.52),19,tone)


# 跨海列车的风掀起行李上的折纸小船，杯里一道水浪也跟着车身晃了晃。
func _train() -> void:
	var bump := 3*_air(_u(1.22,1.56))+2*_air(_u(2.14,2.46))
	var bag := Vector2(59,6-bump)
	_shadow(Vector2(59,6),22)
	_box(bag+Vector2(-6,-24),12,7,INK)
	_box(bag+Vector2(-3,-22),6,4,COPPER)
	_box(bag+Vector2(-19,-18),39,19,INK)
	_box(bag+Vector2(-18,-17),36,16,WOOD)
	_box(bag+Vector2(-18,-17),36,6,COPPER)
	_box(bag+Vector2(-18,-17),36,1,GOLD)
	_box(bag+Vector2(-18,-10),37,1,INK)
	_box(bag+Vector2(-4,-12),8,6,INK)
	_box(bag+Vector2(-3,-12),6,4,AMBER)
	_box(bag+Vector2(-1,-11),2,3,WOOD)
	_box(bag+Vector2(-7,-4),14,1,COPPER)
	for d in [-1,1]:
		_rivet(bag+Vector2(16*d,-15))
		_rivet(bag+Vector2(16*d,-3))
	for x in [-13,9]:
		_box(bag+Vector2(x,-17),4,16,AMBER)
		_box(bag+Vector2(x-1,-13),6,5,INK)
		_box(bag+Vector2(x,-12),4,3,GOLD)
	var cup := Vector2(87,4-.6*bump)
	_disc(cup+Vector2(7,-6),5,IVORY)
	_disc(cup+Vector2(7,-6),3,DEEP)
	_box(cup+Vector2(-6,-13),13,13,INK)
	_box(cup+Vector2(-5,-12),11,10,ICE)
	_box(cup+Vector2(-5,-6),11,3,BLUE)
	_box(cup+Vector2(3,-11),2,10,STEEL)
	_box(cup+Vector2(-4,-11),1,8,Color.WHITE)
	_line(cup+Vector2(-4,-11),cup+Vector2(4,-11-bump),SEA,2)
	for j in 5:
		var f := fposmod(.54*_t+j*.2,1.)
		_box(cup+Vector2(3*sin(f*7+_t*3),-15-20*f),2+3*f,3,Color(ICE,.63*_air(f)))
	_spray(cup+Vector2(0,-11),_u(1.32,1.95),AQUA,11,14)
	var k := _u(1.25,5.39)
	var p := bag+Vector2(12*sin(k*TAU*1.4)+16*k,-26-28*_air(k))
	_local(p,.23*sin(k*TAU*2)-.08)
	for j in 7:
		_box(Vector2(-14+j,j),29-2*j,1,IVORY if j<4 else GOLD)
		_box(Vector2(-j,-8+j),2*j+1,1,ICE)
		_box(Vector2(1,-8+j),j+1,1,STEEL)
	_line(Vector2(-14,0),Vector2(14,0),DEEP)
	_line(Vector2(-7,7),Vector2(7,7),WOOD)
	_line(Vector2(-7,1),Vector2(0,6),COPPER)
	_line(Vector2(0,6),Vector2(7,1),COPPER)
	_line(Vector2(0,-7),Vector2(0,-1),Color.WHITE)
	_box(Vector2(5,2),3,2,RED)
	_local()
	for i in 4:
		var u := fposmod(_t*.69+i*.25,1.)
		_box(Vector2(96-60*u,-42-6*i),11*_air(u),1,Color(IVORY,.66*_air(k)))


# 磁砂先排出磁力线，指针甲从正中钻出来。极性一换，砂粒散开。
func _magnet() -> void:
	var center := Vector2(64,-10)
	var align := _ease(.26,1.88)*(1-_ease(4.44,5.63))
	var spin := _ease(2.12,3.57)*PI
	for i in 38:
		var a := i*2.4
		var drift := Vector2(cos(a)*31,18+6*sin(i*2.9))
		var side := 1 if i<19 else -1
		var angle := PI*float(i%19)/18.
		var field := Vector2(21*cos(angle),side*16*sin(angle)).rotated(spin)
		var p := center+drift.lerp(field,align)
		var d := Vector2.from_angle(spin-angle*side+align*.7)
		_line(p-d,p+d*2,INK,3)
		_box(p-Vector2.ONE,2,1,AQUA if i%3==0 else STEEL)
	for i in 2:
		var pole := center+Vector2.from_angle(spin+PI*i)*24
		var tone := RED if i else BLUE
		_glow(pole,11,tone,align)
		_disc(pole,6,INK)
		_disc(pole,5,tone)
		_disc(pole-Vector2(1,2),3,ROSE if i else SEA)
		_box(pole-Vector2(3,3),3,2,ICE)
		_star(pole,4*_air(_u(2.14,3.6)),ICE)
	var rise := _ease(.83,1.77)*(1-_ease(4.31,5.16))
	if rise>0:
		var p := center+Vector2(0,14-rise*11)
		_shadow(center+Vector2(0,8),13)
		_actor("ex39",p,26,_t<2.94,.12*sin(9*_t),Color(1,1,1,rise))
		_spray(center+Vector2(0,10),_u(4.31,5.09),STEEL,22,15)


# 金踝跳鼠把三个松动的铜接头依次踩亮，最后一跳的火花沿枕木跑远。
func _rail() -> void:
	var bolts := [Vector2(41,8),Vector2(61,-5),Vector2(81,5)]
	for i in 3:
		var p: Vector2 = bolts[i]
		var beat := .87+1.41*i
		var struck := _air(_u(beat,beat+.28))
		p.y += 3*struck
		var lit := _t>=beat and _t<5.16+i*.17
		_glow(p,15,AMBER,1. if lit else 0.)
		_shadow(p,9)
		_box(p-Vector2(9,5),19,8,INK)
		_box(p-Vector2(8,4),17,5,STEEL)
		_box(p-Vector2(7,7),15,6,WOOD)
		_box(p-Vector2(6,7),13,5,COPPER)
		_box(p-Vector2(5,8),11,4,GOLD if lit else STEEL)
		_box(p-Vector2(4,8),7,1,IVORY)
		_box(p-Vector2(1,6),3,2,INK)
		if lit: _box(p-Vector2(5,1),11,2,AQUA)
		_spray(p-Vector2(0,6),_u(beat,beat+.46),GOLD,15,18)
		if i==2: continue
		var end: Vector2 = bolts[i+1]
		_line(p+Vector2(6,-1),end-Vector2(6,1),INK,3)
		if lit: _line(p+Vector2(6,-1),end-Vector2(6,1),AQUA)
	var first := _u(.17,.87)
	var a := _u(1.27,2.28)
	var b := _u(2.74,3.69)
	var last := _u(4.33,5.46)
	var feet := Vector2(41+20*(a+b),8-13*a+10*b-7)
	var air := 24*_air(first)+33*_air(a)+31*_air(b)+23*_air(last)
	var spring := _air(_u(.87,1.09))+_air(_u(2.28,2.49))+_air(_u(3.69,3.9))
	_shadow(feet,11-air*.16)
	var glow := _ease(.1,.58)*(1-_ease(4.72,5.48))
	if glow>0:
		_actor("ex17",feet-Vector2(0,air-3*spring),26-3*spring,true,.10*sin(TAU*(a+b+last)),Color(1,1,1,glow))
	for i in 5:
		var u := _u(4.25+i*.1,5.15+i*.1)
		_star(Vector2(32+64*u,12+3*sin(12*u)),4*_air(u),AQUA)


func _dial(p: Vector2, angle: float) -> void:
	_disc(p,12,INK)
	_disc(p,10,COPPER)
	_disc(p,8,IVORY)
	for i in 6:
		var dir := Vector2.from_angle(PI+i*.62)
		_line(p+dir*5,p+dir*7,RED if i>3 else DEEP,2)
	_line(p,p+Vector2.from_angle(PI+angle*PI)*6,RED,2)
	_disc(p,2,INK)


# 泵房旁管的压力表顶到红格，泄压水柱把红白浮球托起，再接稳。
func _pump() -> void:
	var p := Vector2(71,5)
	var force := _ease(.33,1.83)*(1-_ease(2.24,4.84))
	var jet := _air(_u(1.8,4.56))*(.86+.14*sin(_t*14))
	_shadow(p-Vector2(8,0),22)
	_box(p+Vector2(-29,-7),36,8,INK)
	_box(p+Vector2(-28,-6),35,3,STEEL)
	_box(p+Vector2(-28,-20),8,18,DEEP)
	_box(p+Vector2(-26,-20),3,17,SEA)
	_box(p+Vector2(-28,-1),10,3,INK)
	for x in [-19,-14]:
		_box(p+Vector2(x,-8),3,10,WOOD)
		_box(p+Vector2(x,-7),2,7,AMBER)
	_dial(p+Vector2(-25,-22),force*(.92+.07*sin(19*_t)))
	_box(p+Vector2(-9,-15),19,14,DEEP)
	_box(p+Vector2(-7,-12),5,9,STEEL)
	_box(p+Vector2(-6,-12),2,8,ICE)
	_box(p+Vector2(-11,-4),23,4,INK)
	_box(p+Vector2(-10,-4),21,2,COPPER)
	_box(p+Vector2(-12,-17),25,7,INK)
	_box(p+Vector2(-11,-16),23,4,COPPER)
	for i in [-8,0,8]: _rivet(p+Vector2(i,-14))
	var top := p-Vector2(0,17+35*jet)
	if jet>0:
		_box(top-Vector2(6,0),13,36*jet,BLUE)
		for x in [-4,0,4]:
			_box(top+Vector2(x,0),3,35*jet,AQUA)
			_box(top+Vector2(x,30*jet*fposmod(_t*2.3+x*.15,1.)),2,4,ICE)
		for i in 6:
			var u := fposmod(_t*1.5+i*.17,1.)
			var drop := top+Vector2((18 if i%2 else -18)*u,jet*46*u*u-7*_air(u))
			_disc(drop,2,ICE)
	var ball := top-Vector2(1.7*jet*sin(_t*10),7+3*_air(_u(4.56,4.94)))
	_disc(ball,8,INK)
	_disc(ball,7,RED)
	_disc(ball+Vector2(0,-7),3,WOOD)
	_box(ball-Vector2(1,9),2,2,GOLD)
	_box(ball-Vector2(6,2),13,4,IVORY)
	_box(ball-Vector2(3,5),3,2,PINK)
	_spray(p-Vector2(0,6),_u(4.42,5.12),AQUA)


func _arc_wire(a: Vector2, b: Vector2, pulse: float, tone: Color) -> void:
	if pulse<=0: return
	var prev := a
	for i in range(1,8):
		var p := a.lerp(b,i/7.)
		if i<7: p.y += sin(i*2.3+floorf(_t*17))*5
		_line(prev,p,Color(tone,.46*pulse),4)
		_line(prev,p,Color(ICE,pulse),1)
		prev = p


# 两侧试电线圈隔空放电，下方的小铜转子先试着转半圈，再靠惯性停下。
func _grid() -> void:
	var hub := Vector2(64 if _narrow else 0,20)
	var spin := .5*_ease(.5,1.98)+2*_ease(2.1,5.7)
	for i in 2:
		var x := (39 if not i else 88) if _narrow else (-82 if not i else 82)
		var p := Vector2(x,1)
		var color := LILAC if not i else AQUA
		var power := _air(_u(.42+i*1.1,1.77+i*1.1))+.75*_air(_u(2.95,4.41))
		_shadow(p,13)
		_box(p-Vector2(11,7),23,8,INK)
		_box(p-Vector2(8,6),17,3,STEEL)
		for side in [-1,1]: _rivet(p+Vector2(side*8,-4))
		_box(p-Vector2(5,34),11,29,DEEP)
		for j in 5:
			_box(p-Vector2(9,11+j*5),19,4,INK)
			_box(p-Vector2(8,11+j*5),17,3,COPPER)
			_box(p-Vector2(7,11+j*5),14,1,GOLD)
			_box(p-Vector2(4,11+j*5),3,2,IVORY)
			if power*5>j: _box(p-Vector2(3,13+j*5),7,2,color)
		var cap := p-Vector2(0,35)
		_glow(cap,16 if _narrow else 21,color,power)
		_disc(cap,9,INK)
		_disc(cap,8,PLUM if i==0 else BLUE)
		_disc(cap-Vector2(1,1),6,color)
		_disc(cap-Vector2(2,3),3,ICE)
		_box(cap+Vector2(-1,4),4,1,IVORY)
		_star(cap,10*power,IVORY)
		var knee := Vector2(x*.72+hub.x*.28,16)
		_arc_wire(cap,knee,power,color)
		_arc_wire(knee,hub,power,color)
	_disc(hub,12,INK)
	_disc(hub,10,DEEP)
	for i in 4:
		var d := Vector2.from_angle(TAU*(spin+.25*i))
		_line(hub,hub+d*8,COPPER,4)
		_line(hub+d*3,hub+d*8,GOLD,2)
	_disc(hub,3,ICE)


# 钝棘犰狳蜷成一只带甲的小轮子，顶住快掉下桥面的螺帽。
func _rust() -> void:
	var fall := _u(.3,1.26)
	var roll := _ease(1.74,3.1)
	var bump := _u(3.01,3.67)
	var settle := _u(3.67,4.08)
	var nut := Vector2(50+24*fall+13*bump-10*settle,2-50*(1-fall*fall)-17*_air(bump)-5*_air(settle))
	_shadow(Vector2(nut.x,5),6)
	_local(nut,6*(roll+fall)+2*bump)
	_box(Vector2(-6,-4),13,9,INK)
	_box(Vector2(-4,-6),9,13,INK)
	_box(Vector2(-5,-4),11,9,COPPER)
	_disc(Vector2.ZERO,5,AMBER)
	_disc(Vector2.ZERO,3,INK)
	_box(Vector2(-3,-5),5,1,IVORY)
	_box(Vector2(3,0),2,3,COPPER)
	_local()
	_spray(Vector2(74,4),_u(1.26,1.84),COPPER,16,9)
	var curl := _ease(1.12,1.66)*(1-_ease(3.3,3.84))
	var feet := Vector2(41+19*roll,7-5*_air(roll))
	_shadow(feet,14)
	_spray(feet-Vector2(7,0),_u(1.85,2.99),AMBER,11,7)
	_glow(feet-Vector2(0,11),21,GOLD,.48*(1-_ease(5.02,5.84)))
	if curl<1:
		_actor("ex33",feet,23-5*curl,true,.14*sin(_t*6),Color(1,1,1,(1-curl*curl)*(1-_ease(5.02,5.84))))
	if curl>0:
		var p := feet-Vector2(0,11)
		_disc(p,12,Color(INK,curl))
		_disc(p,10,Color(WOOD,curl))
		for i in 9:
			var angle := i*TAU/9+4.2*roll
			var v := Vector2.from_angle(angle)
			var tip := p+v.rotated(.18)*13
			_line(p+v*9,tip,Color(INK,curl),4)
			_line(p+v*6,p+v*10,Color(COPPER,curl),5)
			_line(p+v*9,tip,Color(GOLD,curl),2)
			_box(tip-Vector2.ONE,1,1,Color(IVORY,curl))
		_disc(p,6,Color(INK,curl))
		_disc(p,5,Color(COPPER,curl))
		var nose := Vector2.from_angle(4.2*roll)
		_disc(p+nose*3,3,Color(AMBER,curl))
		_disc(p+nose*5,2,Color(INK,curl))
		_box(p+nose.orthogonal()*2-Vector2.ONE,2,2,Color(IVORY,curl))
	_spray(Vector2(59,2),_u(3.02,3.7),GOLD)
	_star(nut-Vector2(1,5),5*_air(_u(4.15,5.1)))


# 初啼瓷雀落在栈桥的绳索上。绳随重量下沉，离爪反弹，把一根羽毛送出去。
func _loft() -> void:
	var enter := _ease(.35,1.58)
	var leave := _ease(3.83,5.16)
	var load_k := enter*(1-leave)
	var sag := 8*load_k+3*sin(_t*9)*_air(_u(1.26,2.21))+6*sin(_t*13)*_air(_u(3.81,4.91))
	var a := Vector2(35,-12)
	var middle := Vector2(63,-10+sag)
	var b := Vector2(91,-12)
	for p: Vector2 in [a,b]:
		_shadow(p+Vector2(0,17),7)
		_box(p-Vector2(5,7),11,25,INK)
		_box(p-Vector2(4,6),9,24,WOOD)
		_box(p-Vector2(2,5),3,22,COPPER)
		_box(p+Vector2(-3,6),1,8,AMBER)
		_box(p+Vector2(-5,14),11,3,DEEP)
		_box(p-Vector2(6,8),13,6,INK)
		_box(p-Vector2(5,7),11,4,GOLD)
		_box(p-Vector2(4,7),7,1,IVORY)
		_rivet(p-Vector2(0,5))
		_line(p,middle,INK,4)
		_line(p-Vector2.DOWN,middle-Vector2.DOWN,AMBER,2)
		for j in range(1,6):
			var braid := p.lerp(middle,j/6.)
			_line(braid-Vector2(1,2),braid+Vector2(1,0),GOLD)
		_box(p-Vector2(4,1),9,3,IVORY)
	var link := middle+Vector2(5*sin(6*_t)*load_k,9)
	_line(middle,link,WOOD,2)
	_glow(link,13,AQUA,.6*_air(_u(3.75,4.92)))
	_disc(link,5,DEEP)
	_disc(link,4,AQUA)
	_box(link-Vector2(2,2),2,3,ICE)
	_box(link-Vector2(5,-2),11,2,GOLD)
	_box(link+Vector2(0,4),2,6,RED)
	_star(link+Vector2(-3,-2),3*_air(_u(3.82,4.32)),IVORY)
	var rest := middle+Vector2(15*(1-enter)+17*leave,-40*(1-load_k)-4*_air(_u(2.2,2.61)))
	_actor("ex28",rest,24,_t>3.28,.17*sin(10*_t)*(1-load_k)+.11*sin(_t*5),Color(1,1,1,_ease(.2,.94)*(1-_ease(4.52,5.26))))
	for i in 3:
		var u := _u(2.21+i*.23,2.96+i*.23)
		var note := middle+Vector2(-14-u*13,-18-u*17)
		_disc(note,3*_air(u),ICE)
		if u>0 and u<1:
			_line(note,note+Vector2(2,-7),Color(DEEP,_air(u)),2)
			_line(note+Vector2(2,-7),note+Vector2(6,-5),Color(AQUA,_air(u)),2)
	var k := _u(3.9,5.86)
	if k>0:
		var feather := Vector2(66-24*k+8*sin(TAU*k),-20+26*k-24*_air(k))
		_local(feather,.9*sin(TAU*k))
		_line(Vector2(-5,3),Vector2(5,-4),DEEP,7)
		_line(Vector2(-5,3),Vector2(5,-4),BLUE,5)
		for j in 4:
			var shaft := Vector2(-4+2*j,3-1.6*j)
			_line(shaft,shaft+Vector2(-1,-4),AQUA,2)
			_line(shaft,shaft+Vector2(3,1),ICE,2)
		_line(Vector2(-7,5),Vector2(6,-5),ICE,2)
		_local()


# 伏砂鼹从地底顶出矿脉。土浪先行，铜矿翻过头顶弹两下，鼹鼠缩回土里。
func _mine() -> void:
	# 入矿脚下向右约 75 像素即是桥桩，斜下方更早到崖边。洞口与飞土收在桩左侧。
	for i in 5:
		var start := i*.29
		var k := _air(_u(start,start+.89))
		var p := Vector2(31+i*7,1-2*(i%2))
		_shadow(p,9*k)
		_disc(p-Vector2(0,k*4),7*k,WOOD)
		_disc(p-Vector2(1,k*6),5*k,COPPER)
		_box(p-Vector2(4,10*k),5*k,2*k,GOLD)
		_spray(p,_u(start+.22,start+.86),AMBER,9,13)
	var out := _ease(1.44,2.09)*(1-_ease(4.42,4.94))
	var hole := Vector2(58,-3)
	var open := _ease(1.12,1.71)*(1-_ease(4.7,5.24))
	_shadow(hole,19*open)
	_box(hole-Vector2(15*open,3),30*open,6,INK)
	if out>0:
		_actor("ex34",hole+Vector2(0,10-10*out),22,false,.14*sin(_t*5),Color(1,1,1,out))
	for i in 8:
		var size := (3+2*sin(i*2.05))*_ease(.98+i*.06,1.48+i*.07)
		if size<.7: continue
		var p := Vector2(40+4*i,3*sin(i*.51)-3*_air(_u(4.52,5.04)))
		_disc(p,size+1,WOOD)
		_disc(p-Vector2(1,1),size,COPPER)
		_box(p-Vector2(2,size),size,1,GOLD)
		_box(p+Vector2(1,1),size*.68,1,WOOD)
	var k := _u(1.69,2.97)
	if k>0:
		var ore := Vector2(56-25*k,-7-39*_air(k)-11*_air(_u(2.97,3.56)))
		_shadow(Vector2(ore.x,1),7-4*_air(k))
		_glow(ore,11,GOLD,.64*_air(k))
		_local(ore,5*k+.97*_ease(2.97,3.56))
		_box(Vector2(-7,-4),15,10,INK)
		_box(Vector2(-4,-7),9,15,INK)
		_box(Vector2(-6,-3),13,8,WOOD)
		_box(Vector2(-3,-6),7,12,COPPER)
		_line(Vector2(-5,-1),Vector2(-1,-5),AMBER,4)
		_line(Vector2(1,-5),Vector2(5,-1),GOLD,3)
		_box(Vector2(0,-2),3,6,AMBER)
		_box(Vector2(-4,-4),4,2,IVORY)
		_box(Vector2(3,1),2,2,RED)
		_local()
		_spray(Vector2(31,0),_u(2.97,3.4),GOLD,9,8)
		_star(ore-Vector2(4,5),5*_air(_u(3.63,4.72)))
	_spray(hole,_u(4.57,5.23),COPPER,14,15)


# 砂泡海马吹出三只沙漏泡。中间一只里的细沙倒流，先后破泡溅回水中。
func _dock() -> void:
	var water := Vector2(48,8)
	var rise := _ease(.34,1.18)*(1-_ease(4.85,5.5))
	var at := water-Vector2(6*sin(_t*1.7),5+5*rise+3*sin(_t*3))
	for i in 4:
		var foam := sin(_t*3+i*1.65)
		_box(water+Vector2(-21+10*i+foam*3,2*cos(i*2.)+foam),6,2,AQUA if i%2 else ICE)
	_ripple(water,_u(.15,1.52),24,AQUA)
	_shadow(water,15*rise)
	if rise>0: _actor("ex48",at,30,true,.12*cos(3*_t),Color(1,1,1,rise))
	for i in 3:
		var start := 1.13+i*.47
		var end := [3.73,4.83,4.31][i] as float
		var k := _u(start,end)
		var center := Vector2(54+19*i,-49-9*(i%2))
		var mouth := Vector2(59-6*sin(start*1.7),-20-3*sin(start*3))
		var p := mouth.lerp(center,k)+Vector2(9*sin(k*PI),-8*_air(k))
		var r := (11.0 if i==1 else 7.0)*_ease(start,start+.43)
		if r>=1 and k<1:
			_disc(p,r,Color(DEEP,.48))
			_disc(p-Vector2.ONE,.85*r,Color(SEA,.34))
			for j in 18:
				var start_rim := p+Vector2.from_angle(TAU*j/18)*r
				var end_rim := p+Vector2.from_angle(TAU*(j+1)/18)*r
				_line(start_rim,end_rim,AQUA if j<8 else ICE,1.5)
			_disc(p-Vector2(.39*r,.5*r),minf(r*.27,2),ICE)
			_box(p+Vector2(.45*r,.5*r),2,1,IVORY)
			for j in 7:
				var age := fposmod(_t*.78+j*.15,1)
				var sand := p+Vector2(.39*r*sin(j*4.)*absf(2*age-1),r*(.55-1.1*age))
				_box(sand,2,2,GOLD if j%2 else AMBER)
			_star(p+Vector2(.45*r,-.86*r),3*_air(_u(end-.43,end)),IVORY)
		_spray(center,_u(end,end+.48),AQUA,11,11)
		var drop := _u(end,end+.58)
		if drop>0 and drop<1: _disc(center.lerp(Vector2(center.x,8),drop*drop),2,GOLD)
		_ripple(Vector2(center.x,8),_u(end+.58,end+1.15),12)
	_ripple(water,_u(4.91,5.88),22,AQUA)


# 盐田浅得像一面镜子。帆芽蜥踏出倒影，风一吹，盐粒依次在水边结晶。
func _flats() -> void:
	var wind := _ease(2.16,3.94)
	var x := 80-36*_ease(.26,1.95)+36*_ease(3.39,5.2)
	var lake := Vector2(62,12)
	for i in range(-5,6):
		var w := 36-i*i*.67+sin(i*3+_t*1.5)*2
		var edge := lake+Vector2(-w+3*sin(i*4.),i*2)
		_box(edge,2*w,2,Color(BLUE if i%3 else SEA,.45))
		_box(edge,3+i%3,1,Color(ICE,.86))
		_box(edge+Vector2(2*w-5,1),5,1,Color(ICE,.72))
		_box(edge+Vector2(w+.6*w*sin(i*1.8+_t*2),0),5,1,Color(ICE,.56))
	var step := absf(sin(_t*8))*(_air(_u(.22,2.1))+_air(_u(3.33,5.28)))
	var feet := Vector2(x,3-5*step-12*_air(_u(3.34,3.97)))
	var alpha := _ease(.16,.9)*(1-_ease(4.7,5.55))
	var img := _cast["bay06"]
	var size := (img.get_size()*minf(28./img.get_height(),32./img.get_width())).round()
	_local(Vector2(x,5+step*2),0,Vector2(-1 if (_t>2.9)==Tidal.left("bay06",0) else 1,-.48))
	_c.draw_texture_rect(img,Rect2(Vector2(-roundf(size.x*.5),-size.y),size),false,Color(.72,.86,1.,alpha*.57*_alpha))
	_local()
	_actor("bay06",feet,26,_t>2.9,.12*step,Color(1,1,1,alpha))
	for i in 4:
		var u := _u(.5+i*.4,1.32+i*.4)
		_ripple(Vector2(77-i*10,7),u,12)
	_spray(Vector2(44,5),_u(2.16,2.8),ICE,16,9)
	for i in 7:
		var rise := _ease(2.42+i*.18,3.17+i*.18)
		if rise<=0: continue
		var p := Vector2(32+i*10,17+3*sin(i*2.))
		_shadow(p,5*rise)
		_local(p,-.34+i*.1)
		var h := (6+3*(i%3))*rise
		for j in ceili(h):
			var w := minf(4,minf(j+2,h-j))
			_box(Vector2(-w,-j),2*w+1,1,PLUM)
			_box(Vector2(1-w,-j),w,1,ROSE)
			_box(Vector2(0,-j),w,1,PINK)
			_box(Vector2(0,-j),1,1,IVORY)
		_box(Vector2(0,-h),1,2,ICE)
		if rise>.7:
			_line(Vector2(0,-2),Vector2(4,-6),PLUM,3)
			_line(Vector2(0,-2),Vector2(4,-6),IVORY,1)
		_local()
		_star(p-Vector2(0,h+2),3*_air(_u(3.8+i*.16,4.5+i*.16)),IVORY)
	for i in 7:
		var u := fposmod(_t*.83+i*.137,1.)
		_box(Vector2(30+u*57,3-i*6),12*_air(wind)*_air(u),1,ICE)


func _leaf(p: Vector2, tip: Vector2, shade: Color, vein: Color) -> void:
	var size := roundi(p.distance_to(tip))
	if size<=1: return
	_local(p,(tip-p).angle())
	var r := minf(5.,size*.33)
	for i in size:
		var span := roundf(r*sin(PI*i/size))
		_box(Vector2(i,-span-1),1,span*2+3,MOSS)
		_box(Vector2(i,-span),1,span*2+1,shade)
		_box(Vector2(i,-span),1,span,vein)
	_box(Vector2.ZERO,size-1,1,Color(IVORY,.8))
	if size>9:
		for i in [3,7]:
			_line(Vector2(i,0),Vector2(i+3,2),LIME)
	_local()


# 芽耳兔衔来一粒红树种荚，踩两下。根先抓紧岸边，随后才抽叶开花。
func _mangrove() -> void:
	var k := _ease(.21,1.73)
	var back := _ease(3.72,5.44)
	var hop := 14*absf(sin(2*PI*k))+16*absf(sin(2*PI*back))
	var press := _air(_u(2.04,2.28))+_air(_u(2.54,2.85))
	var bun := Vector2(84-21*k+19*back,6-hop+press*2)
	var pit := Vector2(46,5)
	_shadow(Vector2(bun.x,6),11-.35*hop)
	_actor("bay03",bun,27-3*press,_t>3.61,.08*sin(10*_t),Color(1,1,1,_ease(.13,.62)*(1-_ease(4.86,5.64))))
	if _t<2.72:
		var drop := _u(1.62,1.96)
		var seed := (bun-Vector2(15,9)).lerp(pit,drop*drop)
		_disc(seed,5,WOOD)
		_disc(seed-Vector2.ONE,3,COPPER)
		_box(seed-Vector2(2,4),3,2,GOLD)
	_spray(pit,_u(2.13,2.64),COPPER,13,8)
	_spray(pit,_u(2.67,3.18),LIME,15,11)
	var root := _ease(2.59,3.48)
	for d: int in [-1,1]:
		if root<=0: continue
		var elbow := pit+Vector2(7*d,-4)*root
		var joint := pit+Vector2(11*d,3)*root
		var end := pit+Vector2(17*d,6)*root
		_line(pit,elbow,WOOD,5)
		_line(elbow,joint,WOOD,5)
		_line(joint,end,WOOD,3)
		_line(joint,joint+Vector2(-d,6)*root,WOOD,2)
		_line(pit,elbow,COPPER,2)
		_line(elbow,joint,COPPER,2)
		_box(elbow-Vector2.ONE,3,1,GOLD)
		_box(end,3,2,MOSS)
	var sprout := _ease(3.09,4.62)
	if sprout>0:
		var tip := pit+Vector2(3*sin(_t*4),-39*sprout)
		_line(pit,tip,MOSS,5)
		_line(pit-Vector2.RIGHT,tip-Vector2.RIGHT,LIME,2)
		for i in 4:
			var k2 := _ease(3.3+i*.2,4.09+i*.23)
			if k2<=0: continue
			var stem := pit.lerp(tip,.34+.16*i)
			_leaf(stem,stem+Vector2((-13 if i%2 else 15)*k2,(-9+sin(6*_t+i)*2)*k2),JADE,LIME)
		var flower := _ease(4.33,5.11)
		_glow(tip,16,GOLD,flower*.58)
		for i in 5:
			var p := tip+Vector2.from_angle(i*TAU/5)*6*flower
			_disc(p,6*flower,WOOD)
			_disc(p,5*flower,RED)
			_disc(p-Vector2.ONE,3*flower,ROSE)
			_box(p-Vector2(1,3),2*flower,1,PINK)
		_disc(tip,4*flower,GOLD)
		_disc(tip-Vector2.ONE,2*flower,IVORY)
		_spray(tip,_u(4.93,5.87),IVORY,21,23)


func _twig(a: Vector2, b: Vector2, width: float, tone: Color) -> void:
	_line(a,b,DEEP,width+2)
	_line(a,b,tone,width)
	_line(a-Vector2.RIGHT,b-Vector2.RIGHT,Color(IVORY,.62))


# 叮贝应着潮水开声，光沿白化的珊瑚骨一路传到枝尖，浮游生物散回海里。
func _coral() -> void:
	var base := Vector2(81,5)
	# 普通入口左边是跟随伙伴，右侧再远一点是沙堆。叮贝隔着脚边送出光波。
	var shell := Vector2(44 if _narrow else -43,2)
	var ring := 0.0
	for i in 3:
		var hit := .62+i*1.25
		var k := _u(hit,hit+1.08)
		ring += _air(k)
		_ripple(shell,k,17,AQUA)
		if k>0 and k<1:
			var source := shell-Vector2(0,13)
			for j in 5:
				var q := maxf(0,k-.022*j)
				var echo := source.lerp(base,q)+Vector2(0,-18*_air(q))
				if not _narrow:
					echo = source.bezier_interpolate(Vector2(-33,39),Vector2(59,17),base,q)
				if j==0: _star(echo,4*_air(q),GOLD)
				else: _disc(echo,2*_air(q),Color(AQUA,.91-.16*j))
	_shadow(shell,13)
	_actor("bay08",shell-Vector2(0,ring*5),25,true,.13*sin(11*_t)*ring,Color(1,1,1,_ease(.15,.81)*(1-_ease(4.73,5.64))))
	_shadow(base,16)
	for i in 5:
		var growth := _ease(.18+i*.14,.93+i*.14)
		if growth<=0: continue
		var j := i-2
		var side := 1 if j>0 else -1
		var root := base+Vector2(1.5*j,-13+absi(j)*4)*growth
		var joint := root+Vector2(6*j+2,-4-2*i)*growth
		var tip := base+Vector2(7*j+1+sin(_t*3+i),-45+8*absi(j)+sin(i*4)*5)*growth
		var split := joint.lerp(tip,.42)
		var fork := split+Vector2(side*(3+i%2),-4)*growth
		var bud := fork+Vector2(-side,-(4+i%3))*growth
		var shine := _ease(1.51+.51*i,1.94+.51*i)*(1-_ease(5.,5.77))
		var tone := STEEL.lerp(RED if i%2 else ROSE,shine)
		_glow(tip,8,ROSE,shine)
		_twig(base,root,6,tone)
		_twig(root,joint,4,tone)
		_twig(joint,tip,3,tone)
		_twig(split,fork,3,tone)
		_twig(fork,bud,2,tone)
		_disc(tip,3,PINK.lerp(GOLD,shine))
		_disc(bud,2,IVORY)
		_star(tip,5*shine*_air(_u(1.67+.51*i,2.67+.51*i)),IVORY)
		var drift := _u(3.96+i*.19,5.65+i*.08)
		if drift>0: _star(tip+Vector2(-21*drift+5*sin(8*drift),-23*drift),4*_air(drift),AQUA)
