extends SceneTree
## 0.2.9 成品写 V12，当前版本迁移并进入群山八区，再由独立进程读档。
const Journey := preload("res://core/journey.gd")
const Run := preload("res://core/dive_run.gd")
const Gear := preload("res://core/gear.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const ZONES := ["yard","rust","loft","mine","dock","cold","works","hangar"]
const MOVES := [[2,1,3,8],[5,4,1,7],[0,3,5,8]]
const RELAYS := ["watch","strike","embers"]
const FLAGS := ["isle_boss","isle_cave","dive_whale","isle_hard","cup_win_11","paid_dress"]
var checks := 0
var errors := 0
var path := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in ["--write","--migrate","--read"] or not args[1].is_valid_int():
		quit(2)
		return
	path = "user://p17-04-transfer-%s.json" % args[1]
	seed(1704)
	var ok := _write() if args[0]=="--write" else _verify(args[0]=="--migrate")
	_check(ok,"执行到流程末尾")
	print("P17_04_TRANSFER %s checks=%d errors=%d" % [args[0],checks,errors])
	quit(0 if errors==0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _write() -> bool:
	if Journey.VERSION!=12 or Journey.ZONES.size()!=12: return false
	for suffix in ["",".tmp",".bak",".p16.bak",".expected"]:
		if FileAccess.file_exists(path+suffix): return false
	var j := Journey.new()
	j.restore(path)
	j.hero = "c2"
	j.following = false
	j.boss_won = true
	j.trainer_won = true
	j.records.turtle = 4
	for key in FLAGS: j.marks[key] = true
	for key in j.vault: j.vault[key] = true
	j.tracked = "watch"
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
	_check(j.wear(ember,"watch") and j.wear(twin,"ballast"),"旧版同名个体分别穿戴")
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
	j.dive_stats = {"runs":7,"wins":3,"retreats":2,"losses":2,"relics":4,"best":6,
			"hard_wins":1,"master_wins":1,"best_depth":2}
	if not Run.start(j,21794,2): return false
	var route := Run.route(j.dive)
	j.dive.merge({"step":3,"path":["fight","ruins",route[2][0]],"coins":73,"hp":[19,0],"relics":1},true)
	for id in ["sparkle","lifeline","flask"]:
		_check(Run.apply_boon(j,id),"旧版强化 "+id)
	_check(Run.choose(j,1)=="sky" and j.save(),"真实 V12 大师航次锁定星砂天井")
	var original := FileAccess.get_file_as_string(path)
	var data: Dictionary = JSON.parse_string(original)
	_check(data.version==12 and data.storage.size()==59 and data.cooldowns.size()==12 and data.positions.size()==12
			and data.dive.difficulty==2 and data.dive.chart==1 and data.dive.choice==1,"V12 样本结构")
	var stream := FileAccess.open(path+".expected",FileAccess.WRITE)
	if stream==null: return false
	stream.store_string(JSON.stringify({"text":original,"route":route,"draft":Run.draft(j.dive)}))
	stream.close()
	return true


func _verify(migrate: bool) -> bool:
	if Journey.VERSION not in [14,15,16,17] or not FileAccess.file_exists(path) or not FileAccess.file_exists(path+".expected"): return false
	var ref: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path+".expected"))
	var old: Dictionary = JSON.parse_string(ref.text)
	var archive := path+".p16.bak"
	var before := FileAccess.get_file_as_string(path)
	if migrate:
		if FileAccess.file_exists(archive) or before!=ref.text: return false
	elif not FileAccess.file_exists(archive): return false
	var j := Journey.new()
	j.restore(path)
	if not j.loaded or not j.error.is_empty(): return false
	var helper = load("res://core/field_power.gd")
	var layout = load("res://world/ridge_layout.gd")
	if not helper or not layout: return false
	var expected_zones := 43 if Journey.VERSION==17 else 35 if Journey.VERSION==16 else (27 if Journey.VERSION==15 else 20)
	_check(Journey.ZONES.size()==expected_zones and Journey.ZONES.slice(12,20)==ZONES,"原十二区和群山八区顺序不变")
	_check(j.hero=="c2" and not j.following and j.tracked=="watch" and j.marks.has_all(FLAGS)
			and j.trainer_won and j.boss_won and j.records.turtle==4 and j.vault==old.vault,"主角与旧任务")
	var ember: Dictionary = j.party[0]
	var twin: Dictionary = j.storage[0]
	_check(ember.loan and not twin.loan and ember.nickname=="海风" and twin.nickname==ember.nickname and ember.favorite
			and ember.hp==41 and ember.gear=="watch" and twin.gear=="ballast" and not twin.has("loadouts"),"同名个体保留")
	_check(ember.level==17 and twin.level==17 and ember.stage==old.party[0].stage and twin.stage==old.storage[0].stage,
			"低于新版终形等级的同名个体不退化")
	_check(is_same(j.presets[0][0],ember) and is_same(j.presets[1][0],twin) and is_same(j.presets[2][2],ember),
			"阵容引用不串位")
	for i in 3:
		_check(ember.loadouts[i].moves==MOVES[i] and ember.loadouts[i].relay==RELAYS[i],"配招槽 "+str(i))
	_check(j.gear_bag.plate==Journey.MAX_COUNT and j.bag.revive==9007199254740993 and j.bag.crystal==7,
			"超大整数与进化资源")
	_check(j.storage.size()==59 and old.storage.size()==59,"原有 58 族与同名个体，不额外生成伙伴")
	for i in 58:
		var saved: Dictionary = old.storage[i+1]
		var actual: Dictionary = j.storage[i+1]
		_check(actual.id==saved.id and actual.stage==saved.stage and actual.level==20 and actual.hp==saved.hp,
				"保留成员 "+actual.id)
	if migrate:
		_check(j.zone=="magnet" and j.feet==Vector2(455.5,672) and j.cooldowns.ray==9.5
				and j.positions.size()==12 and j.marks==old.marks,"未擅自到访新区")
		_check(Run.current(j.dive)=="sky" and Run.route(j.dive)==ref.route and Run.draft(j.dive)==ref.draft
				and j.dive.boons==["sparkle","lifeline","flask"] and j.dive.hp==[19,0],"保留原分支、抽选和强化")
		_check(not j.wear(ember,"") and not j.apply_preset(1) and not j.apply_loadout(ember,2),"远征锁定仍生效")
		_check(j.save() and FileAccess.get_file_as_string(archive)==ref.text,"首次升级存盘原件逐字保留")
		var fresh: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		_check(fresh.version==Journey.VERSION and fresh.cooldowns.size()==expected_zones,"当前分区数量")
		for z in Journey.ZONES.slice(12):
			_check(fresh.cooldowns[z]=={} and not fresh.positions.has(z) and not fresh.marks.has("rt_visit_"+z),
					"仅补空冷却 "+z)
			fresh.cooldowns.erase(z)
		fresh.version = old.version
		fresh.erase("hunt")
		if Journey.VERSION>=15:
			_check(fresh.tide_phase==0 and fresh.tide_left==90 and fresh.rare_intro and not fresh.fast_wild,"潮汐和战斗偏好默认值")
			for key in ["tide_phase","tide_left","rare_intro","fast_wild"]: fresh.erase(key)
		_check(fresh==old,"所有旧字段逐项相等")
		_check(Run.site(j,{"coins":60,"relic":true}) and not Run.site(j,{"coins":60,"relic":true}) and j.save(),
				"旧航次可继续且不重复发奖")
		j.restore(path)
		_check(j.dive.step==4 and j.dive.path.back()=="sky" and j.dive.pick and j.dive.relics==2
				and j.dive.coins==133 and j.dive_stats.master_wins==1,"续航后重读")
		_check(Run.end_run(j,"retreats").paid==133 and Run.end_run(j,"retreats").is_empty(),"保留旧救援绳索")
		for i in ZONES.size():
			var z: String = ZONES[i]
			j.travel_to(z)
			j.feet = layout.SPAWN[z]
			j.cooldowns.ex01 = 3.25+i
			j.marks["rt_visit_"+z] = true
			j.marks["rt_"+z+"_box"] = true
			if z in ["dock","works"]: _check(helper.use(j,"skill").contains("获得"),"使用旧伙伴的能力 "+z)
			_check(j.save(),"写入新区 "+z)
		j.marks.rt_hangar_boss = true
		j.marks.rt_works_power = true
		_check(j.save(),"新增剧情标记")
	_check(j.zone=="hangar" and j.feet==layout.SPAWN.hangar and j.positions.size()==20
			and j.marks.rt_hangar_boss and j.marks.rt_works_power,"从机库继续")
	_check(j.dive=={} and j.dive_stats.retreats==3 and j.dive_stats.runs==8 and j.dive_stats.best_depth==2
			and j.coins==3333 and j.bag.net==18 and j.bag.cleanse==3,"原库存加正常结算与能力奖励")
	for i in Journey.ZONES.size():
		var z: String = Journey.ZONES[i]
		j.zone = z
		if i<12:
			_check(j.cooldowns.ray==2.5+i and j.positions[z]==Vector2(old.positions[z][0],old.positions[z][1]),"原地图 "+z)
		elif i>=20:
			_check(j.cooldowns.is_empty() and not j.positions.has(z) and not j.marks.has("visit_"+z),"未到访新区 "+z)
		else:
			_check(j.marks.has("rt_visit_"+z) and j.marks.has("rt_"+z+"_box")
					and j.cooldowns.ex01==3.25+i-12 and j.positions[z]==layout.SPAWN[z],"新增地图 "+z)
			if z in ["dock","works"]:
				_check(not helper.can_use(j,"skill") and helper.prompt(j,"skill").contains("已探索"),"保留已完成能力点 "+z)
	if not migrate: _check(FileAccess.get_file_as_string(path)==before,"可重复只读验证")
	_check(FileAccess.get_file_as_string(archive)==ref.text,"轮换后 V12 原件始终不变")
	return true
