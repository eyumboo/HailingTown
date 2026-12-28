extends RefCounted
## 五种终形专属演出。每帧只读调用方传入的进度，停顿、倒放与重试都无需清理。
const Ink = preload("show_fx_ink.gd")
const HIT := 0.42
const ARTS := ["ember_2", "reed_2", "crag_2", "ray_2", "ex18"]

const FIRE := [Color("542038"), Color("ba3433"), Color("ff6028"), Color("ffb32d"), Color("fff1a0")]
const AIR := [Color("114661"), Color("128582"), Color("46d7ac"), Color("9cf9d1"), Color("e5fff2")]
const STONE := [Color("452f44"), Color("826166"), Color("ccaa89"), Color("f5dbac"), Color("fff7da")]
const TIDE := [Color("203577"), Color("2562c9"), Color("19acd9"), Color("68f2f6"), Color("e1fffc")]
const BOLT := [Color("37235f"), Color("8153c7"), Color("ffad31"), Color("ffdf45"), Color("fff8af")]

const FLAME := [
	"......1....",
	".....12....",
	"....122....",
	"....1231...",
	"..1.1232...",
	"..211232.1.",
	".12223321..",
	".12323432..",
	"1233334321.",
	"1234344332.",
	"1234444432.",
	".12234332..",
	"..1122221..",
]
const LEAF := [
	"........3333",
	"......334420",
	"....3344320.",
	"...3344320..",
	"..2344320...",
	".2344320....",
	".344220.....",
	".43200......",
	"410.........",
]
const FOAM := [
	"....3443..",
	"..3443333.",
	".3432..43.",
	"343...34..",
	"43..3.....",
	"32..433..3",
	"32...34443",
	"132....33.",
	".1222222..",
]


static func paint(c: CanvasItem, art: String, p: float, source: Vector2, target: Vector2, side: int, damage: int) -> void:
	if c == null or art not in ARTS or p <= 0.0 or p >= 1.0: return
	compose(Ink.new(c, side), art, p, source, target, damage)


static func compose(k: Ink, art: String, p: float, source: Vector2, target: Vector2, damage: int) -> void:
	if p <= 0.0 or p >= 1.0 or not is_finite(p) or not source.is_finite() or not target.is_finite(): return
	var start := k.local(source)
	var end := k.local(target)
	var delta := end - start
	var aim := delta.normalized()
	# 以身体前缘为起点。近战时 source 已经移动，不再从出发点重复插值。
	var origin := start + aim * minf(94.0, delta.length()*0.36)
	var strength := smoothstep(0.0, 0.095, p) * (1.0-smoothstep(0.80, 1.0, p))
	if damage <= 0:
		# 招式在目标身前散去，不画命中帧、地裂或落雷。
		if p >= HIT: return
		end -= aim * minf(114.0, delta.length()*0.32)
		strength *= 0.68 * (1.0-smoothstep(0.31, HIT, p))
	k.opacity = strength
	var floor_y := clampf(end.y + 94.0, 326.0, 440.0)
	var weight := 0.90 + 0.19 * smoothstep(12.0, 80.0, float(damage))
	match art:
		"ember_2": _furnace(k, p, origin, end, floor_y, weight)
		"reed_2": _whistle(k, p, origin, end, weight)
		"crag_2": _reef(k, p, origin, end, floor_y, weight)
		"ray_2": _weave(k, p, origin, end, floor_y, weight)
		"ex18": _drum(k, p, origin, end, floor_y, weight)


static func _unit(t: float) -> float:
	return clampf(t, 0.0, 1.0)


static func _out(t: float) -> float:
	return 1.0 - (1.0-_unit(t))**2


