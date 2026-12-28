extends "res://ui/station_skin.gd"
## 独立检修场景。关卡中途只在本实例保存状态，成功到站才写旅行档。
signal finished(text: String)

const RETRY := Rect2(944,24,142,45)
const LEAVE := Rect2(1099,24,152,45)
const AGAIN := Rect2(507,395,266,51)
const NIGHT := Color("101e34")
const STEEL := Color("2e5062")
const COPPER := Color("cf7846")
const CREAM := Color("ffdf94")
const ICE := Color("8af5eb")
const ALERT := Color("ff916f")
const DIM := Color("a6c2c7")
var kind := ""
var done := false
var won := false
var failure := ""
var clock := 0.0
var pointer := Vector2(-100,-100)
var title := ""
var briefing := ""
var sheet: Texture2D
var _journey
var _zone := ""
var _flag := ""
var _success := ""
var _last_event: InputEvent


func setup(t, id: String, mark: String, result: String) -> void:
	_journey = t
	_zone = t.zone
	_flag = mark
	_success = result
	kind = id
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	if id in ["cart","lift"]:
		sheet = load("res://art/c2.png" if t.hero=="c2" else "res://art/a1.png")
	_restart()


func _finish(success: bool) -> void:
	if done: return
	done = true
	won = success and _journey.zone==_zone
	if won: _journey.marks[_flag] = true
	set_process(false)
	set_process_input(false)
	finished.emit(_success if won else "已返回，随时可以再试。")


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	var view := get_viewport()
	if handle(event) and is_instance_valid(view): view.set_input_as_handled()


func handle(event: InputEvent) -> bool:
	if done: return false
	# 若外层也转发了同一个事件，不让一次按键转动两次机关。
	if event == _last_event: return true
	_last_event = event
	if event is InputEventMouseMotion:
		pointer = event.position
		return false
	if event is InputEventMouseButton:
		pointer = event.position
		if event.button_index != MOUSE_BUTTON_LEFT: return false
		if event.pressed and LEAVE.has_point(pointer): _finish(false)
		elif event.pressed and (RETRY.has_point(pointer) or (failure!="" and AGAIN.has_point(pointer))): reset()
		elif failure=="": _mouse(pointer,event.pressed)
		return true
	if not event is InputEventKey or event.echo: return false
	var key: Key = event.keycode if event.keycode else event.physical_keycode
	if key == KEY_F11: return false
	if key == KEY_KP_ENTER: key = KEY_ENTER
	if event.pressed and key == KEY_ESCAPE: _finish(false)
	elif event.pressed and (key == KEY_R or (failure!="" and key in [KEY_ENTER,KEY_SPACE])): reset()
	elif failure=="": _key(key,event.pressed)
	return true


func reset() -> void:
	if done: return
	failure = ""
	_restart()
	queue_redraw()


func _restart() -> void:
	pass


func _mouse(_p: Vector2,_down: bool) -> void:
	pass


func _key(_code: Key,_down: bool) -> void:
	pass


func advance(_delta: float) -> void:
	pass


func _process(delta: float) -> void:
	if done or not is_visible_in_tree(): return
	clock += delta
	if failure=="": advance(minf(delta,0.08))
	queue_redraw()


func _fit(value: String, at: Vector2, width: float, px: int, color: Color) -> void:
	while px>13 and heavy.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width: px -= 1
	caption(value,at,px,color)


func _plate(box: Rect2, fill := NIGHT, edge := STEEL) -> void:
	plaque(Rect2(box.position+Vector2(0,4),box.size),Color("050f2059"),9)
	plaque(box,NIGHT,9)
	plaque(box.grow(-2),edge,7)
	plaque(box.grow(-4),fill,5)


func _button(box: Rect2, value: String, active := false) -> void:
	var hot := box.has_point(pointer)
	_plate(box,Color("21636a") if active else (STEEL if hot else BLUE),GOLD if hot else (TEAL if active else Color("527788")))
	_fit(value,box.get_center()-Vector2(0,1),box.size.x-14,18,CREAM if hot else WHITE)


func _hud() -> void:
	_plate(Rect2(23,18,892,58))
	diamond(Vector2(54,46),13,COPPER)
	diamond(Vector2(54,46),9,GOLD)
	diamond(Vector2(54,46),5,INK)
	_fit(title,Vector2(170,46),181,24,CREAM)
	draw_rect(Rect2(277,32,2,28),STEEL)
	_fit(briefing,Vector2(594,46),599,18,WHITE)
	_button(RETRY,"R   重试")
	_button(LEAVE,"Esc   返回")
	if failure=="" or done: return
	draw_rect(VIEW,Color("061429a6"))
	panel(Rect2(327,231,626,259),NIGHT,COPPER)
	caption("检修暂停",Vector2(640,284),28,CREAM)
	_fit(failure,Vector2(640,342),565,21,WHITE)
	_button(AGAIN,"Enter   再试一次",true)


