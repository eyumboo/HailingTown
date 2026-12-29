extends SceneTree
## 只用内存队伍。专属、觉醒的数值基准独立于招式表，两方都通过 Duel 正式出招。
const Duel := preload("res://battle/duel.gd")
const Growth := preload("res://battle/growth.gd")
const Species := preload("res://battle/species.gd")
const Relay := preload("res://battle/relay.gd")
const Tactics := preload("res://battle/tactics.gd")
const Ultimate := preload("res://battle/ultimate.gd")
const Advice := preload("res://ui/training_advice.gd")
const Forms := preload("res://core/forms.gd")
const Gear := preload("res://core/gear.gd")
const ELEMENTS := ["光","木","光","风","木","火","雷","无","水","土","冰","暗"]
const MELEE := [2,4,7,10]
const STARTS := ["点金雏","莓珠仔","星豆鱼","弓尾豆","雾脚包","爆豆甲","锤头苗","白帆芽","映珠仔","转叶芽","雪眼芽","窥绒球"]
const FINALS := ["回晷琴鸟","聚莓袋鼠","孵日翻车鱼","逐隙弹尾虫","翻斗马勃","焰腹步甲","追闪双髻鲨","留息帆螅","回珠海蝶","回锋露兜树","霜瞳缨鳃虫","归瞳蒲公英"]
var checks := 0
var errors := 0
var fights := 0
var longest := 0


