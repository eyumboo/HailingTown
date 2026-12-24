extends Node2D

## 海铃镇探索。所有世界坐标都以角色脚底为准，角色选择只影响贴图。
const MAP_SIZE := Vector2i(1536, 1024)
const HERO_SHEETS := {"a1": "res://art/a1.png", "c2": "res://art/c2.png"}
const MOVE_SPEED := 168.0
const FRAME_DISTANCE := 11.0
const FOOTPRINT := [
	Vector2.ZERO, Vector2(-6, 0), Vector2(6, 0), Vector2(0, -3), Vector2(0, 3),
	Vector2(-4, -2), Vector2(4, -2), Vector2(-4, 2), Vector2(4, 2),
]
enum Facing { SOUTH, WEST, EAST, NORTH }

var town: Node2D
var home: Node2D
var coast: Node2D
var player: Node2D
var camera: Camera2D
var _sprite: Sprite2D
var _active := false
var _distance := 0.0


func start(hero_id: String) -> void:
	if not HERO_SHEETS.has(hero_id):
		push_error("无法识别主角 %s" % hero_id)
		return
	if town == null:
		town = _make_town()
		home = town
		add_child(town)
		_create_player()
		_create_camera()
	_sprite.texture = _load_sheet(HERO_SHEETS[hero_id])
	player.position = town.spawn_position()
	_sprite.frame_coords = Vector2i(0, Facing.SOUTH)
	_distance = 0.0
	_follow_player()
	camera.make_current()
	camera.force_update_scroll()
	set_active(true)


func visit(meadow: bool, at: Vector2, timers: Dictionary) -> void:
	if meadow and coast == null:
		coast = load("res://world/meadow.gd").new()
		coast.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(coast)
		move_child(coast,0)
	home.visible = not meadow
	if coast != null:
		coast.visible = meadow
		coast.hidden_for = timers
		coast.queue_redraw()
	town = coast if meadow else home
	player.position = at if _can_stand(at) else town.spawn_position()
	_stand()
	_follow_player()
	camera.force_update_scroll()


func set_active(active: bool) -> void:
	_active = active and player != null
	if not _active and _sprite != null:
		_stand()


func _make_town() -> Node2D:
	return load("res://world/town.gd").new()


func _load_sheet(path: String) -> Texture2D:
	return load(path)


func _create_player() -> void:
	player = Node2D.new()
	player.name = "Player"
	add_child(player)
	var shadow := Polygon2D.new()
	shadow.name = "Shadow"
	shadow.polygon = PackedVector2Array([
		Vector2(-10, -2), Vector2(-7, -2), Vector2(-7, -3), Vector2(-4, -3),
		Vector2(-4, -4), Vector2(4, -4), Vector2(4, -3), Vector2(7, -3),
		Vector2(7, -2), Vector2(10, -2), Vector2(10, 0), Vector2(7, 0),
		Vector2(7, 1), Vector2(4, 1), Vector2(4, 2), Vector2(-4, 2),
		Vector2(-4, 1), Vector2(-7, 1), Vector2(-7, 0), Vector2(-10, 0),
	])
	shadow.color = Color(0.07, 0.10, 0.19, 0.32)
	player.add_child(shadow)
	_sprite = Sprite2D.new()
	_sprite.name = "Body"
	_sprite.centered = false
	_sprite.position = Vector2(-24, -46)
	_sprite.hframes = 4
	_sprite.vframes = 4
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player.add_child(_sprite)


func _create_camera() -> void:
	camera = Camera2D.new()
	camera.name = "Camera"
	camera.zoom = Vector2(2, 2)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = MAP_SIZE.x
	camera.limit_bottom = MAP_SIZE.y
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)


func _follow_player() -> void:
	# 只对镜头取整，角色保留亚像素位移。
	camera.position = player.position.round()


func _physics_process(delta: float) -> void:
	if not _active:
		return
	var left := Input.is_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)
	var right := Input.is_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)
	var up := Input.is_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W)
	var down := Input.is_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)
	var direction := Vector2(int(right) - int(left), int(down) - int(up))
	_advance(direction, delta)


func _advance(direction: Vector2, delta: float) -> void:
	if direction.is_zero_approx():
		_stand()
		return
	var motion := direction.normalized() * MOVE_SPEED * delta
	var old_position := player.position
	var skimming := false
	# 每小步至多一个像素，优先走完整位移。只在遇到灯座时尝试沿弧线擦过。
	var steps := maxi(1, ceili(motion.length()))
	var step := motion / steps
	for i in steps:
		if _can_stand(player.position + step):
			player.position += step
			continue
		if _glide_past_lamp(step):
			skimming = true
			continue
		# 实墙和海岸仍按轴阻挡，不将角色自动带往别处。
		if step.x == 0.0 or step.y == 0.0:
			break
		var candidate := player.position + Vector2(step.x, 0)
		if _can_stand(candidate):
			player.position = candidate
		elif _can_stand(player.position + Vector2(0, step.y)):
			player.position.y += step.y
		else:
			break
	var moved := player.position - old_position
	if moved.is_zero_approx():
		_face(direction)
		_stand()
		return
	# 绕灯座的小幅横移不切换人物朝向。
	_face(direction if skimming else moved)
	_distance = fmod(_distance + moved.length(), FRAME_DISTANCE * 4.0)
	_sprite.frame_coords.x = (1 + int(_distance / FRAME_DISTANCE)) % 4
	_follow_player()


func _glide_past_lamp(step: Vector2) -> bool:
	if not town.has_method("blocked_lamp_center"):
		return false
	var center: Vector2 = town.blocked_lamp_center(player.position + step, FOOTPRINT)
	if not center.is_finite():
		return false
	var side := signf(step.cross(player.position - center))
	# 正对灯心时仍有实体阻挡，擦边时优先选偏离按键方向最小的步子。
	if is_zero_approx(side):
		return false
	for angle in [15, 30, 45, 60, 75, 90]:
		var next := player.position + step.rotated(side * deg_to_rad(angle))
		if _can_stand(next):
			player.position = next
			return true
	return false


func _can_stand(feet: Vector2) -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(MAP_SIZE))
	for offset: Vector2 in FOOTPRINT:
		var point := feet + offset
		if not bounds.has_point(point) or not town.can_walk(point):
			return false
	return true


func _face(direction: Vector2) -> void:
	# 斜行时优先朝纵向，避免浮点误差导致两个方向逐帧交替。
	if absf(direction.x) > absf(direction.y) + 0.001:
		_sprite.frame_coords.y = Facing.EAST if direction.x > 0 else Facing.WEST
	else:
		_sprite.frame_coords.y = Facing.SOUTH if direction.y > 0 else Facing.NORTH


func _stand() -> void:
	_distance = 0.0
	_sprite.frame_coords.x = 0
