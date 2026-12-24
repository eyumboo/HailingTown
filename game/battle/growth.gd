extends RefCounted
## 通用精灵的养成数据。实际六维依次为生命、物攻、物防、特攻、特防、速度。
const Species = preload("species.gd")
const MAX_LEVEL := 20
const IV_MAX := 3
const POINTS_PER_LEVEL := 3
const DEFAULT_MOVES := [0, 1, 2, 3]
const STAT_NAMES := ["生命", "物攻", "物防", "特攻", "特防", "速度"]

# 物攻、物防、特攻、特防，天赋名及加成位置，副属性招式名及属性。
const PROFILES := {
	"ember": [26, 24, 25, 23, "炭火", 1, "碎岩爪", "土"],
	"tide":  [23, 23, 26, 25, "逐浪", 3, "旋风掌", "风"],
	"bud":   [23, 24, 26, 26, "叶幕", 4, "踏石", "土"],
	"kiln":  [28, 27, 22, 24, "陶甲", 2, "岩角击", "土"],
	"reed":  [22, 22, 28, 25, "笛鸣", 3, "苇叶切", "木"],
	"crag":  [27, 29, 21, 24, "岩垒", 2, "潮钳", "水"],
	"lamp":  [21, 26, 28, 27, "暖壳", 4, "电光撞", "雷"],
	"oat":   [28, 26, 23, 25, "健角", 1, "踏浪", "水"],
	"ray":   [23, 22, 27, 27, "薄纱", 4, "风尾鞭", "风"],
	"spark": [25, 21, 28, 22, "磁跃", 3, "飞砂踢", "土"],
}
# 词条名作为存档键。省力直接改变技能消耗，其余词条计入面板。
const TRAITS := {
	"强力": [1, 2], "坚韧": [2, 2], "专注": [3, 2],
	"沉稳": [4, 2], "灵巧": [5, 1], "省力": [-1, 0],
}


static func ensure(unit: Dictionary) -> void:
	if not PROFILES.has(unit.get("id")):
		return
	var row: Array = Species.DATA[unit.id]
	var profile: Array = PROFILES[unit.id]
	if not unit.has("level"): unit.level = 1
	if not unit.has("xp"): unit.xp = 0
	if not unit.has("iv"):
		unit.iv = []
		for i in 6:
			unit.iv.append(randi_range(0, IV_MAX))
	if not unit.has("points"): unit.points = [0, 0, 0, 0, 0, 0]
	var slots: Array[int] = []
	slots.assign(unit.get("moves", DEFAULT_MOVES))
	unit.moves = slots
	var growth: int = unit.level - 1
	var stats: Array[int] = [
		row[2] + growth * 6 + (unit.iv[0] if growth > 0 else 0) + unit.points[0] * 3,
	]
	for i in range(1, 5):
		stats.append(profile[i - 1] + growth * 2 + unit.iv[i] + unit.points[i])
	stats.append(row[3] + floori(growth / 4.0) + int(unit.iv[5] >= 2) + unit.points[5])
	var stat: int = profile[5]
	stats[stat] += 3
	unit.talent = {"name": profile[4], "desc": STAT_NAMES[stat] + " +3"}
	var key: String = unit.get("trait", {}).get("name", "")
	if not TRAITS.has(key):
		key = TRAITS.keys().pick_random()
	var bonus: Array = TRAITS[key]
	var desc := "消耗至少 4 EP 的招式少用 1 EP"
	if bonus[0] >= 0:
		stats[bonus[0]] += bonus[1]
		desc = "%s +%d" % [STAT_NAMES[bonus[0]], bonus[1]]
	unit["trait"] = {"name": key, "desc": desc}
	unit.stats = stats
	unit.max_hp = stats[0]
	unit.speed = stats[5]
	# 免费加点和洗点不治疗，倒下的精灵也不会因升级复活。
	unit.hp = clampi(unit.hp, 0, unit.max_hp)


static func _move(title: String, element: String, cost: int, power: int, physical: bool, level: int) -> Dictionary:
	return {"name": title, "element": element, "kind": "attack" if power > 0 else "guard",
		"cost": cost, "power": power, "physical": physical, "level": level}


static func skills(unit: Dictionary) -> Array:
	if not PROFILES.has(unit.get("id")): return []
	if not unit.has("stats"): ensure(unit)
	var row: Array = Species.DATA[unit.id]
	var profile: Array = PROFILES[unit.id]
	var melee: bool = unit.id in ["crag", "oat", "kiln"]
	var moves := [
		_move("撞击", "无", 0, 15, true, 1),
		_move(row[4], row[1], 2, 26, melee, 1),
		_move("防御", "无", 0, 0, false, 1),
		_move(row[5], row[1], 4, 42, melee or unit.id == "ember", 1),
		_move("气浪", "无", 0, 15, false, 2),
		_move(profile[6], profile[7], 1, 20, true, 3),
		_move("凝能波", row[1], 3, 35, false, 5),
		_move("破阵冲", row[1], 5, 54, true, 8),
	]
	if unit["trait"].name == "省力":
		for move in moves:
			if move.cost >= 4: move.cost -= 1
	return moves


static func valid_moves(unit: Dictionary, slots: Array) -> bool:
	if slots.size() != 4: return false
	var all := skills(unit)
	var seen := {}
	var has_free_attack := false
	for index in slots:
		if not index is int or index < 0 or index >= all.size() or seen.has(index): return false
		var move: Dictionary = all[index]
		if move.level > unit.level: return false
		seen[index] = true
		if move.cost == 0 and move.power > 0: has_free_attack = true
	return has_free_attack


static func equip(unit: Dictionary, slot: int, skill_index: int) -> bool:
	if slot < 0 or slot >= 4 or not PROFILES.has(unit.get("id")): return false
	if not unit.has("moves"): ensure(unit)
	var slots: Array[int] = unit.moves.duplicate()
	var other := slots.find(skill_index)
	if other >= 0: slots[other] = slots[slot]
	slots[slot] = skill_index
	if not valid_moves(unit, slots): return false
	unit.moves = slots
	return true


static func free_points(unit: Dictionary) -> int:
	if not unit.has("points"): return 0
	var left: int = (unit.level - 1) * POINTS_PER_LEVEL
	for n in unit.points: left -= n
	return left


static func spend(unit: Dictionary, stat: int) -> bool:
	if stat < 0 or stat >= 6 or free_points(unit) <= 0: return false
	unit.points[stat] += 1
	ensure(unit)
	return true


static func refund(unit: Dictionary) -> void:
	if not PROFILES.has(unit.get("id")): return
	unit.points = [0, 0, 0, 0, 0, 0]
	ensure(unit)


static func needed(level: int) -> int:
	return 0 if level >= MAX_LEVEL else 30 + 6 * maxi(level - 1, 0)


static func award(unit: Dictionary, amount: int) -> void:
	if amount <= 0 or not PROFILES.has(unit.get("id")): return
	if not unit.has("stats"): ensure(unit)
	while unit.level < MAX_LEVEL and amount > 0:
		var required := needed(unit.level)
		var earned := mini(amount, required - unit.xp)
		unit.xp += earned
		amount -= earned
		if unit.xp >= required:
			unit.xp = 0
			unit.level += 1
	ensure(unit)
