extends RefCounted
## 只在本场战斗保存的两侧状态。普通换人和倒下均清掉离场者的状态。
const Battle = preload("battle.gd")
const ORBITS := ["穿甲","双击","汲取","防御","追风"]
const CHARGE_NAMES := {"sun01":"怒气","sun08":"冰酿","sun09":"散羽","sun10":"电珠","sun12":"镜羽","sun16":"蓄剪"}
const FAMILY := {
	"sun01":"蓄势",
	"sun02":"坚甲",
	"sun03":"破绽",
	"sun04":"追风",
	"sun05":"坚甲",
	"sun06":"净潮",
	"sun07":"凝神",
	"sun08":"灼伤",
	"sun09":"破绽",
	"sun10":"凝神",
	"sun11":"蓄势",
	"sun12":"凝神",
	"sun13":"破绽",
	"sun14":"警戒",
	"sun15":"坚甲",
	"sun16":"蓄势",
	"sun17":"追风",
	"sun18":"警戒",
	"sun19":"追风",
	"sun20":"护盾",
	"bud01":"追风",
	"bud02":"警戒",
	"bud03":"凝神",
	"bud04":"震退",
	"bud05":"灼伤",
	"bud06":"蓄势",
	"bud07":"破绽",
	"bud08":"护盾",
	"bud09":"凝神",
	"bud10":"坚甲",
	"bud11":"震退",
	"bud12":"破绽",
	"sky01":"灼伤",
	"sky02":"震退",
	"sky03":"净潮",
	"sky04":"凝神",
	"sky05":"护盾",
	"sky06":"破绽",
	"sky07":"破绽",
	"sky08":"蓄势",
	"sky09":"坚甲",
	"sky10":"震退",
	"sky11":"追风",
	"sky12":"追风",
	"sky13":"坚甲",
	"sky14":"凝神",
	"sky15":"蓄势",
	"sky16":"护盾",
	"sky17":"震退",
	"sky18":"警戒",
	"sky19":"警戒",
	"sky20":"净潮",
	"bay01":"灼伤",
	"bay02":"护盾",
	"bay03":"坚甲",
	"bay04":"蓄势",
	"bay05":"坚甲",
	"bay06":"追风",
	"bay07":"破绽",
	"bay08":"凝神",
	"bay09":"破绽",
	"bay10":"警戒",
	"ember":"灼伤", "tide":"净潮", "reed":"震退", "crag":"坚甲",
	"lamp":"灼伤", "oat":"护盾", "ray":"追风", "spark":"震退",
	"ex01":"护盾", "ex14":"警戒", "ex16":"追风", "ex29":"警戒", "ex50":"蓄势",
	"ex06":"凝神", "ex07":"追风", "ex10":"警戒", "ex25":"震退", "ex31":"坚甲",
	"ex11":"破绽", "ex18":"蓄势", "ex26":"破绽", "ex38":"净潮", "ex42":"破绽",
	"ex02":"灼伤", "ex03":"蓄势", "ex04":"坚甲", "ex05":"灼伤", "ex08":"震退",
	"ex09":"破绽", "ex12":"净潮", "ex13":"警戒", "ex15":"护盾", "ex17":"追风",
	"ex19":"坚甲", "ex20":"震退", "ex21":"凝神", "ex22":"净潮", "ex23":"护盾",
	"ex24":"破绽", "ex27":"追风", "ex28":"蓄势", "ex30":"追风", "ex32":"坚甲",
	"ex33":"警戒", "ex34":"震退", "ex35":"蓄势", "ex36":"凝神", "ex37":"警戒",
	"ex39":"追风", "ex40":"护盾", "ex41":"破绽", "ex43":"凝神", "ex44":"震退",
	"ex45":"破绽", "ex46":"蓄势", "ex47":"警戒", "ex48":"净潮", "ex49":"破绽",
}
# 2 EP 战术的威力以 24 为基准。给慢速蓄势和双攻留起手机会，收窄破绽连攻与续盾的收益。
const POWER := {
	"ex35":28,"ex28":28,"ex50":28,
	"lamp":27,"ex03":27,"ex04":27,"ex44":27,"ex18":27,"ex39":27,"ex19":26,"ex43":26,
	"ex41":22,"ex45":22,"ex23":22,"ex40":21,"ex49":21,
}
const TEXT := {
	"灼伤":"灼伤 · 敌方后2次攻击−15%",
	"净潮":"净潮 · 解灼伤与破绽，护盾补至6",
	"震退":"震退 · 敌方行动条最多退18%",
	"坚甲":"坚甲 · 后2次受击减伤15%",
	"护盾":"获得10点护盾，不叠加",
	"追风":"追风 · 自身行动条+12%",
	"警戒":"警戒 · 受伤后下一击+20%",
	"蓄势":"蓄势 · 下次消耗≥3 EP的攻击+18%",
	"凝神":"凝神 · 下次特攻+15%",
	"破绽":"破绽 · 敌方后2次受击+15%",
}
const DEBUFFS := ["灼伤","破绽"]
const OFFENSE := ["灼伤","蓄势","凝神","反击"]
const DEFENSE := ["坚甲","破绽"]
# 持续次数按对应的攻击或受击计算，防御和选招等待不扣次数。
const RATE := {"灼伤":-15, "蓄势":18, "凝神":15, "反击":20, "坚甲":-15, "破绽":15}
var effects: Array[Dictionary] = [{},{}]


