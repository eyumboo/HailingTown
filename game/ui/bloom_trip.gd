extends RefCounted
## 巨兽腹地。只保存站点真值，主角在珊瑚墓园的落脚点始终由外层持有。
const MAP := "res://world/bloom/layout.gd"
const ROOMS := ["侧鳃浅滩", "萤菌共生林", "蜜脉巢室"]
const LOOT := [{"tonic":3,"revive":2}, {"group":3,"cleanse":2}, {"crystal":2,"net":3}]
const Supplies := preload("res://core/supplies.gd")
const STEP := {KEY_W:Vector2.UP,KEY_A:Vector2.LEFT,KEY_S:Vector2.DOWN,KEY_D:Vector2.RIGHT,
	KEY_UP:Vector2.UP,KEY_LEFT:Vector2.LEFT,KEY_DOWN:Vector2.DOWN,KEY_RIGHT:Vector2.RIGHT}
const ACCEPT := [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
const SPEED := 269.0
const REACH := 74.0
const POOL := Vector2(63,47)
const PARTY := Rect2(906,20,104,46)
const BAG := Rect2(1018,20,104,46)
const EXIT := Rect2(1130,20,130,46)
const USE := Rect2(966,636,290,60)
const OK := Rect2(695,445,236,53)
const CANCEL := Rect2(949,445,137,53)
const CCW := Rect2(214,446,132,49)
const CW := Rect2(358,446,132,49)

var active := false
var room := 0
var pos := Vector2.ZERO
var pending := ""

var layout
var sites: Dictionary = {}
var clock := 0.0
var look := 3
var walking := false
var travel := 0.0
var trail: Array[Vector2] = []
var path := PackedVector2Array()
var destination := ""
var pointer := Vector2(-1,-1)
var dialog := ""
var dial := 2
var breath := 0.0
var step := 0
var feedback := ""
var effect := ""
var replay := false
var age := 0.0
var message := ""
var time_left := 0.0
var _held := {}
var _distance := 0.0
var _view
var _voice


func enter(c) -> void:
	if active: return
	if layout == null: layout = load(MAP)
	var m: Dictionary = c.journey.marks
	active = true
	pending = ""
	clock = 0.0
	pointer = Vector2(-1,-1)
	var deepest := 2 if m.has("bloom_elite") else (1 if both(m,0) else 0)
	_arrive(deepest, "start")
	if m.has("bloom_net"): _note("水又漫上了旧痕。去网边听鲸歌，或找双生兰挑战。")
	elif m.has("bloom_boss"): _note("双生兰让出了水口。去右边解开旧网。")
	elif room == 0: _note("水线还在高处，脚下却干了。去两侧查看水痕。")


func leave(_c) -> void:
	active = false
	pending = ""
	_stop()
	_silence()
	dialog = ""
	effect = ""
	time_left = 0.0
	message = ""
	trail.clear()
	sites = {}


func _stop() -> void:
	_held.clear()
	path.clear()
	destination = ""
	walking = false


func _arrive(index: int, via: String) -> void:
	_stop()
	dialog = ""
	room = index
	sites = layout.sites(room)
	pos = sites[via]
	look = 3 if via == "start" else 0
	travel = 0.0
	effect = "enter"
	age = 0.0
	time_left = 0.0
	_seed_trail()


func _seed_trail() -> void:
	# 出入口先在同一块可站立地面上给首发伙伴找个落脚点，之后只跟随脚印。
	trail.assign([pos])
	_distance = 0.0
	for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
		var distance := 0.0
		while distance < 49.0 and layout.walkable(room,pos+dir*(distance+1.0)):
			distance += 1.0
		if distance > _distance:
			_distance = distance
			trail.assign([pos+dir*distance,pos])
		if _distance >= 49.0: break


func _track() -> void:
	_distance += pos.distance_to(trail.back())
	trail.append(pos)
	while trail.size() >= 2 and _distance > 49.0:
		var d := trail[0].distance_to(trail[1])
		if _distance-d >= 49.0:
			_distance -= d
			trail.pop_front()
		else:
			trail[0] = trail[0].move_toward(trail[1],_distance-49.0)
			_distance = 49.0


func _note(text: String) -> void:
	message = text
	time_left = 3.7


func _cue(c, id: String) -> void:
	if c.has_method("_cue"): c._cue(id)


func both(m: Dictionary, index: int) -> bool:
	return m.has("bloom_%d_left"%index) and m.has("bloom_%d_right"%index)


func flag(site: String) -> String:
	match site:
		"chest": return "bloom_chest_%d"%room
		"left","right": return "bloom_%d_%s"%[room,site]
		_: return "bloom_"+site


func locked(m: Dictionary, site: String) -> String:
	if site == "next" and room == 0 and not both(m,0): return "先对照左右两道水痕，疏通鳃渠。"
	if site in ["next","elite"] and room == 1 and not both(m,1): return "先从两侧送出孢子，让卷叶在井口合拢。"
	if site == "next" and room == 1 and not m.has("bloom_elite"): return "守桥的精英还在井边。去桥心迎战。"
	if site == "net" and not m.has("bloom_boss"): return "双生兰拦住了网结。先去巢心与它交手。"
	if site == "boss" and m.has("bloom_boss") and not m.has("bloom_net"): return "双生兰退开了。先去右边解救网里的卵。"
	return ""


func objective(m: Dictionary) -> String:
	if room < 2 and not both(m,room):
		var n := int(m.has(flag("left"))) + int(m.has(flag("right")))
		return ("疏通两侧鳃渠" if room == 0 else "让两侧卷叶搭桥") + "   %d / 2"%n
	if room == 0: return "沿水流向上，进入萤菌共生林"
	if room == 1: return "穿过叶桥，进入蜜脉巢室" if m.has("bloom_elite") else "到桥心迎战守桥精英"
	if not m.has("bloom_boss"): return "迎战守护卵群的双生兰"
	if not m.has("bloom_net"): return "到右侧水口解开旧渔网"
	return "鲸歌已归   ·   可重听或挑战双生兰"


func title(m: Dictionary, site: String) -> String:
	match site:
		"start": return "回到岸上" if room == 0 else "返回"+ROOMS[room-1]
		"next": return ROOMS[room+1]
		"left","right":
			return ("左" if site == "left" else "右") + ("侧水痕" if room == 0 else "侧孢囊")
		"chest": return "空贝箱" if m.has(flag(site)) else "拾潮贝箱"
		"elite": return "守桥精英"
		"boss": return "挑战双生兰" if m.has("bloom_net") else "悬蜜双生兰"
		"net": return "重听鲸歌" if m.has("bloom_net") else "旧渔网"
	return ""


func loot_text() -> String:
	var names := PackedStringArray()
	for item in LOOT[room]:
		names.append("%s ×%d"%[Supplies.name_of(item),LOOT[room][item]])
	return "   ".join(names)


func settle(c, win: bool) -> void:
	if not active or pending == "": return
	var kind := pending
	pending = ""
	_stop()
	if not win:
		c._bloom_exit()
		return
	# 参战、战斗奖励、胜利标记都由外层在调用前结算。这里不重复派发。
	c._bloom_save()
	match kind:
		"elite": _note("精英收起了刺。叶桥尽头，最后一洼水正往下漏。")
		"boss": _note("双生兰低下花冠，花须牵到右侧的旧网。卵还在里面！")
		"hard": _note("花须轻轻碰了碰你的手。想再切磋，随时都能来。")
	effect = "win"
	age = 0.0


func _near(site: String) -> bool:
	var target: Vector2 = sites[site]
	return pos.distance_to(target) <= REACH and _clear(pos,target)


func _clear(from: Vector2, to: Vector2) -> bool:
	var d := from.distance_to(to)
	for i in range(1,ceili(d)):
		if not layout.walkable(room,from.move_toward(to,i)): return false
	return true


func nearest() -> String:
	var best := ""
	var distance := REACH+1.0
	for site in sites:
		var d := pos.distance_to(sites[site])
		if d < distance and _near(site):
			best = site
			distance = d
	return best


func actor_box(retired: bool) -> Rect2:
	return Rect2(sites.boss-Vector2(198 if retired else 144,204),Vector2(288,204))


func label_box(site: String) -> Rect2:
	var p: Vector2 = sites[site]
	if site == "start": p += Vector2(0,26)
	elif site == "next": p -= Vector2(0,66)
	elif site == "boss": p += Vector2(0,24)
	else: p -= Vector2(0,78 if site == "elite" else 65)
	# 贴近地标时为人物、伙伴让位。显示和命中测试使用同一个矩形。
	var hero := Rect2(pos-Vector2(32,80),Vector2(64,85))
	var pet := Rect2(trail.front()-Vector2(32,66),Vector2(64,70)) if not trail.is_empty() else hero
	var side := 1 if p.x >= pos.x else -1
	var box := Rect2()
	for shift in [0,115*side,-115*side,173*side,-173*side]:
		box = Rect2(Vector2(clampf(p.x+shift-62,12,1144),clampf(p.y-15,79,597)),Vector2(124,30))
		if not box.intersects(hero) and not box.intersects(pet): break
	return box


func hit_site(p: Vector2, retired: bool) -> String:
	for site in sites:
		if label_box(site).has_point(p): return site
		if site == "boss" and actor_box(retired).grow(-14).has_point(p): return site
		if site == "net" and retired and (sites[site]+POOL-Vector2(0,25)).distance_to(p) < 51.0: return site
		if site == "elite" and Rect2(sites[site]-Vector2(75,59),Vector2(150,63)).has_point(p): return site
		if Rect2(sites[site]-Vector2(34,52),Vector2(68,66)).has_point(p): return site
	return ""


func _from_edge(goal: Vector2) -> PackedVector2Array:
	# 键盘滑到尖角时，脚下虽可站立，但最近的寻路网格偶尔在拐角另一面。
	# 沿同侧的干地先退一小步；这一步也纳入路径，不能瞬移或穿井。
	for i in 8:
		var from := pos + Vector2.from_angle(i*PI/4.0)*9.0
		if not layout.walkable(room,from) or not _clear(pos,from): continue
		var onward: PackedVector2Array = layout.path(room,from,goal)
		if onward.is_empty(): continue
		onward.insert(0,from)
		return onward
	return PackedVector2Array()


func _walk_to(c, point: Vector2, site: String) -> void:
	_stop()
	time_left = 0.0
	if site != "" and _near(site):
		_inspect(c,site)
		return
	var goal: Vector2 = point if site == "" else sites[site]
	# 点地标时尽量从侧面停下，放水、开箱和托卵时人物不会盖住机关。
	if site in ["chest","left","right","net"]:
		var side := 1 if goal.x < 640 else -1
		for shift in [Vector2(side*56,10),Vector2(-side*56,10),Vector2(side*48,-16)]:
			var at: Vector2 = goal+shift
			if not layout.walkable(room,at) or not _clear(at,goal): continue
			path = layout.path(room,pos,at)
			if not path.is_empty(): break
	if path.is_empty(): path = layout.path(room,pos,goal)
	if path.is_empty(): path = _from_edge(goal)
	if path.is_empty():
		_note("沿亮起的叶脉走，换个落脚点试试。")
		return
	destination = site


func _move(c, dt: float) -> void:
	var dir := Vector2.ZERO
	for k in _held.keys():
		# 在混音器或其他上层窗口松开了正在按住的实体按键。
		if _held[k] and not Input.is_key_pressed(k):
			_held.erase(k)
		else: dir += STEP[k]
	dir = dir.normalized()
	var old := pos
	var budget := SPEED*minf(dt,0.12)
	while budget > 0.001:
		var before := pos
		var length := minf(3.0,budget)
		if not dir.is_zero_approx():
			pos = layout.slide(room,pos,dir*length)
		elif not path.is_empty():
			var next := pos.move_toward(path[0],length)
			if not layout.walkable(room,next):
				_stop()
				break
			pos = next
			if pos.is_equal_approx(path[0]): path.remove_at(0)
		else: break
		var d := pos.distance_to(before)
		if d > 0.0001: _track()
		budget -= length
		if destination in ["boss","elite","next","start"] and pos.distance_to(sites[destination]) < 44.0 and _near(destination):
			path.clear()
			break
	walking = not pos.is_equal_approx(old)
	if walking:
		travel += pos.distance_to(old)
		var v := pos-old
		if absf(v.x) > absf(v.y): look = 2 if v.x > 0 else 1
		else: look = 0 if v.y > 0 else 3
	if destination != "" and path.is_empty():
		var site := destination
		destination = ""
		if _near(site): _inspect(c,site)


func tick(c, dt: float) -> void:
	if not active or pending != "": return
	clock += dt
	time_left = maxf(0.0,time_left-dt)
	age += dt
	if effect == "song":
		if _voice != null: _voice.advance(c,age)
		if age >= 5.4: _end_song()
	elif dialog != "":
		breath += dt
	else:
		_move(c,dt)


func input(c, event: InputEvent) -> bool:
	if not active: return false
	if pending != "": return true
	if event is InputEventMouse: pointer = event.position
	if event is InputEventKey:
		var key: int = event.keycode if event.keycode else event.physical_keycode
		if not event.pressed:
			_held.erase(key)
			return true
		if event.echo: return true
		if effect == "song":
			if key == KEY_ESCAPE: _end_song()
		elif dialog != "": _dialog_input(c,key,Vector2(-1,-1))
		elif key in STEP:
			path.clear()
			destination = ""
			_held[key] = Input.is_key_pressed(key)
		elif key in ACCEPT: _inspect(c,nearest())
		elif key in [KEY_P,KEY_I,KEY_ESCAPE]: _menu(c,key)
	elif event is InputEventMouseButton and event.pressed:
		if event.double_click: return true
		var right: bool = event.button_index == MOUSE_BUTTON_RIGHT
		if not right and event.button_index != MOUSE_BUTTON_LEFT: return true
		if effect == "song":
			if right or EXIT.has_point(pointer): _end_song()
		elif dialog != "": _dialog_input(c,KEY_ESCAPE if right else 0,pointer)
		elif right: _stop()
		elif PARTY.has_point(pointer): _menu(c,KEY_P)
		elif BAG.has_point(pointer): _menu(c,KEY_I)
		elif EXIT.has_point(pointer): _menu(c,KEY_ESCAPE)
		elif USE.has_point(pointer): _inspect(c,nearest())
		elif pointer.y >= 79 and pointer.y < 632:
			_walk_to(c,pointer,hit_site(pointer,c.journey.marks.has("bloom_boss")))
	return true


func _menu(c, key: int) -> void:
	_stop()
	match key:
		KEY_P: c._bloom_party()
		KEY_I: c._bloom_bag()
		KEY_ESCAPE: c._bloom_exit()


func _inspect(c, site: String) -> void:
	_stop()
	var m: Dictionary = c.journey.marks
	if site == "" or not _near(site):
		_note("点画面上的地标，或走近后按 Enter。")
		return
	var block := locked(m,site)
	if block != "":
		_note(block)
		return
	if m.has(flag(site)) and site in ["left","right","elite","chest"]:
		match site:
			"left","right": _note("水没过了旧痕，鳃片正慢慢摆动。" if room == 0 else "叶尖已经展开，孢子还在随呼吸起伏。")
			"elite": _note("守桥的精英让开了。沿叶脉往上走吧。")
			"chest": _note("贝箱已空。珍珠层映着你的影子。")
		return
	var toward: Vector2 = sites[site]-pos
	if absf(toward.x) > absf(toward.y): look = 2 if toward.x > 0 else 1
	else: look = 0 if toward.y > 0 else 3
	dialog = site
	feedback = ""
	breath = 0.0
	step = 0
	dial = 2
	time_left = 0.0


func flow() -> int:
	return 1 if dialog == "left" else 3


func gust() -> float:
	# 第一次错过后还有一阵呼气，第二阵停在峰顶，慢读和单手操作也能完成。
	var t := breath if breath < 2.8 else minf(1.0,breath-2.8)
	return smoothstep(0.0,1.0,t) * (1.0-smoothstep(1.8,2.8,t))


func _dialog_input(c, key: int, point: Vector2) -> void:
	if key in [KEY_ESCAPE,KEY_BACKSPACE] or CANCEL.has_point(point):
		dialog = ""
		return
	var m: Dictionary = c.journey.marks
	if room == 0 and dialog in ["left","right"]:
		var dir := 0
		if key in [KEY_LEFT,KEY_A] or CCW.has_point(point): dir = -1
		if key in [KEY_RIGHT,KEY_D] or CW.has_point(point): dir = 1
		if dir:
			dial = posmod(dial+dir,4)
			feedback = ""
			return
	if key not in ACCEPT and not OK.has_point(point): return
	var site := dialog
	match site:
		"start":
			if room == 0: c._bloom_exit()
			else: _arrive(room-1,"next")
		"next":
			_arrive(room+1,"start")
			c._bloom_save()
		"left","right":
			if room == 0 and dial != flow():
				feedback = "水又退了。把蓝色鳃片对准金色水痕。"
				return
			if room == 1 and gust() < 0.75:
				feedback = "孢子落回囊里。等风托起它再送一次。"
				return
			_commit(c,site)
			_cue(c,"water" if room == 0 else "sonar")
			if room == 0: _note("两股水流汇进了上游的气管。" if both(m,0) else "清水越过浅滩。另一侧的水声还很轻。")
			else: _note("两片叶尖接上了！去桥心迎战守桥精英。" if both(m,1) else "卷叶伸到井心，还差另一侧的孢子。")
		"elite","boss":
			var kind := "hard" if site == "boss" and m.has("bloom_net") else site
			if c._bloom_fight(kind):
				pending = kind
				dialog = ""
			else:
				dialog = ""
				_note("暂时无法出战。先用 P 查看队伍，或按 I 使用药品。")
		"chest":
			if not c.journey._receive(LOOT[room]):
				feedback = "背包数量已满，腾出位置再来。"
				return
			_commit(c,site)
			_note("打开贝箱，获得   "+loot_text())
			_cue(c,"chest")
		"net":
			replay = m.has("bloom_net")
			if not replay:
				if step < 2:
					step += 1
					breath = 0.0
					_cue(c,"water")
					return
				c.journey.heal()
				_commit(c,site)
			dialog = ""
			effect = "song"
			age = 0.0
			_voice = load("res://ui/bloom_call.gd").new()
			_voice.advance(c,age)


func _commit(c, site: String) -> void:
	c.journey.marks[flag(site)] = true
	dialog = ""
	effect = site
	age = 0.0
	c._bloom_save()


func _silence() -> void:
	if _voice != null:
		_voice.stop()
		_voice = null


func _end_song() -> void:
	_silence()
	effect = ""
	_note("第三声越过了礁岸。卵随水漂起，双生兰守在窝边。")


func draw(c) -> void:
	if not active: return
	if _view == null: _view = load("res://ui/bloom_scene.gd").new()
	_view.draw(c,self)
