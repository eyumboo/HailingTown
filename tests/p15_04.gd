extends SceneTree
## 单独创建旅行档，验证远征断点、仓位整理和个体配招。
const Journey := preload("res://core/journey.gd")
const Run := preload("res://core/dive_run.gd")
const Growth := preload("res://battle/growth.gd")
const Species := preload("res://battle/species.gd")
const Relay := preload("res://battle/relay.gd")
const Loadouts := preload("res://core/loadouts.gd")
const Party := preload("res://ui/party_view.gd")
const SETS := [[2,1,3,8],[4,7,1,5],[0,8,6,7]]
const FILES := ["",".tmp",".bak",".p14.bak"]
var path := "user://p15-04-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var checks := 0
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(1504)
	for suffix in FILES:
		if FileAccess.file_exists(path+suffix):
			quit(2)
			return
	for test: Callable in [_voyage,_bad_dive,_backup,_sets,_invalid,_storage,_menus,_layout]:
		if await test.call()!=true:
			errors += 1
			printerr("未完成 ",test.get_method())
		for suffix in FILES:
			if FileAccess.file_exists(path+suffix):
				_check(DirAccess.remove_absolute(path+suffix)==OK,"清理测试文件 "+suffix)
	print("P15_04 checks=%d errors=%d" % [checks,errors])
	quit(0 if errors==0 else 1)


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",message)


func _read() -> Journey:
	var j := Journey.new()
	j.restore(path)
	return j


func _write(value: String, suffix := "") -> void:
	var file := FileAccess.open(path+suffix,FileAccess.WRITE)
	file.store_string(value)
	file.close()


func _unit(id: String, level := 20) -> Dictionary:
	var unit := Species.make(id)
	unit.loan = false
	unit.level = level
	Growth.ensure(unit)
	return unit


func _sample() -> Dictionary:
	return {"seed":2147483646,"step":2,"path":["fight","ruins"],"boons":["nerve","tide"],
			"hp":[0,37],"coins":110,"bag":{"potion":1},"relics":1,"pick":false,"choice":1}


func _resume(j: Journey, message: String) -> Journey:
	var before := j.dive.duplicate(true)
	_check(j.save(),message+" 写入")
	var read := _read()
	_check(read.loaded and read.error=="" and read.dive==before and read.dive_stats==j.dive_stats,
			message+" 读回进度和统计")
	return read


