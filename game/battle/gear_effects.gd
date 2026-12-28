extends RefCounted
## 每场重新建立，索引始终是原队列的 [阵营][槽位]。预览只写本次选项，不动次数和队员。
const Gear = preload("../core/gear.gd")
const Battle = preload("battle.gd")
const Boss = preload("boss.gd")
const RESULT_KEYS := ["gear_lines", "target_heal", "reflected", "gear_heal", "ep_gain", "bar_gain"]
var stats := [[], []]
var _slots := [[], []]


func register(side: int, unit: Dictionary, adventure: bool) -> void:
	var id: String = unit.get("gear", "") if adventure else ""
	_slots[side].append({"id":id, "spent":false, "attacks":0, "previous":""})
	stats[side].append({"damage":0, "taken":0, "healing":0, "kos":0, "hp_cost":0})
	# unit 是开战时复制并由 Growth 重算过的个体。时序、快照和速度差招式看同一个值。
	if id in ["feather","ballast"]:
		unit.speed = clampi(roundi(unit.speed * (1.08 if id == "feather" else 0.88)),1,Battle.BAR_SIZE)
		unit.stats[5] = unit.speed


## 首发和倒下后的替补不经过换人选项，单独触发同心扣。接力和主动换人由各自预览结算。
func enter(side: int, slot: int, battle: Battle, passive: bool) -> void:
	var entry: Dictionary = _slots[side][slot]
	entry.previous = ""
	if passive and entry.id == "pact" and not entry.spent:
		entry.spent = true
		battle.recover_ep(side,1)


func after_action(side: int, slot: int, event: Dictionary) -> bool:
	var entry: Dictionary = _slots[side][slot]
	entry.previous = event.name if event.kind == "attack" else ""
	return entry.id == "dynamo"


func _line(move: Dictionary, id: String, note: String) -> void:
	if not move.has("gear_lines"):
		var lines: Array[String] = []
		move.gear_lines = lines
	move.gear_lines.append(Gear.name_of(id) + " · " + note)


func _attack_rate(id: String, user: Dictionary, move: Dictionary, protected_target: bool) -> int:
	match id:
		"fang": return 10 if move.physical else 0
		"lens": return 0 if move.physical else 10
		"stone": return 15 if move.element == "无" else 0
		"pin": return 8 if move.element == user.element else 0
		"ring": return 6
		"glove": return 20 if move.cost == 0 else 0
		"ember": return 20 if user.hp * 10 < user.max_hp * 3 else 0
		"spike": return 25 if protected_target else 0
		"fury": return 18
		"sigil": return 15 if move.get("signature",false) else 0
	return 0


func _defense_rate(slot: Dictionary, physical: bool) -> int:
	match slot.id:
		"vest": return 10 if physical else 0
		"veil": return 0 if physical else 10
		"scale": return 6
		"plate": return 0 if slot.spent else 35
		"ballast": return 15
	return 0


## 连击和追加伤害合为一次攻击。乘区只舍入一次，再扣固定护盾，最后由 Duel 截至剩余 HP。
func adjust(side: int, active: Array, move: Dictionary, user: Dictionary, amount: int, protected_target: bool,
		target_speed := 0, hp := 0, maximum := 0, part_hit := false) -> int:
	var own: Dictionary = _slots[side][active[side]]
	var id: String = own.id
	var foe: Dictionary = _slots[1-side][active[1-side]]
	var bonus := _attack_rate(id, user, move, protected_target)
	var resist := _defense_rate(foe, move.physical)
	if id == "axle" and target_speed > user.speed: bonus = 12
	if id == "prism" and own.previous == move.name: bonus = 18
	if id == "drill" and part_hit: bonus = 25
	if id == "quill" and hp*2 < maximum: bonus = 16
	if foe.id == "kite" and hp == maximum: resist = 25
	if foe.id == "shade" and not foe.spent and move.multiplier > 1.0:
		resist = 30
		move.shade = true
	if bonus == 0 and resist == 0: return amount
	if bonus > 0: _line(move, id, "伤害+%d%%" % bonus)
	if resist > 0: _line(move, foe.id, "减伤%d%%" % resist)
	return maxi(1, roundi(amount * (100 + bonus) * (100 - resist) / 10000.0))


