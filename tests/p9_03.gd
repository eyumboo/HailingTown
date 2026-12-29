extends SceneTree
## 纯内存战斗及存档行检查。源码与发行版共用本脚本，不读写玩家文件。
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Showcase = preload("res://battle/showcase.gd")
const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
const Forms = preload("res://core/forms.gd")
const Journey = preload("res://core/journey.gd")

var checks := 0
var errors := 0


func _initialize() -> void:
	seed(90322)
	for test: Callable in [_roles, _legacy, _samples, _loadouts, _night, _playthrough]:
		if test.call() != true:
			errors += 1
			printerr("未执行完毕 ", test.get_method())
	print("P9_03 checks=", checks, " errors=", errors)
	quit(1 if errors else 0)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors <= 12: printerr("FAIL ", label)


func _unit(id: String, level := 1) -> Dictionary:
	var u := Species.make(id)
	u.iv = [1,1,1,1,1,1]
	u["trait"] = {"name":"坚韧"}
	u.level = level
	Growth.ensure(u)
	u.hp = u.max_hp
	return u


func _roles() -> bool:
	_check(Species.WILD.size() == 120 and Growth.PROFILES.size() == 122,"可捕获及练习物种")
	for id in Species.WILD + ["bud","kiln"]:
		var raw := {"id":id}
		var role := Growth.role_name(raw)
		_check(Growth.supports(raw) and role.length() in range(1,6) and raw == {"id":id},id+" 只读定位")
		var u := _unit(id)
		u.hp = 11
		var sig: Dictionary = Growth.skills(u)[Growth.SIGNATURE_INDEX]
		var primary := 2 if id in ["crag","bay05"] else (1 if sig.physical else 3)
		if id in ["sky09","sky13","sky16"]: primary = 0 # 岩甲、汲取和支援优先补生命
		for level in range(2,41):
			var previous: Array = u.points.duplicate()
			Growth.award(u,Growth.needed(level-1))
			var gain := 0
			var changed := 0
			for i in 6:
				gain += u.points[i]-previous[i]
				if u.points[i] > previous[i]: changed += 1
			_check(u.level == level and u.xp == 0 and u.hp == 11 and u.stage == 0,id+" 升级不治疗或进化")
			_check(gain == 3 and changed >= 2 and Growth.free_points(u) == 0,id+" 每级分散新增 3 点")
			# 高等级新捕获在主动分配前保留空闲点。主动分配应与逐级培养一致。
			var caught := _unit(id,level)
			var base: Array = caught.stats.duplicate()
			caught.hp = 11
			var points := 3*(level-1)
			_check(Growth.free_points(caught) == points and Growth.auto_spend(caught) == points,id+" 新捕获分点")
			_check(caught == u and Growth.auto_spend(caught) == 0,id+" 主动分配等价且幂等")
			_check(u.max_hp == base[0]+3*u.points[0] and u.speed == base[5]+u.points[5],id+" 生命与速度倍率")
			if level == 20:
				_check(u.points == Growth.ROLES[id].slice(1) and u.points[primary] == u.points.max(),id+" 20级权重")
				_check(u.points[5] <= 6 and u.points[0] >= 10 and u.points[2] > 0 and u.points[4] > 0,id+" 20级体力、双防和速度")
		_check(u.points[primary] == u.points.max() and u.points[5] <= 13 and u.points[0] >= 20 and u.points[2] > 0 and u.points[4] > 0,id+" 满级主轴与速度")
		var jump := _unit(id)
		jump.hp = 0
		Growth.award(jump,999999)
		_check(jump.level == 40 and jump.xp == 0 and jump.points == u.points and jump.hp == 0,id+" 跨级封顶不复活")
		var capped := jump.duplicate(true)
		Growth.award(jump,999)
		_check(capped == jump and not Growth.spend(jump,1),id+" 满级不重复发放")
		Growth.refund(jump)
		_check(jump.hp == 0 and Growth.free_points(jump) == 117 and Growth.auto_spend(jump) == 117,id+" 满级洗点与一键恢复")
		_check(jump == capped,id+" 洗点重建原分布且不复活")
	_check(Growth.ROLES.spark[6] > Growth.ROLES.crag[6],"速度差增伤与物防转攻有不同速度投入")
	return true


