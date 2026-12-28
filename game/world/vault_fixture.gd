extends Node2D
## 独立绘制层随脚底前后关系调整遮挡。进度归 Journey 所有，这里只保存演出状态。
const Roster := preload("res://art/duel/roster.gd")
const ITEMS := preload("res://ui/inventory.png")
const DARK := Color("242744")
const GOLD := Color("f4b959")
const LIGHT := Color("fff5c0")
const BRONZE := Color("995337")
const TEAL := Color("206679")
var kind: String
var ink: Color
var _clock := 0.0
var _done := false
var _struck := -10.0
var _distance := INF
var _sprite: Texture2D


func _ready() -> void:
	if kind == "hidden": texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if kind == "elite": _sprite = Roster.texture("ex31")
	elif kind == "boss": _sprite = Roster.texture("warden")


func update_state(clock: float, done: bool, distance: float, reset: bool) -> void:
	_clock = clock
	_distance = distance
	if reset: _struck = -10.0
	elif done and not _done: _struck = clock
	_done = done
	queue_redraw()


func _draw() -> void:
	match kind:
		"bell_a", "bell_b": _bell()
		"hidden": _chest()
		"elite", "boss": _guardian()


func _shadow(rx: float, ry: float) -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(rx, ry))
	draw_circle(Vector2.ZERO, 1.0, Color("23234172"))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _shine(at: Vector2, size: int) -> void:
	var p := at.round()
	draw_rect(Rect2(p.x - size, p.y - 1, size * 2, 2), ink)
	draw_rect(Rect2(p.x - 1, p.y - size, 2, size * 2), ink)
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color.WHITE)


func _ring(scale_x: float, scale_y: float, tint: Color, width := 2.0) -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, scale_y / scale_x))
	draw_arc(Vector2.ZERO, scale_x, 0, TAU, 44, tint, width)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _bell() -> void:
	var age := _clock - _struck
	_shadow(37, 12)
	if _done:
		_ring(37, 13, ink, 3)
		for i in 3:
			var t := age - i * 0.25
			if t >= 0 and t < 1.25:
				_ring(35 + t * 57, 15 + t * 43, Color(ink, 1.0 - t * 0.8), 3)
	elif _distance <= 74:
		_ring(39 + 2 * sin(_clock * 5), 15, LIGHT, 3)
	# 一对青铜包角的石柱，梁头外翻。钟、摆锤与流苏共用吊点。
	for x in [-25, 25]:
		draw_rect(Rect2(x - 6, -53, 12, 55), DARK)
		draw_rect(Rect2(x - 4, -49, 8, 44), TEAL)
		draw_rect(Rect2(x - 3, -47, 2, 41), Color("6cc4bd"))
		for y in [-48, -13]:
			draw_rect(Rect2(x - 6, y, 12, 6), BRONZE)
			draw_rect(Rect2(x - 6, y, 12, 3), GOLD)
		draw_rect(Rect2(x - 8, -7, 16, 12), DARK)
		draw_rect(Rect2(x - 6, -5, 12, 7), BRONZE)
		draw_rect(Rect2(x - 6, -5, 12, 3), LIGHT)
		draw_rect(Rect2(x - 8, -62, 16, 9), DARK)
		draw_rect(Rect2(x - 6, -60, 12, 6), ink)
	draw_rect(Rect2(-36, -57, 72, 11), DARK)
	draw_rect(Rect2(-34, -55, 68, 5), BRONZE)
	draw_rect(Rect2(-34, -55, 68, 2), GOLD)
	for x in [-29, -23, 19, 25]:
		draw_rect(Rect2(x, -56, 3, 11), GOLD)
		draw_rect(Rect2(x, -55, 3, 4), LIGHT)
	var swing := 0.38 * exp(-age * 2.4) * sin(age * 15.0)
	draw_set_transform(Vector2(0, -47), swing)
	draw_rect(Rect2(-3, -2, 6, 46), DARK)
	draw_rect(Rect2(-1, 0, 2, 43), GOLD)
	draw_rect(Rect2(-4, 38, 8, 6), DARK)
	draw_rect(Rect2(-2, 39, 4, 4), ink)
	for row in [[5, 4, 5], [9, 8, 6], [12, 13, 16], [14, 27, 4], [17, 30, 7]]:
		var w: int = row[0]
		var y: int = row[1]
		var h: int = row[2]
		draw_rect(Rect2(-w, y, 2 * w, h), DARK)
		draw_rect(Rect2(2 - w, y + 1, 2 * w - 4, h - 1), BRONZE)
		draw_rect(Rect2(2 - w, y + 1, w + 2, h - 1), GOLD)
		draw_rect(Rect2(3 - w, y + 1, 3, h - 1), LIGHT)
	draw_rect(Rect2(-15, 31, 30, 3), LIGHT if _done else GOLD)
	draw_rect(Rect2(-8, 15, 16, 11), DARK)
	var direction := 1 if kind == "bell_a" else -1
	for i in 4:
		draw_rect(Rect2(-1 - i * 2, 20 + direction * (2 * i - 3), 2 + i * 4, 2), ink)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if _done:
		_shine(Vector2(0, -55), 6)
		for i in 3:
			var t := fmod(_clock * 0.48 + i / 3.0, 1.0)
			var side := 1 if i % 2 else -1
			draw_rect(Rect2(side * (35 + roundf(4 * sin(t * TAU))), -10 - roundf(57 * t), 3, 4), ink)
	else:
		_shine(Vector2(11, -35), 4 + roundi(2 * sin(_clock * 4)))


