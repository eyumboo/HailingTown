extends SceneTree
## 委托财政、跨存档补发和全套装备来源。真实的战斗、按键与大地图由 p11_tour 另测。
const Jobs = preload("res://core/commissions.gd")
const Journey = preload("res://core/journey.gd")
const Gear = preload("res://core/gear.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Duel = preload("res://battle/duel.gd")
const Teams = preload("res://battle/field_teams.gd")
var checks:=0
var errors:=0


func _check(v:bool,label:String)->void:
	checks+=1
	if not v:
		errors+=1
		push_error("P11_JOBS "+label)


func member(id:String,level:int) -> Dictionary:
	var u:=Species.make(id)
	u.iv=[2,2,2,2,2,2]
	u["trait"]={"name":"强力"}
	Growth.ensure(u)
	while u.level<level: Growth.award(u,Growth.needed(u.level))
	if level>=5: Growth.equip(u,3,8)
	return u


func _match(j:Journey, id:String) -> void:
	var d:=Duel.new()
	if id=="crab": d.start_boss(j.party,true)
	else: d.start_trainer(j.party,Teams.team(id))
	for frame in 5000:
		if d.outcome!="": break
		var side:=d.tick()
		if side<0: continue
		var pick:=0
		if side==1: pick=d.choose_ai()
		else:
			var snap:=d.snapshot()
			if snap.boss: d.select_part(2 if snap.parts[2].hp>0 else (1 if snap.parts[1].hp>0 else 0))
			var moves:=d.options(0)
			for i in 4:
				if moves[i].enabled and moves[i].get("damage",0)>moves[pick].get("damage",0): pick=i
		_check(not d.resolve(side,pick).is_empty(),"出招 "+id)
	var record:=d.snapshot()
	record.contest_id=id
	_check(record.outcome=="won" and j.finish_extra(record,id)!="","实战 "+id)
	var before:=j.coins
	_check(Jobs.settlement(j,record)!="" and j.coins>before,"胜利金币")
	before=j.coins
	_check(Jobs.settlement(j,record)=="" and j.coins==before,"同一行动不可重复触发")


func _cycle(hero:String) -> void:
	var j:=Journey.new()
	j.hero=hero
	j.file_path="user://jobs-%d-%d-%s.json"%[OS.get_process_id(),Time.get_ticks_usec(),hero]
	_check(j.coins==120 and j.marks.is_empty(),"初始状态")
	for id in Jobs.IDS:
		_check(Jobs.act(j,id)=="" and j.tracked=="","登记前锁定 "+id)
	Jobs.meet(j,"station")
	for id in Jobs.CLASSIC:
		_check(Jobs.status(j,id)=="可接取" and Jobs.act(j,id)!="" and j.tracked==id,"登记与追踪 "+id)
	var before:=j.coins
	_check(not j.buy_gear("feather") and j.coins==before and not j.buy_gear("fin"),"余额和非卖品")
	_check(j.buy_gear("fang") and j.wear(j.party[0],"fang") and j.coins==20,"购买穿戴")
	_check(Jobs.count(j,"dress")==1,"装备委托")
	Jobs.act(j,"dress")
	Jobs.inspect(j,"herb3")
	Jobs.inspect(j,"letter")
	_check(Jobs.count(j,"mail")==1,"先拿到信")
	for actor in Jobs.SPECIAL:
		var key:=Jobs.meet(j,actor)
		_check(Jobs.status(j,key)=="可接取","发现 "+key)
		Jobs.act(j,key)
	_check(Jobs.count(j,"mail")==2 and Jobs.count(j,"glow")==0,"不误认首发")
	for id in ["herb1","herb2","buoy2","buoy1","buoy3","rune1","rune3"]:
		Jobs.inspect(j,id)
	_check(not j.marks.has("rune1") and not j.marks.has("rune3"),"错序重置")
	for i in range(1,4): Jobs.inspect(j,"rune"+str(i))
	for box in Jobs.TREASURE:
		before=j.coins
		Jobs.inspect(j,box)
		Jobs.inspect(j,box)
		_check(j.coins==before+Jobs.TREASURE[box][0],"一次性宝藏 "+box)
	_check(j.save(),"途中特殊委托存档")
	var loaded:=Journey.new()
	loaded.restore(j.file_path)
	_check(loaded.loaded and loaded.tracked==j.tracked and loaded.marks==j.marks and loaded.hero==hero,"恢复跟踪")
	j=loaded
	j.party=[member("spark",16),member("oat",16),member("tide",16)]
	j.storage=[member("lamp",10)]
	j.collect_evolutions()
	j.heal()
	j.boss_won=true
	j.trainer_won=true
	j.vault.bell_a=true
	j.vault.bell_b=true
	j.vault.elite=true
	j.vault.boss=true
	j.records.turtle=1
	_match(j,"shore")
	_match(j,"crab")
	_check(j.marks.has("wave_won") and j.marks.has("trio_won"),"指定属性与少人队胜利")
	_check(j.withdraw(0) and j.lead(3),"灯囊螺家族领队")
	Jobs.meet(j,"child")
	for family in ["reed","oat","lamp"]: j.marks["watch_"+family]=true
	for id in Jobs.IDS:
		if id=="dress": continue
		_check(Jobs.status(j,id)=="可领取","完成 "+id)
		before=j.coins
		Jobs.act(j,id)
		Jobs.act(j,id)
		_check(j.coins==before+Jobs.JOBS[id][5] and Jobs.status(j,id)=="已完成","只发一次 "+id)
	for k in range(10,20):
		var item:String=Gear.IDS[k]
		_check(j.gear_bag.get(item,0)==1 and j.wear(j.party[1],item),"来源 "+item)
	before=j.coins
	_check(Jobs.sync_rewards(j)=="" and j.coins==before and j.gear_bag.size()==9,"补发不重复")
	_check(j.save(),"全部委托保存")
	loaded=Journey.new()
	loaded.restore(j.file_path)
	_check(loaded.loaded and loaded.gear_bag==j.gear_bag and loaded.party[1].gear==j.party[1].gear and Jobs.sync_rewards(loaded)=="","重读装备")
	for id in Jobs.IDS:
		_check(Jobs.status(loaded,id)=="已完成" and Jobs.act(loaded,id)=="" and loaded.coins==j.coins,"永久结算 "+id)


func _initialize() -> void:
	seed(2400)
	_cycle("a1")
	_cycle("c2")
	var j:=Journey.new()
	for id in Species.WILD.slice(0,21): j.storage.append(member(id,1))
	_check(not Jobs.sync_rewards(j).is_empty() and j.coins==680,"图鉴一次跨过四档")
	_check(Jobs.sync_rewards(j)=="" and j.coins==680,"图鉴不重复")
	for id in Species.WILD.slice(21,58): j.storage.append(member(id,1))
	_check(not Jobs.sync_rewards(j).is_empty() and j.coins==2030,"补齐 58 族再领三档")
	_check(Jobs.sync_rewards(j)=="" and j.coins==2030,"全部七档不重复")
	for id in Species.WILD.slice(58,68): j.storage.append(member(id,1))
	_check(not Jobs.sync_rewards(j).is_empty() and j.coins==2710 and Jobs.sync_rewards(j).is_empty(),"遗湾 68 族奖励只发一次")
	for id in Species.WILD.slice(68,88): j.storage.append(member(id,1))
	_check(not Jobs.sync_rewards(j).is_empty() and j.coins==3590 and Jobs.sync_rewards(j).is_empty(),"群岛 88 族奖励只发一次")
	for id in Species.WILD.slice(88,100): j.storage.append(member(id,1))
	_check(not Jobs.sync_rewards(j).is_empty() and j.coins==4590 and Jobs.sync_rewards(j).is_empty(),"百族新增 1000 金币仅领一次")
	for id in Species.WILD.slice(100): j.storage.append(member(id,1))
	_check(not Jobs.sync_rewards(j).is_empty() and j.coins==5790 and Jobs.sync_rewards(j).is_empty(),"120 族新增 1200 金币仅领一次")
	var score:=j.coins
	for out in ["escaped","lost","caught"]:
		_check(Jobs.settlement(j,{"outcome":out})=="" and j.coins==score,"非胜利不发金币")
	print("P11_JOBS checks=",checks," errors=",errors)
	quit(0 if errors==0 else 1)
