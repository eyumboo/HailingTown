extends RefCounted
## 展厅使用自己的样本和等级，不占旅行队伍位置。

const LIST := [
	["绒烬鼬","火","火焰与守护","抱紧炭绒茧时，茧里的火会替它挡住第一阵寒风。","炭茧拥炉","护身"],
	["裂窑犀","火","燃烧与扩散","窑火从肩背的陶片间钻出，越烧越旺。","连窑爆燃","叠势"],
	["沸壶鹬","火","过热与机械","黄铜蒸汽壶长出了细腿，水开时会用喙吹响汽笛。","超压沸鸣","逆境"],
	["蜕炉蝉","火","蜕变与龙焰","薄翼里折着大得多的火影，破壳时才全部展开。","赤翅蜕焰","转相"],
	["铸钟獾","火","锻造与淬火","把岩块敲成铜钟，落爪的轻重决定了钟声。","熔钟锤","破甲"],
	["潮弦蚌","水","潮汐与疗愈","贝壳里有五根水弦，退潮时才能听到它弹奏。","回潮曲","回春"],
	["跃浪獭","水","腾跃与躲闪","尾巴卷住泡泡弹簧，在碎浪之间反复蹦跳。","踏沫跃","抢拍"],
	["礁鼓章","水","触腕与共鸣","八条腕足轮流击鼓，越靠近海沟，鼓点越重。","深沟重拍","叠势"],
	["沉钩鸬","水","深海与收割","潜入水底后，只留一枚倒钩般的喙划破水面。","沉锋潜袭","收割"],
	["鞭汐魟","水","水鞭与欢悦","追着浪花打转，长尾在水里抽出一道弯月。","月涌鞭","回春"],
	["棘座鸠","木","荆棘与生长","把种子埋在颈羽里，迎敌时长成一圈带刺的花。","绽棘轮","叠势"],
	["树邮貘","木","林地与照料","用树洞一样的长鼻替林间幼兽送去新芽。","春邮","回春"],
	["根岛龟","木","扎根与禁锢","移动得很慢，脚下的根须却能一眨眼爬满沙地。","封港根网","护身"],
	["芽哨鼠","木","侦察与陷阱","把蓬松的刺果拴在路边，等路过的尾巴把它们带走。","伏路刺果","抢拍"],
	["眠香蚕","木","花粉与睡意","满身细软的香粉，每蜷缩一次就散出薄薄一层。","香雾拥眠","护身"],
	["旋电燕","雷","风暴与连击","它把相邻两道闪电缝在一起，针脚藏在翼尖。","飞针雷","叠势"],
	["疾栓羚","雷","蓄电与疾驰","四蹄在风里摩擦生电，犄角会亮起黄绿色的弧光。","电蹄快步","抢拍"],
	["云砧象","雷","雷暴与力量","雷云压在象背上，脚步落下时整片草坡都在发颤。","霆云踏","逆境"],
	["两极螳","雷","切换与远近","双臂一合就能聚成一座电磁炮，张开又是两把锤。","合极闪","转相"],
	["引弧蛙","雷","牵引与电流","舌尖的铜盘能把铁片从很远的地方吸回来。","磁舌弹","破甲"],
	["霜弓羚","冰","寒霜与精准","两角恰好张成一把弓，呼出的白雾会凝成箭。","弦上霜","抢拍"],
	["融晶螈","冰","结冰与再生","在透明冰卵里重新长出断尾，醒来时会吃掉卵壳。","冰卵回生","回春"],
	["雪门牦","冰","盾墙与守护","结成一扇门的冰鬃能让小兽在暴风里避一避。","守门霜壁","护身"],
	["寒棺蛾","冰","封冻与禁锢","垂落的黑色晶翅像两扇门，会把余温锁进冰里。","永夜封晶","破甲"],
	["滚雪球犰","冰","滚动与雪球","下山时把自己裹进雪里，雪球会越滚越大。","雪崩滚撞","叠势"],
	["苇锋鹤","风","斩风与格挡","翼缘像一排薄刀，转身就能把逆风分成两半。","折风翼","护身"],
	["帆耳狐","风","顺风与庇护","张开帆状耳朵给同行者遮风，尾巴负责辨别风向。","顺风帆","回春"],
	["碎翅隼","风","碎片与重组","平日散开的三块浮石会在俯冲时拼成完整的翼。","再合裂羽","转相"],
	["双岚狼","风","双影与回返","真实的脚印只有一行，风却在它身后拖出两道尾迹。","折返岚","逆境"],
	["巡空鼯","风","侦察与飞掠","从桅杆顶跃下，用翼膜上的眼斑迷惑猎物。","掠岸巡飞","抢拍"],
	["层岩鲤","土","织石与滑行","潜进岩层，把一摞摞页岩推成可供滑翔的浪。","页岩翻浪","破甲"],
	["断峰蜗","土","山岳与冲击","背着陡峭的山峰缓慢前行，下坡却快得惊人。","坠峰冲","护身"],
	["辐轮獾","土","滚动与反击","硬质侧甲可以连成一只轮子，把冲劲原样送回。","轮甲还击","逆境"],
	["听砂鳄","土","潜地与猎踪","两侧的扇耳会紧贴沙面，分辨远处细小的震动。","循震伏击","收割"],
	["沙庭蚁","土","沙阵与统御","工蚁把沙堆成小小的城，触角一挥便排成战阵。","列阵沙垒","叠势"],
	["棱镜雀","光","折射与光束","胸口三角晶体把清晨的日光折成七条细线。","虹线贯穿","破甲"],
	["日冕狮","光","日轮与防御","蜷起来时，金色圆鬃会像遮阳伞一样护住整窝幼崽。","守日轮","护身"],
	["祈星鹿","光","星光与疗愈","背上的萤火会飞向受伤的同伴，在伤口旁亮一晚。","繁星愈","回春"],
	["寻迹穿山甲","光","探险与跃迁","前爪找到遗迹的缝隙，亮起时就从另一头钻了出来。","越隙星爪","抢拍"],
	["巡铃鲸","光","漫游与音符","穿过云海时，腹下的风铃会替它收集远处的回声。","九霄鸣响","叠势"],
	["影折蛛","暗","分身与伏击","脚下八道剪影里，只有一道会比它先动。","剪影袭","抢拍"],
	["魇幕蝠","暗","梦魇与黑暗","巨翼一合，山谷里的月亮就像被一张幕布遮住了。","夜帷坠","收割"],
	["引灯鮟","暗","引魂与锁链","一串发光的链节拖在额前，能把迷路的鱼带回深海。","引灯锁","破甲"],
	["缚月鹫","暗","束缚与护盾","落地时用丝带般的羽毛围成一个不透光的圆。","月蚀围羽","护身"],
	["绯滴蛭","暗","吸取与血潮","身体里亮着一滴红色液珠，越是饥饿越显得鲜艳。","汲红潮","回春"],
	["四拍螺","无","四拍与收尾","背壳上四根短管依次亮起，最后一声最为响亮。","终拍","四拍"],
	["衡轨兔","无","机械与轨道","双耳绕着一颗小行星转动，从来不差半拍。","偏心轨","转相"],
	["漏刻鸮","无","时间与回溯","肚子里的沙子快流完时，它便倒挂在树枝上。","逆漏刻","逆境"],
	["针决蜂","无","破绽与决斗","不肯浪费第二根刺，总是耐心等待对手露出空当。","寻隙穿针","破甲"],
	["谷仓驼","无","收获与积累","每天往驼峰的筐里添一颗种子，日子久了便能装下一片田。","丰藏压阵","叠势"],
]
const EFFECTS := {
	"炭茧拥炉":"挡下寒风，下一次受击伤害减半。",
	"连窑爆燃":"每次使用本招后，下次威力再加 15，最多加 45。",
	"超压沸鸣":"每损失 4 点 HP，威力增加 1。",
	"赤翅蜕焰":"首次使用后蜕壳，此后改用特攻，威力加 20。",
	"熔钟锤":"锤穿防御姿态，忽略一半物防。",
	"回潮曲":"潮音回荡，回复本次伤害 40% 的生命。",
	"踏沫跃":"首次行动使用威力加 12，之后改为防御一次。",
	"深沟重拍":"偶数次行动敲出重拍，威力增加 24。",
	"沉锋潜袭":"敌人生命不过半时，威力增加 32。",
	"月涌鞭":"自身生命越低，回复越多，最多吸取 70%。",
	"绽棘轮":"每次行动积蓄一枚花苞，每枚加 8 威力，最多四枚。",
	"春邮":"第一次送出新芽回复 10 HP，此后每次回复 18 HP。",
	"封港根网":"首次扎根后防御一次，再次使用威力增加 18。",
	"伏路刺果":"对满血目标威力增加 22。",
	"香雾拥眠":"释放香粉，下一击伤害减半并回复 6 HP。",
	"飞针雷":"每第三次行动，威力翻倍。",
	"电蹄快步":"若快于对手，每多 1 点速度增加 4 威力。",
	"霆云踏":"生命不过半时，威力加 16 并防御一次。",
	"合极闪":"奇数次行动以锤攻击，偶数次改为特攻并加 14 威力。",
	"磁舌弹":"穿透一半防御和防御姿态，首回合威力再加 6。",
	"弦上霜":"第一箭威力加 20，后续冷箭威力加 6。",
	"冰卵回生":"生命不过半时，冰卵首次破裂回复 36 HP。",
	"守门霜壁":"防御一次。对手生命高于自己时，再回复 12 HP。",
	"永夜封晶":"可穿透一半防御和防御姿态，偶数行动再加 8 威力。",
	"雪崩滚撞":"滚动蓄势，威力随行动数的平方提高，最多加 36。",
	"折风翼":"奇数次行动展开风障，偶数次行动加 16 威力。",
	"顺风帆":"获得顺风。每点速度回复 1 HP。",
	"再合裂羽":"第三次行动起，碎翼合一，改用物攻并加 26 威力。",
	"折返岚":"生命损失过半会触发回返，威力增加 12 并回复 16 HP。",
	"掠岸巡飞":"首次行动使用威力加 18，同时回复 5 HP。",
	"页岩翻浪":"每次攻击揭开一层页岩，第二次起穿透一半防御。",
	"坠峰冲":"攻击后获得防御，满血时加 10 威力。",
	"轮甲还击":"将已损失 HP 的四分之一转为威力，最多加 26。",
	"循震伏击":"对手每丢失 3 HP，伏击威力加 1。",
	"列阵沙垒":"每次使用多列一队沙兵。每队加 10 威力和 5 HP，上限四队。",
	"虹线贯穿":"光线穿透一半特防和防御姿态。",
	"守日轮":"首次行动防御并回复 10 HP，之后改为威力加 10。",
	"繁星愈":"星光回复 14 HP，生命不过半时额外回复 10 HP。",
	"越隙星爪":"首击跃迁，穿透一半防御并增加 10 威力。",
	"九霄鸣响":"每两次行动唤醒一只风铃，每只加 15 威力，最多三只。",
	"剪影袭":"首次行动威力加 20，第三次行动影子回返再加 20。",
	"夜帷坠":"生命低于自身的对手受到的招式威力增加 18。",
	"引灯锁":"穿透一半防御和防御姿态，吸取伤害的 15%。",
	"月蚀围羽":"生命高于一半时防御一次，否则回复 22 HP。",
	"汲红潮":"绯潮汲取伤害的 55%，敌人残血时威力加 12。",
	"终拍":"每逢自己的第四次行动，终拍威力变为三倍。",
	"偏心轨":"轨道交替，奇数次使用防御，偶数次使用穿透一半防御。",
	"逆漏刻":"回拨沙漏，首次受伤后使用可回复已损失 HP 的一半。",
	"寻隙穿针":"瞄准弱点。若对方防御，穿透并增加 30 威力，否则加 8。",
	"丰藏压阵":"每次行动储存一袋谷物，本场后续威力每袋加 7。",
}
const STRIKES := {"火":"火星","水":"浪涌","木":"叶剪","雷":"落电","冰":"冰棱",
	"风":"风旋","土":"掷石","光":"流明","暗":"暮刃","无":"劲气"}