func _legacy() -> bool:
	var journey := Journey.new()
	journey.file_path = ""
	# 低于新终形门槛的 V4 旧档，保留形态、手动超额投入的速度与未花的 12 点。
	var row := {"id":"spark","level":9,"xp":13,"stage":2,"hp":19,"iv":[1,0,3,2,2,0],
		"points":[1,0,1,0,0,10],"trait":"省力","moves":[0,1,2,3]}
	var u := journey._unpack_unit(row,4)
	_check(not u.is_empty() and Growth.free_points(u) == 12,"旧档保留余点")
	for i in 3: Growth.ensure(u)
	_check(journey._pack([u]) == [row.merged({"loan":false})] and not row.has("loan"),"反复重算不改旧档，野生个体标记为正式成员")
	var split := u.duplicate(true)
	var before := u.duplicate(true)
	for amount in [0,-1]: Growth.award(u,amount)
	_check(u == before,"无效经验不改旧档")
	var left := Growth.needed(9)-13
	Growth.award(u,left+Growth.needed(10)+Growth.needed(11)+7)
	Growth.award(split,left-1)
	_check(split.level == 9 and split.points == row.points,"经验未满不扣预留点")
	for amount in [1,Growth.needed(10),Growth.needed(11)+7]: Growth.award(split,amount)
	_check(u == split and u.level == 12 and u.xp == 7 and u.hp == 19,"跨级与分次发放一致")
	_check(u.points[5] == 10 and Growth.free_points(u) == 12 and u.stage == 2,"手动点和预留均保留")
	_check(Growth.spend(u,0) and u.hp == 19 and Growth.free_points(u) == 11,"手动加生命不治疗")
	var manual: Array = u.points.duplicate()
	_check(Growth.auto_spend(u) == 11 and Growth.free_points(u) == 0 and u.hp == 19,"只分配剩余点")
	for stat in 6: _check(u.points[stat] >= manual[stat],"一键分配未挪用手动点")
	Growth.refund(u)
	Growth.refund(u)
	_check(Growth.free_points(u) == 33 and not Growth.spend(u,-1) and not Growth.spend(u,6),"重复洗点与非法索引")
	Growth.award(u,Growth.needed(12)-7)
	_check(u.level == 13 and Growth.free_points(u) == 33 and u.hp == 19,"洗点后只自动投入本级三点")
	_check(Growth.equip(u,0,5) and u.moves == [5,1,2,3],"仅防御免费可入档")
	var saved: Dictionary = journey._pack([u])[0]
	_check(journey._unpack_unit(saved,Journey.VERSION) == u,"仅防御免费的配招与余点可回读")
	return true


