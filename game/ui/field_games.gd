extends "res://ui/porcelain.gd"
## 野外近景只接收外层分发的输入。物资、站点标志、野战都由外层结算。
signal done_action(result: String)
signal cue(key: String)

const Forms := preload("res://core/forms.gd")
const Roster := preload("res://art/duel/roster.gd")
const Ecology := preload("res://ui/ecology.gd")
const Clues := preload("res://world/field_clues.gd")
const SCENES := {"fish":"pool", "bell":"breeze", "nest":"hollow"}
const NAMES := {"fish":"垂钓", "bell":"风铃", "nest":"寻巢"}
const ICONS := {"fish":3, "bell":0, "nest":5}
const PIECES := [
	Rect2(140,3,260,547), Rect2(604,2,325,555), Rect2(1125,2,286,560),
	Rect2(179,606,145,408), Rect2(561,642,360,337), Rect2(1066,619,408,381),
]
const SCENE := Rect2(42,119,780,520)
const LEAVE := Rect2(1086,31,140,46)
const ACT := Rect2(877,542,342,74)
const ASSIST := Rect2(877,468,342,49)
const REPLAY := Rect2(1054,468,165,49)
const SHOW_NOTES := Rect2(877,468,165,49)
const CAST_TIME := 0.46
const BITE_TIME := 1.35
const BEAT := 0.78
const INTRO := 0.55
const ORDERS := [[0,1,2,1], [1,0,2,0], [2,0,1,2], [1,2,0,1], [0,2,1,0], [2,1,0,1]]
const TUNES := {"报站铜铃":[0,0,1,2],"峡底回声铃":[2,0,2,1],"余音风铃":[1,2,0,2],"长绸风铃":[2,1,0,1]}
const CHIMES := ["sonar", "confirm", "switch"]
const BELL_LABELS := ["潮音", "星芒", "枫叶"]
const SPOTS := [Vector2(177,539), Vector2(361,267), Vector2(700,526)]
const BASKET := Rect2(350,304,163,147)
const VISITOR := Rect2(329,252,306,261)
const TRACES := ["红果", "绒羽", "落叶"]
const FINDINGS := ["果梗还挂着新鲜的汁水。", "绒羽旁有一小处凹痕。", "几颗种子一路滚到巢边。"]

var kind := ""
var phase := ""
var species := ""
var _place := ""
var _claimed := false
var _fed := false
var _closed := true
var _assist := false
var _cursor := Vector2(-1,-1)
var _backdrop: Texture2D
var _props: Texture2D
var _portrait: Texture2D
var _clock := 0.0
var _elapsed := 0.0
var _focus := 0
var _flash := 0.0
var _active := -1
var _message := ""
var _wait_time := 0.0
var _casts := 0
var _site := 0
var order: Array
var _beat := -1
var _matched := 0
var _seen: Array[int] = []
var _flags := {}
var _tide := 1


func _ready() -> void:
	super()
	size = VIEW.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(false)


# 开发期仅运行独立脚本时，新 PNG 可能还未由总控统一导入。
func _art(key: String) -> Texture2D:
	var path := "res://ui/field_games/%s.png" % key
	if ResourceLoader.exists(path):
		return load(path)
	var pixels := Image.new()
	if pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_error("无法载入野外近景 " + path)
		return null
	return ImageTexture.create_from_image(pixels)


func open(what: String, place: String, family: String, done: bool, fed: bool, flags := {}, tide := 1) -> void:
	_flags = flags
	_tide = clampi(tide,0,2)
	kind = what
	_closed = false
	if kind not in SCENES:
		_finish("")
		return
	_place = place
	_site = absi(place.hash())
	species = family
	_claimed = done
	_fed = fed
	_backdrop = _art(SCENES[kind])
	if _props == null: _props = _art("trinkets")
	_portrait = null
	if not species.is_empty() and kind == "nest":
		_portrait = Roster.texture(Forms.art(species,0))
	_clock = 0
	_cursor = Vector2(-1,-1)
	_casts = 0
	_focus = 0
	_active = -1
	_flash = 0
	_assist = false
	_seen.clear()
	match kind:
		"fish": _set_phase("ready")
		"bell":
			order = TUNES.get(place, ORDERS[_site % ORDERS.size()])
			_demonstrate()
		"nest": _set_phase("lure" if _fed else "observe")
	show()
	set_process(true)
	queue_redraw()


