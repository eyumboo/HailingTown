extends RefCounted

## 地图单位是原画中的一个像素。所有互动点取“按下确认时的脚底”。
## 三条潮路分别使用露出水面的浅礁、平潮石桥和高水位浮筏。
const NAMES := {
	"port":"贝灯港", "flats":"镜盐滩", "mangrove":"红树林沼泽", "coral":"珊瑚墓园",
	"belfry":"沉没钟楼", "arcade":"海底回廊", "sanctum":"潮汐神殿",
}
const BOX_TIDE := {"port":2,"flats":0,"mangrove":2,"coral":1,"belfry":0,"arcade":1,"sanctum":2}
const SEAL_TIDE := {"flats":0,"mangrove":2,"coral":1,"belfry":0}
const TIDES := ["低潮","平潮","高潮"]
const ROADS := ["露礁道","月纹桥","浮木栈道"]

const SITES := {
	"port":{"ferry":Vector2(100,450),"board":Vector2(568,386),"shop":Vector2(1120,406),
		"valve":Vector2(725,583),"box":Vector2(779,934)},
	"flats":{"valve":Vector2(553,536),"seal":Vector2(1045,351),"box":Vector2(313,883)},
	"mangrove":{"valve":Vector2(837,457),"seal":Vector2(107,796),"box":Vector2(976,842)},
	"coral":{"valve":Vector2(914,559),"seal":Vector2(95,205),
		"elite":Vector2(1090,367),"box":Vector2(939,894)},
	"belfry":{"valve":Vector2(535,624),"seal":Vector2(780,449),"box":Vector2(383,943)},
	"arcade":{"valve":Vector2(672,488),"door":Vector2(1353,214),"box":Vector2(778,865)},
	"sanctum":{"valve":Vector2(1154,610),"boss":Vector2(768,595),
		"portal":Vector2(769,226),"box":Vector2(1268,866)},
}
# 潮桥岸端同时是收桥后的安全返回位，永远位于常驻陆地。
const ANCHOR := {
	"port":Vector2(779,667),"flats":Vector2(313,620),"mangrove":Vector2(976,496),
	"coral":Vector2(939,617),"belfry":Vector2(383,705),"arcade":Vector2(778,535),
	"sanctum":Vector2(1268,530),
}

# 所有巢均在常水线以上，涨落潮只改变各族的漫游与休息行为。
const NESTS := {
	"port":{},
	"flats":{"bay02":Vector2(636,598),"bay05":Vector2(331,326),
		"bay06":Vector2(763,217),"bay10":Vector2(1160,527),
		"bud08":Vector2(460,648),"bud09":Vector2(1018,680)},
	"mangrove":{"bay02":Vector2(1287,492),"bay03":Vector2(470,535),"bay09":Vector2(1144,177),
		"bud05":Vector2(1114,423)},
	"coral":{"bay01":Vector2(516,463),"bay05":Vector2(257,620),
		"bay07":Vector2(860,343),"bay08":Vector2(1305,567),
		"bud11":Vector2(1242,366)},
	"belfry":{"bay04":Vector2(1205,589),"bay06":Vector2(531,391),"bay09":Vector2(264,504),
		"bud07":Vector2(1374,471)},
	"arcade":{"bay01":Vector2(247,690),"bay04":Vector2(643,338),
		"bay07":Vector2(1131,371),"bay10":Vector2(497,558)},
	"sanctum":{"bay03":Vector2(463,630),"bay08":Vector2(1057,360),
		"bud03":Vector2(642,687)},
}
const SPAWN := {
	"port":Vector2(282,449),"flats":Vector2(198,424),"mangrove":Vector2(203,490),
	"coral":Vector2(171,644),"belfry":Vector2(186,647),"arcade":Vector2(134,791),
	"sanctum":Vector2(202,498),
}

# [出口、返程落脚]。反向入口从同一张表中读取，避免双向不一致。
const LINKS := {
	"port":{"flats":[Vector2(1446,455),Vector2(1330,455)]},
	"flats":{"port":[Vector2(88,424),SPAWN.flats],
		"mangrove":[Vector2(1450,443),Vector2(1336,443)],
		"coral":[Vector2(816,63),Vector2(766,151)]},
	"mangrove":{"flats":[Vector2(83,441),SPAWN.mangrove],
		"coral":[Vector2(1454,452),Vector2(1361,481)],
		"belfry":[Vector2(1306,61),Vector2(1221,133)]},
	"coral":{"mangrove":[Vector2(64,660),SPAWN.coral],
		"belfry":[Vector2(1456,219),Vector2(1356,272)],
		"flats":[Vector2(662,63),Vector2(759,125)]},
	"belfry":{"coral":[Vector2(65,653),SPAWN.belfry],
		"arcade":[Vector2(1441,286),Vector2(1326,286)],
		"mangrove":[Vector2(105,286),Vector2(222,286)]},
	"arcade":{"belfry":[Vector2(56,910),SPAWN.arcade],
		"sanctum":[Vector2(1478,206),Vector2(1386,225)]},
	"sanctum":{"arcade":[Vector2(88,498),SPAWN.sanctum]},
}


static func gates(zone: String) -> Array:
	var out := []
	for target: String in LINKS.get(zone,{}):
		out.append({"to":target, "pos":LINKS[zone][target][0], "arrival":LINKS[target][zone][1]})
	return out


static func landing(zone: String, level: int) -> Vector2:
	if level==BOX_TIDE[zone]: return SITES[zone].box
	# 非目标潮位只能进入前段。留出一个完整互动半径，不能隔水开箱。
	return ANCHOR[zone]+Vector2(0,[116,143,169][level])
