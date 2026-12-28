extends SceneTree
## 从仓库根目录运行 Godot --headless --path game --script ../tools/art/bake_wave2.gd
## 输出独立 RGBA 纹理。输入只读，图板和这个工具都不进入游戏包。

const SOURCE := "res://../策划/精灵设计续稿45/"
const TARGET := "res://art/duel/wave2/"
const PAD := 6
const PAPER_DELTA := 21
const MIRROR := [1, 4, 15, 20, 22, 27, 28, 29, 32, 33, 34, 40, 41, 47]
# 图板原坐标。只从外底和核对过的留白处填充，避免抹掉和纸色相同的脸、毛发及腹甲。
const GAPS := {
	3: [[1834, 167]], # 壶把
	6: [[1692, 201], [1730, 198], [1659, 297], [1696, 310], [1756, 241],
		[1798, 232], [1840, 230], [1889, 234], [1520, 535], [1648, 586], [1746, 675]], # 琴弦与腕足
	9: [[1682, 132]],
	12: [[380, 168], [515, 160], [571, 131], [584, 183], [616, 206], [431, 182]], # 藤篮
	13: [[771, 442], [864, 441], [1030, 430], [931, 502], [830, 508], [745, 556],
		[809, 566], [1008, 574], [1063, 516], [1077, 473], [1093, 570]], # 交错根须
	15: [[480, 158], [448, 193], [558, 250], [528, 340]],
	16: [[1222, 112], [1357, 219], [1131, 253]],
	17: [[2054, 476], [1604, 487], [1554, 520], [1947, 535], [1702, 532]], # 电环
	19: [[490, 172], [326, 321]],
	21: [[1963, 209]],
	24: [[1723, 395], [1954, 404], [1779, 352], [1902, 353], [1816, 326]],
	25: [[541, 585]],
	26: [[1198, 426]],
	28: [[479, 203], [205, 368], [272, 601]],
	31: [[66, 213], [328, 553]],
	37: [[579, 531]],
	38: [[1144, 425], [1247, 491]],
	39: [[1701, 312], [2103, 344], [1592, 513], [2038, 442], [1781, 133], [2054, 329]],
	40: [[336, 518]],
	41: [[1132, 618], [962, 570], [1049, 115]],
	43: [[201, 188], [554, 124], [577, 154], [498, 179], [620, 226], [673, 424],
		[674, 467], [548, 592], [513, 634], [553, 655]], # 破鳍
	47: [[1997, 245], [1917, 220], [1555, 418], [1676, 546]],
	49: [[902, 235]], # 回绕的红线
}

