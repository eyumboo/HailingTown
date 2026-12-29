extends "res://ui/rare_skin.gd"
## 以图册编号排序。未看、待改、通过筛选均直达该族第一枚匹配的阶段。
signal picked(family: int, stage: int)
signal canceled()
const Review := preload("rare_review.gd")
const COLS := 6
const PAGE := 24
const BACK := Rect2(1126,16,130,42)
const PREV := Rect2(24,642,144,48)
const NEXT := Rect2(1112,642,144,48)
const FILTERS := ["全部","未看","待改","通过"]
const STATES := [-1,0,2,1]
var review: Review
var source: Callable
var visible_ids := []
var page := {}
var cursor := 0
var filter := 0
var digits := ""
var digit_time := 0.


func _prefix()->bool:
	return digits.length()==2 and int(digits)>=10 and int(digits)*10<=review.ids.size()


func _process(dt:float)->void:
	if not _prefix() or not is_visible_in_tree(): return
	digit_time-=dt
	if digit_time<=0.: _jump_number()


func _jump_number()->void:
	var index:=int(digits)-1
	digits=""
	if index>=0 and index<review.ids.size(): picked.emit(index,-1)
	queue_redraw()


func _ready() -> void:
	super()
	size = VIEW.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func browse(book: Review, get_form: Callable, selected: int) -> void:
	review = book
	source = get_form
	_filter(0,selected)


func _match(i: int) -> int:
	var id: String = review.ids[i]
	if filter==0: return Review.Forms.count_for(id)-1
	for at in Review.Forms.count_for(id):
		if review.mark(Review.key(id,at))==STATES[filter]: return at
	return -1


func _filter(index: int, prefer := -1) -> void:
	filter = posmod(index,FILTERS.size())
	digits = ""
	visible_ids.clear()
	page.clear()
	for i in review.ids.size():
		if _match(i)!=-1: visible_ids.append(i)
	_focus(maxi(0,visible_ids.find(prefer)))


func _focus(index: int) -> void:
	if visible_ids.is_empty():
		cursor = 0
		queue_redraw()
		return
	cursor = posmod(index,visible_ids.size())
	var first := cursor-cursor%PAGE
	if not page.has(first):
		page.clear()
		for j in range(first,mini(first+PAGE,visible_ids.size())):
			var i: int = visible_ids[j]
			page[j] = source.call(review.ids[i],_match(i))
	queue_redraw()


func _turn(dir: int) -> void:
	if visible_ids.is_empty(): return
	var pages := ceili(visible_ids.size()/float(PAGE))
	var next := posmod(floori(cursor/float(PAGE))+dir,pages)
	_focus(mini(next*PAGE+cursor%PAGE,visible_ids.size()-1))


func _pick() -> void:
	if not visible_ids.is_empty(): picked.emit(visible_ids[cursor],_match(visible_ids[cursor]))


func _cell(i: int) -> Rect2:
	return Rect2(24+207*(i%COLS),143+118*floori((i%PAGE)/float(COLS)),196,108)


func _pill(i: int) -> Rect2:
	return Rect2(24+i*125,89,114,38)


