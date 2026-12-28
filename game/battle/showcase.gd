extends RefCounted
## 展厅使用自己的样本和等级，不占旅行队伍位置。

const FEATURED := ["ex18","ex11","ex10","ex44","ex45"]
const WAVE2 := [
	"ex01","ex02","ex03","ex04","ex05","ex06","ex07","ex08","ex09",
	"ex12","ex13","ex14","ex15","ex16","ex17","ex19","ex20","ex21",
	"ex22","ex23","ex24","ex25","ex26","ex27","ex28","ex29","ex30",
	"ex31","ex32","ex33","ex34","ex35","ex36","ex37","ex38","ex39",
	"ex40","ex41","ex42","ex43","ex46","ex47","ex48","ex49","ex50",
]
# 六维依次为生命、物攻、物防、特攻、特防、速度。威力和攻击类型只用于第四招。
const FEATURED_PROFILES := {
	"ex18": {"stats":[148,31,28,35,26,12], "power":30, "physical":false},
	"ex11": {"stats":[126,34,24,23,25,15], "power":19, "physical":true},
	"ex10": {"stats":[134,37,29,22,28,12], "power":24, "physical":true},
	"ex44": {"stats":[152,19,29,34,34,9], "power":29, "physical":false},
	"ex45": {"stats":[116,34,23,28,25,13], "power":27, "physical":true},
}

const WAVE2_PROFILES := {
	"ex01": {"stats":[140,24,28,32,29,12], "power":20, "physical":false},
	"ex02": {"stats":[124,30,23,34,27,13], "power":19, "physical":false},
	"ex03": {"stats":[143,23,29,35,27,11], "power":20, "physical":false},
	"ex04": {"stats":[131,27,25,36,28,12], "power":20, "physical":true},
	"ex05": {"stats":[148,36,34,21,25,11], "power":21, "physical":true},
	"ex06": {"stats":[148,23,29,36,35,12], "power":39, "physical":false},
	"ex07": {"stats":[140,33,23,26,33,14], "power":35, "physical":true},
	"ex08": {"stats":[155,30,28,36,34,12], "power":36, "physical":false},
	"ex09": {"stats":[151,37,27,24,34,12], "power":38, "physical":true},
	"ex12": {"stats":[151,23,29,33,31,11], "power":29, "physical":false},
	"ex13": {"stats":[149,36,33,22,25,12], "power":28, "physical":true},
	"ex14": {"stats":[128,33,23,28,28,13], "power":26, "physical":true},
	"ex15": {"stats":[130,22,22,34,29,12], "power":29, "physical":false},
	"ex16": {"stats":[121,25,22,35,26,14], "power":22, "physical":false},
	"ex17": {"stats":[126,34,23,29,28,16], "power":26, "physical":true},
	"ex19": {"stats":[144,34,32,36,24,11], "power":27, "physical":true},
	"ex20": {"stats":[143,32,29,26,29,12], "power":26, "physical":true},
	"ex21": {"stats":[125,26,23,34,26,13], "power":27, "physical":false},
	"ex22": {"stats":[128,25,23,33,23,12], "power":28, "physical":false},
	"ex23": {"stats":[155,34,36,20,29,10], "power":30, "physical":true},
	"ex24": {"stats":[132,24,27,35,28,13], "power":27, "physical":false},
	"ex25": {"stats":[151,33,28,24,30,12], "power":22, "physical":true},
	"ex26": {"stats":[128,34,28,24,28,13], "power":21, "physical":true},
	"ex27": {"stats":[134,22,26,33,32,14], "power":22, "physical":false},
	"ex28": {"stats":[134,37,27,28,26,12], "power":20, "physical":false},
	"ex29": {"stats":[126,33,24,29,25,13], "power":21, "physical":true},
	"ex30": {"stats":[126,34,23,28,26,15], "power":19, "physical":true},
	"ex31": {"stats":[139,25,32,34,27,12], "power":26, "physical":false},
	"ex32": {"stats":[156,22,42,21,32,9], "power":26, "physical":true},
	"ex33": {"stats":[141,32,33,24,26,11], "power":25, "physical":true},
	"ex34": {"stats":[138,35,28,22,27,12], "power":23, "physical":true},
	"ex35": {"stats":[150,28,29,32,30,11], "power":23, "physical":false},
	"ex36": {"stats":[123,23,23,35,29,14], "power":22, "physical":false},
	"ex37": {"stats":[146,29,32,32,29,12], "power":24, "physical":false},
	"ex38": {"stats":[130,21,25,35,32,11], "power":28, "physical":false},
	"ex39": {"stats":[128,35,26,30,26,14], "power":26, "physical":true},
	"ex40": {"stats":[157,24,27,33,33,11], "power":23, "physical":false},
	"ex41": {"stats":[129,35,26,28,26,14], "power":24, "physical":true},
	"ex42": {"stats":[130,23,23,36,29,12], "power":28, "physical":false},
	"ex43": {"stats":[145,25,27,35,28,9], "power":30, "physical":false},
	"ex46": {"stats":[138,35,24,23,28,12], "power":19, "physical":true},
	"ex47": {"stats":[120,34,28,26,26,11], "power":27, "physical":true},
	"ex48": {"stats":[133,23,26,34,28,12], "power":27, "physical":false},
	"ex49": {"stats":[119,36,23,26,27,14], "power":24, "physical":true},
	"ex50": {"stats":[147,34,29,21,26,11], "power":23, "physical":true},
}

