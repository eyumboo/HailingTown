extends "res://ui/rare_skin.gd"
## 每阶段一条意见。输入法正在选字时让 LineEdit 自己处理 Enter 和 Esc。
signal finished(saved: bool)
const Review := preload("rare_review.gd")
const EDIT := Rect2(264,315,752,56)
const CANCEL := Rect2(459,462,159,46)
const SAVE := Rect2(642,462,184,46)
const IDEAS := ["造型","配色","进化衔接","动作","技能演出","地图比例"]
var review: Review
var key := ""
var form := {}
var edit := LineEdit.new()
var issue := ""


func _ready() -> void:
	super()
	size = VIEW.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(edit)
	edit.position = EDIT.position+Vector2(12,2)
	edit.size = EDIT.size-Vector2(24,4)
	edit.max_length = Review.MAX_NOTE
	edit.placeholder_text = "记录想保留的细节或需要调整的地方"
	edit.clear_button_enabled = true
	for state in ["normal","focus"]: edit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	edit.add_theme_font_override("font",regular)
	edit.add_theme_font_size_override("font_size",20)
	edit.add_theme_color_override("font_color",TEXT)
	edit.add_theme_color_override("caret_color",TIDE)
	edit.add_theme_color_override("selection_color",DEEP)
	edit.add_theme_color_override("font_placeholder_color",SUB)
	edit.text_changed.connect(func(_text): queue_redraw())
	edit.text_submitted.connect(func(_text): _save())


func start(book: Review, current: Dictionary) -> void:
	review = book
	form = current
	key = Review.key(form.id,form.stage)
	edit.text = book.note(key)
	# 键盘 M 打开时，先让这次按键完成分发，避免落入正文。
	_focus.call_deferred()


func _focus() -> void:
	if not is_inside_tree() or is_queued_for_deletion(): return
	edit.grab_focus()
	edit.caret_column = edit.text.length()


func _save() -> void:
	if is_queued_for_deletion(): return
	if review.set_note(key,edit.text): finished.emit(true)
	else:
		issue = review.problem
		queue_redraw()


func _tag(i: int) -> Rect2:
	return Rect2(264+i*127,390,117,38)


func handle(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		pointer = event.position
		queue_redraw()
	if event is InputEventKey and event.pressed and not event.echo and not edit.has_ime_text():
		if event.keycode==KEY_ESCAPE: finished.emit(false)
		elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]: _save()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT and not EDIT.has_point(event.position): finished.emit(false)
		if event.button_index!=MOUSE_BUTTON_LEFT: return
		pointer = event.position
		if SAVE.has_point(pointer): _save()
		elif CANCEL.has_point(pointer): finished.emit(false)
		else:
			for i in IDEAS.size():
				if _tag(i).has_point(pointer):
					edit.insert_text_at_caret("【"+IDEAS[i]+"】")
					edit.grab_focus()
					queue_redraw()


func _draw() -> void:
	draw_rect(VIEW,Color("031526cd"))
	shell(Rect2(226,181,828,358))
	caption("阶段意见",Vector2(640,226),29,TEXT,title_face)
	if form.is_empty(): return
	_line_text("%s  ·  %s    %d / %d" % [form.title,form.name,form.stage+1,form.count],Rect2(265,262,615,34),20,TIDE,heavy,false)
	_line_text("%d / %d" % [edit.text.length(),Review.MAX_NOTE],Rect2(893,262,118,34),17,SUB)
	_bevel(EDIT,DEEP,8)
	_bevel(EDIT.grow(-2),FOAM,7)
	for i in IDEAS.size(): _button(_tag(i),"",IDEAS[i],false,MINT,16)
	if issue!="": caption(issue,Vector2(640,445),15,RUST)
	_button(CANCEL,"Esc","取消")
	_button(SAVE,"Enter","保存意见",true)
