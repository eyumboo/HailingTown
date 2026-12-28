extends RefCounted
## 雷鼓熊蛙。图板朝左。所有关节在图板朝向下解算，最后一次性变换到场上。

const PARTS := preload("res://art/motion/ex18.png")
const FACES := preload("res://art/motion/ex18_faces.png")
const HIND := preload("res://art/motion/ex18_legs.png")
const HEAD := Rect2(126, 44, 405, 347)
const MANE := Rect2(576, 6, 586, 401)
const CHEST := Rect2(93, 402, 438, 301)
const DRUM := [Rect2(589, 433, 249, 247), Rect2(907, 433, 254, 249)]
const THIGH := [Rect2(158, 77, 488, 455), Rect2(878, 77, 499, 455)]
const FOOT := [Rect2(191, 628, 396, 306), Rect2(928, 629, 401, 305)]
const ARM := [Rect2(62, 1041, 223, 208), Rect2(968, 1041, 223, 208)]
const PALM := [Rect2(325, 1029, 261, 214), Rect2(643, 1029, 275, 219)]
const EXPRESSION := [
	Rect2(48, 74, 552, 497), Rect2(651, 74, 550, 497),
	Rect2(48, 676, 553, 490), Rect2(651, 674, 553, 492),
]
enum Face { OPEN, NARROW, BLINK, PUFF, HURT }

# 指向外侧的电弧。局部逐帧替换折点，避免整束电光跟着鼓面平移。
const BOLTS := [
	[Vector2(0, 0), Vector2(6, -14), Vector2(11, -14), Vector2(17, -7), Vector2(20, -23), Vector2(33, -29)],
	[Vector2(0, 0), Vector2(8, -5), Vector2(13, -23), Vector2(18, -16), Vector2(21, -18), Vector2(31, -36)],
	[Vector2(0, 0), Vector2(11, -20), Vector2(11, -11), Vector2(21, -17), Vector2(21, -24), Vector2(30, -25)],
	[Vector2(0, 0), Vector2(9, -11), Vector2(16, -12), Vector2(14, -21), Vector2(26, -19), Vector2(29, -30)],
	[Vector2(0, 0), Vector2(5, -21), Vector2(10, -17), Vector2(16, -27), Vector2(22, -23), Vector2(36, -31)],
]


class Pose:
	var shift := Vector2.ZERO
	var lean := 0.0
	var bow := 0.0
	var tilt := 0.0
	var crest := 0.0
	var air := 0.0
	var squat := 0.0
	var voice := 0.0
	var ring := 0.0
	var voltage := 0.0
	var slap := 0.0
	var eye := Face.OPEN
	# 掌根在地面坐标下的目标位置、掌面角度。支撑时手不随躯干漂移。
	var far := Vector3(-78, -46, 4)
	var near := Vector3(56, -42, -3)


static func _pulse(t: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start, peak, t) * (1.0 - smoothstep(peak, end, t))


static func _rest(q: Pose, t: float, low: bool) -> void:
	var wave := TAU * t / (1.63 if low else 2.64)
	var inhale := sin(wave)
	var chin := sin(wave - 0.55)
	q.crest = -3.3 * sin(wave - 1.3)
	if low:
		q.shift = Vector2(2 * chin, 20 - 3 * inhale)
		q.squat = 0.62
		q.bow = 14 - 4 * chin
		q.tilt = -7 + 2.5 * inhale
		q.voice = -0.11 + 0.09 * inhale
		q.far.x -= 9
		q.near.x += 10
		q.eye = Face.PUFF if chin > 0.64 else Face.NARROW
		if chin < -0.7:
			q.eye = Face.BLINK
		return
	q.shift = Vector2(1.5 * chin, -3.8 * inhale)
	q.bow = -2.1 * chin
	q.tilt = 1.7 * sin(wave - 0.9)
	q.squat = -0.11 * inhale
	q.voice = 0.045 * sin(wave + 0.3) + 0.074 * pow(maxf(0, sin(2 * wave)), 4)
	var blink := fposmod(t + 2.54, 4.68)
	if blink < 0.17:
		q.eye = Face.BLINK if blink > 0.039 and blink < 0.12 else Face.NARROW