## 炉脊巨獾：炉火内吸，鳞缝迸成三条爪痕，落地的炭屑留下短命的小火堆。
static func _furnace(k: Ink, p: float, a: Vector2, b: Vector2, ground: float, force: float) -> void:
	var fly := _unit((p-0.125)/(HIT-0.125))
	var u := fly*fly
	var age := _unit((p-HIT)/0.58)
	var head := a.lerp(b, u) + Vector2.DOWN*(15.0-15.0*u)
	if p < 0.27:
		var heat := _unit(p/0.27)
		for i in 9:
			var dir := Vector2.from_angle(i*2.4+heat*0.52)
			var at := a + dir*(112.0-83.0*heat)
			k.spike(at, at+dir*(14+19*heat), 4, FIRE[1])
			k.line(at, at+dir*12, 3, FIRE[3])
		k.arc(a, Vector2(42,65)*(1.14-heat*0.42), -1.44, 2.95, 8, FIRE[2], -0.19)
		k.arc(a, Vector2(37,59)*(1.14-heat*0.42), -1.16, 2.13, 5, FIRE[4], -0.19)
	# 主焰之外另有断续的逆向火星。命中后尾迹先断，火焰再熄。
	var wake := smoothstep(0.10,0.25,p)*(1.0-smoothstep(HIT,0.60,p))
	if wake > 0:
		var reach := minf(515.0, 116.0+390.0*fly) * (1.0-_out(age*2.7))
		# 焰舌在不同的时刻脱离前缘，让冲刺轮廓有起伏。
		for i in 5:
			var drift := fposmod(p*5+i*0.618,1.0)
			var root := head-Vector2(23+reach*(0.03+0.21*drift),(i-2)*12.0)
			var tip := root-Vector2(reach*(0.16+0.21*drift),19+18*sin(p*37+i))
			var heat := wake*(1.0-drift*drift)
			k.spike(root,tip,20.0,Color(FIRE[1],heat))
			k.spike(root,tip.lerp(root,0.23),15.0,Color(FIRE[2],heat))
			k.spike(root,tip.lerp(root,0.44),8.0,Color(FIRE[3],heat))
		for i in 7:
			var lane := float(i-3)
			var root := head + Vector2(-18, lane*9)
			var tail := root + Vector2(-reach*(0.55+(i*13%7)*0.08), lane*13+8*sin(41*p+i))
			k.spike(root, tail, 10.0, Color(FIRE[0],wake*0.67))
			k.spike(root-Vector2(3,0), tail.lerp(root,0.09), 7.0, Color(FIRE[1+i%2],wake))
			k.spike(root, tail.lerp(root,0.32), 4.0, Color(FIRE[3],wake))
		for i in 16:
			var f := fposmod(p*3.8+i*0.618,1.0)
			var at := head - Vector2(f*reach+12, (i*47%113)-59+52*f*f)
			k.line(at,at+Vector2(9+i%5*9,2),3,Color(FIRE[2+i%3],wake*(1-f*0.65)))
		k.arc(head-Vector2(38,0),Vector2(42,69),-1.55,3.1,15,Color(FIRE[2],wake))
		k.arc(head-Vector2(42,0),Vector2(42,65),-1.48,2.77,7,Color(FIRE[4],wake))
	if p < HIT: return
	var burn := 1.0-smoothstep(0.0,0.43,age)
	if burn > 0:
		for i in 3:
			var at := b + Vector2((i-1)*31, (i-1)*9)
			var edge := Vector2(67,-86+i*10)*force*(0.87+0.56*_out(age*4))
			k.spike(at+edge*0.60,at-edge,16*burn,Color(FIRE[0],burn))
			k.spike(at-edge*0.45,at+edge,17*burn,Color(FIRE[2],burn))
			k.spike(at+edge*0.40,at-edge*0.96,10*burn,Color(FIRE[3],burn))
			k.line(at-edge*0.59,at+edge*0.73,6*burn,Color(FIRE[4],burn))
		for i in 11:
			var dir := Vector2.from_angle(i*2.4)*Vector2(1.55,0.92)
			var base := b + dir*(13+age*144)
			k.spike(base,base+dir*(51+i*17%66)*force,9*burn,Color(FIRE[2+i%2],burn))
		k.glint(b,28*burn,FIRE[3],FIRE[4])
	for i in 18:
		var t := _unit(age*(1.15+(i%5)*0.11))
		var vel := Vector2((i*137%401)-156,-(i*43%91)-40)
		var pos := b + vel*Vector2(_out(t),4*t*(1-t)) + Vector2.DOWN*(ground-b.y)*t*t
		k.box(pos,9*(1-t),8*(1-t),FIRE[0])
		k.box(pos-Vector2(0,3),6*(1-t),5*(1-t),FIRE[2+i%2])
	for i in 8:
		var t := (age-0.045*(i%4))/(0.52+0.091*(i%5))
		if t <= 0 or t >= 1: continue
		var at := Vector2(b.x-360+i*59+i*37%43,ground+(i*17%31)-12)
		var alpha := sin(t*PI)
		var size := 2 if i in [3,5] and alpha > 0.7 else 1
		k.box(at,58*alpha*size,9,Color(FIRE[0],alpha*0.82))
		k.box(at,46*alpha*size,3,Color(FIRE[2],alpha))
		var flicker := sin(32*age+i*3)
		k.stamp(at+Vector2(6*flicker,-15*size+5*flicker),FLAME,FIRE,alpha,flicker>0,size)
		k.box(at+Vector2(10*flicker,-22*size-54*fposmod(age*3+i*0.61,1.0)),4,7,Color(FIRE[3],alpha))


