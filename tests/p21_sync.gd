extends SceneTree
## 仅使用内存中的临时队伍、战斗和结算，完全不读写旅行档。
const Sync = preload("res://core/sync_challenge.gd")
const Runner = preload("res://battle/runner.gd")
const Growth = preload("res://battle/growth.gd")
const Species = preload("res://battle/species.gd")
const Journey = preload("res://core/journey.gd")
var checks := 0
var errors := 0


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors <= 20: printerr("FAIL ", label)


func _unit(id: String, level: int) -> Dictionary:
	var u := Species.make(id)
	u.level = level
	u.stage = 2 if level >= 20 else (1 if level >= 10 else 0)
	u.iv = [2,2,2,2,2,2]
	u["trait"] = {"name":"坚韧"}
	Growth.ensure(u)
	Growth.auto_spend(u)
	if level >= 5: Growth.equip(u,3,Growth.SIGNATURE_INDEX)
	if level >= 25: Growth.equip(u,1,Growth.ADVANCED_INDEX)
	u.hp = u.max_hp
	return u


func _start(r: Runner, id: String, party: Array, hard: bool, weakened := false) -> void:
	match id:
		"beacon": r.start_boss(party,hard)
		"warden": r.start_vault(party,"boss",hard)
		"reactor": r.start_reactor(party,hard,weakened)
		"beetle": r.start_beetle(party,hard,weakened)
		"medusa": r.start_medusa(party,hard,0 if weakened else 1)
	r.enable_replacements(true)


func _bounds() -> bool:
	_check(not Sync.unlocked({}) and not Sync.unlocked({"bay_door":true}),"通关前锁定")
	_check(Sync.unlocked({"bay_boss":true}) and Sync.unlocked({"bay_portal":true}),"通关及旧档定位标记")
	var r := Runner.new()
	var team := [_unit("sky01",40)]
	for mode in ["practice","trainer","wild","elite","dive","whale","sky"]:
		match mode:
			"practice": r.reset()
			"trainer": r.start_trainer(team,[_unit("sky19",32)])
			"wild": r.start_wild(team,"sky01",18,true)
			"elite": r.start_vault(team,"elite")
			"dive": r.start_dive(team,[_unit("bud",17)])
			"whale": r.start_whale(team)
			"sky":
				if not r.has_method("start_sky_boss"): continue
				r.call("start_sky_boss",team,false)
		var before := r.snapshot()
		_check(Sync.apply(r,true)==0 and before==r.snapshot(),mode+" 不受影响")
	_start(r,"beacon",team,false)
	r._duel._boss.body.id = "unlisted"
	var alternative := r.snapshot()
	_check(Sync.apply(r,true)==0 and r.snapshot()==alternative,"非本土首领")
	_start(r,"beacon",team,false)
	r.advance(0.05)
	var charged := r.snapshot()
	_check(charged.ticks>0 and Sync.apply(r,true)==0 and charged==r.snapshot(),"禁止中途调整")
	team[0].hp = 0
	_start(r,"beacon",team,false)
	_check(Sync.apply(r,true)==0 and r.snapshot().outcome=="lost","全部倒下")
	return true


func _levels(id: String, hard: bool) -> bool:
	var r := Runner.new()
	var prefix := id+(" 困难 " if hard else " 普通 ")
	var team := [_unit("ember",22),_unit("sky04",40),_unit("bay06",33)]
	team[1].hp = 0
	var original := team.duplicate(true)
	_start(r,id,team,hard)
	var start := r.snapshot()
	var foe: Dictionary = start.teams[1][0]
	_check(foe.id==id and start.hard==hard,prefix+"开始")
	_check(Sync.apply(r,false)==0 and r.snapshot()==start,prefix+"关闭")
	var initial_damage: int = r._duel.options(1)[0].damage
	_check(Sync.apply(r,true)==33,prefix+"以存活伙伴最高等级为准")
	var after := r.snapshot()
	var enemy: Dictionary = after.teams[1][0]
	_check(enemy.level==33 and enemy.max_hp>foe.max_hp and enemy.hp==enemy.max_hp and enemy.stats[0]==enemy.hp,prefix+"本体生命")
	_check(enemy.stats[1]>foe.stats[1] and enemy.stats[3]>foe.stats[3] and r._duel.options(1)[0].damage>initial_damage,prefix+"实际伤害")
	_check(enemy.speed==foe.speed and enemy.guard==foe.guard and after.teams[0]==start.teams[0],prefix+"原有先手和队伍")
	_check(Sync.apply(r,true)==33 and r.snapshot()==after,prefix+"重复调用不叠加")
	if id!="warden":
		_check(after.parts[0].hp==enemy.hp and after.parts[0].max_hp==enemy.max_hp,prefix+"本体部位同步")
		_check(after.parts[1].max_hp>start.parts[1].max_hp and after.parts[2].max_hp>start.parts[2].max_hp,prefix+"可破坏部位")
		_check(r.select_part(1) and r.select_part(0) and r.snapshot().parts==after.parts,prefix+"切换瞄准")
		r._duel._boss.take_hit(7)
		_check(r.snapshot().teams[1][0].hp==enemy.hp-7,prefix+"首击不回落")
	_start(r,id,team,hard)
	_check(team==original and r.snapshot()==start,prefix+"重开无残留")
	for level in [1, foe.get("level",5)]:
		_start(r,id,[_unit("tide",level)],hard)
		var before := r.snapshot()
		_check(Sync.apply(r,true)==0 and r.snapshot()==before,prefix+"低于或等于推荐等级")
	return true


