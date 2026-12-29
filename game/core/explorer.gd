extends Node2D

## 野外和遗窟共用脚底碰撞，角色选择只影响贴图。
const MAP_SIZE := Vector2i(1536, 1024)
const SkyMap := preload("res://world/sky/layout.gd")
const ISLE_AREAS := ["train","depot","pump","grid","core","yard","rust","loft","mine","dock","cold","works","hangar"]
const WILD_MAPS := {
	"yard":"res://world/ridge.gd", "rust":"res://world/ridge.gd",
	"loft":"res://world/ridge.gd", "mine":"res://world/ridge.gd",
	"dock":"res://world/ridge.gd", "cold":"res://world/ridge.gd",
	"works":"res://world/ridge.gd", "hangar":"res://world/ridge.gd",
	"train":"res://world/isle.gd", "depot":"res://world/isle.gd",
	"magnet":"res://world/magnet.gd", "rail":"res://world/rail.gd",
	"pump":"res://world/isle.gd", "grid":"res://world/isle.gd", "core":"res://world/isle.gd",
	"meadow": "res://world/meadow.gd",
	"shore": "res://world/shore.gd",
	"forest": "res://world/forest.gd",
	"vault": "res://world/vault.gd",
}
const HERO_SHEETS := {"a1": "res://art/a1.png", "c2": "res://art/c2.png"}
const MOVE_SPEED := 168.0
const FRAME_DISTANCE := 11.0
const SIDE_REACH := 44
const CLEARANCE := 12
const DIAGONAL_CLEARANCE := ceili(CLEARANCE * sqrt(2.0))
const SLIDE_ANGLES := [PI / 12, PI / 6, PI / 4, PI / 3, 5 * PI / 12]
const FOOTPRINT := [
	Vector2.ZERO, Vector2(-6, 0), Vector2(6, 0), Vector2(0, -3), Vector2(0, 3),
	Vector2(-4, -2), Vector2(4, -2), Vector2(-4, 2), Vector2(4, 2),
]
enum Facing { SOUTH, WEST, EAST, NORTH }

var town: Node2D
var home: Node2D
var coast: Node2D
var current_zone := "town"
const FieldDetail:=preload("res://world/field_detail.gd")
var bridge_path:=PackedVector2Array()
var _zones: Dictionary[String, Node2D] = {}
var player: Node2D
var companion
var camera: Camera2D
var _sprite: Sprite2D
var _mantle: Node2D
var _glider: Node2D
var _active := false
var _distance := 0.0
var _contact_input := Vector2.ZERO
var _contact_at := Vector2.ZERO
var _slide_side := Vector2.ZERO
var _slide_start := Vector2.ZERO


func start(hero_id: String) -> void:
	if not HERO_SHEETS.has(hero_id):
		push_error("无法识别主角 %s" % hero_id)
		return
	if town == null:
		town = _make_town()
		home = town
		_zones["town"] = home
		add_child(town)
		_create_player()
		_create_camera()
	elif town != home:
		town.hide()
		town = home
		town.show()
		current_zone = "town"
	_sprite.texture = _load_sheet(HERO_SHEETS[hero_id])
	player.position = town.spawn_position()
	_sprite.frame_coords = Vector2i(0, Facing.SOUTH)
	_stand()
	_follow_player()
	camera.make_current()
	camera.force_update_scroll()
	set_active(true)


func visit(meadow: bool, at: Vector2, timers: Dictionary) -> void:
	visit_zone("meadow" if meadow else "town", at, timers, false)


func visit_zone(zone: String, at: Vector2, timers: Dictionary, won: bool, vault_state: Dictionary = {}, flags: Dictionary = {}) -> void:
	var in_bay:=zone in preload("res://world/bay/layout.gd").NAMES
	var in_sky := zone in SkyMap.NAMES
	var in_amber := zone in preload("res://world/amber/layout.gd").NAMES
	if zone != "town" and not WILD_MAPS.has(zone) and not in_bay and not in_sky and not in_amber:
		push_error("无法识别区域 %s" % zone)
		return
	if not _zones.has(zone):
		var world: Node2D
		if in_amber:
			world=load("res://world/amber/land.gd").new(zone)
			world.flags=flags
		elif in_sky or in_bay:
			world=load("res://world/sky/land.gd" if in_sky else "res://world/bay/land.gd").new(zone)
			world.flags=flags
		else:
			world=load(WILD_MAPS[zone]).new()
		if zone in ISLE_AREAS:
			world.zone=zone
			world.flags=flags
		world.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(world)
		move_child(world, 0)
		_zones[zone] = world
		if zone == "meadow":
			coast = world
	town.hide()
	current_zone = zone
	bridge_path=FieldDetail.bridge(zone,flags)
	town = _zones[zone]
	if zone != "town":
		town.hidden_for = timers
		if zone in ISLE_AREAS or in_bay or in_sky or in_amber: town.flags=flags
		if zone == "forest":
			town.set_garden_open(won)
		elif zone == "vault":
			# 先接入当前进度，再验证上次保存的桥面、宝箱支路或首领场地。
			town.vault_state = vault_state
		town.queue_redraw()
	town.show()
	player.position = at if _can_stand(at) else town.spawn_position()
	_stand()
	_follow_player()
	camera.force_update_scroll()


