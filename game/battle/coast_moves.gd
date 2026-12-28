extends RefCounted
## 原生四族共用演出。只读本帧的进度与站位，允许停帧、回放和切镜。
const Ink = preload("show_fx_ink.gd")
const HIT := 0.42
const FAMILIES := ["tide", "lamp", "oat", "spark"]

const SEA := [Color("173775"),Color("256ace"),Color("12b9d2"),Color("7efdeb"),Color("effffa")]
const PEARL := [Color("642e6b"),Color("c1558c"),Color("ff93b8"),Color("ffd6b0"),Color("fffaf4")]
const LENS := [Color("532143"),Color("b52b43"),Color("ff6622"),Color("ffbf2f"),Color("fff5b6")]
const FIELD := [Color("11443e"),Color("267963"),Color("79c94c"),Color("c9f46c"),Color("edffd3")]
const EAR := [Color("542f22"),Color("c56e27"),Color("efaa2f"),Color("ffde69"),Color("fff6bd")]
const IRON := [Color("171937"),Color("424c79"),Color("7d98c4"),Color("9ef9ff"),Color("fffed2")]
const POLE := [Color("243174"),Color("1671c1"),Color("12dfef"),Color("ffba28"),Color("fff875")]

const SCALLOP := [
	"......00000......",
	"...00034443000...",
	".003430343034300.",
	"03433403430433430",
	"04323330303323430",
	"03213322422331230",
	"01221234443212210",
	".012114444411210.",
	"..0121344431210..",
	"...01223332210...",
	"...01321112310...",
	"...00001110000...",
]
const CREST := [
	".........444444......",
	"......44433334444....",
	"....44433332223344...",
	"...443332222222344...",
	"..4433222111112344...",
	".4433221111..12343...",
	".43322111.....144....",
	"44332211......143....",
	"4332211.......34.....",
	"43222111....434......",
	"33212221112334....4..",
	"321122221123344..434.",
	"22111222222334444343.",
	"11111122222223333322.",
	"01111112222222222110.",
]
const CINDER := [
	"....3....",
	"....32...",
	"...232...",
	".1.2332..",
	".222332.2",
	"123344321",
	"123444321",
	".1234321.",
	"..11211.."
]
const FILINGS := [
	"...00...",
	"..0230..",
	".023420.",
	"02343210",
	"01232110",
	".012110.",
	"..0110..",
	"...00...",
]


static func paint(c: CanvasItem, family: String, p: float, source: Vector2, target: Vector2, side: int, damage: int) -> void:
	if c == null or family not in FAMILIES or p<=0 or p>=1:
		return
	compose(Ink.new(c,side),family,p,source,target,damage)


static func compose(k: Ink, family: String, p: float, source: Vector2, target: Vector2, damage: int) -> void:
	if family not in FAMILIES or p<=0 or p>=1 or not is_finite(p):
		return
	if not source.is_finite() or not target.is_finite():
		return
	var caster := k.local(source)
	var b := k.local(target)
	var axis := b-caster
	var aim := axis.normalized()
	var a := caster+aim*minf(94.0,axis.length()*0.36)
	k.opacity = smoothstep(0.0,0.095,p)*(1.0-smoothstep(0.80,1.0,p))
	if damage<=0:
		if p>=HIT: return
		b -= aim*minf(114.0,axis.length()*0.32)
		k.opacity *= 0.68*(1.0-smoothstep(0.31,HIT,p))
	var floor_y := clampf(b.y+94.0,326.0,440.0)
	var power := 0.90+0.19*smoothstep(12.0,80.0,float(damage))
	match family:
		"tide": _undertow(k,p,caster,a,b,floor_y,power)
		"lamp": _focus(k,p,a,b,power)
		"oat": _harvest(k,p,caster,a,b,floor_y,power)
		"spark": _rail(k,p,a,b,floor_y,power)


static func _out(t: float) -> float:
	return 1.0-(1.0-clampf(t,0.0,1.0))**2


