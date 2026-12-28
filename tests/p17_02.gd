extends SceneTree
## 用独立旅程跑站点、键鼠、失败和中途读档。另用真实战斗规则驱动三队及双档首领。
const Story := preload("res://core/ridge_story.gd")
const Journey := preload("res://core/journey.gd")
const Layout := preload("res://world/ridge_layout.gd")
const Runner := preload("res://battle/runner.gd")
const Puzzle := preload("res://ui/ridge_puzzle.gd")
var checks := 0
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func _expect(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error("P17_02 "+note)


func _trip(role: String, full := false):
	var t := Journey.new()
	t.file_path = "user://p17-02-%s-%d-%d.json" % [role,OS.get_process_id(),Time.get_ticks_usec()]
	t.hero = role
	t.marks.isle_boss = true
	if full:
		for id in ["ex32","ex31","ex05","ex26"]:
			var u := Story.Species.make(id)
			Story.Growth.ensure(u)
			t.party.append(u)
	t.travel_to("yard")
	return t


func _reload(t):
	_expect(t.save(),"写档 "+t.zone+" "+t.error)
	var restored := Journey.new()
	restored.restore(t.file_path)
	_expect(restored.loaded and restored.zone==t.zone and restored.hero==t.hero,"读档 "+t.zone+" "+restored.error)
	_expect(restored.marks==t.marks and restored.coins==t.coins and restored.gear_bag==t.gear_bag,"保留标记和奖励")
	_expect(restored.party.size()==t.party.size() and Story.journal(restored)==Story.journal(t),"读档后编队与委托")
	_expect(Story.target(restored)==Story.target(t),"读档后当前提示")
	return restored if restored.loaded else t


func _transit(t, door: String, dest: String) -> void:
	var origin: String = t.zone
	var out := Story.interact(t,door)
	_expect(out.get("go","")==dest and t.zone==origin,origin+" "+door+" → "+dest)
	if out.has("go"): t.travel_to(out.go)


func _blocked(t, id: String) -> void:
	var before: Dictionary = t.marks.duplicate()
	var out := Story.interact(t,id)
	_expect(out.keys()==["text"] and out.text!="" and before==t.marks,t.zone+" 未满足条件 "+id)
	if out.has("game"): out.game.free()


func _box(t) -> void:
	var key: String = "rt_"+t.zone+"_box"
	var before: Dictionary = t.bag.duplicate()
	var out := Story.interact(t,"box")
	_expect(out.text!="" and t.marks.has(key) and before!=t.bag,"开箱 "+t.zone)
	var items: Dictionary = t.bag.duplicate()
	Story.interact(t,"box")
	_expect(items==t.bag,"禁止重复开箱 "+t.zone)


func _score(u: Dictionary) -> int:
	var total: int = u.xp
	for level in range(1,u.level): total += Story.Growth.needed(level)
	return total


func _victory(t,id: String) -> void:
	var reward: Array = Story.BATTLES[id]
	var flag: String = "rt_"+t.zone+"_"+id
	var before: int = t.coins
	var scores := t.party.map(_score) as Array
	_expect(Story.interact(t,id).get("fight","")==id,"开战 "+id)
	_expect(Story.settle(t,id,false)!="" and t.coins==before and not t.marks.has(flag),"失败不放行 "+id)
	_expect(scores==t.party.map(_score) and Story.interact(t,id).get("fight","")==id,"原地重试 "+id)
	_expect(Story.settle(t,id,true)!="" and t.coins==before+reward[1] and t.marks.has(flag),"首胜 "+id)
	for i in scores.size(): _expect(_score(t.party[i])==scores[i]+reward[3],"同行经验 "+id)
	var gear: Dictionary = t.gear_bag.duplicate()
	if reward[2]!="": _expect(gear.get(reward[2],0)==1,"首胜装备 "+id)
	Story.settle(t,id,true)
	_expect(t.coins==before+reward[1] and gear==t.gear_bag,"复战不重复发物品 "+id)
	for i in scores.size(): _expect(_score(t.party[i])==scores[i]+reward[3]+(reward[3]>>1),"复战经验 "+id)


func _claim(t, id: String, index: int) -> void:
	var job: Array = Story.JOBS[index]
	var before: int = t.coins
	var qty: int = t.gear_bag.get(job[3],0)
	_expect(not Story.journal(t)[index].done,"委托未交 "+job[0])
	var out := Story.interact(t,id)
	_expect(out.text!="" and Story.journal(t)[index].done and t.marks.has(job[1]),"委托交付 "+job[0])
	if id=="nurse": _expect(out.get("heal",false),"交付兼补给")
	Story.interact(t,id)
	_expect(t.coins==before+job[2] and t.gear_bag.get(job[3],0)==qty+1,"委托仅发一次 "+job[0])


func _key(code: Key, pressed := true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	root.push_input(event,true)


func _click(p: Vector2) -> void:
	for pressed in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = p
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		root.push_input(e,true)


func _cart(v, fps: int) -> void:
	_key(KEY_ENTER)
	v.advance(2.5)
	_key(KEY_UP)
	v.advance(1.0)
	_expect(v.failure!="" and v.locked==1 and not v.done,"错过换轨不可补选")
	_click(v.AGAIN.get_center())
	_expect(v.failure=="" and v.distance==0 and not v.running,"鼠标回起点")
	_click(v.BUTTONS[0].get_center())
	_key(KEY_SPACE)
	_key(KEY_LEFT)
	v.advance(1.)
	_key(KEY_LEFT,false)
	_key(KEY_ENTER)
	v.advance(1.)
	_expect(is_equal_approx(v.distance,86.) and not v.running,"慢行、停车")
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	var passed := 0
	for tick in 20*fps:
		v.advance(1./fps)
		if v.locked>=0 and passed==v.passed:
			passed += 1
			if passed==1: _click(v.BUTTONS[1].get_center())
			if passed==2: _key(KEY_UP)
		if v.done or v.failure!="": break
	_expect(v.won and passed==3 and v.distance==v.END,"三岔锁轨与预选")


func _lift(v, fps: int) -> void:
	_key(KEY_SPACE)
	v.advance(0.25)
	_expect(v.feet.y<480 and v.support==-1,"升降台起跳")
	v.advance(0.55)
	_expect(v.support==0,"升降台落地")
	_key(KEY_R)
	_key(KEY_RIGHT)
	v.advance(2.7)
	_expect(v.failure!="" and not v.done and not v.checkpoint,"提前离开第一台会掉落")
	_key(KEY_ENTER)
	_click(v.BUTTONS[1].get_center())
	v.advance(1.15)
	_click(v.BUTTONS[1].get_center())
	var low: float = v.feet.y
	v.advance(1.45)
	_expect(v.support==1 and v.feet.y<low and is_equal_approx(v.feet.y,v.deck_y(1)),"人物随台移动")
	_key(KEY_E)
	_key(KEY_RIGHT)
	v.advance(1.23)
	_key(KEY_RIGHT,false)
	_expect(v.brake and v.checkpoint and v.support==2,"中继台检查点")
	_key(KEY_RIGHT)
	v.advance(1.4)
	_expect(v.failure!="","中继台后掉落")
	_key(KEY_R)
	_expect(v.support==2 and not v.brake and v.failure=="","从中继台重试")
	for tick in 7*fps:
		if absf(v.deck_y(3)-v.deck_y(2))<0.25: break
		v.advance(1./fps)
	_key(KEY_E)
	_key(KEY_RIGHT)
	v.advance(1.15)
	_key(KEY_RIGHT,false)
	_key(KEY_E)
	for tick in 7*fps:
		if absf(v.deck_y(3)-v.deck_y(4))<0.25: break
		v.advance(1./fps)
	_expect(v.support==3 and v.feet.y<221,"搭乘第二台")
	_key(KEY_RIGHT)
	for tick in 2*fps:
		v.advance(1./fps)
		if v.done: break
	_expect(v.won and v.support==4,"上层出口")


func _panel(v) -> void:
	_expect(not v.solved(),"机关初始未解 "+v.kind)
	_key(KEY_H)
	_expect(v.cursor==v.hint() and not v.done,"提示不能代操作 "+v.kind)
	_click(v.USE.get_center())
	_expect(v.turns==1,"一次点击只操作一次 "+v.kind)
	_key(KEY_R)
	_expect(v.turns==0 and not v.solved(),"重置机关 "+v.kind)
	for i in 12:
		if v.done: break
		var index: int = v.hint()
		if i%2==0: _click(v._box(index).get_center())
		else: _key(KEY_1+index)
	_expect(v.solved() and v.turns>=3,"实际键鼠解谜 "+v.kind)


func _play(t,id: String, manual: bool) -> void:
	var out := Story.interact(t,id)
	_expect(out.has("game") and out.text!="","进入 "+id)
	if not out.has("game"): return
	var v = out.game
	var flag: String = "rt_"+t.zone+"_"+id
	var notes := []
	v.finished.connect(func(text): notes.append(text))
	root.add_child(v)
	v.set_process(false)
	await process_frame
	_expect(not t.marks.has(flag) and not v.done,"开始不提前记完成 "+id)
	if not manual: _expect(v.auto_complete(),"自动驱动 "+id)
	elif id=="cart": _cart(v,30)
	elif id=="lift": _lift(v,120)
	else: _panel(v)
	_expect(v.won and notes==[Story.GAMES[id][2]] and t.marks.has(flag),"完成只发一次 "+id)
	v.auto_complete()
	_expect(notes.size()==1,"防重复回调 "+id)
	v.queue_free()
	await process_frame


func _tour() -> void:
	var t = _trip("a1")
	var actions := []
	for i in 26:
		var id := Story.target(t)
		_expect(Layout.SITES[t.zone].has(id) and Story.objective(t)!="","主线有引导 "+t.zone+" "+id)
		actions.append(id)
		if Story.GAMES.has(id): await _play(t,id,false)
		elif id in Story.BATTLES:
			_expect(Story.interact(t,id).get("fight","")==id,"引导至战斗 "+id)
			Story.settle(t,id,true)
		elif id=="next":
			_transit(t,id,Story.LINE[Story.LINE.find(t.zone)+1])
		else: Story.interact(t,id)
		if t.marks.has("rt_hangar_hard"): break
	_expect(t.marks.has("rt_hangar_boss") and t.marks.has("rt_hangar_hard") and not t.marks.has("rt_works_power"),"无能力、无削弱直接通关")
	_expect(not t.marks.has("rt_rust_scout") and Story._boxes(t)==0 and t.party.size()==2,"可跳过所有支线")
	print("A1 ",actions)


func _detour() -> void:
	var t = _trip("c2",true)
	_expect(t.party.size()==6 and Story.journal(t).size()==4,"满编四委托")
	_blocked(t,"next")
	_blocked(t,"cargo")
	_expect(Story.settle(t,"boss",true)=="" and Story.lineup(t,"scout").is_empty(),"区外战斗无效")
	_expect(Story.interact(t,"nurse").get("heal",false),"补给可用")
	Story.interact(t,"chief")
	Story.interact(t,"cargo")
	t.bag.tonic = Journey.MAX_COUNT
	_blocked(t,"box")
	t.bag.erase("tonic")
	_box(t)
	_transit(t,"next","rust")
	_blocked(t,"cart")
	_blocked(t,"extra")
	_victory(t,"scout")
	var v = Story.interact(t,"lever").game
	var notes := []
	v.finished.connect(func(text): notes.append(text))
	root.add_child(v)
	_key(KEY_ESCAPE)
	_expect(v.done and not v.won and notes.size()==1 and not t.marks.has("rt_rust_lever"),"取消后不写进度")
	v.queue_free()
	await process_frame
	await _play(t,"lever",true)
	_blocked(t,"next")
	_transit(t,"extra","loft")
	_blocked(t,"nest")
	Story.interact(t,"bell")
	Story.interact(t,"nest")
	_box(t)
	t = _reload(t)
	_transit(t,"back","rust")
	_claim(t,"scout",1)
	_expect(Story.interact(t,"scout").get("fight","")=="scout","交票后能复战")
	_box(t)
	await _play(t,"cart",true)
	_transit(t,"next","mine")
	_blocked(t,"lift")
	Story.interact(t,"ore")
	Story.interact(t,"foreman")
	_box(t)
	await _play(t,"lift",true)
	_transit(t,"next","dock")
	_blocked(t,"guard")
	_blocked(t,"extra")
	await _play(t,"winch",true)
	_transit(t,"extra","cold")
	_blocked(t,"core")
	_blocked(t,"box")
	await _play(t,"lens",true)
	Story.interact(t,"core")
	_box(t)
	_transit(t,"back","dock")
	_box(t)
	_blocked(t,"next")
	_victory(t,"guard")
	_transit(t,"back","mine")
	_claim(t,"foreman",2)
	_transit(t,"next","dock")
	_transit(t,"next","works")
	_blocked(t,"power")
	_blocked(t,"relay")
	_blocked(t,"elite")
	Story.interact(t,"fuse")
	await _play(t,"relay",true)
	Story.interact(t,"power")
	_expect(t.marks.has("rt_works_power"),"可选削弱")
	_victory(t,"elite")
	_box(t)
	_transit(t,"next","hangar")
	_blocked(t,"hard")
	_blocked(t,"boss")
	Story.interact(t,"log")
	_victory(t,"boss")
	t = _reload(t)
	_victory(t,"hard")
	_box(t)
	for z in ["works","dock","mine","rust","yard"]: _transit(t,"back",z)
	var coins: int = t.coins
	t.coins = Journey.MAX_COUNT
	_blocked(t,"chief")
	t.coins = coins
	_claim(t,"chief",0)
	_claim(t,"nurse",3)
	t = _reload(t)
	for row in Story.journal(t):
		_expect(row.done and row.title!="" and row.text!="","委托完成 "+row.title)
	_expect(Story._boxes(t)==8 and t.party.size()==6 and t.marks.has("isle_boss"),"满编八箱旧标记")
	_transit(t,"back","depot")
	print("C2 full-party boxes=",Story._boxes(t)," saves=3 rewards=",t.coins-Journey.START_COINS," gear=",t.gear_bag)


func _protect() -> void:
	for z in Story.STOPS:
		_expect(Layout.SITES[z].has_all(Story.STOPS[z]) and Layout.SITES[z].has_all(["back","box"]),"站点表 "+z)
		var t = _trip("a1")
		t.travel_to(z)
		var flags: Dictionary = t.marks.duplicate()
		Story.interact(t,"skill")
		_expect(t.marks==flags,"不处理能力点 "+z)
		for id in Story.STOPS[z]:
			if not id in Story.GAMES: continue
			var v = load("res://ui/"+Story.GAMES[id][0]+".gd").new()
			v.setup(t,id,"rt_"+z+"_"+id,"done")
			t.travel_to("depot")
			_expect(not v.auto_complete() and t.marks==flags,"离区后旧面板作废 "+id)
			v.free()
			t.travel_to(z)


func _puzzles() -> void:
	# 绞盘总重为六。道岔有六段弯轨、一段直轨。镜面各有两个朝向。
	# 配电盘把九个开关按奇偶次数枚举，覆盖玩家能走到的全部状态。
	var t = _trip("c2")
	var totals := {"lever":8192,"winch":19,"lens":16,"relay":512}
	for id in totals:
		var tried := 0
		var solved := 0
		var longest := 0
		for code in (25 if id=="winch" else totals[id]):
			var a: int = code/5
			var b: int = code%5
			if id=="winch" and (a+b>6 or a+b<2): continue
			var v := Puzzle.new()
			v.setup(t,id,"rt_test_"+id,"ok")
			var state: int = code
			match id:
				"winch": v.tiles = [a,b,6-a-b]
				"lever":
					for i in [0,1,3,5,7,8,4]:
						var orientations := 2 if i==4 else 4
						for r in state%orientations: v.tiles[i] = ((v.tiles[i]<<1)&15) | (v.tiles[i]>>3)
						state /= orientations
					v._trace()
				"lens":
					for i in [2,3,6,8]:
						if state%2: v.tiles[i] = 3-v.tiles[i]
						state /= 2
					v._trace()
				"relay":
					for i in 9:
						if (1<<i)&state: v._flip(i)
			tried += 1
			if v.solved() or v.auto_complete():
				solved += 1
				longest = maxi(longest,v.turns)
			v.free()
		_expect(tried==totals[id] and solved==tried,"提示可解所有盘面 "+id)
		print(id," solved=",solved,"/",tried," max=",longest)


func _duels() -> void:
	var t = _trip("c2",true)
	for u in t.party:
		u.level = 20
		u.stage = Story.Forms.count_for(u.id)-1
		u.iv = [3,3,3,3,3,3]
		Story.Growth.ensure(u)
		Story.Growth.auto_spend(u)
		u.moves.assign([0,4,5,8])
		u.hp = u.max_hp
	for id in ["scout","guard","elite","boss","hard"]:
		t.travel_to(Story.BATTLES[id][0])
		# 实战复用已经完成前序机关的存档状态，按实战结果结算，不预写对手胜负。
		if id!="scout":
			for row in Story.STEPS:
				if row[1]==id: break
				if not row[1] in Story.BATTLES: t.marks["rt_"+row[0]+"_"+row[1]] = true
		if id=="boss": t.marks.rt_works_power = true
		_expect(Story.interact(t,id).get("fight","")==id,"战前卡 "+id)
		var runner := Runner.new()
		var members := Story.lineup(t,id)
		if id in Story.TEAMS:
			_expect(members.size()=={"scout":3,"guard":4,"elite":5}[id],"训练师队伍 "+id)
			for u in members:
				_expect(Story.Growth.valid_moves(u,u.moves) and u.moves.has(8) and u.hp==u.max_hp,"配招战力 "+u.id)
				_expect(u.stage==Story.Forms.count_for(u.id)-1 and u.level>=13 and u.level<=16,"进化等级 "+u.id)
			_expect(runner.start_trainer(t.party,members),"训练师起战 "+id)
		else:
			_expect(members.is_empty(),"首领使用独立入口 "+id)
			runner.start_beetle(t.party,id=="hard",t.marks.has("rt_works_power"))
			_expect(not runner.snapshot().beetle.is_empty(),"磁轨天牛起战 "+id)
		var count := 0
		for i in 3000:
			if runner.phase=="result": break
			if runner.phase in ["choice","replace"]:
				if not runner.submit_auto(): break
				count += 1
			else: runner.advance(0.8)
		var state := runner.snapshot()
		_expect(runner.phase=="result" and count>0 and state.outcome in ["won","lost"],"战斗有结果 "+id)
		_expect(t._valid_party(state),"外层可用的战斗队伍 "+id)
		var prize := Story.settle(t,id,state.outcome=="won")
		_expect(prize!="" and t.marks.has("rt_"+t.zone+"_"+id)==(state.outcome=="won"),"实际战斗回调 "+id)
		print(id," result=",state.outcome," player choices=",count)


func _run() -> void:
	seed(1702)
	_protect()
	await _tour()
	await _detour()
	_duels()
	_puzzles()
	print("P17_02 checks=",checks," errors=",errors)
	quit(1 if errors else 0)