static func id_for(i: int) -> String:
	return "ex%02d" % (i+1)


static func entries() -> Array:
	var Roster = load("res://art/duel/roster.gd")
	var result := []
	for i in LIST.size():
		var row: Array = LIST[i]
		var id := id_for(i)
		result.append({"id":id,"name":row[0],"element":row[1],"theme":row[2],
			"lore":row[3],"skill":row[4],"effect":EFFECTS[row[4]],"texture":Roster.texture(id)})
	return result


static func _move(title: String, element: String, cost: int, power: int, physical: bool) -> Dictionary:
	return {"name":title,"element":element,"cost":cost,"power":power,"level":1,
		"physical":physical,"kind":"attack" if power else "guard"}


static func sample(i: int) -> Dictionary:
	var row: Array = LIST[i]
	var element: String = row[1]
	var motif: String = row[5]
	var physical := motif in ["逆境","破甲","抢拍","护身","转相"]
	var speed := 15 if motif == "抢拍" else 10 + (i * 7) % 4
	var hp := 120 + (i%5)*4 + (12 if motif in ["四拍","逆境"] else 0)
	var moves := [
		_move("撞击","无",0,15,true),_move(STRIKES[element],element,2,25,not physical),
		_move("防御","无",0,0,false),_move(row[4],element,3,30+i%4,physical)]
	return {"name":row[0],"id":id_for(i),"element":element,"level":5,"hp":hp,"max_hp":hp,
		"speed":speed,"guard":false,"motif":row[4],"actions":0,"casts":0,"hatched":false,"trial_moves":moves,
		"stats":[hp,28+i%4,21+i%6,30-i%3,26-i%5,speed]}


