extends RefCounted
## 专属技的家族特征层。编号由调用方解析，进化前后不换图案。
## 原有属性、冲刺、弹道和命中光由战场绘制。此层只画随招式运动的物件。

const Ink = preload("res://battle/show_fx_ink.gd")
const Trial = preload("res://battle/trial_fx.gd")
const HIT := 0.42
const O := Vector2.ZERO
const X := Vector2.RIGHT
const Y := Vector2.DOWN
const CREAM := Color("fff5c3")
const GOLD := Color("ffbe38")
const PINK := Color("ff7790")
const MINT := Color("80fba6")
const SEA := Color("2acec5")
const BLUE := Color("60bdff")
const RUBY := Color("fa4350")
const PURPLE := Color("bb8aff")
const DARK := Color("272140")
# 外沿、背光、主色、亮面。每族在主属性上额外取自己的器官色。
const COLORS := [
	[Color("482036"), Color("b73531"), Color("ff7034"), Color("ffce55")],
	[Color("152d58"), Color("2055a4"), Color("18b7d7"), Color("96f5fa")],
	[Color("203929"), Color("387941"), Color("84cb3f"), Color("dafa77")],
	[Color("322059"), Color("6241ac"), Color("ffab24"), Color("ffe965")],
	[Color("1e305f"), Color("4657b6"), Color("68baff"), Color("c2f7ff")],
	[Color("103958"), Color("147e86"), Color("3ed4b1"), Color("b1ffe4")],
	[Color("3c2834"), Color("8d4b39"), Color("d38749"), Color("ffe097")],
	[Color("4e294c"), Color("ba6637"), Color("ffc339"), Color("fff5a8")],
	[Color("251834"), Color("5e3282"), Color("a36add"), Color("ff9acd")],
	[Color("383040"), Color("8d6871"), Color("d8ac83"), Color("fff2d1")],
]
const PROTECT := [1, 12, 22, 23, 27, 37, 38, 48]

var k: Ink
var origin: Vector2
var size: float
var edge: Color
var shade: Color
var main: Color
var light: Color
var phase: float
var grow: float
var fly: float
var age: float
var burst: float
var spread: float


static func paint(c: CanvasItem, num: int, p: float, source: Vector2, target: Vector2, side: int, damage: int) -> void:
	if c == null or side not in [0, 1]: return
	compose(Ink.new(c, side), num, p, source, target, damage)


static func compose(ink: Ink, num: int, p: float, source: Vector2, target: Vector2, damage: int) -> void:
	if num < 1 or num > 50 or num == 18 or not is_finite(p) or p <= 0.0 or p >= 1.0: return
	if not source.is_finite() or not target.is_finite() or (damage <= 0 and p >= HIT): return
	var mark := new()
	mark._paint(ink, num, p, ink.local(source), ink.local(target), damage)


func _paint(ink: Ink, num: int, p: float, a: Vector2, b: Vector2, damage: int) -> void:
	k = ink
	var pal: Array = COLORS[(num - 1) / 5]
	edge = pal[0]
	shade = pal[1]
	main = pal[2]
	light = pal[3]
	phase = p
	grow = smoothstep(0.0, 0.14, p)
	fly = clampf((p / HIT - 0.18) / 0.82, 0.0, 1.0)
	age = clampf((p - HIT) / 0.49, 0.0, 1.0)
	burst = smoothstep(0.33, HIT, p) * (1.0 - smoothstep(HIT, 0.57, p))
	spread = 1.0 - (1.0 - age) ** 3
	var alpha := smoothstep(0.0, 0.075, p) * (1.0 - smoothstep(0.62, 0.91, p))
	if damage <= 0: alpha *= 0.65 * (1.0 - smoothstep(0.28, HIT, p))
	if alpha <= 0.024: return
	k.opacity = alpha
	var power := smoothstep(5.0, 78.0, float(damage))
	size = (0.62 + 0.38 * grow + (0.11 + 0.09 * power) * burst) * (1.0 - 0.22 * age)
	var gap := b - a
	var aim := gap.normalized()
	var lead := minf(121.0, gap.length() * 0.38)
	var reach := a + aim * lead + Y * 8.0
	var touch := b - aim * minf(62.0, gap.length() * 0.33) + Y * 13.0
	if damage <= 0: touch = touch.lerp(reach, 0.36)
	# 近战传入的是移动中的躯干。只在接触前将前缘贴向命中点，避免二次冲刺。
	var u := fly
	if num in Trial.RUSH: u = smoothstep(0.265, HIT, p)
	if num in Trial.CHAINS: u = 1.0 - (1.0 - fly) ** 2
	if num in PROTECT:
		origin = reach + Vector2(2.0 + 9.0 * burst, -24.0 - 29.0 * spread)
	else:
		origin = reach.lerp(touch, u)
		var rise := 21.0 + 20.0 * sin(PI * u)
		if num in [7, 15, 25, 30, 32, 35, 46, 50]: rise += 32.0 * sin(PI * u)
		if num in [9, 14, 17, 31, 34]: rise = -36.0 + 43.0 * burst
		if num in [13, 20, 43, 44]: rise = 0.0
		origin += Vector2(30.0 * spread, -rise - 22.0 * age)
		if num in [9, 20, 29, 43, 45] and age > 0.0:
			origin = origin.lerp(reach, smoothstep(0.13, 0.93, age))
			origin.y -= 31.0 * sin(PI * age)
	origin.y = clampf(origin.y, 216, 419)
	# 只点亮碰撞处的一枚小火花，主体和命中读数留给原特效层。
	if p >= HIT and age < 0.32:
		var tip := b - aim * 14.0 + Y * 9.0
		k.glint(tip, (10.0 + 9.0 * power) * (1.0 - age / 0.32), light, CREAM)
	if num <= 10: _fire_tide(num)
	elif num <= 20: _leaf_bolt(num)
	elif num <= 30: _frost_wind(num)
	elif num <= 40: _rock_light(num)
	else: _dusk_plain(num)


