extends SceneTree
## 实际地图和两套角色贴图。每行给出地图、障碍、脚底起点、按键、60 Hz 帧数和最少前进量。
const Explorer := preload("res://core/explorer.gd")
const ROUTES := [
	[false, "灯座正面", Vector2(509, 428), Vector2.DOWN, 47, 64],
	[false, "灯座反向", Vector2(1018, 489), Vector2.UP, 31, 66],
	[false, "灯座东侧", Vector2(571, 470.5), Vector2.LEFT, 30, 72],
	[false, "灯座西侧", Vector2(476, 470.5), Vector2.RIGHT, 42, 105],
	[false, "西花圃", Vector2(332, 463), Vector2.RIGHT, 65, 141],
	[false, "东花圃", Vector2(1170, 442), Vector2.LEFT, 55, 100],
	[false, "花墙转角", Vector2(489, 427), Vector2.LEFT, 65, 127],
	[false, "西码头木箱", Vector2(192, 710), Vector2.RIGHT, 20, 30],
	[false, "西园树坛", Vector2(204, 538), Vector2.LEFT, 38, 62],
	[true, "南坡斜栏", Vector2(970, 782), Vector2.RIGHT, 90, 184],
	[true, "南坡反向", Vector2(1190, 758), Vector2.LEFT, 88, 181],
	[true, "西南潮池", Vector2(99, 753), Vector2.RIGHT, 62, 148],
	[true, "浅滩斜石", Vector2(392, 690), Vector2.DOWN, 44, 88],
	[true, "东侧栏杆", Vector2(1224, 335), Vector2.RIGHT, 53, 120],
	[false, "斜穿灯座", Vector2(539, 440.5), Vector2(-1, 1), 26, 40],
	[true, "斜穿栅栏", Vector2(1161.9, 829.1), Vector2(-1, -1), 53, 70],
	[true, "斜穿栅尖", Vector2(1154.828, 707.8284), Vector2(-1, 1), 53, 70],
	[false, "灯座夹角", Vector2(546.071, 447.5711), Vector2(-1, 1), 26, 40],
	[false, "灯座斜坡", Vector2(476.1716, 443.3284), Vector2(1, 1), 26, 40],
	[true, "栅栏外沿", Vector2(1160.485, 713.4853), Vector2(-1, 1), 53, 70],
]
const DT := 1.0 / 60
var ex := Explorer.new()
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _route(route: Array, hz: int) -> Vector2:
	var label: String = route[1] + " %dHz" % hz
	var start: Vector2 = route[2]
	var heading: Vector2 = route[3].normalized()
	var dt := 1.0 / hz
	ex.visit(route[0], start, {})
	_check(ex.player.position == start, label + " 起点")
	var stalled := 0
	var changes := 0
	var last_side := 0.0
	var furthest := 0.0
	var last_change := -10
	for tick in roundi(route[4] * hz / 60.0):
		var before := ex.player.position
		ex._advance(heading, dt)
		var diff := ex.player.position - before
		_check(ex._can_stand(ex.player.position), label + " 脚底越界")
		_check(diff.length() <= Explorer.MOVE_SPEED * dt + 0.002 and diff.dot(heading) >= -0.001, label + " 超速或后退")
		if diff.length() < 0.01: stalled += 1
		var side := heading.cross(diff)
		if absf(side) > 0.01:
			if last_side and signf(side) != last_side:
				changes += 1
				_check(tick - last_change > 2, label + " 左右抖动")
				last_change = tick
			last_side = signf(side)
		furthest = maxf(furthest, absf(heading.cross(ex.player.position - start)))
	var end := ex.player.position
	print("%s %s → %s  停顿 %d  换侧 %d" % [label, start, end, stalled, changes])
	_check(stalled == 0 and changes <= 1, label + " 途中停步或折返")
	_check((end - start).dot(heading) > route[5] and furthest > 5, label + " 未绕过障碍")
	ex._advance(Vector2.ZERO, 0.1)
	_check(ex.player.position == end and ex._sprite.frame_coords.x == 0, label + " 松手即停")
	return end


func _controls() -> void:
	# 直推长墙或浅缓的海岸时无近侧开口，继续按键也不能沿边漂移。
	for wall in [[false, Vector2(541, 749), Vector2.UP], [false, Vector2(950, 750), Vector2.DOWN], [true, Vector2(610, 850), Vector2.DOWN]]:
		ex.visit(wall[0], wall[1], {})
		_check(ex.player.position == wall[1], "长墙起点")
		ex._advance(wall[2], 0.5)
		var at := ex.player.position
		ex._advance(wall[2], 0.5)
		_check(at.x == wall[1].x and ex.player.position == at and ex._can_stand(at), "长墙和海岸不漂移 " + str(at))
		ex._advance(Vector2.RIGHT, DT)
		_check(ex.player.position.x > at.x + 2.7, "侧向键可立即离开")
	# 在自动往左绕灯时改按右下，原滑移方向必须立即失效。
	ex.visit(false, Vector2(509, 462), {})
	ex._advance(Vector2.DOWN, DT)
	var contact := ex.player.position
	_check(contact.x < 509, "优先向左避开露台")
	ex._advance(Vector2(1, 1), DT)
	var turn := ex.player.position - contact
	_check(turn.x > 2.0 and turn.dot(Vector2.ONE) > 0.0, "服从显式右下输入")
	ex._advance(Vector2.UP, DT)
	_check(ex.player.position.y < contact.y - 1, "换向无惯性")
	ex.set_active(false)
	ex.set_active(true)
	_check(ex._contact_input == Vector2.ZERO, "暂停清除滑移")
	ex.visit(false, Vector2(509, 462), {})
	ex._advance(Vector2.DOWN, DT)
	ex.visit(true, Vector2(970, 782), {})
	_check(ex._contact_input == Vector2.ZERO, "换图清除滑移")
	var start := ex.player.position
	ex._advance(Vector2.DOWN, DT)
	_check(ex.player.position.x == start.x and ex.player.position.y > start.y + 2.7, "换图保持直行")


func _run() -> void:
	root.add_child(ex)
	ex.set_physics_process(false)
	var first := []
	for hero in ["a1", "c2"]:
		ex.start(hero)
		var results := []
		for hz in [30, 60, 120]:
			for route in ROUTES:
				results.append(_route(route, hz))
		if hero == "a1": first = results
		else: _check(results == first, "A1、C2 运动结果一致")
		_controls()
		ex.visit(false, Vector2(764, 444), {})
	ex.free()
	print("Sliding: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
