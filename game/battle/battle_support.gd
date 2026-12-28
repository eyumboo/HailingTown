extends "gear_effects.gd"
## 与装备共用本场的槽位、治疗统计和免疫次数。预览只构造本次行动，提交前重新核对。
const Relay = preload("relay.gd")
const Tactics = preload("tactics.gd")
const Supplies = preload("../core/supplies.gd")
const DiveBoons = preload("dive_boons.gd")
const ITEMS := ["potion","revive","tonic","group","cleanse"]
var bag: Dictionary = {}
var relay_used := [[],[]]


func register(side: int, unit: Dictionary, adventure: bool) -> void:
	super.register(side, unit, adventure)
	relay_used[side].append(false)


func in_stock(key: String) -> bool:
	return not bag.is_read_only() and Supplies.count(bag,key) > 0


func bell_name(key: String) -> String:
	return "潮铃" if key == "" else Supplies.name_of(key)


func preview(kind: String, slot: int, side: int, team: Array, battle: Battle, tactics: Tactics,
		blocked: String, dive: DiveBoons = null, regen := false) -> Dictionary:
	var state := battle.state()
	var active: int = state.active[side]
	var source: Dictionary = team[active]
	var key := Relay.selected(source) if kind == "relay" else ""
	var data := Relay.info(key)
	var move := {
		"name": data.name if kind == "relay" else Supplies.name_of(kind),
		"info":data.desc if kind == "relay" else Supplies.DATA.get(kind,{}).get("desc",""),
		"cost":data.cost, "enabled":false, "reason":blocked,
		"kind":"relay" if kind == "relay" else "item", "slot":slot, "from_slot":active,
		"relay":key, "item":"" if kind == "relay" else kind, "side":side,
		"bar":Battle.ENTRY_BAR, "retreat":0, "heal":0, "self_heal":0, "ep_gain":0,
		"guard":false, "buffs":{}, "debuff":"", "forecast":[], "heals":[], "total_heal":0, "cleared":[],
	}
	if not blocked.is_empty(): return move
	if kind != "relay" and (kind not in ITEMS or side != 0):
		move.reason = "不可使用的道具"
	elif kind != "cleanse" and (source.get("bell_bound",false) or not source.get("seal","").is_empty()):
		move.reason = "受束缚，须先行动解开"
	elif slot < 0 or slot >= team.size():
		move.reason = "请选择队伍成员"
	elif kind == "relay":
		if key.is_empty(): move.reason = "未掌握接力"
		elif relay_used[side][active]: move.reason = "本场已接力"
		elif slot == active: move.reason = "请选择后备伙伴"
		elif team[slot].hp <= 0: move.reason = "伙伴已倒下"
		elif state.ep[side][active] < Relay.COST: move.reason = "EP 不足"
		else: _relay(move, source, team[slot], state, tactics, dive)
	else:
		_item(move, team, tactics)
	move.enabled = move.reason.is_empty()
	if move.enabled and side == 0:
		var speed := dive.special_speed(team,active,move,regen) if dive else 0
		move.forecast = battle.forecast_special(slot if kind == "relay" else active, move.bar, move.retreat, speed)
	return move


