extends "boss.gd"
## 轰雷巨鹿。引雷与释放分开行动，预览与选部位都不能推进蓄力。
const LEFT := 1
const RIGHT := 2
var grounded := false
var staggered := false
var _strikes := 0


func _init(advanced := false, repaired := false) -> void:
	hard = advanced
	grounded = repaired
	var hp := 1180 if hard else 820
	var offense := 79 if hard else 60
	var armor := 66 if hard else 51
	var speed := 19 if hard else 15
	var horn_hp := (156 if hard else 108) - (36 if grounded else 0)
	body = {"id":"reactor","name":"轰雷巨鹿","element":"雷","level":20 if hard else 15,
		"hp":hp,"max_hp":hp,"speed":speed,"guard":false,
		"stats":[hp,offense,armor,offense,armor,speed]}
	parts = [
		{"name":"本体","hp":hp,"max_hp":hp},
		{"name":"左角","hp":horn_hp,"max_hp":horn_hp},
		{"name":"右角","hp":horn_hp,"max_hp":horn_hp},
	]
	_refresh_link()


func horns() -> int:
	return int(parts[LEFT].hp > 0) + int(parts[RIGHT].hp > 0)


func _refresh_link() -> void:
	var armor := 66 if hard else 51
	body.linked = horns() == 2
	if part == BODY and parts[LEFT].hp > 0: armor += 32 if hard else 23
	body.stats[2] = armor
	body.stats[4] = armor


func take_hit(damage: int) -> String:
	var target: Dictionary = parts[part]
	target.hp = maxi(0,target.hp-damage)
	if part == BODY:
		body.hp = target.hp
		if body.hp == 0:
			charging = false
			staggered = false
		elif stage == 1 and body.hp * 2 <= body.max_hp:
			stage = 2
			return "巨鹿进入狂雷阶段，单角仍可引雷！" if hard and horns() else "巨鹿进入狂雷阶段，踏击增强！"
	elif target.hp == 0:
		var note := "左角断裂，本体防御下降！" if part == LEFT else "右角断裂，巨鹿攻击减弱！"
		if charging:
			charging = false
			staggered = true
			note += " 引雷中断，下一击失衡！"
		_strikes = 0
		select_part(BODY)
		return note
	return ""


func _can_charge() -> bool:
	return horns() == 2 or (hard and stage == 2 and horns() == 1)


func _prepare() -> bool:
	# 困难二阶段引雷与爆发交替，接地总会额外插入一次常规攻击。
	return _can_charge() and _strikes >= 1 + int(grounded) - int(hard and stage == 2)


func hint() -> String:
	if staggered: return "引雷中断 · 下次失衡踏步"
	if charging:
		var danger := "双角过载" if horns() == 2 else "独角落雷"
		return ("已接地 · " if grounded else "") + danger + "将至，断角打断或防御"
	if horns() == 0: return "双角已断 · 无法引雷"
	if _prepare(): return "即将引雷 · 断角可打断" if horns() == 2 else "独角仍可引雷 · 击断剩余角"
	if horns() == 2: return ("已接地 · " if grounded else "") + "左角护体，右角增伤"
	if hard: return "狂雷阶段单角可引雷"
	return "已阻止过载 · " + ("左角仍护体" if parts[LEFT].hp > 0 else "右角仍增伤")


func move() -> Dictionary:
	var boost := (9 if stage == 2 else 0) + (8 if parts[RIGHT].hp > 0 else 0)
	if staggered: return _strike("失衡踏步",12,true)
	if charging:
		var power := (102 if horns() == 2 else 74) + boost
		if grounded: power = roundi(power * 0.7)
		return _strike("双角过载" if horns() == 2 else "独角落雷",power,false,2)
	if _prepare(): return _strike("双角引雷" if horns() == 2 else "独角引雷",14,false)
	if _actions % 2 == 0: return _strike("裂轨蹄击",36+boost,true)
	return _strike("奔雷跃",39+boost,false)


func _strike(title: String, power: int, physical: bool, cost := 0) -> Dictionary:
	return {"name":title,"kind":"attack","element":"无" if physical else "雷",
		"cost":cost,"power":power,"physical":physical}


func finish_action() -> void:
	_actions += 1
	if staggered:
		staggered = false
	elif charging:
		charging = false
		_strikes = 0
	elif _prepare():
		charging = true
	else:
		_strikes += 1
