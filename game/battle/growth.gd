extends RefCounted
## 通用精灵的养成数据。实际六维依次为生命、物攻、物防、特攻、特防、速度。
const Species = preload("species.gd")
const Battle = preload("battle.gd")
const Forms = preload("../core/forms.gd")
const Showcase = preload("showcase.gd")
const Tactics = preload("tactics.gd")
const MAX_LEVEL := 40
const IV_MAX := 3
const POINTS_PER_LEVEL := 3
const DEFAULT_MOVES := [0, 1, 2, 3]
const SIGNATURE_INDEX := 8
const SIGNATURE_LEVEL := 5
const ADVANCED_INDEX := 9
const SKILL_COUNT := ADVANCED_INDEX + 1
const ADVANCED_LEVEL := 25
const TALENT_LEVEL := 30
const SIGNATURE_UPGRADE_LEVEL := 35
const ADVANCED_NAMES := {
	"火":"焰冠流星", "水":"深蓝涌潮", "木":"千枝破云", "雷":"裂空霆击", "土":"断岳崩岩",
	"风":"天风回旋", "冰":"极霜飞棱", "光":"曜芒贯日", "暗":"幽夜蚀月", "无":"震空脉冲",
}
# 冒险中的实战威力修正。展厅沿用各自的独立样本，技能名、解锁等级与连招规则不变。
const FIELD_POWER_DELTA := {"ex35":4, "ex44":4, "ex47":3, "ex45":-2, "ex48":-2}
const STAT_NAMES := ["生命", "物攻", "物防", "特攻", "特防", "速度"]

