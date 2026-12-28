extends RefCounted
## 每方共用一条觉醒槽。按家族 ID 查询，不修改主动配招或原个体。
const LEVEL := 15
const MAX_CHARGE := 100
const DURATION := 2.6
const Tactics = preload("tactics.gd")
const Battle = preload("battle.gd")
const DATA := {
	"ember":{"name":"熔炉暴走","element":"火","role":"舍身爆发","kind":"attack",
		"desc":"消耗最大生命的20%，至少留1点，发动强力物攻。","power":115,"physical":true},
	"tide":{"name":"潮汐回响","element":"水","role":"全队净化","kind":"support",
		"desc":"所有存活队友回复各自35%生命，清除负面状态。","power":0,"physical":false},
	"ex18":{"name":"万雷震鼓","element":"雷","role":"震退控制","kind":"attack",
		"desc":"重击震退40%行动条，已蓄势时消耗蓄势，震退提高至55%。","power":85,"physical":true},
	"ex44":{"name":"深海寂静","element":"暗","role":"能量封锁","kind":"attack",
		"desc":"命中削去2 EP，封锁敌方觉醒积累2次行动。首领改为附加破绽。","power":78,"physical":false},
	"ex45":{"name":"血色花海","element":"暗","role":"连斩吸血","kind":"attack",
		"desc":"高速穿斩三次，按实际伤害的40%回复自身生命。","power":27,"physical":true,"hits":3},
	"ex12":{"name":"万物复苏","element":"木","role":"持续治疗","kind":"support",
		"desc":"浇灌苗圃，全队存活者立即回10%生命，己方后3动结束各再回8%，行动条前进25%。","power":0,"physical":false,"team_heal":10,"regen":3,"advance":25},
	"ex23":{"name":"极寒壁垒","element":"冰","role":"全队减伤","kind":"support",
		"desc":"合拢雪门，己方后4次受击减伤40%，换人保留，行动条前进65%。","power":0,"physical":false,"wall":4,"wall_rate":40,"advance":65},
	"ex26":{"name":"千叶断空","element":"风","role":"破甲连斩","kind":"attack",
		"desc":"叶刃斩出五道风刃，忽略一半物防。","power":14,"physical":true,"hits":5,"half_armor":true},
	"ex31":{"name":"山海倾覆","element":"土","role":"岩浪破甲","kind":"attack",
		"desc":"石浪击穿防御姿态，命中后留下破绽，接下来2次受击增伤15%。","power":77,"physical":false,"ignore_guard":true,"tactic":"破绽"},
	"ex38":{"name":"星河降临","element":"光","role":"全队增幅","kind":"support",
		"desc":"洒下星露，己方后4次攻击增伤35%，存活者各回10%生命，自身补35点盾。","power":0,"physical":false,"team_heal":10,"stars":4,"star_rate":35,"ward_value":35},
	"ex50":{"name":"丰收盛宴","element":"无","role":"全队回能","kind":"support",
		"desc":"分出粮仓里的穗粒，存活队友各回3 EP，自身防御并前进70%行动条。","power":0,"physical":false,"team_ep":3,"advance":70,"brace":true},
	"reed":{"name":"九霄长笙","element":"风","role":"音浪连击","kind":"attack",
		"desc":"三重笙音穿云，命中后自身行动条前进25%。","power":26,"physical":false,"hits":3,"advance":25},
	"crag":{"name":"白礁镇海","element":"土","role":"守势重击","kind":"attack",
		"desc":"抬起海拱砸落，以物防代替攻击，命中获得25点护盾。","power":75,"physical":true,"use_defense":true,"ward_value":25},
	"lamp":{"name":"万盏流明","element":"火","role":"聚能焚照","kind":"attack",
		"desc":"灯壳聚焰，每持有1 EP增加8威力，不消耗 EP。","power":63,"physical":false},
	"oat":{"name":"长夏青原","element":"木","role":"护佑复原","kind":"support",
		"desc":"穗浪覆盖队伍，存活者回18%生命，己方后3次受击减伤30%。","power":0,"physical":false,"team_heal":18,"wall":3,"wall_rate":30},
	"ray":{"name":"织浪天幕","element":"水","role":"回旋游击","kind":"attack",
		"desc":"水纱交错两击，命中回2 EP并前进15%行动条。","power":35,"physical":false,"hits":2,"recover":2,"advance":15},
	"spark":{"name":"磁暴跃迁","element":"雷","role":"高速追击","kind":"attack",
		"desc":"借磁砂弹射，快于目标时追加30点伤害，否则前进35%行动条。","power":70,"physical":false},
	"ex01":{"name":"围炉守夜","element":"火","role":"炉火守护","kind":"support",
		"desc":"火尾绕成暖炉，存活者回20%生命，出战者获得44点护盾。","power":0,"physical":false,"team_heal":20,"ward_value":44},
	"ex02":{"name":"千籽燎原","element":"火","role":"连爆灼伤","kind":"attack",
		"desc":"榴籽引爆四次，灼伤令对方后2次攻击减伤15%。","power":19,"physical":false,"hits":4,"tactic":"灼伤"},
	"ex03":{"name":"赤海沸腾","element":"火","role":"汽压爆发","kind":"attack",
		"desc":"喷出蒸汽巨柱，消耗至多2层汽压，每层增加15威力。","power":79,"physical":false},
	"ex04":{"name":"涅火新生","element":"火","role":"蜕壳净化","kind":"attack",
		"desc":"择强攻破壳，解除自身负面状态，命中回复最大生命15%。","power":68,"physical":true,"adapt":true,"purify":true,"mend":15},
	"ex05":{"name":"天炉锻界","element":"火","role":"淬火强攻","kind":"attack",
		"desc":"砧牙重锻，命中完成淬火，并为下次高耗攻击蓄势。","power":82,"physical":true,"tactic":"蓄势"},
	"ex06":{"name":"沧海珠弦","element":"水","role":"汲取转盾","kind":"attack",
		"desc":"水弦震响，汲取实伤的60%，过量治疗转为至多40点护盾。","power":62,"physical":false,"leech":60},
	"ex07":{"name":"踏浪凌空","element":"水","role":"腾跃闪避","kind":"attack",
		"desc":"掠浪突袭，命中后闪避下一次直接攻击，换人解除。","power":56,"physical":true,"dodge":true},
	"ex08":{"name":"八臂潮鸣","element":"水","role":"共振追击","kind":"attack",
		"desc":"触腕击鼓两次，上次攻击伤害的一半化作回声，至多追加30点。","power":37,"physical":false,"hits":2},
	"ex09":{"name":"钩沉断渊","element":"水","role":"残血追斩","kind":"attack",
		"desc":"尾钩自深渊升起，目标生命不高于一半时威力从73升至118。","power":73,"physical":true},
	"ex10":{"name":"灯海碎星拳","element":"水","role":"破盾拳击","kind":"attack",
		"desc":"折臂三拳，无视防御姿态，目标有护盾时每击增加9威力。","power":25,"physical":true,"hits":3,"ignore_guard":true},
	"ex11":{"name":"万枫落斧","element":"木","role":"斧喙破防","kind":"attack",
		"desc":"五枚枫羽合成巨斧，无视防御姿态并穿透一半物防。","power":76,"physical":true,"pierce":true},
	"ex13":{"name":"古林锁颚","element":"木","role":"缚根重击","kind":"attack",
		"desc":"支根缠身，命中后目标下次只能防御，首领改为震退35%。","power":65,"physical":true,"bind_root":true},
	"ex14":{"name":"棘果警阵","element":"木","role":"陷阱反击","kind":"attack",
		"desc":"铺开刺果伏击，命中后警戒并布刺，下次受伤强化反击。","power":74,"physical":true,"tactic":"警戒"},
	"ex15":{"name":"合欢长梦","element":"木","role":"花粉安抚","kind":"attack",
		"desc":"花粉令敌方后2次攻击减伤15%，命中时自身回18%生命。","power":60,"physical":false,"tactic":"灼伤","mend":18},
	"ex16":{"name":"三极雷旋","element":"雷","role":"连锁雷击","kind":"attack",
		"desc":"针羽交叉三击，当敌方行动条达到一半时追加第四击。","power":24,"physical":false,"hits":3},
	"ex17":{"name":"瞬雷百步","element":"雷","role":"抢速连动","kind":"attack",
		"desc":"踝环放电飞踢，命中前进40%行动条，满 EP 时改为60%。","power":65,"physical":true,"advance":40},
	"ex19":{"name":"双极雷闸","element":"雷","role":"双攻切换","kind":"attack",
		"desc":"敌方物防较低时合螯物攻，否则开螯特攻，命中获得坚甲。","power":75,"physical":true,"tactic":"坚甲"},
	"ex20":{"name":"万磁归巢","element":"雷","role":"牵引夺势","kind":"attack",
		"desc":"磁舌牵引，震退敌方至多30%行动条，并前进相同幅度。","power":66,"physical":true,"tactic":"震退","knockback":30},
	"ex21":{"name":"极夜星矢","element":"冰","role":"精准狙击","kind":"attack",
		"desc":"环瞳锁定冰箭，穿透一半特防，自身处于防御时再加22威力。","power":64,"physical":false,"half_armor":true},
	"ex22":{"name":"雪莲初绽","element":"冰","role":"逆境治疗","kind":"support",
		"desc":"雪莲绽开，存活伙伴回22%生命，半血及以下改为回40%，行动条前进30%。","power":0,"physical":false,"team_heal":22,"advance":30},
	"ex24":{"name":"冰河结茧","element":"冰","role":"冰丝牵制","kind":"attack",
		"desc":"冰丝结成六棱茧，震退至多32%行动条，命中为自身补20点盾。","power":67,"physical":false,"tactic":"震退","knockback":32,"ward_value":20},
	"ex25":{"name":"雪崩滚滚","element":"冰","role":"雪球连撞","kind":"attack",
		"desc":"巨型雪球连撞三次，消耗至多3层滚雪，每层令每击增加4威力。","power":23,"physical":true,"hits":3},
	"ex27":{"name":"千伞护航","element":"风","role":"顺风护盾","kind":"support",
		"desc":"伞翼兜风，为出战者补至75点护盾并立即再动。","power":0,"physical":false,"ward_value":75,"advance":100},
	"ex28":{"name":"天瓷合翼","element":"风","role":"拼羽爆发","kind":"attack",
		"desc":"择强双击，收回至多2片碎瓷，每片令双翼各加8威力。","power":36,"physical":true,"hits":2,"adapt":true},
	"ex29":{"name":"岚影双返","element":"风","role":"回影恢复","kind":"attack",
		"desc":"风影折返两击，命中后回复已损失生命的四分之一。","power":37,"physical":true,"hits":2,"lost_heal":25},
	"ex30":{"name":"风眼巡猎","element":"风","role":"截击突袭","kind":"attack",
		"desc":"俯冲截击，目标行动条每满20%增加6威力，至多增加30。","power":72,"physical":true},
	"ex32":{"name":"群峰坠落","element":"土","role":"山壳镇压","kind":"attack",
		"desc":"以物防代替攻击，倾落山壳震退目标至多28%行动条。","power":82,"physical":true,"use_defense":true,"tactic":"震退","knockback":28},
	"ex33":{"name":"万棘飞轮","element":"土","role":"蓄伤反击","kind":"attack",
		"desc":"棘甲弹出，追加自身已损失生命的四分之一，至多45点。","power":69,"physical":true},
	"ex34":{"name":"地脉寻踪","element":"土","role":"潜袭追能","kind":"attack",
		"desc":"双爪循能破土，敌人每缺1 EP增加8威力。","power":71,"physical":true},
	"ex35":{"name":"沙海千军","element":"土","role":"蚁阵围攻","kind":"attack",
		"desc":"召集沙蚁择强三击，己方每有一名存活后备，每击增加2威力。","power":26,"physical":false,"hits":3,"adapt":true},
	"ex36":{"name":"虹光贯日","element":"光","role":"折光穿透","kind":"attack",
		"desc":"棱喙折射两束光，忽略一半特防，命中后获得凝神。","power":30,"physical":false,"hits":2,"half_armor":true,"tactic":"凝神"},
	"ex37":{"name":"日冕返照","element":"光","role":"反照护体","kind":"attack",
		"desc":"日盘返照，消耗储光的一半作为额外威力，至多30，命中补20点盾。","power":68,"physical":false,"ward_value":20},
	"ex39":{"name":"天隙环门","element":"光","role":"跃迁突袭","kind":"attack",
		"desc":"穿过光门择强攻击，命中前进30%行动条并回1 EP。","power":76,"physical":true,"adapt":true,"advance":30,"recover":1},
	"ex40":{"name":"鲸歌绕月","element":"光","role":"回声鼓舞","kind":"attack",
		"desc":"三朵花铃共鸣三击，命中后每名存活队友回复1 EP。","power":25,"physical":false,"hits":3,"team_ep":1},
	"ex41":{"name":"千影伏月","element":"暗","role":"分身伏击","kind":"attack",
		"desc":"本体与影子夹击两次，已有剪影时消耗剪影追加第三击。","power":31,"physical":true,"hits":2},
	"ex42":{"name":"无星永夜","element":"暗","role":"封招削弱","kind":"attack",
		"desc":"遮月封住防御与第四招一动，首领改为降低后2次攻击15%。","power":73,"physical":false,"veil":true},
	"ex43":{"name":"幽海引渡","element":"暗","role":"吸血蓄能","kind":"attack",
		"desc":"灯链回收实伤的35%治疗自身，命中后再回2 EP。","power":67,"physical":false,"leech":35,"recover":2},
	"ex46":{"name":"终拍裂木","element":"无","role":"节奏收尾","kind":"attack",
		"desc":"四拍连啄，目标不足半血时最后一击追加30点伤害。","power":20,"physical":true,"hits":4},
	"ex47":{"name":"双环星轨","element":"无","role":"攻守转换","kind":"attack",
		"desc":"双环甩出两击，防御时每击再加12威力，否则命中获得防御。","power":34,"physical":true,"hits":2},
	"ex48":{"name":"时砂倒流","element":"无","role":"回溯修复","kind":"support",
		"desc":"倒转沙漏，存活者各回复已损生命的60%，出战者另回2 EP，行动条前进30%。","power":0,"physical":false,"recover":2,"advance":30},
	"ex49":{"name":"一线穿心","element":"无","role":"穿隙决斗","kind":"attack",
		"desc":"针喙绕开防御姿态，目标有破绽时额外追加25点伤害。","power":72,"physical":true,"ignore_guard":true},
}
var charge: Array[int] = [0,0]
var locked: Array[int] = [0,0]
var field := preload("ultimate_field.gd").new()


