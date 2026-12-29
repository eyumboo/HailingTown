extends RefCounted
## 只读场上公开信息。玩家自动行动不会消耗道具、捕获或逃跑。
const Ultimate = preload("ultimate.gd")
const Battle = preload("battle.gd")
const Whale = preload("whale.gd")
const Reactor = preload("reactor.gd")
const Beetle = preload("beetle.gd")
const Medusa = preload("medusa.gd")
const SkyBoss = preload("sky_boss.gd")
const OrchidBoss = preload("orchid_boss.gd")
const HourBoss = preload("hour_boss.gd")

var changes := 0
var cooldown := 0
var heals := [0,0]
var _exchange := 0
var _player_auto := false


func _init(size: int) -> void:
	changes = size-1


func record(event: Dictionary) -> void:
	_exchange = 0 if event.ko or event.kind in ["switch","relay"] or event.has("broken_part") else _exchange+1
	if event.get("ultimate",false) and event.kind == "support":
		heals[event.side] += 1
	if event.side != 0: return
	_player_auto = false
	if event.kind in ["switch","relay"]:
		changes -= 1
		cooldown = 2
	elif event.kind == "attack":
		cooldown = maxi(0,cooldown-1)


## 镜像长局中，双方若都选回血攻击，实际减少的总血量等于伤害减去回血。
## 能直接击倒时仍按伤害优先。仅用于自动选招，不改变任何招式或费用。
func _progress(move: Dictionary, hp: int, duel: bool) -> int:
	if not duel or move.damage >= hp: return move.damage
	return move.damage - move.get("heal",0)


func _pressure(d, side: int) -> Dictionary:
	var options: Array = d._choices(side)
	# 只处理普通训练师的双自动长局。手动选招、远征和副本沿用原有策略。
	var duel: bool = (side == 0 or _player_auto) and not d._dive and d._vault.is_empty()
	var state: Dictionary = d._battle.state()
	var foe: Dictionary = d._teams[1-side][state.active[1-side]]
	var best := -1
	var guard := -1
	var cheap := -1
	var progress := -1
	for i in mini(4,options.size()):
		var move: Dictionary = options[i]
		if not move.enabled: continue
		if move.kind == "guard": guard = i
		if move.kind != "attack": continue
		if cheap < 0 or move.cost < options[cheap].cost: cheap = i
		var score := _progress(move,foe.hp,duel)
		if best < 0 or score > progress or (score == progress and move.cost < options[best].cost):
			best = i
			progress = score
	if d._awakening.charge[side] == Ultimate.MAX_CHARGE:
		var ult: Dictionary = d.ultimate(side)
		if ult.get("enabled",false) and ult.kind == "attack" and _progress(ult,foe.hp,duel) > progress:
			return d.resolve_ultimate(side)
	if duel and guard >= 0 and progress < foe.hp:
		# 空能时直接回防，避免退回常规策略重新选中刚排除的治疗招。
		if best < 0: return d.resolve(side,guard)
		# 防御只挡一击。没有免费攻击时，攒够两击再用低费招破防。
		if foe.guard and d._teams[side][state.active[side]].guard and options[cheap].cost > 0:
			var ep: int = state.ep[side][state.active[side]]
			var need: int = options[cheap].cost * 2
			if need <= Battle.MAX_EP: return d.resolve(side,guard if ep < need else cheap)
	return d.resolve(side,best) if best >= 0 else {}


func reserve(d, side: int) -> int:
	var state: Dictionary = d._battle.state()
	var foe: Dictionary = d._teams[1-side][state.active[1-side]]
	var best := -1
	var best_score := -INF
	for slot in d._teams[side].size():
		var unit: Dictionary = d._teams[side][slot]
		if slot == state.active[side] or unit.hp <= 0: continue
		var score: float = d._coverage(d._moves[side][slot],foe.element) - d.multiplier(foe.element,unit.element)
		score += 0.45*unit.hp/unit.max_hp + 0.04*state.ep[side][slot]
		if d._awakening.charge[side] >= Ultimate.MAX_CHARGE and unit.get("level",1) >= Ultimate.LEVEL:
			if Ultimate.DATA.has(unit.id): score += 0.65
		if score > best_score:
			best_score = score
			best = slot
	return best


## 普通招式可收尾时保留整队能量。按实际缺口估计治疗、回能和队伍增益。
func _awaken(d, side: int, chosen: Dictionary, hp: int) -> bool:
	if d._awakening.charge[side] < Ultimate.MAX_CHARGE: return false
	var move: Dictionary = d.ultimate(side)
	if not move.get("enabled",false): return false
	var regular: int = chosen.get("damage",0)
	if regular >= hp: return false
	if move.kind == "support":
		if heals[side] >= d._teams[side].size(): return false
		var u: Dictionary = d._teams[side][d._battle.state().active[side]]
		var aura: Dictionary = d._awakening.field.effects[side]
		if not move.cleared.is_empty() or (u.hp*3 <= u.max_hp and move.heal > 0): return true
		if move.has("stars") and not aura.has("stars"): return true
		if move.has("wall") and not aura.has("wall"): return true
		if move.has("regen") and not aura.has("regen") and move.total_heal > 0: return true
		var shield := maxi(0,move.get("ward_value",0)-d._tactics.effects[side].get("护盾",0))
		var value: int = move.total_heal + shield + move.get("total_ep",0)*9
		if move.family == "ex50" and move.ep_gain >= 2: return true
		return value >= maxi(25,regular)
	if move.damage >= hp: return true
	if move.damage <= 0: return false
	var benefit: int = move.damage+move.heal+absi(move.get("shift",0))/2 + 6*move.get("ep_drain",0)
	benefit += move.get("bar_gain",0)/2 + move.get("ward_value",0) + move.get("total_ep",0)*5
	if move.has("seal") or move.get("dodge",false): benefit += 20
	return benefit > regular + move.get("hp_cost",0)/2


