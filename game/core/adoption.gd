extends RefCounted
## 用借出的个体登记足迹，不以同种的野生个体代替。两处都可以先去。
const Habitats = preload("habitats.gd")
const PAIR := ["ember","tide"]
const OBSERVE_RANGE := 165.0
const DURATION := 1.0
var origin := Vector2.INF
var elapsed := 0.0
var watching := ""


static func ready(t) -> bool:
	return t.marks.has("adopt_ember") and t.marks.has("adopt_tide")


static func next_stop(t) -> String:
	if not t.marks.has("adopt_start") or ready(t): return "lab"
	for id in PAIR:
		if not t.marks.has("adopt_"+id) and t.zone==Habitats.zone(id): return id
	return "tide" if t.marks.has("adopt_ember") else "ember"


static func partner(t, id:String) -> Dictionary:
	for group in [t.party,t.storage]:
		for u in group:
			if u.id==id and u.get("loan",false): return u
	return {}


static func traveling(t, id:String) -> bool:
	for u in t.party:
		if u.id==id and u.get("loan",false): return true
	return false


static func directions(t) -> String:
	if t.marks.has("adopted"): return "两枚脚印，留在了同一页。"
	var id := next_stop(t)
	if id=="lab":
		return "海铃镇 · 喷泉北侧研究所，找研究员按 A "+("办理收养" if ready(t) else "领取委托")
	if not traveling(t,id): return "先从仓库带上借用的"+("炭团獾" if id=="ember" else "浪花獭")+"家族伙伴"
	return ("滨海草原 · 暖石坡" if id=="ember" else "退潮石滩 · 贝壳浅湾")+"，在同族栖息地附近停步一秒"


func reset() -> void:
	origin=Vector2.INF
	elapsed=0.0
	watching=""


func survey(c,dt:float) -> void:
	var t=c.journey
	if not t.marks.has("adopt_start") or t.marks.has("adopted"): return
	var id:=next_stop(t)
	var feet:Vector2=c.explorer.player.position
	var land=c.explorer.town
	if id=="lab" or t.zone!=Habitats.zone(id) or not land.NESTS.has(id) or not traveling(t,id):
		reset()
		return
	var post:Vector2=land.NESTS[id]
	if feet.distance_to(post)>OBSERVE_RANGE or origin.distance_to(feet)>5 or watching!=id:
		reset()
		if feet.distance_to(post)>OBSERVE_RANGE: return
		watching=id
		origin=feet
	elapsed+=minf(dt,.1)
	if elapsed<DURATION: return
	reset()
	t.marks["adopt_"+id]=true
	c._notice("炭团獾在暖沙里印下一朵梅花。" if id=="ember" else "浪花獭把小贝壳按在了脚印旁边。")
	if ready(t): c._notice("两枚脚印都齐了！回研究所找研究员按 A 办理收养。")
	c._save()
