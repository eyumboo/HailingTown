extends "boss.gd"
## 千腕灯母。触手与幻象分开选中，击破部位不溢出到本体。

const ARM := 1
const ECHO := 2
const TIDES := ["低潮","平潮","高潮"]
const PHASES := ["","巡灯","照影","雷暴"]
var tide := 1
var staggered := false
var remaining := 0
var _beats := 0


func _init(advanced := false, water := 1) -> void:
	hard = advanced
	tide = clampi(water,0,2)
	var life := 1210 if hard else 980
	var power := 76 if hard else 66
	var armor := 65 if hard else 56
	var speed := 19 if hard else 17
	var arm := (136 if hard else 104) - (28 if tide == 0 else 0)
	var echo := 105 if hard else 78
	body = {"id":"medusa","name":"千腕灯母","element":"水","level":20 if hard else 18,
		"hp":life,"max_hp":life,"speed":speed,"guard":false,
		"stats":[life,power,armor,power,armor,speed]}
	parts = [{"name":"本体","hp":life,"max_hp":life},{"name":"触手","hp":arm,"max_hp":arm},
		{"name":"幻象","hp":0,"max_hp":echo}]


func _refresh_link() -> void:
	# 只在命中本体时检查幻象。切换目标不能消耗幻象或改变蓄力。
	pass


func _threshold() -> int:
	return 74 if hard else 55


func _wind_up() -> bool:
	return _beats >= 3 - stage


func hint() -> String:
	if staggered: return "雷暴已中断 · 趁机进攻"
	if charging:
		if parts[ARM].hp > 0 or parts[ECHO].hp > 0: return "击破部位也能打断，或用防御"
		return "伤害不足时可选择防御减伤"
	if parts[ECHO].hp > 0: return "E 击破幻象，解除本体减伤"
	if _wind_up(): return "即将蓄雷 · 留好强攻或防御"
	if parts[ARM].hp > 0: return "W 击破触手可削弱腕击和落雷"
	return "本体剩七成生命时召出幻象" if stage==1 else "Q 集中攻击本体"


func snapshot(ended: bool) -> Dictionary:
	return {"tide":tide,"water":TIDES[tide],"phase":PHASES[stage],"remaining":remaining,"threshold":_threshold(),
		"hint":"" if ended else hint(),"echo":parts[ECHO].hp>0,"armed":parts[ARM].hp>0}


func preview(damage: int, attack: Dictionary) -> int:
	if part == BODY and parts[ECHO].hp > 0 and damage > 1:
		attack.mirrored = floori(damage * .5)
		damage -= attack.mirrored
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
		if stage == 1 and body.hp*10 <= body.max_hp*7:
			stage = 2
			parts[ECHO].hp = parts[ECHO].max_hp
			notes.append("幻象现身！本体受伤减半。")
		if stage == 2 and body.hp*100 <= body.max_hp*32:
			stage = 3
			notes.append("雷暴临近，灯母开始连续蓄雷！")
	elif broken:
		notes.append("触手折断，腕击和落雷削弱！" if part == ARM else "幻象消散，本体不再减伤！")
		select_part(BODY)
	if charging and (broken or remaining == 0):
		charging = false
		staggered = true
		remaining = 0
		_beats = 0
		notes.append("蓄雷中断，灯芯暗淡！")
	return "".join(notes)


func _attack_move(title: String, power: int, element := "水", physical := false) -> Dictionary:
	return {"name":title,"kind":"attack","element":element,"cost":0,"power":power,"physical":physical}


func move() -> Dictionary:
	var armed: bool = parts[ARM].hp > 0
	if staggered: return _attack_move("余光荡漾",9)
	if charging:
		var force := (89 if armed else 66)+(15 if tide==2 else 0)+(15 if stage==3 else 0)
		return _attack_move("千灯雷暴",force,"雷")
	if _wind_up(): return _attack_move("引潮蓄雷",14,"雷")
	if parts[ECHO].hp > 0: return _attack_move("回廊叠影",43)
	if armed and _beats == 0: return _attack_move("千腕卷浪",42,"水",true)
	return _attack_move("潮灯回响",34 if armed else 29)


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