func _item(move: Dictionary, team: Array, tactics: Tactics) -> void:
	var target: Dictionary = team[move.slot]
	if not in_stock(move.item):
		move.reason = "道具不足"
	elif move.item == "cleanse":
		if move.slot != move.from_slot:
			move.reason = "只能净化出战伙伴"
			return
		for key in Tactics.DEBUFFS:
			if tactics.effects[move.side].has(key): move.cleared.append(key)
		if target.get("bell_bound",false): move.cleared.append("钟链")
		if target.get("seal","") == "roots": move.cleared.append("根笼")
		if target.get("seal","") == "night": move.cleared.append("夜幕")
		if move.cleared.is_empty(): move.reason = "没有可净化的负面状态"
		else: move.info = "清除%s的%s，保留增益" % [target.name,"、".join(move.cleared)]
		return
	elif move.item == "revive":
		if target.hp != 0: move.reason = "只能复活倒下的伙伴"
		else: move.heal = ceili(target.max_hp * 0.5)
	elif target.hp <= 0: move.reason = "伙伴已倒下，请用复活药"
	elif move.item == "group":
		var members := 0
		for unit: Dictionary in team:
			var amount := mini(40,unit.max_hp-unit.hp) if unit.hp > 0 else 0
			move.heals.append(amount)
			move.total_heal += amount
			if amount > 0: members += 1
		move.heal = move.heals[move.slot]
		if members == 0: move.reason = "存活伙伴生命已满"
		else: move.info = "全队存活伙伴各回最多40 HP，%d只共回%d HP" % [members,move.total_heal]
		return
	elif target.hp >= target.max_hp: move.reason = "生命已满"
	else: move.heal = mini(150 if move.item == "tonic" else 50,target.max_hp-target.hp)
	if move.reason.is_empty():
		move.total_heal = move.heal
		move.info = "%s回复%d HP，使用者留场，行动条50%%" % [target.name, move.heal]


func _relay(move: Dictionary, source: Dictionary, target: Dictionary, state: Dictionary,
		tactics: Tactics, dive: DiveBoons) -> void:
	var side: int = move.side
	var ep: int = state.ep[side][move.slot]
	# 主动接力同样可以触发潮汐贝壳，先结算其首次入场，再按剩余空位计算回能。
	var entry := {}
	preview_switch(side,move.slot,ep,entry)
	if entry.has("ep_gain"):
		move.conch = true
		move.ep_gain = entry.ep_gain
	if entry.has("bar_gain"):
		move.bar_gain = entry.bar_gain
		move.bar += entry.bar_gain
	if entry.has("gear_lines"): move.gear_lines = entry.gear_lines
	var effect := ""
	match move.relay:
		"gust": move.bar += 20
		"flow": move.ep_gain += 2
		"shield": move.buffs["护盾"] = 18
		"mend": move.heal = 35
		"cover": move.guard = true
		"charge":
			move.ep_gain += 1
			move.buffs["蓄势"] = 1
		"focus":
			move.bar += 10
			move.buffs["凝神"] = 1
		"strike": move.buffs["反击"] = 1
		"armor": move.buffs["坚甲"] = 2
		"watch":
			move.heal = 15
			move.buffs["警戒"] = 1
		"embers": effect = "灼伤"
		"expose": effect = "破绽"
		"undertow":
			move.bar += 8
			effect = "震退"
		"roots":
			move.heal = 20
			move.self_heal = mini(20,source.max_hp-source.hp)
		"pass":
			move.guard = source.guard
			move.buffs = tactics.baton(side)
			move.buffs["护盾"] = maxi(6,move.buffs.get("护盾",0))
	var sender: Dictionary = _slots[side][move.from_slot]
	if sender.id == "coil" and not sender.spent:
		move.coil = true
		_line(move,"coil","接手者回复1 EP" if ep+move.ep_gain < Battle.MAX_EP else "接手者EP已满")
		move.ep_gain += 1
	if sender.id == "echo":
		var echo := mini(source.max_hp-source.hp-move.self_heal,roundi(source.max_hp*0.15))
		move.self_heal += echo
		_line(move,"echo","退场回复%d HP" % echo if echo else "生命已满")
	if dive and side == 0:
		move.boon_heal = dive.entry_heal(target,move.heal)
		move.heal += move.boon_heal
		if "gust" in dive.keys:
			move.gust = mini(15,Battle.BAR_SIZE-move.bar)
			move.bar += move.gust
	var heals: bool = move.heal > 0
	var energizes: bool = move.ep_gain > 0
	move.heal = mini(move.heal,target.max_hp-target.hp)
	move.ep_gain = mini(move.ep_gain,Battle.MAX_EP-ep)
	if not effect.is_empty():
		prevent(side,state.active,move,effect)
		if not move.has("prevented"):
			if effect == "震退": move.retreat = mini(18,state.bars[1-side])
			else: move.debuff = effect
	var details := PackedStringArray(["%s入场，行动条%d%%" % [target.name,move.bar]])
	if move.heal > 0: details.append("回%d HP" % move.heal)
	elif heals: details.append("生命已满")
	if move.self_heal > 0: details.append("退场回%d HP" % move.self_heal)
	if move.ep_gain > 0: details.append("+%d EP" % move.ep_gain)
	elif energizes: details.append("EP已满")
	if move.guard: details.append("防御减半")
	for status in move.buffs:
		if move.relay == "pass" or status == "护盾":
			details.append("%s%d" % [status,move.buffs[status]])
		else:
			match status:
				"坚甲": details.append("两次受击减伤15%")
				"蓄势": details.append("下次耗能≥3 EP增伤18%")
				"凝神": details.append("下次特攻增伤15%")
				"反击": details.append("下次攻击增伤20%")
				"警戒": details.append("受伤后下一击增伤20%")
	if move.has("prevented"): details.append(effect+"无效")
	elif effect == "灼伤": details.append("敌方灼伤，后两次攻击伤害降低15%")
	elif effect == "破绽": details.append("敌方破绽，后两次受击伤害提高15%")
	elif effect == "震退": details.append("敌方退%d%%" % move.retreat)
	move.info = " · ".join(details)