func _chest() -> void:
	# 经两枚潮钟唤醒的石阶通向微光。靠近才显出箱身，取走后保持空箱状态。
	if not _done and _distance > 148:
		_shine(Vector2(0, -12), 6 + roundi(2 * sin(_clock * 5)))
		return
	_shadow(23, 7)
	if not _done:
		var cell := ITEMS.get_size() / 2
		draw_texture_rect_region(ITEMS,Rect2(-25,-39,50,50),Rect2(cell,cell))
		_shine(Vector2(-13, -28), 4 + roundi(2 * sin(_clock * 4)))
		return
	draw_rect(Rect2(-18, -32, 36, 19), DARK)
	draw_rect(Rect2(-15, -29, 30, 13), TEAL)
	draw_rect(Rect2(-13, -27, 26, 10), Color("592c37"))
	draw_rect(Rect2(-19, -18, 38, 21), DARK)
	draw_rect(Rect2(-17, -16, 34, 16), BRONZE)
	draw_rect(Rect2(-15, -7, 30, 2), Color("6f392d"))
	draw_rect(Rect2(-17, -17, 34, 7), DARK)
	for x in [-14, 10]: draw_rect(Rect2(x, -11, 4, 12), GOLD)
	draw_rect(Rect2(-5, -17, 10, 11), DARK)
	draw_rect(Rect2(-3, -15, 6, 7), GOLD)


func _guardian() -> void:
	var boss := kind == "boss"
	if not boss and _done:
		# 击败精英后留一枚嵌进桥面的青玉印，通道完全让开。
		_ring(14, 8, TEAL, 3)
		draw_polyline(PackedVector2Array([Vector2(-7, 0), Vector2(-2, 4), Vector2(7, -5)]), TEAL, 3)
		return
	if _sprite == null: return
	var w := 53.0 if boss else 34.0
	_shadow(w, w * 0.32)
	var phase := _clock * (1.55 if boss else 3.5)
	_ring(w + 3 + sin(phase), w * 0.36, Color("95fff0") if _done else ink, 3)
	var scale_factor := minf((94.0 if boss else 59.0) / _sprite.get_height(),
		(132.0 if boss else 84.0) / _sprite.get_width())
	var size := (_sprite.get_size() * scale_factor).round()
	var rise := 2 + roundf(1.5 * sin(phase)) if boss else 7 + roundf(4 * sin(phase))
	draw_texture_rect(_sprite, Rect2(Vector2(roundf(-size.x / 2), -size.y - rise), size), false)
	for i in 3:
		var t := fmod(_clock * 0.46 + i * 0.33, 1.0)
		var x := w * cos(i * PI) + 3 * sin(t * TAU)
		_shine(Vector2(x, -11 - t * 24), 2 + roundi(sin(t * PI) * 2))