# 中文定位与六维权重，顺序同 STAT_NAMES。每行也是从零自动培养至 Lv.20 的 57 点分布。
# 生命每点换 3 HP。速度影响行动频率而不会加快回能，Lv.20 自动投入 1–6 点。
# 砾堡蟹用物防打白礁重压，仍留物攻给普通招式。磁砂蚤额外受益于速度差。
const ROLES := {
	"sun01":["怒焰突击",13,24,9,0,8,3],
	"sun02":["返盾守卫",14,21,12,0,8,2],
	"sun03":["泪丝牵制",12,0,9,23,9,4],
	"sun04":["迅蹄连打",11,24,8,0,8,6],
	"sun05":["沉肩反攻",15,21,12,0,7,2],
	"sun06":["汲泉续战",12,0,9,22,11,3],
	"sun07":["莲心庇护",14,0,10,20,10,3],
	"sun08":["冰酿爆发",13,0,9,23,9,3],
	"sun09":["收羽连击",12,23,8,0,9,5],
	"sun10":["叠电爆发",12,0,8,25,9,3],
	"sun11":["引火连爆",12,0,8,24,10,3],
	"sun12":["镜羽追射",11,0,8,24,9,5],
	"sun13":["追踪收尾",12,23,9,0,9,4],
	"sun14":["三彩应变",13,0,9,23,9,3],
	"sun15":["沉锚牵引",15,21,11,0,8,2],
	"sun16":["烛剪穿甲",12,23,9,0,9,4],
	"sun17":["拂梦控速",12,0,9,23,9,4],
	"sun18":["五曜轮斩",13,22,9,0,10,3],
	"sun19":["回影抢速",11,0,8,24,9,5],
	"sun20":["突阵围困",14,22,11,0,8,2],
	"bud01":["回晷续战",11,0,9,23,10,4],
	"bud02":["弹跳自愈",15,23,8,0,8,3],
	"bud03":["聚能爆发",10,0,8,26,10,3],
	"bud04":["伏隙快攻",11,25,8,0,7,6],
	"bud05":["雾带牵制",14,0,11,20,9,3],
	"bud06":["变炮特攻",10,0,8,25,9,5],
	"bud07":["电印追击",11,25,8,0,7,6],
	"bud08":["双生护援",14,0,10,20,11,2],
	"bud09":["回珠抢速",10,0,8,24,9,6],
	"bud10":["旋斩续航",16,21,11,0,7,2],
	"bud11":["凝视控速",11,0,9,23,10,4],
	"bud12":["归羽汲取",13,0,9,21,11,3],
	"sky01":["叠焰特攻",10,0,8,24,10,5],
	"sky02":["弹射爆破",10,0,8,24,10,5],
	"sky03":["水鞭续航",12,24,8,0,7,6],
	"sky04":["墨彩变招",10,0,8,24,10,5],
	"sky05":["拟态反打",10,0,8,24,10,5],
	"sky06":["迅捷突击",12,24,8,0,7,6],
	"sky07":["蓄力破甲",12,24,8,0,7,6],
	"sky08":["符印释放",10,0,8,24,10,5],
	"sky09":["岩甲冲锋",18,15,15,0,8,1],
	"sky10":["牵制压制",12,24,8,0,7,6],
	"sky11":["旋风连打",12,24,8,0,7,6],
	"sky12":["摆荡追击",12,24,8,0,7,6],
	"sky13":["冰柱汲取",18,15,15,0,8,1],
	"sky14":["穿镜奇袭",10,0,8,24,10,5],
	"sky15":["日轮升华",10,0,8,24,10,5],
	"sky16":["晶链护卫",18,0,11,12,15,1],
	"sky17":["恐惧汲取",10,0,8,24,10,5],
	"sky18":["截影反击",10,0,8,24,10,5],
	"sky19":["蓄怒扑击",12,24,8,0,7,6],
	"sky20":["依附支援",10,0,8,24,10,5],
	"bay01":["连弹特攻",10,0,8,26,9,4],
	"bay02":["续航特攻",15,0,10,18,11,3],
	"bay03":["花棘守势",13,0,9,21,11,3],
	"bay04":["蓄射特攻",10,0,7,28,7,5],
	"bay05":["物防反攻",12,12,21,0,10,2],
	"bay06":["抢速物攻",10,27,8,0,7,5],
	"bay07":["破防物攻",12,26,8,0,8,3],
	"bay08":["和音特攻",12,0,9,21,12,3],
	"bay09":["潜袭物攻",10,27,8,0,7,5],
	"bay10":["警戒反击",12,24,10,0,8,3],
	"ember": ["逆境物攻", 14, 26,  7,  0,  6, 4],
	"tide":  ["汲取特攻", 11,  0,  8, 26,  8, 4],
	"bud":   ["满血特攻", 10,  0,  9, 27,  8, 3],
	"kiln":  ["破盾物攻", 13, 24, 10,  0,  7, 3],
	"reed":  ["连击特攻", 10,  0,  8, 28,  6, 5],
	"crag":  ["物防转攻", 11, 10, 24,  0, 10, 2],
	"lamp":  ["蓄能特攻", 12,  0,  9, 25,  9, 2],
	"oat":   ["护体物攻", 14, 22, 10,  0,  8, 3],
	"ray":   ["游击特攻", 10,  0,  9, 26,  7, 5],
	"spark": ["高速特攻", 11,  0,  7, 27,  6, 6],
	"ex01":  ["护果续航", 12,  0, 10, 21, 11, 3],
	"ex14":  ["布刺反击", 14, 21, 11,  0,  7, 4],
	"ex16":  ["三连特攻", 11,  0,  8, 27,  6, 5],
	"ex29":  ["留影续航", 14, 23,  8,  0,  7, 5],
	"ex50":  ["蓄粮物攻", 12, 24,  8,  0, 10, 3],
	"ex06":  ["汲取护盾", 11,  0,  9, 25,  9, 3],
	"ex07":  ["闪避物攻", 10, 26, 10,  0,  6, 5],
	"ex10":  ["交替拳击", 12, 27,  7,  0,  7, 4],
	"ex25":  ["连击物攻", 14, 24,  8,  0,  7, 4],
	"ex31":  ["叠甲特攻", 12,  0, 10, 21, 11, 3],
	"ex11":  ["破防速攻", 11, 28,  6,  0,  6, 6],
	"ex18":  ["蓄雷特攻", 13,  0,  8, 24,  9, 3],
	"ex26":  ["破甲物攻", 10, 27,  8,  0,  7, 5],
	"ex38":  ["持续回复", 10,  0, 12, 21, 10, 4],
	"ex42":  ["封招特攻", 11,  0,  9, 25,  7, 5],
	"ex02":  ["引燃特攻", 11,  0,  7, 27,  7,  5],
	"ex03":  ["蓄压特攻", 13,  0,  8, 25,  8,  3],
	"ex04":  ["蜕壳双攻", 11, 17,  5, 16,  5,  3],
	"ex05":  ["淬火物攻", 12, 26,  8,  0,  8,  3],
	"ex08":  ["回响特攻", 12,  0,  7, 26,  8,  4],
	"ex09":  ["收尾物攻", 11, 26,  7,  0,  9,  4],
	"ex12":  ["育苗续航", 14,  0,  9, 22,  9,  3],
	"ex13":  ["缠根物攻", 13, 25,  8,  0,  7,  4],
	"ex15":  ["花粉减伤", 12,  0,  9, 23,  9,  4],
	"ex17":  ["高速物攻", 10, 27,  7,  0,  7,  6],
	"ex19":  ["开合双攻", 11, 17,  6, 15,  5,  3],
	"ex20":  ["牵引物攻", 12, 24,  9,  0,  8,  4],
	"ex21":  ["定射特攻", 10,  0,  8, 26,  8,  5],
	"ex22":  ["破卵续航", 14,  0,  8, 23,  8,  4],
	"ex23":  ["冰墙物攻", 13, 22, 11,  0,  9,  2],
	"ex24":  ["缠冰特攻", 11,  0,  8, 26,  8,  4],
	"ex27":  ["托风续航", 11,  0,  8, 23,  9,  6],
	"ex28":  ["拼羽双攻", 11, 16,  5, 16,  5,  4],
	"ex30":  ["巡风速攻", 10, 27,  7,  0,  7,  6],
	"ex32":  ["物防转攻", 11, 18, 18,  0,  8,  2],
	"ex33":  ["棘甲反击", 13, 23, 10,  0,  8,  3],
	"ex34":  ["耗能追击", 11, 26,  7,  0,  8,  5],
	"ex35":  ["召阵双攻", 12,  9,  8, 18,  7,  3],
	"ex36":  ["折光特攻", 10,  0,  7, 27,  8,  5],
	"ex37":  ["蓄光反击", 13,  0,  9, 24,  8,  3],
	"ex39":  ["跃门双攻", 10, 17,  5, 15,  5,  5],
	"ex40":  ["三铃特攻", 14,  0,  8, 23,  9,  3],
	"ex41":  ["剪影物攻", 10, 27,  7,  0,  8,  5],
	"ex43":  ["引灯续航", 13,  0,  9, 25,  8,  2],
	"ex44":  ["锁敌特攻", 13,  0,  9, 23, 10,  2],
	"ex45":  ["回锋物攻", 11, 26,  7,  0,  8,  5],
	"ex46":  ["节拍物攻", 12, 26,  7,  0,  8,  4],
	"ex47":  ["攻守物攻", 12, 26,  8,  0,  7,  4],
	"ex48":  ["回溯特攻", 13,  0,  9, 23,  8,  4],
	"ex49":  ["穿隙速攻", 10, 27,  7,  0,  7,  6],
}

