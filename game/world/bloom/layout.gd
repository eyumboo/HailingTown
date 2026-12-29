extends RefCounted
## 萤菌共生林。所有坐标都是画面中鞋底中心，无需再加角色半径。
## 机关只影响可交互结果，开合动画不改变路网。返回的路点不含起点，末点可直接落脚。
const SITES := [
	{"start":Vector2(636,580), "next":Vector2(638,169), "left":Vector2(198,310),
	 "right":Vector2(1059,306), "chest":Vector2(1029,511)},
	{"start":Vector2(636,580), "next":Vector2(636,170), "left":Vector2(263,355),
	 "right":Vector2(1002,353), "elite":Vector2(636,320), "chest":Vector2(238,527)},
	{"start":Vector2(619,580), "boss":Vector2(640,311), "net":Vector2(979,322),
	 "chest":Vector2(183,352)}
]
const STEP := 6
const GRID := Rect2i(0,0,214,121)
const ANGLES := [PI/12,PI/6,PI/4,PI/3,PI*5/12]
## 沿各层叶缘向内收一小步。林中井口由同一个凹多边形圈出，桥心向南伸入井内。
static var _floor := [
	PackedVector2Array([
		Vector2(604,153), Vector2(673,153), Vector2(689,198), Vector2(696,236), Vector2(730,252),
		Vector2(776,277), Vector2(803,305), Vector2(899,306), Vector2(948,295), Vector2(962,277),
		Vector2(946,255), Vector2(968,236), Vector2(1004,229), Vector2(1061,243), Vector2(1107,270),
		Vector2(1141,301), Vector2(1111,323), Vector2(1093,349), Vector2(1046,364), Vector2(1015,386),
		Vector2(1052,408), Vector2(1115,420), Vector2(1180,448), Vector2(1200,462), Vector2(1175,491),
		Vector2(1099,535), Vector2(1058,550), Vector2(992,546), Vector2(937,534), Vector2(915,519),
		Vector2(860,506), Vector2(802,465), Vector2(796,447), Vector2(826,428), Vector2(925,412),
		Vector2(941,394), Vector2(925,374), Vector2(890,363), Vector2(803,369), Vector2(724,393),
		Vector2(693,422), Vector2(697,445), Vector2(731,464), Vector2(712,488), Vector2(685,510),
		Vector2(685,534), Vector2(699,560), Vector2(696,600), Vector2(725,617), Vector2(541,617),
		Vector2(549,586), Vector2(539,553), Vector2(572,531), Vector2(569,506), Vector2(522,465),
		Vector2(553,433), Vector2(538,414), Vector2(466,384), Vector2(436,365), Vector2(384,354),
		Vector2(340,356), Vector2(306,372), Vector2(286,357), Vector2(255,378), Vector2(183,359),
		Vector2(125,330), Vector2(158,285), Vector2(214,255), Vector2(265,228), Vector2(314,254),
		Vector2(290,281), Vector2(318,301), Vector2(380,311), Vector2(433,299), Vector2(489,279),
		Vector2(512,260), Vector2(571,244), Vector2(593,226)]),
	PackedVector2Array([
		Vector2(614,163), Vector2(657,163), Vector2(683,237), Vector2(739,253), Vector2(830,229),
		Vector2(880,223), Vector2(934,231), Vector2(985,247), Vector2(1030,277), Vector2(1027,316),
		Vector2(1077,337), Vector2(1089,353), Vector2(1074,369), Vector2(1029,387), Vector2(999,416),
		Vector2(993,440), Vector2(945,466), Vector2(930,492), Vector2(888,517), Vector2(832,518),
		Vector2(735,545), Vector2(698,575), Vector2(707,593), Vector2(735,617), Vector2(538,617),
		Vector2(566,584), Vector2(556,561), Vector2(520,546), Vector2(454,534), Vector2(380,511),
		Vector2(326,521), Vector2(285,554), Vector2(261,563), Vector2(185,560), Vector2(169,532),
		Vector2(136,525), Vector2(144,506), Vector2(179,488), Vector2(252,479), Vector2(276,461),
		Vector2(239,427), Vector2(245,398), Vector2(215,381), Vector2(173,366), Vector2(165,352),
		Vector2(188,337), Vector2(246,324), Vector2(225,289), Vector2(260,259), Vector2(322,237),
		Vector2(391,223), Vector2(462,232), Vector2(522,252), Vector2(586,235)]),
	PackedVector2Array([
		Vector2(278,222), Vector2(337,215), Vector2(367,224), Vector2(392,246), Vector2(452,270),
		Vector2(543,283), Vector2(642,293), Vector2(775,279), Vector2(866,253), Vector2(920,235),
		Vector2(966,239), Vector2(1068,281), Vector2(999,321), Vector2(962,345), Vector2(952,369),
		Vector2(975,395), Vector2(1095,425), Vector2(1066,452), Vector2(960,479), Vector2(873,505),
		Vector2(789,511), Vector2(726,527), Vector2(692,552), Vector2(675,587), Vector2(679,603),
		Vector2(696,617), Vector2(537,617), Vector2(556,592), Vector2(528,554), Vector2(478,518),
		Vector2(395,509), Vector2(302,478), Vector2(161,451), Vector2(238,431), Vector2(274,410),
		Vector2(276,384), Vector2(249,368), Vector2(228,390), Vector2(202,399), Vector2(118,402),
		Vector2(72,374), Vector2(56,328), Vector2(111,291), Vector2(151,256), Vector2(191,251),
		Vector2(234,261), Vector2(269,276), Vector2(250,302), Vector2(274,335), Vector2(292,309),
		Vector2(306,271), Vector2(291,251), Vector2(258,228)])
]
static var _well := PackedVector2Array([
		Vector2(269,308), Vector2(273,289), Vector2(299,268), Vector2(345,246), Vector2(394,241),
		Vector2(447,249), Vector2(498,270), Vector2(492,297), Vector2(508,318), Vector2(550,341),
		Vector2(597,352), Vector2(640,368), Vector2(682,351), Vector2(722,342), Vector2(769,318),
		Vector2(778,295), Vector2(769,271), Vector2(801,255), Vector2(852,243), Vector2(902,243),
		Vector2(946,256), Vector2(986,281), Vector2(995,310), Vector2(994,325), Vector2(942,334),
		Vector2(909,349), Vector2(911,367), Vector2(961,386), Vector2(969,404), Vector2(962,424),
		Vector2(917,454), Vector2(871,476), Vector2(797,500), Vector2(684,521), Vector2(563,519),
		Vector2(457,502), Vector2(368,474), Vector2(291,437), Vector2(276,423), Vector2(274,395),
		Vector2(323,369), Vector2(335,352), Vector2(317,338), Vector2(270,324)])
