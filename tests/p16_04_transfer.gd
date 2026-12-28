extends SceneTree
## 同一脚本由 0.2.8 成品写档，再由新版迁移、重读。三个进程共享同一隔离目录和编号。
const Journey := preload("res://core/journey.gd")
const Gear := preload("res://core/gear.gd")
const Run := preload("res://core/dive_run.gd")
const Growth := preload("res://battle/growth.gd")
const Species := preload("res://battle/species.gd")
const MOVES := [[2,1,3,8],[5,4,1,7],[0,3,5,8]]
const RELAYS := ["watch","strike","embers"]
var checks := 0
var errors := 0
var path := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["--write","--migrate","--read"] or not args[1].is_valid_int():
		quit(2)
		return
	path = "user://p16-04-transfer-%s.json" % args[1]
	seed(1604)
	var ok := _write() if args[0]=="--write" else _verify(args[0]=="--migrate")
	_check(ok,"执行到流程末尾")
	print("P16_04_TRANSFER %s checks=%d errors=%d" % [args[0],checks,errors])
	quit(0 if errors==0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _write() -> bool:
	if Journey.VERSION!=11: return false
	for suffix in ["",".tmp",".bak",".p15.bak",".expected"]:
		if FileAccess.file_exists(path+suffix): return false
	var j := Journey.new()
	j.restore(path)
	j.hero = "c2"
	j.following = false
	j.boss_won = true
	j.trainer_won = true
	j.records.turtle = 3
	j.marks = {"isle_boss":true,"isle_cave":true,"dive_whale":true,"isle_hard":true,"cup_win_11":true}
	j.tracked = "watch"
	for key in j.vault: j.vault[key] = true
	for i in Journey.ZONES.size():
		j.travel_to(Journey.ZONES[i])
		j.feet = Vector2(223.25+i,450.5+10*i)
		j.cooldowns.ray = 2.5+i
	j.travel_to("magnet")
	j.feet = Vector2(455.5,672)
	j.bag = {"potion":8,"revive":9007199254740993,"chest":3,"crystal":7,"tonic":4,"net":15}
	j.coins = 3200
	for id in Gear.IDS: _check(j.grant(0,id),"旧装备 "+id)
	j.gear_bag.plate = Journey.MAX_COUNT
	var ember: Dictionary = j.party[0]
	ember.level = 17
	Growth.ensure(ember)
	j.collect_evolutions()
	ember.nickname = "海风"
	ember.favorite = true
	ember.hp = 41
	var twin := ember.duplicate(true)
	twin.loan = false
	j.storage.append(twin)
	_check(j.wear(ember,"coil") and j.wear(twin,"surge"),"旧版同名个体分别穿戴")
	for i in 3:
		ember.moves.assign(MOVES[i])
		ember.relay = RELAYS[i]
		_check(j.save_loadout(ember,i),"旧版配招 "+str(i))
	_check(j.save_preset(0) and j.exchange_units(0,0) and j.save_preset(1) and j.withdraw(0)
			and j.save_preset(2) and j.apply_preset(0),"三个跨仓预设")
	for id in Species.WILD:
		var u := Species.make(id)
		u.level = 20
		u.loan = false
		Growth.ensure(u)
		j.storage.append(u)
	j.collect_evolutions()
	j.dive_stats = {"runs":7,"wins":3,"retreats":2,"losses":2,"relics":4,"best":6}
	# 用旧程序实际抽出一条含事件的路线和待选强化，作为新程序的独立对照。
	var number := 1
	while number<256 and "event" not in Run.route({"seed":number})[2]: number += 1
	if not Run.start(j,number): return false
	var route := Run.route(j.dive)
	var event_slot: int = route[2].find("event")
	if event_slot<0: return false
	j.dive.merge({"step":1,"path":["fight"],"coins":30,"hp":[19,0],"pick":true},true)
	_check(Run.take(j,0) and Run.choose(j,0)=="ruins" and Run.site(j,{"coins":43,"relic":true}),"进入旧强化选择点")
	var event_state := j.dive.duplicate(true)
	event_state.choice = event_slot
	event_state.pick = false
	var reference := {"route":route,"options":Run.draft(j.dive),"story":Run.story(event_state)}
	_check(j.dive.step==2 and j.dive.pick and not reference.story.is_empty() and j.save(),"写入 V11 旧航图")
	reference.text = FileAccess.get_file_as_string(path)
	var old: Dictionary = JSON.parse_string(reference.text)
	_check(old.version==11 and not old.dive.has("chart") and not old.dive.has("difficulty")
			and old.storage.size()==59 and old.party[0].loadouts.size()==3,"旧格式确实来自 V11")
	var file := FileAccess.open(path+".expected",FileAccess.WRITE)
	if file==null: return false
	file.store_string(JSON.stringify(reference))
	file.close()
	return true


func _verify(migrate: bool) -> bool:
	if Journey.VERSION!=12 or not FileAccess.file_exists(path) or not FileAccess.file_exists(path+".expected"): return false
	var ref: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path+".expected"))
	var original: Dictionary = JSON.parse_string(ref.text)
	var archive := path+".p15.bak"
	if migrate:
		if FileAccess.file_exists(archive) or FileAccess.get_file_as_string(path)!=ref.text: return false
	elif not FileAccess.file_exists(archive): return false
	var j := Journey.new()
	j.restore(path)
	if not j.loaded or not j.error.is_empty() or j.dive.is_empty(): return false
	var ember: Dictionary = j.party[0]
	var twin: Dictionary = j.storage[0]
	_check(ember.loan and not twin.loan and ember.nickname==twin.nickname and ember.favorite and ember.level==17
			and ember.hp==41 and not twin.has("loadouts"),"同族同名仍为独立个体")
	for i in 3:
		_check(ember.loadouts[i].moves==MOVES[i] and ember.loadouts[i].relay==RELAYS[i],"配招槽 "+str(i))
	_check(is_same(j.presets[0][0],ember) and is_same(j.presets[1][0],twin) and is_same(j.presets[2][2],ember),
			"旧预设仍引用正确个体")
	for i in Species.WILD.size():
		var before: Dictionary = original.storage[i+1]
		var after: Dictionary = j.storage[i+1]
		_check(before.id==after.id and before.level==after.level and before.stage==after.stage and before.hp==after.hp,
				"仓库成员 "+str(i))
	_check(j.zone=="magnet" and j.feet==Vector2(455.5,672) and j.positions.size()==12 and j.cooldowns.ray==9.5
			and j.marks==original.marks and j.records.turtle==3 and j.tracked=="watch","岛上位置与旅程")
	_check(j.gear_bag.plate==Journey.MAX_COUNT and j.bag.revive==9007199254740993 and j.bag.crystal==7,"超大整数")
	_check(not j.wear(ember,"") and not j.apply_loadout(ember,1) and not j.apply_preset(1),"航次锁定")
	if migrate:
		_check(j.dive.difficulty==0 and j.dive.chart==0 and j.dive.hp==[19,0] and j.dive.pick
				and j.dive.relics==1 and j.dive.coins==73 and ember.gear=="coil" and twin.gear=="surge","继承原航次")
		_check(Run.route(j.dive)==ref.route and Run.draft(j.dive)==ref.options,"原地图、原强化选项逐一相同")
		_check(j.save() and FileAccess.get_file_as_string(archive)==ref.text,"首存保留逐字相同的 V11 原件")
		var fresh: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		_check(fresh.version==12 and fresh.dive.chart==0 and fresh.dive.difficulty==0,"V12 格式")
		fresh.version = original.version
		fresh.dive.erase("chart")
		fresh.dive.erase("difficulty")
		_check(fresh==original,"首次升级所有旧字段一致")
		var branch: int = ref.route[2].find("event")
		_check(Run.take(j,1) and Run.choose(j,branch)=="event" and Run.story(j.dive)==ref.story,"继续原事件")
		_check(j.save() and Run.end_run(j,"retreats").paid==36 and j.dive.is_empty(),"旧航次只结算一次")
		_check(j.buy_gear("watch") and j.wear(ember,"watch") and j.buy_gear("ballast") and j.wear(twin,"ballast"),
				"换上新装备")
		# 预置新航次中段，锁定第二条探索支路，交给下一进程继续。
		if not Run.start(j,912): return false
		j.dive.merge({"difficulty":2,"step":3,"path":["fight","ruins",Run.route(j.dive)[2][0]],
				"boons":["sparkle","lifeline","flask"],"coins":88,"relics":1},true)
		j.dive_stats.merge({"hard_wins":2,"master_wins":1,"best_depth":2},true)
		_check(Run.choose(j,1)=="sky" and j.save(),"新断点保存")
	_check(j.dive.difficulty==2 and j.dive.chart==1 and j.dive.step==3 and j.dive.choice==1
			and Run.current(j.dive)=="sky" and j.dive.boons==["sparkle","lifeline","flask"],"星砂天井入口")
	_check(j.dive_stats=={"runs":9,"wins":3,"losses":2,"retreats":3,"relics":4,"best":6,
			"hard_wins":2,"master_wins":1,"best_depth":2},"原统计和新增统计")
	_check(j.coins==3236-Gear.DATA.watch.price-Gear.DATA.ballast.price and ember.gear=="watch"
			and twin.gear=="ballast" and j.gear_bag.coil==1 and j.gear_bag.surge==1
			and not j.gear_bag.has("watch") and not j.gear_bag.has("ballast"),"扣款和返还精确")
	if not migrate:
		# 另存继续探索的结果，让同一升级产物可由多个新进程重复核对。
		var checkpoint := FileAccess.get_file_as_string(path)
		var probe := path+".probe-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()]
		if FileAccess.file_exists(probe) or FileAccess.file_exists(probe+".tmp"): return false
		j.file_path = probe
		_check(Run.site(j,{"relic":true,"coins":80}) and not Run.site(j,{"relic":true,"coins":80}) and j.save(),
				"继续新探索，只给一次奖励")
		var restored := Journey.new()
		restored.restore(probe)
		_check(FileAccess.get_file_as_string(path)==checkpoint,"重读不改迁移结果")
		if FileAccess.file_exists(probe): DirAccess.remove_absolute(ProjectSettings.globalize_path(probe))
		_check(restored.dive.path[-1]=="sky" and restored.dive.step==4 and restored.dive.coins==168
				and restored.dive.relics==2 and restored.dive.pick,"新探索完成后重读")
	_check(FileAccess.get_file_as_string(archive)==ref.text,"连续轮换仍保留原件")
	return true
