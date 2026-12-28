extends RefCounted
## 海拱巨蟹。源图向左，内部以脚下为基准，装配完的整副骨架向右。
const ATLAS := preload("res://art/motion/crag_2.png")
const MIRROR := Transform2D(Vector2.LEFT, Vector2.DOWN, Vector2.ZERO)
const REEF := Rect2(35, 8, 591, 462)
const PALM := Rect2(642, 77, 585, 348)
const FINGER := Rect2(646, 537, 540, 228)
const SMALL := Rect2(113, 483, 448, 329)
const ARM := Rect2(683, 905, 493, 187)

# 步足的膝部沿甲缝分成两层，接缝内部留一段互相叠压的圆关节。
static var FEMUR := PackedVector2Array([
	Vector2(104,817), Vector2(371,817), Vector2(394,884), Vector2(353,948),
	Vector2(325,959), Vector2(313,1021), Vector2(104,1021)])
static var SHIN := PackedVector2Array([
	Vector2(330,850), Vector2(369,817), Vector2(553,817), Vector2(553,1244),
	Vector2(339,1244), Vector2(339,946), Vector2(322,914)])
const HIP := Vector2(161,957)
const KNEE := Vector2(351,881)
const TOE := Vector2(471,1236)
# 从后到前，依次为髋点、落脚点。背光侧晚半步。
const LEGS := [
	Vector4(82,-82,132,-19), Vector4(72,-76,114,-12),
	Vector4(55,-71,94,-6), Vector4(38,-64,64,-1)]
const SIZES := [0.177, 0.186, 0.209, 0.232]

# 蓄势、出钳、闭合、惯性、回收。每个关键帧是局部铰接点、掌角和开口弧度。
const READY := Vector4(-57,-46,0.04,0.45)
const PAWS := {
	"physical": [
		[0.0, READY], [0.20, Vector4(-25,-59,0.16,0.69)],
		[0.31, Vector4(-46,-68,0.19,0.79)], [0.385, Vector4(-82,-67,0.06,0.58)],
		[0.42, Vector4(-88,-65,0.05,0.0)], [0.50, Vector4(-85,-63,0.01,0.0)],
		[0.74, Vector4(-48,-47,-0.04,0.12)], [1.0, READY]],
	"special": [
		[0.0, READY], [0.24, Vector4(-26,-35,-0.09,0.03)],
		[0.42, Vector4(-64,-76,0.54,0.84)], [0.57, Vector4(-67,-67,0.37,0.60)],
		[0.80, Vector4(-52,-39,-0.03,0.15)], [1.0, READY]],
	"signature": [
		[0.0, READY], [0.12, Vector4(-39,-38,-0.04,0.02)],
		[0.27, Vector4(-49,-109,0.93,0.57)], [0.33, Vector4(-59,-116,0.99,0.93)],
		[0.392, Vector4(-80,-73,0.35,0.72)], [0.42, Vector4(-86,-30,-0.21,0.0)],
		[0.53, Vector4(-82,-29,-0.18,0.0)], [0.69, Vector4(-52,-59,0.21,0.22)],
		[0.83, Vector4(-49,-41,-0.02,0.36)], [1.0, READY]],
	"guard": [
		[0.0, READY], [0.16, Vector4(-24,-51,1.04,0.0)],
		[0.28, Vector4(-29,-47,0.86,0.0)], [0.76, Vector4(-31,-46,0.94,0.0)],
		[1.0, READY]],
	"hit": [
		[0.0, READY], [0.11, Vector4(-29,-69,0.37,0.78)],
		[0.34, Vector4(-48,-37,-0.06,0.09)], [0.63, Vector4(-62,-50,0.05,0.37)],
		[1.0, READY]],
	"faint": [
		[0.0, READY], [0.17, Vector4(-37,-68,0.49,0.61)],
		[0.48, Vector4(-54,-27,-0.08,0.08)], [0.61, Vector4(-54,-34,0.03,0.19)],
		[0.77, Vector4(-56,-25,-0.055,0.07)], [1.0, Vector4(-56,-25,-0.055,0.07)]]
}