# 物攻、物防、特攻、特防，天赋名及加成位置，副属性招式名及属性。
const PROFILES := {
	"sun01":[29,25,18,23,"蓄温",1,"摆尾","土"],
	"sun02":[27,28,19,22,"月弧",2,"夹叶","木"],
	"sun03":[18,23,29,25,"泪痕",3,"苇鞭","木"],
	"sun04":[28,22,17,22,"轻蹄",1,"掠风踢","风"],
	"sun05":[28,29,18,22,"叠岩",2,"撞钟","无"],
	"sun06":[18,23,28,26,"活水",4,"叶抽","木"],
	"sun07":[18,27,30,29,"浮叶",4,"水拍","水"],
	"sun08":[21,24,28,24,"窖藏",3,"推岩","土"],
	"sun09":[28,22,20,24,"钩翎",1,"挑枝","木"],
	"sun10":[20,22,28,22,"电结",3,"沙刺","土"],
	"sun11":[19,22,30,23,"引根",3,"藤拍","木"],
	"sun12":[20,21,30,23,"复照",3,"掠翼","风"],
	"sun13":[28,22,18,22,"夜斑",1,"扯藤","木"],
	"sun14":[19,23,28,24,"翻彩",3,"电拂","雷"],
	"sun15":[28,27,19,24,"压舱",2,"撞礁","土"],
	"sun16":[35,28,25,29,"准星",1,"破风喙","风"],
	"sun17":[19,23,30,26,"梦游",4,"碰星","光"],
	"sun18":[32,28,25,29,"星轨",1,"月切","光"],
	"sun19":[20,23,31,24,"流砂",3,"扬沙","土"],
	"sun20":[29,27,18,23,"琥珀壁",2,"石轮","土"],
	"bud01":[19,21,29,24,"留影",5,"啄风","风"],
	"bud02":[28,24,18,24,"果丝",2,"踏砂","土"],
	"bud03":[18,22,31,25,"星鳃",3,"扫浪","水"],
	"bud04":[31,21,17,21,"扇须",1,"暗刺","暗"],
	"bud05":[19,26,26,24,"雾囊",4,"索绊","土"],
	"bud06":[21,22,30,21,"并膛",3,"电撞","雷"],
	"bud07":[29,22,20,22,"电痕",1,"浪咬","水"],
	"bud08":[19,25,27,28,"浮囊",4,"沫鞭","水"],
	"bud09":[18,21,30,24,"翼镜",3,"光掠","光"],
	"bud10":[28,29,17,22,"树脂",2,"斩枝","木"],
	"bud11":[19,23,28,26,"霜瞳",3,"羽扫","风"],
	"bud12":[19,23,28,25,"夜绒",4,"飞籽","木"],
	"sky01":[20,22,30,23,"焰心",3,"借风","风"],
	"sky02":[23,20,29,20,"跳壳",5,"后踢","无"],
	"sky03":[27,23,21,25,"长缎",1,"拂尘","风"],
	"sky04":[19,22,31,25,"泼墨",3,"染羽","暗"],
	"sky05":[21,23,27,26,"藏叶",4,"拟刺","光"],
	"sky06":[31,21,19,21,"伏蕨",1,"破空爪","风"],
	"sky07":[29,26,18,22,"蓄角",1,"踩踏","土"],
	"sky08":[20,22,30,24,"环瞳",3,"落羽","风"],
	"sky09":[27,31,17,21,"负山",2,"撞木","木"],
	"sky10":[28,27,19,23,"晶颚",2,"剪尾","暗"],
	"sky11":[28,22,20,21,"翅桨",5,"敲果","木"],
	"sky12":[29,22,19,23,"垂索",1,"落枝","木"],
	"sky13":[28,28,19,23,"汲水",2,"推山","土"],
	"sky14":[18,21,30,26,"折镜",5,"碎光","光"],
	"sky15":[22,23,29,24,"升晖",3,"扫尾","风"],
	"sky16":[21,26,25,29,"星链",4,"顶角","土"],
	"sky17":[19,23,29,25,"假眼",3,"钩根","木"],
	"sky18":[20,23,30,23,"蓬尾",3,"退步","无"],
	"sky19":[28,24,20,23,"怒帆",1,"俯掠","风"],
	"sky20":[19,24,25,29,"软棉",4,"攀抓","木"],
	"bay01":[22,23,28,23,"余温",3,"翼拍","风"],
	"bay02":[21,27,26,27,"泉涌",4,"泥鳍","土"],
	"bay03":[23,24,27,26,"绽芽",4,"触角突","水"],
	"bay04":[19,21,30,24,"电容",3,"锥刺","水"],
	"bay05":[26,31,18,24,"层岩",2,"尾矛","水"],
	"bay06":[28,23,21,23,"滑翔",5,"鳞刺","木"],
	"bay07":[28,26,20,26,"钻冰",1,"破浪","水"],
	"bay08":[20,25,28,29,"合音",4,"音棘","冰"],
	"bay09":[29,22,21,24,"伏影",5,"花刺","木"],
	"bay10":[27,27,21,24,"旋棘",2,"崩刺","土"],
	"ember": [26, 24, 25, 23, "炭火", 1, "碎岩爪", "土"],
	"tide":  [23, 23, 26, 25, "逐浪", 3, "旋风掌", "风"],
	"bud":   [23, 24, 26, 26, "叶幕", 4, "踏石", "土"],
	"kiln":  [28, 27, 22, 24, "陶甲", 2, "岩角击", "土"],
	"reed":  [22, 22, 28, 25, "笛鸣", 3, "苇叶切", "木"],
	"crag":  [27, 29, 21, 24, "岩垒", 2, "潮钳", "水"],
	"lamp":  [21, 26, 28, 27, "暖壳", 4, "电光撞", "雷"],
	"oat":   [28, 26, 23, 25, "健角", 1, "踏浪", "水"],
	"ray":   [23, 22, 27, 27, "薄纱", 4, "风尾鞭", "风"],
	"spark": [25, 21, 28, 22, "磁跃", 3, "飞砂踢", "土"],
	"ex01": [21, 25, 26, 24, "护火", 2, "砂果击", "土"],
	"ex14": [27, 20, 23, 23, "哨戒", 1, "疾风爪", "风"],
	"ex16": [21, 19, 28, 22, "针羽", 3, "掠风翅", "风"],
	"ex29": [26, 21, 24, 22, "岚影", 1, "暗影扑", "暗"],
	"ex50": [29, 25, 18, 24, "丰颊", 1, "青麦扫", "木"],
	"ex06": [19, 24, 27, 28, "弦鸣", 4, "光珠弹", "光"],
	"ex07": [26, 20, 22, 26, "逐潮", 1, "迎风跃", "风"],
	"ex10": [28, 24, 19, 23, "珠拳", 1, "灯芽击", "光"],
	"ex25": [26, 24, 20, 25, "绒甲", 2, "扑浪尾", "水"],
	"ex31": [21, 27, 26, 23, "石鳞", 2, "水尾拍", "水"],
	"ex11": [27, 21, 19, 21, "枫刃", 1, "破风啄", "风"],
	"ex18": [24, 24, 29, 23, "鸣雷", 3, "浪掌", "水"],
	"ex26": [27, 23, 20, 23, "竹刃", 1, "叶镰", "木"],
	"ex38": [18, 21, 27, 27, "星露", 4, "清溪摆尾", "水"],
	"ex42": [20, 21, 28, 24, "夜斑", 3, "月光扫", "光"],
	"ex02": [23, 21, 27, 24, "榴鳞", 3, "籽弹", "木"],
	"ex03": [19, 26, 30, 24, "汽腹", 3, "水轮", "水"],
	"ex04": [27, 24, 28, 24, "蜕壳", 3, "翅刃", "风"],
	"ex05": [28, 27, 19, 22, "锻牙", 1, "石牙", "土"],
	"ex08": [23, 22, 28, 25, "鼓膜", 3, "岩鼓", "土"],
	"ex09": [28, 22, 19, 26, "尾钩", 1, "叶刃", "木"],
	"ex12": [19, 25, 26, 26, "幼芽", 4, "雨点", "水"],
	"ex13": [28, 25, 19, 23, "支根", 1, "溪牙", "水"],
	"ex15": [21, 21, 27, 26, "绵絮", 4, "软尾扫", "无"],
	"ex17": [27, 20, 22, 22, "踝环", 1, "蹬风", "风"],
	"ex19": [26, 26, 25, 21, "双极", 2, "碎浪钳", "水"],
	"ex20": [26, 24, 22, 23, "磁吻", 1, "砂舌", "土"],
	"ex21": [20, 21, 28, 23, "霜瞳", 3, "水珠弹", "水"],
	"ex22": [20, 22, 27, 24, "冰卵", 4, "浪鳍拍", "水"],
	"ex23": [24, 27, 18, 25, "晶角", 2, "落岩", "土"],
	"ex24": [20, 24, 27, 24, "冰丝", 3, "叶丝缠", "木"],
	"ex27": [19, 22, 26, 27, "绒翼", 4, "绒果", "木"],
	"ex28": [29, 24, 27, 23, "瓷翼", 1, "瓷锋", "土"],
	"ex30": [27, 20, 22, 23, "风标", 1, "破水刺", "水"],
	"ex32": [23, 30, 19, 25, "山壳", 2, "苔石弹", "木"],
	"ex33": [25, 27, 19, 23, "弹棘", 2, "棘球", "木"],
	"ex34": [27, 23, 21, 24, "听砂", 1, "震雷爪", "雷"],
	"ex35": [25, 25, 28, 25, "列阵", 3, "飞蚁扑", "风"],
	"ex36": [20, 21, 28, 24, "棱喙", 3, "冰尖啄", "冰"],
	"ex37": [22, 26, 26, 24, "迎日", 2, "焰爪", "火"],
	"ex39": [26, 23, 26, 22, "寻隙", 1, "磁针刺", "雷"],
	"ex40": [19, 24, 24, 26, "花铃", 4, "潮尾拍", "水"],
	"ex41": [27, 21, 22, 24, "月影", 1, "风尾切", "风"],
	"ex43": [20, 25, 30, 26, "灯芯", 3, "潜流咬", "水"],
	"ex44": [18, 27, 30, 28, "钟舌", 4, "潮铃摆", "水"],
	"ex45": [25, 21, 23, 23, "绯脉", 1, "浪鳍刺", "水"],
	"ex46": [27, 22, 20, 24, "槌冠", 1, "断枝啄", "木"],
	"ex47": [26, 24, 21, 23, "骨环", 1, "光珠撞", "光"],
	"ex48": [20, 23, 24, 26, "逆砂", 4, "砂浪尾", "水"],
	"ex49": [27, 20, 21, 22, "丝针", 1, "飞羽刺", "风"],
}
# 词条名作为存档键。省力直接改变技能消耗，其余词条计入面板。
const TRAITS := {
	"强力": [1, 2], "坚韧": [2, 2], "专注": [3, 2],
	"沉稳": [4, 2], "灵巧": [5, 1], "省力": [-1, 0],
}
# 招式名、基础威力、是否物攻、效果说明。旧档的 0..7 号技能及四槽顺序保持不变。
const SIGNATURES := {
	"sun01":["怒冠撕咬",32,true,"普攻或防御积怒，每层威力+8，上限2层"],
	"sun02":["月盾折返",16,true,"壳片往返两击，命中获得10点护盾"],
	"sun03":["泪茧垂丝",33,false,"震退18%行动条，敌条过半时改退28%"],
	"sun04":["折光连蹄",12,true,"三连击，快于对手时每击威力+3"],
	"sun05":["肩岩突顶",34,true,"震退18%行动条，自身防御时威力+12"],
	"sun06":["汲泉回流",32,false,"回复伤害的25%，半血及以下改为50%"],
	"sun07":["双环莲障",35,false,"出招前至少4 EP则防御，否则获得10点护盾"],
	"sun08":["冰醅开封",32,false,"每次防御酿一层，每层威力+10，最多两层"],
	"sun09":["月翎倒卷",12,true,"两击，普攻命中蓄一羽，每羽追加一击，最多四击"],
	"sun10":["落地鸣珠",31,false,"每次命中蓄一珠，满两珠时引爆，威力+18"],
	"sun11":["地脉连焰",12,false,"连爆三次，命中后施加灼伤"],
	"sun12":["交辉双束",32,false,"上次普通攻击命中时，改为威力22的两击"],
	"sun13":["星斑扑袭",34,true,"敌方本体半血及以下时威力+8且只耗2 EP"],
	"sun14":["三彩翻签",33,false,"出招前3 EP防御、4 EP震退25%、5 EP威力+15"],
	"sun15":["归港沉锚",34,true,"敌条最多后退20%，列传觉醒后改退30%"],
	"sun16":["烛剪合刃",18,true,"剪击两次，每隔一次专属忽略一半物防"],
	"sun17":["穿梦双泡",17,false,"梦泡两击，敌条达到75%时震退35%"],
	"sun18":["五曜轮刃",31,true,"依次穿甲、双击、汲取、防御、追风后循环"],
	"sun19":["折影回步",17,false,"双击追风，列传觉醒后吸取伤害的20%"],
	"sun20":["环城破阵",31,true,"无视防御，命中后让对手露出破绽"],
	"bud01":["晷影回步",34,false,"回复已损生命的25%，最多为伤害的一半"],
	"bud02":["莓丝连蹦",18,true,"连踢两次，半血及以下回复总伤害的45%"],
	"bud03":["鳃星聚爆",32,false,"出招前有4/5 EP时，威力分别+9/+18"],
	"bud04":["独行猎隙",33,true,"敌方未防御且行动条不超过一半时威力+16"],
	"bud05":["雾兜翻投",32,false,"敌条过半震退25%，否则施加灼伤"],
	"bud06":["双膛换火",18,false,"连射两次，4 EP起改为一击并无视防御"],
	"bud07":["循电突袭",17,true,"突刺两次，敌条过半时忽略一半物防"],
	"bud08":["帆须合抱",33,false,"出招后防御，已有防御时只耗1 EP"],
	"bud09":["回潮引珠",17,false,"水珠往返两击，命中后行动条前进12%"],
	"bud10":["锯冠三旋",12,true,"旋击三次，回复总伤害的25%"],
	"bud11":["迎霜凝视",33,false,"敌条过半震退30%，否则忽略一半特防"],
	"bud12":["夜绒归巢",30,false,"半血及以下吸取伤害的40%，否则威力+6"],
	"sky01":["三叠流火",13,false,"火膜三连击，每剩余1点EP，每段威力+1"],
	"sky02":["弹瓜跳雷",19,false,"两次弹射，均无视防御"],
	"sky03":["分泉鞭",33,true,"命中后回复伤害的45%"],
	"sky04":["云上三染",34,false,"自身半血以下获得防御，否则威力+9"],
	"sky05":["兰衣迷阵",32,false,"满血时攻击后获得防御"],
	"sky06":["林隙跃杀",33,true,"快于对手时威力+15"],
	"sky07":["角钻轰拳",36,true,"穿透一半护甲，满EP时威力+12"],
	"sky08":["复写雷环",18,false,"印记连击两次，EP至少4点时每击+5"],
	"sky09":["奔岳震踏",34,true,"以物防进攻，防御时威力+12"],
	"sky10":["封晶锁钳",35,true,"对方行动条过半时减至1 EP"],
	"sky11":["双影风轮",18,true,"两段攻击，防御时每段威力+6"],
	"sky12":["钩藤回旋",35,true,"对手低于半血时威力+17"],
	"sky13":["寒牙虹吸",32,true,"伤害的55%化为自身生命"],
	"sky14":["镜隙跳跃",34,false,"敌方行动条过半时获得防御"],
	"sky15":["升阳翎剑",32,false,"每次进化使威力额外增加7"],
	"sky16":["连星共振",29,false,"释放后进入防御"],
	"sky17":["摄魄根须",17,false,"两段吸取，回复总伤害的40%"],
	"sky18":["截影伏击",32,false,"对手速度更快或行动条过半时威力+18"],
	"sky19":["涨帆重击",32,true,"半血以下时威力+20并获得防御"],
	"sky20":["抱团云絮",27,false,"获得防御并回复伤害的30%"],
	"bay01":["炉果三弹",13,false,"连弹三次，每次单独结算"],
	"bay02":["蓄泉反涌",29,false,"受伤后吸取伤害的四成"],
	"bay03":["藤床生棘",25,false,"半血及以下长出防御藤盾"],
	"bay04":["贯塔电矢",29,false,"每多余1点EP增加10威力"],
	"bay05":["翻甲裂岸",30,true,"物防转攻，防御中再加10威力"],
	"bay06":["回帆驰援",29,true,"对方行动过半时获得防御"],
	"bay07":["叠霜钻",17,true,"两段攻击，敌方防御时穿透"],
	"bay08":["三阶和弦",27,false,"生命全满时消耗降为1EP"],
	"bay09":["鳍幕夜袭",30,true,"半血及以下回复实伤的七成"],
	"bay10":["旋针格反",30,true,"防御时加18威力，否则获得防御"],
	"ember": ["炭鳞暴冲", 31, true, "生命不超过一半时威力加18"],
	"tide": ["贝心回潮", 29, false, "回复实伤的一半，四舍五入"],
	"bud": ["芽冠绽放", 32, false, "满血时忽略一半特防"],
	"kiln": ["陶角裂盾", 32, true, "对手防御时破防并加10威力"],
	"reed": ["苇哨三叠", 12, false, "连续三声，每声独立计算伤害"],
	"crag": ["白礁重压", 34, true, "用自身物防代替物攻"],
	"lamp": ["灯壳聚焰", 28, false, "出招前有5 EP时威力加20"],
	"oat": ["穗浪护身", 26, true, "下次受击减半，换人解除"],
	"ray": ["浪纱掠影", 30, false, "对手行动条过半时只耗1 EP"],
	"spark": ["磁砂蹬射", 26, false, "每快1点威力加3，最多加18"],
}
# 新投放的招式从展厅读取名称、威力与攻击类型，图鉴与配招栏用短说明。
const FIELD_INFO := {
	"ex01":"满血防御，否则回18血并挡10伤害",
	"ex14":"布刺后受击，下次引爆追加18伤害",
	"ex16":"自身每第三次行动用本招连击三段",
	"ex29":"留影记录生命，再用回复至原值",
	"ex50":"其他招存粮，每把加8威力回6血，限三把",
	"ex06":"回复一半实伤，溢出变为一次护泡",
	"ex07":"首次闪避下击，之后威力加11",
	"ex10":"轻拳防御、重拳威力翻倍，交替出招",
	"ex25":"连攻加3、12、27威力，防御清零",
	"ex31":"每次叠甲减伤5点，最多三层",
	"ex11":"每动加4威力，五羽破防穿半甲",
	"ex18":"防御蓄雷，下次威力加24，不叠加",
	"ex26":"接攻击时防御，否则忽略一半物防",
	"ex38":"从本次起三次行动各回10血",
	"ex42":"对手下次行动禁用防御和第四招",
	"ex02":"接火招时威力加14，无视防御",
	"ex03":"其他行动每次蓄压加9，满两层破防",
	"ex04":"首用物攻并防御，此后特攻威力加10",
	"ex05":"下次撞击变火系，威力32并破防穿半甲",
	"ex08":"连用追加上次实伤的一半",
	"ex09":"目标半血及以下时按剩余血量打，首领限80",
	"ex12":"栽两株苗，之后两次防御各回16血",
	"ex13":"首次迫敌防御，首领退条，之后破防穿半甲",
	"ex15":"回8血，下次受击伤害降至四分之一",
	"ex17":"接撞击每快1点追伤4点，最多24",
	"ex19":"首动或接撞击时物攻并防御，否则特攻破防",
	"ex20":"夺取防御，未夺到则下次撞击追伤14",
	"ex21":"接防御时射出55点固定伤害",
	"ex22":"半血及以下回48血并防御，每战一次",
	"ex23":"接下来两次受击各减16点",
	"ex24":"后两次撞击或冰棱各追伤12点",
	"ex27":"按自身速度回血，首动另加防御",
	"ex28":"用过撞击和风旋后转物攻，加16并破防",
	"ex30":"对手行动条过半追伤14，否则防御",
	"ex32":"用自身物防代替物攻，落地后防御",
	"ex33":"追加上次受击实伤的一半，用后清空",
	"ex34":"对手每缺1EP加5威力，剩至多2EP破防",
	"ex35":"增兵至多三队，撞击每队加9后撤一队",
	"ex36":"满血目标受三击，否则破防穿半特防",
	"ex37":"防御并储存实伤，再用时放出储光",
	"ex39":"下次流明免耗EP并破防穿半特防",
	"ex40":"依次防御、回20血、威力加24，循环",
	"ex41":"追加最近一次撞击或暮刃的实伤，限一次",
	"ex43":"对手每有1EP回6血，至少3EP加防御",
	"ex44":"对手下次只能撞击，首领改为压条",
	"ex45":"破防穿半物防，回已损生命的一半",
	"ex46":"每第四次行动用本招威力三倍并破防",
	"ex47":"血量不低于对手时防御，否则破防吸取1/3",
	"ex48":"回复最近一次受击的实伤，限一次",
	"ex49":"穿半物防，遇防御打上限45%，首领最多80",
}


