extends SceneTree
## --headless --path game --script ../tests/world/test_town.gd
## 可选 -- --overlay 在 tests/world 输出通行范围核对图，不改底图。
## 资源已导入时可追加 -- --heroes，用主程序实际移动两名主角。

const Town := preload("res://world/town.gd")
const Explorer := preload("res://core/explorer.gd")
const WIDTH := Explorer.MAP_SIZE.x
const HEIGHT := Explorer.MAP_SIZE.y
const SIZE := WIDTH * HEIGHT
const STEPS := [1, -1, WIDTH, -WIDTH]
const ROUTES := {
	"西北凉亭": Vector2i(100, 315), "凉亭石阶": Vector2i(192, 332),
	"西街": Vector2i(362, 574), "西园台阶": Vector2i(171, 642),
	"树后": Vector2i(174, 502), "码头西端": Vector2i(37, 688),
	"站前": Vector2i(653, 321), "邮局门口": Vector2i(927, 346),
	"喷泉西": Vector2i(1170, 424), "喷泉北": Vector2i(1255, 362),
	"喷泉东": Vector2i(1341, 422), "喷泉南": Vector2i(1255, 476),
	"东街": Vector2i(1144, 568), "东花墙斜阶": Vector2i(1424, 595),
	"东侧长椅": Vector2i(1300, 670), "咖啡座台阶": Vector2i(750, 705),
	"海滨步道": Vector2i(870, 751), "栈桥入口": Vector2i(758, 815),
	"栈桥西端": Vector2i(665, 876), "栈桥转角": Vector2i(762, 900),
	"下滩台阶": Vector2i(1336, 756), "滩涂西": Vector2i(1242, 839),
	"滩涂东": Vector2i(1411, 868),
}
const BLOCKED := {
	"海上": Vector2(520, 928), "跨海铁路": Vector2(796, 80),
	"凉亭花坛": Vector2(144, 324), "西园树干": Vector2(98, 519),
	"西园石墙": Vector2(110, 620), "花店": Vector2(377, 322),
	"站台长椅": Vector2(530, 325), "邮筒": Vector2(977, 329),
	"东侧花坛": Vector2(1080, 434), "喷泉池": Vector2(1257, 438),
	"喷泉前长椅": Vector2(1261, 500), "东侧花墙": Vector2(1305, 584),
	"中央树干": Vector2(744, 609), "咖啡座围墙": Vector2(662, 709),
	"海堤": Vector2(856, 805), "码头木箱": Vector2(155, 717),
	"渔船": Vector2(218, 801), "栈桥左侧水面": Vector2(707, 837),
	"帆船": Vector2(890, 916), "栈桥西侧缆桩": Vector2(720, 868),
	"沙滩西侧崖壁": Vector2(1242, 772), "礁石": Vector2(1417, 802),
	"浪线外": Vector2(1311, 909), "地图外": Vector2(-2, 704),
}

var town := Town.new()
var raw := PackedByteArray()
var walk := PackedByteArray()
var previous := PackedInt32Array()
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(passed: bool, label: String) -> void:
	if not passed:
		failures += 1
		push_error(label)


func _run() -> void:
	var start := Time.get_ticks_msec()
	for outlines in [town._ground, town._obstacles, town._lamps]:
		for outline in outlines:
			_check(not Geometry2D.triangulate_polygon(outline.points).is_empty(),
				"多边形需检查交叉边 %s" % outline.points[0])
	_build_mask()
	var reached := _flood(_index(town.spawn_position()))
	print("Reachable feet positions: %d  elapsed: %d ms" % [reached, Time.get_ticks_msec() - start])
	_check(reached > 0, "起点无法站立")
	var spots: Array = town.landmarks()
	_check(spots.size() >= 5 and spots.size() <= 7, "观察点数量")
	for spot: Dictionary in spots:
		_check(walk[_index(spot.pos)] == 2, "观察点不可达 " + spot.title)
		_check(not spot.text.is_empty() and not town.area_at(spot.pos).is_empty(), "观察点缺文字")
	for label: String in ROUTES:
		_check(walk[_index(ROUTES[label])] == 2, "不可达 " + label)
	for label: String in BLOCKED:
		_check(not town.can_walk(BLOCKED[label]), "应阻挡 " + label)
	var isolated := walk.count(1)
	if isolated > 0:
		_check(false, "有 %d 个不可达的脚底坐标，起于 %s" % [isolated, _point(walk.find(1))])
	if "--overlay" in OS.get_cmdline_user_args():
		_overlay()
	if "--heroes" in OS.get_cmdline_user_args() and failures == 0:
		await _play_routes(spots)
	town.free()
	print("World: %d landmarks, %d route checks, %d blocked, %d failures" % [
		spots.size(), ROUTES.size(), BLOCKED.size(), failures])
	quit(1 if failures else 0)


