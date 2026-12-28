extends Node2D
## 海铃镇四处内景和两条隐藏支路。位置均为 1536 × 1024 场景上的脚底坐标。
## 人物、宝物及互动状态由探索层管理，地面碰撞不随委托进度变化。

const Outline = preload("res://world/town.gd").Outline
const Hall = preload("res://world/cup_hall.gd")
const POINTS := {
	"arena": Hall.PINS,
	"station": {"exit": Vector2(768, 896), "counter": Vector2(768, 440)},
	"lab": {"exit": Vector2(768, 880), "counter": Vector2(768, 376)},
	"smith": {"exit": Vector2(768, 880), "counter": Vector2(768, 400)},
	"grotto": {"exit": Vector2(768, 952), "treasure": Vector2(1280, 232), "secret": Vector2(264, 232)},
	"grove": {"exit": Vector2(768, 952), "treasure": Vector2(256, 248), "secret": Vector2(1272, 248)},
}

# 沿家具落地处、树根与石台上沿顺时针收边。南口延至脚垫或岔路尽头。
const FLOORS := {
	"arena": Hall.FLOOR,
	"station": [
		143,444, 156,414, 284,411, 300,397, 341,397, 350,388, 460,388,
		471,405, 508,411, 537,403, 554,415, 986,415, 991,402, 1014,411,
		1059,405, 1074,388, 1198,388, 1203,397, 1242,397, 1254,406,
		1380,414, 1390,448, 1366,480, 1366,528, 1387,565, 1387,617,
		1401,620, 1405,674, 1385,701, 1385,755, 1406,822, 1392,856,
		1394,890, 1063,890, 1043,869, 997,843, 959,858, 940,881,
		904,888, 904,932, 631,932, 631,887, 597,882, 573,857, 536,843,
		500,858, 467,890, 138,890, 138,851, 132,818, 151,752, 151,710,
		142,680, 140,625, 153,612, 155,569, 173,528, 174,473,
	],
	"lab": [
		278,302, 300,278, 345,262, 518,257, 530,269, 534,335, 548,349,
		986,349, 1003,339, 1006,257, 1182,257, 1196,285, 1199,326,
		1217,339, 1258,339, 1264,400, 1268,455, 1282,477, 1319,477,
		1331,506, 1360,567, 1405,637, 1390,662, 1356,668, 1330,692,
		1335,779, 1366,812, 1488,812, 1488,879, 1188,879, 1170,868,
		1012,860, 1009,854, 916,854, 910,913, 627,913, 619,854,
		528,854, 493,864, 372,864, 326,882, 65,882, 84,845, 161,842,
		193,827, 239,827, 250,784, 274,766, 274,571, 249,544, 252,502,
		274,476,
	],
	"smith": [
		370,343, 388,334, 468,332, 511,334, 516,368, 1020,368, 1024,325,
		1119,325, 1154,335, 1198,330, 1198,401, 1218,446, 1353,446,
		1358,504, 1367,544, 1423,546, 1423,645, 1374,650, 1359,677,
		1371,759, 1377,776, 1353,798, 1349,884, 982,884, 974,851,
		909,851, 908,918, 627,918, 626,851, 555,851, 552,884,
		233,884, 237,795, 222,773, 184,764, 179,657, 164,607,
		165,584, 173,540, 174,471, 170,447, 256,447, 270,424,
		302,428, 346,427, 368,402,
	],
	"grotto": [
		62,241, 79,208, 85,190, 120,177, 161,170, 215,151, 274,142,
		310,130, 350,130, 367,155, 410,159, 433,173, 431,189, 461,202,
		466,212, 445,226, 397,252, 383,272, 397,304, 434,321, 466,354,
		509,360, 540,386, 587,394, 610,417, 637,426, 653,453, 719,445,
		779,469, 830,469, 861,454, 870,441, 915,429, 946,405, 962,382,
		1012,372, 1048,346, 1094,333, 1122,309, 1122,286, 1098,266,
		1120,245, 1059,215, 1082,188, 1135,171, 1149,152, 1197,148,
		1237,160, 1283,142, 1331,139, 1369,179, 1411,199, 1462,217,
		1458,237, 1439,244, 1448,266, 1418,277, 1404,301, 1357,306,
		1315,311, 1269,323, 1245,337, 1220,359, 1222,378, 1269,398,
		1252,425, 1202,446, 1183,468, 1199,498, 1190,512, 1136,523,
		1093,546, 1088,578, 1123,599, 1129,616, 1071,632, 1017,639,
		972,636, 947,654, 950,687, 903,704, 872,712, 862,747,
		874,788, 858,807, 879,838, 861,875, 860,918, 887,951, 879,997,
		636,997, 634,950, 625,924, 647,888, 644,841, 617,816, 602,801,
		645,768, 641,724, 606,690, 558,676, 518,672, 476,651,
		456,638, 444,600, 389,582, 344,570, 311,546, 332,522, 374,495,
		366,462, 327,433, 308,411, 258,404, 248,387, 266,370, 245,348,
		260,319, 218,303, 150,297, 103,281, 89,260,
	],
	"grove": [
		105,232, 133,196, 112,183, 163,161, 199,155, 236,153, 279,144,
		347,170, 384,169, 413,200, 439,237, 419,268, 403,298, 441,336,
		436,366, 467,393, 511,414, 594,426, 646,420, 686,415, 727,399,
		794,391, 835,407, 889,426, 944,397, 988,388, 1032,372, 1082,361,
		1126,343, 1090,287, 1082,249, 1111,215, 1133,191, 1205,161,
		1286,152, 1374,176, 1416,203, 1430,249, 1404,294, 1339,361,
		1274,406, 1310,440, 1294,489, 1248,511, 1194,562, 1233,615,
		1193,650, 1298,687, 1230,710, 1179,732, 1154,765, 1104,745,
		1085,780, 1046,754, 1000,811, 928,840, 876,866, 846,911,
		866,997, 666,997, 647,942, 664,899, 608,844, 544,827,
		495,781, 449,776, 434,741, 388,769, 342,689, 303,740, 251,686,
		291,653, 357,636, 347,579, 307,550, 323,513, 232,482, 205,446,
		243,412, 153,387, 167,351, 117,318, 100,276,
	],
}

