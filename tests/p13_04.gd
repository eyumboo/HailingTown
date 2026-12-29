extends SceneTree
## 海铃杯队伍管理与 V1–V9 升级至 V14。只使用本次生成的路径。
const Journey := preload("res://core/journey.gd")
const Collection := preload("res://core/collection.gd")
const Relay := preload("res://battle/relay.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Party := preload("res://ui/party_view.gd")
const FILES := ["", ".tmp", ".bak", ".p3.bak", ".p4.bak", ".p5.bak", ".p6.bak", ".p9.bak", ".p10.bak", ".p11.bak", ".p12.bak", ".p13.bak"]
var path := "user://p13-04-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var checks := 0
var errors := 0
var writes := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(1304)
	for suffix in FILES:
		if FileAccess.file_exists(path+suffix):
			quit(2)
			return
	for test: Callable in [_lineups,_rotate,_filters,_versions,_recover,_buttons,_dialog,_layout]:
		if await test.call() != true:
			errors += 1
			printerr("未执行完 ",test.get_method())
		for suffix in FILES:
			if FileAccess.file_exists(path+suffix):
				_check(DirAccess.remove_absolute(path+suffix) == OK,"清理本次测试 "+suffix)
	print("P13_04 checks=%d errors=%d" % [checks,errors])
	quit(0 if errors == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _read() -> Journey:
	var trip := Journey.new()
	trip.restore(path)
	return trip


func _write(text: String, suffix := "") -> void:
	var file := FileAccess.open(path+suffix,FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _member(id: String, level := 1) -> Dictionary:
	var unit := Species.make(id)
	unit.level = level
	unit.loan = false
	Growth.ensure(unit)
	return unit


func _lineups() -> bool:
	var j := _read()
	var team := j.party
	var box := j.storage
	var ember: Dictionary = team[0]
	var tide: Dictionary = team[1]
	_check(j.presets == [[],[],[]] and Journey.VERSION == 17 and not j.apply_preset(0),"新档三个空槽")
	for i in [-1,3,99]:
		_check(not j.save_preset(i) and not j.apply_preset(i),"槽位越界 "+str(i))
	_check(j.save_preset(0) and j.deposit(0) and j.save_preset(1),"保存后换仓不改原顺序")
	j.marks = {"adopt_start":true,"adopt_ember":true,"adopt_tide":true}
	_check(j.adopt_pair() and not j.presets[0][0].loan and not j.presets[1][0].loan,"收养同步所有阵容")
	tide.nickname = "海风"
	tide.favorite = true
	ember.relay = Relay.pool("ember").back()
	Growth.award(ember,486) # 10 级初次进化。
	j.collect_evolutions()
	ember.moves.assign([5,1,2,8])
	ember.hp = 7
	_check(j.grant(9,"plate") and j.wear(ember,"plate") and ember.stage == 1,"仓库成长、接力、换装")
	var before := ember.duplicate(true)
	_check(j.apply_preset(0) and is_same(team,j.party) and is_same(box,j.storage)
			and is_same(team[0],ember) and team[0] == before and box.is_empty(),"应用更新原数组，保留进化和当前配装")
	_check(j.apply_preset(1) and is_same(team[0],tide) and team[0].favorite and team[0].nickname == "海风"
			and is_same(box[0],ember),"交叉预设保留收藏与昵称")
	var twin := ember.duplicate(true)
	box.append(twin)
	_check(j.withdraw(1) and j.save_preset(2) and j.apply_preset(0) and is_same(box[0],twin)
			and is_same(team[0],ember),"数值完全一致的不同个体仍可区分")
	_check(not FileAccess.file_exists(path) and j.save(),"仅调用方触发写入")
	var copy := _read()
	_check(copy.loaded and copy.error == "" and copy.party == team and copy.storage == box
			and is_same(copy.presets[2][1],copy.storage[0]) and is_same(copy.presets[0][0],copy.party[0]),
			"跨存读档重建同值成员引用")
	tide.hp = 0
	_check(not j.apply_preset(1) and team.size() == 2 and is_same(team[0],ember) and is_same(box[0],twin),
			"全倒下拒绝应用，队伍和仓库不变")
	_check(j.apply_preset(2) and is_same(team[0],twin) and is_same(team[1],tide) and tide.hp == 0
			and j.bag == Journey.START_BAG and j.coins == 129,"首发倒下仅顺延，未治疗未扣道具")
	_check(j.save_preset(1) and is_same(j.presets[1][0],twin) and is_same(j.presets[2][0],tide),"覆盖只影响所选槽")
	var original := FileAccess.get_file_as_string(path)
	box[0] = ember.duplicate(true)
	_check(not j.apply_preset(0) and not j.save() and FileAccess.get_file_as_string(path) == original,
			"不拿同值副本填补缺员，不破坏健康存档")
	box[0] = ember
	j.presets[0] = [ember,ember]
	_check(not j.apply_preset(0) and not j.save() and is_same(team[0],twin),"拒绝重复引用")
	return true


func _rotate() -> bool:
	var j := _read()
	for id in ["crag","ex08","ex22","reed","ex03","ex05","ex12","oat","tide","ex31"]:
		j.storage.append(_member(id))
	_check(j.save_preset(0),"两人阵容")
	for i in 4: j.withdraw(0)
	_check(j.save_preset(1) and j.party.size() == 6,"六人阵容")
	for i in 6: j.exchange_units(i,i)
	_check(j.save_preset(2),"另六人阵容")
	var roster := j.party+j.storage
	var expected := roster.duplicate(true)
	for i in 24:
		j.exchange_units(0,j.storage.size()-1)
		j.lead(j.party.size()-1)
		var slot := i%3
		var lineup: Array = j.presets[slot]
		_check(j.apply_preset(slot) and j.party.size() == lineup.size()
				and j.party.size()+j.storage.size() == roster.size(),"反复交换后应用 "+str(i))
		var actual := j.party+j.storage
		var same := true
		for member in roster:
			if actual.filter(func(u): return is_same(u,member)).size() != 1: same = false
		for n in lineup.size():
			if not is_same(lineup[n],j.party[n]): same = false
		_check(same and roster == expected,"成员不增不减、顺序和数据完整 "+str(i))
	_check(j.save() and _read().presets == j.presets,"重复轮换后存读")
	return true


func _filters() -> bool:
	var j := _read()
	for id in Species.WILD:
		var u := _member(id,10)
		Growth.equip(u,3,8)
		j.storage.append(u)
		var keys := Relay.pool(id)
		_check(Relay.selected(u) == keys[0] and not u.has("relay") and keys.size() in [2,3,4],id+" 默认接力")
		for key in keys:
			u.relay = key
			var row: Dictionary = j._pack([u])[0]
			_check(j._unpack_unit(row,9) == u,id+" 可选接力 "+key)
		var filter := Collection.new()
		var effect: String = Growth.skills(u)[1].tactic
		filter.filters = {"role":Growth.role_name(u), "talent":u.talent.name, "trait":u["trait"].name,
				"effect":effect, "relay":keys.back()}
		_check(filter.matches(u) and "专属招式" in Collection.effects(u),id+" 定位、天赋、词条、战术与接力交集")
		Growth.equip(u,1,4)
		_check(not filter.matches(u),id+" 卸下技能不再匹配")
		Growth.equip(u,1,1)
		u.relay = keys[0]
		_check(not filter.matches(u),id+" 改接力后移出结果")
		u.relay = keys.back()
	_check(j.save() and _read().storage == j.storage,"120 族接力和主动配招互不干扰")
	var tide: Dictionary = j.storage[Species.WILD.find("tide")]
	var second := tide.duplicate(true)
	Growth.equip(second,3,3)
	var first := tide.duplicate(true)
	first.favorite = true
	var list := [second,tide,first]
	var before := list.duplicate(true)
	var c := Collection.new()
	c.filters = {"effect":"回复生命","element":"水","level":10,"stage":1,"id":"tide"}
	_check(c.slots(list) == [1,2],"已装备专属的条件效果可以筛选")
	c.favorites = true
	_check(c.slots(list) == [2] and list == before,"叠加收藏且不修改个体或仓库顺序")
	c.reset()
	_check(c.slots(list) == [0,1,2],"一键重置")
	return true


func _versions() -> bool:
	# 随版本逐步加入该代才有的字段。两位借用伙伴分别在队伍与仓库。
	var data := {"hero":"c2","meadow":true,"wide":false,"x":211,"y":142,"cooldowns":{"ray":6.5},
			"party":[["tide",37]],"storage":[["ember",8]]}
	var backups := [3,4,5,6,9,10,11,12,13]
	for version in range(1,10):
		data.version = version
		match version:
			2:
				data.boss_won = true
				var member := {"id":"tide","hp":37,"level":4,"xp":6,"iv":[0,1,2,3,2,1],
						"points":[1,1,1,1,1,1],"trait":"强力","moves":[2,1,3,5]}
				data.party = [member]
				data.storage = [member.merged({"id":"ember","hp":8},true)]
			3:
				data.zone = "meadow"
				data.cooldowns = {"town":{},"meadow":{"ray":6.5},"shore":{},"forest":{}}
				data.trainer_won = true
				data.seen = {"reed":true}
			4:
				data.party[0].stage = 1
				data.storage[0].stage = 0
				data.cooldowns.vault = {}
				data.vault = Journey.INITIAL_VAULT.duplicate()
				data.bag = {"potion":7,"revive":3,"chest":2,"crystal":4}
			6:
				data.records = Journey.EMPTY_RECORDS.duplicate()
				data.records.shore = 6
				data.party[0].favorite = true
				data.storage[0].nickname = "山铃"
			7:
				data.coins = 655
				data.gear_bag = {"plate":2}
				data.marks = {"job_mail":true}
				data.tracked = "mail"
				data.party[0].gear = "fang"
			8:
				data.party[0].loan = true
				data.storage[0].loan = true
			9:
				data.presets = [[],[],[1,0]]
				data.storage[0].relay = Relay.pool("ember")[1]
				data.marks.cup_win_11 = true
		var label := "V%d " % version
		var old := JSON.stringify(data)
		_write(old)
		var j := _read()
		_check(j.loaded and j.error == "" and j.cooldowns.ray == 6.5 and j.hero == "c2"
				and j.party[0].loan and j.storage[0].loan and j.collection().is_empty(),label+" 主档、位置与借用")
		if version < 9:
			_check(j.presets == [[],[],[]] and not j.party[0].has("relay") and not j.storage[0].has("relay")
					and Relay.selected(j.party[0]) == Relay.pool("tide")[0],label+" 预设和接力默认值")
		else:
			_check(data.cooldowns.size()==5 and not data.has("positions") and j.marks.cup_win_11
					and j.storage[0].relay==data.storage[0].relay and is_same(j.presets[2][0],j.storage[0])
					and is_same(j.presets[2][1],j.party[0]),"V9 原五区、杯赛、跨仓预设和接力")
		_check(j.bag.crystal == (6 if version == 4 else (4 if version > 4 else 0))
				and j.bag.potion == (7 if version >= 4 else 3),label+" 背包按原代规则升级")
		if version >= 6:
			_check(j.party[0].favorite and j.storage[0].nickname == "山铃" and j.records.shore == 6,label+" V6 数据")
		if version >= 7:
			_check(j.party[0].gear == "fang" and j.coins == 655 and j.gear_bag.plate == 2
					and j.marks.job_mail and j.tracked == "mail",label+" V7 数据")
		j.marks.merge({"adopt_start":true,"adopt_ember":true,"adopt_tide":true})
		j.storage[0].relay = Relay.pool("ember")[1]
		_check(j.save_preset(0) and j.exchange_units(0,0) and j.save_preset(1) and j.adopt_pair() and j.save(),
				label+" 换仓、预设、收养及写入")
		var archive := path+".p%d.bak" % backups[version-1]
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		_check(saved.version == Journey.VERSION and FileAccess.get_file_as_string(archive) == old,label+" 升级版本与原件")
		_check(saved.positions=={"meadow":[211.0,142.0]} and saved.cooldowns.has_all(Journey.ZONES)
				and saved.bag.size()==4,label+" 迁移后保留旧位置和原四键背包")
		for area in Journey.ISLAND_ZONES+Journey.RIDGE_ZONES+Journey.BAY_ZONES+Journey.SKY_ZONES+Journey.AMBER_ZONES:
			_check(saved.cooldowns[area]=={},label+" 新分区无旧计时 "+area)
		var copy := _read()
		_check(copy.loaded and copy.error == "" and copy.apply_preset(0) and copy.party[0].id == "tide"
				and copy.party[0].hp == 37 and copy.storage[0].hp == 8 and copy.storage[0].relay == Relay.pool("ember")[1]
				and copy.collection().size() == 2 and not copy.adopt_pair() and copy.bag == j.bag,
				label+" 读回后再换阵，不治疗、不重发")
		if version==9:
			_check(copy.apply_preset(2) and copy.party[0].id=="ember" and copy.party[1].id=="tide"
					and copy.party[0].relay==data.storage[0].relay and copy.marks.cup_win_11,
					"V9 第三预设跨仓、收养、换阵和重启后仍指向原个体")
	return true


func _recover() -> bool:
	var j := _read()
	j.storage.append(_member("ray"))
	j.storage[0].relay = Relay.pool("ray")[1]
	j.marks.cup_win_11 = true
	j.bag.revive = 9007199254740993
	_check(j.save_preset(0) and j.save(),"健康 V14")
	var good := FileAccess.get_file_as_string(path)
	_write(good,".bak")
	for bad in [null, [], [[],[]], [[],[],[],[]], [[],{},[]], [[0,0],[],[]], [[3],[],[]],
			[[-1],[],[]], [[1.5],[],[]], [["0"],[],[]], [[true],[],[]], [[0,1,2,3,4,5,6],[],[]]]:
		var data: Dictionary = JSON.parse_string(good)
		data.presets = bad
		_write(JSON.stringify(data))
		var recovered := _read()
		_check(recovered.loaded and recovered.error.contains("备用") and recovered.presets == j.presets
				and recovered.marks.cup_win_11,"无效预设回退 "+str(bad))
	for bad in [null,1,false,"","bad","embers",[]]:
		var data: Dictionary = JSON.parse_string(good)
		data.storage[0].relay = bad
		_write(JSON.stringify(data))
		var recovered := _read()
		_check(recovered.loaded and recovered.error.contains("备用") and recovered.storage == j.storage,
				"非法或跨族接力回退 "+str(bad))
	_write(good)
	j.party[0].relay = "not_a_move"
	_check(not j.save() and FileAccess.get_file_as_string(path) == good,"非法接力不覆盖主档")
	var old: Dictionary = JSON.parse_string(good)
	old.version = 8
	old.erase("presets")
	old.erase("positions")
	for zone in Journey.ISLAND_ZONES+Journey.RIDGE_ZONES+Journey.BAY_ZONES+Journey.SKY_ZONES+Journey.AMBER_ZONES: old.cooldowns.erase(zone)
	old.marks.erase("cup_win_11")
	old.storage[0].erase("relay")
	var original := JSON.stringify(old)
	_write(original,".bak")
	_write("{")
	var restored := _read()
	_check(restored.loaded and restored.error.contains("备用") and restored.presets == [[],[],[]]
			and not restored.storage[0].has("relay") and restored.save(),"从健康 V8 备用档迁移")
	_check(FileAccess.get_file_as_string(path+".p12.bak") == original and restored.bag.revive == 9007199254740993,
			"旧大数与 V8 原件保留")
	old.hero = "c2"
	_write(JSON.stringify(old))
	_check(_read().save() and _read().hero == "c2" and FileAccess.get_file_as_string(path+".p12.bak") == original,
			"再次迁移不覆盖旧备份")
	_write("[]")
	_write("{}",".bak")
	var broken := _read()
	_check(not broken.loaded and not broken.save() and FileAccess.get_file_as_string(path) == "[]","双档损坏禁止覆盖")
	return true


func _show(view: Control) -> void:
	root.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _saved(j: Journey) -> void:
	writes += 1
	_check(j.save(),"操作后立即保存")


func _key(view, code: Key, echo := false) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	key.echo = echo
	view.handle_input(key)


func _click(view, box: Rect2, button := MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = box.get_center()
	ev.button_index = button
	ev.pressed = true
	view.handle_input(ev)
	ev.pressed = false
	view.handle_input(ev)


func _buttons() -> bool:
	var j := _read()
	j.storage.append(_member("reed"))
	var view := Party.new()
	_show(view)
	view.browse(j)
	view.changed.connect(_saved.bind(j))
	writes = 0
	_key(view,KEY_T)
	var panel := view.preset_panel
	await process_frame
	_key(view,KEY_ENTER)
	_key(view,KEY_S,true)
	_check(writes == 0 and panel.slot == 0 and not view.inspect_unit(true,0),"空槽与重复按键不触发保存")
	_key(view,KEY_S)
	_key(view,KEY_ESCAPE)
	_check(writes == 1 and view.preset_panel == null and _read().presets[0] == j.party,"键盘保存第一套")
	_key(view,KEY_X)
	_click(view,Party.PRESETS)
	panel = view.preset_panel
	_click(view,panel.SAVE)
	_check(panel.confirm and writes == 2 and j.presets[0].size() == 2,"覆盖须确认")
	_click(view,panel.BACK)
	_check(not panel.confirm and writes == 2,"取消保留旧阵容")
	_click(view,panel._tab(1))
	_click(view,panel.SAVE)
	_check(writes == 3 and j.presets[1].size() == 1,"鼠标保存第二套")
	_key(view,KEY_RIGHT)
	_key(view,KEY_S)
	_key(view,KEY_1)
	_click(view,panel.APPLY)
	_check(writes == 5 and view.preset_panel == null and view.index == 0 and not view.box_mode
			and j.party[0].id == "ember" and j.storage[0].id == "reed" and _read().party == j.party,
			"鼠标应用与队伍页同步刷新")
	_key(view,KEY_TAB)
	_key(view,KEY_H)
	await process_frame
	_key(view,KEY_TAB)
	_check(view.lab != null and view.lab.comparing and view.box_mode and not view.inspect_unit(false,0),
			"分析独占输入，原仓库页保持")
	_key(view,KEY_ESCAPE)
	_check(view.lab == null and view.box_mode and writes == 5,"关闭分析不额外保存")
	_click(view,Party.LAB)
	_click(view,view.lab.BACK)
	_check(view.lab == null and view.index == 0,"鼠标打开关闭分析")
	_key(view,KEY_T)
	_key(view,KEY_3)
	_key(view,KEY_S)
	_key(view,KEY_ENTER,true)
	_check(writes == 5 and view.preset_panel.confirm,"覆盖阶段按住确认无效")
	_key(view,KEY_ENTER)
	_check(writes == 6 and j.presets[2] == j.party and j.presets[1].size() == 1,"定向覆盖，不改变第二套")
	_key(view,KEY_2)
	_key(view,KEY_ENTER)
	_check(writes == 7 and view.team.size() == 1 and not view.box_mode and view.team[0].id == "tide"
			and _read().storage == j.storage,"从仓库应用后安全回到队伍")
	view.free()
	var battle := Party.new()
	_show(battle)
	battle.switch_in(j.party,0)
	_key(battle,KEY_H)
	_key(battle,KEY_T)
	_check(battle.preset_panel == null and battle.lab == null,"对战换人时无预设或分析入口")
	battle.free()
	return true


func _dialog() -> bool:
	var j := _read()
	var u := _member("ember")
	j.storage.append(u)
	var view := Party.new()
	_show(view)
	view.browse(j)
	view.changed.connect(_saved.bind(j))
	writes = 0
	_key(view,KEY_TAB)
	_key(view,KEY_G)
	_key(view,KEY_E)
	_check(view.dialog.cursor == 7 and view.dialog.choices.effect.has("灼伤"),"切换到高级筛选")
	_key(view,KEY_RIGHT)
	_key(view,KEY_ESCAPE)
	_check(view.catalog.filters.is_empty() and writes == 0,"取消不改变条件")
	_key(view,KEY_G)
	var dialog := view.dialog
	for i in [7,8,9]: _click(view,dialog._row(i))
	_click(view,dialog._row(10),MOUSE_BUTTON_WHEEL_DOWN)
	_click(view,dialog._row(11))
	_click(view,dialog.APPLY)
	_check(view.visible_slots == [0] and view.catalog.filters.size() == 5
			and view.catalog.filters.relay == Relay.selected(u),"鼠标与滚轮叠加五个高级条件")
	_key(view,KEY_I)
	_key(view,KEY_J)
	_key(view,KEY_2)
	_key(view,KEY_ENTER)
	_key(view,KEY_ESCAPE)
	_check(view.detail == null and view.visible_slots.is_empty() and writes == 1
			and _read().storage[0].relay == Relay.pool(u.id)[1],"培养更换接力后重算当前筛选并存盘")
	_key(view,KEY_G)
	_key(view,KEY_R)
	_key(view,KEY_ENTER)
	_check(view.visible_slots == [0] and view.catalog.filters.is_empty(),"空结果时仍可重置")
	view.free()
	return true


class Labels:
	var text := PackedStringArray()
	var boxes: Array[Rect2] = []
	var issue := ""

	func add(label: String, at: Vector2, font: Font, px: int) -> void:
		var dim := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var box := Rect2((at-dim/2).round(),dim)
		if not Rect2(0,0,1280,720).encloses(box): issue = "越界 "+label
		for i in boxes.size():
			if box.intersects(boxes[i]): issue = text[i]+" 重叠 "+label
		text.append(label)
		boxes.append(box)


class PresetPanel:
	extends "res://ui/party_presets.gd"
	var labels: Labels
	func _draw() -> void:
		labels = Labels.new()
		super()
	func caption(text: String, at: Vector2, px: int, ink: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.add(text,at,face if face else heavy,px)
		super(text,at,px,ink,face,stroke,outline)


class FilterPanel:
	extends "res://ui/collection_dialog.gd"
	var labels: Labels
	func _draw() -> void:
		labels = Labels.new()
		super()
	func caption(text: String, at: Vector2, px: int, ink: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.add(text,at,face if face else heavy,px)
		super(text,at,px,ink,face,stroke,outline)


func _measure(view, label: String) -> String:
	await process_frame
	await process_frame
	_check(not view.labels.text.is_empty() and view.labels.issue == "",label+" "+view.labels.issue)
	return " ".join(view.labels.text)


func _layout() -> bool:
	var j := _read()
	for id in ["ex10","ex03","ex44","ex19"]: j.party.append(_member(id,20))
	for member in j.party:
		member.nickname = "落日海风里的星光"
		member.gear = "feather"
	j.collect_evolutions()
	var panel := PresetPanel.new()
	_show(panel)
	panel.open(j)
	var words := await _measure(panel,"空预设与当前队伍预览")
	_check(words.contains("队伍 6") and words.contains("落日海风里的星光"),"同名队员仍按队内位置区分")
	_key(panel,KEY_S)
	j.deposit(2)
	j.party[0].hp = 0
	j.lead(1)
	_key(panel,KEY_1)
	words = await _measure(panel,"首发倒下与跨仓库预览")
	_check(words.contains("仓库 1") and words.contains("已倒下") and words.contains("补位"),"仓库定位、当前血量和补位说明")
	_key(panel,KEY_S)
	words = await _measure(panel,"覆盖预设")
	_check(words.contains("确定覆盖") and words.contains("空位"),"覆盖前可核对新阵容")
	panel.free()
	var d := FilterPanel.new()
	_show(d)
	var catalog := Collection.new()
	var member: Dictionary = j.storage[0]
	for field in Collection.FIELDS:
		catalog.filters[field] = Collection.effects(member)[0] if field == "effect" else Collection.value(member,field)
	d.organize(j.storage,catalog)
	words = await _measure(d,"完整高级筛选")
	for label in ["定位","天赋","词条","技能效果","接力技能","符合  1 / 1"]:
		_check(words.contains(label),"筛选文案 "+label)
	d.free()
	return true