func _boss_target(boss) -> int:
	if boss is HourBoss: return boss.auto_target()
	if boss is Medusa:
		if boss.parts[Medusa.ECHO].hp > 0: return Medusa.ECHO
		return Medusa.ARM if boss.parts[Medusa.ARM].hp > 0 else 0
	if boss is Whale:
		if boss.parts[1].hp > 0: return 1
		return 0
	if boss is Reactor or boss is Beetle or boss is SkyBoss or boss is OrchidBoss:
		for part in [1,2]:
			if boss.parts[part].hp > 0: return part
		return 0
	if boss.parts[2].hp > 0: return 2
	return 0


## 满槽时，残血或缺 EP 的出战者可把行动机会让给能立即使用觉醒的健康伙伴。
## 沿用普通 AI 的换人次数、冷却和接力限制，不抢走已能完成击倒的行动。
func _trainer(d) -> Dictionary:
	var index: int = d.choose_ai()
	if index < 0: return {}
	if d._mode not in [d.Mode.TRAINER,d.Mode.WILD] or d._warden or d._awakening.charge[1] < Ultimate.MAX_CHARGE:
		return d.resolve(1,index)
	var state: Dictionary = d._battle.state()
	var victim: Dictionary = d._teams[0][state.active[0]]
	var user: Dictionary = d._teams[1][state.active[1]]
	var choices: Array = d.options(1)
	if _awaken(d,1,choices[index],victim.hp): return d.resolve_ultimate(1)
	var can_change: bool = d._switches_left > 0 and d._switch_cooldown == 0 and choices[4].enabled
	var weak: bool = user.hp*3 <= user.max_hp or state.ep[1][state.active[1]] < 2
	if can_change and weak and choices[index].get("damage",0) < victim.hp:
		var slot := reserve(d,1)
		var partner: Dictionary = d._teams[1][slot]
		if partner.id in Ultimate.DATA and partner.level >= Ultimate.LEVEL and partner.hp*2 > partner.max_hp:
			var better: bool = d._matchup(slot,state.active[0]) >= d._matchup(state.active[1],state.active[0])
			var useful: bool = partner.id != "tide" or user.hp*3 <= user.max_hp
			if better and useful:
				var relay: Dictionary = d._ai_relay(slot)
				if relay.enabled: return d._commit_special(relay)
				return d.resolve(1,4,slot)
	return d.resolve(1,index)


func act(d, side: int) -> Dictionary:
	var event := _act(d,side)
	# record 也接收手动操作，只有实际通过自动入口结算后才标记本次行动。
	if side == 0 and not event.is_empty(): _player_auto = true
	return event


func _act(d, side: int) -> Dictionary:
	if _exchange >= 24 and d._mode == d.Mode.TRAINER and not d._warden:
		var direct := _pressure(d,side)
		if not direct.is_empty(): return direct
	if side == 1: return _trainer(d)
	var state: Dictionary = d._battle.state()
	var user: Dictionary = d._teams[0][state.active[0]]
	var foe: Dictionary = d._teams[1][state.active[1]]
	var hp: int = foe.hp
	if d._boss:
		d.select_part(_boss_target(d._boss))
		hp = d._boss.parts[d._boss.part].hp
	var slot := reserve(d,0)
	var options: Array = d._choices(0,slot)
	var pick := -1
	var guard := -1
	var best := -INF
	for i in 4:
		var move: Dictionary = options[i]
		if not move.enabled: continue
		if move.kind == "guard":
			guard = i
			continue
		var score: float = move.damage + move.get("heal",0) + move.get("gear_heal",0)
		score += d._tactics.ai_value(0,move) - move.get("hp_cost",0) - move.get("reflected",0)
		if move.damage >= hp: score = 10000-move.cost
		if score > best:
			best = score
			pick = i
	if pick == -1: pick = guard
	if pick == -1: return {}
	var chosen: Dictionary = options[pick]
	if _awaken(d,0,chosen,hp): return d.resolve_ultimate()
	if chosen.get("damage",0) < hp:
		if d._boss and d._boss.charging and guard >= 0 and not user.guard and d.forecast()[0] == 1:
			return d.resolve(0,guard)
		if slot >= 0 and changes > 0 and cooldown == 0 and options[4].enabled:
			var other: Dictionary = d._teams[0][slot]
			var advantage: float = d._coverage(d._moves[0][slot],foe.element)-d._coverage(d._moves[0][state.active[0]],foe.element)
			var danger: bool = user.hp*3 <= user.max_hp or d.multiplier(foe.element,user.element) > 1.0
			if (danger or advantage > 0.0) and other.hp*2 > other.max_hp and advantage >= 0.0:
				if d.special("relay",slot).enabled: return d.resolve_special("relay",slot)
				if advantage > 0.0: return d.resolve(0,4,slot)
	return d.resolve(0,pick)
