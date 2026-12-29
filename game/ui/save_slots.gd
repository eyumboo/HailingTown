extends "res://ui/porcelain.gd"
## 选角与旅行共用。由入口独占转发输入，选中与关闭信号互斥。
signal chosen(slot: int, path: String)
signal closed
const Slots = preload("res://core/save_slots.gd")
const HERO := {"a1":preload("res://art/a1.png"), "c2":preload("res://art/c2.png")}
const PLACES := {
	"town":"海铃镇","meadow":"滨海草原","shore":"退潮石滩","forest":"海岸森林","vault":"潮钟遗窟",
	"train":"跨海列车","depot":"雾礁岛车站","magnet":"磁砂海岸","rail":"高架铁路","pump":"发电所泵房","grid":"配电层","core":"深海机组",
	"yard":"废弃货运站","rust":"锈轨峡谷","loft":"风鸣栈桥","mine":"赤铜矿场","dock":"沉船坞","cold":"霜晶洞窟","works":"地下维修区","hangar":"海底轨道机库",
	"port":"贝灯港","flats":"镜盐滩","mangrove":"红树林沼泽","coral":"珊瑚墓园","belfry":"沉没钟楼","arcade":"海底回廊","sanctum":"潮汐神殿",
	"skydock":"星落平台","plumetown":"风羽镇","cloudfield":"云牧草原","invertwood":"倒悬森林","windgorge":"逐风峡谷","boltisle":"雷暴浮岛","skycity":"天空王城","skytemple":"苍穹神殿",
	"sands":"落金沙丘","moonwell":"月泉镇","bonefield":"白骨荒原","jadepool":"翡翠绿洲","sandrift":"流沙峡谷","mirage":"万镜王城","sunken":"沉没古都","hourtemple":"永恒沙漏神殿"}
const EXIT := Rect2(1060,39,158,52)
const USE := Rect2(984,612,220,56)
const COPY := Rect2(746,612,216,56)
const WALK_COPY := Rect2(728,434,250,56)
const RESTORE := Rect2(988,479,216,54)
const PREV := Rect2(85,481,58,50)
const NEXT := Rect2(419,481,58,50)
const NO := Rect2(405,447,215,56)
const YES := Rect2(660,447,215,56)
var book := Slots.new()
var slot := 1
var cards := {}
var entries := []
var page := 0
var message := ""
var dialog := ""
var affirmative := false
var enabled := false
var _base := ""
var _done := false
var _pointer := Vector2(-1,-1)


func _ready() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = VIEW.size


func browse(journey, walking := false, temporary := false) -> void:
	_done = false
	_base = get_tree().root.get_meta("journey_file",Slots.Journey.DEFAULT_FILE)
	enabled = book.bind(journey,_base,walking,temporary)
	slot = book.current
	page = 0
	dialog = ""
	message = "" if enabled else book.error
	_refresh()


func _refresh() -> void:
	cards.clear()
	entries.clear()
	if enabled:
		for i in range(1,Slots.COUNT+1):
			if not book.walking or i == slot: cards[i] = book.overview(i)
		entries = book.snapshots(slot)
		page = clampi(page,0,maxi(0,entries.size()-1))
	queue_redraw()


func _select(i: int) -> void:
	if book.walking or i == slot: return
	slot = i
	page = 0
	message = ""
	entries = book.snapshots(slot)


func _finish(use_slot: bool) -> void:
	_done = true
	book.cancel()
	if use_slot: chosen.emit(slot,Slots.path_for(slot,_base))
	else: closed.emit()


func _matches_display() -> bool:
	# 文件也可能在浏览列表时发生变化。先换成最新概况，绝不按旧画面确认新文件。
	var card: Dictionary = cards[slot]
	var history := entries.duplicate()
	_refresh()
	if cards[slot]==card and entries==history: return true
	message = "存档或备份已变化，请重新核对"
	return false