const LIST := [
	["抱烬小熊猫","火","火焰与守护","它的环尾卷成一圈小火炉，风一吹，尾端的炉口就合拢，护住怀里那枚温热的松果。","炉尾护果","合炉"],
	["爆籽榴蜥","火","燃烧与扩散","背上的石榴鳞一受热就裂开，滚出去的火籽又会把下一片鳞点燃。","榴鳞连爆","引燃"],
	["汽鸣鲀","火","过热与机械","壶腹越鼓，鳍褶扇得越快，直到背上壶嘴喷出一柱打卷的热汽。","沸腹汽柱","汽压"],
	["蜕焰龙蝉","火","蜕变与龙焰","幼体从焦黑的蝉蜕里钻出，折在背里的两对薄翼一迎风，边缘就燃起龙焰。","蜕翼龙焰","蜕壳"],
	["砧牙锻豚","火","锻造与淬火","胸肋像风箱一样鼓动，把鼻息烧得通红，额头的锤骨随即敲在两枚砧形獠牙上。","砧牙淬锋","淬火"],
	["汐弦鹦螺","水","潮汐与疗愈","潮水穿过螺壳天生的弦孔，软腕拨动水弦，把疗愈的珍珠泡送出壳口。","潮弦珠泡","珠泡"],
	["弹潮飞鱼","水","腾跃与躲闪","它像水黾一样轻点浪尖，压紧的螺旋尾巴一弹，就能跃过迎面而来的攻击。","弹尾越浪","弹射"],
	["鼓礁蛸","水","触腕与共鸣","下方几条腕足紧抓礁面，上面两条轮流敲响头顶的鼓膜，第二拍总比第一拍传得远。","双腕礁鼓","回响"],
	["钩渊鳗","水","深海与收割","它将身体缩成暗色的绳圈，猎物一露疲态，尾端的反钩便从下方向上挑起。","沉锚反钩","收尾"],
	["灯果拳虾","水","灯笼果与折臂拳","礁缝里亮起两颗灯笼果。小拳轻叩螺壳时，另一条前肢已折紧，等着敲开那道裂纹。","灯果双拳","连拳"],
	["枫斧犀鸟","木","斧喙与五片枫尾","它用钩喙拉近枯枝，再一斧劈断。每忙活一阵，身后就有一片枫尾转红。","枫喙钩斩","红羽"],
	["苗圃貘","木","林地与照料","背上的藤篮里住着刚冒芽的幼苗，它每走几步就把莲蓬鼻伸向地面，给新栽的小树浇水。","莲蓬育苗","浇灌"],
	["根笼鳄","木","扎根与禁锢","一张开嘴，下颌的支柱根便伸出趾爪，在泥里交错扣成一座笼子。","支根合笼","扣根"],
	["刺果哨獴","木","侦察与陷阱","它踮起脚用两只望远镜般的眼睛巡查草路，尾巴一扫，带钩的苍耳便滚到来路上。","苍耳伏刺","布刺"],
	["绵梦睡鼠","木","花粉与睡意","它把大尾巴弯成吊床，一打哈欠，合欢花粉便从尾梢轻轻飘落。","合欢垂梦","花粉"],
	["三旋雷燕","雷","风暴与连击","它每次侧翻都会给三叶尾轮蓄电，到了第三次，电弧就会沿针状羽尖同时弹出。","三旋针雷","三旋"],
	["疾电跳鼠","雷","蓄电与疾驰","脚踝的线圈随落地压紧、起跳松开，跳得越快，后脚蹬出的电光就越亮。","疾蹬放电","蹬地"],
	["雷鼓熊蛙","雷","雷鼓与蹼掌","雷雨前，它伏在浅滩把喉囊鼓得滚圆。蛙腿一蹬，厚实的蹼掌拍出一圈蓝白电光。","蹼掌惊雷","蓄雷"],
	["雷闩招潮蟹","雷","切换与远近","近处它用闭合的大螯砸击，远处便掰开螯尖，让两极间的电光跃向对手。","雷闩开合","开螯"],
	["磁吻食蚁兽","雷","牵引与电流","它把长舌甩出去，舌尖的蹄形磁铁一吸住目标，舌根便像卷尺一样猛收。","磁舌回卷","牵引"],
	["霜矢射水鱼","冰","寒霜与精准","它用背鳍和尾鳍绷出一张冰弓，金色环眼一锁定目标，嘴边的水柱就凝成一支冰矢。","环瞳冰矢","瞄准"],
	["冰心雏企鹅","冰","结冰与再生","它把最后一点体温藏进冰卵，等壳上的雪莲张开，便能顶着新绒毛钻出来。","雪莲破卵","再生"],
	["雪扉麝牛","冰","盾墙与守护","它低头时两片宽角向内合拢，沿冰缝咬合成一扇挡在同伴身前的雪门。","合角雪门","雪门"],
	["寒梭蛛","冰","封冻与禁锢","它倒悬着用梭形足尖缠绕冰丝，晶片一收紧，就把猎物封进六棱长茧。","六棱霜茧","缠冰"],
	["滚绒海豹","冰","滚动与雪球","它侧身滚进雪堆，柔软的长绒把雪一层层绕在身上，滚成的雪球也越来越重。","卷绒雪球","滚雪"],
	["折锋竹螳","风","斩风与格挡","竹节似的前肢一边收成叶刃劈开气流，另一边展开整排扇叶替自己挡风。","折竹扇刃","开扇"],
	["托风伞蝠","风","顺风与庇护","它把两翼弯成兜风的伞，蒲公英绒一歪，便知道该往哪边侧身替幼崽挡风。","蒲绒托风","托风"],
	["拼羽琴鸟","风","碎片与重组","风把散开的瓷片一一送回翅缘，榫口一扣，整片翼羽便合成一把宽锋。","榫羽合锋","拼翼"],
	["回岚貂","风","双影与回返","它把身子弓成回旋镖掠出去，留在原地的那道浅色风影会把它牵回起点。","回岚归影","返影"],
	["巡羽蜻","风","侦察与飞掠","它悬在逆风里用宽阔的复眼巡视海岸，尾端风向标一转，四片窄翼便同时变向。","测风掠袭","巡飞"],
	["织岩鲤","土","织石与滑行","它贴着石坡摆尾，梭形鳞片一进一退，把身下的页岩织成一道托着它滑行的石浪。","梭鳞石浪","岩层"],
	["崩岳蜗","土","山岳与冲击","两根触角探准距离，它便把山壳往前一倾，让落锤般的岩檐砸下，护住柔软的腹足。","山壳坠锤","山壳"],
	["棘轮犰狳","土","滚动与反击","受击时背甲向内压紧，等它抱成轮子，先前弯下的棘片便朝外弹起。","棘轮弹甲","反击"],
	["听砂星鼹","土","潜地与猎踪","它把两只音叉状前爪插进沙层，鼻端的触瓣会朝脚步声最强的方向张开。","音叉伏砂","听砂"],
	["阵塔蚁后","土","沙阵与统御","它从塔形腹节的拱门里压出一只只沙蚁，触角向前一指，沙蚁就排成护卫队。","沙模列阵","列兵"],
	["分虹翠鸟","光","折射与光束","它压低长喙让光穿过颊侧的三棱晶，再把散开的彩光收成一道笔直的光束。","棱喙聚光","折光"],
	["日冕鬣蜥","光","日轮与防御","它把颈褶撑成迎光的花盘，先替同伴遮住迎面一击，再把积下的阳光从花盘边缘放出。","日盘蓄照","储光"],
	["星露海龙","光","星光与疗愈","头顶的星花在夜里收集星光，它再俯下长吻，把凝成的星露一滴滴送给受伤的同伴。","星花滴露","星露"],
	["寻隙罗盘甲","光","探险与跃迁","它用背上的罗盘找准方向，前足再将一道光缝撑成圆门，一头钻到岩壁的另一侧。","罗盘隙跃","光门"],
	["游铃鲸","光","漫游与音符","它把长途洄游遇到的风存进下颌的三朵花铃，每摆一次尾，就多唤醒一声清响。","三铃洄歌","花铃"],
	["剪影狸","暗","分身与伏击","它用分叉的薄尾从月光里剪出一道会跑的影子，趁猎物追着影子转身，悄悄从背后扑上去。","月剪扑影","剪影"],
	["夜幕眼蛾","暗","梦魇与黑暗","两片大翼低垂时会遮住月光，翅上半睁的假眼盯着猎物，把它拖进一场醒不来的梦。","假眼垂幕","夜幕"],
	["引灯笼鱼","暗","引魂与锁链","发光的饵囊垂在一串中空骨环末端，游近的幽光一碰灯芯，骨环就会逐节缩回。","幽灯收链","收链"],
	["沉钟水母","暗","铁钟与锁链触须","它像一口沉船上的铁钟，伞盖缓缓垂下。猎物一碰钟舌，四周的链状触须便合成牢笼。","钟链幽牢","禁锢"],
	["绯花剑鳐","暗","剑吻与石蒜花脉","潜游时，剑吻和背脊绷成一线。擦过珊瑚划破的鳍缘，会沿着绯红的石蒜花脉慢慢长好。","绯花回锋","修鳍"],
	["四拍啄木鸟","无","四拍与收尾","前三啄让冠羽像摆针一样越摆越高，第四啄便借着羽尖的坠力，把槌形长喙重重敲下。","槌冠四拍","重啄"],
	["环轨龙猫","无","机械与轨道","它转动腰间的双层骨环，滚珠绕到胸前就能格挡，滑到身侧则借离心力猛甩出去。","环珠离心","骨环"],
	["逆砂海马","无","时间与回溯","它用卷尾存下从沙漏腹囊落出的金砂，受伤时让砂逆流回上层，把身上的伤口拨回受伤前。","逆砂回流","回溯"],
	["穿隙蜂鸟","无","破绽与决斗","它悬在半空寻找甲片的接缝，细长的针喙一穿而过，身后的红尾羽也像丝线般掠过去。","针吻穿隙","针隙"],
	["满穗仓鼠","无","收获与积累","它每走几步就往颊囊里塞一把麦粒，等两颊鼓成沉甸甸的粮袋，便能借着分量压倒对手。","满颊穗压","藏粮"],
]
const EFFECTS := {
	"炉尾护果":"满血时合尾防御一次。受伤时回复18生命，下次受击少受10点。",
	"榴鳞连爆":"上一招是火招时引燃邻鳞，威力加14，忽略防御姿态。",
	"沸腹汽柱":"其他行动各蓄一格气压，每格威力加9。满两格破防御姿态，用后排空。",
	"蜕翼龙焰":"首次披蜕防御一次，以物攻出招。此后展翼改用特攻，威力加10。",
	"砧牙淬锋":"淬炼下一次撞击，变为威力32的火招，无视防御姿态和一半物防。",
	"潮弦珠泡":"回复实伤的一半，四舍五入。溢出的治疗化为护泡，抵挡下次伤害。",
	"弹尾越浪":"首次躲开下一次攻击。此后弹尾冲刺，本招威力加11。",
	"双腕礁鼓":"连续行动都用本招，后一拍追加前一拍实伤的一半，向下取整。",
	"沉锚反钩":"对手生命不超过一半时，反钩直接收走剩余生命。",
	"灯果双拳":"轻重拳交替。轻拳使下次受击伤害减半，重拳威力翻倍。",
	"枫喙钩斩":"每次行动染红一羽，每羽威力加 4。五羽全红时无视防御姿态和一半物防。",
	"莲蓬育苗":"种下两株幼苗，之后两次防御各回复16生命。再用补至两株。",
	"支根合笼":"首次让对手下次只能防御。再用时无视防御姿态和一半物防。",
	"苍耳伏刺":"布下苍耳。受击后再用本招，引爆苍耳追加18点伤害，再布一枚。",
	"合欢垂梦":"回复8生命，花粉使对手下次攻击只造成四分之一伤害。",
	"三旋针雷":"自身每第三次行动用本招，三根针羽同时放电，造成三段等额伤害。",
	"疾蹬放电":"接在撞击后，每快过对手1点速度就追加4点伤害。",
	"蹼掌惊雷":"防御时鼓囊蓄雷，下次使用本招威力加 24，不叠加。",
	"雷闩开合":"开场或接撞击时合螯物攻并防御一次。其余开螯特攻，忽略防御姿态。",
	"磁舌回卷":"吸走对手的防御姿态给自己。对手未防御时，拉近使下次撞击追加14伤害。",
	"环瞳冰矢":"紧接防御后射出瞄准一箭，无视防御造成55点固定伤害。",
	"雪莲破卵":"生命不超过一半时用本招，破卵回复48生命并防御一次，每场限一次。",
	"合角雪门":"合角挡住接下来两次攻击各16点伤害。再次使用刷新为两次。",
	"六棱霜茧":"蛛丝冻成冰茧，接下来两次撞击或冰棱各追加12点伤害。再用刷新。",
	"卷绒雪球":"每次攻击后滚大一圈，最多三圈。威力依次加3、12、27，防御后清零。",
	"折竹扇刃":"开场或接防御时收扇斩，忽略一半物防。接攻击时开扇防御一次。",
	"蒲绒托风":"每点自身速度回复1点生命。首次行动用本招还会撑伞防御一次。",
	"榫羽合锋":"本场用过撞击和风旋后瓷翼合拢，改用物攻，威力加16并穿透防御姿态。",
	"回岚归影":"第一次留下风影记录生命，下次用本招回到记录的生命。交替循环。",
	"测风掠袭":"对手行动条过半时俯冲追加14伤害，否则悬停防御一次。",
	"梭鳞石浪":"每次织一层页岩，此后每次受击每层减伤5点，最多三层。",
	"山壳坠锤":"以物防代替物攻砸下岩檐，落地后防御一次。",
	"棘轮弹甲":"把最近一次受击实伤的一半追加到本招，向下取整，弹出后清空。",
	"音叉伏砂":"对手每缺1点EP，威力加5。对手剩2点EP或更少时还会忽略防御姿态。",
	"沙模列阵":"每次召一队沙蚁，最多三队。撞击时每队追加9伤害，随后撤走一队。",
	"棱喙聚光":"对满血目标折射三束光。目标受伤后合成一束，忽略防御姿态与一半特防。",
	"日盘蓄照":"撑盘防御一次。受击后再用本招改为放光，追加那一击的实伤并放空花盘。",
	"星花滴露":"从本次起连续三次自身行动结束各回复10生命。重用刷新为三次。",
	"罗盘隙跃":"开启光门，下一次流明免耗EP，无视防御姿态与一半特防。",
	"三铃洄歌":"每次用本招唤醒一铃，依次防御一次、回复20生命、威力加24，循环往复。",
	"月剪扑影":"复制最近一次撞击或暮刃的实际伤害，追加到本招。每道影子只用一次。",
	"假眼垂幕":"夜幕封住对手下一次行动的防御与四号招式。",
	"幽灯收链":"对手每剩1点EP引回6点生命。剩至少3点时，骨环再护身一次。",
	"钟链幽牢":"触须合拢，对手下一次行动只能使用撞击。",
	"绯花回锋":"无视防御姿态和一半物防，回复已损生命的一半，向上取整。",
	"槌冠四拍":"自身每四次行动的最后一拍用本招，威力变为三倍，忽略防御姿态。",
	"环珠离心":"生命值不低于对手时防御一次。落后时滚珠忽略防御姿态，吸取实伤的三分之一。",
	"逆砂回流":"回复最近一次受击损失的生命。每次受击只能回溯一次。",
	"针吻穿隙":"穿过一半物防。若对手正在防御，改为固定造成其生命上限45%的伤害。",
	"满颊穗压":"其他招式各存一把麦粒，最多三把。本招吃光存粮，每把加8威力并回复6生命。",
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
			"lore":row[3],"skill":row[4],"effect":EFFECTS[row[4]],"texture":Roster.texture(id),
			"featured":id in WAVE2})
	return result