static func _hop(q: Pose, t: float) -> void:
	var u := fposmod(t, 0.78) / 0.78
	var coil := _pulse(u, 0, 0.18, 0.32)
	var flight := _pulse(u, 0.21, 0.45, 0.78)
	var land := _pulse(u, 0.64, 0.80, 1)
	q.air = _pulse(u, 0.25, 0.54, 0.8)
	q.squat = coil + 0.76 * land - 0.48 * flight
	q.shift = Vector2(5 * coil - 7 * flight, 17 * coil - 14 * flight + 13 * land)
	q.lean = 3 * coil - 5 * flight
	q.bow = 5 * land - 4 * flight
	q.crest = 7 * _pulse(u, 0.2, 0.34, 0.49) - 7 * _pulse(u, 0.56, 0.73, 0.92)
	q.far += Vector3(-16, -33, 22) * _pulse(u, 0.12, 0.38, 0.71)
	q.near += Vector3(-19, -26, 18) * _pulse(u, 0.17, 0.47, 0.77)
	q.voice = 0.15 * coil - 0.07 * flight
	if land > 0.77:
		q.eye = Face.NARROW


static func _attack(q: Pose, action: String, p: float) -> void:
	var load_up := _pulse(p, 0, 0.22, 0.40)
	var strike := _pulse(p, 0.30, 0.42, 0.70)
	var recoil := _pulse(p, 0.49, 0.66, 0.98)
	q.crest = 7 * _pulse(p, 0.13, 0.32, 0.48) - 10 * _pulse(p, 0.38, 0.52, 0.77)
	q.squat = load_up - 0.45 * strike
	match action:
		"physical":
			# 右掌撑地，左掌先向后卷起再向前甩出。
			var swing := _pulse(p, 0.04, 0.25, 0.42)
			q.shift = Vector2(10 * load_up - 19 * strike, 14 * load_up + 9 * strike - 4 * recoil)
			q.lean = 6 * load_up - 8 * strike
			q.tilt = 5 * load_up - 6 * strike
			q.far += Vector3(-10, -68, 72) * swing + Vector3(-38, 1, 6) * strike
			q.far += Vector3(-11, -15, 7) * recoil
			q.near += Vector3(-12, 0, 6) * strike
			q.slap = strike
			q.eye = Face.NARROW if swing > 0.7 else Face.OPEN
		"special":
			# 双颊吸气，仰头鸣雷。蹼掌贴地，能量从鼓面外缘溢出。
			var swell := _pulse(p, 0.01, 0.34, 0.53)
			q.shift = Vector2(6 * load_up - 5 * strike, 13 * load_up - 19 * strike + 6 * recoil)
			q.lean = 4 * load_up - 3 * strike
			q.bow = 5 * load_up - 11 * strike
			q.tilt = 13 * strike - 4 * recoil
			q.voice = 0.33 * swell + 0.16 * strike - 0.1 * recoil
			q.ring = _pulse(p, 0.30, 0.42, 0.73)
			q.voltage = _pulse(p, 0.14, 0.41, 0.86)
			q.eye = Face.PUFF if p > 0.05 and p < 0.365 else Face.OPEN
			q.far.x -= 11 * swell
			q.near.x += 12 * swell
		"signature":
			# 先蹲腿鼓气蓄雷，双掌向内击颊鼓，再蹬腿向地面重拍。
			var charge := _pulse(p, 0.01, 0.23, 0.37)
			var clap := _pulse(p, 0.14, 0.285, 0.42)
			var lift := _pulse(p, 0.02, 0.15, 0.285)
			var down := _pulse(p, 0.325, 0.42, 0.68)
			q.shift = Vector2(5 * charge - 8 * down, 21 * charge - 9 * clap + 15 * down - 10 * recoil)
			q.lean = 4 * charge - 5 * down
			q.squat = charge + 0.79 * down - 0.61 * recoil
			q.bow = -6 * charge + 6 * down - 4 * recoil
			q.tilt = 6 * clap - 4 * down
			q.voice = 0.27 * charge - 0.16 * clap + 0.26 * down + 0.07 * recoil
			q.eye = Face.PUFF if p > 0.045 and p < 0.277 else Face.OPEN
			if p > 0.277 and p < 0.345:
				q.eye = Face.BLINK
			q.far += Vector3(-19, -44, -45) * lift + Vector3(6, -45, -97) * clap
			q.near += Vector3(35, -43, 45) * lift + Vector3(-8, -54, 99) * clap
			q.far += Vector3(-14, -1, 4) * down + Vector3(-2, -10, 7) * recoil
			q.near += Vector3(4, -5, -3) * down + Vector3(-9, -14, 12) * recoil
			q.slap = down
			q.ring = _pulse(p, 0.21, 0.30, 0.48) + _pulse(p, 0.38, 0.47, 0.71)
			q.voltage = _pulse(p, 0.1, 0.42, 0.88)


