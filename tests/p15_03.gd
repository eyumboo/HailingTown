extends SceneTree
## 远征规则回归。-- --audit 追加 58 组同阵容的路线和鲸战对照，全部数据只在内存中。
const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
const Whale = preload("res://battle/whale.gd")
const Boons = preload("res://battle/dive_boons.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Forms = preload("res://core/forms.gd")
const Expedition = preload("res://core/dive_run.gd")
const Gear = preload("res://core/gear.gd")
var checks := 0
var errors := 0


func _initialize() -> void:
	seed(150328)
	var tests := [_contracts,_cell_pulse,_shell,_damage,_tide,_nerve,_hunter,_replacement,
		_siphon,_vortex,_parts,_stages,_modes,_guards]
	if "--audit" in OS.get_cmdline_user_args(): tests.append(_audit)
	for test: Callable in tests:
		if test.call() != true:
			printerr("未执行完毕 ",test.get_method())
			errors += 1
	print("P15_03 checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _check(ok: bool, note: String) -> void:
	checks += 1
	if ok: return
	if errors < 24: printerr("FAIL ",note)
	errors += 1


func _unit(id: String, speed := 0, gear := "", level := 17) -> Dictionary:
	var unit := Species.make(id)
	unit.level = level
	unit.stage = Forms.count_for(id)-1
	unit.iv = [1,1,1,1,1,1]
	unit["trait"] = {"name":"坚韧"}
	unit.points = [0,0,0,0,0,speed]
	if gear != "": unit.gear = gear
	Growth.ensure(unit)
	unit.moves[3] = Growth.SIGNATURE_INDEX
	unit.hp = unit.max_hp
	return unit


func _ready(d: Duel) -> int:
	for step in 100:
		var side := d.tick()
		if side >= 0: return side
	return -1


func _turn(d: Duel, side := 0) -> void:
	for i in 24:
		var next := _ready(d)
		if next == side: return
		if next < 0: break
		var index := 0 if next == 1 and d.snapshot().boss else 2
		if d.resolve(next,index).is_empty(): break
	_check(false,"无法等到指定行动 "+str(side))


func _choice(r: Runner) -> bool:
	for i in 80:
		if r.phase == "choice": return true
		if r.phase in ["result","replace"]: break
		r.advance(3)
	return false


func _execute(d: Duel, side: int, index: int, slot := -1) -> Dictionary:
	var before := d.snapshot()
	var random_state := d.rng.state
	var m: Dictionary = d.options(side,slot)[index]
	_check(m.enabled and m == d.options(side,slot)[index] and d.snapshot() == before and d.rng.state == random_state,"可预览 "+m.name)
	var e := d.resolve(side,index,slot)
	_check(not e.is_empty() and d.snapshot().turns == before.turns+1,"有效行动 "+m.name)
	if e.is_empty(): return e
	_check(e.damage == m.get("damage",0),"伤害一致 "+m.name)
	for key in ["boon_heal","ep_drain","ep_gain","shell","pulse","gear_heal","vortex"]:
		_check(e.get(key,0) == m.get(key,0),"预估与结算 "+m.name+" "+key)
	if m.has("forecast"): _check(d.forecast(-1,false) == m.forecast,"出招后预告 "+m.name)
	return e


func _order(d: Duel, forecast: Array) -> void:
	var actual := []
	for i in 4:
		var side := _ready(d)
		actual.append(side)
		_check(not d.resolve(side,2).is_empty(),"按原速防御核对顺序")
	_check(actual == forecast,"后四次行动顺序")


func _contracts() -> bool:
	var r := Runner.new()
	var team := [_unit("crag"),_unit("tide",12),_unit("tide")]
	team[0].hp = 0
	team[1].hp -= 51
	team[2].hp -= 17
	var rivals := [_unit("ember"),_unit("spark")]
	var original := [team,rivals].duplicate(true)
	var buffs := ["nerve","cell","edge","cell","bad",4,null]
	_check(r.start_dive(team,rivals,buffs),"远征开战")
	buffs.clear()
	var state := r.snapshot()
	_check(state.dive and state.trainer and not state.whale and not state.boss and state.specials,"前哨协议")
	_check(state.boons == ["nerve","cell","edge"] and state.active[0] == 1 and state.used == [1],"首位倒下且强化去重")
	for i in team.size():
		var member: Dictionary = state.teams[0][i]
		_check(member.id == team[i].id and member.hp == team[i].hp and member.ep == 3,"保留队序、血量、开场电池")
	_check(state.teams[1][0].ep == 2 and state.teams[1][1].ep == 2,"敌人无电池")
	state.boons.clear()
	state.teams[0][0].hp = 98
	state.shell_used[0] = true
	_check(r.snapshot().boons.size() == 3 and r.snapshot().teams[0][0].hp == 0 and not r.snapshot().shell_used[0],"快照隔离")
	_check(_choice(r) and r.options().size() == 5 and not r.submit(5) and not r.set_bell("net"),"不可捕获或逃跑")
	var bag := {"potion":1}
	r.bind_bag(bag)
	_check(r.submit_special("potion",1) and r.snapshot().teams[0][1].hp == team[1].hp+50 and bag.potion == 0,"绑定临时药箱")
	_check(r.start_whale(team,Boons.IDS) and r.phase == "charge","切换首领")
	state = r.snapshot()
	_check(state.dive and state.whale and state.boss and not state.trainer and not state.reactor,"鲸战协议")
	_check(state.boons.size() == 8 and state.teams[1][0].id == "whale" and state.teams[1][0].level == 17 and state.teams[1][0].element == "水","鲸等级与身份")
	_check(state.parts.map(func(p): return p.name) == ["本体","涡轮","鸣囊"] and state.whale_hint != "","部位和提示")
	_check(not r.start_whale([]) and not r.start_dive(team,[]) and r.snapshot() == state,"非法挑战不重置")
	_check(_choice(r) and not r.submit(5) and not r.submit(6) and not r.submit_special("potion",1),"首领无捕获与逃跑，不继承背包")
	_check(r.select_part(1) and r.submit(1) and r.event.part == 1 and r.before.part == 1,"Runner 按选中部位播放")
	_check([team,rivals] == original,"不改远征副本或原对手")
	var dead := team.duplicate(true)
	for u in dead: u.hp = 0
	_check(r.start_whale(dead) and r.phase == "result" and r.snapshot().outcome == "lost","全员倒下不开空转时钟")
	return true


func _cell_pulse() -> bool:
	var d := Duel.new()
	var user := _unit("ember",20,"valve")
	user.moves.assign([0,8,2,3])
	var foe := _unit("crag")
	var pool := ["cell","pulse","pulse"]
	d.start_dive([user,user.duplicate(true)],[foe],pool)
	_turn(d)
	var before := d.snapshot()
	var m: Dictionary = d.options(0)[1]
	_check(m.cost == 2 and m.pulse and not m.has("ep_gain") and not d.options(0)[3].has("pulse"),"专属换槽，调压阀认实付")
	_check(d.resolve(0,33).is_empty() and d.snapshot() == before and before.pulse_used == [false,false],"无效选项不消费")
	var e := _execute(d,0,1)
	_check(e.signature and d.snapshot().teams[0][0].ep == before.teams[0][0].ep-2 and d.snapshot().pulse_used == [true,false],"仅实际发起者消耗")
	_turn(d)
	_check(d.options(0)[1].cost == 3 and d.options(0)[1].ep_gain == 1,"再次按原价，阀仍可用")
	_execute(d,0,4,1)
	_turn(d)
	_check(d.options(0)[1].cost == 2,"同族独立计次")
	_execute(d,0,1)
	_check(d.snapshot().pulse_used == [true,true],"换位后使用")
	d.start_dive([user],[foe],pool)
	_check(d.snapshot().pulse_used == [false] and d.options(0)[1].cost == 2,"下场重置")
	var ray := _unit("ray")
	d.start_dive([ray],[foe],["pulse"])
	_turn(d)
	_check(d.snapshot().bars[1] > 50 and d.options(0)[3].cost == 0,"动态减费先于脉冲")
	var ep: int = d.snapshot().teams[0][0].ep
	_execute(d,0,3)
	_check(d.snapshot().teams[0][0].ep == ep and d.options(0)[3].cost >= 1,"不负扣不连续减费")
	var rival := _unit("ex18",18)
	d.start_dive([user],[rival],pool)
	_check(not d.options(1)[3].has("pulse") and d.options(1)[3].cost == 3,"敌人不享受专属折扣")
	return true


func _shell() -> bool:
	var d := Duel.new()
	var lead := _unit("crag",0,"plate")
	var foe := _unit("ex16",18)
	d.start_dive([lead],[foe])
	_turn(d,1)
	var armored: int = d.options(1)[0].damage
	d.start_dive([lead,lead.duplicate(true)],[foe],["shell","shell"])
	_turn(d,1)
	_check(d.options(1)[0].damage == roundi(armored*0.6) and not d.snapshot().shell_used[0],"甲片与护壳相乘，预估不消耗")
	var hit := _execute(d,1,0)
	_check(hit.shell and d.snapshot().shell_used == [true,false] and not d.options(1)[0].has("shell"),"首次受击独立于装备记录")
	_turn(d)
	_execute(d,0,4,1)
	_turn(d,1)
	_check(_execute(d,1,0).shell and d.snapshot().shell_used == [true,true],"后备护壳完好")
	_turn(d)
	_execute(d,0,4,0)
	_turn(d,1)
	_check(not _execute(d,1,0).has("shell"),"反复换人不重置")
	var agile := _unit("ex07",17)
	d.start_dive([agile],[_unit("oat")],["cell","shell"])
	_turn(d)
	_execute(d,0,3)
	_turn(d,1)
	_check(_execute(d,1,0).damage == 0 and not d.snapshot().shell_used[0],"闪避不消耗首次受击")
	_turn(d,1)
	_check(_execute(d,1,0).shell,"实际受击再减伤")
	return true


func _damage() -> bool:
	var d := Duel.new()
	var u := _unit("spark",7,"pin")
	var values := []
	d.start_whale([u])
	_turn(d)
	for i in 3:
		d.select_part(i)
		values.append(d.options(0)[1].damage)
	for buffs in [["edge","edge"],["breaker"],["edge","breaker","breaker"]]:
		for i in 3:
			d.start_whale([u],buffs)
			_turn(d)
			d.select_part(i)
			var rate := 1.12 if "edge" in buffs else 1.0
			if i > 0 and "breaker" in buffs: rate *= 1.35
			var m: Dictionary = d.options(0)[1]
			var expected := mini(roundi(values[i]*rate),d.snapshot().parts[i].hp)
			_check(m.damage == expected,"锋刃和破甲只作用于正确目标")
			var e := _execute(d,0,1)
			_check(e.part == i and d.snapshot().parts[i].hp == d.snapshot().parts[i].max_hp-expected,"击中指定目标")
	var foe := _unit("ember")
	d.start_trainer([u],[foe])
	var old: int = d.options(0)[0].damage
	var enemy: int = d.options(1)[0].damage
	d.start_dive([u],[foe],["edge","breaker"])
	_check(d.options(0)[0].damage == roundi(old*1.12) and d.options(1)[0].damage == enemy,"训练师无部位增伤，敌人不享受锋刃")
	return true


func _tide() -> bool:
	var d := Duel.new()
	var lead := _unit("tide",13,"coil")
	lead.relay = "mend"
	var receiver := _unit("oat",0,"boots")
	receiver.hp = roundi(receiver.max_hp*0.21)
	var expected := roundi(receiver.max_hp*0.15)
	for relay in [false,true]:
		d.start_dive([lead,receiver],[_unit("crag")],["tide","tide","nerve","cell"])
		_turn(d)
		_check(d.snapshot().teams[0][1].speed > receiver.speed,"低血后备预备加速")
		var e: Dictionary
		var forecast := d.forecast(1)
		if relay:
			var m := d.special("relay",1)
			forecast = m.forecast
			_check(m.heal == expected+35 and m.boon_heal == expected and m.ep_gain == 1,"接力与入场回血、护符合并")
			e = d.resolve_special("relay",1)
			_check(e.heal == m.heal and e.boon_heal == m.boon_heal,"接力预览和实际回复")
		else:
			e = _execute(d,0,4,1)
		var s := d.snapshot()
		var heal := expected + (35 if relay else 0)
		_check(s.active[0] == 1 and s.used == [0,1] and s.bars[0] == 65 and e.boon_heal == expected,"主动入场与磁砂靴")
		_check(s.teams[0][1].hp == receiver.hp+heal and s.stats[0][1].healing == heal and s.stats[0][0].healing == 0,"给实际接手人记账")
		_check(s.teams[0][1].speed == receiver.speed and d.forecast(-1,false) == forecast,"回血后退出加速")
		_order(d,forecast)
	receiver.hp = receiver.max_hp-37
	d.start_dive([lead,receiver],[_unit("crag")],["tide"])
	_turn(d)
	var preview := d.special("relay",1)
	_check(preview.heal == 37 and preview.boon_heal == 2,"原招先回复，额外回复封顶")
	d.resolve_special("relay",1)
	_check(d.snapshot().teams[0][1].hp == receiver.max_hp and d.snapshot().stats[0][1].healing == 37,"不重复记账")
	var rival := _unit("ember")
	rival.hp -= 40
	d.start_dive([lead],[_unit("oat"),rival],["tide"])
	_turn(d,1)
	d.resolve(1,4,1)
	_check(d.snapshot().teams[1][1].hp == rival.hp,"敌方普通换人不享受回复")
	return true


func _nerve() -> bool:
	var d := Duel.new()
	var unit := _unit("ember",6,"feather")
	for i in 10:
		if unit.max_hp%10 == 0: break
		unit.points[0] += 1
		Growth.ensure(unit)
	_check(unit.max_hp%10 == 0,"精确阈值样本")
	var limit := roundi(unit.max_hp*0.3)
	var base := roundi(unit.speed*1.08)
	var faster := roundi(base*1.4)
	for hp in [limit-1,limit,limit+1]:
		unit.hp = hp
		d.start_dive([unit],[_unit("crag")],["nerve","nerve"])
		var s := d.snapshot()
		var speed := faster if hp < limit else base
		_check(s.teams[0][0].speed == speed and s.teams[0][0].stats[5] == speed,"30% 严格阈值与羽毛")
		_check(_ready(d) == 0 and d.snapshot().ticks == ceili(100.0/speed),"时钟用真实速度")
	for kind: String in ["potion","group"]:
		unit.hp = limit-1
		var bench := _unit("spark")
		bench.hp = 1
		d.start_dive([unit,bench],[_unit("crag")],["nerve"])
		d.bind_bag({"potion":1,"group":1})
		_turn(d)
		var slot := 1 if kind == "group" else 0
		var m := d.special(kind,slot)
		d.resolve_special(kind,slot)
		_check(d.snapshot().teams[0][0].speed == base and m.forecast == d.forecast(-1,false),"药品回血恢复原速度 "+kind)
		_order(d,m.forecast)
	unit.hp = limit
	d.start_dive([unit],[_unit("crag",0,"thorn")],["nerve"])
	_turn(d)
	var e := _execute(d,0,0)
	_check(e.reflected > 0 and d.snapshot().teams[0][0].speed == faster,"反伤触发加速")
	_turn(d,1)
	var damage: int = _execute(d,1,0).damage
	_check(damage > 0 and d.snapshot().teams[0][0].speed == faster,"连续受击不重复加速")
	return true


func _hunter() -> bool:
	var d := Duel.new()
	var user := _unit("tide",8,"surge")
	var target := _unit("ember")
	target.hp = 13
	user.hp = 1
	var amount := roundi(user.max_hp*0.2)
	d.start_dive([user],[target,target.duplicate(true)],["cell","hunter","nerve"])
	_turn(d)
	var e := _execute(d,0,3)
	var s := d.snapshot()
	_check(e.ko and e.replaced and e.heal == 7 and e.gear_heal == amount and e.boon_heal == amount,"技能、浪涌电容与击倒回血独立结算")
	_check(s.stats[0][0].healing == 7+2*amount and s.teams[0][0].hp == 8+2*amount and s.teams[0][0].speed == user.speed,"回复记账并退出低血加速")
	_turn(d)
	e = _execute(d,0,0)
	_check(e.ko and not e.has("gear_heal") and e.boon_heal == amount and d.snapshot().winner == 0,"电容限一次，击倒强化可再触发")
	user.hp = user.max_hp-5
	d.start_dive([user],[target],["hunter"])
	_turn(d)
	e = _execute(d,0,0)
	_check(e.gear_heal == 5 and not e.get("boon_heal",0) and d.snapshot().stats[0][0].healing == 5,"满血不溢出")
	return true


func _replacement() -> bool:
	var team := [_unit("crag"),_unit("ex07",12,"boots"),_unit("spark",12)]
	team[0].hp = 1
	team[1].hp -= 60
	var r := Runner.new()
	r.start_dive(team,[_unit("spark",19)],Boons.IDS)
	r.enable_replacements(true)
	var inventory := {"revive":1,"group":1}
	r.bind_bag(inventory)
	r.advance(5)
	r.advance(5)
	_check(r.phase == "action" and r.event.ko and r.snapshot().shell_used == [true,false,false],"致命首击消耗原槽护壳")
	r.advance(5)
	_check(r.phase == "replace" and not r.submit_special("revive",0) and inventory.revive == 1,"强制选择期间禁药")
	var forecast := r.forecast(1)
	_check(r.replace_with(1) and r.forecast() == forecast and r.snapshot().bars[0] == 0,"强制替补无入场加条")
	_check(r.snapshot().teams[0][1].hp == team[1].hp and r.snapshot().stats[0][1].healing == 0,"强制入场不吃潮汐共鸣")
	_check(_choice(r) and r.submit_special("revive",0) and inventory.revive == 0,"后续可正常复活")
	_check(r.snapshot().used == [0,1] and r.snapshot().shell_used[0] and r.snapshot().teams[0][0].speed == team[0].speed,"复活不刷新每场限次")
	return true


func _siphon() -> bool:
	var d := Duel.new()
	for stage in [1,2]:
		d.start_whale([_unit("crag")])
		if stage == 2: d._boss.take_hit(d._boss.body.hp/2)
		_check(_ready(d) == 1 and d.snapshot().whale_hint.contains("虹吸"),"吸能前提示")
		var s := d.snapshot()
		var e := _execute(d,1,0)
		var next := d.snapshot()
		_check(e.ep_drain == stage and next.pressure == stage and next.stage == stage,"实际吸能随阶段变化")
		_check(next.teams[0][0].ep == s.teams[0][0].ep-stage and next.teams[1][0].ep == s.teams[1][0].ep-1+e.ep_gain,"吸能入账")
		_check(next.charging == (stage == 2),"半血后首次行动即可蓄力")
	d.start_whale([_unit("oat",4)])
	_turn(d,1)
	var e := _execute(d,1,0)
	_check(e.ep_drain == 0 and d.snapshot().pressure == 0,"防御阻止虹吸")
	d.start_whale([_unit("crag",2)])
	_turn(d)
	_execute(d,0,3)
	_check(d.snapshot().teams[0][0].ep == 0 and _ready(d) == 1,"同刻出手前耗尽能量")
	_check(_execute(d,1,0).ep_drain == 0 and d.snapshot().pressure == 0,"空能量无吸取")
	var low := _unit("crag")
	low.hp = 1
	d.start_whale([low,_unit("oat")])
	_turn(d,1)
	var reserve_ep: int = d.snapshot().teams[0][1].ep
	e = _execute(d,1,0)
	_check(e.ko and e.replaced and e.ep_drain == 0 and d.snapshot().teams[0][1].ep == reserve_ep,"吸能不误扣替补")
	return true


func _wind_up(d: Duel, unit: Dictionary) -> bool:
	d.start_whale([unit],["hunter"])
	for i in 18:
		var side := _ready(d)
		if side < 0: break
		if d.snapshot().charging: return side == 0
		var e := d.resolve(side,0)
		if e.is_empty(): break
	return false


func _vortex() -> bool:
	for mode in ["hit","guard","anchor"]:
		var d := Duel.new()
		var user := _unit("oat",0,"anchor" if mode == "anchor" else "")
		_check(_wind_up(d,user) and d.snapshot().pressure == 1,"实战先虹吸、聚流")
		_check(d.snapshot().whale_hint.contains("旋涡") and d.options(1)[0].vortex,"旋涡预警")
		for i in 5:
			if _ready(d) == 1: break
			d.resolve(0,2 if mode == "guard" else 0)
		var s := d.snapshot()
		var e := _execute(d,1,0)
		var shift := -mini(18,s.bars[0]) if mode == "hit" else 0
		_check(e.vortex and e.name == "深渊旋涡" and e.shift == shift,"旋涡实际退条 "+mode)
		_check(s.bars[0] > 0 and d.snapshot().bars[0] == s.bars[0]+shift,"防御与深海锚阻止退条 "+mode)
		_check(d.snapshot().pressure == 0 and not d.snapshot().charging,"释放清除储能")
	return true


func _parts() -> bool:
	for part in [1,2]:
		var d := Duel.new()
		_check(_wind_up(d,_unit("oat")),"蓄力中选部位")
		var baseline: int = d.options(0)[0].damage
		var pressure_damage: int = d.options(1)[0].damage
		_check(not d.select_part(-1) and not d.select_part(3) and d.select_part(part),"部位选择范围")
		# 将部件削成一血以对齐打断时点。下方整场对战从满血开始。
		d._boss.take_hit(d._boss.parts[part].hp-1)
		var old := d.snapshot()
		var e := _execute(d,0,0)
		var state := d.snapshot()
		_check(e.part == part and e.broken_part == part and not e.ko and e.interrupted == (part == 1),"只有涡轮触发打断")
		_check(state.parts[0].hp == old.parts[0].hp and state.teams[0][0].hp == old.teams[0][0].hp and state.stats[0][0].kos == 0,"破部位不算击倒、不触发余温")
		_check(state.part == 0 and not d.select_part(part) and state.pressure == 0,"破坏后回本体，储能清空")
		_check(state.charging == (part == 2) and state.staggered == (part == 1),"破坏反馈")
		_check(d.options(1)[0].damage < pressure_damage,"蓄力期间破任一部位都能减轻下一击")
		if part == 1: _check(d.options(0)[0].damage > baseline,"涡轮破坏后护流消失")
		_turn(d,1)
		e = _execute(d,1,0)
		_check(e.name == ("失速浮沉" if part == 1 else "深渊旋涡"),"破坏后招式正确")
		_check(not d.snapshot().staggered and not d.snapshot().charging,"只失速一次")
		_turn(d,1)
		var next: Dictionary = d.options(1)[0]
		_check(next.has("ep_drain") == (part == 1),"只有鸣囊完好才能继续吸能")
		if part == 2:
			_check(next.name == "碎浪尾击" and d.snapshot().whale_hint.contains("尾击"),"先破鸣囊后提示替代虹吸的尾击")
		_check(d.select_part(3-part),"可继续拆除另一部位")
		d._boss.take_hit(9999)
		for beat in 6:
			_check(not d._boss.charging and not d._boss.move().has("siphon"),"双部位破坏不再蓄力与虹吸")
			d._boss.finish_action()
	return true


func _stages() -> bool:
	var whale := Whale.new()
	_check(whale.stage == 1 and not whale.charging,"初始阶段")
	whale.take_hit(whale.body.max_hp/2-1)
	_check(whale.stage == 1,"高于半血")
	_check(not whale.take_hit(1).is_empty() and whale.stage == 2,"等于半血进入深层")
	for i in 10:
		var move := whale.move()
		_check(move == whale.move() and whale.charging == (i%2 == 1),"二阶段每两动一次旋涡且预览不推进")
		whale.finish_action()
	whale.take_hit(9999)
	_check(whale.body.hp == 0 and whale.parts[0].hp == 0 and not whale.charging,"击倒本体即终止")
	# 已有反伤装备只能打到本体，不能切走玩家的部位选择。
	var d := Duel.new()
	d.start_whale([_unit("oat",6,"thorn")])
	d.select_part(2)
	d._boss.take_hit(9999)
	d.select_part(1)
	var before := d.snapshot()
	_turn(d,1)
	var event := _execute(d,1,0)
	var after := d.snapshot()
	_check(event.reflected > 0 and before.parts[0].hp-after.parts[0].hp == event.reflected,"反伤命中鲸身")
	_check(after.part == 1 and after.parts[1] == before.parts[1],"反伤保留选中的涡轮")
	return true


func _modes() -> bool:
	var d := Duel.new()
	var u := _unit("oat",12)
	u.hp = 10
	for mode in ["trainer","wild","reactor","beacon","warden","practice"]:
		d.start_whale([u],Boons.IDS)
		d.bind_bag({"potion":2})
		match mode:
			"trainer": d.start_trainer([u],[_unit("crag")])
			"wild": d.start_wild([u],"crag",4)
			"reactor": d.start_reactor([u],true,true)
			"beacon": d.start_boss([u])
			"warden": d.start_vault([u],"boss",true)
			"practice": d.reset()
		var state := d.snapshot()
		_check(not state.dive and not state.whale and state.whale_hint == "" and state.boons.is_empty(),"重开隔离 "+mode)
		_check(not state.has("pulse_used") and state.teams[0][0].ep == 2 and state.pressure == 0,"无强化残留 "+mode)
		if mode == "practice": continue
		_check(state.teams[0][0].speed == u.speed and state.teams[0][0].hp == 10,"恢复原速度与输入血量")
		_turn(d)
		_check(not d.special("potion",0).enabled and d.options(0)[3].cost == 3,"解绑旧背包和脉冲")
	_check(d.start_dive([u],[_unit("spark",20)]),"残血开战")
	_turn(d,1)
	d.resolve(1,d.choose_ai())
	_check(d.snapshot().winner == 1 and d.snapshot().outcome == "lost" and d.tick() == -1,"远征失败与冻结")
	return true


func _squad(first: int, level: int, health := 100) -> Array:
	var team := []
	for i in 6:
		var id: String = Species.WILD[(first+9*i)%Species.WILD.size()]
		var gear: String = Gear.IDS[(first+3*i)%Gear.IDS.size()]
		var u := _unit(id,0,gear,level)
		Growth.auto_spend(u)
		u.moves.assign([0 if u.stats[1] >= u.stats[3] else 4,1,2,8])
		u.hp = roundi(u.max_hp*health/100.0)
		team.append(u)
	return team


func _pick(d: Duel, cut: int) -> int:
	var s := d.snapshot()
	var victim: Dictionary = s.teams[1][s.active[1]]
	var hp: int = victim.hp
	if s.whale:
		var part := 0
		if cut >= 1 and s.parts[1].hp: part = 1
		elif cut >= 2 and s.parts[2].hp: part = 2
		d.select_part(part)
		hp = s.parts[part].hp
	var choices := d.options(0)
	var top := -1
	var score := -10000
	var guard := -1
	for i in 4:
		var move: Dictionary = choices[i]
		if not move.enabled: continue
		if move.kind == "guard":
			guard = i
			continue
		var value: int = move.damage + move.get("heal",0) + move.get("gear_heal",0)
		value += 9 if move.get("shield",false) else 0
		if move.damage >= hp: value = 10000-move.cost
		if value > score:
			top = i
			score = value
	if top < 0: return guard
	if s.charging and guard >= 0 and choices[top].damage < hp:
		var order: Array = choices[top].get("forecast",d.forecast())
		if not order.is_empty() and order[0] == 1: return guard
	return top


## 用正式 AI、原队序和实际行动条打完全场。对照不使用药品或主动换人。
func _fight(team: Array, rivals: Array, boons: Array, cut := 1) -> Dictionary:
	var d := Duel.new()
	var original := [team,rivals,boons].duplicate(true)
	var valid := d.start_whale(team,boons) if rivals.is_empty() else d.start_dive(team,rivals,boons)
	if not valid: return {}
	var interrupts := 0
	var shifts := 0
	var drains := 0
	for i in 320:
		if d._winner != -1: break
		var side := _ready(d)
		if side < 0: return {}
		var index := d.choose_ai() if side == 1 else _pick(d,cut)
		if index < 0: return {}
		var option: Dictionary = d.options(side)[index]
		var event := d.resolve(side,index)
		if event.is_empty() or event.damage != option.get("damage",0): return {}
		if event.get("interrupted",false): interrupts += 1
		if event.kind in ["relay","switch"]: shifts += 1
		drains += event.get("ep_drain",0)
	var end := d.snapshot()
	if end.winner == -1 or [team,rivals,boons] != original: return {}
	if end.charging or end.whale_hint != "" or d.tick() != -1: return {}
	for i in team.size():
		var u: Dictionary = end.teams[0][i]
		if u.id != team[i].id or u.hp < 0 or u.hp > u.max_hp or u.ep < 0 or u.ep > 5: return {}
		if u.hp != team[i].hp + end.stats[0][i].healing - end.stats[0][i].taken: return {}
	return {"won":end.winner == 0,"used":end.used.size(),"turns":end.turns,"switches":shifts,
		"interrupts":interrupts,"drains":drains,"remaining":end.teams[0].map(func(u):return u.hp)}


func _guards() -> bool:
	var d := Duel.new()
	var reserve := _unit("tide",0,"boots")
	reserve.hp -= 50
	var lead := _unit("oat",0)
	lead.relay = "shield"
	d.start_dive([_unit("ember")],[lead,reserve],Boons.IDS)
	_turn(d,1)
	var before := d.snapshot()
	_check(d.choose_ai() == 4 and d.snapshot() == before,"远征 AI 仍判断克制")
	var event := d.resolve(1,d.choose_ai())
	_check(event.kind == "relay" and d.snapshot().bars[1] == 65 and d.snapshot().teams[1][1].hp == reserve.hp,"敌方可接力，不偷取强化")
	var seen := {}
	var shifts := 0
	for n in range(1,49):
		var row := {"seed":n,"pick":false}
		var route := Expedition.route(row)
		for step in [0,2,4]:
			var kind := "fight" if step == 0 else "elite"
			var choice: int = route[step].find(kind)
			if choice < 0: continue
			row.step = step
			row.choice = choice
			var rivals := Expedition.rivals(row)
			var ids := rivals.map(func(u): return u.id)
			var key := ",".join(ids)
			if seen.has(key): continue
			seen[key] = true
			_check(ids in Expedition.GUARDS and rivals.size() == (3 if step == 0 else 4),"实际守卫组 "+key)
			var squad := _squad(n+step,17)
			var run := _fight(squad,rivals,[] if step == 0 else ["cell","nerve"])
			_check(not run.is_empty() and run.won,"守卫挑战可完成 "+key)
			shifts += run.get("switches",0)
		if seen.size() == Expedition.GUARDS.size(): break
	_check(seen.size() == 8 and shifts > 0,"覆盖前哨及精英全部八组与 AI 换人")
	for level in [17,20]:
		var run := _fight(_squad(0,level,70),[],["shell","pulse","cell","breaker","edge"])
		_check(not run.is_empty() and run.won and run.turns > 1,"完整鲸战 "+str(level))
	var lone := _unit("crag")
	lone.hp = 1
	var loss := _fight([lone],[],[])
	_check(not loss.is_empty() and not loss.won,"鲸战可失败且正常收尾")
	return true


func _draft(n: int) -> Array:
	var row := {"seed":n+1,"boons":[]}
	for step in range(1,6):
		row.step = step
		row.boons.append(Expedition.draft(row)[0])
	return row.boons


func _audit() -> bool:
	# 每族领一队。两档队伍只改等级和自动分点，采用同一航线种子、同一强化选择。
	var n := Species.WILD.size()
	var pool := {}
	for level in [17,20]:
		for cut in [0,1,2]:
			var wins := 0
			var actions := 0
			var members := 0
			var interrupts := 0
			var drains := 0
			var longest := 0
			for i in n:
				var picked := _draft(i)
				for id in picked: pool[id] = true
				var team := _squad(i,level,70)
				var result := _fight(team,[],picked,cut)
				_check(not result.is_empty(),"鲸战收束 "+team[0].id+" "+str(level)+" "+str(cut))
				if result.is_empty(): continue
				wins += int(result.won)
				actions += result.turns
				members += result.used
				interrupts += result.interrupts
				drains += result.drains
				longest = maxi(longest,result.turns)
			print("WHALE level=",level," cut=",cut," wins=",wins,"/",n," turns=",snappedf(float(actions)/n,0.1),
				" used=",snappedf(float(members)/n,0.01)," interrupts=",interrupts," drains=",drains," longest=",longest)
	_check(pool.size() == Boons.IDS.size(),"强化池全覆盖")
	return true