func _backup(confirmed := false) -> void:
	if not confirmed and not _matches_display(): return
	if not confirmed and not entries.is_empty() and entries[0].suffix == Slots.MANUAL:
		if book.prepare_backup(slot):
			dialog = "backup"
			affirmative = false
		else:
			message = book.error
			_refresh()
		return
	var ok := book.confirm_backup() if confirmed else book.backup(slot)
	if ok:
		page = 0
		message = "已为存档 %02d 保留手动备份" % slot
	else: message = book.error
	_refresh()


func _dialog_input(key: int, click: bool, back: bool) -> void:
	if key==KEY_LEFT: affirmative = false
	elif key==KEY_RIGHT: affirmative = true
	elif key==KEY_TAB: affirmative = not affirmative
	var accept := (click and YES.has_point(_pointer)) or (key in [KEY_ENTER,KEY_KP_ENTER] and affirmative)
	if back or (click and NO.has_point(_pointer)) or (key in [KEY_ENTER,KEY_KP_ENTER] and not affirmative):
		book.cancel()
		dialog = ""
	elif accept:
		var restore := dialog == "restore"
		dialog = ""
		if not restore: _backup(true)
		elif book.confirm_restore(): _finish(true)
		else:
			message = book.error
			_refresh()


func handle(event: InputEvent) -> void:
	if _done: return
	if event is InputEventMouseMotion:
		_pointer = event.position
		queue_redraw()
		return
	var key := 0
	var button := 0
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.keycode
	elif event is InputEventMouseButton and event.pressed and not event.double_click:
		button = event.button_index
		_pointer = event.position
	else: return
	queue_redraw()
	var click := button == MOUSE_BUTTON_LEFT
	var back := key == KEY_ESCAPE or button == MOUSE_BUTTON_RIGHT or (click and EXIT.has_point(_pointer))
	if not dialog.is_empty():
		_dialog_input(key,click,back)
		return
	if back:
		_finish(false)
		return
	if not enabled: return
	if key == KEY_B or (click and (WALK_COPY if book.walking else COPY).has_point(_pointer)):
		if cards[slot].state == "saved": _backup()
		return
	if book.walking: return
	for i in range(1,Slots.COUNT+1):
		if key == KEY_1+i-1 or (click and slot_box(i).has_point(_pointer)):
			_select(i)
			return
	if key in [KEY_LEFT,KEY_RIGHT]:
		_select(wrapi(slot+(-1 if key==KEY_LEFT else 1),1,Slots.COUNT+1))
	elif key in [KEY_ENTER,KEY_KP_ENTER] or (click and USE.has_point(_pointer)):
		if book.choose(slot): _finish(true)
		else: message = book.error
	elif not entries.is_empty():
		var prev := key == KEY_Q or (click and PREV.has_point(_pointer)) or button == MOUSE_BUTTON_WHEEL_UP
		var next := key == KEY_E or (click and NEXT.has_point(_pointer)) or button == MOUSE_BUTTON_WHEEL_DOWN
		if prev or next:
			page = posmod(page+(-1 if prev else 1),entries.size())
			message = ""
		elif key == KEY_R or (click and RESTORE.has_point(_pointer)):
			if entries[page].state != "saved" or not _matches_display(): return
			if book.prepare_restore(slot,entries[page].suffix):
				dialog = "restore"
				affirmative = false
			else:
				message = book.error
				_refresh()


func slot_box(i: int) -> Rect2:
	return Rect2(201 if book.walking else 52+(i-1)*398,195 if book.walking else 125,380,292)


func _stamp(data: Dictionary, precise := false) -> String:
	if not data.time: return "尚未保存"
	var local: int = data.time+int(Time.get_time_zone_from_system().bias)*60
	return Time.get_datetime_string_from_unix_time(local,true).left(19 if precise else 16).replace("-",".")


func _summary(data: Dictionary) -> String:
	if data.state == "empty": return "空存档"
	if data.state == "damaged": return "无法读取"
	return "%s  ·  %s  ·  Lv.%d" % ["男主" if data.hero=="a1" else "女主",PLACES.get(data.zone,"旅途中"),data.level]


