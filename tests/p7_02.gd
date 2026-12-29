extends SceneTree
## 五张真实野图，内存冷却表。--long 扩展到每条路线 180 秒、三种种子和三档帧率。
## --frames 打印 60 Hz 主复现的全部帧。前后两版使用相同脚本、起点与玩家输入。
const Explorer := preload("res://core/explorer.gd")
const Habitats := preload("res://core/habitats.gd")
const Forest := preload("res://world/forest.gd")
const Habits := preload("res://world/habits.gd")
const ZONES := ["meadow", "shore", "forest", "magnet", "rail"]
const REPRO := Forest.NESTS.ex42 - Vector2(65,0)
const WALKERS := {"forest":"ex42", "meadow":"ex14", "shore":"ray", "magnet":"ex39", "rail":"ex29"}
const RATES := [30, 60, 120]
const SEEDS := [1307, 6173, 9011]
var ex := Explorer.new()
var checks := 0
var failures := 0
var frames := 0
var verbose := false
var long_run := false


class Trace:
	var ticks := 0
	var clock := 0.0
	var path := 0.0
	var tail_path := 0.0
	var invalid := 0
	var contacts := 0
	var flips := 0
	var transitions := 0
	var x_turns := 0
	var pixel_turns := 0
	var rapid_flips := 0
	var rapid_pixels := 0
	var rapid_alerts := 0
	var facing := false
	var aware := false
	var last_dx := 0
	var last_pixel := 0
	var flip_time := -10.0
	var turn_time := -10.0
	var alert_time := -10.0

	func sample(at: Vector2, to: Vector2, right: bool, alert: bool, dt: float) -> void:
		clock += dt
		ticks += 1
		path += at.distance_to(to)
		if clock > 1.0: tail_path += at.distance_to(to)
		# 从第一帧实际绘制的朝向开始。分别统计物理位移、像素位移、贴图与反应状态。
		if ticks > 1 and right != facing:
			flips += 1
			if clock - flip_time < 0.25: rapid_flips += 1
			flip_time = clock
		facing = right
		if ticks > 1 and alert != aware:
			transitions += 1
			if clock - alert_time < 0.15: rapid_alerts += 1
			alert_time = clock
		aware = alert
		if absf(to.x - at.x) > 0.005:
			var dx := 1 if to.x > at.x else -1
			if dx == -last_dx: x_turns += 1
			last_dx = dx
		var px := signi(roundi(to.x) - roundi(at.x))
		if px != 0:
			if px == -last_pixel:
				pixel_turns += 1
				if clock - turn_time < 0.15: rapid_pixels += 1
				turn_time = clock
			last_pixel = px

	func report(label: String) -> void:
		print("%s frames=%d flips=%d fastFaces=%d xTurns=%d pixelTurns=%d fastPixels=%d alerts=%d fastAlerts=%d path=%.1f after1s=%.1f invalid=%d contacts=%d" % [
			label, ticks, flips, rapid_flips, x_turns, pixel_turns, rapid_pixels, transitions,
			rapid_alerts, path, tail_path, invalid, contacts])


func _initialize() -> void:
	long_run = "--long" in OS.get_cmdline_user_args()
	verbose = "--frames" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 16: push_error(message)


func _place(zone: String, id: String, feet: Vector2, phase := 0.0) -> void:
	# 以真实刷新流程复位，只把这条轨迹之外的精灵暂时置于冷却中。
	ex.visit_zone(zone, feet, {}, false)
	_check(ex.player.position == feet and ex._can_stand(feet), "玩家起点 " + zone + "/" + id + str(feet))
	var land := ex.town
	for other in land.positions: land.hidden_for[other] = 10000.0
	land.advance(0.0, feet, false)
	land.hidden_for.erase(id)
	land._clock = phase


func _tick(trace: Trace, id: String, dt: float, detailed := false) -> void:
	var land := ex.town
	var feet := ex.player.position
	var at: Vector2 = land.positions[id]
	var hit: String = land.advance(dt, feet, true)
	var to: Vector2 = land.positions[id]
	trace.sample(at, to, land._facing_right.get(id, false), land._aware[id], dt)
	if not ex._can_stand(to) or not ex._can_stand(feet) or to.distance_to(land.NESTS[id]) > Habits.RHYTHM[id][0]+.01 or at.distance_to(to) > 150.0 * dt + 0.01:
		trace.invalid += 1
	if not hit.is_empty(): trace.contacts += 1
	if detailed and (verbose or (trace.ticks >= 26 and trace.ticks <= 40)):
		print("FRAME %d x=%.4f y=%.4f dx=%+.4f px=%d right=%d alert=%d" % [
			trace.ticks, to.x, to.y, to.x - at.x, roundi(to.x), int(trace.facing), int(trace.aware)])


