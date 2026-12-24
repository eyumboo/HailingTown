extends "res://ui/station_skin.gd"

const Explorer = preload("res://core/explorer.gd")
const HARBOR := preload("res://world/harbor.png")
const TRAVELERS := preload("res://ui/travelers.png")
const PORTRAITS := [Rect2(254, 96, 458, 535), Rect2(785, 96, 458, 535)]
const HEROES := ["a1", "c2"]
const START := Rect2(501, 556, 278, 67)
const LEAVE := Rect2(1148, 28, 104, 46)
const MAP_KEY := Rect2(966, 24, 160, 52)
const MENU_KEY := Rect2(1136, 24, 120, 52)
const MAP_BOX := Rect2(82, 97, 792, 528)
const CLOSE_MAP := Rect2(907, 553, 266, 66)
const PAUSE_ITEMS := ["继续漫步", "重新选角", "退出游戏"]
const RANGE := 52.0

enum Mode { SELECT, WALK, MAP, NOTE, PAUSE }
var mode := Mode.SELECT
var choice := 0
var pause_choice := 0
var explorer: Explorer
var sights: Array = []
var seen := {}
var closest := -1
var chart_index := 0
var clock := 0.0
var elapsed := 0.0
var pointer := Vector2(-10, -10)
var show_help := false
var wide_view := false


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	get_window().title = "海铃镇  ·  漫步试玩"


func _process(delta: float) -> void:
	clock += delta
	elapsed += delta
	if mode == Mode.WALK:
		closest = _find_sight(RANGE)
		if elapsed > 9.0:
			show_help = false
	queue_redraw()


func _find_sight(radius: float) -> int:
	var index := -1
	for i in sights.size():
		var distance := explorer.player.position.distance_to(sights[i].pos)
		if distance < radius:
			radius = distance
			index = i
	return index


func _switch(next: Mode) -> void:
	elapsed = 0.0
	mode = next
	show_help = false
	if explorer != null:
		explorer.set_active(mode == Mode.WALK)
		explorer.visible = mode != Mode.SELECT
	if mode == Mode.MAP:
		chart_index = maxi(0, _find_sight(INF))
	elif mode == Mode.PAUSE:
		pause_choice = 0
	elif mode == Mode.NOTE:
		seen[closest] = true
	queue_redraw()


func _embark() -> void:
	if explorer == null:
		explorer = Explorer.new()
		explorer.name = "Explorer"
		get_tree().current_scene.add_child(explorer)
	explorer.start(HEROES[choice])
	_set_view(wide_view)
	sights = explorer.town.landmarks()
	seen.clear()
	closest = -1
	_switch(Mode.WALK)
	show_help = true


func _set_view(wide: bool) -> void:
	# 两档均为整数倍，避免缩放过程中角色的像素忽粗忽细。
	wide_view = wide
	explorer.camera.zoom = Vector2.ONE if wide else Vector2(2,2)
	explorer.camera.force_update_scroll()


func _pause_action() -> void:
	match pause_choice:
		0: _switch(Mode.WALK)
		1: _switch(Mode.SELECT)
		2: get_tree().quit()


func _card(i: int) -> Rect2:
	return Rect2(368 + 284*i, 181 - (10 if i == choice else 0), 260, 345)


func _menu_item(i: int) -> Rect2:
	return Rect2(467, 286 + i*73, 346, 56)


func _map_line(i: int) -> Rect2:
	return Rect2(902, 188 + i*50, 278, 44)


func _on_chart(pos: Vector2) -> Vector2:
	return MAP_BOX.position + pos * MAP_BOX.size / HARBOR.get_size()


