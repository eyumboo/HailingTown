extends RefCounted
## 只有这五个终形使用分层动画。按 art 键匹配，和家族、名字、配招槽位无关。
const Species = preload("../battle/species.gd")
const Growth = preload("../battle/growth.gd")
const Forms = preload("../core/forms.gd")
const Registry = preload("../battle/showcase.gd")
const LOCALS := ["ray","spark","reed","crag","ember","tide","lamp","oat"]
const IDS := ["ember_2","reed_2","crag_2","ray_2","ex18"]
const FAMILY := ["ember","reed","crag","ray","ex18"]
const MOVES := ["炭鳞暴冲","苇哨三叠","白礁重压","浪纱掠影","蹼掌惊雷"]
const TERRAIN := ["meadow","forest","shore","shore","forest"]
const FOCUS := [Vector2(.779,.639),Vector2(.228,.412),Vector2(.486,.491),Vector2(.316,.824),Vector2(.397,.478)]
const CUT_SECONDS := 0.86
const ATTACK_SECONDS := 1.12
const SHAPES := [
	"四足奔袭","长翼振鸣","重甲挥钳","双鳍滑翔","蓄力跃击"
]
static var _parts := {}


static func sample(i: int) -> Dictionary:
	var id: String = FAMILY[i]
	var unit := Species.make(id)
	unit.level = 8
	unit.stage = Forms.count_for(id)-1
	unit.iv = [1,1,1,1,1,1]
	unit["trait"] = {"name":"专注"}
	Growth.ensure(unit)
	Growth.equip(unit,1,6)
	Growth.equip(unit,3,Growth.SIGNATURE_INDEX)
	unit.hp = unit.max_hp
	return unit


static func squad(first: int, count: int) -> Array:
	var result := []
	for j in count:
		result.append(sample((first+j)%IDS.size()))
	return result


# 保留原 58 族的演出顺序，将遗湾新伙伴追加到末尾。
static func families() -> Array:
	var out := LOCALS.duplicate()
	for id in Forms.NAMES:
		if not id.begins_with("bay") and not id.begins_with("sky") and not (id.begins_with("bud") or id.begins_with("sun")): out.append(id)
	for id in Forms.NAMES:
		if id.begins_with("bay") or id.begins_with("sky") or (id.length() >= 5 and (id.begins_with("bud") or id.begins_with("sun"))): out.append(id)
	return out


static func signature_name(family: String) -> String:
	if family in Growth.SIGNATURES: return Growth.SIGNATURES[family][0]
	if family in Forms.NAMES: return Registry.LIST[int(family.substr(2))-1][4]
	return ""


static func is_feature(art: String, event: Dictionary) -> bool:
	if event.get("kind")!="attack": return false
	var title := signature_name(art.get_slice("_",0))
	return not title.is_empty() and event.get("name")==title


static func body(c: CanvasItem, art: String, root: Transform2D, clip: String, p: float, clock: float, tint := Color.WHITE) -> void:
	if not _parts.has(art):
		_parts[art] = load("res://art/motion/%s.gd" % art)
	_parts[art].draw(c,root,clip,clampf(p,0,1),clock,tint)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


static func lift(art: String, action: String, p: float, clock: float) -> float:
	var soaring := art in ["reed_2","ray_2"]
	var altitude := 12.0+6.5*sin(clock*3.85) if soaring else 0.0
	if action == "faint": return altitude*(1.0-smoothstep(.04,.6,p))
	if action in ["hit","guard","low"]: return altitude
	if action == "move" and art=="ex18":
		return 46*sin(PI*clampf(fposmod(clock,0.8)/.59,0,1))
	if action in ["physical","special","signature"]:
		var strike := action=="signature"
		var travel := sin(PI*clampf((p-.108)/.385,0,1))
		var retreat := sin(PI*clampf((p-.49)/.382,0,1))
		match art:
			"ember_2": return (26.0 if strike else 12.0)*travel+9.0*retreat
			"crag_2": return (36.0 if strike else 6.0)*travel+6.0*retreat
			"ex18": return (67.0 if strike else 30.0)*sin(PI*clampf((p-.083)/.341,0,1))+16.0*retreat
			"reed_2": return altitude+26*travel+12*retreat
			"ray_2": return altitude+21*travel+17*retreat
	return altitude