static func supports(unit: Dictionary) -> bool:
	return PROFILES.has(unit.get("id")) and not unit.has("trial_moves")


static func role_name(unit: Dictionary) -> String:
	return ROLES[unit.id][0] if supports(unit) else ""


static func ensure(unit: Dictionary) -> void:
	if not supports(unit): return
	# 捕获使用对战快照副本，战中标签不带进培养、图鉴或存档。
	unit.erase("status_labels")
	# 沙海蓄力属于本场个体，捕获、读入快照和下一场重建时归零。
	unit.erase("amber_charge")
	var row: Array = Species.DATA[unit.id]
	var profile: Array = PROFILES[unit.id]
	if not unit.has("level"): unit.level = 1
	if not unit.has("xp"): unit.xp = 0
	var stages := Forms.count_for(unit.id)
	unit.stage = clampi(unit.get("stage", 0), 0, stages - 1)
	unit.name = Forms.title(unit.id, unit.stage)
	unit.art = Forms.art(unit.id, unit.stage)
	if not unit.has("iv"):
		unit.iv = []
		for i in 6:
			unit.iv.append(randi_range(0, IV_MAX))
	if not unit.has("points"): unit.points = [0, 0, 0, 0, 0, 0]
	var slots: Array[int] = []
	slots.assign(unit.get("moves", DEFAULT_MOVES))
	unit.moves = slots
	var growth: int = unit.level - 1
	var stats: Array[int] = [
		row[2] + growth * 6 + (unit.iv[0] if growth > 0 else 0) + unit.points[0] * 3,
	]
	for i in range(1, 5):
		stats.append(profile[i - 1] + growth * 2 + unit.iv[i] + unit.points[i])
	stats.append(row[3] + floori(growth / 4.0) + int(unit.iv[5] >= 2) + unit.points[5])
	# 由基础值重算，重复打开队伍不叠加。两段路线一次拿到两档加成。
	var steps: int = unit.stage * (2 if stages == 2 else 1)
	stats[0] += 9 * steps
	for i in range(1, 5): stats[i] += 3 * steps
	stats[5] += steps
	var stat: int = profile[5]
	var enhanced: bool = unit.level >= TALENT_LEVEL
	var gain := 6 if enhanced else 3
	stats[stat] += gain
	unit.talent = {"name": profile[4], "desc": "%s +%d" % [STAT_NAMES[stat], gain], "enhanced": enhanced}
	var key: String = unit.get("trait", {}).get("name", "")
	if not TRAITS.has(key):
		key = TRAITS.keys().pick_random()
	var bonus: Array = TRAITS[key]
	var desc := "消耗至少 4 EP 的招式少用 1 EP"
	if bonus[0] >= 0:
		stats[bonus[0]] += bonus[1]
		desc = "%s +%d" % [STAT_NAMES[bonus[0]], bonus[1]]
	unit["trait"] = {"name": key, "desc": desc}
	# 高等级洗点后可自由分配超过一百点，培养面板和行动条应显示同一速度。
	stats[5] = mini(stats[5], Battle.BAR_SIZE)
	unit.stats = stats
	unit.max_hp = stats[0]
	unit.speed = stats[5]
	# 免费加点和洗点不治疗，倒下的精灵也不会因升级复活。
	unit.hp = clampi(unit.hp, 0, unit.max_hp)


