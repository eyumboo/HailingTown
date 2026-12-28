extends RefCounted
## 一次下潜只保存路线种子、选择和临时状态。队伍位置与出航时的个体一一对应。
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Forms = preload("res://core/forms.gd")
const BUFFS := {
	"tide":["潮汐共鸣","主动换人或接力时，入场伙伴回复 15% 生命。"],
	"cell":["深海电池","每场战斗开始时，每只伙伴多 1 点 EP。"],
	"breaker":["破甲猎手","攻击首领可破坏的部位，伤害提高 35%。"],
	"nerve":["逆境本能","生命低于 30% 时，速度提高 40%。"],
	"shell":["珠母护壳","每只伙伴每场首次受到的伤害减少 40%。"],
	"hunter":["余温回流","击倒对手后，出战伙伴回复 20% 生命。"],
	"pulse":["共振脉冲","每只伙伴每场第一次使用专属技少花 1 EP。"],
	"edge":["深渊锋刃","全队攻击造成的伤害提高 12%。"],
	"sparkle":["蓄光珊瑚","每场战斗开局，全队获得 30 点终极能量。"],
	"ram":["破舷锤","每只伙伴每场首次打中首领部位，伤害提高 50%。"],
	"surge":["满潮","在 EP 满时出招，伤害提高 20%。"],
	"shelter":["静水护佑","使用防御时，额外回复自身 8% 生命。"],
	"gust":["逆风帆","接力入场时，行动条额外前进 15%。"],
	"focus":["星芒聚焦","所有专属招式伤害提高 18%。"],
	"medic":["水母医师","立即复苏全队，回复各自 40% 生命。"],
	"salvage":["打捞磁环","立即打捞 30 金币，之后每探索一张地图再得 45 金币。"],
	"treasure":["古董图谱","通关时每件遗物额外兑换 60 金币。"],
	"flask":["珊瑚药柜","立即获得高级回血药和群体回血药各一瓶。"],
	"beacon":["归航灯","立即获得复活药两瓶。"],
	"bounty":["海沟悬赏","此后每击败一支精英队，额外打捞 100 金币并获得高级回血药。"],
	"camp":["随行温泉","选中和此后每段结束时，全员各回复 12% 生命。"],
	"cart":["密封货舱","通关时药箱内每瓶剩余药品额外兑换 12 金币。"],
	"lifeline":["救援绳索","战败或撤离保留全部打捞金币，通关额外获得 30 金币。"],
	"tithe":["黄金航标","通关时打捞金币额外增加 25%，向下取整。"]
}
const PORTIONS := {"potion":2,"revive":1,"tonic":1,"group":1,"cleanse":1}
const MENU := {
	"fight":["雾海前哨","迎战三名守卫。获胜后取回 30 金币。"],
	"ruins":["珊瑚沉船","步行搜寻沉船信号，带回散落的物资。"],
	"elite":["深渊精英","迎战四名守卫。获胜后取回 120 金币。"],
	"sky":["星砂天井","让星光重新落入天井，寻找海床埋藏的遗物。"],
	"station":["失落观测站","寻找旧观测站的出口，调查遗迹。"],
	"event":["陌生的讯号","靠近声源，调查海底的异常动静。"],
	"rest":["潜水钟补给","选择复苏全队，或补充药箱。"],
	"cache":["遗迹宝库","挑选随船补给，或带走沉船里的金币。"],
	"whale":["深渊涡轮鲸","涡轮轰鸣。选中部位来改变战局。"]
}
const GUARDS := [
	["ex09","ex33","ex20"],["ex02","ex46","ex39"],["ex19","ex44","ex22"],["ex25","ex13","ex31"],
	["ex28","ex16","ex23","ex05"],["ex48","ex45","ex37","ex17"],["ex50","ex34","ex21","ex07"],["ex08","ex49","ex11","ex03"]]
