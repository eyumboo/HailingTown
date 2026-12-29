extends SceneTree
## 仅使用隔离的验收文件。图稿到齐前用本地测试替身验证写入，绘制和巡检直接使用图册。
const Room := preload("res://ui/rare_room.gd")
const Review := preload("res://ui/rare_review.gd")
const Forms := preload("res://core/forms.gd")
const FIRST := ["ember","tide","ex26","ex44","ex50"]
const THEMES := ["黑曜熔核","珊瑚花园","兰花隐刃","深海古钟","栗壳堡垒"]
const FAMILIES := 120
const STAGES := 344
var checks := 0
var errors := 0
var total := 0
var art_ready := 0
var path := "user://p18-04-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
var ui: Probe
var exits := 0


class Probe extends "res://ui/rare_room.gd":
	var override_ready := -1
	var copied := ""
	var painted := 0
	var actual := ""
	var key_shown := ""
	var clipped := 0
	var evolution_badge := ""

	func badge(box: Rect2, label: String, tone := GLASS, px := 16, ink := TEXT) -> void:
		super(box,label,tone,px,ink)
		if (label.ends_with("段进化") or label in ["单形态","剧情觉醒"]) and tone==MINT: evolution_badge = label

	func _get_form(id: String, at: int) -> Dictionary:
		var item := super(id,at)
		if not item.is_empty() and override_ready!=-1: item.ready = override_ready==1
		return item

	func _write_clipboard(text: String) -> bool:
		copied = text
		return true

	func _draw_screen(i: int) -> void:
		super(i)
		if not _screens[i].visible: return
		painted += 1
		actual = action if mode=="play" else mode
		key_shown = _current()

	func _line_text(s: String, box: Rect2, px: int, tone: Color, face: Font = null, centered := true) -> void:
		super(s,box,px,tone,face,centered)
		if not face: face = heavy
		if s!="" and face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x>box.size.x:
			clipped += 1
			if clipped<4: printerr("过长的展览文字 ",s)


func _initialize() -> void:
	root.set_meta("journey_file","")
	root.set_meta("review_file","")
	root.set_meta("rare_review_file","")
	_run.call_deferred()