## 先扣减伤和护盾，再判断致命一击。保命后按实际损血预览吸血、震退和击倒。
func survive(side: int, slot: int, move: Dictionary, target: Dictionary, damage: int) -> int:
	var entry: Dictionary = _slots[side][slot]
	if entry.id == "watch" and not entry.spent and target.hp*2 >= target.max_hp and damage >= target.hp:
		move.watch = true
		_line(move,"watch","保留1 HP")
		return target.hp-1
	return damage


func preview_guard(side: int, slot: int, user: Dictionary, move: Dictionary, shelter: bool) -> void:
	var entry: Dictionary = _slots[side][slot]
	var flask: bool = entry.id == "flask" and not entry.spent
	if not flask and not shelter: return
	var base: int = move.get("heal",0)
	var missing: int = user.max_hp-user.hp-base
	var heal := 0
	if flask:
		move.flask = true
		heal = mini(missing,roundi(user.max_hp*0.15))
		_line(move,"flask","回复%d HP" % heal if heal > 0 else "生命已满")
	if shelter:
		move.shelter = mini(missing-heal,roundi(user.max_hp*0.08))
		heal += move.shelter
	move.guard_heal = heal
	move.heal = base + heal
	if heal: move.description += " · 额外回%d HP" % heal


func prevent(side: int, active: Array, move: Dictionary, key: String) -> void:
	var foe: Dictionary = _slots[1-side][active[1-side]]
	if foe.id == "anchor" and key == "震退":
		move.prevented = foe.id
		_line(move, foe.id, "免疫震退")
	elif foe.id == "pearl" and not foe.spent and key in ["灼伤", "破绽"]:
		move.prevented = foe.id
		_line(move, foe.id, "净化" + key)


func _bud(slot: Dictionary, hp: int, maximum: int, damage: int) -> int:
	if slot.id != "bud" or slot.spent or hp * 2 <= maximum: return 0
	var left := hp - damage
	if left <= 0 or left * 2 > maximum: return 0
	return mini(maximum - left, roundi(maximum * 0.15))


func _energy(move: Dictionary, id: String, ep: int) -> void:
	move.ep_gain = mini(1, Battle.MAX_EP - ep)
	_line(move, id, "回复1 EP" if move.ep_gain > 0 else "EP已满")


func entry_bonus(side: int, slot: int) -> int:
	var entry: Dictionary = _slots[side][slot]
	return 15 if entry.id == "boots" and not entry.spent else 0


func preview_switch(side: int, slot: int, ep: int, move: Dictionary) -> void:
	var entry: Dictionary = _slots[side][slot]
	if entry.id in ["conch","pact"] and not entry.spent:
		_energy(move, entry.id, ep)
	elif entry_bonus(side,slot) > 0:
		move.bar_gain = entry_bonus(side,slot)
		_line(move, entry.id,"行动条+%d%%" % move.bar_gain)


func preview_attack(side: int, state: Dictionary, move: Dictionary, user: Dictionary, target: Dictionary, lethal := false) -> void:
	var own: Dictionary = _slots[side][state.active[side]]
	var foe: Dictionary = _slots[1-side][state.active[1-side]]
	if (own.id == "bell" and own.attacks % 3 == 2) or (own.id == "valve" and not own.spent and move.cost == 3):
		_energy(move, own.id, maxi(0, state.ep[side][state.active[side]] - move.cost))
	if own.id == "fin" and own.attacks == 0:
		var overflow := maxi(0, state.bars[side] - Battle.BAR_SIZE)
		var push := maxi(0, move.get("shift", 0))
		move.bar_gain = clampi(Battle.BAR_SIZE - overflow - push, 0, 15)
		_line(move, own.id, "行动条+%d%%" % move.bar_gain)
	if move.damage <= 0: return
	var recovery := _bud(foe, target.hp, target.max_hp, move.damage)
	if recovery > 0:
		move.target_heal = recovery
		_line(move, foe.id, "回复%d HP" % recovery)
	if foe.id == "thorn" and move.physical:
		# 先结算出招者本身的回复，再按实际扣血反弹，绝不击倒出招者。
		var hp: int = user.hp + move.get("heal", 0)
		var bounce := mini(hp - 1, roundi(move.damage * 0.1))
		if bounce > 0:
			move.reflected = bounce
			_line(move, foe.id, "反弹%d" % bounce)
			recovery = _bud(own, hp, user.max_hp, bounce)
			if recovery > 0:
				move.gear_heal = recovery
				_line(move, own.id, "回复%d HP" % recovery)
	if lethal and own.id == "surge" and not own.spent:
		# 先结算技能自疗与反伤。即使满血，第一次击倒仍会用掉本场机会。
		var after: int = mini(user.max_hp,user.hp+move.get("heal",0)) - move.get("reflected",0)
		move.gear_heal = mini(user.max_hp-after,roundi(user.max_hp*0.2))
		_line(move,own.id,"回复%d HP" % move.gear_heal if move.gear_heal > 0 else "生命已满")