const STORIES := [
	["逆流的浮标","标着旧航线的浮标逆着海流飘来。救生箱下，一只幼小的鳐被缆绳缠住了。","剪断缆绳","鳐群护送潜艇穿过暗礁。全员回复 35% 生命。","打开救生箱","先取出救生箱里的复活药，再解开缆绳。"],
	["玻璃花园","艇灯扫过玻璃般的珊瑚，花心藏着一串古金币。潜流马上就要冲散它们。","托住花枝","带回 65 金币，留下一整片花园。","收集光露","收集一瓶群体回血药和一瓶净化药。"],
	["最后一盏灯","沉船的信号灯还在每隔七秒亮一次。旧电池只够给一处设备供电。","接通医务舱","带回复活药和高级回血药各一瓶。","启动打捞臂","捞起货舱里的钱匣，得到 75 金币。"],
	["鲸歌的回声","三声低鸣从船腹传来。舷窗外，磷光在海床上勾出一条弧线。","顺着弧线","找到温暖的泉眼。全员回复 45% 生命。","记录鲸歌","收到观测员的 55 金币和一瓶回血药。"],
	["海床邮筒","一只小章鱼拖着褪色的邮包。最后一封信寄往早已沉没的船，收件灯却还亮着。","替它投递","舱门打开，船医留下两瓶高级回血药。","带回邮戳","研究所为这枚旧邮戳支付 80 金币。"],
	["海盐烘房","从排气口冒出的气泡有面包香。厨师举起两只锡盒，问你想带走哪份午饭。","趁热分享","全员回复 30% 生命，另得一瓶回血药。","留给伤员","带走一瓶群体回血药和一瓶复活药。"],
	["星砂涡流","银沙在舷窗前画出两个旋涡。外环托着碎金，内环则通往一股暖水。","张开滤网","从外环筛出 95 金币。","跟随暖流","全员回复 25% 生命，获得一瓶净化药。"],
	["贝壳剧场","废弃舞台上，一群小螺排成乐队。它们正等着你为最后一幕点亮一排脚灯。","点亮蓝灯","舒缓的尾声让全员回复 50% 生命。","点亮金灯","收到 45 金币的打赏和一瓶高级回血药。"],
	["失准的罗盘","一艘测绘艇在原地打转。船长递给你一块磁石，请你指认海图上的南方。","校准指针","带走船长赠送的复活药和净化药。","标出暗礁","测绘艇安全靠岸，收到 70 金币与一瓶回血药。"],
	["透光水母","水母群托起一只旧灯罩，柔光照出药箱上被盐渍盖住的字迹。","辨认处方","从备用格里找出两瓶群体回血药。","清理灯罩","全员回复 20% 生命，打捞到 50 金币。"],
	["上浮的琴键","黑白琴键一枚枚浮起。艇员收集了七枚白键，恰好能拼出一句旋律。","依次轻敲","回声指向一只钱箱，打捞到 85 金币。","拼出和弦","共鸣温暖船舱，全员回复 35% 生命，获得一瓶净化药。"],
	["珊瑚接驳站","巡游艇只停半分钟。甲板上的补给员一手举着急救包，一手拎着沉甸甸的铜罐。","接过药包","获得一瓶高级回血药和一瓶群体回血药。","接过铜罐","罐里有 60 金币和一瓶净化药。"]
]


static func ready(t) -> bool:
	return t.marks.has("isle_boss") and t.marks.has("isle_cave")


static func start(t, number:int, difficulty:int=0) -> bool:
	if difficulty not in [0,1,2]: return false
	if not ready(t) or not t.dive.is_empty() or t.party.is_empty(): return false
	var health:=[]
	for u in t.party: health.append(u.max_hp)
	t.dive={"chart":1,"difficulty":difficulty,"seed":clampi(number,1,2147483646),"step":0,"path":[],"boons":[],"hp":health,
			"bag":PORTIONS.duplicate(),"coins":0,"relics":0,"pick":false,"choice":-1}
	var stats:Dictionary=t.dive_stats
	stats.runs=stats.get("runs",0)+1
	return true


