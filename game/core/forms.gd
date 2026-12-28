extends RefCounted
## 物种 ID 对应一条路线。阶段从零起，展厅编号始终指向原终形。
const LOCAL := {"ember":"炭团獾","tide":"浪花獭","reed":"苇笛鹭","crag":"砾堡蟹","lamp":"灯囊螺","oat":"盐穗牛","ray":"浪纱鳐","spark":"磁砂蚤"}
const NAMES := {
	"ex01": ["枕火崽","护果小熊猫","抱烬小熊猫"],
	"ex02": ["籽尾蜥","裂榴蜥","爆籽榴蜥"],
	"ex03": ["噗泡鲀","汽鸣鲀"],
	"ex04": ["炭壳蝉","启翅龙蝉","蜕焰龙蝉"],
	"ex05": ["拱炭豚","风箱豚","砧牙锻豚"],
	"ex06": ["一弦螺","三弦螺","汐弦鹦螺"],
	"ex07": ["跳浪鱼","弹潮飞鱼"],
	"ex08": ["拍头蛸","单槌蛸","鼓礁蛸"],
	"ex09": ["叶尾鳗","盘缆鳗","钩渊鳗"],
	"ex10": ["珠芽虾","错拳虾","灯果拳虾"],
	"ex11": ["枫芽雏","钩喙枫鸟","枫斧犀鸟"],
	"ex12": ["苔芽貘","藤苞貘","苗圃貘"],
	"ex13": ["卷须鳄","叉根鳄","根笼鳄"],
	"ex14": ["苞尾獴","钩果獴","刺果哨獴"],
	"ex15": ["枕苞鼠","绵梦睡鼠"],
	"ex16": ["独针燕","双旋燕","三旋雷燕"],
	"ex17": ["金踝跳鼠","疾电跳鼠"],
	"ex18": ["云耳蝌蚪","初雷蛙","雷鼓熊蛙"],
	"ex19": ["抱钳蟹","扣螯蟹","雷闩招潮蟹"],
	"ex20": ["探珠兽","弯磁兽","磁吻食蚁兽"],
	"ex21": ["含珠鱼","半弓鱼","霜矢射水鱼"],
	"ex22": ["窥冰企鹅","枕莲企鹅","冰心雏企鹅"],
	"ex23": ["晶角犊","垂冰麝牛","雪扉麝牛"],
	"ex24": ["抱丝蛛","缠晶蛛","寒梭蛛"],
	"ex25": ["绒球海豹","滚绒海豹"],
	"ex26": ["合笋螳","褶叶螳","折锋竹螳"],
	"ex27": ["绒芽蝠","托风伞蝠"],
	"ex28": ["初啼瓷雀","榫羽鸟","拼羽琴鸟"],
	"ex29": ["枕尾貂","分岚貂","回岚貂"],
	"ex30": ["苞尾水虿","试风蜻","巡羽蜻"],
	"ex31": ["点石鲤","叠鳞鲤","织岩鲤"],
	"ex32": ["苔球蜗","芽檐蜗","崩岳蜗"],
	"ex33": ["钝棘犰狳","钩尾犰狳","棘轮犰狳"],
	"ex34": ["伏砂鼹","听砂星鼹"],
	"ex35": ["沙丘蚁","双阶翼蚁","阵塔蚁后"],
	"ex36": ["晶尖雏","棱羽翠鸟","分虹翠鸟"],
	"ex37": ["日芽蜥","半阳鬣蜥","日冕鬣蜥"],
	"ex38": ["双叶海龙","初露海龙","星露海龙"],
	"ex39": ["指针甲","寻隙罗盘甲"],
	"ex40": ["苞铃鲸","双铃鲸","游铃鲸"],
	"ex41": ["缺月狸","剪影狸"],
	"ex42": ["月斑绒虫","半帘蛾","夜幕眼蛾"],
	"ex43": ["豆灯鱼","提灯鮟鱇","引灯笼鱼"],
	"ex44": ["幽铃水母","垂环水母","沉钟水母"],
	"ex45": ["蕾背鳐","绯芒鳐","绯花剑鳐"],
	"ex46": ["一点啄","三拍啄木鸟","四拍啄木鸟"],
	"ex47": ["抱珠鼠","滚环龙猫","环轨龙猫"],
	"ex48": ["砂泡海马","砂壶海马","逆砂海马"],
	"ex49": ["红丝雏","针眼蜂鸟","穿隙蜂鸟"],
	"ex50": ["麦芽仓鼠","满穗仓鼠"],
}
# 旧的十五条路线保持原序。新路线按展厅编号追加，不调整任何家族或形态编号。
const IN_FIELD := [
	"ex01","ex14","ex16","ex29","ex50","ex06","ex07","ex10","ex25","ex31","ex11","ex18","ex26","ex38","ex42",
	"ex02","ex03","ex04","ex05","ex08","ex09","ex12","ex13","ex15","ex17","ex19","ex20","ex21","ex22","ex23",
	"ex24","ex27","ex28","ex30","ex32","ex33","ex34","ex35","ex36","ex37","ex39","ex40","ex41","ex43","ex44",
	"ex45","ex46","ex47","ex48","ex49",
]


static func count_for(id: String) -> int:
	if id in LOCAL: return 3
	if id in NAMES: return NAMES[id].size()
	return 1


static func title(id: String, stage: int) -> String:
	var at := clampi(stage, 0, count_for(id) - 1)
	if id in LOCAL:
		if at == 0: return LOCAL[id]
		return preload("../art/evolution/local.gd").NAMES[id][at - 1]
	if id in NAMES: return NAMES[id][at]
	return {"bud":"芽冠鹿","kiln":"赤陶犀","warden":"潮钟巨龟"}.get(id,id)


static func art(id: String, stage: int) -> String:
	var at := clampi(stage, 0, count_for(id) - 1)
	if (id in LOCAL and at > 0) or (id in NAMES and at < count_for(id) - 1):
		return "%s_%d" % [id,at]
	return id


static func threshold(id: String, stage: int) -> int:
	var count := count_for(id)
	if stage < 0 or stage >= count - 1: return 0
	if count == 2: return 8
	return 6 if stage == 0 else 10


static func crystal_level(id: String, stage: int) -> int:
	return maxi(0, threshold(id, stage) - 2)


static func sequence(id: String) -> Array:
	var transitions := []
	for i in range(1,count_for(id)):
		transitions.append({"id":id,"from":i-1,"to":i})
	return transitions
