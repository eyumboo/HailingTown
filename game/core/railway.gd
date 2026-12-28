extends RefCounted
## 雾礁线。所有需要一次性保存的事件都使用存档 marks，战斗结果单独核对。
const Species=preload("res://battle/species.gd")
const Growth=preload("res://battle/growth.gd")
const Forms=preload("forms.gd")
const Gear=preload("gear.gd")
const LINE:=["town","train","depot","magnet","rail","pump","grid","core"]
const STATION:=Vector2(658,338)
const START:=Vector2(-100,-100)
const MECHANISMS:=["power","intake","drain","relay","grounded"]
const TITLES:={"magnet":"修堤匠 岩叔","rail":"守望人 望川","elite":"守闸精英","boss":"轰雷巨鹿","hard":"轰雷巨鹿 · 过载"}
const ROSTER:={"magnet":["ex31","ex34","ex19"],"rail":["ex17","ex49","ex05","ex37"],"elite":["ex28","ex16","ex44","ex23"]}
const RANKS:={"magnet":10,"rail":12,"elite":14,"boss":15,"hard":20}
const ZONES:={"magnet":"magnet","rail":"rail","elite":"grid","boss":"core","hard":"core"}
const XP:={"magnet":70,"rail":84,"elite":96,"boss":120,"hard":150}
const CLUES:={
	"magnet":"长堤被冲开一道口子。我那几个小家伙挡了一整夜的浪，你也来试试这道堤有多结实？",
	"rail":"看对面的塔灯。每当鹿角亮起，整条铁路就暗一次。想去塔下，先试试接住这一击。",
	"elite":"旧闸门的四位守卫听见了电流声。击败它们，升降机就能放行。",
	"boss":"两束电光沿铜角汇合。盯住角根，赶在放电前破坏蓄能部位。",
	"hard":"满载的机组再次响起。轰雷巨鹿进入过载状态，请为连续放电做好准备。"
}
const NAMES:={
	"power":"站台电源","guest":"乘客的委托","keeper":"值班员","switch":"扳动道岔","cache":"沿线宝箱","cave":"磁晶暗洞",
	"intake":"进水阀","drain":"排水阀","relay":"旋转旁路","grounded":"接地开关","elite":"守闸精英","chest":"隐藏宝箱",
	"boss":"轰雷巨鹿","hard":"过载挑战","west":"西侧电闸","east":"东侧电闸"
}
const FLAGS:={"power":"isle_power","switch":"isle_rail_switch","chest":"isle_chest","guest":"isle_letter","cave":"isle_cave","elite":"isle_elite","boss":"isle_boss","hard":"isle_hard","grounded":"isle_grounded"}
const STEPS:={
	"train":["guest","forward"],"depot":["power","forward"],"magnet":["east"],"rail":["switch","east"],
	"pump":["intake","drain","forward"],"grid":["west","east","elite","forward"],"core":["boss","hard"]
}


static func title(c,id:String) -> String:
	var z:String=c.journey.zone
	if id=="rival": return TITLES.get(z,"邀战")
	if z in ["magnet","rail"] and id in ["east","west"] or id in ["back","forward"]:
		var to:String=LINE[LINE.find(z)+(1 if id in ["east","forward"] else -1)]
		return "往"+c.ZONE_NAMES[to]
	return NAMES.get(id,"调查")


static func flag(z:String,id:String) -> String:
	if id in ["rival","cache"]: return "isle_"+z+"_"+id
	return FLAGS.get(id,"")


static func target(t) -> String:
	var m:Dictionary=t.marks
	match t.zone:
		"train": return "forward" if m.has("isle_post") or m.has("isle_letter") else "guest"
		"depot":
			if m.has("isle_post") and not m.has("isle_letter"): return "keeper"
			return "forward" if m.has("isle_power") else "power"
		"magnet": return "cave" if m.has("isle_boss") and not m.has("dive_whale") else "east"
		"rail": return "east" if m.has("isle_rail_switch") else "switch"
		"pump":
			if m.has("isle_pump"): return "forward"
			if m.has("isle_intake"): return "drain"
			return "intake"
		"grid":
			if not m.has("isle_grid"): return "east" if m.has("isle_west") else "west"
			return "elite" if not m.has("isle_elite") else "forward"
		"core": return "boss" if not m.has("isle_boss") else "hard"
	return ""


