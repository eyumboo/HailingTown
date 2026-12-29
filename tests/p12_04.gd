extends SceneTree
## 只使用本进程创建的独立档案，不通过主菜单读写任何旅行档。
const Journey := preload("res://core/journey.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Duel := preload("res://battle/duel.gd")
const Adoption := preload("res://core/adoption.gd")
const Jobs := preload("res://core/commissions.gd")
const READY := {"adopt_start":true, "adopt_ember":true, "adopt_tide":true}
const BOTH := {"ember":true, "tide":true}
const FILES := ["", ".tmp", ".bak", ".p11.bak"]
var path := "user://p12-04-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var checks := 0
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(1204)
	for suffix in FILES:
		if FileAccess.file_exists(path+suffix):
			quit(2)
			return
	for test: Callable in [_adopt, _wild, _complete, _legacy, _damaged, _panels]:
		if await test.call() != true:
			errors += 1
			printerr("未执行完 ",test.get_method())
		for suffix in FILES:
			if FileAccess.file_exists(path+suffix):
				_check(DirAccess.remove_absolute(path+suffix) == OK, "清理本次测试 "+suffix)
	print("P12_04 checks=%d errors=%d" % [checks,errors])
	quit(0 if errors == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _read() -> Journey:
	var j := Journey.new()
	j.restore(path)
	return j


func _write(text: String, suffix := "") -> void:
	var file := FileAccess.open(path+suffix,FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _adopt() -> bool:
	var j := _read()
	var ember: Dictionary = j.party[0]
	var tide: Dictionary = j.party[1]
	_check(Journey.VERSION == 17 and ember.id == "ember" and tide.id == "tide" and ember.loan and tide.loan,
			"开局原始个体为借用")
	_check(j.seen == BOTH and j.collection().is_empty() and not j.adopt_pair(),"只记已见，不能跳过委托")
	for key in READY:
		j.marks = READY.duplicate()
		j.marks.erase(key)
		_check(not j.adopt_pair() and ember.loan and tide.loan and not j.marks.has("adopted"), "缺少 "+key)
		for bad in [false,1,"true",null]:
			j.marks[key] = bad
			_check(not j.adopt_pair() and ember.loan and tide.loan and not j.marks.has("adopted"), "无效 "+key)
	j.marks = READY.duplicate()
	j.marks.adopted = true
	_check(not j.adopt_pair() and ember.loan and tide.loan,"已签字不得再次办理")
	j.marks.erase("adopted")
	tide.loan = false
	_check(not j.adopt_pair() and ember.loan and not j.marks.has("adopted"),"正式同族不能替代借用对象")
	tide.loan = true
	j.storage.append(ember.duplicate(true))
	_check(not j.adopt_pair() and ember.loan and tide.loan and not j.marks.has("adopted"),"拒绝重复借用个体")
	j.storage.clear()
	_check(j.grant(12,"fang") and j.wear(ember,"fang") and j.deposit(0),"穿戴后存入仓库")
	Growth.award(ember,486) # 从 1 级成长到 10 级，触发一次自然进化。
	Growth.refund(ember)
	Growth.spend(ember,4)
	ember.favorite = true
	ember.nickname = "跟着潮声去旅行"
	ember.moves.assign([5,1,2,8])
	ember.hp = 0
	tide.hp = 29
	j.marks.paid_dress = true
	j.tracked = "adopt"
	_check(j.save() and ember.stage == 1 and j.storage[0].loan,"进化后保留借用记录")
	var text := FileAccess.get_file_as_string(path)
	var old_ember := ember.duplicate(true)
	var old_tide := tide.duplicate(true)
	var old_marks := j.marks.duplicate()
	var old_bag := j.bag.duplicate()
	_check(j.adopt_pair() and is_same(j.storage[0],ember) and is_same(j.party[0],tide),"队伍与仓库原位转正")
	old_ember.loan = false
	old_tide.loan = false
	old_marks.adopted = true
	_check(old_ember == ember and old_tide == tide and j.marks == old_marks and j.tracked == "adopt",
			"成长、HP、配招、装备、昵称、收藏和追踪原样保留")
	_check(j.seen == BOTH and j.collection() == BOTH and j.coins == 132 and j.bag == old_bag
			and j.gear_bag.is_empty() and not j.adopt_pair(),"两族入册且无额外奖励")
	_check(FileAccess.get_file_as_string(path) == text and not _read().marks.has("adopted"),"调用方负责保存")
	_check(j.save(),"保存收养结果")
	var restored := _read()
	_check(restored.loaded and restored.error == "" and restored.marks == old_marks
			and restored.party == j.party and restored.storage == j.storage
			and restored.collection() == BOTH and not restored.adopt_pair(),"重读完整保留且不可重领")
	return true


func _capture(j: Journey, id: String) -> Dictionary:
	var duel := Duel.new()
	duel.start_wild(j.party,id,6)
	var state := duel.snapshot()
	state.outcome = "caught"
	state.teams[1][0].loan = true # 不信任战斗快照里的来源标记。
	var full := j.party.size() == Journey.LIMIT
	var size_before := j.party.size()+j.storage.size()
	var message := j.finish(state)
	var unit: Dictionary = j.storage.back() if full else j.party.back()
	_check(message.contains("仓库" if full else "加入队伍") and j.party.size()+j.storage.size() == size_before+1
			and unit.id == id and unit.get("loan") is bool and not unit.loan and j.collection().has(id),
			"野生个体正式入册 "+id)
	return unit


func _wild() -> bool:
	var j := _read()
	j.party[0].nickname = "原来的炭团獾"
	j.party[1].nickname = "原来的浪花獭"
	var wild := _capture(j,"ember")
	_check(j.collection() == {"ember":true} and j.lead(2) and is_same(j.party[0],wild)
			and is_same(Adoption.partner(j,"ember"),j.party[1]),"同族先于原伙伴，仍按个体识别")
	for id in ["reed","oat","ex18"]: _capture(j,id)
	var caught_tide := _capture(j,"tide")
	_check(j.storage.size() == 1 and is_same(j.storage[0],caught_tide)
			and j.exchange_units(2,0) and j.deposit(1),"满队捕获、交换并把两只原伙伴存入仓库")
	_check(not Adoption.traveling(j,"ember") and not Adoption.traveling(j,"tide")
			and j.collection().size() == 5 and j.collection().has_all(BOTH.keys()),"野生同族在队不登记借用足迹")
	_capture(j,"ember")
	j.marks.adopt_start = true
	j.marks.adopt_tide = true
	_check(j.save() and j.collection().size() == 5,"重复捕获不重复统计")
	var restored := _read()
	_check(restored.loaded and restored.error == "" and restored.party == j.party and restored.storage == j.storage
			and restored.party.all(func(u): return not u.loan) and restored.storage.all(func(u): return u.loan),
			"读回不根据槽位、同族或名字重新推断")
	_check(not restored.adopt_pair() and restored.marks == j.marks,"分段委托进度")
	var originals := restored.storage.duplicate()
	var owned := restored.party.duplicate(true)
	restored.marks.adopt_ember = true
	_check(restored.adopt_pair() and restored.party == owned and not originals[0].loan and not originals[1].loan
			and is_same(originals[0],restored.storage[0]) and is_same(originals[1],restored.storage[1]),
			"两只均在仓库时也只收养原伙伴")
	_capture(restored,"tide")
	_check(restored.save() and _read().collection() == j.collection() and _read().storage == restored.storage,
			"收养后再捕获与重读")
	return true


func _complete() -> bool:
	var j := _read()
	for id in Species.WILD.slice(0,58):
		if not BOTH.has(id): _capture(j,id)
	_check(j.collection().size() == 56 and j.seen.size() == 58 and j.save(),"收养前 56 族获得、58 族已见")
	var restored := _read()
	Jobs.sync_rewards(restored)
	var before := restored.coins
	_check(restored.marks.has("catalog_45") and not restored.marks.has("catalog_58"),"仅见过不领取全收集奖励")
	restored.marks.merge(READY)
	_check(restored.adopt_pair() and restored.collection().size() == 58 and restored.save(),"收养补齐 58 族")
	var all_units := _read()
	_check(all_units.loaded and all_units.error == "" and all_units.collection().has_all(Species.WILD.slice(0,58))
			and all_units.party == restored.party and all_units.storage == restored.storage,"全图鉴重读保留个体")
	_check(all_units.coins == before and Jobs.sync_rewards(all_units) != ""
			and all_units.coins == before+Jobs.MILESTONES[58] and all_units.save()
			and Jobs.sync_rewards(_read()) == "","总控按收养结果发58 族奖励且不重复")
	for limit in [68,88,100,120]:
		var prior := all_units.coins
		for id in Species.WILD.slice(all_units.collection().size(),limit):
			if id in preload("res://core/habitats.gd").TALES:
				var legends=preload("res://core/legends.gd")
				all_units.travel_to(legends.row(all_units,id).zone)
				_check(not legends.resolve(all_units,id,id).is_empty() and legends.joined(all_units,id),id+" 列传结伴")
			else: _capture(all_units,id)
		_check(all_units.collection().size()==limit and all_units.seen.size()==limit,"补齐 %d 族"%limit)
		_check(Jobs.sync_rewards(all_units)!="" and all_units.coins==prior+Jobs.MILESTONES[limit]
				and Jobs.sync_rewards(all_units)=="" and all_units.save(),"%d 族奖励仅领一次"%limit)
	all_units = _read()
	_check(all_units.loaded and all_units.collection().has_all(Species.WILD) and Jobs.sync_rewards(all_units)=="","全图鉴重读不重复发奖")
	var panel := PartyPanel.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.browse(all_units)
	for group in [all_units.party, all_units.storage]:
		panel._tab(is_same(group,all_units.storage))
		for i in group.size():
			panel._select(i)
			var words := await _labels(panel,false,"正式成员 "+group[i].id)
			_check(panel.words.labels.has(Species.DATA[group[i].id][0]) and words.contains(group[i].name),
					"队员初形与当前形态 "+group[i].id)
	panel.free()
	return true


func _legacy() -> bool:
	var j := _read()
	j.party.append(Species.make("reed"))
	_check(j.deposit(1) and j.deposit(0) and j.save(),"旧档样例，开局两只均在仓库且逆序")
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	old.version = 7
	old.seen.clear()
	old.erase("presets")
	old.erase("positions")
	for zone in Journey.ISLAND_ZONES+Journey.RIDGE_ZONES+Journey.BAY_ZONES+Journey.SKY_ZONES+Journey.AMBER_ZONES: old.cooldowns.erase(zone)
	for unit in old.party+old.storage: unit.erase("loan")
	_check(old.cooldowns.size()==5 and old.bag.size()==4,"V7 原档仅五区和四种道具")
	var backup := JSON.stringify(old)
	_write(backup,".bak")
	_write("{")
	var restored := _read()
	_check(restored.loaded and restored.error.contains("备用") and not restored.party[0].loan
			and restored.storage[0].id == "tide" and restored.storage[0].loan and restored.storage[1].loan
			and restored.seen.has_all(["reed","ember","tide"]) and restored.collection() == {"reed":true},
			"V7 备用档按物种恢复，补记已见")
	_check(restored.save() and FileAccess.get_file_as_string(path+".p11.bak") == backup,"健康 V7 备用档留存原件")
	_check(restored.positions=={"town":restored.feet} and restored.presets==[[],[],[]],"V7 迁移只补已知位置和空预设")
	old.hero = "c2"
	old.storage.append(old.storage[0].duplicate(true))
	_write(JSON.stringify(old))
	restored = _read()
	_check(restored.loaded and restored.hero == "c2" and restored.storage[0].loan and not restored.storage[2].loan
			and restored.collection().has("tide"),"旧档异常同族每族只认第一只")
	_check(restored.save() and _read().storage == restored.storage and FileAccess.get_file_as_string(path+".p11.bak") == backup,
			"重复迁移不覆盖第一份原件")
	return true


func _damaged() -> bool:
	var j := _read()
	_capture(j,"reed")
	j.deposit(1)
	_check(j.save(),"V14 健康样本")
	var healthy := FileAccess.get_file_as_string(path)
	_write(healthy,".bak")
	for fault in ["missing","type","duplicate","foreign","signed","version"]:
		var data: Dictionary = JSON.parse_string(healthy)
		match fault:
			"missing": data.party[0].erase("loan")
			"type": data.storage[0].loan = 1
			"duplicate": data.storage.append(data.party[0].duplicate(true))
			"foreign": data.party[1].loan = true
			"signed": data.marks.adopted = true
			"version": data.version = Journey.VERSION + 1
		_write(JSON.stringify(data))
		var restored := _read()
		_check(restored.loaded and restored.error.contains("备用") and restored.party == j.party
				and restored.storage == j.storage and restored.marks.is_empty(),"拒绝损坏身份并回退 "+fault)
	_write(healthy)
	j.storage[0].loan = "true"
	j.coins += 1
	_check(not j.save() and FileAccess.get_file_as_string(path) == healthy,"错误标记无法覆盖健康主档")
	_write("{")
	_write("{}",".bak")
	var broken := _read()
	_check(not broken.loaded and not broken.save() and FileAccess.get_file_as_string(path) == "{"
			and FileAccess.get_file_as_string(path+".bak") == "{}","主备均损坏时保持原件")
	return true


class Words:
	var labels := PackedStringArray()
	var bounds: Array[Rect2] = []
	var issue := ""

	func add(text: String, font: Font, at: Vector2, px: int) -> void:
		var dim := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var box := Rect2((at-dim/2).round(),dim)
		if not Rect2(0,0,1280,720).encloses(box): issue = "越界 "+text
		for i in bounds.size():
			if box.intersects(bounds[i]): issue = labels[i]+" 重叠 "+text
		labels.append(text)
		bounds.append(box)


class PartyPanel:
	extends "res://ui/party_view.gd"
	var words: Words
	func _draw() -> void:
		words = Words.new()
		super()
	func caption(text: String, at: Vector2, px: int, ink: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		words.add(text,face if face else heavy,at,px)
		super(text,at,px,ink,face,stroke,outline)


class GrowthPanel:
	extends "res://ui/growth_view.gd"
	var words: Words
	func _draw() -> void:
		words = Words.new()
		super()
	func caption(text: String, at: Vector2, px: int, ink: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		words.add(text,face if face else heavy,at,px)
		super(text,at,px,ink,face,stroke,outline)


func _labels(panel, loan: bool, label: String) -> String:
	await process_frame
	await process_frame
	var words: String = " ".join(panel.words.labels)
	_check(not words.is_empty() and panel.words.issue == "", label+" 布局 "+panel.words.issue)
	var entry := "喷泉北侧研究所 找研究员按 A" if panel is PartyPanel else "到精灵研究所查看收养委托"
	_check(words.contains("借用伙伴") == loan and words.contains("正式伙伴") != loan
			and words.contains("研究所") == loan and words.contains(entry) == loan
			and words.contains("收养委托") == loan, label+" 身份及研究所入口")
	return words


func _key(panel, code: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	panel.handle_input(event)


func _panels() -> bool:
	var j := _read()
	var ember: Dictionary = j.party[0]
	Growth.award(ember,486) # 从 1 级成长到 10 级，触发一次自然进化。
	ember.nickname = "落日海风里的星光"
	ember.favorite = true
	var wild := _capture(j,"ember")
	var party := PartyPanel.new()
	root.add_child(party)
	party.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	party.browse(j)
	var words := await _labels(party,true,"出战队伍")
	_check(words.contains(ember.nickname) and words.contains(ember.name) and words.contains("· 借用")
			and words.contains("已收集  1 / 120"),"队员昵称、进化名与获得数")
	_key(party,KEY_3)
	words = await _labels(party,false,"同族野生")
	_check(words.contains("炭团獾") and words.contains(wild.name),"队员列表显示初形，详情保留当前形态")
	_key(party,KEY_1)
	_key(party,KEY_X)
	_key(party,KEY_TAB)
	words = await _labels(party,true,"仓库网格")
	_check(party.box_mode and party.words.labels.has("借用") and words.contains("火 · 中形")
			and words.contains(ember.nickname),"仓库标记随原伙伴移动，保留属性和进化阶段")
	var panel := GrowthPanel.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.show_unit(ember)
	await _labels(panel,true,"借用培养")
	panel._choose_tab(false)
	await _labels(panel,true,"借用招式")
	panel.show_unit(wild)
	await _labels(panel,false,"野生招式")
	j.marks = READY.duplicate()
	_check(j.adopt_pair(),"界面样例办理收养")
	panel._choose_tab(true)
	panel.show_unit(ember)
	await _labels(panel,false,"收养后培养")
	panel.free()
	party.queue_redraw()
	words = await _labels(party,false,"收养后仓库")
	_check(not words.contains("借用") and words.contains("已收集  2 / 120"),"正式收养后刷新仓库与获得计数")
	party.free()
	return true