## 凌风笙鹭：三枚弧形气刃从不同高度抵达。前一圈破开时后一圈仍在路上。
static func _whistle(k: Ink, p: float, a: Vector2, b: Vector2, force: float) -> void:
	a += Vector2(0,-27)
	if p < 0.38:
		for i in 3:
			var f := _unit((p-0.054*i)/0.28)
			var at := a + Vector2(28*f, i*14-14)
			var wind := sin(PI*f)
			k.arc(at,Vector2(17+33*f,30+58*f),-1.52,3.12,7,Color(AIR[2],wind))
			k.glint(at+Vector2(20,0),wind*14,FIRE[3],AIR[4])
	for i in 3:
		var strike := HIT + 0.094*i
		var flight := _unit(1.0+(p-strike)/0.305)
		var t := (p-strike)/0.32
		if flight <= 0 or t >= 1.0: continue
		var loft: float = [-78.0, 63.0, -12.0][i]
		var focus := b+Vector2(12*(i-1), (i-1)*17)
		var tail := _unit(flight-0.53+maxf(0,t)*2.0)
		if tail < flight:
			var prev := _whistle_point(a,focus,tail,loft)
			for j in range(1,12):
				var point := _whistle_point(a,focus,lerpf(tail,flight,j/11.0),loft)
				k.line(prev,point,3+6*j/11.0,Color(AIR[0],0.56))
				k.line(prev,point,3,Color(AIR[3],0.94))
				if j%3:
					k.line(prev+Vector2.DOWN*10,point+Vector2.DOWN*10,3,Color(AIR[2],0.67))
				prev = point
		if t < 0:
			var pos := _whistle_point(a,focus,flight,loft)
			var scale := smoothstep(0,0.19,flight)
			var tilt := (i-1.0)*0.37
			var span := Vector2(36+16*flight,44+37*flight)*scale
			k.arc(pos,span,-1.92,3.84,16,Color(AIR[0],0.78),tilt)
			k.arc(pos,span,-1.89,3.78,11,AIR[2],tilt)
			k.arc(pos+Vector2(3,0),span,-1.77,3.52,5,AIR[4],tilt)
			k.arc(pos-Vector2(13,0),span*0.94,-1.33,2.66,4,FIRE[3],tilt)
			k.glint(pos+(Vector2.RIGHT*span.x).rotated(tilt),11*scale,AIR[2],AIR[4])
		else:
			var opening := _out(t)
			var fade := 1.0-smoothstep(0.14,0.95,t)
			var radii := Vector2(29+122*opening,45+81*opening)*force
			for wing in [-1,1]:
				var offset: float = wing*1.67+t*2.1+i*0.94
				k.arc(focus,radii,offset,2.18,12*(1-t),Color(AIR[1],fade),0.34)
				k.arc(focus,radii,offset,1.94,6*(1-t),Color(AIR[3],fade),0.34)
			var slash := Vector2.from_angle((i-1)*0.87-0.31)
			var length := 106+opening*69
			k.spike(focus-slash*length*0.60,focus+slash*length,13*fade,Color(AIR[2],fade))
			k.spike(focus+slash*length*0.43,focus-slash*length,6*fade,Color(AIR[4],fade))
			k.glint(focus,34*(1-t),FIRE[3],AIR[4])
	if p < HIT: return
	var age := (p-HIT)/0.58
	for i in 13:
		var t := _unit((age-i%3*0.11)*1.3)
		if t <= 0 or t >= 1: continue
		var drift := Vector2((i*123%361-184)*_out(t),-(i*29%127)*4*t*(1-t)+95*t*t)
		var at := b+drift+Vector2(25*sin(i*3+t*8), 9*sin(t*14+i))
		var fade := 1.0-smoothstep(0.63,1,t)
		if i%3 == 0:
			k.stamp(at,LEAF,AIR,fade,sin(i+t*6)>0)
		else:
			var dir := Vector2.from_angle(i*4+t*6)
			k.spike(at-dir*6,at+dir*15,4,Color(AIR[1+i%3],fade))