func _check(ok: bool,label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors<=20: printerr("FAIL ",label)


func _build(file: String, force := -1) -> void:
	if is_instance_valid(ui): ui.free()
	root.set_meta("rare_review_file",file)
	ui = Probe.new()
	ui.override_ready = force
	ui.closed.connect(func(): exits += 1)
	root.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.set_process(false)


func _press(code: Key, echo := false, down := true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.echo = echo
	event.pressed = down
	ui.handle(event)


func _click(rect: Rect2, button := MOUSE_BUTTON_LEFT, twice := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	e.double_click = twice
	e.position = rect.get_center()
	ui.handle(e)


func _drag(to: Vector2, delta: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.position = to
	e.relative = delta
	ui.handle(e)


func _run() -> void:
	if FileAccess.file_exists(path):
		quit(2)
		return
	for test: Callable in [_controls,_selection,_records,_all_marks,_sweep]:
		_check(await test.call()==true,"执行到末尾 "+test.get_method())
		if is_instance_valid(ui): ui.free()
	print("P18_04 forms=%d ready=%d" % [total,art_ready])
	print("P18_04 checks=%d errors=%d"%[checks,errors])
	quit(0 if errors==0 else 1)


func _controls() -> bool:
	_build("",0)
	await process_frame
	_check(ui.ids.size()==FAMILIES and ui.ids.slice(0,5)==FIRST and ui.stage==2 and ui.form.title==THEMES[0],"120 族，首族终形")
	_check(ui.mode=="compare" and ui.review.counts()==[STAGES,0,0] and ui.size==Vector2(1280,720),"独立展馆初态")
	for n in 20:
		_check(ui.ids[68+n]=="sky%02d"%(n+1) and Forms.count_for(ui.ids[68+n])==3,"新族按编号追加 "+str(n+1))
	for n in 12:
		_check(ui.ids[88+n]=="bud%02d"%(n+1) and Forms.count_for(ui.ids[88+n])==3,"腹地按编号追加 "+str(n+1))
	_press(KEY_E,true)
	_press(KEY_E,false,false)
	_check(ui.family==0,"忽略自动重复和抬键")
	_press(KEY_1)
	_press(KEY_M)
	_check(ui.review.marks.is_empty() and ui.editor==null,"未到稿的阶段不得验收")
	for i in FIRST.size():
		_check(ui.form.id==FIRST[i] and ui.form.title==THEMES[i],"首批主题 "+FIRST[i])
		_click(Room.NEXT)
	_press(KEY_Q)
	_check(ui.family==4 and ui.stage==1 and ui.forms.size()==2,"两段进化")
	_click(ui._card(0))
	_check(ui.stage==0 and ui.mode=="compare","选中初形")
	_click(ui._glass(0))
	await process_frame
	_check(ui.mode=="zoom" and ui._screens[0].visible and ui._screens[1].visible,"左右对照同一阶段")
	_click(ui._zoom_tab(1))
	_check(ui.stage==1 and ui.mode=="zoom","鼠标直接在放大页切换阶段")
	_click(ui._zoom_tab(0))
	_click(Room.PLUS)
	_click(Room.ZOOM[0],MOUSE_BUTTON_WHEEL_UP)
	_check(ui.magnification==2,"按钮和滚轮叠加放大")
	_click(Room.ZOOM[0])
	_drag(Vector2(320,370),Vector2(-100,200))
	_check(ui.pan.x<0 and ui.pan.y>0 and ui.pan.length()<=1.42,"同步拖拽")
	_press(KEY_RIGHT)
	_check(ui.stage==1 and ui.pan==Vector2.ZERO,"换阶段重置偏移")
	_click(Room.FIT)
	_check(ui.magnification==0 and ui.mode=="zoom","复位")
	_press(KEY_ESCAPE)
	_check(ui.mode=="compare" and exits==0,"Esc 先退回对照")
	_click(ui._card(0),MOUSE_BUTTON_LEFT,true)
	_click(Room.BACK)
	_check(ui.mode=="compare" and ui.stage==0,"双击放大、返回")
	_press(KEY_V)
	await process_frame
	await process_frame
	_check(ui.mode=="play" and ui.action=="idle" and ui.playing and ui.actual=="idle","进入试映并实际绘制")
	for i in Room.ACTIONS.size():
		_click(ui._action_box(i))
		ui._process(0.26)
		_check(ui.action==Room.ACTIONS[i] and ui.playing and ui.elapsed>0,"切换 "+ui.action)
		_click(Room.PLAY_PAUSE)
		var fixed := ui.elapsed
		ui._process(1.7)
		_check(not ui.playing and ui.elapsed==fixed,"暂停 "+ui.action)
		_press(KEY_SPACE)
		ui._process(1.2)
		_check(ui.playing and ui.elapsed!=fixed,"续播 "+ui.action)
		_click(Room.REPLAY)
		_check(ui.playing and ui.elapsed==0,"重播 "+ui.action)
	ui._process(52.2)
	_check(ui.action=="map" and ui.elapsed>52,"地图时间连续")
	_press(KEY_DOWN)
	_check(ui.action=="idle","下一项回绕")
	_click(Room.STAGE,MOUSE_BUTTON_WHEEL_UP)
	_press(KEY_UP)
	_check(ui.action=="ultimate","滚轮和方向键切换")
	_click(Room.SCRUB)
	_check(not ui.playing and is_equal_approx(ui.elapsed,Room.PerformanceArt.duration(ui.action)*.5),"时间条暂停并定位")
	_drag(Room.SCRUB.end+Vector2(90,0),Vector2(450,0))
	_check(ui.elapsed==Room.PerformanceArt.duration(ui.action),"时间条不越界")
	_press(KEY_R)
	ui._process(93.5)
	_check(ui.playing and ui.elapsed<Room.PerformanceArt.duration(ui.action),"长时间循环")
	_click(ui._stage_tab(1))
	_click(Room.PLAY_NEXT)
	_check(ui.family==5 and ui.mode=="play" and ui.action=="ultimate" and ui.elapsed==0,"试映切族保留动作")
	_click(Room.PLAY_PREV)
	_press(KEY_ESCAPE)
	_check(ui.mode=="compare" and not ui.playing and not ui._screens[0].visible and exits==0,"退回后停止演出")
	ui.select_family(0)
	_press(KEY_Q)
	_check(ui.family==119 and ui.form.id=="sun20","首族回绕末族")
	_click(Room.BACK)
	_press(KEY_ESCAPE)
	_check(exits==1,"仅关闭一次")
	return true


func _selection() -> bool:
	_build("",1)
	_click(Room.INDEX)
	await process_frame
	_check(ui.mode=="pick" and ui.picker.page.size()==24,"选族第一页")
	_press(KEY_E)
	_press(KEY_E)
	_check(ui.picker.page.size()==24 and ui.picker.cursor==48,"第三页保留旧族再追加四族")
	_click(ui.picker._cell(67))
	_check(ui.family==67 and ui.form.id=="bay10" and ui.mode=="compare","鼠标跳转旧版末族")
	_press(KEY_E)
	_check(ui.family==68 and ui.form.id=="sky01" and ui.stage==2,"旧版末族进入浮空首族")
	_press(KEY_TAB)
	_press(KEY_HOME)
	_press(KEY_Q)
	_check(ui.picker.page.size()==24 and ui.picker.cursor==96,"第五页二十四族")
	_press(KEY_Q)
	_check(ui.picker.page.size()==24 and ui.picker.cursor==72,"第四页二十四族")
	_click(ui.picker._cell(87))
	_check(ui.family==87 and ui.form.id=="sky20" and ui.mode=="compare","鼠标跳转浮空末族")
	_press(KEY_TAB)
	_press(KEY_HOME)
	_press(KEY_Q)
	_click(ui.picker._cell(99))
	_check(ui.family==99 and ui.form.id=="bud12" and ui.mode=="compare","鼠标跳转腹地末族")
	_press(KEY_TAB)
	_press(KEY_0)
	_press(KEY_3)
	_check(ui.form.id=="ex26" and ui.stage==2,"族号快速定位")
	_press(KEY_2)
	_press(KEY_LEFT)
	_press(KEY_1)
	_press(KEY_TAB)
	_press(KEY_HOME)
	_press(KEY_UP)
	_check(ui.picker.cursor==114,"第一列向上环绕同列末尾")
	_press(KEY_DOWN)
	_check(ui.picker.cursor==0,"末行向下环绕同列开头")
	_click(ui.picker._pill(2))
	_check(ui.picker.visible_ids==[2],"只列出待改族")
	_press(KEY_ENTER)
	_check(ui.family==2 and ui.stage==2,"筛选后定位到待改阶段")
	_press(KEY_TAB)
	_press(KEY_F)
	_press(KEY_HOME)
	_press(KEY_DOWN)
	_press(KEY_RIGHT)
	_press(KEY_ENTER)
	_check(ui.family==7 and ui.stage==0,"方向键按网格选族并直达未看阶段")
	_press(KEY_V)
	_press(KEY_SPACE)
	_press(KEY_TAB)
	_click(ui.picker._pill(3))
	_press(KEY_ENTER)
	_check(ui.family==2 and ui.stage==1 and ui.mode=="play" and not ui.playing,"筛选通过后恢复暂停试映")
	_press(KEY_TAB)
	_press(KEY_ESCAPE)
	_check(ui.mode=="play" and not ui.playing and ui.picker==null,"关闭选族回原界面")
	return true



func _records() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("reserved","foreign","原值")
	cfg.set_value("marks","ex01_0",5)
	cfg.set_value("marks","ex99_9",1)
	cfg.set_value("notes","ex02_1",false)
	if cfg.save(path)!=OK: return false
	_build(path,1)
	_check(ui.review.counts()==[STAGES,0,0] and ui.review.notes.is_empty(),"忽略无效记录")
	_click(Room.TOOLS[2])
	_press(KEY_LEFT)
	_click(Room.TOOLS[3])
	_click(Room.TOOLS[5])
	await process_frame
	await process_frame
	if not ui.editor: return false
	ui.editor.edit.text = "腹部轮廓"
	ui.editor.edit.caret_column = ui.editor.edit.text.length()
	_click(ui.editor._tag(3))
	_press(KEY_1)
	_check(ui.review.marks=={"ember_1":2,"ember_2":1} and ui.editor.edit.has_focus(),"编辑时不穿透快捷键")
	_click(ui.editor.SAVE)
	var saved := ui.review.note("ember_1")
	_check(saved=="腹部轮廓【动作】","按阶段保存意见")
	_press(KEY_M)
	ui.editor.edit.text = "取消这条"
	_press(KEY_ESCAPE)
	_check(ui.editor==null and ui.review.note("ember_1")==saved,"取消不覆盖")
	_click(Room.COPY)
	_check(ui.copied.contains("通过 1，待改 1，未看 342") and ui.copied.contains("ember，2/3") and ui.copied.contains(saved),
			"汇总待改与备注，测试不使用系统剪贴板")
	_press(KEY_0)
	_check(ui.review.mark("ember_1")==0 and ui.review.note("ember_1")==saved,"重设标记保留意见")
	_press(KEY_2)
	_press(KEY_N)
	_check(ui.form.id=="tide" and ui.stage==0,"跳过已标阶段")
	_press(KEY_1)
	_press(KEY_ESCAPE)
	_build(path,1)
	_check(ui.review.counts()==[341,2,1] and ui.family==1 and ui.stage==0
			and ui.review.note("ember_1")==saved,"重新打开，位置和阶段意见保留")
	_check(cfg.load(path)==OK and cfg.get_value("reserved","foreign")=="原值" and cfg.get_value("marks","ex99_9")==1,
			"更新不动未知字段")
	ui.select_family(0,1)
	_press(KEY_M)
	ui.editor.edit.text = ""
	_press(KEY_ENTER)
	var after := Review.new()
	after.open(ui.ids,path)
	_check(after.note("ember_1")=="" and after.mark("ember_1")==2,"删除意见不动标记")
	_check(not after.set_mark("ember_3",1) and not after.set_mark("ember_1",7),"拒绝未知阶段和未知状态")
	var old := Review.new()
	old.open(ui.ids.slice(0,68),path)
	_check(old.counts()==[191,2,1] and old.set_mark("bay10_2",2),"旧版 68 族已有选择")
	after.open(ui.ids.slice(0,88),path)
	_check(after.counts()==[250,2,2] and after.mark("bay10_2")==2 and after.mark("sky01_0")==0,
			"新增 60 格待验收，不沿用旧标记")
	_check(after.set_mark("sky01_0",1) and after.set_mark("sky20_2",2),"独立修改浮空首尾阶段")
	old.open(ui.ids.slice(0,68),path)
	_check(old.counts()==[190,2,2] and old.set_mark("bay10_2",1),"旧版忽略新稿，仍能保存原有格")
	after.open(ui.ids.slice(0,88),path)
	_check(after.counts()==[248,4,2] and after.mark("sky01_0")==1 and after.mark("sky20_2")==2
			and after.mark("bay10_2")==1,"切回新版不丢旧版和新版意见")
	after.open(ui.ids.slice(0,100),path)
	_check(after.counts()==[284,4,2] and after.mark("sky20_2")==2 and after.mark("bud01_0")==0 and after.mark("bud12_2")==0,"腹地追加 36 格无误继承")
	_check(after.set_mark("bud01_0",1) and after.set_mark("bud12_2",2),"腹地首尾独立标记")
	old.open(ui.ids.slice(0,88),path)
	_check(old.counts()==[248,4,2] and old.set_mark("sky20_2",1),"旧版 88 族保存不覆盖腹地")
	after.open(ui.ids.slice(0,100),path)
	_check(after.counts()==[282,6,2] and after.mark("bay10_2")==1 and after.mark("sky20_2")==1 and after.mark("bud01_0")==1 and after.mark("bud12_2")==2,"三版交替保存保留所有标记")
	after.open(ui.ids,path)
	_check(after.counts()==[336,6,2] and after.mark("bud12_2")==2 and after.mark("sun01_0")==0 and after.mark("sun20_2")==0,"追加沙海与列传 54 格")
	_check(after.set_mark("sun16_0",1) and after.set_mark("sun20_2",2),"单形态与终形独立标记")
	old.open(ui.ids.slice(0,100),path)
	_check(old.counts()==[282,6,2] and old.set_mark("bud12_2",1),"旧版百族不覆盖新增意见")
	after.open(ui.ids,path)
	_check(after.counts()==[334,8,2] and after.mark("bud12_2")==1 and after.mark("sun16_0")==1 and after.mark("sun20_2")==2,"四版交替继承")
	return true


func _all_marks() -> bool:
	_build("",1)
	ui.select_family(0,0)
	for i in STAGES:
		var k := ui._current()
		_check(ui.review.next_pending(k)!="" and ui.review.mark(k)==0,"未看队列 "+k)
		_press(KEY_1 if i%2==0 else KEY_2)
		_check(ui.review.mark(k)==1+i%2,"标记 "+k)
		_click(Room.PENDING)
	_check(ui.review.counts()==[0,172,172] and ui.review.next_pending("")=="","344 个阶段独立")
	_press(KEY_TAB)
	_click(ui.picker._pill(1))
	await process_frame
	_press(KEY_ENTER)
	_check(ui.mode=="pick" and ui.picker.visible_ids.is_empty(),"空筛选不会打开无效格")
	_press(KEY_ESCAPE)
	ui.select_family(0,0)
	_click(Room.TOOLS[4])
	ui.select_family(119)
	_press(KEY_N)
	_check(ui.family==0 and ui.stage==0 and ui.review.counts()==[1,171,172],"跨末族回绕重设格")
	return true


func _sweep() -> bool:
	_build("")
	for i in ui.ids.size():
		ui.select_family(i)
		var count := Forms.count_for(ui.ids[i])
		_check(ui.family==i and ui.forms.size()==count and ui.stage==count-1,"对照阶段 "+ui.ids[i])
		ui.evolution_badge = ""
		ui.mode = "compare"
		ui._refresh()
		await process_frame
		_check(ui.evolution_badge==("剧情觉醒" if ui.ids[i] in ["sun15","sun19"] else ["","单形态","两段进化","三段进化"][count]),"统一显示进化段数 "+ui.ids[i])
		for at in count:
			ui.select_stage(at)
			total += 1
			art_ready += int(ui.form.ready)
			var before := ui.form.duplicate(true)
			var label := ui._current()
			_check(ui.form.id==ui.ids[i] and ui.form.stage==at and ui.form.name==Forms.title(ui.ids[i],at)
					and ui.form.normal is Texture2D and ui.form.rare is Texture2D,"图册映射 "+label)
			ui.open_zoom()
			await process_frame
			_check(ui.actual=="zoom" and ui.key_shown==label and ui._zoom_size(0).x>0 and ui._zoom_size(1).y>0,
					"放大原图 "+label)
			for item in Room.ACTIONS:
				var n := ui.painted
				ui.open_preview(item)
				ui._process(3.1 if item=="map" else Room.PerformanceArt.duration(item)*.42)
				await process_frame
				_check(ui.actual==item and ui.key_shown==label and ui.painted>n,"调用试映 "+label+"/"+item)
			_check(before==ui.form,"图册只读 "+label)
	_check(total==STAGES and ui.review.marks.is_empty() and ui.review.notes.is_empty(),"全览不会替玩家验收")
	_check(ui.clipped==0,"标题与说明完整显示")
	if "--ready" in OS.get_cmdline_user_args(): _check(art_ready==STAGES,"所有阶段均为正式图")
	return true
