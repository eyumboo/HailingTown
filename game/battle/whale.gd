extends "boss.gd"
## 涡轮把水流压成旋涡，鸣囊从出战者吸取 EP。分别破坏可改变后续循环。
const Battle = preload("battle.gd")
const TURBINE := 1
const SAC := 2
var pressure := 0
var staggered := false
var _beat := 0
var _tier := 0


func _init(difficulty: int = 0) -> void:
	_tier = clampi(difficulty,0,2)
	var life := 960+120*_tier
	var offense := 68+6*_tier
	# 速度 16 可持续支付二阶段每 2 动 3 EP，即使一直被防御也不会耗尽。
	body = {"id":"whale","name":"深渊涡轮鲸","element":"水","level":[17,19,20][_tier],
		"hp":life,"max_hp":life,"speed":16,"guard":false,"stats":[life,offense,60,offense,59,16]}
	var turbine := 135+18*_tier
	var sac := 112+15*_tier
	parts = [
		{"name":"本体","hp":body.hp,"max_hp":body.hp},
		{"name":"涡轮","hp":turbine,"max_hp":turbine},
		{"name":"鸣囊","hp":sac,"max_hp":sac},
	]
	_refresh_link()


func _refresh_link() -> void:
	# 护流只环绕本体，选中部件时用部件自己的抗性。
	var current := 18 if part == BODY and parts[TURBINE].hp > 0 else 0
	body.stats[2] = 60 + current + 3*_tier
	body.stats[4] = 59 + current + 3*_tier


func take_hit(damage: int) -> String:
	var target: Dictionary = parts[part]
	target.hp = maxi(0,target.hp-damage)
	if part == BODY:
		body.hp = target.hp
		if body.hp == 0:
			charging = false
			staggered = false
			pressure = 0
		elif stage == 1 and body.hp*2 <= body.max_hp:
			stage = 2
			return "巨鲸潜入深层，旋涡蓄力加快！" if parts[TURBINE].hp > 0 else "巨鲸潜入深层，尾击增强！"
		return ""
	if target.hp > 0: return ""
	var broken := part
	select_part(BODY)
	pressure = 0
	if broken == SAC:
		return "鸣囊破裂，吸能停止！" + ("旋涡仍在蓄力。" if charging else "")
	staggered = charging
	charging = false
	_beat = 0
	return "涡轮破裂，旋涡中断！巨鲸失速。" if staggered else "涡轮破裂，护流消散，旋涡停止！"


func hint() -> String:
	if staggered: return "涡轮停转 · 巨鲸失速一击"
	if charging: return "旋涡将至 · 储能%d，破涡轮或防御" % pressure
	if parts[TURBINE].hp == 0 and parts[SAC].hp == 0: return "双部位已破 · 集中攻击本体"
	if parts[SAC].hp > 0 and _beat == 0: return "虹吸将至 · 防御或破鸣囊可阻止吸能"
	if _beat == 0 and stage == 1: return "鸣囊已破 · 注意尾击，趁机破涡轮"
	if parts[TURBINE].hp > 0: return "涡轮聚流 · 破涡轮解除护流和旋涡"
	return "碎浪尾击 · 储能%d，破鸣囊可清空" % pressure


func move() -> Dictionary:
	if staggered: return _strike("失速浮沉",10,true)
	if charging:
		var vortex := _strike("深渊旋涡",(84 if stage == 2 else 74)+pressure*12)
		vortex.vortex = true
		vortex.cost = 2
		return vortex
	if _beat == 0 and parts[SAC].hp > 0:
		var siphon := _strike("鸣囊虹吸",33 if stage == 2 else 29)
		siphon.siphon = stage
		siphon.cost = 1
		return siphon
	if parts[TURBINE].hp > 0 and (_beat > 0 or stage == 2):
		return _strike("涡轮聚流",25 if stage == 2 else 18)
	return _strike("碎浪尾击",(42 if stage == 2 else 34)+pressure*8,true)


func _strike(title: String, power: int, physical := false) -> Dictionary:
	return {"name":title,"kind":"attack","element":"无" if physical else "水",
		"cost":0,"power":power,"physical":physical,"description":""}


## 只有确实伤到且未击倒的当前目标才受附效，不能扣到随后入场的替补。
func preview(skill: Dictionary, option: Dictionary, state: Dictionary, target: Dictionary) -> void:
	var exposed: bool = not target.guard and option.damage > 0 and option.damage < target.hp
	if skill.has("siphon"):
		option.ep_drain = mini(skill.siphon,state.ep[0][state.active[0]]) if exposed else 0
		option.ep_gain = mini(option.ep_drain,Battle.MAX_EP-state.ep[1][0]+option.cost)
	if skill.get("vortex",false):
		option.vortex = true
		if exposed: skill.tactic = "震退"


func settle(option: Dictionary, event: Dictionary, battle: Battle) -> void:
	if option.has("ep_drain"):
		event.ep_drain = battle.drain_ep(0,option.ep_drain)
		pressure = event.ep_drain
		if pressure: event.text += "  吸取%d EP。" % pressure
		elif not event.ko: event.text += "  未吸到能量。"
	if option.get("vortex",false):
		event.vortex = true
		event.shift = option.get("shift",0)
	finish_action()


func finish_action() -> void:
	_actions += 1
	if staggered:
		staggered = false
	elif charging:
		charging = false
		pressure = 0
		_beat = 0
	elif parts[TURBINE].hp > 0:
		_beat += 1
		charging = _beat >= (1 if stage == 2 else 2)
	else:
		_beat = 1 - _beat
		if _beat == 0: pressure = 0