static func _pearl(k: Ink, pos: Vector2, radius: float, alpha: float) -> void:
	if radius<2 or alpha<0.03: return
	k.box(pos,radius*2.1,radius*1.24,Color(PEARL[0],alpha))
	k.box(pos,radius*1.21,radius*2.1,Color(PEARL[0],alpha))
	k.box(pos,radius*1.58,radius*1.58,Color(PEARL[1],alpha))
	k.box(pos,radius*1.58,radius*1.04,Color(PEARL[2],alpha))
	k.box(pos,radius*1.0,radius*1.58,Color(PEARL[2],alpha))
	k.box(pos-Vector2(0.24,0.22)*radius,radius*0.91,radius*0.85,Color(PEARL[3],alpha))
	k.glint(pos-Vector2(0.19,0.28)*radius,radius*0.65,Color(PEARL[4],alpha),Color(PEARL[4],alpha))


static func _recede(b: Vector2, home: Vector2, f: float) -> Vector2:
	var lift := minf(108,maxf(0,minf(b.y,home.y)-Ink.TOP-31))
	return b.lerp(home,f)+Vector2.UP*lift*sin(PI*f)


## 贝心回潮。贝扇托出珠心，浪头压向目标。命中后珠心沿高处退回当前出手者。
static func _undertow(k: Ink, p: float, caster: Vector2, a: Vector2, b: Vector2, floor_y: float, power: float) -> void:
	var fly := clampf((p-0.156)/(HIT-0.156),0,1)
	var age := maxf(0,(p-HIT)/(1.0-HIT))
	var crest := a.lerp(b,fly*fly)+Vector2.DOWN*(24+30*sin(fly*PI))*(1-fly)
	var surge := 1.0-smoothstep(0.02,0.28,age)
	var shell := a+Vector2(-12,28)
	var opening := smoothstep(0,0.12,p)*(1.0-smoothstep(0.19,0.36,p))
	if opening>0:
		k.arc(shell,Vector2(58,31)*opening,0.05,3.05,9,Color(SEA[2],opening))
		k.stamp(shell,SCALLOP,PEARL,opening,false,3 if p>0.084 else 1)
		k.glint(shell+Vector2.UP*7,18*opening,PEARL[3],PEARL[4])
	if fly>0 and surge>0:
		# 先长出一层短卷浪，水线向后收窄，最前端始终跟随浪头。
		var wake := minf(338,crest.distance_to(a)+16)*surge
		var swell := smoothstep(0,0.45,fly)
		var ledge := crest+Vector2(-37,26)
		for i in 13:
			var f := i/13.0
			var point := ledge+Vector2(-f*wake,12*f+6*sin(14*f-28*p))
			var h := (49-32*f+6*sin(12*f+38*p))*swell
			var w := wake/13.0+6
			k.box(point,w,h+10,Color(SEA[0],surge*0.87))
			k.box(point,w,h,Color(SEA[1],surge))
			k.box(point-Vector2.DOWN*h*0.19,w,h*0.57,Color(SEA[2],surge))
			k.box(point-Vector2.DOWN*h*0.43,w,6,Color(SEA[3 if i%3 else 4],surge))
			if i%3==1:
				k.glint(point+Vector2.UP*(27+19*sin(i+p*37)),8*surge,SEA[3],SEA[4])
		k.stamp(crest+Vector2(-19,2),CREST,SEA,surge,false,2 if fly>=0.38 else 1)
		if p<HIT:
			_pearl(k,crest+Vector2(-6,-5),10+5*fly,surge)
	if p<HIT: return
	var hit := 1.0-smoothstep(0.02,0.30,age)
	for i in 13:
		var f := clampf(age*(1.6+0.15*(i%5)),0,1)
		var spread := Vector2((i*127%313-140)*power,0)
		var at := b+spread*_out(f)+Vector2.DOWN*((floor_y-b.y)*f*f-(60+i*23%85)*4*f*(1-f))
		var v := Vector2(spread.x*0.11,(f-0.42)*53)
		k.spike(at,at+v,6*(1-f),Color(SEA[2+i%2],1-f))
		k.box(at,7,6,Color(SEA[4],1-f))
	if hit>0:
		for i in 7:
			var v := Vector2.from_angle(0.14+i*TAU/7)
			k.spike(b+v*8,b+v*(44+30*(i%2))*power,12*hit,Color(SEA[3],hit))
			k.spike(b,b+v*(27+27*(i%2))*power,6*hit,Color(SEA[4],hit))
		for side in [-1,1]:
			var r := Vector2(48+72*_out(age*4),66+42*_out(age*4))*power
			var angle: float = -1.97+PI*side*0.52+age*2.05
			k.arc(b,r,angle,2.37,12*hit,Color(SEA[1],hit),0.46)
			k.arc(b,r*0.93,angle+0.11,2.18,8*hit,Color(SEA[3],hit),0.46)
			k.arc(b,r*0.88,angle+0.33,1.66,5*hit,Color(SEA[4],hit),0.46)
		k.glint(b,34*hit,PEARL[2],PEARL[4])
	var home := caster+Vector2(12,14)
	var back := smoothstep(0.465,0.826,p)
	if p<0.87:
		var glow := 1.0-smoothstep(0.79,0.87,p)
		for i in range(10,0,-1):
			var f := back-i*0.026
			if f<=0: continue
			var here := _recede(b,home,f)
			var next := _recede(b,home,minf(back,f+0.028))
			k.line(here,next,11-i*0.74,Color(SEA[2],glow*0.86))
			k.line(here,next,3,Color(SEA[4],glow))
			if i%3==1: k.glint(here+Vector2(0,16*sin(21*f)),7,Color(PEARL[2],glow),Color(PEARL[4],glow))
		_pearl(k,_recede(b,home,back),18*power,glow)
	if p>0.715:
		var bloom := smoothstep(0.715,0.82,p)
		var ring := Vector2(120,37)*bloom
		k.arc(home+Vector2.DOWN*41,ring,-0.31,3.65,9,Color(SEA[2],bloom))
		k.arc(home+Vector2.DOWN*38,ring,0,PI,4,Color(SEA[4],bloom))
		k.stamp(home+Vector2.DOWN*14,SCALLOP,PEARL,bloom)
		for i in 5:
			var f := clampf((p-0.737-i*0.017)*6,0,1)
			var at := home+Vector2((i*89%145)-72,10-f*(61+18*(i%3)))
			var r := (17+i%3*4)*sin(f*PI)
			for width in [7,3]:
				var color: Color = SEA[3] if width==7 else SEA[4]
				k.box(at,r,width,color)
				k.box(at,width,r,color)