func _index(point: Vector2) -> int:
	return int(point.y) * WIDTH + int(point.x)


func _point(index: int) -> Vector2i:
	return Vector2i(index % WIDTH, floori(float(index) / WIDTH))


func _build_mask() -> void:
	# 先逐像素询问地图，再以主程序的实际九点脚掌求可以站立的格点。
	raw.resize(SIZE)
	walk.resize(SIZE)
	var offsets := PackedInt32Array()
	for offset: Vector2 in Explorer.FOOTPRINT:
		offsets.append(_index(offset))
	for y in HEIGHT:
		for x in WIDTH:
			if town.can_walk(Vector2(x, y)):
				raw[y * WIDTH + x] = 1
	for index in SIZE:
		if raw[index] == 0:
			continue
		walk[index] = 1
		for off in offsets:
			if raw[index + off] == 0:
				walk[index] = 0
				break


func _flood(origin: int) -> int:
	if walk[origin] != 1:
		return 0
	previous.resize(SIZE)
	var queue := PackedInt32Array([origin])
	walk[origin] = 2
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		for step: int in STEPS:
			var next := current + step
			if walk[next] == 1:
				walk[next] = 2
				previous[next] = current
				queue.append(next)
	return queue.size()


func _play_routes(spots: Array) -> void:
	var explorer := Explorer.new()
	root.add_child(explorer)
	var start := _index(town.spawn_position())
	for hero in ["a1", "c2"]:
		explorer.start(hero)
		await process_frame
		_check(explorer.town._harbor.get_size() == Vector2(WIDTH, HEIGHT), "地图尺寸")
		_check(explorer.town.landmarks() == spots, "两名角色的观察点一致")
		var distance := 0
		for spot: Dictionary in spots:
			explorer.start(hero)
			_check(explorer.player.position == town.spawn_position(), "共同起点")
			var path := PackedInt32Array()
			var cursor := _index(spot.pos)
			while cursor != start:
				path.append(cursor)
				cursor = previous[cursor]
			path.reverse()
			for index in path:
				var target := Vector2(_point(index))
				var direction := target - explorer.player.position
				# 只驱动实际移动函数，沿途不直接设置角色位置。
				explorer._advance(direction, false, 1.0 / Explorer.WALK_SPEED)
				if explorer.player.position != target:
					_check(false, "%s 在去 %s 的路上受阻 %s" % [hero, spot.title, target])
					break
			distance += path.size()
			_check(explorer.player.position == spot.pos, "%s 未抵达 %s" % [hero, spot.title])
		print("%s: %d routes, %d pixel steps" % [hero, spots.size(), distance])
	# 单独检查前景层。西北凉亭的入口从第一盏灯后穿过。
	var world := explorer.town as Town
	var first_frame := world._frame
	explorer.player.position = Vector2(282, 383)
	_check(explorer._can_stand(explorer.player.position), "路灯后方应能通行")
	world._process(Town.FRAME_TIME)
	_check(world._lamp_fronts[0].visible, "角色经过灯后时应由灯罩遮挡")
	_check(world._frame > first_frame, "地景帧应推进")
	_check(not explorer._can_stand(Vector2(509, 465)), "灯座应挡路")
	explorer.player.position = Vector2(660, 380)
	world._process(Town.FRAME_TIME)
	_check(not world._lamp_fronts[0].visible, "走远后应隐藏灯罩前景")
	await process_frame
	explorer.free()


func _overlay() -> void:
	var debug := Image.new()
	_check(debug.load_png_from_buffer(FileAccess.get_file_as_bytes(Town.MAP_PATH)) == OK, "读取底图失败")
	for index in SIZE:
		if not raw[index]:
			continue
		var point := _point(index)
		var ink := Color(0, 0.74, 0.35, 0.34)
		if walk[index] == 0:
			ink = Color(0.10, 0.52, 0.95, 0.45)
		elif walk[index] == 1:
			ink = Color(1, 0.12, 0.26, 0.86)
		debug.set_pixelv(point, debug.get_pixelv(point).blend(ink))
	for spot: Dictionary in town.landmarks():
		debug.fill_rect(Rect2i(Vector2i(spot.pos) - Vector2i(3, 3), Vector2i(7, 7)), Color.MAGENTA)
	_check(debug.save_png("res://../tests/world/coverage.png") == OK, "写入核对图失败")
