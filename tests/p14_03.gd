extends SceneTree
## 雾礁岛战斗专项。仅使用本地内存队伍；物种全配对与组队压力测试见 p14_03_balance.gd。
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Gear = preload("res://core/gear.gd")
const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
const Reactor = preload("res://battle/reactor.gd")
const Forms = preload("res://core/forms.gd")
var checks := 0
var errors := 0


func _initialize() -> void:
	seed(140327)
	for test: Callable in [_medicine,_cleanse,_bells,_entry,_strikes,_surge,_pace,_antlers,_reactor,_journey]:
		if test.call() != true:
			printerr("未执行完毕 ",test.get_method())
			errors += 1
	print("P14_03 checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _check(ok: bool, note: String) -> void:
	checks += 1
	if ok: return
	if errors < 24: printerr("FAIL ",note)
	errors += 1


func _unit(id: String, speed := 0, gear := "", level := 15) -> Dictionary:
	var u := Species.make(id)
	u.iv = [1,1,1,1,1,1]
	u["trait"] = {"name":"坚韧"}
	u.level = level
	u.points = [0,0,0,0,0,speed]
	if gear != "": u.gear = gear
	Growth.ensure(u)
	u.hp = u.max_hp
	return u


func _ready(d: Duel) -> int:
	for i in 100:
		var side := d.tick()
		if side >= 0: return side
	return -1


func _turn(d: Duel, side := 0) -> void:
	for i in 24:
		var next := _ready(d)
		if next == side: return
		if next < 0: break
		var event := d.resolve(next,0 if next == 1 and d.snapshot().boss else 2)
		if event.is_empty(): break
	_check(false,"无法就绪 "+str(side))


func _choice(r: Runner) -> bool:
	for i in 48:
		if r.phase == "choice": return true
		if r.phase in ["replace","result"]: break
		r.advance(5)
	return false


func _gear(event: Dictionary, item: String) -> bool:
	for line in event.get("gear_lines",[]):
		if line.begins_with(Gear.name_of(item)): return true
	return false


func _blocked(d: Duel, bag: Dictionary, kind: String, slot: int) -> void:
	var state := d.snapshot()
	var backup := bag.duplicate(true)
	var preview := d.special(kind,slot)
	_check(not preview.enabled and not preview.reason.is_empty(),kind+" 不可用原因")
	_check(d.resolve_special(kind,slot).is_empty() and d.snapshot() == state and bag == backup,kind+" 无效不扣费")


func _medicine() -> bool:
	var party := [_unit("reed",15),_unit("crag"),_unit("ember"),_unit("tide"),_unit("ex44")]
	party[1].hp = 1
	party[2].hp -= 17
	party[3].hp = 0
	party[4].hp -= 40
	var original := party.duplicate(true)
	var d := Duel.new()
	var bag := {"tonic":2,"group":2,"cleanse":2}
	d.start_trainer(party,[_unit("crag")])
	d.bind_bag(bag)
	_blocked(d,bag,"group",0)
	_turn(d)
	_blocked(d,bag,"tonic",0)
	_blocked(d,bag,"tonic",3)
	_blocked(d,bag,"group",3)
	_blocked(d,bag,"group",-1)
	_blocked(d,bag,"cleanse",0)
	_blocked(d,bag,"cleanse",1)
	var state := d.snapshot()
	var m := d.special("group",0)
	var heals := [0,40,17,0,40]
	_check(m.heals == heals and m.heal == 0 and m.total_heal == 97 and m.cost == 0,"出战者满血仍可群疗后备")
	_check(d.special("group",1).heal == 40 and d.snapshot() == state and bag.group == 2,"切换预览不耗药")
	var e := d.resolve_special("group",0)
	var next := d.snapshot()
	_check(e.heals == heals and e.total_heal == 97 and e.kind == "item" and bag.group == 1,"群疗全队只扣一瓶")
	for i in party.size():
		_check(next.teams[0][i].hp == party[i].hp+heals[i] and next.stats[0][i].healing == heals[i],"槽位群疗 "+str(i))
	_check(next.turns == 1 and next.bars[0] == 50 and next.used == [0] and next.active[0] == 0,"不误记参战")
	_check(next.teams[0][0].ep == state.teams[0][0].ep and m.forecast == d.forecast(-1,false),"群疗时钟一致")
	_turn(d)
	_check(d.special("tonic",1).heal == 150,"高级回血预览")
	e = d.resolve_special("tonic",1)
	_check(e.heal == 150 and d.snapshot().teams[0][1].hp == 191 and bag.tonic == 1,"高级回血上限")
	_turn(d)
	var missing: int = party[1].max_hp-191
	_check(d.resolve_special("tonic",1).heal == missing and bag.tonic == 0,"高级回血剩余量")
	_turn(d)
	_blocked(d,bag,"group",0)
	_check(d.resolve_special("revive",3).is_empty() and party == original,"无库存和原队保护")
	return true


func _cleanse() -> bool:
	var d := Duel.new()
	for effect in ["","night","roots","bell"]:
		var bag := {"cleanse":1,"potion":1}
		d.start_trainer([_unit("oat",10),_unit("crag")],[_unit("ember")])
		d.bind_bag(bag)
		_turn(d)
		# 构造难以同时命中的复合状态，验证净化名单与正面效果互不干扰。
		var lead: Dictionary = d._teams[0][0]
		lead.hp -= 5
		if effect == "bell": lead.bell_bound = true
		elif effect != "": lead.seal = effect
		d._tactics.effects[0].merge({"灼伤":2,"破绽":1,"护盾":6,"蓄势":1})
		d._tactics.effects[1]["破绽"] = 1
		if effect != "": _blocked(d,bag,"potion",0)
		_blocked(d,bag,"cleanse",1)
		var m := d.special("cleanse",0)
		_check(m.enabled and m.cleared.size() == (2 if effect == "" else 3),"净化名单 "+effect)
		var event := d.resolve_special("cleanse",0)
		var s := d.snapshot()
		_check(event.cleared == m.cleared and bag.cleanse == 0 and s.bars[0] == 50 and s.turns == 1,"净化不免行动")
		_check(s.teams[0][0].status_labels == ["护盾6","蓄势1"] and s.teams[1][0].status_labels == ["破绽1"],"净化保留增益和对方状态")
		_check(s.stats[0][0].healing == 0 and not lead.has("bell_bound") and not lead.has("seal"),"净化不加血")
	return true


func _bells() -> bool:
	var d := Duel.new()
	var lead := _unit("reed",16)
	var bag := {"net":3,"lure":2,"potion":1}
	d.start_wild([lead],"crag",12)
	d.bind_bag(bag)
	_check(d.snapshot().bell == "" and d.chance() == 25 and d.snapshot().lure_ready,"野外默认无限潮铃")
	_check(d.set_bell("lure") and d.snapshot().chance == 55 and d.options(0)[5].chance == 55,"首次诱铃")
	_check(d.resolve(0,5).is_empty() and bag.lure == 2,"未就绪不扣铃")
	_turn(d)
	var foe: Dictionary = d._teams[1][0]
	foe.max_hp = 200
	for hp in [200,101,100,99,1]:
		foe.hp = hp
		var base := clampi(roundi(25+80*(1.0-hp/200.0)),25,95)
		for key in ["","lure","net"]:
			_check(d.set_bell(key),"切换铃 "+key)
			var bonus := 30 if key == "lure" else (20 if key == "net" and hp <= 100 else 0)
			var chance := mini(100,base+bonus)
			_check(d.snapshot().chance == chance and d.options(0)[5].chance == chance,"捕获概率 "+key+str(hp))
	_check(not d.set_bell("invalid") and d.snapshot().bell == "net","无效键不改变选择")
	var caught := d.resolve(0,5)
	_check(caught.caught and caught.bell == "net" and caught.chance == 100 and bag.net == 2 and d.snapshot().outcome == "caught","网铃必中只扣一枚")
	_check(not d.set_bell("lure") and d.resolve(0,5).is_empty() and bag.net == 2,"已结算冻结")
	d.start_wild([_unit("crag")],"spark",10)
	d.bind_bag(bag)
	_check(d.snapshot().bell == "" and d.set_bell("lure"),"换场重置")
	_turn(d)
	_check(d.snapshot().turns > 0 and d.chance() == 55,"敌方先手不浪费诱铃")
	d.resolve(0,2)
	_check(d.chance() == 25 and not d.snapshot().lure_ready and bag.lure == 2,"先防御失去诱铃加成")
	d.start_wild([lead],"crag",10)
	d.bind_bag(bag)
	_turn(d)
	d.set_bell("lure")
	for n in 32:
		d.rng.seed = n
		var roll := d.rng.randi_range(1,100)
		d.rng.seed = n
		if roll > 55: break
	bag.lure = 1
	var fail := d.resolve(0,5)
	_check(not fail.caught and fail.bell == "lure" and bag.lure == 0 and d.snapshot().bell == "","未捕获也扣，缺货退普通")
	_check(not d.set_bell("lure") and d.snapshot().chance == 25,"缺货不能选")
	_turn(d)
	_check(d.set_bell("net"),"网铃有库存")
	bag.net = 0
	_check(d.resolve(0,5).bell == "" and bag.net == 0,"提交前库存变化安全回退")
	var r := Runner.new()
	lead.hp -= 10
	r.start_wild([lead],"crag",10)
	bag.lure = 2
	r.bind_bag(bag)
	_check(_choice(r) and r.set_bell("lure") and r.submit_special("potion",0),"选铃后使用药品")
	_check(not r.set_bell("") and r.snapshot().chance == 25 and bag.lure == 2,"用药也消耗首动机会")
	r.start_trainer([lead],[_unit("ember")])
	r.bind_bag(bag)
	_check(not r.set_bell("lure") and r.options().size() == 5 and r.snapshot().bell == "","训练师禁捕")
	return true


func _entry() -> bool:
	var source := _unit("reed",16,"coil")
	var boots := _unit("tide",7,"boots")
	var foe := _unit("crag")
	var d := Duel.new()
	d.start_trainer([source,boots],[foe])
	_turn(d)
	var m := d.special("relay",1)
	_check(m.ep_gain == 1 and m.bar == 85 and m == d.special("relay",1),"线圈磁靴乘风叠加")
	var e := d.resolve_special("relay",1)
	_check(_gear(e,"coil") and _gear(e,"boots") and e.ep_gain == 1 and e.bar_gain == 15,"双方装备事件")
	_check(d.snapshot().teams[0][1].ep == 3 and d.snapshot().bars[0] == 85 and d.forecast(-1,false) == m.forecast,"接力顺序与结算")
	_turn(d)
	d.resolve(0,4,0)
	_turn(d)
	_check(not d.options(0,1)[4].has("bar_gain") and not d.special("relay",1).enabled,"装备与接力均不重复")
	d.resolve(0,4,1)
	_check(d.snapshot().bars[0] == 50,"第二次换入回半条")
	d.start_trainer([source,boots],[foe])
	_turn(d)
	var order := d.forecast(1)
	_check(_gear(d.options(0,1)[4],"boots"),"普通换人预览")
	e = d.resolve(0,4,1)
	_check(_gear(e,"boots") and not _gear(e,"coil") and d.snapshot().bars[0] == 65,"普通换人仅触发靴子")
	_check(order == d.forecast(-1,false),"磁靴普通换人预测")
	_turn(d)
	d.resolve(0,4,0)
	_turn(d)
	e = d.resolve_special("relay",1)
	_check(_gear(e,"coil") and not _gear(e,"boots") and e.bar == 70,"普通换人不耗线圈")
	source.hp = 1
	d.start_trainer([source,boots],[_unit("spark",20)])
	_turn(d,1)
	e = d.resolve(1,0)
	_check(e.ko and e.replaced and d.snapshot().bars[0] == 0,"强制替补不触发靴子")
	source = _unit("tide",15,"coil")
	d.start_trainer([source,_unit("crag",0,"conch")],[foe])
	_turn(d)
	e = d.resolve_special("relay",1)
	_check(_gear(e,"coil") and _gear(e,"conch") and e.ep_gain == 3 and d.snapshot().teams[0][1].ep == 5,"潮能、线圈、贝壳回能封顶")
	return true


func _damage(a: Dictionary, b: Dictionary, index: int) -> int:
	var d := Duel.new()
	d.start_trainer([a],[b])
	_turn(d)
	return d.options(0)[index].damage


func _strikes() -> bool:
	var d := Duel.new()
	var foe := _unit("oat")
	var user := _unit("ember",8)
	var strong := _damage(user,foe,1)
	foe.gear = "shade"
	d.start_trainer([user],[foe])
	_turn(d)
	_check(not _gear(d.options(0)[0],"shade"),"普通攻击不触发灯罩")
	d.resolve(0,0)
	_turn(d)
	var m: Dictionary = d.options(0)[1]
	_check(m == d.options(0)[1] and m.damage == roundi(strong*0.7) and _gear(m,"shade"),"克制减伤预览")
	var e := d.resolve(0,1)
	_check(e.damage == m.damage and _gear(e,"shade"),"灯罩首次减伤")
	_turn(d)
	_check(not _gear(d.options(0)[1],"shade"),"灯罩限一次")
	for faster in [-1,0,1]:
		user = _unit("spark",3)
		foe = _unit("spark",3+faster)
		var base := _damage(user,foe,0)
		user.gear = "axle"
		d.start_trainer([user],[foe])
		_turn(d)
		m = d.options(0)[0]
		e = d.resolve(0,0)
		_check(_gear(e,"axle") == (faster > 0),"轴承严格比速 "+str(faster))
		_check(e.damage == m.damage and e.damage == (roundi(base*1.12) if faster > 0 else base),"轴承伤害")
	for discount in [false,true]:
		user = _unit("tide",3,"valve")
		if discount: user["trait"] = {"name":"省力"}
		else: user.moves[3] = 6
		d.start_trainer([user],[_unit("crag")])
		_turn(d)
		_check(not _gear(d.options(0)[1],"valve") and d.options(0)[3].cost == 3,"只认实付 3 EP")
		var ep: int = d.snapshot().teams[0][0].ep
		m = d.options(0)[3]
		e = d.resolve(0,3)
		_check(e.ep_gain == 1 and m.ep_gain == 1 and _gear(e,"valve") and d.snapshot().teams[0][0].ep == ep-2,"调压阀首用返还")
		_turn(d)
		_check(not _gear(d.options(0)[3],"valve"),"阀不重复")
	user = _unit("ray",0,"valve")
	user.moves[3] = 8
	d.start_trainer([user],[_unit("crag")])
	_turn(d)
	_check(d.options(0)[3].cost == 1 and not _gear(d.options(0)[3],"valve"),"动态减费后的 1 EP 不返还")
	return true


func _surge() -> bool:
	var d := Duel.new()
	for missing in [0,10,90]:
		var user := _unit("ember",16,"surge")
		user.hp -= missing
		var foe := _unit("crag")
		foe.hp = 1
		d.start_trainer([user],[foe,foe.duplicate(true)])
		_turn(d)
		var recovery := mini(missing,roundi(user.max_hp*0.2))
		var m: Dictionary = d.options(0)[0]
		var event := d.resolve(0,0)
		_check(event.ko and _gear(event,"surge") and event.gear_heal == recovery and m.gear_heal == recovery,"首次击倒实际回血")
		_check(d.snapshot().teams[0][0].hp == user.hp+recovery and d.snapshot().stats[0][0].healing == recovery,"电容统计")
		_turn(d)
		_check(not _gear(d.resolve(0,0),"surge"),"满血也计首次")
	var lead := _unit("crag",14,"surge")
	lead.hp -= 60
	d.start_reactor([lead])
	d.select_part(1)
	d._boss.take_hit(d._boss.parts[1].hp-1)
	_turn(d)
	var e := d.resolve(0,0)
	_check(e.broken_part == 1 and not e.ko and not _gear(e,"surge"),"断角不算击倒")
	d._boss.take_hit(d._boss.body.hp-1)
	_turn(d)
	e = d.resolve(0,0)
	_check(e.ko and _gear(e,"surge"),"本体击倒触发电容")
	return true


func _pace() -> bool:
	var r := Runner.new()
	var party := [_unit("spark",18)]
	r.start_trainer(party,[_unit("crag")])
	_check(_choice(r) and r.submit(0) and not r.event.repeat,"第一次播放")
	r.advance(0.50)
	_check(r.phase == "action" and r.progress < 1.0 and r.progress > 0.62,"首招提速")
	r.advance(2)
	_check(_choice(r) and r.submit(0) and r.event.repeat,"第二次压缩")
	r.set_paused(true)
	r.advance(5)
	_check(r.progress == 0.0,"暂停不前进")
	r.set_paused(false)
	r.advance(0.50)
	_check(r.phase != "action","重复招更快结束")
	r.start_trainer(party,[_unit("crag")])
	_check(_choice(r) and r.submit(0) and not r.event.repeat,"新战重置")
	r.start_trainer([_unit("crag")],party)
	r.advance(0.16)
	_check(r.phase == "thinking","野外时钟提速")
	r.advance(0.23)
	_check(r.phase == "action" and r.event.side == 1,"缩短 AI 等待")
	return true


func _antlers() -> bool:
	for hard in [false,true]:
		for grounded in [false,true]:
			for part in [1,2]:
				var boss := Reactor.new(hard,grounded)
				_check(boss.body.id == "reactor" and boss.body.name == "轰雷巨鹿" and boss.body.element == "雷","首领名称属性")
				_check(boss.body.level == (20 if hard else 15) and boss.horns() == 2,"难度等级与双角")
				_check(not boss.select_part(-1) and not boss.select_part(3),"部位范围")
				var initial_armor: int = boss.body.stats[2]
				var initial_power: int = boss.move().power
				var sequence := []
				for i in 5:
					var m := boss.move()
					_check(m == boss.move(),"预告不推进")
					sequence.append(m.name)
					if boss.charging: break
					boss.finish_action()
				_check(sequence.size() == (4 if grounded else 3) and sequence[-2] == "双角引雷" and sequence[-1] == "双角过载","接地延后引雷")
				_check(boss.hint().contains("过载") and boss.move().power == (77 if grounded else 110),"双角预警与接地威力")
				boss.select_part(part)
				var hp: int = boss.body.hp
				boss.take_hit(boss.parts[part].hp-1)
				_check(boss.charging and boss.parts[part].hp == 1,"未断角仍蓄力")
				var message := boss.take_hit(1)
				_check(message.contains("中断") and boss.part == 0 and not boss.select_part(part) and boss.body.hp == hp,"断角不伤本体，自动切回")
				_check(boss.staggered and not boss.charging and boss.move().name == "失衡踏步" and boss.move().power == 12,"断角失衡")
				_check((boss.body.stats[2] < initial_armor) == (part == 1),"左角护体")
				boss.finish_action()
				_check(not boss.staggered and boss.horns() == 1,"失衡一动")
				for i in 4:
					_check(not boss.charging,"一阶段独角不蓄力")
					boss.finish_action()
				var base_power := 36 if boss.move().physical else 39
				_check(boss.move().power-base_power == (0 if part == 2 else initial_power-36),"右角增伤")
				boss.take_hit(hp/2)
				_check(boss.stage == 2,"半血转阶段")
				if hard:
					_check(boss.move().name == "独角引雷","困难独角引雷")
					boss.finish_action()
					_check(boss.charging and boss.move().name == "独角落雷","困难独角落雷")
				else:
					for i in 4:
						boss.finish_action()
						_check(not boss.charging,"普通断一角不再过载")
				boss.select_part(3-part)
				boss.take_hit(9999)
				_check(boss.horns() == 0 and not boss.charging and boss.staggered == hard,"两角全断")
				for i in 6:
					boss.finish_action()
					_check(not boss.charging,"失去双角后不再引雷")
				boss.take_hit(9999)
				_check(boss.body.hp == 0 and boss.parts[0].hp == 0,"本体击倒")
	return true


func _reactor() -> bool:
	var party := [_unit("crag",17),_unit("oat",9)]
	for hard in [false,true]:
		for grounded in [false,true]:
			var r := Runner.new()
			r.start_reactor(party,hard,grounded)
			r.bind_bag({"tonic":1,"net":2})
			var state := r.snapshot()
			_check(state.boss and state.reactor and state.grounded == grounded and state.hard == hard and not state.wild,"Runner 首领协议")
			_check(state.parts[0].name == "本体" and state.parts[1].name == "左角" and state.parts[2].name == "右角","QWE 顺序")
			_check(state.horns == 2 and not state.staggered and not state.reactor_hint.is_empty(),"状态提示")
			_check(_choice(r) and r.options().size() == 5 and not r.set_bell("net") and not r.submit(5),"首领不能捕获")
			var body_damage: int = r.options()[1].damage
			_check(r.select_part(1) and r.options()[1].damage > body_damage and r.select_part(2),"角部不继承护体")
			var estimate: int = r.options()[1].damage
			_check(r.submit(1) and r.event.part == 2 and r.event.damage == estimate,"部位预告命中")
			_check(r.snapshot().parts[2].hp == state.parts[2].hp-estimate and r.snapshot().parts[0].hp == state.parts[0].hp,"只扣右角")
			r.start_boss(party,hard)
			_check(not r.snapshot().reactor and not r.snapshot().grounded and r.snapshot().teams[1][0].id == "beacon","旧首领隔离")
			var d := Duel.new()
			d.start_reactor(party,hard,grounded)
			# 通过真实敌方行动蓄力。将左角预先打到残血，以验证同一行动预览、事件和剩余时钟。
			for i in 4:
				_turn(d,1)
				_check(d.choose_ai() == 0,"首领可行动")
				var e := d.resolve(1,0)
				if d.snapshot().charging:
					_check(e.name == "双角引雷" and e.text.contains("过载"),"敌方引雷战报")
					break
			_check(d.snapshot().charging and d.snapshot().reactor_hint.contains("打断"),"提示可打断")
			_turn(d)
			d.select_part(1)
			d._boss.take_hit(d._boss.parts[1].hp-1)
			var cut := d.resolve(0,0)
			_check(cut.interrupted and cut.part == 1 and cut.broken_part == 1 and not cut.ko,"断角事件")
			_check(not d.snapshot().charging and d.snapshot().staggered and d.snapshot().horns == 1,"状态立即解除")
			_turn(d,1)
			_check(d.resolve(1,0).name == "失衡踏步" and not d.snapshot().staggered,"下一击失衡")
	return true


func _team(hard: bool) -> Array:
	var team := []
	var ids := ["crag","ex50","ex23","ex18","ex01","ex11"]
	var gear := ["ring","shade","valve","boots","coil","pin"]
	for i in ids.size():
		var u := _unit(ids[i],0,gear[i],20 if hard else 15)
		u.stage = Forms.count_for(u.id)-1
		Growth.ensure(u)
		Growth.auto_spend(u)
		u.hp = u.max_hp
		u.moves.assign([0,1,2,8])
		team.append(u)
	return team


func _journey() -> bool:
	for hard in [false,true]:
		for grounded in [false,true]:
			var d := Duel.new()
			var party := _team(hard)
			var original := party.duplicate(true)
			d.start_reactor(party,hard,grounded)
			var hits := 0
			for step in 200:
				var s := d.snapshot()
				if s.winner >= 0: break
				var side := _ready(d)
				if side < 0: break
				var index := 0
				if side == 0:
					d.select_part(1 if s.parts[1].hp else (2 if s.parts[2].hp else 0))
					var moves := d.options(0)
					for j in [1,3]:
						if moves[j].enabled and moves[j].damage > moves[index].damage: index = j
				else: index = d.choose_ai()
				var m: Dictionary = d.options(side)[index]
				var e := d.resolve(side,index)
				_check(e.damage == m.damage and not e.text.is_empty(),"全程伤害一致")
				if e.has("broken_part"): hits += 1
			var end := d.snapshot()
			_check(hits == 2 and end.winner == 0 and end.outcome == "won" and end.horns == 0,"拆双角胜利 "+str(hard)+str(grounded))
			_check(not end.charging and end.reactor_hint.is_empty() and party == original,"结算不污染原队")
			print("STAG hard=",hard," grounded=",grounded," turns=",end.turns," used=",end.used.size()," outcome=",end.outcome)
			var lone := _unit("tide")
			lone.hp = 1
			d.start_reactor([lone],hard,grounded)
			_turn(d,1)
			d.resolve(1,0)
			_check(d.snapshot().outcome == "lost" and not d.select_part(1),"失败冻结")
	return true