# 螯上浪头六格逐帧白沫。每组三元组是格内的 x、y、连续像素数。
const FOAM := [
	[0,0,3, 3,-1,2],
	[0,-1,2, 2,-2,3, 4,-1,2, 1,0,1],
	[-1,-2,1, 1,-3,4, 4,-2,2, 5,-1,1, 3,0,2],
	[-2,-3,1, 0,-4,3, 3,-3,3, 5,-2,2, 4,0,2],
	[-3,-3,1, 0,-4,1, 3,-3,2, 5,-2,1, 6,-1,2],
	[-4,-2,1, 1,-3,1, 5,-1,2]
]


static func _piece(c: CanvasItem, bone: Transform2D, region: Rect2, pivot: Vector2, tint: Color) -> void:
	c.draw_set_transform_matrix(bone)
	c.draw_texture_rect_region(ATLAS, Rect2(region.position-pivot,region.size), region,tint)


static func _limb(c: CanvasItem, base: Transform2D, points: PackedVector2Array,
		pivot: Vector2, a: Vector2, b: Vector2, rest: Vector2, tint: Color) -> void:
	var axis := b-a
	var bone := Transform2D(axis.angle()-rest.angle(), Vector2.ONE*(axis.length()/rest.length()), 0, a)
	c.draw_set_transform_matrix(base*bone*Transform2D(0,-pivot))
	var uv := PackedVector2Array()
	for v in points:
		uv.append(v/1254.0)
	c.draw_polygon(points, PackedColorArray([tint]), uv, ATLAS)


static func _leg(c: CanvasItem, base: Transform2D, hip: Vector2, foot: Vector2, s: float, color: Color) -> void:
	# 以足尖为目标解出朝外凸的膝，支撑时足尖固定，躯干仍可压低。
	var target := foot-hip
	var d := maxf(1.0,target.length())
	var f := HIP.distance_to(KNEE)*s
	var t := KNEE.distance_to(TOE)*s
	var bend := acos(clampf((f*f+d*d-t*t)/(2*f*d),-1.0,1.0))
	var joint := hip+Vector2.from_angle(target.angle()-bend)*f
	_limb(c,base,FEMUR,HIP,hip,joint,KNEE-HIP,color)
	_limb(c,base,SHIN,KNEE,joint,foot,TOE-KNEE,color)


static func _pose(clip: String, p: float, clock: float) -> Vector4:
	var beat := sin(3.1*clock)
	var resting := READY + Vector4(-1.8*beat,3.0*beat,0.052*cos(clock*3.1),0.076*beat)
	if clip == "low":
		return Vector4(-57,-30+beat*1.3,-0.05,0.085+0.045*beat)
	if clip == "move":
		return READY + Vector4(5*sin(clock*14),-6+3*sin(clock*28),0.09*cos(clock*14),0.09*beat)
	if not PAWS.has(clip):
		return resting
	var keys: Array = PAWS[clip]
	for i in range(1,keys.size()):
		if p <= keys[i][0]:
			var a: Vector4 = resting if i==1 else keys[i-1][1]
			var b: Vector4 = resting if i==keys.size()-1 and clip!="faint" else keys[i][1]
			return a.lerp(b,smoothstep(keys[i-1][0],keys[i][0],p))
	return resting


static func _whitecap(c: CanvasItem, claw: Transform2D, action: String, p: float, clock: float, tint: Color) -> void:
	var t := fposmod(clock,2.1)*1.6
	if action in ["physical","special","signature"]:
		t = (p-0.305)*3.6
	if t<0 or t>=1 or action in ["low","faint"]:
		return
	var frame: Array = FOAM[mini(5,int(6*t))]
	c.draw_set_transform_matrix(claw*Transform2D(0,Vector2(-10,-37)))
	for i in range(0,frame.size(),3):
		var pos := Vector2(frame[i],frame[i+1])*2
		c.draw_rect(Rect2(pos+Vector2.DOWN*1.7,Vector2(frame[i+2]*2,2)),Color("4fe2ff")*tint)
		c.draw_rect(Rect2(pos,Vector2(frame[i+2]*2,2)),Color("f5ffff")*tint)


