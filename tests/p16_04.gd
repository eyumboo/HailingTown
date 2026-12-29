extends SceneTree
## 0.2.9 装备与航次。只写进程独有的测试存档。
const Journey := preload("res://core/journey.gd")
const Gear := preload("res://core/gear.gd")
const Icons := preload("res://ui/gear_icons.gd")
const Outfit := preload("res://ui/outfitter.gd")
const Codec := preload("res://core/dive_save.gd")
const Run := preload("res://core/dive_run.gd")
const OLD := ["fang","lens","feather","vest","veil","stone","pin","scale","ring","glove",
	"plate","conch","ember","bell","thorn","anchor","spike","bud","fin","pearl",
	"coil","boots","shade","valve","axle","surge"]
const NEW := ["watch","prism","ballast","echo","fury","dynamo","drill","flask","quill","sigil","pact","kite"]
const NAMES := ["逆潮怀表","双生棱镜","沉重锚链","回声贝壳","狂雷核心","深海蓄能器",
	"穿岩锥","露珠瓶","追风笔","星辉印记","同心扣","浮空翼"]
const FILES := ["",".tmp",".bak",".p15.bak",".p14.bak"]
var path := "user://p16-04-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var checks := 0
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(1604)
	for suffix in FILES:
		if FileAccess.file_exists(path+suffix):
			quit(2)
			return
	for test: Callable in [_catalog,_ledger,_checkpoint,_invalid,_backup,_shop,_members,_layout]:
		if await test.call()!=true:
			errors += 1
			printerr("未完成 ",test.get_method())
		for suffix in FILES:
			if FileAccess.file_exists(path+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("P16_04 checks=%d errors=%d" % [checks,errors])
	quit(1 if errors else 0)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _catalog() -> bool:
	_check(Gear.IDS==OLD+NEW and Gear.DATA.size()==38 and Gear.DATA.keys()==Gear.IDS,"装备新旧编号顺序")
	_check(Icons.icon("")==null and Icons.icon("potion")==null,"无效编号不冒用其他物品")
	var sheet := Image.create(480,360,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("f3fbf7"))
	var shapes := []
	var pictures := []
	for id in Gear.IDS:
		var i := NEW.find(id)
		var tex := Icons.icon(id)
		_check(tex!=null and tex.get_width()>0 and is_same(tex,Icons.icon(id)),id+" 图标已缓存")
		if i<0: continue
		var data: Dictionary = Gear.DATA[id]
		_check(data.name==NAMES[i] and data.source=="装备工坊" and data.price is int and data.price>0
				and not data.desc.is_empty(),"工坊资料 "+id)
		var rows: Array = Icons.PIXELS[id]
		var valid := rows.size()<=Icons.SIZE-2
		for row in rows:
			if row.length()>Icons.SIZE-2: valid = false
			for ch in row:
				if ch!="." and ch not in Icons.COLORS: valid = false
		_check(valid,"图标色板和边界 "+id)
		var img := Icons._paint(rows)
		var shape := PackedByteArray()
		for y in range(0,100,4):
			for x in range(0,100,4): shape.append(int(img.get_pixel(x,y).a))
		var data_bytes := img.get_data()
		_check(img.get_size()==Vector2i(100,100) and img.get_used_rect().size.x>=56 and img.get_used_rect().size.y>=56
				and tex.get_size()==Vector2(100,100) and img.get_pixel(0,0).a==0,"透明图标 "+id)
		_check(data_bytes not in pictures and shape not in shapes,"各自轮廓 "+id)
		pictures.append(data_bytes)
		shapes.append(shape)
		sheet.blend_rect(img,Rect2i(0,0,100,100),Vector2i(10+i%4*120,10+floori(i/4.0)*120))
	if "--sheet" in OS.get_cmdline_user_args():
		var folder := OS.get_environment("APPDATA").replace("\\","/").trim_suffix("/")
		if folder.ends_with("/.tools/runtime-p16-04"):
			_check(sheet.save_png(folder.path_join("gear.png"))==OK,"隔离图标对照图")
	return true


func _read() -> Journey:
	var j := Journey.new()
	j.restore(path)
	return j


func _write(data: Variant, suffix := "") -> void:
	var stream := FileAccess.open(path+suffix,FileAccess.WRITE)
	stream.store_string(data if data is String else JSON.stringify(data))
	stream.close()


func _ledger() -> bool:
	var j := _read()
	_check(Journey.VERSION==17 and j.coins==120 and j.gear_bag.is_empty() and not j.loaded,"V17 新档")
	var u: Dictionary = j.party[0]
	var twin := u.duplicate(true)
	twin.loan = false
	j.storage.append(twin)
	_check(j.save_preset(0) and j.exchange_units(0,0) and j.save_preset(1) and j.apply_preset(0),"同名预设")
	for id in Gear.IDS:
		var price: int = Gear.DATA[id].price
		if price==0:
			_check(not j.buy_gear(id) and not j.gear_bag.has(id),"非卖品 "+id)
			continue
		j.coins = price-1
		_check(not j.buy_gear(id) and j.coins==price-1 and not j.gear_bag.has(id),"缺一枚 "+id)
		j.coins = price
		_check(j.buy_gear(id) and j.coins==0 and j.gear_bag[id]==1 and not j.buy_gear(id),"余额刚好 "+id)
		_check(not j.wear(u.duplicate(true),id) and j.wear(twin,id) and not j.wear(u,id)
				and not j.gear_bag.has(id) and twin.gear==id,"仓库同族不能抢占 "+id)
		_check(j.save() and _read().storage[0].gear==id,"穿戴读回 "+id)
		_check(j.wear(twin,"") and not j.wear(twin,"") and not twin.has("gear") and j.gear_bag[id]==1,
				"卸下只返还一次 "+id)
	j.coins = Journey.MAX_COUNT
	for id in NEW:
		var bag := j.gear_bag.duplicate()
		_check(j.wear(u,id) and u.gear==id and not j.gear_bag.has(id),"替换 "+id)
		if id!="watch":
			var prev: String = NEW[NEW.find(id)-1]
			_check(not bag.has(prev) and j.gear_bag[prev]==1,"旧件回包 "+prev)
	j.gear_bag.kite = Journey.MAX_COUNT
	var before := j.gear_bag.duplicate()
	_check(not j.buy_gear("kite") and not j.wear(u,"") and not j.wear(u,"watch") and j.coins==Journey.MAX_COUNT
			and j.gear_bag==before and u.gear=="kite","满库存拒绝购买、卸下和替换")
	_check(not j.buy_gear("bad") and not j.grant(1,"watch") and not j.wear(u,"bad") and j.gear_bag==before,
			"无效编号与金币溢出不动库存")
	_check(j.save() and _read().gear_bag==before and _read().coins==Journey.MAX_COUNT,"超大金币和装备堆叠")
	var read := _read()
	_check(read.apply_preset(1) and read.storage[0].gear=="kite" and read.apply_preset(0)
			and read.party[0].gear=="kite","预设仍引用原个体")
	return true


func _checkpoint() -> bool:
	var j := _read()
	j.marks = {"isle_cave":true,"isle_boss":true,"dive_whale":true}
	j.coins = 3000
	_check(j.buy_gear("flask") and j.wear(j.party[0],"flask"),"佩戴与强化同名的露珠瓶")
	_check(Codec.BOONS.size()==24 and Codec.BOONS==Run.BUFFS.keys(),"完整强化和实际强化池一致")
	for difficulty in 3:
		_check(Run.start(j,6150+difficulty,difficulty) and j.dive.chart==1 and j.dive.difficulty==difficulty,
				"新开航次 "+str(difficulty))
		var coins := j.coins
		_check(not j.buy_gear("kite") and not j.wear(j.party[0],"") and j.coins==coins and j.gear_bag.is_empty(),
				"航次中不交易、不拆装")
		var route := Run.route(j.dive)
		j.dive.step = 3
		j.dive.path = ["fight","ruins",route[2][0]]
		j.dive.boons = ["sparkle","flask","focus"]
		var slot := 0 if difficulty==0 else 1
		var site := "station" if slot==0 else "sky"
		_check(Run.choose(j,slot)==site and j.save(),"锁定分支 "+site)
		var copy := _read()
		_check(copy.dive==j.dive and Run.current(copy.dive)==site and copy.party[0].gear=="flask"
				and copy.dive.difficulty is int and copy.dive.chart is int,"难度和分支读回 "+site)
		_check(Run.site(copy,{"relic":true,"potion":2}) and copy.save(),"完成探索 "+site)
		j = _read()
		_check(j.dive.path.back()==site and j.dive.pick and j.dive.relics==1 and j.dive.bag.potion==4
				and j.dive.boons==["sparkle","flask","focus"] and Run.draft(j.dive)==Run.draft(copy.dive),
				"读回不重复发放即时强化 "+site)
		# 直接调用胜利结算，核对持久化，不在本专项模拟战斗。
		_check(Run.end_run(j,"wins").won and Run.end_run(j,"wins").is_empty() and j.save(),"单次结算 "+str(difficulty))
		j = _read()
		_check(j.dive.is_empty() and j.dive_stats.best==6 and j.dive_stats.best_depth==difficulty
				and j.dive_stats.wins==difficulty+1 and j.dive_stats.get("hard_wins",0)==int(difficulty>=1)
				and j.dive_stats.get("master_wins",0)==int(difficulty==2),"胜场分难度记录 "+str(difficulty))
	_check(Run.start(j,77,1),"测试全强化")
	var real_bag := j.bag.duplicate()
	for boon in Codec.BOONS:
		_check(Run.apply_boon(j,boon) and not Run.apply_boon(j,boon),"强化不可重复 "+boon)
		_check(j.save() and _read().dive==j.dive and j.bag==real_bag,"强化往返且不扣冒险药品 "+boon)
	_check(_read().dive.boons==Codec.BOONS and _read().party[0].gear=="flask","全 24 种强化存读")
	return true


func _invalid() -> bool:
	var j := _read()
	j.marks = {"isle_cave":true,"isle_boss":true}
	j.grant(126,"watch")
	j.wear(j.party[0],"watch")
	j.dive_stats = {"best_depth":2,"hard_wins":5,"master_wins":3,"best":6}
	_check(Run.start(j,48,2) and j.save(),"异常样本基准")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for pair in [["difficulty",-1],["difficulty",3],["difficulty",1.5],["difficulty",true],["difficulty","2"],
			["chart",2],["chart",-1],["chart",0.4],["chart","1"],["chart",false],["chart",null],
			["boons",["sparkle","sparkle"]],["boons",["flask","not_a_boon"]],["boons",["watch"]],
			["bag",{"flask":1}],["hp",[0,0]],["choice",1]]:
		var data := raw.duplicate(true)
		data.dive[pair[0]] = pair[1]
		_write(data)
		var bad := _read()
		_check(bad.loaded and bad.error=="" and bad.dive=={} and bad.dive_stats==j.dive_stats and bad.coins==246
				and bad.marks==j.marks and bad.party==j.party and bad.bag==j.bag,"只丢弃无效断点 "+str(pair))
	for chart in 2:
		for step in 6:
			var d := j.dive.duplicate(true)
			d.chart = chart
			d.difficulty = 0
			d.step = step
			d.choice = 1
			for i in step: d.path.append(Run.route(d)[i][0])
			_check(Codec.progress(d,j.party).is_empty()==(Run.route(d)[step].size()==1),
					"航图 %d 第 %d 站入口边界" % [chart,step+1])
	var legacy := j.dive.duplicate(true)
	legacy.erase("chart")
	legacy.erase("difficulty")
	var d0 := Codec.progress(legacy,j.party)
	_check(d0.chart==0 and d0.difficulty==0 and Run.route(d0)[3]==["station"],"缺字段仍走旧航次")
	legacy.boons = Codec.BOONS.slice(0,8)
	_check(Codec.progress(legacy,j.party).boons==legacy.boons,"旧航图八种强化")
	legacy.boons = ["sparkle"]
	_check(Codec.progress(legacy,j.party).is_empty(),"旧航图拒绝新增强化")
	legacy.merge({"step":4,"boons":[],"path":["fight","ruins","event","sky"]},true)
	_check(Codec.progress(legacy,j.party).is_empty(),"旧航图无星砂天井")
	raw.dive_stats = {"wins":1,"hard_wins":-1,"master_wins":true,"best":7,"best_depth":3,"other":1}
	_write(raw)
	_check(_read().dive_stats=={"wins":1} and _read().dive==j.dive,"统计只过滤错误项")
	_check(Codec.stats({"hard_wins":0.5,"master_wins":9007199254740992,"best_depth":-1}).is_empty(),"统计整数边界")
	return true


func _backup() -> bool:
	var j := _read()
	j.marks = {"isle_cave":true,"isle_boss":true}
	_check(Run.start(j,2147483646) and j.save(),"准备迁移备用档")
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	old.version = 11
	for zone in Journey.RIDGE_ZONES+Journey.BAY_ZONES+Journey.SKY_ZONES+Journey.AMBER_ZONES: old.cooldowns.erase(zone)
	_check(old.cooldowns.size()==12,"V11 样本仅保留当时的十二区")
	for key in ["hunt","tide_phase","tide_left","rare_intro","fast_wild"]: old.erase(key)
	old.dive.erase("difficulty")
	old.dive.erase("chart")
	var text := JSON.stringify(old)
	_write(text,".bak")
	_write("旧版备份保留",".p14.bak")
	_write("{")
	var restored := _read()
	_check(restored.loaded and restored.error.contains("备用") and restored.dive.seed==2147483646
			and restored.dive.chart==0 and restored.save(),"损坏主档从健康 V11 备用档迁移")
	_check(FileAccess.get_file_as_string(path+".p15.bak")==text,"健康备用档原件归档")
	var good := FileAccess.get_file_as_string(path)
	var raw: Dictionary = JSON.parse_string(good)
	_check(raw.version==17 and raw.cooldowns.size()==43,"V11 备用迁移到完整 V17")
	for zone in Journey.SKY_ZONES+Journey.AMBER_ZONES:
		_check(raw.cooldowns.get(zone)=={} and not raw.positions.has(zone) and not raw.marks.has("visit_"+zone),
				"未到访浮空区不添加进度 "+zone)
	_write(good,".bak")
	for key in ["version","gear","count"]:
		var changed := raw.duplicate(true)
		if key=="gear": changed.party[0].gear = "not_a_gear"
		elif key=="count": changed.gear_bag.watch = -1
		else: changed.version = Journey.VERSION+1
		_write(changed)
		var retry := _read()
		_check(retry.loaded and retry.error.contains("备用") and retry.dive==restored.dive and retry.save(),
				"主档异常回退 "+key)
	old.coins = 777
	_write(old)
	var again := _read()
	_check(again.coins==777 and again.save() and FileAccess.get_file_as_string(path+".p15.bak")==text
			and FileAccess.get_file_as_string(path+".p14.bak")=="旧版备份保留","再次迁移不覆盖首次和更早版本的备份")
	return true


func _key(panel, code: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.echo = echo
	panel.handle(event)


func _click(panel, box: Rect2, double := false, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = box.get_center()
	event.pressed = true
	event.double_click = double
	panel.handle(event)


func _shop() -> bool:
	var j := _read()
	var panel := Outfit.new()
	var writes := []
	var exits := []
	panel.changed.connect(func(): writes.append(j.save()))
	panel.closed.connect(func(): exits.append(true))
	root.add_child(panel)
	panel.setup(j,true)
	_check(panel.stock_ids==range(10)+[20,21]+range(26,38),"仅 24 件商品")
	_check(panel._page_items()==range(10)+[20,21],"常备含原雾礁商品")
	_click(panel,panel._cell(11))
	_check(panel._id()=="boots","常备末格")
	_key(panel,KEY_RIGHT)
	_check(panel._id()=="watch" and panel._page_items()==range(26,38),"右移进入新页")
	_key(panel,KEY_LEFT)
	_check(panel._id()=="boots","左移返回")
	_click(panel,panel.STANDARD)
	_key(panel,KEY_PAGEDOWN)
	_check(panel._id()=="kite","换页保留列和行")
	_click(panel,panel.NEW_STOCK,false,MOUSE_BUTTON_WHEEL_UP)
	_check(panel._id()=="boots","滚轮翻回")
	_click(panel,panel.NEW_STOCK)
	_click(panel,panel.ACTION)
	_check(not panel.buying and panel.note.contains("还差") and j.coins==120,"金额不足不确认")
	j.coins = 6000
	for i in NEW.size():
		var id: String = NEW[i]
		var price: int = Gear.DATA[id].price
		var coins := j.coins
		var n := writes.size()
		_click(panel,panel._cell(i))
		_check(panel._id()==id and panel._page_index()==1,"进阶定位 "+id)
		_key(panel,KEY_ENTER)
		_key(panel,KEY_TAB)
		_key(panel,KEY_RIGHT)
		_key(panel,KEY_X)
		_key(panel,KEY_ENTER,true)
		_click(panel,panel.CONFIRM,true)
		_check(panel.buying and panel.shop and panel._id()==id and j.coins==coins and writes.size()==n,
				"确认期间拦截误触 "+id)
		_click(panel,panel.CANCEL)
		_check(not panel.buying and j.coins==coins and exits.is_empty(),"取消无交易 "+id)
		_click(panel,panel.ACTION)
		if i%2: _click(panel,panel.CONFIRM)
		else: _key(panel,KEY_ENTER)
		_click(panel,panel.CONFIRM,true)
		_check(not panel.buying and j.coins==coins-price and j.gear_bag[id]==1 and writes.size()==n+1
				and _read().gear_bag[id]==1,"每次仅购入一件 "+id)
		_key(panel,KEY_TAB)
		_check(not panel.shop and panel._page_index()==3 and panel._id()==id,"购买后保留选择 "+id)
		_click(panel,panel.ACTION)
		_check(panel._worn()==id and not j.gear_bag.has(id) and _read().party[0].gear==id and writes.size()==n+2,
				"装备即保存 "+id)
		if i%3==0: _click(panel,panel.ACTION)
		elif i%3==1: _key(panel,KEY_X)
		else:
			_key(panel,KEY_TAB)
			_click(panel,panel.OTHER)
		_check(not j.party[0].has("gear") and j.gear_bag[id]==1 and _read().gear_bag[id]==1 and writes.size()==n+3,
				"鼠标与键盘单步卸下 "+id)
		if not panel.shop: _click(panel,panel.SWITCH)
	_key(panel,KEY_RIGHT)
	_check(panel._id()=="fang" and panel._page_index()==0,"在售页末返回起点")
	_key(panel,KEY_ENTER)
	j.coins = 0
	_key(panel,KEY_ENTER)
	_check(not panel.buying and writes.size()==36 and not j.gear_bag.has("fang"),"确认时复核实际余额")
	_key(panel,KEY_TAB)
	_click(panel,panel.SPECIAL)
	_key(panel,KEY_TAB)
	_check(panel.shop and panel._id()=="fang","非卖品不会进入购买页")
	_click(panel,panel.BACK)
	_check(exits.size()==1 and false not in writes,"退出与每笔自动保存")
	panel.free()
	return true


# 用实际字体度量所有标题、说明和确认框。弹窗盖住的底层文字不参与重叠判断。
class Measured:
	extends "res://ui/outfitter.gd"
	var labels := PackedStringArray()
	var bounds: Array[Rect2] = []
	var icons: Array[int] = []
	var issue := ""

	func _clear() -> void:
		labels.clear()
		bounds.clear()
		icons.clear()
		issue = ""

	func _draw() -> void:
		_clear()
		super()

	func _draw_members() -> void:
		_clear()
		super()

	func _draw_confirm() -> void:
		_clear()
		super()

	func _icon(i: int, at: Vector2, limit: float) -> void:
		icons.append(i)
		super(i,at,limit)

	func caption(value: String, at: Vector2, px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		var dim := (face if face else heavy).get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var box := Rect2((at-dim/2).round(),dim)
		if not VIEW.encloses(box): issue = "超出窗体 "+value
		for i in bounds.size():
			if bounds[i].intersects(box): issue = "相交 "+labels[i]+"/"+value
		if not choosing and not buying and at.y>=365 and at.y<440 and at.x in [828,1080]:
			if not Rect2(at.x-106,361,212,74).encloses(box): issue = "效果文字超出比较栏 "+value
		labels.append(value)
		bounds.append(box)
		super(value,at,px,color,face,stroke,outline)

	func card(right: bool) -> String:
		var result := ""
		for i in bounds.size():
			var at := bounds[i].get_center()
			if at.y>=220 and at.y<440 and absf(at.x-(1080 if right else 828))<114: result += labels[i]
		return result.replace(" ","")


func _measure(panel: Measured, tag: String) -> String:
	panel.queue_redraw()
	await process_frame
	await process_frame
	_check(panel.labels.size()>0 and panel.issue.is_empty(),tag+" "+panel.issue)
	return " ".join(panel.labels)


func _layout() -> bool:
	var j := _read()
	j.coins = Journey.MAX_COUNT
	j.party[0].nickname = "海风吹过星砂天井"
	for id in Gear.IDS: j.grant(0,id)
	j.wear(j.party[0],"feather")
	j.gear_bag.thorn = Journey.MAX_COUNT
	var original: Dictionary = j.party[0].duplicate(true)
	var panel := Measured.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for shop in [true,false]:
		panel.setup(j,shop)
		var entries := panel.stock_ids.duplicate() if shop else range(Gear.IDS.size())
		for i in entries:
			var id: String = Gear.IDS[i]
			var title := ("工坊 " if shop else "穿戴 ")+id
			panel._select(i)
			var labels := await _measure(panel,title)
			var after := "" if not shop and id=="feather" else id
			var effect: String = Gear.DATA[after].desc if after else "无装备加成"
			var left := panel.card(false)
			var right := panel.card(true)
			_check(left.contains("当前") and left.contains(Gear.DATA.feather.name)
					and left.contains(Gear.DATA.feather.desc.replace(" ","")) and right.contains(Gear.name_of(after))
					and right.contains(effect.replace(" ","")),title+" 两侧效果完整 "+left+" / "+right)
			_check(labels.contains(Gear.DATA[id].source) and labels.contains("卸下当前") and labels.contains("X")
					and panel.icons.has(i) and panel.icons.has(Gear.index("feather")),title+" 来源、图标和卸下按钮")
			_check(panel._effect_lines(Gear.DATA[id].desc).size()<=3,title+" 三行以内")
			if id=="ballast":
				_check(left.contains("速度%d" % roundi(original.speed*1.08))
						and right.contains("速度%d" % roundi(original.speed*0.88)),title+" 羽毛和锚链的实际速度")
			if shop:
				_click(panel,panel.ACTION)
				var confirm := await _measure(panel,title+" 确认框")
				_check(panel.buying and confirm.contains(str(Journey.MAX_COUNT-Gear.DATA[id].price))
						and panel.icons==[i],title+" 实际余额与图标")
				_key(panel,KEY_ESCAPE)
	_check(original==j.party[0] and j.coins==Journey.MAX_COUNT,"逐项比较未改速度或余额")
	_key(panel,KEY_T)
	var names := await _measure(panel,"伙伴选取")
	_check(names.contains(j.party[0].nickname),"八字昵称仍可见")
	_click(panel,panel.PICK_BACK)
	_click(panel,panel.ADVANCED)
	_click(panel,panel._cell(2))
	_click(panel,panel.ACTION)
	await _measure(panel,"卸下锚链预览")
	_check(panel.card(false).contains("沉重锚链") and panel.card(true).contains("卸下后")
			and panel.card(true).contains("速度%d" % original.speed) and j.party[0].speed==original.speed,"卸下后显示原速度")
	_key(panel,KEY_X)
	await _measure(panel,"空装备预览")
	_check(panel.card(false).contains("未装备") and panel.card(true).contains("沉重锚链"),"空位与候选并列")
	panel.free()
	return true


func _members() -> bool:
	var j := _read()
	for i in 8:
		var twin: Dictionary = j.party[0].duplicate(true)
		twin.loan = false
		twin.nickname = "海风"
		j.storage.append(twin)
	var target: Dictionary = j.storage[7]
	_check(j.grant(0,"echo") and j.grant(0,"echo") and j.grant(0,"kite") and j.wear(target,"kite"),
			"选择仓库最后一个同名个体")
	var panel := Outfit.new()
	var writes := []
	panel.changed.connect(func(): writes.append(j.save()))
	root.add_child(panel)
	panel.setup(j,false,target)
	_check(not panel.at_smith and panel.target==9 and panel._id()=="kite" and panel._page_index()==3,
			"由个体进入管理定位穿戴物")
	_click(panel,panel._cell(3))
	_click(panel,panel.ACTION)
	_check(panel._worn()=="echo" and j.gear_bag=={"echo":1,"kite":1} and not j.storage[6].has("gear")
			and _read().storage[7].gear=="echo","仅指定个体替换并返还")
	_key(panel,KEY_R)
	_key(panel,KEY_ENTER)
	_check(j.party[0].gear=="echo" and not j.gear_bag.has("echo"),"队伍和仓库穿戴同款")
	_key(panel,KEY_H)
	_check(panel.target==9,"按 H 定位仓库穿戴者")
	_click(panel,panel.OWNER)
	_check(panel.target==0,"鼠标定位另一穿戴者")
	_key(panel,KEY_RIGHT)
	_click(panel,panel.OTHER)
	_check(not j.party[0].has("gear") and j.gear_bag.echo==1 and target.gear=="echo","比较其他装备时也能单步卸下")
	_key(panel,KEY_T)
	_key(panel,KEY_PAGEDOWN)
	_click(panel,panel._pick_cell(1))
	_check(panel.target==7 and not panel.choosing,"选择仓库目标")
	_key(panel,KEY_ENTER)
	_check(not j.storage[5].has("gear") and writes.size()==3,"无闲置物不能穿戴")
	_key(panel,KEY_LEFT)
	_key(panel,KEY_ENTER)
	_check(j.storage[5].gear=="echo" and writes.size()==4,"转交给正确的仓库个体")
	_key(panel,KEY_TAB)
	_check(not panel.shop and panel._page_index()==0,"队伍入口 Tab 仅换页")
	_click(panel,panel.SPECIAL)
	_check(panel._page_items()==range(10,20),"机制十件")
	_click(panel,panel.ISLAND)
	_check(panel._page_items()==range(20,26),"雾礁六件")
	_click(panel,panel.ADVANCED)
	_check(panel._page_items()==range(26,38),"进阶十二件")
	_click(panel,panel._cell(11))
	_key(panel,KEY_ENTER)
	_check(j.storage[5].gear=="kite" and writes.size()==5 and false not in writes and _read().storage==j.storage,
			"切页后换装与保存")
	j.marks = {"isle_cave":true,"isle_boss":true}
	_check(Run.start(j,871,2),"旅程锁定")
	_key(panel,KEY_X)
	_check(panel.note.contains("远征") and j.storage[5].gear=="kite" and writes.size()==5,"远征期间拒绝一键卸下")
	panel.setup(j,true)
	_key(panel,KEY_ENTER)
	_check(not panel.buying and panel.note.contains("远征") and writes.size()==5,"远征期间拒绝购买")
	panel.free()
	return true