func _draw_card(i: int) -> void:
	var box := slot_box(i)
	var center := box.get_center()
	var x := center.x
	var y := box.position.y
	var data: Dictionary = cards[i]
	var selected := i == slot
	if selected:
		_bevel(box.grow(5),DEEP,15)
	elif box.has_point(_pointer):
		_bevel(box.grow(4),RIM,15)
	shell(box,IVORY if selected else PALE)
	badge(Rect2(x-166,y+19,115,35),"存档  %02d" % i,DEEP if selected else GLASS,18,FOAM if selected else TIDE)
	if i == book.current: badge(Rect2(x+72,y+19,94,35),"当前使用",SUN,16,RUST)
	divider(int(x)-164,int(y)+66,328)
	if data.state in ["empty","damaged"]:
		var empty: bool = data.state == "empty"
		medallion(Vector2(x,y+129),38,MINT if empty else SUN)
		if empty:
			draw_rect(Rect2(x-14,y+127,28,5),DEEP)
			draw_rect(Rect2(x-2,y+115,5,28),DEEP)
		else: caption("!",Vector2(x,y+129),36,RUST)
		caption("空存档" if empty else "无法读取",Vector2(x,y+203),25,TEXT if empty else RUST)
		caption("出发时建立新旅程" if empty else "原件已保留，可尝试从备份恢复",Vector2(x,y+249),17,SUB,regular)
		return
	var pos := Vector2(x-109,y+137)
	medallion(pos,51,MINT)
	draw_texture_rect_region(HERO[data.hero],Rect2(pos-Vector2(48,50),Vector2(96,96)),Rect2(0,0,48,48))
	caption(PLACES.get(data.zone,"旅途中"),Vector2(x+59,y+102),25,TEXT)
	var hero := "男主" if data.hero=="a1" else "女主"
	caption("%s   ·   最高 Lv.%d" % [hero,data.level],Vector2(x+59,y+140),18,TIDE)
	caption(_stamp(data),Vector2(x+59,y+174),17,SUB,regular)
	divider(int(x)-164,int(y)+203,328)
	var values := ["队伍  %d"%data.party,"收集  %d"%data.caught,"珍稀  %d"%data.rare]
	for n in 3: caption(values[n],Vector2(x-110+n*110,y+229),17,TEXT)
	var note := "星界门已定位" if data.portal else "仓库  %d  只" % data.storage
	if data.dive: note = "远征进行中"
	if data.state == "fallback": note = "当前使用自动备份"
	caption(note,Vector2(x,y+263),16,RUST if data.state=="fallback" else SUB,regular)


func _action(box: Rect2, key: String, label: String, available: bool, main := false) -> void:
	if available: command(box,key,label,main,box.has_point(_pointer))
	else:
		tile(box,false,false,WASH)
		caption(label,box.get_center(),18,SUB,regular)


func _draw_history() -> void:
	shell(Rect2(52,442,1176,130))
	var present := not entries.is_empty()
	var entry: Dictionary = entries[page] if present else {}
	if entries.size()>1:
		command(PREV,"","‹",false,PREV.has_point(_pointer),28)
		command(NEXT,"","›",false,NEXT.has_point(_pointer),28)
	caption("存档 %02d 的备份" % slot,Vector2(281,484),16,SUB)
	caption(entry.label if present else "暂无备份",Vector2(281,519),21,TEXT)
	if entries.size()>1: caption("Q  ·  %d / %d  ·  E" % [page+1,entries.size()],Vector2(281,550),14,TIDE)
	draw_rect(Rect2(504,465,1,83),LINE)
	if present:
		caption(_summary(entry),Vector2(738,488),20,TEXT if entry.state=="saved" else RUST)
		caption(_stamp(entry),Vector2(738,526),18,SUB,regular)
	else:
		caption("手动备份会单独保留",Vector2(738,488),19,TEXT)
		caption("自动保存不会替换它",Vector2(738,526),17,SUB,regular)
	_action(RESTORE,"R","恢复备份",present and entry.state=="saved")
	shell(Rect2(52,592,1176,96))
	var info := "←  →   选择存档      ·      Q  E   翻看备份" if message.is_empty() else message
	caption(info,Vector2(398,640),fit_px(info,628,18),TIDE)
	_action(COPY,"B","手动备份",cards[slot].state=="saved")
	_action(USE,"Enter","选用此档",cards[slot].state!="damaged",true)