static func _move(title: String, element: String, cost: int, power: int, physical: bool, level: int) -> Dictionary:
	return {"name": title, "element": element, "kind": "attack" if power > 0 else "guard",
		"cost": cost, "power": power, "physical": physical, "level": level}


static func upgraded_power(power: int) -> int:
	return roundi(power * 1.2)


## 仅显示时追加标记。战斗事件、演出和旧档继续按原名或原索引匹配。
static func skill_label(move: Dictionary) -> String:
	return move.name + ("+" if move.get("upgraded",false) else "")


static func skills(unit: Dictionary) -> Array:
	if not supports(unit): return []
	if not unit.has("stats"): ensure(unit)
	var row: Array = Species.DATA[unit.id]
	var profile: Array = PROFILES[unit.id]
	var melee: bool = unit.id in ["crag", "oat", "kiln"] or (Forms.NAMES.has(unit.id) and profile[0] > profile[2])
	var moves := [
		_move("撞击", "无", 0, 15, true, 1),
		_move(row[4], row[1], 2, 26, melee, 1),
		_move("防御", "无", 0, 0, false, 1),
		_move(row[5], row[1], 4, 42, melee or unit.id == "ember", 1),
		_move("气浪", "无", 0, 15, false, 2),
		_move(profile[6], profile[7], 1, 20, true, 3),
		_move("凝能波", row[1], 3, 35, false, 5),
		_move("破阵冲", row[1], 5, 54, true, 8),
	]
	var special: Dictionary
	if unit.id in FIELD_INFO:
		special = Showcase.special(unit.id)
		special.power += FIELD_POWER_DELTA.get(unit.id,0)
		special.level = SIGNATURE_LEVEL
		special.info = FIELD_INFO[unit.id]
	else:
		var data: Array = SIGNATURES[unit.id]
		special = _move(data[0], row[1], 3, data[1], data[2], SIGNATURE_LEVEL)
		special.info = data[3]
	special.signature = true
	if unit.level >= SIGNATURE_UPGRADE_LEVEL:
		special.upgraded = true
		special.base_power = special.power
		special.power = upgraded_power(special.power)
		special.description = "威力 +20% · " + special.info
	moves.append(special)
	# 老存档和三个预设只记索引。高阶招追加到末尾，洗点后重新比较两项攻击。
	var advanced := _move(ADVANCED_NAMES[row[1]], row[1], 4, 50, unit.stats[1] >= unit.stats[3], ADVANCED_LEVEL)
	advanced.advanced = true
	advanced.description = "本系高阶 · 取物攻与特攻中较高的一项"
	moves.append(advanced)
	if unit["trait"].name == "省力":
		for move in moves:
			if move.cost >= 4: move.cost -= 1
	Tactics.teach(unit.id, moves)
	return moves