## 灯壳聚焰。螺旋透镜收光，三股火线穿过焦点合成一道白炽光束。
static func _focus(k: Ink, p: float, a: Vector2, b: Vector2, power: float) -> void:
	var start := a+Vector2.UP*19
	var axis := (b-start).normalized()
	var across := axis.orthogonal()
	var focus := start.lerp(b,minf(0.46,113/maxf(1,start.distance_to(b))))
	var charge := smoothstep(0.0,0.275,p)
	var after := maxf(0,(p-HIT)/0.58)
	var lens := 1.0-smoothstep(0.03,0.43,after)
	if lens>0:
		var size := (0.6+0.57*charge-0.33*smoothstep(0.265,0.34,p))*lens
		var coil := PackedVector2Array()
		for j in 35:
			var t := j/34.0
			coil.append(start+Vector2.from_angle(12.46*t-2.44*charge)*Vector2(44,72)*(t+0.08)*size)
		for layer in 3:
			var width: float = [15,10,4][layer]
			for j in range(1,coil.size()):
				k.line(coil[j-1],coil[j],width*size,Color(LENS[layer*2],lens))
		for i in 9:
			var r := Vector2.from_angle(i*TAU/9-p*2.3)*Vector2(51,78)*size
			k.spike(start+r*0.92,start+r*1.26,5,Color(LENS[2+i%2],lens))
		for j in [-1,0,1]:
			var beam: Vector2 = start+across*47*j*size
			var stop := beam.lerp(focus,smoothstep(0.08,0.246,p))
			k.line(beam,stop,8,Color(LENS[2],lens))
			k.line(beam,stop,3,Color(LENS[4],lens))
		k.glint(focus,35*charge*lens,Color(LENS[3],lens),Color(LENS[4],lens))
	var u := clampf((p-0.245)/(HIT-0.245),0,1)
	var beam_life := 1-smoothstep(0.04,0.35,after)
	if u>0 and beam_life>0:
		var tip := focus.lerp(b,u*u)
		var origin := focus.lerp(b,smoothstep(0.04,0.37,after))
		for layer in 4:
			var width: float = [39,25,14,7][layer]
			var color: Color = LENS[layer+1]
			k.line(origin,tip,width*power*beam_life,Color(color,beam_life*(0.71 if layer==0 else 1.0)))
		for i in 12:
			var q := fposmod(p*6.5+i*0.617,1.0)
			var point := origin.lerp(tip,q)+across*(20+10*sin(i*9+p*36))*(1 if i%2 else -1)
			k.line(point,point.lerp(tip,0.115),3,Color(LENS[2+i%3],beam_life))
		k.glint(tip,23*beam_life,LENS[2],LENS[4])
	if p<HIT: return
	var light := 1.0-smoothstep(0.02,0.36,after)
	if light>0:
		for i in 12:
			var dir := Vector2.from_angle(i*TAU/12-0.29+after*0.82)
			var lead := b+dir*(_out(after*3.7)*107)
			var tip := lead+dir*(115 if i%3==0 else 58)*power
			k.spike(lead,tip,13*light,Color(LENS[2],light))
			k.spike(lead,lead.lerp(tip,0.78),7*light,Color(LENS[4],light))
		k.glint(b,54*light,LENS[3],LENS[4])
	for i in 10:
		var f := clampf((after-0.035*(i%5))*1.36,0,1)
		if f<=0 or f>=1: continue
		var dir := Vector2.from_angle(i*2.394+1.3*f)
		var pos := b+dir*Vector2(157,82)*_out(f)+Vector2.UP*(56*f*f)
		var alpha := sin(f*PI)
		k.stamp(pos,CINDER,LENS,alpha,sin(31*p+i)>0,2 if i%4==1 and f<0.6 else 1)
		k.box(pos+Vector2(9*sin(14*f+i),-18-23*f),5,9,Color(LENS[3],alpha))