static func info(id: String) -> Dictionary:
	return DATA.get(id,{}).duplicate(true)


## 不把伤害量直接换算成能量，避免克制秒杀和多段技滚出连续觉醒。
func finish(event: Dictionary, dynamo: bool) -> void:
	var side: int = event.side
	var foe := 1-side
	var old := charge[side]
	if event.get("ultimate",false):
		charge[side] = 0
	elif locked[side] == 0:
		var gain := 0
		match event.kind:
			"attack": gain = 20 if event.damage > 0 else 10
			"guard": gain = 14
			"relay": gain = 18
			"item": gain = 10
			"switch": gain = 8
		if dynamo: gain += 8
		charge[side] = mini(MAX_CHARGE,old+gain)
	if locked[side] > 0: locked[side] -= 1
	if event.damage > 0 and locked[foe] == 0:
		charge[foe] = mini(MAX_CHARGE,charge[foe]+12)
	event.charge_delta = charge[side]-old


func prepare(user: Dictionary, side: int, team: Array, state: Dictionary, tactics: Tactics,
		is_boss: bool, target: Dictionary, part: Dictionary = {}) -> Dictionary:
	var move := info(user.id)
	if move.is_empty(): return {}
	move.merge({"side":side,"family":user.id,"ultimate":true,"damage":0,"enabled":false,
		"reason":"","cost":0,"multiplier":1.0,"description":move.desc,"hits":1,"heal":0})
	var foe := 1-side
	var ep: int = state.ep[side][state.active[side]]
	var victim: Dictionary = part if not part.is_empty() else target
	if move.kind == "support":
		move.heals = []
		move.total_heal = 0
		move.cleared = []
		for unit in team:
			var rate: int = 35 if user.id == "tide" else move.get("team_heal",0)
			if user.id == "ex22" and unit.hp*2 <= unit.max_hp: rate = 40
			var missing: int = unit.max_hp-unit.hp
			var amount := roundi(missing*0.60) if user.id == "ex48" else roundi(unit.max_hp*rate/100.0)
			var heal := mini(missing,amount) if unit.hp > 0 else 0
			move.heals.append(heal)
			move.total_heal += heal
		move.heal = move.heals[state.active[side]]
	if move.get("adapt",false): move.physical = user.stats[1] >= user.stats[3]
	match user.id:
		"ember": move.sacrifice = roundi(user.max_hp*0.2)
		"tide":
			for key in Tactics.DEBUFFS:
				if tactics.effects[side].has(key): move.cleared.append(key)
			if user.get("bell_bound",false): move.cleared.append("钟链")
			if user.get("seal","") == "roots": move.cleared.append("根笼")
			if user.get("seal","") == "night": move.cleared.append("夜幕")
			if locked[side] > 0: move.cleared.append("寂静")
		"lamp": move.power += ep*8
		"spark":
			if user.speed > target.speed: move.extra = 30
			else: move.advance = 35
		"ex03": move.power += 15*clampi(user.get("heat",0),0,2)
		"ex08": move.extra = mini(30,floori(user.get("last_drum",0)*0.5))
		"ex09":
			if victim.hp*2 <= victim.max_hp: move.power = 118
		"ex10":
			if tactics.effects[foe].has("护盾") or target.get("ward",0) > 0: move.power += 9
		"ex13":
			if is_boss:
				move.tactic = "震退"
				move.knockback = 35
			else: move.seal = "roots"
		"ex16":
			if state.bars[foe] >= 50: move.hits = 4
		"ex17":
			if ep == Battle.MAX_EP: move.advance = 60
		"ex18":
			move.tactic = "震退"
			move.knockback = 55 if user.get("charged",false) or tactics.effects[side].has("蓄势") else 40
		"ex19": move.physical = target.stats[2] < target.stats[4]
		"ex21":
			if user.guard: move.power += 22
		"ex25": move.power += 4*clampi(user.get("rolls",0),0,3)
		"ex28":
			var pieces: int = user.get("pieces",0)
			move.power += 8*((pieces & 1)+((pieces >> 1) & 1))
		"ex30": move.power += 6*mini(5,floori(state.bars[foe]/20.0))
		"ex33": move.extra = mini(45,roundi((user.max_hp-user.hp)*0.25))
		"ex34": move.power += 8*(Battle.MAX_EP-state.ep[foe][state.active[foe]])
		"ex35":
			for partner in team:
				if partner.hp > 0 and not is_same(partner,user): move.power += 2
		"ex37": move.power += mini(30,floori(user.get("sunlight",0)*0.5))
		"ex41":
			if user.get("shadow",0) > 0: move.hits = 3
		"ex42":
			if is_boss: move.tactic = "灼伤"
			else: move.seal = "night"
		"ex44":
			if is_boss: move.tactic = "破绽"
			else: move.ep_drain = mini(2,state.ep[foe][state.active[foe]])
		"ex46":
			if victim.hp*2 < victim.max_hp: move.extra = 30
		"ex47":
			if user.guard: move.power += 12
			else: move.brace = true
		"ex49":
			if tactics.effects[foe].has("破绽"): move.extra = 25
	return move


