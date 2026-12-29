extends RefCounted
## 冒险精灵的专属技。技能表和装备只读，每次预览按双方当前状态重算。
const Tactics := preload("tactics.gd")


## Duel 在行动正式提交后调用 Ultimate.track。层数只跟随出手的个体，
## 不从预览、待机、接力或对手受击中累积。一个多段招也只记录一次。
static func record(user: Dictionary, move: Dictionary, event: Dictionary) -> void:
	if user.get("level",1)<5 or move.kind not in ["attack","guard"]: return
	if user.id not in Tactics.CHARGE_NAMES and user.id!="sun18": return
	var n: int = user.get("amber_charge",0)
	var special: bool = event.get("signature",false)
	var hit: bool = event.damage>0
	if event.get("ultimate",false):
		n = 0
	else:
		match user.id:
			"sun01": n = 0 if special else mini(2,n+1)
			"sun08":
				if special: n = 0
				elif move.kind=="guard": n = mini(2,n+1)
			"sun09":
				if special: n = 0
				elif hit: n = mini(2,n+1)
			"sun10":
				if special and n==2: n = 0
				elif hit: n = mini(2,n+1)
			"sun12": n = int(not special and hit)
			"sun16":
				if special: n = 1-n
			"sun18":
				if special: n = (n+1)%Tactics.ORBITS.size()
	if n>0: user.amber_charge = n
	else: user.erase("amber_charge")