## 每一穗沿弯曲主轴交错结籽。护盾上的穗和地面起伏的穗共用同一画法。
static func _stalk(k: Ink, base: Vector2, tip: Vector2, fullness: float, alpha: float) -> void:
	var axis := (tip-base).normalized()
	if fullness<0.06 or base.distance_to(tip)<6: return
	var normal := axis.orthogonal()
	var thick := 10*fullness
	k.line(base,tip,7*fullness,Color(FIELD[0],alpha))
	k.line(base,tip,3,Color(FIELD[3],alpha))
	for side in [-1,1]:
		var point: Vector2 = base.lerp(tip,0.34)+normal*side*thick*2.9
		k.spike(base+normal*side*4,point+axis*12,8*fullness,Color(FIELD[1],alpha))
		k.spike(base,point+axis*9,4*fullness,Color(FIELD[3],alpha))
	for j in 7:
		var side := -1 if j%2==1 else 1
		var at := base.lerp(tip,0.49+0.076*j)
		var end := at+(axis*(13.0-0.8*j)+normal*side*(15.0-j))*fullness
		k.line(at,end,10*fullness,Color(EAR[0],alpha))
		k.line(at,end,7*fullness,Color(EAR[1+j%2],alpha))
		k.line(at.lerp(end,0.34),end+axis*5*fullness,4*fullness,Color(EAR[3],alpha))
		k.line(end,end+axis*10*fullness,2,Color(EAR[4],alpha))
	k.spike(tip-axis*3,tip+axis*18*fullness,5*fullness,Color(EAR[3],alpha))


static func _shield(k: Ink, pos: Vector2, age: float, power: float) -> void:
	var alpha := smoothstep(0.09,0.38,age)
	if alpha<=0: return
	var scale := alpha*power*(1+0.11*sin(PI*smoothstep(0.25,0.65,age)))
	var points := [Vector2(0,-82),Vector2(60,-56),Vector2(53,18),Vector2(36,54),Vector2(0,80),
		Vector2(-36,54),Vector2(-53,18),Vector2(-60,-56)]
	for i in points.size():
		var a: Vector2 = pos+points[i]*scale
		var b: Vector2 = pos+points[(i+1)%points.size()]*scale
		k.tri(pos,a,b,Color(FIELD[0 if i<4 else 1],0.69*alpha))
		k.line(a,b,10*scale,Color(FIELD[0],alpha))
		k.line(a,b,5*scale,Color(EAR[3],alpha))
		k.line(pos.lerp(a,0.86),pos.lerp(b,0.86),3,Color(FIELD[3],alpha))
	_stalk(k,pos+Vector2.DOWN*51*scale,pos-Vector2.DOWN*42*scale,scale,alpha)
	for side in [-1,1]:
		var angle := 0.2 if side>0 else PI-1.28
		k.arc(pos+Vector2.UP*44,Vector2(142,117)*scale,angle,1.08,5,Color(FIELD[3],0.82*alpha))
		k.glint(pos+Vector2(side*55,-53)*scale,14*alpha,EAR[3],FIELD[4])


