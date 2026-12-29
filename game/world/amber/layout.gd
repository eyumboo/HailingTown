extends RefCounted
## 琥珀沙海。1536×1024 地图脚底，站点与巢位是可落脚点。过去和现世共用主路。
const NAMES := {
	"sands":"落金沙丘", "moonwell":"月泉镇", "bonefield":"白骨荒原", "jadepool":"翡翠绿洲",
	"sandrift":"流沙峡谷", "mirage":"万镜王城", "sunken":"沉没古都", "hourtemple":"永恒沙漏神殿",
}
const SITES := {
	"sands":{"portal":Vector2(323,337),"dial":Vector2(756,327),"box":Vector2(1180,756)},
	"moonwell":{"shop":Vector2(365,391),"board":Vector2(1178,402),"box":Vector2(526,724)},
	"bonefield":{"dial":Vector2(334,365),"elite":Vector2(1169,374),"box":Vector2(840,765)},
	"jadepool":{"dial":Vector2(1049,360),"well":Vector2(406,333),"box":Vector2(380,758)},
	"sandrift":{"dial":Vector2(356,359),"elite":Vector2(1183,360),"box":Vector2(1254,809)},
	"mirage":{"shop":Vector2(377,404),"board":Vector2(1141,403),"door":Vector2(768,341),
		"tale":Vector2(1016,716),"box":Vector2(453,745)},
	"sunken":{"dial":Vector2(355,364),"bridge":Vector2(712,438),"tale":Vector2(1205,740),
		"box":Vector2(333,787)},
	"hourtemple":{"boss":Vector2(769,405),"altar":Vector2(1134,415),"box":Vector2(974,745)},
}
# 限定族只由列传授予。两个城镇无明雷。
const NESTS := {
	"sands":{"sun01":Vector2(1205,331),"sun02":Vector2(374,726)},
	"moonwell":{},
	"bonefield":{"sun03":Vector2(765,296),"sun04":Vector2(355,720),"sun05":Vector2(1173,715)},
	"jadepool":{"sun06":Vector2(756,213),"sun07":Vector2(768,671),"sun08":Vector2(1138,738)},
	"sandrift":{"sun09":Vector2(1119,682),"sun10":Vector2(375,730),"sun11":Vector2(445,185)},
	"mirage":{},
	"sunken":{"sun12":Vector2(1164,356),"sun13":Vector2(769,780)},
	"hourtemple":{"sun14":Vector2(584,596)},
}
const WEST := Vector2(88,512)
const EAST := Vector2(1448,512)
const FROM_WEST := Vector2(224,512)
const FROM_EAST := Vector2(1312,512)
const SPAWN := {
	"sands":Vector2(756,512),"moonwell":FROM_WEST,"bonefield":FROM_WEST,"jadepool":FROM_WEST,
	"sandrift":FROM_WEST,"mirage":FROM_WEST,"sunken":FROM_WEST,"hourtemple":FROM_WEST,
}
# 每条边的本区出口和从对区返回的落脚点。跨世界的入口由旅行层响应 portal。
const GATES := {
	"sands":{"moonwell":[EAST,FROM_EAST]},
	"moonwell":{"sands":[WEST,FROM_WEST],"bonefield":[EAST,FROM_EAST]},
	"bonefield":{"moonwell":[WEST,FROM_WEST],"jadepool":[EAST,FROM_EAST]},
	"jadepool":{"bonefield":[WEST,FROM_WEST],"sandrift":[EAST,FROM_EAST]},
	"sandrift":{"jadepool":[WEST,FROM_WEST],"mirage":[EAST,FROM_EAST]},
	"mirage":{"sandrift":[WEST,FROM_WEST],"sunken":[EAST,FROM_EAST]},
	"sunken":{"mirage":[WEST,FROM_WEST],"hourtemple":[EAST,FROM_EAST]},
	"hourtemple":{"sunken":[WEST,FROM_WEST]},
}
const LINKS := GATES


static func gates(zone: String) -> Array:
	var out := []
	for target: String in GATES.get(zone,{}):
		out.append({"to":target,"pos":GATES[zone][target][0],"arrival":GATES[target][zone][1]})
	return out


static func past(zone: String, flags: Dictionary) -> bool:
	return zone in SITES and SITES[zone].has("dial") and flags.has("amber_past_"+zone)


static func done(zone: String, id: String, flags: Dictionary) -> bool:
	match id:
		"dial","elite","box": return flags.has("amber_"+id+"_"+zone)
		"tale": return flags.has("tale_done_sun19" if zone=="sunken" else "tale_done_sun20")
		"board": return flags.has("amber_intro" if zone=="moonwell" else "amber_ledger")
		"shop": return false
		_: return flags.has("amber_"+id)