## 装备专属时以原家族层数为准。只配普通招式时也能为独立终极槽准备蓄力。
func track(user: Dictionary, move: Dictionary, event: Dictionary) -> void:
	if user.get("level",1) < LEVEL or move.kind not in ["attack","guard"]: return
	if user.id == "ex08" and move.kind == "attack": user.last_drum = event.damage
	if move.get("bonus",{}).get("evade",false): user.erase("ult_evade")
	if user.has("motif") or event.get("ultimate",false): return
	match user.id:
		"ex03": user.heat = mini(2,user.get("heat",0)+1)
		"ex05":
			if move.name == "撞击": user.erase("forged")
		"ex18":
			if move.kind == "guard": user.charged = true
		"ex25": user.rolls = 0 if move.kind == "guard" else mini(3,user.get("rolls",0)+1)
		"ex28":
			if move.kind == "attack": user.pieces = user.get("pieces",0) | (1 if move.cost == 0 else 2)
		"ex37":
			if move.kind == "guard": user.disk = true
		"ex41":
			if move.kind == "attack": user.shadow = event.damage


## 弹尾越浪保留原规则。仅由踏浪凌空获得的闪避在换人时解除。
func leave(user: Dictionary) -> void:
	if user.erase("ult_evade"): user.erase("evade")


