extends RefCounted
## P2 练习赛。行动条、出场位置和 EP 由 Battle 统一管理。

const Battle = preload("battle.gd")
const POWER := [15, 26, 0, 42]
const STRONG_AGAINST := {"火": "木", "木": "水", "水": "火"}
const MOVES := {
	"ember": ["火花弹", "烈焰冲撞"],
	"tide": ["水流击", "涌浪回旋"],
	"bud": ["飞叶斩", "翠枝突刺"],
	"kiln": ["熔火角", "赤焰奔袭"],
}

var _battle := Battle.new()
var _teams: Array = []
var _turns := 0
var _winner := -1
var _ai_switched := false


func _init() -> void:
	reset()


func reset() -> void:
	_teams = [
		[_unit("ember", "炭团獾", "火", 100, 12), _unit("tide", "浪花獭", "水", 98, 13)],
		[_unit("bud", "芽冠鹿", "木", 100, 11), _unit("kiln", "赤陶犀", "火", 116, 9)],
	]
	_battle.start(
		[_teams[0][0].speed, _teams[0][1].speed],
		[_teams[1][0].speed, _teams[1][1].speed], 2, 5, 4, 0
	)
	_turns = 0
	_winner = -1
	_ai_switched = false


func _unit(id: String, title: String, element: String, hp: int, speed: int) -> Dictionary:
	return {
		"id": id, "name": title, "element": element, "hp": hp, "max_hp": hp,
		"speed": speed, "guard": false,
	}


func tick() -> int:
	return _battle.tick() if _winner == -1 else -1


func snapshot() -> Dictionary:
	var state := _battle.state()
	state.teams = _teams.duplicate(true)
	for side in 2:
		state.bars[side] = mini(state.bars[side], Battle.BAR_SIZE)
		for slot in 2:
			state.teams[side][slot].ep = state.ep[side][slot]
	state.erase("ep")
	state.winner = _winner
	state.turns = _turns
	if _winner != -1:
		state.ready = -1
	return state


func options(side: int) -> Array:
	if side != 0 and side != 1:
		return []
	var state := _battle.state()
	var slot: int = state.active[side]
	var user: Dictionary = _teams[side][slot]
	var bench: Dictionary = _teams[side][1 - slot]
	var target: Dictionary = _teams[1 - side][state.active[1 - side]]
	var moves: Array = MOVES[user.id]
	var reserve := "%s %d/%dHP %dEP" % [bench.name, bench.hp, bench.max_hp, state.ep[side][1 - slot]]
	var choices := [
		_option("撞击", "无", 0, "attack"),
		_option(moves[0], user.element, 2, "attack"),
		_option("防御", "无", 0, "guard", "下次受击伤害减半，换人解除"),
		_option(moves[1], user.element, 4, "attack"),
		_option("换人", bench.element, 0, "switch", reserve),
	]
	for index in choices.size():
		var item: Dictionary = choices[index]
		if item.kind == "attack":
			item.multiplier = _multiplier(item.element, target.element)
			var damage := _damage(index, item.multiplier, target)
			item.description = "威力 %d · 预计伤害 %d" % [POWER[index], damage]
		if _winner != -1:
			item.reason = "对战已结束"
		elif item.kind == "switch" and bench.hp == 0:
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


func resolve(side: int, index: int) -> Dictionary:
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
		var reserve: int = 1 - active[side]
		if not _battle.switch_to(side, reserve):
			return {}
		user.guard = false
		if side == 1:
			_ai_switched = true
		event.text = "%s退场，%s上场。" % [user.name, _teams[side][reserve].name]
	else:
		if not _battle.act(side, move.cost):
			return {}
		if move.kind == "guard":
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
	var reserve: Dictionary = _teams[side][1 - target_slot]
	event.replaced = reserve.hp > 0
	_battle.knockout(side, 1 - target_slot if event.replaced else -1)
	event.text = "%s用%s击倒%s" % [user.name, event.name, target.name]
	if event.replaced:
		event.text += "，%s上场。" % reserve.name
	else:
		event.text += "。"
		_winner = event.side