## 穗浪护身。向前卷过一排麦穗，撞击后金色谷粒回收，身前合成麦穗盾。
static func _harvest(k: Ink, p: float, caster: Vector2, a: Vector2, b: Vector2, floor_y: float, power: float) -> void:
	var u := clampf((p-0.075)/(HIT-0.075),0,1)
	var age := maxf(0.0,(p-HIT)/0.58)
	var head := a.lerp(b,u)
	var guard := caster+Vector2(91,-16)
	var jitter := sin(p*34.2)
	if p<0.24:
		var grow := smoothstep(0,0.11,p)*(1.0-smoothstep(0.14,0.24,p))
		for j in 3:
			var base := a+Vector2((j-1)*24,61)
			_stalk(k,base,base+Vector2(float(j-1)*37,-104+18*(j%2))*grow,0.85*grow,grow)
	if u>0 and age<0.57:
		var span := maxf(1,b.x-a.x)
		var count := clampi(roundi(span/52),4,11)
		for i in count:
			var lane := i/float(count)
			var t := (u-lane)*1.15+age*2.2
			if t<0 or t>=1.23: continue
			var swell := smoothstep(0,0.21,t)*(1-smoothstep(0.51,1.23,t))
			var foot := Vector2(lerpf(a.x,b.x,lane),floor_y+7*sin(i*1.83))
			var leaf := foot+Vector2(79+18*jitter,-65-31*(i%2))*swell
			k.spike(foot,leaf,14*swell,Color(FIELD[1],swell))
			k.spike(foot,leaf+Vector2.UP*7,7*swell,Color(FIELD[3],swell))
			var tip := foot+Vector2(64-49*t, -(92+i*29%54))*swell
			_stalk(k,foot,tip,0.89*swell,swell)
	if p<HIT:
		for i in 5:
			var offset := Vector2(-34+8*i,46-i*16)
			k.spike(head+offset,head+offset-Vector2(73,-62+i*15),10,FIELD[1])
			k.spike(head+offset,head+offset-Vector2(51,-40+i*11),5,FIELD[3])
		return
	var slice := 1-smoothstep(0.02,0.33,age)
	if slice>0:
		for side in [-1,1]:
			var dir := Vector2(95,side*81)*power
			k.spike(b-dir*0.62,b+dir,19*slice,Color(FIELD[1],slice))
			k.spike(b+dir*0.40,b-dir,12*slice,Color(EAR[3],slice))
			k.spike(b-dir*0.4,b+dir*0.85,6*slice,Color(EAR[4],slice))
		k.glint(b,39*slice,FIELD[3],EAR[4])
	for i in 17:
		var t := clampf((age-i%4*0.038)*1.52,0,1)
		if t<=0 or t>=1: continue
		var kernel := b.lerp(guard,smoothstep(0.08,1,t))
		kernel += Vector2((i*51%115-53)*sin(PI*t),(i*43%191-131)*sin(PI*t))
		var axis := Vector2.from_angle(i*2.4+8*t)
		k.line(kernel-axis*7,kernel+axis*6,8,Color(EAR[2],sin(PI*t)))
		k.line(kernel,kernel+axis*7,4,Color(EAR[4],sin(PI*t)))
	_shield(k,guard,age,power)


