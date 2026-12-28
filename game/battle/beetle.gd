extends "boss.gd"
## 磁轨天牛。磁甲拦截本体直伤，触角独立受击。卸甲只改变以后推进的速度。
const LEFT := 1
const RIGHT := 2
var weakened := false
var staggered := false
var armor := 0
var max_armor := 0
var _strikes := 0


func _init(advanced := false, disabled := false) -> void:
	hard = advanced
	weakened = disabled
	var life := 1250 if hard else 970
	var offense := 78 if hard else 65
	var defense := 65 if hard else 55
	var horn := 145 if hard else 102
	max_armor = 220 if hard else 155
	armor = roundi(max_armor*0.35) if weakened else max_armor
	var speed := _speed(1)
	body = {"id":"beetle","name":"磁轨天牛","element":"雷","level":20 if hard else 17,
		"hp":life,"max_hp":life,"speed":speed,"guard":false,
		"stats":[life,offense,defense,offense,defense,speed]}
	parts = [{"name":"本体","hp":life,"max_hp":life},{"name":"左触角","hp":horn,"max_hp":horn},
		{"name":"右触角","hp":horn,"max_hp":horn}]


func _refresh_link() -> void:
	# 切换瞄准只改目标，不推进蓄力或改动甲量。
	pass


func horns() -> int:
	return int(parts[LEFT].hp > 0)+int(parts[RIGHT].hp > 0)


func _speed(phase: int) -> int:
	# 断电削弱磁甲时也少一档磁力加速，避免过早卸甲反而惩罚解谜。
	var loss := 1 if weakened and phase >= 2 else 0
	return [0,16,19,21][phase] + (2 if hard else 0) - loss


func _phase(hp: int, shield: int) -> int:
	if hp*10 <= body.max_hp*3: return 3
	if shield <= 0 or hp*10 <= body.max_hp*6: return 2
	return 1


func snapshot(ended: bool) -> Dictionary:
	return {"hint":"" if ended else hint(),"weakened":weakened,"armor":armor,"max_armor":max_armor,
		"reversed":stage >= 2,"overload":stage == 3,"horns":horns(),"speed":body.speed}


func preview(damage: int, move: Dictionary) -> int:
	var shield := armor
	var hp: int = body.hp
	if part == BODY:
		var blocked := mini(armor,roundi(damage*0.55))
		if blocked > 0: move.magnet_absorbed = blocked
		shield -= blocked
		damage -= blocked
		hp -= damage
	elif damage >= parts[part].hp:
		shield -= _shed()
	if hp > 0:
		var speed := _speed(_phase(hp,shield))
		if speed != body.speed: move.foe_speed = speed
	return damage


func _shed() -> int:
	return 75 if hard else 55


func take_hit(damage: int) -> String:
	var victim: Dictionary = parts[part]
	victim.hp = maxi(0,victim.hp-damage)
	var notes := PackedStringArray()
	if part == BODY:
		body.hp = victim.hp
		if body.hp == 0:
			charging = false
			staggered = false
			return ""
	elif victim.hp == 0:
		armor = maxi(0,armor-_shed())
		notes.append(victim.name+"折断！")
		if charging:
			charging = false
			staggered = true
			notes.append("冲锋中断，天牛失衡。")
		_strikes = 0
		select_part(BODY)
	var next := _phase(body.hp,armor)
	if next > stage:
		if stage == 1: notes.append("磁极反转，断电减弱了加速！" if weakened else "磁极反转，卸甲加速！")
		if next == 3: notes.append("余电过载，攻势加快！")
		armor = 0
		stage = next
		body.speed = _speed(stage)
		body.stats[5] = body.speed
	return "".join(notes)


func _wind_up() -> bool:
	# 过载时只要还有一根触角，每轮冲锋后立刻进入下一次蓄力，仍需一动预告。
	return horns() > 0 and _strikes >= (0 if stage == 3 or (stage == 2 and hard) else 1)


func hint() -> String:
	if staggered: return "冲锋中断 · 下次失衡空转"
	if charging: return "磁轨冲锋将至 · 击破触角或防御"
	if horns() == 0: return "双触角已断 · 集中攻击本体"
	if _wind_up(): return "即将蓄力 · 留一击断角打断"
	if stage == 1: return "磁甲吸附本体伤害 · 断角可削甲"
	return "反转已卸甲 · 注意加速"


func move() -> Dictionary:
	if staggered: return _strike("失衡空转",12,true)
	if charging:
		var force := (97 if horns() == 2 else 74) + (18 if stage == 3 else 0)
		return _strike("磁轨冲锋",force,false,2)
	if _wind_up(): return _strike("双极蓄轨" if horns() == 2 else "独角蓄轨",15,false)
	var physical := _actions%2 == 0
	return _strike("裂枕重踏" if physical else "断轨电弧",[0,35,41,50][stage],physical)


func _strike(title: String, power: int, physical: bool, cost := 0) -> Dictionary:
	return {"name":title,"kind":"attack","element":"无" if physical else "雷",
		"power":power,"physical":physical,"cost":cost}


func finish_action() -> void:
	_actions += 1
	if staggered: staggered = false
	elif charging:
		charging = false
		_strikes = 0
	elif _wind_up(): charging = true
	else: _strikes += 1
