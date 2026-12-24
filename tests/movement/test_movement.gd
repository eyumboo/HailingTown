extends SceneTree

## --headless --path game --script ../tests/movement/test_movement.gd
## 末尾追加 -- --town 可复核已导入的海铃镇和两张角色图。
const Explorer := preload("res://core/explorer.gd")
const SPAWN := Vector2(640, 384)
const DIRECTIONS := [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]
const ARROWS := [KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_UP]
const WASD := [KEY_S, KEY_A, KEY_D, KEY_W]


class TestTown extends Node2D:
	var wall := Rect2()

	func spawn_position() -> Vector2:
		return SPAWN

	func can_walk(point: Vector2) -> bool:
		return not wall.has_point(point)


class TestExplorer extends Explorer:
	var test_town := TestTown.new()
	var sheet_path: String

	func _make_town() -> Node2D:
		return test_town

	func _load_sheet(path: String) -> Texture2D:
		sheet_path = path
		var sheet := PlaceholderTexture2D.new()
		sheet.size = Vector2(192, 192)
		return sheet


var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _run() -> void:
	var scene := TestExplorer.new()
	root.add_child(scene)
	scene.start("a1")
	var body := scene.player.get_node("Body") as Sprite2D
	_check(scene.sheet_path == "res://art/a1.png", "A1 贴图")
	_check(scene.player.position == SPAWN and body.frame == 0, "脚底起点和朝南待机")
	_check(body.position == Vector2(-24, -46) and not body.centered, "脚底锚点")
	_check(body.hframes == 4 and body.vframes == 4, "图集规格")
	_check(scene.player.get_node("Shadow").get_index() < body.get_index(), "阴影在角色下方")
	_test_keys(scene, body)
	_test_motion(scene, body)
	_test_walls(scene, body)
	_test_bounds(scene)
	scene.free()
	if "--town" in OS.get_cmdline_user_args():
		_check(_test_town(), "正式场景复核须完成，两张角色图和地图须先导入")
	print("Movement: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _test_keys(scene: TestExplorer, body: Sprite2D) -> void:
	for keys: Array in [ARROWS, WASD]:
		for row in 4:
			scene.player.position = SPAWN
			_key(keys[row], true)
			scene._physics_process(0.05)
			_key(keys[row], false)
			var expected: Vector2 = SPAWN + DIRECTIONS[row] * 8.4
			_check(scene.player.position.distance_to(expected) < 0.01, "移动键 %s" % keys[row])
			_check(body.frame_coords == Vector2i(1, row), "行走朝向 %d" % row)
			scene._physics_process(0.05)
			_check(body.frame_coords == Vector2i(0, row), "松键后保持朝向并站立")

	scene.player.position = SPAWN
	_key(KEY_D, true)
	scene._physics_process(0.25)
	_check(scene.player.position == SPAWN + Vector2(42, 0), "默认速度为每秒 168 像素")
	_key(KEY_SHIFT, true)
	scene._physics_process(0.25)
	_check(scene.player.position == SPAWN + Vector2(84, 0), "Shift 不改变速度")
	scene.set_active(false)
	var paused := scene.player.position
	scene._physics_process(0.2)
	_check(scene.player.position == paused and body.frame_coords.x == 0, "暂停时按键无效")
	scene.set_active(true)
	scene._physics_process(0.1)
	_check(scene.player.position.x > paused.x, "恢复后可走")
	_key(KEY_D, false)
	_key(KEY_SHIFT, false)


func _test_motion(scene: TestExplorer, body: Sprite2D) -> void:
	for hz in [30, 60, 120]:
		scene.player.position = SPAWN
		scene._advance(Vector2.RIGHT, 0.5)
		var straight := scene.player.position.distance_to(SPAWN)
		scene.player.position = SPAWN
		for tick in int(hz * 0.5):
			scene._advance(Vector2(1, -1), 1.0 / hz)
		_check(absf(scene.player.position.distance_to(SPAWN) - straight) < 0.02, "斜向等速与分帧一致")
	scene._advance(Vector2.ZERO, 0.1)
	for column in [1, 2, 3, 0]:
		scene._advance(Vector2.DOWN, (7.0 if column == 1 else 11.0) / Explorer.MOVE_SPEED)
		_check(body.frame_coords == Vector2i(column, 0), "步态帧 %d" % column)


func _test_walls(scene: TestExplorer, body: Sprite2D) -> void:
	scene.test_town.wall = Rect2(SPAWN + Vector2(4, -2), Vector2.ONE)
	_check(not scene._can_stand(SPAWN), "脚边斜角采样")
	scene.test_town.wall = Rect2(660, 0, 1, 1024)
	var previous := Vector2.ZERO
	for hero in ["a1", "c2"]:
		scene.start(hero)
		_check(scene.sheet_path == "res://art/%s.png" % hero, "换角贴图 %s" % hero)
		_check(scene.player.position == SPAWN and scene.get_child_count() == 3, "重选回到同一起点且节点不重复")
		scene._advance(Vector2.RIGHT, 0.5)
		_check(scene.player.position == Vector2(653, 384), "跑动不穿一像素薄墙")
		scene._advance(Vector2.RIGHT, 0.25)
		_check(body.frame_coords == Vector2i(0, 2), "顶墙停步")
		scene._advance(Vector2(1, -1), 0.25)
		var pos := scene.player.position
		_check(pos.x < 654 and pos.y < 368 and body.frame_coords.y == 3, "沿墙滑动且朝向实际移动方向")
		if hero == "c2":
			_check(previous == pos, "两名主角在同一堵墙前的运动轨迹一致")
		previous = pos
	scene.test_town.wall = Rect2()


func _test_bounds(scene: TestExplorer) -> void:
	_check(scene.camera.is_current() and scene.camera.zoom == Vector2(2, 2), "启用两倍镜头")
	var half := scene.get_viewport_rect().size * 0.5 / scene.camera.zoom
	var size := Vector2(Explorer.MAP_SIZE)
	for corner: Vector2 in [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]:
		var outward := (corner - size / 2.0).sign()
		scene.player.position = corner - outward * 20.0
		scene._advance(outward, 0.4)
		var margin := (scene.player.position - corner).abs()
		_check(margin.x >= 6 and margin.x < 7 and margin.y >= 3 and margin.y < 4, "脚底不越界 %s" % corner)
		scene.camera.force_update_scroll()
		var center := scene.camera.get_screen_center_position()
		_check(center.distance_to(corner - outward * half) < 0.1, "镜头不越界 %s" % corner)


func _test_town() -> bool:
	for path in ["res://world/town.gd", "res://world/harbor.png", "res://art/a1.png", "res://art/c2.png"]:
		if not ResourceLoader.exists(path):
			push_error("缺少资源 %s" % path)
			return false
	var scene := Explorer.new()
	root.add_child(scene)
	var first_route: Array[Vector2] = []
	for hero in ["a1", "c2"]:
		scene.start(hero)
		var body := scene.player.get_node("Body") as Sprite2D
		_check(body.texture != null and body.texture.get_size() == Vector2(192, 192), "正式图集 %s" % hero)
		var origin := scene.player.position
		_check(scene._can_stand(origin), "海铃镇出生点可站立")
		var route: Array[Vector2] = [origin]
		for direction: Vector2 in DIRECTIONS:
			scene.player.position = origin
			scene._advance(direction, 0.25)
			route.append(scene.player.position)
			_check(scene._can_stand(scene.player.position), "海铃镇落脚点可站立")
		_check(route.any(func(p: Vector2) -> bool: return p != origin), "可走出出生点")
		if hero == "a1":
			first_route = route
		else:
			_check(route == first_route, "海铃镇两名主角的起点和四向移动一致")
	scene.free()
	return true