# 每张图板的两个分界均穿过留白。按 y 插值，保留跨过等宽三分线的翅尖、长吻等。
const SHEETS := [
	["图板01-01-02-03.png", [1, 2, 3],
		[Vector2i(693, 0), Vector2i(693, 724)], [Vector2i(1444, 0), Vector2i(1444, 724)]],
	["图板02-04-05-06.png", [4, 5, 6],
		[Vector2i(713, 0), Vector2i(713, 210), Vector2i(612, 325), Vector2i(612, 724)], [Vector2i(1449, 0), Vector2i(1449, 724)]],
	["图板03-07-08-09.png", [7, 8, 9],
		[Vector2i(697, 0), Vector2i(697, 724)], [Vector2i(1455, 0), Vector2i(1455, 724)]],
	["图板04-12-13-14.png", [12, 13, 14],
		[Vector2i(719, 0), Vector2i(719, 340), Vector2i(680, 415), Vector2i(680, 724)], [Vector2i(1466, 0), Vector2i(1466, 155), Vector2i(1516, 275), Vector2i(1555, 367), Vector2i(1555, 724)]],
	["图板05-15-16-17.png", [15, 16, 17],
		[Vector2i(703, 0), Vector2i(703, 724)], [Vector2i(1461, 0), Vector2i(1461, 724)]],
	["图板06-19-20-21.png", [19, 20, 21],
		[Vector2i(664, 0), Vector2i(664, 245), Vector2i(613, 411), Vector2i(613, 724)], [Vector2i(1384, 0), Vector2i(1384, 298), Vector2i(1491, 443), Vector2i(1491, 724)]],
	["图板07-22-23-24.png", [22, 23, 24],
		[Vector2i(664, 0), Vector2i(664, 724)], [Vector2i(1510, 0), Vector2i(1510, 724)]],
	["图板08-25-26-27.png", [25, 26, 27],
		[Vector2i(716, 0), Vector2i(716, 724)], [Vector2i(1440, 0), Vector2i(1440, 724)]],
	["图板09-28-29-30.png", [28, 29, 30],
		[Vector2i(702, 0), Vector2i(702, 724)], [Vector2i(1438, 0), Vector2i(1438, 724)]],
	["图板10-31-32-33.png", [31, 32, 33],
		[Vector2i(703, 0), Vector2i(703, 210), Vector2i(680, 380), Vector2i(680, 724)], [Vector2i(1479, 0), Vector2i(1479, 361), Vector2i(1438, 550), Vector2i(1438, 724)]],
	["图板11-34-35-36.png", [34, 35, 36],
		[Vector2i(720, 0), Vector2i(720, 260), Vector2i(666, 505), Vector2i(666, 724)], [Vector2i(1440, 0), Vector2i(1440, 724)]],
	["图板12-37-38-39.png", [37, 38, 39],
		[Vector2i(746, 0), Vector2i(746, 724)], [Vector2i(1435, 0), Vector2i(1435, 724)]],
	["图板13-40-41-42.png", [40, 41, 42],
		[Vector2i(708, 0), Vector2i(708, 724)], [Vector2i(1428, 0), Vector2i(1428, 724)]],
	["图板14-43-46-47.png", [43, 46, 47],
		[Vector2i(725, 0), Vector2i(725, 724)], [Vector2i(1445, 0), Vector2i(1445, 724)]],
	["图板15-48-49-50.png", [48, 49, 50],
		[Vector2i(585, 0), Vector2i(585, 724)], [Vector2i(1446, 0), Vector2i(1446, 724)]],
]


func _initialize() -> void:
	var err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TARGET))
	if err != OK:
		quit(err)
		return
	for sheet in SHEETS:
		if not _bake(sheet):
			push_error("无法生成 %s" % sheet[0])
			quit(1)
			return
		print("OK ", sheet[0])
	quit()


func _bake(sheet: Array) -> bool:
	var path := ProjectSettings.globalize_path(SOURCE + str(sheet[0])).simplify_path()
	var board := Image.load_from_file(path)
	if board == null or board.get_size() != Vector2i(2172, 724):
		return false
	board.convert(Image.FORMAT_RGBA8)
	# 逐板采样边缘纸色，适应十五张图不同的暖色调。
	var paper := board.get_pixel(690, 2)
	var cuts := [_boundary([Vector2i(0, 0), Vector2i(0, 724)]), _boundary(sheet[2]),
		_boundary(sheet[3]), _boundary([Vector2i(2172, 0), Vector2i(2172, 724)])]
	for slot in 3:
		var number: int = sheet[1][slot]
		var sprite := _isolate(board, cuts[slot], cuts[slot + 1], paper, number)
		if sprite == null:
			return false
		var bounds := sprite.get_used_rect()
		if bounds.size.x < 380 or bounds.size.y < 550:
			return false
		var art := Image.create_empty(bounds.size.x + 2 * PAD, bounds.size.y + 2 * PAD, false, Image.FORMAT_RGBA8)
		art.blit_rect(sprite, bounds, Vector2i(PAD, PAD))
		if number in MIRROR:
			art.flip_x()
		art.fix_alpha_edges()
		var output := TARGET + "ex%02d.png" % number
		if art.save_png(output) != OK:
			return false
		if not FileAccess.file_exists(output + ".import"):
			var options := ConfigFile.new()
			options.set_value("remap", "importer", "texture")
			options.set_value("remap", "type", "CompressedTexture2D")
			options.set_value("params", "mipmaps/generate", true)
			options.set_value("params", "process/fix_alpha_border", true)
			options.set_value("params", "process/size_limit", 512)
			if options.save(output + ".import") != OK:
				return false
	return true


func _boundary(points: Array) -> PackedInt32Array:
	var xs := PackedInt32Array()
	for i in range(1, points.size()):
		var a: Vector2i = points[i - 1]
		var b: Vector2i = points[i]
		for y in range(a.y, b.y):
			xs.append(roundi(lerpf(a.x, b.x, inverse_lerp(a.y, b.y, y))))
	return xs


