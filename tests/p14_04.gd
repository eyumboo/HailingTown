extends SceneTree
## 雾礁岛 V16、药店、装备及战斗库存。每轮只读写本进程创建的独立旅行档。
const Journey := preload("res://core/journey.gd")
const Gear := preload("res://core/gear.gd")
const Supplies := preload("res://core/supplies.gd")
const Icons := preload("res://ui/supply_icons.gd")
const Runner := preload("res://battle/runner.gd")
const ARCHIVES := [3,4,5,6,9,10,11,12,13]
const FILES := ["",".tmp",".bak"]
const GOODS := ["tonic","group","cleanse","net","lure"]
const ISLAND_GEAR := ["coil","boots","shade","valve","axle","surge"]
const INITIAL := {"potion":3,"revive":1,"crystal":0,"chest":1}
var path := "user://p14-04-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var checks := 0
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(1404)
	var files := FILES.duplicate()
	for n in ARCHIVES: files.append(".p%d.bak" % n)
	for suffix in files:
		if FileAccess.file_exists(path+suffix):
			quit(2)
			return
	for test: Callable in [_maps,_legacy,_recovery,_inventory,_medicine,_battle,_gear,_pharmacy,_satchel,_workshop]:
		if await test.call() != true:
			errors += 1
			printerr("未完成检查 ",test.get_method())
		for suffix in files:
			if FileAccess.file_exists(path+suffix):
				_check(DirAccess.remove_absolute(path+suffix)==OK,"清理本次测试 "+suffix)
	print("P14_04 checks=%d errors=%d" % [checks,errors])
	quit(0 if errors==0 else 1)


func _check(condition: bool, name: String) -> void:
	checks += 1
	if not condition:
		errors += 1
		printerr("FAIL ",name)


func _read() -> Journey:
	var j := Journey.new()
	j.restore(path)
	return j


