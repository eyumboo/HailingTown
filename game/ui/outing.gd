extends "res://ui/station_skin.gd"

const Explorer = preload("res://core/explorer.gd")
const Journey = preload("res://core/journey.gd")
const Meadow = preload("res://world/meadow.gd")
const HARBOR := preload("res://world/harbor.png")
const TRAVELERS := preload("res://ui/travelers.png")
const PORTRAITS := [Rect2(254, 96, 458, 535), Rect2(785, 96, 458, 535)]
const HEROES := ["a1", "c2"]
const START := Rect2(501, 556, 278, 67)
const LEAVE := Rect2(1148, 28, 104, 46)
const Showcase = preload("res://battle/showcase.gd")
const BOSS_KEY := Rect2(231,24,118,52)
const HALL_KEY := Rect2(361,24,121,52)
const FOLIO := Rect2(32,28,243,51)
const ROAD_KEY := Rect2(494,24,190,52)
const TEAM_KEY := Rect2(696,24,129,52)
const EAST := Vector2(1457,521)
const MATCH_KEY := Rect2(837, 24, 155, 52)
const MAP_KEY := Rect2(1004, 24, 120, 52)
const MENU_KEY := Rect2(1136, 24, 120, 52)
const MAP_BOX := Rect2(82, 97, 792, 528)
const CLOSE_MAP := Rect2(907, 553, 266, 66)
const PAUSE_ITEMS := ["继续漫步", "重新选角", "退出游戏"]

enum Mode { SELECT, WALK, MAP, PAUSE, DUEL, PARTY, BRIEF, GALLERY }
var previous_mode := Mode.SELECT
var challenge
var gallery
var marks := {}
var folio_at := 0
var journey := Journey.new()
var team_panel
var grace := 0.0
var save_time := 0.0
var message := ""
var message_time := 0.0
var mode := Mode.SELECT
var choice := 0
var pause_choice := 0
var explorer: Explorer
var duel
var places: Array = []
var chart_index := 0
var clock := 0.0
var elapsed := 0.0
var pointer := Vector2(-10, -10)
var show_help := false
var wide_view := false
var area := ""


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	get_window().title = "海铃镇  ·  灯塔寄居蟹"
	journey.restore(get_tree().root.get_meta("journey_file",Journey.DEFAULT_FILE))
	choice = HEROES.find(journey.hero)
	wide_view = journey.wide


func _save() -> void:
	if explorer == null or mode == Mode.SELECT or (gallery != null and previous_mode == Mode.SELECT): return
	journey.feet = explorer.player.position
	journey.hero = HEROES[choice]
	journey.wide = wide_view
	journey.save()
	save_time = 0


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_save()
		if is_instance_valid(gallery) and gallery.is_inside_tree(): _store_review()


func _exit_tree() -> void:
	if is_instance_valid(explorer) and is_instance_valid(explorer.player): _save()


func _notice(text: String) -> void:
	message = text
	message_time = 3.8
	queue_redraw()


func _process(delta: float) -> void:
	clock += delta
	elapsed += delta
	if mode == Mode.WALK:
		grace = maxf(0,grace-delta)
		save_time += delta
		if save_time >= 2: _save()
		if message_time > 0:
			message_time -= delta
			if message_time <= 0: queue_redraw()
		var feet: Vector2 = explorer.player.position
		if journey.meadow:
			var contact: String = explorer.coast.advance(delta,feet,grace <= 0)
			if not contact.is_empty():
				_start_match(contact)
				return
		var portal := Meadow.EXIT if journey.meadow else EAST
		if feet.distance_to(portal) < 25 and grace <= 0:
			_travel()
			return
		if journey.meadow or feet.distance_to(portal) < 740: queue_redraw()
		var location: String = explorer.town.area_at(explorer.player.position)
		if area != location or (show_help and elapsed > 9.0):
			area = location
			show_help = show_help and elapsed <= 9.0
			queue_redraw()
	elif mode == Mode.SELECT or mode == Mode.MAP:
		queue_redraw()


func _nearest_place() -> int:
	var index := 0
	var nearest := INF
	for i in places.size():
		var distance := explorer.player.position.distance_squared_to(places[i].pos)
		if distance < nearest:
			nearest = distance
			index = i
	return index


