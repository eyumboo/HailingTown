extends RefCounted
## 野外能力只借用同行伙伴的物种属性。地点、奖励和反馈均与战斗招式、EP、队伍排序无关。
const Species := preload("../battle/species.gd")
const Supplies := preload("supplies.gd")
const Scene := preload("../world/power_scene.gd")
const DURATION := 1.55
const ACTIONS := {"火":"烧藤","水":"驱动水轮","木":"生藤","雷":"供电","冰":"冻水",
	"风":"散雾","土":"碎石","光":"照明","暗":"揭开机关","无":"寻物"}
const RESULTS := {"火":"枯藤烧尽，箱盖弹开了","水":"水轮带起了沉底的网兜","木":"新藤托起了一篮果实",
	"雷":"信号灯亮了，补给柜已通电","冰":"水面结冰，冰层托起了包裹","风":"雾散了，露出一只风向标",
	"土":"碎石滚落，露出了矿脉","光":"引航灯亮起，照出了暗格","暗":"月影移开，机关锁解开了","无":"找到了埋在地下的失物"}
const FINISHED := {"火":"空木箱","水":"转动的水轮","木":"开花的新藤","雷":"接通的信号灯","冰":"结冰的水洼",
	"风":"迎风的风向标","土":"闪亮的矿脉","光":"点亮的引航灯","暗":"开启的月影锁","无":"挖开的土堆"}

# 各行依次为属性、现有道具编号或金币、数量。老图附脚底坐标，新图坐标取自地图 sites。
const POINTS := {
	"meadow":{"skill":["火","potion",2,Vector2(266,511)],"skill2":["无","coins",40,Vector2(720,600)]},
	"shore":{"skill":["水","revive",1,Vector2(992,618)],"skill2":["冰","net",2,Vector2(844,394)]},
	"forest":{"skill":["木","cleanse",2,Vector2(594,377)],"skill2":["暗","lure",1,Vector2(1080,568)]},
	"magnet":{"skill":["土","coins",75,Vector2(573,565)],"skill2":["光","tonic",2,Vector2(1286,449)]},
	"rail":{"skill":["雷","group",1,Vector2(479,381)],"skill2":["风","lure",2,Vector2(1255,545)]},
	"yard":{"skill":["无","coins",80]},
	"rust":{"skill":["风","tonic",2]},
	"loft":{"skill":["木","group",2],"skill2":["光","revive",2]},
	"mine":{"skill":["土","coins",120]},
	"dock":{"skill":["水","net",3]},
	"cold":{"skill":["冰","lure",3],"skill2":["暗","coins",130]},
	"works":{"skill":["火","cleanse",3]},
	"hangar":{"skill":["雷","coins",180]},
}


static func spots(zone: String) -> Dictionary:
	var result := {}
	for id in POINTS.get(zone,{}):
		var row: Array = POINTS[zone][id]
		if row.size()==4: result[id] = row[3]
	return result


static func element(zone: String, id: String) -> String:
	return POINTS[zone][id][0] if POINTS.has(zone) and POINTS[zone].has(id) else ""


static func _key(zone: String, id: String) -> String:
	return "rt_%s_%s" % [zone,id]


static func _helper(t, kind: String) -> Dictionary:
	for member in t.party:
		var family: String = member.get("id","")
		if family in Species.WILD and Species.DATA[family][1]==kind: return member
	return {}


static func can_use(t, id: String) -> bool:
	var kind := element(t.zone,id)
	return kind!="" and not t.marks.has(_key(t.zone,id)) and not _helper(t,kind).is_empty()


static func prompt(t, id: String) -> String:
	var kind := element(t.zone,id)
	if kind=="": return ""
	if t.marks.has(_key(t.zone,id)): return FINISHED[kind]+" · 已探索"
	if _helper(t,kind).is_empty(): return "%s · 需要%s属性伙伴" % [ACTIONS[kind],kind]
	return "%s · %s" % [kind,ACTIONS[kind]]


static func use(t, id: String) -> String:
	var kind := element(t.zone,id)
	if kind=="": return ""
	var key := _key(t.zone,id)
	if t.marks.has(key): return FINISHED[kind]+"，已经探索过了。"
	var helper := _helper(t,kind)
	if helper.is_empty(): return "把%s属性伙伴带在队里，就能%s。" % [kind,ACTIONS[kind]]
	var row: Array = POINTS[t.zone][id]
	var item: String = row[1]
	var amount: int = row[2]
	var reward: String
	if item=="coins":
		if not t.grant(amount): return "金币放不下了，稍后再来。"
		reward = "%d 金币" % amount
	else:
		if not t._receive({item:amount}): return "道具数量已达上限，稍后再来。"
		reward = "%s ×%d" % [Supplies.name_of(item),amount]
	t.marks[key] = true
	t.field_cast = {"key":key,"helper":helper.duplicate(true)}
	var name: String = helper.get("nickname","")
	if name.is_empty(): name = helper.get("name",Species.DATA[helper.id][0])
	return "%s帮了忙！%s。获得%s。" % [name,RESULTS[kind],reward]


static func draw(c: CanvasItem, t, sites: Dictionary, clock: float) -> void:
	for id in POINTS.get(t.zone,{}):
		var row: Array = POINTS[t.zone][id]
		var at: Variant = sites.get(id,row[3] if row.size()==4 else null)
		if not at is Vector2 or not at.is_finite(): continue
		var key := _key(t.zone,id)
		var phase := -1.0
		if t.marks.has(key):
			phase = 1.0
			if t.field_cast.get("key")==key:
				if not t.field_cast.has("start"): t.field_cast.start = clock
				phase = clampf((clock-t.field_cast.start)/DURATION,0.0,1.0)
				if phase>=1.0: t.field_cast.clear()
		Scene.new().paint(c,at,row[0],clock,phase,phase<0.0 and can_use(t,id))
		if phase>=0. and phase<1. and t.field_cast.has("helper"):
			if not t.field_cast.has("actor"):
				t.field_cast.actor=load("res://art/life/pair_actor.gd").new()
			var flip:bool=t.feet.x<at.x
			t.field_cast.actor.draw(c,t.field_cast.helper,row[0],at+Vector2(68 if flip else -68,6),phase*DURATION,1.,flip)
