extends SceneTree
## 不读档，不使用场景或界面。逐族实战验证接力，并用随后四次真实行动核对预告。
const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
const Relay = preload("res://battle/relay.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Showcase = preload("res://battle/showcase.gd")

var checks := 0
var errors := 0


func _initialize() -> void:
	seed(130326)
	for test: Callable in [_pools, _transfer, _gear, _switching, _items, _modes, _replacement, _controls, _ai]:
		if test.call() != true:
			printerr("未执行完毕 ", test.get_method())
			errors += 1
	print("P13_03 checks=", checks, " errors=", errors)
	quit(1 if errors else 0)


func _check(ok: bool, why: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors <= 24: printerr("FAIL ", why)


func _unit(id: String, speed := 0, relay := "") -> Dictionary:
	var u := Species.make(id)
	u.level = 10
	u.iv = [1,1,1,1,1,1]
	u["trait"] = {"name":"坚韧"}
	u.points = [0,0,0,0,0,speed]
	Growth.ensure(u)
	if relay != "": u.relay = relay
	u.hp = u.max_hp
	return u


func _ready(d: Duel) -> int:
	for i in 100:
		var side := d.tick()
		if side >= 0: return side
	return -1


func _turn(d: Duel, side: int) -> void:
	for i in 30:
		var next := _ready(d)
		if side == next: return
		if next == -1 or d.resolve(next,2).is_empty(): break
	_check(false,"等不到行动方 %d" % side)


func _order(d: Duel, preview: Dictionary) -> void:
	var actual := []
	for i in 4:
		var side := _ready(d)
		actual.append(side)
		_check(not d.resolve(side,2).is_empty(),"按原速度防御")
	_check(actual == preview.forecast,"预告顺序 " + preview.name)


func _choice(r: Runner) -> bool:
	for i in 60:
		if r.phase == "choice": return true
		if r.phase in ["result","replace"]: return false
		r.advance(5)
	return false


func _blocked(r: Runner, bag: Dictionary, kind: String, slot: int) -> void:
	var state := r.snapshot()
	var inventory := bag.duplicate(true)
	var phase := r.phase
	var preview := r.special(kind,slot)
	_check(not preview.enabled and not preview.reason.is_empty(),"不可用时有原因 " + kind)
	_check(not r.submit_special(kind,slot),"无效操作被拒 " + kind)
	_check(r.phase == phase and r.snapshot() == state and bag == inventory,"无扣费、无行动 " + kind)


func _event(event: Dictionary, move: Dictionary, side := 0) -> void:
	_check(event.kind == move.kind and event.name == move.name and event.side == side,"事件名称与阵营")
	_check(event.slot == move.slot and event.heal == move.heal and event.ep_gain == move.ep_gain,"事件目标与实效")
	_check(not event.ko and not event.replaced and event.damage == 0 and event.multiplier == 1.0,"非攻击事件")
	_check(not event.text.is_empty() and not event.element.is_empty(),"事件文案和属性")


func _pools() -> bool:
	var names := {}
	_check(Species.WILD.size() == 120 and Relay.POOLS.size() == 120,"120 族")
	_check(Relay.pool("?").is_empty() and Relay.selected({}) == "" and Relay.info("?").cost == 0,"无效接力")
	for id: String in Species.WILD:
		var pool := Relay.pool(id)
		_check(pool.size() >= 2 and pool.size() <= 4,id+" 接力范围")
		_check(Relay.selected({"id":id}) == pool[0] and Relay.selected({"id":id,"relay":"?"}) == pool[0],id+" 默认")
		_check(Relay.selected({"id":id,"relay":0}) == pool[0],id+" 非字符串回退")
		for key: String in pool:
			var info := Relay.info(key)
			_check(pool.count(key) == 1 and info.cost == 2 and not info.desc.is_empty(),id+" "+key)
			_check(not info.name.is_empty() and names.get(info.name,key) == key,"接力名称唯一")
			names[info.name] = key
			_one_relay(id,key)
		pool.clear()
		_check(not Relay.pool(id).is_empty(),"不外泄池引用")
	_check(names.size() == 15 and Relay.DATA.size() == 15,"全部 15 种接力均有使用者")
	return true


func _one_relay(id: String, key: String) -> void:
	var lead := _unit(id,13,key)
	var bench := _unit("tide")
	lead.hp -= 30
	bench.hp -= 45
	var d := Duel.new()
	var party := [lead,bench]
	var backup := party.duplicate(true)
	_check(d.start_trainer(party,[_unit("crag")]) and _ready(d) == 0,id+" 先手")
	var before := d.snapshot()
	var random_state := d.rng.state
	var move := d.special("relay",1)
	_check(move.enabled and move.cost == 2 and move.relay == key and move.name == Relay.info(key).name,id+" 已装备 "+key)
	_check(move == d.special("relay",1) and d.snapshot() == before and d.rng.state == random_state,"重复预览")
	var event := d.resolve_special("relay",1)
	_event(event,move)
	var after := d.snapshot()
	var old: Dictionary = after.teams[0][0]
	var now: Dictionary = after.teams[0][1]
	var bar: int = {"gust":70,"focus":60,"undertow":58}.get(key,50)
	var ep: int = {"flow":2,"charge":1}.get(key,0)
	var heal: int = {"mend":35,"watch":15,"roots":20}.get(key,0)
	var own := 20 if key == "roots" else 0
	_check(after.active[0] == 1 and after.turns == 1 and after.used == [0,1],"消耗行动且登记参战")
	_check(after.relay_used == [[true,false],[false]] and party == backup,"仅原槽用掉次数")
	_check(old.ep == before.teams[0][0].ep-2 and now.ep == 2+ep and move.ep_gain == ep,"接力 EP "+key)
	_check(after.bars[0] == bar and move.bar == bar and after.bars[1] == before.bars[1]-(18 if key == "undertow" else 0),"行动条 "+key)
	_check(old.hp == lead.hp+own and now.hp == bench.hp+heal and event.heal == heal and event.self_heal == own,"接力回复 "+key)
	_check(after.stats[0][0].healing == own and after.stats[0][1].healing == heal,"治疗计入受益者")
	var label: String = {"shield":"护盾18","pass":"护盾6","cover":"防御1","charge":"蓄势1",
			"focus":"凝神1","strike":"反击1","armor":"坚甲2","watch":"警戒1"}.get(key,"")
	_check(now.status_labels == ([] if label == "" else [label]),"接手状态 "+key)
	var debuff: String = {"expose":"破绽2","embers":"灼伤2"}.get(key,"")
	_check(after.teams[1][0].status_labels == ([] if debuff == "" else [debuff]),"对手状态 "+key)
	_order(d,move)


func _transfer() -> bool:
	var d := Duel.new()
	d.start_trainer([_unit("oat",0,"pass"),_unit("tide")],[_unit("ember")])
	_turn(d,1)
	d.resolve(1,1)
	_turn(d,0)
	d.resolve(0,1)
	_turn(d,0)
	d.resolve(0,2)
	_turn(d,0)
	var source: Dictionary = d.snapshot().teams[0][0]
	_check(source.guard and "护盾10" in source.status_labels and "灼伤1" in source.status_labels,"攻击已消耗一次灼伤，同心接棒准备")
	var move := d.special("relay",1)
	_check(move.guard and move.buffs == {"护盾":10},"仅接防御与正面战术")
	d.resolve_special("relay",1)
	var team: Array = d.snapshot().teams[0]
	_check(team[1].status_labels == ["防御1","护盾10"] and not team[0].guard,"不继承灼伤")
	_turn(d,1)
	var predicted: Dictionary = d.options(1)[0]
	var hit := d.resolve(1,0)
	_check(hit.damage == predicted.damage and "防御1" not in d.snapshot().teams[0][1].status_labels,"防御实际消耗")
	d.start_trainer([_unit("oat",18),_unit("oat",15)],[_unit("crag")])
	_turn(d,0)
	d.resolve_special("relay",1)
	_turn(d,0)
	_check(d.options(0)[1].description.contains("保留较高盾值"),"较弱护盾预览")
	d.resolve(0,1)
	_check("护盾18" in d.snapshot().teams[0][1].status_labels,"普通护盾不削弱接力护盾")
	# 双方同速并同时满条。快照最多显示 100，压条与顺序仍以时钟的实际进度计算。
	d.start_trainer([_unit("ray",13),_unit("tide")],[_unit("ray",13)])
	_turn(d,0)
	_check(d.snapshot().bars == [100,100],"同时就绪")
	move = d.special("relay",1)
	d.resolve_special("relay",1)
	_order(d,move)
	return true


func _gear() -> bool:
	var d := Duel.new()
	var foe := _unit("crag")
	foe.gear = "pearl"
	d.start_trainer([_unit("ember",13),_unit("ember",13)],[foe])
	_turn(d,0)
	var move := d.special("relay",1)
	_check(move.prevented == "pearl" and move.debuff == "" and move == d.special("relay",1),"防异常预判不耗次数")
	var event := d.resolve_special("relay",1)
	_check(event.has("gear_lines") and d.snapshot().teams[1][0].status_labels.is_empty(),"珍珠净化")
	_turn(d,0)
	d.resolve_special("relay",0)
	_check("灼伤2" in d.snapshot().teams[1][0].status_labels,"珍珠每场只用一次")
	foe.gear = "anchor"
	d.start_trainer([_unit("ray",13),_unit("tide")],[foe])
	_turn(d,0)
	var bar: int = d.snapshot().bars[1]
	move = d.special("relay",1)
	d.resolve_special("relay",1)
	_check(move.prevented == "anchor" and d.snapshot().bars == [58,bar],"锚只免退条")
	_order(d,move)
	var receiver := _unit("oat",13)
	receiver.gear = "conch"
	d.start_trainer([_unit("tide",13),receiver],[foe])
	_turn(d,0)
	move = d.special("relay",1)
	event = d.resolve_special("relay",1)
	_check(move.ep_gain == 3 and event.has("gear_lines") and d.snapshot().teams[0][1].ep == 5,"贝壳和接力回能")
	_turn(d,0)
	d.resolve_special("relay",0)
	_turn(d,0)
	_check(not d.options(0,1)[4].has("gear_lines"),"贝壳不重复触发")
	return true


func _switching() -> bool:
	var r := Runner.new()
	var party := [_unit("reed",16),_unit("reed",16)]
	r.start_trainer(party,[_unit("crag")])
	var bag := {"potion":2,"revive":1}
	r.bind_bag(bag)
	_check(_choice(r),"同族开场")
	_blocked(r,bag,"relay",0)
	for slot in [1,0]:
		var move := r.special("relay",slot)
		var state := r.snapshot()
		_check(move.enabled and r.submit_special("relay",slot) and r.phase == "action","同族分别接力")
		_event(r.event,move)
		_check(r.before == state and r.forecast() == move.forecast and r.snapshot().bars[0] == 70,"衔接动画和预测")
		_blocked(r,bag,"relay",1-slot)
		_check(_choice(r),"接手者能行动")
	_check(r.snapshot().relay_used[0] == [true,true] and r.snapshot().used == [0,1],"逐槽计次")
	_blocked(r,bag,"relay",1)
	var ep := [r.snapshot().teams[0][0].ep,r.snapshot().teams[0][1].ep]
	_check(r.submit(4,1) and r.event.kind == "switch","接力用完仍可普通换人")
	var next := r.snapshot()
	_check(next.bars[0] == 50 and [next.teams[0][0].ep,next.teams[0][1].ep] == ep,"普通换人各自留能")
	_check(bag == {"potion":2,"revive":1},"换人不扣物品")
	r.start_trainer(party,[_unit("crag")])
	_check(_choice(r) and r.snapshot().relay_used[0] == [false,false] and r.special("relay",1).enabled,"重开清空接力记录")
	r.start_trainer([_unit("spark",20),_unit("tide")],[_unit("crag")])
	_check(_choice(r) and r.submit(1) and _choice(r),"快速出手消耗 EP")
	_check(r.snapshot().teams[0][0].ep < 2 and r.special("relay",1).reason.contains("EP"),"不足两点禁用")
	_blocked(r,bag,"relay",1)
	_check(r.submit(4,1),"低 EP 仍可普通换人")
	return true


func _items() -> bool:
	var r := Runner.new()
	var party := [_unit("spark",20),_unit("tide"),_unit("ember"),_unit("oat")]
	party[0].hp -= 70
	party[1].hp -= 11
	party[2].hp = 0
	var original := party.duplicate(true)
	var bag := {"potion":2,"revive":1,"other":1}
	r.start_trainer(party,[_unit("crag")])
	r.bind_bag(bag)
	_blocked(r,bag,"potion",0)
	_check(_choice(r),"用药准备")
	for kind: String in ["potion","revive","relay"]:
		for slot in [-1,4]:
			_blocked(r,bag,kind,slot)
	_blocked(r,bag,"other",0)
	_blocked(r,bag,"potion",2)
	_blocked(r,bag,"potion",3)
	_blocked(r,bag,"revive",0)
	_blocked(r,bag,"revive",1)
	_blocked(r,bag,"relay",2)
	r.set_paused(true)
	_blocked(r,bag,"potion",0)
	_blocked(r,bag,"relay",1)
	r.set_paused(false)
	var saved := r.snapshot()
	_check(r.special("potion",0).enabled and r.special("revive",2).enabled,"同时有有效目标")
	_check(bag.potion == 2 and bag.revive == 1 and saved == r.snapshot(),"仅预览后取消不耗资源")
	bag.potion = 0
	_blocked(r,bag,"potion",0)
	bag.potion = 2
	for slot in [1,2,0]:
		var kind := "revive" if slot == 2 else "potion"
		var before := r.snapshot()
		var hp: int = before.teams[0][slot].hp
		var maximum: int = before.teams[0][slot].max_hp
		var amount := ceili(maximum * 0.5) if slot == 2 else mini(50,maximum-hp)
		var count: int = bag[kind]
		var move := r.special(kind,slot)
		_check(move.enabled and move.cost == 0 and move.heal == amount and move.bar == 50,"药品预览 "+kind)
		_check(r.submit_special(kind,slot) and r.phase == "action","使用道具")
		var state := r.snapshot()
		_event(r.event,move)
		_check(r.event.kind == "item" and r.event.item == kind and r.before == before,"用药事件")
		_check(bag[kind] == count-1 and state.turns == before.turns+1,"只消耗一件一次行动")
		_check(state.used == [0] and state.active[0] == 0 and state.bars[0] == 50,"留场与参战统计")
		_check(state.teams[0][slot].hp == hp+amount and state.stats[0][slot].healing == amount,"按实际目标统计回复")
		_check(state.teams[0][0].ep == before.teams[0][0].ep and r.forecast() == move.forecast,"药品不耗 EP，预测一致")
		if slot == 2:
			_check(maximum % 2 == 1 and amount*2 == maximum+1,"奇数半血向上取整")
		_blocked(r,bag,"potion",0)
		_check(_choice(r),"用药后继续")
	_check(bag == {"potion":0,"revive":0,"other":1} and party == original,"真实库存按引用扣，战斗不改原队")
	_blocked(r,bag,"potion",0)
	_check(r.submit(4,2) and r.snapshot().used == [0,2],"复活上场才算参战")
	bag.potion = 2
	r.start_trainer(party,[_unit("crag")])
	_check(_choice(r),"重开清空库存引用")
	_blocked(r,bag,"potion",0)
	var copy := bag.duplicate(true)
	r.bind_bag(copy)
	_check(r.submit_special("potion",0) and copy.potion == 1 and bag.potion == 2,"自由赛副本隔离")
	var d := Duel.new()
	d.start_trainer(party,[_unit("crag")])
	_turn(d,0)
	d.bind_bag(bag)
	var self_heal := d.special("potion",0)
	_check(self_heal.heal == 50 and d.resolve_special("potion",0).heal == 50,"场上用药达上限")
	_order(d,self_heal)
	return true


func _modes() -> bool:
	var r := Runner.new()
	var bag := {"potion":20,"revive":20}
	var party := [_unit("tide",20),_unit("crag"),_unit("spark")]
	party[1].hp -= 51
	party[2].hp = 0
	for mode in ["practice","trial","wild","trainer","boss","elite","vault"]:
		match mode:
			"practice": r.reset()
			"trial": r.start_trial(Showcase.sample(17))
			"wild": r.start_wild(party,"crag",10)
			"trainer": r.start_trainer(party,[_unit("crag")])
			"boss": r.start_boss(party,true)
			"elite": r.start_vault(party,"elite")
			"vault": r.start_vault(party,"boss",true)
		r.bind_bag(bag)
		_check(_choice(r),mode+" 等待选择")
		if mode in ["practice","trial"]:
			_check(not r.snapshot().specials,mode+" 隐藏额外操作")
			for kind: String in ["relay","potion","revive"]: _blocked(r,bag,kind,1)
			continue
		var choices := r.options()
		_check(r.snapshot().specials and choices.size() == (7 if mode == "wild" else 5) and choices[4].kind == "switch",mode+" 保留旧选项")
		_check(r.special("relay",1).enabled and r.special("revive",2).enabled,mode+" 允许接力和复活")
		_check(r.submit_special("potion",1) and r.event.heal == 50,mode+" 用药")
		if mode != "wild": continue
		_check(choices[5].kind == "capture" and choices[6].kind == "escape" and r.snapshot().chance == 25,"野外索引和满血捕获率")
		_check(_choice(r) and r.submit(0),"野外攻击")
		var foe: Dictionary = r.snapshot().teams[1][0]
		_check(r.snapshot().chance == clampi(roundi(25+80*(1.0-float(foe.hp)/foe.max_hp)),25,95),"受伤后的实际捕获率")
		_check(_choice(r) and r.submit(6),"仍能逃跑")
		r.advance(5)
		_check(r.phase == "result","正常结算")
		_blocked(r,bag,"potion",1)
		_blocked(r,bag,"relay",1)
	_check(bag == {"potion":15,"revive":20},"各模式共消耗 5 件")
	return true


func _replacement() -> bool:
	var r := Runner.new()
	var lead := _unit("crag")
	lead.hp = 1
	var bag := {"potion":1,"revive":1}
	r.start_trainer([lead,_unit("reed",14),_unit("oat")],[_unit("spark",5)])
	r.enable_replacements(true)
	r.bind_bag(bag)
	r.advance(5)
	_check(r.phase == "thinking","敌方回合")
	_blocked(r,bag,"potion",0)
	_blocked(r,bag,"relay",1)
	r.advance(5)
	_check(r.phase == "action" and r.event.ko,"先倒下")
	_blocked(r,bag,"revive",0)
	r.advance(5)
	_check(r.phase == "replace" and r.snapshot().used == [0],"强制替补停表")
	_blocked(r,bag,"revive",0)
	_blocked(r,bag,"relay",1)
	_check(r.replace_with(1) and _choice(r) and r.submit_special("revive",0),"替补完成后可复活")
	_check(r.snapshot().used == [0,1] and r.snapshot().teams[0][0].hp == ceili(lead.max_hp*0.5),"恢复倒下者，不增加重复参战")
	# 接力、普通换回、被击倒、复活再上场，仍不能刷新原槽位的接力次数。
	var d := Duel.new()
	lead = _unit("reed",16)
	lead.hp = 1
	d.start_trainer([lead,_unit("reed",16)],[_unit("crag")])
	d.bind_bag({"revive":1})
	_turn(d,0)
	d.resolve_special("relay",1)
	_turn(d,0)
	d.resolve(0,4,0)
	_turn(d,1)
	_check(d.resolve(1,0).ko and d.snapshot().active[0] == 1,"接力发起者倒下")
	_turn(d,0)
	_check(not d.resolve_special("revive",0).is_empty(),"发起者复活")
	_turn(d,0)
	d.resolve(0,4,0)
	_turn(d,0)
	_check(d.special("relay",1).reason == "本场已接力" and d.snapshot().used == [0,1],"复活不刷新次数")
	return true


func _controls() -> bool:
	for id: String in ["ex13","ex44"]:
		var foe := _unit(id,5)
		foe.moves[1] = Growth.SIGNATURE_INDEX
		var d := Duel.new()
		var bag := {"potion":1,"revive":1}
		var down := _unit("oat")
		down.hp = 0
		d.start_trainer([_unit("crag"),_unit("ember"),down],[foe])
		d.bind_bag(bag)
		_turn(d,1)
		_check(not d.resolve(1,1).is_empty(),"束缚专属 "+id)
		_turn(d,0)
		var state := d.snapshot()
		for kind: String in ["relay","revive","potion"]:
			var slot: int = {"relay":1,"revive":2,"potion":0}[kind]
			_check(d.special(kind,slot).reason.contains("束缚") and d.resolve_special(kind,slot).is_empty(),"无法跳过束缚 "+kind+id)
		_check(d.snapshot() == state and bag == {"potion":1,"revive":1},"束缚时不扣费")
		_check(not d.resolve(0,2 if id == "ex13" else 0).is_empty(),"执行约束行动")
		_turn(d,0)
		_check(d.special("relay",1).enabled and d.special("revive",2).enabled,"束缚正常解除")
	return true


func _ai() -> bool:
	for size in [3,6]:
		var d := Duel.new()
		var rivals := [_unit("oat",0,"shield"),_unit("spark"),_unit("tide")]
		var players := [_unit("ember"),_unit("crag"),_unit("reed")]
		while rivals.size() < size:
			rivals.append(_unit("oat"))
			players.append(_unit("spark"))
		d.start_trainer(players,rivals)
		_turn(d,1)
		var state := d.snapshot()
		var move := d.special("relay",2,1)
		_check(d.choose_ai() == 4 and d.snapshot() == state,"AI 预览无副作用")
		var event := d.resolve(1,d.choose_ai())
		var after := d.snapshot()
		_event(event,move,1)
		_check(event.kind == "relay" and after.active[1] == 2 and "护盾18" in after.teams[1][2].status_labels,"AI 接力换克制")
		_check(after.teams[1][0].ep == state.teams[1][0].ep-2 and after.used == [0] and after.relay_used[1][0],"敌方独立扣费")
		_turn(d,1)
		_check(d.choose_ai() != 4,"保留克制，不循环换人")
		rivals[2].gear = "conch"
		for i in 2:
			rivals[0].relay = "roots"
			if i == 1: players[0].hp = 1
			d.start_trainer(players,rivals)
			_turn(d,1)
			event = d.resolve(1,d.choose_ai())
			if i == 0:
				_check(event.kind == "switch" and event.ep_gain == 1 and d.snapshot().active[1] == 2,"贝壳回能不诱导 AI 浪费回复接力")
			else:
				_check(event.kind == "attack" and event.ko,"能击倒先击倒")
	return true