func _isolate(board: Image, left: PackedInt32Array, right: PackedInt32Array, paper: Color, number: int) -> Image:
	var x0: int = left[0]
	var x1: int = right[0]
	for x in left:
		x0 = mini(x0, x)
	for x in right:
		x1 = maxi(x1, x)
	var w := x1 - x0
	var h := board.get_height()
	var rgba := board.get_region(Rect2i(x0, 0, w, h)).get_data()
	var d := PackedByteArray()
	d.resize(w * h)
	var r := paper.r8
	var g := paper.g8
	var b := paper.b8
	for y in h:
		for x in range(left[y] - x0, right[y] - x0):
			var p := y * w + x
			var i := p * 4
			d[p] = maxi(absi(rgba[i] - r), maxi(absi(rgba[i + 1] - g), absi(rgba[i + 2] - b)))
			# 影偶周围有一片比底纸更白的光晕。
			if number == 41 and y < 270 and d[p] < 34:
				d[p] = 0
			# 两朵蒲公英的白绒逐渐融入纸色，保留花心与相连的细丝。
			if number == 27 and y < 150:
				var dx := mini(absi(x + x0 - 1603), absi(x + x0 - 2058))
				if dx * dx + (y - 79) * (y - 79) < 50 * 50:
					d[p] = maxi(d[p], PAPER_DELTA + 1)

	var mask := _paper_regions(d, w, x0, number)
	if mask.is_empty():
		return null
	for p in w * h:
		var i := p * 4
		if mask[p] == 0:
			rgba[i] = 0
			rgba[i + 1] = 0
			rgba[i + 2] = 0
			rgba[i + 3] = 0
			continue
		# 仅在剪影和纸底相接的那圈解混抗锯齿像素，保留内部原色。
		if d[p] >= 164 or p < w or p >= (h - 1) * w or p % w == 0 or p % w == w - 1:
			continue
		var alpha := 1.0
		if not (mask[p - 1] and mask[p + 1] and mask[p - w] and mask[p + w]):
			var nearby := maxi(maxi(d[p - 1], d[p + 1]), maxi(d[p - w], d[p + w]))
			alpha = clampf(float(d[p]) / clampi(nearby, 64, 164), 0.05, 1.0)
		if number == 36 and p >= 618 * w: # 虹光淡出的末梢
			var y := floori(p / float(w))
			if p % w + x0 >= 1500 + (666 - y) * 1.3:
				alpha = minf(alpha, maxf((668 - y) / 50.0, d[p] / 245.0))
		if alpha >= 1.0:
			continue
		rgba[i] = clampi(roundi(r + (rgba[i] - r) / alpha), 0, 255)
		rgba[i + 1] = clampi(roundi(g + (rgba[i + 1] - g) / alpha), 0, 255)
		rgba[i + 2] = clampi(roundi(b + (rgba[i + 2] - b) / alpha), 0, 255)
		rgba[i + 3] = roundi(alpha * 255.0)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, rgba)


# 四连通，只穿过与本板纸色接近的像素。保留断开的花粉、泡泡、脚边小蚁等。
func _paper_regions(d: PackedByteArray, w: int, x0: int, number: int) -> PackedByteArray:
	var mask := PackedByteArray()
	mask.resize(d.size())
	mask.fill(1)
	var queue := PackedInt32Array([0])
	mask[0] = 0
	for point in GAPS.get(number, []):
		var p: int = point[1] * w + point[0] - x0
		if d[p] > PAPER_DELTA:
			push_error("ex%02d 留白坐标已偏离原稿 %s" % [number, str(point)])
			return PackedByteArray()
		mask[p] = 0
		queue.append(p)
	var offsets := PackedInt32Array([-1, 1, -w, w])
	var head := 0
	while head < queue.size():
		var q := queue[head]
		head += 1
		for step in offsets:
			var n := q + step
			if n < 0 or n >= d.size() or not mask[n] or d[n] > PAPER_DELTA:
				continue
			if (step == -1 and q % w == 0) or (step == 1 and q % w == w - 1):
				continue
			mask[n] = 0
			queue.append(n)
	return mask
