extends SceneTree
## 从仓库根运行 Godot --headless --path tests/battle --script duel_test.gd

var _duel: GDScript
var _checks := 0
var _failures := 0


func _initialize() -> void:
	var root := ProjectSettings.globalize_path("res://")
	_duel = load(root.path_join("../../game/battle/duel.gd").simplify_path())
	if _duel == null or not _duel.can_instantiate():
		quit(1)
		return
	for test: Callable in [_contract, _cost_and_ko, _switch_and_guard, _simultaneous_ko, _ai_retreat, _matches]:
		if test.call() != true:
			printerr("未执行完毕 ", test.get_method())
			_failures += 1
	print("duel checks=", _checks, " failures=", _failures)
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		printerr("FAIL ", label)
		_failures += 1


func _next(duel: RefCounted) -> int:
	for step in 12:
		var side: int = duel.tick()
		if side != -1:
			return side
	return -1


func _contract() -> bool:
	var d = _duel.new()
	var start: Dictionary = d.snapshot()
	_check(start.has_all(["teams", "active", "bars", "ready", "winner", "turns", "ticks"]), "快照字段")
	_check(start.ready == -1 and start.winner == -1 and start.active == [0, 0], "首发状态")
	_check(start.ticks == 0 and start.turns == 0 and start.bars == [0, 0], "开局计数")
	var ids := ["ember", "tide", "bud", "kiln"]
	var names := ["炭团獾", "浪花獭", "芽冠鹿", "赤陶犀"]
	var elements := ["火", "水", "木", "火"]
	for side in 2:
		for slot in 2:
			var member: Dictionary = start.teams[side][slot]
			var i := side * 2 + slot
			_check(member.id == ids[i] and member.name == names[i] and member.element == elements[i], "练习队员")
			_check(member.hp == member.max_hp and member.speed > 0 and member.ep == 2, "初始数值")
			_check(member.guard is bool and not member.guard, "防御标记")
		var choices: Array = d.options(side)
		_check(choices.size() == 5, "选项数量")
		for i in choices.size():
			var item: Dictionary = choices[i]
			_check(item.has_all(["name", "element", "cost", "description", "enabled", "reason", "kind", "multiplier"]), "选项字段")
			_check(item.kind == ["attack", "attack", "guard", "attack", "switch"][i], "选项顺序")
			_check(item.cost == [0, 2, 0, 4, 0][i] and not item.enabled and not item.reason.is_empty(), "未就绪")
		_check(choices[4].description.contains(start.teams[side][1].name), "替补信息")
	_check(d.options(-1).is_empty() and d.options(2).is_empty() and d.choose_ai() == -1, "非法方及未就绪 AI")
	var view: Dictionary = d.snapshot()
	view.teams[0][0].hp = 0
	view.active[0] = 1
	view.bars[1] = 100
	d.options(0)[0].cost = 9
	_check(d.snapshot() == start and d.options(0)[0].cost == 0, "快照和选项不暴露内部状态")
	_check(d.resolve(-1, 0).is_empty() and d.resolve(0, 0).is_empty() and d.snapshot() == start, "未就绪拒绝结算")
	return true


