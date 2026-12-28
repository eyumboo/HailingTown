extends SceneTree
## 三个独立进程共用隔离 APPDATA。写入必须使用 0.2.4 的 Journey，迁移与重读使用 V8。
const Journey := preload("res://core/journey.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
var checks := 0
var errors := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not args[1].is_valid_int() or args[0] not in ["--write","--migrate","--read"]:
		quit(2)
		return
	var path := "user://p12-04-transfer-%s.json" % args[1]
	var ok := _write(path) if args[0] == "--write" else _verify(path, args[0] == "--migrate")
	_check(ok, "流程完整执行")
	print("P12_04_TRANSFER %s checks=%d errors=%d" % [args[0],checks,errors])
	quit(0 if errors == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _write(path: String) -> bool:
	if Journey.VERSION != 7: return false
	for suffix in ["",".tmp",".bak",".p11.bak"]:
		if FileAccess.file_exists(path+suffix): return false
	var j := Journey.new()
	j.restore(path)
	j.hero = "c2"
	j.following = false
	j.travel_to("shore")
	j.feet = Vector2(438,258)
	j.cooldowns["ray"] = 9.5
	j.boss_won = true
	j.trainer_won = true
	for key in j.vault: j.vault[key] = true
	j.records.merge({"meadow":3,"shore":4,"qinglan":5,"crab":6,"turtle":7},true)
	j.bag.crystal = 5
	j.bag.revive = 9007199254740993
	j.marks = {"job_mail":true, "letter":true, "paid_dress":true}
	j.tracked = "mail"
	j.discover("spark")
	var ember: Dictionary = j.party[0]
	var tide: Dictionary = j.party[1]
	Growth.award(ember,220)
	Growth.refund(ember)
	_check(Growth.spend(ember,3) and Growth.free_points(ember) == 14,"旧版手动点与余点")
	ember.moves.assign([5,1,2,8])
	ember.favorite = true
	ember.nickname = "向海"
	tide.stage = 2
	Growth.ensure(tide)
	tide.hp = 24
	tide.nickname = "听风"
	j.party.append(Species.make("reed"))
	_check(j.lead(2) and j.deposit(1) and is_same(j.storage[0],ember),"首位为苇笛鹭，炭团獾在仓库")
	ember.hp = 0
	_check(j.grant(456,"plate") and j.wear(ember,"plate") and j.grant(0,"fang")
			and j.wear(tide,"fang") and j.grant(0,"bell"),"仓库与队伍穿戴")
	_check(j.save() and ember.stage == 1 and not tide.has("loan"),"写入 V7 原件")
	return true


func _verify(path: String, migrate: bool) -> bool:
	var archive := path+".p11.bak"
	if Journey.VERSION != 8 or not FileAccess.file_exists(path): return false
	if not migrate and not FileAccess.file_exists(archive): return false
	var original := FileAccess.get_file_as_string(path if migrate else archive)
	var old: Dictionary = JSON.parse_string(original)
	_check(old.version == 7 and not old.party[1].has("loan") and not old.storage[0].has("loan"),"来自 0.2.4 V7")
	var j = Journey.new()
	j.restore(path)
	if not j.loaded or j.error != "": return false
	_check(j.hero == "c2" and not j.following and j.zone == "shore" and j.feet == Vector2(438,258)
			and j.cooldowns.ray == 9.5,"位置、跟随、冷却")
	_check(j.boss_won and j.trainer_won and j.vault == old.vault and j.records.turtle == 7
			and j.records.crab == 6 and j.records.meadow == 3,"首胜、遗窟与五战胜场")
	_check(j.coins == 576 and j.gear_bag == {"bell":1} and j.bag.crystal == 5 and j.bag.revive == 9007199254740993
			and j.marks.paid_dress and j.marks.letter and j.tracked == "mail","资产、超大堆叠与任务")
	_check(j.party[0].id == "reed" and not j.party[0].loan and j.party[1].stage == 2
			and j.party[1].hp == 24 and j.party[1].nickname == "听风" and j.party[1].gear == "fang"
			and j.storage[0].gear == "plate" and j.storage[0].nickname == "向海" and j.storage[0].favorite
			and j.storage[0].hp == 0 and j.storage[0].stage == 1 and j.evolutions.is_empty(),"位置、形态、昵称收藏、装备与血量")
	_check(j.storage[0].moves == [5,1,2,8] and Growth.free_points(j.storage[0]) == 14
			and j.storage[0].iv == old.storage[0].iv.map(func(n): return int(n)),"个体、配招与余点")
	_check(j.seen.has_all(["ember","tide","reed","spark"]),"借用、已获和仅见过的物种")
	if migrate:
		_check(j.party[1].loan and j.storage[0].loan and j.collection() == {"reed":true}
				and j.marks == old.marks and not j.call("adopt_pair"),"只有借用身份，未自动收养")
		j.marks.merge({"adopt_start":true,"adopt_ember":true,"adopt_tide":true})
		_check(j.save() and FileAccess.get_file_as_string(archive) == original,"首次保存保留 V7 原件")
		j = Journey.new()
		j.restore(path)
		_check(j.loaded and j.error == "" and j.party[1].loan and j.storage[0].loan
				and not j.marks.has("adopted"),"V8 待收养读回")
		_check(j.call("adopt_pair") and j.save(),"正式收养后由调用方保存")
	_check(j.marks.adopted and not j.storage[0].loan and not j.party[1].loan and not j.call("adopt_pair")
			and j.collection() == {"ember":true,"tide":true,"reed":true},"两只原位转正且不可重复")
	var current: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(current.version == 8 and FileAccess.get_file_as_string(archive) == original,"V8 和 V7 只读原件逐字核对")
	for group in ["party","storage"]:
		for row in current[group]:
			_check(row.get("loan") is bool and not row.loan,"逐只正式身份")
			row.erase("loan")
		_check(old[group] == current[group],group+" 全部原始个体数据不变")
	return true