static func draw(c: CanvasItem, root: Transform2D, action: String, p: float, clock: float, tint: Color) -> void:
	var base := (root*MIRROR).scaled_local(Vector2.ONE*0.956)
	var walk := action=="move"
	var tired := 1.0 if action=="low" else 0.0
	var down := smoothstep(0.12,0.62,p) if action=="faint" else 0.0
	var recoil := sin(p*PI*4.2)*exp(-4.3*p) if action=="hit" else 0.0
	var guard := smoothstep(0,0.15,p)-smoothstep(0.78,1,p) if action=="guard" else 0.0
	var wind := 0.0
	var press := 0.0
	if action in ["signature","physical","special"]:
		wind = smoothstep(0.01,0.24,p)-smoothstep(0.3,0.42,p)
		press = smoothstep(0.295,0.42,p)-smoothstep(0.51,0.77,p)
	var slam := action=="signature"
	var breath := sin(clock*3.1)
	var x := 8 + wind*6-press*6+recoil*12 + (sin(clock*14)*3 if walk else 0.0)
	var y := -72 + breath*2 + (sin(clock*28)*2.5 if walk else 0.0)
	y += 10*tired+24*down+9*guard+recoil*5
	y += (-9 if slam else 6)*wind + (13 if slam else -3)*press
	var roll := 0.016*cos(clock*3.1)+wind*0.064-press*0.08+0.17*recoil-0.085*down
	var chest := Transform2D(roll,Vector2(x,y))
	var pose := _pose(action,p,clock)
	# 先远处四足，再近侧三足。最前方一条压住壳缘。
	for side in [-1,1]:
		for k in range(4 if side<0 else 3):
			_step(c,base,chest,side,k,clock,walk,tired,down,wind if slam else 0.0,tint)
	var little := chest*Transform2D(0.28+breath*0.08+wind*0.28+press*0.21+0.12*guard,Vector2(-69,-33)*Vector2(1,1-down*0.45))
	_piece(c,base*little.scaled_local(Vector2.ONE*0.208),SMALL,Vector2(500,549),tint)
	_piece(c,base*chest.scaled_local(Vector2.ONE*0.39),REEF,Vector2(333,397),tint)
	# 以钳指转轴为掌骨原点，连接腕甲与胸部。掌和下指有各自的转轴。
	var palm := Transform2D(pose.z,Vector2(pose.x,pose.y))
	var wrist := palm*Vector2(41,-19)
	var shoulder := chest*Vector2(41,6)
	var link := shoulder-wrist
	var elbow := Transform2D(link.angle(),Vector2(maxf(16,link.length())/382.0,0.113),0,wrist)
	_piece(c,base*elbow,ARM,Vector2(743,1008),tint)
	_step(c,base,chest,1,3,clock,walk,tired,down,wind if slam else 0.0,tint)
	var digit := palm*Transform2D(0.214-pose.w,Vector2(3,1))
	_piece(c,base*digit.scaled_local(Vector2(0.182,0.158)),FINGER,Vector2(1100,610),tint)
	_piece(c,base*palm.scaled_local(Vector2.ONE*0.244),PALM,Vector2(975,346),tint)
	_whitecap(c,base*palm,action,p,clock,tint)
	c.draw_set_transform_matrix(root)


static func _step(c: CanvasItem, base: Transform2D, chest: Transform2D, side: int, k: int,
		clock: float, walk: bool, tired: float, down: float, spring: float, tint: Color) -> void:
	var anchor: Vector4 = LEGS[k]
	var phase := clock*14.0 + k*PI + (PI if side<0 else 0.0)
	var stride := 13.0*cos(phase) if walk else 0.0
	var lift := 15*maxf(0,sin(phase)) if walk else 0.0
	var foot := Vector2(anchor.z+stride*side+down*6,anchor.w-lift-spring*(6+k*2))
	var hip := chest*Vector2(anchor.x*side-8,anchor.y+72)
	var color := tint*Color(0.73+0.09*k,0.72+0.09*k,0.77+0.074*k,1)
	if side<0:
		hip.x = -hip.x*0.48+7
		foot.x = foot.x*0.52-14
		foot.y -= 15
		color *= Color(0.62,0.58,0.65,1)
	var s: float = SIZES[k]*(0.67 if side<0 else 1.0)
	_leg(c,base*MIRROR if side<0 else base,hip,foot,s*(1.0-0.13*down-0.05*tired),color)
