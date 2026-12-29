extends RefCounted
## 图鉴编号固定。DATA 与 SECONDARY 的每行依次是地区、地貌、是否需要静观。
const IDS := ["reed","crag","lamp","oat","ray","spark","ex01","ex14","ex16","ex29","ex50","ex06","ex07","ex10","ex25","ex31","ex11","ex18","ex26","ex38","ex42","ember","tide","ex02","ex03","ex04","ex05","ex08","ex09","ex12","ex13","ex15","ex17","ex19","ex20","ex21","ex22","ex23","ex24","ex27","ex28","ex30","ex32","ex33","ex34","ex35","ex36","ex37","ex39","ex40","ex41","ex43","ex44","ex45","ex46","ex47","ex48","ex49","bay01","bay02","bay03","bay04","bay05","bay06","bay07","bay08","bay09","bay10",
	"sky01","sky02","sky03","sky04","sky05","sky06","sky07","sky08","sky09","sky10",
	"sky11","sky12","sky13","sky14","sky15","sky16","sky17","sky18","sky19","sky20",
	"bud01","bud02","bud03","bud04","bud05","bud06","bud07","bud08","bud09","bud10","bud11","bud12",
	"sun01","sun02","sun03","sun04","sun05","sun06","sun07","sun08","sun09","sun10","sun11","sun12","sun13","sun14","sun15","sun16","sun17","sun18","sun19","sun20"]
const TALES := ["sun15","sun16","sun17","sun18","sun19","sun20"]
const TALE_TITLES := {"sun15":"归港的最后一锚","sun16":"守灯人的剪刀","sun17":"谁把梦挂在树上","sun18":"第五颗熄灭的星","sun19":"比昨天晚一步","sun20":"没有国王的王冠"}
const ZONES := {"sands":"落金沙丘","bonefield":"白骨荒原","jadepool":"翡翠绿洲","sandrift":"流沙峡谷","mirage":"万镜王城","sunken":"沉没古都","hourtemple":"永恒沙漏神殿","town":"海铃镇","skycity":"天空王城",
	"flats":"镜盐滩","mangrove":"红树林沼泽","coral":"珊瑚墓园","belfry":"沉没钟楼","arcade":"海底回廊","sanctum":"潮汐神殿",
	"cloudfield":"云牧草原","invertwood":"倒悬森林","windgorge":"逐风峡谷","boltisle":"雷暴浮岛","skytemple":"苍穹神殿",
	"meadow":"滨海草原", "shore":"退潮石滩", "forest":"海岸森林",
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
	"bay01":["coral","灰烬礁",false],
	"bay02":["flats","泥泉",false],
	"bay03":["mangrove","苗圃",false],
	"bay04":["belfry","撞钟索",false],
	"bay05":["flats","盐脊",false],
	"bay06":["flats","盐风坡",false],
	"bay07":["coral","冷泉",false],
	"bay08":["sanctum","月池",false],
	"bay09":["mangrove","暗涌",false],
	"bay10":["arcade","穹顶下",false],
	"sky01":["cloudfield","暖绒坡",false],
	"sky02":["cloudfield","火穗田",false],
	"sky03":["cloudfield","浮泉",false],
	"sky04":["cloudfield","雨珠湾",false],
	"sky05":["cloudfield","云苜蓿",false],
	"sky06":["invertwood","垂枝庭",false],
	"sky07":["invertwood","雷藤",false],
	"sky08":["invertwood","鸣电苔",false],
	"sky09":["invertwood","岩根",false],
	"sky10":["invertwood","悬石台",false],
	"sky11":["windgorge","风笛口",false],
	"sky12":["windgorge","回旋崖",false],
	"sky13":["windgorge","霜羽坡",false],
	"sky14":["windgorge","冰晶脊",false],
	"sky15":["boltisle","辉晶坪",false],
	"sky16":["boltisle","虹光泉",false],
	"sky17":["boltisle","暗雷隙",false],
	"sky18":["boltisle","夜幕礁",false],
	"sky19":["skytemple","白石阶",false],
	"sky20":["skytemple","回音廊",false],
	"bud01":["skytemple","日晷台",false],
	"bud02":["cloudfield","甜莓坡",false],
	"bud03":["sanctum","星沙池",false],
	"bud04":["windgorge","背风隙",false],
	"bud05":["mangrove","湿木根",false],
	"bud06":["boltisle","焦雷石",false],
	"bud07":["belfry","铜索湾",false],
	"bud08":["flats","白帆浅滩",false],
	"bud09":["flats","镜花滩",false],
	"bud10":["invertwood","石果坡",false],
	"bud11":["coral","霜骨礁",false],
	"bud12":["windgorge","望风崖",false],
	"sun01":["sands","烈日岩",false],
	"sun02":["sands","月弧坡",false],
	"sun03":["bonefield","白苇丘",false],
	"sun04":["bonefield","碎骨脊",false],
	"sun05":["bonefield","化石坡",false],
	"sun06":["jadepool","深泉畔",false],
	"sun07":["jadepool","荷心汀",false],
	"sun08":["jadepool","冷雾潭",false],
	"sun09":["sandrift","羽沟",false],
	"sun10":["sandrift","雷砂缝",false],
	"sun11":["sandrift","焦土湾",false],
	"sun12":["sunken","折光柱",false],
	"sun13":["sunken","旧渡口",false],
	"sun14":["hourtemple","刻盘边",false],
	"sun15":["shore","列传·归港的最后一锚",false],
	"sun16":["town","列传·守灯人的剪刀",false],
	"sun17":["cloudfield","列传·谁把梦挂在树上",false],
	"sun18":["skycity","列传·第五颗熄灭的星",false],
	"sun19":["sunken","列传·比昨天晚一步",false],
	"sun20":["mirage","列传·没有国王的王冠",false],
}
# 同族在两地独立活动。草原藏在砂缝里的指针甲会在磁砂中露头，日芽蜥会到桥面晒背。
const SECONDARY := {
	"bay01":["arcade","炉孔",false],
	"bay02":["mangrove","水根间",false],
	"bay03":["sanctum","苔池",false],
	"bay04":["arcade","导电柱",false],
	"bay05":["coral","石阵",false],
	"bay06":["belfry","栈桥",false],
	"bay07":["arcade","冰脊",false],
	"bay08":["coral","珠丘",false],
	"bay09":["belfry","暗钟",false],
	"bay10":["flats","潮池",false],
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
		if id not in TALES and region in zones(id): out.append(id)
	return out