func _voyage() -> bool:
	var j := _read()
	_check(Journey.VERSION==17 and j.dive.is_empty() and j.dive_stats.is_empty() and j.bag.size()==4,"新档无远征")
	j.marks = {"isle_boss":true,"isle_cave":true}
	j.travel_to("magnet")
	j.feet = Vector2(455.5,672)
	j.cooldowns.ray = 4
	j.storage = [_unit("reed"),_unit("reed")]
	j.collect_evolutions()
	j.party[0].hp = 21
	j.party[1].hp = 0
	j.grant(0,"surge")
	_check(j.save_preset(0) and j.save_loadout(j.party[0],0),"准备原有编队和配招")
	var party := j.party.duplicate(true)
	var storage := j.storage.duplicate(true)
	var bag := j.bag.duplicate()
	_check(Run.start(j,4815) and not Run.start(j,10) and j.dive_stats.runs==1,"只启航一次")
	var itinerary := Run.route(j.dive)
	j = _resume(j,"出航")
	_check(not j.move_party(0,1) and not j.deposit(1) and not j.withdraw(0) and not j.exchange_units(0,0)
			and not j.apply_preset(0) and not j.lead(0) and not j.organize_storage([1,0]),"登船锁定仓位和队员")
	_check(not j.wear(j.party[0],"surge") and not j.save_loadout(j.party[0],1) and not j.apply_loadout(j.party[0],0)
			and j.party==party and j.storage==storage and j.gear_bag.surge==1,"登船锁定装备和配招")
	for step in 6:
		var label := "航段 %d" % (step+1)
		_check(Run.route(j.dive)==itinerary and j.dive.step==step and j.dive.path.size()==step,label+" 路线不变")
		var index := 1 if step in [2,4] else 0
		var kind := Run.choose(j,index)
		_check(kind==itinerary[step][index] and Run.choose(j,0)=="",label+" 锁定分支")
		j = _resume(j,label+" 选择后")
		_check(Run.current(j.dive)==kind,label+" 原分支继续")
		if kind in ["ruins","station"]:
			_check(Run.site(j,{"coins":47,"relic":true,"potion":1,"heal":15}),label+" 探索")
		elif kind in ["fight","elite","whale"]:
			# 使用结算接口的最小胜利快照，不替代战斗专项。
			var actors := Run.team(j)
			actors[0].hp = 0
			actors[1].hp = 12
			var enemies := [{"id":"whale","hp":0}] if kind=="whale" else Run.rivals(j.dive)
			for enemy in enemies: enemy.hp = 0
			var result := {"outcome":"won","winner":0,"teams":[actors,enemies],"trainer":kind!="whale",
					"whale":kind=="whale","boss":kind=="whale","used":[0,1]}
			var supplies: Dictionary = j.dive.bag.duplicate()
			supplies.tonic = 0
			_check(not Run.battle(j,result,supplies).is_empty(),label+" 结算快照")
		else:
			_check(Run.decide(j,0),label+" 事件")
		if step==5: break
		var offers := Run.draft(j.dive)
		j = _resume(j,label+" 强化待选")
		_check(j.dive.pick and j.dive.choice==-1 and j.dive.path.back()==kind and Run.draft(j.dive)==offers
				and j.dive_stats.best==step+1,label+" 强化不刷新")
		_check(Run.take(j,0) and not Run.take(j,1) and j.dive.boons.size()==step+1,label+" 不重复强化")
		_check(j.party==party and j.storage==storage and j.bag==bag and j.coins==120,label+" 不污染原队")
	j = _resume(j,"胜利返航")
	_check(j.dive=={} and j.dive_stats=={"runs":1,"wins":1,"best":6,"relics":2,"best_depth":0} and j.marks.dive_whale
			and j.party==party and j.bag.tonic==1 and j.bag.net==1 and j.bag.potion==bag.potion,"胜利统计与原背包")
	for outcome in ["retreats","losses"]:
		_check(Run.start(j,11) and not Run.end_run(j,outcome).is_empty() and Run.end_run(j,outcome).is_empty(),outcome)
		j = _resume(j,outcome)
		_check(j.dive_stats[outcome]==1 and j.dive_stats.best==6 and j.dive_stats.relics==2,"保留历史最佳")
	_check(j.dive_stats.runs==3 and j.zone=="magnet" and j.feet==Vector2(455.5,672)
			and j.cooldowns.ray==4 and j.wear(j.party[0],"surge") and j.apply_preset(0),"返航后恢复管理")
	return true