func _samples() -> bool:
	for id in Species.WILD:
		# 与图鉴相同的零个体、固定词条，遍历形态不能替样本花点。
		var u := Species.make(id)
		u.level = 10
		u.iv = [0,0,0,0,0,0]
		u["trait"] = {"name":"强力"}
		var role := Growth.role_name(u)
		for stage in Forms.count_for(id):
			u.stage = stage
			Growth.ensure(u)
			var old := u.duplicate(true)
			_check(Growth.skills(u).size() == 10 and Growth.role_name(u) == role,id+" 图鉴翻页")
			_check(old == u and Growth.free_points(u) == 27,id+" 图鉴无加点副作用")
	for u in [{},{"id":"warden"},Showcase.sample(17)]:
		var before: Dictionary = u.duplicate(true)
		_check(not Growth.supports(u) and Growth.role_name(u).is_empty() and Growth.auto_spend(u) == 0,"非养成单位无操作")
		Growth.award(u,999)
		_check(before == u,"展厅试战不进冒险培养")
	var fresh := Species.make("crag")
	fresh.level = 8
	fresh.hp = 6
	_check(Growth.auto_spend(fresh) == 21 and fresh.hp == 6 and fresh.points[2] > fresh.points[1],"未初始化的高等级捕获")
	var journey := Journey.new()
	journey.file_path = ""
	var recruit := _unit("ex07",10)
	recruit.hp = 7
	var state := {"wild":true,"outcome":"caught","teams":[journey.party.duplicate(true),[recruit]],"used":[0]}
	_check(not journey.finish(state).is_empty() and journey.party.size() == 3,"高等级捕获实际入队")
	var joined: Dictionary = journey.party[2]
	_check(joined.id == "ex07" and joined.stage == 1 and joined.hp == 7,"入队补进化不回血")
	_check(Growth.free_points(joined) == 0 and Growth.free_points(recruit) == 27,"只分配新队员，不改战斗快照")
	_check(Growth.auto_spend(recruit) == 27 and joined.points == recruit.points,"捕获与主动分配结果一致")
	return true


func _loadouts() -> bool:
	for id in Growth.PROFILES:
		var u := _unit(id,8)
		_check(Growth.equip(u,0,3) and Growth.equip(u,1,7) and Growth.equip(u,3,6),id+" 移除免费攻击")
		_check(Growth.equip(u,3,2) and u.moves == [3,7,6,2],id+" 防御换至第四槽")
		_check(not Growth.equip(u,3,8) and u.moves == [3,7,6,2],id+" 不得移除最后一个免费技能")
		_check(Growth.valid_moves(u,[6,7,3,4]) and Growth.valid_moves(u,[0,3,5,6]),id+" 两种免费攻击均可")
		for slots in [[0,1,2],[0,1,2,3,4],[1,1,2,3],[0,1,2,-1],[0,1,2,9],[0,1,2,3.0],[1,3,5,8]]:
			_check(not Growth.valid_moves(u,slots),id+" 非法槽位 "+str(slots))
	var young := _unit("tide")
	_check(not Growth.equip(young,0,4) and not Growth.equip(young,1,8),"等级限制")
	_check(not Growth.equip(young,-1,0) and not Growth.equip(young,4,0),"槽位边界")
	var ray := _unit("ray",8)
	ray["trait"] = {"name":"省力"}
	Growth.ensure(ray)
	var preview: Dictionary = Showcase.follow_up({"id":"ex39","gate":true},1,Growth.skills(ray)[1])
	_check(preview.cost == 0 and Growth.skills(ray)[1].cost == 2,"战斗中减费只改预览")
	_check(not Growth.valid_moves(ray,[1,3,7,8]),"省力、临时减费不能冒充免费")
	# 只有防御免费，专属与防御都不在默认位置。防御应蓄雷并实际减伤。
	var frog := _unit("ex18",8)
	frog.moves.assign([8,3,7,2])
	var d := Duel.new()
	_check(d.start_trainer([frog],[_unit("crag",8)]) and _next(d) == 0,"错槽专属实战")
	var power: int = d.options(0)[0].power
	var normal: int = d.options(1)[0].damage
	_check(d.resolve(0,3).kind == "guard" and _next(d) == 1,"第四槽防御")
	var reduced: int = d.options(1)[0].damage
	_check(absi(2*reduced-normal) <= 1 and d.resolve(1,0).damage == reduced,"实际防御减伤与预估一致")
	_check(_next(d) == 0 and d.options(0)[0].power == power+24,"防御为蹼掌惊雷蓄力")
	var damage: int = d.options(0)[0].damage
	_check(d.resolve(0,0).damage == damage and not d.snapshot().teams[0][0].charged,"专属按预告结算并消耗蓄雷")
	return true


func _next(d: Duel) -> int:
	for tick in 100:
		var side := d.tick()
		if side >= 0: return side
	return -1