static func _move(title: String, element: String, cost: int, power: int, physical: bool) -> Dictionary:
	return {"name":title,"element":element,"cost":cost,"power":power,"level":1,
		"physical":physical,"kind":"attack" if power else "guard"}


## 展厅和已投放的进化线共用专属招式定义。每次给出可独立调整等级的副本。
static func special(id: String) -> Dictionary:
	var row: Array = LIST[int(id.substr(2)) - 1]
	var profile: Dictionary = FEATURED_PROFILES[id] if id in FEATURED else WAVE2_PROFILES[id]
	return _move(row[4],row[1],3,profile.power,profile.physical)


## 只估算伤害、当次治疗和普通防御以外的专属收益，避免 AI 持续刷新未消耗的效果。
static func setup_value(user: Dictionary, target: Dictionary, bonus: Dictionary) -> int:
	if bonus.get("bind", false) and not target.get("bell_bound", false): return 12
	if bonus.get("seal", "") == "roots" and not target.has("seal"): return 14
	if bonus.get("drowsy", false) and not user.get("drowsy", false): return 14
	if bonus.get("ward", 0) > user.get("ward", 0): return mini(16, bonus.ward)
	match user.id:
		"ex02": return 6 if not user.get("last_fire", false) else 0
		"ex05": return 12 if 0 in user.moves and not user.has("forged") else 0
		"ex12": return 8 if 2 in user.moves and not user.get("buds", 0) else 0
		"ex20": return 8 if 0 in user.moves and not user.has("pulled") and not target.guard else 0
		"ex24": return 12 if (0 in user.moves or 1 in user.moves) and not user.get("ice", 0) else 0
		"ex35": return 8 if 0 in user.moves and user.get("squads", 0) < 3 else 0
		"ex39": return 10 if 1 in user.moves and not user.has("gate") else 0
	return 0