static func route(d:Dictionary) -> Array:
	# 每档路线由同一颗种子重建。进入分岔前就能看到终点前的补给机会。
	var rng:=RandomNumberGenerator.new()
	rng.seed=d.seed
	var fork:=["event","elite"]
	var deep:=["cache","rest"]
	match rng.randi_range(0,3):
		1: deep=["rest","elite"]
		2:
			fork=["cache","elite"]
			deep=["event","rest"]
		3:
			fork=["event","cache"]
			deep=["rest","elite"]
	if rng.randi()%2: fork.reverse()
	if rng.randi()%2: deep.reverse()
	return [["fight"],["ruins"],fork,["station","sky"] if d.get("chart",0)==1 else ["station"],deep,["whale"]]


static func draft(d:Dictionary) -> Array:
	# V11 的种子只能在旧卡池抽取，更新时保留原先待选的三张卡。
	var pool:=BUFFS.keys()
	if d.get("chart",0)==0:
		pool=pool.slice(0,8)
	else:
		if d.step>=4:
			pool.erase("salvage")
			if d.get("relics",0)==0: pool.erase("treasure")
		var stages:=route(d)
		if not stages.slice(d.step).any(func(row): return "elite" in row): pool.erase("bounty")
		if d.step==5: pool.erase("hunter")
	for id in d.boons: pool.erase(id)
	var rng:=RandomNumberGenerator.new()
	rng.seed=d.seed*31+d.step
	var list:=[]
	while not pool.is_empty() and list.size()<3:
		list.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	return list


static func take(t,i:int) -> bool:
	var d:Dictionary=t.dive
	if d.is_empty() or not d.pick: return false
	var list:=draft(d)
	if i<0 or i>=list.size(): return false
	if not apply_boon(t,list[i]): return false
	d.pick=false
	return true


static func apply_boon(t,code:String) -> bool:
	var d:Dictionary=t.dive
	if d.is_empty() or not BUFFS.has(code) or code in d.boons: return false
	d.boons.append(code)
	match code:
		"medic": _heal(t,40)
		"salvage": d.coins+=30
		"camp": _heal(t,12)
		"flask":
			d.bag.tonic+=1
			d.bag.group+=1
		"beacon": d.bag.revive+=2
	return true


static func current(d:Dictionary) -> String:
	if d.is_empty() or d.pick or d.choice<0 or d.step>=6: return ""
	var forks:Array=route(d)[d.step]
	return forks[d.choice] if d.choice<forks.size() else ""


static func choose(t,i:int) -> String:
	var d:Dictionary=t.dive
	if d.is_empty() or d.pick or d.choice>=0: return ""
	var entries:Array=route(d)[d.step]
	if i<0 or i>=entries.size(): return ""
	d.choice=i
	return entries[i]


static func team(t) -> Array:
	var units:Array=t.party.duplicate(true)
	if not t.dive.is_empty():
		for i in units.size(): units[i].hp=t.dive.hp[i]
	else:
		for unit in units: unit.hp=unit.max_hp
	return units


static func rivals(d:Dictionary) -> Array:
	var elite:=current(d)=="elite"
	var keys:Array=GUARDS[(d.seed+d.step*3)%4+(4 if elite else 0)]
	var lineup:=[]
	for id in keys:
		var u:=Species.make(id)
		u.iv=[1,1,1,1,1,1]
		u["trait"]={"name":["坚韧","灵巧","专注","强力"][lineup.size()]}
		u.level=(16 if elite else 13)+2*int(d.get("difficulty",0))
		u.stage=Forms.count_for(id)-1
		Growth.ensure(u)
		Growth.auto_spend(u)
		Growth.equip(u,3,Growth.SIGNATURE_INDEX)
		u.hp=u.max_hp
		lineup.append(u)
	return lineup


