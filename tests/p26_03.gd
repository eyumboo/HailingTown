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
const ELEMENTS := ["火","土","暗","无","土","水","木","冰","风","雷","火","光","暗","无","水","火","风","雷","暗","光"]
const MELEE := [1,2,4,5,9,13,15,16,18,20]
const STARTS := ["炭鳞仔","卷盾虫","泪籽","步尖仔","小角桩","露罐芽","绢叶苞","凉囊兽","羽签雀","电豆蚤","火捻果","晃点雏","影斑仔","签纹仔","坠鳍仔","烛剪鹳","梦泡仔","五曜星螳","漏沙耳","冠芯仔"]
const FINALS := ["日冕巨蜥","回锋球潮虫","哀歌蓑蛾","无迹跳羚","崩岩角犀","还潮瓶草","环生王莲","冰醅蜜獾","归翎蓝鹊","轰电跳蛛","连焰地葫芦","交辉猎隼","跃影薮猫","三彩扇尾貂","归港砣鲸","烛剪鹳","渡梦长鼻貘","五曜星螳","逆砂灵狐","王冠穿山甲"]
var checks := 0
var errors := 0
var fights := 0
var longest := 0


func _initialize() -> void:
	seed(21803)
	for task: Callable in [_families, _training, _signatures, _ultimates, _charges, _boundaries, _battles]:
		if task.call() != true: _check(false,"未完成 "+task.get_method())
	print("AMBER_AUTO games=",fights," longest=",longest)
	print("P26_03 checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _check(ok: bool, why: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors <= 24: printerr("FAIL ",why)


func _unit(id: String, level := 40) -> Dictionary:
	var u := Species.make(id)
	u.level = level
	u.stage = 0
	for step in Forms.sequence(id):
		var gate := Forms.threshold(id,step.from)
		if gate>0 and level>=gate: u.stage = step.to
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
	var count := 0
	for i in 20:
		var id := "sun%02d"%(i+1)
		var story := i+1 in [15,19]
		var single := i+1 in [16,18]
		var stages := 1 if single else (2 if story else 3)
		count += stages
		_check(Species.WILD[100+i]==id and Forms.IN_FIELD[92+i]==id and Species.DATA[id][1]==ELEMENTS[i],id+" 顺序属性")
		_check(Forms.count_for(id)==stages and Forms.title(id,0)==STARTS[i] and Forms.title(id,stages-1)==FINALS[i],id+" 形态首尾")
		_check(story==(id in Forms.AWAKEN) and Forms.threshold(id,0)==(10 if stages==3 else 0) and Forms.threshold(id,1)==(20 if stages==3 else 0),id+" 门槛")
		_check(Forms.crystal_level(id,0)==(8 if stages==3 else 0) and Forms.crystal_level(id,1)==(18 if stages==3 else 0),id+" 潮晶")
		var u := _unit(id,1)
		for level in range(1,41):
			for step in Forms.sequence(id):
				var gate := Forms.threshold(id,step.from)
				if gate>0 and level>=gate: u.stage = step.to
			Growth.ensure(u)
			_check(u.stage==(int(level>=10)+int(level>=20) if stages==3 else 0) and u.name==Forms.title(id,u.stage),id+" 逐级形态")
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
		if i<14:
			var wild := Duel.new()
			wild.start_wild([_unit("sky01")],id,17,true)
			var caught: Dictionary = wild.snapshot().teams[1][0]
			_check(caught.id==id and caught.level==17 and caught.rare and caught.hp==caught.max_hp,id+" 珍稀野生")
		if single or story:
			var origin: Array = u.stats.duplicate()
			u.stage = 99
			Growth.ensure(u)
			_check(u.stage==stages-1 and u.name==FINALS[i] and u.max_hp==origin[0]+(18 if story else 0) and u.speed==origin[5]+(2 if story else 0),id+" 形态封顶")
			for j in range(1,5): _check(u.stats[j]==origin[j]+(6 if story else 0),id+" 觉醒数值")
		for stage in stages:
			for rare in [false,true]:
				var lead := u.duplicate(true)
				lead.rare = rare
				lead.stage = stage
				lead.moves.assign(Advice.plan(lead).moves)
				var battle := Duel.new()
				_check(battle.start_trainer([lead],[_unit("sky07")]),id+" 形态参战")
				var actor: Dictionary = battle.snapshot().teams[0][0]
				_check(actor.stage==stage and actor.rare==rare and actor.art==Forms.art(id,stage) and actor.name==Forms.title(id,stage),id+" 形态和珍稀保留")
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
	_check(count==54,"新增 54 阶段")
	return true


## 固定中性靶、同攻防与 400 生命，条件改变后可直接逐段验算。无装备加成。
func _fixture(n: int, side: int, ep: int, bar: int, level := 20, gear := "") -> Duel:
	var lead := _unit("sun%02d"%n,level)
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
	# 恰好落在阈值及超过阈值两组，防御采用出手前状态。
	const LOW :=  [32,32,33,36,34,32,35,32,24,31,36,32,34,33,34,36,34,52,34,31]
	const HIGH := [48,32,33,45,46,32,35,52,48,49,36,44,42,33,34,60,34,42,34,31]
	const HITS := [1,2,1,3,1,1,1,1,2,1,3,1,1,1,1,2,2,1,2,1]
	for n in range(1,21):
		for side in 2:
			for high in [false,true]:
				var bar := (75 if high else 74) if n==17 else (51 if high else 50)
				var ep := 4 if high else 3
				var d := _fixture(n,side,ep,bar)
				var user: Dictionary = d._teams[side][0]
				var foe: Dictionary = d._teams[1-side][0]
				if n==4: user.speed = foe.speed+int(high)
				if n==5: user.guard = high
				if n==6 and high: user.hp = 201
				if n==13: foe.hp = 200 if high else 201
				if n==20: foe.guard = true
				if high and n in [1,8,9,10,12,16,18]: user.amber_charge = 1 if n in [12,16,18] else 2
				if high and n in [15,19]: user.stage = 1
				var e := _cast(d,side,false)
				var tag := "专属 %d 高档=%s 侧=%d"%[n,high,side]
				var hits: int = {9:4,12:2,18:2}.get(n,HITS[n-1]) if high else HITS[n-1]
				_check(e.damage==(HIGH if high else LOW)[n-1] and e.hits==hits,tag+" 实伤段数 "+str(e.damage))
				var heal := 8 if high else 16
				_check(e.heal=={6:heal,19:7 if high else 0}.get(n,0),tag+" 回流")
				var state := d._battle.state()
				var retreat: int = {3:28 if high else 18,5:18,14:25 if high else 0,15:30 if high else 20,17:35 if high else 0}.get(n,0)
				_check(state.bars[side]==(12 if n==19 else 0) and state.bars[1-side]==bar-retreat,tag+" 行动条")
				_check(state.ep[side][0]==ep-(2 if n==13 and high else 3),tag+" 实付")
				_check(e.shield==((n==7 and high) or (n==14 and not high)),tag+" 防御")
				var shield: int = d._tactics.effects[side].get("护盾",0)
				_check(shield==(10 if n==2 or (n==7 and not high) else 0),tag+" 护盾")
				_check(d._tactics.effects[1-side].has("灼伤")==(n==11) and d._tactics.effects[1-side].has("破绽")==(n==20),tag+" 战术")
		var plain := _fixture(n,0,5,80,34)
		var plus := _fixture(n,0,5,80,35)
		var power: int = plain.options(0)[3].power
		_check(plus.options(0)[3].power==roundi(power*1.2) and _cast(plus,0,false).upgraded,"强化一次 "+str(n))
		if n==14: _check(power==48 and _cast(plain,0,false).damage==48,"满能红签")
	return true


func _ultimates() -> bool:
	const LOW :=  [76,74,72,84,68,69,0,75,66,74,84,78,76,72,72,78,65,90,72,72]
	const HIGH := [104,74,72,84,68,69,0,105,110,104,84,98,104,102,72,102,65,90,72,115]
	const HITS := [1,2,1,4,1,1,1,1,3,1,4,2,1,1,1,1,1,5,2,1]
	for n in range(1,21):
		for side in 2:
			for high in [false,true]:
				var ep := 5 if high else 2
				var d := _fixture(n,side,ep,75,15)
				var team: Array = d._teams[side]
				var foe: Dictionary = d._teams[1-side][0]
				if n in [8,11,16]: foe.guard = true
				if high and n in [1,8,9,10,12,16,18]: team[0].amber_charge = 1 if n in [12,16] else 2
				if high and n in [15,19]: team[0].stage = 1
				team[0].rare = high
				if high and n==20: d._tactics.effects[1-side]["破绽"] = 2
				if n==13: foe.hp = 200 if high else 201
				var e := _cast(d,side,true)
				var tag := "终极 %d 高档=%s 侧=%d"%[n,high,side]
				_check(e.damage==(HIGH if high else LOW)[n-1] and e.hits==(5 if high and n==9 else HITS[n-1]),tag+" 实伤段数 "+str(e.damage))
				_check(e.heal=={6:24,7:80,19:18 if high else 0}.get(n,0),tag+" 回收")
				_check(not team[0].has("amber_charge"),tag+" 消耗蓄力")
				_check(e.rare==high and e.form_stage==team[0].stage,tag+" 出手外观")
				if n==14: _check(e.cue==("红签" if high else "蓝签"),tag+" 三彩对应")
				var state := d._battle.state()
				_check(state.bars[side]=={4:20,15:33 if high else 18,17:35,19:30}.get(n,0),tag+" 己方行动条")
				_check(state.bars[1-side]==75-{5:32,15:35,17:40,20:30}.get(n,0),tag+" 对手行动条")
				_check(state.ep[side][0]==mini(5,ep+{6:1,14:2}.get(n,0)),tag+" 能量上限")
				_check(d._tactics.effects[side].get("护盾",0)=={2:40,5:36,7:50}.get(n,0),tag+" 保护")
				if n==3:
					_check(foe.get("seal","")=="roots",tag+" 束缚")
					d._battle._bars[1-side] = 100
					var moves := d.options(1-side).filter(func(x):return x.enabled)
					_check(moves.size()==1 and moves[0].kind=="guard",tag+" 只留防御")
					_check(not d.resolve(1-side,2).is_empty() and not foe.has("seal"),tag+" 束缚解除")
				if n==6: _check(e.ep_gains[1]==1 and e.ep_gains[2]==0,tag+" 后备回能")
				if n==7: _check(team[1].hp==1+roundi(team[1].max_hp*.2) and team[2].hp==0,tag+" 不复活")
				if high and n==20: _check(d._tactics.effects[1-side]["破绽"]==1,tag+" 不重扣")
	for ep in [3,4]:
		var d := _fixture(14,0,ep,75)
		var e := _cast(d,0,true)
		_check(e.cue=="金签" and e.ward_value==40 and d._battle.state().ep[0][0]==ep,"中档金签")
	return true


func _ready_again(d: Duel, ep:=5) -> void:
	d._battle._bars[0] = 100
	d._battle._ep[0][0] = ep


func _charges() -> bool:
	# 每轮由正式行动攒层，连续预览不触发加层。终极技和专属都以实际消耗为准。
	for n in [1,8,9,10,12,16]:
		for ult in [false,true]:
			var d := _fixture(n,0,5,50)
			var u: Dictionary = d._teams[0][0]
			var initial := d.snapshot()
			d.options(0)
			_check(d.snapshot()==initial and not u.has("amber_charge"),"预览不积层")
			if n==16:
				_check(_cast(d,0,false).damage==36,"烛剪首击")
			else:
				for j in 3:
					_ready_again(d)
					var e := d.resolve(0,2 if n==8 else 0)
					var cap := 1 if n==12 else 2
					_check(not e.is_empty() and u.get("amber_charge",0)==mini(j+1,cap),"实战攒层 %d 第%d次"%[n,j+1])
			var label: String = Tactics.CHARGE_NAMES[u.id]+str(u.amber_charge)
			_check(label in d._tactics.labels(0,u,true),"实战标记 "+label)
			_ready_again(d,0)
			var before := d.snapshot()
			_check(d.resolve(0,3).is_empty() and d.snapshot()==before and u.has("amber_charge"),"不能支付不消费")
			var snapshot := u.duplicate(true)
			Growth.ensure(snapshot)
			_check(not snapshot.has("amber_charge") and u.has("amber_charge"),"捕获、存储清理")
			var retry := Duel.new()
			_check(retry.start_trainer([u],[_unit("tide")]) and not retry._teams[0][0].has("amber_charge") and u.has("amber_charge"),"再战清理")
			_ready_again(d)
			var result := _cast(d,0,ult)
			var expect := {1:104,8:105,9:110,10:104,12:98,16:102} if ult else {1:48,8:52,9:48,10:49,12:44,16:60}
			_check(result.damage==expect[n] and not u.has("amber_charge"),"消耗层数 %d %s"%[n,ult])
	var d := _fixture(18,0,5,50)
	var owner: Dictionary = d._teams[0][0]
	for i in 6:
		_ready_again(d)
		var phase := i%5
		var label: String = "星曜·"+Tactics.ORBITS[phase]
		_check(label in d._tactics.labels(0,owner,true),"五曜状态 "+label)
		var e := _cast(d,0,false)
		_check(e.damage==[52,42,31,31,31][phase] and e.heal==(14 if phase==2 else 0) and e.shield==(phase==3) and d._battle.state().bars[0]==(12 if phase==4 else 0),"五曜阶段 "+str(i))
		_check(owner.get("amber_charge",0)==(i+1)%5,"轮转一次")
	_ready_again(d)
	_check(_cast(d,0,true).hits==5 and not owner.has("amber_charge"),"五曜合轨归零")
	d = _fixture(9,0,5,50)
	d.resolve(0,0)
	_ready_again(d)
	_check(d.resolve(0,4,1).get("kind","")=="switch" and not d._teams[0][1].has("amber_charge"),"换人不继承散羽")
	_ready_again(d)
	_check(d.resolve(0,4,0).get("kind","")=="switch" and d._teams[0][0].get("amber_charge",0)==1,"换回保留个人散羽")
	_ready_again(d)
	_check(_cast(d,0,false).hits==3,"收回前次羽毛")
	for n in [9,10,12]:
		d = _fixture(n,0,5,50)
		d._tactics.effects[1]["护盾"] = 500
		_check(d.resolve(0,0).damage==0 and not d._teams[0][0].has("amber_charge"),"零实伤不累积命中")
	d = _fixture(10,0,5,50)
	for i in 3:
		_ready_again(d)
		_check(_cast(d,0,false).damage==[31,31,49][i] and d._teams[0][0].get("amber_charge",0)==(i+1)%3,"电珠本招也充能")
	d = _fixture(1,0,5,50,5)
	_check(d.resolve(0,2).kind=="guard" and d._teams[0][0].get("amber_charge",0)==1,"未到终极等级已可蓄怒")
	return true


func _boundaries() -> bool:
	for ult in [false,true]:
		for n in ([3,5,15,17,20] if ult else [3,5,14,15,17]):
			var d := _fixture(n,0,4,90,20,"anchor")
			_check(_cast(d,0,ult).damage>0 and d._battle.state().bars[1]==90,"定锚免疫震退 "+str(n))
		for n in range(1,21):
			if ult and n==7: continue
			var d := _fixture(n,0,3,90)
			d._tactics.effects[1]["护盾"] = 500
			var e := _cast(d,0,ult)
			_check(e.damage==0 and e.heal==0 and not e.has("tactic") and not d._teams[1][0].has("seal") and d._battle.state().bars==[0,90] and d._battle.state().ep[0][0]==(3 if ult else 0),"护盾全吸收 %d %s"%[n,ult])
	var d := _fixture(11,0,3,40,20,"pearl")
	_cast(d,0,false)
	_check(not d._tactics.effects[1].has("灼伤"),"净化灼伤")
	d = _fixture(20,0,3,90)
	_check(_cast(d,0,false).tactic=="破绽","环城铺垫")
	_ready_again(d)
	_check(_cast(d,0,true).damage==115,"琥珀合围追击")
	d = _fixture(13,0,2,75)
	d._teams[1][0].hp = 201
	_check(not d.options(0)[3].enabled and d.resolve(0,3).is_empty(),"差一点到半血仍需三点")
	d._teams[1][0].hp = 200
	_check(_cast(d,0,false).damage==42 and d.snapshot().teams[0][0].ep==0,"恰好半血两点扑袭")
	d = _fixture(3,0,4,80)
	d._moves[1][0][2] = d._moves[1][0][1].duplicate()
	var saved: Array = d._moves[1][0].duplicate(true)
	_cast(d,0,true)
	d._battle._bars[1] = 100
	_check(d.resolve(1,2).kind=="guard" and d._moves[1][0]==saved,"未带防御时借用一回合")
	d = Duel.new()
	_check(d.start_hour_boss([_unit("sun13",20)]) and d.select_part(1),"噬时沙龙沙漏")
	_ready_again(d)
	d.fill_ultimate()
	var glass: Dictionary = d._boss.parts[1]
	glass.hp = floori(glass.max_hp*.5)+1
	_check(d.options(0)[3].cost==3 and not d.ultimate().has("extra"),"沙漏高于半血")
	glass.hp -= 1
	_check(d.options(0)[3].cost==3 and d.ultimate().get("extra",0)==28,"扑袭看本体，终极追击看部位")
	return true


func _battles() -> bool:
	for n in range(1,21):
		var id := "sun%02d"%n
		var lead := _unit(id)
		lead.rare = true
		lead.moves.assign(Advice.plan(lead).moves)
		for boss in ["start_orchid_boss","start_hour_boss"]:
			for hard in [false,true]:
				for part in 3:
					for ult in [false,true]:
						var d := Duel.new()
						if not d.call(boss,[lead],hard) or not d.select_part(part): return false
						d._battle._bars[0] = 100
						d._battle._bars[1] = 89
						d._battle._ep[0][0] = 5
						d.fill_ultimate()
						var hp: int = d._boss.parts[part].hp
						var move: Dictionary = d.ultimate() if ult else d.options(0)[3]
						var e := d.resolve_ultimate() if ult else d.resolve(0,3)
						_check(e.get("ultimate",false)==ult and e.damage==move.damage and hp-d._boss.parts[part].hp==e.damage,"%s %s 部位 %d"%[id,boss,part])
						if n==3 and ult:
							_check(not d._teams[1][0].has("seal") and move.get("shift",0)==-45,id+" 首领不封招")
						if boss=="start_hour_boss":
							_check(d._boss.body.id=="hour" and d._boss.body.name=="噬时沙龙",id+" 噬时沙龙")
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
				if id in Forms.AWAKEN and level==40:
					unit.stage = Forms.count_for(id)-1
					Growth.ensure(unit)
					unit.hp = unit.max_hp
				unit.moves.assign(Advice.plan(unit).moves)
				team.append(unit)
			var wins := {}
			for i in range(100,120):
				var id: String = team[i].id
				wins[id] = 0
				for j in 100:
					for s in 2:
						var winner := _fight(team[i] if s==0 else team[j],team[j] if s==0 else team[i])
						_check(winner>=0,"%s 对 %s Lv.%d 先后 %d"%[id,team[j].id,level,s])
						if winner==s: wins[id] += 1
			print("PAIRINGS level=",level," wins/200=",wins)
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
