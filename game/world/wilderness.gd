extends Node2D
## 野区共用的明雷行为。每区仅遍历自己投放的个体，刷新表由本区存档持有。

const Outline = preload("res://world/town.gd").Outline
const Roster = preload("res://art/duel/roster.gd")
const Species = preload("res://battle/species.gd")
const Habitats = preload("res://core/habitats.gd")
const Forms = preload("res://core/forms.gd")
const Traces = preload("traces.gd")
const Explorer = preload("res://core/explorer.gd")
const Presence := preload("res://world/rare_presence.gd")
const Route = preload("res://world/route.gd")
const MAP := Rect2(0, 0, 1536, 1024)
const SIZES := {
	"reed":54, "crag":45, "lamp":34, "oat":48, "ray":41, "spark":31,
	"ex01":41, "ex14":39, "ex16":33, "ex29":42, "ex50":39,
	"ex06":37, "ex07":39, "ex10":46, "ex25":36, "ex31":30,
	"ex11":38, "ex18":36, "ex26":43, "ex38":40, "ex42":34,
	"ember":41, "tide":42, "ex02":37, "ex03":33, "ex04":32, "ex05":38,
	"ex08":37, "ex09":31, "ex12":40, "ex13":30, "ex15":35, "ex17":35,
	"ex19":32, "ex20":39, "ex21":36, "ex22":42, "ex28":36, "ex30":32,
	"ex32":35, "ex33":33, "ex34":34, "ex35":32, "ex37":34, "ex39":32,
	"ex41":38, "ex46":38, "ex47":34, "ex48":38, "ex49":33,
}
const Habits = preload("habits.gd")
const Biology := preload("biology.gd")
const GUARDS := ["crag", "oat", "ex10", "ex26", "ex31"]
const CURIOUS := ["ex01", "ex06", "ex11", "ex38", "ember", "tide", "ex08", "ex30",
	"ex03", "ex12", "ex20", "ex28", "ex39", "ex47"]
const ALERT := 138.0
const RELEASE_MARGIN := 18.0
const FOOT_DRIFT := Vector2(3, 3)
const TURN_DISTANCE := 4.0
const TURN_INTERVAL := 0.32
const REACTION_INTERVAL := 0.22
const CONTACT := 25.0
const DIRECT := 20.0
const PASS_GAP := 48.0
const CLEAR_TIME := 0.55


class Motion:
	var focus := Vector2.ZERO
	var escape := Vector2.ZERO
	var reverse_travel := 0.0
	var next_turn := 0.0
	var next_reaction := 0.0
	var next_rest := 0.0
	var rest_end := 0.0
	var rest_started := 0.0
	var elapsed_rest := 0.0
	var activity := ""


var positions: Dictionary = {}
var hidden_for: Dictionary = {}
var ground_texture: Texture2D
var _nests: Dictionary
var _ground: Outline
var _blocks: Array[Outline] = []
var _clock := 0.0
var _facing_right := {}
var _aware := {}
var _motion: Dictionary[String, Motion] = {}
var _map_path: String
var _zone: String
var _traces: Traces
var _last_feet := Vector2.INF
var _heading := Vector2.ZERO
var _stride := 0.0
var _last_step := 0.0
var _clear_until := 0.0
var _hunt
var _rare := Presence.new()
var _biology := Biology.new()


func _setup(path: String, nests: Dictionary) -> void:
	_map_path = path
	_zone = path.get_file().get_basename()
	_nests = nests
	positions = nests.duplicate()
	_traces = Traces.new(nests,_zone)
	visibility_changed.connect(_on_zone_visibility)


func _on_zone_visibility() -> void:
	# Explorer 复用已经创建的地图。换区或进屋后，旧痕迹不能保留半截计时。
	if visible: return
	_hunt = null
	_rare.visible.clear()
	_biology.actors.clear()
	_traces.reset(self)
	_last_feet = Vector2.INF
	_heading = Vector2.ZERO
	_stride = 0.0
	_clear_until = 0.0


func is_present(id: String) -> bool:
	return positions.has(id) and not hidden_for.has(id) and (not _traces.spots.has(id) or _traces.visible.has(id))


func set_hunt(hunt, feet: Vector2) -> void:
	_hunt = hunt
	for id: String in _nests:
		if is_present(id):
			_rare.scan(hunt,_zone,id,feet.distance_squared_to(positions[id]) <= 225*225,_clock)
		else:
			_rare.visible.erase(id)


