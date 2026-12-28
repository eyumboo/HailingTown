extends Node2D
## 潮钟遗窟。图上以可站的交互落点定位，机关支架和守卫的实际脚底另算。
const Route := preload("res://world/route.gd")
const Outline := preload("res://world/town.gd").Outline
const Fixture := preload("res://world/vault_fixture.gd")
const MAP_PATH := "res://world/vault.png"
const POINTS := {
	"bell_a": Vector2(301, 200), "bell_b": Vector2(301, 808),
	"hidden": Vector2(812, 744), "elite": Vector2(638, 485), "boss": Vector2(1235, 533),
}
const BASE := {
	"bell_a": POINTS.bell_a - Vector2(0, 25), "bell_b": POINTS.bell_b - Vector2(0, 25),
	"hidden": POINTS.hidden + Vector2(31, 0), "elite": POINTS.elite + Vector2(41, 0),
	"boss": POINTS.boss - Vector2(0, 30),
}
const SEALS := {"bell_a": 798, "bell_b": 913}
const COLORS := {"bell_a": Color("45f7eb"), "bell_b": Color("ff9d4b")}
const TRAILS := {
	"bell_a": [Vector2(421, 459), Vector2(375, 410), Vector2(361, 361), Vector2(303, 317), Vector2(301, 216)],
	"bell_b": [Vector2(421, 511), Vector2(373, 558), Vector2(355, 612), Vector2(308, 659), Vector2(301, 737)],
}
const BRIDGE := Rect2(534, 465, 497, 40)
const STEPS := [
	Vector2(526, 672), Vector2(526, 708), Vector2(526, 744), Vector2(562, 744),
	Vector2(598, 744), Vector2(634, 744), Vector2(670, 744), Vector2(706, 744),
	Vector2(742, 744), Vector2(778, 744), Vector2(814, 744), Vector2(850, 744),
]
const GLINTS := [
	Vector2(127, 395), Vector2(458, 270), Vector2(608, 231), Vector2(973, 103),
	Vector2(724, 378), Vector2(834, 282), Vector2(935, 414), Vector2(475, 815),
	Vector2(642, 579), Vector2(734, 671), Vector2(729, 906), Vector2(932, 611),
	Vector2(1204, 779), Vector2(1357, 837), Vector2(1330, 180), Vector2(160, 641),
]
var ground_texture: Texture2D
var positions: Dictionary = {}
var hidden_for: Dictionary = {}
var vault_state: Dictionary = {}:
	set(value):
		vault_state = value
		_update_fixtures(spawn_position(), true)
		queue_redraw()
var _fixtures := {}
var _clock := 0.0
# 中央岔路、北弯、南弯及两处临水小台。三个圆台按各自的石沿外椭圆拼接。
var _hub := Outline.new([
	9,448, 49,449, 58,454, 270,454, 290,450, 300,435, 324,424,
	332,409, 329,390, 317,380, 294,368, 274,346, 265,322, 264,283,
	251,269, 340,251, 352,272, 348,305, 355,318, 380,329, 396,345,
	406,364, 454,368, 469,354, 469,328, 486,313, 561,313, 578,329,
	578,379, 566,395, 542,396, 534,405, 534,443, 548,457, 568,464,
	568,505, 536,520, 534,567, 547,580, 565,580, 578,592, 578,646,
	565,662, 486,662, 470,649, 470,617, 459,606, 414,606, 397,618,
	388,638, 359,654, 349,670, 349,701, 367,718, 278,740, 252,713,
	266,695, 266,668, 275,640, 294,609, 322,591, 331,576, 328,556,
	300,540, 285,526, 57,526, 48,532, 9,532,
])


func _ready() -> void:
	ground_texture = load(MAP_PATH)
	for id: String in POINTS:
		var prop := Fixture.new()
		prop.position = BASE[id]
		prop.kind = id
		prop.ink = COLORS.get(id, Color("ffdf83"))
		add_child(prop)
		_fixtures[id] = prop
	_update_fixtures(spawn_position(), true)


func spawn_position() -> Vector2:
	return Route.VAULT_WEST


func _both_bells() -> bool:
	return vault_state.get("bell_a", false) and vault_state.get("bell_b", false)


func _open() -> bool:
	return _both_bells() and vault_state.get("elite", false)


