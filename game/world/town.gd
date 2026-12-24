extends Node2D
## 海铃镇。坐标与 harbor.png 的原始像素一一对应，不随视口缩放。

const MAP_PATH := "res://world/harbor.png"
const FRAME_TIME := 1.0 / 12.0
# 避开船、桥墩和礁石，在开阔水面留几条稀疏的反光带。
const WATER := [
	Rect2i(432, 5, 188, 46), Rect2i(752, 5, 286, 18), Rect2i(1262, 6, 160, 47),
	Rect2i(464, 129, 67, 19), Rect2i(1052, 135, 36, 36), Rect2i(1140, 127, 59, 18),
	Rect2i(24, 807, 99, 13), Rect2i(187, 839, 30, 54), Rect2i(8, 936, 89, 80),
	Rect2i(267, 894, 268, 118), Rect2i(386, 870, 164, 31), Rect2i(418, 941, 141, 68),
	Rect2i(545, 961, 75, 55), Rect2i(658, 976, 81, 36), Rect2i(855, 967, 196, 48),
	Rect2i(967, 882, 109, 74), Rect2i(1080, 873, 141, 23), Rect2i(1055, 987, 297, 28),
	Rect2i(1265, 937, 88, 41),
]
const PETALS := [
	Vector2(89, 451), Vector2(172, 428), Vector2(206, 192),
	Vector2(500, 234), Vector2(709, 521), Vector2(754, 497),
	Vector2(792, 218), Vector2(1386, 307), Vector2(1449, 591),
]


class Outline:
	var points := PackedVector2Array()
	var bounds: Rect2

	# 相邻两个数是一对 x, y。沿岸线和设施的落地轮廓依次描点。
	func _init(xy: Array) -> void:
		assert(xy.size() >= 6 and xy.size() % 2 == 0)
		bounds = Rect2(xy[0], xy[1], 0, 0)
		for i in range(0, xy.size(), 2):
			var point := Vector2(xy[i], xy[i + 1])
			points.append(point)
			bounds = bounds.expand(point)
		bounds = bounds.grow(0.01)

	func contains(point: Vector2) -> bool:
		return bounds.has_point(point) and Geometry2D.is_point_in_polygon(point, points)


var _ground: Array[Outline] = []
var _obstacles: Array[Outline] = []
var _lamps: Array[Outline] = []
var _lamp_bases: Array[Outline] = []
var _lamp_fronts: Array[Polygon2D] = []
var _harbor: Texture2D
var _elapsed := 0.0
var _frame := 0


func _init() -> void:
	_trace_streets()
	_trace_terraces()
	_trace_waterfront()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_harbor = load(MAP_PATH)
	# 灯座占地，灯罩不挡路。直接用同一张地图的像素覆盖走在灯后的角色。
	for lamp in _lamps:
		var front := Polygon2D.new()
		front.texture = _harbor
		front.polygon = lamp.points
		front.uv = lamp.points
		front.z_index = 1
		front.visible = false
		add_child(front)
		_lamp_fronts.append(front)


func _process(delta: float) -> void:
	var actor := get_parent().get("player") as Node2D
	if actor != null:
		for i in _lamps.size():
			var box := _lamps[i].bounds.grow_individual(22, 4, 22, 0)
			_lamp_fronts[i].visible = box.has_point(actor.position)
	_elapsed += delta
	if _elapsed >= FRAME_TIME:
		_frame += int(_elapsed / FRAME_TIME)
		_elapsed = fmod(_elapsed, FRAME_TIME)
		queue_redraw()


func _draw() -> void:
	draw_texture(_harbor, Vector2.ZERO)
	_draw_sea()
	_draw_fountain()
	_draw_petals()


func _draw_sea() -> void:
	# 由动画帧决定闪光位置，不消耗游戏共享的随机数。
	for i in WATER.size():
		var water: Rect2i = WATER[i]
		for j in 3:
			var tick := _frame + i * 17 + j * 13
			var period := 31 + (i * 3 + j * 7) % 17
			var phase := tick % period
			if phase >= 16:
				continue
			var seed_value := floori(float(tick) / period) * 67 + i * 37 + j * 71
			var x := water.position.x + (seed_value * 23) % water.size.x + (phase >> 2)
			var y := water.position.y + (seed_value * 43) % water.size.y
			var strength := 8 - absi(phase - 8)
			var width := 1 + (strength >> 1)
			var light := Color(0.95, 1.0, 0.91, strength * 0.10)
			draw_rect(Rect2(x - width, y, width * 2 + 1, 1), light)
			if strength >= 6:
				draw_rect(Rect2(x, y - 1, 1, 3), light)
				draw_rect(Rect2(x + 4, y + 3, 3, 1), light * Color(1, 1, 1, 0.55))