func _point(event: InputEventMouse, click: bool) -> void:
	pointer = event.position
	match mode:
		Mode.SELECT:
			for i in 2:
				if _card(i).has_point(pointer):
					choice = i
					if click:
						_embark()
					return
			if click and START.has_point(pointer):
				_embark()
			elif click and LEAVE.has_point(pointer):
				get_tree().quit()
		Mode.WALK:
			if click:
				if MENU_KEY.has_point(pointer): _switch(Mode.PAUSE)
				elif MAP_KEY.has_point(pointer): _switch(Mode.MAP)
				elif closest != -1 and Rect2(440, 617, 400, 92).has_point(pointer): _switch(Mode.NOTE)
		Mode.MAP:
			for i in sights.size():
				if _map_line(i).has_point(pointer) or pointer.distance_to(_on_chart(sights[i].pos)) < 19:
					chart_index = i
			if click and CLOSE_MAP.has_point(pointer): _switch(Mode.WALK)
		Mode.PAUSE:
			for i in PAUSE_ITEMS.size():
				if _menu_item(i).has_point(pointer):
					pause_choice = i
					if click:
						_pause_action()
					return
		Mode.NOTE:
			if click: _switch(Mode.WALK)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point(event, false)
		return
	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_LEFT:
			_point(event, true)
		elif mode == Mode.WALK and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_set_view(event.button_index == MOUSE_BUTTON_WHEEL_DOWN)
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	pointer = Vector2(-10, -10)
	var key: int = event.keycode
	if key == KEY_F11:
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	var accept := key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]
	var backward := key in [KEY_LEFT, KEY_UP, KEY_A, KEY_W]
	var forward := key in [KEY_RIGHT, KEY_DOWN, KEY_D, KEY_TAB]
	match mode:
		Mode.SELECT:
			if backward or forward: choice = 1-choice
			if key in [KEY_1, KEY_2]: choice = key-KEY_1
			if accept: _embark()
			elif key == KEY_ESCAPE: get_tree().quit()
		Mode.WALK:
			if key == KEY_ESCAPE: _switch(Mode.PAUSE)
			elif key in [KEY_M, KEY_TAB]: _switch(Mode.MAP)
			elif key == KEY_Z: _set_view(not wide_view)
			elif key == KEY_H:
				show_help = not show_help
				elapsed = 0
			elif accept and closest != -1: _switch(Mode.NOTE)
		Mode.MAP:
			if key in [KEY_ESCAPE, KEY_M, KEY_TAB] or accept: _switch(Mode.WALK)
			elif (forward or backward) and not sights.is_empty():
				chart_index = posmod(chart_index + (1 if forward else -1), sights.size())
		Mode.NOTE:
			if accept or key == KEY_ESCAPE: _switch(Mode.WALK)
		Mode.PAUSE:
			if key == KEY_ESCAPE: _switch(Mode.WALK)
			elif forward or backward:
				pause_choice = posmod(pause_choice + (1 if forward else -1), PAUSE_ITEMS.size())
			elif accept: _pause_action()


func _draw() -> void:
	if mode == Mode.SELECT:
		_draw_station()
		return
	if mode == Mode.WALK:
		_draw_walk()
	else:
		draw_rect(VIEW, Color("081d37a8"))
		match mode:
			Mode.MAP: _draw_chart()
			Mode.NOTE: _draw_note()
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
	_button(START, "出 发", true, 28)
	if START.has_point(pointer):
		draw_rect(START.grow(-10), Color("fff5ce60"), 2)
	panel(LEAVE, BLUE, Color("bbcfbd"), false)
	caption("退出", LEAVE.get_center(), 18, GOLD if LEAVE.has_point(pointer) else PAPER)
	key_hint("← →", "选择", Vector2(497,666))
	key_hint("Enter", "确认", Vector2(639,666))
	key_hint("F11", "全屏", Vector2(786,666))