func _bad_dive() -> bool:
	var j := _read()
	j.dive = _sample()
	j.dive_stats = {"runs":25,"best":5,"losses":3,"retreats":9,"wins":12,"relics":22}
	j.bag.tonic = Journey.MAX_COUNT
	j.grant(11,"boots")
	j.marks.visit_magnet = true
	_check(j.save() and j.dive.bag.size()==1,"不改运行中的稀疏补给")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var changed := raw.duplicate(true)
	changed.dive.erase("choice")
	changed.dive.bag = {"potion":1}
	_write(JSON.stringify(changed))
	var recovered := _read()
	_check(recovered.dive.choice==-1 and recovered.dive.hp==[0,37] and recovered.dive.bag.tonic==0
			and recovered.dive.bag.size()==5 and recovered.dive.bag.potion==1,"缺项补零，首位倒下也能继续")
	_check(recovered.dive.seed is int and recovered.dive.bag.potion is int and recovered.dive.hp[0] is int
			and recovered.dive_stats.best is int,"整数恢复")
	for pair in [["seed",0],["seed",2147483647],["seed",1.4],["step",-1],["step",6],["step",true],
			["path",["fight"]],["path",["fight","missing"]],["path",["fight",3]],["path","event"],
			["boons",["shell","shell"]],["boons",["fire"]],["boons",["tide",0]],["boons",{}],
			["hp",[-1,0]],["hp",[1]],["hp",[2,9999]],["hp",[0,0]],["hp",[1,1.5]],["hp","0"],
			["bag",[]],["bag",{"potion":-1}],["bag",{"net":1}],["bag",{"revive":true}],["bag",{"group":1.9}],
			["coins",-1],["coins","23"],["coins",9007199254740992],["relics",3],["choice",2],["choice",-2],["pick",1]]:
		changed = raw.duplicate(true)
		changed.dive[pair[0]] = pair[1]
		_write(JSON.stringify(changed))
		recovered = _read()
		_check(recovered.loaded and recovered.error=="" and recovered.dive=={} and recovered.dive_stats==j.dive_stats
				and recovered.party==j.party and recovered.gear_bag==j.gear_bag and recovered.bag==j.bag
				and recovered.marks==j.marks and recovered.coins==131,"仅丢弃无效断点 "+str(pair))
	for key in raw.dive:
		if key=="choice": continue
		changed = raw.duplicate(true)
		changed.dive.erase(key)
		_write(JSON.stringify(changed))
		if key in ["chart","difficulty"]:
			_check(_read().dive.get(key,-1)==0,"旧版断点默认值 "+key)
		else: _check(_read().dive.is_empty(),"缺少必要字段 "+key)
	changed = raw.duplicate(true)
	changed.dive_stats = {"runs":-1,"wins":true,"best":7,"retreats":0.3,"relics":2,"bogus":0}
	_write(JSON.stringify(changed))
	recovered = _read()
	_check(recovered.dive_stats=={"relics":2} and recovered.dive.seed==2147483646,"统计坏项独立丢弃")
	changed.dive = []
	changed.dive_stats = "bad"
	_write(JSON.stringify(changed))
	recovered = _read()
	_check(recovered.dive=={} and recovered.dive_stats=={} and recovered.save() and _read().bag==j.bag,
			"错误结构不阻断正常旅程")
	return true


func _backup() -> bool:
	var j := _read()
	j.hero = "c2"
	j.travel_to("rail")
	j.feet = Vector2(513.5,322)
	j.cooldowns.ray = 22.5
	j.marks.isle_cave = true
	j.bag.lure = 2
	_check(j.save_preset(2) and j.save(),"准备 V10 备用档")
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	old.version = 10
	for zone in Journey.RIDGE_ZONES+Journey.BAY_ZONES+Journey.SKY_ZONES+Journey.AMBER_ZONES: old.cooldowns.erase(zone)
	for key in ["hunt","tide_phase","tide_left","rare_intro","fast_wild"]: old.erase(key)
	old.erase("dive")
	old.erase("dive_stats")
	var original := JSON.stringify(old)
	_write(original,".bak")
	_write("{")
	j = _read()
	_check(j.loaded and j.error.contains("备用") and j.dive=={} and j.dive_stats=={}
			and j.cooldowns.ray==22.5 and j.apply_preset(2) and j.save(),"损坏主档从 V10 备用档继续")
	_check(FileAccess.get_file_as_string(path+".p14.bak")==original,"备份逐字保留")
	old.hero = "a1"
	_write(JSON.stringify(old))
	j = _read()
	_check(j.hero=="a1" and j.bag.lure==2 and j.save() and FileAccess.get_file_as_string(path+".p14.bak")==original,
			"再次迁移不覆盖最初备份")
	return true