func landmarks() -> Array:
	var sites := []
	const TITLES := {"bell_a":"北潮钟", "bell_b":"南潮钟", "elite":"守门精英",
			"boss":"潮钟巨龟", "hidden":"石阶宝箱"}
	for key in TITLES:
		if key == "hidden" and not vault_state.get(key, false): continue
		var done: bool = vault_state.get(key, false)
		var tag := "已鸣" if done else "待鸣"
		if key == "elite": tag = "已胜" if done else "守桥"
		if key == "boss": tag = ("再战" if done else "可战") if _open() else "封印"
		if key == "hidden": tag = "已取"
		sites.append({"pos":POINTS[key], "title":TITLES[key], "tag":tag})
	return sites


func area_at(at: Vector2) -> String:
	if at.x > 992: return "潮钟祭坛"
	if at.x > 495 and at.y > 660: return "浮石暗道"
	if at.x > 560 and absf(at.y - 485) < 34: return "双印长桥"
	if at.y < 323: return "北钟台"
	if at.y > 667: return "南钟台"
	return "鸣钟岔口" if at.x > 270 else "潮钟遗窟"


func interaction(at: Vector2) -> String:
	for id: String in POINTS:
		if at.distance_squared_to(POINTS[id]) > 74.0 * 74.0: continue
		if id == "boss": return id if _open() else ""
		if id == "hidden" and not _both_bells(): return ""
		if not vault_state.get(id, false): return id
	return ""


# 小地图只提示长桥与祭坛，不提前显示浮石暗道。
func sealed_path(p: Vector2) -> bool:
	return BRIDGE.has_point(p) or _on_altar(p)


func _on_altar(p: Vector2) -> bool:
	return ((p - Vector2(1235, 482)) / Vector2(243, 239)).length_squared() <= 1


func can_walk(p: Vector2) -> bool:
	# 守卫和两道闸依次截住长桥。连同闸后区域一起封闭，避免读到旧落点后困在门里。
	if BRIDGE.has_point(p):
		if p.x >= BASE.elite.x - 16 and not vault_state.get("elite", false): return false
		for key in SEALS:
			if p.x >= SEALS[key] - 7 and not vault_state.get(key, false): return false
		return true
	if p.x > 990:
		if not _open() or not _on_altar(p): return false
		return ((p - BASE.boss) / Vector2(42, 14)).length_squared() > 1
	if p.x >= 506 and p.y >= 654 and _both_bells():
		# 浮石每块跨 36 像素，末端宝箱留出左侧和前后的站位。
		if Rect2(506, 654, 40, 110).has_point(p) or Rect2(506, 724, 362, 40).has_point(p):
			return not Rect2(BASE.hidden - Vector2(18, 8), Vector2(36, 16)).has_point(p)
	if p.x < 435:
		for id in ["bell_a", "bell_b"]:
			if Rect2(BASE[id] - Vector2(31, 9), Vector2(62, 18)).has_point(p): return false
		if ((p - Vector2(301, 180)) / Vector2(122, 106)).length_squared() <= 1: return true
		if ((p - Vector2(300, 804)) / Vector2(123, 115)).length_squared() <= 1: return true
	return _hub.contains(p)


func advance(delta: float, feet: Vector2, _allow_encounter: bool) -> String:
	_clock += delta
	_update_fixtures(feet, false)
	queue_redraw()
	return ""


func _update_fixtures(feet: Vector2, reset: bool) -> void:
	for id: String in _fixtures:
		var prop: Node2D = _fixtures[id]
		prop.z_index = 1 if feet.y < prop.position.y else 0
		prop.visible = id != "hidden" or _both_bells()
		prop.update_state(_clock, vault_state.get(id, false), feet.distance_to(POINTS[id]), reset)


