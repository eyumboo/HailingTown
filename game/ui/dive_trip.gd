extends RefCounted
## UI 状态与存档分离。每次结算和抽牌后立即存档，关闭程序只重来当前节点。
const Run=preload("res://core/dive_run.gd")
var chart
var site
var page:=""
var last:={}
var headline:=""
var settling:=false


func enter(c) -> void:
	if chart!=null: return
	chart=load("res://ui/dive_chart.gd").new()
	c.add_child(chart)
	chart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chart.action.connect(_act.bind(c))
	if c.testing.original!=null: chart.difficulty=c.testing.depth
	last={}
	headline=""
	var d:Dictionary=c.journey.dive
	if d.is_empty():
		port(c)
		return
	d.choice=-1
	for key in Run.PORTIONS:
		if not d.bag.has(key): d.bag[key]=0
	headline="已接续上次航程，补给与强化均已保留。"
	_refresh(c)


func _card(title:String,desc:String,icon:String) -> Dictionary:
	return {"title":title,"desc":desc,"icon":icon}


func _panel(c,which:String,title:String,subtitle:String,body:String,options:Array) -> void:
	page=which
	c._switch(c.Mode.DIVE)
	var t=c.journey
	var d:Dictionary=last.get("run",t.dive) if which=="result" else t.dive
	var buffs:=[]
	for code in d.get("boons",[]): buffs.append(Run.BUFFS[code][0])
	var step:int=d.get("step",0)
	var path:Array=d.get("path",[]).duplicate()
	if which=="result" and last.won: path.append("whale")
	var model:={"page":which,"title":title,"subtitle":subtitle,"body":body,"step":step,
		"route":Run.route(d if not d.is_empty() else {"seed":1,"chart":1}),"path":path,"options":options,
		"chart":d.get("chart",1 if d.is_empty() else 0),"difficulty":d.get("difficulty",chart.difficulty),
		"stats":t.dive_stats,"testing":c.testing.original!=null,"extra":last.get("extra",""),
		"boon_ids":d.get("boons",[]).duplicate(),
		"boons":buffs,"coins":d.get("coins",0),"relics":d.get("relics",0),
		"party":Run.team(t),"bag":d.get("bag",Run.PORTIONS).duplicate(),"seed":d.get("seed",0)}
	chart.show()
	chart.open(model)


func port(c) -> void:
	var t=c.journey
	var stats:Dictionary=t.dive_stats
	var subtitle:="出航 %d 次   ·   通关 %d 次   ·   遗物 %d 件"%[stats.get("runs",0),stats.get("wins",0),stats.get("relics",0)]
	var body:="六段航线，建议 16–20 级。满血出航，携独立药箱。每段可选一次临时强化，血量和药品随航程保留。"
	var options:=[]
	if c.testing.original!=null and not c.testing.presets.is_empty():
		subtitle="测试航次   ·   自带 %d 种强化   ·   进度不会写入存档"%c.testing.presets.size()
	if Run.ready(t):
		var desc:="首次击败涡轮鲸可获鲸歌铜章和额外 200 金币。"
		if t.marks.has("dive_whale"): desc="已获鲸歌铜章。再次出发可打捞金币与物资。"
		options.append(_card("解缆下潜",desc,"start"))
	else:
		body="潜艇缺少发电所的主电源。击败普通轰雷巨鹿，再回来检查船舱。" if not t.marks.has("isle_boss") else "回磁砂海岸，进北面的暗洞。敲响两枚磁晶，再调查潜艇。"
		subtitle="深潜航线   ·   等待启动"
	_panel(c,"port","深海远征",subtitle,body,options)


func _refresh(c) -> void:
	var d:Dictionary=c.journey.dive
	var options:=[]
	if not last.is_empty():
		_panel(c,"result",last.summary.get_slice("   ·",0),"本航次结算   ·   +%d 金币"%last.paid,last.detail,
			[_card("返回岸上","旅行队伍、装备和背包已还原。","back")])
	elif d.pick:
		for id in Run.draft(d):
			options.append(_card(Run.BUFFS[id][0],Run.BUFFS[id][1],id))
		_panel(c,"draft","潜航强化","第 %d 段完成   ·   三选一"%d.step,"只在本次航程中生效，可与之前获得的强化同时使用。",options)
	else:
		for id in Run.route(d)[d.step]:
			options.append(_card(Run.MENU[id][0],Run.MENU[id][1],id))
		var body:=headline
		if body.is_empty():
			body="每段自动保存。撤离或落败时保留一半打捞金币。" if d.step<5 else "鸣囊会吸取能量，涡轮驱动旋涡。观察蓄力，优先破坏部位。"
		if "lifeline" in d.boons and d.step<5: body="救援绳索已就位。即使撤离或落败也能带回全部打捞金币。"
		_panel(c,"route","深海远征","航段 %d / 6   ·   %s"%[d.step+1,"选择航向" if options.size()>1 else "潜入下一层"],body,options)


