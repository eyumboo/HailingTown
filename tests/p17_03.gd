extends SceneTree
## 从根目录运行 Godot --headless --path game --script ../tests/p17_03.gd
## -- --audit 追加全部家族的双向轮换、部位战及双档首领战实测。
## -- --mirrors 追加全部家族的满级镜像及回复型终极技跨等级续航检查。
const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
const Ultimate = preload("res://battle/ultimate.gd")
const Growth = preload("res://battle/growth.gd")
const Species = preload("res://battle/species.gd")
const Forms = preload("res://core/forms.gd")
const Habitats = preload("res://core/habitats.gd")
const Gear = preload("res://core/gear.gd")
const Beetle = preload("res://battle/beetle.gd")
const FAMILY_COUNT := 120
const SUPPORT := ["tide","oat","ex01","ex12","ex22","ex23","ex27","ex38","ex48","ex50","bay03","bay08",
	"sky03","sky05","sky15","sky16","sky20","bud08","sun07"]
const HITS := {"bay01":3,"ex45":3,"ex26":5,"reed":3,"ray":2,"ex02":4,"ex08":2,"ex10":3,"ex16":3,
	"ex25":3,"ex28":2,"ex29":2,"ex35":3,"ex36":2,"ex40":3,"ex41":2,"ex46":4,"ex47":2,
	"sky01":3,"sky02":2,"sky07":2,"sky08":3,"sky10":2,"sky11":4,"sky17":3,"bud02":3,"bud06":3,"bud07":2,"bud09":2,"bud10":3,"bud12":2,
	"sun02":2,"sun04":4,"sun09":3,"sun11":4,"sun12":2,"sun18":5,"sun19":2}
var checks := 0
var errors := 0
var games := 0
var longest := 0
var casts := [0,0]
var uses := {}
var interrupts := 0


