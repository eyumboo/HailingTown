extends RefCounted
## 图鉴编号固定。DATA 与 SECONDARY 的每行依次是地区、地貌、是否需要静观。
const IDS := ["reed","crag","lamp","oat","ray","spark","ex01","ex14","ex16","ex29","ex50","ex06","ex07","ex10","ex25","ex31","ex11","ex18","ex26","ex38","ex42","ember","tide","ex02","ex03","ex04","ex05","ex08","ex09","ex12","ex13","ex15","ex17","ex19","ex20","ex21","ex22","ex23","ex24","ex27","ex28","ex30","ex32","ex33","ex34","ex35","ex36","ex37","ex39","ex40","ex41","ex43","ex44","ex45","ex46","ex47","ex48","ex49"]
const ZONES := {"meadow":"滨海草原", "shore":"退潮石滩", "forest":"海岸森林",
	"grotto":"潮池洞穴", "grove":"林中秘境", "magnet":"磁砂海岸", "rail":"高架铁路"}
const PARENT := {"grotto":"shore", "grove":"forest"}
const DATA := {
	"reed": ["meadow", "风车高坡", false],
	"ex37": ["meadow", "风车高坡", true],
	"oat": ["meadow", "盐穗田", false],
	"ex14": ["meadow", "盐穗田", false],
	"ex50": ["meadow", "盐穗田", false],
	"ex35": ["meadow", "盐穗田", true],
	"lamp": ["meadow", "暖石坡", false],
	"ember": ["meadow", "暖石坡", false],
	"ex01": ["meadow", "暖石坡", false],
	"ex02": ["meadow", "暖石坡", false],
	"spark": ["meadow", "风蚀沙沟", false],
	"ex39": ["meadow", "风蚀沙沟", true],
	"ray": ["shore", "贝壳浅湾", false],
	"tide": ["shore", "贝壳浅湾", false],
	"ex06": ["shore", "贝壳浅湾", false],
	"ex07": ["shore", "贝壳浅湾", false],
	"crag": ["shore", "潮汐礁台", false],
	"ex10": ["shore", "潮汐礁台", false],
	"ex31": ["shore", "潮汐礁台", false],
	"ex08": ["shore", "潮汐礁台", false],
	"ex03": ["shore", "暖流洄湾", true],
	"ex21": ["shore", "暖流洄湾", true],
	"ex11": ["forest", "枫叶林", false],
	"ex04": ["forest", "枫叶林", false],
	"ex18": ["forest", "竹篱溪岸", false],
	"ex26": ["forest", "竹篱溪岸", false],
	"ex38": ["forest", "竹篱溪岸", false],
	"ex13": ["forest", "竹篱溪岸", true],
	"ex30": ["forest", "竹篱溪岸", false],
	"ex42": ["forest", "林下苔径", false],
	"ex12": ["forest", "林下苔径", true],
	"ex15": ["forest", "林下苔径", true],
	"ex32": ["forest", "林下苔径", true],
	"ex41": ["forest", "林下苔径", true],
	"ex40": ["grotto", "幽光水道", false],
	"ex43": ["grotto", "幽光水道", false],
	"ex44": ["grotto", "幽光水道", false],
	"ex45": ["grotto", "幽光水道", false],
	"ex23": ["grove", "冷泉林冠", false],
	"ex24": ["grove", "冷泉林冠", false],
	"ex27": ["grove", "冷泉林冠", false],
	"ex36": ["grove", "冷泉林冠", false],
	"ex20": ["magnet", "黑铁砂沟", true],
	"ex33": ["magnet", "黑铁砂沟", true],
	"ex34": ["magnet", "黑铁砂沟", true],
	"ex19": ["magnet", "晶礁浅滩", false],
	"ex09": ["magnet", "晶礁浅滩", true],
	"ex48": ["magnet", "晶礁浅滩", true],
	"ex22": ["magnet", "雾浪湾", true],
	"ex25": ["magnet", "雾浪湾", false],
	"ex16": ["rail", "迎风桥栏", false],
	"ex28": ["rail", "迎风桥栏", true],
	"ex49": ["rail", "迎风桥栏", true],
	"ex17": ["rail", "枕木道床", false],
	"ex46": ["rail", "枕木道床", true],
	"ex05": ["rail", "货运栈台", true],
	"ex29": ["rail", "货运栈台", false],
	"ex47": ["rail", "货运栈台", true],
}
# 同族在两地独立活动。草原藏在砂缝里的指针甲会在磁砂中露头，日芽蜥会到桥面晒背。
const SECONDARY := {
	"crag": ["meadow", "白沙海岸", false],
	"ray": ["meadow", "潮池浅滩", false],
	"ex16": ["meadow", "风车高坡", false],
	"ex29": ["meadow", "风车高坡", false],
	"ex17": ["meadow", "风车高坡", false],
	"spark": ["shore", "磁砂岩", false],
	"ex19": ["shore", "潮汐礁台", false],
	"ex25": ["shore", "贝壳浅湾", false],
	"oat": ["forest", "松影幽径", false],
	"reed": ["forest", "竹篱溪岸", false],
	"lamp": ["forest", "松影幽径", false],
	"ex39": ["magnet", "黑铁砂沟", false],
	"ex31": ["magnet", "晶礁浅滩", false],
	"ex08": ["magnet", "雾浪湾", false],
	"ex37": ["rail", "迎风桥栏", false],
	"ex02": ["rail", "枕木道床", false],
	"ex50": ["rail", "货运栈台", false],
}


static func zone(id: String) -> String:
	return DATA[id][0] if id in DATA else ""


static func spot(id: String) -> String:
	return DATA[id][1] if id in DATA else ""


static func trace(id: String) -> bool:
	return id in DATA and DATA[id][2]


static func route(id: String) -> String:
	var local := zone(id)
	return PARENT.get(local, local)


static func zones(id: String) -> Array:
	if not DATA.has(id): return []
	var out := [zone(id)]
	if SECONDARY.has(id): out.append(SECONDARY[id][0])
	return out


static func spot_in(id: String, region: String) -> String:
	if zone(id)==region: return spot(id)
	if id in SECONDARY and SECONDARY[id][0]==region: return SECONDARY[id][1]
	return ""


static func trace_in(id: String, region: String) -> bool:
	if zone(id)==region: return trace(id)
	return id in SECONDARY and SECONDARY[id][0]==region and SECONDARY[id][2]


static func members(region: String) -> Array:
	var out := []
	for id in DATA:
		if region in zones(id): out.append(id)
	return out