func _initialize() -> void:
	seed(21703)
	for task: Callable in [_families, _training, _signatures, _ultimates, _boundaries, _battles]:
		if task.call() != true: _check(false,"未完成 "+task.get_method())
	print("BLOOM_AUTO games=",fights," longest=",longest)
	print("P25_03 checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _check(ok: bool, why: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors <= 24: printerr("FAIL ",why)


func _unit(id: String, level := 40) -> Dictionary:
	var u := Species.make(id)
	u.level = level
	u.stage = int(level>=10)+int(level>=20)
	u.iv = [1,1,1,1,1,1]
	u["trait"] = {"name":"坚韧"}
	Growth.ensure(u)
	Growth.auto_spend(u)
	u.hp = u.max_hp
	if level >= 5: u.moves.assign([0,1,2,8])
	return u


func _families() -> bool:
	_check(Species.WILD.size()==120 and Species.DATA.size()==122 and Growth.PROFILES.size()==122,"120+2 旧练习独立")
	_check(Forms.IN_FIELD.size()==112 and Ultimate.DATA.size()==120 and Relay.POOLS.size()==120 and Tactics.FAMILY.size()==120,"正式池覆盖")
	_check(Ultimate.info("bud").is_empty() and Relay.pool("bud").is_empty() and Growth.skills(_unit("bud"))[8].name=="芽冠绽放","练习芽冠鹿")
	var names := {}
	var moves := {}
	var forms := {}
	for id: String in Species.WILD:
		var u := _unit(id)
		var info := Ultimate.info(id)
		var skills := Growth.skills(u)
		_check(skills.size()==10 and skills[8].level==5 and skills[8].signature and skills[9].advanced,id+" 十招")
		_check(info.element==u.element and not names.has(info.name) and not moves.has(skills[8].name),id+" 名称、属性")
		names[info.name] = true
		moves[skills[8].name] = true
		for n in Forms.count_for(id):
			var title := Forms.title(id,n)
			_check(not forms.has(title),id+" 形态 "+title)
			forms[title] = true
		var d := Duel.new()
		if not d.start_trainer([u],[_unit("oat")]): return false
		d._battle._bars[0] = 100
		d._battle._ep[0][0] = 5
		var sig: Dictionary = d.options(0)[3]
		var e := d.resolve(0,3)
		_check(sig.enabled and e.signature and e.name==skills[8].name and sig.damage==e.damage and sig.hits==e.hits,id+" 原位专属")
		d._battle._bars[0] = 100
		d.fill_ultimate()
		var cap := d.ultimate()
		e = d.resolve_ultimate()
		_check(cap.enabled and e.family==id and e.name==info.name and e.damage==cap.damage and e.hits==cap.hits,id+" 独立觉醒")
	_check(names.size()==120 and moves.size()==120 and forms.size()==344,"技能与图鉴无重名")
	return true


func _training() -> bool:
	for i in 12:
		var id := "bud%02d"%(i+1)
		_check(Species.WILD[88+i]==id and Forms.IN_FIELD[80+i]==id and Species.DATA[id][1]==ELEMENTS[i],id+" 顺序属性")
		_check(Forms.title(id,0)==STARTS[i] and Forms.title(id,2)==FINALS[i] and Forms.threshold(id,0)==10 and Forms.threshold(id,1)==20,id+" 三阶段")
		var u := _unit(id,1)
		for level in range(1,41):
			u.stage = int(level>=10)+int(level>=20)
			Growth.ensure(u)
			var skills := Growth.skills(u)
			var plan := Advice.plan(u)
			_check(u.level==level and Growth.free_points(u)==0 and u.points.reduce(func(a,b):return a+b)==3*(level-1),id+" 升级点数")
			if level==20: _check(u.points==Growth.ROLES[id].slice(1),id+" 权重")
			_check(Growth.valid_moves(u,plan.moves) and 1 in plan.moves and (8 in plan.moves)==(level>=5),id+" 可用推荐")
			_check(plan.gear.size()==2 and plan.gear[0].id!=plan.gear[1].id and plan.gear.all(func(g):return g.id in Gear.IDS),id+" 可用装备")
			_check((not plan.focus.is_empty())==(level>=5) and (not plan.timing.is_empty())==(level>=15),id+" 时机")
			_check(skills[1].physical==(i+1 in MELEE) and skills[3].physical==skills[8].physical and skills[8].physical==skills[1].physical,id+" 物特一致")
			_check(skills[1].cost==2 and skills[1].tactic in Tactics.TEXT and skills[8].cost==3 and u.talent.enhanced==(level>=30) and skills[8].get("upgraded",false)==(level>=35),id+" 等级效果")
			if level==14:
				var d := Duel.new()
				d.start_trainer([u],[_unit("oat")])
				d._battle._bars[0] = 100
				d.fill_ultimate()
				_check(not d.ultimate().enabled and d.resolve_ultimate().is_empty(),id+" 14 级未解锁")
			Growth.award(u,Growth.needed(level))
		var wild := Duel.new()
		wild.start_wild([_unit("sky01")],id,17,true)
		var caught: Dictionary = wild.snapshot().teams[1][0]
		_check(caught.id==id and caught.level==17 and caught.rare and caught.hp==caught.max_hp,id+" 珍稀野生")
		var pool := Relay.pool(id)
		_check(pool.size()==3 and Relay.selected(u)==pool[0],id+" 接力池")
		for key in pool:
			u.relay = key
			var d := Duel.new()
			if not d.start_trainer([u,_unit("tide")],[_unit("ember")]): return false
			d._battle._bars[0] = 100
			var relay := d.special("relay",1)
			_check(relay.enabled and relay.relay==key and relay.cost==2 and d.resolve_special("relay",1).kind=="relay",id+" 接力 "+key)
			var after := d.snapshot()
			_check(after.active[0]==1 and after.teams[0][0].ep==0 and after.relay_used[0][0],id+" 接力支付")
	return true


## 固定中性靶、同攻防与 400 生命，条件改变后可直接逐段验算。无装备加成。
func _fixture(n: int, side: int, ep: int, bar: int, level := 20, gear := "") -> Duel:
	var lead := _unit("bud%02d"%n,level)
	var bench := _unit("reed",20)
	bench.hp = 1
	var down := _unit("ex45",20)
	down.hp = 0
	var party := [lead,bench,down]
	var rival := _unit("ex50",40)
	rival.moves.assign([0,1,2,3])
	rival.gear = gear
	var d := Duel.new()
	d.start_trainer(party if side==0 else [rival],[rival] if side==0 else party)
	d._battle._bars[side] = 100
	d._battle._bars[1-side] = bar
	d._battle._ep[side][0] = ep
	var user: Dictionary = d._teams[side][0]
	var foe: Dictionary = d._teams[1-side][0]
	user.stats[1] = 80
	user.stats[3] = 80
	foe.stats[2] = 80
	foe.stats[4] = 80
	user.max_hp = 400
	user.hp = 200
	foe.max_hp = 400
	foe.hp = 400
	return d


func _cast(d: Duel, side: int, ult: bool) -> Dictionary:
	if ult: d.fill_ultimate(side)
	var before := d.snapshot()
	var rng := d.rng.state
	var move: Dictionary = d.ultimate(side) if ult else d.options(side)[3]
	var again: Dictionary = d.ultimate(side) if ult else d.options(side)[3]
	var tag: String = move.name+"／"+str(side)
	_check(move.enabled and move==again and d.snapshot()==before and d.rng.state==rng,tag+" 纯预览")
	var event := d.resolve_ultimate(side) if ult else d.resolve(side,3)
	var after := d.snapshot()
	_check(event.name==move.name and event.hits==move.hits and event.damage==move.damage and event.heal==move.heal,tag+" 实际效果")
	_check(after.teams[side][0].hp==before.teams[side][0].hp+move.heal and after.teams[1-side][0].hp==before.teams[1-side][0].hp-move.damage,tag+" 实扣实回")
	_check(after.teams[side][0].ep==before.teams[side][0].ep-move.cost+move.get("ep_gain",0) and after.turns==before.turns+1,tag+" 扣费一次")
	if ult: _check(after.charge[side]==0 and event.ultimate,tag+" 觉醒归零")
	else: _check(event.signature and event.shield==move.shield,tag+" 专属护体")
	if side==0 and move.has("forecast"): _check(move.forecast==d.forecast(-1,false),tag+" 预告顺序")
	_check((d.resolve_ultimate(side) if ult else d.resolve(side,3)).is_empty() and after==d.snapshot(),tag+" 不可重入")
	return event


func _signatures() -> bool:
	# 阈值两侧分别使用 3/4 EP、50/51 行动条，附加满 EP 及 35 级后动态威力检查。
	const LOW := [34,36,32,49,32,36,34,33,34,36,55,30]
	const HIGH := [34,36,41,33,32,43,56,33,34,36,33,36]
	const HITS := [1,2,1,1,1,2,2,1,2,3,1,1]
	const HEAL := [17,16,0,0,0,0,0,0,0,9,0,12]
	for n in range(1,13):
		for side in 2:
			for high in [false,true]:
				var d := _fixture(n,side,4 if high else 3,51 if high else 50)
				var owner: Dictionary = d._teams[side][0]
				if high: owner.hp = 201
				if n==8 and high: owner.guard = true
				var e := _cast(d,side,false)
				var tag := "专属 %d 高档=%s"%[n,high]
				_check(e.damage==(HIGH if high else LOW)[n-1] and e.hits==(1 if n==6 and high else HITS[n-1]),tag+" 伤害段数 "+str(e.damage))
				_check(e.heal==(0 if high and n in [2,12] else HEAL[n-1]),tag+" 回收")
				var bars := d._battle.state()
				_check(bars.ep[side][0]==(3 if n==8 and high else int(high)) and owner.guard==(n==8),tag+" 防御节能")
				_check(bars.bars[side]==(12 if n==9 else 0),tag+" 回珠追风")
				var retreat := (25 if n==5 else 30) if high and n in [5,11] else 0
				_check(bars.bars[1-side]==(51 if high else 50)-retreat,tag+" 震退")
				_check(d._tactics.effects[1-side].has("灼伤")==(n==5 and not high),tag+" 留雾")
		var fresh := _fixture(n,0,5,80,34)
		var plus := _fixture(n,0,5,80,35)
		var power: int = fresh.options(0)[3].power
		_check(plus.options(0)[3].power==roundi(power*1.2) and _cast(plus,0,false).upgraded,"每段仅强化一次 "+str(n))
		if n==3: _check(power==50,"满能聚星")
	return true


func _ultimates() -> bool:
	const LOW := [66,75,92,106,70,87,74,0,80,75,122,66]
	const HIGH := [66,75,97,77,70,96,129,0,80,101,73,90]
	const HITS := [1,3,1,1,1,3,2,1,2,3,1,2]
	const HEAL := [64,60,0,0,0,0,0,64,0,0,0,23]
	for n in range(1,13):
		for side in 2:
			for high in [false,true]:
				var d := _fixture(n,side,4 if high else 3,75 if high else 50,15)
				var team: Array = d._teams[side]
				if high and n in [7,12]: d._tactics.effects[1-side]["破绽"] = 2
				if high and n==10: d._teams[1-side][0].hp = 200
				var e := _cast(d,side,true)
				var tag := "终极 %d 高档=%s"%[n,high]
				var hits: int = {6:1,7:3}.get(n,HITS[n-1]) if high else HITS[n-1]
				_check(e.hits==hits and e.damage==(HIGH if high else LOW)[n-1],tag+" 实伤段数 "+str(e.damage))
				_check(e.heal==(32 if high and n==12 else HEAL[n-1]),tag+" 实回 "+str(e.heal))
				var state := d._battle.state()
				_check(state.bars[side]=={1:30,5:20}.get(n,0),tag+" 己方行动条")
				var push := 45 if n==5 else (60 if n==11 and high else 0)
				_check(state.bars[1-side]==(75 if high else 50)-push,tag+" 敌方行动条")
				_check(state.ep[side][0]==(5 if n==9 else (4 if high else 3)),tag+" 回能上限")
				if n==8:
					_check(team[0].guard and d._tactics.effects[side]["护盾"]==32 and team[1].hp==1+roundi(team[1].max_hp*.16) and team[2].hp==0,tag+" 仅保护存活伙伴")
				if high and n in [7,12]: _check(d._tactics.effects[1-side]["破绽"]==1,tag+" 多段只扣一次状态")
	return true


func _boundaries() -> bool:
	for ult in [false,true]:
		var d := _fixture(6,0,4,50)
		d._teams[1][0].guard = true
		_check(_cast(d,0,ult).damage==(96 if ult else 43),"合膛破防")
		d = _fixture(4,0,3,50)
		d._teams[1][0].guard = true
		_check(_cast(d,0,ult).damage==(39 if ult else 17),"防御关闭孤立")
		for n in [5,11]:
			d = _fixture(n,0,3,90,20,"anchor")
			var e := _cast(d,0,ult)
			_check(e.damage>0 and d._battle.state().bars[1]==90,"定锚免疫震退")
		for n in [1,2,5,9,10,11,12]:
			d = _fixture(n,0,3,90)
			d._tactics.effects[1]["护盾"] = 500
			var e := _cast(d,0,ult)
			_check(e.damage==0 and e.heal==0 and not e.has("tactic") and d._battle.state().bars==[0,90] and d._battle.state().ep[0][0]==(3 if ult else 0),"护盾全吸收 "+str(n))
	var d := _fixture(5,0,3,40,20,"pearl")
	_cast(d,0,false)
	_check(not d._tactics.effects[1].has("灼伤"),"净化灼伤")
	d = _fixture(8,0,1,80)
	_check(not d.options(0)[3].enabled and d.resolve(0,3).is_empty(),"无护体且能量不足")
	d._teams[0][0].guard = true
	_check(_cast(d,0,false).shield and d._battle.state().ep[0][0]==0,"1 EP 续守")
	for n in [7,12]:
		d = _fixture(n,0,5,50)
		_check(d.resolve(0,1).tactic=="破绽" and d._tactics.effects[1]["破绽"]==2,"电印及探影起手")
		d._battle._bars[0] = 100
		_check(_cast(d,0,true).damage==(129 if n==7 else 90),"起手接觉醒")
	return true


func _battles() -> bool:
	for n in range(1,13):
		var id := "bud%02d"%n
		var lead := _unit(id)
		lead.rare = true
		lead.moves.assign(Advice.plan(lead).moves)
		for hard in [false,true]:
			for part in 3:
				var d := Duel.new()
				if not d.start_orchid_boss([lead],hard) or not d.select_part(part): return false
				d._battle._bars[0] = 100
				d._battle._ep[0][0] = 5
				d.fill_ultimate()
				var hp: int = d._boss.parts[part].hp
				var move := d.ultimate()
				var e := d.resolve_ultimate()
				_check(e.ultimate and e.damage==move.damage and hp-d._boss.parts[part].hp==e.damage,id+" 双生兰三部位")
		for level in [15,20,25,35,40]:
			var a := _unit(id,level)
			var b := _unit("sky%02d"%n,level)
			for contender in [a,b]: contender.moves.assign(Advice.plan(contender).moves)
			for foe in [a,b]:
				_check(_fight(a,foe)>=0,id+" 自动战收束 "+foe.id+" Lv."+str(level))
	if "--pairings" in OS.get_cmdline_user_args():
		for level in [17,40]:
			var team := []
			for id in Species.WILD:
				var unit := _unit(id,level)
				unit.moves.assign(Advice.plan(unit).moves)
				team.append(unit)
			var wins := {}
			for i in range(88,100):
				var id: String = team[i].id
				wins[id] = 0
				for j in 88:
					for s in 2:
						var winner := _fight(team[i] if s==0 else team[j],team[j] if s==0 else team[i])
						_check(winner>=0,"%s 对 %s Lv.%d 先后 %d"%[id,team[j].id,level,s])
						if winner==s: wins[id] += 1
			print("PAIRINGS level=",level," wins/176=",wins)
	return true


func _fight(a: Dictionary,b: Dictionary) -> int:
	var d := Duel.new()
	if not d.start_trainer([a],[b]): return -1
	for turn in 360:
		if d._winner!=-1: break
		var side := -1
		for tick in 100:
			side = d.tick()
			if side>=0: break
		if side<0 or d.resolve_auto(side).is_empty(): return -1
	fights += 1
	longest = maxi(longest,d._turns)
	if d.tick()!=-1 or not d.resolve_auto().is_empty(): return -1
	return d._winner
