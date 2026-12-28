extends RefCounted
## 远征强化只存在于本场快照和结算，不修改原个体或装备次数。
const Battle = preload("battle.gd")
const IDS := ["tide","cell","breaker","nerve","shell","hunter","pulse","edge"]
const EXTRA := ["sparkle","ram","surge","shelter","gust","focus"]
var keys: Array[String] = []
var shell_used: Array[bool] = []
var pulse_used: Array[bool] = []
var ram_used: Array[bool] = []
var difficulty := 0
var _base_speed: Array[int] = []


func _init(boons: Array, tier: int = 0) -> void:
	difficulty = clampi(tier,0,2)
	for key in boons:
		if key is String and (key in IDS or key in EXTRA) and key not in keys: keys.append(key)


## 护卫等级由航线决定，这里只提高战斗副本的攻防，不重算等级或原始生命。
func strengthen(unit: Dictionary) -> void:
	if difficulty == 0: return
	for index in [1,2,3,4]:
		unit.stats[index] = roundi(unit.stats[index]*(1.0+0.04*difficulty))


func start(team: Array, battle: Battle) -> void:
	for unit in team:
		_base_speed.append(unit.speed)
		shell_used.append(false)
		pulse_used.append(false)
		ram_used.append(false)
	if "cell" in keys: battle.boost_initial_ep(0,1)
	sync_speed(team,battle)


## 速度基准已包含羽毛。每次从基准重算，治疗或复活跨过阈值时不会残留加速。
func speed_for(slot: int, hp: int, maximum: int) -> int:
	var speed := _base_speed[slot]
	if "nerve" in keys and hp > 0 and hp*10 < maximum*3:
		speed = mini(Battle.BAR_SIZE,roundi(speed*1.4))
	return speed


func sync_speed(team: Array, battle: Battle) -> void:
	if "nerve" not in keys: return
	for slot in team.size():
		var unit: Dictionary = team[slot]
		var speed := speed_for(slot,unit.hp,unit.max_hp)
		if speed == unit.speed: continue
		unit.speed = speed
		unit.stats[5] = speed
		battle.set_speed(0,slot,speed)


func entry_heal(target: Dictionary, other_heal := 0) -> int:
	if "tide" not in keys or target.hp <= 0: return 0
	return clampi(target.max_hp-target.hp-other_heal,0,roundi(target.max_hp*0.15))


func entry_speed(slot: int, target: Dictionary, regen := false) -> int:
	var heal := entry_heal(target)+(roundi(target.max_hp*0.08) if regen else 0)
	return speed_for(slot,target.hp+heal,target.max_hp)


func special_speed(team: Array, active: int, move: Dictionary, regen := false) -> int:
	var slot: int = move.slot if move.kind == "relay" else active
	var unit: Dictionary = team[slot]
	var heal: int = move.heal if slot == move.slot else 0
	if move.item == "group": heal = move.heals[slot]
	if regen: heal += roundi(unit.max_hp*0.08)
	return speed_for(slot,unit.hp+heal,unit.max_hp)


func discount(slot: int, move: Dictionary) -> void:
	if "pulse" not in keys or pulse_used[slot]: return
	move.pulse = true
	move.cost = maxi(0,move.cost-1)


## 装备后、屏障前计算。穿甲与利刃分别乘算，同名强化不叠加，最终仍服从首领固定伤害上限。
func adjust(side: int, slot: int, move: Dictionary, damage: int, part_hit: bool, full_ep := false) -> int:
	if damage <= 0: return damage
	if side == 1:
		if "shell" not in keys or shell_used[slot]: return damage
		move.shell = true
		return maxi(1,roundi(damage*0.6))
	var rate := 1.12 if "edge" in keys else 1.0
	if part_hit and "breaker" in keys: rate *= 1.35
	if part_hit and "ram" in keys and not ram_used[slot]:
		move.ram = true
		rate *= 1.5
	if full_ep and "surge" in keys:
		move.surge = true
		rate *= 1.2
	if move.get("signature",false) and "focus" in keys:
		move.focus = true
		rate *= 1.18
	return roundi(damage*rate)


## 按技能自疗、反伤、装备和远征击倒回复的结算顺序预测下一步速度。
func preview_action(slot: int, unit: Dictionary, move: Dictionary, lethal: bool, regen := false) -> int:
	var hp: int = mini(unit.max_hp,unit.hp+move.get("heal",0))
	hp += move.get("gear_heal",0) - move.get("reflected",0) - move.get("hp_cost",0)
	if lethal and "hunter" in keys:
		move.boon_heal = clampi(unit.max_hp-hp,0,roundi(unit.max_hp*0.2))
		hp += move.boon_heal
	if regen: hp += roundi(unit.max_hp*0.08)
	return speed_for(slot,hp,unit.max_hp)


func settle(team: Array, stats: Array, slot: int, move: Dictionary, event: Dictionary, battle: Battle) -> void:
	if move.has("ram") and event.damage > 0:
		ram_used[slot] = true
		event.ram = true
		event.text += "  首次破部强化"
	for key in ["surge","focus"]:
		if move.has(key): event[key] = true
	if move.has("shell"):
		shell_used[slot] = true
		event.shell = true
		event.text += "  首击减伤"
	if move.has("pulse"):
		pulse_used[slot] = true
		event.pulse = true
		event.text += "  专属省能"
	if move.get("boon_heal",0) > 0:
		var receiver: int = move.slot if move.kind == "switch" else slot
		var unit: Dictionary = team[receiver]
		var heal := mini(move.boon_heal,unit.max_hp-unit.hp)
		unit.hp += heal
		stats[receiver].healing += heal
		event.boon_heal = heal
		event.text += "  %s回复%d HP。" % [unit.name,heal]
	sync_speed(team,battle)
