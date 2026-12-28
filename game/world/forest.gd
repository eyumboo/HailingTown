extends "res://world/wilderness.gd"
## 海岸森林。花丛只留一条入口，首胜后撤去木桩和拦绳。

const MAP_PATH := "res://world/forest.png"
const RANGER_PATH := "res://art/ranger.png"
const NESTS := {
	"oat":Vector2(455,300), "reed":Vector2(744,677), "lamp":Vector2(1014,307),
	"ex11":Vector2(724,242), "ex18":Vector2(262,656), "ex26":Vector2(912,615),
	"ex38":Vector2(1096,711), "ex42":Vector2(239,336), "ex04":Vector2(615,207),
	"ex30":Vector2(502,695), "ex13":Vector2(390,735), "ex12":Vector2(112,313),
	"ex15":Vector2(341,204), "ex32":Vector2(137,638), "ex41":Vector2(578,595),
}
const FLOWER_PATH := Rect2(1188, 381, 348, 151)
const BOOTS := Vector2(11, 6)
var garden_open := false
var _ranger: Texture2D
var _person := Sprite2D.new()


func _init() -> void:
	_setup(MAP_PATH, NESTS)
	add_child(_person)
	# 松树按树根落地，允许从树冠下通过；南端沿崖顶收边。
	_ground = Outline.new([
		9,437, 57,419, 87,406, 64,388, 58,362, 79,344, 78,322,
		48,313, 60,272, 112,262, 139,249, 159,260, 196,255, 230,269,
		261,264, 252,233, 288,197, 277,175, 310,150, 365,152, 396,161,
		433,196, 466,208, 481,186, 477,158, 517,183, 550,198, 576,184,
		642,173, 695,182, 756,160, 746,127, 701,107, 751,69, 778,64,
		801,80, 837,77, 843,96, 821,122, 858,151, 884,158, 917,184,
		945,195, 971,175, 999,162, 1026,188, 1050,205, 1091,189, 1142,174,
		1187,186, 1207,208, 1250,206, 1244,259, 1221,276, 1146,274, 1132,306,
		1117,340, 1155,355, 1170,386, 1145,403, 1161,423, 1198,443, 1250,434,
		1304,437, 1349,427, 1390,407, 1438,425, 1488,410, 1526,431,
		1526,488, 1485,491, 1429,504, 1382,510, 1313,527, 1278,506, 1212,502,
		1172,523, 1166,547, 1143,571, 1151,598, 1185,609, 1238,619, 1269,601,
		1308,601, 1344,612, 1327,642, 1284,655, 1270,690, 1224,700, 1197,729,
		1243,755, 1271,776, 1234,801, 1196,797, 1150,816, 1126,787,
		1090,781, 1072,796, 1012,779, 989,756, 933,798, 902,820, 860,817,
		812,837, 778,821, 711,833, 661,818, 626,805, 590,795, 566,767,
		534,766, 485,776, 427,794, 397,781, 368,787, 365,738, 328,726,
		298,739, 318,770, 275,785, 241,772, 213,759, 194,735, 173,778,
		127,777, 105,749, 75,747, 75,713, 45,692, 63,641, 106,593, 84,548,
		46,532, 40,497, 9,489,
	])
	for rock in [
		[248,268, 263,237, 288,227, 311,239, 315,253, 341,256, 350,276, 322,282, 286,277],
		[536,211, 555,202, 576,200, 602,209, 601,224, 564,229, 545,223],
		[591,260, 603,248, 615,249, 631,260, 618,268, 599,266],
		[409,358, 422,347, 440,349, 449,363, 431,367],
		[968,261, 992,247, 1008,253, 1016,263, 990,268],
		[1011,273, 1028,262, 1046,270, 1035,278],
		[1090,303, 1097,281, 1115,270, 1138,279, 1142,300, 1120,321, 1099,316],
		[913,221, 925,204, 951,196, 976,200, 989,219, 965,234, 937,230],
		[251,539, 264,528, 279,530, 287,545, 270,546],
		[292,581, 308,565, 328,564, 352,584, 334,595, 310,588],
		[685,528, 700,518, 714,519, 726,530, 705,534],
		[707,752, 728,735, 748,734, 765,744, 758,758, 718,762],
		[722,814, 749,797, 765,798, 779,811, 762,822, 737,821],
		[1159,605, 1162,592, 1190,575, 1234,568, 1266,583, 1256,604, 1213,617],
	]:
		_blocks.append(Outline.new(rock))


