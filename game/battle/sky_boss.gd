extends "boss.gd"
## 吞日神鸟。白昼翼护体，黑夜翼增强日蚀。只在出招或命中后切换形态。

const DAY := 1
const NIGHT := 2
const PHASES := ["","朝晖","暮影","全蚀"]
var staggered := false
var remaining := 0
var _beats := 0


func _init(advanced := false) -> void:
	hard = advanced
	var life := 1680 if hard else 1360
	var power := 192 if hard else 160
	var armor := 103 if hard else 90
	var speed := 33 if hard else 29
	var left := 142 if hard else 115
	var right := 165 if hard else 134
	body = {"id":"firmament","name":"吞日神鸟","element":"光","level":40 if hard else 35,
		"hp":life,"max_hp":life,"speed":speed,"guard":false,
		"stats":[life,power,armor,power,armor,speed]}
	parts = [{"name":"本体","hp":life,"max_hp":life},{"name":"白昼翼","hp":left,"max_hp":left},
		{"name":"黑夜翼","hp":right,"max_hp":right}]


func _refresh_link() -> void:
	# 单纯换目标不会改变形态或消耗日蚀。
	pass


func _aspect() -> void:
	body.element = "暗" if stage==2 or (stage==3 and charging) else "光"


func _threshold() -> int:
	return 92 if hard else 70


func _wind_up() -> bool:
	return _beats >= 3 - stage


func _banner() -> String:
	if staggered: return "日蚀中断 · 下次攻击减弱"
	if charging: return "日蚀将至 · 再伤本体 %d 点"%remaining
	if parts[DAY].hp>0: return "白昼护体 · 本体减伤三成"
	if parts[NIGHT].hp>0: return "黑夜降临 · 日蚀增强"
	return "双翼已破 · 日蚀减弱"


func hint() -> String:
	if staggered: return "Q 集中攻击本体"
	if charging:
		if parts[DAY].hp>0 or parts[NIGHT].hp>0: return "击破任一翼也能打断，或防御"
		return "无法打断时可提前防御"
	if stage==3: return "蓄力转暗，日蚀后转光"
	if _wind_up(): return "即将蓄力 · 留好强攻或防御"
	if parts[DAY].hp>0: return "W 破白昼翼，解除本体减伤"
	if parts[NIGHT].hp>0: return "E 破黑夜翼，削弱日蚀"
	return "Q 集中攻击本体"


func snapshot(ended: bool) -> Dictionary:
	return {"phase":PHASES[stage],"remaining":remaining,"threshold":_threshold(),
		"dark":body.element=="暗","banner":_banner(),"hint":"" if ended else hint()}


func preview(damage: int, attack: Dictionary) -> int:
	if part == BODY and parts[DAY].hp>0:
		attack.solar_absorbed = floori(damage*.3)
		return damage - attack.solar_absorbed
	return damage


func take_hit(damage: int) -> String:
	var victim: Dictionary = parts[part]
	victim.hp = maxi(0,victim.hp-damage)
	var notes := PackedStringArray()
	var broken: bool = part != BODY and victim.hp == 0
	if part == BODY:
		body.hp = victim.hp
		if body.hp == 0:
			charging = false
			staggered = false
			remaining = 0
			return ""
		if charging: remaining = maxi(0,remaining-damage)
		var next := 3 if body.hp*3<=body.max_hp else (2 if body.hp*3<=body.max_hp*2 else 1)
		if next>stage:
			stage = next
			notes.append("暮影降临，神鸟转为暗属性！" if stage==2 else "全蚀降临，蓄力转暗，日蚀结束转光！")
	elif broken:
		notes.append("白昼翼破碎，本体不再减伤！" if part==DAY else "黑夜翼破碎，日蚀减弱！")
		select_part(BODY)
	if charging and (broken or remaining==0):
		charging = false
		staggered = true
		remaining = 0
		_beats = 0
		notes.append("日蚀中断！")
	_aspect()
	return "".join(notes)


func move() -> Dictionary:
	var title := "掠日金爪" if _beats==0 else "白昼翎光"
	var element: String = body.element
	var power := 51 if _beats==0 else 43
	var physical := _beats==0
	if staggered:
		title = "残晖"
		power = 10
		physical = false
	elif charging:
		title = "吞天日蚀"
		element = "暗"
		power = (113 if parts[NIGHT].hp>0 else 78) + (16 if stage==3 else 0)
		physical = false
	elif _wind_up():
		title = "日蚀蓄力"
		power = 16
		physical = false
	elif stage==2:
		title = "暮影掠空"
		physical = false
	return {"name":title,"kind":"attack","element":element,"cost":0,"power":power,"physical":physical}


func finish_action() -> void:
	_actions += 1
	if staggered:
		staggered = false
	elif charging:
		charging = false
		remaining = 0
		_beats = 0
	elif _wind_up():
		charging = true
		remaining = _threshold()
	else:
		_beats += 1
	_aspect()