func _reset_creature(id: String) -> void:
	_rare.visible.erase(id)
	_biology.actors.erase(id)
	_motion.erase(id)
	_aware.erase(id)
	_facing_right.erase(id)
	positions[id] = _nests[id]


func _emerge(id: String, feet: Vector2) -> void:
	# 静观进度完成的这一帧就换上正确贴图，痕迹本身永远不提示稀有度。
	_rare.scan(_hunt,_zone,id,true,_clock)
	# 玩家正站在足迹上时，在脚印旁留出可见的接近距离。沿途也必须满足脚底碰撞。
	var nest: Vector2 = _nests[id]
	if nest.distance_to(feet) >= 35: return
	var away := feet.direction_to(nest)
	if away.is_zero_approx(): away = Vector2.RIGHT
	for turn: int in [0,1,-1,2,-2,3,-3,4]:
		var target := nest + away.rotated(turn*PI/4) * 33
		var at := _move(nest,target,nest,33)
		if at.distance_to(feet) >= 31:
			positions[id] = at
			return


func _ready() -> void:
	ground_texture = load(_map_path)


func can_walk(point: Vector2) -> bool:
	if not _ground.contains(point):
		return false
	for obstacle in _blocks:
		if obstacle.contains(point):
			return false
	return true


func landmarks() -> Array:
	var result := []
	for id in _nests:
		result.append({"pos": _nests[id], "title": Forms.title(id,0), "species": id})
	return result


func _habitat_at(at: Vector2) -> String:
	var nearest := 112.0 * 112.0
	var label := ""
	for id in _nests:
		var d := at.distance_squared_to(_nests[id])
		if d < nearest:
			nearest = d
			label = Habitats.spot_in(id,_zone)
	return label


func behavior(id: String) -> String:
	if id in GUARDS: return "护巢"
	if id in CURIOUS or Species.is_scarce(_zone,id): return "好奇"
	if _zone=="meadow" and id in ["lamp","spark"]: return "悠闲"
	return "胆小"


func activity(id: String) -> String:
	if hidden_for.has(id): return ""
	if not is_present(id): return "痕迹旁停步 1 秒" if _traces.spots.has(id) else ""
	if _aware.get(id,false):
		return {"护巢":"看守领地","好奇":"靠近观察","胆小":"躲避"}[behavior(id)]
	if _motion.has(id) and not _motion[id].activity.is_empty(): return _motion[id].activity
	var scene := _biology.label(id)
	if not scene.is_empty(): return scene
	return "巡游"


func _route_clock(id: String) -> float:
	return _clock-_motion[id].elapsed_rest if _motion.has(id) else _clock


func _wander(id: String) -> Vector2:
	var t := _route_clock(id)
	match id:
		"crag": return Vector2(50 * sin(t * 0.8), 8 * sin(t * 1.6))
		"ray": return Vector2(75 * sin(t * 0.77), 9 * sin(t * 1.54))
		"oat": return Vector2(43 * sin(t * 0.4), 22 * sin(t * 0.61))
		"reed": return Vector2(45 * sin(t * 0.64), 28 * sin(t * 0.71))
		"spark":
			var leap := floorf(t / 1.6) * 2.1
			var moment := smoothstep(0.0, 0.54, fmod(t, 1.6))
			return Vector2.from_angle(leap).lerp(Vector2.from_angle(leap + 2.1), moment) * Vector2(48, 28)
		"lamp": return Vector2(38 * sin(t * 0.53), 14 * sin(t * 1.06))
		"ex01", "ex29": return Vector2(32 * sin(t * 0.67), 16 * cos(t * 0.67))
		"ex14", "ex50": return Vector2(44 * sin(t), 18 * sin(t * 1.5))
		"ex16", "ex11": return Vector2(62 * sin(t * 1.1), 18 * sin(t * 2.2))
		"ex06", "ex42": return Vector2(28 * sin(t * 0.5), 8 * cos(t))
		"ex07", "ex25": return Vector2(42 * sin(t * 1.2), 5 * sin(t * 2.4))
		"ex10", "ex26": return Vector2(24 * sin(t * 1.7), 12 * sin(t * 0.85))
		"ex31", "ex38": return Vector2(54 * cos(t * 0.9), 12 * sin(t * 1.8))
		"ex18": return Vector2(35 * sin(t * 0.86), 32 * cos(t * 0.86))
		"ember", "ex05", "ex12": return Vector2(28*sin(t*.61), 15*sin(t*1.22))
		"tide", "ex30": return Vector2(35*sin(t*.82), 11*cos(t*1.64))
		"ex02", "ex37": return Vector2(30*sin(t*.87), 8*sin(t*1.74))
		"ex17", "ex47", "ex15":
			# 一跳一顿，连续的三段短跳组成一次往返。
			var jump := floorf(t/.95)+smoothstep(.08,.56,fmod(t,.95))
			# 金踝跳鼠沿坡上草丛跳跃，留出南下的弯道，仍在原巢的活动圈内。
			if id=="ex17": return Vector2(sin(jump*PI/3)*26+7, sin(jump*TAU/3)*8-27)
			return Vector2(sin(jump*PI/3)*31, sin(jump*TAU/3)*12)
		"ex04", "ex28", "ex49": return Vector2(33*sin(t*1.19), 15*cos(t*1.19))
		"ex03", "ex21", "ex48": return Vector2(23*sin(t*.71), 7*cos(t*1.42))
		"ex08", "ex09", "ex13": return Vector2(32*sin(t*.96), 6*sin(t*1.92))
		"ex19", "ex22": return Vector2(30*sin(t*1.05), 5*cos(t*2.1))
		"ex20", "ex34", "ex46": return Vector2(27*sin(t*.57), 16*cos(t*1.14))
		"ex32", "ex35": return Vector2(24*sin(t*.45), 9*sin(t*.9))
		"ex33", "ex41": return Vector2(33*sin(t*.84), 13*cos(t*.84))
		"ex39": return Vector2(24*cos(t*.93), 18*sin(t*.93))
	return Vector2.ZERO


