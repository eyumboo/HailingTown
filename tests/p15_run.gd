extends SceneTree
## 独立读档、支路覆盖和结算幂等校验。战斗快照在本脚本中构造，实际打通由 p15_tour 执行。
const Run=preload("res://core/dive_run.gd")
const Save=preload("res://core/journey.gd")
const Cup=preload("res://core/cup.gd")
var checks:=0
var errors:=0
var file:=""
var covered:={}
var perks:={}
var stories:={}
var routes:={}


func _check(ok:bool,why:String) -> void:
	checks+=1
	if ok: return
	errors+=1
	push_error("远征 "+why)


func _initialize() -> void:
	file="user://voyage-%s-%s.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	var t:=Save.new()
	t.file_path=file
	for i in t.party.size(): t.party[i]=Cup.player(t.party[i],true)
	_check(not Run.start(t,123),"初始未开")
	t.marks.isle_cave=true
	_check(not Run.start(t,123),"未复电")
	t.marks.isle_boss=true
	t.marks.erase("isle_cave")
	_check(not Run.start(t,123),"未修复")
	t.marks.isle_cave=true
	_start_checks(t)
	_smoke.call_deferred()


func _start_checks(t) -> void:
	for number in range(1,65):
		var party:Array=t.party.duplicate(true)
		var bag:Dictionary=t.bag.duplicate()
		var gold:int=t.coins
		_check(Run.start(t,number),"出航")
		_check(not Run.start(t,number+99),"不能重复出航")
		var d:Dictionary=t.dive
		# 此段保留对 V11 已出航路线与随机池的精确回归，新航图见 p16_run。
		d.chart=0
		_check(d.seed==number and d.step==0 and d.hp.size()==party.size(),"记录")
		var chart:=Run.route(d)
		routes[str(chart)]=true
		for step in 6:
			var forks:Array=chart[step]
			var index:int=(number/8+step)%forks.size()
			_check(d.step==step and d.path.size()==step and d.boons.size()==step,"进度")
			_check(Run.choose(t,forks.size())=="","拒绝越界")
			var code:=Run.choose(t,index)
			covered[code]=true
			_check(Run.choose(t,index)=="" and Run.current(d)==code and code==forks[index],"锁定")
			_check(Run.route(d)==chart,"岔口保持")
			match code:
				"fight","elite","whale":
					var state:=_snapshot(t,true)
					var bad:=state.duplicate(true)
					bad.teams[1][0].id="bad"
					_check(Run.battle(t,bad,d.bag).is_empty(),"错战拒收")
					var kit:Dictionary=d.bag.duplicate()
					kit.potion=0
					kit.revive=999
					var before:int=d.bag.revive
					var early:=Run.battle(t,state,kit)
					_check(not early.is_empty() and Run.battle(t,state,kit).is_empty(),"仅结算一次")
					if code=="whale":
						_check(t.dive.is_empty() and t.dive_stats.wins==number and t.marks.has("dive_whale"),"通关统计")
						_check(t.coins-gold==d.coins+80+d.relics*30+(200 if number==1 else 0),"首胜一次")
						_check(t.bag.net==bag.get("net",0)+1 and t.bag.tonic==bag.get("tonic",0)+1,"战利品")
						break
					_check(d.bag.potion==0 and d.bag.revive==before and d.hp[0]==1,"独立用药与血量")
				"ruins","station":
					_check(Run.site(t,{"potion":1,"heal":10,"coins":35,"relic":true}),"探索奖励")
					_check(not Run.site(t,{"coins":99}) and d.hp[0]>1,"重复探索信号")
				"event","cache","rest":
					var story:=Run.story(d)
					if code=="event": stories[story[0]]=true
					_check(story.size()==6 and not Run.decide(t,2),"选择校验")
					_check(Run.decide(t,number%2) and not Run.decide(t,0),"事件发一次")
			if step==5: break
			_check(d.pick and Run.choose(t,0)=="" and d.path.back()==code,"等待强化")
			var menu:=Run.draft(d)
			_check(menu.size()==3 and Run.draft(d)==menu,"强化候选稳定")
			var unique:={}
			for key in menu: unique[key]=true
			_check(unique.size()==3 and not menu.any(func(key):return key in d.boons),"三选一不同")
			_check(Run.take(t,number%3) and not Run.take(t,0),"不重复发强化")
			perks[d.boons.back()]=true
		_check(t.party==party and t.dive_stats.best==6,"副本不改原队")
	_check(covered.size()==8 and perks.size()==8 and stories.size()==4 and routes.size()>=8,"覆盖所有航点、事件和强化")
	var before:int=t.coins
	Run.start(t,1)
	Run.choose(t,0)
	Run.battle(t,_snapshot(t,false),{})
	_check(t.dive.is_empty() and t.coins==before and t.dive_stats.losses==1,"落败救援")
	Run.start(t,2)
	t.dive.chart=0
	Run.choose(t,0)
	Run.battle(t,_snapshot(t,true),{})
	var copy:=Run.draft(t.dive)
	_check(t.save(),"保存待强化断点")
	var fresh:=Save.new()
	fresh.restore(file)
	_check(fresh.dive==t.dive and fresh.dive_stats==t.dive_stats and Run.draft(fresh.dive)==copy,"读回待强化断点")
	Run.take(fresh,2)
	Run.choose(fresh,0)
	_check(fresh.save(),"保存入场断点")
	var final:=Save.new()
	final.restore(file)
	_check(Run.current(final.dive)=="ruins" and final.dive.boons==[copy[2]],"可重开进入")
	Run.end_run(final,"retreats")
	_check(final.coins==before+15 and final.dive_stats.retreats==1 and Run.end_run(final,"retreats").is_empty(),"主动返航一半金币")
	_check(final.save(),"空档保存")