static func _reaction(q: Pose, action: String, p: float) -> void:
	if action == "guard":
		var brace := smoothstep(0.0, 0.26, p) * (1.0 - smoothstep(0.66, 1.0, p))
		q.shift = Vector2(4, 19) * brace
		q.squat = brace
		q.bow = 8 * brace
		q.far += Vector3(39, -9, -103) * brace
		q.near += Vector3(-42, -8, 100) * brace
		# 翻掌时先提腕，让侧趾避开地面。
		q.far.y -= sin(PI * brace) * 9
		q.near.y -= sin(PI * brace) * 11
		q.voice = 0.19 * brace
		q.eye = Face.NARROW if brace > 0.4 else Face.OPEN
		q.voltage = 0.54 * brace
		return
	var ko := action == "faint"
	var kick := _pulse(p, 0.0, 0.13, 0.46)
	var drop := smoothstep(0.16, 0.70, p) if ko else _pulse(p, 0.23, 0.53, 0.93)
	var settle := _pulse(p, 0.55, 0.69, 0.87) if ko else 0.0
	q.shift = Vector2(16 * kick - 6 * drop, -9 * kick + (35 if ko else 11) * drop + 2 * settle)
	q.lean = 9 * kick - (7 if ko else 3) * drop
	q.bow = -6 * kick + (9 if ko else 6) * drop
	q.tilt = 12 * kick - (16 if ko else 7) * drop
	q.crest = 9 * kick + (21 if ko else -2) * drop
	q.squat = drop + settle * 0.35
	q.far += Vector3(11, -17, -12) * kick + Vector3(-16, -3, 12) * drop
	q.near += Vector3(23, -24, -20) * kick + Vector3(24, -4, -13) * drop
	q.eye = Face.HURT if ko or p < 0.4 else (Face.NARROW if p < 0.68 else Face.OPEN)
	q.voice = -0.11 * kick - (0.2 if ko else 0.04) * drop


static func _paint(c: CanvasItem, frame: Transform2D, rect: Rect2, size: Vector2, color: Color,
		pin := Vector2(0.5, 0.5), source: Texture2D = PARTS) -> void:
	c.draw_set_transform_matrix(frame)
	c.draw_texture_rect_region(source, Rect2(-size * pin, size), rect, color)


static func _forearm(c: CanvasItem, base: Transform2D, shoulder: Vector2, wrist: Vector2,
		i: int, color: Color) -> void:
	# 以肩、腕为两端，只沿骨轴调整长度，转动时保持前臂厚度。
	var rest := Vector2(15 if i else -15, 14) * 2
	var span := wrist - shoulder
	var xform := Transform2D(span.angle(), (wrist + shoulder) * 0.5)
	var length := clampf(span.length() / rest.length(), 0.65, 1.65)
	xform = xform.scaled_local(Vector2(length, 1.2)) * Transform2D(-rest.angle(), Vector2.ZERO)
	_paint(c, base * xform, ARM[i], Vector2(64, 59), color)


static func _arc(c: CanvasItem, joint: Transform2D, phase: int, color: Color) -> void:
	c.draw_set_transform_matrix(joint)
	var stroke := PackedVector2Array(BOLTS[phase % BOLTS.size()])
	c.draw_polyline(stroke, Color("1275ef") * color, 5)
	c.draw_polyline(stroke, Color("69fcff") * color, 3.4)
	c.draw_polyline(stroke, Color("faffff") * color, 1.8)
	var tip := stroke[stroke.size() - 1]
	c.draw_rect(Rect2(tip - Vector2(2, 4), Vector2(4, 8)), Color("a2faff") * color)
	c.draw_rect(Rect2(tip - Vector2(5, 1), Vector2(10, 2)), Color("ffffff") * color)


static func _charge(c: CanvasItem, drum: Transform2D, radius: float, side: int,
		level: float, phase: int, color: Color) -> void:
	var glow := Color(1, 1, 1, level) * color
	var edge := drum.scaled_local(Vector2(side, 1))
	c.draw_set_transform_matrix(edge)
	c.draw_arc(Vector2.ZERO, radius + 1, -1.69, 0.93, 17, glow * Color("498bff"), 4.7)
	c.draw_arc(Vector2.ZERO, radius, -1.38, 0.58, 13, glow * Color("d3fffd"), 2.5)
	var size := 0.56 + level * 0.44
	var bolt := edge.translated_local(Vector2(0.91, -0.39) * radius)
	_arc(c, bolt.scaled_local(Vector2(size, size)), phase, glow)
	if level > 0.54:
		bolt = edge.translated_local(Vector2(0.98, 0.13) * radius)
		_arc(c, bolt.scaled_local(Vector2(0.77, -0.63)), phase + 3, glow)