func _sets() -> bool:
	var j := _read()
	for id in Species.WILD: j.storage.append(_unit(id))
	j.collect_evolutions()
	_check(j.storage.size()==120,"全族")
	for unit in j.storage:
		var pool := Relay.pool(unit.id)
		for i in 3:
			unit.moves.assign(SETS[i])
			unit.relay = pool[i%pool.size()]
			_check(j.save_loadout(unit,i) and not is_same(unit.moves,unit.loadouts[i].moves),
					"独立保存 "+unit.id+str(i))
	_check(j.save(),"保存全族三套配招")
	j = _read()
	_check(j.storage.size()==120 and not j.party[0].has("loadouts"),"不增加空字段")
	for unit in j.storage:
		var pool := Relay.pool(unit.id)
		for i in 3:
			_check(j.apply_loadout(unit,i) and unit.moves==SETS[i] and unit.relay==pool[i%pool.size()]
					and Growth.valid_moves(unit,unit.moves) and not is_same(unit.moves,unit.loadouts[i].moves),
					"读回主动四槽和接力 "+unit.id+str(i))
	var first: Dictionary = j.party[0]
	first.moves.assign([2,3,1,0])
	_check(j.save_loadout(first,0) and first.loadouts[0].relay==Relay.selected(first),"未显式选择接力时保存实际默认招式")
	var previous: Array = first.loadouts.duplicate(true)
	Growth.award(first,1596) # 从 1 级成长到 20 级，完成两次进化。
	j.collect_evolutions()
	j.grant(0,"coil")
	j.wear(first,"coil")
	first.hp = 7
	first.moves.assign(SETS[0])
	first.relay = "watch"
	var points: Array = first.points.duplicate()
	_check(first.stage==2 and j.apply_loadout(first,0) and first.moves==[2,3,1,0] and first.points==points
			and first.gear=="coil" and first.hp==7 and first.loadouts==previous,"进化保留原配招和当前成长")
	return true


func _invalid() -> bool:
	var j := _read()
	var unit: Dictionary = j.party[0]
	_check(not j.apply_loadout(unit,1) and not j.save_loadout(unit,-1) and not j.apply_loadout(unit,3)
			and not j.save_loadout(unit.duplicate(true),0),"未保存、越界与伪造个体")
	_check(j.save_loadout(unit,0) and j.save(),"保存合法组")
	var valid := unit.duplicate(true)
	var original := FileAccess.get_file_as_string(path)
	_write(original,".bak")
	for bad in [[0,1,2,8],[0,1,1,2],[0,1,-1,2],[0,1,2],[0,1,2,99]]:
		unit.moves.assign(bad)
		_check(not j.save_loadout(unit,0) and unit.loadouts==valid.loadouts,"拒绝非法或未解锁招式 "+str(bad))
	unit.moves.assign(valid.moves)
	unit.relay = "undertow"
	_check(not j.save_loadout(unit,0) and unit.loadouts==valid.loadouts,"拒绝其他家族接力")
	unit.erase("relay")
	for bad in [null,[{},{}],["bad",{},{}],[{"moves":[0,1,2,8],"relay":"watch"},{},{}],
			[{"moves":[0.5,1,2,3],"relay":"watch"},{},{}],[{"moves":[0,1,2,3],"relay":"undertow"},{},{}]]:
		var data: Dictionary = JSON.parse_string(original)
		data.party[0].loadouts = bad
		_write(JSON.stringify(data))
		var restored := _read()
		_check(restored.loaded and restored.error.contains("备用") and restored.party[0]==valid,"损坏配招回退 "+str(bad))
	_write(original)
	unit.level = 20
	Growth.ensure(unit)
	unit.moves.assign([1,3,6,7])
	_check(not j.save_loadout(unit,0) and unit.loadouts==valid.loadouts,"四招不能全部消耗 EP")
	unit.moves.assign([2,1,3,8])
	_check(j.save_loadout(unit,1),"防御可为唯一 0 EP")
	unit.loadouts[1].moves[0] = 6
	var old: Array = unit.moves.duplicate()
	_check(not j.apply_loadout(unit,1) and unit.moves==old and not unit.has("relay"),"应用前重新检查合法性")
	_check(not j.save() and FileAccess.get_file_as_string(path)==original,"非法配招不覆盖健康原件")
	return true