## 磁砂蹬射。弹簧在双色磁极间压紧再伸展，铁砂沿两条轨道射出，落地反弹。
static func _rail(k: Ink, p: float, a: Vector2, b: Vector2, floor_y: float, power: float) -> void:
	var charge := smoothstep(0,0.23,p)
	var recoil := smoothstep(0.23,0.31,p)
	var fly := clampf((p-0.236)/(HIT-0.236),0,1)
	var age := maxf(0,(p-HIT)/0.58)
	var direction := (b-a).normalized()
	var normal := direction.orthogonal()
	var loaded := a-direction*(33*charge)
	var head := loaded.lerp(b,fly*fly)
	var field := 1-smoothstep(0.30,0.475,p)
	if field>0:
		var foot := a-direction*80
		var heel := loaded+direction*recoil*81
		for i in 6:
			var from := foot.lerp(heel,i/6.0)
			var to := foot.lerp(heel,(i+1)/6.0)
			var dir := normal*(26+7*charge)
			k.line(from-dir,to+dir,11,Color(IRON[0],field))
			k.line(from-dir,to+dir,6,Color(POLE[3],field))
			k.line(from+dir*0.67,from-dir*0.74,3,Color(IRON[2],field))
		for side in [-1,1]:
			var at: Vector2 = foot+normal*side*(67-19*charge)
			var end: Vector2 = heel+normal*side*(54-13*charge)
			var pole: Color = POLE[3 if side>0 else 2]
			k.line(at,end,19,Color(IRON[0],field))
			k.line(at,end,12,Color(pole,field))
			k.line(at+normal*side*4,end+normal*side*4,4,Color(IRON[4],field))
			k.box(end,20,23,Color(IRON[1],field))
			k.box(end,10,15,Color(pole,field))
		for j in 16:
			var d := Vector2.from_angle(j*2.4-1.3*charge)
			var chip := loaded+d*(125-104*charge)
			k.line(chip,chip+d*8,7,Color(IRON[1],field))
			k.box(chip,5,5,Color(IRON[3 if j%2 else 4],field))
	var power_up := smoothstep(0.19,0.27,p)
	var trail := 1-smoothstep(0.0,0.34,age)
	if power_up>0 and trail>0:
		var reach := minf(head.distance_to(loaded),454.0)*trail
		for side in [-1,1]:
			var tint: Color = POLE[3 if side>0 else 2]
			var track: Vector2 = head+normal*side*28
			k.line(track,track-direction*reach,9,Color(IRON[0],trail*0.68))
			k.line(track,track-direction*reach,4,Color(tint,trail))
			for j in 4:
				var h := head-direction*(0.24*j+0.03)*reach
				var end: Vector2 = h-direction*47+normal*side*(40+7*j)
				k.line(h,end,13,Color(IRON[0],trail*0.84))
				k.line(h,end,7,Color(tint,trail))
				k.line(h,h.lerp(end,0.6),3,Color(IRON[4],trail))
		for j in 15:
			var tail := head-direction*reach*(j/15.0)+normal*((j*37%111)-55)
			k.line(tail,tail-direction*(6+j*11%59),4,Color(IRON[2+j%3],trail*0.85))
		k.spike(head-direction*88,head,30*power,Color(IRON[0],trail))
		k.spike(head-direction*69,head,19*power,Color(POLE[4],trail))
		k.stamp(head-direction*18,FILINGS,IRON,trail,false,2)
	if p<HIT: return
	var flash := 1.0-smoothstep(0.04,0.31,age)
	if flash>0:
		for i in 10:
			var axis := Vector2.from_angle(i*TAU/10+0.17)*Vector2(1.37,0.92)
			var end := b+axis*(72+42*(i%2)+age*84)*power
			k.spike(b,end,15*flash,Color(IRON[0],flash))
			k.spike(b,end,9*flash,Color(POLE[2+i%2],flash))
			k.spike(b,b.lerp(end,0.7),5*flash,Color(IRON[4],flash))
		k.glint(b,46*flash,POLE[4],IRON[4])
	for i in 15:
		var f := clampf(age*(1.13+i%4*0.17),0,1)
		if f<=0 or f>=1: continue
		var t := minf(1,f/0.63)
		var hop := maxf(0,(f-0.63)/0.37)
		var point := b+Vector2((i*107%339-123)*_out(f),lerpf(0,floor_y-b.y,t*t))
		point.y -= (58+i*59%76)*4*t*(1-t)+25*4*hop*(1-hop)
		var remain := 1.0-smoothstep(0.58,1,f)
		if i%4==0:
			k.stamp(point,FILINGS,IRON,remain,i%3==0)
		else:
			var v := Vector2.from_angle(8*f+i)
			k.line(point-v*7,point+v*7,8,Color(IRON[0],remain))
			k.line(point-v*6,point+v*6,4,Color(POLE[2+i%2],remain))
		if hop>0:
			k.glint(point,10*remain,Color(IRON[3],remain),Color(IRON[4],remain))
