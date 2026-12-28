extends RefCounted
## 仓库仅对原始下标排序。捕获顺序、同族不同个体与战斗槽位互不影响。
const Forms := preload("forms.gd")
const Growth := preload("../battle/growth.gd")
const Relay := preload("../battle/relay.gd")
const ORDER := ["入库", "等级", "属性", "种族", "阶段"]
const FIELDS := ["level", "element", "id", "stage", "role", "talent", "trait", "effect", "relay"]
const STAGES := ["初形", "中形", "终形"]
const ELEMENTS := ["火","水","木","雷","土","风","冰","光","暗","无"]
# 专属招式中常用的条件效果。仅装备该招时可命中；普通战术效果从招式本身读取。
const SIGNATURE_EFFECTS := {
	"回复生命":["tide","ex01","ex06","ex12","ex15","ex22","ex27","ex29","ex38","ex40","ex43","ex45","ex47","ex48","ex50"],
	"破防":["kiln","ex02","ex05","ex11","ex13","ex19","ex28","ex34","ex36","ex39","ex45","ex46","ex47"],
	"连击":["reed","ex16","ex36"], "封招":["ex42","ex44"],
	"减伤":["oat","ex01","ex06","ex15","ex23","ex31"],
}
var sort_by := 0
var descending := false
var filters := {}
var favorites := false


static func label(unit: Dictionary) -> String:
	return unit.nickname if unit.get("nickname", "") != "" else unit.name


static func stage(unit: Dictionary) -> int:
	var step: int = unit.get("stage", 0)
	if step >= Forms.count_for(unit.id) - 1: return 2
	return step


static func value(unit: Dictionary, field: String) -> Variant:
	match field:
		"stage": return stage(unit)
		"role": return Growth.role_name(unit)
		"talent": return unit.talent.name
		"trait": return unit["trait"].name
		"effect": return effects(unit)
		"relay": return Relay.selected(unit)
	return unit[field]


static func effects(unit: Dictionary) -> Array:
	var found := {}
	var skills := Growth.skills(unit)
	for index in unit.moves:
		var skill: Dictionary = skills[index]
		if skill.has("tactic"): found[skill.tactic] = true
		if skill.kind == "guard": found["防御"] = true
		else: found["物理攻击" if skill.physical else "特殊攻击"] = true
		if skill.get("signature",false):
			found["专属招式"] = true
			for tag in SIGNATURE_EFFECTS:
				if unit.id in SIGNATURE_EFFECTS[tag]: found[tag] = true
	return found.keys()


static func title(field: String, key: Variant) -> String:
	if key == null: return "全部"
	match field:
		"level": return "Lv.%d" % key
		"id": return Forms.title(key, 0)
		"stage": return STAGES[key]
		"relay": return Relay.info(key).name
	return str(key)


func reset() -> void:
	sort_by = 0
	descending = false
	filters.clear()
	favorites = false


func matches(unit: Dictionary) -> bool:
	if favorites and not unit.get("favorite", false): return false
	for key in filters:
		if key == "effect":
			if filters[key] not in effects(unit): return false
		elif value(unit, key) != filters[key]: return false
	return true


func _key(unit: Dictionary) -> Variant:
	if sort_by == 2: return ELEMENTS.find(unit.element)
	if sort_by == 3: return Forms.title(unit.id, 0)
	return value(unit, FIELDS[sort_by - 1])


func slots(storage: Array) -> Array[int]:
	var order: Array[int] = []
	var keys := {}
	for i in storage.size():
		if matches(storage[i]):
			order.append(i)
			if sort_by: keys[i] = _key(storage[i])
	if sort_by:
		order.sort_custom(func(a: int, b: int) -> bool:
			if keys[a] == keys[b]: return a < b
			return keys[a] > keys[b] if descending else keys[a] < keys[b])
	elif descending:
		order.reverse()
	return order