func handle(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		pointer = event.position
		queue_redraw()
	if event is InputEventMouseButton and event.pressed:
		digits=""
		pointer = event.position
		match event.button_index:
			MOUSE_BUTTON_RIGHT: canceled.emit()
			MOUSE_BUTTON_WHEEL_UP: _turn(-1)
			MOUSE_BUTTON_WHEEL_DOWN: _turn(1)
			MOUSE_BUTTON_LEFT:
				if BACK.has_point(pointer): canceled.emit()
				elif PREV.has_point(pointer): _turn(-1)
				elif NEXT.has_point(pointer): _turn(1)
				else:
					for i in FILTERS.size():
						if _pill(i).has_point(pointer):
							_filter(i)
							return
					for i in page:
						if _cell(i).has_point(pointer):
							_focus(i)
							_pick()
							return
	if not (event is InputEventKey and event.pressed and not event.echo): return
	var key: Key = event.keycode
	if key>=KEY_KP_0 and key<=KEY_KP_9: key = KEY_0+(key-KEY_KP_0) as Key
	if key>=KEY_0 and key<=KEY_9:
		digits += str(key-KEY_0)
		if _prefix(): digit_time=1.1
		elif digits.length()>=2: _jump_number()
		queue_redraw()
		return
	if _prefix() and key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		_jump_number()
		return
	digits = ""
	match key:
		KEY_TAB,KEY_ESCAPE: canceled.emit()
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: _pick()
		KEY_LEFT: _focus(cursor-1)
		KEY_RIGHT: _focus(cursor+1)
		KEY_UP:
			var dest := cursor-COLS
			if dest<0: dest += COLS*ceili((visible_ids.size()-cursor)/float(COLS))
			_focus(dest)
		KEY_DOWN: _focus(cursor+COLS if cursor+COLS<visible_ids.size() else cursor%COLS)
		KEY_HOME: _focus(0)
		KEY_END: _focus(visible_ids.size()-1)
		KEY_E,KEY_PAGEDOWN: _turn(1)
		KEY_Q,KEY_PAGEUP: _turn(-1)
		KEY_F: _filter(filter+1)
	queue_redraw()


func _draw() -> void:
	if not review: return
	_ground()
	_pearl(Vector2(49,36))
	_line_text("选择家族",Rect2(86,8,224,54),30,FOAM,title_face,false)
	caption("输入族号直达    %s" % ("01 – %02d"%review.ids.size() if digits=="" else digits+"  回车确认或续输" if _prefix() else digits+" _"),
			Vector2(640,37),20,MINT)
	_button(BACK,"Esc","返回")
	for i in FILTERS.size(): _button(_pill(i),"",FILTERS[i],i==filter,MINT,17)
	_line_text("F  切换筛选      ·      %d 族"%visible_ids.size(),Rect2(540,89,235,38),16,LIGHT,regular,false)
	for i in 3:
		var p := Vector2(968+i*105,109)
		_seal(p,i,6)
		caption(Review.LABELS[i],p+Vector2(37,0),16,LIGHT)
	for j in page:
		var box := _cell(j)
		var data: Dictionary = page[j]
		var i: int = visible_ids[j]
		var lit: bool = j==cursor
		var hot := box.has_point(pointer)
		_bevel(box,GOLD if lit else (MINT if hot else EDGE),10)
		_bevel(box.grow(-3 if lit else -1),AZURE if lit or hot else BAY,9)
		var origin := box.position
		var id: String = review.ids[i]
		if data.is_empty():
			caption("第 %02d 族 · 待到稿"%(i+1),box.get_center(),16,LIGHT)
			continue
		var tone: Color = ELEMENTS[data.element]
		_line_text("%02d"%(i+1),Rect2(origin+Vector2(11,7),Vector2(27,18)),14,GOLD if lit else LIGHT)
		_picture(data.rare,Rect2(origin+Vector2(9,25),Vector2(76,74)))
		_line_text(data.name,Rect2(origin+Vector2(87,15),Vector2(100,24)),18,FOAM)
		_line_text(data.title if data.ready else "图稿待补",Rect2(origin+Vector2(87,42),Vector2(100,22)),15,tone,regular)
		for at in data.count:
			var offset := Vector2(137+(at-(data.count-1)*.5)*23,83)
			_seal(origin+offset,review.mark(Review.key(id,at)))
	if page.is_empty(): caption("当前没有匹配的阶段",Vector2(640,360),24,LIGHT)
	_button(PREV,"Q","上一页")
	_button(NEXT,"E","下一页")
	caption("方向键选族     Enter 查看     ·     第 %d / %d 页" % [floori(cursor/float(PAGE))+1,
			maxi(1,ceili(visible_ids.size()/float(PAGE)))],Vector2(640,666),18,MINT)
