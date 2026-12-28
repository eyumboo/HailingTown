extends SceneTree
## 真正走过柜台、两条岔路和出口，再由主地图接回角色。全程不创建旅程或读写存档。

const Alcove = preload("res://world/alcove.gd")
const Explorer = preload("res://core/explorer.gd")
const BLOCKED := {
	"station": [Vector2(768, 388), Vector2(100, 546), Vector2(1464, 756), Vector2(533, 908)],
	"lab": [Vector2(768, 321), Vector2(115, 670), Vector2(1422, 490), Vector2(1414, 734)],
	"smith": [Vector2(768, 342), Vector2(205, 409), Vector2(320, 387), Vector2(1300, 414)],
	"grotto": [Vector2(768, 378), Vector2(564, 277), Vector2(984, 308), Vector2(537, 770)],
	"grove": [Vector2(768, 341), Vector2(604, 296), Vector2(976, 233), Vector2(550, 915)],
}
var checks := 0
var errors := 0
var draws := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ", message)


func _run() -> void:
	var explorer := Explorer.new()
	root.add_child(explorer)
	for hero in ["a1", "c2"]:
		explorer.start(hero)
		explorer.set_active(false)
		for id: String in BLOCKED:
			_check(await _visit(explorer, id), hero + " " + id + " 完整往返")
	explorer.free()
	print("P11_ROOMS checks=", checks, " errors=", errors)
	quit(1 if errors else 0)


func _visit(explorer: Explorer, id: String) -> bool:
	var door := explorer.player.position
	var room := Alcove.new()
	var before := draws
	room.draw.connect(func(): draws += 1)
	room.setup(id)
	explorer.enter_room(room, id)
	await process_frame
	await process_frame
	_check(draws > before, id + " 底图绘制")
	_check(room._map != null and room._map.get_size() == Vector2(1536, 1024), id + " 画幅")
	_check(room._map.resource_path == "res://art/alcove/%s.png" % id, id + " 对应底图")
	_check(explorer.town == room and explorer.current_zone == id, id + " 进入支路")
	_check(not Geometry2D.triangulate_polygon(room._floor.points).is_empty(), id + " 地面轮廓")
	var spawn := room.spawn_position()
	_check(explorer.player.position == spawn and explorer._can_stand(spawn), id + " 出生脚底")
	var pins := room.points()
	var indoor := id in ["station", "lab", "smith"]
	var expected := ["counter", "exit"] if indoor else ["secret", "treasure", "exit"]
	_check(pins.size() == expected.size() and pins.has_all(expected), id + " 互动类型")
	for at: Vector2 in BLOCKED[id]:
		_check(not room.can_walk(at), id + " 装饰物和水域阻挡 " + str(at))
	for at in [Vector2(-1, 480), Vector2(1536, 512), Vector2(769, -1), Vector2(768, 1024)]:
		_check(not room.can_walk(at), id + " 画幅外阻挡")
	for key: String in expected:
		var target: Vector2 = pins[key]
		_check(explorer._can_stand(target), id + " " + key + " 九点脚底可站")
		_check(spawn.distance_to(target) > 110, id + " " + key + " 出生不误触")
		var path: Array[Vector2] = [spawn]
		if key in ["secret", "treasure"]:
			path.append(Vector2(768, 605))
			if target.x < 768:
				path.append_array([Vector2(556, 553), Vector2(364, 393), Vector2(337, 308)])
			else:
				path.append_array([Vector2(996, 544), Vector2(1140, 394), Vector2(1192, 308)])
		path.append(target)
		_check(_walk(explorer, path), id + " 从出生点走到 " + key)
		path.reverse()
		_check(_walk(explorer, path), id + " 从 " + key + " 原路返回")
	before = draws
	var tick := room._frame
	room._process(0.125)
	await process_frame
	await process_frame
	_check(room._frame > tick and draws > before, id + " 环境动效刷新")
	_check(_walk(explorer, [spawn, pins.exit]), id + " 走向南口")
	explorer._advance(Vector2.DOWN, 0.5)
	var feet := explorer.player.position
	_check(explorer._can_stand(feet) and feet.distance_to(pins.exit) < 76, id + " 南边界可直接离开")
	explorer.visit_zone("town", door, {}, false)
	_check(explorer.town == explorer.home and explorer.player.position == door, id + " 返回原处")
	tick = room._frame
	room._process(1.0)
	_check(room._frame == tick, id + " 隐藏后停止刷新")
	room.free()
	return true


func _walk(explorer: Explorer, path: Array[Vector2]) -> bool:
	# 用实际跑速和逐像素防穿透逻辑沿线行走，不能只检查路径端点。
	for target: Vector2 in path:
		var from := explorer.player.position
		var delta := target - from
		var steps := maxi(1, ceili(delta.length() / Explorer.MOVE_SPEED * 30))
		var dt := delta.length() / Explorer.MOVE_SPEED / steps
		for i in steps:
			explorer._advance(delta.normalized(), dt)
			if not explorer._can_stand(explorer.player.position):
				return false
		if explorer.player.position.distance_to(target) > 1.0:
			printerr("WALK ", from, " -> ", target, " 停在 ", explorer.player.position)
			return false
	return true