func _set_phase(next: String, message := "") -> void:
	phase = next
	_elapsed = 0
	_message = message


func _finish(result: String) -> void:
	if _closed: return
	_closed = true
	set_process(false)
	hide()
	done_action.emit(result)


func _process(delta: float) -> void:
	if _closed: return
	_clock += delta
	_elapsed += delta
	_flash = maxf(0.0, _flash - delta)
	match phase:
		"cast":
			if _elapsed >= CAST_TIME:
				_set_phase("wait")
				cue.emit("water")
		"wait":
			if _elapsed >= _wait_time:
				_set_phase("bite")
				cue.emit("sonar")
		"bite":
			if not _assist and _elapsed >= BITE_TIME:
				_miss("浮漂又浮起来了，晚了一点。")
		"listen":
			if _elapsed >= INTRO + (_beat + 1) * BEAT:
				_beat += 1
				if _beat == order.size():
					_set_phase("play")
				else:
					_ring(order[_beat])
	queue_redraw()


func _fish() -> void:
	match phase:
		"ready","miss":
			_wait_time = 1.54 + ((_site+_casts) % 4) * 0.31
			_casts += 1
			_set_phase("cast")
			cue.emit("switch")
		"cast","wait": _miss("只是试探，起竿太早了。")
		"bite": _finish("fish")


func _miss(message: String) -> void:
	_set_phase("miss", message)
	cue.emit("cancel")


func _demonstrate() -> void:
	_matched = 0
	_beat = -1
	_active = -1
	_flash = 0
	_set_phase("listen")


func _ring(index: int) -> void:
	_active = index
	_flash = 0.56
	cue.emit(CHIMES[index])


func _play(index: int) -> void:
	if index != order[_matched]:
		_message = "刚才是%s铃，再从第一拍试试。" % BELL_LABELS[order[_matched]]
		_flash = 0.42
		_active = index
		_matched = 0
		cue.emit("cancel")
		return
	_message = ""
	_ring(index)
	_matched += 1
	if _matched == order.size(): _finish("bell")


func _observe(index: int) -> void:
	_active = index
	_flash = 0.62
	if index in _seen:
		_message = "这里看过了，换一处看看。"
		cue.emit("cancel")
		return
	_seen.append(index)
	_message = Clues.FINDINGS.get(species,FINDINGS)[index]
	cue.emit("click")
	if _seen.size() == 2:
		_set_phase("feed",_message)
	else:
		_focus = (index + 1) % SPOTS.size()


func _primary() -> void:
	match phase:
		"listen":
			_flash = 0
			_set_phase("play")
		"play": _play(_focus)
		"observe": _observe(_focus)
		"feed","lure": _finish(phase)
		_: _fish()


func _target_at(point: Vector2) -> int:
	for i in 3:
		if kind == "bell" and Rect2(_bell_x(i)-99,155,198,461).has_point(point):
			return i
		if phase == "observe" and Rect2(SPOTS[i]-Vector2(71,68),Vector2(142,101)).has_point(point):
			return i
	return -1


func _click(point: Vector2) -> void:
	var hit := _target_at(point)
	if LEAVE.has_point(point):
		_finish("")
	elif kind == "bell" and REPLAY.has_point(point):
		_demonstrate()
	elif (kind == "bell" and SHOW_NOTES.has_point(point)) or (kind == "fish" and ASSIST.has_point(point)):
		_toggle_hint()
	elif hit != -1 and phase in ["play","observe"]:
		_focus = hit
		_primary()
	elif ACT.has_point(point) or (kind == "fish" and SCENE.has_point(point)):
		_primary()
	elif (phase == "feed" and BASKET.has_point(point)) or (phase == "lure" and VISITOR.has_point(point)):
		_primary()


func _toggle_hint() -> void:
	_assist = not _assist
	if phase == "bite": _elapsed = 0
	cue.emit("click")