var _id := ""
var _floor: Outline
var _map: Texture2D
var _elapsed := 0.0
var _frame := 0


func setup(id: String) -> void:
	if not POINTS.has(id):
		push_error("未知内景 %s" % id)
		return
	_id = id
	_floor = Outline.new(FLOORS[id])
	var path := "res://art/alcove/%s.png" % id
	_map = load(path) if id!="arena" or ResourceLoader.exists(path) else null
	_elapsed = 0.0
	_frame = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func spawn_position() -> Vector2:
	return Vector2(768, 736)


func points() -> Dictionary:
	return POINTS[_id].duplicate()


func can_walk(at: Vector2) -> bool:
	# 场馆按地板像素采样，避免亚像素射线恰过远端折角时在通道中央误判。
	if _id=="arena": at=at.round()
	return _floor != null and _floor.contains(at)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	# 和海铃镇一样只在动画帧变化时重画。各处粒子不使用战斗共享的随机数。
	_elapsed += delta
	var tick := floori(_elapsed * 12.0)
	if tick != _frame:
		_frame = tick
		queue_redraw()


func _draw() -> void:
	if _id=="arena":
		if _map: draw_texture_rect(_map,Rect2(0,0,1536,1024),false)
		else: Hall.layout(self,_floor.points)
		return
	if _map == null:
		return
	draw_texture(_map, Vector2.ZERO)
	match _id:
		"station": _station()
		"lab": _lab()
		"smith": _smith()
		"grotto": _grotto()
		"grove": _grove()


func _glint(center: Vector2, delay: int, color: Color) -> void:
	var phase := (_frame + delay) % 47
	if phase >= 16:
		return
	var size := 8 - absi(8 - phase)
	color.a *= size * 0.12
	draw_rect(Rect2(center - Vector2(size, 0), Vector2(2 * size, 2)), color)
	if size >= 5:
		draw_rect(Rect2(center - Vector2(0, 3), Vector2(2, 8)), color)


func _station() -> void:
	# 钟表的时、分针已在底图上，朱红秒针逐秒跳动。
	var pivot := Vector2(768, 94)
	var hand := Vector2.UP.rotated(floorf(_elapsed) * TAU / 60.0)
	for i in range(-9, 44, 2):
		draw_rect(Rect2((pivot + hand * i).round(), Vector2(2, 2)), Color("b9462e"))
	draw_rect(Rect2(pivot - Vector2(2, 2), Vector2(6, 6)), Color("80412b"))
	draw_rect(Rect2(pivot, Vector2(2, 2)), Color("fff4a8"))
	for pos: Vector2 in [Vector2(818,228), Vector2(909,243), Vector2(988,237), Vector2(1146,223)]:
		_glint(pos, int(pos.x), Color.WHITE)
	_glint(Vector2(880, 299), 14, Color("fff8b0"))
	# 两边花盆飘落的花瓣在到达地面前消隐。
	for i in 8:
		var age := (_frame + i * 11) % 89
		if age >= 57:
			continue
		var x := (494 if i % 2 else 1032) + 24 * sin(i * 1.9 + age * 0.13) + age
		var p := Vector2(roundf(x), 324 + age * 2 + i * 3)
		var tint := Color("ff87a3")
		tint.a = clampf((57 - age) / 12.0, 0, 1)
		draw_rect(Rect2(p, Vector2(5, 2)), tint)
		draw_rect(Rect2(p + Vector2(2, -1), Vector2(2, 4)), tint.lightened(0.4))


