extends "boss.gd"
## 噬时沙龙。回溯只补本体生命，不回退行动、已破部位、阶段或玩家资源。
const GLASS := 1
const TAIL := 2
const PHASES := ["","初砂","逆流","终刻"]
var staggered := false
var reversals := 0
var _hits: Array[int] = []
var _step := BODY


func _init(advanced := false) -> void:
	hard = advanced
	reversals = 3 if hard else 2
	var life := 1930 if hard else 1600
	var power := 187 if hard else 170
	var armor := 106 if hard else 95
	var speed := 34 if hard else 31
	var glass := 190 if hard else 160
	var tail := 170 if hard else 139
	body = {"id":"hour","name":"噬时沙龙","element":"土","level":40,
		"hp":life,"max_hp":life,"speed":speed,"guard":false,
		"stats":[life,power,armor,power,armor,speed]}
	parts = [{"name":"本体","hp":life,"max_hp":life},{"name":"沙漏","hp":glass,"max_hp":glass},
		{"name":"镰尾","hp":tail,"max_hp":tail}]


func _refresh_link() -> void:
	# 选择目标只改变落点，不能消耗或重排已经记录的伤害。
	pass


func _amount() -> int:
	var total := 0
	for damage in _hits: total += damage
	return mini(total,body.max_hp-body.hp)


func _banner() -> String:
	if staggered: return "招式中断 · 下一击减弱"
	if charging and _step == GLASS: return "即将回溯 · 可恢复 %d HP"%_amount()
	if charging: return "镰尾发亮 · 即将追斩"
	if reversals > 0: return "沙漏记录最近两次本体伤害"
	if parts[TAIL].hp > 0: return "回溯已停 · 镰尾仍会追斩"
	return "回溯与追斩均已停"


func hint() -> String:
	if charging and _step == TAIL: return "E 击破镰尾，或防御追斩"
	if reversals > 0: return "W 击破沙漏，阻止回溯"
	if parts[TAIL].hp > 0: return "E 击破镰尾，阻止追斩"
	return "Q 集中攻击本体"


func snapshot(ended: bool) -> Dictionary:
	return {"phase":PHASES[stage],"step":_step,"shots":reversals,"heal":_amount(),
		"hits":_hits.duplicate(),"next":"" if ended else move().name,
		"banner":_banner(),"hint":"" if ended else hint()}


func auto_target() -> int:
	if charging: return _step
	if reversals>0: return GLASS
	return TAIL if parts[TAIL].hp>0 else BODY


func take_hit(damage: int) -> String:
	var victim: Dictionary = parts[part]
	var lost := mini(victim.hp,damage)
	victim.hp -= lost
	if part == BODY:
		body.hp = victim.hp
		if body.hp == 0:
			_hits.clear()
			charging = false
			staggered = false
			return ""
		if lost>0 and reversals>0:
			if _hits.size()==2: _hits.pop_front()
			_hits.append(lost)
		var phase := 3 if body.hp*3<=body.max_hp else (2 if body.hp*3<=body.max_hp*2 else 1)
		if phase>stage:
			stage = phase
			return "%s降临，噬时沙龙攻势增强！" % PHASES[stage]
	elif victim.hp == 0:
		var broken := part
		select_part(BODY)
		if broken == GLASS:
			reversals = 0
			_hits.clear()
		if charging and _step == broken:
			staggered = true
			charging = false
		return "沙漏破碎，伤害记录清空，回溯停止！" if broken==GLASS else "镰尾折断，无法再追斩！"
	return ""


func move() -> Dictionary:
	var title := "沙海噬咬"
	var power := 38+5*(stage-1)
	var physical := true
	if staggered:
		title = "失衡摆尾" if _step==GLASS and parts[TAIL].hp>0 else "散砂"
		power = 9
	elif _step == GLASS:
		title = "逆刻回砂"
		power = 16
		physical = false
	elif _step == TAIL:
		title = "镰尾追斩"
		power = (82 if hard else 73)+8*(stage-1)
	elif _actions%2:
		title = "流沙咆哮"
		physical = false
	return {"name":title,"kind":"attack","element":"土","cost":0,"power":power,"physical":physical}


## 只在真正结算时改变生命和剩余次数。一次行动即使多段命中，也只入账一条。
func settle(event: Dictionary) -> void:
	if charging and _step==GLASS:
		var restored := _amount()
		body.hp += restored
		parts[BODY].hp = body.hp
		reversals -= 1
		_hits.clear()
		event.rewound = restored
		event.text += "  回溯恢复 %d HP。" % restored if restored>0 else "  没有伤害可回溯。"
	elif charging and _step==TAIL:
		event.scythe = true
	finish_action()


func finish_action() -> void:
	_actions += 1
	if _step == BODY and reversals>0:
		_step = GLASS
	elif _step!=TAIL and parts[TAIL].hp>0:
		_step = TAIL
	else:
		_step = BODY
	staggered = false
	charging = _step!=BODY
