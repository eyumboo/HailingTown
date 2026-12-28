extends SceneTree
## 0.2.6 写 V9，新程序迁移和重读。三个进程使用同一隔离目录与同一新数字标识。
const Journey := preload("res://core/journey.gd")
const Growth := preload("res://battle/growth.gd")
const Species := preload("res://battle/species.gd")
const ISLAND := ["train","depot","magnet","rail","pump","grid","core"]
const GOODS := ["tonic","group","cleanse","net","lure"]
var checks := 0
var errors := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or not args[1].is_valid_int() or args[0] not in ["--write","--migrate","--read"]:
		quit(2)
		return
	var path := "user://p14-04-transfer-%s.json" % args[1]
	var ok := _write(path) if args[0] == "--write" else _verify(path,args[0] == "--migrate")
	_check(ok,"流程完整执行")
	print("P14_04_TRANSFER %s checks=%d errors=%d" % [args[0],checks,errors])
	quit(0 if errors == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _write(path: String) -> bool:
	if Journey.VERSION != 9: return false
	for suffix in ["",".bak",".tmp",".p13.bak"]:
		if FileAccess.file_exists(path+suffix): return false
	var j := Journey.new()
	j.restore(path)
	j.hero = "c2"
	j.following = false
	j.travel_to("shore")
	j.feet = Vector2(430.5,258)
	j.cooldowns.ray = 13.75
	j.boss_won = true
	j.trainer_won = true
	for key in j.vault: j.vault[key] = true
	j.records.shore = 4
	j.records.turtle = 3
	j.bag.crystal = 5
	j.bag.revive = 9007199254740993
	j.marks = {"paid_dress":true,"adopt_start":true,"adopt_ember":true,"catalog_3":true}
	for i in 12: j.marks["cup_win_"+str(i)] = true
	j.tracked = "adopt"
	j.discover("spark")
	var ember: Dictionary = j.party[0]
	Growth.award(ember,220)
	Growth.refund(ember)
	_check(Growth.spend(ember,3) and Growth.free_points(ember)==14,"旧版成长与剩余点")
	ember.nickname = "小铃"
	ember.favorite = true
	ember.moves.assign([5,1,2,8])
	ember.relay = "watch"
	ember.hp = 17
	var twin := ember.duplicate(true)
	twin.loan = false
	j.storage.append(twin)
	j.party[1].hp = 0
	_check(j.grant(3000,"plate") and j.wear(ember,"plate") and j.grant(0,"bell"),"旧装备与金币")
	_check(j.save_preset(0) and j.exchange_units(0,0) and j.save_preset(1) and j.withdraw(0)
			and j.save_preset(2) and j.apply_preset(0),"同名同族、仓库与交叉预设")
	# 每族从旧程序保存一个满血终形。数值重审后，任一旧个体都不应导致整档无法读取。
	for id in Species.WILD:
		var unit := Species.make(id)
		unit.level = 20
		unit.loan = false
		Growth.ensure(unit)
		j.storage.append(unit)
	j.collect_evolutions()
	for i in range(1,j.storage.size()): j.storage[i].hp = j.storage[i].max_hp
	_check(j.save() and j.bag.size()==4 and j.zone=="shore" and j.storage.size()==59,"写入 V9 原件与全部 58 族")
	return true


func _verify(path: String, migrate: bool) -> bool:
	var archive := path+".p13.bak"
	if Journey.VERSION != 10 or not FileAccess.file_exists(path): return false
	if not migrate and not FileAccess.file_exists(archive): return false
	var original := FileAccess.get_file_as_string(path if migrate else archive)
	var old: Dictionary = JSON.parse_string(original)
	_check(old.version==9 and old.cooldowns.size()==5 and old.bag.size()==4 and not old.has("positions"),"来自成品 V9")
	var j = Journey.new()
	j.restore(path)
	if not j.loaded or j.error!="": return false
	for i in range(1,old.storage.size()):
		var unit: Dictionary = j.storage[i]
		_check(unit.id==old.storage[i].id and unit.hp==old.storage[i].hp and unit.level==20
				and unit.stage==old.storage[i].stage and not unit.loan,"旧版满血终形 "+unit.id)
	if migrate:
		_check(j.zone=="shore" and j.cooldowns.ray==13.75 and j.feet==Vector2(430.5,258)
				and j.positions.shore==j.feet and j.bag.size()==4 and j.coins==3120,"旧区位置与原四键背包")
		_check(j.party[0].gear=="plate" and j.party[0].loan and not j.storage[0].loan
				and j.marks==old.marks and not j.adopt_pair(),"借用、已获与收养进度区分")
		_check(j.save() and FileAccess.get_file_as_string(archive)==original,"升级 V10 保留 V9 原件")
		var current: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		_check(current.version==10 and current.cooldowns.size()==12 and current.positions.shore==[430.5,258.0],
				"新格式保存当前位置和独立冷却")
		for id in ISLAND:
			_check(current.cooldowns[id].is_empty(),id+" 冷却初始为空")
			current.cooldowns.erase(id)
		current.version = old.version
		current.erase("positions")
		_check(current==old,"首次迁移所有旧字段一致")
		j.marks.adopt_tide = true
		_check(j.adopt_pair(),"升级后完成收养")
		j.tracked = ""
		for id in GOODS: _check(j.buy_item(id,2),"首次购买 "+id)
		_check(j.buy_gear("coil") and j.buy_gear("boots") and j.wear(j.party[0],"coil")
				and j.wear(j.storage[0],"boots"),"新装备替换，旧装备归还")
		for id in ["shade","valve","axle","surge"]: _check(j.grant(0,id),"获得 "+id)
		for i in ISLAND.size():
			var region: String = ISLAND[i]
			j.travel_to(region)
			j.feet = Vector2(275.5+i*31,401+i)
			j.cooldowns.ray = 2.5+i
			j.marks["visit_"+region] = true
		_check(j.save(),"新区域、药品、捕获铃和装备存盘")
	_check(j.hero=="c2" and not j.following and j.boss_won and j.trainer_won and j.vault==old.vault
			and j.records.shore==4 and j.records.turtle==3 and j.seen.has("spark"),"角色、遗窟与图鉴")
	_check(j.bag.revive==9007199254740993 and j.bag.crystal==5 and j.bag.chest==1
			and j.bag.potion==3 and j.coins==2464,"大整数、旧箱与购后余额")
	for id in GOODS: _check(j.bag.get(id,0)==2,"新品存量 "+id)
	_check(j.gear_bag=={"plate":1,"bell":1,"shade":1,"valve":1,"axle":1,"surge":1}
			and j.party[0].gear=="coil" and j.storage[0].gear=="boots","六件新装备与旧库存")
	_check(j.marks.adopted and j.marks.paid_dress and j.marks.catalog_3 and not j.adopt_pair()
			and j.tracked=="" and j.collection().size()==58,"收养、全图鉴与旧奖励不重复")
	for i in 12: _check(j.marks.has("cup_win_"+str(i)),"杯赛 "+str(i))
	var ember: Dictionary = j.party[0]
	var twin: Dictionary = j.storage[0]
	_check(ember.favorite and ember.nickname=="小铃" and ember.hp==17 and ember.stage==1
			and ember.moves==[5,1,2,8] and ember.relay=="watch" and Growth.free_points(ember)==14
			and ember.iv==old.party[0].iv.map(func(n):return int(n)),"形态、个体、配招和接力")
	_check(j.apply_preset(1) and is_same(j.party[0],twin) and j.apply_preset(2)
			and is_same(j.party[2],ember) and j.apply_preset(0) and j.party[1].hp==0,"同名成员与原三预设")
	_check(j.zone=="core" and j.feet==Vector2(461.5,407) and j.positions.shore==Vector2(430.5,258),"在深海机组继续")
	for i in ISLAND.size():
		var region: String = ISLAND[i]
		j.zone = region
		_check(j.cooldowns.ray==2.5+i and j.positions[region]==Vector2(275.5+i*31,401+i)
				and j.marks["visit_"+region],region+" 脚底、独立冷却与标志")
	j.zone = "shore"
	_check(j.cooldowns.ray==13.75 and FileAccess.get_file_as_string(archive)==original
			and JSON.parse_string(FileAccess.get_file_as_string(path)).version==10,"旧冷却及备份逐字一致")
	return true
