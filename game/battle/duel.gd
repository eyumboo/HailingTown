extends RefCounted
## 练习赛与野外战共享行动条、技能和击倒流程。

const Battle = preload("battle.gd")
const Species = preload("species.gd")
const POWER := [15, 26, 0, 42]
const STRONG_AGAINST := {"火":"木", "木":"水","水":"火","雷":"水","土":"雷","风":"木"}

var _battle := Battle.new()
var _teams: Array = []
var _turns := 0
var _winner := -1
var _ai_switched := false
var wild := false
var outcome := ""
var rng := RandomNumberGenerator.new()


func _init() -> void:
	reset()


func reset() -> void:
	wild = false
	_start([Species.make("ember"),Species.make("tide")],[Species.make("bud"),Species.make("kiln")])


func start_wild(party: Array, species: String) -> void:
	wild = true
	_start(party.duplicate(true),[Species.make(species)])


func _start(players: Array, rivals: Array) -> void:
	_teams = [players,rivals]
	_battle.start(players.map(func(u):return u.speed),rivals.map(func(u):return u.speed),2,5,4,0)
	_turns = 0
	_winner = -1
	_ai_switched = false
	outcome = ""


func _reserve(side: int, current: int) -> int:
	for i in _teams[side].size():
		if i != current and _teams[side][i].hp > 0: return i
	return -1


func chance() -> int:
	var target: Dictionary = _teams[1][0]
	return clampi(roundi(25+80*(1.0-float(target.hp)/target.max_hp)),25,95)


func tick() -> int:
	return _battle.tick() if _winner == -1 else -1


func snapshot() -> Dictionary:
	var state := _battle.state()
	state.teams = _teams.duplicate(true)
	for side in 2:
		state.bars[side] = mini(state.bars[side], Battle.BAR_SIZE)
		for slot in _teams[side].size():
			state.teams[side][slot].ep = state.ep[side][slot]
	state.erase("ep")
	state.winner = _winner
	state.turns = _turns
	state.outcome = outcome
	state.wild = wild
	if wild: state.chance = chance()
	if _winner != -1:
		state.ready = -1
	return state


func options(side: int) -> Array:
	if side != 0 and side != 1:
		return []
	var state := _battle.state()
	var slot: int = state.active[side]
	var user: Dictionary = _teams[side][slot]
	var other := _reserve(side,slot)
	var bench: Dictionary = _teams[side][other] if other >= 0 else user
	var target: Dictionary = _teams[1 - side][state.active[1 - side]]
	var data: Array = Species.DATA[user.id]
	var reserve := "选择一只健康队员"
	if not wild and other >= 0:
		reserve = "%s %d/%dHP %dEP" % [bench.name, bench.hp, bench.max_hp, state.ep[side][other]]
	var choices := [
		_option("撞击", "无", 0, "attack"),
		_option(data[4], user.element, 2, "attack"),
		_option("防御", "无", 0, "guard", "下次受击伤害减半，换人解除"),
		_option(data[5], user.element, 4, "attack"),
		_option("换人", bench.element, 0, "switch", reserve),
	]
	if wild and side == 0:
		choices.append(_option("潮铃","无",0,"capture","生命越低越易捕获"))
		choices.append(_option("逃跑","无",0,"escape","保留当前生命返回草原"))
	for index in choices.size():
		var item: Dictionary = choices[index]
		if item.kind == "attack":
			item.multiplier = _multiplier(item.element, target.element)
			var damage := _damage(index, item.multiplier, target)
			item.description = "威力 %d · 预计伤害 %d" % [POWER[index], damage]
		if _winner != -1:
			item.reason = "对战已结束"
		elif item.kind == "switch" and other < 0:
			item.reason = "替补已倒下"
		elif item.cost > state.ep[side][slot]:
			item.reason = "EP 不足"
		elif state.ready != side:
			item.reason = "等待行动"
		item.enabled = item.reason.is_empty()
	return choices


func _option(title: String, element: String, cost: int, kind: String, info := "") -> Dictionary:
	return {
		"name": title, "element": element, "cost": cost, "description": info,
		"enabled": false, "reason": "", "kind": kind, "multiplier": 1.0,
	}


