extends SceneTree
## 装备与工坊。V8 同族副本按野外捕获处理，只有开局两只借用。

const Journey := preload("res://core/journey.gd")
const Gear := preload("res://core/gear.gd")
const Jobs := preload("res://core/commissions.gd")
const Growth := preload("res://battle/growth.gd")
const Duel := preload("res://battle/duel.gd")
const Outfit := preload("res://ui/outfitter.gd")
const Party := preload("res://ui/party_view.gd")
const STOCK := [0,1,2,3,4,5,6,7,8,9,20,21,26,27,28,29,30,31,32,33,34,35,36,37]
const ISLAND := ["coil","boots","shade","valve","axle","surge"]
const FILES := ["",".tmp",".bak",".p3.bak",".p4.bak",".p5.bak",".p6.bak",".p9.bak",".p10.bak"]
var path := "user://p11-04-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var checks := 0
var errors := 0
var writes := 0
var exits := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(1104)
	for suffix in FILES:
		if FileAccess.file_exists(path+suffix):
			quit(1)
			return
	for test: Callable in [_ledger,_carry,_limits,_recover,_jobs,_shop,_manage,_entry,_layout,_speed]:
		if await test.call() != true:
			errors += 1
			printerr("未执行完 ",test.get_method())
		for suffix in FILES:
			if FileAccess.file_exists(path+suffix):
				_check(DirAccess.remove_absolute(path+suffix)==OK,"清理本次测试 "+suffix)
	print("P11_04 checks=%d errors=%d" % [checks,errors])
	quit(0 if errors==0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _read() -> Journey:
	var j := Journey.new()
	j.restore(path)
	return j


func _write(data: String, suffix := "") -> void:
	var f := FileAccess.open(path+suffix,FileAccess.WRITE)
	f.store_string(data)
	f.close()


func _saved(j: Journey) -> void:
	writes += 1
	_check(j.save(),"操作后即时保存")


func _ledger() -> bool:
	var j := _read()
	_check(j.coins==120 and j.gear_bag.is_empty() and j.marks.is_empty() and j.tracked=="","初始资产与标记")
	_check(not j.grant(-1,"fang") and not j.grant(5,"unknown") and j.coins==120 and j.gear_bag=={},"错误发奖原子拒绝")
	_check(not j.buy_gear("") and not j.buy_gear("bad") and j.coins==120,"空标识与非目录商品")
	_check(Gear.IDS.size()==38 and Gear.IDS.slice(20,26)==ISLAND,"原目录后追加六件雾礁装备")
	_check(j.grant(5000) and j.coins==5120,"纯金币入账")
	for i in Gear.IDS.size():
		var id: String = Gear.IDS[i]
		var old := j.coins
		var price: int = Gear.DATA[id].price
		_check(Gear.index(id)==i and (price>0)==(i in STOCK),id+" 顺序与来源")
		_check(j.buy_gear(id)==(price>0) and j.coins==old-price and j.gear_bag.get(id,0)==int(price>0),
				id+" 商店仅出售有价商品")
		_check(j.grant(7,id) and j.coins==old-price+7 and j.gear_bag[id]==1+int(price>0),id+" 金币和装备一起发放")
		var u: Dictionary = j.party[0]
		var before := u.duplicate(true)
		_check(j.wear(u,id) and u.gear==id and j.gear_bag.get(id,0)==int(price>0),id+" 穿戴扣一件")
		_check(not j.wear(u,id) and not j.wear(u.duplicate(true),"") and not j.wear(u,"missing")
				and u.gear==id and j.gear_bag.get(id,0)==int(price>0),id+" 相同、伪造对象和无效装备均不改动")
		_check(j.wear(u,"") and u==before and j.gear_bag[id]==1+int(price>0) and not j.wear(u,""),
				id+" 卸下原样返还，不改变面板和成长")
	_check(not FileAccess.file_exists(path),"接口不直接存盘")
	j.coins = Gear.DATA.fang.price
	_check(j.buy_gear("fang") and j.coins==0 and not j.buy_gear("fang") and j.gear_bag.fang==3,"刚好买一件，不得透支")
	return true


func _carry() -> bool:
	var j := _read()
	var u: Dictionary = j.party[0]
	var twin := u.duplicate(true)
	if twin.has("loan"): twin.loan = false
	j.storage.append(twin)
	j.grant(0,"fang")
	j.grant(0,"plate")
	_check(not j.wear(u.duplicate(true),"fang") and j.gear_bag.fang==1,"内容相同的副本不属于队伍")
	_check(j.wear(twin,"fang") and not u.has("gear") and not j.wear(u,"fang"),"仓库同族独立，不抢占装备")
	_check(j.wear(twin,"plate") and j.gear_bag=={"fang":1} and twin.gear=="plate","单槽替换返还旧装备")
	_check(j.wear(u,"fang") and j.gear_bag=={} and j.exchange_units(0,0) and j.party[0].gear=="plate"
			and j.storage[0].gear=="fang","出入仓库装备随个体")
	j.party[0].nickname = "海铃"
	j.party[0].favorite = true
	Growth.award(j.party[0],486)
	j.collect_evolutions()
	_check(j.party[0].stage==1 and j.party[0].gear=="plate" and j.party[0].nickname=="海铃","升级进化装备保留")
	j.marks = {"任务/浮标-2":true,"field_box":true,"gift_crab":true}
	j.tracked = "watch"
	_check(j.save(),"装备写入")
	var restored := _read()
	_check(restored.loaded and restored.party==j.party and restored.storage==j.storage and restored.marks==j.marks
			and restored.tracked=="watch" and restored.coins==120 and restored.gear_bag.is_empty(),"保留穿戴、任务和金币")
	var duel := Duel.new()
	duel.start_wild(j.party,"reed")
	var state := duel.snapshot()
	state.outcome = "caught"
	state.teams[1][0].gear = "pearl"
	j.finish(state)
	_check(not j.party.back().has("gear") and j.party[0].gear=="plate" and j.gear_bag=={},"捕获不能复制对手装备")
	return true


func _limits() -> bool:
	var j := _read()
	j.coins = Journey.MAX_COUNT-1
	j.gear_bag = {"ring":9007199254740993,"bell":Journey.MAX_COUNT}
	_check(not j.grant(2,"plate") and not j.gear_bag.has("plate") and j.coins==Journey.MAX_COUNT-1,"金币溢出不发物品")
	_check(not j.grant(1,"bell") and j.coins==Journey.MAX_COUNT-1,"物品溢出不发金币")
	_check(j.grant(1,"plate") and j.save(),"金币上界")
	var loaded := _read()
	_check(loaded.coins==Journey.MAX_COUNT and loaded.gear_bag==j.gear_bag,"JSON 大整数精确恢复")
	j.gear_bag.fang = Journey.MAX_COUNT
	_check(not j.buy_gear("fang") and j.coins==Journey.MAX_COUNT,"溢出不扣款")
	_check(j.wear(j.party[0],"bell") and j.grant(0,"bell"),"满堆叠穿戴及补充")
	_check(not j.wear(j.party[0],"plate") and not j.wear(j.party[0],"") and j.party[0].gear=="bell"
			and j.gear_bag.plate==1,"旧装备无法退回时替换或卸下均拒绝")
	return true


func _recover() -> bool:
	var j := _read()
	j.grant(15,"conch")
	j.wear(j.party[1],"conch")
	j.marks["job_dress"] = true
	j.tracked = "dress"
	_check(j.save(),"健康装备档")
	var healthy := FileAccess.get_file_as_string(path)
	_write(healthy,".bak")
	for key in ["coins","gear_bag","marks","tracked","party_gear","storage_gear"]:
		var cases := []
		match key:
			"coins": cases = [null,-1,0.5,true,"12",9007199254740992,"9223372036854775808"]
			"gear_bag": cases = [null,[],{"invalid":1},{"fang":-1},{"fang":2.5},{"fang":false}]
			"marks": cases = [null,[],{"bad":false},{"bad":1},{"":true},{"x".repeat(129):true}]
			"tracked": cases = [null,[],true,"x".repeat(129),"bad\nmark"]
			_: cases = [null,12,"missing"]
		for bad in cases:
			var data: Dictionary = JSON.parse_string(healthy)
			if key=="party_gear": data.party[0].gear = bad
			elif key=="storage_gear":
				data.storage = [data.party[1].duplicate(true)]
				if data.storage[0].has("loan"): data.storage[0].loan = false
				data.storage[0].gear = bad
			else: data[key] = bad
			_write(JSON.stringify(data))
			var recovered := _read()
			_check(recovered.loaded and recovered.error.contains("备用") and recovered.party==j.party
					and recovered.coins==135 and recovered.tracked=="dress" and recovered.marks==j.marks,"损坏字段回退 "+key)
	var legacy: Dictionary = JSON.parse_string(healthy)
	legacy.version = 6
	for unit in legacy.party: unit.erase("loan")
	for key in ["coins","gear_bag","marks","tracked","positions","presets"]: legacy.erase(key)
	for zone in Journey.ISLAND_ZONES+Journey.RIDGE_ZONES+Journey.BAY_ZONES+Journey.SKY_ZONES+Journey.AMBER_ZONES: legacy.cooldowns.erase(zone)
	legacy.party[1].erase("gear")
	_check(legacy.cooldowns.size()==5 and not legacy.party[1].has("gear"),"V6 样本保持五区和无装备格式")
	var original := JSON.stringify(legacy)
	_write(original,".bak")
	_write("{")
	var migrated := _read()
	_check(migrated.loaded and migrated.error.contains("备用") and migrated.coins==120 and migrated.gear_bag=={}
			and migrated.save() and FileAccess.get_file_as_string(path+".p10.bak")==original,"从 V6 备用档升级并保留健康原件")
	migrated.grant(5,"conch")
	_check(migrated.save() and _read().coins==125 and FileAccess.get_file_as_string(path+".p10.bak")==original,
			"再次保存不覆盖初始备份")
	_write("not-json")
	_write("{}",".bak")
	var broken := _read()
	_check(not broken.loaded and not broken.save() and FileAccess.get_file_as_string(path)=="not-json","双档损坏保留原件")
	return true


func _jobs() -> bool:
	var j := _read()
	j.marks.board = true
	Jobs.act(j,"dress")
	_check(j.tracked=="dress" and j.buy_gear("fang") and j.save(),"接取穿戴委托并购买")
	j = _read()
	_check(j.coins==20 and j.tracked=="dress" and Jobs.status(j,"dress")=="进行中","购买不直接完成穿戴委托")
	_check(j.wear(j.party[1],"fang") and Jobs.status(j,"dress")=="可领取","真正穿戴后达标")
	Jobs.act(j,"dress")
	_check(j.tracked=="" and j.save(),"领取后取消追踪")
	j = _read()
	var balance := j.coins
	_check(Jobs.act(j,"dress")=="" and j.coins==balance and j.party[1].gear=="fang" and j.marks.paid_dress,
			"委托重读不重发")
	var cache: String = Jobs.TREASURE.keys().filter(func(key):return Jobs.TREASURE[key][1]!="").front()
	var loot: Array = Jobs.TREASURE[cache]
	Jobs.inspect(j,cache)
	_check(j.coins==balance+loot[0] and j.gear_bag[loot[1]]==1 and j.marks[cache] and j.save(),"探索奖励与领取标记同步保存")
	j = _read()
	Jobs.inspect(j,cache)
	_check(j.gear_bag[loot[1]]==1 and j.coins==balance+loot[0],"拾取后重读不重复发放")
	return true


func _send(panel, event: InputEvent) -> void:
	if panel is Party: panel.handle_input(event)
	else: panel.handle(event)


func _key(panel, code: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.echo = echo
	_send(panel,event)


func _click(panel, box: Rect2, double := false) -> void:
	var event := InputEventMouseButton.new()
	event.position = box.get_center()
	event.pressed = true
	event.button_index = MOUSE_BUTTON_LEFT
	event.double_click = double
	_send(panel,event)
	event.pressed = false
	_send(panel,event)


func _show(panel: Control, j: Journey) -> void:
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	writes = 0
	exits = 0
	panel.changed.connect(_saved.bind(j))
	panel.closed.connect(func(): exits+=1)


func _shop() -> bool:
	var j := _read()
	var view := Outfit.new()
	_show(view,j)
	view.setup(j,true)
	_check(view.stock_ids==STOCK,"工坊展示原商品和十二件战术装备")
	for i in [10,11]:
		_click(view,view._cell(i))
		_check(view.index==STOCK[i] and view._id()==ISLAND[i-10],"工坊末行商品 "+str(i))
	_key(view,KEY_RIGHT)
	_check(view.index==26,"战术装备第二页")
	_click(view,view._cell(11))
	_check(view.index==37,"新商品末格")
	_key(view,KEY_RIGHT)
	_check(view.index==0,"在售商品末格回到首格")
	_key(view,KEY_ENTER)
	_check(view.buying and j.coins==120 and writes==0,"第一次确认不扣款")
	_key(view,KEY_RIGHT)
	_key(view,KEY_ENTER,true)
	_click(view,view.ACTION)
	_check(view.index==0 and view.buying and writes==0,"确认框拦截重复按键和原按钮连点")
	_key(view,KEY_ESCAPE)
	_check(not view.buying and exits==0,"取消购买仍在店内")
	_click(view,view._cell(2))
	_key(view,KEY_ENTER)
	_check(not view.buying and view.note.contains("还差") and j.coins==120,"余额不足")
	_click(view,view._cell(1))
	_click(view,view.ACTION)
	_click(view,view.CANCEL)
	_check(not view.buying and j.coins==120 and j.gear_bag=={},"鼠标取消无交易")
	_click(view,view.ACTION)
	_click(view,view.CONFIRM)
	_click(view,view.CONFIRM,true)
	_check(writes==1 and _read().coins==20 and j.gear_bag=={"lens":1},"鼠标确认仅扣一次")
	_click(view,view.SWITCH)
	_check(not view.shop and view.index==1,"买完直接进入对应装备")
	_key(view,KEY_ENTER)
	_check(writes==2 and _read().party[0].gear=="lens" and j.gear_bag=={},"在工坊内完成穿戴")
	_click(view,view.ACTION)
	_check(writes==3 and _read().gear_bag=={"lens":1} and not j.party[0].has("gear"),"卸下返还")
	_click(view,view.SPECIAL)
	_key(view,KEY_TAB)
	_check(view.shop and view.index<10,"机制装备不可带回商店购买")
	j.grant(180)
	_key(view,KEY_ENTER)
	_key(view,KEY_ENTER)
	_check(writes==4 and j.coins==100 and _read().gear_bag=={"lens":1,"fang":1},"键盘二次确认购买")
	j.grant(Gear.DATA.coil.price)
	_click(view,view._cell(10))
	_key(view,KEY_ENTER)
	_key(view,KEY_ENTER)
	_key(view,KEY_TAB)
	_check(not view.shop and view.index==20 and _read().gear_bag.coil==1 and j.coins==100 and writes==5,
			"买入线圈护符，穿戴页定位同一装备")
	_key(view,KEY_ENTER)
	_check(_read().party[0].gear=="coil" and not j.gear_bag.has("coil") and writes==6,"新装备穿戴存盘")
	_click(view,view.BASE)
	_click(view,view.ISLAND)
	_click(view,view._cell(5))
	_check(view.index==25 and view._id()=="surge","雾礁装备分页末格")
	_key(view,KEY_TAB)
	_check(view.shop and view.index in STOCK and not view.buying,"非卖品不可带回工坊")
	_key(view,KEY_ESCAPE)
	_check(exits==1,"键盘退出")
	view.free()
	return true


func _manage() -> bool:
	var j := _read()
	for i in 8:
		var u: Dictionary = j.party[0].duplicate(true)
		if u.has("loan"): u.loan = false
		u.nickname = "同族%d" % i
		j.storage.append(u)
	j.grant(0,"fang")
	j.grant(0,"fang")
	j.grant(0,"plate")
	var view := Outfit.new()
	_show(view,j)
	view.setup(j,false,j.storage[7])
	_check(view.target==9 and not view.at_smith,"按对象定位同族仓库伙伴")
	_key(view,KEY_TAB)
	_check(not view.shop and view.index==10,"外部管理页 Tab 只换页")
	_click(view,view.ACTION)
	_check(_read().storage[7].gear=="plate" and not j.storage[0].has("gear"),"机制装备穿给指定伙伴")
	_key(view,KEY_R)
	_key(view,KEY_ENTER)
	_check(view.target==0 and j.storage[7].gear=="plate" and not j.party[0].has("gear") and writes==1,"无闲置不能抢占")
	_click(view,view.OWNER)
	_check(view.target==9,"穿戴者入口定位到原个体")
	_key(view,KEY_X)
	_click(view,view.TARGET)
	_click(view,view.PICK_PREV)
	_click(view,view._pick_cell(1))
	_key(view,KEY_ENTER)
	_check(view.target==1 and j.party[1].gear=="plate","选人后重新穿戴")
	_click(view,view.BASE)
	_click(view,view.ACTION)
	_check(j.party[1].gear=="fang" and j.gear_bag=={"fang":1,"plate":1},"单槽替换")
	_key(view,KEY_T)
	_key(view,KEY_PAGEDOWN)
	_key(view,KEY_RIGHT)
	_key(view,KEY_ENTER)
	_key(view,KEY_ENTER)
	_check(view.target==7 and j.storage[5].gear=="fang","键盘翻页选仓库成员")
	_key(view,KEY_H)
	_check(view.target==1,"同款多件穿戴者轮换至队伍")
	_key(view,KEY_H)
	_check(view.target==7,"同款多件穿戴者轮换至仓库")
	_key(view,KEY_T)
	_click(view,view.PICK_BACK)
	_check(not view.choosing and view.target==7,"取消换人保留当前对象")
	_click(view,view.BACK)
	_check(exits==1 and _read().storage==j.storage and _read().party==j.party and j.coins==120,"非工坊入口只管理不花费")
	view.free()
	return true


func _entry() -> bool:
	var j := _read()
	j.storage.append(j.party[0].duplicate(true))
	if j.storage[0].has("loan"): j.storage[0].loan = false
	j.grant(0,"fang")
	j.grant(0,"bell")
	var view := Party.new()
	_show(view,j)
	view.browse(j)
	_key(view,KEY_E)
	_check(view.outfitter!=null and not view.outfitter.shop,"队伍 E 打开管理")
	_key(view,KEY_ENTER)
	_key(view,KEY_ESCAPE)
	_check(writes==1 and exits==0 and _read().party[0].gear=="fang" and view.outfitter==null,"队伍保存后返回原页")
	_key(view,KEY_TAB)
	_click(view,view.GEAR)
	_check(view.outfitter.target==2 and view.outfitter._id()=="bell","仓库入口定位当前成员")
	_click(view,view.outfitter.ACTION)
	_key(view,KEY_E)
	_key(view,KEY_I)
	var detail = view.detail
	_key(view,KEY_E)
	_check(view.outfitter.target==2 and view.outfitter._worn()=="bell","培养 E 定位当前装备")
	_key(view,KEY_X)
	_key(view,KEY_ESCAPE)
	_check(view.detail==detail and detail.training and writes==3 and _read().gear_bag=={"bell":1},"卸下后返回原培养页")
	_key(view,KEY_TAB)
	_click(view,detail.GEAR)
	_key(view,KEY_ENTER)
	_key(view,KEY_U)
	_check(not detail.training and view.outfitter==null and _read().storage[0].gear=="bell" and writes==4,
			"配招页装备入口，保存且保留页签")
	view.free()
	var battle := Party.new()
	_show(battle,j)
	var duel := Duel.new()
	duel.start_wild(j.party,"oat")
	battle.switch_in(duel.snapshot().teams[0],0)
	_key(battle,KEY_E)
	_click(battle,battle.GEAR)
	_check(battle.outfitter==null and writes==0,"战斗换人不可改装")
	battle.free()
	return true


class Measured:
	extends "res://ui/outfitter.gd"
	var words := PackedStringArray()
	var bounds: Array[Rect2] = []
	var issue := ""

	func _reset() -> void:
		words.clear()
		bounds.clear()
		issue = ""

	func _draw() -> void:
		_reset()
		super()

	func _draw_confirm() -> void:
		_reset()
		super()

	func _draw_members() -> void:
		_reset()
		super()

	func caption(text: String, at: Vector2, px: int, ink: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		var size_px := (face if face else heavy).get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var rect := Rect2((at-size_px/2).round(),size_px)
		if not VIEW.encloses(rect): issue = "越界 "+text
		for i in bounds.size():
			if bounds[i].intersects(rect): issue = words[i]+" 重叠 "+text
		words.append(text)
		bounds.append(rect)
		super(text,at,px,ink,face,stroke,outline)


func _layout() -> bool:
	var j := _read()
	j.coins = Journey.MAX_COUNT
	j.party[0].nickname = "落日海风里的星光"
	j.grant(0,"bud")
	j.wear(j.party[0],"bud")
	for id in Gear.IDS: j.grant(0,id)
	var view := Measured.new()
	_show(view,j)
	view.setup(j,true)
	var pages := STOCK + range(Gear.IDS.size())
	for i in pages.size():
		if i==STOCK.size(): view.setup(j,false)
		view._select(pages[i])
		await process_frame
		await process_frame
		var id := view._id()
		var text := " ".join(view.words)
		# 双列比较会在词组之间换行，核对合并各行后的完整文本。
		var contains_desc:=text.replace(" ","").contains(Gear.DATA[id].desc.replace(" ",""))
		_check(view.index==pages[i] and view.issue=="" and text.contains(Gear.DATA[id].source) and contains_desc
				and text.contains("当前") and text.contains("春芽种子"),"装备信息与版面 "+id+" "+view.issue)
	_key(view,KEY_T)
	await process_frame
	await process_frame
	_check(view.issue=="" and view.words.has(j.party[0].nickname),"目标选择文字 "+view.issue)
	_key(view,KEY_ESCAPE)
	view.setup(j,true)
	_key(view,KEY_ENTER)
	await process_frame
	await process_frame
	_check(view.issue=="" and " ".join(view.words).contains(str(j.coins-Gear.DATA.fang.price)),"确认金额与版面 "+view.issue)
	_check(view.sprites!=null,"图集脚本已接入")
	if view.sprites!=null:
		for i in 20:
			var icon: Texture2D = view.sprites.item(i)
			_check(icon!=null and icon.get_width()>0 and icon.get_height()>0,"装备图标 %d" % i)
	for id in ISLAND:
		var icon := Outfit.Icons.icon(id)
		_check(icon!=null and icon.get_width()>0 and icon.get_height()>0,"雾礁装备图标 "+id)
	view.free()
	return true


func _speed() -> bool:
	var j := _read()
	var base: Dictionary = j.party[0].duplicate(true)
	j.grant(Gear.DATA.feather.price)
	var view := Measured.new()
	_show(view,j)
	view.setup(j,true)
	_click(view,view._cell(Gear.index("feather")))
	await process_frame
	await process_frame
	var preview := " ".join(view.words)
	_check(j.party[0]==base and preview.contains("速度 %d" % base.speed),"预览不改变原始属性")
	_key(view,KEY_ENTER)
	_key(view,KEY_ENTER)
	_key(view,KEY_TAB)
	_key(view,KEY_ENTER)
	var saved := _read()
	for i in 2:
		var duel := Duel.new()
		duel.start_wild(saved.party,"reed")
		var member: Dictionary = duel.snapshot().teams[0][0]
		_check(member.speed>base.speed and preview.contains("速度 %d" % member.speed)
				and saved.party[0].stats==base.stats and saved.party[0].speed==base.speed,
				"速度预览与实际开战一致，再战不叠加")
	_key(view,KEY_X)
	_check(_read().party[0]==base and j.gear_bag.feather==1,"穿脱后原始速度与成长完整恢复")
	view.free()
	return true
