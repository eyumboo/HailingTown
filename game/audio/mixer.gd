extends "res://ui/porcelain.gd"
## 由旅行界面转交输入，关闭时回到进入前的场景音乐。
signal closed

const NAMES := ["总音量", "背景音乐", "环境音", "游戏音效"]
const RECORDS := ["town","wild","battle","boss","dive"]
const DISC := [Color("ffc461"),Color("89df80"),Color("ff8c68"),Color("d9adff"),Color("7fe8e4")]
const TINT := [Color("087a82"),Color("5493c2"),Color("3a9c72"),Color("f08846")]
const BACK := Rect2(1034,82,132,50)
const MUTE := Rect2(535,538,171,48)
const PREVIEW := Rect2(722,538,192,48)
const RESET := Rect2(930,538,216,48)
const PREV := Rect2(146,534,138,48)
const NEXT := Rect2(320,534,138,48)
const START := 733.0
const END := 1033.0
var sound
var original := "town"
var disc_index := 0
var selected := 0
var dragging := -1
var clock := 0.0
var pointer := Vector2(-1,-1)
var leaving := false
var _last_level := 0.0


func open(audio) -> void:
	sound = audio
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if sound.current.is_empty():
		sound.scene("town")
	original = sound.current
	disc_index = RECORDS.find(sound.THEMES[original][0])
	queue_redraw()


func _exit_tree() -> void:
	if is_instance_valid(sound) and sound.is_inside_tree():
		sound.flush()
		if not sound.current.is_empty() and sound.current != original:
			sound.scene(original)


func _process(delta: float) -> void:
	clock += delta
	if clock - _last_level > 0.04:
		queue_redraw()
		_last_level = clock


func _row(i: int) -> Rect2:
	return Rect2(530,170+i*88,624,75)


func _slider(i: int) -> Rect2:
	return Rect2(START-13, _row(i).get_center().y-24, END-START+26, 48)


func _record(change: int) -> void:
	disc_index = posmod(disc_index + change, RECORDS.size())
	var id: String = RECORDS[disc_index]
	sound.scene(original if sound.THEMES[original][0] == id else id)


func _toggle() -> void:
	sound.toggle()
	if not sound.muted:
		sound.play_cue("confirm")


func _adjust(value: int, preview: bool) -> void:
	sound.set_level(selected, value)
	if preview and selected in [0,3]:
		sound.play_cue("confirm")


func _slide() -> void:
	selected = dragging
	_adjust(roundi(100*(pointer.x-START)/(END-START)), false)


func _leave() -> void:
	leaving = true
	sound.play_cue("cancel")
	sound.flush()
	closed.emit()


func handle(event: InputEvent) -> void:
	if leaving or sound == null:
		return
	queue_redraw()
	if event is InputEventKey and event.pressed:
		if event.echo and not event.keycode in [KEY_LEFT, KEY_RIGHT]:
			return
		match event.keycode:
			KEY_ESCAPE,KEY_F3: _leave()
			KEY_UP,KEY_DOWN,KEY_TAB:
				selected = posmod(selected + (-1 if event.keycode == KEY_UP else 1),4)
				sound.play_cue("click")
			KEY_LEFT,KEY_RIGHT:
				var step := 1 if event.shift_pressed else 5
				_adjust(sound.levels[selected]+(step if event.keycode == KEY_RIGHT else -step), true)
			KEY_M: _toggle()
			KEY_R:
				sound.reset()
				sound.play_cue("confirm")
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: sound.play_cue("chest")
			KEY_Q: _record(-1)
			KEY_E: _record(1)
	elif event is InputEventMouseMotion:
		pointer = event.position
		if dragging >= 0:
			if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				_slide()
			else:
				dragging = -1
	elif event is InputEventMouseButton:
		pointer = event.position
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_leave()
			return
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			if dragging >= 0:
				_slide()
				if selected in [0,3]: sound.play_cue("confirm")
				dragging = -1
			return
		if not event.pressed:
			return
		for i in 4:
			if _row(i).has_point(pointer):
				selected = i
				if event.button_index == MOUSE_BUTTON_LEFT and _slider(i).has_point(pointer):
					dragging = i
					_slide()
				if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
					_adjust(sound.levels[i]+(5 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -5),true)
				return
		if event.button_index != MOUSE_BUTTON_LEFT: return
		if BACK.has_point(pointer): _leave()
		elif MUTE.has_point(pointer): _toggle()
		elif RESET.has_point(pointer):
			sound.reset()
			sound.play_cue("confirm")
		elif PREVIEW.has_point(pointer): sound.play_cue("chest")
		elif PREV.has_point(pointer): _record(-1)
		elif NEXT.has_point(pointer): _record(1)