func _mechanics(hard: bool) -> bool:
	var r := Runner.new()
	var team := [_unit("ember",40)]
	for id in ["reactor","beetle","medusa"]:
		_start(r,id,team,hard)
		Sync.apply(r,true)
		var full := r.snapshot()
		_start(r,id,team,hard,true)
		Sync.apply(r,true)
		var weak := r.snapshot()
		match id:
			"reactor":
				_check(weak.grounded and weak.parts[1].hp<full.parts[1].hp,"接地削弱")
				r.select_part(1)
				r._duel._boss.take_hit(weak.parts[1].hp)
				_check(r.snapshot().horns==1 and r.snapshot().teams[1][0].hp==weak.parts[0].hp,"破角无溢出")
			"beetle":
				_check(weak.beetle.weakened and weak.beetle.max_armor==full.beetle.max_armor,"断电保留")
				_check(weak.beetle.armor==roundi(full.beetle.armor*0.35),"削弱比例")
			"medusa":
				_check(weak.medusa.tide==0 and weak.parts[1].hp<full.parts[1].hp,"低潮削弱")
				_check(weak.parts[2].hp==0 and not r.select_part(2),"幻象不提前出场")
				r._duel._boss.take_hit(ceili(weak.parts[0].hp*0.31))
				_check(r.snapshot().parts[2].hp==weak.parts[2].max_hp and r.select_part(2),"触发后幻象满血")
	return true


func _play(r: Runner) -> bool:
	for i in 1200:
		if r.phase=="result": return true
		if r.phase in ["choice","replace"]:
			if not r.submit_auto(): return false
		else:
			r.advance(4.0)
	return false


func _fight(id: String, hard: bool, level: int) -> bool:
	var team := []
	for species in ["sky06","tide","sky07","sky03","bay05","ember"]:
		team.append(_unit(species,level))
	var unchanged := team.duplicate(true)
	var r := Runner.new()
	_start(r,id,team,hard)
	_check(Sync.apply(r,true)==level,"主动同步")
	var enemy: Dictionary = r.snapshot().teams[1][0]
	if not _play(r): return false
	var state := r.snapshot()
	print("SYNC ",id," Lv.",level," hard=",hard," max_hp=",enemy.max_hp," turns=",state.turns," ",state.outcome)
	_check(r.phase=="result" and state.outcome=="won",id+" 六人队可获胜")
	_check(unchanged==team,id+" 不覆盖源队伍")
	return true


func _rewards() -> bool:
	# 用同一只伙伴分别完成两场普通蟹复战，比较实际结算。
	var prizes := []
	for enabled in [false,true]:
		var t := Journey.new()
		t.file_path = ""
		t.boss_won = true
		t.party = [_unit("sky06",32)]
		var r := Runner.new()
		_start(r,"beacon",t.party,false)
		Sync.apply(r,enabled)
		if not _play(r): return false
		var state := r.snapshot()
		_check(state.outcome=="won","实际复战胜利")
		var note := t.finish_boss(state)
		_check(not note.is_empty() and t.party[0].xp==Journey.BOSS_XP,"复战经验")
		prizes.append([note,t.party[0].xp,t.coins,t.bag,t.marks,t.records])
	_check(prizes[0]==prizes[1],"奖励和记录不随同步变化")
	return true


func _initialize() -> void:
	seed(214021)
	_check(_bounds(),"同步范围")
	for hard in [false,true]:
		_check(_mechanics(hard),"机制")
		for id in ["beacon","warden","reactor","beetle","medusa"]:
			_check(_levels(id,hard),id+" 等级")
			for level in [25,40]:
				_check(_fight(id,hard,level),id+" 完整对战")
	_check(_rewards(),"复战奖励")
	print("P21_SYNC checks=",checks," errors=",errors)
	quit(1 if errors else 0)