static func sample(i: int) -> Dictionary:
	var row: Array = LIST[i]
	var id := id_for(i)
	var element: String = row[1]
	var profile: Dictionary = FEATURED_PROFILES[id] if id in FEATURED else WAVE2_PROFILES[id]
	var stats: Array = profile.stats.duplicate()
	var moves := [
		_move("撞击","无",0,15,true), _move(STRIKES[element],element,2,25,not profile.physical),
		_move("防御","无",0,0,false), special(id)]
	return {"name":row[0],"id":id,"element":element,"level":5,"hp":stats[0],"max_hp":stats[0],
		"speed":stats[5],"guard":false,"motif":row[4],"actions":0,"casts":0,"hatched":false,"trial_moves":moves,
		"stats":stats}


## 预览只读本场数据。选项、实际伤害与出招反馈共用这份结果。
static func signature(user: Dictionary, target: Dictionary, skill: Dictionary) -> Dictionary:
	var result := skill.duplicate()
	var turn: int = user.actions + 1
	var missing: int = user.max_hp - user.hp
	var last: int = user.get("last", -1)
	var ep: int = target.get("ep", 0)
	match user.motif:
		"炉尾护果":
			if missing == 0:
				result.cue = "合炉"
				result.shield = true
			else:
				result.cue = "暖果"
				result.heal = 18
				result.ward = 10
		"榴鳞连爆":
			var lit: bool = user.get("last_fire", last in [1, 3])
			result.cue = "连爆" if lit else "点火"
			result.ignore_guard = lit
			if lit: result.power += 14
		"沸腹汽柱":
			var heat: int = user.get("heat", 0)
			result.cue = "放汽%d/2" % heat
			result.power += heat * 9
			result.ignore_guard = heat == 2
		"蜕翼龙焰":
			result.cue = "披蜕" if user.casts == 0 else "龙翼"
			if user.casts == 0:
				result.shield = true
			else:
				result.physical = false
				result.power += 10
		"砧牙淬锋":
			result.cue = "淬火"
		"潮弦珠泡":
			result.cue = "珠泡"
		"弹尾越浪":
			result.evade = user.casts == 0
			result.cue = "越浪" if result.evade else "弹尾"
			if not result.evade: result.power += 11
		"双腕礁鼓":
			result.extra = floori(user.get("previous_hit", 0) / 2.0) if last == 3 else 0
			result.cue = "回响+%d" % result.extra if last == 3 else "起拍"
		"沉锚反钩":
			var hooked: bool = target.hp * 2 <= target.max_hp
			result.cue = "收钩" if hooked else "沉锚"
			if hooked: result.fixed = target.hp
		"莲蓬育苗":
			result.cue = "栽苗×2"
		"支根合笼":
			result.cue = "合笼" if user.casts == 0 else "破架"
			if user.casts == 0: result.seal = "roots"
			else: result.pierce = true
		"苍耳伏刺":
			result.extra = 18 if user.get("prick", false) else 0
			result.cue = "爆刺+18" if result.extra else "布刺"
		"合欢垂梦":
			result.cue = "花粉"
			result.heal = 8
			result.drowsy = true
		"三旋针雷":
			result.hits = 3 if turn % 3 == 0 else 1
			result.cue = "针雷×%d" % result.hits
		"疾蹬放电":
			result.extra = 4 * maxi(0, user.speed - target.speed) if last == 0 else 0
			if not user.has("trial_moves"): result.extra = mini(24, result.extra)
			result.cue = "蹬跃+%d" % result.extra if last == 0 else "起跑"
		"雷闩开合":
			var close := last in [-1, 0]
			result.cue = "合螯" if close else "远炮"
			result.physical = close
			result.shield = close
			result.ignore_guard = not close
		"磁舌回卷":
			result.cue = "夺盾" if target.guard else "拉近"
			result.ignore_guard = target.guard
			result.shield = target.guard
		"环瞳冰矢":
			result.cue = "定射" if last == 2 else "弦射"
			if last == 2: result.fixed = 55
		"雪莲破卵":
			var hatched: bool = user.get("hatched", false)
			result.hatch = not hatched and user.hp * 2 <= user.max_hp
			result.cue = "破卵" if result.hatch else ("新绒" if hatched else "藏温")
			if result.hatch:
				result.heal = 48
				result.shield = true
		"合角雪门":
			result.cue = "雪门×2"
			result.ward = 16
			result.layers = 2
		"六棱霜茧":
			result.cue = "缠冰×2"
		"卷绒雪球":
			var rolls: int = user.get("rolls", 0)
			result.cue = "雪球%d/3" % rolls
			result.power += rolls * rolls * 3
		"折竹扇刃":
			result.half_armor = last in [-1, 2]
			result.shield = not result.half_armor
			result.cue = "叶刃" if result.half_armor else "扇障"
		"蒲绒托风":
			result.cue = "撑伞" if turn == 1 else "托风"
			result.heal = user.speed
			result.shield = turn == 1
		"榫羽合锋":
			var joined: bool = user.get("pieces", 0) == 3
			result.cue = "合锋" if joined else "散羽"
			result.physical = joined
			result.ignore_guard = joined
			if joined: result.power += 16
		"回岚归影":
			result.cue = "归影" if user.has("anchor") else "留影"
			if user.has("anchor"): result.heal = user.anchor - user.hp
		"测风掠袭":
			result.shield = target.get("bar", 0) <= 50
			result.extra = 0 if result.shield else 14
			result.cue = "悬停" if result.shield else "俯冲+14"
		"梭鳞石浪":
			result.rock = mini(3, user.get("rock", 0) + 1)
			result.cue = "岩层%d/3" % result.rock
		"山壳坠锤":
			result.cue = "岩檐"
			result.use_defense = true
			result.shield = true
		"棘轮弹甲":
			result.extra = floori(user.get("last_hit", 0) / 2.0)
			result.cue = "棘片+%d" % result.extra
		"音叉伏砂":
			result.cue = "追迹%dEP" % ep
			result.power += (5 - ep) * 5
			result.ignore_guard = ep <= 2
		"沙模列阵":
			result.squads = mini(3, user.get("squads", 0) + 1)
			result.cue = "沙蚁%d/3" % result.squads
		"棱喙聚光":
			result.pierce = target.hp < target.max_hp
			result.cue = "聚光" if result.pierce else "分虹×3"
			if not result.pierce:
				result.power = 12
				result.hits = 3
		"日盘蓄照":
			result.extra = user.get("sunlight", 0)
			result.shield = result.extra == 0
			result.cue = "撑盘" if result.shield else "放光+%d" % result.extra
		"星花滴露":
			result.cue = "星露×3"
			result.heal = 10
		"罗盘隙跃":
			result.cue = "开门"
		"三铃洄歌":
			match user.casts % 3:
				0:
					result.cue = "一铃护身"
					result.shield = true
				1:
					result.cue = "二铃疗愈"
					result.heal = 20
				2:
					result.cue = "三铃齐鸣"
					result.power += 24
		"月剪扑影":
			result.extra = user.get("shadow", 0)
			result.cue = "剪影+%d" % result.extra
		"假眼垂幕":
			result.cue = "夜幕"
			result.seal = "night"
		"幽灯收链":
			result.cue = "收链%dEP" % ep
			result.heal = ep * 6
			result.shield = ep >= 3
		"槌冠四拍":
			var beat := (turn - 1) % 4 + 1
			result.cue = "啄击%d/4" % beat
			result.ignore_guard = beat == 4
			if beat == 4: result.power *= 3
		"环珠离心":
			result.shield = user.hp >= target.hp
			result.ignore_guard = not result.shield
			result.cue = "胸前格挡" if result.shield else "侧甩吸取"
		"逆砂回流":
			result.heal = user.get("last_hit", 0)
			result.cue = "回砂"
		"针吻穿隙":
			result.cue = "穿隙" if target.guard else "探缝"
			if target.guard: result.fixed = roundi(target.max_hp * 0.45)
			else: result.half_armor = true
		"满颊穗压":
			var grain: int = user.get("grain", 0)
			result.cue = "麦粒%d/3" % grain
			result.power += grain * 8
			result.heal = grain * 6
		"灯果双拳":
			var light: bool = user.casts % 2 == 0
			result.cue = "轻拳" if light else "重拳"
			result.shield = light
			if not light: result.power *= 2
		"枫喙钩斩":
			var leaves := mini(5, turn)
			result.cue = "红羽%d/5" % leaves
			result.power += leaves * 4
			result.pierce = leaves == 5
		"蹼掌惊雷":
			var charged: bool = user.get("charged", false)
			result.cue = "放雷" if charged else "拍水"
			if charged: result.power += 24
		"钟链幽牢":
			result.cue = "锁敌"
			result.bind = true
		"绯花回锋":
			result.pierce = true
			result.heal = ceili(missing * 0.5)
			result.cue = "回复%d" % result.heal if user.has("trial_moves") else "回锋"
	return result


