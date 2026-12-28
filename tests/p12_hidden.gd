extends SceneTree
## --shots 在 user:// 下保存隐藏区实机画面。测试使用独立的委托、冷却字典，不访问旅程档。
const Explorer = preload("res://core/explorer.gd")
const Alcove = preload("res://world/alcove.gd")
const Props = preload("res://world/room_life.gd")
const Habitats = preload("res://core/habitats.gd")
const Forms = preload("res://core/forms.gd")
const Roster = preload("res://art/duel/roster.gd")
const PATHS := {
	"ex40": [Vector2(768, 489)],
	"ex43": [Vector2(556, 553), Vector2(388, 482)],
	"ex44": [Vector2(996, 544), Vector2(1169, 494)],
	"ex45": [Vector2(935, 588), Vector2(1018, 623)],
	"ex23": [Vector2(525, 663)],
	"ex24": [Vector2(432, 470)],
	"ex27": [Vector2(1048, 719)],
	"ex36": [Vector2(831, 500)],
}
var checks := 0
var errors := 0
var draws := 0
var shots := false


func _initialize() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors < 20: printerr("FAIL ", reason)


func _run() -> void:
	var ex := Explorer.new()
	root.add_child(ex)
	for hero in ["a1", "c2"]:
		ex.start(hero)
		ex.set_active(false)
		ex.camera.zoom = Vector2.ONE
		for zone in ["station", "lab", "smith", "grotto", "grove"]:
			await _visit(ex, zone, hero)
	ex.free()
	print("P12_HIDDEN checks=", checks, " errors=", errors)
	quit(1 if errors else 0)


func _visit(ex: Explorer, zone: String, hero: String) -> void:
	var trip := {"marks": {}, "cooldowns": {}}
	var land := Alcove.new()
	land.setup(zone)
	ex.enter_room(land, zone)
	var props := Props.new()
	land.add_child(props)
	var original := land.points()
	props.setup(zone, original, trip)
	props.set_process(false)
	var before := draws
	props.draw.connect(func(): draws += 1)
	await process_frame
	await process_frame
	_check(draws > before, zone + " 绘制互动层")
	_check(original == land.points(), zone + " 保留原地图坐标")
	_check(props.nearby(ex.player.position) == "", zone + " 出生不误触")
	for key: String in original:
		_check(props.nearby(original[key]) == key and not props.label(key).is_empty(), zone + " " + key)
	if zone in Habitats.PARENT:
		_check(props.pins.size() == 7 and Habitats.members(zone).size() == 4, zone + " 四族及三旧点")
		var start := ex.player.position
		for id: String in Habitats.members(zone):
			var key := "wild_" + id
			var path: Array = [start, Vector2(768, 605)] + PATHS[id]
			_check(_walk(ex, path) and props.nearby(ex.player.position) == key, hero + " 走到 " + id)
			_check(props.label(key).contains(Forms.title(id, 0)), id + " 初形提示")
			var tex := Roster.texture(Forms.art(id, 0))
			_check(tex != null and props._wilds[key].texture == tex and tex != Roster.texture(id), id + " 初形外观")
			trip.cooldowns[id] = 7.0
			props._process(0.25)
			_check(not props.offered(key) and props.nearby(ex.player.position).is_empty(), id + " 冷却隐藏")
			_check(trip.cooldowns[id] == 7.0 and props.offered("secret"), id + " 冷却归父区，奇遇独立")
			trip.cooldowns.erase(id)
			_check(props.offered(key) and props.nearby(ex.player.position) == key, id + " 原地重试")
			path.reverse()
			_check(_walk(ex, path), hero + " 原路返回 " + id)
		if hero == "a1":
			_monitor(props, land)
			if shots: await _shot(ex, props, zone)
		trip.marks[zone + "_wild"] = true
		trip.marks[zone + "_box"] = true
		_check(not props.offered("treasure") and not props.offered("secret"), zone + " 原一次性互动")
		for id: String in Habitats.members(zone):
			_check(props.nearby(PATHS[id].back()) == "wild_" + id, id + " 开箱与奇遇后仍可互动")
	else:
		_check(props.pins == original, zone + " 柜台不增设野生点")
	_check(props.nearby(original.exit) == "exit", zone + " 出口")
	ex.visit_zone("town", ex.home.spawn_position(), {}, false)
	land.free()


func _walk(ex: Explorer, path: Array) -> bool:
	for point: Vector2 in path:
		var delta := point - ex.player.position
		var steps := maxi(1, ceili(delta.length() / Explorer.MOVE_SPEED * 30))
		for i in steps:
			ex._advance(delta.normalized(), delta.length() / Explorer.MOVE_SPEED / steps)
			if not ex._can_stand(ex.player.position): return false
		if ex.player.position.distance_to(point) > 1: return false
	return true


func _monitor(props: Props, land: Alcove) -> void:
	var start := props.pins.duplicate()
	var moved := {}
	var farthest := 0.0
	var nearest := INF
	var members := Habitats.members(props.area)
	for frame in 360:
		props._process(1.0 / 12)
		for id: String in members:
			var key := "wild_" + id
			var at: Vector2 = props.pins[key]
			if at != start[key]: moved[key] = true
			var bank: Vector2 = PATHS[id].back()
			farthest = maxf(farthest, bank.distance_to(at))
			_check(props.nearby(bank) == key, id + " 固定站位可互动")
			var size: Vector2 = props._wilds[key]._size
			var art := Rect2(at - size * Vector2(0.5, 1), size).grow(3)
			var actor := Rect2(bank - Vector2(24, 46), Vector2(48, 48))
			_check(not actor.intersects(art), id + " 互动时人物不遮住精灵")
			if props.area == "grotto": _check(not land.can_walk(at), id + " 留在水道")
			for other: String in props.pins:
				if other != key:
					nearest = minf(nearest, at.distance_to(props.pins[other]))
	_check(moved.size() == members.size(), props.area + " 坐标随动作变化")
	_check(nearest > 212 and farthest <= 106, props.area + " 目标交互范围不重合")
	print(props.area, " 最大互动距离 %.1f，最小点距 %.1f" % [farthest, nearest])


func _shot(ex: Explorer, props: Props, zone: String) -> void:
	ex.player.position = Vector2(768, 510)
	ex._follow_player()
	ex.camera.force_update_scroll()
	props._process(0.37)
	await process_frame
	await RenderingServer.frame_post_draw
	var path := "user://p12-hidden-" + zone + ".png"
	_check(root.get_texture().get_image().save_png(path) == OK, zone + " 截图")
	print(ProjectSettings.globalize_path(path))