## 命中后按实际伤害计算治疗，先于反伤、击倒回复及装备代价。
func preview_hit(move: Dictionary, user: Dictionary, lethal: bool) -> void:
	if move.damage <= 0 or lethal:
		move.erase("seal")
		if move.has("ep_drain"): move.ep_drain = 0
	if move.damage <= 0: return
	var missing: int = user.max_hp-user.hp
	var drain: int = 40 if move.family == "ex45" else move.get("leech",0)
	var recovery := roundi(move.damage*drain/100.0)
	recovery += roundi(user.max_hp*move.get("mend",0)/100.0)
	recovery += roundi(missing*move.get("lost_heal",0)/100.0)
	move.heal = mini(missing,recovery)
	if move.family == "ex06": move.ward_value = clampi(recovery-move.heal,0,40)


## 装备和免疫判定后再分配剩余条位、EP 空间，避免与回响铃铛、尾鳍重复计算。
func preview_gains(move: Dictionary, state: Dictionary, team: Array) -> void:
	if move.kind == "attack" and move.damage <= 0: return
	var side: int = move.side
	var active: int = state.active[side]
	if move.family == "ex20": move.advance = -move.get("shift",0)
	if move.has("advance"):
		var overflow := maxi(0,state.bars[side]-Battle.BAR_SIZE)
		move.bar_gain = mini(Battle.BAR_SIZE-overflow,move.get("bar_gain",0)+move.advance)
	if not move.has("team_ep") and not move.has("recover"): return
	move.ep_gains = []
	move.total_ep = 0
	for i in team.size():
		var want: int = move.get("team_ep",0)
		var room: int = Battle.MAX_EP-state.ep[side][i]
		if i == active:
			want += move.get("recover",0)
			room -= move.get("ep_gain",0)
		var gain := clampi(want,0,room) if team[i].hp > 0 else 0
		move.ep_gains.append(gain)
		move.total_ep += gain
	move.ep_gain = move.get("ep_gain",0)+move.ep_gains[active]