func handle(event: InputEvent) -> void:
	if _closed: return
	if event is InputEventMouseMotion:
		_cursor = event.position
		var target := _target_at(_cursor)
		if target >= 0: _focus = target
	elif event is InputEventMouseButton and event.pressed:
		_cursor = event.position
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_finish("")
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_click(_cursor)
	elif event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
		match key:
			KEY_ESCAPE: _finish("")
			KEY_R:
				if kind == "bell": _demonstrate()
			KEY_H:
				if kind in ["bell","fish"]: _toggle_hint()
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E: _primary()
			KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D:
				if phase in ["observe","play"]:
					_focus = posmod(_focus + (-1 if key in [KEY_LEFT, KEY_A] else 1),3)
					cue.emit("click")
			KEY_1,KEY_2,KEY_3,KEY_KP_1,KEY_KP_2,KEY_KP_3:
				if phase in ["observe","play"]:
					_focus = key - (KEY_1 if key <= KEY_3 else KEY_KP_1)
					_primary()
	if not _closed: queue_redraw()


func _piece(index: int, at: Vector2, height: float, tint := Color.WHITE) -> void:
	var region: Rect2 = PIECES[index]
	var extent := (region.size * height / region.size.y).round()
	draw_texture_rect_region(_props,Rect2((at - extent*0.5).round(),extent),region,tint)