func _initialize() -> void:
	seed(170310)
	var tests := [_families,_sky,_scaling,_party,_auras,_control,_beetle,_stages,_runner,_auto]
	if "--audit" in OS.get_cmdline_user_args(): tests.append(_audit)
	if "--mirrors" in OS.get_cmdline_user_args(): tests.append(_mirrors)
	if "--league" in OS.get_cmdline_user_args(): tests.append(_league)
	for test: Callable in tests:
		if test.call() != true:
			errors += 1
			printerr("未执行完毕 ",test.get_method())
	print("P17_AUTO games=",games," longest=",longest," casts=",casts," families=",uses.size()," interrupts=",interrupts)
	print("P17_03 checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	if errors < 30: printerr("FAIL ",label)
	errors += 1


func _unit(id: String, level := 17, gear := "", signature := true) -> Dictionary:
	var unit := Species.make(id)
	unit.level = level
	unit.stage = Forms.count_for(id)-1
	unit.iv = [1,1,1,1,1,1]
	unit["trait"] = {"name":"坚韧"}
	unit.gear = gear
	Growth.ensure(unit)
	Growth.auto_spend(unit)
	unit.moves.assign([0,1,2,8 if signature else 3])
	unit.hp = unit.max_hp
	return unit


## 单次结算测试固定行动顺序。整场模拟通过 tick 自然充能。
func _turn(d: Duel, side := 0, other := 30) -> void:
	d._battle._bars[side] = 100
	d._battle._bars[1-side] = other


func _cast(d: Duel, side := 0) -> Dictionary:
	d.fill_ultimate(side)
	var before := d.snapshot()
	var turn: int = before.turns
	var seed_before := d.rng.state
	var move := d.ultimate(side)
	var id: String = before.teams[side][before.active[side]].id
	_check(move.get("enabled",false) and move == d.ultimate(side) and d.snapshot() == before and seed_before == d.rng.state,id+" 纯预告")
	var e := d.resolve_ultimate(side)
	if e.is_empty():
		_check(false,id+" 无法施放")
		return {}
	var after := d.snapshot()
	_check(e.ultimate and e.name == move.name and e.family == id and e.side == side and e.kind == move.kind,id+" 事件")
	_check(e.damage == move.damage and e.hits == move.hits and e.get("heal",0) == move.heal,id+" 伤害、治疗、段数")
	_check(after.turns == turn+1 and after.charge[side] == 0 and after.bars[side] == move.get("bar_gain",0),id+" 行动消耗与推条")
	for key in ["ep_gain","total_ep","ep_gains","heals","total_heal","bar_gain","hp_cost","reflected","magnet_absorbed"]:
		_check(move.get(key) == e.get(key),id+" 预估 "+key)
	if side == 0: _check(move.forecast == d.forecast(-1,false),id+" 预估顺序")
	for i in after.teams[side].size():
		var gain: int = e.get("ep_gain",0) if i == before.active[side] else (e.ep_gains[i] if e.has("ep_gains") else 0)
		_check(after.teams[side][i].ep == before.teams[side][i].ep+gain,id+" EP 只增不扣，按原槽位")
	_check(d.resolve_ultimate(side).is_empty() and d.snapshot() == after,id+" 一动不重复")
	return e


func _families() -> bool:
	var d := Duel.new()
	var names := {}
	var old := {}
	_check(Ultimate.DATA.size()==FAMILY_COUNT and Habitats.IDS.size()==FAMILY_COUNT and Species.WILD==Habitats.IDS
		and Ultimate.info("bud").is_empty() and Ultimate.info("kiln").is_empty(),"只覆盖冒险 120 族")
	for id in Habitats.IDS:
		for skill in Growth.skills(_unit(id)): old[skill.name] = true
	for id in Habitats.IDS:
		var data := Ultimate.info(id)
		_check(not data.is_empty() and not data.name in old and not data.name in names,id+" 唯一技能名")
		names[data.name] = id
		_check(data.element == Species.DATA[id][1] and data.role != "" and data.desc != "",id+" 图鉴完整")
		_check(data.kind == ("support" if id in SUPPORT else "attack"),id+" 施放方向")
		data.clear()
		var juvenile := _unit(id,14)
		d.start_trainer([juvenile],[_unit("oat")])
		_turn(d)
		d.fill_ultimate()
		_check(not d.ultimate().enabled and "15" in d.ultimate().reason and d.resolve_ultimate().is_empty(),id+" 未到15级")
		for side in 2:
			var party := [_unit(id,15,"",side == 1),_unit("crag"),_unit("oat")]
			party[0].hp -= 75
			party[1].hp -= 60
			party[2].hp = 0
			var source := party.duplicate(true)
			var foe := [_unit("oat",20)]
			d.start_trainer(party if side == 0 else foe,foe if side == 0 else party)
			_turn(d,side)
			_check(not d.ultimate(side).enabled and d.options(side).size() == 5 and d.options(side)[4].kind == "switch",id+" 不改四招和换人")
			var e := _cast(d,side)
			_check(e.hits == HITS.get(id,1),id+" 静态连击数")
			if id in SUPPORT:
				_check(e.damage == 0 and e.heals.size() == 3 and e.heals[2] == 0 and d._teams[side][2].hp == 0,id+" 只作用于存活同伴")
			else:
				_check(e.damage > 0 and d._teams[1-side][0].hp == foe[0].hp-e.damage,id+" 攻击生效")
			_check(party == source and d.snapshot().used == [0],id+" 不改原队、后备不误记")
	_check(names.size() == FAMILY_COUNT,"各族无重名")
	return true


## 单独核对浮岛二十族。期望取自技能设计，各效果均在实际施放后验收。
func _sky() -> bool:
	const ELEMENTS := ["火","水","木","雷","土","风","冰","光","暗","无"]
	const HEAL := {"sky03":26,"sky05":20,"sky15":18,"sky16":24,"sky20":21}
	const BARRIER := {"sky04":38,"sky05":45,"sky09":54,"sky14":22,"sky15":60,"sky16":35}
	const ENERGY := {"sky03":1,"sky08":1,"sky12":1,"sky20":2}
	const ADVANCE := {"sky06":55,"sky10":40,"sky12":60,"sky14":45,"sky19":40}
	for i in 20:
		var id := "sky%02d"%(i+1)
		var d := Duel.new()
		var u := _unit(id,40)
		var team := [u,_unit("oat",40),_unit("reed",40)]
		u.hp -= 145
		team[1].hp -= 153
		team[2].hp = 0
		var learned := Growth.skills(u)
		_check(Habitats.IDS[68+i]==id and u.element==ELEMENTS[floori(i/2.0)] and u.stage==2,id+" 顺序与属性")
		_check(learned.size()==10 and u.talent.enhanced and learned[8].upgraded and learned[9].level==25 and Growth.equip(u,1,9),id+" 满级十招")
		d.start_trainer(team,[_unit("crag",40)])
		_turn(d)
		d.fill_ultimate()
		var first := d.ultimate()
		var moves := d.options(0)
		_check(moves[1].get("advanced",false) and moves[3].get("upgraded",false) and first.enabled,id+" 觉醒独立")
		match id:
			"sky01":
				d._battle.recover_ep(0,3)
				_check(first.power==31 and d.ultimate().power==34,"烛天连星逐段累加 EP")
			"sky02","sky07":
				d._teams[1][0].guard = true
				_check(first.damage>0 and d.ultimate().damage==first.damage,id+" 防御中仍为全额两击")
			"sky18":
				d._teams[1][0].hp = 75
				_check(first.power==78 and d.ultimate().power==110,"暮色追袭半血以下增伤")
			"sky19":
				_check(first.power==78 and first.bar_gain==40,"怒潮迸发高血推进")
		var e := _cast(d)
		var after := d.snapshot()
		_check(e.hits==HITS.get(id,1) and e.get("bar_gain",0)==ADVANCE.get(id,0),id+" 连击和行动条")
		_check(e.get("ward_value",0)==BARRIER.get(id,0) and d._tactics.effects[0].get("护盾",0)==BARRIER.get(id,0),id+" 实际护盾")
		if id in HEAL:
			for slot in 3:
				var original: Dictionary = team[slot]
				var gain := mini(original.max_hp-original.hp,roundi(original.max_hp*HEAL[id]/100.0)) if original.hp else 0
				_check(e.heals[slot]==gain and after.teams[0][slot].hp==original.hp+gain,id+" 治疗存活同伴 "+str(slot))
		if id in ENERGY:
			var ep: int = ENERGY[id]
			_check(e.ep_gains==[ep,ep,0] and e.total_ep==ep*2,id+" 回能跳过倒下队员")
		if id=="sky13": _check(e.heal==87 and after.teams[0][0].hp==u.hp+87,"冻土归脉回复缺失量的六成")
		if id=="sky17": _check(e.heal==roundi(e.damage*0.4) and after.teams[0][0].hp==u.hp+e.heal,"夜幕万籁按总实伤吸取")
		if id=="sky19":
			d._teams[0][0].hp = 1
			_turn(d)
			d.fill_ultimate()
			_check(d.ultimate().power==114 and _cast(d).get("bar_gain",0)==0,"怒潮迸发残血改为增伤")
	return true


func _pair(id: String, gear := "", rival := "oat", other_gear := "") -> Duel:
	var d := Duel.new()
	d.start_trainer([_unit(id,17,gear)],[_unit(rival,20,other_gear)])
	_turn(d)
	d.fill_ultimate()
	return d


func _scaling() -> bool:
	for row in [["ex03","heat",2,109],["ex25","rolls",3,35],["ex28","pieces",3,52],["ex37","sunlight",80,98]]:
		var d := _pair(row[0])
		d._teams[0][0][row[1]] = row[2]
		_check(d.ultimate().power == row[3],"消耗蓄力 "+row[0])
		_cast(d)
		_check(not d._teams[0][0].has(row[1]),"移除层数 "+row[0])
	var d := _pair("ex29")
	d._teams[0][0].hp -= 80
	var m := d.ultimate()
	_check(m.hits == 2 and m.power == 37 and _cast(d).heal == 20,"回岚貂两次37，回复已损失的四分之一")
	d = _pair("ex16")
	_turn(d,0,49)
	_check(d.ultimate().hits == 3,"雷燕半条以下三击")
	_turn(d,0,50)
	_check(_cast(d).hits == 4,"雷燕正半条四击")
	d = _pair("ex41")
	d._teams[0][0].shadow = 17
	_check(_cast(d).hits == 3 and not d._teams[0][0].has("shadow"),"消耗剪影第三击")
	d = _pair("ex30")
	_turn(d,0,100)
	_check(d.ultimate().power == 102,"蜻蜓满条截击")
	d = _pair("ex08")
	d._teams[0][0].last_drum = 85
	_check(d.ultimate().extra == 30,"礁鼓回声有上限")
	d = _pair("ex10")
	d._tactics.effects[1]["护盾"] = 5
	_check(d.ultimate().power == 34 and _cast(d).absorbed == 5,"灯果拳虾破盾三拳")
	d = _pair("ex19")
	d._teams[1][0].stats[2] = 50
	d._teams[1][0].stats[4] = 60
	_check(d.ultimate().physical,"招潮蟹合螯")
	d._teams[1][0].stats[2] = 70
	_check(not d.ultimate().physical,"招潮蟹开螯")
	d = _pair("ex17","fin")
	d._battle.recover_ep(0,3)
	_check(_cast(d).bar_gain == 75,"尾鳍与满能推条相加")
	d = _pair("lamp")
	_check(d.ultimate().power == 79,"灯举2 EP")
	d._battle.recover_ep(0,3)
	_check(d.ultimate().power == 103,"灯举5 EP")
	d = _pair("ex34")
	d._battle.drain_ep(1,2)
	_check(d.ultimate().power == 111,"听砂缺能追击")
	d = _pair("ex49")
	d._tactics.effects[1]["破绽"] = 2
	_check(d.ultimate().extra == 25,"针喙查破绽")
	d = _pair("ex47")
	_cast(d)
	_check(d._teams[0][0].guard and d.ultimate().power == 46,"双环攻守切换")
	d = _pair("ex33")
	d._teams[0][0].hp = 1
	_check(d.ultimate().extra == 45,"反击上限")
	d = _pair("ex21")
	d._teams[0][0].guard = true
	_check(d.ultimate().power == 86,"环瞳定射")
	d = _pair("ex09")
	d._teams[1][0].hp = floori(d._teams[1][0].max_hp*0.5)
	_check(d.ultimate().power == 118,"钩渊收尾")
	d = _pair("ex46")
	d._teams[1][0].hp = 20
	_check(d.ultimate().extra == 30,"第四拍收尾")
	d = _pair("ex35")
	d.start_trainer([_unit("ex35"),_unit("oat"),_unit("ray")],[_unit("ember")])
	_check(d.ultimate().power == 30,"蚁后每名后备带一队")
	return true

func _party() -> bool:
	var d := Duel.new()
	var lead := _unit("ex50")
	var second := _unit("ex40")
	var last := _unit("ex23")
	last.hp = 0
	d.start_dive([lead,second,last],[_unit("tide")],["cell"])
	_turn(d)
	var e := _cast(d)
	_check(e.ep_gains == [2,2,0] and e.total_ep == 4 and e.bar_gain == 70 and d._teams[0][0].guard,"丰收盛宴防御及回能上限")
	_check(d.snapshot().used == [0] and d.snapshot().teams[0][1].ep == 5,"未登记为出战")
	d.start_trainer([_unit("ex40",17,"bell"),lead,last],[_unit("oat")])
	d._gear._slots[0][0].attacks = 2
	_turn(d)
	e = _cast(d)
	_check(e.ep_gain == 2 and e.ep_gains == [1,1,0] and d.snapshot().teams[0][0].ep == 4,"游铃鲸与装备分开预估")
	d = _pair("ray","valve")
	_cast(d)
	_check(not d._gear._slots[0][0].spent and d.snapshot().teams[0][0].ep == 4,"回能技不触发调压阀")
	_turn(d)
	_check(d.options(0)[3].has("ep_gain"),"调压阀仍然有效")
	var u := _unit("ex22")
	u.hp = 1
	second.hp -= 65
	d.start_trainer([u,second,last],[_unit("ember")])
	_turn(d)
	e = _cast(d)
	_check(e.heals == [roundi(u.max_hp*0.4),roundi(second.max_hp*0.22),0],"冰卵按生命分档")
	d.start_trainer([_unit("ex48"),second,last],[_unit("ember")])
	_turn(d)
	e = _cast(d)
	_check(e.heals == [0,39,0] and e.ep_gain == 2,"沙漏按损失回溯")
	d = _pair("ex06")
	e = _cast(d)
	_check(e.heal == 0 and e.ward_value == mini(40,roundi(e.damage*0.6)),"满血汲取转盾")
	d = _pair("ex27")
	_check(_cast(d).bar_gain == 100 and d._tactics.effects[0]["护盾"] == 75 and d.tick() == 0,"风伞护盾和再次行动")
	return true


func _auras() -> bool:
	var d := Duel.new()
	var first := _unit("ex12")
	first.hp = 12
	var other := _unit("oat")
	other.hp = roundi(other.max_hp*0.10)
	var last := _unit("ex23")
	last.hp = 0
	var origin := [first,other,last].duplicate(true)
	d.start_dive(origin,[_unit("crag")],["nerve"])
	_turn(d)
	var e := _cast(d)
	var state := d.snapshot()
	_check(e.regen == 3 and state.team_effects[0].regen == 3 and state.teams[0][0].hp == first.hp+roundi(first.max_hp*0.1),"复苏不提前扣次数")
	_check("复苏3" in state.teams[0][1].status_labels and state.teams[0][2].status_labels.is_empty(),"效果标签到存活后备")
	state.team_effects[0].clear()
	_turn(d)
	var next := d.forecast(1)
	e = d.resolve(0,4,1)
	_check(e.regen_heals == [roundi(first.max_hp*0.08),roundi(other.max_hp*0.08),0] and d.snapshot().team_effects[0].regen == 2,"换人触发复苏，队伍层数不失效")
	_check(next == d.forecast(-1,false),"换人回血后预告")
	_turn(d,1)
	d.resolve(1,2)
	_check(d.snapshot().team_effects[0].regen == 2,"敌动不计回春")
	_turn(d)
	var choice: Dictionary = d.options(0)[2]
	e = d.resolve(0,2)
	_check(choice.forecast == d.forecast(-1,false) and d._teams[0][1].speed == other.speed,"回血跨越逆境临界点")
	_turn(d)
	var relay := d.special("relay",0)
	e = d.resolve_special("relay",0)
	_check(telemetry(d.snapshot(),origin) and relay.forecast == d.forecast(-1,false) and e.regen_total > 0 and d.snapshot().team_effects[0].is_empty(),"接力最后一动复苏、生命账本与预告")
	_turn(d)
	_check(not d.resolve(0,2).has("regen_total"),"复苏三次后结束")
	d.start_trainer([_unit("ex23"),_unit("ex38"),_unit("oat")],[_unit("crag")])
	_turn(d)
	_cast(d)
	_turn(d)
	d.resolve(0,4,1)
	_turn(d)
	_cast(d)
	_turn(d)
	d.resolve(0,4,2)
	var ref := _pair("oat","","crag")
	ref.start_trainer([_unit("oat")],[_unit("crag")])
	_turn(ref)
	var boost := roundi(ref.options(0)[0].damage*1.35)
	var reduction := roundi(ref.options(1)[0].damage*0.6)
	for i in 4:
		_turn(d)
		var attack := d.resolve(0,0)
		_check(attack.damage == boost and attack.stars_boost == 35,"星河强化第"+str(i+1)+"击")
		_turn(d,1)
		var hit := d.resolve(1,0)
		_check(hit.damage == reduction and hit.wall_block == 40,"雪门减伤第"+str(i+1)+"击")
	_check(d.snapshot().team_effects[0].is_empty(),"增减伤仅四次，非按总行动次数")
	_turn(d)
	_check(d.resolve(0,0).damage == ref.options(0)[0].damage,"增伤恢复")
	_turn(d,1)
	_check(d.resolve(1,0).damage == ref.options(1)[0].damage,"减伤恢复")
	d.reset()
	_check(d.snapshot().team_effects == [{},{}],"重开不保留增益")
	return true


func telemetry(state: Dictionary, source: Array) -> bool:
	for i in source.size():
		var row: Dictionary = state.stats[0][i]
		if state.teams[0][i].hp != source[i].hp + row.healing - row.taken: return false
	return true


func _control() -> bool:
	for id in ["ex13","ex42"]:
		var d := _pair(id)
		_cast(d)
		_turn(d,1)
		var opts := d.options(1)
		if id == "ex13":
			_check(opts[2].enabled and not opts[0].enabled and d.choose_ai() == 2,"支根锁颚可防御解封")
		else:
			_check(opts[0].enabled and not opts[2].enabled and not opts[3].enabled,"无星永夜限制防御和第四招")
		_check(not d.resolve_auto(1).is_empty() and not d._teams[1][0].has("seal"),"AI能解开并继续")
		d.start_beetle([_unit(id)])
		_turn(d,0,70)
		var e := _cast(d)
		_check(not d._boss.body.has("seal") and e.tactic == ("震退" if id == "ex13" else "灼伤"),"天牛免封招，转战术效果")
	var d := _pair("ex20")
	_turn(d,0,18)
	var e := _cast(d)
	_check(e.shift == -18 and e.bar_gain == 18,"磁舌不超过实际吸取")
	d = _pair("ex20","","oat","anchor")
	e = _cast(d)
	_check(e.shift == 0 and e.bar_gain == 0,"深海锚阻止吸条")
	d = _pair("ex31")
	d._teams[1][0].guard = true
	e = _cast(d)
	_check(e.tactic == "破绽" and d._tactics.effects[1]["破绽"] == 2,"山海倾覆破甲2次")
	d = _pair("ex26")
	_check(_cast(d).hits == 5,"千叶五斩")
	d.start_trainer([_unit("ex07",17,"",false)],[_unit("crag")])
	_turn(d)
	_cast(d)
	_turn(d,1)
	_check(d.resolve(1,0).damage == 0 and not d._teams[0][0].has("evade"),"单次闪避无需携带专属")
	_turn(d,1)
	_check(d.resolve(1,0).damage > 0,"闪避已消失")
	for route in ["switch","relay","signature"]:
		d.start_trainer([_unit("ex07"),_unit("oat")],[_unit("crag")])
		_turn(d)
		if route == "signature":
			d._battle.recover_ep(0,3)
			_check(d.resolve(0,3).get("signature",false),"弹尾越浪释放")
		else: _cast(d)
		_check(d._teams[0][0].get("evade",false),"弹潮飞鱼获得闪避 "+route)
		_turn(d)
		if route == "relay": d.resolve_special("relay",1)
		else: d.resolve(0,4,1)
		_check(d.snapshot().active[0] == 1 and d._teams[0][0].get("evade",false) == (route == "signature"),"离场只解除终极技的闪避 "+route)
	for id in ["ex03","ex05","ex18","ex25","ex28","ex37","ex41"]:
		d.start_trainer([_unit(id,17,"",false)],[_unit("oat")])
		_turn(d)
		if id == "ex05":
			_cast(d)
			_check(d.options(0)[0].element == "火","独立淬火")
			continue
		if id in ["ex18","ex37"]:
			d.resolve(0,2)
			if id == "ex37":
				_turn(d,1)
				d.resolve(1,0)
		else: d.resolve(0,0)
		_turn(d,0,80)
		var m := d.ultimate()
		var data := Ultimate.info(id)
		_check(m.power > data.power or m.get("knockback",0) == 55 or m.hits > data.get("hits",1),"不带专属也可积攒 "+id)
	return true


func _beetle() -> bool:
	var r := Runner.new()
	for hard in [false,true]:
		for weak in [false,true]:
			r.start_beetle([_unit("crag")],hard,weak)
			var s := r.snapshot()
			_check(s.boss and s.hard == hard and not s.reactor and not s.whale and s.beetle.weakened == weak,"天牛开场与削弱")
			_check(s.teams[1][0].id == "beetle" and s.teams[1][0].element == "雷" and s.teams[1][0].level == (20 if hard else 17),"天牛身份")
			_check(s.parts.map(func(p):return p.name) == ["本体","左触角","右触角"] and s.beetle.hint == s.beetle_hint,"部位和提示")
			_check((s.beetle.armor < s.beetle.max_armor) == weak and s.beetle.armor > 0,"开场削弱")
			var before := r.snapshot()
			s.beetle.clear()
			_check(r.snapshot() == before and not r.select_part(3) and r.select_part(1),"快照与非法选部位")
			r.start_reactor([_unit("crag")])
			_check(r.snapshot().beetle.is_empty() and r.snapshot().beetle_hint == "","切换原首领")
	var d := Duel.new()
	for part in [1,2]:
		d.start_beetle([_unit("crag")])
		_turn(d)
		var before := d.snapshot()
		var preview: Dictionary = d.options(0)[0]
		_check(preview.magnet_absorbed > 0 and before == d.snapshot(),"磁甲预览不扣量")
		var hit := d.resolve(0,0)
		var after := d.snapshot()
		_check(hit.magnet_absorbed == preview.magnet_absorbed and hit.damage == preview.damage and before.beetle.armor-after.beetle.armor == hit.magnet_absorbed,"吸附与扣血一致")
		_check(before.parts[0].hp-after.parts[0].hp == hit.damage and after.stats[0][0].damage == hit.damage,"护甲损耗不计伤害")
		for i in 2:
			_turn(d,1)
			_check(not d.resolve_auto(1).is_empty(),"预告起手")
		_check(d.snapshot().charging and d.snapshot().beetle_hint.contains("冲锋"),"冲锋有预警")
		_turn(d)
		d.select_part(part)
		d._boss.take_hit(d._boss.parts[part].hp-1)
		_check(not d.options(0)[0].has("magnet_absorbed"),"触角不被磁甲吸收")
		var e := d.resolve(0,0)
		_check(e.broken_part == part and e.interrupted and not e.ko and d.snapshot().staggered and not d.snapshot().charging,"任一触角打断")
		_check(not d.select_part(part) and d.snapshot().part == 0 and d.snapshot().horns == 1,"破坏后重选本体")
		_turn(d,1)
		_check(d.resolve_auto(1).name == "失衡空转" and not d.snapshot().staggered,"下一次弱击")
		d.select_part(3-part)
		d._boss.take_hit(9999)
		for i in 8:
			d._boss.finish_action()
			_check(not d._boss.charging,"断双角后不再冲锋")
	return true


func _stages() -> bool:
	var d := Duel.new()
	for hard in [true,false]:
		d.start_beetle([_unit("crag",20)],hard,true)
		var b: Beetle = d._boss
		var initial: int = b.body.speed
		b.armor = 1
		_turn(d)
		var e := _cast(d)
		_check(e.magnet_absorbed == 1 and d.snapshot().beetle.reversed and b.armor == 0 and b.body.speed > initial,"磁甲耗尽反转")
		var powered := Beetle.new(hard)
		powered.armor = 0
		powered.take_hit(1)
		_check(b.body.speed == powered.body.speed-1 and e.text.contains("断电"),"断电削弱反转加速")
		_check(b.body.speed == d._battle._speeds[1][0] and b.body.speed == b.body.stats[5],"反转速度同步时钟")
		var speed: int = b.body.speed
		b.take_hit(b.body.hp-roundi(b.body.max_hp*0.3)-1)
		_check(b.stage == 2,"高于30%未过载")
		_turn(d)
		var preview: Dictionary = d.options(0)[0]
		d.resolve(0,0)
		_check(d.snapshot().beetle.overload and b.stage == 3 and b.body.speed > speed and d.forecast(-1,false) == preview.forecast,"过载同步预估")
		_turn(d,1)
		var wind := d.resolve_auto(1)
		_check(b.charging and wind.name.contains("蓄轨"),"过载仍有蓄力")
		_turn(d,1)
		_check(d.resolve_auto(1).name == "磁轨冲锋" and not b.charging,"过载蓄力后释放")
		_turn(d)
		b.take_hit(b.body.hp-1)
		d.resolve(0,0)
		_check(d.snapshot().winner == 0 and not d.snapshot().charging and d.snapshot().beetle.hint == "","击倒天牛冻结")
		var direct := Beetle.new(hard)
		direct.take_hit(roundi(direct.body.max_hp*0.7))
		_check(direct.stage == 3 and direct.armor == 0,"直接跨越阈值，正好30%进入过载")
	return true

func _runner() -> bool:
	var r := Runner.new()
	for id in Habitats.IDS:
		var source := _unit(id)
		r.start_beetle([source])
		r.fill_ultimate()
		for i in 40:
			if r.phase == "choice": break
			r.advance(3)
		_check(r.phase == "choice" and r.ultimate().enabled,id+" 真实就绪")
		var before := r.snapshot()
		r.set_paused(true)
		_check(not r.submit_ultimate() and r.snapshot() == before,id+" 暂停保护")
		r.set_paused(false)
		_check(r.submit_ultimate() and r.before == before and r.event.family == id and r.phase == "action",id+" Runner演出")
		r.advance(1.664)
		_check(is_equal_approx(r.progress,0.64) and not r.submit_ultimate(),id+" 命中帧与防重复")
		r.advance(0.936)
		_check(r.phase != "action" and r.snapshot().charge[0] == 0,id+" 2.6 秒")
	r.start_beetle(_squad(0,17),false,true)
	r.enable_replacements(true)
	for i in 1500:
		if r.phase == "result": break
		if r.phase in ["choice","replace"]:
			if not r.submit_auto(): return false
		else: r.advance(4)
	_check(r.phase == "result" and r.snapshot().beetle_hint.is_empty(),"Runner 自动战至结算")
	return true


func _squad(first: int, level: int) -> Array:
	var party := []
	for i in 6:
		var id: String = Habitats.IDS[(first+i*9)%FAMILY_COUNT]
		var u := _unit(id,level,Gear.IDS[(first+i*5)%Gear.IDS.size()])
		if u.stats[1] < u.stats[3]: u.moves[0] = 4
		party.append(u)
	return party


## 到达行动条、双方真实 AI、生命上限、队伍原始位置、收支平衡与终局不可重入。
func _fight(d: Duel) -> int:
	var start := d.snapshot()
	var changes := [0,0]
	var tail := []
	for step in 360:
		if d._winner != -1: break
		var side := -1
		for i in 100:
			side = d.tick()
			if side >= 0: break
		if side < 0: return -1
		var e := d.resolve_auto(side)
		if e.is_empty() or e.side != side: return -1
		if step>=336:
			var state := d.snapshot()
			tail.append([state.turns,side,e.name,e.damage,e.get("heal",0),
				state.teams[0][state.active[0]].hp,state.teams[1][state.active[1]].hp,state.charge])
		if e.get("ultimate",false):
			if d._awakening.charge[side] != 0 or not Ultimate.DATA.has(e.family): return -1
			casts[side] += 1
			uses[e.family] = true
		if e.kind in ["switch","relay"]: changes[side] += 1
		if e.get("interrupted",false): interrupts += 1
		for x in d._awakening.charge:
			if x < 0 or x > 100: return -1
	var result := d.snapshot()
	if result.winner < 0 and errors < 3: printerr("未在 360 动内结束 [轮次,方,招,伤,回,左HP,右HP,觉醒] ",tail)
	if result.winner < 0 or d.tick() != -1 or not d.resolve_auto().is_empty(): return -1
	for side in 2:
		if changes[side] >= result.teams[side].size(): return -1
		for i in result.teams[side].size():
			var row: Dictionary = result.stats[side][i]
			var unit: Dictionary = result.teams[side][i]
			var old: Dictionary = start.teams[side][i]
			var parts := 0
			if side == 1 and result.boss:
				for j in range(1,result.parts.size()): parts += start.parts[j].hp-result.parts[j].hp
			if unit.id != old.id or unit.hp < 0 or unit.hp > unit.max_hp or unit.ep < 0 or unit.ep > 5: return -1
			var previous: Dictionary = start.stats[side][i]
			if unit.hp != old.hp+(row.healing-previous.healing)-(row.taken-previous.taken)+parts:
				printerr("FAIL 账本 ",unit.id," ",[old.hp,unit.hp,row,parts])
				return -1
	games += 1
	longest = maxi(longest,result.turns)
	return result.winner


func _auto() -> bool:
	var d := Duel.new()
	for id in Habitats.IDS:
		var lead := _unit(id,18)
		var ally := _unit("oat",18)
		lead.hp = roundi(lead.hp*0.6)
		ally.hp = roundi(ally.hp*0.55)
		d.start_trainer([_unit("crag",20)],[lead,ally])
		d.fill_ultimate(1)
		_turn(d,1,70)
		var e := d.resolve_auto(1)
		_check(e.get("family","") == id,"敌方能判断终极技价值 "+id)
		_check(_fight(d) >= 0,"充能战能收束 "+id)
	for i in 10:
		var party := _squad(i,17)
		var copy := party.duplicate(true)
		match i:
			0: d.start_boss(party,true)
			1: d.start_reactor(party,true,false)
			2: d.start_whale(party,["ram","focus","sparkle","nerve","gust"],2)
			3: d.start_vault(party,"boss",true)
			4: d.start_vault(party,"elite")
			5: d.start_dive(party,_squad(12,17),["pulse","stars","shell","tide","cell"],1)
			6: d.start_wild(party,"ex31",18)
			7: d.start_beetle(party)
			8: d.start_beetle(party,true)
			9: d.start_trainer(party,_squad(19,17))
		d.fill_ultimate()
		_check(_fight(d) >= 0 and party == copy,"跨入口实际对战 "+str(i))
	for id in Habitats.IDS:
		var u := _unit(id)
		u.moves.assign([1,2,6,8])
		d.start_trainer([u],[u])
		_check(_fight(d) >= 0,"镜像，仅防御免费 "+id)
	var fragile := _unit("spark")
	fragile.hp = 1
	d.start_beetle([fragile],true)
	_check(_fight(d) == 1 and d.snapshot().outcome == "lost","天牛落败正常收束")
	return true


func _mirrors() -> bool:
	var d := Duel.new()
	var failed := []
	var unfinished := []
	var added := 0
	for id in Habitats.IDS:
		var levels: Array = range(15,41) if id in ["sky13","bay09","ex29"] else [40]
		for level in levels:
			var unit := _unit(id,level)
			unit.stage = mini(Forms.count_for(id)-1,2 if level>=20 else 1)
			Growth.ensure(unit)
			unit.hp = unit.max_hp
			var sets := [[1,2,6,8]]
			if level>=25: sets.append([1,2,9,8])
			for moves in sets:
				unit.moves.assign(moves)
				if not Growth.valid_moves(unit,moves) or not d.start_trainer([unit],[unit]): return false
				var key := "%s/Lv.%d/招%d" % [id,level,moves[2]]
				var finished := _fight(d)>=0
				added+=1
				_check(finished,"自动对战镜像 "+key)
				if not finished and d._winner<0 and d.snapshot().turns==360:
					failed.append(key)
					# 继续观察只为区分慢局和疑似循环，不覆盖上面的 360 动失败。
					for j in 1080:
						if d._winner>=0: break
						var side := -1
						for tick in 100:
							side = d.tick()
							if side>=0: break
						if side<0 or d.resolve_auto(side).is_empty(): break
					if d._winner<0:
						_check(d.snapshot().turns==1440,"延长观察中途停止 "+key)
						if d.snapshot().turns==1440: unfinished.append(key)
	_check(added==360,"120 族两套满级配招及三族治疗跨级镜像")
	print("MIRROR games=",added," failed=",failed.size()," ",failed)
	print("MIRROR unfinished_1440=",unfinished.size()," ",unfinished)
	return true


func _league() -> bool:
	var d := Duel.new()
	var roster := []
	var wins := {}
	for id in Habitats.IDS:
		var u := _unit(id)
		if u.stats[1] < u.stats[3]: u.moves[0] = 4
		roster.append(u)
		wins[id] = 0
	for a in roster:
		for b in roster:
			if a.id == b.id: continue
			d.start_trainer([a],[b])
			var winner := _fight(d)
			_check(winner >= 0,"全族双向对测 "+a.id+" "+b.id)
			if winner >= 0: wins[a.id if winner == 0 else b.id] += 1
	print("LEAGUE wins out of ",(FAMILY_COUNT-1)*2,"=",wins)
	return true


func _audit() -> bool:
	var d := Duel.new()
	var rates := {}
	var total := 0
	# 固定10个不同对手，每对交换站位，按家族统计胜场。
	for i in FAMILY_COUNT:
		var id: String = Habitats.IDS[i]
		rates[id] = 0
		for gap in [1,5,9,14,18,23,28,33,38,49]:
			var other: String = Habitats.IDS[(i+gap)%FAMILY_COUNT]
			for side in 2:
				var a := _unit(id)
				var b := _unit(other)
				if a.stats[1] < a.stats[3]: a.moves[0] = 4
				if b.stats[1] < b.stats[3]: b.moves[0] = 4
				d.start_trainer([a if side == 0 else b],[b if side == 0 else a])
				var won := _fight(d)
				_check(won >= 0,"单挑 "+id+" "+other+" "+str(side))
				if won == side: rates[id] += 1
				total += d._turns
	print("DUELS avg=",snappedf(total/(FAMILY_COUNT*20.0),0.1)," wins out of 20=",rates)
	for i in FAMILY_COUNT:
		var a := _squad(i,17)
		var b := _squad((i+17)%FAMILY_COUNT,17)
		d.start_trainer(a,b)
		_check(_fight(d) >= 0,"六对六 "+str(i))
		d.start_dive(a,b,["shelter","nerve","focus","gust","edge"],1)
		_check(_fight(d) >= 0,"强化与装备 "+str(i))
	for level in [17,20]:
		for hard in [false,true]:
			for weak in [false,true]:
				var wins := 0
				var turns := 0
				var used := 0
				var broken := interrupts
				for i in FAMILY_COUNT:
					var party := _squad(i,level)
					d.start_beetle(party,hard,weak)
					var who := _fight(d)
					_check(who != -1,"天牛战截止 "+str([i,level,hard,weak]))
					wins += int(who == 0)
					turns += d._turns
					used += d._used.size()
				print("BEETLE lv=",level," hard=",hard," weak=",weak," win=",wins,"/",FAMILY_COUNT," mean=",snappedf(float(turns)/FAMILY_COUNT,0.1)," used=",snappedf(float(used)/FAMILY_COUNT,0.01)," interrupts=",interrupts-broken)
	return true