static func _next(t) -> void:
	var d:Dictionary=t.dive
	if "camp" in d.boons: _heal(t,12)
	d.path.append(current(d))
	d.choice=-1
	d.step+=1
	d.pick=true
	t.dive_stats.best=maxi(t.dive_stats.get("best",0),d.step)


static func _heal(t,percent:int) -> void:
	for i in t.party.size():
		var cap:int=t.party[i].max_hp
		t.dive.hp[i]=mini(cap,t.dive.hp[i]+ceili(cap*percent/100.0))


static func site(t,reward:Dictionary) -> bool:
	var d:Dictionary=t.dive
	if current(d) not in ["ruins","station","sky"]: return false
	if "salvage" in d.boons: d.coins+=45
	d.coins+=clampi(reward.get("coins",0),0,80)
	d.bag.potion+=clampi(reward.get("potion",0),0,2)
	if reward.get("relic",false): d.relics+=1
	_heal(t,clampi(reward.get("heal",0),0,50))
	_next(t)
	return true


static func _event_id(d:Dictionary) -> int:
	if d.get("chart",0)==0: return (d.seed/4+d.step)%4
	var rng:=RandomNumberGenerator.new()
	rng.seed=d.seed*337+d.step
	return rng.randi_range(0,STORIES.size()-1)


static func story(d:Dictionary) -> Array:
	match current(d):
		"cache": return ["打捞箱","沉船上最后一只气密箱已打开。浮力有限，只带得走一份。","水密钱筒","收下 90 金币。","应急药柜","复活药、群体回血药各一瓶。"]
		"rest": return ["潜水钟补给","沉入更深的海沟前，值守员向你招手。仅剩一轮补给时间。","进入治疗舱","全队复活，并回复各自 70% 生命。","装满药箱","高级回血药两瓶，复活药一瓶。"]
		"event": return STORIES[_event_id(d)]
	return []


static func decide(t,i:int) -> bool:
	var d:Dictionary=t.dive
	if i not in [0,1]: return false
	match current(d):
		"rest":
			if i==0: _heal(t,70)
			else:
				d.bag.tonic+=2
				d.bag.revive+=1
		"cache":
			if i==0: d.coins+=90
			else:
				d.bag.revive+=1
				d.bag.group+=1
		"event":
			match _event_id(d)*2+i:
				0: _heal(t,35)
				1: d.bag.revive+=1
				2: d.coins+=65
				3:
					d.bag.group+=1
					d.bag.cleanse+=1
				4:
					d.bag.revive+=1
					d.bag.tonic+=1
				5: d.coins+=75
				6: _heal(t,45)
				7:
					d.coins+=55
					d.bag.potion+=1
				8: d.bag.tonic+=2
				9: d.coins+=80
				10:
					_heal(t,30)
					d.bag.potion+=1
				11:
					d.bag.group+=1
					d.bag.revive+=1
				12: d.coins+=95
				13:
					_heal(t,25)
					d.bag.cleanse+=1
				14: _heal(t,50)
				15:
					d.coins+=45
					d.bag.tonic+=1
				16:
					d.bag.revive+=1
					d.bag.cleanse+=1
				17:
					d.coins+=70
					d.bag.potion+=1
				18: d.bag.group+=2
				19:
					_heal(t,20)
					d.coins+=50
				20: d.coins+=85
				21:
					_heal(t,35)
					d.bag.cleanse+=1
				22:
					d.bag.tonic+=1
					d.bag.group+=1
				23:
					d.coins+=60
					d.bag.cleanse+=1
		_: return false
	_next(t)
	return true