func _draw_fountain() -> void:
	# 两级水沿底图已有的水柱落下。仅在落水瞬间亮起一圈小涟漪。
	var white := Color(0.90, 1.0, 1.0, 0.80)
	for i in 9:
		var upper := i >= 5
		var x := (1237 + (i - 5) * 12) if upper else (1220 + i * 18)
		var bend := roundi(pow((x - 1256) / 36.0, 2.0) * 9.0)
		var y := (397 if upper else 423) - bend
		var step := (_frame + i * 3) % 10
		var drop := 10 if upper else 15
		if step < 7:
			var dy := roundi(drop * step * step / 49.0)
			draw_rect(Rect2(x, y + dy, 1, 3), white)
		else:
			var radius := step - 6
			draw_rect(Rect2(x - radius, y + drop, radius * 2 + 1, 1), Color(0.76, 1, 1, 0.5))
			draw_rect(Rect2(x + radius, y + drop - 2, 1, 1), white)


func _draw_petals() -> void:
	for i in PETALS.size():
		var step := (_frame + i * 31) % (105 + i * 3)
		if step >= 61:
			continue
		var origin: Vector2 = PETALS[i]
		var x := origin.x + roundi(step * 0.56 + 8.0 * sin(step * 0.17))
		var y := origin.y + roundi(step * (2.35 if i == 4 or i == 5 else 2.0))
		var tint := Color("ffde57") if i != 3 and i != 6 and i != 7 else Color("ffa4a3")
		tint.a = minf(1.0, (61 - step) * 0.14)
		draw_rect(Rect2(x, y, 2 + (step >> 2) % 2, 2), tint)
		draw_rect(Rect2(x + 1, y - 1, 1, 1), Color(1, 1, 0.84, tint.a))


func spawn_position() -> Vector2:
	return Vector2(764, 444)


func can_walk(feet: Vector2) -> bool:
	# 只判断一个点。角色脚掌的宽度和沿途采样统一由 Explorer 处理。
	for surface in _ground:
		if surface.contains(feet):
			for obstacle in _obstacles:
				if obstacle.contains(feet):
					return false
			return true
	return false


func landmarks() -> Array:
	return [
		{"pos": Vector2(658, 338), "title": "潮汐站"},
		{"pos": Vector2(936, 356), "title": "海边邮局"},
		{"pos": Vector2(1256, 476), "title": "喷泉"},
		{"pos": Vector2(176, 556), "title": "树下长椅"},
		{"pos": Vector2(758, 662), "title": "露天咖啡座"},
		{"pos": Vector2(790, 956), "title": "木栈桥"},
		{"pos": Vector2(1342, 838), "title": "退潮沙滩"},
	]


func area_at(feet: Vector2) -> String:
	if feet.y >= 796 and feet.x < 900:
		return "木栈桥"
	if feet.y >= 716 and feet.x >= 1256:
		return "退潮沙滩"
	if feet.y >= 716:
		return "西码头" if feet.x < 340 else "海滨步道"
	if feet.x < 318:
		if feet.y < 362:
			return "海边凉亭"
		if feet.y >= 666:
			return "西码头"
		if feet.y >= 472:
			return "树荫小园"
	if feet.x >= 1152:
		return "喷泉花园" if feet.y < 550 else "东街"
	if feet.y >= 590 and feet.x > 446 and feet.x < 1075:
		return "露天咖啡座"
	if feet.y < 388:
		if feet.x >= 472 and feet.x < 850:
			return "潮汐站前"
		if feet.x >= 850 and feet.x < 1018:
			return "海边邮局"
		return "临街商铺"
	if feet.x < 446:
		return "西街"
	if feet.x >= 1075:
		return "东街"
	return "中央广场"