static func prepare(skill: Dictionary, user: Dictionary, target: Dictionary, ep: int, rival_bar: int) -> Dictionary:
	var move := skill.duplicate()
	var charge: int = user.get("amber_charge",0)
	match user.id:
		"sun01":
			move.power += 8*charge
			move.cue = "烈冠·%d怒"%charge
		"sun02":
			move.hits = 2
			move.tactic = "护盾"
			move.cue = "弧甲折返"
		"sun03":
			move.tactic = "震退"
			move.knockback = 28 if rival_bar>50 else 18
			move.cue = "泪丝缠足"
		"sun04":
			move.hits = 3
			if user.speed>target.speed: move.power += 3
			move.cue = "疾蹄追光" if user.speed>target.speed else "三踏"
		"sun05":
			move.tactic = "震退"
			if user.guard: move.power += 12
			move.cue = "沉肩反顶" if user.guard else "掀岩"
		"sun06": move.cue = "涌泉" if user.hp*2<=user.max_hp else "引露"
		"sun07":
			if ep>=4: move.shield = true
			else: move.tactic = "护盾"
			move.cue = "合瓣防御" if ep>=4 else "莲叶护盾"
		"sun08":
			move.power += 10*charge
			move.cue = "开封·%d层"%charge
		"sun09":
			move.hits = 2+charge
			move.cue = "回翎%d击"%move.hits
		"sun10":
			if charge==2: move.power += 18
			move.cue = "满珠引爆" if charge==2 else "收电"
		"sun11":
			move.hits = 3
			move.tactic = "灼伤"
			move.cue = "三果连燃"
		"sun12":
			if charge>0:
				move.hits = 2
				move.power = 22
			move.cue = "双翼交辉" if charge>0 else "单翼聚光"
		"sun13":
			if target.hp*2<=target.max_hp:
				move.cost = 2
				move.power += 8
			move.cue = "追踪省能" if move.cost==2 else "影扑"
		"sun14":
			if ep>=5:
				move.power += 15
				move.cue = "红签强袭"
			elif ep==4:
				move.tactic = "震退"
				move.knockback = 25
				move.cue = "蓝签"
			else:
				move.shield = true
				move.cue = "金签防御"
		"sun15":
			move.tactic = "震退"
			move.knockback = 30 if user.get("stage",0)>0 else 20
			move.cue = "沉锚牵引"
		"sun16":
			move.hits = 2
			move.half_armor = charge>0
			move.cue = "合剪穿甲" if charge>0 else "蓄剪"
		"sun17":
			move.hits = 2
			if rival_bar>=75:
				move.tactic = "震退"
				move.knockback = 35
			move.cue = "沉梦" if rival_bar>=75 else "双泡"
		"sun18":
			var phase: String = Tactics.ORBITS[charge%Tactics.ORBITS.size()]
			move.cue = "星曜·"+phase
			match phase:
				"穿甲": move.half_armor = true
				"双击":
					move.hits = 2
					move.power = 21
				"防御": move.shield = true
				"追风": move.tactic = "追风"
		"sun19":
			move.hits = 2
			move.tactic = "追风"
			move.cue = "回砂双影"
		"sun20":
			move.ignore_guard = true
			move.tactic = "破绽"
			move.cue = "围城破防"
		"bud01": move.cue = "收回残影"
		"bud02":
			move.hits = 2
			move.cue = "莓珠连蹦"
		"bud03":
			var dust := maxi(0, ep-3)
			move.power += 9*dust
			move.cue = "聚星+%d" % (9*dust) if dust else "聚星"
		"bud04":
			var alone: bool = not target.guard and rival_bar <= 50
			if alone: move.power += 16
			move.cue = "捕捉空隙" if alone else "弹尾"
		"bud05":
			move.tactic = "震退" if rival_bar > 50 else "灼伤"
			move.knockback = 25
			move.cue = "翻投" if rival_bar > 50 else "灼雾"
		"bud06":
			if ep >= 4:
				move.power = 43
				move.ignore_guard = true
				move.cue = "并膛破防"
			else:
				move.hits = 2
				move.cue = "交替连射"
		"bud07":
			move.hits = 2
			move.half_armor = rival_bar > 50
			move.cue = "穿甲双突" if move.half_armor else "沿电追击"
		"bud08":
			if user.guard: move.cost = 1
			move.shield = true
			move.cue = "续守省能" if user.guard else "气室防御"
		"bud09":
			move.hits = 2
			move.tactic = "追风"
			move.cue = "水珠折返"
		"bud10":
			move.hits = 3
			move.cue = "树脂封口"
		"bud11":
			if rival_bar > 50:
				move.tactic = "震退"
				move.knockback = 30
				move.cue = "迎面凝霜"
			else:
				move.half_armor = true
				move.cue = "霜针穿透"
		"bud12":
			if user.hp*2 > user.max_hp: move.power += 6
			move.cue = "暗羽聚力"
		"sky01":
			move.hits=3
			move.power+=maxi(0,ep-move.cost)
			move.cue="三重尾焰"
		"sky02":
			move.hits=2
			move.ignore_guard=true
			move.cue="跳弹破防"
		"sky03","sky13","sky17","sky20":
			move.cue="汲取"
			if user.id=="sky17": move.hits=2
			if user.id=="sky20": move.shield=true
		"sky04":
			move.shield=user.hp*2<=user.max_hp
			if not move.shield: move.power+=9
			move.cue="水墨护身" if move.shield else "浓彩"
		"sky05","sky14","sky16":
			move.shield=user.id=="sky16" or (user.id=="sky05" and user.hp==user.max_hp) or (user.id=="sky14" and rival_bar>50)
			move.cue="获得防御" if move.shield else "幻步"
		"sky06":
			if user.speed>target.speed: move.power+=15
			move.cue="伏枝跃击"
		"sky07":
			move.half_armor=true
			if ep==5: move.power+=12
			move.cue="钻甲"
		"sky08","sky11":
			move.hits=2
			if user.id=="sky08" and ep>=4: move.power+=5
			if user.id=="sky11" and user.guard: move.power+=6
			move.cue="环印双响" if user.id=="sky08" else "双旋"
		"sky09":
			move.use_defense=true
			if user.guard: move.power+=12
			move.cue="岩甲冲锋"
		"sky10":
			if rival_bar>50: move.cost=1
			move.cue="晶钳省能" if move.cost==1 else "晶钳"
		"sky12":
			if target.hp*2<target.max_hp: move.power+=17
			move.cue="钩藤追击"
		"sky15":
			move.power+=7*int(user.get("stage",0))
			move.cue="日羽升华"
		"sky18":
			if target.speed>user.speed or rival_bar>50: move.power+=18
			move.cue="截影"
		"sky19":
			move.shield=user.hp*2<=user.max_hp
			if move.shield: move.power+=20
			move.cue="怒帆护身" if move.shield else "鼓帆"
		"bay01":
			move.hits=3
			move.cue="火果三弹"
		"bay02","bay09": move.cue="潜流"
		"bay03":
			move.shield=user.hp*2<=user.max_hp
			move.cue="长出藤盾" if move.shield else "播种"
		"bay04":
			move.power+=maxi(0,ep-3)*10
			move.cue="贯穿蓄射"
		"bay05":
			move.use_defense=true
			if user.guard: move.power+=10
			move.cue="翻甲"
		"bay06":
			move.shield=rival_bar>50
			move.cue="归帆防御" if move.shield else "滑翔"
		"bay07":
			move.hits=2
			move.ignore_guard=true
			move.cue="霜裂两段"
		"bay08":
			if user.hp==user.max_hp: move.cost=1
			move.cue="满弦" if move.cost==1 else "和音"
		"bay10":
			if user.guard: move.power+=18
			else: move.shield=true
			move.cue="旋刺反击" if user.guard else "架刺格挡"
		"ember":
			var hot: bool = user.hp * 2 <= user.max_hp
			move.cue = "炭鳞灼热" if hot else "炭鳞蓄热"
			if hot: move.power += 18
		"tide":
			move.cue = "贝心"
		"bud":
			move.half_armor = user.hp == user.max_hp
			move.cue = "满冠穿透" if move.half_armor else "抽芽"
		"kiln":
			move.ignore_guard = target.guard
			move.cue = "裂盾" if target.guard else "角击"
			if target.guard: move.power += 10
		"reed":
			move.hits = 3
			move.cue = "三声合计"
		"crag":
			move.use_defense = true
			move.cue = "物防转攻"
		"lamp":
			move.cue = "满能聚焰" if ep == 5 else "微焰"
			if ep == 5: move.power += 20
		"oat":
			move.shield = true
			move.cue = "获得防御"
		"ray":
			move.cue = "掠影省能" if rival_bar > 50 else "逐浪"
			if rival_bar > 50: move.cost = 1
		"spark":
			var boost := clampi(3 * (user.speed - target.speed), 0, 18)
			move.cue = "磁砂+%d" % boost
			move.power += boost
	if move.has("tactic"): move.description = Tactics.TEXT[move.tactic]
	return move