func preview_cost(side: int, slot: int, move: Dictionary, user: Dictionary) -> void:
	# 护盾抵消伤害仍算命中，闪避才免去核心代价。
	var fury: bool = _slots[side][slot].id == "fury" and not move.get("evaded",false)
	if not fury and not move.has("sacrifice"): return
	var hp: int = mini(user.max_hp,user.hp+move.get("heal",0)) - move.get("reflected",0) + move.get("gear_heal",0)
	move.hp_cost = mini(hp-1,move.get("sacrifice",0))
	if fury:
		var cost := mini(hp-1-move.hp_cost,roundi(user.max_hp*0.05))
		move.hp_cost += cost
		_line(move,"fury","消耗%d HP" % cost)
	if move.hp_cost: move.description += " · 自损%d HP" % move.hp_cost


func _reflect(amount: int, user: Dictionary, boss: Boss, event: Dictionary) -> void:
	if boss == null or event.side == 0:
		user.hp -= amount
		return
	# 寄居蟹的反伤只打本体。沿用阶段转换，同时恢复玩家选中的部位及联防值。
	var part := boss.part
	boss.select_part(Boss.BODY)
	var notice := boss.take_hit(amount)
	boss.select_part(part)
	if not notice.is_empty(): event.text += "  " + notice


## 只在行动成功、招式自疗完成后调用。此时实际场上队员可能已变，仍按行动前的槽位记账。
func settle(active: Array, move: Dictionary, event: Dictionary, user: Dictionary, target: Dictionary,
		initial_hp: int, battle: Battle, boss: Boss) -> void:
	var side: int = event.side
	for key in RESULT_KEYS:
		if move.has(key): event[key] = move[key]
	if move.has("ep_gain"): battle.recover_ep(side, move.ep_gain)
	if move.kind == "switch":
		if move.has("ep_gain") or move.has("bar_gain"): _slots[side][move.slot].spent = true
		return
	if move.has("bar_gain"): battle.shift_bar(side, move.bar_gain)
	var dealing: Dictionary = stats[side][active[side]]
	if move.has("guard_heal"):
		if move.has("flask"): _slots[side][active[side]].spent = true
		if move.has("shelter"): event.shelter = move.shelter
		user.hp += move.guard_heal
		event.heal = move.heal
		if move.guard_heal: event.text += "  防御回复%d HP。" % move.guard_heal
	dealing.healing += maxi(0, user.hp - initial_hp)
	if move.kind != "attack": return
	var receiving: Dictionary = stats[1-side][active[1-side]]
	var own: Dictionary = _slots[side][active[side]]
	var foe: Dictionary = _slots[1-side][active[1-side]]
	own.attacks += 1
	dealing.damage += event.damage
	receiving.taken += event.damage
	if event.ko: dealing.kos += 1
	if own.id == "valve" and move.cost == 3 and move.has("ep_gain"): own.spent = true
	if move.has("shade"): foe.spent = true
	if move.has("watch"):
		foe.spent = true
		event.watch = true
		event.text += "  保留1 HP。"
	if foe.id == "plate" and not move.get("evaded", false): foe.spent = true
	if move.get("prevented", "") == "pearl": foe.spent = true
	if move.has("target_heal"):
		foe.spent = true
		target.hp += move.target_heal
		receiving.healing += move.target_heal
	if move.has("reflected"):
		_reflect(move.reflected, user, boss, event)
		receiving.damage += move.reflected
		dealing.taken += move.reflected
	if move.has("gear_heal"):
		own.spent = true
		user.hp += move.gear_heal
		dealing.healing += move.gear_heal
	if move.has("hp_cost"):
		event.hp_cost = mini(user.hp-1,move.hp_cost)
		user.hp -= event.hp_cost
		dealing.taken += event.hp_cost
		dealing.hp_cost += event.hp_cost
		if event.hp_cost: event.text += "  自损%d HP。" % event.hp_cost