func _cost_and_ko() -> bool:
	var d = _duel.new()
	for step in 4:
		d.tick()
	_check(d.snapshot().teams[0][0].ep == 3 and d.snapshot().teams[0][1].ep == 2, "第四步仅在场者回能")
	_check(_next(d) == 0, "玩家先手")
	var before: Dictionary = d.snapshot()
	_check(d.tick() == 0 and before == d.snapshot(), "待选时冻结")
	_check(d.resolve(1, 1).is_empty() and d.resolve(2, 0).is_empty(), "拒绝越权")
	_check(d.resolve(0, -1).is_empty() and d.resolve(0, 5).is_empty() and d.snapshot() == before, "拒绝越界")
	var fire: Dictionary = d.resolve(0, 3)
	_check(fire.multiplier == 1.5 and fire.damage == 63 and d.snapshot().teams[0][0].ep == 0, "火克木与四费扣除")
	_check(_next(d) == 1 and d.choose_ai() == 3, "电脑选择可用强攻")
	var wood: Dictionary = d.resolve(1, d.choose_ai())
	_check(wood.multiplier == 0.75 and wood.damage == 32, "木攻火抵抗")
	_check(_next(d) == 0, "第二次选择")
	before = d.snapshot()
	var move: Dictionary = d.options(0)[3]
	_check(not move.enabled and move.reason.contains("EP"), "能量不足说明")
	_check(d.resolve(0, 3).is_empty() and d.snapshot() == before, "能量不足不扣费不消耗行动")
	var hit: Dictionary = d.resolve(0, 1)
	var after: Dictionary = d.snapshot()
	_check(hit.ko and hit.replaced and after.active == [0, 1], "改选两费技能击倒并换上替补")
	_check(after.teams[1][0].hp == 0 and after.bars[1] == 0 and after.teams[1][1].ep == 2, "替补从空条入场")
	_check(d.options(0)[1].multiplier == 1.0, "同属性普通倍率")
	_check(_next(d) == 0 and d.resolve(0, 4).kind == "switch", "换上水系")
	_check(d.options(0)[1].multiplier == 1.5 and d.options(1)[1].multiplier == 0.75, "水克火与反向抵抗")
	if _next(d)==0: _check(not d.resolve(0,2).is_empty(),"半条入场可抢先防御")
	_check(_next(d) == 1 and not d.options(1)[4].enabled, "倒下者无法换回")
	before = d.snapshot()
	_check(d.resolve(1, 4).is_empty() and d.snapshot() == before, "非法换人不改变状态")
	return true


func _switch_and_guard() -> bool:
	var d = _duel.new()
	_next(d)
	var before: Dictionary = d.snapshot()
	var event: Dictionary = d.resolve(0, 4)
	var after: Dictionary = d.snapshot()
	_check(event.kind == "switch" and not event.ko and not event.replaced, "普通换人事件")
	_check(after.active == [1, 0] and after.bars == [50, before.bars[1]], "主动换人仅己方进度变为半条")
	_check(after.teams == before.teams and after.turns == 1 and after.ready == -1, "各自保留 EP、消耗行动")
	_check(d.options(0)[3].multiplier == 0.75 and d.options(1)[3].multiplier == 1.5, "木克水与反向抵抗")
	_check(_next(d) == 1 and d.resolve(1, d.choose_ai()).damage == 63, "换人后重新计算伤害")
	d.reset()
	_next(d)
	_check(d.resolve(0, 2).kind == "guard" and d.snapshot().teams[0][0].guard, "防御生效")
	_next(d)
	_check(d.resolve(1, 3).damage == 16 and not d.snapshot().teams[0][0].guard, "减伤一次即解除")
	return true


func _simultaneous_ko() -> bool:
	var d = _duel.new()
	# 用战术推条构造同时满条，隔离双方速度和体力数值调整。
	for side in 2:
		d._battle.shift_bar(side,100)
		_check(not d.resolve(side,4).is_empty(),"双方主动换人")
	_check(d.snapshot().bars==[50,50],"两方保持半条")
	d._teams[1][1].hp=1
	for side in 2: d._battle.shift_bar(side,50)
	_check(_next(d) == 0 and d.snapshot().bars == [100, 100], "同时满条玩家先选")
	var event: Dictionary = d.resolve(0, 0)
	var state: Dictionary = d.snapshot()
	_check(event.ko and event.replaced and state.active == [1, 0], "击倒就绪的赤陶犀")
	_check(state.bars[1] == 0 and state.ready == -1 and d.choose_ai() == -1, "芽冠鹿不继承就绪行动")
	_check(d.resolve(1, 0).is_empty() and d.snapshot() == state, "取消倒下者待决行动")
	_check(d.tick() == -1 and d.snapshot().bars[1] == 11, "新入场者从下一步开始积累")
	return true