static func _whistle_point(a: Vector2, b: Vector2, u: float, loft: float) -> Vector2:
	# 刃口在中心之前到达，因此把行程终点略微收回。
	return a.lerp(b-Vector2(44,0),u) + Vector2.DOWN*loft*sin(PI*u)


## 海拱巨蟹：浅色石英帽、灰紫背阴面与橙色夹层。岩块从同一受力面断开。
static func _block(k: Ink, base: Vector2, w: float, h: float, lean: float, alpha: float) -> void:
	if h < 3 or w < 3: return
	var a := base-Vector2(w*0.46,0)
	var b := base+Vector2(w*0.47,-h*0.06)
	var c := base+Vector2(lean+w*0.39,-h*0.87)
	var d := base+Vector2(lean-w*0.10,-h)
	var e := base+Vector2(lean-w*0.43,-h*0.71)
	var ridge := base+Vector2(lean+w*0.06,-h*0.66)
	var foot := base+Vector2(w*0.15,-h*0.02)
	k.tri(a,e,foot,Color(STONE[2],alpha))
	k.tri(e,ridge,foot,Color(STONE[2],alpha))
	k.tri(foot,ridge,c,Color(STONE[1],alpha))
	k.tri(foot,c,b,Color(STONE[1],alpha))
	k.tri(e,d,ridge,Color(STONE[4],alpha))
	k.tri(d,c,ridge,Color(STONE[3],alpha))
	k.line(a,e,4,Color(STONE[0],alpha))
	k.line(c,b,4,Color(STONE[0],alpha))
	k.line(b,a,4,Color(STONE[0],alpha))
	if w > 30:
		k.line(e,d,5,Color(STONE[0],alpha))
		k.line(d,c,5,Color(STONE[0],alpha))
		k.line(e,ridge,4,Color(STONE[4],alpha))
		k.line(foot.lerp(ridge,0.4),c.lerp(b,0.37),4,Color(STONE[2],alpha))
		k.spike(a.lerp(e,0.44),foot.lerp(ridge,0.27),5,Color(STONE[3],alpha))
	if w > 80:
		k.spike(e,foot.lerp(ridge,0.58),8,Color(STONE[3],alpha))
		k.line(e.lerp(d,0.57),ridge.lerp(e,0.31),4,Color(STONE[2],alpha))
		k.line(ridge.lerp(e,0.31),ridge.lerp(foot,0.29),4,Color(STONE[1],alpha))


