extends RefCounted
## 展览馆使用图册传入的纹理。时间以秒计，可暂停、倒带或重播。
const Ultimate := preload("res://battle/ultimate.gd")
const Growth := preload("res://battle/growth.gd")
const Showcase := preload("res://battle/showcase.gd")
const Stage := preload("fx/theatre.gd")
const LABELS := {"idle":"待机","move":"移动","attack":"普通攻击","hurt":"受击"}
const LENGTH := {"idle":3.2,"move":2.4,"attack":1.12,"hurt":1.0,"signature":1.36,"ultimate":Ultimate.DURATION}


static func duration(action: String) -> float:
	return LENGTH.get(action,LENGTH.idle)


static func title(form: Dictionary, action: String) -> String:
	var id: String = form.get("id","")
	if action == "ultimate": return Ultimate.DATA.get(id,{}).get("name","终极技")
	if action == "signature":
		if id in Growth.FIELD_INFO: return Showcase.special(id).name
		if id in Growth.SIGNATURES: return Growth.SIGNATURES[id][0]
		return "专属技"
	return LABELS.get(action,LABELS.idle)


static func draw(c: Control, box: Rect2, form: Dictionary, action: String, elapsed: float) -> void:
	if not box.has_area() or form.get("id","") not in Stage.CARDS: return
	if not action in LENGTH: action = "idle"
	var t := maxf(0.,elapsed)/duration(action)
	if action in ["idle","move"]: t = fposmod(t,1.)
	Stage.new().perform(c,box,form,action,t)