func _evade(motion: Motion, at: Vector2, nest: Vector2, wander: Vector2, radius: float, reach: float, delta: float) -> Vector2:
	var feet := motion.focus
	# 保持退避方向，避开时自身的左右探身不应反过来改变逃跑路线。
	var away := (at - feet).normalized()
	if away.is_zero_approx(): away = (nest - feet).normalized()
	if away.is_zero_approx(): away = Vector2.RIGHT
	var heading := away if motion.escape.is_zero_approx() else motion.escape
	var angle := heading.angle_to(away)
	var turn := angle - clampf(angle, -0.3, 0.3)
	heading = heading.rotated(clampf(turn, -2.5 * delta, 2.5 * delta))
	motion.escape = heading
	# 只把漫游点推到警戒线外的安全侧，保留沿岸横向活动。不主动靠近撤走的玩家。
	var gap := radius + RELEASE_MARGIN * 0.5 - (nest - feet).dot(heading)
	var across := heading.orthogonal()
	var lateral := (wander - nest).dot(across)
	# 擦过警戒边缘时延续原来的漫游轨迹。靠近巢点时才改为小幅探身，避免大幅折返。
	lateral = lerpf(lateral, sin(_clock * 0.95) * 12.0, smoothstep(0, 36, gap))
	var safe := heading * maxf(gap, (wander - nest).dot(heading)) + across * lateral
	return nest + safe.limit_length(reach)


func _can_stand(at: Vector2) -> bool:
	for foot: Vector2 in Explorer.FOOTPRINT:
		if not can_walk(at + foot): return false
	return true


func _move(at: Vector2, target: Vector2, nest: Vector2, distance: float) -> Vector2:
	var motion := at.move_toward(target, distance) - at
	if motion.is_zero_approx(): return at
	var steps := ceili(motion.length())
	var step := motion / steps
	for i in steps:
		if _can_stand(at + step):
			at += step
			continue
		# 遇到礁石优先沿边走。只使用本步已有分量，不穿过墙角，也不滑出活动区。
		var limit := maxf(at.distance_squared_to(nest), target.distance_squared_to(nest))
		var along := Vector2(step.x, 0) if absf(step.x) >= absf(step.y) else Vector2(0, step.y)
		if (at + along).distance_squared_to(nest) > limit or not _can_stand(at + along):
			along = step - along
			if along.is_zero_approx() or (at + along).distance_squared_to(nest) > limit or not _can_stand(at + along):
				break
		at += along
	return at


func _turn_after_travel(id: String, motion: Motion, dx: float) -> void:
	if is_zero_approx(dx): return
	var right: bool = _facing_right.get(id, false)
	# 只累计碰撞校验后实际走出的反向净位移。原地踏步、贴墙和小幅摆动不能翻面。
	var reverse := -dx if right else dx
	motion.reverse_travel = maxf(0, motion.reverse_travel + reverse)
	if reverse > 0 and motion.reverse_travel >= TURN_DISTANCE and _clock >= motion.next_turn:
		_facing_right[id] = not right
		motion.next_turn = _clock + TURN_INTERVAL
		motion.reverse_travel = 0.0