func _switch(next: Mode) -> void:
	elapsed = 0.0
	mode = next
	show_help = false
	if explorer != null:
		explorer.set_active(mode == Mode.WALK)
		explorer.visible = mode in [Mode.WALK,Mode.MAP,Mode.PAUSE,Mode.PARTY]
	if mode == Mode.MAP:
		chart_index = _nearest_place()
	elif mode == Mode.PAUSE:
		pause_choice = 0
	queue_redraw()


func _embark() -> void:
	var resume: bool = journey.loaded and explorer == null and HEROES[choice] == journey.hero
	if explorer == null:
		explorer = Explorer.new()
		explorer.name = "Explorer"
		get_tree().current_scene.add_child(explorer)
	explorer.start(HEROES[choice])
	if not resume:
		journey.meadow = false
		journey.feet = explorer.home.spawn_position()
		journey.heal()
	explorer.visit(journey.meadow,journey.feet,journey.cooldowns)
	_set_view(wide_view)
	_enter_map()
	show_help = true
	if not journey.error.is_empty(): _notice(journey.error)
	elif resume: _notice("已继续上次旅行")


func _enter_map() -> void:
	area = explorer.town.area_at(explorer.player.position)
	places = explorer.town.landmarks()
	grace = 1.5
	_switch(Mode.WALK)
	_save()


func _travel() -> void:
	journey.meadow = not journey.meadow
	if not journey.meadow:
		journey.heal()
		journey.cooldowns.clear()
	explorer.visit(journey.meadow,Vector2(130,440) if journey.meadow else Vector2(1340,524),journey.cooldowns)
	_enter_map()
	_notice("接触精灵开始战斗    ·    M 查看栖息地" if journey.meadow else "回到海铃镇，所有伙伴已恢复 HP")


func _review_file() -> String:
	if get_tree().root.has_meta("journey_file"):
		return get_tree().root.get_meta("review_file","")
	return "user://folio-review.cfg"


func _store_review() -> void:
	folio_at = gallery.selected
	var path := _review_file()
	if path.is_empty(): return
	var config := ConfigFile.new()
	config.set_value("exhibit","marks",marks)
	config.set_value("exhibit","last",folio_at)
	if config.save(path) != OK:
		push_warning("精灵展厅验收标记保存失败")


func _enter_gallery() -> void:
	previous_mode = mode
	var path := _review_file()
	var config := ConfigFile.new()
	if not path.is_empty() and FileAccess.file_exists(path) and config.load(path) == OK:
		var saved: Variant = config.get_value("exhibit","marks",{})
		if saved is Dictionary:
			for id in saved:
				if saved[id] in [0,1,2]: marks[id] = saved[id]
		var last: Variant = config.get_value("exhibit","last",0)
		if last is int: folio_at = clampi(last,0,49)
	_switch(Mode.GALLERY)
	gallery = preload("gallery.gd").new()
	add_child(gallery)
	gallery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gallery.closed.connect(_close_gallery)
	gallery.changed.connect(_store_review)
	gallery.trial_requested.connect(_try_sample)
	gallery.setup(Showcase.entries(),marks,folio_at)


func _close_gallery() -> void:
	_store_review()
	gallery.queue_free()
	gallery = null
	grace = 1.0
	_switch(previous_mode)


func _try_sample(index: int) -> void:
	_store_review()
	gallery.hide()
	_create_duel()
	duel.start_trial(Showcase.sample(index))


func _challenge() -> void:
	if challenge == null:
		challenge = preload("challenge.gd").new()
		challenge.journey = journey
		add_child(challenge)
		challenge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		challenge.enter.connect(_challenge_boss)
		challenge.closed.connect(_leave_challenge)
		challenge.manage.connect(_open_party)
	challenge.show()
	challenge.queue_redraw()
	_switch(Mode.BRIEF)


func _leave_challenge() -> void:
	challenge.queue_free()
	challenge = null
	_enter_map()


func _challenge_boss() -> void:
	challenge.hide()
	_save()
	_create_duel()
	duel.start_boss(journey.party)
	duel.boss_finished.connect(_settle_boss)


func _settle_boss(state: Dictionary) -> void:
	duel.summary = journey.finish_boss(state)
	duel.xp_report = journey.last_report
	_save()