func _trace_streets() -> void:
	# 北侧各店的门阶、站前广场、东街、海堤，再从西街回到北侧。
	_ground.append(Outline.new([
		174,359, 231,359, 239,362, 259,360, 264,365, 333,365,
		336,354, 368,354, 372,362, 421,361, 427,365, 450,365,
		451,351, 464,346, 466,305, 482,305, 482,346, 475,356,
		482,360, 577,360, 586,354, 585,342, 606,345, 618,337,
		618,314, 699,314, 699,336, 710,345, 732,343, 737,358,
		837,359, 845,342, 857,341, 864,354, 900,355, 908,336,
		953,336, 961,350, 992,350, 1005,344, 1014,340, 1030,340,
		1034,353, 1047,360, 1080,360, 1081,346,
		1116,346, 1124,355, 1176,355, 1197,352, 1198,303, 1226,303,
		1239,320, 1247,354, 1272,357, 1307,355, 1311,361, 1341,358,
		1342,351, 1369,351, 1379,357, 1404,358, 1407,366, 1430,366,
		1432,357, 1465,357, 1465,365, 1439,373, 1408,383, 1390,400,
		1389,438, 1399,478, 1428,490, 1468,502, 1489,517, 1476,544,
		1462,568, 1444,602, 1427,650, 1444,654, 1430,670, 1402,684,
		1382,680, 1361,693, 1351,709, 1302,709, 1291,696, 1270,685,
		1259,700, 1221,701, 1202,717, 1193,727, 1160,749, 1160,783,
		1150,791, 1131,792, 1120,779, 1057,778, 975,778, 881,775,
		826,773, 819,795, 672,795, 660,769, 566,775, 481,775,
		411,779, 400,793, 377,792, 359,771, 359,745, 319,714,
		319,694, 301,690, 287,705, 270,705, 268,729, 211,731,
		184,737, 113,740, 67,744, 9,744, 9,677, 118,677,
		142,671, 212,663, 277,662, 306,654, 320,641, 329,622,
		329,529, 319,504, 307,472, 307,422, 297,410, 264,405,
		248,392, 213,389, 197,381, 182,378,
	]))

	# 两座弧形花圃和广场灯柱。
	_obstacles.append(Outline.new([
		378,482, 378,442, 388,417, 403,400, 428,391, 452,392,
		469,404, 472,424, 469,449, 433,465, 397,492, 385,494,
	]))
	_obstacles.append(Outline.new([
		1049,447, 1049,408, 1062,393, 1082,389, 1100,394,
		1115,411, 1118,433, 1117,478, 1103,481, 1072,460,
	]))
	_lamp(282, 418, 346)
	_lamp(509, 475, 399)
	_lamp(1018, 480, 400)
	_lamp(1377, 458, 384)

	# 喷泉环道。水池和前排座椅之间也能通行。
	_obstacles.append(Outline.new([
		1182,397, 1196,380, 1218,374, 1240,375, 1258,368, 1272,375,
		1294,375, 1316,385, 1327,400, 1320,409, 1308,407, 1298,395,
		1292,397, 1299,410, 1306,422, 1306,439, 1297,454, 1277,464,
		1254,467, 1230,463, 1213,454, 1205,440, 1205,420, 1214,407,
		1231,392, 1214,393, 1200,406, 1189,407,
	]))
	for x in [1184, 1331]:
		_obstacles.append(Outline.new([
			x-17,457, x-10,446, x+10,446, x+17,458,
			x+12,478, x+5,484, x-9,483, x-15,477,
		]))
	_obstacles.append(Outline.new([
		1203,491, 1213,479, 1229,480, 1237,488, 1285,488, 1293,479,
		1309,480, 1318,491, 1314,509, 1300,514, 1290,511,
		1287,518, 1234,518, 1232,511, 1212,513, 1204,507,
	]))


func _lamp(x: int, y: int, top: int) -> void:
	# 地面只占灯座底部，灯杆和灯罩仍在人物经过后方时遮挡。
	var base := Outline.new([
		x-3,y, x-5,y-2, x-5,y-6, x-2,y-9,
		x+2,y-9, x+5,y-6, x+5,y-2, x+3,y,
	])
	_obstacles.append(base)
	_lamp_bases.append(base)
	_lamps.append(Outline.new([
		x-7,y, x-8,y-10, x-4,y-16, x-3,top+31, x-8,top+26, x-10,top+12,
		x-3,top+4, x-2,top, x+2,top, x+3,top+4, x+10,top+12, x+8,top+26,
		x+3,top+31, x+4,y-16, x+8,y-10, x+7,y,
	]))


func blocked_lamp_center(feet: Vector2, footprint: Array) -> Vector2:
	for base in _lamp_bases:
		if not base.bounds.grow(7).has_point(feet):
			continue
		for offset: Vector2 in footprint:
			if base.contains(feet + offset):
				return base.bounds.get_center()
	return Vector2.INF


