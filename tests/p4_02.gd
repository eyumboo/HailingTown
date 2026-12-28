extends SceneTree
## 只用模拟图册和内存标记，不实例化 Journey 或读写玩家进度。
## 可选 -- --text 另用 00 的展厅文案校验排版，不依赖展厅图集。
const Gallery := preload("res://ui/gallery.gd")


class Probe extends Gallery:
	var portraits: Array[String] = []
	var labels: Array[String] = []
	var out_of_bounds: Array[String] = []

	func _draw() -> void:
		portraits.clear()
		labels.clear()
		super._draw()

	func _portrait(entry: Dictionary, box: Rect2) -> void:
		var area := CARD if detail else _cell(portraits.size())
		if not area.encloses(box):
			out_of_bounds.append(entry.id)
		portraits.append(entry.id)
		super._portrait(entry, box)

	func caption(value: String, center: Vector2, size_px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		if not face: face = heavy
		var extent := face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px)
		if not VIEW.encloses(Rect2(center - extent / 2, extent)):
			out_of_bounds.append(value)
		labels.append(value)
		super.caption(value, center, size_px, color, face, stroke, outline)

	func _paragraph(value: String, box: Rect2, px: int, ink: Color, face: Font) -> void:
		if not INFO.encloses(box):
			out_of_bounds.append(value)
		var layout := _flow(value, box.size, px, face)
		var lines := layout.get_line_count()
		if layout.get_size().y > box.size.y or lines == 0 or layout.get_line_range(lines - 1).y < value.length():
			out_of_bounds.append(value)
		for i in lines:
			if layout.get_line_size(i).x > box.size.x + 1:
				out_of_bounds.append(value)
		labels.append(value)
		super._paragraph(value, box, px, ink, face)


var ui := Probe.new()
var checks := 0
var failures := 0
var changes := 0
var exits := 0
var trials: Array[int] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _mock() -> Array:
	var entries: Array = []
	var elements := ["火", "水", "木", "雷", "冰", "风", "土", "光", "暗", "无"]
	for i in 50:
		var art := PlaceholderTexture2D.new()
		art.size = [Vector2(500, 190), Vector2(170, 510), Vector2(300, 300)][i % 3]
		entries.append({
			"id": "ex%02d" % (i + 1), "name": "测试精灵%02d" % (i + 1),
			"element": elements[i % elements.size()], "theme": "潮汐与沙滩上的小贝壳",
			"lore": "退潮以后，它会在细沙上留下几排脚印。".repeat(4 if i == 49 else 1),
			"skill": "浪花跳跃", "effect": "跃出海面，朝前方卷起一层白色浪花。", "texture": art,
		})
	return entries