## 专属招式给其他三个槽位留下的效果。只修改本次预览的副本。
static func follow_up(user: Dictionary, index: int, skill: Dictionary) -> Dictionary:
	var result := skill.duplicate()
	match user.id:
		"ex05":
			if index == 0 and user.get("forged", false):
				result.merge({"cue":"淬火", "element":"火", "power":32, "pierce":true}, true)
		"ex12":
			if index == 2 and user.get("buds", 0) > 0:
				result.cue = "浇灌"
				result.heal = 16
		"ex20":
			if index == 0 and user.get("pulled", false):
				result.cue = "拉近+14"
				result.extra = 14
		"ex24":
			if index in [0, 1] and user.get("ice", 0) > 0:
				result.cue = "碎冰+12"
				result.extra = 12
		"ex35":
			if index == 0 and user.get("squads", 0) > 0:
				result.extra = user.squads * 9
				result.cue = "沙蚁+%d" % result.extra
		"ex38":
			if user.get("dew", 0) > 0:
				result.cue = "滴露"
				result.heal = 10
		"ex39":
			if index == 1 and user.get("gate", false):
				result.merge({"cue":"穿门", "cost":0, "pierce":true}, true)
	return result


## 回复与护泡按实际扣血量、缺损生命计算，避免溢出量出现在预估里。
static func finish_preview(user: Dictionary, move: Dictionary, skill: Dictionary) -> void:
	if not skill.has("cue"): return
	var missing: int = user.max_hp - user.hp
	if user.id == "ex06":
		var pearl := roundi(move.damage * 0.5)
		skill.heal = pearl
		skill.ward = maxi(0, pearl - missing)
		skill.cue = "护泡%d" % skill.ward
	elif user.id == "ex47" and not skill.shield:
		skill.heal = roundi(move.damage / 3.0)
	skill.heal = clampi(skill.get("heal", 0), 0, missing)
	var damage_text := "防御" if skill.kind == "guard" else "预计伤害%d" % move.damage
	if skill.get("hits", 1) > 1: damage_text = "合计伤害%d" % move.damage
	move.description = "%s · %s" % [skill.cue, damage_text]
	if skill.heal > 0: move.description += " 回%d" % skill.heal


