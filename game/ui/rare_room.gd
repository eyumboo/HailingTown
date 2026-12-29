extends "res://ui/rare_skin.gd"
## 00 铺满画布后转发 handle(event)，不注册第二条 _input。与旅行、图鉴、原验收厅完全分开。
signal closed()

const Catalog := preload("res://art/rare/catalog.gd")
const PerformanceArt := preload("res://art/rare/performance.gd")
const Walk := preload("res://world/rare_walk.gd")
const Review := preload("rare_review.gd")
const Picker := preload("rare_picker.gd")
const Note := preload("rare_note.gd")
const ACTIONS := ["idle","move","attack","hurt","signature","ultimate","map"]
const LABELS := ["待机","移动","攻击","受击","专属","终极","地图"]
const BACK := Rect2(1126,15,130,44)
const INDEX := Rect2(320,15,135,44)
const PENDING := Rect2(642,15,158,44)
const COPY := Rect2(812,15,143,44)
const PREV := Rect2(24,93,120,44)
const NEXT := Rect2(1136,93,120,44)
const TOOLS := [Rect2(24,635,183,54),Rect2(219,635,186,54),
	Rect2(443,635,149,54),Rect2(604,635,149,54),Rect2(765,635,149,54),Rect2(952,635,304,54)]
const STAGE := Rect2(32,92,896,504)
const REEL := Rect2(950,86,306,516)
const PLAY_PREV := Rect2(964,102,46,37)
const PLAY_NEXT := Rect2(1196,102,46,37)
const PLAY_PAUSE := Rect2(965,537,143,46)
const REPLAY := Rect2(1119,537,122,46)
const SCRUB := Rect2(32,601,896,25)
const ZOOM := [Rect2(32,177,594,398),Rect2(654,177,594,398)]
const PLUS := Rect2(959,94,54,42)
const MINUS := Rect2(790,94,54,42)
const FIT := Rect2(1022,94,96,42)
const SCALES := [1.0,1.5,2.0,3.0]
var ids := []
var family := 0
var stage := 0
var forms := []
var form := {}
var mode := "compare"
var action := "idle"
var elapsed := 0.0
var playing := false
var review := Review.new()
var picker: Picker
var editor: Note
var magnification := 0
var pan := Vector2.ZERO
var _screens: Array[Control] = []
var _return_mode := "compare"
var _drag := ""
var _closed := false
var _notice := ""
var _remaining := 0.0


func _ready() -> void:
	super()
	size = VIEW.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# 试映和两幅放大图使用独立裁剪区，任何分镜都不会越过展柜遮挡按钮。
	for i in 2:
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.clip_contents = true
		c.draw.connect(_draw_screen.bind(i))
		c.hide()
		add_child(c)
		_screens.append(c)
	ids = Catalog.ids()
	var window := get_tree().root
	var file: String = window.get_meta("rare_review_file","" if window.has_meta("journey_file") else Review.FILE)
	review.open(ids,file)
	if review.last!="": _select_key(review.last)
	else: select_family(0)
	if review.problem!="": _say(review.problem)


func _get_form(id: String, at: int) -> Dictionary:
	return Catalog.get_form(id,at)


func _current() -> String:
	return Review.key(ids[family],stage) if not form.is_empty() else ""


func _select_key(k: String) -> void:
	var index := ids.find(k.get_slice("_",0))
	if index>=0: select_family(index,int(k.get_slice("_",1)))


func select_family(index: int, at := -1) -> void:
	if ids.is_empty(): return
	var target := posmod(index,ids.size())
	var last := _get_form(ids[target],-1)
	if last.is_empty():
		_say("这一族的图稿暂未就绪")
		return
	var row := []
	for i in last.count:
		var record := last if i==last.stage else _get_form(ids[target],i)
		if record.is_empty():
			_say("这一阶段的图稿暂未就绪")
			return
		row.append(record)
	forms = row
	family = target
	select_stage(at)


func select_stage(at: int) -> void:
	if forms.is_empty(): return
	stage = posmod(at,forms.size())
	form = forms[stage]
	elapsed = 0.0
	pan = Vector2.ZERO
	_drag = ""
	_remaining = 0
	_refresh()


func _refresh() -> void:
	for i in _screens.size():
		var c := _screens[i]
		c.visible = editor==null and (mode=="zoom" or (i==0 and mode=="play"))
		if c.visible:
			var area: Rect2 = STAGE if mode=="play" else ZOOM[i]
			c.position = area.position
			c.size = area.size
			c.queue_redraw()
	queue_redraw()


