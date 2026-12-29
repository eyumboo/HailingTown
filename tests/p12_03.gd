extends SceneTree
## 全部验证在内存进行。以真实战斗时钟攒 EP，不向战斗字典直接写入专属状态。
const Habitats = preload("res://core/habitats.gd")
const Forms = preload("res://core/forms.gd")
const Journey = preload("res://core/journey.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Tactics = preload("res://battle/tactics.gd")
const Showcase = preload("res://battle/showcase.gd")
const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
const FIRST := ["reed","crag","lamp","oat","ray","spark","ex01","ex14","ex16","ex29","ex50",
		"ex06","ex07","ex10","ex25","ex31","ex11","ex18","ex26","ex38","ex42"]
# A 撞击，U 本系战术，G 防御，X 专属。四个动作全部打乱位置。
const SLOT := {"A":3, "U":2, "G":0, "X":1}
const PATHS := {
	"ex02":"UX", "ex03":"AGX", "ex04":"XX", "ex05":"XA", "ex08":"XX", "ex09":"X",
	"ex12":"XGG", "ex13":"XX", "ex15":"XG", "ex17":"AX", "ex19":"XGX", "ex20":"XA",
	"ex21":"GX", "ex22":"XX", "ex23":"XGG", "ex24":"XUA", "ex27":"X", "ex28":"AUX",
	"ex30":"X", "ex32":"X", "ex33":"GX", "ex34":"X", "ex35":"XA", "ex36":"XGX",
	"ex37":"XX", "ex39":"XU", "ex40":"XXX", "ex41":"AX", "ex43":"X", "ex44":"XG",
	"ex45":"X", "ex46":"AAAX", "ex47":"X", "ex48":"GX", "ex49":"X",
}
var checks := 0
var errors := 0


func _initialize() -> void:
	seed(120325)
	for test: Callable in [_roster, _captures, _legacy, _mechanics, _branches, _control, _bosses, _switches, _ai, _motion]:
		if test.call() != true:
			printerr("未执行完毕 ", test.get_method())
			errors += 1
	print("P12_03 checks=", checks, " errors=", errors)
	quit(1 if errors else 0)


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors <= 20: printerr("FAIL ", reason)


func _unit(id: String, level := 10, speed := 0) -> Dictionary:
	var u := Species.make(id)
	u.iv = [1,1,1,1,1,1]
	u["trait"] = {"name":"坚韧"}
	u.level = level
	u.points = [0,0,0,0,0,speed]
	Growth.ensure(u)
	u.hp = u.max_hp
	return u


func _caster(id: String, speed := 0) -> Dictionary:
	var u := _unit(id,10,speed)
	u.moves.assign([2,8,1,0])
	return u


func _rival(speed := 0) -> Dictionary:
	var u := _unit("crag",10,speed)
	u.points[0] = 27 - speed
	Growth.ensure(u)
	u.hp = u.max_hp
	return u


func _ready(d: Duel) -> int:
	for i in 100:
		var side := d.tick()
		if side >= 0: return side
	return -1


func _roster() -> bool:
	var tidal := []
	for i in range(1,11): tidal.append("bay%02d"%i)
	var sky := []
	for i in range(1,21): sky.append("sky%02d"%i)
	var bloom := []
	for i in range(1,13): bloom.append("bud%02d"%i)
	var amber:=[]
	for i in range(1,21): amber.append("sun%02d"%i)
	_check(Species.WILD == Habitats.IDS and Species.WILD == FIRST + ["ember","tide"] + PATHS.keys() + tidal + sky + bloom + amber, "图鉴原编号和追加顺序")
	_check(Forms.IN_FIELD == FIRST.slice(6) + PATHS.keys()+tidal+sky+bloom+amber and PATHS.size() == 35, "50 族、遗湾 10 族与浮岛 20 族、腹地 12 族、沙海与列传 20 族正式入册")
	_check(Species.DATA.size() == 122 and Growth.ROLES.size() == 122 and Growth.PROFILES.size() == 122, "练习伙伴独立保留")
	_check(Growth.FIELD_INFO.size() == 50 and Tactics.FAMILY.size() == 120, "专属及战术覆盖")
	var names := {}
	var art := {}
	var skills := {}
	for id in Species.WILD:
		var u := _unit(id,4)
		var row: Array = Species.DATA[id]
		_check(row.size() == 7 and row[0] == Forms.title(id,0) and row[6] != "" and not row[6].contains("借用"), id+" 物种资料")
		var learned := Growth.skills(u)
		var signature: Dictionary = learned[8]
		_check(learned.size() == 10 and learned[1].cost == 2 and learned[1].tactic == Tactics.FAMILY[id],id+" 2EP 战术")
		_check(signature.signature and signature.level == 5 and signature.info != "" and not skills.has(signature.name), id+" 专属唯一")
		skills[signature.name] = true
		if id.begins_with("ex"):
			var sample := Showcase.sample(int(id.substr(2))-1)
			_check(sample.element == row[1] and sample.trial_moves[3].name == signature.name and sample.name == Forms.title(id,99), id+" 原属性与终形")
		_check(not Growth.equip(u,1,8) and u.moves == [0,1,2,3],id+" 4级未开放")
		Growth.award(u,Growth.needed(4))
		_check(u.level == 5 and Growth.equip(u,1,8) and Growth.valid_moves(u,u.moves),id+" 5级解锁")
		var maxed := _unit(id,20)
		_check(Growth.auto_spend(maxed) == 57 and maxed.points == Growth.ROLES[id].slice(1),id+" 定位分配")
		for stage in Forms.count_for(id):
			u.stage = stage
			Growth.ensure(u)
			_check(u.name == Forms.title(id,stage) and u.art == Forms.art(id,stage) and not names.has(u.name) and not art.has(u.art),id+" 形态独立")
			names[u.name] = true
			art[u.art] = true
	_check(names.size() == 344 and art.size() == 344 and skills.size() == 120, "形态与招式不重名")
	return true


func _captures() -> bool:
	const LEVELS := {"meadow":1,"shore":2,"forest":3,"grotto":4,"grove":4,"magnet":7,"rail":9,
		"flats":11,"mangrove":12,"coral":13,"belfry":14,"arcade":15,"sanctum":16,
		"cloudfield":18,"invertwood":21,"windgorge":24,"boltisle":27,"skytemple":32,
		"sands":33,"bonefield":34,"jadepool":35,"sandrift":36,"sunken":37,"hourtemple":38}
	var visited := {}
	for id in Species.WILD:
		if id in Habitats.TALES:
			_check(id not in Habitats.members(Habitats.zone(id)),id+" 列传不在野外")
			continue
		var trip := Journey.new()
		trip.file_path = ""
		trip.zone = Habitats.route(id)
		var lead := _unit("spark", 12, 14)
		trip.party.push_front(lead)
		var d := Duel.new()
		var zone := Habitats.zone(id)
		_check(LEVELS.has(zone),id+" 有野战等级 "+zone)
		if not LEVELS.has(zone): return false
		var level: int = LEVELS[zone]
		visited[zone] = true
		d.start_wild(trip.party,id,level)
		var initial: Dictionary = d.snapshot().teams[1][0]
		_check(initial.id == id and initial.level == level and initial.stage == 0 and not initial.has("motif"),id+" 初形遭遇")
		for i in 100:
			d.rng.seed = i
			if d.rng.randi_range(1,100) <= d.chance():
				d.rng.seed = i
				break
		_check(_ready(d) == 0 and d.resolve(0,5).caught,id+" 可捕获")
		_check(not trip.finish(d.snapshot()).is_empty() and trip.party.size() == 4, id+" 结算入队")
		var joined: Dictionary = trip.party.back()
		_check(joined.id == id and joined.iv == initial.iv and not joined.get("loan",false) and id in trip.collection(),id+" 野生个体正式计入")
		_check(joined.level == level,id+" 捕获后保留遭遇等级")
		_check(Growth.free_points(joined) == 0 and not joined.has("status_labels") and not joined.has("ep"),id+" 战斗状态清理")
	_check(visited.has("magnet") and visited.has("rail"),"已实际覆盖磁砂海岸和高架铁路")
	_check(visited.has_all(["cloudfield","invertwood","windgorge","boltisle","skytemple"]),"已捕获浮岛五地伙伴")
	_check(visited.has_all(["sands","bonefield","jadepool","sandrift","sunken","hourtemple"]),"已捕获沙海六地伙伴")
	return true


func _legacy() -> bool:
	# V4 的培养数据转为 V8 时只增补身份字段。全程仅调用内存编解码。
	var trip := Journey.new()
	trip.file_path = ""
	var old := {"id":"spark","level":9,"xp":13,"stage":2,"hp":19,"iv":[1,0,3,2,2,0],
		"points":[1,0,1,0,0,10],"trait":"省力","moves":[0,1,2,3]}
	var unit := trip._unpack_unit(old,4)
	for i in 3: Growth.ensure(unit)
	var expected := old.merged({"loan":false})
	_check(trip._pack([unit]) == [expected] and not old.has("loan"),"旧档培养数据原样保留")
	_check(Growth.free_points(unit) == 12 and trip._unpack_unit(expected,8) == unit,"V8 保留手动点与余点")
	for id in Species.WILD:
		var u := _caster(id)
		u.loan = false
		u.gear = "pearl"
		var saved: Dictionary = trip._pack([u])[0]
		_check(trip._unpack_unit(saved,8) == u,id+" 专属配招和装备可回读")
	return true


func _act(d: Duel, side: int, slot: int, id: String) -> Dictionary:
	var before := d.snapshot()
	var rng := d.rng.state
	var m: Dictionary = d.options(side)[slot]
	_check(before.ready == side and m.enabled and m == d.options(side)[slot], id+" 可执行 "+m.name)
	_check(before == d.snapshot() and rng == d.rng.state,id+" 预览只读")
	if not m.enabled: return {}
	var e := d.resolve(side,slot)
	if e.is_empty(): return {}
	var s := d.snapshot()
	var old: Dictionary = before.teams[side][before.active[side]]
	var user: Dictionary = s.teams[side][before.active[side]]
	var foe: Dictionary = s.teams[1-side][before.active[1-side]]
	var prev: Dictionary = before.teams[1-side][before.active[1-side]]
	_check(user.ep == old.ep - m.cost + m.get("ep_gain",0),id+" 扣费 "+m.name)
	_check(e.damage == m.get("damage",0) and e.damage == prev.hp-foe.hp,id+" 伤害 "+m.name)
	_check(m.get("heal",0) == user.hp-old.hp and e.get("heal",0) == user.hp-old.hp,id+" 治疗 "+m.name)
	if m.has("cue"): _check(e.text.contains(m.cue),id+" 战报 "+m.cue)
	if m.get("signature",false):
		_check(e.signature and e.hits == m.hits and e.physical == m.physical and m.description.contains(str(e.damage)),id+" 专属预告")
	if m.has("forecast"): _check(m.forecast == d.forecast(-1,false),id+" 行动条")
	return {"u":user,"f":foe,"m":m,"e":e,"before":before,"prev":prev,"old":old}


func _mechanics() -> bool:
	for id in PATHS:
		var u := _caster(id)
		if id in ["ex12","ex15","ex27","ex40","ex43","ex45","ex47"]: u.hp -= 50
		if id == "ex22": u.hp = 40
		var foe := _rival(8 if id == "ex49" else 0)
		if id == "ex09": foe.hp = 80
		var d := Duel.new()
		var original := u.duplicate(true)
		_check(d.start_trainer([u],[foe]),id+" 训练师回合")
		var path := []
		var responses := []
		for key in PATHS[id]:
			var turn := _ready(d)
			while turn == 1:
				var index := 2 if id == "ex49" else 0
				if not d.options(1)[index].enabled: index = d.choose_ai()
				var reply := _act(d,1,index,id)
				if reply.is_empty(): return false
				responses.append(reply)
				turn = _ready(d)
			if turn != 0: return false
			var step := _act(d,0,SLOT[key],id)
			if step.is_empty(): return false
			path.append(step)
		_check(_effect(id, path, responses),id+" 机制")
		_check(u == original,id+" 原本队伍未改动")
		d.start_trainer(d.snapshot().teams[0],[foe])
		var fresh: Dictionary = d.snapshot().teams[0][0]
		_check(fresh.actions == 0 and fresh.casts == 0 and not fresh.get("hatched",false) and not fresh.guard,id+" 重开")
		for key in ["last","last_hit","previous_hit","last_fire","shadow","ice","buds","pieces","drowsy",
				"squads","ward","layers","forged","pulled","gate","disk","sunlight","heat","bell_bound","seal"]:
			_check(not fresh.has(key),id+" 清除 "+key)
	return true


func _effect(id: String, path: Array, responses: Array) -> bool:
	var a: Dictionary = path[0]
	var z: Dictionary = path.back()
	var b: Dictionary = z.m.bonus
	match id:
		"ex02": return z.m.power == 33 and b.ignore_guard
		"ex03": return path[1].u.heat == 2 and z.m.power == 38 and b.ignore_guard and z.u.heat == 0
		"ex04": return a.u.guard and a.m.physical and not z.m.physical and z.m.power == 30
		"ex05": return a.u.forged and z.e.element == "火" and b.power == 32 and b.pierce and not z.u.has("forged")
		"ex08": return b.extra == a.e.damage >> 1 and z.e.damage == a.e.damage + b.extra
		"ex09": return z.e.ko and z.e.damage == 80 and b.fixed == 80
		"ex12": return a.u.buds == 2 and path[1].e.heal == 16 and z.e.heal == 16 and z.u.buds == 0
		"ex13": return a.f.seal == "roots" and responses[0].e.kind == "guard" and b.pierce
		"ex15": return a.u.drowsy and a.e.heal == 8 and not z.u.has("drowsy") and responses[0].e.damage <= 5
		"ex17": return b.extra == mini(24,4*(z.u.speed-z.f.speed)) and b.extra > 0
		"ex19": return a.u.guard and a.m.physical and not z.m.physical and b.ignore_guard
		"ex20": return a.u.pulled and b.extra == 14 and not z.u.has("pulled")
		"ex21": return b.fixed == 55 and z.e.damage == 55 and z.e.multiplier == 1.0
		"ex22": return a.u.hatched and a.e.heal == 48 and a.u.guard and z.e.heal == 0 and not b.hatch
		"ex23": return a.u.layers == 2 and a.u.ward == 16 and path[1].u.layers == 1 and z.u.ward == 0
		"ex24": return a.u.ice == 2 and path[1].m.bonus.extra == 12 and b.extra == 12 and z.u.ice == 0
		"ex27": return a.u.guard and a.e.heal == a.u.speed
		"ex28": return path[1].u.pieces == 3 and z.m.physical and z.m.power == 36 and b.ignore_guard
		"ex30": return b.extra == 14 and not z.e.shield
		"ex32": return b.use_defense and z.u.guard and z.e.damage == roundi(26.0*(20+z.u.stats[2])/(20+z.f.stats[2]))
		"ex33": return b.extra == responses[-1].e.damage >> 1 and b.extra > 0 and not z.u.has("last_hit")
		"ex34": return z.m.power == 23 + 5*(5-z.prev.ep) and b.ignore_guard == (z.prev.ep <= 2)
		"ex35": return a.u.squads == 1 and b.extra == 9 and z.u.squads == 0
		"ex36": return a.e.hits == 3 and z.e.hits == 1 and b.pierce
		"ex37": return a.u.disk and b.extra == responses[0].e.damage and not z.u.has("sunlight")
		"ex39": return a.u.gate and b.pierce and z.e.name == "流明" and z.m.cost == 0 and not z.u.has("gate")
		"ex40": return a.u.guard and path[1].e.heal == 20 and z.m.power == 47
		"ex41": return b.extra == a.e.damage and not z.u.has("shadow")
		"ex43": return z.e.heal == z.prev.ep*6 and z.u.guard == (z.prev.ep >= 3)
		"ex44": return a.f.bell_bound and responses[0].e.name == "撞击" and not z.f.has("bell_bound")
		"ex45": return b.pierce and z.e.heal == 25
		"ex46": return z.m.power == 57 and b.ignore_guard
		"ex47": return b.ignore_guard and z.e.heal == roundi(z.e.damage/3.0) and z.e.heal > 0
		"ex48": return z.e.heal == responses[-1].e.damage and not z.u.has("last_hit")
		"ex49": return z.prev.guard and z.e.damage == roundi(z.f.max_hp*0.45)
	return false


func _reach(d: Duel, side: int, other_slot := 0) -> bool:
	for i in 15:
		var next := _ready(d)
		if next == side: return true
		if next < 0: return false
		var index := other_slot
		if not d.options(next)[index].enabled: index = d.choose_ai()
		if d.resolve(next,index).is_empty(): return false
	return false


func _branches() -> bool:
	var d := Duel.new()
	for id in ["ex02","ex05","ex24","ex28","ex39","ex41"]:
		var u := _caster(id)
		u.moves.assign([4,8,1,0])
		d.start_trainer([u],[_rival()])
		if id in ["ex05","ex24","ex39"]:
			if not _reach(d,0): return false
			_act(d,0,1,id)
		if not _reach(d,0): return false
		var wave := _act(d,0,0,id)
		var next: Array = d.options(0)
		match id:
			"ex02": _check(next[1].power == 19 and not next[1].bonus.ignore_guard,"气浪不是火招")
			"ex05": _check(wave.u.forged and next[3].element == "火" and wave.e.element == "无","气浪不消耗淬火")
			"ex24": _check(wave.u.ice == 2 and next[2].bonus.extra == 12,"气浪不消耗霜茧")
			"ex28": _check(not wave.u.has("pieces") and not next[1].physical,"气浪不能替代风旋")
			"ex39": _check(wave.u.gate and next[2].cost == 0 and not wave.m.bonus.has("pierce"),"流明独享光门")
			"ex41": _check(next[1].bonus.extra == 0,"暮刃以外的气浪不留影")
	for id in ["ex09","ex17","ex20","ex30","ex34","ex47","ex49"]:
		var u := _caster(id,14 if id in ["ex17","ex30"] else 0)
		var foe := _rival(9 if id in ["ex20","ex34"] else 0)
		if id == "ex47": foe.hp = 90
		d.start_trainer([u],[foe])
		if id == "ex17":
			if not _reach(d,0): return false
			_act(d,0,3,id)
		if not _reach(d,0,1 if id == "ex34" else 2): return false
		var hit := _act(d,0,1,id)
		match id:
			"ex09": _check(not hit.m.bonus.has("fixed") and not hit.e.ko,"反钩不可收走高血量对手")
			"ex17": _check(hit.m.bonus.extra == 24,"极端速度差有上限")
			"ex20": _check(hit.prev.guard and hit.u.guard and not hit.f.guard and not hit.u.has("pulled"),"磁舌夺盾")
			"ex30": _check(hit.u.guard and hit.m.bonus.extra == 0,"进度未过半则悬停")
			"ex34": _check(hit.prev.ep <= 2 and hit.m.bonus.ignore_guard,"低能量穿防")
			"ex47": _check(hit.u.guard and hit.e.heal == 0,"血量占优时格挡")
			"ex49": _check(hit.m.bonus.half_armor and not hit.m.bonus.has("fixed"),"穿隙普通分支")
	return true


func _control() -> bool:
	var d := Duel.new()
	for id in ["ex13","ex44"]:
		for side in 2:
			for layout in [[7,2,1,0],[0,4,2,7],[1,3,7,4]]:
				var caster := _caster(id,5)
				var foe := _rival()
				foe.moves.assign(layout)
				if side == 0: d.start_trainer([caster],[foe])
				else: d.start_trainer([foe],[caster])
				if _ready(d) != side: return false
				_act(d,side,1,id)
				if not _reach(d,1-side): return false
				var list := d.options(1-side)
				var allowed := list.filter(func(m): return m.enabled)
				var wanted := "防御" if id == "ex13" else "撞击"
				_check(allowed.size() == 1 and allowed[0].name == wanted and allowed[0].cost == 0,id+" 只有一招可用")
				var index := list.find(allowed[0])
				if side == 0: _check(d.choose_ai() == index,id+" AI 使用正确槽位")
				var locked := d.snapshot()
				_check(d.resolve(1-side,(index+1)%4).is_empty() and d.snapshot() == locked,id+" 拒绝越过控制")
				var response := _act(d,1-side,index,id)
				_check(response.u.moves == layout and not response.u.has("bell_bound") and not response.u.has("seal"),id+" 解除限制不动配招")
				var restored := d.options(1-side)
				var learned := Growth.skills(foe)
				for i in 4: _check(restored[i].name == learned[layout[i]].name,id+" 恢复原技能")
		d.start_wild([_caster(id,5)],"crag",1)
		if not _reach(d,0): return false
		_act(d,0,1,id)
		if not _reach(d,1): return false
		_check(d.choose_ai() == (2 if id == "ex13" else 0),id+" 野生 AI 解控")
		_act(d,1,d.choose_ai(),id)
		# 闪避后不能凭空上束缚。
		d.start_trainer([_caster(id)],[_caster("ex07",1)])
		if _ready(d) != 1: return false
		_act(d,1,1,id)
		if _ready(d) != 0: return false
		var skipped := _act(d,0,1,id)
		_check(skipped.e.damage == 0 and not skipped.f.has("seal") and not skipped.f.has("bell_bound"),id+" 闪避无控制")
	return true


func _bosses() -> bool:
	var d := Duel.new()
	for id in ["ex13","ex44"]:
		for hard in [false,true]:
			for vault in [false,true]:
				var party := [_caster(id,6)]
				if vault: d.start_vault(party,"boss",hard)
				else: d.start_boss(party,hard)
				if _ready(d) != 0: return false
				var before := d.snapshot()
				var hit := _act(d,0,1,id)
				var after := d.snapshot()
				_check(hit.e.tactic == "震退" and after.bars[1] == before.bars[1]-18,id+" 首领转震退")
				_check(not hit.f.has("seal") and not hit.f.has("bell_bound"),id+" 首领不套用普通四槽")
				for i in 2:
					if not _reach(d,1): return false
					_check(not d.resolve(1,d.choose_ai()).is_empty(),id+" 首领可继续行动")
				_check(d.snapshot().charging,id+" 蓄力循环保留")
	d.start_vault([_caster("ex49")],"boss",true)
	if _ready(d) != 0: return false
	_check(_act(d,0,1,"ex49").e.damage == 80,"困难潮盾固定伤害上限")
	d.start_boss([_caster("ex09")])
	_check(d.select_part(1) and _ready(d) == 0,"已选巨钳")
	var first := d.resolve(0,1)
	_check(first.damage > 35 and first.damage < 70,"巨钳已低于半血")
	for i in 8:
		if not _reach(d,0): return false
		var m: Dictionary = d.options(0)[1]
		if m.enabled:
			_check(m.bonus.fixed == 70-first.damage and d.resolve(0,1).damage == m.damage,"以实际部位判定收钩")
			break
		d.resolve(0,0)
	_check(d.snapshot().parts[1].hp == 0 and d.snapshot().stats[0][0].kos == 0,"破钳不击倒本体")
	return true


func _switches() -> bool:
	for id in PATHS:
		var u := _caster(id)
		u.gear = "conch"
		var d := Duel.new()
		d.start_trainer([u,u.duplicate(true)],[_rival()])
		if not _reach(d,0): return false
		_act(d,0,1,id)
		if not _reach(d,0): return false
		_check(d.resolve(0,4,1).ep_gain == 1,id+" 同族换人")
		var after := d.snapshot()
		_check(after.teams[0][0].casts == 1 and after.teams[0][1].casts == 0 and after.used == [0,1],id+" 不共用专属次数")
		if not _reach(d,0): return false
		_check(d.resolve(0,4,0).ep_gain == 1,id+" 首发再次入场")
		after = d.snapshot()
		_check(after.teams[0][0].casts == 1 and not after.teams[0][0].guard and after.used == [0,1],id+" 保留次数并清除防御")
		var back: Array = after.teams[0]
		Growth.equip(back[0],1,3)
		d.start_trainer(back,[_rival()])
		_check(not d.snapshot().teams[0][0].has("motif") and not d.options(0)[1].has("bonus"),id+" 卸下专属不残留")
	return true


func _ai() -> bool:
	for id in PATHS:
		var ai := _caster(id)
		ai.moves.assign([0,8,2,4])
		var d := Duel.new()
		d.start_trainer([_rival()],[ai])
		var used := false
		for i in 100:
			if d.snapshot().winner >= 0: break
			var side := _ready(d)
			if side < 0: return false
			var index := d.choose_ai() if side == 1 else 0
			if side == 0 and not d.options(0)[0].enabled: index = 2
			if index < 0 or not d.options(side)[index].enabled:
				_check(false,id+" AI 不能执行")
				return false
			var event := d.resolve(side,index)
			if event.is_empty(): return false
			if side == 1 and event.get("signature",false): used = true
		_check(used and d.snapshot().winner >= 0,id+" AI 实战使用专属并正常结束")
	return true


func _motion() -> bool:
	var r := Runner.new()
	for id in Forms.IN_FIELD:
		var u := _caster(id)
		u.stage = Forms.count_for(id)-1
		Growth.ensure(u)
		r.start_trainer([u],[_unit("crag",1)])
		r.advance(5)
		if r.phase != "choice": return false
		var m: Dictionary = r.options()[1]
		if not r.submit(1): return false
		var e := r.event
		if id.begins_with("ex"):
			_check(e.trial_number == int(id.substr(2)) and e.trial_hits == m.hits and e.cue == m.cue and e.name == m.name, id+" 家族与演出段数")
		else:
			_check((id.begins_with("bay") or id.begins_with("sky") or id.begins_with("bud") or id.begins_with("sun")) and not e.has("trial_number") and e.hits==m.hits and e.cue==m.cue and e.name==m.name,id+" 遗湾、浮岛、腹地及沙海专属演出段数")
		_check(r.before.teams[0][0].art == id and e.damage == m.damage, id+" 终形索引与实伤")
	return true
