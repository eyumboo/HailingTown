extends SceneTree

const Explorer := preload("res://core/explorer.gd")
const TRACES := [
	[Vector2(544, 457), Vector2.LEFT, 24],
	[Vector2(476, 462), Vector2.RIGHT, 24],
	[Vector2(1040, 464), Vector2.LEFT, 20],
	[Vector2(985, 468), Vector2.RIGHT, 24],
	[Vector2(480, 430), Vector2(1, 1), 23],
	[Vector2(1040, 438), Vector2(-1, 1), 20],
	[Vector2(504, 436), Vector2.DOWN, 14],
	[Vector2(1023, 445), Vector2.DOWN, 13],
	[Vector2(253, 390), Vector2.RIGHT, 20],
	[Vector2(1369, 424), Vector2.DOWN, 21],
	[Vector2(82, 731), Vector2.RIGHT, 11],
	[Vector2(372, 779), Vector2.RIGHT, 10],
	[Vector2(1130, 780), Vector2.RIGHT, 9],
]
var failures := 0


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ex := Explorer.new()
	root.add_child(ex)
	for hero in ["a1", "c2"]:
		for course in TRACES:
			ex.start(hero)
			ex.player.position = course[0]
			_check(ex._can_stand(ex.player.position), "bad starting point " + str(course[0]))
			var dir: Vector2 = course[1].normalized()
			var stalled := 0
			var changes := 0
			var last_row := -1
			var length := 0.0
			var min_motion := INF
			for tick in course[2]:
				var old := ex.player.position
				ex._advance(dir, 1.0 / 60.0)
				var motion := ex.player.position - old
				_check(ex._can_stand(ex.player.position), "invalid step " + str(ex.player.position))
				_check(motion.length() <= 2.801, "no teleport")
				_check(motion.dot(dir) > -0.001, "no backward motion")
				length += motion.length()
				min_motion = minf(min_motion, motion.length())
				if motion.is_zero_approx(): stalled += 1
				var row: int = ex.player.get_node("Body").frame_coords.y
				if last_row != -1 and last_row != row: changes += 1
				last_row = row
			_check(stalled == 0 and changes <= 1, "snag or flicker " + str(course[0]))
			_check(length > course[2] * 2.8 * 0.93, "lost speed " + str(course[0]))
			print("%s %s -> %s  stalled %d/%d  turns %d  length %.2f  min %.2f" % [
				hero, course[0], ex.player.position, stalled, course[2], changes, length, min_motion
			])
		# 正对灯心持续按下，左侧留有通路，右侧紧靠露台。
		ex.visit(false, Vector2(509, 428), {})
		_check(not ex._can_stand(Vector2(509, 470)), "solid lamp base")
		for tick in 47:
			var before := ex.player.position
			ex._advance(Vector2.DOWN, 1.0 / 60.0)
			var delta := ex.player.position - before
			_check(ex._can_stand(ex.player.position), "never cross the lamp or terrace")
			_check(delta.length() > 0.01 and delta.length() <= 2.801, "keep sliding at walking speed")
			_check(delta.y >= -0.001 and delta.x <= 0.001, "stable left bypass")
		_check(ex.player.position.y > 492 and ex.player.position.x < 498, "past the base and terrace corner")
		# 仍可主动改向，从灯座前立即侧移离开。
		ex.visit(false, Vector2(509, 462), {})
		ex._advance(Vector2.RIGHT, 0.2)
		_check(ex.player.position.x > 541, "can immediately leave the base")
	ex.free()
	print("Lamps: %d traces, %d failures" % [(TRACES.size() + 1) * 2, failures])
	quit(1 if failures else 0)