func _say(text: String) -> void:
	_notice = text
	_remaining = 2.6
	queue_redraw()


func open_preview(which := "idle") -> void:
	if form.is_empty() or which not in ACTIONS: return
	mode = "play"
	action = which
	playing = true
	elapsed = 0.0
	_drag = ""
	_refresh()


func open_zoom() -> void:
	if form.is_empty(): return
	playing = false
	mode = "zoom"
	magnification = 0
	pan = Vector2.ZERO
	_drag = ""
	_refresh()


func _back() -> void:
	_drag = ""
	if picker:
		_close_picker()
	elif editor:
		_end_note(false)
	elif mode!="compare":
		mode = "compare"
		playing = false
		_refresh()
	elif not _closed:
		_closed = true
		if not form.is_empty() and review.problem=="": review.remember(_current())
		closed.emit()


func _process(delta: float) -> void:
	if _remaining>0.0:
		_remaining -= delta
		if _remaining<=0: queue_redraw()
	if editor or mode!="play" or not playing or _drag=="seek": return
	elapsed += delta
	if action!="map": elapsed = fposmod(elapsed,PerformanceArt.duration(action))
	_screens[0].queue_redraw()
	if action!="map": queue_redraw()


func _pause() -> void:
	if action!="map" and elapsed>=PerformanceArt.duration(action): elapsed = 0
	playing = not playing
	_refresh()


func _seek(x: float) -> void:
	if action=="map": return
	_drag = "seek"
	playing = false
	elapsed = clampf((x-SCRUB.position.x)/SCRUB.size.x,0,1)*PerformanceArt.duration(action)
	_refresh()


func _step_action(dir: int) -> void:
	open_preview(ACTIONS[posmod(ACTIONS.find(action)+dir,ACTIONS.size())])


func _scale_by(dir: int) -> void:
	magnification = clampi(magnification+dir,0,SCALES.size()-1)
	if magnification==0: pan = Vector2.ZERO
	_refresh()


func _open_picker() -> void:
	if picker: return
	_return_mode = mode
	mode = "pick"
	_drag = ""
	picker = Picker.new()
	add_child(picker)
	picker.browse(review,_get_form,family)
	picker.picked.connect(_picked)
	picker.canceled.connect(_close_picker)
	_refresh()


func _close_picker() -> void:
	picker.hide()
	picker.queue_free()
	picker = null
	mode = _return_mode
	_refresh()


func _picked(i: int, at: int) -> void:
	_close_picker()
	select_family(i,at)


func next_unseen() -> void:
	var k := review.next_pending(_current())
	if k=="": _say("全部 %d 个阶段都已标记"%review.keys.size())
	elif k==_current(): _say("只剩当前阶段未看")
	else: _select_key(k)


func _ready_to_review() -> bool:
	if form.is_empty() or not form.ready:
		_say("该阶段尚未到稿，暂不记录验收意见")
		return false
	return true


func _mark(value: int) -> void:
	if not _ready_to_review(): return
	if review.set_mark(_current(),value):
		_say(form.name+" · "+("已重设为未看" if value==0 else "已标为"+Review.LABELS[value]))
	else: _say(review.problem)


func _open_note() -> void:
	if not _ready_to_review(): return
	_drag = ""
	editor = Note.new()
	add_child(editor)
	editor.start(review,form)
	editor.finished.connect(_end_note)
	_refresh()


func _end_note(saved: bool) -> void:
	editor.hide()
	editor.queue_free()
	editor = null
	_refresh()
	if saved: _say("已保存阶段意见" if review.note(_current())!="" else "已清除阶段意见")


func _copy_report() -> void:
	var text := review.report()
	if _write_clipboard(text): _say("已复制验收统计、待改清单和全部意见")
	else: _say("剪贴板不可用，已保存的意见仍可查看")


func _write_clipboard(text: String) -> bool:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD): return false
	DisplayServer.clipboard_set(text)
	return DisplayServer.clipboard_get().replace("\r\n","\n")==text


func _tool(index: int) -> void:
	match index:
		0:
			if mode=="zoom": _back()
			else: open_zoom()
		1:
			if mode=="play": _back()
			else: open_preview(action)
		2: _mark(1)
		3: _mark(2)
		4: _mark(0)
		5: _open_note()