func _key(code: Key, pressed := true, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	ui.handle(event)


func _click(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = true
	ui.handle(event)


func _hover(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	ui.handle(event)


func _run() -> void:
	root.add_child(ui)
	_check(ui.size == Vector2(1280, 720), "按约定逻辑分辨率展示")
	ui.closed.connect(func(): exits += 1)
	ui.changed.connect(func(): changes += 1)
	ui.trial_requested.connect(func(i: int): trials.append(i))
	var entries := _mock()
	var original := entries.duplicate(true)
	var marks := {}
	ui.setup(entries, marks, 17)
	await process_frame
	await process_frame
	_check(ui.selected == 17 and not ui.detail, "初始焦点")
	_check(ui.portraits.size() == 50, "单帧显示 50 张缩略图")
	_check(ui.labels.has("50") and ui.labels.has("00"), "空字典与统计")
	for i in 50:
		var box := ui._cell(i)
		_check(Gallery.VIEW.encloses(box) and box.size.x >= 100 and box.size.y >= 100, "格子尺寸 %d" % i)
		_check(box.position.y >= 72 and box.end.y < 645, "避开页眉与操作栏")
		_check(i < ui.portraits.size() and ui.portraits[i] == entries[i].id, "图像顺序")
		_check(ui.labels.has(entries[i].name), "格子名称")
		for j in i:
			_check(not box.grow(3).intersects(ui._cell(j).grow(3)), "含焦点边框时应相互独立")
		_hover(box.get_center())
		_check(ui.selected == i and not ui.detail, "悬停选中 %d" % i)
		_click(box.get_center())
		_check(ui.selected == i and ui.detail, "单击查看 %d" % i)
		_click(Gallery.BACK.get_center())
		_check(ui.selected == i and not ui.detail and exits == 0, "回到对应格")
	_click(ui._cell(0).end + Vector2(3, 3))
	_check(ui.selected == 49 and not ui.detail, "格子间距不触发选择")
	_key(KEY_RIGHT)
	_check(ui.selected == 0, "末尾向右循环")
	_key(KEY_W)
	_check(ui.selected == 40, "顶部向上循环")
	_key(KEY_S)
	_key(KEY_A)
	_check(ui.selected == 49, "从首格向左")
	_key(KEY_HOME)
	_key(KEY_D)
	_key(KEY_DOWN)
	_check(ui.selected == 11, "WASD 和方向键")
	_key(KEY_END)
	_key(KEY_ENTER)
	await process_frame
	await process_frame
	_check(ui.detail and ui.portraits == ["ex50","ex50_0","ex50"], "详情大图及两段形态缩略图")
	for field in ["name", "theme", "lore", "skill", "effect"]:
		_check(ui.labels.has(entries[49][field]), "详情字段 " + field)
	_check(ui.labels.has("无属性") and ui.labels.has("50  /  50"), "编号和属性")
	_key(KEY_RIGHT)
	_check(ui.selected == 0 and ui.detail, "详情末尾翻到第一只")
	_click(Gallery.PREV.get_center())
	_check(ui.selected == 49, "上一只")
	_click(Gallery.NEXT.get_center())
	_click(Vector2(100, 300), MOUSE_BUTTON_WHEEL_DOWN)
	_check(ui.selected == 1, "下一只和滚轮")
	_key(KEY_1)
	_key(KEY_1)
	_key(KEY_2, false)
	_key(KEY_2, true, true)
	_check(marks == {"ex02": 1} and changes == 1, "字典引用、幂等、忽略松键和重复输入")
	_click(ui._mark_box(2).get_center())
	_check(marks.ex02 == 2 and changes == 2, "待改")
	_click(ui._mark_box(0).get_center())
	_check(marks.ex02 == 0 and changes == 3, "重置为待验收")
	_key(KEY_KP_1)
	_key(KEY_RIGHT)
	_key(KEY_2)
	_check(marks.ex02 == 1 and marks.ex03 == 2 and changes == 5, "各格验收互不影响")
	_click(Gallery.TRIAL.get_center())
	_key(KEY_T)
	_key(KEY_ENTER)
	_check(trials == [2, 2, 2] and ui.selected == 2 and ui.detail, "详情试战信号与保留当前页")
	ui.hide()
	_key(KEY_T)
	_key(KEY_LEFT)
	_click(ui._mark_box(0).get_center())
	ui.show()
	_check(ui.selected == 2 and trials.size() == 3 and marks.ex03 == 2, "隐藏期间不处理展厅输入")
	_key(KEY_ESCAPE)
	_check(ui.selected == 2 and not ui.detail and exits == 0, "首次返回只收起大图")
	_click(Gallery.TRIAL.get_center())
	_click(Gallery.OPEN.get_center())
	_click(Vector2(1, 1), MOUSE_BUTTON_RIGHT)
	_check(trials.size() == 4 and trials.back() == 2 and not ui.detail, "总览操作栏与右键返回")
	_key(KEY_ESCAPE)
	_check(exits == 1, "退出展厅")
	ui.setup(entries, marks, 79)
	_check(ui.selected == 49 and not ui.detail, "初始格上限")
	ui.setup(entries, marks, -1)
	_check(ui.selected == 0, "初始格下限")
	await process_frame
	await process_frame
	_check(ui.labels.has("48") and ui._status(1) == 1 and ui._status(2) == 2, "重新打开保留标记")
	_click(Gallery.BACK.get_center())
	_check(exits == 2 and changes == 5 and entries == original, "仅标记写回，图册内容不变")
	if "--text" in OS.get_cmdline_user_args():
		await _catalog_text()
	_check(ui.out_of_bounds.is_empty(), "绘制越界 %s" % [ui.out_of_bounds])
	ui.free()
	print("P4-02 gallery: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _catalog_text() -> void:
	var catalog = load("res://battle/showcase.gd")
	var entries := _mock()
	_check(catalog.LIST.size() == entries.size(), "真实文案条数")
	for i in 50:
		var row: Array = catalog.LIST[i]
		var entry: Dictionary = entries[i]
		entry.merge({"name": row[0], "element": row[1], "theme": row[2], "lore": row[3],
			"skill": row[4], "effect": catalog.EFFECTS[row[4]]}, true)
		_check(ui.heavy.get_string_size(entry.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x <= 103,
			"名签应可完整显示 " + entry.name)
	ui.setup(entries, {}, 0)
	_key(KEY_ENTER)
	for i in 50:
		await process_frame
		await process_frame
		_check(ui.selected == i and ui.labels.has(entries[i].name), "详情标题 %d" % i)
		_check(ui.labels.has(entries[i].lore) and ui.labels.has(entries[i].effect), "详情描述 %d" % i)
		_key(KEY_RIGHT)
	print("P4-02 gallery: inspected 50 entries with catalog text and mock textures")
