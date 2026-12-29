extends "res://ui/rare_skin.gd"
## 与展览馆共用美术，发现和收集都只看本次旅行档。切换画面不会掷出新的野生个体。
signal closed
signal locate(id: String)
signal celebrate

const Catalog := preload("res://art/rare/catalog.gd")
const Habitats := preload("res://core/habitats.gd")
const Forms := preload("res://core/forms.gd")
const Routes := preload("guide_route.gd")
const Hunt := preload("res://core/rare_hunt.gd")
const IDS := Habitats.IDS
const FILTERS := ["全部","未收集","已收集","可寻踪"]
const AWARDS := Hunt.AWARDS
const PER_PAGE := 8
const BOOK := Rect2(908,16,195,42)
const BACK := Rect2(1118,16,137,42)
const PREV := Rect2(38,597,66,35)
const NEXT := Rect2(205,597,66,35)
const REGISTER := Rect2(953,308,282,46)
const CURRENT := Rect2(953,143,282,41)
const EVENT := Rect2(953,569,282,49)
const MAP := Rect2(745,577,158,42)
const OTHER := Rect2(611,577,123,42)
const HONOR := Rect2(880,574,275,48)
const RESET := Rect2(502,395,276,49)
const ALT := Rect2(822,486,295,44)
const DIM := Color("85aab5")
const FRAME := Color("0d2b45")
const TRACE := Color("f3d187")
var _trip
var _hunt
var _lab := false
var _known := {}
var _choices := []
var _places := []
var _sheet: Texture2D
var _forms_found := 0
var _forms_total := 0
var _notice := ""
var _failed := false
var mode := "book"
var filter_index := 0
var rows := []
var index := 0
var id := ""
var stage := 0
var form := {}
var area := ""


func _ready() -> void:
	super()
	size = VIEW.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func browse(journey, focus_id: String = "", lab: bool = false) -> void:
	_trip = journey
	_hunt = journey.hunt
	_lab = lab
	pointer = Vector2(-1,-1)
	_known = journey.collection()
	_known.merge(journey.seen)
	_known.merge(_hunt.seen)
	_choices = [IDS.duplicate(),[],[],[]]
	_forms_total = 0
	_forms_found = 0
	for key in IDS:
		_forms_total += Forms.count_for(key)
		_forms_found += int(_hunt.caught.get(key,-1)) + 1
		_choices[2 if _hunt.caught.has(key) else 1].append(key)
		if _known.get(key,false): _choices[3].append(key)
	if focus_id not in IDS:
		focus_id = _hunt.target
		if focus_id == "": focus_id = _hunt.event.get("id","")
		if focus_id == "" and not _choices[3].is_empty(): focus_id = _choices[3].front()
	mode = "book"
	_filter(0,focus_id)


func _filter(which: int, focus: String) -> void:
	filter_index = posmod(which,FILTERS.size())
	rows = _choices[filter_index]
	_select(maxi(0,rows.find(focus)))


func _select(i: int) -> void:
	_notice = ""
	if rows.is_empty():
		id = ""
		index = 0
		form = {}
		queue_redraw()
		return
	index = posmod(i,rows.size())
	id = rows[index]
	_places = Habitats.zones(id)
	area = _trip.zone if _trip.zone in _places else _places[0]
	if _hunt.event.get("id","") == id: area = _hunt.event.zone
	_stage(maxi(0,_hunt.caught.get(id,0)))


func _stage(which: int) -> void:
	stage = posmod(which,Forms.count_for(id))
	form = Catalog.get_form(id,stage)
	queue_redraw()


func _revealed(at: int) -> bool:
	return _hunt.caught.get(id,-1) >= at or (at == 0 and _hunt.seen.has(id))


func _register() -> void:
	if id in Habitats.TALES:
		locate.emit(id)
		return
	if not _known.get(id,false):
		_notice = "先在野外发现这个家族，再登记寻踪。"
		_failed = true
		return
	var old: String = _hunt.target
	_hunt.select("" if old == id else id)
	_failed = not _trip.save()
	if _failed:
		_notice = "寻踪已更新，未能保存，请检查存档。"
	elif old == id:
		_notice = "寻踪已暂停，进度会为你保留。"
	else:
		_notice = "已登记%s，概率从新出现的个体开始计算。" % Forms.title(id,0)


