extends RefCounted
## 所有接口均以 1536×1024 地图中的脚底为准。门的进入条件由旅行层判定。
const NAMES := {
	"skydock":"星落平台", "plumetown":"风羽镇", "cloudfield":"云牧草原",
	"invertwood":"倒悬森林", "windgorge":"逐风峡谷", "boltisle":"雷暴浮岛",
	"skycity":"天空王城", "skytemple":"苍穹神殿",
}
const SITES := {
	"skydock":{"portal":Vector2(94,522),"box":Vector2(513,893)},
	"plumetown":{"shop":Vector2(402,427),"board":Vector2(773,399),"box":Vector2(1240,889)},
	"cloudfield":{"beacon":Vector2(520,392),"box":Vector2(520,895)},
	"invertwood":{"beacon":Vector2(1020,384),"box":Vector2(1020,889)},
	"windgorge":{"beacon":Vector2(496,378),"box":Vector2(496,883)},
	"boltisle":{"beacon":Vector2(920,394),"elite":Vector2(1260,394),"box":Vector2(920,895)},
	"skycity":{"shop":Vector2(280,430),"board":Vector2(501,377),"duel":Vector2(657,390),
		"door":Vector2(1251,334),"box":Vector2(526,890)},
	"skytemple":{"boss":Vector2(837,436),"altar":Vector2(1236,340),"box":Vector2(1097,904)},
}

const NESTS := {
	"skydock":{}, "plumetown":{},
	"cloudfield":{"sky01":Vector2(266,306),"sky02":Vector2(752,298),"sky03":Vector2(1166,308),
		"sky04":Vector2(312,640),"sky05":Vector2(1248,638),
		"bud02":Vector2(586,278)},
	"invertwood":{"sky06":Vector2(300,336),"sky07":Vector2(788,326),"sky08":Vector2(1278,298),
		"sky09":Vector2(344,640),"sky10":Vector2(828,640),
		"bud10":Vector2(1314,661)},
	"windgorge":{"sky11":Vector2(252,346),"sky12":Vector2(1044,298),
		"sky13":Vector2(622,642),"sky14":Vector2(1262,638),
		"bud04":Vector2(354,656),
		"bud12":Vector2(1354,326)},
	"boltisle":{"sky15":Vector2(288,310),"sky16":Vector2(462,358),
		"sky17":Vector2(414,640),"sky18":Vector2(1212,638),
		"bud06":Vector2(1080,228)},
	"skycity":{},
	"skytemple":{"sky19":Vector2(618,332),"sky20":Vector2(730,636),
		"bud01":Vector2(930,203)},
}

# 迎风口横跨两块主岛，南侧支路的风眼与浮岛宝箱一一对齐。
const RIFT := {"skydock":769,"plumetown":1034,"cloudfield":958,"invertwood":546,
	"windgorge":804,"boltisle":683,"skycity":876,"skytemple":396}
const WEST := Vector2(82,512)
const EAST := Vector2(1454,512)
const FROM_WEST := Vector2(210,512)
const FROM_EAST := Vector2(1326,512)
const SPAWN := {
	"skydock":Vector2(256,512),"plumetown":FROM_WEST,"cloudfield":FROM_WEST,
	"invertwood":FROM_WEST,"windgorge":FROM_WEST,"boltisle":FROM_WEST,
	"skycity":FROM_WEST,"skytemple":FROM_WEST,
}
# 每条边的两端各存 [本区出口, 从对面回来时的落脚点]。跨世界的 portal 不在此表。
const GATES := {
	"skydock":{"plumetown":[EAST,FROM_EAST]},
	"plumetown":{"skydock":[WEST,FROM_WEST],"cloudfield":[EAST,FROM_EAST]},
	"cloudfield":{"plumetown":[WEST,FROM_WEST],"invertwood":[EAST,FROM_EAST]},
	"invertwood":{"cloudfield":[WEST,FROM_WEST],"windgorge":[EAST,FROM_EAST]},
	"windgorge":{"invertwood":[WEST,FROM_WEST],"boltisle":[EAST,FROM_EAST]},
	"boltisle":{"windgorge":[WEST,FROM_WEST],"skycity":[EAST,FROM_EAST]},
	"skycity":{"boltisle":[WEST,FROM_WEST],"skytemple":[EAST,FROM_EAST]},
	"skytemple":{"skycity":[WEST,FROM_WEST]},
}
const LINKS := GATES


static func gates(zone: String) -> Array:
	var out := []
	for target: String in GATES.get(zone,{}):
		out.append({"to":target,"pos":GATES[zone][target][0],"arrival":GATES[target][zone][1]})
	return out


static func anchor(zone: String) -> Vector2:
	# 星落平台南端有一排山石，需要在石前起飞。
	return Vector2(SITES[zone].box.x,624 if zone=="skydock" else 658)


static func done(zone: String, id: String, flags: Dictionary) -> bool:
	return flags.has("sky_"+id+("_"+zone if id in ["beacon","box"] else ""))


static func wind_open(zone: String, flags: Dictionary) -> bool:
	return not SITES[zone].has("beacon") or done(zone,"beacon",flags)