func _multiplier(attack: String, defense: String) -> float:
	if STRONG_AGAINST.get(attack) == defense:
		return 1.5
	if STRONG_AGAINST.get(defense) == attack:
		return 0.75
	return 1.0


func _damage(index: int, multiplier: float, target: Dictionary) -> int:
	var reduction := 0.5 if target.guard else 1.0
	return mini(target.hp, roundi(POWER[index] * multiplier * reduction))


func choose_ai() -> int:
	if _winner != -1 or _battle.ready_side() != 1:
		return -1
	var choices := options(1)
	if wild:
		if _turns%5 == 4 and choices[3].enabled: return 3
		return 1 if choices[1].enabled else 0
	var active: Array = _battle.state().active
	var target: Dictionary = _teams[0][active[0]]
	var user: Dictionary = _teams[1][active[1]]
	# 优先击倒，同样能击倒时选花费最低的一招。
	var best := 0
	var best_damage := 0
	for index in [0, 1, 3]:
		if choices[index].enabled:
			var damage := _damage(index, choices[index].multiplier, target)
			if damage > best_damage:
				best = index
				best_damage = damage
	# 无法击倒且残血受克时，最多主动退场一次。
	if not _ai_switched and choices[4].enabled and best_damage < target.hp:
		if user.hp * 4 <= user.max_hp and choices[1].multiplier < 1.0:
			return 4
	return best


func resolve(side: int, index: int, chosen_slot := -1) -> Dictionary:
	if _winner != -1 or side < 0 or side != _battle.ready_side():
		return {}
	var choices := options(side)
	if index < 0 or index >= choices.size() or not choices[index].enabled:
		return {}
	var move: Dictionary = choices[index]
	var active: Array = _battle.state().active
	var user: Dictionary = _teams[side][active[side]]
	var event := {
		"side": side, "kind": move.kind, "name": move.name, "element": move.element,
		"damage": 0, "multiplier": move.multiplier, "ko": false, "replaced": false, "text": "",
	}
	if move.kind == "switch":
		var reserve := _reserve(side,active[side]) if chosen_slot == -1 else chosen_slot
		if reserve < 0 or reserve >= _teams[side].size() or _teams[side][reserve].hp <= 0: return {}
		if not _battle.switch_to(side, reserve):
			return {}
		event.element = _teams[side][reserve].element
		user.guard = false
		if side == 1:
			_ai_switched = true
		event.text = "%s退场，%s上场。" % [user.name, _teams[side][reserve].name]
	else:
		if not _battle.act(side, move.cost):
			return {}
		if move.kind == "capture":
			event.caught = rng.randi_range(1,100) <= chance()
			if event.caught:
				outcome = "caught"
				_winner = 0
				event.text = "潮铃回应了%s的心跳。" % _teams[1][0].name
			else:
				event.text = "%s挣脱了潮铃！" % _teams[1][0].name
		elif move.kind == "escape":
			event.text = "成功离开了战斗。"
			outcome = "escaped"
			_winner = 0
		elif move.kind == "guard":
			user.guard = true
			event.text = "%s进入防御，下次受击伤害减半。" % user.name
		else:
			_hit(event, index, user, active[1 - side])
	_turns += 1
	return event


func _hit(event: Dictionary, index: int, user: Dictionary, target_slot: int) -> void:
	var side: int = 1 - event.side
	var target: Dictionary = _teams[side][target_slot]
	event.damage = _damage(index, event.multiplier, target)
	target.hp -= event.damage
	target.guard = false
	event.text = "%s使出%s，造成 %d 点伤害。" % [user.name, event.name, event.damage]
	if target.hp > 0:
		return
	event.ko = true
	var replacement := _reserve(side,target_slot)
	event.replaced = replacement >= 0
	_battle.knockout(side,replacement)
	event.text = "%s用%s击倒%s" % [user.name, event.name, target.name]
	if event.replaced:
		event.text += "，%s上场。" % _teams[side][replacement].name
	else:
		event.text += "。"
		_winner = event.side
		outcome = "won" if _winner == 0 else "lost"