static func valid_moves(unit: Dictionary, slots: Array) -> bool:
	if slots.size() != 4: return false
	# 只用战斗外技能表。防御也算免费，战中临时减费不改变配招资格。
	var all := skills(unit)
	var seen := {}
	var has_free_move := false
	for index in slots:
		if not index is int or index < 0 or index >= all.size() or seen.has(index): return false
		var move: Dictionary = all[index]
		if move.level > unit.level: return false
		seen[index] = true
		if move.cost == 0: has_free_move = true
	return has_free_move


static func equip(unit: Dictionary, slot: int, skill_index: int) -> bool:
	if slot < 0 or slot >= 4 or not supports(unit): return false
	if not unit.has("moves"): ensure(unit)
	var slots: Array[int] = unit.moves.duplicate()
	var other := slots.find(skill_index)
	if other >= 0: slots[other] = slots[slot]
	slots[slot] = skill_index
	if not valid_moves(unit, slots): return false
	unit.moves = slots
	return true


static func free_points(unit: Dictionary) -> int:
	if not unit.has("points"): return 0
	var left: int = (unit.level - 1) * POINTS_PER_LEVEL
	for n in unit.points: left -= n
	return left


static func spend(unit: Dictionary, stat: int) -> bool:
	if stat < 0 or stat >= 6 or free_points(unit) <= 0: return false
	if stat == 5 and unit.speed >= Battle.BAR_SIZE: return false
	unit.points[stat] += 1
	ensure(unit)
	return true


