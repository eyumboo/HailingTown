extends SceneTree
## 独立旅行档。-- --shots 仅输出选定画面；常规模式核对每个家族、阶段和地点。
const Book := preload("res://ui/hunt_book.gd")
const Guide := preload("res://ui/field_guide.gd")
const Journey := preload("res://core/journey.gd")
const Habitats := Book.Habitats
const Forms := Book.Forms
var shot_dir := ""
var checks := 0
var errors := 0
var notices := 0
var closings := 0
var locations := []
var test_file := "user://p19-04-%s-%s.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var book: Probe


class Probe extends "res://ui/hunt_book.gd":
	var labels: Array[String] = []
	var boxes: Array[Rect2] = []
	var issues: Array[String] = []
	var visible_rare := false
	var visible_normal := false

	func _draw() -> void:
		labels.clear()
		boxes.clear()
		issues.clear()
		visible_rare = false
		visible_normal = false
		super()

	func _picture(tex: Texture2D, bounds: Rect2) -> void:
		if bounds.size.x > 200 and not form.is_empty():
			if tex == form.normal: visible_normal = true
			if tex == form.rare: visible_rare = true
		super(tex,bounds)

	func caption(value: String, center: Vector2, px: int, tone: Color, font: Font = null, stroke := 0, outline := INK) -> void:
		if not font: font = heavy
		var extent := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var box := Rect2((center-extent*.5).round(),extent).grow(stroke)
		if not VIEW.encloses(box): issues.append("出界 "+value)
		if value.ends_with("…"): issues.append("省略 "+value)
		for i in boxes.size():
			if boxes[i].intersects(box): issues.append(labels[i]+" / "+value)
		labels.append(value)
		boxes.append(box)
		super(value,center,px,tone,font,stroke,outline)


func _initialize() -> void:
	if "--shots" in OS.get_cmdline_user_args():
		if DisplayServer.get_name() == "headless":
			quit(2)
			return
		shot_dir = ProjectSettings.globalize_path("user://p19-04-shots")
		DirAccess.make_dir_recursive_absolute(shot_dir)
	root.set_meta("journey_file",test_file)
	root.set_meta("rare_review_file","")
	_run.call_deferred()


func _check(ok: bool, why: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors <= 24: printerr("FAIL ",why)


func _frame(label := "") -> void:
	await process_frame
	await process_frame
	if is_instance_valid(book):
		_check(book.issues.is_empty(),"%s %s %s %d "%[label,book.mode,book.id,book.stage]+", ".join(book.issues))
	if shot_dir == "" or label == "": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image and image.get_size() == Vector2i(1280,720) and image.save_png(shot_dir+"/"+label+".png") == OK,"截图 "+label)


func _key(k: Key, recipient = book, echo := false) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.physical_keycode = k
	e.echo = echo
	recipient.handle_input(e)