func enter_room(world:Node2D, id:String) -> void:
	town.hide()
	town=world
	current_zone=id
	bridge_path=PackedVector2Array()
	add_child(town)
	move_child(town,0)
	player.position=town.spawn_position()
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


func set_companion(lead: Dictionary, enabled: bool, restart := false) -> void:
	if companion == null:
		companion = load("res://world/companion.gd").new()
		companion.name = "Companion"
		add_child(companion)
		move_child(companion,player.get_index())
	companion.sync(self,lead,enabled,restart)


func set_hunt(hunt) -> void:
	if not town or not player: return
	_mantle.visible = hunt != null and hunt.caught.size() >= 20
	if town.has_method("set_hunt"):
		town.set_hunt(hunt,player.position)
	elif current_zone in ["grove","grotto"]:
		var props := town.get_node_or_null("RoomLife")
		if props: props.set_hunt(hunt,player.position)
	elif current_zone in ISLE_AREAS:
		var survey := town.get_node_or_null("RustSurvey")
		if survey: survey.set_hunt(hunt)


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
	_glider = preload("res://world/sky/glider.gd").new()
	_glider.name = "Glider"
	_glider.hide()
	player.add_child(_glider)
	_sprite = Sprite2D.new()
	_sprite.name = "Body"
	_sprite.centered = false
	_sprite.position = Vector2(-24, -46)
	_sprite.hframes = 4
	_sprite.vframes = 4
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player.add_child(_sprite)
	_mantle = preload("res://world/star_mantle.gd").new()
	_mantle.name = "StarMantle"
	_sprite.add_child(_mantle)
	_mantle.hide()
	_sprite.frame_changed.connect(_mantle.queue_redraw)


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
	var heading := direction.normalized()
	if heading != _contact_input:
		_release_contact()
	var motion := heading * MOVE_SPEED * delta
	if current_zone in SkyMap.NAMES:
		motion *= town.wind_speed(player.position,heading)
	var old_position := player.position
	# 碰撞前后都使用同一份步长，每小步至多一像素，探测点不参与实际位移。
	var steps := maxi(1, ceili(motion.length()))
	var step := motion / steps
	var diagonal := heading.x != 0.0 and heading.y != 0.0
	# 斜撞时脚尖会先进入两个障碍之间的夹角，提前半个脚宽比较两侧。
	var look := heading * (6.0 if diagonal else 2.0)
	for i in steps:
		if companion != null: companion.footprint_step(player.position)
		var free := _can_stand(player.position + step)
		if free:
			var sliding := _slide_side != Vector2.ZERO
			if sliding and _can_stand(player.position + heading * CLEARANCE):
				_release_contact()
				player.position += step
				continue
			if not sliding and (steps == 1 or _can_stand(player.position + look)):
				player.position += step
				continue
		if diagonal and _contact_input != heading and _slide_axis(step, 4.0):
			continue
		if _glide(heading, step, diagonal):
			continue
		if diagonal and not free and _slide_axis(step, 0.0):
			continue
		if not free:
			break
		_release_contact()
		player.position += step
	if companion != null: companion.footprint_step(player.position)
	var moved := player.position - old_position
	# 自动滑移期间保持按键的朝向，避免沿多边形边缘反复转身。
	_face(direction)
	if moved.is_zero_approx():
		_stand(false)
		return
	_distance = fmod(_distance + moved.length(), FRAME_DISTANCE * 4.0)
	_sprite.frame_coords.x = (1 + int(_distance / FRAME_DISTANCE)) % 4
	_update_sail(heading)
	_follow_player()


func _update_sail(heading: Vector2) -> void:
	if not _glider: return
	var lift := 0.0
	var phase := 0.0
	if current_zone in SkyMap.NAMES:
		lift = town.lift_at(player.position)
		phase = town._clock
	elif not _glider.visible: return
	_glider.update_sail(_sprite,player.get_node("Shadow"),heading,lift,phase)