func _write(text: String, suffix := "") -> void:
	var file := FileAccess.open(path+suffix,FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _member(id: String) -> Dictionary:
	var unit := Journey.Species.make(id)
	unit.level = 20
	Journey.Growth.ensure(unit)
	return unit


func _maps() -> bool:
	var j := _read()
	_check(Journey.VERSION==17 and not j.loaded and j.bag==INITIAL and j.save(),"新档四个旧键")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(raw.version==17 and raw.bag.size()==4 and raw.cooldowns.size()==43,"新档 V17")
	_check(Journey.ISLAND_ZONES==["train","depot","magnet","rail","pump","grid","core"],"岛线编号")
	var points := {"town":j.feet}
	j.party[1].hp = 1
	for i in range(1,Journey.ZONES.size()):
		var region: String = Journey.ZONES[i]
		j.travel_to(region)
		_check(j.zone==region and j.meadow and j.cooldowns.is_empty() and j.party[1].hp==1,"首次到达 "+region)
		j.feet = Vector2(282.25+(i%16)*75,194.75+i*17)
		points[region] = j.feet
		j.cooldowns.ray = i*0.75+0.125
		j.marks["visit_"+region] = true
		_check(j.save(),"存档 "+region)
		j = _read()
		_check(j.loaded and j.error=="" and j.zone==region and j.positions==points and j.feet==points[region]
				and j.cooldowns.ray==i*0.75+0.125 and j.marks["visit_"+region],"在原区继续 "+region)
	j.travel_to("other")
	_check(j.zone=="hourtemple" and j.positions==points,"未知分区无副作用")
	for i in range(1,Journey.ZONES.size()):
		j.zone = Journey.ZONES[i]
		_check(j.cooldowns.ray==i*0.75+0.125 and j.marks.has("visit_"+j.zone),"分区冷却独立 "+j.zone)
	j.feet = Vector2(621,472)
	j.travel_to("town")
	_check(j.positions.hourtemple==Vector2(621,472) and j.positions.skytemple==points.skytemple and j.positions.sanctum==points.sanctum and j.positions.hangar==points.hangar
			and j.party[1].hp==j.party[1].max_hp,"离区更新坐标，回镇恢复")
	for region in Journey.ZONES:
		j.zone = region
		_check(j.cooldowns.is_empty(),"回镇清除冷却 "+region)
	return true


func _legacy() -> bool:
	var j := _read()
	j.travel_to("meadow")
	j.party[0].hp = 13
	j.cooldowns.ray = 7.5
	_check(j.save(),"生成旧版字段样本")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	raw.erase("positions")
	for id in Journey.ISLAND_ZONES+Journey.RIDGE_ZONES+Journey.BAY_ZONES+Journey.SKY_ZONES+Journey.AMBER_ZONES: raw.cooldowns.erase(id)
	for version in range(9,0,-1):
		raw.version = version
		match version:
			8: raw.erase("presets")
			7:
				for unit in raw.party: unit.erase("loan")
			6:
				for key in ["marks","tracked","gear_bag","coins"]: raw.erase(key)
			5: raw.erase("records")
			3:
				for key in ["bag","vault"]: raw.erase(key)
				raw.cooldowns.erase("vault")
				for unit in raw.party: unit.erase("stage")
			2:
				for key in ["zone","seen","trainer_won"]: raw.erase(key)
				raw.cooldowns = raw.cooldowns.meadow
			1:
				raw.erase("boss_won")
				raw.party = [["ember",13],["tide",30]]
		var text := JSON.stringify(raw)
		var desc := "V%d 到 V17 " % version
		_write(text)
		j = _read()
		_check(j.loaded and j.error=="" and j.party[0].hp==13 and j.cooldowns.ray==7.5
				and j.positions=={"meadow":j.feet} and j.save(),desc+"原地恢复并保存")
		var archive := path+".p%d.bak" % ARCHIVES[version-1]
		_check(FileAccess.file_exists(archive) and FileAccess.get_file_as_string(archive)==text,desc+"原件逐字一致")
		var fresh: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		_check(fresh.version==17 and fresh.cooldowns.size()==43 and fresh.bag.size()==4,desc+"补齐分区，保留四键")
		j = _read()
		j.use_item("chest")
		_check(j.bag.crystal==int(version==4) and j.bag.chest==0 and j.bag.potion==5 and j.bag.revive==2
				and j.save() and _read().bag==j.bag,desc+"只折算 V4 旧箱，不重复赠送")
	return true


func _recovery() -> bool:
	var j := _read()
	j.travel_to("meadow")
	j.marks.visit_meadow = true
	j.cooldowns.spark = 3
	_check(j.save(),"准备恢复样本")
	var good := FileAccess.get_file_as_string(path)
	var raw: Dictionary = JSON.parse_string(good)
	var prior := raw.duplicate(true)
	prior.version = 9
	prior.erase("positions")
	for key in Journey.ISLAND_ZONES+Journey.RIDGE_ZONES+Journey.BAY_ZONES+Journey.SKY_ZONES+Journey.AMBER_ZONES: prior.cooldowns.erase(key)
	var legacy := JSON.stringify(prior)
	_write(legacy,".bak")
	_write("broken")
	j = _read()
	_check(j.loaded and j.cooldowns.spark==3 and j.positions=={"meadow":j.feet} and j.error!="","从 V9 备用档恢复")
	_check(j.save() and FileAccess.get_file_as_string(path+".p13.bak")==legacy,"备用档升级保留 V9 原件")
	var migrated := FileAccess.get_file_as_string(path)
	j.positions.rail = Vector2(INF,1)
	_check(not j.save() and FileAccess.get_file_as_string(path)==migrated,"非法坐标不能损伤主档")
	_write(good,".bak")
	for pair in [["version",Journey.VERSION+1],["zone","missing"],["positions",null],["positions",{"train":[2]}],
			["positions",{"pump":[1,"0"]}],["positions",{"other":[0,0]}],["cooldowns",{}],
			["marks",{"visit_grid":1}],["marks",{"visit_core":false}],["gear_bag",{"invalid":1}],
			["bag",{}],["bag",INITIAL.merged({"tonic":-1})],["bag",INITIAL.merged({"net":0.25})],
			["bag",INITIAL.merged({"lure":"9223372036854775808"})]]:
		var damaged := raw.duplicate(true)
		damaged[pair[0]] = pair[1]
		_write(JSON.stringify(damaged))
		j = _read()
		_check(j.loaded and j.error!="" and j.marks.visit_meadow and j.bag==INITIAL,"异常字段恢复 "+str(pair))
	_check(j.save() and FileAccess.get_file_as_string(path+".p13.bak")==legacy,"保留迁移前档")
	_write("bad")
	_write("bad2",".bak")
	j = _read()
	_check(not j.loaded and not j.save() and FileAccess.get_file_as_string(path)=="bad"
			and FileAccess.get_file_as_string(path+".bak")=="bad2","坏档不覆盖")
	return true


func _inventory() -> bool:
	var j := _read()
	for id in GOODS:
		_check(Supplies.count(j.bag,id)==0 and not j.use_item(id,0).is_empty() and j.bag==INITIAL,"缺键 "+id)
	for n in [null,false,-2,"3",0.9]: _check(Supplies.count({"tonic":n},"tonic")==0,"异常库存 "+str(n))
	for id in ["chest","crystal","invalid"]: _check(not j.buy_item(id),"拒售 "+id)
	for qty in [-1,0,Journey.MAX_COUNT]: _check(not j.buy_item("group",qty),"拒绝件数 "+str(qty))
	_check(j.coins==120 and j.bag==INITIAL,"无效订单不扣币")
	_check(Supplies.SHOP==["potion","revive"]+GOODS and j.grant(1000),"药店目录")
	for id in Supplies.SHOP:
		var prior := j.coins
		var held := Supplies.count(j.bag,id)
		_check(j.buy_item(id,3) and j.coins==prior-Supplies.DATA[id].price*3 and j.bag[id]==held+3,"购入 "+id)
	j.coins = Supplies.DATA.lure.price
	_check(j.buy_item("lure") and j.coins==0 and not j.buy_item("lure") and j.bag.lure==4,"余额用尽")
	j.coins = Journey.MAX_COUNT
	j.bag.net = Journey.MAX_COUNT-1
	_check(not j.buy_item("net",2) and j.coins==Journey.MAX_COUNT and j.bag.net==Journey.MAX_COUNT-1,"拒绝溢出订单")
	_check(j.buy_item("net") and not j.buy_item("net") and j.bag.net==Journey.MAX_COUNT,"堆叠上界")
	j.bag.other = 9007199254740993
	_check(j.save() and _read().bag==j.bag and _read().coins==j.coins,"保留超大整数及未知道具")
	j.bag.potion = Journey.MAX_COUNT
	j.use_item("chest")
	_check(j.bag.chest==1 and j.bag.revive==4,"溢出时整箱不动")
	j.bag = INITIAL.duplicate()
	j.use_item("chest")
	_check(j.bag=={"potion":5,"revive":2,"crystal":0,"chest":0},"旧箱只给原两种药")
	return true


func _medicine() -> bool:
	var j := _read()
	j.party.append(_member("crag"))
	j.storage.append(_member("oat"))
	j.collect_evolutions()
	j.heal()
	for id in GOODS: j.bag[id] = 3
	var unit: Dictionary = j.party[2]
	unit.hp = 1
	j.use_item("tonic",2)
	_check(unit.hp==151 and j.bag.tonic==2,"高级回血药恢复 150")
	unit.hp = unit.max_hp-3
	j.use_item("tonic",2)
	j.use_item("tonic",2)
	j.use_item("tonic",-1)
	j.use_item("tonic",3)
	_check(unit.hp==unit.max_hp and j.bag.tonic==1,"满血或无效目标不扣")
	j.party[1].hp = 0
	j.storage[0].hp = 2
	j.use_item("tonic",1)
	j.use_item("group")
	_check(j.bag.tonic==1 and j.bag.group==3,"倒下或在仓库不能治疗")
	j.party[0].hp -= 2
	unit.hp = 1
	j.use_item("group")
	_check(unit.hp==41 and j.party[0].hp==j.party[0].max_hp and j.bag.group==2
			and j.party[1].hp==0 and j.storage[0].hp==2,"群体治疗只影响随行存活者")
	for id in Supplies.BATTLE_ONLY:
		j.use_item(id,0)
		_check(j.bag[id]==3,"战斗外不可消耗 "+id)
	return true


func _wild(j: Journey, stock: Dictionary) -> Runner:
	var runner := Runner.new()
	runner.start_wild(j.party,"crag")
	runner.bind_bag(stock)
	for turn in 60:
		if runner.phase=="choice": break
		runner.advance(5)
	_check(runner.phase=="choice","野战进入选择")
	return runner


func _battle() -> bool:
	var j := _read()
	j.party[0].level = 20
	Journey.Growth.ensure(j.party[0])
	j.collect_evolutions()
	j.party[0].hp = 30
	for inventory in [{},INITIAL.duplicate()]:
		var empty := _wild(j,inventory)
		for id in ["tonic","group","cleanse"]:
			_check(not empty.special(id,0).enabled and not empty.submit_special(id,0),"缺少战斗道具 "+id)
		for id in ["net","lure"]:
			_check(not empty.set_bell(id) and empty.snapshot().bell=="","缺铃回退 "+id)
		j.settle_supplies(inventory,inventory)
		_check(j.bag==INITIAL and inventory.size() in [0,4],"无消耗不写入新品键")
	for id in GOODS: j.bag[id] = 1
	for id in ["tonic","group","lure","net"]:
		var stock := j.bag.duplicate()
		var duel := _wild(j,stock)
		if id in ["net","lure"]:
			_check(duel.set_bell(id) and duel.snapshot().bell==id and stock[id]==1,"预选不扣 "+id)
			_check(duel.submit(5) and not duel.submit(5) and duel.snapshot().bell=="","投掷一次 "+id)
		else:
			_check(duel.special(id,0).enabled and stock[id]==1,"预览不扣 "+id)
			_check(duel.submit_special(id,0) and not duel.submit_special(id,0),"战斗使用一次 "+id)
		_check(stock[id]==0 and j.bag[id]==1,"战斗仅更改副本 "+id)
		j.settle_supplies(j.bag,stock)
		_check(j.bag[id]==0,"结算扣减 "+id)
	var before := j.bag.duplicate()
	j.bag.potion += 2
	j.settle_supplies(before,{"potion":1,"revive":5})
	_check(j.bag.potion==3 and j.bag.revive==1 and j.bag.cleanse==0 and j.bag.chest==1,"保留掉落、不增发、缺键安全")
	j.settle_supplies({"potion":19,"net":1},{})
	_check(j.bag.potion==0 and j.bag.net==0 and j.save() and _read().bag==j.bag,"扣减不为负，存档一致")
	return true


func _gear() -> bool:
	var j := _read()
	_check(Gear.IDS.size()==38 and Gear.IDS.slice(20,26)==ISLAND_GEAR and Gear.DATA.size()==38,"六件装备追加")
	j.storage.append(_member("reed"))
	j.collect_evolutions()
	j.grant(5000)
	for i in Gear.IDS.size():
		var id: String = Gear.IDS[i]
		var sold := i<10 or i in [20,21] or i>=26
		var balance := j.coins
		_check(Gear.index(id)==i and (Gear.DATA[id].price>0)==sold and j.buy_gear(id)==sold
				and j.coins==balance-Gear.DATA[id].price,"可售与来源 "+id)
		if i<20: continue
		if not sold: _check(j.grant(0,id),"获得 "+id)
		_check(j.wear(j.storage[0],id) and not j.wear(j.storage[0],id) and not j.gear_bag.has(id),"穿戴 "+id)
		_check(j.save() and _read().storage[0].gear==id,"仓库穿戴保存 "+id)
		_check(j.wear(j.storage[0],"") and j.gear_bag[id]==1 and not j.wear({},id),"归还 "+id)
	for id in ISLAND_GEAR+GOODS:
		var tex := Icons.icon(id)
		_check(tex!=null and tex.get_size()==Vector2(100,100) and is_same(tex,Icons.icon(id)),"图标 "+id)
	return true


# 记录实际传给字体的文本，确认浮层单独检测，避免将被遮住的底层文字算入。
class Labels:
	var boxes: Array[Rect2] = []
	var text := PackedStringArray()
	var issue := ""

	func add(label: String, at: Vector2, font: Font, px: int) -> void:
		var dim := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var rect := Rect2((at-dim/2).round(),dim)
		if not Rect2(0,0,1280,720).encloses(rect): issue = "越界 "+label
		for i in boxes.size():
			if rect.intersects(boxes[i]): issue = text[i]+" 重叠 "+label
		boxes.append(rect)
		text.append(label)


class Pharmacy:
	extends "res://ui/pharmacy.gd"
	var labels: Labels
	func _draw() -> void:
		labels = Labels.new()
		super()
	func _confirm() -> void:
		labels = Labels.new()
		super()
	func caption(text: String, at: Vector2, px: int, ink: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.add(text,at,face if face else heavy,px)
		super(text,at,px,ink,face,stroke,outline)


class Satchel:
	extends "res://ui/satchel.gd"
	var labels: Labels
	func _draw() -> void:
		labels = Labels.new()
		super()
	func caption(text: String, at: Vector2, px: int, ink: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.add(text,at,face if face else heavy,px)
		super(text,at,px,ink,face,stroke,outline)


class Workshop:
	extends "res://ui/outfitter.gd"
	var labels: Labels
	func _draw() -> void:
		labels = Labels.new()
		super()
	func _draw_confirm() -> void:
		labels = Labels.new()
		super()
	func caption(text: String, at: Vector2, px: int, ink: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.add(text,at,face if face else heavy,px)
		super(text,at,px,ink,face,stroke,outline)


func _measure(view, action: String) -> String:
	await process_frame
	await process_frame
	_check(not view.labels.text.is_empty() and view.labels.issue=="",action+" "+view.labels.issue)
	return " ".join(view.labels.text)


func _key(view, code: Key, echo := false, shift := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.echo = echo
	event.shift_pressed = shift
	view.handle(event)


func _click(view, box: Rect2, double := false, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.double_click = double
	event.position = box.get_center()
	view.handle(event)


func _pharmacy() -> bool:
	var j := _read()
	var view := Pharmacy.new()
	var closed := []
	view.closed.connect(func(): closed.append(true))
	root.add_child(view)
	view.open(j)
	for i in Supplies.SHOP.size():
		var id: String = Supplies.SHOP[i]
		_click(view,view._row(i))
		var labels := await _measure(view,"药店 "+id)
		_check(view.index==i and labels.contains(Supplies.DATA[id].desc),"选中药店详情 "+id)
	_key(view,KEY_3)
	_key(view,KEY_RIGHT,false,true)
	_check(view._id()=="tonic" and view.quantity==4,"Shift 调整不超过余额")
	_click(view,view.MINUS)
	_key(view,KEY_LEFT)
	_key(view,KEY_ENTER)
	_key(view,KEY_ENTER,true)
	_click(view,view.CONFIRM,true)
	_check(view.buying and view.quantity==2 and j.bag==INITIAL and j.coins==120,"确认前不扣款，过滤连发")
	await _measure(view,"药店确认")
	_click(view,view.CANCEL)
	_check(not view.buying and not FileAccess.file_exists(path),"取消不写档")
	_click(view,view.BUY)
	_click(view,view.CONFIRM)
	var saved := _read()
	_check(not view.buying and j.bag.tonic==2 and j.bag.size()==5 and j.coins==60
			and saved.loaded and saved.coins==60 and saved.bag==j.bag,"支付一次后立即存档")
	_key(view,KEY_TAB)
	_click(view,view.PLUS)
	_key(view,KEY_ENTER)
	j.coins = 0
	_key(view,KEY_ENTER)
	_check(view._id()=="net" and not view.buying and not j.bag.has("net") and j.coins==0,"确认时重查余额")
	j.coins = 60
	j.file_path = ""
	for code in [KEY_6,KEY_3]:
		_key(view,code)
		_key(view,KEY_ENTER)
		_key(view,KEY_ENTER)
		_check(view.note.contains("存档失败") and j.bag==saved.bag and j.coins==60 and _read().bag==saved.bag,
				"写盘失败回滚 "+view._id())
	j.coins = Journey.MAX_COUNT
	for id in Supplies.SHOP: j.bag[id] = Journey.MAX_COUNT
	_click(view,view.BUY)
	_check(not view.buying and view.note.contains("库存已满"),"满库存不收款")
	j.bag.tonic = 0
	view.quantity = view._limit()
	view.queue_redraw()
	await _measure(view,"药店极值库存与件数")
	_key(view,KEY_ENTER)
	await _measure(view,"药店极值确认")
	_key(view,KEY_ESCAPE)
	_check(closed.is_empty() and not view.buying,"Esc 先取消确认")
	_click(view,view.BACK)
	_check(closed.size()==1,"药店返回")
	view.free()
	return true


func _satchel() -> bool:
	var j := _read()
	for id in ["crag","ex18","ex44","ex45"]: j.party.append(_member(id))
	j.collect_evolutions()
	j.heal()
	j.party[0].hp = 1
	j.party[1].hp = 0
	j.party[2].hp = 1
	var view := Satchel.new()
	var uses := []
	var closed := []
	view.journey = j
	view.used.connect(func(): uses.append(j.save()))
	view.closed.connect(func(): closed.append(true))
	root.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_key(view,KEY_TAB)
	_key(view,KEY_ENTER)
	_check(view.item==4 and not view.targeting and uses.is_empty() and j.bag==INITIAL,"进阶页缺货不消费")
	_key(view,KEY_E)
	_check(view.item==7,"向后切换捕获铃")
	_key(view,KEY_Q)
	_check(view.item==4,"向前切回进阶药品")
	_click(view,view._tab(0))
	_click(view,view.BACK,false,MOUSE_BUTTON_WHEEL_UP)
	_check(view.item==7,"点击与滚轮跨分类")
	for id in GOODS: j.bag[id] = 2
	_key(view,KEY_5)
	_key(view,KEY_ENTER)
	_check(view.targeting and view.slot==0,"选择第一位可治疗伙伴")
	_key(view,KEY_ESCAPE)
	_check(not view.targeting and closed.is_empty(),"取消选择不关闭背包")
	_click(view,view._row(1))
	_check(uses.is_empty() and j.bag.tonic==2 and j.party[1].hp==0,"不可治疗倒下者")
	_click(view,view._row(2))
	_check(j.party[2].hp==151 and j.bag.tonic==1 and uses==[true],"点击队员使用高级药")
	_click(view,view._cell(5))
	_click(view,view._row(2))
	_check(uses.size()==1,"群体治疗不因选择队员触发")
	_click(view,view.APPLY)
	_click(view,view.APPLY,true)
	_check(j.party[0].hp==41 and j.party[1].hp==0 and j.party[2].hp==mini(191,j.party[2].max_hp)
			and j.bag.group==1 and uses==[true,true] and _read().bag==j.bag,"全队治疗一次并通知保存")
	for code in [KEY_7,KEY_8,KEY_9]:
		_key(view,code)
		_key(view,KEY_ENTER)
		_click(view,view.APPLY)
		_click(view,view._row(0))
		_check(uses.size()==2 and j.bag[Supplies.IDS[view.item]]==2,"战斗限定品不在背包消耗")
	for id in Supplies.IDS: j.bag[id] = Journey.MAX_COUNT
	for i in Supplies.IDS.size():
		_key(view,KEY_1+i)
		var labels := await _measure(view,"背包 "+Supplies.IDS[i])
		_check(view.item==i and labels.contains(Supplies.name_of(Supplies.IDS[i])),"快捷键 "+str(i+1))
	_key(view,KEY_I)
	_check(closed.size()==1,"背包返回")
	view.free()
	return true


func _workshop() -> bool:
	var j := _read()
	j.grant(500)
	j.storage.append(_member("reed"))
	j.collect_evolutions()
	var view := Workshop.new()
	var saves := []
	view.changed.connect(func(): saves.append(j.save()))
	root.add_child(view)
	view.setup(j,true)
	_check(view.stock_ids==range(10)+[20,21]+range(26,38),"24 件工坊装备")
	for i in view.SHOP_PAGE:
		_click(view,view._cell(i))
		_check(view.index==view.stock_ids[i],"工坊格 "+str(i))
	_check(view._id()=="boots","原商品页末格")
	_key(view,KEY_RIGHT)
	_check(view.index==26,"跳至战术商品首格")
	_key(view,KEY_PAGEDOWN)
	_check(view.index==0,"第二页首格翻页回到第一格")
	_click(view,view._cell(9))
	_key(view,KEY_RIGHT)
	_check(view.index==20,"跳过不可购买装备")
	await _measure(view,"工坊商品")
	_click(view,view.ACTION)
	await _measure(view,"工坊确认")
	_key(view,KEY_ENTER,true)
	_check(view.buying and saves.is_empty(),"工坊过滤连发")
	_key(view,KEY_ENTER)
	_check(j.gear_bag.coil==1 and j.coins==440 and saves==[true],"购入线圈护符")
	_key(view,KEY_TAB)
	_key(view,KEY_ENTER)
	_check(not view.shop and j.party[0].gear=="coil" and _read().party[0].gear=="coil","工坊穿戴")
	for i in ISLAND_GEAR.size():
		var id: String = ISLAND_GEAR[i]
		_click(view,view._cell(i))
		var labels := await _measure(view,"装备详情 "+id)
		_check(view.index==20+i and labels.contains(Gear.DATA[id].source),"装备途径 "+id)
	_click(view,view.BASE)
	_check(view.index==5,"基础装备页")
	_click(view,view.SPECIAL)
	_check(view.index==15,"机制装备页")
	_click(view,view.ISLAND)
	_check(view.index==25,"雾礁装备页")
	_key(view,KEY_TAB)
	_check(view.shop and view.index in view.stock_ids,"工坊切回有效商品")
	view.setup(j,false,j.storage[0])
	_key(view,KEY_PAGEUP)
	_check(view.index==26 and view.target==2,"仓库战术装备页")
	_key(view,KEY_PAGEUP)
	_check(view.index==20 and view.target==2,"仓库换装页")
	_key(view,KEY_H)
	_check(view.target==0,"定位穿戴者")
	_key(view,KEY_X)
	_key(view,KEY_Q)
	_key(view,KEY_ENTER)
	_check(not j.party[0].has("gear") and j.storage[0].gear=="coil" and _read().storage[0].gear=="coil"
			and saves==[true,true,true,true],"穿戴者转移至仓库并保存")
	view.free()
	return true