func _storage() -> bool:
	var j := _read()
	var twin: Dictionary = j.party[0].duplicate(true)
	twin.loan = false
	j.storage = [twin,_unit("reed"),twin.duplicate(true),_unit("crag")]
	j.collect_evolutions()
	var second: Dictionary = j.storage[2]
	_check(twin==second and not is_same(twin,second) and j.family_counts().ember==3,"同名同数值独立个体")
	_check(j.exchange_units(0,2) and j.save_preset(1) and j.exchange_units(0,2) and j.save_preset(0),"跨仓阵容预设")
	var original := j.storage.duplicate()
	for order in [[0,1],[0,1,2,3],[0,0,1,2],[0,1,2,4],[-1,2,3,0],[1.1,2,3,0],[true,2,3,0]]:
		_check(not j.organize_storage(order) and j.storage==original and is_same(j.storage[2],second),"拒绝无效排列 "+str(order))
	var box := j.storage
	_check(j.organize_storage([2,1,0,3]) and is_same(box,j.storage) and is_same(j.storage[0],second)
			and is_same(j.storage[2],twin) and is_same(j.presets[1][0],second),"同数值仍按对象位置重排")
	_check(j.save_loadout(second,2) and j.save() and not twin.has("loadouts"),"配招只保存在目标个体")
	var copy := _read()
	_check(is_same(copy.presets[1][0],copy.storage[0]) and copy.apply_preset(1) and copy.party[0].has("loadouts")
			and not copy.party[0].loan and copy.apply_preset(0) and copy.party[0].loan,"整理后预设和配招仍可寻回")
	return true


