extends SceneTree
## 旧成品建 V10 样本，新版迁移和重读。三个进程共享隔离目录和一个新的数字编号。
const Journey := preload("res://core/journey.gd")
const Growth := preload("res://battle/growth.gd")
const Species := preload("res://battle/species.gd")
const SETS := [[2,1,3,8],[5,4,1,7],[0,3,5,8]]
const RELAYS := ["watch","strike","embers"]
var checks := 0
var errors := 0
var path := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["--write","--migrate","--read"] or not args[1].is_valid_int():
		quit(2)
		return
	path = "user://p15-04-transfer-%s.json" % args[1]
	seed(1504)
	var ok := _write() if args[0]=="--write" else _verify(args[0]=="--migrate")
	_check(ok,"执行到流程末尾")
	print("P15_04_TRANSFER %s checks=%d errors=%d" % [args[0],checks,errors])
	quit(0 if errors==0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _write() -> bool:
	if Journey.VERSION!=10: return false
	for suffix in ["",".bak",".tmp",".p14.bak"]:
		if FileAccess.file_exists(path+suffix): return false
	var j := Journey.new()
	j.restore(path)
	j.hero = "c2"
	j.following = false
	j.boss_won = true
	j.trainer_won = true
	for key in j.vault: j.vault[key] = true
	j.records.turtle = 3
	j.marks = {"isle_boss":true,"isle_hard":true,"isle_cave":true,"paid_dress":true,"cup_win_11":true}
	j.tracked = "watch"
	for i in Journey.ZONES.size():
		j.travel_to(Journey.ZONES[i])
		j.feet = Vector2(220.25+62*i,440.5+i)
		j.cooldowns.ray = 1.25+i
		j.marks["visit_"+j.zone] = true
	j.bag = {"potion":8,"revive":9007199254740993,"chest":2,"crystal":4,"net":1,"tonic":5,"group":3}
	var first: Dictionary = j.party[0]
	first.level = 12
	Growth.ensure(first)
	j.collect_evolutions()
	first.favorite = true
	first.nickname = "海鸥"
	first.relay = RELAYS[0]
	first.moves.assign(SETS[0])
	first.hp = 17
	j.party[1].hp = 0
	var twin := first.duplicate(true)
	twin.loan = false
	j.storage.append(twin)
	_check(j.grant(1100,"coil") and j.wear(first,"coil") and j.grant(0,"surge") and j.wear(twin,"surge"),
			"同族不同装备")
	_check(j.save_preset(0) and j.exchange_units(0,0) and j.save_preset(1) and j.withdraw(0)
			and j.save_preset(2) and j.apply_preset(0),"交叉预设")
	for id in Species.WILD:
		var member := Species.make(id)
		member.level = 20
		member.loan = false
		Growth.ensure(member)
		j.storage.append(member)
	j.collect_evolutions()
	for i in range(1,j.storage.size()): j.storage[i].hp = j.storage[i].max_hp
	_check(j.storage.size()==59 and is_same(j.storage[0],twin) and j.save(),"写入旧程序全部家族")
	_check(JSON.parse_string(FileAccess.get_file_as_string(path)).version==10,"原始版本")
	return true


func _verify(migrate: bool) -> bool:
	if Journey.VERSION!=11 or not FileAccess.file_exists(path): return false
	var archive := path+".p14.bak"
	if not migrate and not FileAccess.file_exists(archive): return false
	var original := FileAccess.get_file_as_string(path if migrate else archive)
	var old: Dictionary = JSON.parse_string(original)
	_check(old.version==10 and not old.has("dive") and not old.has("dive_stats")
			and not old.party[0].has("loadouts") and old.storage.size()==59,"真实 V10 格式")
	# 动态类型使同一个脚本可由未实现 V11 接口的旧程序解析。
	var j = Journey.new()
	j.restore(path)
	if not j.loaded or not j.error.is_empty(): return false
	var ember: Dictionary = j.party[0]
	if migrate:
		_check(j.dive=={} and j.dive_stats=={} and not ember.has("loadouts"),"新字段按需加入")
		_check(j.save() and FileAccess.get_file_as_string(archive)==original,"升级时原件逐字一致")
		var upgraded: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		_check(upgraded.version==11 and upgraded.dive=={} and upgraded.dive_stats=={},"V11 默认远征状态")
		upgraded.erase("dive")
		upgraded.erase("dive_stats")
		upgraded.version = old.version
		_check(upgraded==old,"首次升级原有字段逐项相同")
		for i in 3:
			ember.moves.assign(SETS[i])
			ember.relay = RELAYS[i]
			_check(j.save_loadout(ember,i),"保存第 %d 组" % (i+1))
		var order := range(j.storage.size())
		order.reverse()
		_check(j.organize_storage(order),"仓库倒序")
		j.dive = {"seed":2815,"step":2,"path":["fight","ruins"],"boons":["shell"],"hp":[14,0],
				"bag":{"potion":1,"revive":1,"group":0,"cleanse":1,"tonic":1},"coins":75,"relics":1,"pick":true,"choice":-1}
		j.dive_stats = {"runs":4,"wins":1,"losses":1,"retreats":1,"best":6,"relics":2}
		_check(j.save(),"保存远征强化选择点、配招和仓位")
	_check(j.dive.seed==2815 and j.dive.step==2 and j.dive.path==["fight","ruins"] and j.dive.boons==["shell"]
			and j.dive.pick and j.dive.choice==-1 and j.dive.hp==[14,0] and j.dive.coins==75 and j.dive.relics==1
			and j.dive.bag.group==0 and j.dive.bag.tonic==1,"远征断点未污染原始血量和背包")
	_check(j.dive_stats=={"runs":4,"wins":1,"losses":1,"retreats":1,"best":6,"relics":2},"航次统计")
	_check(j.hero=="c2" and not j.following and j.vault==old.vault and j.boss_won and j.trainer_won
			and j.records.turtle==3 and j.marks==old.marks and j.tracked=="watch","主角、首胜、徽章与任务")
	_check(j.coins==1220 and j.bag.revive==9007199254740993 and j.bag.crystal==4 and j.bag.chest==2
			and j.bag.net==1 and j.bag.tonic==5 and j.bag.group==3 and j.bag.size()==7,"金币、旧箱及超大整数")
	_check(j.zone=="core" and j.feet==j.positions.core and j.positions.size()==12,"原地继续")
	for i in Journey.ZONES.size():
		var zone: String = Journey.ZONES[i]
		j.zone = zone
		_check(j.cooldowns.ray==1.25+i and j.positions[zone]==Vector2(220.25+62*i,440.5+i),"位置与冷却 "+zone)
	var twin: Dictionary = j.storage.back()
	_check(ember.nickname=="海鸥" and ember.favorite and ember.loan and ember.gear=="coil" and ember.hp==17
			and ember.iv==old.party[0].iv.map(func(n):return int(n)) and ember.stage==2 and ember.level==12
			and twin.nickname==ember.nickname and twin.gear=="surge" and not twin.loan and not twin.has("loadouts"),
			"同族同名个体、配招和装备隔离")
	for i in Species.WILD.size():
		var stored: Dictionary = j.storage[i]
		var prior: Dictionary = old.storage[58-i]
		_check(stored.id==prior.id and stored.hp==prior.hp and stored.level==20 and stored.stage==prior.stage,
				"仓位与个体 "+stored.id)
	_check(not j.apply_preset(1) and not j.wear(ember,"") and not j.apply_loadout(ember,0),"断点锁队")
	j.dive = {}
	for i in 3:
		_check(j.apply_loadout(ember,i) and ember.moves==SETS[i] and ember.relay==RELAYS[i],"应用第 %d 组" % (i+1))
	_check(j.apply_preset(1) and is_same(j.party[0],twin) and j.apply_preset(2) and is_same(j.party[2],ember)
			and j.apply_preset(0) and j.party[1].hp==0,"三阵容仍指向原个体")
	_check(FileAccess.get_file_as_string(archive)==original and JSON.parse_string(FileAccess.get_file_as_string(path)).version==11,
			"再存档后原件不变")
	return true