static func battle(t,s:Dictionary,bag:Dictionary) -> Dictionary:
	var d:Dictionary=t.dive
	var id:=current(d)
	if id not in ["fight","elite","whale"] or s.has("_dive_paid"): return {}
	if s.get("outcome") not in ["won","lost"] or not t._valid_party(s): return {}
	var depth:int=d.get("difficulty",0)
	if s.get("difficulty",0)!=depth: return {}
	var won:bool=s.outcome=="won"
	var foes:Array=s.teams[1]
	if s.get("winner")!=(0 if won else 1) or s.teams[0].any(func(u):return u.hp>0)!=won: return {}
	if foes.is_empty() or foes.any(func(u):return u.hp>0)==won: return {}
	if id=="whale":
		if not s.get("whale",false) or not s.get("boss",false) or foes[0].id!="whale": return {}
		if int(foes[0].get("level",17))!=[17,19,20][depth]: return {}
	else:
		var expected:=rivals(d)
		if not s.get("trainer",false) or foes.size()!=expected.size(): return {}
		for i in foes.size():
			if foes[i].id!=expected[i].id or foes[i].level!=expected[i].level: return {}
	s._dive_paid=true
	if not won: return end_run(t,"losses")
	for key in PORTIONS: d.bag[key]=clampi(bag.get(key,0),0,d.bag.get(key,0))
	if id=="whale": return end_run(t,"wins")
	for i in t.party.size(): d.hp[i]=s.teams[0][i].hp
	var income:=120 if id=="elite" else 30
	if id=="elite" and "bounty" in d.boons:
		income+=100
		d.bag.tonic+=1
	d.coins+=income
	_next(t)
	return {"summary":"守卫退去   ·   打捞到 %d 金币"%income,"detail":"返回航线，挑选本航次强化"}


static func retreat_amount(d:Dictionary) -> int:
	return int(d.coins) if "lifeline" in d.boons else int(d.coins)/2


static func benefit(d:Dictionary) -> int:
	var bonus:=0
	if "treasure" in d.boons: bonus+=60*d.relics
	if "lifeline" in d.boons: bonus+=30
	if "tithe" in d.boons: bonus+=int(d.coins)/4
	if "cart" in d.boons:
		for count in d.bag.values(): bonus+=int(count)*12
	return bonus


static func end_run(t,outcome:String) -> Dictionary:
	var d:Dictionary=t.dive
	if d.is_empty() or outcome not in ["wins","losses","retreats"]: return {}
	var victory:=outcome=="wins"
	var first:bool=victory and not t.marks.has("dive_whale")
	var stats:Dictionary=t.dive_stats
	var payout:=retreat_amount(d)
	var difficulty:=int(d.get("difficulty",0))
	var extra:=""
	var reward:=""
	if victory:
		stats.best=6
		stats.relics=stats.get("relics",0)+d.relics
		var base:int=d.coins+80+d.relics*30+benefit(d)
		payout=base+base*difficulty/2+(200 if first else 0)
		stats.best_depth=maxi(stats.get("best_depth",0),difficulty)
		if difficulty>0:
			var key:="master_wins" if difficulty==2 else "hard_wins"
			stats[key]=stats.get(key,0)+1
		extra="强化 +%d   ·   难度 +%d"%[benefit(d),base*difficulty/2]
		if first:
			t.marks.dive_whale=true
			reward="首航纪念 · 鲸歌铜章   "
		if t._receive({"net":1,"tonic":1}): reward+="网铃、高级回血药各一"
	stats[outcome]=stats.get(outcome,0)+1
	var amount:=mini(payout,t.MAX_COUNT-t.coins)
	t.grant(amount)
	var title:String={"wins":"鲸歌再起","losses":"救援抵达","retreats":"主动返航"}[outcome]
	var detail:="已完成 %d / 6 段，保留一半打捞金币。"%d.step
	if "lifeline" in d.boons: detail="已完成 %d / 6 段，救援绳索保住了全部打捞金币。"%d.step
	if victory: detail="完成 6 段，带回遗物 %d / 2 件。%s"%[d.relics,reward]
	var report:={"summary":title+"   ·   +%d 金币"%amount,"detail":detail,"run":d.duplicate(true),"won":victory,"paid":amount,"extra":extra}
	t.dive={}
	return report
