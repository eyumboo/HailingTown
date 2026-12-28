extends RefCounted
## 凌风笙鹭。画稿保持左向，在根部一次性翻回接口要求的右向。

const PARTS: Texture2D = preload("res://art/motion/reed_2.png")
const CREST: Texture2D = preload("res://art/motion/reed_2_plume.png")
const BODY := Rect2(38, 130, 366, 202)
const NECK := Rect2(488, 57, 279, 316)
const HEAD := Rect2(868, 73, 348, 284)
const NEAR := Rect2(30, 436, 373, 344)
const FAR := Rect2(433, 463, 369, 331)
const TAIL := Rect2(40, 877, 333, 338)
const LEGS := Rect2(478, 883, 297, 314)
const CHEST := Rect2(890, 914, 285, 262)
# 冠羽按羽根逐帧对齐。风先掠过短翎，再带起长翎，尾梢晚一拍回落。
const PLUMES := [
	Rect2(89, 47, 488, 421), Rect2(696, 47, 488, 421),
	Rect2(89, 651, 488, 421), Rect2(696, 655, 500, 432),
]


static func _joint(x: float, y: float, degrees: float = 0.0) -> Transform2D:
	return Transform2D(deg_to_rad(degrees), Vector2(x, y))


static func _part(c: CanvasItem, bone: Transform2D, src: Rect2, pin: Vector2, size: Vector2, tint: Color, tex: Texture2D = PARTS) -> void:
	c.draw_set_transform_matrix(bone)
	c.draw_texture_rect_region(tex, Rect2(-pin * size, size), src, tint)


static func _pulse(t: float, start: float, crest: float, finish: float) -> float:
	return smoothstep(start, crest, t) * (1.0 - smoothstep(crest, finish, t))


# 供气时六个音孔依序亮起，管口的风纹固定在喙尖局部坐标。
static func _sing(c: CanvasItem, head: Transform2D, phase: float, strength: float, tint: Color) -> void:
	c.draw_set_transform_matrix(head * _joint(-68, 40, -36.0))
	for i in range(6):
		var gleam := 0.5 + 0.5 * cos(phase - 1.15 * i)
		var lit := tint * Color(1.0, 0.99, 0.69, strength * (0.30 + 0.70 * gleam))
		c.draw_rect(Rect2(6.0 + i * 6.2, -1.0, 2.8, 2.2), lit)
	for index in range(2):
		var t := fposmod(phase / TAU + index * 0.5, 1.0)
		var x := -3.0 - 12.0 * t
		var span := 3.0 + 8.0 * t
		var color := tint * Color(0.70, 1.0, 0.89, strength * (1.0 - t))
		c.draw_polyline(PackedVector2Array([
			Vector2(x + 3, -span), Vector2(x, -span * 0.38),
			Vector2(x, span * 0.38), Vector2(x + 3, span),
		]), color, 2.0)


