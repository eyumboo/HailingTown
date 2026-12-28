extends SceneTree
## Godot 4.5.1 --headless --path game --script ../tests/p16_03.gd
## 追加 -- --audit 可跑 58 族轮换、三档护卫与巨鲸自动战。所有输入为内存队伍。
const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
const Ultimate = preload("res://battle/ultimate.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Boons = preload("res://battle/dive_boons.gd")
const Gear = preload("res://core/gear.gd")
const Forms = preload("res://core/forms.gd")
const Expedition = preload("res://core/dive_run.gd")
const GEARS := ["watch","prism","ballast","echo","fury","dynamo","drill","flask","quill","sigil","pact","kite"]
var checks := 0
var errors := 0
var games := 0
var longest := 0
var casts := [0,0]
var relays := [0,0]


func _initialize() -> void:
	seed(160329)
	var tests := [_contracts,_charging,_impact,_echo,_thunder,_silence,_runner,_multipliers,
		_protection,_equipment,_cards,_difficulty,_automatic]
	if "--audit" in OS.get_cmdline_user_args(): tests.append(_audit)
	for test: Callable in tests:
		if test.call() != true:
			printerr("未执行完毕 ",test.get_method())
			errors += 1
	print("AUTO games=",games," longest=",longest," casts=",casts," relays=",relays)
	print("P16_03 checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _check(ok: bool, note: String) -> void:
	checks += 1
	if ok: return
	if errors < 24: printerr("FAIL ",note)
	errors += 1


func _unit(id: String, gear := "", level := 17) -> Dictionary:
	var u := Species.make(id)
	u.level = level
	u.stage = Forms.count_for(id)-1
	u.iv = [1,1,1,1,1,1]
	u["trait"] = {"name":"坚韧"}
	if gear: u.gear = gear
	Growth.ensure(u)
	Growth.auto_spend(u)
	u.moves.assign([0,1,2,8])
	u.hp = u.max_hp
	return u


func _ready(d: Duel) -> int:
	for i in 100:
		var side := d.tick()
		if side >= 0: return side
	return -1


## 只在单次结算边界测试中指定行动顺序，整场自动战使用实际时钟。
func _turn(d: Duel, side := 0, other := 70) -> void:
	d._battle._bars[side] = 100
	d._battle._bars[1-side] = other


func _act(d: Duel, index: int, side := 0, slot := -1) -> Dictionary:
	var before := d.snapshot()
	var rng_state := d.rng.state
	var m: Dictionary = d.ultimate(side) if index < 0 else d.options(side,slot)[index]
	var again: Dictionary = d.ultimate(side) if index < 0 else d.options(side,slot)[index]
	_check(m == again and m.get("enabled",false) and before == d.snapshot() and d.rng.state == rng_state,"可用且预览纯读")
	var e := d.resolve_ultimate(side) if index < 0 else d.resolve(side,index,slot)
	if e.is_empty():
		_check(false,"结算失败 "+str(m))
		return {}
	var after := d.snapshot()
	_check(e.damage == m.get("damage",0) and after.turns == before.turns+1,"伤害与行动次数 "+m.name)
	for key in ["hp_cost","reflected","gear_heal","gear_lines","target_heal","watch","ep_gain","bar_gain","shelter"]:
		_check(m.get(key) == e.get(key),m.name+" "+key)
	if m.has("forecast"): _check(m.forecast == d.forecast(-1,false),"预判结算 "+m.name)
	if index < 0:
		var slot_id: int = before.active[side]
		var user: Dictionary = before.teams[side][slot_id]
		_check(e.ultimate and e.side == side and e.family == user.id and e.name == m.name and e.kind == m.kind,"终极技事件 "+m.name)
		_check(after.charge[side] == 0 and after.teams[side][slot_id].ep == user.ep + int(m.get("ep_gain",0)) and after.bars[side] == int(m.get("bar_gain",0)),"耗满槽、核对行动条与 EP 回复 "+user.id)
	return e


func _contracts() -> bool:
	var ids := Species.WILD
	var d := Duel.new()
	for id in Species.WILD:
		var info := Ultimate.info(id)
		_check(info.is_empty() == (id not in ids),"家族范围 "+id)
		if info.is_empty(): continue
		for key in ["name","desc","element","role"]:
			_check(info[key] is String and not info[key].is_empty(),"说明 "+id+" "+key)
		info.clear()
		_check(not Ultimate.info(id).is_empty(),"公开副本")
		for level in [14,15]:
			var u := _unit(id,"",level)
			u.moves.assign([4,1,0,2])
			var old := u.duplicate(true)
			d.start_trainer([u],[_unit("oat")])
			_turn(d)
			var before := d.snapshot()
			_check(before.charge == [0,0] and d.options(0).size() == 5 and d.options(0)[4].kind == "switch","旧技能槽不变")
			_check(not d.ultimate().enabled and not d.ultimate().reason.is_empty() and d.resolve_ultimate().is_empty(),"未充能不可用")
			_check(not d.fill_ultimate(2) and d.ultimate(-1).is_empty() and d.resolve_ultimate(2).is_empty() and d.snapshot() == before,"无效操作无副作用")
			d.fill_ultimate()
			_check(d.ultimate().enabled == (level == 15) and d.snapshot().charge == [100,0],"15级独立解锁，无需装备专属")
			if level == 14:
				_check(d.ultimate().reason.contains("15") and d.resolve_ultimate().is_empty() and d.snapshot().charge[0] == 100,"未达等级不扣槽")
			else:
				_act(d,-1)
			_check(u == old,"输入个体隔离")
	d.start_trainer([_unit("oat")],[_unit("tide")])
	d.fill_ultimate()
	_turn(d)
	_check(d.ultimate().enabled and d.ultimate().name==Ultimate.info("oat").name,"盐穗牛族有独立招式")
	var s := d.snapshot()
	s.charge[0] = 0
	s.charge_lock[1] = 9
	_check(d.snapshot().charge == [100,0] and d.snapshot().charge_lock == [0,0],"能量快照深拷贝")
	d.reset()
	_check(d.snapshot().charge == [0,0] and d.ultimate().is_empty() and not d.fill_ultimate(),"练习赛隔离")
	return true


func _charging() -> bool:
	var d := Duel.new()
	d.start_trainer([_unit("oat","dynamo"),_unit("ember")],[_unit("tide")])
	_turn(d)
	_act(d,0)
	_check(d.snapshot().charge == [28,12],"攻击蓄能器和受击")
	_turn(d)
	_act(d,2)
	_check(d.snapshot().charge == [50,12],"防御积累")
	_turn(d)
	d.bind_bag({"potion":1})
	d._teams[0][0].hp -= 15
	d.resolve_special("potion",0)
	_check(d.snapshot().charge == [68,12],"支援和蓄能器")
	_turn(d)
	d.resolve_special("relay",1)
	_check(d.snapshot().charge == [94,12],"接力按发起者装备")
	_turn(d)
	_act(d,4,0,0)
	_check(d.snapshot().charge == [100,12],"主动换人保留，上限100")
	_turn(d)
	_act(d,4,0,1)
	_turn(d)
	_act(d,-1)
	_check(d.snapshot().charge == [0,24],"后备共享满槽，敌方受击")
	d.start_wild([_unit("ember")],"tide",1)
	_check(d.snapshot().charge == [0,0] and d.options(0).size() == 7,"跨战重置，野外捕获逃跑仍在")
	_turn(d)
	d.fill_ultimate()
	_act(d,-1)
	_check(d.snapshot().winner == 0 and not d.fill_ultimate() and d.resolve_ultimate().is_empty(),"终局冻结")
	return true


func _impact() -> bool:
	var d := Duel.new()
	var u := _unit("ember","fury")
	d.start_trainer([u],[_unit("oat","thorn")])
	_turn(d)
	d.fill_ultimate()
	var e := _act(d,-1)
	var s := d.snapshot()
	var cost := roundi(u.max_hp*0.2)+roundi(u.max_hp*0.05)
	_check(e.hp_cost == cost and e.reflected > 0 and s.teams[0][0].hp == u.hp-cost-e.reflected,"舍身与狂雷、反伤同时触发")
	_check(s.stats[0][0].taken == cost+e.reflected and s.stats[0][0].hp_cost == cost and s.stats[1][0].damage == e.reflected,"自损单列，反伤归对手")
	u.hp = 4
	d.start_trainer([u],[_unit("oat","thorn")])
	_turn(d)
	d.fill_ultimate()
	_act(d,-1)
	_check(d.snapshot().teams[0][0].hp == 1,"反伤与两种自损均不致死")
	u = _unit("ex45","fury")
	u.hp -= 80
	var foe := _unit("crag","thorn")
	foe.hp = 17
	d.start_trainer([u],[foe])
	_turn(d)
	d.fill_ultimate()
	e = _act(d,-1)
	_check(e.hits == 3 and e.damage == 17 and e.heal == 7 and e.ko,"三击吸血只算实际伤害")
	_check(d.snapshot().teams[0][0].hp == u.hp+e.heal-e.reflected-e.hp_cost,"吸血后反伤、自损")
	d.start_whale([_unit("ex45")])
	_turn(d)
	d.fill_ultimate()
	d.select_part(1)
	d._boss.take_hit(130)
	d._boss.charging = true
	e = _act(d,-1)
	_check(e.broken_part == 1 and e.interrupted and not e.ko and e.damage == 5 and d.snapshot().part == 0,"终极技真实破部位")
	return true


func _echo() -> bool:
	var d := Duel.new()
	var team := [_unit("tide"),_unit("crag"),_unit("oat"),_unit("ray")]
	team[0].hp = 1
	team[1].hp -= 15
	team[2].hp = 0
	var original := team.duplicate(true)
	d.start_dive(team,[_unit("oat")],["nerve"])
	d._teams[0][0].seal = "roots"
	d._tactics.effects[0].merge({"护盾":5,"灼伤":2,"破绽":1})
	d._awakening.locked[0] = 2
	_turn(d)
	d.fill_ultimate()
	var e := _act(d,-1)
	var s := d.snapshot()
	var heal := roundi(team[0].max_hp*0.35)
	_check(e.heals == [heal,15,0,0] and e.total_heal == heal+15 and e.cleared.size() == 4,"仅存活者治疗与净化")
	_check(s.teams[0][0].speed == team[0].speed and s.teams[0][2].hp == 0 and s.used == [0],"净化和治疗不复活、不计替补参战")
	_check(s.stats[0][0].healing == heal and s.stats[0][1].healing == 15 and team == original,"全队自疗分槽统计")
	_check(s.charge_lock[0] == 0 and s.teams[0][0].status_labels == ["护盾5"],"保留正面状态")
	return true


func _thunder() -> bool:
	var d := Duel.new()
	for mode in ["normal","charged","tactic","anchor","ko"]:
		var target := _unit("oat","anchor" if mode == "anchor" else "")
		if mode == "ko": target.hp = 1
		d.start_trainer([_unit("ex18")],[target,_unit("ray")])
		if mode == "charged":
			_turn(d)
			_act(d,2)
		if mode == "tactic": d._tactics.effects[0]["蓄势"] = 1
		_turn(d)
		d.fill_ultimate()
		var e := _act(d,-1)
		var shift := 55 if mode in ["charged","tactic"] else 40
		if mode in ["ko","anchor"]: shift = 0
		_check(e.shift == -shift and d.snapshot().bars[1] == (0 if e.ko else 70-shift),"震退与抗性 "+mode)
		_check(not d._teams[0][0].get("charged",false) and not d._tactics.effects[0].has("蓄势"),"消耗蓄势")
	return true


func _silence() -> bool:
	var d := Duel.new()
	d.start_trainer([_unit("ex44")],[_unit("oat","dynamo"),_unit("tide")])
	_turn(d)
	d.fill_ultimate()
	var e := _act(d,-1)
	_check(e.ep_drain == 2 and d.snapshot().teams[1][0].ep == 0 and d.snapshot().charge_lock == [0,2],"削能并封锁两动")
	_turn(d,1)
	_act(d,4,1,1)
	_check(d.snapshot().charge[1] == 0 and d.snapshot().charge_lock[1] == 1,"换人不能绕过共用封锁")
	_turn(d,1)
	_act(d,0,1)
	_check(d.snapshot().charge[1] == 0 and d.snapshot().charge_lock[1] == 0,"两动到期")
	_turn(d,1)
	_act(d,0,1)
	_check(d.snapshot().charge[1] > 0,"恢复积累")
	var low := _unit("oat")
	low.hp = 1
	d.start_trainer([_unit("ex44")],[low,_unit("tide","pact")])
	_turn(d)
	d.fill_ultimate()
	e = _act(d,-1)
	_check(e.ko and d.snapshot().teams[1][1].ep == 3 and d.snapshot().charge_lock[1] == 0,"击倒不误扣替补，替补首次入场回能")
	for mode in ["whale","reactor","warden","beacon"]:
		match mode:
			"whale": d.start_whale([_unit("ex44")])
			"reactor": d.start_reactor([_unit("ex44")])
			"warden": d.start_vault([_unit("ex44")],"boss")
			"beacon": d.start_boss([_unit("ex44")])
		_turn(d)
		d.fill_ultimate()
		e = _act(d,-1)
		_check(e.get("tactic") == "破绽" and d.snapshot().teams[1][0].ep == 2 and d.snapshot().charge_lock[1] == 0,"首领保留 EP 循环 "+mode)
	return true


func _runner() -> bool:
	var r := Runner.new()
	for side in 2:
		var fast := _unit("ex45")
		fast.points[5] += 10
		Growth.ensure(fast)
		var slow := _unit("oat")
		r.start_trainer([fast if side == 0 else slow],[slow if side == 0 else fast])
		r.fill_ultimate(side)
		_check(not r.submit_ultimate(),"未到就绪不能偷行动")
		r.advance(3)
		_check(r.ultimate(side).enabled and r.snapshot().ready == side,"双方预览")
		var frozen := r.snapshot()
		r.set_paused(true)
		r.advance(3)
		_check(not r.submit_ultimate() and not r.submit_auto() and not r.ultimate(side).enabled and r.snapshot() == frozen,"暂停锁输入和 AI")
		r.set_paused(false)
		if side == 0: _check(r.submit_ultimate(),"玩家直接提交")
		else: r.advance(1)
		_check(r.phase == "action" and r.event.get("ultimate",false) and r.before == frozen and r.event.side == side,"完整敌我终极技入口")
		_check(r.snapshot().charge[side] == 0 and not r.submit_ultimate() and not r.submit_auto(),"动画阶段不能重入")
		r.advance(1.664)
		_check(is_equal_approx(r.progress,0.64),"主命中点")
		r.advance(0.935)
		_check(r.phase == "action","未提前结束")
		r.advance(0.001)
		_check(r.phase != "action","2.6秒结束")
	var fragile := _unit("crag")
	fragile.hp = 1
	r.start_dive([fragile,_unit("ex44","pact"),_unit("oat")],[_unit("ex45")],["sparkle"],1)
	r.enable_replacements(true)
	r.fill_ultimate()
	for step in 50:
		if r.phase == "replace": break
		if r.phase == "choice": r.submit(2)
		else: r.advance(3)
	_check(r.phase == "replace" and r.snapshot().used == [0] and not r.submit_ultimate(),"手选替补停表")
	_check(r.replace_with(1) and r.snapshot().charge[0] == 100 and r.snapshot().teams[0][1].ep == 3 and r.snapshot().used == [0,1],"保槽、同心扣、按出战登记")
	r.start_whale([_unit("ember")],[],2)
	_check(r.snapshot().difficulty == 2 and r.snapshot().charge == [0,0],"Runner 难度和重开")
	return true


func _pair(first := "", second := "") -> Duel:
	var d := Duel.new()
	d.start_trainer([_unit("oat",first)],[_unit("crag",second)])
	_turn(d)
	return d


func _multipliers() -> bool:
	for id in GEARS:
		_check(id in Gear.IDS and Gear.name_of(id) != "未装备","装备定义 "+id)
	var base := _pair().options(0)
	for row in [["ballast",0,0.85],["kite",0,0.75],["fury",0,1.18],["sigil",3,1.15],["sigil",0,1.0]]:
		var defend: bool = row[0] in ["ballast","kite"]
		var d := _pair("" if defend else row[0],row[0] if defend else "")
		d._battle.recover_ep(0,3)
		if row[0] == "ballast":
			var unit: Dictionary = d.snapshot().teams[1][0]
			_check(unit.speed == roundi(_unit("crag").speed*0.88) and unit.stats[5] == unit.speed,"锚链同时改面板和实速")
		var e := _act(d,row[1])
		_check(e.damage == roundi(base[row[1]].damage*row[2]),"倍率 "+str(row))
		if row[0] == "kite":
			_turn(d)
			_check(_act(d,0).damage == base[0].damage,"浮空翼仅满血")
	var prism := _pair("prism")
	for index in [0,0,0,2,0,1,0]:
		_turn(prism)
		var count: int = prism.snapshot().turns
		var e := _act(prism,index)
		if index != 0: continue
		var expected := roundi(base[0].damage*1.18) if count in [1,2] else int(base[0].damage)
		_check(e.damage == expected,"棱镜不叠加，防御、异招中断 "+str(count))
	var quill := _pair("quill")
	var foe: Dictionary = quill._teams[1][0]
	foe.max_hp = 200
	foe.hp = 100
	_check(_act(quill,0).damage == base[0].damage,"半血不触发追风笔")
	_turn(quill)
	_check(_act(quill,0).damage == roundi(base[0].damage*1.16),"严格低于半血")
	var plain := Duel.new()
	var drill := Duel.new()
	plain.start_whale([_unit("oat")])
	drill.start_whale([_unit("oat","drill")])
	for part in [0,1,2]:
		_turn(plain)
		_turn(drill)
		plain.select_part(part)
		drill.select_part(part)
		var damage: int = _act(plain,0).damage
		_check(_act(drill,0).damage == (damage if part == 0 else roundi(damage*1.25)),"穿岩锥部位 "+str(part))
	return true


func _protection() -> bool:
	var d := Duel.new()
	for hp in [100,50,49]:
		var u := _unit("oat","watch",1)
		d.start_trainer([_unit("ember")],[u])
		d._teams[1][0].max_hp = 100
		d._teams[1][0].hp = hp
		_turn(d)
		d.fill_ultimate()
		var e := _act(d,-1)
		_check(e.get("watch",false) == (hp >= 50) and e.ko == (hp < 50),"怀表生命阈值 "+str(hp))
		if hp >= 50:
			_check(d.snapshot().teams[1][0].hp == 1 and e.damage == hp-1,"保留1 HP")
			d._teams[1][0].hp = 100
			_turn(d)
			d.fill_ultimate()
			_check(_act(d,-1).ko,"本场不可再次触发")
	d.start_trainer([_unit("oat","fury")],[_unit("ex07")])
	_turn(d)
	d._teams[1][0].evade = true
	var before: int = d._teams[0][0].hp
	_check(_act(d,0).damage == 0 and d._teams[0][0].hp == before,"狂雷核心未命中不扣血")
	_turn(d)
	d._tactics.effects[1]["护盾"] = 99
	var shielded := _act(d,0)
	_check(shielded.damage == 0 and shielded.absorbed > 0 and shielded.hp_cost == roundi(before*0.05),"命中全额护盾仍消耗核心生命")
	d = _pair("prism","watch")
	d._teams[1][0].max_hp = 20
	d._teams[1][0].hp = 10
	d._tactics.effects[1]["护盾"] = 99
	_check(not _act(d,0).has("watch"),"护盾先挡住致命攻击时不浪费怀表")
	_turn(d)
	d._tactics.effects[1].clear()
	_check(_act(d,0).get("watch",false) and d._teams[1][0].hp == 1,"怀表在抵挡后仍可保命")
	var u := _unit("ex12","flask")
	u.hp -= 120
	d.start_dive([u],[_unit("oat")],["shelter","shelter"])
	d._teams[0][0].buds = 2
	_turn(d)
	var preview: Dictionary = d.options(0)[2]
	var event := _act(d,2)
	_check(event.heal == preview.heal and event.heal == d._teams[0][0].hp-u.hp,"防御叠加原有幼苗治疗")
	_check(preview.guard_heal == roundi(u.max_hp*0.15)+roundi(u.max_hp*0.08),"露珠瓶和防御强化按各自上限")
	_turn(d)
	_check(_act(d,2).heal < event.heal,"露珠瓶仅首次")
	return true


func _equipment() -> bool:
	var d := Duel.new()
	var a := _unit("oat","echo")
	a.hp -= 110
	a.relay = "roots"
	var b := _unit("tide","pact")
	var c := _unit("ex45","pact")
	d.start_dive([a,b,c],[_unit("ember")],["cell","gust"])
	_turn(d)
	var expected := 20+roundi(a.max_hp*0.15)
	var preview := d.special("relay",1)
	_check(preview.ep_gain == 1 and preview.self_heal == expected and preview.bar == 65,"同心扣、回声贝壳与连枝")
	var e := d.resolve_special("relay",1)
	var s := d.snapshot()
	_check(e.self_heal == expected and s.teams[0][0].hp == a.hp+expected and s.teams[0][1].ep == 4,"接力发起与接手分槽")
	_check(s.stats[0][0].healing == expected and s.bars[0] == 65 and preview.forecast == d.forecast(-1,false),"接力进度预估一致")
	for slot in [2,1,2]:
		_turn(d)
		_act(d,4,0,slot)
		_check(d.snapshot().teams[0][slot].ep == 4,"同心扣仅首次 "+str(slot))
	d.start_dive([b],[_unit("tide","pact")],["cell"])
	_check(d.snapshot().teams[0][0].ep == 4 and d.snapshot().teams[1][0].ep == 3,"首发同心扣双方独立")
	d.start_dive([_unit("reed"),_unit("ray","boots")],[_unit("tide")],["gust"])
	_turn(d)
	var gust := d.special("relay",1)
	_check(gust.bar == 100 and d.resolve_special("relay",1).bar == 100 and d.tick() == 0,"乘风、磁砂靴和强化满条")
	_check(d.forecast(-1,false) == gust.forecast,"接手就绪行动列")
	return true


func _cards() -> bool:
	var d := Duel.new()
	var party := [_unit("oat"),_unit("oat")]
	d.start_whale(party,Boons.EXTRA+Boons.EXTRA+["medic","invalid"])
	_check(d.snapshot().charge == [30,0] and d.snapshot().boons == Boons.EXTRA,"开场能量、排重与战外卡隔离")
	var base := Duel.new()
	base.start_whale(party)
	for duel in [base,d]:
		_turn(duel)
		duel.select_part(1)
		duel._battle.recover_ep(0,3)
	var normal: int = base.options(0)[3].damage
	var sig: Dictionary = d.options(0)[3]
	_check(sig.damage == mini(135,roundi(normal*1.5*1.2*1.18)) and sig.focus and sig.surge and sig.ram,"满 EP、专属、部位叠加")
	_check(d.snapshot().ram_used == [false,false] and not d.options(0)[0].has("focus"),"预览不耗次数")
	_act(d,3)
	_turn(d)
	d.select_part(2)
	var m: Dictionary = d.options(0)[0]
	_check(d.snapshot().ram_used == [true,false] and not m.has("ram") and not m.has("surge"),"全场首次且按施放前 EP")
	_act(d,4,0,1)
	_turn(d)
	_check(d.options(0)[0].ram and _act(d,0).ram and d.snapshot().ram_used == [true,true],"同族按槽位独立")
	d.start_whale(party,Boons.EXTRA)
	_check(d.snapshot().ram_used == [false,false] and d.snapshot().charge[0] == 30,"下一战重新触发")
	d.start_trainer(party,party)
	_check(d.snapshot().charge == [0,0] and d.snapshot().boons.is_empty() and not d.snapshot().has("ram_used"),"离开远征清空")
	return true


func _difficulty() -> bool:
	var d := Duel.new()
	var last := {}
	for tier in 3:
		var team := [_unit("tide")]
		_check(d.start_whale(team,[],tier),"巨鲸难度 "+str(tier))
		var s := d.snapshot()
		var body: Dictionary = s.teams[1][0]
		_check(s.difficulty == tier and body.level == [17,19,20][tier] and s.whale and s.boss,"三档鲸等级")
		if tier == 0:
			_check(body.hp == 960 and s.parts[1].hp == 135 and s.parts[2].hp == 112 and body.stats[1] == 68,"普通档原强度")
		else:
			_check(body.hp > last.teams[1][0].hp and body.stats[1] > last.teams[1][0].stats[1] and s.parts[1].hp > last.parts[1].hp,"巨鲸逐档强化")
		last = s
		var rivals := Expedition.rivals({"seed":1,"step":0,"pick":false,"choice":0,"difficulty":tier,"chart":1})
		var source := rivals.duplicate(true)
		d.start_dive(team,rivals,[],tier)
		s = d.snapshot()
		var guard: Dictionary = s.teams[1][0]
		_check(s.difficulty == tier and guard.level == 13+tier*2 and rivals == source,"护卫保持航线传入等级和原始队伍")
		_check(guard.stats[1] == roundi(source[0].stats[1]*(1.0+0.04*tier)) and guard.hp == source[0].hp,"护卫只增强战斗面板")
		_check(not d.start_whale(team,[],3) and not d.start_dive(team,rivals,[],-1) and d.snapshot() == s,"无效难度不覆盖战局")
	return true


func _squad(index: int, level: int, health := 100) -> Array:
	var party := []
	for slot in 6:
		var u := _unit(Species.WILD[(index+slot*9)%Species.WILD.size()],GEARS[(index+slot*5)%GEARS.size()],level)
		if u.stats[1] < u.stats[3]: u.moves[0] = 4
		u.hp = roundi(u.max_hp*health/100.0)
		party.append(u)
	return party


## 不预设行动、不改时钟、不吃药。每次使用实际出战者和行动前槽位，检查整场生命账本。
func _simulate(d: Duel) -> int:
	var start := d.snapshot()
	var switches := [0,0]
	var interrupts := 0
	for i in 350:
		if d._winner != -1: break
		var side := _ready(d)
		if side < 0: return -1
		var e := d.resolve_auto(side)
		if e.is_empty() or e.side != side: return -1
		if e.ko and e.damage <= 0: return -1
		if e.get("interrupted",false): interrupts += 1
		if e.kind in ["switch","relay"]: switches[side] += 1
		if e.kind == "relay": relays[side] += 1
		if e.has("ultimate"):
			casts[side] += 1
			if e.family not in Ultimate.DATA or d._awakening.charge[side] != 0: return -1
		for charge in d._awakening.charge:
			if charge < 0 or charge > Ultimate.MAX_CHARGE: return -1
	var end := d.snapshot()
	if end.winner == -1 or not d.resolve_auto(end.winner).is_empty(): return -1
	for side in 2:
		if switches[side] >= start.teams[side].size(): return -1
		for slot in start.teams[side].size():
			var old: Dictionary = start.teams[side][slot]
			var u: Dictionary = end.teams[side][slot]
			var row: Dictionary = end.stats[side][slot]
			if u.ep < 0 or u.ep > 5 or u.hp < 0 or u.hp > u.max_hp or u.id != old.id: return -1
			var parts := 0
			if side == 1 and start.boss:
				for j in range(1,end.parts.size()): parts += start.parts[j].hp-end.parts[j].hp
			if u.hp != old.hp+row.healing-row.taken+parts:
				printerr("FAIL 生命账本 ",u.id," ",[old.hp,u.hp,row,parts])
				return -1
	if end.whale and interrupts > 1: return -1
	games += 1
	longest = maxi(longest,end.turns)
	return end.winner


func _automatic() -> bool:
	var d := Duel.new()
	var lead := _unit("oat")
	lead.relay = "shield"
	d.start_trainer([_unit("ember")],[lead,_unit("tide")])
	_turn(d,1)
	_check(d.resolve_auto(1).kind == "relay" and d.snapshot().active[1] == 1,"受克时优先可获益的接力")
	_turn(d,1)
	_check(d.resolve_auto(1).kind == "attack","不来回换人")
	d.start_trainer([_unit("oat")],[_unit("crag","",14),_unit("ember")])
	_turn(d,1)
	d.fill_ultimate(1)
	d._battle.drain_ep(1,5)
	_check(d.resolve_auto(1).kind == "switch" and d.snapshot().charge[1] == 100,"缺 EP 时判断克制并保留整队能量")
	_turn(d,1)
	_check(d.resolve_auto(1).get("family") == "ember","新上场伙伴使用共享槽")
	d.start_trainer([_unit("crag")],[_unit("ex45")])
	_turn(d,1)
	d.fill_ultimate(1)
	d._teams[0][0].hp = 1
	_check(not d.resolve_auto(1).has("ultimate") and d.snapshot().charge[1] == 100,"普通招足够击倒则留能")
	var tide := _unit("tide")
	tide.hp = 27
	d.start_trainer([_unit("oat")],[tide])
	_turn(d,1)
	d.fill_ultimate(1)
	_check(d.resolve_auto(1).kind == "support","保命回响")
	var party := []
	for id in ["ex45","ex18","ex44","ember","tide","oat"]: party.append(_unit(id))
	var original := party.duplicate(true)
	d.start_trainer(party,party)
	d.fill_ultimate(0)
	d.fill_ultimate(1)
	_check(_simulate(d) >= 0 and casts[0] and casts[1] and party == original,"六对六双向终极技自动战")
	var low := _unit("tide")
	low.moves.assign([1,2,6,8])
	d.start_trainer([low],[low])
	_check(_simulate(d) >= 0,"双方唯一免费招为防御也能结束")
	var r := Runner.new()
	var first := _unit("crag")
	first.hp = 1
	r.start_dive([first,_unit("ex45"),_unit("oat")],[_unit("ex45"),_unit("tide")],["sparkle"],1)
	r.enable_replacements(true)
	var replaced := false
	for step in 850:
		if r.phase == "result": break
		if r.phase in ["choice","replace"]:
			if r.phase == "replace": replaced = true
			if not r.submit_auto(): return false
		else: r.advance(3)
	_check(r.phase == "result" and replaced,"Runner 自动替补到终局")
	for tier in 3:
		var guards := {}
		for n in range(1,65):
			var row := {"seed":n,"pick":false,"chart":1,"difficulty":tier}
			var route := Expedition.route(row)
			for step in [0,2,4]:
				row.step = step
				row.choice = route[step].find("fight" if step == 0 else "elite")
				if row.choice < 0: continue
				var foes := Expedition.rivals(row)
				var key := ",".join(foes.map(func(u): return u.id))
				if guards.has(key): continue
				guards[key] = true
				var level: int = (13 if step == 0 else 16)+tier*2
				_check(foes.all(func(u): return u.level == level),"护卫阵容等级 "+key)
				d.start_dive(_squad(n,20),foes,[] if step == 0 else ["gust","shelter"],tier)
				_check(_simulate(d) >= 0,"整场护卫 "+str(tier)+" "+key)
			if guards.size() == 8: break
		_check(guards.size() == 8,"全八组护卫可挑战")
		d.start_whale(party,Boons.EXTRA,tier)
		_check(_simulate(d) >= 0,"整场巨鲸 "+str(tier))
	return true


func _audit() -> bool:
	var d := Duel.new()
	var count := Species.WILD.size()
	for i in count:
		d.start_trainer(_squad(i,17),_squad((i+17)%count,17))
		_check(_simulate(d) >= 0,"镜像自动战 "+str(i))
	var pool := {}
	for level in [17,20]:
		for tier in 3:
			var wins := 0
			var turns := 0
			var used := 0
			for i in count:
				var row := {"seed":i+1,"boons":[],"chart":1,"difficulty":tier,"relics":1}
				for step in range(1,6):
					row.step = step
					var key: String = Expedition.draft(row)[0]
					row.boons.append(key)
					pool[key] = true
				d.start_whale(_squad(i,level,70),row.boons,tier)
				var won := _simulate(d)
				_check(won >= 0,"巨鲸未能收束 "+str([level,tier,i]))
				wins += int(won == 0)
				turns += d._turns
				used += d._used.size()
			print("WHALE lv=",level," difficulty=",tier," wins=",wins,"/",count,
				" turns=",snappedf(float(turns)/count,0.1)," used=",snappedf(float(used)/count,0.01))
	for id in Boons.EXTRA: _check(id in pool,"实际新航图发放 "+id)
	return true
