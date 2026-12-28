extends RefCounted
## 炉脊巨獾。胸骨带动背炉、尾和四肢，近侧前肢再分肩、腕两节。

const PARTS: Texture2D = preload("res://art/motion/ember_2.png")
const FIRE: Texture2D = preload("res://art/motion/ember_2_flame.png")
const BODY := Rect2(24, 69, 404, 339)
const HEAD := Rect2(452, 77, 364, 325)
const ROAR := Rect2(863, 77, 369, 322)
const ARM := Rect2(59, 454, 319, 339)
const PAW := Rect2(444, 456, 370, 341)
const REAR := Rect2(893, 456, 309, 332)
const TAIL := Rect2(68, 900, 298, 247)
const FRONT := Rect2(870, 854, 329, 324)
# 炉火以同一片炉砖为锚。每帧底部至火心的距离一致，火舌自然起伏。
const FLAME := [
	Rect2(102, 17, 580, 317), Rect2(769, 17, 580, 317),
	Rect2(107, 369, 580, 317), Rect2(762, 369, 580, 317),
	Rect2(110, 726, 580, 317), Rect2(772, 726, 580, 317),
]


static func _joint(x: float, y: float, degrees: float = 0.0) -> Transform2D:
	return Transform2D(deg_to_rad(degrees), Vector2(x, y))


static func _draw_part(c: CanvasItem, bone: Transform2D, src: Rect2, pin: Vector2, size: Vector2, tint: Color, tex: Texture2D = PARTS) -> void:
	c.draw_set_transform_matrix(bone)
	c.draw_texture_rect_region(tex, Rect2(-pin * size, size), src, tint)


static func _pulse(t: float, start: float, crest: float, finish: float) -> float:
	return smoothstep(start, crest, t) * (1.0 - smoothstep(crest, finish, t))


# 以脚掌为支点，卧下时肘关节前折，避免整只动物连着脚在地上漂。
static func _leg(parent: Transform2D, hip: Vector2, foot: Vector2, reach: Vector2) -> Transform2D:
	var attachment := parent * hip
	var turn := reach.angle_to(foot - attachment)
	var length := clampf(attachment.distance_to(foot) / reach.length(), 0.72, 1.13)
	var basis := Transform2D(turn, Vector2.ZERO).scaled_local(Vector2(1, length))
	basis.origin = foot - basis.basis_xform(reach)
	return basis