static var _grids: Dictionary[int, AStarGrid2D] = {}


static func sites(room: int) -> Dictionary:
	return SITES[room].duplicate() if room>=0 and room<SITES.size() else {}


# 用半开区间做水平射线测试。穿过顶点时恰计一条边，避免连续移动中偶发的单帧误判。
static func _inside(p: Vector2, poly: PackedVector2Array) -> bool:
	var a := poly[-1]
	var inside := false
	for b in poly:
		if (a.y>p.y)!=(b.y>p.y):
			var dx := (b.x-a.x)*(p.y-a.y)-(p.x-a.x)*(b.y-a.y)
			if absf(dx)<=.008*(absf(b.y-a.y)+absf(b.x-a.x)): return true
			if (dx>0.)==(b.y>a.y): inside = not inside
		elif p.y==a.y and a.y==b.y and p.x>=minf(a.x,b.x) and p.x<=maxf(a.x,b.x):
			return true
		a=b
	return inside


static func walkable(room: int, p: Vector2) -> bool:
	if room<0 or room>=_floor.size() or not p.is_finite(): return false
	if not _inside(p,_floor[room]): return false
	return room!=1 or not _inside(p,_well)


static func slide(room: int, p: Vector2, delta: Vector2) -> Vector2:
	if not walkable(room,p) or not delta.is_finite() or delta.is_zero_approx(): return p
	var steps := ceili(minf(delta.length(),1600.)/2.)
	var d := delta.limit_length(1600.)/steps
	for i in steps:
		if walkable(room,p+d):
			p += d
			continue
		var before := p
		for a: float in ANGLES:
			var q := d.rotated(a)*cos(a)
			if walkable(room,p+q):
				p += q
				break
			q = d.rotated(-a)*cos(a)
			if walkable(room,p+q):
				p += q
				break
		if p.is_equal_approx(before): break
	return p