func _key(key: Key) -> void:
	match key:
		KEY_ESCAPE: _back()
		KEY_TAB: _open_picker()
		KEY_N: next_unseen()
		KEY_C: _copy_report()
		KEY_Q,KEY_PAGEUP: select_family(family-1)
		KEY_E,KEY_PAGEDOWN: select_family(family+1)
		KEY_LEFT: select_stage(stage-1)
		KEY_RIGHT: select_stage(stage+1)
		KEY_ENTER,KEY_KP_ENTER,KEY_Z: _tool(0)
		KEY_V: _tool(1)
		KEY_1,KEY_KP_1: _tool(2)
		KEY_2,KEY_KP_2: _tool(3)
		KEY_0,KEY_KP_0: _tool(4)
		KEY_M: _tool(5)
		KEY_SPACE:
			if mode=="play": _pause()
			else: open_preview(action)
		KEY_R:
			if mode=="play": open_preview(action)
			elif mode=="zoom": _scale_by(-SCALES.size())
		KEY_UP,KEY_DOWN:
			var dir := 1 if key==KEY_UP else -1
			if mode=="play": _step_action(-dir)
			elif mode=="zoom": _scale_by(dir)
			else: select_family(family-dir)
		KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:
			if mode=="zoom": _scale_by(1)
		KEY_MINUS,KEY_KP_SUBTRACT:
			if mode=="zoom": _scale_by(-1)
		KEY_A,KEY_D,KEY_W,KEY_S:
			if mode=="zoom" and magnification>0:
				var dir := Vector2(int(key==KEY_A)-int(key==KEY_D),int(key==KEY_W)-int(key==KEY_S))
				pan = (pan+dir*.24).clamp(-Vector2.ONE,Vector2.ONE)
				_refresh()


func _card(i: int) -> Rect2:
	var w := 400 if forms.size()==3 else 534
	return Rect2(640-(w+16)*forms.size()*.5+8+i*(w+16),166,w,410)


func _glass(i: int) -> Rect2:
	return Rect2(_card(i).end-Vector2(59,76),Vector2(42,42))


func _stage_tab(i: int) -> Rect2:
	var w := floorf(276.0/forms.size())
	return Rect2(966+i*w,151,w-4,35)


func _zoom_tab(i: int) -> Rect2:
	var w := floorf(210.0/forms.size())
	return Rect2(567+i*w,96,w-5,38)


func _action_box(i: int) -> Rect2:
	return Rect2(965,199+i*47,276,41)


func _click(p: Vector2, twice: bool) -> void:
	if BACK.has_point(p): _back()
	elif INDEX.has_point(p): _open_picker()
	elif PENDING.has_point(p): next_unseen()
	elif COPY.has_point(p): _copy_report()
	elif form.is_empty(): return
	elif (PLAY_PREV if mode=="play" else PREV).has_point(p): select_family(family-1)
	elif (PLAY_NEXT if mode=="play" else NEXT).has_point(p): select_family(family+1)
	else:
		for i in TOOLS.size():
			if TOOLS[i].has_point(p):
				_tool(i)
				return
		match mode:
			"compare":
				for i in forms.size():
					if _card(i).has_point(p):
						select_stage(i)
						if twice or _glass(i).has_point(p): open_zoom()
			"play":
				if PLAY_PAUSE.has_point(p) or STAGE.has_point(p): _pause()
				elif REPLAY.has_point(p): open_preview(action)
				elif SCRUB.has_point(p): _seek(p.x)
				for i in ACTIONS.size():
					if _action_box(i).has_point(p): open_preview(ACTIONS[i])
				for i in forms.size():
					if _stage_tab(i).has_point(p): select_stage(i)
			"zoom":
				for i in forms.size():
					if _zoom_tab(i).has_point(p):
						select_stage(i)
						return
				if PLUS.has_point(p): _scale_by(1)
				elif MINUS.has_point(p): _scale_by(-1)
				elif FIT.has_point(p): _scale_by(-SCALES.size())
				elif ZOOM[0].has_point(p) or ZOOM[1].has_point(p):
					if twice: _scale_by(1 if magnification==0 else -SCALES.size())
					else: _drag = "pan"


