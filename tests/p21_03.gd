extends SceneTree
## 内存中核对 120 族与两个练习物种。存档走正式编解码，不加载玩家文件。
const Growth := preload("res://battle/growth.gd")
const Duel := preload("res://battle/duel.gd")
const Species := preload("res://battle/species.gd")
const Forms := preload("res://core/forms.gd")
const Journey := preload("res://core/journey.gd")
const Loadouts := preload("res://core/loadouts.gd")
const Advice := preload("res://ui/training_advice.gd")
var checks := 0
var errors := 0


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors <= 20: printerr("FAIL ",label)


func _initialize() -> void:
	seed(214003)
	for task: Callable in [_evolutions, _progression, _loadouts, _actions, _edges, _match]:
		if task.call() != true: _check(false, "未完成 " + task.get_method())
	print("P21_03 checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _unit(id: String, level: int, stage := 0) -> Dictionary:
	var u := Species.make(id)
	u.level = level
	u.stage = stage
	u.iv = [1,1,1,1,1,1]
	u["trait"] = {"name":"坚韧"}
	u.loan = false
	Growth.ensure(u)
	u.hp = u.max_hp
	return u


func _evolutions() -> bool:
	var j := Journey.new()
	j.file_path = ""
	var count := 0
	var pairs := 0
	var singles := 0
	for id: String in Species.WILD:
		var n := Forms.count_for(id)
		count += n
		if n == 2: pairs += 1
		if n == 1: singles += 1
		var fixed: bool = id in ["sun15","sun16","sun18","sun19"]
		if fixed:
			_check(n==(1 if id in ["sun16","sun18"] else 2),id+" 单形态或列传觉醒")
			_check(Forms.threshold(id,0)==0 and Forms.crystal_level(id,0)==0,id+" 不满足自然进化及潮晶条件")
			var locked := _unit(id,40)
			j.party = [locked]
			j.storage = []
			j.evolutions.clear()
			j.bag.crystal = 3
			j.use_item("crystal",0)
			j.collect_evolutions()
			_check(locked.stage==0 and j.bag.crystal==3 and j.evolutions.is_empty(),id+" 满级不会越过列传或消耗潮晶")
		else:
			_check(n in [2,3] and (not (id.begins_with("sky") or id.begins_with("bud") or id.begins_with("sun")) or n==3),id+" 阶段数")
		_check(Forms.threshold(id,-1)==0 and Forms.threshold(id,n-1)==0 and Forms.crystal_level(id,n-1)==0,id+" 不越界")
		for stage in (0 if fixed else n-1):
			var level := 10 * (stage+1)
			_check(Forms.threshold(id,stage)==level and Forms.crystal_level(id,stage)==level-2,id+" 正常 / 潮晶")
			var u := _unit(id,level-3,stage)
			u.hp = 7
			j.party = [u]
			j.storage = []
			j.evolutions.clear()
			j.bag.crystal = 3
			j.use_item("crystal",0)
			_check(u.stage==stage and j.bag.crystal==3 and j.evolutions.is_empty(),id+" 潮晶差一级")
			Growth.award(u,Growth.needed(u.level))
			j.use_item("crystal",0)
			_check(u.stage==stage+1 and u.level==level-2 and u.hp==7 and j.bag.crystal==2 and j.evolutions.size()==1,id+" 潮晶临界")
			j.use_item("crystal",0)
			j.collect_evolutions()
			_check(j.bag.crystal==2 and j.evolutions.size()==1,id+" 不重复扣费")
			var natural := _unit(id,level-1,stage)
			natural.hp = 0
			j.storage = [natural]
			j.evolutions.clear()
			j.collect_evolutions()
			_check(natural.stage==stage and j.evolutions.is_empty(),id+" 未达等级")
			Growth.award(natural,Growth.needed(level-1))
			j.collect_evolutions()
			j.collect_evolutions()
			_check(natural.stage==stage+1 and natural.hp==0 and j.evolutions==[{"id":id,"from":stage,"to":stage+1}],id+" 仓库进化恰好一次")
		# 上版终形可能来自潮晶。还原后再进一级，不能触发重复演出或回退。
		var old := _unit(id,8 if n==3 else 6,n-1)
		old.moves.assign([2,1,5,8])
		old.points[0] = 2
		old.gear = "plate"
		old.nickname = "故友"
		old.hp = 3
		Growth.ensure(old)
		_check(Loadouts.store(old,0),id+" 旧版预设")
		var record: Dictionary = j._pack([old])[0]
		var copy := j._unpack_unit(JSON.parse_string(JSON.stringify(record)),15)
		_check(copy==old and Growth.free_points(copy)==3*(old.level-1)-2,id+" 旧档终形和手动点")
		j.party = [copy]
		j.storage = []
		j.evolutions.clear()
		j._grant({"used":[0]},Growth.needed(old.level))
		_check(copy.stage==n-1 and copy.art==old.art and copy.hp==3 and copy.moves==old.moves and j.evolutions.is_empty(),id+" 旧档终形保留")
	_check(Species.WILD.size()==120 and count==344 and pairs==12 and singles==2,"120 族 344 形态，106 三段、12 两段、2 单形态")
	return true


func _progression() -> bool:
	_check(Growth.MAX_LEVEL==40 and Growth.needed(20)==144 and Growth.needed(39)>0 and Growth.needed(40)==0,"20 级继续获得经验，40 级封顶")
	var advanced := {}
	var recom := 0
	for id: String in Growth.PROFILES:
		var u := _unit(id,24)
		var before := Growth.skills(u)
		_check(before.size()==10 and before[8].signature and before[8].level==5 and before[9].level==25 and before[9].advanced,id+" 索引与等级")
		_check(not Growth.equip(u,0,9) and not Growth.valid_moves(u,[2,8,1,9]),id+" 24 级锁定")
		Growth.award(u,Growth.needed(24))
		var m: Dictionary = Growth.skills(u)[9]
		_check(u.moves==[0,1,2,3] and Growth.equip(u,3,9) and u.moves==[0,1,2,9],id+" 25 级解锁不覆盖")
		_check(m.element==u.element and m.power==50 and m.cost==4 and m.physical==(u.stats[1]>=u.stats[3]),id+" 高阶类型")
		_check(u.element not in advanced or advanced[u.element]==m.name,id+" 同系一致")
		advanced[u.element] = m.name
		_check(before.slice(0,9).all(func(skill):return skill.name!=m.name),id+" 第十招名称独立")
		var plan := Advice.plan(u)
		_check(Growth.valid_moves(u,plan.moves) and 8 in plan.moves and 1 in plan.moves and (id not in Advice.WITH_GUARD or 2 in plan.moves),id+" 推荐保留联动")
		if 9 in plan.moves: recom += 1
		var prev := _unit(id,29)
		var next := _unit(id,30)
		var focus: int = Growth.PROFILES[id][5]
		_check(not prev.talent.enhanced and next.talent.enhanced and prev.talent.name==next.talent.name and next.talent.desc==Growth.STAT_NAMES[focus]+" +6",id+" 天赋标记")
		for i in 6:
			var delta: int = [6,2,2,2,2,0][i]
			_check(next.stats[i]==prev.stats[i]+delta+(3 if focus==i else 0),id+" 只增强目标属性 "+str(i))
		var stable := next.duplicate(true)
		Growth.ensure(next)
		_check(stable==next,id+" 天赋重算不叠加")
		var a: Dictionary = Growth.skills(_unit(id,34))[8]
		var b: Dictionary = Growth.skills(_unit(id,35))[8]
		_check(not a.get("upgraded",false) and b.upgraded and b.power==roundi(a.power*1.2) and b.name==a.name and b.cost==a.cost,id+" 35 级原位强化")
	_check(advanced.size()==10 and advanced.values().all(func(title):return advanced.values().count(title)==1) and recom>0,"十系独立高阶与实用推荐")
	return true


func _loadouts() -> bool:
	var j := Journey.new()
	j.file_path = ""
	for id: String in Species.WILD:
		var u := _unit(id,25,2)
		u.hp = 12
		_check(Loadouts.store(u,0) and Growth.equip(u,0,9) and Growth.equip(u,3,8),id+" 防御唯一免费")
		_check(Loadouts.store(u,1) and Growth.equip(u,3,9) and u.moves==[8,1,2,9] and Loadouts.store(u,2),id+" 新旧技能换槽")
		var rows: Array = JSON.parse_string(JSON.stringify(u.loadouts))
		_check(Loadouts.decode(u,rows,true)==u.loadouts and Loadouts.decode(_unit(id,24),rows,true).is_empty(),id+" 预设等级验证")
		for bad in [9.5,10.0,-1.0,2.0]:
			rows[2].moves[3] = bad
			_check(Loadouts.decode(u,rows,true).is_empty(),id+" 拒绝越界、小数或重复")
		_check(not Growth.equip(u,2,3) and not Growth.valid_moves(u,[8,1,3,9]),id+" 必须有常驻免费招")
		j.party = [u]
		var free := Growth.free_points(u)
		j._grant({"used":[0]},99999)
		_check(u.level==40 and u.xp==0 and u.hp==12 and Growth.free_points(u)==free and u.moves==[8,1,2,9],id+" 跨级不洗点、不回血")
		var record: Dictionary = j._pack([u])[0]
		_check(not record.has("stats") and not record.has("talent"),id+" 强化不保存派生值")
		var copy := j._unpack_unit(JSON.parse_string(JSON.stringify(record)),Journey.VERSION)
		_check(copy==u and copy.talent.enhanced,id+" 40 级存档完整读回")
		for i in 3:
			_check(Loadouts.apply(copy,i) and copy.moves==u.loadouts[i].moves and Growth.valid_moves(copy,copy.moves),id+" 预设恢复 "+str(i))
		record.level = 41
		_check(j._unpack_unit(record,Journey.VERSION).is_empty(),id+" 超级别拒绝")
	return true


func _until(d: Duel, index: int) -> bool:
	for i in 96:
		var side := d.tick()
		if side == 1: d.resolve(1,0)
		if side == 0:
			if d.options(0)[index].enabled: return true
			if d.resolve(0,0).is_empty(): return false
	return false


func _actions() -> bool:
	for id: String in Growth.PROFILES:
		var power := 0
		for level in [34,35,40]:
			var u := _unit(id,level,2)
			u.moves.assign([2,8,1,9])
			var d := Duel.new()
			if not d.start_trainer([u],[_unit("crag",35,2)]): return false
			var index := 3 if level==40 else 1
			if not _until(d,index): return false
			var before := d.snapshot()
			var m: Dictionary = d.options(0)[index]
			_check(m==d.options(0)[index] and d.snapshot()==before,id+" 反复预估不叠加")
			if level==34: power=m.power
			if level==35:
				_check(m.upgraded and m.power==roundi(power*1.2) and m.description.contains("强化"),id+" 条件变招后强化")
				if id=="ex36": _check(m.hits==3 and m.power==14,"分虹改写每段威力后再算强化")
			if level==40:
				var learned: Dictionary = Growth.skills(u)[9]
				_check(m.advanced and m.name==learned.name and m.power==50 and m.physical==learned.physical and m.multiplier==Duel.multiplier(u.element,before.teams[1][0].element),id+" 高阶实战")
			var e := d.resolve(0,index)
			var after := d.snapshot()
			_check(e.damage>0 and e.damage==m.damage and before.teams[1][0].hp-after.teams[1][0].hp==m.damage and before.teams[0][0].ep-after.teams[0][0].ep==m.cost,id+" 实伤与能量")
			_check(e.name==m.name and e.get("advanced",false)==(level==40) and e.get("upgraded",false)==(level==35),id+" 战斗事件")
			if index==1: _check(e.signature and e.hits==m.hits,id+" 专属段数")
	return true


func _edges() -> bool:
	var u := _unit("ex21",40,2)
	u.moves.assign([2,8,1,9])
	var d := Duel.new()
	d.start_trainer([u],[_unit("crag",40,2)])
	if not _until(d,0) or d.resolve(0,0).kind!="guard" or not _until(d,1): return false
	var shot: Dictionary = d.options(0)[1]
	_check(shot.upgraded and shot.damage==55 and d.resolve(0,1).damage==55,"定射固定伤害不误乘")
	var fast := _unit("spark",40,2)
	for i in 117:
		if not Growth.spend(fast,5): break
	var saved := Growth.free_points(fast)
	_check(saved>0 and fast.speed==100 and not Growth.spend(fast,5) and Growth.free_points(fast)==saved,"行动速度到顶不再花点")
	_check(Growth.auto_spend(fast)==saved and Growth.free_points(fast)==0,"剩余点可重新分配")
	d.start_wild([fast],"sky20",99)
	_check(d.tick()==0 and d.snapshot().teams[1][0].level==40,"速度上限可行动，野生等级封顶")
	var split := _unit("sky01",24,2)
	split.hp = 4
	var jump := split.duplicate(true)
	for level in range(24,40): Growth.award(split,Growth.needed(level))
	Growth.award(jump,99999)
	_check(jump==split and jump.hp==4 and Growth.free_points(jump)==69,"分次与跨级一致，保留旧档余点")
	jump["trait"] = {"name":"省力"}
	Growth.ensure(jump)
	_check(Growth.skills(jump)[9].cost==3 and not Growth.valid_moves(jump,[1,3,8,9]),"高阶省力仍非免费招")
	var j := Journey.new()
	j.file_path = ""
	for level in [25,30,35]:
		j.party = [_unit("sky07",level-1,2)]
		j.unlock_report = ""
		j._grant({"used":[0]},Growth.needed(level-1))
		var word: String = {25:"高阶",30:"天赋",35:"专属"}[level]
		_check(j.unlock_report.contains(word) and j.party[0].moves==Growth.DEFAULT_MOVES,"突破提示保留原配招 "+word)
	return true


func _match() -> bool:
	# 双方使用 40 级培养后的真实面板，仅防御免费。检查能量用尽后仍能蓄能完成整场。
	var teams := [[],[]]
	for side in 2:
		for id in [["ember","ex18","crag","reed","ex21","ex36"],["sky03","sky01","sky06","sky07","sky11","sky16"]][side]:
			var u := _unit(id,40,2)
			u["trait"] = {"name":"省力"}
			u.moves.assign([2,7,8,9])
			Growth.auto_spend(u)
			u.hp = u.max_hp
			teams[side].append(u)
	var saved := teams.duplicate(true)
	var d := Duel.new()
	if not d.start_trainer(teams[0],teams[1]): return false
	var high := [0,0]
	var signatures := 0
	var guards := 0
	for i in 2800:
		if d.outcome!="": break
		var side := d.tick()
		if side<0: continue
		var event := d.resolve_auto(side)
		if event.is_empty(): return false
		if event.get("advanced",false): high[side]+=1
		if event.get("upgraded",false): signatures+=1
		if event.kind=="guard": guards+=1
	var state := d.snapshot()
	print("P21_03 6v6 ",state.outcome," turns=",state.turns," high=",high," signatures=",signatures," guards=",guards)
	_check(state.outcome in ["won","lost"] and state.used.size()>=2 and teams==saved,"40 级 6v6 正常补位结束且不回写")
	_check(high.min()>0 and signatures>0 and guards>0,"双方均能使用高阶，含防御回能和强化专属")
	return true