func _click(box: Rect2, recipient = book, button := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	e.position = box.get_center()
	recipient.handle_input(e)


func _run() -> void:
	if FileAccess.file_exists(test_file):
		quit(2)
		return
	book = Probe.new()
	root.add_child(book)
	book.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	book.closed.connect(func(): closings += 1)
	book.celebrate.connect(func(): notices += 1)
	book.locate.connect(func(key: String): locations.append(key))
	_check(await _controls()==true,"操作检查")
	if shot_dir == "": _check(await _catalog()==true,"图鉴检查")
	_check(await _displays()==true,"画面检查")
	book.free()
	_check(await _bridge()==true,"冒险图鉴入口")
	_check(await _outing()==true,"实机入口联动")
	print("P19_04 checks=%d errors=%d"%[checks,errors])
	if shot_dir != "": print("P19_04_SHOTS ",shot_dir)
	quit(1 if errors else 0)


func _controls() -> bool:
	var t := Journey.new()
	t.file_path = test_file
	book.browse(t)
	await _frame("01-fresh")
	_check(book.rows.size()==120 and book.id=="ember" and book.stage==0,"开局借用")
	_check(book.labels.has("珍稀已见 0 / 120"),"珍稀已见分母包含沙海与列传")
	_check(book.visible_normal and not book.visible_rare and not "".join(book.labels).contains("黑曜熔核"),"珍稀剪影")
	_key(KEY_ENTER,book,true)
	_check(t.hunt.target=="" and not FileAccess.file_exists(test_file),"打开和重复按键不写档")
	_key(KEY_ENTER)
	_check(t.hunt.target=="ember" and FileAccess.file_exists(test_file),"回车登记")
	for n in [0,4,5,9,10,14,15,19,20]:
		t.hunt.progress.ember = n
		_key(KEY_T)
		await _frame()
		_check(book.labels.has(str(t.hunt.rate("ember"))+"%"),"实际概率 "+str(n))
	_key(KEY_DOWN)
	_click(Book.REGISTER)
	_check(book.id=="tide" and t.hunt.target=="tide" and t.hunt.progress.ember==20,"切换保留进度")
	_key(KEY_ENTER)
	_check(t.hunt.target=="" and t.hunt.progress.ember==20,"暂停")
	_key(KEY_UP)
	_key(KEY_ENTER)
	var next := Journey.new()
	next.restore(test_file)
	_check(next.loaded and next.hunt.target=="ember" and next.hunt.progress.ember==20,"存档同步")
	_key(KEY_E)
	_check(book.index==24,"翻到后页")
	_key(KEY_ENTER)
	await _frame("02-locked")
	_check(t.hunt.target=="ember" and not book.visible_normal and not book.visible_rare,"未见无法登记")
	_click(Book.CURRENT)
	_check(book.id=="ember","回到目标")
	_key(KEY_G)
	_key(KEY_G)
	await _frame("03-empty")
	_check(book.rows.is_empty() and book.id=="","空收藏")
	_click(Book.RESET)
	_check(book.rows==["ember","tide"],"可寻踪")
	_click(Book.NEXT)
	_click(book._row(1))
	_check(book.id=="tide","索引")
	_click(book._stage_card(2))
	_check(book.stage==2 and not book._revealed(2),"未获终形")
	_click(Rect2(),book,MOUSE_BUTTON_WHEEL_UP)
	_check(book.id=="ember","滚轮选族")
	_key(KEY_C)
	_key(KEY_ENTER)
	_check(book.mode=="awards" and notices==0,"未集齐不发纪念信号")
	_key(KEY_ESCAPE)
	_key(KEY_M)
	await _frame("04-route")
	_check(book.mode=="map","异地查路线")
	_click(Book.BACK)
	_check(book.mode=="book" and closings==0,"收起地图")
	_key(KEY_ESCAPE)
	_check(closings==1,"离开珍稀图鉴")
	t.zone = "meadow"
	t.hunt.start_event("ember")
	book.browse(t)
	_key(KEY_J)
	_check(locations==["ember"] and book.mode=="book","本地事件定位")
	t.file_path = ""
	_key(KEY_ENTER)
	await _frame()
	_check(book._failed and "".join(book.labels).contains("未能保存"),"保存失败提示")
	return true


func _catalog() -> bool:
	var t := Journey.new()
	t.file_path = ""
	var count := 0
	for key in Habitats.IDS:
		t.discover(key)
		t.hunt.record({"id":key,"rare":true,"stage":Forms.count_for(key)-1})
	t.hunt.select("ex26")
	var before := t.hunt.pack()
	seed(1904)
	var sample := randi()
	seed(1904)
	book.browse(t)
	for key in Habitats.IDS:
		book._jump(key)
		for i in Forms.count_for(key):
			_click(book._stage_card(i))
			await _frame()
			_check(book.id==key and book.stage==i and book.visible_rare and book.visible_normal,"对照 "+key+" "+str(i))
			_check("".join(book.labels).contains(book.form.story),"完整生态 "+key)
			_check(book.labels.has("珍稀  ·  "+book.form.title),"主题 "+key)
			count += 1
		_key(KEY_M)
		if key in Habitats.TALES:
			_check(book.mode=="book" and locations.size()==2 and locations.back()==key,"限定族 M 转发列传 "+key)
			if locations.size()>1: locations.pop_back()
			continue
		for zone in Habitats.zones(key):
			if book.area != zone: _key(KEY_X)
			await _frame()
			var region: String = Habitats.PARENT.get(zone,zone)
			_check(book.mode=="map" and book.area==zone and Book.Routes.point(key,region).is_finite(),"定位 "+key+" "+zone)
		_key(KEY_M)
	_check(count==344 and t.hunt.pack()==before and sample==randi(),"全阶段只读，无新增野外判定")
	await _frame()
	_check(book.mode=="book" and book.labels.has("珍稀已见 120 / 120"),"全册已见进度")
	t.zone = "cold"
	t.marks.visit_shore = true
	_check(Book.Routes.directions(t,t.zone,"shore").contains("快速旅行"),"群山经世界地图返回海岸")
	_check(Book.Routes.directions(t,t.zone,"cloudfield").contains("星界门"),"未定位星门时提示跨界条件")
	t.marks.bay_portal = true
	_check(Book.Routes.directions(t,t.zone,"cloudfield").contains("星落平台"),"未访问的浮空栖息地先从平台探索")
	t.marks.visit_cloudfield = true
	var outward := Book.Routes.directions(t,t.zone,"cloudfield")
	var home := Book.Routes.directions(t,"cloudfield","shore")
	_check(outward.contains("F4") and outward.contains("云牧草原") and home.contains("F4") and home.contains("海铃"),
			"跨界图鉴给出往返入口和已到访地名")
	t.hunt.caught.clear()
	book.browse(t)
	for key in Habitats.IDS:
		book._jump(key)
		await _frame()
		_check(book.visible_rare and book.labels.has("已发现"),"已见初形 "+key)
		_key(KEY_RIGHT)
		await _frame()
		if key in ["sun16","sun18"]:
			_check(book.stage==0 and book.visible_rare and book.labels.has("已发现"),"单形态没有未获得的后续阶段 "+key)
		else:
			_check(not book.visible_rare and book.labels.has("未进化"),"未获进化形 "+key)
	return true


func _full(n: int) -> Journey:
	var t := Journey.new()
	t.file_path = ""
	for key in Habitats.IDS:
		t.discover(key)
		if t.hunt.caught.size()<n: t.hunt.record({"id":key,"rare":true,"stage":Forms.count_for(key)-1})
	return t


func _displays() -> bool:
	var t := _full(24)
	t.hunt.select("ex26")
	t.hunt.progress.ex26 = 17
	t.hunt.start_event("ex44")
	book.browse(t,"ex26",true)
	await _frame("05-lab")
	_click(Book.EVENT)
	await _frame("06-event")
	_check(book.mode=="map" and book.id=="ex44" and book.area=="grotto","隐藏区事件指向入口")
	_key(KEY_ESCAPE)
	_click(book._choice(2))
	book._jump("ex50")
	await _frame("07-hamster")
	_check(book.form.count==2 and book.stage==1,"两段终形")
	_click(Book.BOOK)
	await _frame("08-awards")
	_check(book.labels.count("已获得")==4,"24 族奖励进度")
	_key(KEY_C)
	_key(KEY_T)
	_key(KEY_LEFT)
	await _frame("09-stage")
	t = _full(68)
	book.browse(t,"tide")
	await _frame("10-bay")
	_check(book.labels.has("珍稀已见 68 / 120"),"遗湾全册升级后保留已见数量及全族总数")
	_key(KEY_C)
	await _frame("11-bay-awards")
	_click(Book.HONOR)
	_check(notices==1 and book.labels.count("已获得")==8 and book.labels.has("云海寻踪者 · 1360 金币"),
			"68 族新增奖励，仍可回看原纪念场景")
	_check(book.labels.has("已收集形态  194 / 344") and book.labels.has("已收集 68 / 120 族"),"原有 194 个阶段独立计数")
	t = _full(88)
	book.browse(t,"sky20")
	await _frame("10-all")
	_check(book.id=="sky20" and book.stage==2 and book.visible_normal and book.visible_rare,"浮空末族两种外观完整")
	_key(KEY_C)
	await _frame("11-complete")
	_click(Book.HONOR)
	_check(notices==2 and book.labels.count("已获得")==9 and book.labels.has("星界收藏家 · 1760 金币"),"浮空收集纪念场景")
	_check(book.labels.has("已收集形态  254 / 344") and book.labels.has("已收集 88 / 120 族"),"进化阶段与家族分开计数")
	t = _full(100)
	book.browse(t,"bud12")
	await _frame("12-all")
	_check(book.id=="bud12" and book.stage==2 and book.visible_normal and book.visible_rare,"腹地末族两种外观完整")
	_key(KEY_C)
	await _frame("13-complete")
	_click(Book.HONOR)
	_check(notices==3 and book.labels.count("已获得")==10 and book.labels.has("百族观测家 · 2000 金币"),"百族收集纪念场景")
	_check(book.labels.has("已收集形态  290 / 344") and book.labels.has("已收集 100 / 120 族"),"百族及进化阶段收齐")
	t = _full(120)
	book.browse(t,"sun20")
	await _frame()
	_check(book.id=="sun20" and book.stage==2 and book.visible_normal and book.visible_rare,"列传末族两种外观完整")
	_key(KEY_C)
	await _frame()
	_check(book.labels.count("已获得")==11 and book.labels.has("三界寻星者 · 2400 金币"),"三界收藏奖励")
	_check(book.labels.has("已收集形态  344 / 344") and book.labels.has("已收集 120 / 120 族"),"三界全族及进化阶段收齐")
	return true


func _bridge() -> bool:
	var t := _full(58)
	var g := Guide.new()
	root.add_child(g)
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.celebrate.connect(func(): notices+=1)
	g.locate.connect(func(key: String): locations.append(key))
	t.zone = "meadow"
	g.browse(t)
	g._select(Habitats.IDS.find("ember"))
	_key(KEY_R,g)
	await _frame("12-field")
	_check(g.stage==1 and not g.hunt_book,"保留 R 浏览普通形态")
	_click(Guide.HUNT,g)
	_check(g.hunt_book and g.hunt_book.id=="ember","普通图鉴按钮")
	_key(KEY_C,g)
	_key(KEY_ENTER,g)
	_check(notices==4,"58 族仍可转发纪念信号")
	_key(KEY_ESCAPE,g)
	_key(KEY_ESCAPE,g)
	_check(g.hunt_book==null and g.stage==1 and g.unit.id=="ember","返回保留普通图鉴状态")
	_key(KEY_H,g)
	_key(KEY_M,g)
	_check(locations==["ember","ember"],"转发本地定位")
	g.free()
	return true


func _push(key: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.pressed = down
		root.push_input(e,true)


func _outing() -> bool:
	# 先重放 58 族纪念场景，再补满新版 120 族，验证真实输入优先级。
	var data := _full(58)
	data.file_path = test_file+".trip"
	data.hunt.select("ember")
	root.set_meta("journey_file",data.file_path)
	root.set_meta("audio_file","")
	if not data.save() or change_scene_to_file("res://main.tscn") != OK: return false
	await scene_changed
	var c = current_scene.get_node("Interface/Outing")
	if c.sound: c.sound.audible = false
	_push(KEY_ENTER)
	await _frame()
	if c.mode!=c.Mode.WALK or c.journey.zone!="town": return false
	c.life.enter_room(c,"lab")
	_push(KEY_R)
	await _frame()
	if not c.guide is Book: return false
	_check(c.guide._lab and c.guide.id=="ember","研究所接入已登记目标")
	_push(KEY_DOWN)
	_push(KEY_ENTER)
	_push(KEY_ESCAPE)
	_check(c.life.room=="lab" and c.mode==c.Mode.WALK and c.journey.hunt.target=="tide","更换后返回研究所")
	_push(KEY_ESCAPE)
	_push(KEY_F)
	_push(KEY_H)
	_push(KEY_C)
	_push(KEY_ENTER)
	await _frame("13-constellation")
	if not c.constellation: return false
	_check(c.guide.hunt_book.mode=="awards" and c.constellation.collected.size()==58,"从普通图鉴回看旧版星座")
	_push(KEY_ESCAPE)
	_check(c.constellation==null and c.guide.hunt_book.mode=="awards","只关闭纪念场景")
	for i in 3: _push(KEY_ESCAPE)
	_check(c.mode==c.Mode.WALK and not c.guide,"逐层回到室外")
	for id in Habitats.IDS.slice(58):
		c.journey.hunt.record({"id":id,"rare":true,"stage":Forms.count_for(id)-1})
	_push(KEY_R)
	_push(KEY_C)
	_push(KEY_ENTER)
	await _frame()
	if not c.constellation: return false
	_push(KEY_LEFT)
	_check(c.constellation.collected.size()==120 and c.constellation.order.size()==120 and c.constellation.order[87]=="sky20" and c.constellation.order[99]=="bud12" and c.constellation.form.id=="sun20"
			and c.constellation.form.stage==2,"星座包含三界全族，首族回绕查看最后一族的已获终形")
	for i in 3: _push(KEY_ESCAPE)
	_check(c.mode==c.Mode.WALK and not c.guide and not c.constellation,"关闭全册纪念回到室外")
	_push(KEY_G)
	c.journey.hunt.start_event("ember")
	_push(KEY_R)
	_push(KEY_J)
	await _frame("14-map")
	_check(c.journey.zone=="meadow" and c.mode==c.Mode.MAP and c.life.focus=="ember","定位本地事件")
	_push(KEY_ESCAPE)
	_push(KEY_R)
	_push(KEY_T)
	_check(c.guide.id=="tide","从事件跳回登记目标")
	_push(KEY_ESCAPE)
	return c.mode==c.Mode.WALK
