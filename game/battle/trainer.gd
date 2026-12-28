extends RefCounted
## 青岚的试玩队伍。固定个体与词条，每次挑战创建独立的满血队员。

const Species = preload("species.gd")
const Growth = preload("growth.gd")


static func team() -> Array:
	return [
		_member("oat", 4, "坚韧"),
		_member("ray", 4, "沉稳"),
		_member("spark", 5, "专注", true),
	]


## 织岩鲤先叠岩甲，半帘蛾接战。精英与青岚分别生成，不复用战斗中的状态。
static func elite_team() -> Array:
	var carp := _member("ex31", 8, "坚韧", true, 2)
	Growth.equip(carp, 1, 5)
	return [carp, _member("ex42", 5, "专注", true, 1)]


static func _member(id: String, level: int, trait_name: String, special := false, stage := 0) -> Dictionary:
	var unit := Species.make(id)
	unit.level = level
	unit.stage = stage
	unit.iv = [1, 1, 1, 1, 1, 1]
	unit["trait"] = {"name":trait_name}
	Growth.ensure(unit)
	unit.hp = unit.max_hp
	if special: Growth.equip(unit, 3, Growth.SIGNATURE_INDEX)
	return unit
