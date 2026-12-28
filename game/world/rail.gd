extends "res://world/wilderness.gd"
## 高架铁路。检修步道和枕木齐平，南北护栏内的整个桥面均可探索。

const MAP_PATH := "res://world/rail.png"
const WILD_LEVEL := 9
const SITES := {
	"west":Vector2(88,512), "east":Vector2(1448,512),
	"cache":Vector2(172,248), "rival":Vector2(682,648), "switch":Vector2(934,368),
}
var sites: Dictionary = SITES.duplicate()
const NESTS := {
	"ex16":Vector2(505,203), "ex28":Vector2(246,706), "ex49":Vector2(1035,204),
	"ex17":Vector2(708,290), "ex46":Vector2(1388,345),
	"ex05":Vector2(1220,695), "ex29":Vector2(873,702), "ex47":Vector2(1060,706),
	"ex37":Vector2(1252,198), "ex02":Vector2(350,291), "ex50":Vector2(468,711),
}
const LIGHTS := [
	Vector2(182,33), Vector2(237,77), Vector2(304,106), Vector2(485,27),
	Vector2(531,108), Vector2(584,61), Vector2(722,111), Vector2(822,12),
	Vector2(911,50), Vector2(988,104), Vector2(1085,54), Vector2(1189,94),
	Vector2(1294,18), Vector2(1376,60), Vector2(1486,109),
	Vector2(67,978), Vector2(171,900), Vector2(258,883), Vector2(273,927),
	Vector2(354,971), Vector2(611,943), Vector2(693,896), Vector2(734,988),
	Vector2(836,926), Vector2(918,987), Vector2(1139,960), Vector2(1285,881),
	Vector2(1357,907), Vector2(1421,957),
]


func _init() -> void:
	_setup(MAP_PATH,NESTS)
	# 护栏、左上绞盘和下方两组机柜沿外缘收边，线缆与悬臂下可以穿行。
	_ground = Outline.new([
		8,164, 38,164, 38,176, 20,185, 18,215, 37,219, 39,205, 48,211,
		176,211, 183,205, 231,205, 247,197, 245,164, 403,164, 403,197,
		453,197, 453,164, 806,164, 806,197, 858,197, 858,164,
		1286,164, 1286,196, 1337,196, 1337,164, 1528,164,
		1528,670, 1498,667, 1468,671, 1422,671, 1404,694, 1322,693, 1314,712,
		1314,765, 164,765, 164,727, 151,710, 125,707, 115,725, 108,724,
		108,704, 97,696, 83,693, 74,675, 34,674, 24,689, 23,715, 8,719,
	])
	_blocks.assign([
		# 信号柱、通风筒及道岔把手，取落在地面上的底脚。
		Outline.new([251,209, 257,204, 261,188, 279,188, 284,204, 288,212, 288,227, 251,227]),
		Outline.new([1396,206, 1403,201, 1405,187, 1422,187, 1424,202, 1431,209, 1431,227, 1396,227]),
		Outline.new([1133,181, 1142,172, 1160,172, 1168,182, 1166,195, 1152,201, 1137,196]),
		Outline.new([1184,194, 1191,185, 1208,184, 1217,192, 1217,205, 1202,213, 1186,207]),
		Outline.new([913,329, 927,326, 950,324, 955,334, 955,353, 913,353]),
	])


func spawn_position() -> Vector2:
	return Vector2(184,512)


func _wander(id: String) -> Vector2:
	var t := _route_clock(id)
	match id:
		# 跳鼠按枕木间距跨步。燕子在两道线杆之间掠过，避开左侧基座。
		"ex17":
			var phase := fmod(floorf(t/.95),4)+smoothstep(.08,.56,fmod(t,.95))
			return Vector2(32*(1-absf(phase-2)), -9+4*cos(phase*PI))
		"ex16": return Vector2(42*sin(t*1.05),15*sin(t*2.1))
		"ex46": return Vector2(17*sin(t*1.4),5*cos(t*1.4))
	return super(id)


func area_at(at: Vector2) -> String:
	if at.distance_squared_to(sites.switch)<80*80: return "扳道台"
	if at.distance_squared_to(sites.cache)<80*80: return "西绞盘"
	if at.distance_squared_to(sites.rival)<80*80: return "检修栈台"
	var label := _habitat_at(at)
	if label!="": return label
	if at.y<223 or at.y>732: return "迎风桥栏"
	if at.y<390: return "枕木道床"
	if at.y>626: return "货运栈台"
	return "高架铁路"


func _draw_habitat() -> void:
	_shimmer(LIGHTS)
	# 远处两盏信号灯慢慢明灭，铜线上偶尔掠过一段日光。
	for p: Vector2 in [Vector2(271,124),Vector2(1414,124)]:
		var intensity := .5+.5*cos(_clock*2.7)
		draw_circle(p,11,Color("ff8b40",.24*intensity))
		draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),Color("ffed94",intensity))
	for span: Vector2 in [Vector2(437,818),Vector2(841,1300)]:
		var t := fposmod(.19*_clock+span.x*.003,1.0)
		var x := lerpf(span.x,span.y,t)
		var y := 54+29*4*t*(1-t)
		_glint(Vector2(x,y),2,Color("fff5bd",.9*sin(PI*t)))
	# 枕木间的野花在阵风里扬起几片碎瓣，短程飘散，不盖住脚底提示。
	for anchor: Vector2 in [Vector2(109,222),Vector2(643,176),Vector2(1093,210),Vector2(1250,751)]:
		for j in 3:
			var t := fposmod(_clock*.3+j*.3+anchor.x*.01,1.0)
			var p := anchor+Vector2(t*68,8*sin(t*TAU+j)-18*t)
			draw_rect(Rect2(p.round(),Vector2(4,2)),Color("fffee2",sin(PI*t)))
	# 一点啄在枕木上敲四拍，停下听里面有没有回音。
	if activity("ex46")=="啄木":
		var age: float = _clock-_motion.ex46.rest_started
		var side := 1 if _facing_right.get("ex46",false) else -1
		if age<1.2:
			var t := fmod(age,.3)/.3
			var impact: Vector2 = positions.ex46+Vector2(15*side,-2)
			draw_set_transform(impact.round(),0,Vector2(1,.42))
			draw_arc(Vector2.ZERO,3+15*t,0,TAU,16,Color("ffefb8",1-t),2)
			draw_set_transform_matrix(Transform2D.IDENTITY)