static func teach(id: String, moves: Array) -> void:
	# 沿用索引 1 本系招式的名称、消耗与物特类型，配招后按招式数据识别。
	if FAMILY.has(id):
		var key: String = FAMILY[id]
		moves[1].power = POWER.get(id,24)
		moves[1].tactic = key
		moves[1].description = TEXT[key]
	for move: Dictionary in moves:
		if move.has("description"): continue
		if move.kind == "guard":
			move.description = "下次受击减半，换人解除"
		elif move.get("signature",false):
			move.description = move.info
		else:
			move.description = "%s攻击 · 威力%d" % ["物理" if move.physical else "特殊", move.power]


func clear(side: int) -> void:
	effects[side].clear()


## 先取出可传递的战术增益。个体专属、装备次数和灼伤等负面效果均不接力。
func baton(side: int) -> Dictionary:
	var result := {}
	for key in ["护盾","坚甲","蓄势","凝神","反击","警戒"]:
		if effects[side].has(key): result[key] = effects[side][key]
	return result


func enter_relay(side: int, buffs: Dictionary, debuff: String) -> void:
	clear(side)
	effects[side].merge(buffs)
	if debuff in DEBUFFS: effects[1-side][debuff] = 2


func labels(side: int, unit: Dictionary, active: bool) -> Array[String]:
	var result: Array[String] = []
	if not active or unit.hp <= 0: return result
	var charge: int = unit.get("amber_charge",0)
	if unit.get("id") == "sun18" and unit.get("level",1)>=5:
		result.append("星曜·"+ORBITS[charge%ORBITS.size()])
	elif charge>0 and CHARGE_NAMES.has(unit.get("id")):
		result.append(CHARGE_NAMES[unit.id]+str(charge))
	if unit.guard: result.append("防御1")
	if unit.get("seal","") == "night": result.append("夜幕1")
	if unit.get("seal","") == "roots": result.append("根笼1")
	if unit.get("bell_bound",false): result.append("钟链1")
	for key in effects[side]:
		result.append("%s%d" % [key, effects[side][key]])
	if unit.get("evade",false): result.append("闪避1")
	if unit.get("charged",false): result.append("蓄雷1")
	if unit.get("ward",0) > 0: result.append("护层%d" % unit.ward)
	if unit.get("rock",0) > 0: result.append("岩甲%d" % unit.rock)
	if unit.get("dew",0) > 0: result.append("星露%d" % unit.dew)
	return result


func _applies(key: String, move: Dictionary) -> bool:
	if key == "蓄势": return move.cost >= 3
	if key == "凝神": return not move.physical
	return true


func factor(side: int, move: Dictionary) -> float:
	var percent := 100
	for key in OFFENSE:
		if effects[side].has(key) and _applies(key,move): percent += RATE[key]
	for key in DEFENSE:
		if effects[1-side].has(key): percent += RATE[key]
	# 不同来源相加后限幅。重复施加同一效果只刷新剩余次数。
	return clampi(percent,75,125) / 100.0


