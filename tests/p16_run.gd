extends SceneTree
## 隔离检查航线、奖励、读档与自动决策。末段另用真正的 Runner 串联战斗。
const Run=preload("res://core/dive_run.gd")
const Save=preload("res://core/journey.gd")
const Codec=preload("res://core/dive_save.gd")
const Trip=preload("res://core/test_trip.gd")
const Runner=preload("res://battle/runner.gd")
var errors:=0
var checks:=0
var stories:={}
var perks:={}
var wins:=[0,0,0]
var actions:=0
var casts:=0
var t:=Save.new()


func _check(ok:bool,where:String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=12: push_error("远征 "+where)


func _initialize() -> void:
	seed(160109)
	t.file_path="user://tier-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	t.party=Trip.cast_team()
	t.marks.isle_boss=true
	t.marks.isle_cave=true
	_check(not Run.start(t,42,3) and not Run.start(t,42,-1),"难度范围")
	_check(Run.BUFFS.keys()==Codec.BOONS and Run.BUFFS.size()==24 and Run.STORIES.size()==12,"全卡与事件清单")
	# 与玩家远征入口一致，先落盘确定收养标记、昵称和进化记录。
	_check(t.save(),"建立基线")
	var original:Array=t.party.duplicate(true)
	_branches()
	_rewards()
	_real()
	_check(original==t.party,"临时队与正式档隔离")
	print("P16_RUN checks=",checks," errors=",errors," cards=",perks.size()," events=",stories.size()," modes=",wins," actions=",actions," ultimates=",casts)
	quit(0 if errors==0 else 1)


func _branches() -> void:
	for n in range(1,97):
		var tier:=n%3
		_check(Run.start(t,n,tier),"新航程")
		var d:Dictionary=t.dive
		var route:=Run.route(d)
		_check(route[3]==["station","sky"] and d.difficulty==tier,"第四段二选一")
		for step in 5:
			d.step=step
			# 同一个随机事件的两种选择都必须与文案相符，且不能重复领取。
			if step in [2,4] and "event" in route[step]:
				var index:int=route[step].find("event")
				var before:=d.duplicate(true)
				var results:=[]
				for pick in 2:
					t.dive=before.duplicate(true)
					for i in t.party.size(): t.dive.hp[i]=10
					_check(Run.choose(t,index)=="event","事件入口")
					var story:=Run.story(t.dive)
					_check(story.size()==6 and not Run.decide(t,-1),"选择前保留")
					stories[story[0]]=true
					_check(Run.decide(t,pick) and not Run.decide(t,pick),"奖励唯一")
					results.append([t.dive.hp,t.dive.coins,t.dive.bag])
				_check(results[0]!=results[1],"两种回报不同")
				t.dive=d
			var next:=0
			if step==3: next=n%2
			var key:=Run.choose(t,next)
			if key in ["ruins","station","sky"]:
				_check(Run.site(t,{"relic":true,"coins":20}),"遗物 "+key)
			elif key in ["fight","elite"]:
				var units:=Run.rivals(d)
				_check(units[0].level==(13 if key=="fight" else 16)+2*tier,"对手等级")
				for u in units: u.hp=0
				var fake:={"outcome":"won","winner":0,"trainer":true,"teams":[Run.team(t),units],"difficulty":(tier+1)%3}
				_check(Run.battle(t,fake,d.bag).is_empty(),"异档难度不可交付")
				fake.difficulty=tier
				_check(not Run.battle(t,fake,d.bag).is_empty(),"护卫战")
			else: _check(Run.decide(t,0),"非战斗航段")
			var choices:=Run.draft(d)
			_check(choices.size()==3 and choices==Run.draft(Codec.progress(d,t.party)),"选卡与存储一致")
			for id in choices:
				perks[id]=true
				_check(not id in d.boons,"无重复")
			_check(Run.take(t,n%3) and not Run.take(t,1),"限选一次")
			_check(d==Codec.progress(d,t.party),"航次无损")
		_check(d.boons.size()==5 and d.relics==2,"每局5卡2遗物")
		if n<5:
			_check(t.save(),"落盘")
			var copy:=Save.new()
			copy.restore(t.file_path)
			_check(copy.loaded and copy.dive==d and Run.route(copy.dive)==route,"磁盘断点")
		var saved:=Run.retreat_amount(d)
		var exit:=Run.end_run(t,"retreats")
		_check(exit.paid==saved and Run.end_run(t,"retreats").is_empty(),"撤离只领一次")
	_check(stories.size()==12 and perks.size()==24,"全事件全卡覆盖")


func _rewards() -> void:
	for depth in 3:
		Run.start(t,1,depth)
		var d:Dictionary=t.dive
		d.hp[0]=0
		_check(Run.apply_boon(t,"medic") and d.hp[0]==ceili(t.party[0].max_hp*0.4),"水母医师")
		var before:int=d.hp[0]
		_check(Run.apply_boon(t,"camp") and d.hp[0]>before,"随行温泉")
		_check(Run.apply_boon(t,"salvage") and d.coins==30,"磁环")
		_check(Run.apply_boon(t,"beacon") and d.bag.revive==3 and not Run.apply_boon(t,"beacon"),"复活补给")
		_check(Run.apply_boon(t,"flask") and d.bag.group==2 and d.bag.tonic==2,"治疗补给")
		d.step=1
		Run.choose(t,0)
		before=d.hp[0]
		_check(Run.site(t,{"coins":25,"relic":true}) and d.coins==100 and d.hp[0]>before,"探索、航段回复")
		for id in ["treasure","cart","lifeline","tithe"]: _check(Run.apply_boon(t,id),id)
		_check(Run.retreat_amount(d)==100,"救援绳索")
		var value:=60+120+30+25
		_check(Run.benefit(d)==value,"强化金币")
		var base:=100+80+30+value
		var result:=Run.end_run(t,"wins")
		_check(result.paid==base+base*depth/2+(200 if depth==0 else 0),"难度加成和一次性首胜")
	_check(t.dive_stats.hard_wins==1 and t.dive_stats.master_wins==1 and t.dive_stats.best_depth==2,"困难与大师记录")
	for seed_value in range(1,60):
		Run.start(t,seed_value)
		var d:Dictionary=t.dive
		d.step=2
		var ix:int=Run.route(d)[2].find("elite")
		if ix<0:
			Run.end_run(t,"retreats")
			continue
		Run.choose(t,ix)
		Run.apply_boon(t,"bounty")
		var foes:=Run.rivals(d)
		for unit in foes: unit.hp=0
		var s:={"outcome":"won","winner":0,"trainer":true,"teams":[Run.team(t),foes]}
		Run.battle(t,s,d.bag)
		_check(d.coins==220 and d.bag.tonic==2,"精英悬赏")
		Run.end_run(t,"retreats")
		return
	_check(false,"精英战无法抵达")


func _duel(name:String) -> bool:
	var d:Dictionary=t.dive
	var runner:=Runner.new()
	var party:=Run.team(t)
	var ok:=runner.start_whale(party,d.boons,d.difficulty) if name=="whale" else runner.start_dive(party,Run.rivals(d),d.boons,d.difficulty)
	_check(ok,"实战开始")
	if not ok: return false
	runner.bind_bag(d.bag.duplicate())
	runner.enable_replacements(true)
	if name=="whale": _check(runner.snapshot().teams[1][0].level==[17,19,20][d.difficulty],"鲸战难度")
	for i in 1300:
		if runner.phase=="result": break
		if runner.phase in ["choice","replace"]:
			if not runner.submit_auto():
				_check(false,"可行动但自动决策未出招")
				return false
		if runner.phase=="action":
			actions+=1
			if runner.event.get("ultimate",false): casts+=1
		runner.advance(3.0)
	var state:=runner.snapshot()
	var report:=Run.battle(t,state,d.bag)
	_check(not report.is_empty() and Run.battle(t,state,d.bag).is_empty(),"真实结算且不能重领")
	return state.outcome=="won"


func _real() -> void:
	for depth in 3:
		for n in [3,7,15]:
			_check(Run.start(t,n,depth),"真实航程")
			for step in 6:
				var d:Dictionary=t.dive
				var opts:Array=Run.route(d)[step]
				var ix:=0
				for code in ["rest","sky","event","cache"]:
					if code in opts:
						ix=opts.find(code)
						break
				var name:=Run.choose(t,ix)
				if name in ["fight","elite","whale"]:
					if not _duel(name): break
					if step==5:
						wins[depth]+=1
						break
				elif name in ["ruins","sky","station"]: Run.site(t,{"heal":40,"relic":true})
				else: Run.decide(t,0)
				var choices:=Run.draft(d)
				var pick:=0
				for code in ["edge","ram","breaker","sparkle","cell","shell","focus","pulse","medic","camp"]:
					if code in choices:
						pick=choices.find(code)
						break
				_check(Run.take(t,pick),"整程选强化")
			_check(t.dive.is_empty(),"战斗正常结束")
	_check(wins[0]>=1 and actions>0 and casts>0,"有实际通关与终极技释放")