## 逐点选取「权重 / (2 × 已投点数 + 1)」最大的一项，交叉相乘避免浮点误差。
## 同分按六维顺序。手动点只影响后续优先级，不重排，也不依赖个体、形态或解锁顺序。
static func _allocate(unit: Dictionary, amount: int) -> void:
	var role: Array = ROLES[unit.id]
	var points: Array = unit.points
	var first := -1
	var second := -1
	for n in amount:
		# 一个等级内前两点同向时，第三点选次优属性。整批洗点也按同样的三点节奏分配。
		var point := n % POINTS_PER_LEVEL
		var skip := first if point == 2 and first == second else -1
		var best := -1
		for i in STAT_NAMES.size():
			if i == skip: continue
			if best == -1 or role[i+1] * (2*points[best]+1) > role[best+1] * (2*points[i]+1):
				best = i
		if point == 0: first = best
		if point == 1: second = best
		points[best] += 1


## 主动一键分配或新捕获时才清空余点。读档、图鉴与战前重算不会触发。
static func auto_spend(unit: Dictionary) -> int:
	if not supports(unit) or unit.get("level", 1) <= 1: return 0
	if not unit.has("points"): ensure(unit)
	var amount := free_points(unit)
	if amount <= 0: return 0
	_allocate(unit, amount)
	ensure(unit)
	return amount


static func refund(unit: Dictionary) -> void:
	if not supports(unit): return
	unit.points = [0, 0, 0, 0, 0, 0]
	ensure(unit)


static func needed(level: int) -> int:
	return 0 if level >= MAX_LEVEL else 30 + 6 * maxi(level - 1, 0)


static func award(unit: Dictionary, amount: int) -> void:
	if amount <= 0 or not supports(unit): return
	if not unit.has("stats") or not unit.has("points"): ensure(unit)
	while unit.level < MAX_LEVEL and amount > 0:
		var required := needed(unit.level)
		var earned := mini(amount, required - unit.xp)
		unit.xp += earned
		amount -= earned
		if unit.xp >= required:
			unit.xp = 0
			unit.level += 1
			# 每次只分配这一等级的新增点，保留洗点或旧档留下的全部余点。
			_allocate(unit, POINTS_PER_LEVEL)
	ensure(unit)
