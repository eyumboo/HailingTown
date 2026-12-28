extends RefCounted
## 野外邀战使用固定个体。所有技能和形态仍经由冒险队员的成长规则校验。
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Forms := preload("res://core/forms.gd")
const TITLES := {"meadow":"放鸢人阿禾", "shore":"拾贝人澄汐", "qinglan":"青岚·进阶"}
const SPECIAL := Growth.SIGNATURE_INDEX

# 物种、等级、词条、四招索引。每次 team() 都重新生成成员和配招数组。
const LINEUPS := {
	# 风系先发，土系搭档接住雷招，潮钳能反击火系。
	"meadow": [
		["reed", 2, "灵巧", [4, 1, 2, 3]],
		["crag", 3, "坚韧", [0, 1, 5, 3]],
	],
	# 石滩全队四级。跳浪鱼以风招对付木系，点石鲤挡雷，绒球海豹震退。
	"shore": [
		["ex07", 4, "灵巧", [0, 5, 2, 3]],
		["ex31", 4, "坚韧", [4, 1, 5, 3]],
		["ex25", 4, "强力", [0, 1, 5, 3]],
	],
	# 保留普通青岚的三名搭档，加入林中两族与灯囊螺，兼顾护身、封招、破甲和高速输出。
	"qinglan": [
		["oat", 8, "坚韧", [0, 1, 2, SPECIAL]],
		["ray", 9, "灵巧", [4, 1, 5, SPECIAL]],
		["ex26", 8, "省力", [0, 5, 7, SPECIAL]],
		["ex42", 9, "专注", [4, 5, 6, SPECIAL]],
		["lamp", 10, "沉稳", [4, 5, 2, SPECIAL]],
		["spark", 10, "灵巧", [4, 1, 5, SPECIAL]],
	],
}


static func title(id: String) -> String:
	return TITLES.get(id, "")


static func team(id: String) -> Array:
	var members := []
	for row: Array in LINEUPS.get(id, []):
		var unit := Species.make(row[0])
		unit.level = row[1]
		unit.iv = [1, 1, 1, 1, 1, 1]
		unit["trait"] = {"name":row[2]}
		unit.stage = 0
		var threshold := Forms.threshold(unit.id, unit.stage)
		while threshold > 0 and unit.level >= threshold:
			unit.stage += 1
			threshold = Forms.threshold(unit.id, unit.stage)
		Growth.ensure(unit)
		Growth.auto_spend(unit)
		assert(Growth.valid_moves(unit, row[3]), "训练师配招不合法 " + unit.id)
		unit.moves.assign(row[3])
		unit.hp = unit.max_hp
		members.append(unit)
	return members
