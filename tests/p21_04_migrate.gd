extends SceneTree
## 同一隔离 APPDATA，依次由 0.2.13 --write、0.2.18 --upgrade、0.2.18 --read 启动。
## 使用旧成品时只加载旧版已有的资源。每轮使用一个新数字编号。
const Journey = preload("res://core/journey.gd")
const SKY := ["skydock","plumetown","cloudfield","invertwood","windgorge","boltisle","skycity","skytemple"]
const LOW := {"ex01":[4,1],"ex18":[6,1],"ex03":[8,1],"bay10":[10,2]}
const FLAGS := ["rt_hangar_boss","bay_door","bay_boss","bay_portal","visit_sanctum","visit_port"]
var checks := 0
var errors := 0
var path := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or not args[1].is_valid_int() or args[0] not in ["--write","--upgrade","--migrate","--read"]:
		quit(2)
		return
	seed(210415)
	path = "user://p21-04-transfer-"+args[1]+".json"
	var complete := _write() if args[0]=="--write" else _verify(args[0]!="--read")
	_check(complete,"走完本阶段")
	print("P21_04_MIGRATE %s checks=%d errors=%d" % [args[0],checks,errors])
	quit(1 if errors else 0)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	printerr("FAIL ",label)


func _write() -> bool:
	if Journey.VERSION!=15 or Journey.ZONES.size()!=27 or Journey.Species.WILD.size()!=68: return false
	for suffix in ["",".expected",".p20.bak",".bak",".manual",".slot",".slot2",".slot3"]:
		if FileAccess.file_exists(path+suffix): return false
	var j := Journey.new()
	j.restore(path)
	j.hero = "c2"
	j.coins = 1730
	j.bag.crystal = 4
	j.bag.net = 11
	j.bag.potion = 9007199254740993
	j.boss_won = true
	j.trainer_won = true
	j.records.turtle = 5
	for key in FLAGS: j.marks[key] = true
	j.tide_phase = 3
	j.tide_left = 16.75
	j.rare_intro = false
	j.fast_wild = true
	j.travel_to("port")
	j.feet = Vector2(413.75,544.5)
	j.travel_to("sanctum")
	j.feet = Vector2(1259.25,532.5)
	j.cooldowns.bay10 = 8.25
	for id in Journey.Species.WILD:
		var unit := Journey.Species.make(id)
		unit.level = LOW[id][0] if id in LOW else 12
		unit.rare = true
		unit.loan = false
		unit.favorite = true
		unit.locked = true
		unit.captured = {"zone":j.Hunt.Habitats.zone(id),"date":"2026-12-27","level":unit.level}
		Journey.Growth.ensure(unit)
		Journey.Growth.auto_spend(unit)
		if id in LOW: j.party.append(unit)
		else: j.storage.append(unit)
	j.party[0].level = 8
	Journey.Growth.ensure(j.party[0])
	j.collect_evolutions()
	var early: Dictionary
	for i in j.party.size():
		if j.party[i].id=="ex01":
			early = j.party[i]
			early.nickname = "海风"
			_check(j.use_item("crystal",i).contains("进化"),"旧规则四级潮晶首进化")
	_check(j.use_item("crystal",0).contains("进化") and j.party[0].stage==2,"旧规则八级潮晶终形")
	for unit in j.party:
		if unit.id in LOW:
			_check(unit.stage==LOW[unit.id][1],"旧版真实形态 "+unit.id)
	if early.is_empty() or errors: return false
	early.hp = 14
	_check(j.save_preset(0) and j.exchange_units(0,0) and j.save_preset(1)
			and j.exchange_units(0,0) and j.save_preset(2),"保存两个跨仓阵容与一个共享阵容")
	j.hunt.select("ex26")
	j.hunt.progress.ex26 = 13
	j.hunt.start_event("ex26")
	if not j.save(): return false
	var raw := FileAccess.get_file_as_string(path)
	var old: Dictionary = JSON.parse_string(raw)
	_check(old.version==15 and old.marks.bay_portal and old.hunt.caught.size()==68 and old.storage.size()==64
			and old.bag.crystal==2 and old.bag.net==16 and old.coins==1730,"完整 V15 收藏与首胜样本")
	var file := FileAccess.open(path+".expected",FileAccess.WRITE)
	if not file: return false
	file.store_string(raw)
	file.close()
	return true


