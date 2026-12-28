extends Node2D
## 脚底坐标与各区底图同尺度。只负责人物和头顶挑战状态，地图标识和交互由探索界面处理。
const POINTS := {"meadow": Vector2(596, 468), "shore": Vector2(756, 554)}
const TALK_DISTANCE := 93.0
const SHEET := "res://art/rivals/field.png"
const REGIONS := {
	"meadow": Rect2(36, 0, 588, 1024),
	"shore": Rect2(952, 3, 466, 1018),
}
const INK := Color("13394e")
const CREAM := Color("fff7db")
const MINT := Color("4be2c5")
const CITRUS := Color("ffad44")
static var _portraits: Dictionary[String, AtlasTexture] = {}
var _zone := ""
var _won := false
var _time := 0.0
var _art: AtlasTexture


static func point(zone: String) -> Vector2:
	return POINTS.get(zone, Vector2.ZERO)


static func nearby(zone: String, feet: Vector2) -> bool:
	return POINTS.has(zone) and feet.distance_squared_to(point(zone)) <= TALK_DISTANCE * TALK_DISTANCE


static func portrait(zone: String) -> AtlasTexture:
	if not REGIONS.has(zone): return null
	if not _portraits.has(zone):
		var art := AtlasTexture.new()
		art.atlas = load(SHEET)
		art.region = REGIONS[zone]
		art.filter_clip = true
		_portraits[zone] = art
	return _portraits[zone]


func setup(zone: String, won: bool) -> void:
	if zone != _zone: _time = 0.0
	_zone = zone
	_won = won
	position = point(zone)
	_art = portrait(zone)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = _art != null
	set_process(visible)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	var tick := floori(_time * 12)
	_time += delta
	if floori(_time * 12) != tick: queue_redraw()


func _draw() -> void:
	if _art == null: return
	draw_set_transform(Vector2.ZERO, 0, Vector2(14, 4))
	draw_circle(Vector2.ZERO, 1, Color("15243965"))
	draw_set_transform_matrix(Transform2D.IDENTITY)

	# 靴子固定在落脚点，上半身随呼吸平移一像素，分段在衣摆内叠接。
	var size := Vector2(roundf(56 * _art.get_width() / _art.get_height()), 56)
	var x := roundf(-size.x * 0.5)
	var breath := 1 if sin(_time * 2.8) < -0.27 else 0
	var src := _art.region
	var pitch := src.size.y / size.y
	draw_texture_rect_region(_art.atlas, Rect2(x,-19,size.x,19),
		Rect2(src.position.x,src.end.y-19*pitch,src.size.x,19*pitch))
	draw_texture_rect_region(_art.atlas, Rect2(x,-56+breath,size.x,38),
		Rect2(src.position.x,src.position.y,src.size.x,38*pitch))
	if _zone == "meadow":
		# 围巾旁卷起的草叶。
		for i in 2:
			var t := fposmod(_time * 0.49 + 0.5 * i, 1.0)
			var leaf := Vector2(-16 - 12 * t, -37 - sin(t * PI) * 6 + i * 3).round()
			var alpha := sin(t * PI)
			draw_rect(Rect2(leaf,Vector2(4,2)),Color(0.27,0.55,0.32,alpha))
			draw_rect(Rect2(leaf+Vector2(1,-1),Vector2(2,2)),Color(0.98,0.96,0.55,alpha))
	else:
		# 潜水镜和贝壳交替反光。
		var lens := fmod(_time, 4.0) < 2.0
		var flash := (Vector2(4,-50) if lens else Vector2(0,-35)) + Vector2(0,breath)
		var radius := roundi(3 * maxf(0,sin(_time * PI * 2)))
		if radius > 0:
			draw_rect(Rect2(flash-Vector2(radius,0),Vector2(2*radius+1,1)),Color.WHITE)
			draw_rect(Rect2(flash-Vector2(0,radius),Vector2(1,2*radius+1)),Color.WHITE)
	_challenge_mark()


func _challenge_mark() -> void:
	var y := -72 + roundi(1.5 * sin(_time * 3.4))
	var center := Vector2(0, y)
	draw_set_transform(center, PI / 4)
	draw_rect(Rect2(-8,-8,16,16),INK)
	draw_rect(Rect2(-7,-7,14,14),CREAM)
	draw_rect(Rect2(-6,-6,12,12),MINT if _won else CITRUS)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if _won:
		draw_polyline(PackedVector2Array([center + Vector2(-4,0),center + Vector2(-1,3),center + Vector2(4,-3)]),INK,2.5)
	else:
		draw_rect(Rect2(-1.5,y-5,3,6),INK)
		draw_rect(Rect2(-1.5,y+2,3,3),INK)
