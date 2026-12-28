extends SceneTree
## 分别用 0.2.2 的程序包写入、0.2.3 迁移、重启读取。每次在隔离目录使用全新数字标识。
const Journey := preload("res://core/journey.gd")
const Growth := preload("res://battle/growth.gd")
const Species := preload("res://battle/species.gd")
const Duel := preload("res://battle/duel.gd")
var checks := 0
var errors := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["--write","--migrate","--read"] or not args[1].is_valid_int():
		quit(2)
		return
	var path := "user://p10-04-upgrade-%s.json" % args[1]
	var ok: bool = _legacy(path) if args[0]=="--write" else _current(path,args[0]=="--migrate")
	_check(ok,"流程执行完毕")
	print("P10_04_TRANSFER %s checks=%d errors=%d" % [args[0],checks,errors])
	quit(0 if errors==0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _legacy(path: String) -> bool:
	if Journey.VERSION != 5: return false
	for suffix in ["",".bak",".tmp",".p9.bak"]:
		if FileAccess.file_exists(path+suffix): return false
	var j := Journey.new()
	j.restore(path)
	j.hero = "c2"
	j.following = false
	j.boss_won = true
	j.trainer_won = true
	j.travel_to("vault")
	j.vault.bell_a = true
	j.vault.hidden = true
	j.feet = Vector2(402,205)
	j.bag.crystal = 5
	j.bag.chest = 9
	j.bag.revive = 9007199254740993
	var u: Dictionary = j.party[0]
	Growth.award(u,220)
	Growth.refund(u)
	_check(Growth.spend(u,3) and Growth.free_points(u)==14,"旧版空闲点")
	u.moves.assign([5,1,2,8])
	j.party[1].stage = 2
	Growth.ensure(j.party[1])
	var twin := u.duplicate(true)
	twin.hp = 0
	j.storage.append(twin)
	_check(j.save() and u.stage==1 and j.storage[0].stage==1,"旧版同族队伍与仓库")
	return true


func _current(path: String, first: bool) -> bool:
	if Journey.VERSION != 6 or not FileAccess.file_exists(path): return false
	var archive := path+".p9.bak"
	var raw := FileAccess.get_file_as_string(path if first else archive)
	var data: Dictionary = JSON.parse_string(raw)
	_check(data.version==5,"保留 V5 原件")
	var j := Journey.new()
	j.restore(path)
	if not j.loaded or not j.error.is_empty(): return false
	_check(j.hero=="c2" and not j.following and j.zone=="vault" and j.feet==Vector2(402,205),"保留位置与跟随选择")
	_check(j.boss_won and j.trainer_won and j.vault.bell_a and j.vault.hidden and not j.vault.boss,
			"普通首胜和遗窟进度")
	_check(j.bag.crystal==5 and j.bag.chest==(9 if first else 8) and j.bag.revive==9007199254740993+int(not first),
			"大整数、V5 箱子不重复补偿")
	_check(j.party[1].stage==2 and j.party[1].level==1 and j.storage[0].hp==0 and j.evolutions.is_empty(),
			"低等级终形与仓库不回退")
	_check(j.party[0].moves==[5,1,2,8] and Growth.free_points(j.party[0])==14,"防御四槽和空闲点")
	var wins: Dictionary = j.get("records")
	_check(wins.size()==5 and wins.meadow==int(not first),"新增战绩迁移和读回")
	if first:
		j.party[0].nickname = "向海"
		j.storage[0].nickname = "同伴"
		j.storage[0].favorite = true
		var duel := Duel.new()
		duel.start_trainer(j.party,[Species.make("reed")])
		var state := duel.snapshot()
		state.contest_id = "meadow"
		state.outcome = "won"
		state.winner = 0
		state.teams[1][0].hp = 0
		_check(j.call("finish_extra",state,"meadow").contains("首胜"),"迁移后挑战")
		j.use_item("chest")
		_check(j.save(),"保存新版本")
	else:
		_check(j.party[0].nickname=="向海" and j.storage[0].nickname=="同伴" and j.storage[0].favorite,
				"同族同个体值仍分别保留昵称收藏")
		j.vault_action("hidden")
		_check(j.bag.crystal==5 and j.bag.chest==8,"已领权益不重发")
	_check(FileAccess.get_file_as_string(archive)==raw and JSON.parse_string(FileAccess.get_file_as_string(path)).version==6,
			"V6 写入和原件逐字核对")
	return true