func _reward_icon(desc:String) -> String:
	if "回复" in desc: return "heal"
	if "金币" in desc: return "coin"
	return "supply"


func _act(id:String,c) -> void:
	if chart==null or not chart.visible or c.mode!=c.Mode.DIVE: return
	var t=c.journey
	if id=="party" and page=="port":
		chart.hide()
		c._open_party()
		return
	if id=="quit" and page=="route":
		_panel(c,"leave","结束远征","尚未抵达海沟底部","现在返航可带回 %d 金币，放弃遗物和本次强化。关闭游戏则保留航程，下次可以继续。"%Run.retreat_amount(t.dive),
			[_card("继续航行","回到当前航段。","back"),_card("确认返航","立即结束本次远征。","quit")])
		return
	if id=="back":
		if page in ["port","result"]: _close(c)
		elif page in ["event","leave"]:
			t.dive.choice=-1
			_refresh(c)
		return
	if id not in ["0","1","2"]: return
	var i:=int(id)
	match page:
		"port":
			if i==0 and Run.start(t,randi_range(1,2147483646),chart.difficulty):
				if c.testing.original!=null:
					for key in c.testing.presets: Run.apply_boon(t,key)
				c._cue("sonar")
				c._save()
				_refresh(c)
		"route":
			var key:=Run.choose(t,i)
			if key=="": return
			headline=""
			match key:
				"ruins","station","sky": _explore(c,["ruins","station","sky"].find(key))
				"fight","elite","whale": _fight(c,key)
				_:
					var story:=Run.story(t.dive)
					_panel(c,"event",story[0],"第 %d 段   ·   %s"%[t.dive.step+1,Run.MENU[key][0]],story[1],
						[_card(story[2],story[3],_reward_icon(story[3])),_card(story[4],story[5],_reward_icon(story[5]))])
		"draft":
			if Run.take(t,i):
				c._cue("chest")
				c._save()
				_refresh(c)
		"event":
			if Run.decide(t,i):
				c._save()
				_refresh(c)
		"leave":
			if i==1:
				last=Run.end_run(t,"retreats")
				c._save()
			_refresh(c)
		"result": _close(c)


func _close(c) -> void:
	chart.hide()
	chart.queue_free()
	chart=null
	page=""
	last={}
	c._switch(c.Mode.WALK)
	c.grace=1.5
	c._save()


func _explore(c,i:int) -> void:
	chart.hide()
	site=load("res://world/dive_site.gd").new()
	c.add_child(site)
	site.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	site.cue.connect(c._cue)
	site.completed.connect(_finish_site.bind(c))
	site.backed.connect(_leave_site.bind(c))
	site.open(i,c.journey.dive.seed,c.journey.hero)


func _finish_site(reward:Dictionary,c) -> void:
	if site==null: return
	if Run.site(c.journey,reward):
		headline="遗物已入舱。每件通关时可兑换 %d 金币，另计难度加成。"%(90 if "treasure" in c.journey.dive.boons else 30) if reward.get("relic",false) else "坐标已记录。向着深海的鲸歌继续前进。"
		c._save()
	_leave_site(c)


func _leave_site(c) -> void:
	if site==null: return
	site.hide()
	site.set_process(false)
	site.queue_free()
	site=null
	c.journey.dive.choice=-1
	_refresh(c)


func handle(event:InputEvent) -> void:
	if site!=null: site.handle(event)
	elif chart!=null: chart.handle(event)


func _fight(c,id:String) -> void:
	chart.hide()
	c._save()
	settling=true
	c._create_duel()
	var t=c.journey
	var duel=c.duel
	duel.contest_id="whale" if id=="whale" else "dive"
	duel.contest_title=Run.MENU[id][0]
	duel.item_bag=t.dive.bag.duplicate()
	var depth:=int(t.dive.get("difficulty",0))
	if id=="whale":
		duel.boss_finished.connect(_end_battle.bind(c))
		duel.start_whale(Run.team(t),t.dive.boons,depth)
	else:
		duel.trainer_finished.connect(_end_battle.bind(c))
		duel.start_dive(Run.team(t),Run.rivals(t.dive),t.dive.boons,depth)
	if c.testing.original!=null and c.testing.charged: duel.fill_ultimate()


func _end_battle(state:Dictionary,c) -> void:
	if not settling: return
	settling=false
	var result:=Run.battle(c.journey,state,c.duel.item_bag)
	if result.is_empty():
		c.duel.summary="本段未结算，返回航线重新挑战"
		return
	c.duel.summary=result.summary
	if result.has("run"):
		last=result
		c.duel.route_report="已完成本航次结算"
	else:
		c.duel.route_report=result.detail
	c._save()


func after_battle(c) -> void:
	settling=false
	if not c.journey.dive.is_empty(): c.journey.dive.choice=-1
	c._save()
	_refresh(c)
