extends SceneTree
## 只创建内存中的战斗，不读取存档、不依赖 UI。所有命中均经由 Duel.resolve。
const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Gear = preload("res://core/gear.gd")
const Journey = preload("res://core/journey.gd")
const Teams = preload("res://battle/field_teams.gd")
const Showcase = preload("res://battle/showcase.gd")
const ZERO := {"damage":0, "taken":0, "healing":0, "kos":0, "hp_cost":0}
var checks := 0
var errors := 0


func _initialize() -> void:
	seed(110324)
	for test: Callable in [_rates, _clock, _swaps, _defense, _responses, _recovery, _bosses, _ai, _modes, _return_to_party]:
		if test.call() != true:
			printerr("未执行完毕 ", test.get_method())
			errors += 1
	print("P11_03 checks=", checks, " errors=", errors)
	quit(1 if errors else 0)


func _check(ok: bool, why: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors <= 20: printerr("FAIL ", why)


func _unit(id: String, gear := "", faster := 0, special := false) -> Dictionary:
	var u := Species.make(id)
	u.iv = [1,1,1,1,1,1]
	u["trait"] = {"name":"坚韧"}
	u.level = 10
	u.points = [0,0,0,0,0,faster]
	Growth.ensure(u)
	if special: u.moves[3] = Growth.SIGNATURE_INDEX
	if gear != "": u.gear = gear
	u.hp = u.max_hp
	return u


func _fight(left: Dictionary, right: Dictionary) -> Duel:
	var d := Duel.new()
	_check(d.start_trainer([left], [right]), "建立训练师战")
	return d


func _ready(d: Duel) -> int:
	for i in 100:
		var side := d.tick()
		if side >= 0: return side
	return -1


func _turn(d: Duel, side: int) -> void:
	for i in 30:
		var next := _ready(d)
		if next == side: return
		if next == -1 or d.resolve(next, 2).is_empty(): break
	_check(false, "等不到指定阵营回合 %d" % side)


func _has(item: Dictionary, id: String) -> bool:
	for line: String in item.get("gear_lines", []):
		if line.begins_with(Gear.name_of(id)): return true
	return false


## 查询两次，核对战斗、随机数、反馈和按原槽位计算的实际血量变化。
func _act(d: Duel, side: int, action: int, slot := -1) -> Dictionary:
	_check(_ready(d) == side, "出手阵营 %d" % side)
	var before := d.snapshot()
	var rng := d.rng.state
	var m: Dictionary = d.options(side, slot)[action]
	_check(m.enabled and m == d.options(side, slot)[action] and d.rng.state == rng and d.snapshot() == before, "纯预览 " + m.name)
	var e := d.resolve(side, action, slot)
	_check(not e.is_empty(), "可执行 " + m.name)
	if e.is_empty(): return {}
	var after := d.snapshot()
	for key in ["gear_lines", "target_heal", "reflected", "gear_heal", "ep_gain", "bar_gain"]:
		_check(e.get(key) == m.get(key), m.name + " 一致 " + key)
	for line: String in e.get("gear_lines", []):
		_check(not line.is_empty() and not e.text.contains(line.split(" · ")[0]), "装备单独展示")
	if m.kind == "switch":
		_check(before.stats == after.stats, "换人不记伤害")
		return e
	var a: int = before.active[side]
	var b: int = before.active[1-side]
	var taken: int = before.teams[1-side][b].hp - after.teams[1-side][b].hp
	if before.boss and side == 0 and m.kind == "attack":
		taken = before.parts[before.part].hp - after.parts[before.part].hp
	var bounce: int = e.get("reflected", 0)
	var recovery: int = e.get("target_heal", 0)
	var cost: int = e.get("hp_cost",0)
	_check(cost==m.get("hp_cost",0),"实际自损与预览一致")
	var healed: int = after.teams[side][a].hp - before.teams[side][a].hp + bounce + cost
	var own: Dictionary = after.stats[side][a]
	var foe: Dictionary = after.stats[1-side][b]
	var previous: Dictionary = before.stats[side][a]
	var other: Dictionary = before.stats[1-side][b]
	_check(taken == e.damage - recovery and e.damage == m.get("damage", 0), "预计扣血 " + m.name)
	_check(own.damage == previous.damage + e.damage and foe.taken == other.taken + e.damage, "伤害原槽入账")
	_check(foe.damage == other.damage + bounce and own.taken == previous.taken + bounce + cost and own.hp_cost == previous.hp_cost + cost, "反伤与自损分别入账")
	_check(own.kos == previous.kos + int(e.ko) and foe.kos == other.kos, "只记实际击倒")
	_check(own.healing == previous.healing + healed and foe.healing == other.healing + recovery, "回复无溢出")
	_check(healed == m.get("heal", 0) + m.get("gear_heal", 0), "预估回复 " + m.name)
	if m.has("forecast"):
		_check(m.forecast == d.forecast(-1, false), "预判推条、震退、击倒替补和终局")
	return e


func _rates() -> bool:
	_check(Gear.IDS.size() == 38 and Gear.DATA.size() == 38, "装备数量")
	for id: String in Gear.IDS:
		_check(Gear.IDS.count(id) == 1 and Gear.DATA.has(id), "装备编号唯一且有定义 "+id)
	# 攻击方装备、防守方装备、技能槽、增伤与减伤百分比，使用无装备实战作为对照。
	for row: Array in [
		["fang","",0,10,0], ["fang","",1,0,0], ["lens","",1,10,0], ["lens","",0,0,0],
		["","vest",0,0,10], ["","vest",1,0,0], ["","veil",1,0,10], ["","veil",0,0,0],
		["stone","",0,15,0], ["stone","",1,0,0], ["pin","",1,8,0], ["pin","",0,0,0],
		["ring","scale",0,6,6], ["ring","",1,6,0], ["","scale",1,0,6],
		["glove","",0,20,0], ["glove","",1,0,0], ["lens","plate",1,10,35],
	]:
		var a := _unit("reed", row[0])
		var b := _unit("crag", row[1])
		var plain := _fight(_unit("reed"), _unit("crag"))
		var original: int = plain.options(0)[row[2]].damage
		var d := _fight(a,b)
		var event := _act(d, 0, row[2])
		var expected := roundi(original * (100 + row[3]) * (100 - row[4]) / 10000.0)
		_check(event.damage == expected, "百分比 " + str(row))
		_check(_has(event,row[0]) == (row[3] > 0) and _has(event,row[1]) == (row[4] > 0), "条件触发 " + str(row))
	_check(not _has(_act(_fight(_unit("reed","glove"), _unit("crag")),0,2),"glove"),"防御不吃手套")
	for hp in [42,41]:
		var a := _unit("reed","ember")
		a.hp = hp
		var plain := _fight(_unit("reed"),_unit("crag"))
		var amount: int = plain.options(0)[0].damage
		var event := _act(_fight(a,_unit("crag")),0,0)
		_check(a.max_hp == 140 and _has(event,"ember") == (hp == 41), "严格低于三成")
		_check(event.damage == (roundi(amount * 1.2) if hp == 41 else amount), "余烬核心伤害")
	return true


func _clock() -> bool:
	var a := _unit("spark","feather",0,true)
	var b := _unit("spark")
	var original := a.duplicate(true)
	var d := _fight(a,b)
	for i in 2:
		var unit: Dictionary = d.snapshot().teams[0][0]
		_check(unit.speed == 17 and unit.stats[5] == 17 and a == original, "速度只加一次且不更改原队员")
		_check(_ready(d) == 0 and d.snapshot().ticks == 6 and d.options(0)[3].power == 29, "速度差、时序一致")
		var order := d.forecast()
		_act(d,0,3)
		_check(d.forecast(-1,false) == order, "速度与行动顺序")
		d.start_trainer([unit],[b])
	_check(a == original and a.speed == 16, "重开与快照回传不叠加")
	d = _fight(_unit("ray","fin"),_unit("crag"))
	_turn(d,0)
	_check(d.resolve(0,4).is_empty(), "拒绝非法行动不扣触发")
	var before := d.snapshot()
	var m: Dictionary = d.options(0)[1]
	var e := _act(d,0,1)
	_check(m.shift == 12 and e.bar_gain == 15 and _has(e,"fin"), "追风叠加尾鳍")
	_check(d.snapshot().bars[0] == before.ticks * 14 - 100 + 27, "保留溢出进度")
	_turn(d,0)
	_check(not _has(_act(d,0,0),"fin"), "尾鳍只推进一次")
	var fainted := _unit("reed")
	fainted.hp = 1
	d.start_trainer([_unit("ray","fin",1)], [fainted,_unit("spark","feather")])
	_turn(d,0)
	var forecast: Array = d.options(0)[1].forecast
	_check(forecast.size() == 4 and d.snapshot().active == [0,0], "预判击倒不提前替换已就绪的敌方")
	e = _act(d,0,1)
	_check(e.ko and e.replaced and d.snapshot().bars[1] == 0 and d.snapshot().teams[1][1].speed == 17, "击倒取消就绪，替补羽毛生效")
	var actual := []
	for i in 4:
		var actor := _ready(d)
		actual.append(actor)
		d.resolve(actor,2)
	_check(forecast == actual, "尾鳍、追风、击倒和替补羽毛的组合顺序")
	d = _fight(_unit("reed","bell",0,true),_unit("crag"))
	for i in [3,2,0]:
		_turn(d,0)
		_check(not _has(_act(d,0,i),"bell"), "多段算一次，防御不计")
	_turn(d,0)
	var start_ep: int = d.snapshot().teams[0][0].ep
	e = _act(d,0,1)
	_check(_has(e,"bell") and e.ep_gain == 1 and d.snapshot().teams[0][0].ep == start_ep-1, "第三攻扣费后回能")
	for i in 3:
		_turn(d,0)
		e = _act(d,0,0)
		_check(_has(e,"bell") == (i == 2), "每三次重新计数")
	_check(e.ep_gain == 0 and d.snapshot().teams[0][0].ep == 5, "回能不溢出")
	return true


func _swaps() -> bool:
	var allies := [_unit("reed"),_unit("ray","conch"),_unit("ray","conch")]
	var copy := allies.duplicate(true)
	var r := Runner.new()
	r.start_trainer(allies, [_unit("crag")])
	for i in 10:
		if r.phase == "choice": break
		r.advance(2)
	var snapshot := r.snapshot()
	_check(not r.submit(4,0) and not r.submit(4,3) and snapshot == r.snapshot(), "非法换人不计入场")
	var order := r.forecast(2)
	_check(r.options(2)[4].ep_gain == 1 and r.submit(4,2), "选择第二只同种后备")
	_check(r.before == snapshot and r.event.ep_gain == 1 and r.forecast() == order, "Runner 预估与实际")
	var s := r.snapshot()
	_check(s.teams[0][1].ep == 2 and s.teams[0][2].ep == 3 and s.bars[0] == 50 and s.used == [0,2], "只给指定槽回能")
	var d: Duel = r._duel
	_turn(d,0)
	_check(_has(_act(d,0,4,1),"conch"), "同种同装备独立触发")
	_turn(d,0)
	_check(not _has(_act(d,0,4,2),"conch"), "离场再入无二次回能")
	_check(allies == copy, "原队员装备和状态不变")
	allies[0].hp = 1
	d.start_trainer(allies,[_unit("spark","",1)])
	d.enable_replacements(true)
	_act(d,1,0)
	s = d.snapshot()
	_check(s.pending_replacement and s.used == [0] and s.stats[0][0].taken == 1, "击倒停表")
	_check(not d.replace_with(0) and d.replace_with(1), "手动补位")
	s = d.snapshot()
	_check(s.bars[0] == 0 and s.teams[0][1].ep == 2 and s.used == [0,1], "补位零进度且不触发贝壳")
	_turn(d,0)
	_act(d,0,4,2)
	_turn(d,0)
	_check(_has(_act(d,0,4,1),"conch"), "被动补位仍保有首次主动换入")
	return true


func _defense() -> bool:
	var a := _unit("reed","",0,true)
	var b := _unit("crag","plate")
	var d := _fight(a,b)
	var base := _fight(a,_unit("crag"))
	var expected := roundi(base.options(0)[3].damage * 0.65)
	var first := _act(d,0,3)
	_check(first.damage == expected and first.hits == 3 and _has(first,"plate"), "甲片减免整次三连击")
	_turn(d,0)
	_check(not _has(_act(d,0,0),"plate"), "甲片不重复")
	d.start_trainer([a],[b])
	_check(_act(d,0,3) == first, "同一战斗对象重开重置触发和统计")
	d = _fight(_unit("ex07","plate",0,true),_unit("crag"))
	_act(d,0,3)
	var dodged := _act(d,1,0)
	_check(dodged.damage == 0 and not _has(dodged,"plate"), "闪避不耗甲片")
	_turn(d,1)
	_check(_has(_act(d,1,0),"plate"), "首个实际命中减伤")
	for setting: Array in [["oat",2],["oat",1],["ex06",3],["oat",0]]:
		var defender := _unit(setting[0],"",5,true)
		d = _fight(_unit("crag","spike"),defender)
		base = _fight(_unit("crag"),defender)
		_act(d,1,setting[1])
		_act(base,1,setting[1])
		var enhanced := _act(d,0,3)
		var normal := _act(base,0,3)
		_check(_has(enhanced,"spike") == (setting[1] != 0), "尖锥识别防御、护盾和护泡 " + str(setting))
		_check(enhanced.damage > normal.damage if setting[1] != 0 else enhanced.damage == normal.damage, "尖锥伤害 " + str(setting))
	for id in ["ember","ex11"]:
		var key := "灼伤" if id == "ember" else "破绽"
		d = _fight(_unit(id),_unit("crag","pearl"))
		_turn(d,0)
		_check(d.options(0)[1].tactic_text == key+"将被净化", "珍珠预估 " + key)
		var clean := _act(d,0,1)
		_check(_has(clean,"pearl") and not clean.has("tactic") and d.snapshot().teams[1][0].status_labels.is_empty(), "首次净化 " + key)
		_turn(d,0)
		var hit := _act(d,0,1)
		_check(not _has(hit,"pearl") and hit.tactic == key and key+"2" in d.snapshot().teams[1][0].status_labels, "不再净化 " + key)
	d = _fight(_unit("reed"),_unit("crag","anchor"))
	for i in 2:
		_turn(d,0)
		var bar: int = d.snapshot().bars[1]
		_check(d.options(0)[1].shift == 0 and d.options(0)[1].tactic_text == "震退无效", "深海锚预估")
		_check(_has(_act(d,0,1),"anchor") and d.snapshot().bars[1] == bar, "深海锚持续免疫")
	return true


func _responses() -> bool:
	var a := _unit("reed","bud")
	var b := _unit("oat","thorn")
	a.hp = 71
	var d := _fight(a,b)
	var hit := _act(d,0,0)
	_check(_has(hit,"thorn") and hit.reflected == roundi(hit.damage * 0.1), "荆棘按实伤反弹")
	_check(_has(hit,"bud") and hit.gear_heal == 21, "反伤可令出招者触发种子")
	_check(d.snapshot().teams[0][0].hp == 71-hit.reflected+21, "反伤后自疗")
	d = _fight(_unit("reed"),b)
	_check(not _has(_act(d,0,1),"thorn"), "特攻不反弹")
	a.hp = 2
	b.hp = 12
	d.start_trainer([a],[b,_unit("crag","plate")])
	hit = _act(d,0,0)
	var s := d.snapshot()
	_check(hit.ko and hit.replaced and hit.damage == 12 and hit.reflected == 1, "致命攻击按剩余血量截断")
	_check(s.stats[1][1] == ZERO and s.stats[1][0].damage == 1 and s.stats[0][0].kos == 1, "受击者倒下后不转嫁统计")
	_check(s.teams[0][0].hp == 1 and s.teams[1][0].gear == "thorn", "反弹不反杀且装备仍在")
	_turn(d,0)
	_check(_has(_act(d,0,0),"plate"), "自动补位者甲片仍在")
	a.hp = 1
	d = _fight(a,b)
	_check(not _has(_act(d,0,0),"thorn") and d.snapshot().winner == 0, "攻击者仅1血仍能取胜")
	a = _unit("reed")
	b = _unit("oat","bud")
	var damage: int = _fight(a,b).options(0)[0].damage
	b.hp = floori(b.max_hp / 2.0) + damage
	d = _fight(a,b)
	hit = _act(d,0,0)
	_check(_has(hit,"bud") and hit.target_heal == roundi(b.max_hp * 0.15), "恰好半血也触发")
	for i in 5:
		_turn(d,0)
		_check(not _has(_act(d,0,0),"bud"), "再次跨半血不重复")
	_check(d.snapshot().teams[1][0].hp < b.max_hp/2.0, "确实再次跨过半血")
	for low in [1,40,85]:
		b.hp = low
		d = _fight(a,b)
		_check(not _has(_act(d,0,0),"bud"), "低血量入场不触发")
	b.hp = 86
	a = _unit("ember","fang")
	a.level = 20
	a.points[1] = 57
	Growth.ensure(a)
	d = _fight(a,b)
	_turn(d,0)
	# 20 级先手未满 4 EP，防御等待下一击。
	if not d.options(0)[3].enabled:
		_act(d,0,2)
		_act(d,1,0)
		_turn(d,0)
	hit = _act(d,0,3)
	_check(hit.ko and not _has(hit,"bud"), "从半血以上直接倒下不复活")
	return true


func _recovery() -> bool:
	var a := _unit("tide","lens",0,true)
	a.hp -= 6
	var d := _fight(a,_unit("crag","veil"))
	var hit := _act(d,0,3)
	_check(hit.heal == 6 and d.snapshot().stats[0][0].healing == 6, "吸取结算只计缺失生命")
	a = _unit("ex38","ring",0,true)
	a.hp -= 14
	d = _fight(a,_unit("crag"))
	_act(d,0,3)
	_turn(d,0)
	hit = _act(d,0,2)
	_check(hit.heal == 4 and d.snapshot().stats[0][0].healing == 14, "专属持续治疗含防御动作")
	var snapshot := d.snapshot()
	snapshot.stats[0][0].healing = -1
	snapshot.teams[0][0].gear = ""
	_check(d.snapshot().stats[0][0].healing == 14 and d.snapshot().teams[0][0].gear == "ring", "外部快照不可污染战斗")
	return true


func _bosses() -> bool:
	var d := Duel.new()
	var lead := _unit("crag","thorn")
	d.start_boss([lead],true)
	_check(d.select_part(1), "选择巨钳")
	var before := d.snapshot()
	var e := _act(d,1,0)
	var s := d.snapshot()
	_check(_has(e,"thorn") and s.parts[0].hp == before.parts[0].hp - e.reflected, "首领反伤扣本体")
	_check(s.part == 1 and s.parts[1].hp == before.parts[1].hp and s.teams[1][0].hp == s.parts[0].hp, "保留部位选择及联防")
	d.start_vault([lead],"boss",true)
	_check(_ready(d) == 1, "巨龟先动")
	e = _act(d,1,d.choose_ai())
	_check(_has(e,"thorn") and d.snapshot().teams[1][0].hp == 1130 - e.reflected, "潮钟巨龟反伤")
	var attacker := _unit("spark","lens")
	attacker.level = 20
	attacker.points[3] = 57
	attacker["trait"] = {"name":"省力"}
	Growth.ensure(attacker)
	d.start_boss([attacker])
	d.select_part(1)
	e = _act(d,0,3)
	s = d.snapshot()
	_check(e.damage == 70 and s.parts[1].hp == 0 and s.parts[0].hp == 460, "伤害截到部位剩余生命")
	_check(s.stats[1][0].taken == 70 and s.stats[0][0].kos == 0 and not e.ko, "破部位不算击倒")
	d.start_vault([_unit("spark","spike")],"boss",true)
	_check(_has(_act(d,0,1),"spike"), "识别困难潮盾")
	d.start_vault([lead],"elite")
	_check(d.snapshot().teams[0][0].gear == "thorn" and d.snapshot().stats[1].size() == 2, "副本精英队列")
	return true


func _ai() -> bool:
	var rival := _unit("ember","",3)
	rival.moves.assign([0,4,2,7])
	var d := _fight(_unit("tide"),rival)
	_check(_ready(d) == 1 and d.choose_ai() == 0, "无反伤时按原顺序择同伤招式")
	d = _fight(_unit("tide","thorn"),rival)
	_check(_ready(d) == 1 and d.choose_ai() == 1, "训练师避开不必要的反伤")
	_act(d,1,d.choose_ai())
	var low := _unit("tide","thorn")
	low.hp = 9
	d = _fight(low,rival)
	_check(_ready(d) == 1 and d.choose_ai() == 1, "同耗击倒优先无反伤招式")
	_check(_act(d,1,d.choose_ai()).ko, "实际击倒")
	var shore := Teams.team("shore")
	_check(shore.size() == 3, "石滩队伍完整")
	for u: Dictionary in shore:
		_check(u.level == 4 and Growth.valid_moves(u,u.moves) and Growth.SIGNATURE_INDEX not in u.moves, "四级合法配招 "+u.name)
	var counter := _unit("ex18","pin")
	counter.level = 1
	Growth.ensure(counter)
	d.start_trainer([counter],shore)
	_check(_ready(d) == 1 and d.choose_ai() == 4, "跳浪鱼面对雷系仍按克制换人")
	_act(d,1,4)
	_check(d.snapshot().active[1] == 1 and d.snapshot().bars[1] == 50, "换入点石鲤")
	# 逐件换装备跑完整战斗，反向也用同一套预估与结算。验证伤害守恒和胜负收束。
	var families := Species.WILD
	for i in Gear.IDS.size():
		var a := _unit(families[i],Gear.IDS[i],0,true)
		var b := _unit(families[(i+7)%families.size()], Gear.IDS[(i+11)%Gear.IDS.size()],0,true)
		d.start_trainer([a],[b])
		for step in 100:
			if d.snapshot().winner != -1: break
			var side := _ready(d)
			if side < 0: break
			var option := d.choose_ai() if side == 1 else -1
			var forced_guard := false
			var ep_before := 0
			if side == 0:
				var choices := d.options(0)
				# 原配招优先专属、本系、撞击。根笼会连免费攻击一起封住。
				for index in [3,1,0,2]:
					if choices[index].enabled:
						option = index
						break
				forced_guard = d.snapshot().teams[0][0].get("seal","") == "roots"
				if forced_guard:
					var before := d.snapshot()
					var rng := d.rng.state
					ep_before = before.teams[0][0].ep
					_check(option == 2 and choices[option].kind == "guard" and not choices[4].enabled, "根笼只能防御")
					_check(d.resolve(0,0).is_empty() and d.snapshot() == before and d.rng.state == rng, "根笼禁撞击且不扣行动")
			_check(option >= 0, "就绪时必须有可用行动 "+Gear.IDS[i])
			if option < 0 or _act(d,side,option).is_empty(): break
			if forced_guard:
				var user: Dictionary = d.snapshot().teams[0][0]
				_check(not user.has("seal") and user.guard and user.ep == ep_before, "防御解根笼且不扣 EP")
		var s := d.snapshot()
		_check(s.winner != -1 and s.stats[0][0].kos+s.stats[1][0].kos == 1, "对战正常收束 "+Gear.IDS[i])
		for side in 2:
			var stats: Dictionary = s.stats[side][0]
			var u: Dictionary = s.teams[side][0]
			_check(stats.taken == s.stats[1-side][0].damage + stats.hp_cost and u.hp == u.max_hp - stats.taken + stats.healing, "全程血量守恒 "+u.name)
	return true


func _modes() -> bool:
	var d := Duel.new()
	var allies := [_unit("tide","plate"),_unit("spark","fang"),_unit("reed","fin")]
	allies[0].hp = 0
	var old := allies.duplicate(true)
	d.start_wild(allies,"crag",1)
	_check(d.snapshot().used == [1], "跳过倒下队员")
	_check(_has(_act(d,0,0),"fang"), "野战装备生效")
	_turn(d,0)
	_act(d,0,6)
	var s := d.snapshot()
	_check(s.outcome == "escaped" and s.used == [1] and s.stats[0][0] == ZERO and s.stats[0][2] == ZERO, "逃跑不登记后备")
	_check(old == allies and s.teams[0][0].gear == "plate" and s.teams[0][1].gear == "fang", "野外退出保留装备")
	d.start_trial(Showcase.sample(17))
	s = d.snapshot()
	_check(s.trial and s.stats == [[ZERO],[ZERO]] and not d.options(0)[0].has("gear_lines"), "展厅清空统计和装备效果")
	d.reset()
	s = d.snapshot()
	_check(not s.trial and s.stats == [[ZERO,ZERO],[ZERO,ZERO]] and not d.options(0)[0].has("gear_lines"), "练习重开独立")
	d.start_trainer([allies[1]],[_unit("oat")])
	d.reset()
	_check(d.snapshot() == s, "反复重开无污染")
	return true


func _return_to_party() -> bool:
	# 走真实的穿戴、战斗和内存结算路径。倒下后换首发，装备跟随个体，战报仍按原始槽位。
	var trip := Journey.new()
	var a := _unit("crag")
	var b := _unit("spark")
	a.hp = 1
	trip.party.assign([a,b])
	_check(trip.grant(0,"plate") and trip.wear(a,"plate"), "首发佩戴甲片")
	_check(trip.grant(0,"feather") and trip.wear(b,"feather") and trip.gear_bag.is_empty(), "后备佩戴羽毛")
	var d := Duel.new()
	d.start_wild(trip.party,"reed",3)
	_check(_has(_act(d,1,0),"plate"), "甲片在倒下前生效")
	_turn(d,0)
	_act(d,0,6)
	var result := d.snapshot()
	_check(result.teams[0][1].speed == 17 and result.used == [0,1], "替补使用战斗速度")
	_check(trip.finish(result) != "" and is_same(trip.party[0], b) and is_same(trip.party[1], a), "结算自动调整首发")
	_check(b.speed == 16 and b.stats[5] == 16 and b.gear == "feather" and a.gear == "plate", "属性复原且装备跟随个体")
	_check(result.stats[0][0].taken == 1 and result.stats[0][1].taken == 0, "队列变更不改历史统计")
	_check(trip.wear(a,"") and trip.wear(b,"") and trip.gear_bag == {"plate":1,"feather":1}, "卸下后数量守恒")
	return true
