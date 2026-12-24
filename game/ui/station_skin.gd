extends Control

const INK := Color("10263e")
const BLUE := Color("143b56")
const SEA := Color("137d83")
const TEAL := Color("62dbcc")
const PAPER := Color("fff1ce")
const WHITE := Color("fff9e8")
const GOLD := Color("ffce68")
const BRASS := Color("bf773b")
const SHADOW := Color("09203ac2")
const CORAL := Color("d14a3b")
const VIEW := Rect2(0, 0, 1280, 720)
var regular := SystemFont.new()
var heavy := SystemFont.new()
var title_face := SystemFont.new()


func _ready() -> void:
	for face: SystemFont in [regular, heavy, title_face]:
		face.font_names = ["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "SimHei"]
		face.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	heavy.font_weight = 700
	title_face.font_names = ["STZhongsong", "SimSun", "Noto Serif CJK SC", "Microsoft YaHei"]
	title_face.font_weight = 800


func caption(value: String, center: Vector2, size_px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
	if not face:
		face = heavy
	var w := face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var baseline := (face.get_ascent(size_px) - face.get_descent(size_px)) * 0.5
	var pos := (center + Vector2(-w * 0.5, baseline)).round()
	if stroke > 0:
		draw_string_outline(face, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, stroke, outline)
	draw_string(face, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)


# Stair-stepped corners match the station signs and the pixel art.
func plaque(box: Rect2, color: Color, d := 10.0) -> void:
	var p := box.position
	var q := box.end
	var k := roundf(d * 0.42)
	draw_colored_polygon(PackedVector2Array([
		Vector2(p.x+d, p.y), Vector2(q.x-d, p.y), Vector2(q.x-d, p.y+k),
		Vector2(q.x-k, p.y+k), Vector2(q.x-k, p.y+d), Vector2(q.x, p.y+d),
		Vector2(q.x, q.y-d), Vector2(q.x-k, q.y-d), Vector2(q.x-k, q.y-k),
		Vector2(q.x-d, q.y-k), Vector2(q.x-d, q.y), Vector2(p.x+d, q.y),
		Vector2(p.x+d, q.y-k), Vector2(p.x+k, q.y-k), Vector2(p.x+k, q.y-d),
		Vector2(p.x, q.y-d), Vector2(p.x, p.y+d), Vector2(p.x+k, p.y+d),
		Vector2(p.x+k, p.y+k), Vector2(p.x+d, p.y+k)
	]), color)


func panel(box: Rect2, fill := BLUE, edge := GOLD, shadow := true) -> void:
	if shadow:
		plaque(Rect2(box.position + Vector2(0, 5), box.size), SHADOW, 13)
	plaque(box, INK, 13)
	plaque(box.grow(-3), edge, 11)
	plaque(box.grow(-5), fill, 9)


func star(at: Vector2, r: float, color: Color) -> void:
	at = at.round()
	draw_rect(Rect2(at.x - 1, at.y - r, 2, 2*r), color)
	draw_rect(Rect2(at.x - r, at.y - 1, 2*r, 2), color)
	draw_rect(Rect2(at.x - r*0.4, at.y - r*0.4, r*0.8, r*0.8), color)


func diamond(at: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		at + Vector2.UP*r, at + Vector2.RIGHT*r,
		at + Vector2.DOWN*r, at + Vector2.LEFT*r
	]), color)


func bell(at: Vector2, scale_px: int) -> void:
	const PATTERN := [
		"......ooo......",
		".....ogygo.....",
		".....ogogo.....",
		"....ooyyyoo....",
		"...ogywwwygo...",
		"..ogywyyyyygo..",
		"..oywyyyygggo..",
		"..oywyyyygggo..",
		"..oyyyyyygggo..",
		".ogyyyyygggggo.",
		"ogggggggggggggo",
		"oywwyyyyyyyyygo",
		"ooooooooooooooo",
		".....oyygo.....",
		"......ooo......",
	]
	var palette := {"o": INK, "g": BRASS, "y": GOLD, "w": WHITE}
	var start := (at - Vector2.ONE * scale_px * 7.5).round()
	for y in PATTERN.size():
		for x in PATTERN[y].length():
			var c: String = PATTERN[y][x]
			if c != ".":
				draw_rect(Rect2(start + Vector2(x,y)*scale_px, Vector2.ONE*scale_px), palette[c])


func key_hint(key: String, action: String, center: Vector2, color := WHITE) -> void:
	var width := maxf(31, heavy.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 15)
	var label_width := regular.get_string_size(action, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var left := (center.x - (width + 9 + label_width)*0.5)
	var box := Rect2(roundf(left), center.y-14, width, 28)
	plaque(box, color, 5)
	caption(key, box.get_center(), 16, INK if color.get_luminance() > 0.45 else WHITE)
	caption(action, Vector2(box.end.x+9+label_width*0.5, center.y), 18, color, regular)


func lines(value: String, center: Vector2, max_width: float, px: int, color: Color) -> void:
	var rows: Array[String] = []
	var part := ""
	for c in value:
		if regular.get_string_size(part+c, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > max_width or c == "\n":
			rows.append(part)
			part = ""
		if c != "\n":
			part += c
	rows.append(part)
	for i in rows.size():
		caption(rows[i], center + Vector2(0, (i - (rows.size()-1)*0.5)*(px+9)), px, color, regular)