func _draw_walk() -> void:
	shell(Rect2(168,148,944,426))
	_draw_card(slot)
	caption("手动备份",Vector2(853,218),27,TEXT)
	divider(634,251,439)
	if entries.is_empty():
		caption("尚未创建备份",Vector2(853,310),21,TIDE)
		caption("保留此刻的进度，方便日后回到这里",Vector2(853,367),17,SUB,regular)
	else:
		caption(_summary(entries[0]),Vector2(853,306),21,TIDE)
		caption(_stamp(entries[0]),Vector2(853,347),18,SUB,regular)
		caption("自动保存不会替换这份备份",Vector2(853,388),16,SUB,regular)
	_action(WALK_COPY,"B","手动备份",cards[slot].state=="saved",true)
	caption(message if message else "切换存档或恢复备份，请先返回选角页",Vector2(640,533),18,TIDE)


func _draw_dialog() -> void:
	draw_rect(VIEW,SCRIM)
	shell(Rect2(302,168,676,384))
	var restoring := dialog == "restore"
	var source: Dictionary = entries[page] if restoring else cards[slot]
	var target: Dictionary = cards[slot] if restoring else entries[0]
	var title := "恢复存档 %02d ？" if restoring else "替换存档 %02d 的手动备份？"
	caption(title % slot,Vector2(640,216),27,TEXT)
	divider(350,251,580)
	for i in 2:
		var line: Dictionary = target if i==0 else source
		var label: String = ("当前存档" if restoring else "原手动备份") if i==0 else (source.label if restoring else "当前存档")
		badge(Rect2(342,266+62*i,166,41),label,GLASS if i else WASH,16)
		if line.state in ["saved","fallback"]:
			var summary := _summary(line)+"   "+_stamp(line,true)
			caption(summary,Vector2(729,273+62*i),fit_px(summary,411,17),TEXT)
			var details := "收集 %d   ·   珍稀 %d   ·   金币 %d" % [line.caught,line.rare,line.coins]
			caption(details,Vector2(729,299+62*i),fit_px(details,411,15),SUB,regular)
		else:
			caption(_summary(line),Vector2(729,286+62*i),17,SUB)
	var note := "原手动备份将被替换，主档保持不变"
	if restoring:
		note = "恢复前自动留档，可再从备份列表撤回"
		if target.state == "damaged": note = "将另存无法读取的原件，再恢复这份备份"
		elif target.state == "empty": note = "将用这份备份建立主档"
		elif target.state == "fallback": note = "自动备份将继续保留"
	caption(note,Vector2(640,404),18,RUST)
	tab_key(NO,"取消",not affirmative)
	tab_key(YES,"确认恢复" if restoring else "确认替换",affirmative)
	caption("←  →   选择      Enter   确认      Esc   取消",Vector2(640,525),15,SUB,regular)


func _draw() -> void:
	wash()
	shell(Rect2(52,21,1176,88))
	bell(Vector2(105,65),2)
	caption("旅行存档",Vector2(226,64),32,TEXT,title_face)
	caption("旅途中的手动备份" if book.walking else "三段旅程，各自保存",Vector2(478,66),18,SUB,regular)
	command(EXIT,"Esc","返回",false,EXIT.has_point(_pointer))
	if not enabled:
		shell(Rect2(350,270,580,180))
		caption(message,Vector2(640,360),24,TEXT)
		return
	if book.walking: _draw_walk()
	else:
		for i in range(1,Slots.COUNT+1): _draw_card(i)
		_draw_history()
	if not dialog.is_empty(): _draw_dialog()