func _key(view, code: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.echo = echo
	if view is Party: view.handle_input(event)
	else: view.handle(event)


func _click(view, rect: Rect2, double := false) -> void:
	var event := InputEventMouseButton.new()
	event.pressed = true
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = rect.get_center()
	event.double_click = double
	if view is Party: view.handle_input(event)
	else: view.handle(event)


func _menus() -> bool:
	var j := _read()
	j.storage = [_unit("ex07",12),_unit("ex26",3),_unit("ex07",6),_unit("ex45",7),_unit("ember",16)]
	j.collect_evolutions()
	var selected: Dictionary = j.storage[0]
	selected.favorite = true
	j.storage[1].favorite = true
	var old := j.storage.duplicate()
	var writes := []
	var p := Party.new()
	root.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.browse(j)
	p.changed.connect(func(): writes.append(j.save()))
	_key(p,KEY_TAB)
	_key(p,KEY_U)
	_check(p.duplicates and p.visible_slots==[0,2,4] and writes.is_empty(),"重复家族包括出战队员，不修改仓库")
	_click(p,p.FILTER_STAR)
	_check(p.visible_slots==[0],"重复家族与收藏叠加")
	_click(p,p.ARRANGE)
	_check(p.sort_panel==null and not p.note.is_empty(),"单一匹配不打开整理")
	_click(p,p.RESET)
	_check(not p.duplicates and not p.catalog.favorites and p.visible_slots.size()==5,"重置全部筛选")
	_click(p,p.DUPLICATES)
	_key(p,KEY_L)
	_key(p,KEY_2)
	_check(p.sort_panel.order==[2,1,0,3,4] and j.storage==old,"预览仅对匹配仓位按等级排序")
	_key(p,KEY_ESCAPE)
	_check(p.sort_panel==null and writes.is_empty() and j.storage==old,"取消整理无副作用")
	_click(p,p.ARRANGE)
	_click(p,p.sort_panel._tab(1))
	_click(p,p.sort_panel.REVERSE)
	_check(p.sort_panel.order==[4,1,0,3,2],"倒序不改变隐藏仓位")
	_key(p,KEY_X)
	_key(p,KEY_ENTER,true)
	_click(p,p.sort_panel.APPLY)
	_check(p.sort_panel==null and writes==[true] and is_same(j.storage[p.index],selected)
			and p.index==2 and is_same(old[1],j.storage[1]) and is_same(old[3],j.storage[3])
			and _read().storage==j.storage,"确认只写一次，仍选中原伙伴")
	_key(p,KEY_L)
	_key(p,KEY_2)
	_key(p,KEY_X)
	j.storage.append(_unit("ray",1))
	_key(p,KEY_ENTER)
	_check(p.sort_panel!=null and p.sort_panel.changes==0 and writes.size()==1 and j.storage.size()==6,"名单变化拒绝过期预览")
	_key(p,KEY_ESCAPE)
	_key(p,KEY_I)
	var view = p.detail
	_key(p,KEY_K)
	_check(view.page==view.Page.LOADOUTS and is_same(view.unit,selected),"培养打开同一个体的配招组")
	_key(p,KEY_ENTER)
	_check(writes.size()==1 and not selected.has("loadouts"),"空组不可应用")
	var original: Array = selected.moves.duplicate()
	_click(p,view.STORE)
	_check(writes==[true,true] and _read().storage[2].loadouts[0].moves==original,"鼠标保存本组")
	_key(p,KEY_J)
	_key(p,KEY_2)
	_key(p,KEY_ENTER)
	_click(p,view.MOVES)
	_key(p,KEY_1)
	_key(p,KEY_DOWN)
	_key(p,KEY_ENTER)
	_check(selected.moves!=original and selected.relay==Relay.pool(selected.id)[1] and writes.size()==4,"主动与接力各自更换")
	_click(p,view.LOADOUTS)
	_key(p,KEY_S)
	_key(p,KEY_ENTER,true)
	_check(view.confirming and selected.loadouts[0].moves==original and writes.size()==4,"覆盖需再次确认")
	_key(p,KEY_ESCAPE)
	_check(not view.confirming and view.page==view.Page.LOADOUTS and writes.size()==4,"取消覆盖")
	_key(p,KEY_2)
	_key(p,KEY_S)
	_click(p,view._setup_box(0))
	_click(p,view.EQUIP)
	_check(selected.moves==original and selected.relay==Relay.pool(selected.id)[0] and writes.size()==6
			and _read().storage[2].moves==original,"一键恢复四招和接力")
	_key(p,KEY_2)
	_click(p,view.STORE)
	_click(p,view.EQUIP,true)
	_check(view.confirming and writes.size()==6,"双击不能跨过覆盖确认")
	_click(p,view.EQUIP)
	_check(not view.confirming and writes.size()==7 and selected.loadouts[1].moves==original,"确认覆盖第 2 组")
	_key(p,KEY_3)
	_key(p,KEY_S)
	_key(p,KEY_ESCAPE)
	_check(p.detail==null and writes.size()==8 and not writes.has(false) and _read().storage[2]==selected,
			"三组保存后回到仓库")
	p.free()
	return true


class Labels:
	var boxes: Array[Rect2] = []
	var text := PackedStringArray()
	var issue := ""

	func add(label: String, at: Vector2, font: Font, px: int) -> void:
		var dims := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var rect := Rect2((at-dims/2).round(),dims)
		if not Rect2(0,0,1280,720).encloses(rect): issue = "越界 "+label
		for i in boxes.size():
			if boxes[i].intersects(rect): issue = text[i]+" 重叠 "+label
		boxes.append(rect)
		text.append(label)


class GrowthScreen:
	extends "res://ui/growth_view.gd"
	var labels: Labels
	func _draw() -> void:
		labels = Labels.new()
		super()
	func caption(text: String, at: Vector2, px: int, ink: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.add(text,at,face if face else heavy,px)
		super(text,at,px,ink,face,stroke,outline)


class PartyScreen:
	extends "res://ui/party_view.gd"
	var labels: Labels
	func _draw() -> void:
		labels = Labels.new()
		super()
	func caption(text: String, at: Vector2, px: int, ink: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.add(text,at,face if face else heavy,px)
		super(text,at,px,ink,face,stroke,outline)


class SortScreen:
	extends "res://ui/warehouse_sort.gd"
	var labels: Labels
	func _draw() -> void:
		labels = Labels.new()
		super()
	func caption(text: String, at: Vector2, px: int, ink: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.add(text,at,face if face else heavy,px)
		super(text,at,px,ink,face,stroke,outline)


func _labels(panel, title: String) -> String:
	panel.queue_redraw()
	await process_frame
	await process_frame
	_check(not panel.labels.text.is_empty() and panel.labels.issue.is_empty(),title+" "+panel.labels.issue)
	return " ".join(panel.labels.text)


func _layout() -> bool:
	var j := _read()
	for id in Species.WILD:
		var member := _unit(id)
		member.nickname = "飞过海峡的风铃鸟"
		member.favorite = true
		member.gear = "surge"
		j.storage.append(member)
	j.collect_evolutions()
	var view := GrowthScreen.new()
	root.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for member in j.storage:
		var pool := Relay.pool(member.id)
		for i in 3:
			member.moves.assign(SETS[i])
			member.relay = pool[i%pool.size()]
			_check(j.save_loadout(member,i),"准备版面 "+member.id)
		view.show_unit(member,j)
		_key(view,KEY_K)
		var text := await _labels(view,"三组配招 "+member.id)
		_check(text.contains("0 EP") and text.contains("应用此组") and text.contains(Relay.info(pool[0]).name)
				and text.contains(view.skills[8].name),"可见免费招式、专属、接力 "+member.id)
	_key(view,KEY_S)
	await _labels(view,"覆盖确认")
	view.free()
	var panel := PartyScreen.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.browse(j)
	_key(panel,KEY_TAB)
	_key(panel,KEY_U)
	var label := await _labels(panel,"重复家族筛选")
	_check(label.contains("同族 2 只") and panel.visible_slots.size()==2,"同族数量含两名借用个体")
	_key(panel,KEY_Z)
	var sort := SortScreen.new()
	root.add_child(sort)
	sort.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sort.open(j,panel.visible_slots,panel.catalog)
	for i in 4:
		_key(sort,KEY_1+i)
		await _labels(sort,"整理规则 "+str(i))
	_key(sort,KEY_PAGEUP)
	_check(sort.page==23 and sort.slots.size()==120,"整理预览环绕至末页")
	await _labels(sort,"整理最后一页")
	sort.free()
	j.dive = _sample()
	_key(panel,KEY_L)
	_key(panel,KEY_I)
	var locked := await _labels(panel,"远征期间只读")
	_check(panel.detail==null and panel.sort_panel==null and locked.contains("锁定"),"远征途中不能进入管理")
	_check(not panel.inspect_unit(true,0) and not panel.inspect_unit(false,0),"远征时从指定个体入口也不能改动配招")
	var exits := []
	panel.closed.connect(func(): exits.append(true))
	_key(panel,KEY_ESCAPE,true)
	_click(panel,panel.DETAILS)
	_check(exits.is_empty(),"按键重复和误触不会关闭远征提示")
	_click(panel,panel.LOCK_BACK)
	_check(exits.size()==1,"点击提示框内按钮返回")
	_key(panel,KEY_ESCAPE)
	_check(exits.size()==2,"Esc 返回")
	panel.free()
	return true