func _lab() -> void:
	# 四段玻璃各自蓄水，气泡不穿过罐口黄铜接缝。
	for tank: Rect2 in [Rect2(85,163,73,133), Rect2(65,390,96,101),
			Rect2(66,568,91,63), Rect2(65,703,95,73)]:
		for i in 5:
			var height := int(tank.size.y)
			var rise := (_frame * (1 + i % 2) + i * 23 + int(tank.position.y)) % height
			var x := (i * 23 + 17) % int(tank.size.x) + sin(rise * 0.12 + i) * 3
			var p := tank.position + Vector2(roundf(x), height - rise)
			var size := 3 + i % 3
			draw_rect(Rect2(p, Vector2.ONE * size), Color("a7ffff9c"), false, 1)
			draw_rect(Rect2(p, Vector2(2, 2)), Color("ffffffeb"))
	_glint(Vector2(747,87), 6, Color("c4ffff"))
	_glint(Vector2(833,70), 19, Color("e5ffff"))
	_glint(Vector2(862,221), 36, Color("fff7b3"))
	for i in 20:
		var age := (_frame + 13 * i) % 103
		var pos := Vector2((379 if i % 2 else 1092) + (i * 31 % 96) - age, 230 + 2 * age)
		draw_rect(Rect2(pos, Vector2(2, 2)), Color(1, 1, 0.88, sin(age * PI / 103.0)))


func _smith() -> void:
	# 火星只在炉膛内上升，淬火桶内的水纹向外扩散。
	for i in 24:
		var age := (_frame + 11 * i) % 27
		var p := Vector2(157 + (i * 37) % 92 + roundf(5 * sin(age * 0.5 + i)), 271 - age * 3)
		var color := Color("fffbb6").lerp(Color("ff6230"), age / 27.0)
		color.a = clampf((27 - age) / 10.0, 0, 1)
		draw_rect(Rect2(p, Vector2(2 + i % 2, 2 + i % 4)), color)
	var r := _frame % 21
	draw_arc(Vector2(319,357), 1, 0, TAU, 18, Color(0.8, 1, 1, 0.5))
	for i in 32:
		var p := Vector2(319,357) + Vector2.from_angle(i * TAU / 32.0) * Vector2(1, 0.34) * r
		draw_rect(Rect2(p.round(), Vector2(2, 1)), Color(0.7, 1, 1, 0.85 - r * 0.04))
	_glint(Vector2(246,346), 13, Color("ffffdf"))
	_glint(Vector2(1263,199), 25, Color("bfffff"))
	_glint(Vector2(1337,252), 45, Color("bfffff"))


func _grotto() -> void:
	# 两段瀑布各自落在对应水面，前景泡沫随后向两侧散开。
	for i in 24:
		var upper := i < 8
		var fall := 78 if upper else 179
		var x := (754 + i * 5) if upper else (736 + (i - 8) * 4)
		var y := (43 if upper else 141) + (i * 43 + _frame * (9 + i % 4)) % fall
		draw_rect(Rect2(x, y, 2, 5 + i % 9), Color("ddffffb4"))
	for i in 16:
		var age := (_frame + i * 3) % 19
		var crest := 722 + (i * 13) % 87 + (age if i % 2 else -age)
		var y := 327 + (i * 7) % 13 + roundi(age * 0.9)
		draw_rect(Rect2(crest, y, age + 2, 2), Color(0.72, 1, 1, 0.93 - age * 0.05))
	for pos: Vector2 in [Vector2(438,137), Vector2(500,252), Vector2(228,477),
			Vector2(292,663), Vector2(455,746), Vector2(683,391), Vector2(778,407),
			Vector2(868,384), Vector2(1012,254), Vector2(1208,108), Vector2(1337,491),
			Vector2(1263,675), Vector2(1006,731)]:
		_glint(pos, int(pos.x), Color("e8ffff"))


func _grove() -> void:
	_glint(Vector2(775,359), 3, Color("eaffff"))
	_glint(Vector2(733,339), 26, Color("eaffff"))
	for pos: Vector2 in [Vector2(494,142), Vector2(527,185), Vector2(777,109),
			Vector2(949,193), Vector2(1018,144)]:
		var light := 0.5 + 0.5 * sin(_frame * 0.12 + pos.x)
		draw_circle(pos, 23, Color(1, 0.64, 0.22, 0.12 * light))
		draw_circle(pos, 14, Color(1, 0.98, 0.76, 0.36 * light))
	for i in 54:
		var age := (_frame + i * 67) % 126
		var p := Vector2(120 + i * 211 % 1286, 242 + i * 103 % 604)
		p += Vector2(age * 0.32 + 10 * sin(i + age * 0.08), -age * 0.7)
		var alpha := sin(age * PI / 126.0)
		draw_rect(Rect2(p.round() - Vector2(2,2), Vector2(6,6)), Color(1, 0.85, 0.33, alpha * 0.22))
		draw_rect(Rect2(p.round(), Vector2(2,2)), Color(1, 1, 0.79, alpha))