func handle(event: InputEvent) -> void:
	if _closed: return
	if editor:
		editor.handle(event)
		return
	if picker:
		picker.handle(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed): _key(event.keycode)
	elif event is InputEventMouseMotion:
		pointer = event.position
		if not (event.button_mask&MOUSE_BUTTON_MASK_LEFT): _drag = ""
		if _drag=="seek": _seek(pointer.x)
		if _drag=="pan" and magnification>0:
			var i := 0 if pointer.x<640 else 1
			var delta: Vector2 = event.relative/_overflow(i).max(Vector2(20,20))
			pan = (pan+delta).clamp(-Vector2.ONE,Vector2.ONE)
			_refresh()
		queue_redraw()
	elif event is InputEventMouseButton:
		pointer = event.position
		if not event.pressed:
			if event.button_index==MOUSE_BUTTON_LEFT: _drag = ""
			return
		match event.button_index:
			MOUSE_BUTTON_RIGHT: _back()
			MOUSE_BUTTON_LEFT: _click(pointer,event.double_click)
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				var dir := 1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
				if mode=="play": _step_action(dir)
				elif mode=="zoom": _scale_by(-dir)
				else: select_family(family+dir)


func _stage_name(i: int) -> String:
	if i==forms.size()-1: return "终形"
	return "初形" if i==0 else "中形"


func _header() -> void:
	_pearl(Vector2(48,36))
	_line_text("珍稀形态展览馆",Rect2(83,10,218,51),29,FOAM,title_face,false)
	_button(INDEX,"Tab","选族")
	var n := review.counts()
	var total := maxi(1,review.keys.size())
	var text := "已看 %d / %d" % [total-n[0],total]
	caption(text,Vector2(548,26),17,GLASS)
	var track := Rect2(479,44,138,7)
	_bevel(track,AZURE,3)
	var green := roundf(track.size.x*n[1]/total)
	var red := roundf(track.size.x*(n[1]+n[2])/total)-green
	if green>0: draw_rect(Rect2(track.position,Vector2(green,7)),SEALS[1])
	if red>0: draw_rect(Rect2(track.position+Vector2(green,0),Vector2(red,7)),SEALS[2])
	_button(PENDING,"N","下个未看")
	_button(COPY,"C","复制意见")
	for i in 2:
		var center := Vector2(1039,23+26*i)
		_seal(center-Vector2(45,0),i+1,6)
		_line_text(Review.LABELS[i+1]+"  "+str(n[i+1]),Rect2(center-Vector2(30,13),Vector2(91,26)),16,SEALS[i+1],heavy,false)
	_button(BACK,"Esc","退出" if mode=="compare" else "返回")