func _ready() -> void:
	super()
	_ranger = load(RANGER_PATH)
	_person.texture = _ranger
	_person.centered = false
	_person.scale = Vector2.ONE * (55.0 / _ranger.get_height())
	_person.position = Route.TRAINER - Vector2(roundf(_ranger.get_width() * _person.scale.x / 2), 55)


func advance(delta: float, feet: Vector2, allow_encounter: bool) -> String:
	# 经过披风后方时让青岚遮住玩家腿部，在她前方时仍由玩家遮挡青岚。
	_person.z_index = 1 if feet.y < Route.TRAINER.y else 0
	return super(delta, feet, allow_encounter)


func set_garden_open(won: bool) -> void:
	garden_open = won
	queue_redraw()


func spawn_position() -> Vector2:
	return Route.FOREST_WEST


func can_walk(point: Vector2) -> bool:
	if not garden_open and FLOWER_PATH.has_point(point):
		return false
	if ((point - Route.TRAINER) / BOOTS).length_squared() <= 1.0:
		return false
	return super(point)


func area_at(at: Vector2) -> String:
	if FLOWER_PATH.has_point(at): return "听潮花径"
	if at.distance_to(Route.TRAINER) < 145: return "巡林空地"
	var habitat := _habitat_at(at)
	if not habitat.is_empty(): return habitat
	if at.y > 615: return "海风林缘"
	if at.y < 395: return "松影幽径"
	return "海岸森林"


func _draw_habitat() -> void:
	for i in 22:
		var p := Vector2(fposmod(i * 239 + _clock * 14, 1536), 175 + i * 79 % 540 + sin(_clock * 1.2 + i) * 9)
		draw_rect(Rect2(p.round(), Vector2(3, 2)), Color("fff8afaa"))
	for i in 13:
		var wave := Vector2(103 + i * 107, 948 + i * 67 % 70)
		_glint(wave, 2, Color(1, 1, 0.84, maxf(0.0, sin(_clock * 2 + i * 1.5)) * 0.7))
	if garden_open:
		for i in 14:
			var t := _clock * 0.36 + i * 2.8
			var petal := Vector2(1194 + fposmod(i * 83 + t * 40, 313), 402 + fposmod(t * 42, 127))
			petal.x += sin(t * 5) * 12
			var ink := Color("ffafc4") if i % 2 else Color("fff1d6")
			draw_rect(Rect2(petal.round(), Vector2(4, 2)), ink)
			draw_rect(Rect2(petal.round() + Vector2(2, -1), Vector2(2, 1)), ink)
	else:
		_draw_fence()
	_shadow(Route.TRAINER, 14.0)


func _draw_fence() -> void:
	# 绳结和木桩压住花径最窄的一段。末端扎进两侧花丛，不在林间铺一堵墙。
	var x := FLOWER_PATH.position.x + 6
	for y in [442, 478, 514]:
		var p := Vector2(x, y)
		if y < 514:
			# 带一点垂度的双股拦绳，红色系带随风轻摆。
			for k in 12:
				var strand := p + Vector2(roundf(sin(k * PI / 12) * 3), k * 3 - 8)
				draw_rect(Rect2(strand - Vector2(2, 0), Vector2(5, 4)), Color("6b3e30"))
				draw_rect(Rect2(strand - Vector2(1, 0), Vector2(3, 3)), Color("ffd376" if k % 2 else "c0844f"))
			for k in 5:
				var tip := p + Vector2(3 + 2 * k, 6 + roundf(sin(4 * _clock - k * 0.6)))
				draw_rect(Rect2(tip, Vector2(2, 7 - k)), Color("b73b32"))
				draw_rect(Rect2(tip, Vector2(2, 2)), Color("ffab65"))
		_shadow(p, 9.0)
		draw_rect(Rect2(p - Vector2(6, 18), Vector2(12, 20)), Color("513338"))
		draw_rect(Rect2(p - Vector2(5, 16), Vector2(9, 16)), Color("965334"))
		draw_rect(Rect2(p - Vector2(4, 16), Vector2(3, 15)), Color("d59044"))
		draw_rect(Rect2(p - Vector2(5, 20), Vector2(10, 6)), Color("563a34"))
		draw_rect(Rect2(p - Vector2(4, 19), Vector2(8, 4)), Color("fed797"))
		draw_rect(Rect2(p - Vector2(2, 18), Vector2(4, 2)), Color("bd7046"))
		draw_rect(Rect2(p - Vector2(6, 10), Vector2(12, 4)), Color("246561"))
		draw_rect(Rect2(p - Vector2(5, 10), Vector2(6, 2)), Color("66b58e"))