## 预览只读本场数据，实际扣血和消耗均由对战规则执行。
static func signature(user: Dictionary, target: Dictionary, skill: Dictionary) -> Dictionary:
	var result := skill.duplicate()
	var turn: int = user.actions + 1
	var missing: int = user.max_hp-user.hp
	var low: bool = target.hp*2 <= target.max_hp
	var hurt: bool = user.hp*2 <= user.max_hp
	match user.motif:
		"炭茧拥炉":
			result.shield = true
		"连窑爆燃":
			result.power += mini(3,user.casts)*15
		"超压沸鸣":
			result.power += floori(missing/4.0)
		"赤翅蜕焰":
			if user.casts > 0:
				result.physical = false
				result.power += 20
		"熔钟锤":
			result.pierce = true
		"回潮曲":
			result.drain = 0.4
		"踏沫跃":
			if turn == 1: result.power += 12
			else: result.shield = true
		"深沟重拍":
			if turn%2 == 0: result.power += 24
		"沉锋潜袭":
			if low: result.power += 32
		"月涌鞭":
			result.drain = 0.7 if hurt else 0.25
		"绽棘轮":
			result.power += mini(turn-1,4)*8
		"春邮":
			result.heal = 10 if user.casts == 0 else 18
		"封港根网":
			if user.casts==0: result.shield = true
			else: result.power += 18
		"伏路刺果":
			if target.hp == target.max_hp: result.power += 22
		"香雾拥眠":
			result.shield = true
			result.heal = 6
		"飞针雷":
			if turn%3==0: result.power *= 2
		"电蹄快步":
			result.power += maxi(0,user.speed-target.speed)*4
		"霆云踏":
			if hurt:
				result.power += 16
				result.shield = true
		"合极闪":
			result.physical = turn%2 == 1
			if not result.physical: result.power += 14
		"磁舌弹":
			result.pierce = true
			if turn==1: result.power += 6
		"弦上霜":
			result.power += 20 if user.casts==0 else 6
		"冰卵回生":
			if hurt and not user.hatched:
				result.heal = 36
				result.hatch = true
		"守门霜壁":
			result.shield = true
			if target.hp>user.hp: result.heal = 12
		"永夜封晶":
			result.pierce = true
			if turn%2 == 0: result.power += 8
		"雪崩滚撞":
			result.power += mini(turn*turn,36)
		"折风翼":
			if turn%2==1: result.shield = true
			else: result.power += 16
		"顺风帆":
			result.heal = user.speed
		"再合裂羽":
			result.physical = turn>=3
			if turn>=3: result.power += 26
		"折返岚":
			if user.hp*2<user.max_hp:
				result.power += 12
				result.heal = 16
		"掠岸巡飞":
			if turn==1:
				result.power += 18
				result.heal = 5
		"页岩翻浪":
			if user.casts>0:
				result.pierce = true
				result.power += 10
		"坠峰冲":
			result.shield = true
			if missing==0: result.power += 10
		"轮甲还击":
			result.power += mini(26,floori(missing/4.0))
		"循震伏击":
			result.power += floori((target.max_hp-target.hp)/3.0)
		"列阵沙垒":
			result.power += mini(4,user.casts)*10
			result.heal = mini(4,user.casts)*5
		"虹线贯穿":
			result.physical = false
			result.pierce = true
		"守日轮":
			if turn==1:
				result.shield = true
				result.heal = 10
			else: result.power += 10
		"繁星愈":
			result.heal = 24 if hurt else 14
		"越隙星爪":
			if user.casts==0:
				result.pierce = true
				result.power += 10
		"九霄鸣响":
			result.power += mini(3,floori(turn/2.0))*15
		"剪影袭":
			if turn in [1,3]: result.power += 20
		"夜帷坠":
			if target.hp<user.hp: result.power += 18
		"引灯锁":
			result.pierce = true
			result.drain = 0.15
		"月蚀围羽":
			if hurt: result.heal = 22
			else: result.shield = true
		"汲红潮":
			result.drain = 0.55
			if low: result.power += 12
		"终拍":
			if turn%4==0: result.power *= 3
		"偏心轨":
			if user.casts%2==0: result.shield = true
			else: result.pierce = true
		"逆漏刻":
			if missing>0 and not user.hatched:
				result.heal = ceili(missing*0.5)
				result.hatch = true
		"寻隙穿针":
			result.power += 30 if target.guard else 8
			result.pierce = target.guard
		"丰藏压阵":
			result.power += (turn-1)*7
	return result


static func after_action(user: Dictionary, index: int, event: Dictionary, bonus: Dictionary) -> void:
	user.actions += 1
	if index != 3: return
	user.casts += 1
	if bonus.get("hatch",false): user.hatched = true
	if bonus.get("shield",false):
		user.guard = true
		event.text += "  获得防御"
	var recovery: int = bonus.get("heal",0) + roundi(event.damage*bonus.get("drain",0.0))
	var healed := mini(user.max_hp-user.hp,recovery)
	user.hp += healed
	if healed: event.text += "  回复 %d HP" % healed