func _disc() -> void:
	var at := Vector2(301,312)
	var key: String = RECORDS[disc_index]
	var tint: Color = DISC[disc_index]
	var playing: bool = sound.gain(1) > 0.0
	_bevel(Rect2(119,161,364,445),Color("073f56"),12)
	_bevel(Rect2(122,164,358,439),Color("0b5367"),10)
	for j in 3:
		for i in 7:
			var p := Vector2(149+i*50,221+j*51)
			draw_arc(p,19,0,PI,14,Color("86e7df25"),3)
	for i in 34:
		var h := 3.0
		if playing: h += 20.0 * pow(0.5+0.5*sin(clock*4.0+i*0.7)*cos(i*0.94+clock*2.0),1.5)
		draw_rect(Rect2(149+i*9,at.y-roundf(h),5,roundf(h)*2),MINT)
	draw_circle(at+Vector2(0,7),112,Color("033346"))
	draw_circle(at,112,MINT)
	draw_circle(at,109,BLUE)
	for i in 11:
		draw_arc(at,52+i*5,0,TAU,96,Color("34728a"),1.4)
	for a in [-0.83,PI-0.83]:
		for i in 6:
			draw_arc(at,63+7*i,a-0.25,a+0.25,12,Color("81e6dd44"),4)
	draw_circle(at,47,tint)
	draw_circle(at,42,IVORY)
	bell(at,3)
	var angle := clock*0.91 if playing else -0.2
	var mark := at+Vector2.from_angle(angle)*91
	star(mark,8,FOAM)
	diamond(at+Vector2.from_angle(angle+PI)*91,5,tint)
	var arm := Vector2(440,219)
	draw_line(arm,arm+Vector2(0,64),SHADOW,10)
	draw_line(arm+Vector2(0,64),arm+Vector2(-49,126),SHADOW,10)
	draw_line(arm,arm+Vector2(0,64),IVORY,6)
	draw_line(arm+Vector2(0,64),arm+Vector2(-49,126),IVORY,6)
	draw_circle(arm,15,INK)
	draw_circle(arm,10,GOLD)
	draw_rect(Rect2(379,336,19,23),INK)
	draw_rect(Rect2(382,339,13,17),tint)
	caption("%02d  /  05" % (disc_index+1),Vector2(183,194),16,MINT)
	caption(sound.TITLES[key],Vector2(301,458),27,FOAM)
	var bed: String = sound.THEMES[sound.current][1]
	var detail: String = "已静音" if sound.muted else ("环境音  ·  "+sound.BEDS[bed] if bed != "" else "对战中暂停环境音")
	caption(detail,Vector2(301,497),18,MINT)
	command(PREV,"Q","上一首",false,PREV.has_point(pointer),17)
	command(NEXT,"E","下一首",false,NEXT.has_point(pointer),17)


func _mix_row(i: int) -> void:
	var row := _row(i)
	var y := floorf(row.get_center().y)
	var ink: Color = TINT[i] if not sound.muted else SUB
	var level: int = sound.levels[i]
	tile(row,i == selected,row.has_point(pointer),PALE)
	for j in 4:
		var half: int = [7,13,10,5][(i+j)%4]
		draw_rect(Rect2(557+j*6,y-half,4,half*2),ink)
	caption(NAMES[i],Vector2(648,y),21,TEXT)
	bar(Rect2(START,y-9,END-START,18),level/100.0,ink)
	for j in range(1,10):
		draw_line(Vector2(START+j*30,y-8),Vector2(START+j*30,y+7),Color("ffffff8c"),2)
	var at := Vector2(roundf(START+(END-START)*level/100.0),y)
	draw_circle(at,14,DEEP)
	draw_circle(at,12,FOAM)
	diamond(at,7,ink)
	caption(str(level)+"%",Vector2(1095,y),22,TEXT if not sound.muted else SUB)


func _draw() -> void:
	if sound == null: return
	wash()
	shell(Rect2(78,50,1124,615))
	bell(Vector2(139,107),3)
	caption("声音设置",Vector2(252,106),33,TEXT,title_face)
	badge(Rect2(369,88,169,37),"正在试听" if sound.current != original else "当前场景",MINT,18)
	var state := "未保存，请检查写入权限" if sound.error else "调整后自动保存"
	caption(state,Vector2(878,106),17,RUST if sound.error else SUB)
	command(BACK,"Esc","返回",false,BACK.has_point(pointer))
	divider(114,145,1052)
	_disc()
	for i in 4:
		_mix_row(i)
	command(MUTE,"M","取消静音" if sound.muted else "全部静音",sound.muted,MUTE.has_point(pointer))
	command(PREVIEW,"空格","试听音效",false,PREVIEW.has_point(pointer))
	command(RESET,"R","恢复默认",false,RESET.has_point(pointer))
	caption("↑ ↓ 选择     ← → 调节     Shift 微调     也可以拖动滑块或滚动鼠标滚轮",Vector2(640,631),17,SUB)
