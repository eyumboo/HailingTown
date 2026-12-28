extends RefCounted
## 灯塔寄居蟹。三个目标共用同一条行动条，只有本体归零才判负。

const BODY := 0
const CLAW := 1
const TOWER := 2
const MAX_HP := 460

var body := {
	"id": "beacon", "name": "灯塔寄居蟹", "element": "水",
	"hp": MAX_HP, "max_hp": MAX_HP, "speed": 10, "guard": false,
	"stats": [MAX_HP, 34, 30, 34, 28, 10],
}
var parts := [
	{"name": "本体", "hp": MAX_HP, "max_hp": MAX_HP},
	{"name": "巨钳", "hp": 70, "max_hp": 70},
	{"name": "灯塔", "hp": 72, "max_hp": 72},
]
var part := BODY
var stage := 1
var charging := false
var _actions := 0
var hard := false


func _init(advanced := false) -> void:
	hard = advanced
	if not hard: return
	body.level = 11
	body.stats = [780,49,42,50,40,13]
	body.hp = 780
	body.max_hp = 780
	body.speed = 13
	for i in 3:
		parts[i].max_hp = [780,125,128][i]
		parts[i].hp = parts[i].max_hp
	_refresh_link()


## 塔为钳蓄能，钳护住本体和塔。先拆哪边决定后续受击与破甲的代价。
func _refresh_link() -> void:
	if not hard: return
	var armor := 26 if parts[CLAW].hp > 0 and part != CLAW else 0
	body.stats[2] = 42 + armor
	body.stats[4] = 40 + armor
	body["linked"] = parts[TOWER].hp > 0 and parts[CLAW].hp > 0


func select_part(index: int) -> bool:
	if index < 0 or index >= parts.size() or parts[index].hp <= 0:
		return false
	part = index
	_refresh_link()
	return true


func take_hit(damage: int) -> String:
	var target: Dictionary = parts[part]
	target.hp = maxi(0, target.hp - damage)
	if part == BODY:
		body.hp = target.hp
		if body.hp == 0:
			charging = false
		elif stage == 1 and body.hp * 2 < body.max_hp:
			stage = 2
			return "本体生命低于一半，寄居蟹掀起狂潮！"
	elif target.hp == 0:
		var broken := part
		part = BODY
		_refresh_link()
		if broken == TOWER:
			charging = false
			return "灯塔熄灭，无法再蓄力释放怒潮。"
		return "护甲瓦解，物攻减半！" if hard else "巨钳破裂，物理攻击威力减半。"
	return ""


## 每三次行动依次横扫、引潮、释放怒潮。选项预览不推进循环。
func move() -> Dictionary:
	var enraged := stage == 2
	if charging:
		return _attack("灯塔怒潮", 4, 110 if enraged else 90)
	if _actions % 3 == 1:
		if parts[TOWER].hp > 0:
			return _attack("引潮微光", 0, 12 if enraged else 8)
		return _attack("回卷浪", 0, 30 if enraged else 23)
	if parts[CLAW].hp == 0:
		return _attack("翻甲冲撞" if enraged else "撞壳", 2, 28 if enraged else 21, true)
	if hard and body.linked:
		return _attack("引雷破浪钳" if enraged else "潮汐合击", 2, 72 if enraged else 56, true)
	return _attack("裂礁连钳" if enraged else "巨钳横扫", 2, 56 if enraged else 42, true)


func finish_action() -> void:
	_actions += 1
	charging = _actions % 3 == 2 and parts[TOWER].hp > 0


func _attack(title: String, cost: int, power: int, physical := false) -> Dictionary:
	return {
		"name": title, "kind": "attack", "element": "无" if physical else "水",
		"cost": cost, "power": power, "physical": physical,
	}
