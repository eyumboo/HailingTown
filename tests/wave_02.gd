extends SceneTree
## 独立验收厅测试。默认模拟长文案与不同长宽比的图，-- --art 接入贴图，-- --live 接入全部图文。
const Gallery := preload("res://ui/gallery.gd")
const Showcase := preload("res://battle/showcase.gd")
const FIRST := [10, 11, 18, 44, 45]
const ELEMENTS := ["火", "水", "木", "雷", "冰", "风", "土", "光", "暗", "无"]
const NAMES := [
	"抱烬小熊猫", "爆籽榴蜥", "汽鸣鲀", "蜕焰龙蝉", "砧牙锻豚",
	"汐弦鹦螺", "弹潮飞鱼", "鼓礁蛸", "钩渊鳗", "灯果拳虾",
	"枫斧犀鸟", "苗圃貘", "根笼鳄", "刺果哨獴", "绵梦睡鼠",
	"三旋雷燕", "疾电跳鼠", "雷鼓熊蛙", "雷闩招潮蟹", "磁吻食蚁兽",
	"霜矢射水鱼", "冰心雏企鹅", "雪扉麝牛", "寒梭蛛", "滚绒海豹",
	"折锋竹螳", "托风伞蝠", "拼羽琴鸟", "回岚貂", "巡羽蜻",
	"织岩鲤", "崩岳蜗", "棘轮犰狳", "听砂星鼹", "阵塔蚁后",
	"分虹翠鸟", "日冕鬣蜥", "星露海龙", "寻隙罗盘甲", "游铃鲸",
	"剪影狸", "夜幕眼蛾", "引灯笼鱼", "沉钟水母", "绯花剑鳐",
	"四拍啄木鸟", "环轨龙猫", "逆砂海马", "穿隙蜂鸟", "满穗仓鼠",
]