# 所有图案以局部像素绘制。show_fx_ink 统一镜像、取整并裁掉战场外的部分。
func _at(v: Vector2) -> Vector2:
	return origin + v * size


func _line(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	k.line(_at(a), _at(b), width * size, color)


func _rod(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	_line(a, b, width + 5.0, edge)
	_line(a, b, width, color)


func _tip(base: Vector2, point: Vector2, r: float, color: Color) -> void:
	var d := (point - base).normalized()
	k.spike(_at(base - d*2), _at(point + d*4), (r+3) * size, edge)
	k.spike(_at(base), _at(point), r * size, color)


func _box(pos: Vector2, w: float, h: float, color: Color) -> void:
	k.box(_at(pos), w * size, h * size, color)


func _arc(pos: Vector2, w: float, h: float, start: float, sweep: float, width: float, color: Color, tilt := 0.0) -> void:
	k.arc(_at(pos), Vector2(w,h) * size, start, sweep, width * size, color, tilt)


func _ball(pos: Vector2, r: float, color: Color) -> void:
	_box(pos, 2*r+4, 1.3*r+4, edge)
	_box(pos, 1.3*r+4, 2*r+4, edge)
	_box(pos, 2*r, 1.25*r, color)
	_box(pos, 1.3*r, 2*r, color)
	_box(pos - Vector2.ONE*r*0.35, maxf(3,r*0.54), maxf(3,r*0.5), CREAM)


func _kite(a: Vector2, b: Vector2, radius: float, color: Color, glint: Color) -> void:
	var m := a.lerp(b, 0.48)
	var d := (b - a).normalized()
	var n := d.orthogonal()
	k.spike(_at(m), _at(a-d*4), (radius+3)*size, edge)
	k.spike(_at(m), _at(b+d*4), (radius+3)*size, edge)
	k.tri(_at(a), _at(b), _at(m-n*radius), color)
	k.tri(_at(a), _at(b), _at(m+n*radius), glint)


func _bloom(at: Vector2, count: int, radius: float, turn: float, color: Color) -> void:
	for j in count:
		var d := Vector2.from_angle(turn + j * TAU / count)
		_kite(at + d*3, at + d*radius, radius*0.22, color, light)
	_ball(at, 5, GOLD)


func _spark(v: Vector2, r: float, tone: Color) -> void:
	k.glint(_at(v), r * size, tone, CREAM)


# 火与水：炉环扣松果、榴籽迸裂、汽阀、火翼、锻砧，水弦、跳浪、鼓、锚、灯果拳。
func _fire_tide(id: int) -> void:
	match id:
		1: # 炉尾护果
			var turn := phase * 5.7
			for i in 7:
				var start := turn + i * 0.82
				_arc(O, 33, 30, start, 0.91, 15, edge)
				_arc(O, 33, 30, start, 0.84, 10, main if i % 2 else light)
			for j in 3:
				for s in [-1,1]:
					var a := Vector2(9*s, j*8-10)
					_kite(a, Vector2(0,j*7), 5, shade, GOLD)
			_tip(Y*-10, Vector2(9,-23), 5, MINT)
		2: # 榴鳞连爆
			for i in 5:
				var t := clampf((age - 0.052 * i) * 2.6, 0, 1)
				var d := Vector2.from_angle(i*TAU/5 + phase*3.1)
				var core := d * (13.0 + 46.0*t)
				_kite(core-d*10,core+d*12,9,RUBY,main)
				if t > 0: _spark(core, 18.0*sin(t*PI), GOLD)
			_ball(O, 10.0 - 5.0*spread, light)
		3: # 沸腹汽柱
			_box(Y*17, 34, 23, edge)
			_box(Y*17, 28, 18, shade)
			_box(Y*15, 22, 6, main)
			_rod(Vector2(-18,5), Vector2(18,5), 5, GOLD)
			for i in 3:
				var wave := fposmod(phase*3.4 + i/3.0, 1.0)
				var steam := Vector2(10*sin(wave*5), -5-wave*(32+12*burst))
				_arc(steam, 5+9*wave, 4+6*wave, 1.4, -4.6, 8, Color(light,1-wave))
				_box(steam, 6, 6, CREAM)
		4: # 蜕翼龙焰
			for s in [-1,1]:
				for i in 2:
					var dir := Vector2.from_angle(PI + s*(0.13+(0.18+i*0.81)*grow+0.24*sin(phase*20)))
					var root := X * (4+i*7)
					var end := root + dir * (44 - i*7)
					_kite(root, end, 10, RUBY if i else shade, main)
					_line(root, end, 3, light)
					_tip(end-dir*11, end-X*9, 5, GOLD)
			_kite(X*-14, X*16, 8, shade, light)
		5: # 砧牙淬锋
			var gap := 28.0*(1.0-burst)
			_rod(Vector2(-13,17),Vector2(14,17),9,shade)
			_box(Y*8, 20, 16, edge)
			_box(Y*8, 13, 16, main)
			_rod(X*-26, X*26, 8, light)
			for s in [-1,1]: _tip(X*(s*26),Vector2(s*32,-16),6,CREAM)
			var head := Y*(-10-gap)
			_rod(head,head+Vector2(-30,-6),5,shade)
			_rod(head-X*8,head+X*8,12,main)
			for s in [-1,1]: _spark(Vector2(19*s,-7-9*spread),13*burst,GOLD)
		6: # 潮弦珠泡
			_arc(O, 26, 34, -1.6, 4.9, 10, edge, 0.4)
			_arc(O, 26, 34, -1.6, 4.9, 6, SEA, 0.4)
			for i in 3:
				var x := i*11.0-12
				var note := Vector2(x + 5*sin(phase*22+i), 0)
				_line(Vector2(x+9,-24),note,3,light)
				_line(note,Vector2(x-9,24),3,light)
			_ball(Vector2(13*sin(phase*14),-6-26*spread),10,Color("f2bfff"))
		7: # 弹尾越浪
			var hop := -20.0*sin(PI*fly) - 14.0*spread
			for i in 3:
				var c := Vector2(-25+i*21,16+4*sin(i+phase*16))
				_arc(c,13,9,PI,3.8,6,main)
				_box(c+Vector2(7,-7),9,4,light)
			var at := Vector2(-8,hop-6)
			for i in 2:
				_arc(at,13-i*6,13-i*6,phase*6,5.6,5,light if i else main)
			_kite(at+X*6,at+Vector2(31,-13),7,main,light)
		8: # 双腕礁鼓
			_box(Y*10, 49, 24, edge)
			_box(Y*10, 42, 18, shade)
			for i in 4:
				_line(Vector2(-18+i*10,5),Vector2(-13+i*10,15),3,GOLD)
			_rod(Vector2(-23,0),Vector2(23,0),7,light)
			for s in [-1,1]:
				var tap := _beat(phase, HIT + (0.11 if s > 0 else 0.0), 0.12)
				var hand := Vector2(12*s,-26+20*tap)
				_rod(Vector2(36*s,-30),hand,6,main)
				_ball(hand,7,PINK)
				_spark(hand+X*s*12, 11*tap, light)
		9: # 沉锚反钩
			var d := Vector2.from_angle(0.81+fly*0.73+spread*1.65)
			var n := d.orthogonal()
			_arc(-d*26, 7, 7, 0, TAU, 5, GOLD)
			_rod(-d*16,d*25,7,main)
			_rod(-n*14-d*10,n*14-d*10,4,light)
			for s in [-1,1]:
				var claw: Vector2 = n*s*24+d*12
				_rod(d*25,claw,5,main)
				_tip(claw,claw-d*14,7,light)
		10: # 灯果双拳
			for j in 2:
				var tap := _beat(phase,HIT+0.095*j,0.115)
				var c := Vector2(-17*j + 24*tap, j*33-17)
				var r := 12.0+j*3+3*tap
				_tip(c-X*r,c-Vector2(28,13),6,MINT)
				_tip(c-X*r,c-Vector2(29,-11),6,SEA)
				_ball(c,r,RUBY)
				_box(c, 5, 1.65*r, GOLD)
				_spark(c+X*(r+6),13*tap,light)


static func _beat(p: float, at: float, span: float) -> float:
	return smoothstep(at-span, at, p) * (1.0-smoothstep(at, at+span, p))


# 木与雷：叶脉、根须和花粉分别生长，电系以针轮、线圈、双极和磁舌展示蓄放。
func _leaf_bolt(id: int) -> void:
	match id:
		11: # 枫喙钩斩
			var swing := -1.45 + 1.65*fly + 1.4*spread
			for i in 5:
				var d := Vector2.from_angle(swing + (i-2)*0.62)
				var reach := 41.0 - 7*absi(i-2)
				_kite(-d*4, d*reach, 9, RUBY if grow*5 >= i else main, GOLD)
				_line(O,d*reach*0.80,3,CREAM)
			_rod(O,-Vector2.from_angle(swing)*22,4,shade)
		12: # 莲蓬育苗
			var spout := Vector2(4,-24 - 5*sin(phase*13))
			_ball(spout, 11, main)
			for hole in [Vector2(-4,-3),Vector2(5,-2),Vector2(0,5)]:
				_box(spout+hole,4,4,edge)
			for s in [-1,1]:
				var foot := Vector2(19*s,31)
				var bud := foot - Y*(13+13*fly+10*spread)
				_rod(foot,bud,3,main)
				_kite(bud,bud+Vector2(16*s,-13),7,shade,MINT)
				_kite(bud,bud+Vector2(-12*s,-9),6,main,light)
				_box((spout+Y*8).lerp(bud,fposmod(phase*5,1)),4,8,BLUE)
		13: # 支根合笼
			for s in [-1,1]:
				var root := Vector2(27*s,29)
				var elbow := Vector2((45-16*burst-7*spread)*s,-1)
				var top := Vector2((19-23*fly)*s,-34)
				_rod(root,elbow,7,Color("be6534"))
				_rod(elbow,top,7,Color("e98941"))
				_rod(root,top,4,main)
				_tip(elbow,elbow-X*18*s-Y*11,5,light)
				_kite(root,X*s*42+Y*10,6,shade,main)
		14: # 苍耳伏刺
			for i in 8:
				var d := Vector2.from_angle(phase*6.2 + i*TAU/8)
				var barb := d*(21+10*burst+6*spread)
				_rod(d*9,barb,3,main)
				_line(barb,barb+d.orthogonal()*6-d*2,4,light)
			_ball(O,16,shade)
			for i in 5:
				_box(Vector2.from_angle(i*TAU/5+phase*6.2)*10,5,5,light)
		15: # 合欢垂梦
			_arc(Y*-11,34,30,0.06,2.97,11,edge)
			_arc(Y*-11,34,30,0.06,2.97,7,main)
			for i in 9:
				var dir := Vector2.from_angle(-2.94+i*0.35+0.15*sin(phase*9))
				var pollen := Y*5+dir*(21+8*(i%2)+7*grow)
				_line(Y*5,pollen,3,PINK)
				_box(pollen + Y*spread*(i%3)*15,6,6,CREAM if i%2 else PINK)
			_kite(X*-22+Y*5,X*5+Y*8,7,shade,light)
		16: # 三旋针雷
			for i in 3:
				var dir := Vector2.from_angle(i*TAU/3 + 11*phase + 2*spread)
				var pt := dir*(35+17*spread)
				_kite(dir*4,pt,7,main,light)
				_line(pt,pt-dir*11+dir.orthogonal()*10,3,BLUE)
				_spark(pt,7+6*burst,CREAM)
			_ball(O,10,BLUE)
		17: # 疾蹬放电
			var stride := 7.0 + 6*burst - 3*sin(phase*14)
			for i in 4:
				_arc(Vector2(i*stride-23,8-i*4),6,14,0,TAU,4,light if i%2 else main,-0.42)
			var toe := Vector2(4*stride-23,-8)
			_rod(toe-X*7,toe+X*11,5,BLUE)
			_tip(toe,toe+Vector2(20,-17),6,light)
			_tip(X*-13,X*-44+Y*24,7,main)
		19: # 雷闩开合
			var gap := 7.0 + 18.0*grow - 18.0*burst + 5.0*spread
			_rod(-X*24-Y*9,-X*24+Y*9,11,shade)
			for s in [-1,1]:
				var elbow := Vector2(-6,gap*s)
				_rod(Vector2(-24,8*s),elbow,9,main)
				_rod(elbow,Vector2(24,gap*s),9,GOLD)
				_box(Vector2(21,gap*s),13,11,CREAM)
			_line(Vector2(20,-gap),Vector2(13,2),4,BLUE)
			_line(Vector2(13,2),Vector2(24,gap),4,CREAM)
		20: # 磁舌回卷
			_arc(-X*21,18,14,-1.1,4.8,6,PINK,phase*5)
			_arc(O,19,19,PI*0.5,PI,18,edge)
			_arc(O,19,19,PI*0.5,PI*0.5,14,BLUE)
			_arc(O,19,19,PI,PI*0.5,14,RUBY)
			for s in [-1,1]:
				_rod(Y*19*s,Vector2(20,19*s),11,BLUE if s>0 else RUBY)
				_box(Vector2(21,19*s),9,13,CREAM)
				_kite(Vector2(39-16*burst,s*8),Vector2(47-16*burst,s*14),6,shade,light)


# 冰与风：冰鳍拉弦、莲瓣破壳、双角闭门、丝茧收缩；扇骨、瓷羽和风向标各有转轴。
func _frost_wind(id: int) -> void:
	match id:
		21: # 环瞳冰矢
			var notch := X*(-28 + 26*burst)
			for s in [-1,1]:
				var tip := Vector2(-12,s*33)
				_kite(O,tip,6,main,light)
				_line(notch,tip,3,CREAM)
			_rod(notch,X*23,3,light)
			_tip(Vector2(18,0), Vector2(35+13*burst,0),8,main)
			_arc(O,13,13,0,TAU,4,GOLD)
			_ball(O,5,shade)
		22: # 雪莲破卵
			var row := 0.52+0.90*fly+0.38*spread
			for i in range(-2,3):
				var d := Vector2.from_angle(-PI/2 + i*0.46*row)
				_kite(Y*19,Y*19+d*(37+8*(2-absi(i))),9,main,light)
			for s in [-1,1]:
				var shard := Vector2(s*(15+17*spread),21-17*spread)
				_kite(shard-X*10*s,shard+Vector2(s*6,12),8,shade,BLUE)
			_spark(Y*(10-30*spread),8+10*burst,CREAM)
		23: # 合角雪门
			for s in [-1,1]:
				var gate: Vector2 = X*(10+15*(1.0-fly)+5*age)*s
				_box(gate,25,49,edge)
				_box(gate,20,44,main)
				_box(gate+X*6*s,4,43,light)
				_arc(gate-Y*23,14,10,0.2,4.6,8,GOLD,signf(s)*phase)
				for j in 3:
					var base := gate+Vector2(-5*s,j*13-13)
					_tip(base,base+Vector2(-8*s,6*s),6,light)
		24: # 六棱霜茧
			var width := 30.0-12*fly+4*age
			for i in 6:
				var a := Vector2.from_angle(-PI/2+i*TAU/6) * Vector2(width,39)
				var b := Vector2.from_angle(-PI/2+(i+1)*TAU/6) * Vector2(width,39)
				_rod(a,b,4,main)
			for j in 4:
				var y := 12.0*j-18
				_line(Vector2(-width,y+4),Vector2(width,y-4),4,CREAM)
			_kite(Vector2(0,-31+62*fposmod(phase*3,1)),Vector2(0,-17+62*fposmod(phase*3,1)),6,shade,light)
		25: # 卷绒雪球
			for i in 3:
				var r := (i+1)*8.0 + 8*fly
				var spin := 12*phase + i*1.8
				_arc(O,r,r,spin,5.35,7,main if i%2 else light)
				_ball(Vector2.from_angle(spin)*r,6,CREAM)
			_ball(O,7,BLUE)
		26: # 折竹扇刃
			var hinge := Vector2(-22,18)
			var opening := 0.26+1.52*grow-1.19*burst+0.4*spread
			for i in 6:
				var direction := Vector2.from_angle(-0.48+(i/5.0-0.5)*opening)
				var tip := hinge + direction*58
				_kite(hinge,tip,7,shade,main if i%2 else MINT)
				_line(hinge,tip,3,GOLD)
				_box(hinge+direction*33,5,4,CREAM)
			_ball(hinge,5,GOLD)
		27: # 蒲绒托风
			var bend := 0.31*sin(phase*9)
			var b := Vector2.from_angle(-PI/2+bend)
			var canopy := b*6
			_arc(canopy,35,23,PI,PI,10,edge,bend)
			_arc(canopy,35,23,PI,PI,6,light,bend)
			_rod(canopy+b*21,-b*24,4,shade)
			for i in range(-2,3):
				var d := Vector2.from_angle(b.angle()+0.72*i)
				var seed := canopy+d*(19+5*absi(i)+13*spread)
				_line(canopy,seed,3,main)
				_box(seed,7,7,CREAM)
			_ball(-b*25,6,GOLD)
		28: # 榫羽合锋
			for j in 5:
				var gap := (1.0-fly)*17.0+29.0*spread
				var joint := Vector2(j*13-29,13-j*7+gap*(-1 if j%2 else 1))
				_kite(joint+Vector2(-8,12),joint+Vector2(12,-16),9,SEA,light)
				_box(joint+Vector2(6,2),6,7,GOLD)
			if burst>0.0: _line(Vector2(-32,22),Vector2(32,-17),3*burst,CREAM)
		29: # 回岚归影
			for i in 2:
				var root := Vector2(14-i*15,4*i)
				var spin := 7.2*phase + 0.15*i
				for s in [-1,1]:
					var end := root+Vector2(-31,24*s).rotated(spin)
					_kite(root,end,8,main if i else PURPLE,light if i else GOLD)
				_ball(root,5,light)
		30: # 测风掠袭
			var dir := Vector2.from_angle(0.6*sin(phase*13)*(1.0-burst))
			_rod(-dir*29,dir*25,4,light)
			for i in 4:
				var a := i*PI*0.5+PI*0.25 + 0.35*sin(phase*25)
				_kite(O,Vector2.from_angle(a)*29,6,shade,light)
			_tip(dir*17,dir*40,9,RUBY)
			_ball(O,7,BLUE)


# 土与光：岩层交错、落锤、棘轮、谐振与蚁列；光线在棱镜、日盘与罗盘中分合。
func _rock_light(id: int) -> void:
	match id:
		31: # 梭鳞石浪
			for j in 3:
				var drift := 10*sin(phase*16+j*PI)
				for i in 2:
					var x := i*29-28+drift
					var left := Vector2(x,j*13-11-i*8+7*sin(phase*10+i))
					_kite(left,left+Vector2(33,-9),9,shade if j==2 else main,light)
		32: # 山壳坠锤
			var fall := -23.0*(1.0-fly) + 13.0*burst
			var foot := Y*(fall+11)
			_rod(foot-X*29,foot+X*29,9,shade)
			for i in range(-1,2):
				var at := foot+X*i*17
				var peak := at-Y*(43-16*absi(i))+X*8*fly
				_tip(at,peak,14,main)
				_tip(peak.lerp(at,0.36),peak,6,light)
			for s in [-1,1]: _spark(foot+Vector2(34*s,6),13*burst,GOLD)
		33: # 棘轮弹甲
			for i in 8:
				var d := Vector2.from_angle(i*PI*0.25 + 8.0*phase)
				var tip := d*(22+17*burst)+d.orthogonal()*(13-8*burst)
				_tip(d*18,tip,8,main if i%2 else shade)
			_arc(O,19,19,0,TAU,6,Color("e29c48"))
			_arc(O,19,19,8*phase,1.75,5,light)
			_ball(O,9,shade)
		34: # 音叉伏砂
			var resonance := 4*sin(phase*39)
			_rod(Y*2,Y*29,6,main)
			_rod(X*-12,X*12,6,light)
			for s in [-1,1]:
				var tip := Vector2(s*(12+resonance),-33)
				_rod(X*s*12,tip,5,CREAM)
				_arc(tip+Y*13,6,15,-1.1,2.2,4,GOLD,PI if s<0 else 0.0)
				for j in 4:
					_box(Vector2((10+7*j)*s,25-7*sin(j+phase*16)),5,4,main)
		35: # 沙模列阵
			for j in 3:
				var pos := Vector2(27-28*j,j*16-15 + 4*sin(phase*23+j*PI))
				for s in [-1,1]:
					_line(pos,pos+Vector2(8*s,10+2*s),3,main)
					_line(pos+Vector2(7,-4),pos+Vector2(9+6*s,-12),3,GOLD)
				_ball(pos-X*8,6,shade)
				_ball(pos+Vector2(7,-3),5,main)
				_box(pos,6,5,light)
				_box(pos+Vector2(9,-3),3,3,CREAM)
		36: # 棱喙聚光
			var bend := 30.0*(1.0-fly)+17.0*age
			for i in 3:
				var start := Vector2(11, (i-1)*7)
				var tip := Vector2(44, (i-1)*bend)
				_line(start,tip,5,[PINK,GOLD,BLUE][i])
			_line(X*-41,X*-15,6,CREAM)
			_tip(Y*17,Y*-25,25,BLUE)
			_line(Vector2(-17,13),Y*-17,4,light)
			_line(Vector2(0,-17),Vector2(18,15),4,PINK)
			_spark(O,10+9*burst,CREAM)
		37: # 日盘蓄照
			for i in 10:
				var dir := Vector2.from_angle(phase*3.5+i*TAU/10)
				var reach := 26.0 + 7*(i%2) + 9*burst
				_tip(dir*13,dir*reach,6,main if i%2 else RUBY)
			_ball(O,15,shade)
			_ball(O,10,light)
			_spark(O,12+12*burst,CREAM)
		38: # 星花滴露
			_bloom(Y*-15,5,24,-PI/2+phase*2,PINK)
			for j in range(-1,2):
				var fall := fposmod(phase*1.95 + 0.31*j,1)
				var drop := Vector2(16*j, 6+35*fall)
				_tip(drop,drop-Y*13,5,SEA)
				_ball(drop,6,BLUE)
		39: # 罗盘隙跃
			var dir := Vector2.from_angle((1.0-fly)*TAU-0.5+spread*PI)
			_arc(O,25,25,0,TAU,10,edge)
			_arc(O,25,25,0,TAU,5,GOLD)
			for j in 4:
				_box(Vector2.from_angle(j*PI/2)*24,6,6,CREAM)
			_tip(O,-dir*29,6,BLUE)
			_tip(O,dir*29,6,RUBY)
			_ball(O,5,light)
			_arc(X*24, 8+10*burst, 36, -1.5, 3.0, 5, light)
		40: # 三铃洄歌
			for i in range(-1,2):
				var rise := sin(phase*17-i*1.9)
				var pos := Vector2(i*26,6+12*rise)
				_line(Y*-28,pos,3,SEA)
				var enamel: Color = [PINK,light,MINT][i+1]
				_ball(pos+Y*12+X*4*rise,4,light)
				_ball(pos-Y*3,8,enamel)
				_tip(pos+Y*5,pos-Y*9,10,enamel)
				_rod(pos+Vector2(-10,6),pos+Vector2(10,6),3,GOLD)
				if rise<0: _spark(pos-Y*17,8,light)


# 暗与无：剪影和假眼各自开闭。计时、轨道与储粮直接改变物件的运动轨迹。
func _dusk_plain(id: int) -> void:
	match id:
		41: # 月剪扑影
			var pivot := Vector2(5,-2)
			_arc(X*-6,26,28,0.8,4.6,9,light,phase*2.1)
			for s in [-1,1]:
				var dir := Vector2.from_angle(s*(0.88-0.78*burst))
				_kite(pivot-dir*16,pivot+dir*31,7,shade,main)
				_arc(pivot-dir*21,7,7,0,TAU,4,main)
			_ball(pivot,5,CREAM)
		42: # 假眼垂幕
			var opening := 0.35 + 0.65*grow - 0.42*spread
			for s in [-1,1]:
				var hat := Vector2(34*s,-21+18*spread)
				_kite(O,hat,15,shade,main)
				_tip(X*s*21,Vector2(s*32,31-13*opening),10,shade)
			_kite(-X*29,X*29,18*opening,PURPLE,light)
			_ball(O,9*opening,PINK)
			_box(O,5,16*opening,DARK)
			_box(Vector2(-2,-4),4,4,CREAM)
		43: # 幽灯收链
			var lamp := Vector2(9*sin(phase*17),10-12*spread)
			for i in 3:
				_arc(lamp+Y*(-19-i*10),4+i%2*3,7,0,TAU,4,light)
			_kite(lamp-Y*17,lamp+Y*22,18,shade,main)
			_rod(lamp+Vector2(-12,-12),lamp+Vector2(12,-12),4,light)
			_rod(lamp+Vector2(-10,13),lamp+Vector2(10,13),4,light)
			_ball(lamp,7+2*sin(phase*29),SEA)
		44: # 钟链幽牢
			var bell := Vector2(0,-19+18*fly)
			for s in [-1,1]:
				for i in 3:
					var pos := bell+Vector2(s*(20+i*(9-14*fly)),10+i*11)
					_arc(pos,5,7,0,TAU,4,main,s*(0.53-fly))
			_ball(bell,17,shade)
			_tip(bell+Y*8,bell-Y*23,23,main)
			_rod(bell+Vector2(-24,9),bell+Vector2(24,9),6,GOLD)
			_ball(bell+Vector2(9*sin(phase*20),18),6,light)
		45: # 绯花回锋
			var dir := Vector2.from_angle(-1.6+1.3*fly+3.4*spread)
			_kite(-dir*30,dir*48,7,RUBY,light)
			_rod(-dir*21 - dir.orthogonal()*14,-dir*21 + dir.orthogonal()*14,4,GOLD)
			for j in 6:
				var v := Vector2.from_angle(phase*5.0+j*TAU/6)
				var root := -dir*15
				_arc(root+v*12,14,7,-1.9,3.6,5,PINK,v.angle())
				_box(root+v*(21+14*spread),5,5,RUBY)
		46: # 槌冠四拍
			var tick := fposmod((phase-HIT)/0.093,1.0)
			var swing := -(0.52 + 0.76*grow) * sin(tick*PI)
			var head := Vector2(-17,13) + Vector2.from_angle(swing)*35
			_rod(Vector2(-17,13),head,6,main)
			_rod(head-Y*12,head+Y*9,11,light)
			_tip(head-Y*16,head+Vector2(-15,-26),7,RUBY)
			for i in 4:
				var beat := _beat(phase, HIT+i*0.093, 0.093)
				_box(Vector2(i*13-19,29-4*beat),8,5+12*beat,GOLD if beat>0.35 else shade)
		47: # 环珠离心
			for s in [-1,1]:
				var angle: float = phase*(9+2*s)+s*1.8
				var offset := (Vector2.from_angle(angle)*Vector2(34,14)).rotated(s*0.64)
				_arc(O,34,14,0,TAU,4,main if s<0 else light,s*0.64)
				_ball(offset+X*spread*14,7,BLUE if s<0 else GOLD)
			_ball(O,6,shade)
		48: # 逆砂回流
			for s in [-1,1]:
				_rod(Vector2(-18,s*26),Vector2(18,s*26),5,light)
				for sign_x in [-1,1]:
					_line(Vector2(18*sign_x,s*24),O,4,shade)
				var ratio := grow*0.27 + fly*0.18 + 0.48*spread
				if s>0: ratio = 1.0-ratio
				_tip(Y*21*s,Y*s*(21-18*ratio),13*ratio,GOLD)
			for i in 3:
				_box(Y*(12-24*fposmod(i/3.0+phase*3,1)),4,4,CREAM)
			var hand := Vector2.from_angle(-phase*TAU)*38
			_line(O,hand,3,BLUE)
			_spark(hand,7,BLUE)
		49: # 针吻穿隙
			var gap := 8.0 + 18.0*spread
			for s in [-1,1]:
				_kite(Vector2(-10,s*gap),Vector2(19,s*(gap+12)),9,shade,main)
			var needle := Vector2(40*burst-15,0)
			_tip(needle-X*18,needle+X*31,4,CREAM)
			_arc(needle-X*19,6,4,0,TAU,3,light)
			for i in 5:
				var start := Vector2(-19-i*7, 7*sin(phase*22+i))
				var finish := Vector2(-26-i*7,7*sin(phase*22+i+1))
				_line(needle+start,needle+finish,3,RUBY)
		50: # 满颊穗压
			for s in [-1,1]:
				var cheek := Vector2(14*s,12+14*burst)
				_ball(cheek,12+5*fly,shade)
				_box(cheek,13,9,main)
				for i in 3:
					var grain := cheek+Vector2((3+5*i)*s,-18-i*8-10*spread)
					_line(cheek,grain,3,main)
					_kite(grain,grain+Vector2(9*s,-10),6,GOLD,light)
			_spark(Y*(4+14*burst),9+8*burst,light)
