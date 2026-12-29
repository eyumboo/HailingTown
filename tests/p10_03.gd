extends SceneTree
## 只在内存里模拟战斗。源码和导出版本使用同一入口。
const Battle = preload("res://battle/battle.gd")
const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
const Growth = preload("res://battle/growth.gd")
const Species = preload("res://battle/species.gd")
const Showcase = preload("res://battle/showcase.gd")
const Tactics = preload("res://battle/tactics.gd")
var checks := 0
var errors := 0


func _initialize() -> void:
	seed(100323)
	for test: Callable in [_orders, _switch, _replace, _families, _effects, _bosses]:
		if test.call() != true:
			printerr("未执行完毕 ", test.get_method())
			errors += 1
	print("P10_03 checks=", checks, " errors=", errors)
	quit(1 if errors else 0)


func _check(ok: bool, why: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors < 15: printerr("FAIL ",why)


func _unit(id: String, level := 10, speed_points := 0) -> Dictionary:
	var u := Species.make(id)
	u.iv = [1,1,1,1,1,1]
	u["trait"] = {"name":"坚韧"}
	u.level = level
	u.points = [0,0,0,0,0,speed_points]
	Growth.ensure(u)
	u.hp = u.max_hp
	return u


func _next(d: Duel) -> int:
	for i in 100:
		var who := d.tick()
		if who >= 0: return who
	return -1


func _orders() -> bool:
	# 与真实逐步前进对照，包括同时就绪、溢出的进度、高速连动和低速追赶。
	for a in [8,12,17,24,51,99,100]:
		for b in [8,13,17,30,57,100]:
			for swap in [false,true]:
				var clock := Battle.new()
				clock.start([a,19],[b])
				for step in 200:
					var side := clock.tick()
					if side == 0: break
					if side == 1: clock.act(1)
				var before := clock.state()
				var order := clock.forecast(1 if swap else -1)
				_check(order.size() == 4 and clock.state() == before,"预测不改变战斗")
				if swap: clock.switch_to(0,1)
				else: clock.act(0)
				var actual := []
				for step in 400:
					var side := clock.tick()
					if side < 0: continue
					actual.append(side)
					clock.act(side)
					if actual.size() == 4: break
				_check(order == actual,"行动顺序 %d/%d %s" % [a,b,swap])
	return true


func _switch() -> bool:
	var r := Runner.new()
	var team := [_unit("oat"),_unit("spark"),_unit("crag")]
	r.start_trainer(team,[_unit("bud"),_unit("kiln")])
	var d: Duel = r._duel
	for i in 30:
		if r.phase == "choice": break
		r.advance(2)
	_check(r.phase == "choice" and r.submit(1),"玩家施加护盾")
	for i in 30:
		if r.phase == "choice": break
		r.advance(2)
	var before := r.snapshot()
	var rng_before := d.rng.state
	var order := r.forecast(1)
	_check(r.forecast() != [] and r.forecast(2).size() == 4 and order == r.forecast(1),"主动换人试算")
	_check(r.forecast(0).is_empty() and r.forecast(3).is_empty() and r.forecast(-2).is_empty(),"拒绝非法预览")
	_check(before == r.snapshot() and rng_before == d.rng.state and before.used == [0],"预览不消耗随机数或登记参战")
	_check(r.submit(4,1) and r.phase == "action","指定主动换入")
	var after := r.snapshot()
	_check(after.bars[0] == 50 and after.bars[1] == before.bars[1] and after.turns == before.turns+1,"半条入场消耗一次行动")
	_check(after.used == [0,1] and after.teams[0][0].status_labels.is_empty(),"离场不带盾")
	for i in 3: _check(before.teams[0][i].ep == after.teams[0][i].ep,"各保留 EP")
	_check(r.forecast() == order,"实际换入与试算一致")
	var actual := []
	for i in 4:
		var side := _next(d)
		actual.append(side)
		d.resolve(side,2)
	_check(actual == order,"换人后连续四次出手")
	for side in 2:
		var test := Duel.new()
		test.start_trainer(team,team)
		var guarded := false
		for i in 6:
			var ready := _next(test)
			if ready == side and guarded:
				var snap := test.snapshot()
				_check(snap.teams[side][0].guard,"离场前防御")
				_check(test.resolve(side,4,1).kind == "switch","双方主动换人")
				var switched := test.snapshot()
				_check(switched.bars[side] == 50 and not switched.teams[side][0].guard,"半条并清除防御")
				break
			test.resolve(ready,2)
			if ready == side: guarded = true
	# 同速双方在同一步各换一次，下一次同时满条由玩家先出手，击倒取消对方待决行动。
	var tied := Duel.new()
	var slow := _unit("crag")
	var fragile := slow.duplicate(true)
	fragile.hp = 1
	tied.start_trainer([slow,slow.duplicate(true)],[slow,fragile])
	for side in 2:
		_check(_next(tied) == side and tied.resolve(side,4).kind == "switch","同时就绪依序换人")
	_check(tied.snapshot().bars == [50,50] and _next(tied) == 0 and tied.snapshot().bars == [100,100],"换人后同满条")
	_check(tied.resolve(0,0).replaced and tied.snapshot().active == [1,0],"击倒已就绪的对手")
	_check(tied.snapshot().bars[1] == 0 and tied.choose_ai() == -1 and tied.resolve(1,0).is_empty(),"替补不继承待决行动")
	_check(tied.tick() == -1 and tied.snapshot().bars[1] == slow.speed,"下一步才重新积累")
	return true


func _start_knockout(r: Runner, mode: String, count: int, manual: bool) -> void:
	var party := [_unit("crag",1),_unit("spark",19),_unit("oat",19),_unit("reed",19)].slice(0,count)
	party[0].hp = 1
	match mode:
		"wild": r.start_wild(party,"spark",3)
		"trainer": r.start_trainer(party,[_unit("bud",10,8)])
		"boss","hard": r.start_boss(party,mode == "hard")
		"elite": r.start_vault(party,"elite")
		"vault","deep": r.start_vault(party,"boss",mode == "deep")
	if manual: r.enable_replacements(true)
	for step in 30:
		if r.phase == "action" and r.event.ko: break
		if r.phase == "choice": r.submit(2)
		r.advance(2)


func _replace() -> bool:
	var r := Runner.new()
	for mode in ["wild","trainer","boss","hard","elite","vault","deep"]:
		_start_knockout(r,mode,4,true)
		_check(r.phase == "action" and r.event.ko and not r.event.replaced,mode+" 倒下先播动画")
		_check(not r.replace_with(2) and r.snapshot().used == [0],mode+" 禁止提前替补")
		r.advance(.9)
		_check(r.phase == "action" and r.snapshot().active[0] == 0,mode+" 动画保留倒下者")
		r.advance(.3)
		var frozen := r.snapshot()
		_check(r.phase == "replace" and frozen.pending_replacement and frozen.ready == -1,mode+" 停表")
		_check(frozen.winner == -1 and frozen.bars[0] == 0 and frozen.used == [0],mode+" 不误判或登记")
		_check(r.forecast() == r.forecast(1) and r.forecast(0).is_empty(),mode+" 模拟首名健康替补")
		var predicted := r.forecast(2)
		_check(predicted.size() == 4 and r.forecast(3).size() == 4,mode+" 被动入场预判")
		_check(not r.submit(0) and not r.replace_with(-1) and not r.replace_with(4) and not r.replace_with(0),mode+" 非法替补")
		r.set_paused(true)
		_check(not r.replace_with(2),mode+" 暂停时禁止换人")
		r.set_paused(false)
		r.advance(60)
		_check(frozen == r.snapshot() and not r.select_part(1),mode+" 选择期间无时间流逝")
		_check(r.replace_with(2) and not r.replace_with(3),mode+" 仅确认一次")
		var entered := r.snapshot()
		_check(entered.active[0] == 2 and entered.used == [0,2] and entered.bars[0] == 0,mode+" 指定入场从空条起")
		_check(not entered.pending_replacement and entered.turns == frozen.turns and entered.ticks == frozen.ticks,mode+" 不扣新行动")
		_check(entered.teams[0][2].ep == frozen.teams[0][2].ep and predicted == r.forecast(),mode+" 补位未扣费且顺序一致")
	_start_knockout(r,"trainer",4,false)
	_check(r.event.replaced and r.snapshot().used == [0,1],"重开默认仍自动补位")
	_start_knockout(r,"wild",2,true)
	_check(r.event.replaced and r.snapshot().bars[0] == 0 and r.snapshot().used == [0,1],"唯一替补自动入场")
	_start_knockout(r,"boss",1,true)
	r.advance(2)
	_check(r.phase == "result" and r.snapshot().winner == 1 and r.forecast().is_empty(),"无替补全灭")
	return true


func _families() -> bool:
	var all_effects := {}
	for id in Species.WILD:
		var u := _unit(id,10,4)
		var row := Growth.skills(u)
		var key: String = row[1].tactic
		all_effects[key] = true
		for skill in row:
			_check(not skill.description.is_empty(),id+" 技能说明 "+skill.name)
		_check(row[1].cost == 2 and row[2].cost == 0 and row[2].kind == "guard",id+" 技能费用")
		_check(Growth.equip(u,0,1) and Growth.equip(u,3,8),id+" 换槽并配专属")
		var r := Runner.new()
		var original := u.duplicate(true)
		var opponent := _unit("crag",10)
		_check(r.start_trainer([u],[opponent]),id+" 开战")
		r.advance(5)
		var before := r.snapshot()
		var offered := r.options()
		var hit: Dictionary = offered[0]
		_check(r.phase == "choice" and hit.enabled and hit.tactic == key and not offered[1].has("tactic"),id+" 效果跟招不跟槽")
		_check(hit.description.contains(hit.tactic_text) and hit.description.contains(str(hit.damage)),id+" 预计说明")
		_check(r.options() == offered and before == r.snapshot(),id+" 查看不触发")
		_check(r.submit(0) and r.event.tactic == key and r.event.text.contains(hit.tactic_text),id+" 触发反馈")
		var after := r.snapshot()
		_check(r.event.damage == hit.damage and opponent.hp - after.teams[1][0].hp == hit.damage,id+" 实际伤害")
		var mine: Array = after.teams[0][0].status_labels
		var theirs: Array = after.teams[1][0].status_labels
		_check(mine.get_typed_builtin() == TYPE_STRING and theirs.get_typed_builtin() == TYPE_STRING,id+" 状态标签类型")
		match key:
			"震退": _check(after.bars[1] == before.bars[1]-18,id+" 压条")
			"追风": _check(after.bars[0] == u.speed*after.ticks - 100 + 12,id+" 提速")
			"灼伤","破绽": _check(theirs == [key+"2"],id+" 异常")
			"护盾": _check(mine == ["护盾10"],id+" 护盾")
			"净潮": _check(mine == ["护盾6"],id+" 净潮")
			"坚甲": _check(mine == ["坚甲2"],id+" 减伤")
			_:
				var intrinsic: Array = {"sun01":["怒气1"],"sun10":["电珠1"],"sun12":["镜羽1"],"sun18":["星曜·穿甲"]}.get(id,[])
				_check(mine == intrinsic+[key+"1"],id+" 固有状态和增益")
		mine.append("错误")
		_check(not "错误" in r.snapshot().teams[0][0].status_labels and original == u,id+" 快照隔离")
		r.start_trainer([u],[opponent])
		_check(r.snapshot().teams[0][0].status_labels==(["星曜·穿甲"] if id=="sun18" else []) and r.snapshot().teams[1][0].status_labels.is_empty(),id+" 再战清理")
	_check(all_effects.size() == 10 and Tactics.FAMILY.size() == 120,"120 族共十种战术")
	var d := Duel.new()
	d.start_trial(Showcase.sample(17))
	_check(not d.options(0)[1].has("tactic") and not d.snapshot().hard,"验收厅的招式不变")
	return true


func _effects() -> bool:
	var d := Duel.new()
	var hero := _unit("ember",10,6)
	var rival := _unit("tide")
	d.start_trainer([hero],[rival])
	var prior: int = d.options(1)[1].damage
	_check(_next(d) == 0 and d.resolve(0,1).tactic == "灼伤","先挂灼伤")
	_check(_next(d) == 1 and d.choose_ai() == 1 and d.options(1)[1].damage < prior,"AI 选择净潮解除减攻")
	_check(d.resolve(1,1).tactic == "净潮" and d.snapshot().teams[1][0].status_labels == ["护盾6"],"净潮去除灼伤")
	_check(_next(d) == 0,"破盾行动")
	var strike: Dictionary = d.options(0)[0]
	var actual := d.resolve(0,0)
	_check(strike.absorbed == 6 and actual.damage == strike.damage and actual.absorbed == 6,"先消耗护盾后扣血")
	_check(d.snapshot().teams[1][0].status_labels.is_empty(),"盾耗尽清除")
	d.start_trainer([_unit("oat",10,8),hero],[_unit("bud")])
	_check(_next(d) == 0 and d.resolve(0,1).tactic == "护盾","主动护盾")
	_check(_next(d) == 1 and d.resolve(1,0).absorbed == 10,"整盾吸收")
	_check(_next(d) == 0 and d.resolve(0,1).tactic == "护盾","再次护盾")
	_check(_next(d) == 0 and d.resolve(0,4,1).kind == "switch","带盾退场")
	_check(d.snapshot().teams[0][1].status_labels.is_empty(),"护盾不转移")
	var wall := _unit("oat",20,12)
	wall.points[4] = 45
	Growth.ensure(wall)
	d.start_trainer([wall],[_unit("ember",1)])
	_check(_next(d) == 0 and d.resolve(0,1).tactic == "护盾" and _next(d) == 0 and d.resolve(0,2).kind == "guard","护盾叠加防御")
	_check(_next(d) == 1 and d.options(1)[1].damage == 0,"完整格挡的预估为零")
	var blocked := d.resolve(1,1)
	_check(blocked.damage == 0 and not blocked.has("tactic") and blocked.absorbed < 10,"完全抵消不附加灼伤")
	_check(d.snapshot().teams[0][0].status_labels == ["护盾%d" % (10-blocked.absorbed)],"护盾保留余额")
	for id in ["ex01","ex06","ex10","ex11","ex18","crag","ember"]:
		var user := _unit(id,10,14-Species.DATA[id][3])
		_check(Growth.equip(user,3,6),id+" 配置 3 EP 特攻")
		d.start_trainer([user],[_unit("bud",10)])
		var outgoing: int = d.options(0)[3].damage
		var incoming: int = d.options(1)[0].damage
		_check(_next(d) == 0 and d.resolve(0,1).damage > 0,id+" 施加状态")
		var attack: int = d.options(0)[3].damage
		var hurt: int = d.options(1)[0].damage
		if id in ["ex06","ex11","ex18"]: _check(attack > outgoing,id+" 增伤预估")
		if id in ["ex01","crag","ember"]: _check(hurt < incoming,id+" 减伤预估")
		_check(_next(d) == 1 and d.resolve(1,0).damage == hurt,id+" 敌方实伤")
		if id == "ex10":
			_check(d.snapshot().teams[0][0].status_labels == ["反击1"] and d.options(0)[3].damage > outgoing,"警戒受伤后转反击")
		if id == "ember": _check(d.snapshot().teams[1][0].status_labels == ["灼伤1"],"攻击后灼伤递减")
		if id == "crag": _check(d.snapshot().teams[0][0].status_labels == ["坚甲1"],"受击后坚甲递减")
		_check(_next(d) == 0,"回到玩家")
		var preview: Dictionary = d.options(0)[3]
		_check(preview.enabled and d.resolve(0,3).damage == preview.damage,id+" 伤害修正实算")
		if id in ["ex06","ex10","ex18"]: _check(d.snapshot().teams[0][0].status_labels.is_empty(),id+" 消耗一次增益")
		if id == "ex11": _check(d.snapshot().teams[1][0].status_labels == ["破绽1"],"破绽余一次")
	# 被打倒不转移异常。捕获和重算也不能把战中标签带回养成。
	var weak := _unit("bud",1)
	weak.hp = 1
	d.start_trainer([hero],[weak,_unit("bud")])
	_check(_next(d) == 0 and d.resolve(0,1).ko and d.snapshot().teams[1][1].status_labels.is_empty(),"击倒不转移异常")
	d.start_wild([hero],"reed",3)
	_check(_next(d) == 0 and d.resolve(0,1).damage > 0,"野战挂状态")
	var caught: Dictionary = d.snapshot().teams[1][0]
	_check(caught.status_labels == ["灼伤2"],"野战异常标签")
	Growth.ensure(caught)
	_check(not caught.has("status_labels") and not caught.has("tactic"),"战中状态不进入养成")
	return true


func _bosses() -> bool:
	for hard in [false,true]:
		for tower in [false,true]:
			var d := Duel.new()
			var party := []
			for i in 6:
				var u := _unit("oat",20,5)
				u.points[0] = 52
				Growth.ensure(u)
				u.hp = u.max_hp
				party.append(u)
			if tower: d.start_boss(party,hard)
			else: d.start_vault(party,"boss",hard)
			var start := d.snapshot()
			_check(start.hard == hard and start.boss == tower,"困难标识")
			if not tower: _check(start.teams[1][0].guard == hard,"巨龟开局潮盾")
			var telegraphs := 0
			var clashes := 0
			for step in 160:
				if d.snapshot().winner != -1: break
				var side := _next(d)
				if side < 0: return false
				var snap := d.snapshot()
				# 先拉长试战，验证高速首领不会在固定出招途中耗尽 EP。
				var index := 2 if clashes < 22 else 1
				if side == 1:
					clashes += 1
					index = d.choose_ai()
					if snap.charging: telegraphs += 1
				elif index == 1:
					if tower and snap.parts[1].hp > 0: d.select_part(1)
					if not d.options(0)[index].enabled: index = 0
				var offered := d.options(side)
				if index < 0 or not offered[index].enabled:
					_check(false,"首领无法出手 %s %s %d %s" % [tower,hard,clashes,offered])
					break
				var preview: Dictionary = offered[index]
				var old_hp: int = d.snapshot().parts[d.snapshot().part].hp if tower and side == 0 else 0
				var event := d.resolve(side,index)
				_check(event.damage == preview.get("damage",0),"首领实伤与预告一致")
				if tower and side == 0 and event.kind == "attack":
					_check(d.snapshot().parts[event.part].hp == old_hp-event.damage,"按所选部位扣血")
			_check(telegraphs > 0 and d.snapshot().winner == 0,"首领预警与胜负 %s %s" % [tower,hard])
			d.start_wild([party[0]],"reed")
			_check(not d.snapshot().hard and not d.snapshot().pending_replacement,"重开清除困难标识")
	return true
