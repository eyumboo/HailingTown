extends RefCounted
## 只生成当前等级可用的四招和两件备选装备。技能索引与 Growth.skills 一致。

const Growth := preload("../battle/growth.gd")
const Gear := preload("../core/gear.gd")
const Ultimate := preload("../battle/ultimate.gd")

# 这些专属技会读取上次动作或强化另一招，推荐组合必须保留相应的招式。
const WITH_TACKLE := ["ex05","ex17","ex19","ex20","ex24","ex28","ex35","ex41"]
const WITH_GUARD := ["ex12","ex18","ex21","ex26","bay05","bay10","sky09","sky11","bud08","sun05","sun08"]
const COMBO_GEAR := {
	"sun01":"pact",
	"sun02":"ballast",
	"sun03":"sigil",
	"sun04":"feather",
	"sun05":"flask",
	"sun06":"watch",
	"sun07":"pact",
	"sun08":"flask",
	"sun09":"feather",
	"sun10":"pact",
	"sun11":"sigil",
	"sun12":"pact",
	"sun13":"quill",
	"sun14":"pact",
	"sun15":"ballast",
	"sun16":"prism",
	"sun17":"feather",
	"sun18":"sigil",
	"sun19":"feather",
	"sun20":"sigil",
	"bud01":"feather", "bud02":"watch", "bud03":"pact", "bud04":"feather",
	"bud05":"sigil", "bud06":"pact", "bud07":"prism", "bud08":"flask",
	"bud09":"feather", "bud10":"quill", "bud11":"sigil", "bud12":"watch",
	"crag":"ballast", "ex32":"ballast", "ex08":"prism", "ex25":"prism",
	"ex12":"flask", "ex21":"flask", "ex22":"watch", "ex29":"watch",
	"ex05":"glove", "ex20":"glove", "ex24":"glove", "ex35":"glove",
	"ex16":"sigil", "ex28":"sigil", "ex46":"sigil", "ex36":"kite",
	"ex41":"quill", "ex45":"quill", "ex49":"quill", "ex03":"pact",
}
# 四招的操作提示与终极技时机分开。等级不足时只推荐当下能用的组合。
const TIMING := {
	"sun01":"攒满两层怒气再用日轮焚脊，威力额外提高28。",
	"sun02":"现有护盾较薄时放弦月回壁，双击后补到40点。",
	"sun03":"敌人将出招时用千苇同泣。首领只会被震退。",
	"sun04":"无迹长奔能在第四击后抢回两成行动条。",
	"sun05":"崩丘撼阵同时推迟敌方出手、护住自己。",
	"sun06":"受伤且后备也缺能时，绿洲倒灌可回复全队 EP。",
	"sun07":"全队受伤时开千叶浮城，出战者另获50点护盾。",
	"sun08":"敌人正在防御时引爆两层冰酿，可穿过防御。",
	"sun09":"留两羽给万翎归巢，三击会变成五击。",
	"sun10":"满珠时用雷巢过载，威力再增30。",
	"sun11":"看到对手防御时，用连山烽火连续破防。",
	"sun12":"普攻命中后立刻用交辉长虹，两束光一起增强。",
	"sun13":"把夜幕落爪留到目标半血后，再追28点伤害。",
	"sun14":"三彩定局随 EP 变招，缺能补能，中档护身，满能强攻。",
	"sun15":"沉港起锚拉开行动差，列传觉醒后自身抢速更快。",
	"sun16":"蓄剪后用长夜裁灯，既破防又提高24威力。",
	"sun17":"星枕长梦前推自身、后推敌人，适合争取连动。",
	"sun18":"五星合轨连击五次，随后专属从穿甲重新起转。",
	"sun19":"逆砂留身让行动条前进三成，列传觉醒后还能汲取。",
	"sun20":"趁破绽还在用琥珀合围，额外提高28威力。",
	"bud01":"负伤后用「昨日金羽」，回补失血并抢回三成行动条。",
	"bud02":"受伤后用「万莓归袋」，三击后回复最大生命的15%。",
	"bud03":"满 EP 时放「鳃海诞日」，星核额外获得25威力。",
	"bud04":"敌人刚行动且未防御，用「一隙千里」抢攻。",
	"bud05":"敌方快满条时用「倒悬雾海」，拉开双方行动差。",
	"bud06":"存到4 EP 再用「沸点齐鸣」，重炮能穿过防御。",
	"bud07":"趁破绽还在用「电痕逐浪」，双突变三突。",
	"bud08":"全队负伤时开「一息浮城」，再用低费合抱续守。",
	"bud09":"剩余 EP 不超过3时放「镜潮双月」，收满2点回能。",
	"bud10":"等目标剩余生命不超过一半，用「千旋坠果」追伤。",
	"bud11":"敌方快出手时开「万瞳凝冬」，最多震退六成条。",
	"bud12":"先让敌人露出破绽，再用「群影归林」增强汲取。",
	"sky01":"火膜三连击，每剩余1点EP，每段威力+1。",
	"sky02":"两次弹射，第二跳也无视防御。",
	"sky03":"命中后回复伤害的45%。",
	"sky04":"自身半血以下获得防御，否则威力+9。",
	"sky05":"满血时攻击后获得防御。",
	"sky06":"快于对手时威力+15。",
	"sky07":"穿透一半护甲，满EP时威力+12。",
	"sky08":"印记连击两次，EP至少4点时每击+5。",
	"sky09":"以物防进攻，防御时威力+12。",
	"sky10":"对方行动条过半时减至1 EP。",
	"sky11":"两段攻击，防御时每段威力+6。",
	"sky12":"对手低于半血时威力+17。",
	"sky13":"伤害的55%化为自身生命。",
	"sky14":"敌方行动条过半时获得防御。",
	"sky15":"每次进化使威力额外增加7。",
	"sky16":"释放后进入防御。",
	"sky17":"两段吸取，回复总伤害的40%。",
	"sky18":"对手速度更快或行动条过半时威力+18。",
	"sky19":"半血以下时威力+20并获得防御。",
	"sky20":"获得防御并回复伤害的30%。",
	"bay01":"对手露出破绽后，让三枚火果连续命中。",
	"bay02":"缺少四分之一生命时，水炮的治疗最划算。",
	"bay03":"等伙伴同时缺血和能量时再唤醒花海。",
	"bay04":"留足五点能量，让雷柱穿透整个战场。",
	"bay05":"重击前张开岩壁，让护盾替你接招。",
	"bay06":"队伍缺能量时俯冲，利用抢回的行动再进攻。",
	"bay07":"等破绽出现再钻冰，防御也挡不住长牙。",
	"bay08":"伙伴刚消耗大招能量时，用和声补足全队。",
	"bay09":"生命损失越多，伏潮能补回的生命越多。",
	"bay10":"预判对手即将出重招，转动长刺准备闪避。",
	"ember":"留意施放后的生命，必要时先压低对手的攻击。",
	"tide":"队友受伤又有负面状态时，一次治愈并净化。",
	"reed":"趁对手行动条偏低时连击，争取再动一次。",
	"crag":"优先培养物防，重击后用护盾接招。",
	"lamp":"先攒满 EP 再施放，接着仍能用灯壳聚焰。",
	"oat":"队友受伤且将遭重击时，一并回血和减伤。",
	"ray":"EP 见底时回能并加速，为下一招做准备。",
	"spark":"优先提高速度，超过目标就能追加伤害。",
	"ex01":"自己将受击且队友缺血时，兼顾护盾与治疗。",
	"ex02":"赶在对手连续进攻前，让它的后两击变弱。",
	"ex03":"先攒两层汽压，别让普通专属技提前用掉。",
	"ex04":"受伤又有负面状态时施放，攻击取较强一项。",
	"ex05":"命中后先用淬火撞击，再用高耗攻击接蓄势。",
	"ex06":"挑能被水系克制的对手，更容易回满生命并留下护盾。",
	"ex07":"赶在对手重击前施放，闪避生效前先别换人。",
	"ex08":"紧接一次高伤攻击，让第二次伤害带上回声。",
	"ex09":"目标降到半血时，终极技的基础威力会提高。",
	"ex10":"对手举盾时再打，三拳都能吃到威力加成。",
	"ex11":"面对物防高、又摆出防御姿态的对手时施放。",
	"ex12":"在持久战前段施放，让后续的持续治疗生效。",
	"ex13":"先限制对手行动，再趁它防御时用专属技。",
	"ex14":"在对手出手前布刺，挨打后接专属技反击。",
	"ex15":"受伤时抢在敌方重击前施放，同时减伤回血。",
	"ex16":"等对方行动条达到一半，就能多打一下。",
	"ex17":"攒满 EP 再出招，能让自己更早得到下一次行动。",
	"ex18":"防御蓄雷或电泡蓄势后施放，震退幅度更大。",
	"ex19":"面对双防差距大的目标，会自动瞄准较弱一侧。",
	"ex20":"等敌方行动条较高时夺取进度，争取抢先再动。",
	"ex21":"在自己的防御姿态被打掉前射出星矢。",
	"ex22":"多位伙伴降至半血时一起治疗，别等他们倒下。",
	"ex23":"赶在对手连续出招前开雪门，换队友也能减伤。",
	"ex24":"敌方即将行动时震退，借护盾接下反击。",
	"ex25":"用攻击滚满三层雪球后连撞，中间别用防御。",
	"ex26":"目标物防高时，用五段风刃穿透部分护甲。",
	"ex27":"护盾耗尽、敌方行动条偏高时补盾并加速。",
	"ex28":"先用撞击和风旋收集碎瓷，再出双击。",
	"ex29":"生命偏低时借两次攻击补回一部分损失。",
	"ex30":"敌方越接近行动，俯冲的威力越高。",
	"ex31":"击穿防御后，留足 EP 衔接两次高伤攻击。",
	"ex32":"物防可提高伤害，趁敌方行动条较高时砸落。",
	"ex33":"受重伤后趁还能出手，利用已损生命反击。",
	"ex34":"对手刚用完高耗招式时出手，让追击更强。",
	"ex35":"后备伙伴都还站得住时，就能打出更强的围攻。",
	"ex36":"命中后再放本系特攻，利用凝神加成。",
	"ex37":"先用日盘蓄照承伤，保留储光给终极技。",
	"ex38":"队友攒足 EP 后再强化，让强攻享受增幅。",
	"ex39":"低 EP 时发动，同时补回能量和行动进度。",
	"ex40":"多位伙伴都消耗过 EP 时再施放，顺便回能。",
	"ex41":"撞击或暮刃留下剪影后施放，追加第三击。",
	"ex42":"在对手可能防御时封招，跟上一次强攻。",
	"ex43":"生命和 EP 都偏低时吸血回能。",
	"ex44":"敌方快要充满能量时施放，争取两次行动。",
	"ex45":"用破绽放大连击伤害，也能吸回更多生命。",
	"ex46":"先将目标打到半血以下，再用最后一击追伤。",
	"ex47":"有防御时适合强攻，缺防御时可为下次受击做准备。",
	"ex48":"伙伴失血越多回复越多，不能救回倒下的伙伴。",
	"ex49":"先用本系攻击留下破绽，再出终极技追伤。",
	"ex50":"等多位伙伴的 EP 偏低时一起补给。",
}
const TACTICS := {
	"sun01":"拱火后再打一次普通招，积满两层怒气再撕咬。",
	"sun02":"先合壳减伤，月盾往返补盾，挡住下一次冲击。",
	"sun03":"先用挂露制造破绽，敌条过半再用黏丝缠足。",
	"sun04":"点蹄抢先，速度超过对手时连蹄每击更重。",
	"sun05":"沉肩能减伤。若防御姿态还在，突顶威力更高。",
	"sun06":"分泉清除负面状态，半血时汲泉回流更有效。",
	"sun07":"展叶凝神，留4 EP 让莲障合拢防御。",
	"sun08":"防御酿出冰沫，最多积两层再开封。",
	"sun09":"普通攻击命中两次后，月翎倒卷可连打四击。",
	"sun10":"攻击命中两次存满电珠，再用落地鸣珠引爆。",
	"sun11":"埋捻蓄势，再引爆三颗葫芦，压低对手火力。",
	"sun12":"先用交光命中，再用双束让两翼一起出招。",
	"sun13":"寻踪留下破绽，敌人只剩半血时用低费扑袭。",
	"sun14":"留3 EP 防御，4 EP 震退，5 EP 强攻。",
	"sun15":"试锚减伤，等敌条涨高再抛锚拖慢对手。",
	"sun16":"先剪一次蓄力，第二次合剪穿透一半物防。",
	"sun17":"吹梦抢先，敌条达到四分之三再让梦泡破开。",
	"sun18":"留意状态栏，五曜按穿甲、双击、汲取、防御、追风轮转。",
	"sun19":"留痕后用折影回步追风，列传觉醒后还可回血。",
	"sun20":"先砌鳞护身，再用环城破阵穿过防御留下破绽。",
	"bud01":"先拨晷抢速，受伤后用晷影回步收回生命。",
	"bud02":"弹膝警戒后迎击，半血时用莓丝连蹦回血。",
	"bud03":"聚尘凝神，再用气浪攒 EP，满能引爆鳃星。",
	"bud04":"听隙震退对手，行动条压到一半就用独行猎隙。",
	"bud05":"散雾削弱攻击，敌条过半再翻投，把它推回雾里。",
	"bud06":"先试火蓄势，攒够4 EP 再用双膛换火破防。",
	"bud07":"先烙电打出破绽，敌条过半再用循电突袭穿甲。",
	"bud08":"先防御，护体还在时用帆须合抱，只耗1 EP。",
	"bud09":"映潮凝神后用回潮引珠，双击抢回行动条。",
	"bud10":"先盘根减伤，用锯冠三旋的三次实伤回补生命。",
	"bud11":"迎霜凝视能推迟敌方行动，敌条较低时改为穿透。",
	"bud12":"探影找出破绽，半血时用夜绒归巢吸取生命。",
	"sky01":"以灼伤配合「三叠流火」，满能时用「烛天连星」。",
	"sky02":"以震退配合「弹瓜跳雷」，满能时用「满庭焰果」。",
	"sky03":"以净潮配合「分泉鞭」，满能时用「瀑环共鸣」。",
	"sky04":"以凝神配合「云上三染」，满能时用「天河洇染」。",
	"sky05":"以护盾配合「兰衣迷阵」，满能时用「千蕊幻境」。",
	"sky06":"以破绽配合「林隙跃杀」，满能时用「穿林逐猎」。",
	"sky07":"以破绽配合「角钻轰拳」，满能时用「破空贯雷」。",
	"sky08":"以蓄势配合「复写雷环」，满能时用「万印天穹」。",
	"sky09":"以坚甲配合「奔岳震踏」，满能时用「山脊横推」。",
	"sky10":"以震退配合「封晶锁钳」，满能时用「地晶牢笼」。",
	"sky11":"以追风配合「双影风轮」，满能时用「落英千旋」。",
	"sky12":"以追风配合「钩藤回旋」，满能时用「飞藤回援」。",
	"sky13":"以坚甲配合「寒牙虹吸」，满能时用「冻土归脉」。",
	"sky14":"以凝神配合「镜隙跳跃」，满能时用「雪镜换界」。",
	"sky15":"以蓄势配合「升阳翎剑」，满能时用「曜日羽幕」。",
	"sky16":"以护盾配合「连星共振」，满能时用「星辉回廊」。",
	"sky17":"以震退配合「摄魄根须」，满能时用「夜幕万籁」。",
	"sky18":"以警戒配合「截影伏击」，满能时用「暮色追袭」。",
	"sky19":"以警戒配合「涨帆重击」，满能时用「怒潮迸发」。",
	"sky20":"以净潮配合「抱团云絮」，满能时用「暖巢相拥」。",
	"bay01":"用点炭引燃对手，再把火果连弹三次。",
	"bay02":"先鼓腮护身，损血后蓄泉反涌能同时吸血。",
	"bay03":"半血以下用藤床生棘，边攻击边防住下一击。",
	"bay04":"用引雷蓄势，回到五点能量再打贯塔电矢。",
	"bay05":"先防御再翻甲，物防也是进攻的底气。",
	"bay06":"等对手行动过半，回帆驰援能边打边挡。",
	"bay07":"先用凝霜制造破绽，再用叠霜钻连击穿防。",
	"bay08":"满血抢先放三阶和弦，受伤后要留足能量。",
	"bay09":"先用潜刺打开破绽，半血以下夜袭能回血。",
	"bay10":"先防御再旋针格反，能把格挡变成重击。",
	"ember":"火花弹先降敌方伤害，半血后用炭鳞暴冲收尾。",
	"tide":"水流击清掉灼伤和破绽，再用贝心回潮补血。",
	"reed":"用回风哨推迟对手行动，留足 EP 打三连。",
	"crag":"碎石钳先叠坚甲，物防也能提高白礁重压的伤害。",
	"lamp":"蓄满 5 EP 再用灯壳聚焰，别提前耗掉能量。",
	"oat":"穗叶扫先加护盾，再用穗浪护身挡下一击。",
	"ray":"等对手行动条过半再出浪纱掠影，能省 EP。",
	"spark":"先用跳电震退，再靠速度差打出额外伤害。",
	"ex01":"满血时留着护果，受伤后再用能兼顾回血和减伤。",
	"ex02":"先用榴火弹点燃邻鳞，紧接专属技穿过防御。",
	"ex03":"先用两次其他招式蓄压，再用沸腹汽柱破防。",
	"ex04":"首次用专属技抵御重击，之后改打特攻。",
	"ex05":"淬锋后接撞击，免费打出破防的火系攻击。",
	"ex06":"血量充足时用潮弦珠泡，把溢出治疗留作护泡。",
	"ex07":"把首次弹尾越浪留给对手即将出重招的时机。",
	"ex08":"先留好两次出招的 EP，再连用双腕礁鼓。",
	"ex09":"先靠普通攻击把对手压到半血，再出沉锚反钩。",
	"ex10":"轻拳先扛伤，留够下次重拳的 EP。",
	"ex11":"先用其他招式积攒红羽，五羽齐再劈开防御。",
	"ex12":"莲蓬育苗后防御两次，再补苗，避免提早覆盖。",
	"ex13":"先用根笼迫使对手防御，下一次合笼便能破防。",
	"ex14":"埋好苍耳后等对手出招，受击后再用伏刺引爆。",
	"ex15":"对手准备重击时用合欢垂梦，顺便补回生命。",
	"ex16":"数自己的行动次数，每逢第三次留够 EP 放电。",
	"ex17":"速度领先时先撞击，再用疾蹬放电追加伤害。",
	"ex18":"防御可蓄雷，电泡可蓄势，接蹼掌惊雷。",
	"ex19":"撞击后接雷闩开合能防御，接其他攻击则能破防。",
	"ex20":"用磁舌回卷夺防，没夺到就接一次免费撞击。",
	"ex21":"紧接防御射出环瞳冰矢，可绕过对手防御。",
	"ex22":"半血前优先攻击，半血后再用一次雪莲破卵。",
	"ex23":"合角雪门挡满两次攻击后再重开，省下 EP。",
	"ex24":"先结霜茧，接冰棱打破绽，再用撞击省 EP。",
	"ex25":"连续攻击滚大雪球，缺 EP 时也能用撞击续上。",
	"ex26":"接防御时收扇破甲，接攻击时开扇挡下一击。",
	"ex27":"开局可先撑伞，速度越快，后续回复越多。",
	"ex28":"先用过撞击和风旋，再用榫羽合锋打穿防御。",
	"ex29":"生命充足时留影，等吃到重击再回到原血量。",
	"ex30":"对手行动条没过半时能防守，过半后适合追击。",
	"ex31":"开场先叠页岩，叠满三层后把 EP 留给输出。",
	"ex32":"物防也能提高坠锤伤害，砸下后还能挡一击。",
	"ex33":"挨到重击就用棘轮弹甲，避免下次轻伤覆盖。",
	"ex34":"等对手用掉 EP，剩下不超过两点时打出伏砂。",
	"ex35":"先列阵增兵，再用免费撞击让沙蚁一同追击。",
	"ex36":"面对满血对手先用棱喙聚光，能打出三段伤害。",
	"ex37":"先撑盘挡住重击，等花盘储光后再放出。",
	"ex38":"需要续航时先滴露，等三次回复结束再补。",
	"ex39":"先用罗盘隙跃开门，再用免费流明打穿防御。",
	"ex40":"记住防御、回血、强攻的顺序，第三铃留给输出。",
	"ex41":"暮刃先打破绽，紧接月剪扑影追加上一击伤害。",
	"ex42":"先用夜幕封住防御，再把 EP 用在进攻上。",
	"ex43":"趁对手还有至少 3 EP 时收链，兼顾回血和防御。",
	"ex44":"先震退对手，等它准备出重招时再用钟链幽牢。",
	"ex45":"先让对手露出破绽，受伤后再用绯花回锋补血。",
	"ex46":"前三次行动省下 EP，第四次行动打出三倍威力。",
	"ex47":"生命领先时离心能防御，落后时反击能吸血。",
	"ex48":"重伤后立刻用逆砂回流，别让轻伤覆盖记录。",
	"ex49":"遇到正在防御的对手，优先用针吻穿隙。",
	"ex50":"先用其他招式攒满三把粮，再用满颊穗压回血。",
}