func _create_duel() -> void:
	_switch(Mode.DUEL)
	duel = load("res://ui/duel_view.gd").new()
	add_child(duel)
	duel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	duel.return_requested.connect(_back_to_town)


func _open_party() -> void:
	if challenge != null: challenge.hide()
	_switch(Mode.PARTY)
	team_panel = preload("party_view.gd").new()
	add_child(team_panel)
	team_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	team_panel.browse(journey)
	team_panel.changed.connect(_save)
	team_panel.closed.connect(_close_party)


func _close_party() -> void:
	team_panel.queue_free()
	team_panel = null
	if challenge != null: _challenge()
	else: _switch(Mode.WALK)


func _start_match(species := "") -> void:
	if mode != Mode.WALK:
		return
	_save()
	_create_duel()
	if not species.is_empty():
		duel.start_wild(journey.party,species)
		duel.wild_finished.connect(_settle)


func _settle(state: Dictionary) -> void:
	duel.summary = journey.finish(state)
	duel.xp_report = journey.last_report
	if state.outcome == "lost":
		journey.cooldowns.clear()
		explorer.visit(false,journey.feet,journey.cooldowns)
	_save()


func _back_to_town() -> void:
	var note: String = duel.summary
	duel.hide()
	duel.queue_free()
	duel = null
	if gallery != null:
		_switch(Mode.GALLERY)
		gallery.show()
		gallery.queue_redraw()
		return
	if challenge != null:
		_challenge()
		return
	_enter_map()
	if not note.is_empty(): _notice(note)


func _set_view(wide: bool) -> void:
	# 两档均为整数倍，避免缩放过程中角色的像素忽粗忽细。
	wide_view = wide
	explorer.camera.zoom = Vector2.ONE if wide else Vector2(2,2)
	explorer.camera.force_update_scroll()


func _pause_action() -> void:
	match pause_choice:
		0: _switch(Mode.WALK)
		1:
			_save()
			_switch(Mode.SELECT)
		2:
			_save()
			get_tree().quit()


func _card(i: int) -> Rect2:
	return Rect2(368 + 284*i, 181 - (10 if i == choice else 0), 260, 345)


func _menu_item(i: int) -> Rect2:
	return Rect2(467, 286 + i*73, 346, 56)


func _map_line(i: int) -> Rect2:
	return Rect2(902, 188 + i*50, 278, 44)


func _on_chart(pos: Vector2) -> Vector2:
	return MAP_BOX.position + pos * MAP_BOX.size / HARBOR.get_size()