func _track_walker(feet: Vector2, dt: float, allow_encounter: bool) -> void:
	# 使用脚底实际位移。物理帧和绘制帧可以不同步，允许连续两步间偶有空帧。
	var step := feet-_last_feet
	_last_feet = feet
	if not allow_encounter and dt>0.0: _clear_until = _clock+CLEAR_TIME
	var distance := step.length()
	if distance>maxf(12.0,dt*Explorer.MOVE_SPEED*1.2) or (distance<.1 and _clock-_last_step>.06):
		_heading = Vector2.ZERO
		_stride = 0.0
	elif distance>=.1:
		var facing := step/distance
		if _heading.dot(facing)<.75: _stride = 0.0
		_stride = minf(24.0,_stride+distance)
		_heading = facing
		_last_step = _clock


func _give_way(at: Vector2, nest: Vector2, target: Vector2, feet: Vector2) -> Vector2:
	# 刚返回地图时，附近个体留出一步退路。仍按原移速与碰撞逐步走开。
	var offset := at-feet
	if _clock<_clear_until and offset.length_squared()<90.0*90.0:
		var away := offset.normalized()
		if away.is_zero_approx(): away=feet.direction_to(nest)
		if away.is_zero_approx(): away=Vector2.RIGHT
		# 同时约束目标，避免在留出的间距上来回跨线。
		target += away*maxf(0.0,PASS_GAP-(target-feet).dot(away))
	if _stride<12.0: return target
	# 连续赶路时，路侧精灵沿原来的一侧活动，避免斜切进玩家前方。
	# 正面走向精灵仍然能追上；经过后立即恢复各自的漫游、追击和避让。
	var ahead := offset.dot(_heading)
	if ahead< -24 or ahead>145: return target
	var normal := _heading.orthogonal()
	var lateral := offset.dot(normal)
	if absf(lateral)<12.0 or absf(lateral)>105.0: return target
	normal *= signf(lateral)
	if (target-feet).dot(normal)>=PASS_GAP: return target
	# 巢点在同侧就向巢边收回。巢点在对面则沿原方向侧让，不横穿玩家的脚下。
	var anchor := target.lerp(nest,smoothstep(0,20,(nest-feet).dot(normal)))
	return anchor+normal*maxf(0.0,PASS_GAP-(anchor-feet).dot(normal))


func _roam(id: String, feet: Vector2, delta: float) -> void:
	var nest: Vector2 = _nests[id]
	var at: Vector2 = positions[id]
	var plan: Array = Habits.RHYTHM[id]
	var target := nest + _wander(id).limit_length(float(plan[0]))
	var speed := 68.0
	var newcomer := id.begins_with("ex")
	var passive := behavior(id)=="悠闲"
	var radius := 105.0 if newcomer else ALERT
	var curious := id in CURIOUS or Species.is_scarce(_zone, id)
	var regular := not _traces.spots.has(id)
	if not _motion.has(id):
		_motion[id] = Motion.new()
		_motion[id].next_rest = _clock+3.05+float(id.hash()%39)*.085
	var motion := _motion[id]
	# 跨出警戒圈后再走一段才解除。快速擦身时保留短暂反应，接触检测仍逐帧生效。
	var was_close: bool = _aware.get(id, false)
	var close := was_close
	if regular and _clock<_clear_until and (id in GUARDS or curious):
		close = false
	elif _clock >= motion.next_reaction:
		close = not passive and at.distance_to(feet) < (radius + RELEASE_MARGIN if was_close else radius)
		if close != was_close:
			motion.next_reaction = _clock + REACTION_INTERVAL
			motion.escape = Vector2.ZERO
			motion.focus = feet
	_aware[id] = close
	# 离玩家较远才停下。暂停期间冻结巡游相位，重新移动时从当前点继续。
	var shy_distance := 106 if _traces.spots.has(id) else 185
	if close or feet.distance_squared_to(nest)<shy_distance*shy_distance:
		motion.activity = ""
		motion.next_rest = maxf(motion.next_rest,_clock+1.3)
	elif not motion.activity.is_empty() and _clock>=motion.rest_end:
		motion.activity = ""
		motion.next_rest = _clock+float(plan[1])
	elif motion.activity.is_empty() and _clock>=motion.next_rest:
		motion.activity = plan[3]
		motion.rest_started = _clock
		motion.rest_end = _clock+float(plan[2])
	if not motion.activity.is_empty():
		motion.elapsed_rest += delta
		return
	if passive:
		speed = 46.0 if id == "reed" else 150.0
	elif curious:
		speed = 148.0 if id == "spark" else 24.0
	if close:
		# 只有转向目标滤去玩家轻微挪动。警戒和接触仍使用真实脚底。
		motion.focus = motion.focus.clamp(feet - FOOT_DRIFT, feet + FOOT_DRIFT)
		if id in GUARDS:
			target = nest + (motion.focus - nest).limit_length(72 if newcomer else 104)
			speed = 90.0
		elif curious:
			var approach := (motion.focus - nest).limit_length(48)
			target = nest + approach
			if _traces.spots.has(id) and target.distance_to(motion.focus)<36:
				# 从痕迹探头的个体隔一身位打量玩家，由玩家主动靠近。
				target = motion.focus + motion.focus.direction_to(at) * 36
		else:
			target = _evade(motion, at, nest, target, radius, 67.0 if newcomer else 100.0, delta)
			speed = 86.0
	if regular: target = _give_way(at,nest,target,feet)
	target = nest + (target-nest).limit_length(float(plan[0]))
	var next := _move(at, target, nest, speed * minf(delta, 0.25))
	positions[id] = next
	_turn_after_travel(id, motion, next.x - at.x)


