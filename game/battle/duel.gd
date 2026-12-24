extends RefCounted
## 练习赛、野外战、首领挑战与验收厅试战共享行动条和结算流程。

const Showcase = preload("showcase.gd")
const Battle = preload("battle.gd")
const Boss = preload("boss.gd")
const Growth = preload("growth.gd")
const Species = preload("species.gd")
const STRONG_AGAINST := {"火":"木", "木":"水","水":"火","雷":"水","土":"雷","风":"木"}

enum Mode { PRACTICE, WILD, BOSS, TRIAL }

var _battle := Battle.new()
var _mode := Mode.PRACTICE
var _boss: Boss
var _teams: Array = []
var _moves: Array = []
var _used: Array[int] = []
var _turns := 0
var _winner := -1
var _ai_switched := false
var wild: bool:
	get: return _mode == Mode.WILD
var outcome := ""
var rng := RandomNumberGenerator.new()


func _init() -> void:
	reset()


func reset() -> void:
	_start(Mode.PRACTICE, [Species.make("ember"), Species.make("tide")],
			[Species.make("bud"), Species.make("kiln")])


func start_wild(party: Array, species: String) -> void:
	_start(Mode.WILD, party.duplicate(true), [Species.make(species)])


func start_boss(party: Array) -> void:
	_start(Mode.BOSS, party.duplicate(true), [])


func select_part(index: int) -> bool:
	return _boss != null and _winner == -1 and _boss.select_part(index)


func start_trial(unit: Dictionary) -> void:
	var opponent := Species.make("bud")
	opponent.stats = [opponent.max_hp, 24, 24, 24, 24, opponent.speed]
	_start(Mode.TRIAL, [unit.duplicate(true)], [opponent])


func _start(mode: Mode, players: Array, rivals: Array) -> void:
	if players.is_empty() or players.size() > Battle.TEAM_LIMIT:
		return
	_mode = mode
	_boss = Boss.new() if mode == Mode.BOSS else null
	if _boss != null:
		rivals.append(_boss.body)
	_teams = [players, rivals]
	_moves = [[], []]
	for side in 2:
		for unit: Dictionary in _teams[side]:
			unit.guard = false
			_moves[side].append(_prepare_moves(side, unit))
			if unit.has("stats"):
				unit.speed = clampi(unit.stats[5], 1, Battle.BAR_SIZE)
	_battle.start(players.map(func(u): return u.speed), rivals.map(func(u): return u.speed))
	_turns = 0
	_winner = -1
	_ai_switched = false
	outcome = ""
	_used = []
	var first := 0
	if players[0].hp <= 0:
		first = _reserve(0, 0)
		_battle.knockout(0, first)
	if first >= 0:
		_used.append(first)
	else:
		_winner = 1
		outcome = "lost"


## 一场战斗只读取一次配置。练习队与验收厅不生成个体值或存档数据。
func _prepare_moves(side: int, unit: Dictionary) -> Array:
	if _mode == Mode.TRIAL and side == 0:
		return unit.trial_moves
	if _boss != null and side == 1:
		return []
	if wild or _boss != null:
		Growth.ensure(unit)
		var learned := Growth.skills(unit)
		var equipped := []
		for index in unit.moves:
			equipped.append(learned[index])
		return equipped
	var data: Array = Species.DATA[unit.id]
	return [
		{"name":"撞击", "kind":"attack", "element":"无", "cost":0, "power":15, "physical":true},
		{"name":data[4], "kind":"attack", "element":unit.element, "cost":2, "power":26, "physical":false},
		{"name":"防御", "kind":"guard", "element":"无", "cost":0, "power":0, "physical":false},
		{"name":data[5], "kind":"attack", "element":unit.element, "cost":4, "power":42, "physical":false},
	]


func _record_entry(side: int, slot: int) -> void:
	if side == 0 and slot not in _used:
		_used.append(slot)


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
	state.boss = _boss != null
	state.trial = _mode == Mode.TRIAL
	state.part = _boss.part if _boss != null else 0
	state.parts = _boss.parts.duplicate(true) if _boss != null else []
	state.stage = _boss.stage if _boss != null else 1
	state.charging = _winner == -1 and _boss != null and _boss.charging
	state.used = _used.duplicate()
	if wild: state.chance = chance()
	if _winner != -1:
		state.ready = -1
	return state


func options(side: int) -> Array:
	var choices := _choices(side)
	if _mode == Mode.PRACTICE:
		for item in choices:
			item.erase("damage")
	return choices