func _point(event: InputEventMouse, click: bool) -> void:
	if mode == Mode.PAUSE or (mode == Mode.WALK and (event.position.y < 82 or pointer.y < 82)):
		queue_redraw()
	pointer = event.position
	match mode:
		Mode.SELECT:
			for i in 2:
				if _card(i).has_point(pointer):
					choice = i
					if click:
						_embark()
					return
			if click and FOLIO.has_point(pointer): _enter_gallery()
			elif click and START.has_point(pointer):
				_embark()
			elif click and LEAVE.has_point(pointer):
				get_tree().quit()
		Mode.WALK:
			if click:
				if MENU_KEY.has_point(pointer): _switch(Mode.PAUSE)
				elif BOSS_KEY.has_point(pointer): _challenge()
				elif HALL_KEY.has_point(pointer): _enter_gallery()
				elif ROAD_KEY.has_point(pointer): _travel()
				elif TEAM_KEY.has_point(pointer): _open_party()
				elif MAP_KEY.has_point(pointer): _switch(Mode.MAP)
				elif MATCH_KEY.has_point(pointer): _start_match()
		Mode.MAP:
			for i in places.size():
				if _map_line(i).has_point(pointer) or pointer.distance_to(_on_chart(places[i].pos)) < 19:
					chart_index = i
			if click and CLOSE_MAP.has_point(pointer): _switch(Mode.WALK)
		Mode.PAUSE:
			for i in PAUSE_ITEMS.size():
				if _menu_item(i).has_point(pointer):
					pause_choice = i
					if click:
						_pause_action()
					return


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if mode == Mode.BRIEF:
		challenge.handle(event)
		return
	if mode == Mode.GALLERY:
		gallery.handle(event)
		return
	if mode == Mode.DUEL:
		duel.handle_input(event)
		return
	if mode == Mode.PARTY:
		team_panel.handle_input(event)
		return
	if event is InputEventMouseMotion:
		_point(event, false)
		return
	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_LEFT:
			_point(event, true)
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	pointer = Vector2(-10, -10)
	queue_redraw()
	var key: int = event.keycode
	var accept := key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	var backward := key in [KEY_LEFT, KEY_UP, KEY_A, KEY_W]
	var forward := key in [KEY_RIGHT, KEY_DOWN, KEY_D, KEY_TAB]
	match mode:
		Mode.SELECT:
			if backward or forward: choice = 1-choice
			if key in [KEY_1, KEY_2]: choice = key-KEY_1
			if key == KEY_V: _enter_gallery()
			elif accept: _embark()
			elif key == KEY_ESCAPE: get_tree().quit()
		Mode.WALK:
			if key == KEY_ESCAPE: _switch(Mode.PAUSE)
			elif key == KEY_J: _challenge()
			elif key == KEY_V: _enter_gallery()
			elif key == KEY_G: _travel()
			elif key == KEY_P: _open_party()
			elif key == KEY_B: _start_match()
			elif key in [KEY_M, KEY_TAB]: _switch(Mode.MAP)
			elif key == KEY_Z: _set_view(not wide_view)
			elif key == KEY_H:
				show_help = not show_help
				elapsed = 0
		Mode.MAP:
			if key in [KEY_ESCAPE, KEY_M, KEY_TAB] or accept: _switch(Mode.WALK)
			elif (forward or backward) and not places.is_empty():
				chart_index = posmod(chart_index + (1 if forward else -1), places.size())
		Mode.PAUSE:
			if key == KEY_ESCAPE: _switch(Mode.WALK)
			elif forward or backward:
				pause_choice = posmod(pause_choice + (1 if forward else -1), PAUSE_ITEMS.size())
			elif accept: _pause_action()


func _draw() -> void:
	if mode in [Mode.DUEL,Mode.PARTY,Mode.GALLERY,Mode.BRIEF]:
		return
	if mode == Mode.SELECT:
		_draw_station()
		return
	if mode == Mode.WALK:
		_draw_walk()
	else:
		draw_rect(VIEW, Color("081d37a8"))
		match mode:
			Mode.MAP: _draw_chart()
			Mode.PAUSE: _draw_pause()


func _button(box: Rect2, label: String, active: bool, size_px := 23) -> void:
	var fill := GOLD if active else BLUE
	panel(box, fill, WHITE if active else Color("739699"))
	caption(label, box.get_center(), size_px, INK if active else PAPER)
	if active:
		for side in [-1, 1]:
			diamond(box.get_center()+Vector2(side*(box.size.x/2-28), 0), 5, BRASS)