func advance(delta: float, feet: Vector2, allow_encounter: bool) -> String:
	_clock += delta
	_track_walker(feet,delta,allow_encounter)
	_traces.update(self,feet,delta)
	var contact := ""
	var nearest := INF
	for id: String in _nests:
		if hidden_for.has(id):
			if _motion.has(id): _reset_creature(id)
			hidden_for[id] = maxf(0.0, hidden_for[id] - delta)
			if hidden_for[id] > 0.0 or feet.distance_to(_nests[id]) <= 115:
				continue
			hidden_for.erase(id)
			if is_present(id): _rare.scan(_hunt,_zone,id,feet.distance_to(_nests[id])<=225,_clock)
		if not is_present(id): continue
		var offset: Vector2 = positions[id]-feet
		_roam(id, feet, delta)
		if not allow_encounter: continue
		var distance := minf(offset.length_squared(),feet.distance_squared_to(positions[id]))
		if distance>=CONTACT*CONTACT or distance>=nearest: continue
		# 保留原有迎面接触与静观现身的判定。擦肩、撤离只认 20 像素内的实碰。
		if distance>DIRECT*DIRECT and not _traces.spots.has(id):
			if _clock<_clear_until or (_stride>=12.0 and _heading.dot(offset.normalized())<.8): continue
		contact=id
		nearest=distance
	_biology.step(self,delta)
	queue_redraw()
	return contact


func _draw() -> void:
	draw_texture_rect(ground_texture, MAP, false)
	_draw_habitat()
	for id: String in _nests:
		if is_present(id):
			_draw_creature(id, positions[id].round())
		elif not hidden_for.has(id):
			_traces.draw(self,id)
	_traces.draw_hint(self)


func _draw_habitat() -> void:
	pass


func _shadow(at: Vector2, width: float) -> void:
	draw_set_transform(at, 0, Vector2(width, 4))
	draw_circle(Vector2.ZERO, 1, Color("17244363"))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _glint(at: Vector2, length: int, ink: Color) -> void:
	var p := at.round()
	draw_rect(Rect2(p.x - length, p.y, 2 * length + 1, 2), ink)
	draw_rect(Rect2(p.x, p.y - length, 2, 2 * length + 1), ink)


func _shimmer(points: Array) -> void:
	# 反光先沿水纹拉开，再化成短小的十字高光。每个水面中心都避开岩石与桥墩。
	for i in points.size():
		var phase := TAU*(_clock*(.34+.03*(i%5))+i*.618)
		var light := sin(phase)
		if light<.16: continue
		var at: Vector2 = (points[i]+Vector2(5*cos(phase),sin(phase*2)*2)).round()
		var width := roundi(light*6)
		draw_rect(Rect2(at-Vector2(width,0),Vector2(2*width+1,2)),Color("d1ffff",light*.82))
		if light>.9: _glint(at,2+roundi((light-.9)*19),Color("ffffea",(light-.9)*10))