func _trace_terraces() -> void:
	# 西北凉亭。阶梯从街口向左上方弯折。
	_ground.append(Outline.new([
		174,365, 174,320, 168,303, 160,290, 147,288, 134,294, 118,308,
		114,320, 118,340, 89,340, 84,321, 75,310, 48,304, 35,293,
		42,285, 62,297, 84,301, 109,297, 128,287, 130,276, 143,271,
		149,240, 157,223, 180,234, 194,243, 192,275, 208,299,
		218,324, 218,366,
	]))
	# 西侧大树花坛、长椅和向南下行的台阶。
	_ground.append(Outline.new([
		154,680, 151,644, 137,607, 93,602, 76,590, 74,578,
		57,562, 37,558, 26,542, 36,511, 71,493, 147,483, 198,486,
		223,507, 250,516, 252,526, 232,542, 227,565, 195,571,
		178,581, 178,601, 195,638, 205,672,
	]))
	_obstacles.append(Outline.new([
		61,536, 66,517, 98,502, 94,481, 130,478, 122,501, 151,509, 165,525, 164,539,
		149,552, 154,573, 106,580, 102,559, 79,553,
	]))
	_obstacles.append(Outline.new([196,491, 203,478, 246,490, 241,514, 219,504]))

	# 中央街区的内凹部分是露台。南墙只在台阶处打开。
	_obstacles.append(Outline.new([
		418,659, 418,566, 426,539, 442,517, 462,500, 485,487,
		512,478, 542,474, 566,490, 592,492, 600,472, 616,472,
		622,495, 666,495, 669,512, 685,506, 703,484, 733,475,
		767,478, 793,492, 811,519, 830,521, 833,493, 903,492,
		936,468, 959,485, 980,475, 1000,480, 1009,495, 1032,498,
		1068,517, 1092,543, 1104,567, 1104,667, 1099,692, 1083,712,
		1058,725, 1036,729, 782,729, 782,684, 798,676, 828,678,
		831,653, 793,654, 786,640, 789,617, 778,611, 771,628,
		749,635, 729,630, 736,647, 727,656, 705,656, 694,649,
		679,656, 600,656, 592,662, 551,661, 553,674, 677,675,
		692,665, 706,666, 717,681, 717,729, 483,729, 458,722, 434,706, 421,685,
	]))

	# 东街的花墙和长椅。斜阶外侧贴树篱，内侧贴扶手。
	_obstacles.append(Outline.new([
		1187,624, 1187,577, 1192,557, 1206,549, 1263,551, 1304,547,
		1330,544, 1346,519, 1360,508, 1386,505, 1408,521, 1425,541,
		1414,566, 1389,607, 1381,646, 1362,644, 1351,628,
		1323,626, 1318,646, 1265,646, 1261,627, 1247,633,
		1240,652, 1228,658, 1202,654, 1191,643,
	]))


func _trace_waterfront() -> void:
	# 海滨步道的绳栏、码头上的箱子与缆桩。
	_lamp(96, 741, 660)
	_lamp(383, 790, 706)
	_lamp(1142, 791, 706)
	_obstacles.append(Outline.new([0,710, 32,700, 54,700, 58,718, 73,722, 73,744, 0,747]))
	_obstacles.append(Outline.new([120,708, 145,704, 148,692, 172,692, 180,730, 120,737]))
	_obstacles.append(Outline.new([204,694, 225,694, 230,722, 206,723]))
	_obstacles.append(Outline.new([241,677, 254,677, 259,732, 237,732]))

	# 木栈桥分别描出直桥、横向平台和南端，留出两处转弯。
	_ground.append(Outline.new([
		689,790, 778,790, 778,818, 785,818, 785,861, 782,871,
		798,887, 808,895, 806,923, 807,972, 770,972, 770,951,
		768,937, 768,910, 750,910, 750,926, 701,926, 692,911, 680,913,
		676,917, 640,916, 640,874, 648,868, 705,867, 709,855, 729,854,
		729,807, 689,807,
	]))
	for x in [680, 725, 786, 826]:
		_obstacles.append(Outline.new([x-7,780, x+7,780, x+7,816, x-7,816]))
	_obstacles.append(Outline.new([648,894, 663,887, 672,878, 689,879, 697,891, 692,902, 679,907, 668,917, 650,914]))
	_obstacles.append(Outline.new([710,855, 727,855, 727,873, 712,875]))
	_obstacles.append(Outline.new([641,850, 655,850, 655,894, 641,894]))
	_obstacles.append(Outline.new([779,851, 801,851, 803,885, 781,886]))

	# 沙滩从堤岸台阶下去。退潮线以内可自由走动，礁石与浪花之外为海面。
	_ground.append(Outline.new([
		1299,705, 1355,705, 1361,738, 1375,785, 1383,793,
		1388,814, 1409,824, 1440,815, 1449,834, 1474,850,
		1461,866, 1457,882, 1423,890, 1408,908, 1405,918,
		1371,912, 1344,890, 1325,881, 1299,877, 1273,864,
		1225,853, 1185,831, 1195,820, 1236,824, 1257,811,
		1269,796, 1292,793, 1310,785, 1306,748,
	]))