static func draw(c: CanvasItem, root: Transform2D, action: String, p: float, clock: float, tint: Color) -> void:
	var run := action == "move"
	var tired := action == "low"
	var claw := action == "physical"
	var cast := action == "special"
	var burst := action == "signature"
	var strike := claw or cast or burst
	var phase := clock * (2.65 if tired else 3.65)
	var breath := sin(phase)
	var stride := clock * 12.8
	var step := sin(stride) if run else 0.0
	var lift_a := maxf(0.0, cos(stride)) if run else 0.0
	var lift_b := maxf(0.0, -cos(stride)) if run else 0.0
	var load_up := _pulse(p, 0.0, 0.21, 0.40) if strike else 0.0
	var drive := _pulse(p, 0.19, 0.42, 0.74) if strike else 0.0
	var follow := _pulse(p, 0.42, 0.61, 1.0) if strike else 0.0
	var block := _pulse(p, 0.0, 0.22, 1.0) if action == "guard" else 0.0
	var recoil := _pulse(p, -0.075, 0.11, 0.56) if action == "hit" else 0.0
	var stagger := _pulse(p, 0.21, 0.55, 1.0) if action == "hit" else 0.0
	var fall := smoothstep(0.06, 0.80, p) if action == "faint" else 0.0
	var slump := (0.52 if tired else 0.0) + fall
	var lunge := drive if claw else 0.0
	var shout := drive if cast or burst else 0.0
	var charge := _pulse(p, 0.10, 0.41, 0.93) if burst else 0.0
	var wind := _pulse(p, 0.08, 0.31, 0.75) if cast else 0.0
	# 中轴先下沉，再由后腿发力向前，掌尖先于胸口落地。
	var breathe_fire := drive if cast else 0.0
	var slide := 15.0 * lunge - 13.0 * load_up - 15.0 * recoil + 6.0 * shout + 6.0 * breathe_fire
	var crouch := 14.0 * load_up + 9.0 * follow + 18.0 * block + 10.0 * stagger + 33.0 * slump
	var rise := 12.0 * lunge + 10.0 * shout + 6.0 * (lift_a + lift_b) + 5.0 * recoil
	var pitch := 5.0 * load_up + 5.0 * follow - 5.0 * lunge - 7.0 * shout - 6.0 * recoil + 7.0 * slump + 9.0 * breathe_fire
	var spine := _joint(-7.0 + slide, -104.0 + 2.6 * breath + crouch - rise, pitch + 0.65 * breath)
	var cool := tint * Color(0.78, 0.72, 0.82)
	var warm := tint * Color(1.0, 0.97, 0.96)
	var tail := spine * _joint(-84, 24, 7.0 * sin(phase - 0.70) - 19.0 * lift_a + 18.0 * load_up - 22.0 * fall)
	_draw_part(c, root * tail, TAIL, Vector2(0.85, 0.68), Vector2(54, 46), warm)
	var rear_foot := Vector2(-65.0 + 16.0 * step + 5.0 * fall, -20.0 - 13.0 * lift_a)
	var hind_far := _leg(spine, Vector2(-26, 23), rear_foot, Vector2(-24, 62))
	_draw_part(c, root * hind_far, REAR, Vector2(0.68, 0.28), Vector2(74, 86), cool)
	var fore_foot := Vector2(112.0 + 13.0 * step - 7.0 * recoil - 9.0 * fall, -10.0 - 16.0 * lift_a - 20.0 * lunge)
	var fore_far := _leg(spine, Vector2(62, 24), fore_foot, Vector2(56, 66))
	_draw_part(c, root * fore_far, FRONT, Vector2(0.22, 0.23), Vector2(98, 89), cool)
	# 炉火逐帧卷起。专属招式先蓄热，再从炉孔后冲出第二股短焰。
	var heat := (1.0 - 0.40 * slump - 0.24 * block - 0.15 * recoil) * (1.0 - fall)
	if heat > 0.15:
		var frame := posmod(int(floor(clock * 11.0)) + (int(p * 6.0) if burst else 0), 6)
		var flame_w := (219.0 - 18.0 * slump + 12.0 * charge) * minf(1.0, heat * 1.75)
		var flame_h := (112.0 + 4.0 * sin(clock * 7.4) + 21.0 * charge + 9.0 * wind) * heat
		var plume := spine * _joint(6.0, -20.0, -2.2 * sin(clock * 5.4) - 3.5 * load_up)
		if charge > 0.02:
			var second := plume * _joint(34, -11, 29.0 * charge)
			_draw_part(c, root * second, FLAME[(frame + 3) % 6], Vector2(0.57, 0.95), Vector2(126, 112 * charge), tint, FIRE)
		_draw_part(c, root * plume, FLAME[frame], Vector2(0.63, 0.96), Vector2(flame_w, flame_h), tint, FIRE)
	_draw_part(c, root * spine, BODY, Vector2(0.50, 0.52), Vector2(193, 138), tint)
	var hind_foot := Vector2(-108.0 - 15.0 * step + 11.0 * fall, -3.0 - 15.0 * lift_b - 9.0 * lunge)
	var hind_near := _leg(spine, Vector2(-62, 30), hind_foot, Vector2(-34, 70))
	_draw_part(c, root * hind_near, REAR, Vector2(0.66, 0.23), Vector2(88, 91), warm)
	# 倒下时头部最后落下。吼叫与扑击用独立口型。
	var nod := 3.0 * sin(phase - 0.55) - 16.0 * shout + 6.0 * lunge + 16.0 * block + 14.0 * slump - 9.0 * recoil
	nod += 13.0 * breathe_fire - 11.0 * lunge - 8.0 * charge
	var neck := spine * _joint(57.0 + 4.0 * drive - 7.0 * block + 10.0 * breathe_fire, 15.0 + 5.0 * slump - 4.0 * wind - 6.0 * lunge, nod)
	var mouth := (strike and p > 0.26 and p < (0.57 if claw else 0.72)) or recoil > 0.33 or (tired and breath < -0.12)
	_draw_part(c, root * neck, ROAR if mouth else HEAD, Vector2(0.31, 0.56), Vector2(114, 92), tint)
	# 近爪沿肩—肘弧线预摆。打击帧翻腕，收招时掌心回到地面。
	var windup := _pulse(p, 0.04, 0.24, 0.41) if claw else 0.0
	var rake := _pulse(p, 0.22, 0.42, 0.68) if claw else 0.0
	var arm_turn := 37.0 * windup - 61.0 * rake + 12.0 * follow - 13.0 * step + 19.0 * recoil - 22.0 * block
	var shoulder := spine * _joint(-10.0 + 8.0 * drive + 17.0 * rake + 10.0 * block, 6.0 - 12.0 * block + 13.0 * rake, arm_turn)
	var wrist := shoulder * _joint(-5, 36.0 + 25.0 * rake, -22.0 * windup + 35.0 * rake - 5.0 * follow - 46.0 * block - 13.0 * fall)
	var target_y := -66.0 - 15.0 * lift_b - 6.0 * stagger
	var planted := 1.0 - maxf(maxf(windup, rake), maxf(recoil, block))
	wrist.origin.y = lerpf(wrist.origin.y, target_y, planted)
	wrist.origin.x += 6.0 * fall + 6.0 * follow
	# 用三枚爪尖的局部坐标约束接地。回摆时最外侧的一枚会先触地。
	var palm_size := Vector2(113.0 + 7.0 * rake, 99.0 + 6.0 * rake)
	for point in [Vector2(0.235, 0.65), Vector2(0.50, 0.59), Vector2(0.66, 0.51)]:
		wrist.origin.y = minf(wrist.origin.y, 1.0 - wrist.basis_xform(palm_size * point).y)
	_draw_part(c, root * shoulder, ARM, Vector2(0.53, 0.34), Vector2(91, 89 + 27 * rake), tint)
	_draw_part(c, root * wrist, PAW, Vector2(0.34, 0.35), palm_size, tint)
	c.draw_set_transform_matrix(root)
