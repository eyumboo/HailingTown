extends SceneTree
## 同一隔离 APPDATA、同一数字标识，依次用 0.2.5 写 V8、新版迁移、新进程重读。
## --write 在旧成品执行，不能预加载接力等新脚本。
const Journey := preload("res://core/journey.gd")
const Growth := preload("res://battle/growth.gd")
var checks := 0
var errors := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not args[1].is_valid_int() or args[0] not in ["--write","--migrate","--read"]:
		quit(2)
		return
	var path := "user://p13-04-transfer-%s.json" % args[1]
	var ok := _write(path) if args[0] == "--write" else _verify(path,args[0] == "--migrate")
	_check(ok,"流程完整执行")
	print("P13_04_TRANSFER %s checks=%d errors=%d" % [args[0],checks,errors])
	quit(0 if errors == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _write(path: String) -> bool:
	if Journey.VERSION != 8: return false
	for suffix in ["",".bak",".tmp",".p12.bak"]:
		if FileAccess.file_exists(path+suffix): return false
	var j := Journey.new()
	j.restore(path)
	j.hero = "c2"
	j.travel_to("shore")
	j.feet = Vector2(438,258)
	j.following = false
	j.cooldowns["ray"] = 9.5
	j.boss_won = true
	j.trainer_won = true
	for key in j.vault: j.vault[key] = true
	j.records.merge({"meadow":3,"shore":4,"qinglan":5,"crab":6,"turtle":7},true)
	j.bag.crystal = 7
	j.bag.revive = 9007199254740993
	j.marks = {"paid_dress":true,"adopt_start":true,"adopt_ember":true}
	j.tracked = "adopt"
	j.discover("spark")
	var ember: Dictionary = j.party[0]
	Growth.award(ember,220)
	Growth.refund(ember)
	_check(Growth.spend(ember,3) and Growth.free_points(ember) == 14,"V8 手动点与余点")
	ember.moves.assign([5,1,2,8])
	ember.nickname = "小铃"
	ember.favorite = true
	ember.hp = 13
	var twin := ember.duplicate(true)
	twin.loan = false
	j.storage.append(twin)
	var tide: Dictionary = j.party[1]
	tide.stage = 2
	Growth.ensure(tide)
	tide.hp = 0
	_check(j.deposit(1) and is_same(j.storage[1],tide),"仓库有同族和倒下的借用伙伴")
	_check(j.grant(456,"fang") and j.wear(ember,"fang") and j.grant(0,"fang")
			and j.wear(twin,"fang") and j.grant(0,"bell"),"队伍与仓库同种同名同装备")
	_check(j.save() and ember.stage == 1 and j.collection() == {"ember":true},"V8 借用及野外同族独立")
	return true


func _verify(path: String, migrate: bool) -> bool:
	var archive := path+".p12.bak"
	if Journey.VERSION != 9 or not FileAccess.file_exists(path): return false
	if not migrate and not FileAccess.file_exists(archive): return false
	var original := FileAccess.get_file_as_string(path if migrate else archive)
	var old: Dictionary = JSON.parse_string(original)
	_check(old.version == 8 and not old.has("presets") and not old.party[0].has("relay"),"0.2.5 原件")
	var relay = load("res://battle/relay.gd")
	var keys: Array = relay.pool("ember")
	var j = Journey.new()
	j.restore(path)
	if not j.loaded or j.error != "": return false
	if migrate:
		_check(j.presets == [[],[],[]] and not j.party[0].has("relay") and not j.storage[0].has("relay")
				and relay.selected(j.party[0]) == keys[0],"V8 升级无预设，接力为本族默认")
		_check(j.marks == old.marks and j.tracked == "adopt" and not j.adopt_pair() and j.party[0].loan
				and not j.storage[0].loan and j.storage[1].loan,"借用与收养进度")
		_check(j.save() and FileAccess.get_file_as_string(archive) == original,"首次写入保留 V8 原件")
		var initial: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		_check(initial.version == 9 and initial.presets == [[],[],[]],"首次存盘为 V9")
		initial.erase("presets")
		initial.version = old.version
		_check(initial == old,"首次迁移所有旧字段逐项一致")
		j.marks.adopt_tide = true
		_check(j.adopt_pair() and j.party[0] == j.storage[0] and not is_same(j.party[0],j.storage[0]),
				"收养后两只数据完全相同，仍为不同个体")
		j.tracked = ""
		var original_member: Dictionary = j.party[0]
		_check(j.save_preset(0) and j.exchange_units(0,0) and j.withdraw(1) and j.save_preset(1),
				"分别保存两位同族，含倒下的后备")
		_check(j.withdraw(0) and j.lead(2) and j.save_preset(2) and j.apply_preset(1)
				and is_same(j.storage[0],original_member),"第三套含两位同族，换仓后精确找回")
		j.storage[0].relay = keys.back()
		j.party[0].relay = keys[0]
		j.bag.potion -= 1
		for i in 12: j.marks["cup_win_"+str(i)] = true
		_check(j.save(),"保存三套阵容、接力选择、背包、十二场杯赛")
	_check(j.hero == "c2" and j.zone == "shore" and j.feet == Vector2(438,258) and not j.following
			and j.cooldowns.ray == 9.5 and j.vault == old.vault and j.trainer_won and j.boss_won
			and j.records.turtle == 7 and j.records.meadow == 3,"地图、跟随、冷却、首胜记录")
	_check(j.bag.potion == 2 and j.bag.crystal == 7 and j.bag.revive == 9007199254740993
			and j.coins == 576 and j.gear_bag == {"bell":1},"背包、超大整数与装备")
	_check(j.marks.adopted and not j.adopt_pair() and j.marks.paid_dress and j.tracked == ""
			and j.collection() == {"ember":true,"tide":true} and j.seen.has("spark"),"收养、图鉴与旧委托")
	for i in 12: _check(j.marks.has("cup_win_"+str(i)),"杯赛胜场 "+str(i))
	var first: Dictionary = j.storage[0]
	var second: Dictionary = j.party[0]
	var reserve: Dictionary = j.party[1]
	_check(first.relay == keys.back() and second.relay == keys[0] and not reserve.has("relay")
			and relay.selected(reserve) == relay.pool("tide")[0],"显式接力和隐式默认")
	_check(first.nickname == "小铃" and first.favorite and first.stage == 1 and first.hp == 13
			and first.moves == [5,1,2,8] and first.gear == "fang" and Growth.free_points(first) == 14
			and first.iv == old.party[0].iv.map(func(n): return int(n)),"个体、血量、形态、装备、配招和加点")
	_check(j.apply_preset(0) and j.party.size() == 1 and is_same(j.party[0],first) and j.storage.size() == 2,
			"第一套对应原借用伙伴")
	_check(j.apply_preset(2) and is_same(j.party[0],first) and is_same(j.party[1],second)
			and is_same(j.party[2],reserve) and reserve.hp == 0 and j.storage.is_empty(),"第三套无复制、治疗或丢失")
	_check(j.apply_preset(1) and is_same(j.party[0],second) and is_same(j.storage[0],first),"第二套对应原野生伙伴")
	_check(FileAccess.get_file_as_string(archive) == original
			and JSON.parse_string(FileAccess.get_file_as_string(path)).version == 9,"备份原件逐字一致，主档 V9")
	return true