func _draw_creature(id: String, at: Vector2) -> void:
	var card: Dictionary = _rare.visible.get(id,{})
	var tex: Texture2D = field_texture(id) if card.is_empty() else card.tex
	var size := (tex.get_size() * float(SIZES[id]) / tex.get_height()).round()
	var aware: bool = _aware.get(id, false)
	var rise := 0.0
	match id:
		"ray": rise = 10 + sin(_clock * 3) * 5
		"reed": rise = maxf(0, sin(_clock * 7)) * (6 if aware else 2)
		"spark": rise = 20 * sin(PI * smoothstep(0.0, 0.54, fmod(_clock, 1.6)))
		"crag", "oat": rise = absf(sin(_clock * (11 if aware else 5))) * 2
		"ex16", "ex38", "ex31", "ex03", "ex21", "ex48": rise = 3 + 2 * sin(_clock * 4)
		"ex07", "ex11", "ex18", "tide", "ex46": rise = maxf(0, sin(_clock * 6)) * 5
		"ex14", "ex50", "ex26", "ember", "ex05", "ex12", "ex22", "ex41":
			rise = absf(sin(_clock * (10 if aware else 5))) * 2
		"ex04", "ex28", "ex49": rise = 6 + 4 * sin(_clock * 5)
		"ex17", "ex47", "ex15":
			rise = 10 * sin(PI * smoothstep(.08,.56,fmod(_route_clock(id),.95)))
	var rest: String = _motion[id].activity if _motion.has(id) else ""
	var age: float = _clock-_motion[id].rest_started if not rest.is_empty() else 0.0
	var tilt := .0
	var sign_x := 1.0 if _facing_right.get(id,false) else -1.0
	if not rest.is_empty():
		rise = 0.0
		match rest:
			"滑翔","振翅": rise = 8.0+4*sin(age*3)
			"觅食","理羽","藏食","探砂","拱土","啄木": tilt = sign_x*(.07+.14*absf(sin(age*4)))
			"守望","探头","鸣唱": rise = 2+sin(age*4)
			"小憩","暖爪","晒背": tilt = .03*sin(age*2)
			"蓄电","拍水": rise = maxf(0,2*sin(age*11))
			"辨向","搬运": tilt = .1*sin(age*5)
	if not card.is_empty(): Presence.ground(self,card,_nests[id],_clock)
	_shadow(at, size.x * 0.44)
	if _traces.visible.has(id): _traces.draw_reveal(self,id,at)
	if aware:
		draw_set_transform(at, 0, Vector2(1, 0.32))
		draw_arc(Vector2.ZERO, size.x * 0.48 + 4 + sin(_clock * 5), 0.0, TAU, 24, Color("fff5bb"), 3)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	var flip := -sign_x if card.is_empty() else Presence.mirror(card,sign_x>0)
	# 炭团獾、浪花獭两张本地幼体原图朝右，与跟随层使用同一基准。
	if card.is_empty() and id in ["ember","tide"]: flip = sign_x
	var origin := _biology.paint(self,id,tex,at,size,flip,rise,tilt,rest,age)
	if not card.is_empty(): Presence.glimmer(self,card,origin,size,_clock,false,true)
	var cue := origin + Vector2(ceilf(size.x * 0.5) + 4, -size.y + 7)
	if Species.is_scarce(_zone, id):
		_glint(cue, 4 if aware else 2, Color("ad652d"))
		_glint(cue - Vector2.ONE, 3 + roundi(sin(_clock * 6)), Color("fff9ac"))
		_glint(at - Vector2(size.x * 0.5, 12 + sin(_clock * 5) * 5), 2, Color("ffef7c"))
	elif aware and id in CURIOUS:
		_glint(cue, 3, Color("ad652d"))
		_glint(cue - Vector2.ONE, 2, Color("cdfff6"))
	elif aware and id in GUARDS:
		draw_rect(Rect2(cue - Vector2(3, 5), Vector2(7, 15)), Color("602945"))
		draw_rect(Rect2(cue - Vector2(1, 4), Vector2(3, 8)), Color("ff994d"))
		draw_rect(Rect2(cue + Vector2(-1, 6), Vector2(3, 3)), Color("fff2af"))
	elif aware:
		var tail := at - Vector2(sign_x * (size.x * 0.5 + 6), 12)
		for i in 2:
			draw_rect(Rect2((tail + Vector2(i * 3, i * 5)).round(), Vector2(7 - 2 * i, 2)), Color("e4ffff"))


static func field_texture(id: String) -> Texture2D:
	return Roster.texture(Forms.art(id,0))