func _draw_station() -> void:
	var scroll := 86 + roundi(20*sin(clock*0.17))
	draw_texture_rect_region(HARBOR, VIEW, Rect2(0, scroll, 1536, 864))
	draw_rect(VIEW, Color("0b27475d"))
	draw_primitive(PackedVector2Array([Vector2.ZERO, Vector2(1280,0), Vector2(1280,720), Vector2(0,720)]),
		PackedColorArray([Color("071c423f"), Color("071c423f"), Color("071c42a5"), Color("071c42a5")]),
		PackedVector2Array())
	for i in 29:
		var p := Vector2(fposmod(173*i + clock*7,1280), fposmod(i*i*59 - clock*13,720))
		star(p, 3 + i%4, Color(1,0.93,0.62,0.55+0.38*sin(clock*2+i*31)))
	# 两张试稿仅取人物区域，保留选角与职业无关的规则。
	panel(Rect2(466, 29, 348, 89), BLUE)
	for side in [-1, 1]:
		var x: int = 640+side*139
		star(Vector2(x,72), 11, GOLD)
		diamond(Vector2(x+side*15,72), 3, PAPER)
	caption("海 铃 镇", Vector2(640,73), 56, PAPER, title_face, 4)
	caption("选择主角", Vector2(640,140), 23, WHITE, heavy, 6)
	for i in 2:
		var box := _card(i)
		var pos := box.get_center()
		var active := i == choice
		var color := GOLD if active else Color("9faeae")
		var stripe := SEA if active else BLUE
		if active:
			plaque(box.grow(5), Color("ffe39a"), 17)
		panel(box, PAPER, color)
		var portrait := Rect2(box.position + Vector2(13,8), Vector2(234,273))
		draw_texture_rect_region(TRAVELERS, portrait, PORTRAITS[i])
		plaque(Rect2(box.position + Vector2(6,275), Vector2(box.size.x-12,64)), stripe, 8)
		draw_rect(Rect2(box.position + Vector2(5,275), Vector2(box.size.x-10,3)), INK)
		caption(["男主", "女主"][i], pos + Vector2(0,134), 25, WHITE)
		for sign_dir in [-1,1]:
			diamond(pos+Vector2(sign_dir*79,134), 5, color)
		if active:
			var emblem := box.position + Vector2(20,23)
			diamond(emblem, 31, INK)
			diamond(emblem, 27, GOLD)
			diamond(emblem, 24, BLUE)
			bell(emblem + Vector2(0,roundf(2*sin(4*clock))), 2)
		else:
			plaque(box.grow(-4), Color("112b452a"))
	var resume: bool = journey.loaded and explorer == null and HEROES[choice] == journey.hero
	_button(START, "继续旅行" if resume else "出 发", true, 28)
	if journey.loaded and explorer == null:
		var info := ("滨海草原" if journey.meadow else "海铃镇")+"   ·   收集 %d / 6" % journey.collection().size()
		caption(info if resume else "共用队伍，从海铃镇出发",Vector2(640,535),18,WHITE,heavy,5)
	if START.has_point(pointer):
		draw_rect(START.grow(-10), Color("fff5ce60"), 2)
	panel(FOLIO, SEA if FOLIO.has_point(pointer) else BLUE, TEAL, false)
	key_hint("V", "精灵展厅   ·   50 只", FOLIO.get_center(), TEAL)
	panel(LEAVE, BLUE, Color("bbcfbd"), false)
	caption("退出", LEAVE.get_center(), 18, GOLD if LEAVE.has_point(pointer) else PAPER)
	key_hint("← →", "选择", Vector2(497,666))
	key_hint("Enter", "确认", Vector2(639,666))
	key_hint("F11", "全屏", Vector2(786,666))