static func _gear(u:Dictionary,physical:bool,mixed:bool,bulky:bool,signature:bool) -> Array:
	var attack := "ring" if mixed else ("fang" if physical else "lens")
	var items:=[attack,"scale"]
	if bulky: items.reverse()
	if u.id in ["ex17","ex27","spark","ex30"]: items=["feather",attack]
	if signature and COMBO_GEAR.has(u.id): items=[COMBO_GEAR[u.id],attack]
	# 使用者和队友共用能量。只有确有对应技能且达到门槛才给出觉醒配套方案。
	if u.level>=Ultimate.LEVEL:
		var move:=Ultimate.info(u.id)
		if move.get("kind")=="support":
			items=["dynamo",items[0]]
		elif move.get("adapt",false) or u.id=="ex19":
			items=["ring","dynamo"]
		match u.id:
			"ember": items=["watch","fang"]
			"tide": items=["dynamo","lens"]
			"lamp","ex17": items=["pact",attack if u.id=="lamp" else "feather"]
			"ex06","ex43": items=["fury","lens"]
			"ex09","ex46": items=["quill","fang"]
			"ex18": items=["pact","dynamo"]
			"ex31","ex40": items=["dynamo","lens"]
			"ex33": items=["watch","fang"]
			"ex44": items=["dynamo","ballast"]
			"ex45": items=["fury","quill"]
			"ex47": items=["flask","fang"]
	var gear:=[]
	for id in items:
		var item:Dictionary=Gear.DATA[id]
		gear.append({"id":id,"name":item.name,"desc":item.desc,"price":item.price,"source":item.source})
	return gear