func _draw() -> void:
	draw_texture_rect(ground_texture, Rect2(0, 0, 1536, 1024), false)
	for i in GLINTS.size():
		var shimmer := maxf(0, sin(_clock * 2.6 + i * 1.8))
		if shimmer > 0.15:
			var at: Vector2 = GLINTS[i] + Vector2(roundf(4 * sin(_clock + i)), 0)
			var w := roundf(shimmer * 6)
			draw_rect(Rect2(at.x - w, at.y, w * 2, 2), Color(0.8, 1, 1, 0.8 * shimmer))
			if shimmer > 0.87: draw_rect(Rect2(at.x - 1, at.y - 3, 2, 8), Color("fffcd2"))
	for key in SEALS:
		_draw_seal(key, SEALS[key], COLORS[key])
		if not vault_state.get(key, false):
			_draw_trail(TRAILS[key], COLORS[key])
	if _both_bells():
		_draw_steps()
	else:
		# 尚未涨起的浮石只在岸边留下两个扩散的水圈。
		for i in 2:
			var t := fmod(_clock * 0.55 + i * 0.5, 1.0)
			draw_set_transform(STEPS[0] + Vector2(0, 8), 0, Vector2(1, 0.38))
			draw_arc(Vector2.ZERO, 4 + t * 18, 0, TAU, 20, Color(0.77, 1, 1, 1 - t), 2)
		draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_trail(path: Array, tint: Color) -> void:
	# 近景看不到两个圆台。未鸣的钟会在岔口唤出一串同色水珠，沿可走的弯道带路。
	for i in 4:
		var t := fposmod(_clock * 1.6 - i * 0.14, 6.0)
		var j := floori(t)
		if j >= path.size() - 1: continue
		var p: Vector2 = path[j].lerp(path[j + 1], t - j).round()
		var radius := 3 if i == 0 else 2
		var half := Vector2.ONE * radius
		draw_rect(Rect2(p - half - Vector2.ONE, 2 * half + 2 * Vector2.ONE), Color("243760b8"))
		draw_rect(Rect2(p - half, 2 * half), tint)
		if i == 0: draw_rect(Rect2(p - Vector2.ONE, Vector2(2, 2)), Color.WHITE)


func _draw_steps() -> void:
	# 与岸边同色的釉砖。中心一串高光顺着折角向外跑，指向水面下藏着的宝箱。
	for i in STEPS.size():
		var p: Vector2 = STEPS[i]
		draw_rect(Rect2(p - Vector2(20, 20), Vector2(40, 44)), Color("183450"))
		draw_rect(Rect2(p - Vector2(19, 19), Vector2(38, 40)), Color("835641"))
		draw_rect(Rect2(p - Vector2(18, 18), Vector2(36, 36)), Color("f6c888"))
		draw_rect(Rect2(p - Vector2(16, 16), Vector2(32, 32)), Color("4c827f"))
		draw_rect(Rect2(p - Vector2(14, 14), Vector2(28, 28)), Color("a5d1be"))
		draw_rect(Rect2(p - Vector2(12, 12), Vector2(24, 3)), Color("c5efce"))
		var glow := fposmod(_clock * 4.0 - i, STEPS.size() + 3)
		var color := Color("fffbb6") if glow < 2 else Color("528582")
		draw_set_transform(p, PI / 4)
		draw_rect(Rect2(-5, -5, 10, 10), color)
		draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_seal(key: String, x: int, ink: Color) -> void:
	var opened: bool = vault_state.get(key, false)
	for y in [462, 508]:
		draw_rect(Rect2(x - 10, y - 13, 20, 18), Color("1f2748"))
		draw_rect(Rect2(x - 8, y - 12, 16, 14), Color("b78954"))
		draw_rect(Rect2(x - 6, y - 11, 12, 11), Color("394462"))
		draw_rect(Rect2(x - 4, y - 10, 8, 6), ink)
	if opened:
		for i in 3:
			var y := 471 + 11 * i
			draw_rect(Rect2(x - 3, y, 6, 4), Color("6c5949"))
			draw_rect(Rect2(x - 2, y, 4, 2), ink)
		return
	# 上下两根桥桩间的闸锁。方向和钟台相同，区分北、南无需仅靠颜色。
	draw_rect(Rect2(x - 7, 458, 14, 44), Color("1f2748"))
	draw_rect(Rect2(x - 5, 459, 10, 41), Color("8d6748"))
	draw_rect(Rect2(x - 2, 459, 4, 40), ink)
	for i in 4:
		var offset := int(fmod(_clock * 13 + i * 12, 44))
		draw_rect(Rect2(x - 6, 457 + offset, 12, 2), Color("fff1b4"))
	draw_set_transform(Vector2(x, 480), PI / 4)
	draw_rect(Rect2(-13, -13, 26, 26), Color("2a2941"))
	draw_rect(Rect2(-11, -11, 22, 22), Color("f2b86a"))
	draw_rect(Rect2(-9, -9, 18, 18), Color("213c56"))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var sign_y := -1 if key == "bell_a" else 1
	for i in 5:
		draw_rect(Rect2(x - 1 - i * 2, 479 + sign_y * (5 - i * 2), 2 + i * 4, 2), ink)
