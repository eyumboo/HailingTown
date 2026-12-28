extends SceneTree
## 同一隔离 APPDATA 下依次由 0.2.3 写 V6、新版迁移并重读。旧包不预加载新版脚本。
const Journey := preload("res://core/journey.gd")
const Growth := preload("res://battle/growth.gd")
var checks := 0
var errors := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or not args[1].is_valid_int() or args[0] not in ["--write","--migrate","--read"]:
		quit(2)
		return
	var path := "user://p11-04-transfer-%s.json" % args[1]
	var ok := _write(path) if args[0]=="--write" else _read(path,args[0]=="--migrate")
	_check(ok,"流程完整执行")
	print("P11_04_TRANSFER %s checks=%d errors=%d" % [args[0],checks,errors])
	quit(0 if errors==0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _write(path: String) -> bool:
	if Journey.VERSION != 6: return false
	for suffix in ["",".tmp",".bak",".p10.bak"]:
		if FileAccess.file_exists(path+suffix): return false
	var j := Journey.new()
	j.restore(path)
	j.hero = "c2"
	j.following = false
	j.travel_to("vault")
	j.feet = Vector2(405,202)
	j.cooldowns["reed"] = 12.5
	j.boss_won = true
	j.trainer_won = true
	for key in j.vault: j.vault[key] = true
	j.records.merge({"meadow":3,"shore":4,"qinglan":5,"crab":6,"turtle":7},true)
	var u: Dictionary = j.party[0]
	Growth.award(u,220)
	Growth.refund(u)
	_check(Growth.spend(u,3) and Growth.free_points(u)==14,"旧版手动点与余点")
	u.moves.assign([5,1,2,8])
	u.hp = 24
	u.favorite = true
	u.nickname = "向海"
	j.party[1].stage = 2
	Growth.ensure(j.party[1])
	var twin := u.duplicate(true)
	twin.hp = 0
	twin.nickname = "听风"
	j.storage.append(twin)
	j.bag.crystal = 5
	j.bag.chest = 9
	j.bag.revive = 9007199254740993
	_check(j.save() and u.stage==1 and j.storage[0].stage==1,"V6 原件写入")
	return true


func _read(path: String, first: bool) -> bool:
	if Journey.VERSION!=7 or not FileAccess.file_exists(path): return false
	var archive := path+".p10.bak"
	var original := FileAccess.get_file_as_string(path if first else archive)
	var data: Dictionary = JSON.parse_string(original)
	_check(data.version==6 and not data.has("coins"),"来自 V6")
	var j = Journey.new()
	j.restore(path)
	if not j.loaded or j.error!="": return false
	_check(j.hero=="c2" and not j.following and j.zone=="vault" and j.feet==Vector2(405,202)
			and j.cooldowns.reed==12.5,"位置与跟随")
	_check(j.boss_won and j.trainer_won and j.vault==data.vault and j.records.turtle==7
			and j.records.crab==6 and j.records.meadow==3,"首胜与五战胜场")
	_check(j.bag.revive==9007199254740993 and j.bag.chest==9 and j.bag.crystal==5,"旧箱和大整数")
	_check(j.party[0].nickname=="向海" and j.party[0].favorite and j.storage[0].nickname=="听风"
			and j.storage[0].hp==0 and j.party[0].hp==24 and j.party[1].stage==2
			and j.evolutions.is_empty(),"低级终形、昵称收藏、仓库和血量")
	_check(j.party[0].moves==[5,1,2,8] and Growth.free_points(j.party[0])==14
			and j.party[0].iv==data.party[0].iv.map(func(n):return int(n)),"个体、配招与余点")
	var rewards := load("res://core/commissions.gd")
	if first:
		_check(j.coins==120 and j.gear_bag.is_empty() and j.marks.is_empty() and j.tracked=="","V6 首次默认值")
		_check(rewards.sync_rewards(j)!="" and j.gear_bag=={"plate":1,"bell":1,"ember":1,"spike":1},
				"总控按历史四场首胜补装备")
		_check(j.buy_gear("fang") and j.wear(j.party[0],"fang") and j.wear(j.storage[0],"plate"),
				"迁移后购买并为队伍仓库穿戴")
		j.marks["job_mail"] = true
		j.marks["letter"] = true
		j.tracked = "mail"
		_check(j.save(),"迁移后保存")
	_check(rewards.sync_rewards(j)=="" and j.gear_bag=={"bell":1,"ember":1,"spike":1} and j.coins==20,
			"已穿戴的首胜奖励也不重发")
	_check(j.party[0].gear=="fang" and j.storage[0].gear=="plate" and j.marks.letter and j.tracked=="mail",
			"同族个体装备与委托记录")
	_check(FileAccess.get_file_as_string(archive)==original and JSON.parse_string(FileAccess.get_file_as_string(path)).version==7,
			"V7 与 .p10.bak 原件逐字核对")
	return true