func _ai_retreat() -> bool:
	var d = _duel.new()
	for action in [1, 3, 1]:
		var side := _next(d)
		d.resolve(side, action)
	_check(_next(d) == 1, "电脑残血回合")
	var before: Dictionary = d.snapshot()
	_check(d.choose_ai() == 4 and d.choose_ai() == 4 and before == d.snapshot(), "电脑换人决策无副作用")
	_check(d.resolve(1, 4).kind == "switch" and d.snapshot().active[1] == 1, "电脑可主动换人")
	return true


func _matches() -> bool:
	var d = _duel.new()
	var initial: Dictionary = d.snapshot()
	for strategy in ["强攻", "防御", "普攻", "换人", "强攻"]:
		d.reset()
		_check(d.snapshot() == initial, "再战还原全队和计数")
		var expected := 0 if strategy in ["强攻", "换人"] else 1
		if not _play(d, strategy, expected):
			return false
	return true


func _play(d: RefCounted, strategy: String, expected: int) -> bool:
	var ai_switches := 0
	var replacements := 0
	for turn in 80:
		var side := _next(d)
		if side == -1:
			return false
		var before: Dictionary = d.snapshot()
		var choices: Array = d.options(side)
		var index := 0
		if side == 1:
			index = d.choose_ai()
		elif strategy == "换人" and before.active == [0, 1] and choices[4].enabled:
			index = 4
		elif strategy in ["强攻", "换人"]:
			index = 3 if choices[3].enabled else (1 if choices[1].enabled else 0)
		elif strategy == "防御":
			index = 2
		if index < 0 or index >= 5 or not choices[index].enabled:
			return false
		var chosen: Dictionary = choices[index]
		var event: Dictionary = d.resolve(side, index)
		var after: Dictionary = d.snapshot()
		_check(event.has_all(["side", "kind", "name", "element", "damage", "multiplier", "ko", "replaced", "text"]), "结算字段")
		_check(event.side == side and event.name == chosen.name and event.kind == chosen.kind, "选项与战报一致")
		_check(event.multiplier == chosen.multiplier and event.element == chosen.element and not event.text.is_empty(), "属性与预览一致")
		_check(event.ko is bool and event.replaced is bool and after.turns == turn + 1, "事件类型与行动计数")
		var victim: int = before.active[1 - side]
		var hp: int = before.teams[1 - side][victim].hp
		_check(hp - after.teams[1 - side][victim].hp == event.damage, "战报为实际扣除量")
		if event.kind == "attack":
			_check(chosen.description.ends_with(str(event.damage)), "伤害预览一致")
		for option in choices:
			_check(option.description.length() <= 18, "短说明")
		if event.kind == "switch" and side == 1:
			ai_switches += 1
		if event.replaced:
			replacements += 1
			_check(event.ko and after.bars[1 - side] == 0 and after.active[1 - side] != victim, "自动替补不继承行动")
		if after.winner == -1:
			continue
		print(strategy, " winner=", after.winner, " turns=", after.turns, " ticks=", after.ticks)
		_check(after.winner == expected and event.ko and not event.replaced, strategy + "胜负")
		_check(replacements >= 1 and ai_switches <= 1, "正常替补且电脑不循环换人")
		_check(after.teams[1 - expected][0].hp == 0 and after.teams[1 - expected][1].hp == 0, "败方全队倒下")
		_check(after.ready == -1 and d.tick() == -1 and d.choose_ai() == -1, "终局时间停止")
		for team in 2:
			for i in 5:
				_check(not d.options(team)[i].enabled and d.resolve(team, i).is_empty(), "终局不能再行动")
		_check(d.snapshot() == after, "赛后冻结")
		return true
	return false