## 先扣专属的闪避、岩甲与护泡，再扣普通护盾，最后才按目标剩余血量封顶。
func absorb(side: int, damage: int, move: Dictionary) -> int:
	var blocked := mini(damage,effects[1-side].get("护盾",0))
	if blocked > 0: move.absorbed = blocked
	return damage-blocked


func preview(side: int, move: Dictionary, skill: Dictionary, bars: Array, lethal: bool) -> void:
	if move.has("absorbed"): move.description += " · 盾挡%d" % move.absorbed
	if not skill.has("tactic"): return
	var key: String = skill.tactic
	move.tactic = key
	var text: String = skill.description
	if move.damage == 0:
		text = "未造成伤害，不触发"
	elif lethal and (key in DEBUFFS or key == "震退"):
		text = "击倒，效果不转移"
	elif move.has("prevented"):
		if key == "震退": move.shift = 0
		text = "震退无效" if key == "震退" else key + "将被净化"
	elif key == "震退":
		move.shift = -mini(skill.get("knockback",18),bars[1-side])
		text = "震退 · 敌方行动条退%d%%" % -move.shift
	elif key == "追风":
		move.shift = mini(12,2*Battle.BAR_SIZE-bars[side])
		if move.shift < 12: text = "追风 · 自身行动条+%d%%" % move.shift
	elif key == "净潮" and effects[side].get("护盾",0) > 6:
		text = "净潮 · 解灼伤与破绽，保留护盾"
	elif key == "护盾" and effects[side].get("护盾",0) > 10:
		text = "护盾 · 保留较高盾值"
	move.tactic_text = text
	move.description += " · " + text


func ai_value(side: int, move: Dictionary) -> int:
	if not move.has("tactic") or move.damage <= 0 or move.has("prevented"): return 0
	var key: String = move.tactic
	var own := effects[side]
	var affected := effects[1-side] if key in DEBUFFS else own
	if key == "净潮":
		return (9 if own.has("灼伤") or own.has("破绽") else 0) + maxi(0,6-own.get("护盾",0))
	if key == "护盾": return maxi(0,10-own.get(key,0))
	if move.has("shift"): return roundi(absf(move.shift)*0.5)
	if affected.has(key): return 1
	return 8 if key in ["警戒","坚甲","灼伤"] else 6


func _consume(data: Dictionary, key: String, count := 1) -> void:
	if not data.has(key): return
	data[key] -= count
	if data[key] <= 0: data.erase(key)


## 仅在已支付 EP、伤害已由原有命中流程结算后调用一次。状态不直接写入队员。
func settle(side: int, move: Dictionary, event: Dictionary, battle: Battle) -> void:
	var own := effects[side]
	var foe := effects[1-side]
	for key in OFFENSE:
		if own.has(key) and _applies(key,move):
			_consume(own,key)
			event.text += "  " + key
	for key in DEFENSE:
		if foe.has(key) and not move.get("evaded",false):
			_consume(foe,key)
			event.text += "  " + key
	if move.has("absorbed"):
		_consume(foe,"护盾",move.absorbed)
		event.absorbed = move.absorbed
		event.text += "  护盾吸收%d" % move.absorbed
	if event.ko:
		clear(1-side)
	elif event.damage > 0 and foe.erase("警戒"):
		foe["反击"] = 1
		event.text += "  对手可反击"
	if not move.has("tactic") or event.damage <= 0: return
	var key: String = move.tactic
	if event.ko and (key in DEBUFFS or key == "震退"): return
	if move.has("prevented"):
		if key in DEBUFFS: foe.erase(key)
		return
	match key:
		"灼伤","破绽": foe[key] = 2
		"震退": battle.shift_bar(1-side,move.shift)
		"追风": battle.shift_bar(side,move.shift)
		"净潮":
			for status in DEBUFFS: own.erase(status)
			own["护盾"] = maxi(6,own.get("护盾",0))
		"护盾": own[key] = maxi(10,own.get(key,0))
		"坚甲": own[key] = 2
		"蓄势","警戒","凝神": own[key] = 1
	event.tactic = key
	event.text += "  " + move.tactic_text
