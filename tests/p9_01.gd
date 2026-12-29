extends SceneTree
## 0.2.2 培养与背包。测试用独立文件名，不会访问玩家旅行档。
const Journey := preload("res://core/journey.gd")
const Growth := preload("res://battle/growth.gd")
const Species := preload("res://battle/species.gd")
const Forms := preload("res://core/forms.gd")
const Party := preload("res://ui/party_view.gd")

var checks := 0
var errors := 0
var writes := 0
var swap := -1


# 记录实际绘制的字体和位置，headless 及发行版都能检查文字边界。
class Labels:
	var words := PackedStringArray()
	var bounds: Array[Rect2] = []
	var issue := ""

	func add(value: String, at: Vector2, px: int, font: Font) -> void:
		var size := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var r := Rect2((at-size/2).round(),size)
		if not Rect2(0,0,1280,720).encloses(r): issue = value+" 超出画面"
		for i in bounds.size():
			if bounds[i].intersects(r): issue = words[i]+" 与 "+value+" 重叠"
		words.append(value)
		bounds.append(r)


class GrowthPanel:
	extends "res://ui/growth_view.gd"
	var labels := Labels.new()

	func _draw() -> void:
		labels = Labels.new()
		super()

	func caption(value: String, center: Vector2, size_px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.add(value,center,size_px,face if face else heavy)
		super(value,center,size_px,color,face,stroke,outline)


class BagPanel:
	extends "res://ui/satchel.gd"
	var labels := Labels.new()

	func _draw() -> void:
		labels = Labels.new()
		super()

	func caption(value: String, center: Vector2, size_px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.add(value,center,size_px,face if face else heavy)
		super(value,center,size_px,color,face,stroke,outline)


func _initialize() -> void:
	seed(901)
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error("P9_01 " + message)


func _save(journey: Journey) -> void:
	writes += 1
	_check(journey.save(),"面板变更写入临时档")


func _show(panel: Control) -> void:
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _read(panel, label: String) -> String:
	panel.queue_redraw()
	await process_frame
	await process_frame
	_check(panel.labels.issue.is_empty() and not panel.labels.words.is_empty(),label+" "+panel.labels.issue)
	return " ".join(panel.labels.words)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event


func _click(box: Rect2) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.position = box.get_center()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	return event


func _unit(id: String, level: int, stage := 0) -> Dictionary:
	var u := Species.make(id)
	u.level = level
	u.stage = stage
	Growth.ensure(u)
	return u


func _training() -> void:
	var journey := Journey.new()
	journey.file_path = "user://p9-01-team-%d.json" % OS.get_process_id()
	var u := _unit("ember",5)
	u.hp = 32
	journey.party[0] = u
	journey.storage.append(_unit("ex07",6))
	var view := Party.new()
	_show(view)
	view.browse(journey)
	view.changed.connect(_save.bind(journey))
	view.handle_input(_key(KEY_I))
	var panel = view.detail
	_check(panel.training and Growth.free_points(u)==12,"打开详情保留旧档余点")
	view.handle_input(_key(KEY_4))
	view.handle_input(_key(KEY_ENTER))
	_check(u.points[3]==1 and writes==1,"手动分配特攻")
	var expected := u.duplicate(true)
	Growth.auto_spend(expected)
	view.handle_input(_key(KEY_A))
	_check(u.points==expected.points and u.points[3]>=1 and u.hp==32,"自动分配仅用余点，不治疗")
	_check(writes==2 and panel.tip.contains("11 点"),"自动分配触发一次保存")
	view.handle_input(_click(panel.AUTO))
	view.handle_input(_key(KEY_ENTER))
	_check(writes==2 and panel.tip.contains("暂无"),"无余点时不改存档")
	view.handle_input(_click(panel.REFUND))
	_check(Growth.free_points(u)==12 and u.hp==32 and writes==3,"鼠标免费洗点")
	view.handle_input(_key(KEY_R))
	_check(writes==3,"没有点可洗时不保存")
	var plus: Rect2 = panel._stat_box(0)
	plus.position.x = plus.end.x-70
	plus.size.x = 70
	view.handle_input(_click(plus))
	_check(u.points[0]==1 and writes==4,"鼠标手动加点")
	view.handle_input(_click(panel.AUTO))
	_check(Growth.free_points(u)==0 and writes==5,"鼠标分配全部余点")
	view.handle_input(_key(KEY_R))
	_check(Growth.free_points(u)==12 and writes==6,"键盘洗点")
	Growth.award(u,Growth.needed(5))
	_check(Growth.free_points(u)==12 and u.level==6,"升级只自动分配新增 3 点")
	view.handle_input(_key(KEY_A))
	view.handle_input(_key(KEY_TAB))
	view.handle_input(_click(panel._skill_box(5)))
	view.handle_input(_click(panel.EQUIP))
	_check(u.moves==[5,1,2,3] and writes==8,"防御是唯一 0 EP 技能时允许装备")
	view.handle_input(_key(KEY_3))
	view.handle_input(_click(panel._skill_box(6)))
	view.handle_input(_key(KEY_ENTER))
	_check(u.moves==[5,1,2,3] and writes==8,"拒绝移除最后一个 0 EP 技能")
	_check(panel.tip.contains("0 EP") and panel.tip.contains("防御") and not panel.tip.contains("攻击"),"配招拦截提示")
	view.handle_input(_key(KEY_A))
	_check(panel.slot==1 and writes==8,"配招页 A 仍切换槽位")
	view.handle_input(_key(KEY_ESCAPE))
	view.handle_input(_key(KEY_TAB))
	view.handle_input(_click(view.DETAILS))
	view.handle_input(_key(KEY_A))
	_check(view.box_mode and Growth.free_points(journey.storage[0])==0 and writes==9,"仓库详情可分配并保存")
	var reread := Journey.new()
	reread.restore(journey.file_path)
	_check(reread.loaded and reread.error.is_empty() and reread.party[0].moves==u.moves,"读回仅防御免费的配招")
	_check(reread.loaded and reread.party[0].points==u.points and reread.storage[0].points==journey.storage[0].points,"读回队伍及仓库分配")
	view.free()


func _bag() -> void:
	writes = 0
	var journey := Journey.new()
	journey.file_path = "user://p9-01-bag-%d.json" % OS.get_process_id()
	journey.party = [_unit("ember",7),_unit("tide",8),_unit("crag",17,1),_unit("ray",18,1),_unit("ex07",7),_unit("ex25",8)]
	var panel := BagPanel.new()
	panel.journey = journey
	_show(panel)
	panel.used.connect(_save.bind(journey))
	panel.handle(_key(KEY_3))
	var words := await _read(panel,"无潮晶")
	for name in ["灯塔寄居蟹首胜","隐藏宝箱","潮钟巨龟首胜","提前 2 级"]:
		_check(words.contains(name),"无库存显示 "+name)
	panel.handle(_click(panel._row(1)))
	_check(not panel.targeting and writes==0 and journey.party[1].stage==0,"无库存鼠标点击")
	panel.handle(_key(KEY_4))
	var before: Dictionary = journey.bag.duplicate()
	panel.handle(_key(KEY_ENTER))
	words = await _read(panel,"药品箱")
	_check(journey.bag.potion==before.potion+2 and journey.bag.revive==before.revive+1 and journey.bag.chest==before.chest-1,"普通箱只给原药品")
	_check(writes==1 and journey.bag.crystal==0 and words.contains("普通宝箱只含回血药") and not panel.note.contains("潮晶"),"普通箱无潮晶文案和奖励")
	journey.bag.crystal = 3
	panel.handle(_click(panel._cell(2)))
	words = await _read(panel,"三种进化条件")
	for i in 6:
		_check(panel._can(i)==(i%2==1),"可用伙伴 %d" % i)
	for level in [8,18]:
		# 两段家族和三段家族的首次进化都在 10 级。六行各自显示自己的条件。
		var pairs := 2 if level == 8 else 1
		_check(words.count("需达到 %d 级" % level) == pairs,"标出最低等级 %d" % level)
		_check(panel.labels.words.count("%d 级起可用" % level) == pairs,"达标行显示 %d 级起可用" % level)
		_check(panel.labels.words.count("%d 级自动进化" % (level+2)) == 2*pairs,"标出自然等级 %d" % (level+2))
	panel.handle(_click(panel.APPLY))
	_check(panel.targeting and panel.slot==1,"初选跳过未达等级")
	panel.handle(_key(KEY_UP))
	panel.handle(_key(KEY_ENTER))
	_check(panel.note.contains("8 级") and writes==1 and journey.bag.crystal==3,"键盘拦截不足 8 级")
	panel.handle(_key(KEY_ESCAPE))
	for i in [2,4]:
		panel.handle(_click(panel._row(i)))
		_check(panel.note.contains("还差 1 级") and journey.bag.crystal==3 and writes==1,"鼠标拦截不足等级 %d" % i)
	panel.handle(_click(panel._row(1)))
	_check(journey.party[1].stage==1 and journey.party[1].level==8 and journey.bag.crystal==2 and writes==2,"8 级用一块到中形")
	panel.handle(_click(panel._row(1)))
	_check(panel.note.contains("18 级") and journey.bag.crystal==2,"不能连续跳两段")
	panel.handle(_key(KEY_ESCAPE))
	panel.handle(_key(KEY_ENTER))
	panel.handle(_key(KEY_ENTER))
	_check(journey.party[3].stage==2 and journey.bag.crystal==1 and writes==3,"18 级进终形")
	panel.handle(_click(panel._row(3)))
	_check(panel.note.contains("终形") and journey.bag.crystal==1 and writes==3,"终形不可再用")
	await _read(panel,"终形不可用")
	panel.handle(_click(panel._row(5)))
	words = await _read(panel,"最后一块回执")
	_check(journey.party[5].stage==1 and journey.bag.crystal==0 and writes==4,"两段家族 8 级进化")
	_check(words.contains("进化成") and words.contains("潮钟巨龟首胜") and journey.evolutions.size()==3,"保留回执、来源与演出")
	var reread := Journey.new()
	reread.restore(journey.file_path)
	_check(reread.loaded and reread.error.is_empty() and reread.party[5].stage==1 and reread.bag.crystal==0,"读回进化与扣减")
	journey.bag.crystal = 1
	journey.party = [_unit("ember",20,2),_unit("ex25",10,1)]
	panel.handle(_key(KEY_ENTER))
	_check(not panel.targeting and panel.note.contains("终形") and writes==4,"全队终形")
	journey.party[0] = _unit("ember",7)
	panel.handle(_key(KEY_ENTER))
	_check(not panel.targeting and panel.note.contains("8 级") and writes==4,"混合低等级和终形")
	words = await _read(panel,"全队暂时不能进化")
	_check(words.contains("暂无符合条件的伙伴") and not words.contains("确认使用"),"无对象时隐藏确认操作")
	journey.party[0].hp = 20
	panel.handle(_key(KEY_1))
	panel.handle(_click(panel._row(0)))
	_check(journey.party[0].hp==70 and writes==5,"回血药直用")
	journey.party[1].hp = 0
	panel.handle(_key(KEY_2))
	panel.handle(_key(KEY_ENTER))
	panel.handle(_click(panel.APPLY))
	_check(journey.party[1].hp>0 and writes==6,"复活药确认")
	for item in panel.ITEMS: journey.bag[item] = Journey.MAX_COUNT
	words = await _read(panel,"大库存")
	_check(words.count(str(Journey.MAX_COUNT))==4,"大库存数量完整显示")
	panel.free()


func _layouts() -> void:
	var panel := GrowthPanel.new()
	_show(panel)
	panel.show_unit(_unit("ember",1))
	panel.handle(_key(KEY_A))
	_check(panel.tip.contains("暂无") and panel.unit.points.max()==0,"初始无点时按 A")
	await _read(panel,"无余点反馈")
	panel.handle(_key(KEY_TAB))
	panel.handle(_click(panel._skill_box(Growth.SIGNATURE_INDEX)))
	panel.handle(_key(KEY_ENTER))
	_check(panel.tip.contains("解锁") and panel.unit.moves==Growth.DEFAULT_MOVES,"专属技仍有等级限制")
	await _read(panel,"未解锁提示")
	_check(Growth.MAX_LEVEL==40 and Growth.SKILL_COUNT==10 and Growth.ADVANCED_INDEX==9,"等级上限和高阶招序号")
	panel.handle(_click(panel._skill_box(9)))
	panel.handle(_key(KEY_ENTER))
	_check(panel.tip.contains("Lv.25") and panel.unit.moves==Growth.DEFAULT_MOVES,"高阶招未达等级时不能替换招式")
	await _read(panel,"高阶招未解锁")
	_check(Species.WILD.size()==120 and Species.WILD.has("ember") and Species.WILD.has("tide"),"两只借用伙伴也有野生同族")
	for id in Species.WILD:
		var u := _unit(id,5)
		Growth.auto_spend(u)
		panel.show_unit(u)
		panel.handle(_click(panel.STATS))
		var stats := await _read(panel,id+" 属性")
		var role := Growth.role_name(u)
		_check(not role.is_empty() and stats.contains(role) and stats.contains("自动分配 3 点") and stats.contains("已分配"),id+" 定位与加点")
		_check(panel.labels.words.has("%d 点" % u.points.max()),id+" 最高分配数")
		if id in ["sun15","sun19"]:
			_check(stats.contains("列传觉醒 → "+Forms.title(id,1)),id+" 列传觉醒")
		elif id in ["sun16","sun18"]:
			_check(stats.contains("最终形态"),id+" 单形态")
		else:
			_check(stats.contains("%d 级起可用潮晶" % Forms.crystal_level(id,0)),id+" 培养页进化门槛")
		panel.handle(_click(panel.MOVES))
		panel.handle(_click(panel._skill_box(Growth.SIGNATURE_INDEX)))
		var moves := await _read(panel,id+" 配招")
		_check(moves.contains(panel.FREE_RULE) and moves.contains(panel.skills[Growth.SIGNATURE_INDEX].info),id+" 专属技和配招提示同屏")
		_check(panel.skills.size()==10 and panel.skills[9].advanced and panel.skills[9].level==25
				and moves.contains(panel.skills[9].name),id+" 第十招显示本系高阶技能")
		var last := _unit(id,Growth.MAX_LEVEL,Forms.count_for(id)-1)
		last.points[0] = Growth.free_points(last)
		last["trait"] = {"name":"省力"}
		panel.show_unit(last)
		panel.handle(_key(KEY_TAB))
		var final_text := await _read(panel,id+" 满级终形")
		_check(final_text.contains("最终形态") and not final_text.contains("潮晶") and final_text.contains("117 点"),id+" 满级手动分配")
	panel.free()


func _battle() -> void:
	var view := Party.new()
	_show(view)
	var team := [_unit("crag",10,1),_unit("oat",11,1)]
	for unit in team: unit.ep = 2
	view.switch_in(team,0)
	view.chosen.connect(func(i: int): swap = i)
	view.handle_input(_key(KEY_I))
	view.handle_input(_key(KEY_A))
	view.handle_input(_key(KEY_2))
	_check(view.detail==null and swap==1 and Growth.free_points(team[1])==30,"战斗中禁止培养，换人仍可用")
	view.free()


func _run() -> void:
	_training()
	await _bag()
	await _layouts()
	_battle()
	print("P9_01 checks=%d errors=%d" % [checks,errors])
	quit(int(errors>0))
