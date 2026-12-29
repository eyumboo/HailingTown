extends SceneTree
## 只读自建旅程。--headless --path game --quit-after 2400 --script ../tests/p13_filter.gd
const Journey := preload("res://core/journey.gd")
const Guide := preload("res://ui/field_guide.gd")
const Filters := Guide.Filters
const Species := Guide.Species
const Growth := Guide.Growth
const Forms := Guide.Forms
const Habitats := Guide.Habitats
var checks := 0
var errors := 0
var closed := 0


class Labels:
	var words := PackedStringArray()
	var boxes: Array[Rect2] = []
	var issue := ""

	func add(value: String, center: Vector2, px: int, font: Font) -> void:
		var size := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var rect := Rect2(center-size/2,size)
		if not Rect2(0,0,1280,720).encloses(rect): issue = "出界 "+value
		for i in boxes.size():
			if boxes[i].intersects(rect): issue = "重叠 "+value+" / "+words[i]
		boxes.append(rect)
		words.append(value)


class FilterProbe extends "res://ui/guide_filters.gd":
	var labels := Labels.new()

	func _draw() -> void:
		labels = Labels.new()
		super()

	func caption(value: String, center: Vector2, px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.add(value,center,px,face if face else heavy)
		super(value,center,px,color,face,stroke,outline)


class Probe extends "res://ui/field_guide.gd":
	var labels := Labels.new()
	var arts: Array[String] = []

	func _draw() -> void:
		labels = Labels.new()
		arts.clear()
		super()

	func caption(value: String, center: Vector2, px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.add(value,center,px,face if face else heavy)
		super(value,center,px,color,face,stroke,outline)

	func _portrait(id: String, center: Vector2, extent: float, tint: Color) -> void:
		arts.append(id)
		super(id,center,extent,tint)


var guide := Probe.new()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors<=10: push_error("P13_FILTER "+label)


func _drawn(panel, where: String) -> String:
	panel.queue_redraw()
	await process_frame
	await process_frame
	_check(not panel.labels.words.is_empty() and panel.labels.issue.is_empty(),where+" "+panel.labels.issue)
	return " ".join(panel.labels.words)


func _key(code: Key, panel = guide) -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = code
	panel.handle_input(key)


func _click(box: Rect2) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.pressed = true
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = box.get_center()
	guide.handle_input(mouse)


func _entries() -> Array:
	var names := []
	for page in guide._pages:
		for index in page:
			names.append(Species.WILD[index])
	return names


func _privacy() -> bool:
	var j := Journey.new()
	j.party.clear()
	j.seen.clear()
	guide.browse(j)
	_key(KEY_V)
	_click(guide.CHAIN)
	_key(KEY_R)
	var text := await _drawn(guide,"无已见条目")
	_check(guide.arts.is_empty() and guide.stage==0 and not guide.chain and text.contains("未知精灵"),"未见不取图或切换形态")
	_key(KEY_C)
	text = await _drawn(guide,"未见收集册")
	_check(guide.arts.is_empty(),"未见图章不用真实轮廓")
	for id in Species.WILD:
		_check(not text.contains(Forms.title(id,0)),"收集册隐藏 "+id)
	_click(Guide.FILTER)
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	_check(guide.filter_panel and guide.filter_panel.count==0 and guide.filter_panel.choices[2]==[""],"零结果不切换，定位无泄漏")
	_key(KEY_ESCAPE)
	_check(closed==0 and guide.progress and not guide.filter_panel,"取消返回原页")
	j = Journey.new()
	j.discover("ex44")
	guide.browse(j)
	_key(KEY_G)
	var panel = guide.filter_panel
	_check(panel.choices[2].size()==4,"定位只列两只借用伙伴及一只已见")
	_key(KEY_RIGHT)
	_key(KEY_DOWN)
	_key(KEY_RIGHT)
	_check(panel.count==1 and panel.values==["火","物攻型",""],"属性和攻击倾向联合筛选")
	_key(KEY_DOWN)
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	_check(_entries()==["ember"] and guide.filters[2]=="逆境物攻","具体定位来自真实加点定位")
	text = await _drawn(guide,"单只筛选结果")
	_check(text.contains("逆境物攻") and not text.contains("未知精灵"),"筛选只展示已见")
	_key(KEY_R)
	_click(guide.FILTER)
	_click(Filters.RESET)
	_click(Filters.CANCEL)
	_check(guide.stage==1 and _entries()==["ember"],"草稿取消保留原形态和筛选")
	_click(guide.FILTER)
	_click(Filters.RESET)
	_click(Filters.APPLY)
	_check(_entries()==Species.WILD and guide.unit.id=="ember" and guide.stage==1,"重置后保留页内条目")
	return true


func _shelves() -> bool:
	var j := Journey.new()
	for id in Species.WILD: j.discover(id)
	guide.browse(j)
	var original := j.party.duplicate(true)
	var probe := FilterProbe.new()
	root.add_child(probe)
	probe.setup(guide.seen,Filters.ALL,Guide.TYPES,Guide.COLORS)
	var roles: Array = probe.choices[2].duplicate()
	var pages := ceili(float(roles.size())/Filters.LIMIT)
	for i in pages:
		var text := await _drawn(probe,"定位页 %d" % i)
		_check(text.contains("战斗定位") and probe._offset()==i*Filters.LIMIT,"逐页显示")
		_key(KEY_E,probe)
	_check(probe._offset()==0,"定位翻页回环")
	probe.free()
	for i in Guide.TYPES.size():
		var element: String = Guide.TYPES[i]
		var expected := Species.WILD.filter(func(id): return Species.DATA[id][1]==element)
		_key(KEY_G)
		_click(guide.filter_panel._box(0,i+1))
		_click(Filters.APPLY)
		_check(_entries()==expected and guide.unit.id in expected,"编号顺序 "+element)
		await _drawn(guide,"按编号 "+element)
		_key(KEY_B)
		expected = Habitats.DATA.keys().filter(func(id): return Species.DATA[id][1]==element)
		_check(_entries()==expected and guide.unit.id in expected,"地貌顺序 "+element)
		for page in guide._pages:
			var spot := Habitats.spot(Species.WILD[page[0]])
			_check(page.all(func(index): return Habitats.spot(Species.WILD[index])==spot),"只合并同一地貌")
		await _drawn(guide,"按地貌 "+element)
		var where: int = guide.index
		for n in expected.size(): _key(KEY_DOWN)
		_check(guide.index==where,"翻动筛选结果回环 "+element)
		_key(KEY_B)
	for i in range(1,roles.size()):
		var role: String = roles[i]
		_key(KEY_G)
		_key(KEY_R)
		for p in floori(float(i)/Filters.LIMIT): _click(Filters.NEXT)
		_click(guide.filter_panel._box(2,i))
		_click(Filters.APPLY)
		var matches := Species.WILD.filter(func(id): return Growth.role_name({"id":id})==role)
		_check(_entries()==matches,"定位筛选 "+role)
	_key(KEY_C)
	_click(guide._stamp(0))
	_check(guide.unit.id=="reed" and guide.filters==Filters.ALL,"收集册跨筛选跳转")
	_check(j.party==original and j.storage.is_empty() and j.marks.is_empty(),"筛选只读")
	return true


func _regions() -> bool:
	var j:=Journey.new()
	j.party.clear()
	j.seen.clear()
	guide.browse(j)
	for area in Habitats.ZONES:
		_key(KEY_G)
		var f:=guide.filter_panel
		_click(f._box(3,f.choices[3].find(area)))
		var expected:=Species.WILD.filter(func(id): return area in Habitats.zones(id))
		_check(f.count==expected.size() and f.choices[2]==[""],area+" 未见时只能查地区")
		_click(Filters.APPLY)
		_check(guide.region_filter==area and _entries()==expected,area+" 按编号列齐主次栖息地")
		await _drawn(guide,area+" 未见条目")
		_check(guide.arts.is_empty(),area+" 未见不露图")
		_key(KEY_B)
		for page in guide._pages:
			var spot:=Habitats.spot_in(Species.WILD[page[0]],area)
			_check(page.all(func(idx):return Habitats.spot_in(Species.WILD[idx],area)==spot),area+" 按当地地貌归类")
		_key(KEY_B)
	for id in ["ex16","ex17","ex37","ex39"]: j.discover(id)
	guide.browse(j)
	_key(KEY_G)
	var panel:=guide.filter_panel
	_click(panel._box(3,panel.choices[3].find("rail")))
	_click(panel._box(0,1+Guide.TYPES.find("光")))
	_click(Filters.APPLY)
	_check(_entries()==["ex37"] and guide._local_area("ex37")=="rail","属性与地区联合，只显示已见的当地副栖族")
	_key(KEY_G)
	_key(KEY_R)
	_key(KEY_ESCAPE)
	_check(guide.region_filter=="rail" and _entries()==["ex37"],"地区草稿重置后取消")
	_key(KEY_C)
	_click(guide._stamp(0))
	_check(guide.region_filter.is_empty() and guide.filters==Filters.ALL and guide.index==0,"跨区域查阅重置全部条件")
	return true


func _chains() -> bool:
	var j := Journey.new()
	for id in Species.WILD: j.discover(id)
	seed(1301)
	var next_number := randi()
	seed(1301)
	guide.browse(j)
	_click(Guide.CHAIN)
	var forms := 0
	for id in Species.WILD:
		_check(guide.unit.id==id and guide.chain and guide.stage==0,id+" 切换时保持进化链")
		var text := await _drawn(guide,"进化链 "+id)
		if id in ["sun16","sun18"]:
			_check(guide.labels.words.has("单一形态"),id+" 单一形态")
		for i in Forms.count_for(id):
			forms += 1
			_check(Forms.art(id,i) in guide.arts and text.contains(Forms.title(id,i)),id+" 各形态名称与立绘")
			if i>0:
				var label := "完成列传后觉醒" if id in ["sun15","sun19"] else "Lv.%d 自然进化   ·   Lv.%d 可用潮晶" % [Forms.threshold(id,i-1),Forms.crystal_level(id,i-1)]
				_check(guide.labels.words.has(label),id+" 各阶段真实门槛")
			_click(guide._chain_card(i))
			_check(guide.stage==i and guide.unit.name==Forms.title(id,i),id+" 点击切形态")
		_key(KEY_R)
		_check(guide.stage==0,id+" R 回绕")
		_key(KEY_DOWN)
	_check(forms==344 and guide.index==0,"进化链覆盖 120 族 344 形态")
	_key(KEY_LEFT)
	_key(KEY_TAB)
	_key(KEY_TAB)
	_check(guide.chain and guide.stage==2,"克制表回到进化链")
	_key(KEY_RIGHT)
	_key(KEY_I)
	_check(not guide.chain and guide.notes and guide.stage==0,"进化链转生态")
	_key(KEY_V)
	_key(KEY_V)
	_check(not guide.chain and not guide.notes and next_number==randi(),"返回技能表且不消耗随机数")
	return true


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.add_child(guide)
	guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	guide.closed.connect(func(): closed+=1)
	for task: Callable in [_privacy,_shelves,_regions,_chains]:
		_check(await task.call()==true,"完成 "+task.get_method())
	guide.free()
	print("P13_FILTER checks=%d errors=%d" % [checks,errors])
	quit(int(errors>0))