func _slide_axis(step: Vector2, room: float) -> bool:
	# 斜贴直墙时优先沿按键指向的通畅轴走。两轴都可用时交给近侧探测判断。
	var preferred := Vector2.ZERO
	for axis: Vector2 in [Vector2(signf(step.x), 0), Vector2(0, signf(step.y))]:
		var next := player.position + axis * step.length()
		if _can_stand(next) and (room == 0.0 or _can_stand(next + axis * room)):
			if room > 0 and preferred != Vector2.ZERO:
				return false
			preferred = axis
	if preferred == Vector2.ZERO:
		return false
	player.position += preferred * step.length()
	return true


func _release_contact() -> void:
	_contact_input = Vector2.ZERO
	_slide_side = Vector2.ZERO


func _glide(heading: Vector2, step: Vector2, diagonal: bool) -> bool:
	# 同一处碰撞锁定一侧，直行离开半个脚宽后才重新判断。顶住直墙也能复用结果。
	if _contact_input != heading or player.position.distance_squared_to(_contact_at) > 36.0:
		_slide_side = _choose_side(heading, DIAGONAL_CLEARANCE if diagonal else CLEARANCE)
		# 两轴都被挡住的窄角里还可能沿斜边前进一小段。
		if diagonal and _slide_side == Vector2.ZERO and not _can_stand(player.position + heading * 4):
			_slide_side = _choose_side(heading, 4)
		_slide_start = player.position
		_contact_input = heading
	elif player.position.distance_to(_slide_start) >= SIDE_REACH:
		# 斜边可能长于一次探测。只在原侧仍有出口时续滑，不掉头或沿海岸无限横移。
		if _opening(heading, _slide_side, SIDE_REACH, CLEARANCE) > SIDE_REACH:
			_slide_side = Vector2.ZERO
		_slide_start = player.position
	_contact_at = player.position
	if _slide_side == Vector2.ZERO:
		return false
	var turn := heading.cross(_slide_side)
	for angle: float in SLIDE_ANGLES:
		var next := player.position + step.rotated(turn * angle)
		if _can_stand(next) and _keeps_clear(next, diagonal):
			player.position = next
			return true
	var tangent := player.position + _slide_side * step.length()
	if _can_stand(tangent):
		player.position = tangent
		return true
	return false


func _keeps_clear(next: Vector2, diagonal: bool) -> bool:
	# 在斜向迈步前检查转角后面是否仍可侧移，避免扎入树坛、栅栏的内凹处。
	# 只影响转角选择，实际落脚仍逐像素检查全部九个脚底采样点。
	if _can_stand(next + _contact_input * CLEARANCE) and _can_stand(next + _contact_input):
		return true
	for dist in range(1, 29, 3):
		if not _can_stand(next + _slide_side * dist + _contact_input * 0.8):
			return false
	if diagonal:
		for dist in range(1, 9):
			if not _can_stand(next + _slide_side * dist):
				return false
	return true


func _choose_side(heading: Vector2, depth: int) -> Vector2:
	var side := heading.orthogonal()
	var first := _opening(heading, side, SIDE_REACH, depth)
	var other := _opening(heading, -side, mini(first, SIDE_REACH), depth)
	if mini(first, other) > SIDE_REACH:
		return Vector2.ZERO
	return side if first < other else -side


func _opening(heading: Vector2, side: Vector2, limit: int, depth_needed: int) -> int:
	# 先确认横向每步可达，再看能否向前走出一个脚宽。薄墙后面的落点不算出口。
	for offset in range(1, limit + 1):
		var edge := player.position + side * offset
		if not _can_stand(edge):
			break
		if not _can_stand(edge + heading * depth_needed):
			continue
		var clear := true
		for depth in range(1, depth_needed):
			if not _can_stand(edge + heading * depth):
				clear = false
				break
		if clear:
			# 两边差距不足半个脚宽时，优先留有转身余地的出口，避免滑进岸边窄缝。
			var space := edge + heading * depth_needed + side * 4.0
			return offset if _can_stand(space) else mini(offset + 6, SIDE_REACH)
	return SIDE_REACH + 1


func _can_stand(feet: Vector2) -> bool:
	if not bridge_path.is_empty() and FieldDetail.on_bridge(bridge_path,feet): return true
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


func _stand(release := true) -> void:
	if release:
		_release_contact()
	_distance = 0.0
	_sprite.frame_coords.x = 0
	_update_sail(Vector2.ZERO)