func _jump(key: String) -> void:
	if key not in IDS: return
	if key not in rows: _filter(0,key)
	else: _select(rows.find(key))


func _find() -> void:
	if id in Habitats.TALES:
		locate.emit(id)
		return
	if id == "": return
	var region: String = Habitats.PARENT.get(area,area)
	if region == _trip.zone and locate.has_connections():
		locate.emit(id)
		return
	mode = "map"
	_sheet = Routes.sheet(region)


func _alternate() -> void:
	if _places.size() < 2: return
	area = _places[1-_places.find(area)]
	if mode == "map": _find()


func _back() -> void:
	if mode == "book": closed.emit()
	else: mode = "book"


func _page() -> int:
	return floori(float(index)/PER_PAGE)


func _pages() -> int:
	return ceili(float(rows.size())/PER_PAGE)


func _turn(by: int) -> void:
	if not rows.is_empty(): _select(posmod(_page()+by,_pages())*PER_PAGE)


func _choice(i: int) -> Rect2:
	return Rect2(283+i*130,16,123,42)


func _row(i: int) -> Rect2:
	return Rect2(36,136+i*57,237,52)


func _stage_card(i: int) -> Rect2:
	var width := 594.0/Forms.count_for(id)
	return Rect2(313+i*width,399,width-7,55)