func settle(move: Dictionary, event: Dictionary, team: Array, stats: Array, battle: Battle,
		tactics: Tactics, slot: int, target: Dictionary) -> void:
	var side: int = event.side
	var user: Dictionary = team[slot]
	event.ultimate = true
	event.family = move.family
	event.hits = move.hits
	if move.kind == "support":
		for i in team.size():
			var unit: Dictionary = team[i]
			if unit.hp <= 0: continue
			unit.hp += move.heals[i]
			if move.family == "tide":
				unit.erase("seal")
				unit.erase("bell_bound")
			if i != slot: stats[i].healing += move.heals[i]
		for key in ["heals","heal","total_heal","cleared"]: event[key] = move[key]
		event.text = "%s使出%s。" % [user.name,move.name]
		if move.total_heal: event.text += "  全队共回复%d HP。" % move.total_heal
		if not move.cleared.is_empty(): event.text += "  净化" + "、".join(move.cleared)
		field.apply(side,move,event)
		if move.get("brace",false):
			user.guard = true
			event.text += "  饱食防御。"
	else:
		user.hp += move.heal
		event.heal = move.heal
		if move.heal: event.text += "  回复%d HP。" % move.heal
	if move.family == "tide" or move.get("purify",false):
		for key in Tactics.DEBUFFS: tactics.effects[side].erase(key)
		locked[side] = 0
	if move.has("ep_gains"):
		for i in team.size():
			if i != slot: battle.recover_slot(side,i,move.ep_gains[i])
		event.ep_gains = move.ep_gains
		event.total_ep = move.total_ep
		event.text += "  回复%d EP。" % move.total_ep
	if move.has("bar_gain") and move.has("advance"):
		event.text += "  行动条前进%d%%。" % move.bar_gain
	if move.has("shift"): event.shift = move.shift
	if move.family == "ex18":
		user.erase("charged")
		tactics.effects[side].erase("蓄势")
		event.shift = move.get("shift",0)
	if move.kind == "attack" and event.damage == 0: return
	if move.get("ward_value",0) > 0:
		var buffs: Dictionary = tactics.effects[side]
		buffs["护盾"] = maxi(buffs.get("护盾",0),move.ward_value)
		event.ward_value = buffs["护盾"]
		event.text += "  护盾%d。" % event.ward_value
	if move.has("seal") and not event.ko:
		target.erase("bell_bound")
		target.seal = move.seal
		event.text += "  下次只能防御。" if move.seal == "roots" else "  封住防御和第四招。"
	match move.family:
		"ex03": user.erase("heat")
		"ex05":
			user.forged = true
			event.text += "  砧牙淬火。"
		"ex07":
			if not user.get("evade",false): user.ult_evade = true
			user.evade = true
			event.text += "  下次闪避。"
		"ex08": user.previous_hit = event.damage
		"ex14":
			user.prick = false
			user.trap = true
		"ex25": user.erase("rolls")
		"ex28": user.erase("pieces")
		"ex37": user.erase("sunlight")
		"ex41": user.erase("shadow")
		"ex44":
			if move.has("ep_drain") and not event.ko:
				event.ep_drain = battle.drain_ep(1-side,move.ep_drain)
				locked[1-side] = 2
				event.charge_lock = 2
				event.text += "  削去%d EP，封锁觉醒积累2动。" % event.ep_drain
		"ex47":
			if move.get("brace",false):
				user.guard = true
				event.text += "  骨环格挡。"