class Probe extends Gallery:
	var labels: Array[String] = []
	var first_tags: Array[int] = []
	var layout_errors: Array[String] = []
	var portraits: Array[Rect2] = []
	var bar_labels: Array[Rect2] = []

	func _draw() -> void:
		labels.clear()
		first_tags.clear()
		portraits.clear()
		bar_labels.clear()
		super._draw()

	func _portrait(entry: Dictionary, box: Rect2) -> void:
		var frame := Rect2(39, 96, 530, 456) if detail else _cell(portraits.size())
		var art := entry.texture as Texture2D
		if not art or art.get_size().x < 1 or art.get_size().y < 1:
			layout_errors.append("缺少图像 " + entry.id)
			portraits.append(box)
			return
		var dest := _portrait_rect(art.get_size(), box)
		if not frame.encloses(box) or not box.encloses(dest):
			layout_errors.append("图像越界 " + entry.id)
		var ratio := dest.size / art.get_size()
		if absf(ratio.x - ratio.y) * minf(art.get_width(), art.get_height()) > 1.0:
			layout_errors.append("图像变形 " + entry.id)
		portraits.append(dest)
		super._portrait(entry, box)

	func _seal(center: Vector2, state: int, small := false) -> void:
		if small and portraits.back().intersects(Rect2(center - Vector2(10, 10), Vector2(20, 20))):
			layout_errors.append("验收章遮挡缩略图 %d" % portraits.size())
		super._seal(center, state, small)

	func caption(value: String, at: Vector2, px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		if not face: face = heavy
		var extent := face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		var area := Rect2(at - extent / 2, extent)
		if not VIEW.encloses(area):
			layout_errors.append("画面越界 " + value)
		if at.y > 645 or at.y < 71:
			for previous in bar_labels:
				if area.intersects(previous): layout_errors.append("操作栏文字重叠 " + value)
			bar_labels.append(area)
			for control in [NEXT_FEATURED, NEXT_PENDING, TRIAL, BACK, OPEN]:
				if detail and control == OPEN: continue
				if area.intersects(control) and not control.encloses(area):
					layout_errors.append("文字跨按钮 " + value)
			if value in ["N", "下一个新稿"] and not NEXT_FEATURED.encloses(area):
				layout_errors.append("新稿按钮位置 " + value)
			if value in ["U", "下一个待验收", "全部已标记", "仅当前待验收"] and not NEXT_PENDING.encloses(area):
				layout_errors.append("待验收按钮位置 " + value)
		elif not detail:
			var i := portraits.size() - 1
			if not _cell(i).encloses(area) or portraits[i].intersects(area):
				layout_errors.append("格子文字越界或遮图 %d %s" % [i + 1, value])
			if value == "首": first_tags.append(i + 1)
		elif value == _entries[selected].name and area.end.x > 1087:
			layout_errors.append("名称碰到属性 " + value)
		elif value == _entries[selected].skill and (area.position.x < 724 or area.end.x > 1220 or area.end.y > 423):
			layout_errors.append("技能名越界 " + value)
		labels.append(value)
		super.caption(value, at, px, color, face, stroke, outline)

	func _paragraph(value: String, box: Rect2, px: int, ink: Color, face: Font) -> void:
		var layout := _flow(value, box.size, px, face)
		var count := layout.get_line_count()
		if count == 0 or layout.get_line_range(count - 1).y < value.length() or layout.get_size().y > box.size.y:
			layout_errors.append("说明裁切 " + value)
		for i in count:
			if layout.get_line_size(i).x > box.size.x + 1:
				layout_errors.append("说明过宽 " + value)
		labels.append(value)
		super._paragraph(value, box, px, ink, face)


var ui := Probe.new()
var checks := 0
var failures := 0
var trials: Array[int] = []
var changes := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _mock() -> Array:
	var entries := []
	for i in 50:
		var art := PlaceholderTexture2D.new()
		art.size = [Vector2(500, 190), Vector2(170, 510), Vector2(300, 300)][i % 3]
		var entry := {
			"id": "ex%02d" % (i + 1), "name": NAMES[i], "element": ELEMENTS[floori(i / 5.0)],
			"theme": "星光与疗愈、月下的花露", "texture": art,
			"lore": "头顶的星花在夜里收集星光，它再俯下长吻，把凝成的星露一滴滴送给受伤的同伴。".repeat(2),
			"skill": "试验招式·星露洄流%02d" % (i + 1),
			"effect": "蓄力后回收溅出的水珠，给下一位上场的队员回复 20 点生命。".repeat(2),
		}
		if i + 1 not in FIRST: entry.featured = true
		entries.append(entry)
	return entries


func _key(code: Key, echo := false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	ev.echo = echo
	ui.handle(ev)


func _click(r: Rect2) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = r.get_center()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ui.handle(ev)


func _trial(index: int) -> void:
	if ui.detail: _click(ui.TRIAL)
	else: _key(KEY_T)
	_check(trials.pop_front() == index and trials.is_empty(), "试战索引 %d" % index)
	var detail := ui.detail
	ui.hide()
	_key(KEY_N)
	_key(KEY_U)
	_click(ui.NEXT_FEATURED)
	_click(ui.NEXT_PENDING)
	_key(KEY_1)
	ui.show()
	_check(ui.selected == index and ui.detail == detail, "试战隐藏和返回原格")


func _browse(entries: Array, has_art: bool) -> void:
	var marks := {"ex01": 2, "ex10": 1, "ex11": 2, "ex18": 0, "ex44": 1, "ex45": 2, "ex46": 1}
	var saved := marks.duplicate()
	var order := []
	for i in 50:
		var entry: Dictionary = entries[i]
		_check(entry.id == "ex%02d" % (i + 1) and entry.name == NAMES[i], "对应原编号 %d" % (i + 1))
		_check(entry.element == ELEMENTS[floori(i / 5.0)], "属性 " + entry.id)
		_check(entry.get("featured", false) == (i + 1 not in FIRST), "批次 " + entry.id)
		if i + 1 not in FIRST: order.append(i)
		if has_art:
			var tex := entry.texture as AtlasTexture
			_check(tex != null and tex.atlas != null and Rect2(Vector2.ZERO, tex.atlas.get_size()).encloses(tex.region), "图集边界 " + entry.id)
			var batch := "wave1" if i + 1 in FIRST else "wave2"
			_check(tex != null and tex.atlas != null and tex.atlas.resource_path.ends_with("/%s/%s.png" % [batch, entry.id]), "图源 " + entry.id)
	for detailed in [false, true]:
		ui.setup(entries, marks, 49)
		if detailed: _key(KEY_ENTER)
		for n in range(46):
			var index: int = order[n % 45]
			if (n % 2 == 0) == detailed: _click(ui.NEXT_FEATURED)
			else: _key(KEY_N)
			_key(KEY_N, true)
			await process_frame
			_check(ui.selected == index and ui.detail == detailed, "新稿循环 %d" % n)
			_check("新稿 %d/45" % (1 + n % 45) in ui.labels and "下一个新稿" in ui.labels, "新稿序号 %d" % n)
			var card: Dictionary = entries[index]
			_check(ui._status(index) == saved.get(card.id, 0), "保留验收章 " + card.id)
			if detailed:
				_check(ui.portraits.size() == 1 + ui.Forms.count_for(card.id) and "专属技能" in ui.labels, "单只详情")
				for field in ["name", "theme", "lore", "skill", "effect"]:
					_check(card[field] in ui.labels, "详情 " + card.id + " " + field)
			else:
				_check(ui.first_tags == FIRST and ui.portraits.size() == 50, "只给首批五只加侧签")
			_trial(index)
	for slot in FIRST:
		ui.setup(entries, marks, slot - 2)
		_key(KEY_RIGHT)
		_check(ui.selected == slot - 1, "首批格可访问 %d" % slot)
		_click(ui._cell(slot - 1))
		await process_frame
		_check(ui.detail and "首批精灵" in ui.labels and NAMES[slot - 1] in ui.labels, "首批详情 %d" % slot)
		_trial(slot - 1)
		_click(ui.NEXT)
		_click(ui.PREV)
		_check(ui.selected == slot - 1, "逐格翻阅可回首批")
		_key(KEY_N)
		_check(ui.selected + 1 == {10: 12, 11: 12, 18: 19, 44: 46, 45: 46}[slot], "首批格跳下个编号的新稿")
		_key(KEY_ESCAPE)
		_check(not ui.detail, "退回总览")
	_check(changes == 0 and marks == saved, "浏览与试战不写标记")


func _pending(entries: Array) -> void:
	var marks := {}
	for i in 50: marks[entries[i].id] = 1 + i % 2
	marks.erase("ex01")
	marks.ex10 = 0
	marks.erase("ex18")
	marks.ex44 = 0
	marks.ex50 = 0
	var saved := marks.duplicate()
	for detailed in [false, true]:
		ui.setup(entries, marks, 49)
		if detailed: _key(KEY_ENTER)
		for slot in [1, 10, 18, 44, 50, 1]:
			if (slot % 2 == 0) == detailed: _click(ui.NEXT_PENDING)
			else: _key(KEY_U)
			_key(KEY_U, true)
			await process_frame
			_check(ui.selected == slot - 1 and ui.detail == detailed and "下一个待验收" in ui.labels, "两批待验收循环 %d" % slot)
	_check(changes == 0 and marks == saved, "跳转不更改验收状态")
	_key(KEY_1)
	_key(KEY_U)
	_check(ui.selected == 9 and marks.ex01 == 1, "跳过刚通过的精灵")
	_click(ui._mark_box(2))
	_click(ui.NEXT_PENDING)
	_check(ui.selected == 17 and marks.ex10 == 2, "跳过刚标为待改的首批精灵")
	_key(KEY_2)
	_key(KEY_U)
	_key(KEY_1)
	_click(ui.NEXT_PENDING)
	await process_frame
	_check(ui.selected == 49 and "仅当前待验收" in ui.labels, "只剩当前格")
	_key(KEY_U)
	_click(ui.NEXT_PENDING)
	_check(ui.selected == 49 and changes == 4, "单格不变")
	_key(KEY_1)
	await process_frame
	_check("全部已标记" in ui.labels and "下一个待验收" not in ui.labels, "全部已标记时禁用")
	_key(KEY_LEFT)
	_key(KEY_U)
	_click(ui.NEXT_PENDING)
	_check(ui.selected == 48 and changes == 5, "没有待验收时位置不动")
	_key(KEY_0)
	_key(KEY_HOME)
	_click(ui.NEXT_PENDING)
	_check(ui.selected == 48 and marks.ex49 == 0 and changes == 6, "按零重置后可再跳转")
	_key(KEY_N)
	_check(ui.selected == 49, "标记不改变新稿顺序")


func _legacy(entries: Array) -> void:
	var old := entries.duplicate(true)
	for entry in old: entry.erase("featured")
	old[17].featured = false
	ui.setup(old, {}, 8)
	for detailed in [false, true]:
		if detailed: _key(KEY_ENTER)
		_key(KEY_N)
		_click(ui.NEXT_FEATURED)
		await process_frame
		_check(ui.selected == 8 and ui.first_tags.is_empty() and "下一个新稿" not in ui.labels, "旧图册无新稿入口")
		_key(KEY_U)
		_check(ui.selected == 9, "旧图册仍可查待验收")
		_key(KEY_LEFT)
	old[10].featured = true
	old[43].featured = true
	ui.setup(old, {}, 8)
	for slot in [11, 44, 11]:
		_key(KEY_N)
		_check(ui.selected == slot - 1, "只访问带标志的格子")


func _review_all(entries: Array) -> void:
	# 从中间开始逐只验收，最后回到起点前一格。第一批也必须可达。
	var marks := {}
	var before := changes
	ui.setup(entries, marks, 17)
	_key(KEY_ENTER)
	for n in 50:
		var index := (17 + n) % 50
		_check(ui.selected == index and ui.detail and ui._status(index) == 0, "按编号验收第 %d 格" % (index + 1))
		if n % 2: _key(KEY_1)
		else: _click(ui._mark_box(2))
		_check(ui.selected == index and marks.size() == n + 1, "标记后留在原格")
		if n % 2: _click(ui.NEXT_PENDING)
		else: _key(KEY_U)
	_key(KEY_ESCAPE)
	await process_frame
	_check(ui.selected == 16 and changes - before == 50 and "全部已标记" in ui.labels, "总览显示逐只验收结束")
	_click(ui.NEXT_PENDING)
	_check(ui.selected == 16 and marks.size() == 50, "禁用状态不误点")


func _run() -> void:
	root.add_child(ui)
	ui.trial_requested.connect(func(i: int): trials.append(i))
	ui.changed.connect(func(): changes += 1)
	var live := "--live" in OS.get_cmdline_user_args()
	var art := "--art" in OS.get_cmdline_user_args()
	var entries := Showcase.entries() if live else _mock()
	if art and not live:
		var roster = load("res://art/duel/roster.gd")
		for entry in entries: entry.texture = roster.texture(entry.id)
	await process_frame
	await _browse(entries, live or art)
	await _pending(entries)
	await _legacy(entries)
	await _review_all(entries)
	_check(ui.layout_errors.is_empty(), "布局 " + str(ui.layout_errors.slice(0, 10)))
	ui.free()
	print("Wave-02 gallery live=%s art=%s: %d checks, %d failures" % [live, live or art, checks, failures])
	quit(1 if failures else 0)