static func plan(u: Dictionary) -> Dictionary:
	var skills := Growth.skills(u)
	var weights: Array = Growth.ROLES[u.id]
	var mixed: bool = weights[2] > 0 and weights[4] > 0
	var physical: bool = weights[2] >= weights[4]
	var bulky: bool = weights[3]+weights[5] >= 20
	var signature: bool = skills[Growth.SIGNATURE_INDEX].level <= u.level
	var free := 0
	if not physical and skills[4].level <= u.level and not (signature and u.id in WITH_TACKLE):
		free = 4
	var support := 2
	if skills[5].level <= u.level and skills[5].element not in ["无",u.element]:
		if (physical or mixed) and not bulky and u.id not in WITH_GUARD: support = 5
	if signature and u.id not in WITH_GUARD:
		# 回复、叠甲一类专属输出有限，保留同系的稳定伤害来源。
		if u.id in ["ex01","ex22","ex27","ex31","ex38","ex43","ex48"]: support=6
		if u.id in ["ex09","ex11","ex25","ex30","ex41","ex49"] and u.level>=skills[7].level: support=7
	if u.id=="ex47" and u.level>=Ultimate.LEVEL: support=2
	# 进攻位可把高消耗输出升级为本系高阶招。保住战术起手、专属联动和防守型的防御。
	if u.level >= Growth.ADVANCED_LEVEL and u.id not in WITH_GUARD and u.id != "ex47" and (not bulky or support == 6):
		support = Growth.ADVANCED_INDEX
	var moves: Array[int] = [free,1,support,Growth.SIGNATURE_INDEX if signature else 3]
	var reasons := [
		"0 EP 的%s攻击，省下 EP 留给后招。" % ("物理" if skills[free].physical else "特殊"),
		skills[1].description,
		"减轻下一次受击，给自己留出回能时间。",
		"本系重击，EP 充足时收尾。",
	]
	if signature and u.id in WITH_TACKLE: reasons[0] = "留好撞击，与专属招式配合。"
	if support == 5: reasons[2] = "用%s系攻击补充本系以外的选择。" % skills[support].element
	if support == 6: reasons[2] = "用本系特攻补充稳定输出。"
	if support == 7: reasons[2] = "高威力本系物攻，留足 EP 再出手。"
	if support == Growth.ADVANCED_INDEX: reasons[2] = "本系高阶，按较高的%s出招。" % ("物攻" if skills[support].physical else "特攻")
	if signature and u.id=="ex18": reasons[2]="防御蓄雷，让下一次专属技威力提高。"
	if signature and u.id=="ex12": reasons[2]="种下幼苗后，用防御一边减伤一边回血。"
	if signature and u.id=="ex21": reasons[2]="先防御，再用专属技打出固定伤害。"
	if signature and u.id in ["sky09","sky11"]: reasons[2]="防御后若仍有护体效果，专属技威力更高。"
	if signature and u.id=="bud08": reasons[2]="护体还在时用帆须合抱，可少花2 EP。"
	if signature and u.id=="sun05": reasons[2]="防御还在时，肩岩突顶威力提高12。"
	if signature and u.id=="sun08": reasons[2]="每次防御多酿一层冰沫，最多两层。"
	if u.id=="ex47" and u.level>=Ultimate.LEVEL: reasons[2]="维持防御，强化双环星轨的两击。"
	if signature: reasons[3] = skills[Growth.SIGNATURE_INDEX].description
	var focus:String=TACTICS.get(u.id,"") if signature else ""
	var timing:String=TIMING.get(u.id,"") if u.level>=Ultimate.LEVEL else ""
	if signature and focus.is_empty():
		var special: Dictionary = skills[Growth.SIGNATURE_INDEX]
		focus = "%s · %s" % [special.name,special.info]
	if u.level >= Ultimate.LEVEL and timing.is_empty(): timing = Ultimate.info(u.id).get("desc","")
	return {"moves":moves,"reasons":reasons,"gear":_gear(u,physical,mixed,bulky,signature),"focus":focus,"timing":timing}