static func _reef(k: Ink, p: float, a: Vector2, b: Vector2, ground: float, force: float) -> void:
	var foot := Vector2(b.x,ground)
	var q := _unit((p-0.12)/(HIT-0.12))
	var flight := q*q
	var age := _unit((p-HIT)/0.58)
	var shadow := smoothstep(0.10,HIT,p)*(1.0-smoothstep(0.52,0.91,p))
	var depth := ground-b.y
	for i in 7:
		var f := _unit((p-0.016*i)/0.34)
		if f <= 0 or f >= 1: continue
		var at := a.lerp(b, f*0.48) + Vector2((i%3-1)*39,48-f*(87+i*13%60))
		_block(k,at,14+i%3*8,18+i%3*7,5,sin(f*PI))
	# 阴影先收紧，石块在最后一段加速下落。贴近目标时缩短抛物线。
	if p < HIT:
		var to := b+Vector2.DOWN*12
		var lift := clampf(minf(a.y,to.y)-Ink.TOP-100.0,0.0,93.0)
		var pos := a.lerp(to,q*(2-q))
		pos.y = lerpf(a.y,to.y,flight)-lift*4.0*q*(1.0-q)
		var size := smoothstep(0.035,0.25,p)*clampf((pos.y-Ink.TOP-7)/88,0.0,1.0)
		var tilt := -32+45*q
		k.arc(foot,Vector2(118-34*flight,22-5*flight),0,TAU,6,Color(STONE[0],shadow*0.75))
		k.arc(foot,Vector2(101-37*flight,16),0,TAU,3,Color(STONE[4],shadow))
		for i in 7:
			var end := pos-Vector2(i*19-54,49+(i%3)*15)*size
			var length := minf(28+(i*47%54),maxf(0,end.y-Ink.TOP-6))
			if length < 6: continue
			k.line(end,end+Vector2(-length*(1-q),-length*q),3,Color(STONE[3+i%2],q))
		_block(k,pos,144*size,88*size,tilt,size)
		return
	var expansion := _out(age*2.2)
	for i in 2:
		var v := _unit((age-i*0.10)*2)
		if v > 0 and v < 1:
			k.arc(foot,Vector2(59+178*_out(v),15+33*_out(v)),0,TAU,8-i*4,Color(STONE[3+i],1-v))
	for side in [-1,1]:
		var start := foot
		for j in 6:
			var point := foot+Vector2(side*(j+1)*38.0*expansion, (j*31%27)-14.0)
			k.line(start,point,8-j,Color(STONE[0],shadow))
			k.line(start+Vector2.DOWN*4,point+Vector2.DOWN*4,3,Color(STONE[3],shadow*0.9))
			if j%2:
				k.spike(point,point+Vector2(side*31,19),4,Color(STONE[0],shadow))
			start = point
		for j in 3:
			var t := _unit((age-0.056*j)*1.45)
			var height: float = (_out(t*3.75)-smoothstep(0.46,1.0,t))*(depth+54-35*j+side*(8-j*9))
			var origin := foot+Vector2(side*(31+56*j)*expansion,6*j)
			_block(k,origin,69-9*j,height,(j+1)*side*19+sin(5*j+side)*8,(1.0-t*t))
	# 重击只占短促的一拍，随后露出目标。小碎块走独立抛物线。
	var snap := 1.0-smoothstep(0.03,0.26,age)
	if snap > 0:
		for i in 7:
			var dir := Vector2.from_angle(-2.88+i*0.45)
			k.spike(b+Vector2.DOWN*24,b+dir*(87+(i*33%62))*force,12*snap,Color(STONE[3+i%2],snap))
		k.spike(b-Vector2(0,70),foot,31*snap,Color(STONE[4],snap))
	for i in 15:
		var t := _unit(age*(1.15+i%5*0.21))
		if t >= 1: continue
		var v := Vector2((i*73%431-218)*_out(t),depth*t*t-(47+i*37%83)*4*t*(1-t))
		var at := b+v+Vector2((i*43%113-56)*(1-t),0)
		var visibility := smoothstep(0,0.079,t)*(1.0-smoothstep(0.65,1.0,t))
		_block(k,at,10+i%4*6,9+i%4*5,7*sin(t*9+i),visibility)
	k.glint(b,36*snap,FIRE[3],STONE[4])
	for i in 16:
		var f := _unit((age-i%4*0.04)*1.27)
		var at := foot+Vector2((i*97%451-225)*_out(f*2), (i%5)*6.0-36*f)
		var size := sin(f*PI)
		k.box(at,52*size,11*size,Color(STONE[2],0.44*size))
		k.box(at-Vector2(7,6),26*size,7*size,Color(STONE[4],0.71*size))