func _family_header() -> void:
	_button(PREV,"Q","上一族")
	_button(NEXT,"E","下一族")
	var tone: Color = ELEMENTS[form.element]
	if mode=="zoom":
		_line_text("%02d / %02d    %s  ·  %s" % [family+1,ids.size(),form.title,form.name],
				Rect2(155,87,400,55),22,BRIGHT)
		for i in forms.size(): _button(_zoom_tab(i),"",_stage_name(i),i==stage,MINT,16)
		_button(MINUS,"","−",false,MINT,24)
		caption("%d%%"%(SCALES[magnification]*100),Vector2(901,115),21,MINT)
		_button(PLUS,"","+",false,MINT,24)
		_button(FIT,"R","复位",false,MINT,16)
		return
	var center := Vector2(640,103)
	var w := minf(title_face.get_string_size(form.title,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x,335)
	_line_text(form.title,Rect2(center-Vector2(168,23),Vector2(336,45)),30,BRIGHT,title_face)
	var left := roundf(center.x-w*.5-20)
	_line_text("第 %02d / %02d 族" % [family+1,ids.size()],Rect2(left-216,86,124,34),17,LIGHT)
	badge(Rect2(left-76,90,76,27),form.element+"属性",tone,15)
	var right := roundf(center.x+w*.5+20)
	badge(Rect2(right,90,88,27),"单形态" if forms.size()==1 else ("三段进化" if forms.size()==3 else ("剧情觉醒" if form.id in ["sun15","sun19"] else "两段进化")),MINT,15)
	for x in [left-236,right+108]:
		diamond(Vector2(x,103),4,EDGE)
		draw_rect(Rect2(x-74 if x<640 else x+9,103,65,1),EDGE)
	var story: String = form.story
	if story.is_empty(): story = "图稿陆续入馆中，未到稿的阶段只展示普通形态作为参考。"
	_line_text(story,Rect2(152,124,976,33),18,GLASS,regular)


func _display_case(i: int) -> void:
	var r := _card(i)
	var data: Dictionary = forms[i]
	var lit := i==stage
	var hot := r.has_point(pointer)
	var edge := GOLD if lit else (MINT if hot else EDGE)
	var at := r.position
	var w := r.size.x
	var k := Review.key(data.id,i)
	var status := review.mark(k)
	var tone: Color = data.accent
	_bevel(Rect2(at+Vector2(0,6),r.size),Color("041729ac"),13)
	_bevel(r,edge,13)
	_bevel(r.grow(-3),BRIGHT if lit else PALE,11)
	if lit:
		draw_colored_polygon(PackedVector2Array([r.get_center()+Vector2(-9,-205),
			r.get_center()+Vector2(0,-212),r.get_center()+Vector2(9,-205)]),GOLD)
	badge(Rect2(at+Vector2(17,13),Vector2(66,28)),_stage_name(i),GOLD if lit else GLASS,16)
	_line_text(data.name,Rect2(at+Vector2(91,6),Vector2(w-198,42)),23,TEXT)
	badge(Rect2(at+Vector2(w-96,13),Vector2(80,28)),Review.LABELS[status] if data.ready else "待到稿",
			SEALS[status] if data.ready else LINE,15)
	var glass := Rect2(at+Vector2(4,53),Vector2(w-8,243))
	_pool(glass,tone,lit)
	var art_rect := glass.grow_individual(-36,-12,-36,-14)
	_picture(data.rare,art_rect)
	# 竖排铭牌单独占左侧 32 像素，宽翼与长尾也不会被文字遮住。
	var plate := Rect2(glass.position+Vector2(8,11),Vector2(24,47))
	_bevel(plate,GOLD if lit else GLASS,5)
	var tag := "珍稀" if data.ready else "参考"
	for line in 2: caption(tag[line],plate.get_center()+Vector2(0,18*line-9),15,TEXT)
	draw_rect(Rect2(at+Vector2(4,296),Vector2(w-8,2)),edge)
	var lower := Vector2(at.x,r.end.y-55)
	badge(Rect2(lower+Vector2(16,-14),Vector2(60,28)),"普通",WASH,15,SUB)
	_picture(data.normal,Rect2(lower+Vector2(83,-46),Vector2(w-166,92)))
	var lens := _glass(i)
	_bevel(lens,MINT if hot or lit else WASH,8)
	_magnifier(lens.get_center(),DEEP)
	if review.note(k)!="": diamond(Vector2(lens.get_center().x,r.end.y-21),4,TIDE)


func _compare() -> void:
	_family_header()
	for i in forms.size(): _display_case(i)
	for i in forms.size()-1:
		var center := _card(i).end+Vector2(8,-236)
		draw_circle(center,12,NIGHT)
		draw_arc(center,11,0,TAU,40,EDGE,1)
		draw_polyline(PackedVector2Array([center+Vector2(-2,-5),center+Vector2(3,0),center+Vector2(-2,5)]),MINT,2)


func _zoom_texture(i: int) -> Texture2D:
	return form.normal if i==0 else form.rare


func _zoom_size(i: int) -> Vector2:
	var tex := _zoom_texture(i)
	if not tex: return Vector2.ZERO
	var box: Vector2 = ZOOM[i].size-Vector2(22,26)
	var ratio := minf(box.x/tex.get_width(),box.y/tex.get_height())
	return (tex.get_size()*(ratio*SCALES[magnification])).round()


func _overflow(i: int) -> Vector2:
	return ((_zoom_size(i)-ZOOM[i].size)*.5).max(Vector2.ZERO)


func _zoom() -> void:
	_family_header()
	for i in 2:
		var r: Rect2 = ZOOM[i]
		var tone := MINT if i==0 else GOLD
		var box := r.grow_individual(7,33,7,7)
		_bevel(box,tone,11)
		_bevel(box.grow(-2),BAY,9)
		var label := "普通形态" if i==0 else ("珍稀形态" if form.ready else "图稿待补 · 普通形态参考")
		caption(label,Vector2(box.get_center().x,r.position.y-16),17,tone)
		_pool(r,form.accent,i==1)


func _draw_screen(i: int) -> void:
	var c := _screens[i]
	if not c.visible or form.is_empty(): return
	var area := Rect2(Vector2.ZERO,c.size)
	if mode=="play":
		if action=="map": Walk.draw(c,area,form,elapsed)
		else: PerformanceArt.draw(c,area,form,action,elapsed)
	elif mode=="zoom":
		var size_px := _zoom_size(i)
		var pos := (area.get_center()+pan*_overflow(i)-size_px*.5).round()
		if size_px!=Vector2.ZERO: c.draw_texture_rect(_zoom_texture(i),Rect2(pos,size_px),false)


func _playback() -> void:
	_bevel(STAGE.grow(5),EDGE,5)
	draw_rect(STAGE.grow(3),NIGHT)
	_bevel(REEL,EDGE,12)
	_bevel(REEL.grow(-1),Color("0b283e"),11)
	_button(PLAY_PREV,"","‹ Q",false,MINT,16)
	_button(PLAY_NEXT,"","E ›",false,MINT,16)
	_line_text(form.name+" · "+form.title,Rect2(1016,94,174,51),18,FOAM)
	for i in forms.size(): _button(_stage_tab(i),"",_stage_name(i),i==stage,MINT,16)
	for i in ACTIONS.size():
		var box := _action_box(i)
		var lit: bool = action==ACTIONS[i]
		var hot := box.has_point(pointer)
		var text: String = LABELS[i]
		var sub := ""
		if i==6: sub = "野外跟随"
		elif i in [4,5]: sub = PerformanceArt.title(form,ACTIONS[i])
		_bevel(box,GOLD if lit else (EDGE if hot else BAY),7)
		var center := box.get_center()
		var left := box.position
		_line_text(text,Rect2(left+Vector2(18,0),Vector2(58,41)),18,TEXT if lit else GLASS,heavy,false)
		if sub!="": _line_text(sub,Rect2(left+Vector2(83,0),Vector2(153,41)),16,TEXT if lit else LIGHT,regular,false)
		if lit:
			draw_colored_polygon(PackedVector2Array([center+Vector2(109,-6),center+Vector2(109,6),center+Vector2(118,0)]),TEXT)
		else: diamond(center+Vector2(113,0),3,EDGE)
	_button(PLAY_PAUSE,"空格","暂停" if playing else "播放",true,MINT,17)
	_button(REPLAY,"R","重播",false,MINT,17)
	if action=="map":
		_line_text("地图比例试映     ·     %s" % ("循环播放中" if playing else "已暂停"),SCRUB,15,LIGHT)
	else:
		var t := clampf(elapsed/PerformanceArt.duration(action),0.0,1.0)
		var y := SCRUB.get_center().y
		_bevel(Rect2(SCRUB.position.x,y-2,SCRUB.size.x,5),BAY,2)
		draw_rect(Rect2(SCRUB.position.x,y-2,SCRUB.size.x*t,5),LAGOON)
		draw_circle(Vector2(SCRUB.position.x+SCRUB.size.x*t,y),6,GOLD)


func _footer() -> void:
	var k := _current()
	var value := review.mark(k)
	var text := "← → 切换阶段      ·      双击展品放大      ·      滚轮切换家族"
	if mode=="zoom": text = "滚轮或 ↑ ↓ 缩放，拖动或 WASD 平移     ·     ← → 切换阶段"
	if review.note(k)!="" and mode=="compare": text = "意见    "+review.note(k)
	var strip := Rect2(27,585,1226,40)
	if mode=="play":
		strip = Rect2(942,601,312,27)
		text = "↑ ↓ 换动作    ·    ← → 换阶段"
		if not form.ready: text = "图稿待补 · 普通形态参考"
	if _remaining<=0 or mode=="play":
		_line_text(text,strip,16 if mode=="play" else 17,LIGHT,regular)
	draw_rect(Rect2(24,624,1232,1),BORDER)
	_button(TOOLS[0],"Enter","返回对照" if mode=="zoom" else "放大对照")
	_button(TOOLS[1],"V","返回对照" if mode=="play" else "动作试映",mode!="play",MINT)
	_button(TOOLS[2],"1","通过",value==1,SEALS[1])
	_button(TOOLS[3],"2","待改",value==2,SEALS[2])
	_button(TOOLS[4],"0","重设",false,LIGHT)
	var label := "写阶段意见" if review.note(k)=="" else "编辑阶段意见"
	_button(TOOLS[5],"M",label+"  ·  "+_stage_name(stage),false,MINT)
	for x in [424,933]: diamond(Vector2(x,662),4,EDGE)
	if _remaining>0:
		var at := Rect2(356,583,568,40)
		if mode=="play": at = Rect2(196,597,568,32)
		_bevel(at,MINT,9)
		_line_text(_notice,at.grow(-3),17,TEXT)


func _draw() -> void:
	if picker: return
	_ground()
	_header()
	if form.is_empty():
		caption("展品整理中",Vector2(640,356),24,LIGHT)
		return
	match mode:
		"compare": _compare()
		"zoom": _zoom()
		"play": _playback()
	_footer()