func _verify(upgrade: bool) -> bool:
	if Journey.VERSION!=17 or not FileAccess.file_exists(path+".expected"): return false
	var slots = load("res://core/save_slots.gd")
	var map = load("res://world/sky/layout.gd")
	var sky = load("res://ui/sky_trip.gd").new()
	var raw := FileAccess.get_file_as_string(path+".expected")
	var old: Dictionary = JSON.parse_string(raw)
	var archive := path+".p20.bak"
	var before := FileAccess.get_file_as_string(path)
	if old.version!=15 or (upgrade and (raw!=before or FileAccess.file_exists(archive))): return false
	_check(slots.active_path(path)==path and slots.index_of(path,path)==1,"旧档直接作为一号槽")
	_check(Journey.ZONES.size()==43 and Journey.ZONES.slice(27,35)==SKY and Journey.ZONES.slice(35)==["sands","moonwell","bonefield","jadepool","sandrift","mirage","sunken","hourtemple"],"保留浮空八区顺序，沙海八区追加")
	var j := Journey.new()
	j.restore(slots.active_path(path))
	if not j.loaded or not j.error.is_empty(): return false
	_check(j.evolutions.is_empty() and j.hero=="c2" and j.marks.has_all(FLAGS),"原主角和已定位星界门，不重播进化")
	_check(j.boss_won and j.trainer_won and j.records.turtle==5 and j.bag.net==16 and j.bag.crystal==2
			and j.bag.potion==9007199254740993,"旧首胜、精确整数与道具不重发")
	_check(j.tide_phase==3 and j.tide_left==16.75 and not j.rare_intro and j.fast_wild,"潮汐与战斗偏好")
	_check(j.party.size()==6 and j.storage.size()==64 and j.hunt.caught.size()==68 and j.hunt.title()=="云海寻踪者"
			and j.hunt.progress.ex26==13 and j.hunt.is_event("forest","ex26"),"珍稀全册与异动")
	_check(j.party[0].loan and j.party[0].level==8 and j.party[0].stage==2,"八级借用伙伴仍为终形")
	_check(is_same(j.presets[0][0],j.party[0]) and is_same(j.presets[1][0],j.storage[0])
			and is_same(j.presets[2][0],j.party[0]),"预设保持个体引用")
	var roster: Array = j.party+j.storage
	var saved: Array = old.party+old.storage
	if roster.size()!=saved.size(): return false
	for i in range(2,roster.size()):
		var unit: Dictionary = roster[i]
		var row: Dictionary = saved[i]
		# JSON 数值解析为浮点，运行时捕获等级是整数，比较前仅还原这一字段的类型。
		var captured: Dictionary = row.captured.duplicate()
		captured.level = int(captured.level)
		_check(unit.id==row.id and unit.rare and unit.favorite and unit.locked and unit.captured==captured
				and unit.stage==row.stage and unit.hp==row.hp and j.hunt.caught[unit.id]==row.stage,"保留珍稀与来历 "+unit.id)
		if unit.id in LOW:
			_check(unit.level==LOW[unit.id][0] and unit.stage==LOW[unit.id][1],"低于新阈值不回退 "+unit.id)
	_check(j.positions.port==Vector2(413.75,544.5) and j.positions.sanctum==Vector2(1259.25,532.5),"遗湾旧落点")
	var book = slots.new()
	if not book.bind(j,path,false,false): return false
	_check(book.overview(1).portal and book.overview(1).rare==68 and book.overview(2).state=="empty"
			and book.overview(3).state=="empty","槽位、星界门与收藏概况")
	if upgrade:
		_check(j.zone=="sanctum" and j.cooldowns.bay10==8.25 and j.marks==old.marks and j.coins==old.coins,
				"灯母和星门状态不变，不擅自跨区")
		for zone in SKY:
			_check(sky.can_visit(j,zone)==(zone=="skydock"),"已定位旧星门可抵达平台，不跳过剧情 "+zone)
		j.marks.erase("bay_portal")
		_check(not sky.can_visit(j,"skydock"),"只击败灯母而未定位星门，仍不能跨界")
		j.marks.bay_portal = true
		_check(book.backup(1) and FileAccess.get_file_as_string(path+".manual")==raw
				and not FileAccess.file_exists(archive) and FileAccess.get_file_as_string(path)==raw,"浏览与旧版手动备份不升级")
		if not j.save(): return false
		var fresh: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		_check(fresh.version==17 and fresh.cooldowns.size()==43,"首次保存升级 V17")
		for zone in Journey.ZONES.slice(27):
			_check(fresh.cooldowns.get(zone)=={} and not fresh.positions.has(zone) and not fresh.marks.has("visit_"+zone),
					"不提前解锁 "+zone)
			fresh.cooldowns.erase(zone)
		_check(fresh.coins==old.coins+1360 and fresh.marks.get("rare_gift_68",false),"只新增一次 68 族里程碑")
		fresh.marks.erase("rare_gift_68")
		fresh.coins = old.coins
		fresh.version = old.version
		for key in old: _check(fresh.get(key)==old[key],"迁移逐字段一致 "+key)
		_check(fresh==old,"完整 V15 结构保持")
		for i in SKY.size():
			var zone: String = SKY[i]
			j.travel_to(zone)
			j.feet = map.SPAWN[zone]
			j.marks["visit_"+zone] = true
			j.cooldowns.ray = 5.25+i
		if not j.save(): return false
		_check(j.coins==old.coins+1360 and j.bag.net==16,"二次保存不重发任何旧奖励")
		var migrated := FileAccess.get_file_as_string(path)
		if not book.prepare_restore(1,".p20.bak") or not book.confirm_restore(): return false
		var rescued := Journey.new()
		rescued.restore(path)
		_check(rescued.loaded and rescued.error=="" and rescued.zone=="sanctum" and sky.can_visit(rescued,"skydock")
				and FileAccess.get_file_as_string(path)==raw and FileAccess.get_file_as_string(path+".before")==migrated,
				"选用升级前备份，保留迁移后的当前档")
		if not book.bind(rescued,path,false,false) or not book.prepare_restore(1,".before") or not book.confirm_restore(): return false
		_check(FileAccess.get_file_as_string(path)==migrated,"从恢复前留档回到 V17，逐字节一致")
	else:
		_check(before==FileAccess.get_file_as_string(path) and j.zone=="skytemple" and j.feet==map.SPAWN.skytemple,
				"独立进程从新世界继续，读取不改文件")
		_check(j.coins==old.coins+1360 and j.marks.rare_gift_68,"重启后奖励不叠加")
		for i in SKY.size():
			var zone: String = SKY[i]
			j.travel_to(zone)
			_check(j.positions[zone]==map.SPAWN[zone] and j.cooldowns.ray==5.25+i and j.marks.has("visit_"+zone),
					"跨区持久化 "+zone)
			_check(sky.can_visit(j,zone)==(zone!="skytemple"),"已访问标记也不绕过神殿门锁 "+zone)
		j.travel_to("sanctum")
		_check(j.cooldowns.bay10==8.25 and j.marks.bay_portal and j.marks.bay_boss,"回到已定位的星门")
		_check(j.apply_preset(1) and is_same(j.party[0],j.presets[1][0]) and j.apply_preset(0)
				and j.party[0].stage==2,"跨世界可调用旧预设")
		_check(FileAccess.get_file_as_string(path)==before,"复读验证不改档")
	_check(FileAccess.get_file_as_string(archive)==raw and FileAccess.get_file_as_string(path+".manual")==raw,
			"迁移原件和手动备份逐字一致")
	_check(book.snapshots(1).any(func(entry): return entry.suffix==".p20.bak" and entry.state=="saved"),
			"可列出升级前的 V15 备份")
	return true