## 织澜翼鳐：双尾各牵一股浪纱，交织到落点后翻成两道卷潮。
static func _stream(a: Vector2, b: Vector2, u: float, wing: int) -> Vector2:
	var offset := sin(u*TAU)*wing*(61.0+16*u) - sin(u*PI)*19.0
	return a.lerp(b,u)+Vector2.DOWN*offset


static func _weave(k: Ink, p: float, a: Vector2, b: Vector2, ground: float, force: float) -> void:
	var t := _unit((p-0.085)/(HIT-0.085))
	var age := _unit((p-HIT)/0.58)
	var tail := _unit(age*2.34)
	var fade := 1.0-smoothstep(0.11,0.44,age)
	var rose := Color("ef9cda")
	if p < 0.29:
		var seed := smoothstep(0,0.14,p)-smoothstep(0.14,0.29,p)
		for side in [-1,1]:
			var at := a+Vector2(-8,side*49*seed)
			k.arc(at,Vector2(43,34),side*p*16,4.6,8,Color(TIDE[2],seed))
			k.arc(at,Vector2(35,30),side*p*16+0.4,4.1,4,Color(TIDE[4],seed))
			k.glint(at,14*seed,rose,TIDE[4])
	if t > tail and fade > 0:
		for side in [-1,1]:
			# 每层沿整条浪纱画完再叠下一色，避免分段轮廓割断高光。
			var path := PackedVector2Array()
			var breadth := PackedFloat32Array()
			for j in 28:
				var f := j/27.0
				path.append(_stream(a,b,lerpf(tail,t,f),side))
				breadth.append((0.27+0.73*sin(f*PI))*smoothstep(0.0,0.16,t)*fade)
			for layer in 5:
				var ink: Color = [TIDE[0],TIDE[1],TIDE[2],TIDE[4],rose if side<0 else TIDE[3]][layer]
				ink.a = fade*(0.84 if layer in [0,4] else 1.0)
				var shift: Vector2 = Vector2.DOWN*side*[0,0,4,7,-16][layer]
				var width: float = [24,18,11,5,3][layer]
				for j in range(1,28):
					if layer == 4 and j%5 == 0: continue
					var from := path[j-1]+shift*breadth[j-1]
					var to := path[j]+shift*breadth[j]
					k.line(from,to,width*breadth[j] if layer < 4 else 3.0,ink)
			k.glint(path[-1],17*fade,rose,TIDE[4])
			if age == 0 and t > 0.15: k.stamp(path[-1],FOAM,TIDE,fade,side<0)
	for i in 14:
		var f := (i*37%113)/114.0
		if f > t: continue
		var age_drop := _unit((t-f)*0.49+age*1.41)
		var pos := _stream(a,b,f,1 if i%2 else -1)
		pos += Vector2(19*age_drop,-48*age_drop+12*sin(0.4*i+age_drop*TAU))
		k.glint(pos,(8+i%3*3)*sin(age_drop*PI),TIDE[3] if i%3 else rose,TIDE[4])
	if p < HIT: return
	for side in [-1,1]:
		var peel := _out(age*1.87)
		var alpha := 1.0-smoothstep(0.19,0.72,age)
		var at := b+Vector2(15+side*84*peel,-side*40*peel)
		var r := Vector2(38+59*peel,55+65*peel)*force
		var angle: float = -1.91+side*PI*0.51+age*3.4
		k.arc(at,r,angle,3.69,24*alpha,Color(TIDE[0],alpha),-0.49)
		k.arc(at,r,angle,3.6,19*alpha,Color(TIDE[2],alpha),-0.49)
		k.arc(at,r*0.965,angle,3.43,9*alpha,Color(TIDE[3],alpha),-0.49)
		k.arc(at,r*0.89,angle+0.3,2.7,4*alpha,Color(TIDE[4],alpha),-0.49)
		k.arc(at,r*0.72,angle+0.29,2.75,4*alpha,Color(rose,alpha),-0.49)
		var curl := at+(Vector2.from_angle(angle+3.55)*r).rotated(-0.49)
		k.stamp(curl,FOAM,TIDE,alpha,side>0)
		k.glint(curl+Vector2.UP*9,13*alpha,rose,TIDE[4])
		var slice := 1.0-smoothstep(0,0.34,age)
		var dir := Vector2(123,-side*81)*force
		k.spike(b-dir*0.57,b+dir,13*slice,Color(TIDE[3],slice))
		k.spike(b+dir*0.42,b-dir,7*slice,Color(TIDE[4],slice))
	k.glint(b,29*(1.0-_out(age*4)),rose,TIDE[4])
	for i in 17:
		var u := _unit(age*(1.28+0.1*(i%6)))
		var at := b+Vector2((i*113%387-184)*u, (ground-b.y)*u*u-4*u*(1-u)*(i*23%109))
		var dir := Vector2((i*113%387-184)*0.08,(u-0.4)*46)
		k.spike(at,at-dir,5*(1.0-u*u),Color(TIDE[2+i%2],1.0-u*u))
		k.box(at,5,5,Color(TIDE[4],1.0-u))
	for i in 5:
		var u := _unit((age-0.13-i*0.081)*1.92)
		if u <= 0 or u >= 1: continue
		var at := Vector2(b.x+(i*113%239)-130,ground+(i%3)*13)
		var r := Vector2(97,16)*_out(u)
		k.arc(at,r,0,TAU,5,Color(TIDE[1],1-u))
		k.arc(at+Vector2.UP*3,r,-0.18,2.74,4,Color(TIDE[3],1-u))
		k.glint(at-Vector2(24,3),10*sin(u*PI),TIDE[3],TIDE[4])