static func draw(c: CanvasItem, root: Transform2D, action: String, p: float, clock: float, tint: Color) -> void:
	var base := root.scaled_local(Vector2(-1, 1))
	var moving := action == "move"
	var low := action == "low"
	var peck := action == "physical"
	var gust := action == "special"
	var song := action == "signature"
	var attack := peck or gust or song
	var beat := clock * (8.9 if moving else (3.1 if low else 5.25))
	var flight := sin(beat)
	var lag := sin(beat - 0.84)
	var load_up := _pulse(p, 0.0, 0.21, 0.4) if attack else 0.0
	var release := _pulse(p, 0.22, 0.42, 0.77) if attack else 0.0
	var recover := _pulse(p, 0.44, 0.67, 1.0) if attack else 0.0
	var jab := release if peck else 0.0
	var flap := release if gust else 0.0
	var sound := _pulse(p, 0.26, 0.42, 0.85) if song else 0.0
	var sweep := _pulse(p, 0.2, 0.42, 0.58) if song else 0.0
	var guard := _pulse(p, 0.0, 0.20, 1.0) if action == "guard" else 0.0
	var hit := _pulse(p, -0.06, 0.12, 0.64) if action == "hit" else 0.0
	var sag := _pulse(p, 0.15, 0.51, 1.0) if action == "hit" else 0.0
	var down := smoothstep(0.03, 0.84, p) if action == "faint" else 0.0
	var weak := (0.58 if low else 0.0) + down
	var settle := smoothstep(0.44, 1.0, p) if action == "faint" else 0.0
	var shift := -3.0 * jab + 10.0 * load_up + 9.0 * hit - 5.0 * flap
	var dip := 10.0 * load_up + 7.0 * recover + 9.0 * guard + 12.0 * sag + 38.0 * down + 9.0 * weak
	var lift := 5.0 * lag + 6.0 * sound + 9.0 * flap + 7.0 * hit + 5.0 * jab
	var roll := -1.9 * lag + 4.0 * load_up - 7.0 * jab + 4.0 * sound + 7.0 * hit - 5.0 * weak
	var spine := _joint(shift, -103.0 + dip - lift, roll)
	var body := base * spine
	var dim := tint * Color(0.82, 0.87, 0.96)
	# 远翼末梢向左下，近翼羽管向右上。两个肩轴错开，拍下时收腕，展开时舒腕。
	var stroke := (16.5 if moving else 11.0) * flight * (1.0 - 0.84 * weak)
	var tuck := maxf(guard, down)
	var far_turn := 4.0 - stroke * 0.40 + 11.0 * load_up - 4.0 * flap + 9.0 * hit + 15.0 * jab
	far_turn += 19.0 * guard + 11.0 * weak - 3.0 * sound + 10.0 * recover
	var far_w := 135.0 - 23.0 * load_up - 21.0 * weak - 19.0 * guard - 8.0 * jab
	var far_h := 112.0 - 19.0 * load_up - 34.0 * weak - 24.0 * guard - 16.0 * sag
	var far := body * _joint(-18, 2, far_turn)
	_part(c, far, FAR, Vector2(0.875, 0.135), Vector2(far_w, far_h), dim)
	var leg := body * _joint(19, 12, 7.0 * lag - 16.0 * jab + 13.0 * guard - 15.0 * weak)
	_part(c, leg, LEGS, Vector2(0.12, 0.09), Vector2(63, 64 - 33 * down), dim)
	var tail := body * _joint(29, 4, -3.0 + 5.5 * sin(beat - 1.43) - 19.0 * jab + 8.0 * load_up - 19.0 * weak)
	_part(c, tail, TAIL, Vector2(0.06, 0.08), Vector2(101, 91 - 32 * down), tint)
	_part(c, body, BODY, Vector2(0.52, 0.51), Vector2(102, 47), tint)
	var close := 0.55 * load_up + 0.82 * hit + 0.35 * jab + 0.25 * recover
	var turn := stroke + 25.0 * load_up + 23.0 * hit + 15.0 * recover - 8.0 * sound
	turn += 40.0 * flap + 18.0 * jab + 47.0 * guard + 39.0 * weak - 4.0 * sweep
	var near_w := 153.0 - 28.0 * close - 18.0 * tuck + 5.0 * sound
	var near_h := 149.0 - 35.0 * close - 14.0 * flap - 36.0 * weak - 8.0 * sweep
	var near := body * _joint(-9, 0, turn)
	_part(c, near, NEAR, Vector2(0.14, 0.85), Vector2(near_w, near_h), tint)
	# 颈根、颈弯、喙和羽冠串联。突刺时颈根前移，鸣奏时抬喙并有两拍细振。
	var tremor := sin(p * 58.0) * sound
	var neck_turn := 1.8 * sin(beat - 1.1) + 11.0 * load_up - 25.0 * jab + 10.0 * hit - 11.0 * sag
	neck_turn += 7.0 * sound + 0.8 * tremor + 12.0 * guard - 17.0 * weak - 14.0 * settle
	var neck := body * _joint(-22.0 - 6.0 * jab + 6.0 * load_up, 0.0 + 4.0 * guard, neck_turn)
	var neck_h := 91.0 - 15.0 * load_up - 11.0 * guard + 7.0 * jab - 13.0 * weak
	_part(c, neck, NECK, Vector2(0.54, 0.81), Vector2(76, neck_h), tint)
	var bib := body * _joint(-14, -5, -87.0 + 5.0 * lag + 5.0 * tremor)
	_part(c, bib, CHEST, Vector2(0.82, 0.14), Vector2(36, 34), tint)
	var tilt := 2.2 * sin(beat - 1.65) - 12.0 * load_up + 64.0 * jab + 19.0 * flap
	tilt += 30.0 * sound + 2.0 * tremor - 8.0 * recover - 27.0 * guard - 7.0 * weak + 8.0 * hit
	var head := neck * _joint(-29.0, -0.63 * neck_h, tilt)
	var plume := head * _joint(-4.0, -13.0, -0.57 * tilt + 5.0 * lag - 4.0 * jab + 8.0 * load_up)
	var frame := posmod(int(floor(clock * (9.0 if moving else 5.8))) + int(sound * p * 3.0), 4)
	_part(c, plume, PLUMES[frame], Vector2(0.09, 0.96), Vector2(94, 74 - 10 * sound - 17 * weak), tint, CREST)
	_part(c, head, HEAD, Vector2(0.74, 0.44), Vector2(96, 75), tint)
	if sound > 0.01:
		_sing(c, head, p * 51.0, sound, tint)
	c.draw_set_transform_matrix(root)