func _choices(side: int) -> Array:
	if side != 0 and side != 1:
		return []
	var state := _battle.state()
	var slot: int = state.active[side]
	var user: Dictionary = _teams[side][slot]
	var other := _reserve(side,slot)
	var bench: Dictionary = _teams[side][other] if other >= 0 else user
	var target: Dictionary = _teams[1 - side][state.active[1 - side]]
	var boss_move := _boss != null and side == 1
	var skills: Array = [_boss.move()] if boss_move else _moves[side][slot]
	var choices := []
	for candidate: Dictionary in skills:
		var skill := candidate
		if user.has("motif") and choices.size() == 3:
			skill = Showcase.signature(user,target,candidate)
		var move := _option(skill.name, skill.element, skill.cost, skill.kind)
		if user.has("motif") and choices.size()==3: move.bonus = skill
		if skill.kind == "attack":
			move.multiplier = _multiplier(move.element, target.element)
			move.damage = _damage(side, skill, move.multiplier, user, target)
			move.description = "威力 %d · 预计伤害 %d" % [skill.power, move.damage]
			if _boss != null and side == 0:
				move.description = "%s 威力%d · 预计伤害%d" % [_boss.parts[_boss.part].name, skill.power, move.damage]
		else:
			move.description = "下次受击伤害减半，换人解除"
		choices.append(move)
	if not boss_move:
		var reserve := "选择一只健康队员"
		if _mode == Mode.PRACTICE and other >= 0:
			reserve = "%s %d/%dHP %dEP" % [bench.name, bench.hp, bench.max_hp, state.ep[side][other]]
		choices.append(_option("换人", bench.element, 0, "switch", reserve))
	if wild and side == 0:
		choices.append(_option("潮铃","无",0,"capture","生命越低越易捕获"))
		choices.append(_option("逃跑","无",0,"escape","保留当前生命返回草原"))
	for item: Dictionary in choices:
		if _winner != -1:
			item.reason = "对战已结束"
		elif item.kind == "switch" and other < 0:
			item.reason = "没有替补" if _teams[side].size() == 1 else "替补已倒下"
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


func _damage(side: int, skill: Dictionary, multiplier: float, user: Dictionary, target: Dictionary) -> int:
	var amount: float = skill.power * multiplier
	if _mode != Mode.PRACTICE:
		var offense := 1 if skill.physical else 3
		var armor: float = target.stats[offense+1]
		if skill.get("pierce",false): armor *= 0.5
		amount *= (20.0 + user.stats[offense]) / (20.0 + armor)
	if target.guard and not skill.get("pierce",false):
		amount *= 0.5
	var hp: int = _boss.parts[_boss.part].hp if _boss != null and side == 0 else target.hp
	return mini(hp, maxi(1, roundi(amount)))


func choose_ai() -> int:
	if _winner != -1 or _battle.ready_side() != 1:
		return -1
	if _boss != null:
		return 0
	if _mode == Mode.TRIAL and _turns%6 in [2,3] and not _teams[1][0].guard:
		return 2
	var choices := _choices(1)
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
			var damage: int = choices[index].damage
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
	var choices := _choices(side)
	if index < 0 or index >= choices.size() or not choices[index].enabled:
		return {}
	var move: Dictionary = choices[index]
	var active: Array = _battle.state().active
	var user: Dictionary = _teams[side][active[side]]
	var event := {
		"side": side, "kind": move.kind, "name": move.name, "element": move.element,
		"damage": 0, "multiplier": move.multiplier, "ko": false, "replaced": false, "text": "",
	}
	if _boss != null:
		event.part = _boss.part if side == 0 and move.kind == "attack" else 0
	if move.kind == "switch":
		var reserve := _reserve(side,active[side]) if chosen_slot == -1 else chosen_slot
		if reserve < 0 or reserve >= _teams[side].size() or _teams[side][reserve].hp <= 0: return {}
		if not _battle.switch_to(side, reserve):
			return {}
		_record_entry(side, reserve)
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
			event.damage = move.damage
			_hit(event, user, active[1 - side])
			if _boss != null and side == 1:
				_boss.finish_action()
				if _boss.charging and _winner == -1:
					event.text += "灯塔蓄力，下次将释放怒潮！"
	if user.has("motif"): Showcase.after_action(user,index,event,move.get("bonus",{}))
	_turns += 1
	return event


func _hit(event: Dictionary, user: Dictionary, target_slot: int) -> void:
	var side: int = 1 - event.side
	var target: Dictionary = _teams[side][target_slot]
	target.guard = false
	event.text = "%s使出%s，造成 %d 点伤害。" % [user.name, event.name, event.damage]
	if _boss != null and side == 1:
		var notice := _boss.take_hit(event.damage)
		if not notice.is_empty():
			event.text = notice
	else:
		target.hp -= event.damage
	if target.hp > 0:
		return
	event.ko = true
	var replacement := _reserve(side,target_slot)
	event.replaced = replacement >= 0
	_battle.knockout(side,replacement)
	event.text = "%s用%s击倒%s" % [user.name, event.name, target.name]
	if event.replaced:
		_record_entry(side, replacement)
		event.text += "，%s上场。" % _teams[side][replacement].name
	else:
		event.text += "。"
		_winner = event.side
		outcome = "won" if _winner == 0 else "lost"