func _hero(feet: Vector2, frame: int, facing: int, zoom := 1.75) -> void:
	if not sheet: return
	draw_texture_rect_region(sheet,Rect2((feet-Vector2(24,46)*zoom).round(),Vector2(48,48)*zoom),
		Rect2(frame*48,facing*48,48,48))


func _lamp(p: Vector2, lit := true, r := 6.0) -> void:
	if lit: draw_circle(p,r*2.2,Color("ffcb642a"))
	draw_circle(p,r+2,NIGHT)
	draw_circle(p,r,GOLD if lit else STEEL)
	if lit: draw_circle(p-Vector2.ONE,0.53*r,WHITE)


# 汽笛谷的晚霞、三层山体、运煤桥和废矿井共用同一视差坐标。
func _valley(scroll: float) -> void:
	for i in 32:
		draw_rect(Rect2(0,i*16,1280,16),Color("394361").lerp(Color("ffb077"),minf(i/21.0,1.0)))
	var sun := Vector2(997-scroll*0.018,204)
	for ring in 4: draw_circle(sun,114-ring*14,Color("ffd7971a"))
	draw_circle(sun,64,Color("ffdb98"))
	for i in 20:
		var x := fposmod(146*i+17*i*i-scroll*0.052+clock*4,1560)-200
		var y := 92+((53*i+11*i*i)%170)
		draw_rect(Rect2(x,y,44+(i*29)%174,4+(i%3)*3),Color("ffd09a54"))
		draw_rect(Rect2(x+12,y-4,40+i%4*15,4),Color("ffc69b45"))
	var tones := [Color("996675"),Color("664c63"),Color("36354c")]
	for plane in 3:
		var speed := [0.07,0.16,0.36][plane] as float
		var drift := floori(scroll*speed)
		for i in range(floori(drift/16.)-1,floori(drift/16.)+82):
			var x := i*16-drift
			var y := 228+plane*76+int(71*sin(i*0.171+plane*2)+22*sin(i*0.49)+11*cos(i*1.7))
			y = floori(y/6.0)*6
			draw_rect(Rect2(x,y,16,723-y),tones[plane])
			draw_rect(Rect2(x,y,16,5),Color("ffc68148"))
			if plane>0 and i%4==0:
				draw_rect(Rect2(x+1,y+9,6,48+i%8*6),Color("131c353c"))
		if plane==1:
			for i in 6:
				var x := fposmod(i*320-scroll*0.21,1920)-320
				var h := 232+31*(i%3)
				draw_rect(Rect2(x,h,31,230),Color("54415a"))
				draw_rect(Rect2(x-4,h-6,39,12),Color("46364c"))
				draw_rect(Rect2(x+26,h+7,5,127),Color("f0a97877"))
				for j in 6:
					var t := fmod(clock*0.32+j/6.,1.)
					var p := Vector2(x+16+66*t,h-10-73*t)
					draw_rect(Rect2(p,Vector2.ONE*(11+12*t)),Color(Color("ffe0bf"),0.24*(1-t)))
				draw_rect(Rect2(x-50,h+82,121,115),Color("493a53"))
				for j in 5: draw_rect(Rect2(x-38+21*j,h+98,10,17),Color("ffc584"))
	for i in range(-1,8):
		var x := i*192-fmod(scroll*0.56,192)
		var p := Vector2(x,343)
		draw_line(p,p+Vector2(192,0),NIGHT,7)
		draw_line(p,p+Vector2(0,280),NIGHT,13)
		draw_line(p+Vector2(4,0),p+Vector2(83,78),NIGHT,6)
		draw_line(p+Vector2(188,0),p+Vector2(109,78),NIGHT,6)
		draw_line(p+Vector2(0,82),p+Vector2(192,82),NIGHT,7)
		_lamp(p-Vector2(0,6),true,4)
	draw_rect(Rect2(0,445,1280,275),Color("242c42"))
	for i in 55:
		var h := sin(i*0.72)*24+15*sin(i*0.39)
		draw_rect(Rect2(i*24,526+h,24,230),Color("172237"))
	for i in 30:
		var p := Vector2(fposmod(i*199.0-0.3*scroll+2*clock,1280),583-fmod(i*83.0+clock*21,315))
		draw_rect(Rect2(p,Vector2.ONE*(2+i%3)),Color("fdba655f"))
