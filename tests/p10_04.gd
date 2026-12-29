extends SceneTree
## 独立测试档。只访问本进程生成的路径，源码与发行包使用相同脚本。

const Journey := preload("res://core/journey.gd")
const Growth := preload("res://battle/growth.gd")
const Species := preload("res://battle/species.gd")
const Duel := preload("res://battle/duel.gd")
const Rivals := preload("res://battle/field_teams.gd")
const Forms := preload("res://core/forms.gd")
const Collection := preload("res://core/collection.gd")
const Party := preload("res://ui/party_view.gd")
const Dialog := preload("res://ui/collection_dialog.gd")
const AWARDS := {"meadow":32,"shore":40,"qinglan":64,"crab":80,"turtle":96}
const FILES := ["", ".tmp", ".bak", ".p3.bak", ".p4.bak", ".p5.bak", ".p6.bak", ".p9.bak"]
var path := "user://p10-04-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
var checks := 0
var errors := 0
var changes := 0
var closed := 0
var chosen := -1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(1004)
	for suffix in FILES:
		if FileAccess.file_exists(path + suffix):
			quit(1)
			return
	for test: Callable in [_challenges, _play, _saved, _invalid, _organize, _inputs, _typing, _dragging, _labels]:
		if await test.call() != true:
			errors += 1
			printerr("未执行完 ",test.get_method())
		for suffix in FILES:
			if FileAccess.file_exists(path + suffix):
				_check(DirAccess.remove_absolute(path + suffix) == OK,"清理本次测试 " + suffix)
	print("P10_04 checks=%d errors=%d" % [checks,errors])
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
	var file := FileAccess.open(path + suffix, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _unit(id: String, level := 1) -> Dictionary:
	var unit := Species.make(id)
	unit.level = level
	Growth.ensure(unit)
	unit.hp = unit.max_hp
	return unit


func _xp(unit: Dictionary) -> int:
	var total: int = unit.xp
	for level in range(1, unit.level): total += Growth.needed(level)
	return total


func _contest(j: Journey, id: String, won := true) -> Dictionary:
	var duel := Duel.new()
	match id:
		"crab": duel.start_boss(j.party,true)
		"turtle": duel.start_vault(j.party,"boss",true)
		_: duel.start_trainer(j.party,[_unit("reed",6),_unit("oat",8)])
	var state := duel.snapshot()
	state.contest_id = id
	state.outcome = "won" if won else "lost"
	state.winner = 0 if won else 1
	for u in state.teams[1-state.winner]: u.hp = 0
	return state


func _challenges() -> bool:
	_check(Journey.MEDALS.size() == 5 and Journey.MEDALS.has_all(AWARDS.keys()),"五项独立纪念品")
	for id in AWARDS:
		var j := _read()
		j.party = [_unit("ember",4),_unit("tide",2),_unit("ex01",3),_unit("ray")]
		j.storage = [_unit("crag")]
		j.party[0].xp = Growth.needed(4)-1
		j.party[0].nickname = "潮汐"
		j.party[0].favorite = true
		j.party[0].hp = 18
		j.storage[0].hp = 5
		j.zone = "vault" if id=="turtle" else "forest"
		j.feet = Vector2(250,265)
		var state := _contest(j,id)
		state.used = [0,3]
		state.teams[0][0].hp = 0
		var bag := j.bag.duplicate()
		var before := j.party.duplicate(true)
		_check(j.records == Journey.EMPTY_RECORDS and j.records.size()==5,id+" 独立初始战绩")
		if id in ["qinglan","crab","turtle"]:
			_check(j.finish_extra(state,id)=="" and j.records[id]==0 and j.party==before,id+" 前置普通首胜")
		match id:
			"qinglan": j.trainer_won = true
			"crab": j.boss_won = true
			"turtle": j.vault.merge({"bell_a":true,"bell_b":true,"elite":true,"boss":true},true)
		var progress := [j.boss_won,j.trainer_won,j.vault.duplicate()]
		_check(j.finish(state)=="" and j.finish_boss(state)=="" and j.finish_trainer(state)==""
				and j.finish_vault(state)=="",id+" 普通四入口隔离")
		_check(j.finish_extra(state,"shore" if id!="shore" else "meadow")=="" and j.finish_extra(state,"?")=="",
				id+" 对手编号不可冒用")
		for key in ["hard","contest_id","used","winner","outcome","wild","trial"]:
			var wrong := state.duplicate(true)
			match key:
				"hard": wrong.hard = not state.hard
				"contest_id": wrong.erase("contest_id")
				"used": wrong.used = [-1]
				"winner": wrong.winner = 1
				"outcome": wrong.outcome = "caught"
				_: wrong[key] = true
			_check(j.finish_extra(wrong,id)=="",id+" 拒绝错误字段 "+key)
		var unfinished := state.duplicate(true)
		unfinished.teams[1][0].hp = 1
		_check(j.finish_extra(unfinished,id)=="" and j.party==before and j.records[id]==0,id+" 未胜利不结算")
		if id in ["crab","turtle"]:
			var hard := state.duplicate(true)
			hard.erase("contest_id")
			_check(j.finish_boss(hard)=="" and j.finish_vault(hard)=="",id+" 仅有困难标记也不进普通结算")
			hard.contest_id = id
			hard.teams[1][0].id = "reed"
			_check(j.finish_extra(hard,id)=="",id+" 首领本体需匹配")
		var note := j.finish_extra(state,id)
		_check(note.contains(Journey.MEDALS[id]) and j.records[id]==1 and j.last_report.contains("+%d" % AWARDS[id]),
				id+" 首胜纪念品和经验")
		var amount: int = AWARDS[id]
		var inc := [amount,(amount*3)>>2,amount>>1,amount]
		for i in before.size():
			_check(_xp(j.party[i])==_xp(before[i])+inc[i] and j.party[i].hp==j.party[i].max_hp,
					"%s 槽 %d 经验与恢复" % [id,i])
		_check(_xp(j.storage[0])==0 and j.storage[0].hp==5 and j.feet==Vector2(250,265),id+" 原地恢复不动仓库")
		_check(j.unlock_report.contains("专属") and j.party[0].level>=5 and j.party[0].level<10 and j.party[0].stage==0 and j.party[0].nickname=="潮汐"
				and j.party[0].favorite,id+" 解锁演出与昵称共存")
		var awarded := j.party.duplicate(true)
		_check(j.finish_extra(state,id)=="" and j.records[id]==1 and j.party==awarded,id+" 防重复结算")
		j.party[0].hp = 11
		var defeat := _contest(j,id,false)
		_check(not j.finish_extra(defeat,id).is_empty() and j.records[id]==1 and j.party==awarded
				and j.unlock_report=="" and j.last_report=="",id+" 败退恢复、不清胜场、不发奖励")
		note = j.finish_extra(_contest(j,id),id)
		_check(j.records[id]==2 and not note.contains(Journey.MEDALS[id]) and j.bag==bag
				and [j.boss_won,j.trainer_won,j.vault]==progress,id+" 正常再战不发首胜和物品")
		for other in AWARDS:
			if id!=other: _check(j.records[other]==0,id+" 不计入 "+other)
	return true


func _play() -> bool:
	for id in AWARDS:
		for strong in [true,false]:
			var j := _read()
			j.trainer_won = true
			j.boss_won = true
			for key in j.vault: j.vault[key] = true
			j.party.clear()
			if strong:
				for species in ["spark","oat","tide","ex18","ex01","reed"]:
					var u := _unit(species,19)
					Growth.auto_spend(u)
					j.party.append(u)
				j.collect_evolutions()
				j.heal()
			else:
				j.party.append(_unit("ember"))
				j.party[0].hp = 1
			var duel := Duel.new()
			match id:
				"crab": duel.start_boss(j.party,true)
				"turtle": duel.start_vault(j.party,"boss",true)
				_: duel.start_trainer(j.party,Rivals.team(id))
			for step in 6000:
				if duel.outcome != "": break
				var side := duel.tick()
				if side == -1:
					if duel.snapshot().pending_replacement:
						for slot in j.party.size():
							if duel.replace_with(slot): break
					continue
				if side == 1:
					duel.resolve(1,duel.choose_ai())
					continue
				var options := duel.options(0)
				var best := -1
				for slot in 4:
					if options[slot].enabled and (best<0 or options[slot].get("damage",0)>options[best].get("damage",0)):
						best = slot
				if best<0: break
				duel.resolve(0,best)
			var end := duel.snapshot()
			end.contest_id = id
			_check(end.outcome==("won" if strong else "lost"),id+" 规则层实战胜负")
			_check(j.finish_extra(end,id)!="" and j.records[id]==int(end.outcome=="won")
					and j.party.all(func(u):return u.hp==u.max_hp) and j.bag==Journey.START_BAG,id+" 实战结算与原地恢复")
	return true


func _legacy(text: String, version: int) -> Dictionary:
	# V4、V5 只有五个分区。样本只留下当时已有的字段，避免新版默认值掩盖迁移错误。
	var data: Dictionary = JSON.parse_string(text)
	data.version = version
	for key in ["records","coins","marks","tracked","gear_bag","presets","positions"]: data.erase(key)
	for zone in Journey.ISLAND_ZONES+Journey.RIDGE_ZONES+Journey.BAY_ZONES+Journey.SKY_ZONES+Journey.AMBER_ZONES: data.cooldowns.erase(zone)
	for row in data.party + data.storage:
		for key in ["loan","gear","nickname","favorite","relay"]: row.erase(key)
	_check(data.cooldowns.size()==5 and data.cooldowns.has_all(["town","meadow","shore","forest","vault"])
			and data.bag.size()==4,"V%d 样本保持原有分区和背包" % version)
	return data


func _saved() -> bool:
	var j := _read()
	j.following = false
	j.travel_to("vault")
	j.boss_won = true
	j.trainer_won = true
	for key in j.vault: j.vault[key] = true
	j.bag.crystal = 7
	j.bag.chest = 4
	j.party[0] = _unit("ember",5)
	j.party[0].moves.assign([2,1,3,8])
	j.party[0].points[4] = 3
	j.party[1].stage = 2
	Growth.ensure(j.party[1])
	j.storage = [_unit("ex01",10)]
	# V5 的 10 级个体已是终形。新阈值不应改变它的阶段。
	j.storage[0].stage = 2
	Growth.ensure(j.storage[0])
	_check(j.save(),"初始档")
	var legacy := _legacy(FileAccess.get_file_as_string(path),5)
	var text := JSON.stringify(legacy)
	_write(text)
	j = _read()
	_check(j.loaded and j.records==Journey.EMPTY_RECORDS and j.bag.chest==4 and j.bag.crystal==7 and not j.following,
			"V5 原背包不二次折算")
	_check(j.party[1].stage==2 and Growth.free_points(j.party[0])==9 and j.party[0].moves==[2,1,3,8]
			and j.storage[0].stage==2 and j.evolutions.is_empty(),"V5 旧低级终形、空闲点、四槽和仓库保留")
	j.party[0].nickname = "落日"
	j.storage[0].nickname = "抱烬小熊猫的昵称"
	j.storage[0].favorite = true
	for id in AWARDS:
		_check(j.finish_extra(_contest(j,id),id).contains(Journey.MEDALS[id]),id+" 首胜")
	_check(j.save() and FileAccess.get_file_as_string(path+".p9.bak")==text,"V5 原件独立备份")
	var copy := _read()
	_check(copy.loaded and copy.records==j.records and copy.party==j.party and copy.storage==j.storage
			and copy.bag==j.bag and copy.vault==j.vault and copy.zone=="vault","五项胜场、昵称与收藏读回")
	_check(copy.positions=={"vault":j.feet} and copy.presets==[[],[],[]]
			and copy.coins==Journey.START_COINS and copy.gear_bag.is_empty(),"V5 迁移补当前位置与初始资产")
	_check(copy.party[0].name==Forms.title("ember",copy.party[0].stage) and copy.party[0].nickname=="落日",
			"进化不改变昵称，名称仍为当前形态")
	for id in AWARDS:
		var note := copy.finish_extra(_contest(copy,id),id)
		_check(copy.records[id]==2 and not note.contains(Journey.MEDALS[id]),id+" 读档不重新获得纪念品")
	copy.vault_action("hidden")
	copy.use_item("chest")
	_check(copy.bag.crystal==7 and copy.bag.chest==3 and copy.save() and _read().records==copy.records
			and FileAccess.get_file_as_string(path+".p9.bak")==text,"不重发已领来源和旧箱，保留首次备份")
	var duel := Duel.new()
	duel.start_wild(copy.party,"oat",4)
	var found := duel.snapshot()
	found.outcome = "caught"
	found.teams[1][0].status_labels = ["防御1"]
	copy.finish(found)
	_check(not copy.party.back().has("status_labels") and copy.save() and _read().party==copy.party,
			"捕获不带入临时战斗字段")
	return true


func _invalid() -> bool:
	var j := _read()
	j.bag.crystal = 2
	j.bag.chest = 3
	_check(j.save(),"构造健康原件")
	var raw := FileAccess.get_file_as_string(path)
	var legacy := _legacy(raw,4)
	var text := JSON.stringify(legacy)
	_write(text)
	j = _read()
	_check(j.loaded and j.bag.crystal==5 and j.bag.chest==3 and j.save()
			and FileAccess.get_file_as_string(path+".p6.bak")==text,"V4 升级旧箱只折算一次")
	j = _read()
	j.use_item("chest")
	_check(j.bag.crystal==5 and j.save() and _read().bag==j.bag,"保留原箱且不重发")
	for bad in ["missing","extra","fraction","negative","unsafe","nickname","overflow","favorite"]:
		var data: Dictionary = JSON.parse_string(raw)
		match bad:
			"missing": data.records.erase("crab")
			"extra": data.records.bad = 0
			"fraction": data.records.meadow = 1.5
			"negative": data.records.qinglan = -1
			"unsafe": data.records.crab = 9007199254740992
			"nickname": data.party[0].nickname = "换\n行"
			"overflow": data.party[0].nickname = "超长名字一二三四五六"
			"favorite": data.party[0].favorite = 1
		_write(JSON.stringify(data))
		var recovered := _read()
		_check(recovered.loaded and recovered.error.contains("备用") and recovered.bag.crystal==5,"异常存档回退 "+bad)
	_write("{", ".bak")
	var invalid := _read()
	_check(not invalid.loaded and not invalid.save() and invalid.file_path.is_empty(),"双档损坏保护原件")
	return true


func _stock() -> Journey:
	var j := _read()
	j.party = [_unit("ember",10),_unit("tide",4),_unit("ex01",10),_unit("crag",7)]
	j.storage = [_unit("ray",4),_unit("ex01",21),_unit("ex07",10),_unit("oat",10),
			_unit("ex01",5),_unit("tide",2),_unit("lamp",10),_unit("ex01",21)]
	j.storage[1].favorite = true
	j.storage[1].nickname = "怀里的小熊猫"
	j.storage[7].nickname = "另一只小熊猫"
	j.collect_evolutions()
	j.evolutions.clear()
	return j


func _organize() -> bool:
	var j := _stock()
	var original := j.storage.duplicate(true)
	var c := Collection.new()
	_check(c.slots(j.storage)==range(8),"默认入库顺序")
	for kind in 5:
		c.sort_by = kind
		for reverse in [false,true]:
			c.descending = reverse
			var order := c.slots(j.storage)
			_check(order.size()==8 and order.count(1)==1 and order.count(7)==1,"排序不吞同族")
			for p in range(1,order.size()):
				var a: int = order[p-1]
				var b: int = order[p]
				var left: Variant = a if kind==0 else c._key(j.storage[a])
				var right: Variant = b if kind==0 else c._key(j.storage[b])
				_check((left>right if reverse else left<right) or (left==right and a<b),"稳定排序 %d" % kind)
	c.reset()
	c.filters.level = 21
	_check(c.slots(j.storage)==[1,7],"等级筛选")
	c.filters = {"id":"ex01"}
	_check(c.slots(j.storage)==[1,4,7],"种族合并幼体和终形")
	c.filters.stage = 2
	_check(c.slots(j.storage)==[1,7],"形态筛选叠加")
	c.favorites = true
	_check(c.slots(j.storage)==[1],"收藏叠加筛选")
	c.reset()
	c.filters = {"stage":2}
	_check(2 in c.slots(j.storage) and not 3 in c.slots(j.storage),"两段路线终形与三段中形区分")
	c.filters = {"element":"火"}
	_check(c.slots(j.storage)==[1,4,6,7] and j.storage==original,"属性筛选不改变实际存储")
	return true


func _key(panel, code: Key, shift := false) -> void:
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = code
	ev.shift_pressed = shift
	panel.handle_input(ev)


func _mouse(panel, rect: Rect2, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = rect.get_center()
	ev.pressed = down
	panel.handle_input(ev)


func _click(panel, rect: Rect2) -> void:
	_mouse(panel,rect,true)
	_mouse(panel,rect,false)


func _drag(panel, from: Rect2, to: Rect2, cancel := false) -> void:
	_mouse(panel,from,true)
	var ev := InputEventMouseMotion.new()
	ev.position = to.get_center()
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	panel.handle_input(ev)
	if cancel: _key(panel,KEY_ESCAPE)
	_mouse(panel,to,false)


func _show(panel: Control) -> void:
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _save(j: Journey) -> void:
	changes += 1
	_check(j.save(),"每次操作触发有效保存")


func _panel(j: Journey) -> Party:
	var panel := Party.new()
	_show(panel)
	panel.browse(j)
	panel.changed.connect(_save.bind(j))
	panel.closed.connect(func(): closed += 1)
	return panel


func _inputs() -> bool:
	var j := _stock()
	var view := _panel(j)
	changes = 0
	closed = 0
	_key(view,KEY_F)
	_check(changes==1 and _read().party[0].favorite,"键盘收藏并保存")
	_key(view,KEY_N)
	view.dialog.edit.text = "  海铃  "
	_key(view,KEY_ENTER)
	_check(changes==2 and _read().party[0].nickname=="海铃" and j.party[0].name==Forms.title("ember",1),"昵称保留本名")
	_click(view,view.RENAME)
	view.dialog.edit.text = "放弃"
	_key(view,KEY_ESCAPE)
	_check(changes==2 and j.party[0].nickname=="海铃","取消改名不保存")
	_click(view,view.COMPARE)
	_key(view,KEY_TAB)
	_key(view,KEY_2)
	_key(view,KEY_C)
	_check(is_same(view.dialog.unit,j.party[0]) and is_same(view.dialog.other,j.storage[1]),"跨队伍与仓库对比")
	_click(view,Dialog.COMPARE_BACK)
	_click(view,view.PIN)
	_check(view.pinned.is_empty() and view.dialog==null,"鼠标退出对比并取消标记")
	_click(view,view.ORGANIZE)
	_key(view,KEY_RIGHT)
	_key(view,KEY_ENTER)
	_check(view.visible_slots[0]==1 and view.visible_slots[1]==7 and view.index==1,"按等级降序选择原槽位")
	_click(view,view._row(1))
	_key(view,KEY_I)
	_check(is_same(view.detail.unit,j.storage[7]),"同族同级个体详情不串位")
	_key(view,KEY_ESCAPE)
	_click(view,view.FAVORITE)
	_click(view,view.RENAME)
	view.dialog.edit.text = "潮钟"
	_click(view,Dialog.SAVE_NAME)
	var loaded := _read()
	_check(loaded.storage[7].nickname=="潮钟" and loaded.storage[7].favorite
			and loaded.storage[1].nickname=="怀里的小熊猫","鼠标收藏、昵称与保存不串位")
	_click(view,view.FILTER_STAR)
	_check(view.visible_slots==[1,7],"仓库仅收藏")
	_key(view,KEY_F)
	_check(view.visible_slots==[7] and view.index==7,"取消收藏后定位另一只")
	_key(view,KEY_F)
	_check(view.visible_slots.is_empty(),"取消最后一只收藏后没有误选")
	_key(view,KEY_ENTER)
	_key(view,KEY_I)
	_check(view.detail==null and j.party.size()==4,"筛选无结果时禁止误操作")
	_key(view,KEY_G)
	_key(view,KEY_R)
	_key(view,KEY_ESCAPE)
	_check(view.catalog.favorites,"取消筛选不改当前方案")
	_key(view,KEY_Z)
	_key(view,KEY_G)
	_click(view,view.dialog._row(2))
	_click(view,Dialog.APPLY)
	_check(view.visible_slots==[5] and view.catalog.filters.level==2,"按所选等级筛选")
	_check(view.inspect_unit(true,7) and view.box_mode and view._page()==1 and is_same(view.detail.unit,j.storage[7]),
			"按原下标查看跨页且已被筛掉的新成员")
	_key(view,KEY_ESCAPE)
	_check(view.inspect_unit(false,1) and not view.box_mode and is_same(view.detail.unit,j.party[1]),"捕获后定位队员")
	_key(view,KEY_ESCAPE)
	_check(not view.inspect_unit(false,6) and not view.inspect_unit(true,-1),"拒绝越界查看")
	_key(view,KEY_N)
	view.dialog.edit.text = ""
	_key(view,KEY_ENTER)
	_check(Collection.label(_read().party[1])==j.party[1].name,"留空恢复原名")
	_key(view,KEY_ESCAPE)
	_click(view,view.BACK)
	_check(closed==2,"键鼠均可退出")
	view.free()
	return true


class RoutedParty:
	extends "res://ui/party_view.gd"
	func _input(event: InputEvent) -> void: handle_input(event)


func _typing() -> bool:
	var j := _stock()
	var view := RoutedParty.new()
	_show(view)
	view.browse(j)
	for key in [KEY_N,KEY_P,KEY_X,KEY_F,KEY_ENTER]:
		var event := InputEventKey.new()
		event.keycode = key
		if key != KEY_ENTER: event.unicode = key+32
		event.pressed = true
		root.push_input(event,true)
		event.pressed = false
		root.push_input(event,true)
		await process_frame
	_check(view.dialog==null and j.party[0].get("nickname")=="pxf" and j.party.size()==4
			and not j.party[0].get("favorite",false),"真实输入框接收文字，快捷键不误触")
	view.free()
	return true


func _dragging() -> bool:
	var j := _stock()
	var view := _panel(j)
	changes = 0
	var first: Dictionary = j.party[0]
	_drag(view,view._row(0),view._row(2))
	_check(changes==1 and is_same(first,j.party[2]) and j.party[0].id=="tide","队内拖动按目标位置插入")
	_key(view,KEY_UP,true)
	_check(is_same(first,j.party[1]) and changes==2,"Shift 加方向键调整顺序")
	_drag(view,view._row(1),view._row(3),true)
	_check(changes==2 and is_same(first,j.party[1]),"取消拖动不改变队伍")
	_drag(view,view._row(1),view.BOX)
	_check(changes==3 and j.party.size()==3 and is_same(j.storage.back(),first),"队员拖至仓库")
	_key(view,KEY_TAB)
	_key(view,KEY_G)
	_key(view,KEY_RIGHT)
	_key(view,KEY_ENTER)
	var old: Dictionary = j.party[1]
	var stored: Dictionary = j.storage[7]
	_drag(view,view._row(1),view._bench(1))
	_check(changes==4 and is_same(j.party[1],stored) and is_same(j.storage[7],old) and j.party.size()==3,
			"未满队伍拖至已有伙伴仍交换，按排序后的原下标处理")
	var id: int = view.visible_slots[0]
	var other: Dictionary = j.storage[id]
	_drag(view,view._bench(1),view._row(0))
	_check(changes==5 and is_same(j.party[1],other) and is_same(j.storage[id],stored),"反向交换")
	_drag(view,view._row(0),view._bench(4))
	_check(changes==6 and j.party.size()==4 and _read().party==j.party,"拖至空位入队并保存")
	_drag(view,view._bench(0),view._bench(2))
	_check(changes==7 and _read().party==j.party,"队伍条支持拖动排序")
	for i in range(1,j.party.size()): j.party[i].hp = 0
	j.storage[view.visible_slots[0]].hp = 0
	var before := j.party.duplicate(true)
	_drag(view,view._bench(0),view._row(0))
	_drag(view,view._row(0),view._bench(0))
	_drag(view,view._bench(0),view.BOX)
	_check(changes==7 and j.party==before,"双向交换及存入均不能使全队倒下")
	_key(view,KEY_TAB)
	_drag(view,view._row(1),view._row(0))
	_drag(view,view._row(0),view._row(2))
	_check(changes==7 and j.party==before,"不能将已倒下伙伴拖成首发")
	j.party[2].hp = 1
	var old_lead: Dictionary = j.party[0]
	_drag(view,view._row(0),view._row(1))
	_check(changes==8 and is_same(j.party[1],old_lead) and j.party[0].hp==1,"补位时跳过倒下的伙伴")
	j.party.append(_unit("reed"))
	j.party.append(_unit("oat"))
	_key(view,KEY_TAB)
	var slot: int = view.visible_slots[1]
	var arriving: Dictionary = j.storage[slot]
	_key(view,KEY_2)
	_key(view,KEY_ENTER)
	_check(view.exchange==slot and not view.box_mode,"满队键盘交换保留排序后的原下标")
	_key(view,KEY_ESCAPE)
	_check(view.index==slot and view.box_mode,"取消交换回到原个体")
	_drag(view,view._row(1),view._bench(4))
	_check(changes==9 and j.party.size()==6 and is_same(j.party[4],arriving) and _read().party==j.party,
			"满队拖拽直接交换并保存")
	view.free()
	var battle := Party.new()
	_show(battle)
	j.party[1].hp = 1
	var combat := Duel.new()
	combat.start_wild(j.party,"reed")
	battle.switch_in(combat.snapshot().teams[0],0)
	battle.chosen.connect(func(slot): chosen = slot)
	for key in [KEY_N,KEY_F,KEY_G,KEY_TAB,KEY_I,KEY_X,KEY_C]: _key(battle,key)
	_key(battle,KEY_2)
	_check(not battle.box_mode and battle.dialog==null and battle.detail==null and battle.pinned.is_empty()
			and chosen==1 and not battle.inspect_unit(true,0),"战斗只保留换人操作")
	battle.free()
	return true


class Words:
	var seen := PackedStringArray()
	var bounds: Array[Rect2] = []
	var issue := ""

	func add(text: String, font: Font, at: Vector2, px: int) -> void:
		var dim := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var rect := Rect2((at-dim/2).round(),dim)
		if not Rect2(0,0,1280,720).encloses(rect): issue = "越界 "+text
		for i in bounds.size():
			if rect.intersects(bounds[i]): issue = seen[i]+" 重叠 "+text
		seen.append(text)
		bounds.append(rect)


class MeasuredParty:
	extends "res://ui/party_view.gd"
	var words := Words.new()
	func _draw() -> void:
		words = Words.new()
		super()
	func caption(text: String, at: Vector2, px: int, ink: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		words.add(text,face if face else heavy,at,px)
		super(text,at,px,ink,face,stroke,outline)


class MeasuredDialog:
	extends "res://ui/collection_dialog.gd"
	var words := Words.new()
	func _draw() -> void:
		words = Words.new()
		super()
	func caption(text: String, at: Vector2, px: int, ink: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		words.add(text,face if face else heavy,at,px)
		super(text,at,px,ink,face,stroke,outline)


func _laid_out(panel, label: String) -> void:
	await process_frame
	await process_frame
	_check(not panel.words.seen.is_empty() and panel.words.issue=="",label+" "+panel.words.issue)


func _labels() -> bool:
	var j := _stock()
	j.party[0].nickname = "落日海风里的星光"
	j.party[0].favorite = true
	j.storage[0].nickname = "海铃镇来的一只鳐"
	var view := MeasuredParty.new()
	_show(view)
	view.browse(j)
	await _laid_out(view,"队伍文字")
	_check(view.words.seen.has(j.party[0].nickname) and " ".join(view.words.seen).contains(j.party[0].name),
			"昵称与物种名同时可见")
	_key(view,KEY_C)
	_key(view,KEY_TAB)
	await _laid_out(view,"网格与对比标记")
	_key(view,KEY_G)
	await process_frame
	_key(view,KEY_ESCAPE)
	view.free()
	var form := MeasuredDialog.new()
	_show(form)
	form.organize(j.storage,Collection.new())
	await _laid_out(form,"组织仓库文字")
	form.free()
	form = MeasuredDialog.new()
	_show(form)
	form.compare(j.party[0],j.storage[0])
	await _laid_out(form,"两只伙伴六维对比文字")
	for field in Growth.STAT_NAMES:
		_check(form.words.seen.has(field),"展示能力 "+field)
	for field in ["天赋","词条"]:
		_check(form.words.seen.count(field)==2,"双方展示 "+field)
	var total := 0
	for text in form.words.seen:
		if text.begins_with("个体"): total += 1
	_check(total==12,"双方六项个体值")
	form.free()
	form = MeasuredDialog.new()
	_show(form)
	form.rename_unit(j.party[0])
	await _laid_out(form,"改名框")
	form.free()
	return true