static func objective(t) -> String:
	var m:Dictionary=t.marks
	match t.zone:
		"train": return "走向车厢另一端，下车前可以和乘客聊聊"
		"depot":
			if not m.has("isle_power"): return "接通站台电源，恢复快旅"
			if m.has("isle_post") and not m.has("isle_letter"): return "把车上的明信片交给值班员"
			return "前往磁砂海岸，沿铁路寻找停电源头"
		"magnet": return "北崖暗洞的潜艇可前往深海远征" if m.has("isle_boss") else "东行至高架铁路，北崖下有座暗洞"
		"rail": return "穿过东端的检修口" if m.has("isle_rail_switch") else "扳动北侧道岔，接通东端检修线"
		"pump": return "泵房已通，前往配电层" if m.has("isle_pump") else "关进水再排水，或旋转旁路接线"
		"grid":
			if not m.has("isle_grid"): return "转动两端电闸，让箭头相向"
			if not m.has("isle_elite"): return "击败守闸精英，可额外接地削弱首领"
			return "升降机已就绪，可前往深海机组"
		"core":
			if m.has("isle_hard"): return "两场挑战已完成，列车恢复通行"
			if m.has("isle_boss"): return "过载已开放   ·   磁砂海岸北崖可出海"
			return "接地已生效，挑战轰雷巨鹿" if m.has("isle_grounded") else "挑战轰雷巨鹿，或回配电层接地"
	return ""


static func ready_for(t,id:String) -> bool:
	if t.zone!=ZONES.get(id,""): return false
	if id=="hard": return t.marks.has("isle_boss")
	return true


static func team(id:String) -> Array:
	var members:=[]
	for key in ROSTER.get(id,[]):
		var unit:=Species.make(key)
		unit.iv=[1,1,1,1,1,1]
		unit["trait"]={"name":["灵巧","坚韧","专注","强力"][members.size()]}
		unit.level=RANKS[id]
		unit.stage=Forms.count_for(key)-1
		Growth.ensure(unit)
		Growth.auto_spend(unit)
		Growth.equip(unit,3,Growth.SIGNATURE_INDEX)
		unit.hp=unit.max_hp
		members.append(unit)
	return members


static func valid(t,id:String,s:Dictionary) -> bool:
	if s.has("_rail_paid") or not ready_for(t,id) or s.get("outcome") not in ["won","lost"]: return false
	var won:bool=s.outcome=="won"
	if s.get("winner")!=(0 if won else 1) or not t._valid_party(s): return false
	if s.teams[0].any(func(u):return u.hp>0)!=won: return false
	var enemy:Variant=s.teams[1]
	if not enemy is Array or enemy.is_empty() or enemy.any(func(u):return u.hp>0)==won: return false
	if id in ["boss","hard"]:
		return s.get("reactor",false) and s.get("boss",false) and s.get("hard",false)==(id=="hard") and enemy.size()==1 and enemy[0].id=="reactor"
	if not s.get("trainer",false) or enemy.size()!=ROSTER[id].size(): return false
	for i in enemy.size():
		if enemy[i].id!=ROSTER[id][i] or enemy[i].level!=RANKS[id]: return false
	return true


static func finish(t,id:String,s:Dictionary) -> String:
	if not valid(t,id,s): return ""
	s._rail_paid=true
	t.unlock_report=""
	t.last_report=""
	t.heal()
	if s.outcome=="lost": return "全队已经恢复，可原地重试。"
	t._grant(s,XP[id])
	t.heal()
	var key:String="isle_"+id+("_rival" if id in ["magnet","rail"] else "")
	if t.marks.has(key): return "再战获胜，伙伴们已恢复。"
	var gear:String={"boss":"axle","hard":"surge"}.get(id,"")
	var cash:int={"magnet":60,"rail":80,"elite":100,"boss":180,"hard":240}[id]
	if not t.grant(cash,gear): return "奖励容量不足，请整理后再战。"
	t.marks[key]=true
	var suffix:="  ·  "+Gear.name_of(gear) if gear!="" else ""
	return "首胜  +%d 金币"%cash+suffix