static func draw(c: CanvasItem, root: Transform2D, action: String, p: float, clock: float, tint: Color) -> void:
	var q := Pose.new()
	match action:
		"move": _hop(q, clock)
		"physical", "special", "signature": _attack(q, action, p)
		"hit", "guard", "faint": _reaction(q, action, p)
		_: _rest(q, clock, action == "low")
	var base := root.scaled_local(Vector2(-1, 1))
	var body := Transform2D(deg_to_rad(q.lean), Vector2(2, -91) + q.shift)
	var skull := body * Transform2D(deg_to_rad(q.tilt), Vector2(-15, -25 + q.bow))
	var phase := floori(p * 29)
	for i in 2:
		var side := 1 if i else -1
		# 踝部固定在三趾蹼后端。屈膝时脚掌落地，离地后再收趾。
		var ankle := Vector2(side * (94 + 3 * q.squat) + 13 * q.air, -86 - 12 * q.air)
		var foot := Transform2D(deg_to_rad(side * 18 * q.air), ankle)
		var knee := Transform2D(deg_to_rad(side * (15 * q.squat - 14 * q.air)), ankle)
		var size := Vector2(82 + 4 * q.squat, 82 - 15 * q.squat)
		_paint(c, base * foot, FOOT[i], Vector2(58, 40), tint, Vector2(0.5 - side * 0.24, 0.3), HIND)
		_paint(c, base * knee, THIGH[i], size, tint, Vector2(0.5 - side * 0.04, 0.86), HIND)
	var mane := body * Transform2D(deg_to_rad(q.crest * 0.55), Vector2(0, -76 + q.crest))
	_paint(c, base * mane, MANE, Vector2(186, 119 - q.squat * 10), tint)
	_paint(c, base * body, CHEST, Vector2(164 + 20 * q.voice, 107 + 25 * q.voice - 16 * q.squat), tint)
	for i in 2:
		var target := q.near if i else q.far
		var joint := body * Vector2(59 if i else -51, 5)
		_forearm(c, base, joint, Vector2(target.x, target.y), i, tint)
	if q.eye == Face.OPEN:
		_paint(c, base * skull, HEAD, Vector2(123, 96), tint)
	else:
		_paint(c, base * skull, EXPRESSION[q.eye - 1], Vector2(123, 96), tint, Vector2(0.5, 0.5), FACES)
	for i in 2:
		var side := 1 if i else -1
		var pos := Vector2(44, 20) if i else Vector2(-50, 25)
		pos += Vector2(23 * side, 14) * maxf(0, q.voice)
		var drum := skull * Transform2D(side * 0.19 * q.ring, pos)
		var dia := (62 if i else 54) * (1.0 + q.voice)
		_paint(c, base * drum, DRUM[i], Vector2(dia, dia * (0.96 - 0.08 * q.ring)), tint)
		if q.voltage > 0.09:
			_charge(c, base * drum, dia * 0.48, side, q.voltage, phase + i * 2, tint)
	for i in 2:
		var target := q.near if i else q.far
		var hand := Transform2D(deg_to_rad(target.z), Vector2(target.x, target.y))
		var power := q.slap if i == 0 or action == "signature" else 0.0
		var size := Vector2(83 if i else 76, 61 if i else 59) * (1.0 + 0.16 * power)
		_paint(c, base * hand, PALM[i], size, tint, Vector2(0.5, 0.32))
		if action == "signature" and p >= 0.39 and p < 0.67:
			var spark := _pulse(p, 0.39, 0.42, 0.67)
			var side := 1 if i else -1
			var touch := base.translated_local(Vector2(target.x, -7 - (1 - spark) * 9))
			var color := Color(1, 1, 1, spark) * tint
			_arc(c, touch.translated_local(Vector2(29 * side, -4)).scaled_local(Vector2(side, 1.1)), phase + i, color)
			_arc(c, touch.translated_local(Vector2(-15 * side, 2)).scaled_local(Vector2(-1.3 * side, 0.42)), phase + i + 2, color)
	c.draw_set_transform_matrix(root)