func _draw_walk() -> void:
	var feet := explorer.player.position
	for i in sights.size():
		var point: Vector2 = explorer.get_canvas_transform() * sights[i].pos
		if not VIEW.grow(-20).has_point(point):
			continue
		var near := i == closest
		if near:
			point = explorer.get_canvas_transform() * feet + Vector2(0,-67 if wide_view else -109)
		point.y += roundf(3*sin(clock*3+i))
		diamond(point, 15, SHADOW)
		diamond(point, 12, TEAL if seen.has(i) else GOLD)
		diamond(point, 8, BLUE)
		star(point, 6, WHITE)
	var area: String = explorer.town.area_at(feet)
	var width := heavy.get_string_size(area, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 87
	panel(Rect2(24,24,width,56), BLUE, GOLD, false)
	bell(Vector2(56,52),2)
	caption(area, Vector2(24+width/2+21,52),22,PAPER)
	panel(MAP_KEY, BLUE, GOLD if MAP_KEY.has_point(pointer) else PAPER, false)
	key_hint("M", "地图 %d/%d" % [seen.size(), sights.size()], MAP_KEY.get_center())
	panel(MENU_KEY, BLUE, GOLD if MENU_KEY.has_point(pointer) else PAPER, false)
	key_hint("Esc", "菜单", MENU_KEY.get_center())
	if closest != -1:
		var box := Rect2(480,635,320,58)
		panel(box)
		key_hint("E", "查看  ·  " + str(sights[closest].title), box.get_center())
	elif show_help and elapsed <= 9.0:
		panel(Rect2(316,631,648,60),Color("12324def"),PAPER,false)
		key_hint("WASD", "移动", Vector2(408,661))
		key_hint("Shift", "跑步", Vector2(552,661))
		key_hint("E", "查看", Vector2(678,661))
		key_hint("Z", "远近", Vector2(787,661))
		key_hint("H", "提示", Vector2(895,661))


func _draw_chart() -> void:
	panel(Rect2(57,50,1166,620))
	panel(MAP_BOX.grow(8), INK, PAPER, false)
	draw_texture_rect(HARBOR, MAP_BOX, false)
	for i in sights.size():
		var at := _on_chart(sights[i].pos)
		var active := i == chart_index
		var color := TEAL if seen.has(i) else GOLD
		if active: diamond(at, 28, WHITE)
		diamond(at, 22, INK)
		diamond(at, 18, color)
		caption(str(i+1), at, 17, INK)
		var line := _map_line(i)
		if active: plaque(line, Color("285774"), 6)
		caption("%02d" % (i+1), line.get_center()+Vector2(-108,0),18,color)
		caption(sights[i].title, line.get_center(),21,WHITE)
		if seen.has(i): star(line.get_center()+Vector2(108,0),8,TEAL)
	var here := _on_chart(explorer.player.position)
	draw_circle(here, 14+2*sin(clock*4), Color("fff5dbb0"))
	draw_circle(here, 9, INK)
	draw_circle(here, 6, CORAL)
	caption("海铃镇", Vector2(1040,107), 36, PAPER, title_face)
	var progress := "足迹已集齐" if seen.size() == sights.size() else "已查看  %d / %d" % [seen.size(),sights.size()]
	caption(progress, Vector2(1040,155),19,TEAL)
	_button(CLOSE_MAP,"返回小镇",true)
	draw_circle(Vector2(333,647),7,WHITE)
	draw_circle(Vector2(333,647),5,CORAL)
	caption("你的位置",Vector2(385,647),16,WHITE)
	diamond(Vector2(473,647),7,GOLD)
	caption("未查看",Vector2(517,647),16,WHITE)
	star(Vector2(599,647),7,TEAL)
	caption("已查看",Vector2(644,647),16,WHITE)


func _draw_note() -> void:
	var note: Dictionary = sights[closest]
	panel(Rect2(252,448,776,226),PAPER)
	panel(Rect2(280,424,254,57))
	bell(Vector2(312,452),2)
	caption(note.title,Vector2(424,452),23,WHITE)
	caption("海铃镇   ·   %02d" % (closest+1),Vector2(897,480),18,SEA)
	lines(note.text,Vector2(640,552),686,23,INK)
	key_hint("E","收起",Vector2(944,636),BLUE)


func _draw_pause() -> void:
	panel(Rect2(421,144,438,435))
	bell(Vector2(640,192),3)
	caption("海铃镇",Vector2(640,245),30,PAPER,title_face)
	for i in PAUSE_ITEMS.size():
		_button(_menu_item(i), PAUSE_ITEMS[i], i == pause_choice)
	caption("换人后从广场出发，清空本次足迹",Vector2(640,534),17,PAPER,regular)