func _draw() -> void:
	if _closed: return
	wash()
	shell(Rect2(32,16,1216,78))
	shell(SCENE.grow(10),FOAM)
	shell(Rect2(848,109,400,540))
	draw_texture_rect(_backdrop, SCENE, false)
	_piece(ICONS[kind],Vector2(78,54),55)
	caption(NAMES[kind],Vector2(148,53),32,TEXT,title_face)
	diamond(Vector2(206,54),6,RIM)
	var px := fit_px(_place,580,24)
	var tw := heavy.get_string_size(_place,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	caption(_place,Vector2(231+tw/2,54),px,TIDE)
	badge(Rect2(915,35,145,38),"首奖已领" if _claimed else "首奖待领", GLASS if _claimed else SUN,18, TIDE if _claimed else RUST)
	command(LEAVE,"Esc","返回",false,LEAVE.has_point(_cursor))
	match kind:
		"fish": _draw_fish()
		"bell": _draw_bells()
		"nest": _draw_nest()
	_footer()


func _footer() -> void:
	if kind == "fish":
		hint("空格","抛线 / 起竿",Vector2(168,686),true)
		hint("鼠标","点击水面",Vector2(470,686))
		hint("H","切换不限时",Vector2(775,686))
	elif phase == "listen":
		hint("H","常显顺序",Vector2(168,686))
		hint("R","重听",Vector2(470,686))
		hint("空格","跳过示范",Vector2(775,686))
	elif phase in ["feed","lure"]:
		hint("空格","确认",Vector2(168,686),true)
		hint("鼠标","点击巢内",Vector2(470,686))
		hint("Esc","稍后再来",Vector2(775,686))
	else:
		hint("1  2  3","敲铃" if kind == "bell" else "观察",Vector2(168,686),true)
		hint("←  →","选择",Vector2(470,686))
		hint("空格","确认",Vector2(775,686))
	hint("右键","返回",Vector2(1100,686))


func _instructions(heading: String, line1: String, line2: String, highlight := false) -> void:
	caption(heading,Vector2(1048,160),fit_px(heading,338,34),RUST if highlight else TEXT,title_face)
	divider(880,192,336)
	caption(line1,Vector2(1048,222),fit_px(line1,348,20),TEXT)
	caption(line2,Vector2(1048,253),fit_px(line2,348,18,regular),SUB,regular)
	tile(Rect2(877,285,342,162),false,false,PALE)


func _action(label: String) -> void:
	command(ACT,"空格",label,true,ACT.has_point(_cursor),23)


func _pin(at: Vector2, key: String, label: String, selected: bool, active: bool, span := 133) -> void:
	var box := Rect2(at-Vector2(span*0.5,24),Vector2(span,48))
	_bevel(Rect2(box.position+Vector2(0,3),box.size),SHADOW,8)
	_bevel(box, GOLD if active else (MINT if selected else WHITE),8)
	_bevel(box.grow(-3),RUST if active else (TIDE if selected else INK),6)
	cap(Rect2(box.position+Vector2(10,8),Vector2(33,32)), key,active,18)
	caption(label,at+Vector2(19,0),20,FOAM)


func _draw_fish() -> void:
	var bite := phase == "bite"
	var ready := phase in ["ready","miss"]
	var nibble := phase == "wait" and (absf(_elapsed-0.52)<0.13 or absf(_elapsed-1.20)<0.12)
	var air := clampf(_elapsed / CAST_TIME,0,1) if phase == "cast" else (0.0 if ready else 1.0)
	var water := Vector2(555,412)
	var dip := (30 if bite else (8 if nibble else 0))
	var tip := _rod(air, bite)
	var bob := (Vector2(359,387).lerp(water,air) + Vector2(0,dip + 3*sin(_clock*3) - 105*sin(PI*air))).round()
	var line := PackedVector2Array()
	var hook := bob - Vector2(0,39)
	for n in 17:
		line.append(tip.bezier_interpolate(tip+Vector2(4,65), hook-Vector2(8,12), hook, n/16.0))
	draw_polyline(line,Color("173e5566"),3)
	draw_polyline(line,Color("fffce6ed"),1)
	if air == 1:
		_ripples(water,bite or nibble)
	_piece(3,bob,88)
	if air == 1:
		# 露出漂尖，水花围住下沉的浮子。
		var waterline := water.y + 12
		var cut := Rect2(bob.x-17,waterline,34,maxf(0,bob.y+46-waterline))
		var source := Rect2((cut.position-SCENE.position)*_backdrop.get_size()/SCENE.size,cut.size*_backdrop.get_size()/SCENE.size)
		draw_texture_rect_region(_backdrop,cut,source,Color(1,1,1,0.89))
		draw_line(Vector2(bob.x-21,waterline),Vector2(bob.x+21,waterline),Color("e5ffff"),2)
	if bite:
		_pin(water-Vector2(0,76+4*sin(_clock*8)),"!","起竿",false,true)
		for i in 8:
			var v := fmod(_elapsed*2.4+i*0.35,1.0)
			var offset := Vector2((19+v*59)*(-1 if i%2 == 0 else 1), (9-i*3) - (21+2*i)*sin(v*PI))
			star(water+offset,4,WHITE)
	elif phase == "wait":
		caption("试探…" if nibble else "等一等",water-Vector2(0,78),20,WHITE,heavy,5,TEXT)
	var label := "抛线"
	var status := "准备抛线"
	var progress := 0.0
	match phase:
		"ready":
			_instructions("抛线入水","点水面或按空格抛线。","等浮漂沉下去，再按一次起竿。")
			if _claimed:
				status = Forms.title(species,0) + "出没" if not species.is_empty() else "网兜已空"
		"cast","wait":
			status = "轻轻试探" if nibble else ("鱼线飞出" if phase == "cast" else "静候咬钩")
			_instructions("看住浮漂","轻轻晃动时别急着收线。","看到「起竿」再按空格或点水面。")
			progress = _elapsed/_wait_time if phase == "wait" else 0.0
		"bite":
			status = "已咬钩" if _assist else "起竿时机"
			_instructions("咬钩了！","现在按空格或点击水面！","不限时，准备好再起竿。" if _assist else "赶在橙色条耗尽前收线。",true)
			label = "起竿！"
			progress = 1.0 if _assist else 1.0-_elapsed/BITE_TIME
		"miss":
			_instructions("脱钩了",_message,"再试一次，等「起竿」出现。",true)
			label = "再抛一次"
			status = "重新挂饵"
	_piece(3,Vector2(925,365+4*sin(_clock*3)),110)
	caption(status,Vector2(1074,338),fit_px(status,224,26),RUST if bite else TIDE)
	bar(Rect2(964,379,225,17),progress,ACCENT if bite else SPRING)
	command(ASSIST,"H","不限时已开" if _assist else "开启不限时",false,ASSIST.has_point(_cursor))
	if phase in ["cast","wait"]:
		tile(ACT,false,false,GLASS)
		caption("还没咬钩，先别收线",ACT.get_center(),20,TIDE)
	else:
		_action(label)


func _rod(air: float, bite: bool) -> Vector2:
	var base := Vector2(161,631)
	var tip := Vector2(351,245).lerp(Vector2(443,303),air)
	tip.y += sin(_clock*2)*3 + (21 if bite else 0)
	var middle := base.lerp(tip,0.6)-Vector2(15,48 if bite else 21)
	var previous := base
	for i in range(1,11):
		var u := i/10.0
		var next := base.bezier_interpolate(base.lerp(middle,0.5),middle,tip,u).round()
		var width := 18.0 if i <= 2 else 13.0 - i
		draw_line(previous,next,INK,width+4)
		draw_line(previous,next,Color("8a432a") if i <= 2 else BRASS,width)
		draw_line(previous-Vector2(1,1),next-Vector2(1,1),GOLD,2)
		if i%2 == 0:
			draw_circle(next,width*0.62+2,INK)
			draw_circle(next,width*0.62,TEAL)
			star(next-Vector2(2,1),3,WHITE)
		previous = next
	return tip


func _ripples(at: Vector2, strong: bool) -> void:
	draw_set_transform(at,0,Vector2(1,0.39))
	for i in 3:
		var t := fmod(_clock*(1.2 if strong else 0.6)+i/3.0,1.0)
		var r := 19 + t * (112 if strong else 76)
		for a in [0,PI]:
			draw_arc(Vector2.ZERO,r,a+t,a+t+2.6,24,Color(0.83,1,0.98,0.9-t*0.86),3)
	draw_set_transform(Vector2.ZERO)


func _bell_x(i: int) -> float:
	return 215.0 + i*217.0


func _draw_bells() -> void:
	var listening := phase == "listen"
	for i in 3:
		var selected := i == _focus and not listening
		var glowing := i == _active and _flash > 0
		var strength := _flash / 0.56 if glowing else 0.0
		var swing := 0.045*sin(1.8*_clock+0.78*i) + strength*0.18*sin(17*_flash)
		var start := Vector2(_bell_x(i),151)
		var cord := 42 if i == 1 else 70
		var bell_center := start + Vector2(0,cord+95).rotated(swing)
		if glowing:
			var tone := GOLD if _message.is_empty() else CORAL
			draw_circle(bell_center,110,Color(tone,strength*0.46))
			for j in 2:
				draw_arc(bell_center,98+18*j+(1-strength)*18,0,TAU,48,Color(WHITE,strength),4)
			for j in 8:
				star(bell_center+Vector2.from_angle(j*PI/4)*(126-16*strength),9,WHITE)
		draw_set_transform(start,swing)
		draw_line(Vector2.ZERO,Vector2(0,cord+17),INK,6)
		draw_line(Vector2.ZERO,Vector2(0,cord+17),GOLD,2)
		diamond(Vector2.ZERO,9,INK)
		diamond(Vector2.ZERO,6,GOLD)
		_piece(i,Vector2(0,cord+148),296)
		draw_set_transform(Vector2.ZERO)
		_pin(Vector2(start.x,578),str(i+1),BELL_LABELS[i],selected,glowing)
	var tip := "听铃声，记住亮起的编号。" if listening else "按 1、2、3 或点击风铃。"
	var detail := "静音也能看下方的四拍顺序。" if listening else "按刚才的顺序敲响，不限时。"
	if not _message.is_empty(): detail = _message
	_instructions("听风示范" if listening else ("轮到你了" if _message.is_empty() else "再听听看"),tip,detail,not _message.is_empty())
	var current := maxi(_beat,0) if listening else _matched
	caption("第 %d 拍  /  4" % (current+1) if _beat >= 0 or not listening else "准备听铃",Vector2(1048,319),21,TIDE)
	for i in 4:
		var hit := i == _beat and listening
		var played := i < _matched or (listening and i < _beat)
		var visible_note := played or hit or _assist
		var slot := Rect2(900+77*i,351,65,66)
		var highlighted := hit or (not listening and current == i)
		_bevel(slot, RUST if highlighted else (RIM if played else LINE),7)
		_bevel(slot.grow(-2),SUN if highlighted else (MINT if played else FOAM),6)
		caption(str(order[i]+1) if visible_note else "·",slot.get_center(),30,RUST if highlighted else (TEXT if played else SUB))
	command(SHOW_NOTES,"H","隐藏" if _assist else "提示",false,SHOW_NOTES.has_point(_cursor))
	command(REPLAY,"R","重听",false,REPLAY.has_point(_cursor))
	_action("跳过示范" if listening else "敲%s铃" % BELL_LABELS[_focus])


func _draw_nest() -> void:
	for i in 11:
		var progress := fmod(_clock*0.14 + i*0.077,1)
		var mote := Vector2(91+fmod(i*139.0,688)+12*cos(_clock*1.2+i),575-366*progress)
		star(mote,2+i%3,Color(GOLD,0.85*sin(progress*PI)))
	if phase == "observe":
		for i in 3:
			var at: Vector2 = SPOTS[i]
			var seen := i in _seen
			if species in Clues.FINDINGS:
				Clues.detail(self,species,i,at+Vector2(0,14),_clock,_tide,_flags.has("pair_done_sprout"))
				if not seen: star(at+Vector2(26,4),5+sin(_clock*3),GOLD)
			elif not seen:
				star(at+Vector2(0,3),12+sin(4*_clock)*3,INK)
				star(at+Vector2(0,3),9+sin(4*_clock)*3,GOLD)
			else:
				_piece(5,at+Vector2(12,8),46+_flash*18)
			_pin(at-Vector2(0,40),str(i+1),"看过" if seen else TRACES[i],i == _focus,not seen and i == _focus)
		_instructions("谁住在这里？","任选两处不同的线索。",_message if _message else "点标记或按 1、2、3 观察。")
		_piece(5,Vector2(937,367),85)
		caption("观察进度",Vector2(1096,328),20,SUB)
		caption("%d  /  2" % _seen.size(),Vector2(1096,366),29,TIDE)
		bar(Rect2(1008,400,176,12),_seen.size()/2.0)
		caption("巢边有现成的野果，可免费投喂。",Vector2(1048,492),18,SUB,regular)
		_action("观察%s" % TRACES[_focus])
		return
	var local := _portrait != null
	var guest := Forms.title(species,0) if local else "巢边的果篮"
	var clue: String = Ecology.HINTS.get(species,"巢窝里有一小片新压出的凹痕。") if local else "看看草叶下有没有留下补给。"
	var feedback := "试着用野果引它出来。" if _fed else "先放下野果，下次来就能诱出。"
	if species in Clues.FINDINGS:
		clue=Clues.nest_line(species,_flags,_tide)
		var lead:=Clues.lead(species,_flags,_tide)
		var bar_box:=Rect2(86,547,692,60)
		_bevel(bar_box,INK,8)
		caption(lead,bar_box.get_center(),fit_px(lead,652,23),FOAM)
		if _message!="": badge(Rect2(189,151,486,46),_message,GLASS,20,TIDE)
		Clues.detail(self,species,2,Vector2(266,465),_clock,_tide,_flags.has("pair_done_sprout"))
	if not local: feedback = "这里只能找到道具。"
	_instructions("听见脚步了" if _fed and local else "巢边的发现",clue,feedback)
	if local:
		var extent := _portrait.get_size()
		extent *= minf(136/extent.x,128/extent.y)
		draw_texture_rect(_portrait,Rect2((Vector2(960,365)-extent*0.5).round(),extent.round()),false)
	else:
		_piece(4,Vector2(959,365),114)
	caption(guest,Vector2(1118,344),fit_px(guest,158,24),TEXT)
	badge(Rect2(1050,377,136,34),"已投喂" if _fed else "免费投喂",GLASS if _fed else SUN,17,TIDE if _fed else RUST)
	var nest_center := Vector2(431,364)
	if _fed and local:
		var extent := _portrait.get_size()
		extent *= minf(194/extent.x,172/extent.y)
		var foot := nest_center+Vector2(0,69+4*sin(4*_clock))
		draw_set_transform(foot,0,Vector2(1,0.19))
		draw_circle(Vector2.ZERO,extent.x*0.42,Color("22172384"))
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect(_portrait,Rect2((foot-extent*Vector2(0.5,1)).round(),extent.round()),false)
		_piece(4,Vector2(577,461),89)
	else:
		_piece(4,nest_center+Vector2(0,12+3*sin(_clock*3)),125)
	for i in 5:
		star(nest_center+Vector2.from_angle(_clock*0.42+TAU*i/5)*Vector2(140,85),6+2*sin(3*_clock+i),WHITE)
	caption("诱出后将进入野外对战。" if _fed and local else "不消耗背包里的道具。",Vector2(1048,492),19,SUB,regular)
	_action(("诱出%s" % guest if local else "查看物资") if _fed else "放下野果")