func _snapshot(t,win:bool) -> Dictionary:
	var whale:=Run.current(t.dive)=="whale"
	var party:=Run.team(t)
	for u in party: u.hp=1 if win else 0
	var foes:Array=[{"id":"whale","level":17,"hp":1}] if whale else Run.rivals(t.dive)
	for u in foes: u.hp=0 if win else 1
	return {"outcome":"won" if win else "lost","winner":0 if win else 1,"teams":[party,foes],"boss":whale,"whale":whale,"trainer":not whale}


func _tap(key:Key) -> void:
	var ev:=InputEventKey.new()
	ev.pressed=true
	ev.keycode=key
	root.push_input(ev,true)
	ev.pressed=false
	root.push_input(ev,true)


func _smoke() -> void:
	var saved:=Save.new()
	saved.restore(file)
	Run.start(saved,521)
	Run.choose(saved,0)
	saved.save()
	root.set_meta("journey_file",file)
	root.set_meta("review_file","")
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var ui=current_scene.get_node("Interface/Outing")
	_tap(KEY_ENTER)
	_check(ui.mode==ui.Mode.DIVE and ui.dive.page=="route" and ui.journey.dive.choice==-1,"直接续航")
	_tap(KEY_ENTER)
	_check(ui.duel.state.trainer,"重新进入对战")
	_tap(KEY_F3)
	_check(ui.mixer!=null and ui.duel.process_mode==Node.PROCESS_MODE_DISABLED,"声音设置暂停对战")
	_tap(KEY_F3)
	_check(ui.mixer==null and ui.duel.process_mode!=Node.PROCESS_MODE_DISABLED,"合上声音设置")
	_tap(KEY_ESCAPE)
	_tap(KEY_T)
	_check(ui.dive.page=="route" and ui.duel==null,"中途退出回航线")
	_tap(KEY_ESCAPE)
	_tap(KEY_2)
	_tap(KEY_ENTER)
	_check(ui.journey.dive.is_empty() and ui.mode==ui.Mode.WALK,"返航")
	_tap(KEY_M)
	_tap(KEY_T)
	_tap(KEY_R)
	_check(ui.routes.focus_idx==9 and ui.routes.pinned=="cave","追踪远征")
	_tap(KEY_C)
	_check(ui.routes.info!="","查找宝箱")
	_tap(KEY_N)
	_check(ui.routes.info!="" and ui.routes.pinned=="","查找未到达")
	_tap(KEY_ESCAPE)
	_tap(KEY_ESCAPE)
	_tap(KEY_F2)
	_tap(KEY_4)
	var sim=ui.simulator
	for id in sim.Habitats.IDS:
		for lvl in [1,5,10,20]:
			var u:Dictionary=sim._sample(id,lvl)
			_check(Run.Growth.valid_moves(u,u.moves) and u.hp==u.max_hp and u.level==lvl,"配置 "+id)
	_tap(KEY_ESCAPE)
	_tap(KEY_BACKSPACE)
	_check(ui.testing.original==null and ui.journey.dive.is_empty(),"退出控制台")
	print("P15_RUN checks=",checks," errors=",errors," voyages=64 routes=",routes.size()," perks=",perks.size()," events=",stories.size())
	quit(0 if errors==0 else 1)