static func preview(move: Dictionary, skill: Dictionary, user: Dictionary, part: String) -> void:
	move.signature = true
	move.info = skill.info
	move.power = skill.power
	move.hits = skill.get("hits", 1)
	move.shield = skill.get("shield", false)
	move.heal = 0
	move.cue = skill.cue
	# 先算多段实伤、抵挡和击倒上限，再计算回收，预览不改变生命或行动条。
	var missing: int = user.max_hp - user.hp
	match user.id:
		"sun06": move.heal = mini(missing,roundi(move.damage*(.5 if user.hp*2<=user.max_hp else .25)))
		"sun18":
			if user.get("amber_charge",0)==2: move.heal = mini(missing,roundi(move.damage*.45))
		"sun19":
			if user.get("stage",0)>0: move.heal = mini(missing,roundi(move.damage*.20))
		"bud01": move.heal = mini(roundi(missing*.25), floori(move.damage*.5))
		"bud02":
			if user.hp*2 <= user.max_hp: move.heal = mini(missing, roundi(move.damage*.45))
		"bud10": move.heal = mini(missing, roundi(move.damage*.25))
		"bud12":
			if user.hp*2 <= user.max_hp:
				move.cue = "夜绒汲取"
				move.heal = mini(missing, roundi(move.damage*.40))
	if move.heal > 0: move.cue += " · 回复%d HP" % move.heal
	if user.id in ["tide","bay02"] or (user.id=="bay09" and user.hp*2<=user.max_hp):
		var ratio:=0.5 if user.id=="tide" else (0.4 if user.id=="bay02" else 0.7)
		move.heal = mini(user.max_hp - user.hp, roundi(move.damage * ratio))
		move.cue = "回复%d HP" % move.heal
	if user.id in ["sky03","sky13","sky17","sky20"]:
		var ratio:float={"sky03":0.45,"sky13":0.55,"sky17":0.4,"sky20":0.3}[user.id]
		move.heal=mini(user.max_hp-user.hp,roundi(move.damage*ratio))
		move.cue="回复%d HP"%move.heal+("并防御" if move.shield else "")
	var label := "每段" if move.hits > 1 else "威力"
	move.description = "%s%s %s%d · 预计伤害%d" % [part, move.cue, label, move.power, move.damage]


static func apply(move: Dictionary, user: Dictionary, event: Dictionary) -> void:
	user.hp += move.heal
	if move.shield: user.guard = true
	event.signature = true
	event.cue = move.cue
	event.hits = move.hits
	event.heal = move.heal
	event.shield = move.shield
	# 保留击倒、换人、破坏部位和阶段变化的原有战报。
	event.text += "  " + move.cue