func _night() -> bool:
	# 第 7 步磁砂蚤花掉 3 EP，第 9 步夜幕生效，第 14 步只有 2 EP。
	# 玩家与训练师互换，覆盖防御放在每一槽且缺能时遇上夜幕的情况。
	var caster := _unit("ex42",8)
	_check(Growth.equip(caster,3,8),"夜幕上场")
	for side in 2:
		for slot in 4:
			var fighter := _unit("spark",8)
			fighter.moves.assign([3,7,6,2])
			_check(Growth.equip(fighter,slot,2),"调整防御槽")
			var attack: int = fighter.moves.find(6)
			var d := Duel.new()
			var rivals := [fighter,caster] if side == 0 else [caster,fighter]
			_check(d.start_trainer([rivals[0]],[rivals[1]]),"缺能对战入场")
			_check(_next(d) == side and d.resolve(side,attack).kind == "attack","付费招式出手")
			_check(d.snapshot().teams[side][0].ep == 0,"实际花完 EP")
			_check(_next(d) == 1-side and d.resolve(1-side,3).signature,"对手发动夜幕")
			_check(_next(d) == side,"夜幕后行动")
			var snap := d.snapshot()
			_check(snap.teams[side][0].seal == "night" and snap.teams[side][0].ep == 2,"封招时确实缺能")
			var options := d.options(side)
			for i in 5: _check(options[i].enabled == (i == slot),"唯一可选防御 "+str(slot))
			_check(d.resolve(side,attack).is_empty() and snap == d.snapshot(),"错误输入不解封或消耗行动")
			if side == 1: _check(d.choose_ai() == slot,"训练师按实际槽位防御")
			_check(d.resolve(side,slot).kind == "guard","实际执行防御")
			snap = d.snapshot()
			_check(snap.teams[side][0].guard and not snap.teams[side][0].has("seal"),"防御生效并解除夜幕")
			_check(_next(d) == 1-side and d.resolve(1-side,0).damage > 0,"受击消耗防御")
			_check(not d.snapshot().teams[side][0].guard,"防御只挡一次")
			_check(_next(d) == side and d.resolve(side,attack).kind == "attack","恢复 EP 后继续攻击")
			_check(fighter.hp == fighter.max_hp and not fighter.guard and not fighter.has("seal"),"不污染原队伍")
	# 仍有攻击可用时按原规则封防御，第四槽为唯一可用攻击时才放行该槽。
	caster.points[5] = 6
	Growth.ensure(caster)
	for first in [3,0]:
		var target := _unit("spark",8)
		target.moves.assign([first,7,2,6])
		var d := Duel.new()
		_check(d.start_trainer([target],[caster]) and _next(d) == 1 and d.resolve(1,3).signature,"先手夜幕")
		_check(_next(d) == 0 and not d.options(0)[2].enabled,"有攻击时防御仍被封住")
		_check(d.options(0)[3].enabled == (first == 3),"只放行唯一可支付的第四槽攻击")
	return true


func _playthrough() -> bool:
	# 双方都只带 3–5 EP 的攻击，必须数次防御等回能才能完成对战。
	var unit := _unit("spark",14)
	unit.points[5] = 10
	unit.moves.assign([7,6,2,3])
	Growth.ensure(unit)
	var runner := Runner.new()
	_check(runner.start_trainer([unit],[unit]),"完整对战开始")
	var guards := [0,0]
	var attacks := [0,0]
	for step in 600:
		if runner.phase == "result": break
		if runner.phase == "choice":
			var options := runner.options()
			var slot := 2
			for i in [0,1,3]:
				if options[i].enabled:
					slot = i
					break
			if not runner.submit(slot): return false
		if runner.phase == "action":
			var e := runner.event
			if e.kind == "guard": guards[e.side] += 1
			if e.kind == "attack": attacks[e.side] += 1
		runner.advance(2.0)
	_check(guards.min() > 0 and attacks.min() > 1,"双方实际回能再出手")
	_check(runner.phase == "result" and runner.snapshot().winner in [0,1],"只有防御免费也可正常结束")
	return true
