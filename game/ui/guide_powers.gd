extends RefCounted
## 图鉴、培养、筛选、队伍分析共用的野外能力和终极技分类。无论进化阶段，都按家族取属性。
const Species := preload("../battle/species.gd")
const Ultimate := preload("../battle/ultimate.gd")
const FieldPower := preload("../core/field_power.gd")
const Habitats := preload("../core/habitats.gd")
const TYPES := ["火","水","木","雷","冰","风","土","光","暗","无"]
const NAMES := FieldPower.ACTIONS
const RIDGE := preload("../core/ridge_story.gd").NAMES
const MODES := ["物攻","特攻","双攻","支援"]
const FILTERS := ["","物攻","特攻","双攻","支援","连击","已解锁","待培养"]
# 九格像素符号。水轮、藤苗、灯火等统一使用实色轮廓和一档高光。
const ICONS := {
	"火":[16,24,56,122,255,239,199,102,60],
	"水":[56,214,146,124,471,124,146,214,56],
	"木":[0,7,15,238,252,48,16,16,124],
	"雷":[28,56,112,254,60,24,48,96,64],
	"冰":[16,186,84,56,511,56,84,186,16],
	"风":[12,18,510,0,511,0,254,18,12],
	"土":[0,0,60,118,231,475,447,511,0],
	"光":[16,146,56,124,383,124,56,146,16],
	"暗":[56,112,226,231,450,224,241,126,60],
	"无":[120,204,390,390,204,124,14,7,3],
}
const INKS := {
	"火":"b64924","水":"10658f","木":"316c34","雷":"86511d","冰":"30678b",
	"风":"086d69","土":"835125","光":"986126","暗":"6949a1","无":"565d70",
}


static func icon(c:Control,element:String,center:Vector2,scale_px:=3) -> void:
	var ink:=Color(INKS[element])
	var rows:Array=ICONS[element]
	var origin:=(center-Vector2.ONE*scale_px*4.5).round()
	for y in 9:
		for x in 9:
			var mask:=1<<(8-x)
			if not (int(rows[y])&mask): continue
			var highlight:=y==0 or not (int(rows[y-1])&mask)
			c.draw_rect(Rect2(origin+Vector2(x,y)*scale_px,Vector2.ONE*scale_px),ink.lightened(.24) if highlight else ink)


static func element(id:String) -> String:
	return Species.DATA[id][1]


static func places(kind:String,marks:={}) -> String:
	var locations:=PackedStringArray()
	for zone in FieldPower.POINTS:
		for point in FieldPower.POINTS[zone]:
			if FieldPower.element(zone,point)!=kind: continue
			var label:String=Habitats.ZONES.get(zone,RIDGE.get(zone,zone))
			if marks.has("rt_%s_%s"%[zone,point]): label+="（已探索）"
			locations.append(label)
	return "、".join(locations)


static func mode(id:String,move:Dictionary) -> String:
	if move.is_empty(): return ""
	if move.kind=="support": return "支援"
	# 双极雷闸按目标双防选类，其余双攻技按自身攻强选类。
	if id=="ex19" or move.get("adapt",false): return "双攻"
	return "物攻" if move.physical else "特攻"


static func levels(groups:Array) -> Dictionary:
	var result:={}
	for group in groups:
		for u in group:
			result[u.id]=maxi(result.get(u.id,0),u.get("level",1))
	return result


static func matches(id:String,option:String,owned:Dictionary) -> bool:
	if option.is_empty(): return true
	var move:=Ultimate.info(id)
	if move.is_empty(): return false
	match option:
		"已解锁": return owned.get(id,0)>=Ultimate.LEVEL
		"待培养": return owned.has(id) and owned[id]<Ultimate.LEVEL
		"连击": return move.get("hits",1)>1
	return mode(id,move)==option


static func conditions(option:String) -> String:
	match option:
		"已解锁": return "队伍和仓库里，至少一只同族已达 Lv.%d。"%Ultimate.LEVEL
		"待培养": return "已有同行或仓库伙伴，但同族都未达 Lv.%d。"%Ultimate.LEVEL
		"双攻": return "根据自身攻击或对方防御，切换物攻与特攻。"
		"连击": return "单次发动可连续命中两次及以上，含条件追击。"
		"支援": return "直接为己方提供治疗、减伤、回能等帮助。"
	return "按终极技的攻击方式筛选，独立于伙伴的加点倾向。"