## 仅在当前选择有效且时钟成功扣费后写入。道具治疗按实际受益槽位计数，不登记为参战。
func commit(move: Dictionary, team: Array, battle: Battle, tactics: Tactics) -> Dictionary:
	var side: int = move.side
	var source: Dictionary = team[move.from_slot]
	var target: Dictionary = team[move.slot]
	var event := {
		"kind":move.kind, "side":side, "name":move.name, "element":target.element,
		"damage":0, "multiplier":1.0, "ko":false, "replaced":false, "text":"",
		"slot":move.slot, "from_slot":move.from_slot, "cost":move.cost,
		"heal":move.heal, "self_heal":move.self_heal, "ep_gain":move.ep_gain,
		"bar":move.bar, "retreat":move.retreat, "item":move.item, "relay":move.relay,
	}
	if move.kind == "item":
		if not battle.use_item(side): return {}
		bag[move.item] -= 1
		event.total_heal = move.total_heal
		if move.item == "group":
			event.heals = move.heals
			for i in team.size():
				team[i].hp += move.heals[i]
				stats[side][i].healing += move.heals[i]
			event.text = "%s使用%s，全队共回复%d HP。" % [source.name,move.name,move.total_heal]
			return event
		if move.item == "cleanse":
			for key in Tactics.DEBUFFS: tactics.effects[side].erase(key)
			target.erase("seal")
			target.erase("bell_bound")
			event.cleared = move.cleared
			event.text = "%s使用%s，清除%s。" % [source.name,move.name,"、".join(move.cleared)]
			return event
		event.text = "%s使用%s，%s%s，回复%d HP。" % [source.name,move.name,target.name,
				"重新站起" if move.item == "revive" else "恢复体力",move.heal]
	else:
		if not battle.switch_to(side,move.slot,move.cost,move.bar): return {}
		relay_used[side][move.from_slot] = true
		source.guard = false
		target.guard = move.guard
		tactics.enter_relay(side,move.buffs,move.debuff)
		battle.recover_ep(side,move.ep_gain)
		if move.retreat: battle.shift_bar(1-side,-move.retreat)
		if move.has("coil"): _slots[side][move.from_slot].spent = true
		if move.has("conch") or move.has("bar_gain"): _slots[side][move.slot].spent = true
		if move.has("bar_gain"): event.bar_gain = move.bar_gain
		if move.has("gust"): event.gust = move.gust
		if move.has("boon_heal"): event.boon_heal = move.boon_heal
		if move.get("prevented","") == "pearl":
			_slots[1-side][battle.state().active[1-side]].spent = true
		if move.has("gear_lines"): event.gear_lines = move.gear_lines
		event.text = "%s使出%s，%s。" % [source.name,move.name,move.info]
		source.hp += move.self_heal
		stats[side][move.from_slot].healing += move.self_heal
	target.hp += move.heal
	stats[side][move.slot].healing += move.heal
	return event
