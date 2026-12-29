extends "boss.gd"
## 悬蜜双生兰。花冠只从当前出战者采蜜，宿主下一击消耗整次储能。
const FLOWER := 1
const LEAF := 2
const PHASES := ["","初绽","蜜涌","盛放"]
var staggered := false
var stored := 0


func _init(advanced := false) -> void:
	hard = advanced
	var life := 1750 if hard else 1520
	var power := 193 if hard else 174
	var armor := 108 if hard else 98
	var speed := 34 if hard else 31
	var flower := 185 if hard else 145
	var leaf := 142 if hard else 110
	body = {"id":"orchid","name":"悬蜜双生兰","element":"木","level":40 if hard else 38,
		"hp":life,"max_hp":life,"speed":speed,"guard":false,
		"stats":[life,power,armor,power,armor,speed]}
	parts = [{"name":"本体","hp":life,"max_hp":life},{"name":"悬花","hp":flower,"max_hp":flower},
		{"name":"护叶","hp":leaf,"max_hp":leaf}]


func _refresh_link() -> void:
	# 选择目标不改变本体面板，护叶只参与伤害试算。
	pass


func _limit() -> int:
	return stage + (2 if hard else 1)


func _banner() -> String:
	if staggered: return "花茎断裂 · 下次攻击减弱"
	if charging: return "即将吸能 · 最多 %d EP" % _limit()
	if stored > 0: return "已吸 %d EP · 强力挥藤" % stored
	if parts[FLOWER].hp <= 0: return "悬花已破 · 不再吸能"
	return "护叶遮蔽 · 本体减伤两成" if parts[LEAF].hp > 0 else "花茎舒展 · 挥藤后吸能"


func hint() -> String:
	if charging: return "防御挡吸取，或 W 击破悬花"
	if stored > 0: return "W 击破悬花清空储能，或防御"
	if parts[FLOWER].hp > 0: return "W 击破悬花，截断供能"
	if parts[LEAF].hp > 0: return "E 击破护叶，解除本体减伤"
	return "Q 集中攻击本体"


func snapshot(ended: bool) -> Dictionary:
	return {"phase":PHASES[stage],"stored":stored,"limit":_limit(),
		"next":"" if ended else move().name,"banner":_banner(),"hint":"" if ended else hint()}


func preview(damage: int, attack: Dictionary) -> int:
	if part == BODY and parts[LEAF].hp > 0:
		attack.leaf_absorbed = floori(damage * .2)
		return damage - attack.leaf_absorbed
	return damage


func take_hit(damage: int) -> String:
	var victim: Dictionary = parts[part]
	victim.hp = maxi(0, victim.hp - damage)
	if part == BODY:
		body.hp = victim.hp
		if body.hp == 0:
			charging = false
			staggered = false
			stored = 0
			return ""
		var next := 3 if body.hp*3 <= body.max_hp else (2 if body.hp*3 <= body.max_hp*2 else 1)
		if next > stage:
			stage = next
			if parts[FLOWER].hp > 0: return "%s！悬花最多可吸取 %d EP。" % [PHASES[stage],_limit()]
			return "%s！宿主加重挥藤。" % PHASES[stage]
	elif victim.hp == 0:
		var destroyed := part
		select_part(BODY)
		if destroyed == LEAF:
			return "护叶破碎，本体不再减伤！"
		staggered = true
		charging = false
		stored = 0
		return "悬花脱落，储能清空，无法再吸取 EP！"
	return ""


func move() -> Dictionary:
	var title := "垂蔓横扫"
	var power := 43 + 6*(stage-1)
	if staggered:
		title = "萎藤回摆"
		power = 12
	elif charging:
		title = "悬花汲蜜"
		power = 16
	elif stored > 0:
		title = "蜜脉振藤"
		power += 19*stored
	return {"name":title,"kind":"attack","element":"木","cost":0,"power":power,"physical":not charging}


## 仅在行动成功后、受击消耗防御与换人之前扣除 EP。预告、选招和伤害试算均只读。
func siphon(target: Dictionary, event: Dictionary, battle) -> void:
	if not charging:
		event.orchid_spent = stored
		return
	var blocked: bool = target.guard or target.get("evade",false)
	stored = 0 if blocked else battle.drain_ep(0,_limit())
	event.orchid_blocked = blocked
	event.orchid_drain = stored


func report(event: Dictionary) -> String:
	if event.get("orchid_blocked",false): return "  挡下吸取，未损失 EP。"
	if event.has("orchid_drain"):
		if stored == 0: return "  无 EP 可吸，挥藤未增强。"
		return "  吸取 %d EP，下一击增强。" % stored
	return ""


func finish_action() -> void:
	_actions += 1
	if charging:
		charging = false
	else:
		stored = 0
		staggered = false
		charging = parts[FLOWER].hp > 0