func _report(trace: Trace, label: String) -> void:
	frames += trace.ticks
	trace.report(label)
	_check(trace.invalid == 0, "碰撞、栖息范围与步速 " + label)
	_check(trace.rapid_flips == 0, "短于 0.25 秒的连续翻面 " + label)


func _fixed(zone: String, id: String, offset: Vector2, hz: int, name: String, sway := false) -> void:
	ex.visit_zone(zone,Vector2.ZERO,{},false)
	if id not in ex.town.NESTS or zone not in Habitats.zones(id) or Habitats.trace_in(id,zone):
		_check(false,"常驻复现场景缺失 "+zone+"/"+id)
		return
	var feet: Vector2=ex.town.NESTS[id]+offset
	_place(zone, id, feet)
	var trace := Trace.new()
	var dt := 1.0 / hz
	for i in 10 * hz:
		if sway:
			# 模拟玩家贴边时轻微横移。逐帧通过正式控制器，绝不瞬移穿墙。
			var x := feet.x + 1.4 * sin(i * dt * TAU * 5)
			var diff := x - ex.player.position.x
			ex._advance(Vector2(diff, 0), absf(diff) / Explorer.MOVE_SPEED)
		_tick(trace, id, dt, name == "repro" and hz == 60)
	var label := "%s %s/%s %dHz" % [name, zone, id, hz]
	_report(trace, label)
	_check(trace.rapid_alerts == 0 and trace.rapid_pixels == 0, "原地反复横跳 " + label)
	_check(trace.flips <= 10 and trace.transitions <= 10, "静态环境频繁切换 " + label)
	if name == "repro":
		_check(trace.tail_path > 12.0 and trace.contacts == 0, "逃离后还能活动 " + label)
		_check(trace.x_turns < 20 and trace.flips <= 4, "月斑绒虫持续左右反向 " + label)
	if name == "idle":
		_check(trace.flips >= 2 and trace.path > 50.0, "正常漫游应转身 " + label)