static func _grid(room: int) -> AStarGrid2D:
	if _grids.has(room): return _grids[room]
	var g := AStarGrid2D.new()
	g.region = GRID
	g.cell_size = Vector2.ONE*STEP
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	# 先收进半格，避免网格两端都能站、连线却穿过弯内侧的叶尖。
	var land := Geometry2D.offset_polygon(_floor[room],-3.2)[0]
	var pit := Geometry2D.offset_polygon(_well,3.2)[0] if room==1 else PackedVector2Array()
	for y in GRID.size.y:
		for x in GRID.size.x:
			var p := Vector2(x,y)*STEP
			if not Geometry2D.is_point_in_polygon(p,land) or (room==1 and Geometry2D.is_point_in_polygon(p,pit)):
				g.set_point_solid(Vector2i(x,y))
	_grids[room] = g
	return g


static func _crosses(a: Vector2, b: Vector2, polygon: PackedVector2Array) -> bool:
	# 路点之间给亚像素行走留 0.2 px 余量，不能只擦过凸起的叶尖。
	var ab := b-a
	var length2 := ab.length_squared()
	var tolerance := .2*sqrt(length2)
	for i in polygon.size():
		var v := polygon[i]-a
		var d := v.dot(ab)
		if (d>0. and d<length2 and absf(v.cross(ab)) < tolerance
				and v.length_squared()>.04 and polygon[i].distance_squared_to(b)>.04):
			return true
		var hit = Geometry2D.segment_intersects_segment(a,b,polygon[i-1],polygon[i])
		if hit != null and a.distance_squared_to(hit) > .04 and b.distance_squared_to(hit) > .04:
			return true
	return false


static func _line(room: int, a: Vector2, b: Vector2) -> bool:
	if not walkable(room,(a+b)*.5): return false
	return not _crosses(a,b,_floor[room]) and (room!=1 or not _crosses(a,b,_well))


# 先把误点引到最近的叶缘，再从边缘往干地上收一小步。不会绕道水域另一端。
static func _bank(room: int, p: Vector2) -> Vector2:
	var poly: PackedVector2Array = _well if room == 1 and _inside(p,_well) else _floor[room]
	var best := poly[0]
	for i in poly.size():
		var q := Geometry2D.get_closest_point_to_segment(p,poly[i-1],poly[i])
		if p.distance_squared_to(q) < p.distance_squared_to(best): best = q
	return best


static func _cell(g: AStarGrid2D, p: Vector2) -> Vector2i:
	# p 已在岸上或岸边，局部搜索足以覆盖最尖的叶尖。边界外留有装饰带。
	var at := Vector2i((p/STEP).round())
	if not g.is_point_solid(at): return at
	var best := Vector2i(-1,-1)
	var nearest := INF
	for y in range(at.y-4,at.y+5):
		for x in range(at.x-4,at.x+5):
			var cell := Vector2i(x,y)
			var d := p.distance_squared_to(Vector2(cell*STEP))
			if d < nearest and not g.is_point_solid(cell):
				nearest = d
				best = cell
	return best


static func path(room: int, from: Vector2, to: Vector2) -> PackedVector2Array:
	var route := PackedVector2Array()
	if not walkable(room,from) or not to.is_finite(): return route
	var direct := walkable(room,to)
	if direct and _line(room,from,to): return PackedVector2Array([to])
	var g := _grid(room)
	var goal := to if direct else _bank(room,to.clamp(Vector2.ZERO,Vector2(1280,720)))
	var end := _cell(g,goal)
	if not direct:
		var landing := Vector2(end*STEP)
		goal = goal.move_toward(landing,2.)
		if not walkable(room,goal): goal = landing
		if _line(room,from,goal): return PackedVector2Array([goal])
	var points := g.get_point_path(_cell(g,from),end)
	if points.is_empty(): return route
	points.append(goal)
	var anchor := from
	for i in points.size():
		if _line(room,anchor,points[i]): continue
		if i==0 or not _line(room,points[i-1],points[i]): return PackedVector2Array()
		anchor = points[i-1]
		route.append(anchor)
	route.append(goal)
	return route