static func incoming(user: Dictionary, amount: int) -> int:
	if user.get("evade", false): return 0
	if user.get("drowsy", false): return maxi(1, roundi(amount * 0.25))
	return maxi(0, amount - user.get("ward", 0) - 5 * user.get("rock", 0))


## 格挡、回溯和反击只在攻击真正命中时更新。敌方防御不消耗这些状态。
static func after_hit(user: Dictionary, event: Dictionary) -> void:
	match user.id:
		"ex01", "ex06", "ex23":
			if user.get("layers", 0) > 0:
				user.layers -= 1
				if user.layers == 0: user.ward = 0
				event.text += "  护层余%d" % user.layers
		"ex07":
			if user.erase("evade"): event.text = "%s跃过%s，未受伤害。" % [user.name, event.name]
		"ex14":
			if user.erase("trap"):
				user.prick = true
				event.text += "  苍耳挂刺"
		"ex15":
			if user.erase("drowsy"): event.text += "  花粉减伤"
		"ex31":
			if user.get("rock", 0) > 0: event.text += "  岩层减伤"
		"ex33", "ex48":
			user.last_hit = event.damage
		"ex37":
			if user.erase("disk"):
				user.sunlight = event.damage
				event.text += "  花盘储光%d" % event.damage


static func _settle_wave2(user: Dictionary, index: int, event: Dictionary, bonus: Dictionary) -> void:
	var cast := index == 3
	user.last = index
	if cast: user.casts += 1
	if bonus.has("cue") and user.has("trial_moves"):
		var outcome := "防御" if event.kind == "guard" else "造成%d点伤害" % event.damage
		if event.ko: outcome += "，击倒对手"
		event.text = "%s · %s，%s。" % [event.name, bonus.cue, outcome]
	if bonus.get("shield", false):
		user.guard = true
		event.text += "  获得防御"
	if bonus.get("heal", 0) > 0:
		user.hp += bonus.heal
		event.text += "  回复%d HP" % bonus.heal
	if bonus.has("ward"):
		user.ward = bonus.ward
		user.layers = bonus.get("layers", 1) if user.ward > 0 else 0
		if user.id == "ex01": event.text += "  护果减伤10"
	match user.id:
		"ex02":
			user.last_fire = event.kind == "attack" and event.element == "火"
		"ex03":
			user.heat = 0 if cast else mini(2, user.get("heat", 0) + 1)
			if not cast: event.text += "  气压%d/2" % user.heat
		"ex05":
			if cast: user.forged = true
			elif index == 0: user.erase("forged")
		"ex07":
			if bonus.get("evade", false): user.evade = true
		"ex08":
			user.previous_hit = event.damage
		"ex12":
			if cast: user.buds = 2
			elif index == 2 and user.get("buds", 0) > 0: user.buds -= 1
		"ex14":
			if cast:
				user.prick = false
				user.trap = true
		"ex15":
			if cast: user.drowsy = true
		"ex20":
			if cast and not bonus.shield: user.pulled = true
			elif index == 0: user.erase("pulled")
		"ex22":
			if bonus.get("hatch", false): user.hatched = true
		"ex24":
			if cast: user.ice = 2
			elif index in [0, 1] and user.get("ice", 0) > 0: user.ice -= 1
		"ex25":
			var previous: int = user.get("rolls", 0)
			user.rolls = 0 if index == 2 else mini(3, previous + 1)
			if index == 2: event.text += "  雪球清零"
			elif user.rolls != previous: event.text += "  滚至%d/3" % user.rolls
		"ex28":
			if index in [0, 1]:
				user.pieces = user.get("pieces", 0) | (1 << index)
				event.text += "  瓷翼合锋" if user.pieces == 3 else "  拾得瓷羽"
		"ex29":
			if cast and not user.erase("anchor"): user.anchor = user.hp
		"ex31":
			if cast: user.rock = bonus.rock
		"ex33", "ex48":
			if cast: user.erase("last_hit")
		"ex35":
			if cast: user.squads = bonus.squads
			elif index == 0 and user.get("squads", 0) > 0: user.squads -= 1
		"ex37":
			if cast:
				if bonus.shield: user.disk = true
				else: user.erase("sunlight")
		"ex38":
			user.dew = 2 if cast else maxi(0, user.get("dew", 0) - 1)
		"ex39":
			if cast: user.gate = true
			elif index == 1: user.erase("gate")
		"ex41":
			if index in [0, 1]: user.shadow = event.damage
			elif cast: user.erase("shadow")
		"ex50":
			user.grain = 0 if cast else mini(3, user.get("grain", 0) + 1)
			if not cast: event.text += "  麦粒%d/3" % user.grain


static func after_action(user: Dictionary, index: int, event: Dictionary, bonus: Dictionary) -> void:
	user.actions += 1
	if user.id in WAVE2:
		_settle_wave2(user, index, event, bonus)
		return
	if user.motif == "蹼掌惊雷":
		if index == 2:
			user.charged = true
			event.text += "  鼓囊蓄雷"
		elif index == 3:
			user.charged = false
	if index != 3: return
	user.casts += 1
	if user.has("trial_moves") and bonus.has("cue") and not bonus.has("heal") and not event.ko:
		event.text = "%s · %s，造成 %d 点伤害。" % [event.name, bonus.cue, event.damage]
	if bonus.get("hatch",false): user.hatched = true
	if bonus.get("shield",false):
		user.guard = true
		event.text += "  获得防御"
	var recovery: int = bonus.get("heal",0) + roundi(event.damage*bonus.get("drain",0.0))
	var healed := mini(user.max_hp-user.hp,recovery)
	user.hp += healed
	if healed: event.text += "  回复 %d HP" % healed