func handle_input(e: InputEvent) -> void:
	if not _trip: return
	if e is InputEventMouseMotion:
		pointer = e.position
	elif e is InputEventKey and e.pressed:
		var k: int = e.keycode if e.keycode else e.physical_keycode
		if e.echo and k not in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]: return
		_notice = ""
		pointer = Vector2(-1,-1)
		_press(k)
	elif e is InputEventMouseButton and e.pressed:
		pointer = e.position
		_notice = ""
		match e.button_index:
			MOUSE_BUTTON_RIGHT: _back()
			MOUSE_BUTTON_LEFT: _click(pointer)
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				if mode == "book" and not rows.is_empty():
					_select(index + (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
	else: return
	queue_redraw()


func _press(k: int) -> void:
	if k in [KEY_ESCAPE,KEY_BACKSPACE,KEY_H,KEY_R]:
		_back()
		return
	if mode == "awards":
		if k == KEY_C: _back()
		elif k in [KEY_ENTER,KEY_KP_ENTER] and _hunt.caught.size() >= 58: celebrate.emit()
		return
	if mode == "map":
		if k in [KEY_X,KEY_LEFT,KEY_RIGHT]: _alternate()
		elif k == KEY_M: _back()
		return
	match k:
		KEY_G: _filter(filter_index+1,id)
		KEY_C: mode = "awards"
		KEY_T: _jump(_hunt.target)
		KEY_J: _event_route()
		KEY_Q,KEY_PAGEUP: _turn(-1)
		KEY_E,KEY_PAGEDOWN: _turn(1)
		_:
			if id == "": return
			match k:
				KEY_ENTER,KEY_KP_ENTER: _register()
				KEY_UP,KEY_W: _select(index-1)
				KEY_DOWN,KEY_S: _select(index+1)
				KEY_LEFT,KEY_A: _stage(stage-1)
				KEY_RIGHT,KEY_D: _stage(stage+1)
				KEY_M: _find()
				KEY_X: _alternate()


func _event_route() -> void:
	if _hunt.event.is_empty(): return
	_jump(_hunt.event.id)
	_find()


func _click(at: Vector2) -> void:
	if BACK.has_point(at):
		_back()
		return
	if mode == "awards":
		if HONOR.has_point(at) and _hunt.caught.size() >= 58: celebrate.emit()
		return
	if mode == "map":
		if ALT.has_point(at): _alternate()
		return
	for i in FILTERS.size():
		if _choice(i).has_point(at):
			_filter(i,id)
			return
	if BOOK.has_point(at): mode = "awards"
	elif id == "":
		if RESET.has_point(at): _filter(filter_index+1,id)
	elif PREV.has_point(at): _turn(-1)
	elif NEXT.has_point(at): _turn(1)
	elif CURRENT.has_point(at): _jump(_hunt.target)
	elif EVENT.has_point(at): _event_route()
	elif REGISTER.has_point(at): _register()
	elif MAP.has_point(at): _find()
	elif OTHER.has_point(at): _alternate()
	else:
		for i in mini(PER_PAGE,rows.size()-_page()*PER_PAGE):
			if _row(i).has_point(at):
				_select(_page()*PER_PAGE+i)
				return
		for i in form.count:
			if _stage_card(i).has_point(at):
				_stage(i)
				return


func _draw() -> void:
	if not _trip: return
	_ground()
	_pearl(Vector2(50,36))
	_line_text("珍稀图鉴",Rect2(91,16,154,41),32,BRIGHT,title_face,false)
	_button(BACK,"Esc","返回")
	match mode:
		"map": _draw_route()
		"awards": _draw_awards()
		_:
			for i in FILTERS.size():
				_button(_choice(i),"",FILTERS[i]+"  %d" % _choices[i].size(),filter_index==i,MINT,17)
			key_hint("G","筛选",Vector2(848,37),LIGHT)
			_button(BOOK,"C","收藏  %d / %d" % [_hunt.caught.size(),IDS.size()],true,TRACE)
			if id == "":
				_badge_ring(Vector2(640,208))
				var line: String = ["","已集齐全部珍稀家族","还没有捕获珍稀精灵","还没有发现任何家族"][filter_index]
				var hint_text: String = ["","在收藏页查看全部奖励和纪念场景。","切到「可寻踪」，选一个已见家族开始寻踪。","走近野生精灵，就能记录并寻踪这个家族。"][filter_index]
				caption(line,Vector2(640,318),28,BRIGHT,title_face)
				caption(hint_text,Vector2(640,361),18,LIGHT)
				_button(RESET,"G","继续筛选",true)
				return
			_draw_index()
			_draw_pair()
			_draw_target()
			_draw_event()
			_draw_footer()


func _draw_index() -> void:
	_bevel(Rect2(24,91,261,554),FRAME,10)
	_line_text("家族名册",Rect2(44,99,100,28),19,BRIGHT,title_face,false)
	caption("珍稀已见 %d / %d" % [_hunt.seen.size(),IDS.size()],Vector2(207,114),15,LIGHT)
	for i in mini(PER_PAGE,rows.size()-_page()*PER_PAGE):
		var key: String = rows[_page()*PER_PAGE+i]
		var box := _row(i)
		var yes := _known.has(key)
		var active := key == id
		var tracked: bool = key == _hunt.target
		var bg := MINT if active else (AZURE if box.has_point(pointer) else BAY)
		_bevel(box,bg,6)
		var y := box.get_center().y
		var tint := TIDE if active else LIGHT
		var ink := TEXT if active else FOAM
		caption("%02d" % (IDS.find(key)+1),Vector2(55,y),15,tint)
		if yes:
			var tex := Catalog.Roster.texture(Forms.art(key,0))
			_picture(tex,Rect2(72,y-21,42,42))
		else:
			draw_circle(Vector2(93,y),16,Color("0f43516b"))
			caption("?",Vector2(93,y),20,tint)
		_line_text(Forms.title(key,0) if yes else "未知家族",Rect2(121,y-16,80,32),17,ink,heavy,false)
		var status := "已获得" if _hunt.caught.has(key) else ("已发现" if _hunt.seen.has(key) else "未见")
		var tone := TRACE if _hunt.caught.has(key) else (MINT if _hunt.seen.has(key) else DIM)
		if tracked:
			status = "寻踪中"
			tone = SUNSET
		if tracked or _hunt.seen.has(key): badge(Rect2(207,y-13,58,26),status,tone,14)
		else: caption(status,Vector2(236,y),14,tint if active else DIM)
	_button(PREV,"","‹ Q")
	_button(NEXT,"","E ›")
	caption("%d  /  %d" % [_page()+1,_pages()],Vector2(155,616),18,LIGHT)


func _draw_pair() -> void:
	var known := _known.has(id)
	var seen: bool = _hunt.seen.has(id)
	var unlocked := _revealed(stage)
	var tint: Color = form.accent if unlocked else MINT
	_bevel(Rect2(297,91,622,554),FRAME,10)
	_line_text("档案  %02d" % (IDS.find(id)+1),Rect2(321,100,112,35),17,LIGHT,heavy,false)
	caption(form.name if known else "未知家族",Vector2(608,117),27,BRIGHT,title_face)
	if known: badge(Rect2(803,101,95,31),"%s属性" % form.element,ELEMENTS[form.element],16)
	for i in 2:
		var rect := Rect2(314+298*i,146,290,241)
		var glow := TRACE if i else MINT
		_bevel(rect.grow(2),EDGE if i == 0 else glow,4)
		_pool(rect,tint if i else MINT,i == 1)
		var visible_art := unlocked if i else known
		var tex: Texture2D = form.rare if i else form.normal
		var bounds := Rect2(rect.position+Vector2(17,43),rect.size-Vector2(34,56))
		if visible_art:
			_picture(tex,bounds)
		else:
			var scale_px := minf(bounds.size.x/tex.get_width(),bounds.size.y/tex.get_height())
			var sz := (tex.get_size()*scale_px).round()
			var dst := Rect2((bounds.get_center()-sz*.5).round(),sz)
			draw_texture_rect(tex,dst,false,Color(0,0,0,.69))
			caption("?",bounds.get_center(),35,LIGHT,heavy,5,NIGHT)
		var label := "普通形态"
		if i: label = "珍稀  ·  "+str(form.title) if seen else "珍稀形态"
		caption(label,Vector2(rect.get_center().x,169),18,glow)
	var current: int = _hunt.caught.get(id,-1)
	for i in form.count:
		var box := _stage_card(i)
		var selected: bool = i == stage
		_bevel(box,MINT if selected else (AZURE if box.has_point(pointer) else BAY),6)
		var label: String = Forms.title(id,i) if known else ["初形","中形","终形"][2 if i == form.count-1 else i]
		var status := "已获得" if i == 0 else "已进化"
		if current < i:
			status = "已发现" if _revealed(i) else ("未发现" if i == 0 else "未进化")
		caption(label,box.get_center()-Vector2(0,11),17,TEXT if selected else FOAM)
		caption(status,box.get_center()+Vector2(0,12),14,TIDE if selected else (TRACE if _revealed(i) else LIGHT))
	if seen:
		_story(form.story)
	else:
		caption("发现珍稀个体后，可查阅它的生态记录。",Vector2(608,493),18,LIGHT,regular)
	draw_rect(Rect2(318,532,580,1),EDGE)
	var location := "%s   ·   %s" % [Habitats.ZONES[area],Habitats.spot_in(id,area)]
	_line_text(location,Rect2(322,545,395,27),19,BRIGHT,heavy,false)
	var tip := "靠近后接触精灵，进入战斗。"
	if id in Habitats.TALES: tip="完成列传后，可挑战珍稀伙伴。"
	if Habitats.trace_in(id,area): tip = "在痕迹旁静观，等精灵现身。"
	if area in Habitats.PARENT: tip = "靠近精灵按 Enter 相遇。"
	_line_text(tip,Rect2(322,581,278,34),17,LIGHT,regular,false)
	if _places.size() > 1: _button(OTHER,"X","换地点",false,MINT,16)
	var local: bool = Habitats.PARENT.get(area,area) == _trip.zone
	_button(MAP,"M","看列传" if id in Habitats.TALES else ("地图定位" if local else "查路线"),false)


func _story(s: String) -> void:
	# 在句子中段附近选自然停顿，避免短句与句末标点单独挤到下一行。
	if regular.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x <= 563:
		caption(s,Vector2(608,493),17,FOAM,regular)
		return
	var mid := roundi(s.length()*.5)
	var split := mid
	for i in range(0,6):
		if s[mid+i] in "，。、":
			split = mid+i+1
			break
		if s[mid-i] in "，。、":
			split = mid-i+1
			break
	if s[split] in "，。、": split += 1
	var lines := [s.left(split),s.substr(split)]
	var px := mini(fit_px(lines[0],564,17,regular),fit_px(lines[1],564,17,regular))
	for i in 2: caption(lines[i],Vector2(608,480+i*26),px,FOAM,regular)


func _draw_target() -> void:
	var tracking: bool = _hunt.target == id
	var other: bool = _hunt.target != "" and not tracking
	var known := _known.has(id)
	var progress: int = _hunt.progress.get(id,0)
	var rate: int = _hunt.rate(id)
	_bevel(Rect2(932,91,324,348),FRAME,10)
	caption("研究所寻踪" if _lab else "定向寻踪",Vector2(1094,117),23,BRIGHT,title_face)
	if _hunt.target == "":
		badge(CURRENT,"尚未登记目标",BAY,17,LIGHT)
	else:
		_button(CURRENT,"T","目标  ·  "+Forms.title(_hunt.target,0),false,MINT,17)
	if id in Habitats.TALES:
		caption("列传限定",Vector2(1094,220),21,TRACE)
		caption("《"+Habitats.TALE_TITLES[id]+"》",Vector2(1094,259),20,FOAM)
		_button(REGISTER,"Enter","查看精灵列传",true,MINT)
		caption("已结识珍稀伙伴" if _hunt.caught.has(id) else "完成故事后，赢下专属挑战。",Vector2(1094,382),16,LIGHT,regular)
		return
	var rule := "寻踪遭遇率" if tracking else "自然遭遇率"
	caption(rule,Vector2(1018,216),17,LIGHT)
	caption("%d%%" % rate,Vector2(1018,255),35,TRACE if tracking else MINT)
	caption("本族进度",Vector2(1167,216),17,LIGHT)
	caption("%d / 20" % progress,Vector2(1167,254),25,FOAM)
	draw_rect(Rect2(1095,207,1,63),EDGE)
	bar(Rect2(953,283,282,10),progress/20.0,LAGOON)
	var label := "暂停寻踪" if tracking else ("更换目标" if other else "登记寻踪")
	if known:
		if not tracking: label += "  ·  %d%%" % Hunt.RATES[floori(progress/5.0)]
		_button(REGISTER,"Enter",label,true,TRACE if tracking else MINT)
	else:
		badge(REGISTER,"先发现该家族，再登记寻踪",BAY,16,LIGHT)
	var tip := "捕获或击败目标，累积寻踪进度。"
	if tracking:
		if progress == 20: tip = "下一只新出现的目标必为珍稀。"
		else: tip = "再捕获或击败 %d 只，概率升至 %d%%。" % [5-progress%5,Hunt.RATES[floori(progress/5.0)+1]]
	caption(tip,Vector2(1094,382),fit_px(tip,295,16,regular),FOAM,regular)
	caption("暂停或更换目标会保留进度。",Vector2(1094,408),16,LIGHT,regular)


func _draw_event() -> void:
	var active: bool = not _hunt.event.is_empty()
	_bevel(Rect2(932,451,324,194),FRAME,10)
	if active:
		var where: String = _hunt.event.zone
		var key: String = _hunt.event.id
		var header := "生态异动  ·  "+Forms.title(key,0) if _known.has(key) else "生态异动"
		caption(header,Vector2(1094,479),22,TRACE,title_face)
		var detail := "%s · %s" % [Habitats.ZONES[where],Habitats.spot_in(key,where)]
		caption(detail,Vector2(1094,516),19,FOAM)
		caption("出现了珍稀精灵，击败后会消失。",Vector2(1094,546),16,LIGHT,regular)
		_button(EVENT,"J","查看事件地点",true,TRACE)
	else:
		caption("生态异动",Vector2(1094,479),22,BRIGHT,title_face)
		caption("再赢 %d 场野战触发" % _hunt.left,Vector2(1094,533),23,MINT)
		caption("捕获或击败野生精灵均算一场。",Vector2(1094,576),16,LIGHT,regular)
		caption("异动时，某处栖息地会出现珍稀精灵。",Vector2(1094,605),16,LIGHT,regular)


func _draw_footer() -> void:
	draw_rect(Rect2(0,661,1280,59),NIGHT)
	draw_rect(Rect2(0,661,1280,1),EDGE)
	key_hint("↑ ↓","选家族",Vector2(101,689),FOAM)
	key_hint("← →","看阶段",Vector2(278,689),FOAM)
	key_hint("Q E","翻页",Vector2(443,689),FOAM)
	var help := "寻踪只影响新出现的个体。捕获规则不变，击败后消失。"
	if _notice != "": help = _notice
	_line_text(help,Rect2(539,669,708,40),18,(SUNSET if _failed else MINT) if _notice != "" else TRACE)


func _draw_route() -> void:
	var region: String = Habitats.PARENT.get(area,area)
	var is_event: bool = _hunt.is_event(area,id)
	caption("生态异动  ·  事件地点" if is_event else "野外寻踪  ·  栖息地",Vector2(640,37),22,TRACE)
	var bounds := Rect2(67,135,672,448)
	_bevel(bounds.grow(7),EDGE,6)
	draw_texture_rect(_sheet,bounds,false)
	var pos := Routes.point(id,region)
	if pos.is_finite():
		var pin := bounds.position + bounds.size * pos / Vector2(1536,1024)
		draw_circle(pin,29,Color("fff7db76"))
		draw_arc(pin,24,0,TAU,40,NIGHT,3)
		diamond(pin,19,TEXT)
		diamond(pin,16,ACCENT)
		diamond(pin,7,FOAM)
	caption("%s  ·  %s" % [Habitats.ZONES[area],Habitats.spot_in(id,area)],Vector2(405,626),23,BRIGHT)
	var name_text := Forms.title(id,0) if _known.has(id) else "未知家族"
	caption(name_text,Vector2(974,174),30,BRIGHT,title_face)
	caption("%s  ·  %s" % [Habitats.ZONES[region],"入口位置" if area in Habitats.PARENT else "活动位置"],Vector2(974,225),20,MINT)
	draw_rect(Rect2(800,258,350,1),EDGE)
	var direction := Routes.directions(_trip,_trip.zone,region)
	_line_text(direction,Rect2(765,293,464,40),18,FOAM)
	var tip := "抵达后回到此页，按 M 可定位精灵。"
	if Habitats.trace_in(id,area): tip = "在标记附近找到痕迹，静观片刻。"
	if area in Habitats.PARENT:
		tip = "找到入口后进门，靠近精灵按 Enter。"
		if area == "grove" and not _trip.marks.has("rune3"): tip = "先按叶、花、果的顺序触碰森林石碑。"
	_line_text(tip,Rect2(765,355,464,38),18,LIGHT,regular)
	if is_event: caption("击败珍稀个体后，事件结束。",Vector2(974,432),17,TRACE)
	if _places.size() > 1: _button(ALT,"X","查看另一处栖息地")
	key_hint("M","返回珍稀图鉴",Vector2(974,607),MINT)


func _draw_awards() -> void:
	var count: int = _hunt.caught.size()
	caption("珍稀收藏  ·  里程碑",Vector2(640,37),24,BRIGHT,title_face)
	_bevel(Rect2(64,114,724,509),FRAME,10)
	for i in AWARDS.size():
		var threshold: int = AWARDS.keys()[i]
		var earned := count >= threshold
		var y := 143+i*45
		var line := MINT if earned else DIM
		if i > 0: draw_rect(Rect2(112,y-38,2,27),LAGOON if earned else EDGE)
		diamond(Vector2(113,y),11,line)
		diamond(Vector2(113,y),7,GOLD if earned else FRAME)
		caption("%d 族" % threshold,Vector2(180,y),20,line)
		var value: String = AWARDS[threshold]
		if threshold in [1,50]: value = "称号  ·  "+value
		if threshold == 58: value = "动态称号与纪念场景  ·  群星共鸣"
		_line_text(value,Rect2(247,y-21,391,42),20,FOAM if earned else LIGHT,heavy,false)
		badge(Rect2(655,y-17,99,34),"已获得" if earned else "未达成",MINT if earned else BAY,16,TEXT if earned else DIM)
	var next := 0
	for n in AWARDS:
		if count < n:
			next = n
			break
	_badge_ring(Vector2(1012,211))
	caption("已收集 %d / %d 族" % [count,IDS.size()],Vector2(1012,323),28,BRIGHT,title_face)
	bar(Rect2(859,361,306,12),float(count)/IDS.size(),LAGOON)
	var note := ("已集齐全部珍稀家族" if count==IDS.size() else "还有新伙伴在等你") if next == 0 else "再收集 %d 族，解锁下一项奖励" % (next-count)
	caption(note,Vector2(1012,421),19,TRACE)
	caption("已收集形态  %d / %d" % [_forms_found,_forms_total],Vector2(1012,483),19,MINT)
	caption("同一家族只计一次，达成后自动领奖。",Vector2(1012,520),17,LIGHT,regular)
	if count >= 58: _button(HONOR,"Enter","纪念场景",true,TRACE)
	else: key_hint("C","返回珍稀图鉴",Vector2(1012,587),MINT)


func _badge_ring(center: Vector2) -> void:
	draw_arc(center,63,0,TAU,64,EDGE,1)
	for i in 8:
		var a := Vector2.from_angle(i*PI/4.0)
		star(center+a*63,6 if i%2 == 0 else 4,TRACE if i%2 == 0 else MINT)
	_pearl(center)