func _soak(zone: String, id: String, hz: int, scenario: int, seconds: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = scenario
	ex.visit_zone(zone, Vector2.ZERO, {}, false)
	var nest: Vector2 = ex.town.NESTS[id]
	var feet := nest
	for side in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
		if ex._can_stand(nest + 68 * side):
			feet = nest + 68 * side
			break
	_place(zone, id, feet, rng.randf_range(0.0, 20.0))
	var trace := Trace.new()
	var dt := 1.0 / hz
	var target := feet
	var moving := false
	for i in seconds * hz:
		# 随机种子只影响起始漫游相位和玩家路线。交替停步、接近和远离，不改变 AI。
		if i % (hz * 3) == 0:
			moving = true
			for attempt in 24:
				var candidate := nest + Vector2.from_angle(rng.randf_range(0, TAU)) * rng.randf_range(28, 188)
				if ex._can_stand(candidate):
					target = candidate
					break
		if moving:
			var old := ex.player.position
			var offset := target - old
			ex._advance(offset, minf(dt, offset.length() / Explorer.MOVE_SPEED))
			if old == ex.player.position or ex.player.position.distance_to(target) < 0.01:
				moving = false
		_tick(trace, id, dt)
	var label := "soak %s/%s %dHz seed=%d" % [zone, id, hz, scenario]
	_report(trace, label)
	_check(trace.path > seconds * 3.0, "正常活动 " + label)
	_check(trace.rapid_alerts == 0 and trace.rapid_pixels <= seconds / 6.0, "反复进出警戒线或连续抖动 " + label)


func _static_edges() -> void:
	# 从八个方向扫描近身、警戒线内外和障碍旁的合法站位。地图碰撞不打桩、不替换。
	var count := 0
	var worst := 0
	var peak_pixels := 0
	for zone in ZONES:
		ex.visit_zone(zone, Vector2.ZERO, {}, false)
		var land := ex.town
		for id in land.NESTS:
			if id not in ["reed", "ray", "ex07", "ex14", "ex16", "ex18", "ex25", "ex29", "ex39", "ex42", "ex50"]: continue
			if Habitats.trace_in(id,zone): continue
			var radius := 105 if id.begins_with("ex") else 138
			for distance in [35, 68, radius - 1, radius + 10, radius + 27]:
				for i in 8:
					var feet: Vector2 = land.NESTS[id] + Vector2.from_angle(i * TAU / 8.0) * distance
					if not ex._can_stand(feet): continue
					_place(zone, id, feet)
					var trace := Trace.new()
					for tick in 360: _tick(trace, id, 1.0 / 30)
					count += 1
					frames += trace.ticks
					worst = maxi(worst, trace.flips)
					peak_pixels = maxi(peak_pixels, trace.rapid_pixels)
					var key := "%s/%s %s" % [zone, id, feet]
					_check(trace.invalid == 0 and trace.rapid_alerts == 0, "落脚与警戒 " + key)
					_check(trace.flips <= 10 and trace.rapid_flips == 0, "静态站位频繁翻面 " + key)
					_check(trace.rapid_pixels <= 2, "静态站位连续横跳 " + key)
	print("Static edges: %d / 12s each, max flips=%d max fastPixels=%d" % [count, worst, peak_pixels])
	_check(count >= 300, "静态站位覆盖")


func _watch_trace(id: String) -> bool:
	var land := ex.town
	var nest: Vector2 = land.NESTS[id]
	# 在可站立的观察点等候，避免把刚现身的位移当成漫游。
	var observer := nest
	for side in 16:
		var point := nest + Vector2.from_angle(side * TAU / 16) * 140
		if ex._can_stand(point):
			observer = point
			break
	_check(observer != nest, "可站立的观察点 " + id)
	for tick in 61: land.advance(1.0 / 60, observer, false)
	var start: Vector2 = land.positions[id]
	var moved := false
	for tick in 420:
		land.advance(1.0 / 60, observer, false)
		var at: Vector2 = land.positions[id]
		if not land.is_present(id) or not ex._can_stand(at) or at.distance_to(nest) > Habits.RHYTHM[id][0]+.01: return false
		if at.distance_to(start) > 10: moved = true
	return moved


func _contacts() -> void:
	var families := {}
	var sites := 0
	for zone in ZONES:
		ex.visit_zone(zone, Vector2.ZERO, {}, false)
		var land := ex.town
		var expected:=Habitats.members(zone)
		_check(land.positions.size()==expected.size() and land.positions.has_all(expected),zone+" 全部栖息地")
		var seen_motion := {}
		for i in 420:
			land.advance(1.0 / 60, ex.player.position, false)
			for id in land.positions:
				if not Habitats.trace_in(id,zone) and land.positions[id].distance_to(land.NESTS[id]) > 10: seen_motion[id] = true
		for id in land.positions:
			sites += 1
			families[id] = true
			if Habitats.trace_in(id,zone) and _watch_trace(id): seen_motion[id] = true
			_check(land.is_present(id) and seen_motion.has(id), "个体出现后能漫游 " + zone + "/" + id)
			var at: Vector2 = land.positions[id]
			_check(ex._can_stand(at), "玩家能落脚 " + id)
			_check(land.advance(0.01, at, false) == "", "保护期 " + id)
			_check(land.advance(0.01, at, true) == id, "接触进入可捕获野战 " + id)
			land.hidden_for[id] = 0.1
			land.advance(0.2, land.NESTS[id], true)
			_check(land.hidden_for.has(id), "不贴脸重生 " + id)
		_check(seen_motion.size() == land.positions.size(), "全图明雷能漫游 " + zone)
	_check(sites == 67 and families.size() == 50 and Habitats.IDS.all(
			func(id): return families.has(id) == (id not in Habitats.TALES and Habitats.zones(id).any(func(z): return z in ZONES))), "五图共 50 族 67 处栖息地")
	_place("forest", "ex42", REPRO)
	for tick in 180: ex.town.advance(1.0 / 60, REPRO, true)
	var caught := false
	for tick in 90:
		ex._advance(Vector2.RIGHT, 1.0 / 60)
		if ex.town.advance(1.0 / 60, ex.player.position, true) == "ex42":
			caught = true
			break
	_check(caught, "从复现位置向右能追到绒虫")


func _run() -> void:
	root.add_child(ex)
	ex.set_physics_process(false)
	ex.start("a1")
	for hz in [30, 60, 120, 144]:
		# 相对实际巢点偏移，仍复现原森林 (174,336) 等九种站位。枕尾貂在主、次两地都测。
		_fixed("forest", "ex42", Vector2(-65,0), hz, "repro")
		_fixed("forest", "ex42", Vector2(156,95), hz, "idle")
		_fixed("forest", "ex26", Vector2(-23,93), hz, "guard", true)
		_fixed("forest", "ex26", Vector2(0,99), hz, "guard-new", true)
		_fixed("forest", "oat", Vector2(-48,93), hz, "rock", true)
		_fixed("forest", "reed", Vector2(0,-79), hz, "evade-rock")
		_fixed("shore", "ray", Vector2(-75,0), hz, "shoreline")
		_fixed("meadow", "ex29", Vector2(-490,225), hz, "meadow")
		_fixed("meadow", "ex29", Vector2(-65,0), hz, "meadow-new")
		_fixed("rail", "ex29", Vector2(-65,0), hz, "freight", true)
		_fixed("magnet", "ex39", Vector2(0,78), hz, "iron", true)
	_contacts()
	if long_run: _static_edges()
	for scenario in (SEEDS if long_run else [SEEDS[0]]):
		for zone in ZONES:
			for hz in (RATES if long_run else [60]):
				_soak(zone, WALKERS[zone], hz, scenario, 180 if long_run else 24)
	ex.free()
	print("P7-02: %d checks, %d frames, %d failures" % [checks, frames, failures])
	quit(1 if failures > 0 else 0)