func _draw_walk() -> void:
	var width := heavy.get_string_size(area, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 87
	panel(Rect2(24,24,width,56), BLUE, GOLD, false)
	bell(Vector2(56,52),2)
	caption(area, Vector2(24+width/2+21,52),22,PAPER)
	panel(BOSS_KEY,SEA if BOSS_KEY.has_point(pointer) else BLUE,GOLD,false)
	key_hint("J","首领",BOSS_KEY.get_center(),GOLD)
	panel(HALL_KEY,SEA if HALL_KEY.has_point(pointer) else BLUE,TEAL,false)
	key_hint("V","展厅",HALL_KEY.get_center(),TEAL)
	panel(ROAD_KEY,SEA if ROAD_KEY.has_point(pointer) else BLUE,GOLD,false)
	key_hint("G","回镇恢复" if journey.meadow else "滨海草原",ROAD_KEY.get_center(),GOLD)
	panel(TEAM_KEY,SEA if TEAM_KEY.has_point(pointer) else BLUE,PAPER,false)
	key_hint("P","队伍",TEAM_KEY.get_center())
	panel(MATCH_KEY, SEA if MATCH_KEY.has_point(pointer) else BLUE, GOLD, false)
	key_hint("B", "练习赛", MATCH_KEY.get_center(), GOLD)
	panel(MAP_KEY, BLUE, GOLD if MAP_KEY.has_point(pointer) else PAPER, false)
	key_hint("M", "地图", MAP_KEY.get_center())
	panel(MENU_KEY, BLUE, GOLD if MENU_KEY.has_point(pointer) else PAPER, false)
	key_hint("Esc", "菜单", MENU_KEY.get_center())
	if journey.meadow:
		_draw_nearby()
	var portal := Meadow.EXIT if journey.meadow else EAST
	var pt := explorer.get_global_transform_with_canvas()*portal
	if VIEW.has_point(pt):
		var x := clampf(pt.x,95,1185)
		var at := Vector2(x,pt.y-57)
		panel(Rect2(at-Vector2(81,20),Vector2(162,40)),BLUE,GOLD,false)
		caption("← 海铃镇" if journey.meadow else "滨海草原 →",at,18,PAPER)
		diamond(pt,10,INK)
		diamond(pt,7,GOLD)
	if message_time > 0 or not journey.error.is_empty():
		panel(Rect2(330,630,620,60),BLUE,GOLD,false)
		caption(journey.error if not journey.error.is_empty() else message,Vector2(640,660),20,PAPER)
	elif show_help:
		panel(Rect2(301,631,678,60),Color("12324def"),PAPER,false)
		key_hint("WASD", "移动", Vector2(394,661))
		key_hint("Z", "远近", Vector2(539,661))
		key_hint("G", "回到海铃镇" if journey.meadow else "前往滨海草原", Vector2(716,661),GOLD)
		key_hint("H", "提示", Vector2(905,661))


func _draw_nearby() -> void:
	var feet: Vector2 = explorer.player.position
	var screen := explorer.get_global_transform_with_canvas()
	for id in Meadow.Species.WILD:
		if journey.cooldowns.has(id): continue
		var pos: Vector2 = explorer.coast.positions[id]
		if feet.distance_to(pos) > 245: continue
		var label: Vector2 = screen*(pos-Vector2(0,Meadow.SIZES[id]+(22 if id in ["ray","spark"] else 5)))
		label.y -= 20
		if label.y < 100 or label.x < 70 or label.x > 1210: continue
		var data: Array = Meadow.Species.DATA[id]
		var tint: Color = preload("duel_view.gd").ELEMENT_COLORS[data[1]]
		plaque(Rect2(label-Vector2(56,17),Vector2(112,34)),Color("10273fe8"),8)
		diamond(label+Vector2(-34,0),15,tint)
		caption(data[1],label+Vector2(-34,0),14,INK)
		caption(data[0],label+Vector2(12,0),17,PAPER)


func _draw_chart() -> void:
	panel(Rect2(57,50,1166,620))
	panel(MAP_BOX.grow(8), INK, PAPER, false)
	draw_texture_rect(Meadow.GROUND if journey.meadow else HARBOR, MAP_BOX, false)
	var known := journey.collection()
	for i in places.size():
		var at := _on_chart(places[i].pos)
		var active := i == chart_index
		var color := GOLD if active else PAPER
		if active: diamond(at, 28, WHITE)
		diamond(at, 22, INK)
		diamond(at, 18, color)
		caption(str(i+1), at, 17, INK)
		var line := _map_line(i)
		if active: plaque(line, Color("285774"), 6)
		caption("%02d" % (i+1), line.get_center()+Vector2(-108,0),18,color)
		caption(places[i].title, line.get_center(),21,WHITE)
		if places[i].get("species","") in known:
			caption("已获",line.get_center()+Vector2(99,0),15,TEAL)
	var here := _on_chart(explorer.player.position)
	draw_circle(here, 14+2*sin(clock*4), Color("fff5dbb0"))
	draw_circle(here, 9, INK)
	draw_circle(here, 6, CORAL)
	caption("滨海草原" if journey.meadow else "海铃镇", Vector2(1040,107), 36, PAPER, title_face)
	caption(explorer.town.area_at(explorer.player.position), Vector2(1040,155),19,TEAL)
	_button(CLOSE_MAP,"返回草原" if journey.meadow else "返回小镇",true)
	draw_circle(Vector2(348,647),7,WHITE)
	draw_circle(Vector2(348,647),5,CORAL)
	caption("你的位置",Vector2(399,647),16,WHITE)
	diamond(Vector2(501,647),7,GOLD)
	caption("所选地点",Vector2(553,647),16,WHITE)


func _draw_pause() -> void:
	panel(Rect2(421,144,438,435))
	bell(Vector2(640,192),3)
	caption("滨海草原" if journey.meadow else "海铃镇",Vector2(640,245),30,PAPER,title_face)
	for i in PAUSE_ITEMS.size():
		_button(_menu_item(i), PAUSE_ITEMS[i], i == pause_choice)
	caption("探索自动保存   ·   换主角后从广场出发",Vector2(640,534),17,PAPER,regular)