## 雷鼓熊蛙：从两侧掌心传出鼓波，主电弧触地后分叉，余电沿两圈波纹散开。
static func _bolt(k: Ink, a: Vector2, b: Vector2, seed: int, width: float, alpha: float) -> void:
	if alpha < 0.04 or a.distance_squared_to(b) < 12: return
	var normal := (b-a).orthogonal().normalized()
	var points := PackedVector2Array([a])
	var step := minf(26,(b-a).length()*0.17)
	for i in range(1,8):
		var jag := (0.30+((i*43+seed*23)%68)*0.010)*(-1 if (i+seed)%2 else 1)
		var f: float = [0,0.21,0.17,0.49,0.43,0.74,0.66,0.85][i]
		f += sin(seed*3+i*1.4)*0.036
		points.append(a.lerp(b,f)+normal*step*jag)
	points.append(b)
	for layer in 3:
		var stroke := width*(1.0 if layer == 0 else (0.57 if layer == 1 else 0.22))
		var tint := Color(BOLT[1 if layer == 0 else (2 if layer == 1 else 4)],alpha)
		for i in 8:
			k.line(points[i],points[i+1],stroke,tint)


static func _drum(k: Ink, p: float, a: Vector2, b: Vector2, ground: float, force: float) -> void:
	var t := _unit((p-0.15)/(HIT-0.15))
	var age := _unit((p-HIT)/0.58)
	var spark := floori(p*12)
	var foot := Vector2(b.x,ground)
	if p < HIT:
		for i in 2:
			var at := a+Vector2(-24,-55+106*i)
			var q := _unit(p/0.23)
			var span := Vector2(27,42)*(1.34-0.59*q)
			var f := 1.0-smoothstep(0.21,0.36,p)
			k.arc(at,span,0,TAU,9,Color(BOLT[0],f),0.2)
			k.arc(at,span,0,TAU,4,Color(BOLT[3],f),0.2)
			_bolt(k,at,a+Vector2.RIGHT*42,spark+i,8,f)
			k.glint(at,17*f,BOLT[3],BOLT[4])
		if p > 0.15:
			for i in 3:
				var q := t-i*0.21
				if q <= 0: continue
				var center := a.lerp(b,q)
				var size := Vector2(25+19*q,36+65*q)
				var f := smoothstep(0,0.12,q)*(1.0-0.20*i)
				k.arc(center,size,0,TAU,11,Color(BOLT[0],0.79*f),-0.12)
				k.arc(center,size,0,TAU,6,Color(BOLT[3],f),-0.12)
				k.arc(center,size*0.86,-1.33,2.95,3,Color(BOLT[4],f),-0.12)
				if i < 2:
					for side in [-1,1]:
						var tail := a.lerp(b,maxf(0,q-0.21))
						_bolt(k,tail+Vector2(0,side*size.y*0.58),center+Vector2(0,side*size.y*0.78),spark+i,8,f)
		return
	if age < 0.16:
		for i in 2:
			var u := age/0.16
			var at := a.lerp(b,1.0-0.21*(i+1)*(1-u))
			k.arc(at,Vector2(42,87)*(1+0.42*u),-1.5,3.0,6,Color(BOLT[3],(1-u)*0.7),-0.12)
	var hit := 1.0-smoothstep(0.09,0.45,age)
	# 第一次落雷强，随后的两次只让已有的分支重新亮起。
	var echo := maxf(0.0, 1.0-absf(age-0.41)*9.0)*0.66 + maxf(0.0,1.0-absf(age-0.62)*11.0)*0.38
	var power := maxf(hit,echo)
	if power > 0.02:
		var upper := Vector2(b.x+45, maxf(159,b.y-157))
		_bolt(k,upper,b,spark,25*force,power)
		_bolt(k,b,foot,spark+1,17*force,power)
		for i in 5:
			var theta := -2.83+i*1.24
			var at := b+Vector2.from_angle(theta)*Vector2(122,87)*(0.86+_out(age*4)*0.67)
			_bolt(k,b,at,spark+i,10,power*0.93)
			k.glint(at,13*power,BOLT[3],BOLT[4])
		for i in 7:
			var dir := Vector2.from_angle(i*TAU/7+0.21)
			k.spike(b+dir*12,b+dir*(50+23*(i%2)),9*power,Color(BOLT[3],power))
		k.glint(b,42*power,BOLT[2],BOLT[4])
	for i in 3:
		var f := _unit((age-i*0.132)*1.48)
		if f <= 0 or f >= 1: continue
		var span := Vector2(196,38)*_out(f)
		var alpha := 1.0-f*f
		k.arc(foot,span,0,TAU,8,Color(BOLT[0],0.80*alpha))
		k.arc(foot,span,0,TAU,4,Color(BOLT[3],alpha))
		for side in [-1,1]:
			var at := foot+Vector2(side*span.x,0)
			_bolt(k,at,at+Vector2(52*side,-20-27*(1-f)),spark+i,8,alpha)
			k.glint(at,14*alpha,BOLT[3],BOLT[4])
	for i in 12:
		var u := _unit((age-i%4*0.08)*1.4)
		var at := foot+Vector2((i*79%347-173)*_out(u), -(33+i*59%108)*sin(u*PI))
		k.glint(at,(9+i%3*4)*sin(PI*u),BOLT[1 if i%3==0 else 3],BOLT[4])
