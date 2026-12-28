extends RefCounted
## 冒险精灵的专属技。技能表和装备只读，每次预览按双方当前状态重算。


static func prepare(skill: Dictionary, user: Dictionary, target: Dictionary, ep: int, rival_bar: int) -> Dictionary:
	var move := skill.duplicate()
	match user.id:
		"ember":
			var hot: bool = user.hp * 2 <= user.max_hp
			move.cue = "炭鳞灼热" if hot else "炭鳞蓄热"
			if hot: move.power += 18
		"tide":
			move.cue = "贝心"
		"bud":
			move.half_armor = user.hp == user.max_hp
			move.cue = "满冠穿透" if move.half_armor else "抽芽"
		"kiln":
			move.ignore_guard = target.guard
			move.cue = "裂盾" if target.guard else "角击"
			if target.guard: move.power += 10
		"reed":
			move.hits = 3
			move.cue = "三声合计"
		"crag":
			move.use_defense = true
			move.cue = "物防转攻"
		"lamp":
			move.cue = "满能聚焰" if ep == 5 else "微焰"
			if ep == 5: move.power += 20
		"oat":
			move.shield = true
			move.cue = "获得防御"
		"ray":
			move.cue = "掠影省能" if rival_bar > 50 else "逐浪"
			if rival_bar > 50: move.cost = 1
		"spark":
			var boost := clampi(3 * (user.speed - target.speed), 0, 18)
			move.cue = "磁砂+%d" % boost
			move.power += boost
	return move


static func preview(move: Dictionary, skill: Dictionary, user: Dictionary, part: String) -> void:
	move.signature = true
	move.info = skill.info
	move.power = skill.power
	move.hits = skill.get("hits", 1)
	move.shield = skill.get("shield", false)
	move.heal = 0
	move.cue = skill.cue
	if user.id == "tide":
		move.heal = mini(user.max_hp - user.hp, roundi(move.damage * 0.5))
		move.cue = "回复%d HP" % move.heal
	var label := "每段" if move.hits > 1 else "威力"
	move.description = "%s%s %s%d · 预计伤害%d" % [part, move.cue, label, move.power, move.damage]


static func apply(move: Dictionary, user: Dictionary, event: Dictionary) -> void:
	user.hp += move.heal
	if move.shield: user.guard = true
	event.signature = true
	event.cue = move.cue
	event.hits = move.hits
	event.heal = move.heal
	event.shield = move.shield
	# 保留击倒、换人、破坏部位和阶段变化的原有战报。
	event.text += "  " + move.cue
