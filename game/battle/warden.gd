extends RefCounted
## 潮钟巨龟只存在于本次副本战斗，不能被捕获或作为养成物种创建。

const MAX_HP := 520
var unit := {
	"id":"warden", "name":"潮钟巨龟", "art":"warden", "element":"土", "level":8, "stage":0,
	"hp":MAX_HP, "max_hp":MAX_HP, "speed":10, "guard":false,
	"stats":[MAX_HP, 42, 40, 42, 36, 10],
}
var beat := 0
var hard := false


func _init(advanced := false) -> void:
	hard = advanced
	if not hard: return
	unit.level = 14
	unit.stats = [1130,59,56,61,50,14]
	unit.max_hp = 1130
	unit.hp = unit.max_hp
	unit.speed = 14
	unit.guard = true


func undertow() -> bool:
	return hard and unit.hp * 4 <= unit.max_hp


func moves() -> Array:
	return [
		_attack("岩甲踏", "土", 46 if hard else 38, true, 1),
		_attack("鸣钟蓄潮", "水", 12, false, 0),
		_attack("回潮连撞", "水", 56 if hard else 49, true, 1),
		_attack("沉钟地裂", "土", 139 if hard else 94, false, 3),
	]


func furious() -> bool:
	return unit.hp * 2 <= unit.max_hp


func next_slot() -> int:
	if beat == 1: return 1
	if beat == 2 and not silenced(): return 3
	return 2 if furious() else 0


func silenced() -> bool:
	return unit.get("seal", "") == "night"


func hint() -> String:
	if hard:
		if next_slot() == 3: return "已蓄力 · 沉钟地裂（土），建议防御"
		if beat == 2: return "夜幕打断蓄力 · 沉钟地裂已封锁"
		if undertow(): return "三阶段 · 急潮，蓄力间隔缩短"
		if unit.guard: return "潮盾 · 下次受击减半，先用低耗招式破盾"
	match next_slot():
		3: return "已蓄力 · 沉钟地裂（土），建议防御"
	if beat == 2: return "夜幕封住地裂，蓄力被打断"
	return "二阶段 · 注意水系攻势" if furious() else "岩甲护体 · 水、木克土"


func finish_action(event: Dictionary) -> void:
	beat = 1 if undertow() and beat == 2 else (beat + 1) % 3
	if hard and beat == 2:
		unit.guard = true
		event.text += "  潮盾护体"
	if beat == 2 and (not event.ko or event.replaced):
		event.text += "  下击沉钟地裂！"


func _attack(title: String, element: String, power: int, physical: bool, cost: int) -> Dictionary:
	return {"name":title, "element":element, "power":power, "physical":physical, "cost":cost, "kind":"attack"}
