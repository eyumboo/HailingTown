extends SceneTree
## 仅造本地队伍及战斗库存，禁用偏好写盘。抽查帧时由测试脚本控制时钟。
const Growth=preload("res://battle/growth.gd")
const Species=preload("res://battle/species.gd")
const Stage=preload("res://ui/reactor_stage.gd")
const Island=preload("res://ui/isle_duel.gd")
const Picker=preload("res://ui/special_picker.gd")


class Words:
	var lines:=PackedStringArray()
	var areas: Array[Rect2]=[]
	var issues:=PackedStringArray()

	func reset() -> void:
		lines.clear()
		areas.clear()
		issues.clear()

	func add(line: String, center: Vector2, size: int, font: Font) -> void:
		if line.is_empty(): return
		var dim:=Vector2(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x,size)
		var rect:=Rect2((center-.5*dim).round(),dim)
		if not Rect2(0,0,1280,720).encloses(rect) or size<12: issues.append(line+" 越界或过小")
		for i in areas.size():
			if rect.intersects(areas[i]): issues.append(lines[i]+" / "+line)
		lines.append(line)
		areas.append(rect)


class Screen:
	extends "res://ui/duel_view.gd"
	var words:=Words.new()
	var frames:=0

	func _draw() -> void:
		words.reset()
		super()
		frames+=1

	func panel(box: Rect2, fill:=BLUE, edge:=GOLD, shadow:=true) -> void:
		if roundi(box.size.x) in [1196,954,726,688,606,564]: words.reset()
		super(box,fill,edge,shadow)

	func caption(line: String, at: Vector2, size: int, color: Color, face: Font=null, stroke:=0, outline:=INK) -> void:
		words.add(line,at,size,face if face else heavy)
		super(line,at,size,color,face,stroke,outline)


class Medicines:
	extends "res://ui/special_picker.gd"
	var words:=Words.new()
	func _draw() -> void:
		words.reset()
		super()
	func caption(line: String, at: Vector2, size: int, color: Color, face: Font=null, stroke:=0, outline:=INK) -> void:
		words.add(line,at,size,face if face else heavy)
		super(line,at,size,color,face,stroke,outline)


var c: Screen
var checks:=0
var errors:=0
var bosses:=0
var wilds:=0
var retries:=0


func _initialize() -> void:
	root.set_meta("journey_file","")
	seed(270014)
	_run.call_deferred()


func _test(ok: bool, message: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=30: push_error("P14_BUI "+message)


func _key(code: Key) -> void:
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	c.handle_input(event)


func _click(rect: Rect2) -> void:
	var event:=InputEventMouseButton.new()
	event.pressed=true
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=rect.get_center()
	c.handle_input(event)


func _read(label: String, want: Array=[], layout:=true) -> String:
	var tick:=c.frames
	var frozen:=c.runner.snapshot()
	c.queue_redraw()
	await process_frame
	await process_frame
	var text:=" ".join(c.words.lines)
	_test(c.frames>tick and not text.is_empty(),label+" 绘制")
	if layout: _test(c.words.issues.is_empty(),label+" "+", ".join(c.words.issues))
	_test(frozen==c.runner.snapshot(),label+" 绘制只读")
	for word in want: _test(text.contains(word),label+" 缺 "+word)
	return text


func _inspect_panel(kind: String, want: Array) -> void:
	var panel:=Medicines.new()
	root.add_child(panel)
	panel.open(c.runner,c.state,c.ELEMENT_COLORS,kind,c.item_bag,c.support)
	await process_frame
	await process_frame
	var text:=" ".join(panel.words.lines)
	for word in want: _test(text.contains(word),kind+" 缺 "+word)
	_test(panel.words.issues.is_empty(),kind+" "+", ".join(panel.words.issues))
	panel.queue_free()


func _unit(id: String, level:=20) -> Dictionary:
	var hero:=Species.make(id)
	hero.level=level
	hero.stage=0
	hero.trait={"name":"坚韧"}
	hero.iv=[1,1,1,1,1,1]
	Growth.ensure(hero)
	Growth.equip(hero,3,Growth.SIGNATURE_INDEX)
	hero.hp=hero.max_hp
	return hero


func _squad() -> Array:
	var team:=[]
	for key in ["spark","ember","reed","crag","ray","tide"]: team.append(_unit(key))
	return team


func _choice() -> void:
	for i in 40:
		if c.runner.phase in ["result","choice","replace"]: break
		c._process(3)
	_test(c.runner.phase=="choice","我方选招 "+c.runner.phase)


func _fight() -> void:
	for i in 900:
		if c.runner.phase=="result": break
		if c.switch_panel: _key(KEY_ENTER)
		elif c.runner.phase=="choice":
			var best:=-1
			for j in 4:
				if not c.moves[j].enabled: continue
				if best<0 or c.moves[j].get("damage",0)>c.moves[best].get("damage",0): best=j
			if best<0: break
			c._submit(best)
		else: c._process(4)
	_test(c.runner.phase=="result","完整战斗结算")


func _island() -> void:
	for id in c.ISLANDS:
		c.region=id
		c.start_wild(_squad(),"reed",7)
		_choice()
		_test(c.arena==id and Island.terrain(id)!=null,"区域底图 "+id)
		await _read(id,[c.LOCATIONS[id],"换铃","潮铃捕获","逃跑"])
	c.region="grid"
	c.contest_title="守闸精英"
	c.start_trainer(_squad(),[_unit("reed")])
	_choice()
	var text:=await _read("配电层",["守闸精英"])
	_test(not text.contains("换铃"),"训练师战无捕获")
	_key(KEY_ESCAPE)
	await _read("精英暂停",["配电层","守闸精英"])
	c.contest_title=""
	c.region=""


func _bells() -> void:
	for box in [c.CAPTURE,c.ESCAPE,c.ITEMS,c.RELAY,c._move_box(4)]:
		_test(not c.CHANGE_BELL.intersects(box),"换铃热区")
	var bag:={"potion":1}
	c.item_bag=bag
	c.start_wild(_squad(),"crag",7,"magnet")
	_choice()
	var start:=c.runner.snapshot()
	_key(KEY_B)
	await _read("旧背包",["潮铃 ∞","网铃 ×0","诱铃 ×0"])
	_test(start==c.runner.snapshot() and bag=={"potion":1},"无库存换铃不行动")
	bag.net=1
	bag.lure=1
	_click(c.CHANGE_BELL)
	await _read("网铃",["网铃捕获","未生效","25%"])
	_test(c.state.bell=="net" and c.state.chance==25,"满血网铃无加成")
	_key(KEY_B)
	await _read("诱铃",["诱铃捕获","首次行动","生效","55%"])
	_test(c.state.lure_ready and c.state.chance==55 and c.state.turns==start.turns,"首行动与预览")
	_key(KEY_B)
	_test(c.state.bell=="" and c.state.chance==25,"换回潮铃")
	_key(KEY_3)
	_choice()
	_key(KEY_B)
	_key(KEY_B)
	_test(not c.state.lure_ready and c.state.chance==25,"错过首投")
	await _read("首投已过",["已错过"])
	_key(KEY_B)
	_key(KEY_B)
	var foe: Dictionary=c.runner._duel._teams[1][0]
	foe.hp=floori(foe.max_hp*.5)
	c._sync()
	_test(c.state.chance>=85 and c.moves[5].chance==c.state.chance,"网铃半血概率")
	foe.hp=1
	c._sync()
	await _read("低血",["100%","网铃捕获"])
	var settled:=wilds
	_key(KEY_C)
	_test(c.runner.event.kind=="capture" and c.runner.event.chance==100 and bag.net==0 and bag.lure==1,"投掷扣一次")
	c._process(.53)
	await _read("投掷中",["网铃","100%"])
	c._process(2)
	_test(c.state.outcome=="caught" and wilds==settled+1 and c.tools.entries.back().contains("100%"),"捕获一次与战报")
	await _read("野战结算",["捕获成功","返回磁砂海岸","查看新伙伴"])
	c.start_wild(_squad(),"crag",7,"rail")
	_choice()
	_key(KEY_B)
	_test(c.state.bell=="lure","跳过缺货项")
	c.runner._duel._teams[0][0].bell_bound=true
	c._sync()
	_key(KEY_C)
	_test(c.runner.phase=="choice" and bag.lure==1,"钟链不扣铃")


func _items() -> void:
	var bag:={"tonic":1,"cleanse":1,"group":1}
	var team:=_squad()
	team[0].hp-=9
	team[1].hp=1
	team[2].hp=0
	team[3].hp-=11
	team[4].gear="boots"
	c.item_bag=bag
	c.start_wild(team,"crag",7,"rail")
	_choice()
	await _inspect_panel("group",["群体回血药","高级回血药","净化药","共回60 HP","+40 HP","为全队使用"])
	await _inspect_panel("cleanse",["没有可净化"])
	_key(KEY_I)
	_key(KEY_LEFT)
	_test(c.switch_panel.kind=="cleanse" and c.switch_panel.index==0,"净化默认出战者")
	_key(KEY_ENTER)
	_test(c.switch_panel!=null and bag.cleanse==1,"无负面时不耗药")
	_key(KEY_LEFT)
	_key(KEY_ENTER)
	_test(bag.group==0 and c.state.teams[0][1].hp==41 and c.state.teams[0][2].hp==0,"群疗逐槽实际量")
	c._process(.37)
	await _read("群疗",["全队共恢复 60 HP","+9","+11","+40"])
	_choice()
	_test(c.tools.assists[0].healing==51 and c.tools.assists[0].actions==1,"辅助仅计队友实际治疗")
	c.runner._duel._teams[0][0].bell_bound=true
	c._sync()
	await _inspect_panel("cleanse",["钟链","保留增益"])
	_key(KEY_I)
	_click(c.switch_panel._tab(4))
	_click(c.switch_panel.PICK)
	_test(bag.cleanse==0 and not c.state.teams[0][0].has("bell_bound"),"净化钟链")
	c._process(.37)
	await _read("净化",["已净化 1 项状态"])
	_choice()
	_key(KEY_I)
	_key(KEY_TAB)
	_key(KEY_TAB)
	_key(KEY_2)
	var previous: Dictionary=c.runner.snapshot()
	var amount:=mini(150,previous.teams[0][1].max_hp-41)
	_key(KEY_ENTER)
	_test(c.state.teams[0][1].hp==41+amount and bag.tonic==0 and c.state.active[0]==0,"高级回血药")
	_test(c.state.bars[0]==50 and c.state.teams[0][0].ep==previous.teams[0][0].ep,"半条与能量")
	c._process(.37)
	await _read("高级回血",["高级回血药","恢复 %d HP"%amount])
	_choice()
	_key(KEY_5)
	_test(c.switch_panel.battle.options(4)[4].bar_gain==15,"选人按鞋子核对加成")
	_key(KEY_ESCAPE)
	_fight()
	_test(c.state.outcome=="won" and c.tools.highlights(c.state).size()==3,"完整战斗三项")
	await _read("三项",["MVP","关键击杀","最佳辅助","支援"])
	_key(KEY_B)
	await _read("战斗统计",["MVP","最佳辅助","关键击杀","治疗按实际受益者"])
	_key(KEY_ESCAPE)


func _feature() -> void:
	for i in 2:
		c.start_reactor(_squad(),true,true)
		_key(KEY_SPACE)
		_choice()
		_test(c.tools.assists.is_empty() and c.tools.last_ko.is_empty(),"新场清空评选")
		for cast in 2:
			c.runner._duel._battle.recover_ep(0,5)
			c._sync()
			_key(KEY_4)
			_test(c.runner.phase=="action" and c.runner.event.signature,"专属施放")
			c._process(.21)
			if cast==0:
				_test(c._feature()!="" and c._intro_progress()>0 and c.runner.progress==0,"每场首次完整分镜")
				c._process(.75)
				_test(c.runner.progress>0 and c._intro_progress()==1,"首次专属落点衔接")
			else:
				_test(c._feature()=="" and c.runner.progress>0 and c._short_cast(),"重复专属自动简化")
			await _read("专属演出",[],false)
			_key(KEY_SPACE)
			_choice()


func _reactor() -> void:
	for asset in ["arrival","stag","hall"]: _test(Stage.texture(asset)!=null,"机组美术 "+asset)
	var team:=_squad()
	for unit in team:
		unit.stage=Growth.Forms.count_for(unit.id)-1
		Growth.auto_spend(unit)
		unit.hp=unit.max_hp
	c.start_reactor(team,true,true)
	var opening:=c.runner.snapshot()
	_test(c.state.reactor and c.state.boss and c.state.grounded and c.intro_left>0,"机组入口")
	_key(KEY_W)
	_key(KEY_1)
	c._process(.31)
	await _read("开场第一格",["跳过"])
	_key(KEY_ESCAPE)
	var remaining:=c.intro_left
	c._process(5)
	_test(c.runner.paused and c.intro_left==remaining and c.runner.snapshot()==opening,"开场暂停")
	await _read("暂停",["左角降防","右角降攻","已接地","继续挑战"])
	_key(KEY_ESCAPE)
	c._process(1.10)
	await _read("开场第二格",["轰雷巨鹿","困难挑战","接地已修复","跳过"])
	_click(c._move_box(0))
	_test(c.intro_left==0 and c.runner.snapshot()==opening,"跳过不开战")
	_choice()
	_test(c.state.part==0,"默认本体")
	await _read("实战",["轰雷巨鹿","左角","右角","双角联动","已接地","左角护体"])
	_key(KEY_H)
	var status:=await _read("状态",["双角联动","左角护体"])
	_test(not status.contains("塔钳"),"不串旧首领")
	_key(KEY_ESCAPE)
	_click(c._target_box(1))
	var enemy=c.runner._duel._boss
	enemy.charging=true
	enemy.parts[1].hp=1
	c._sync()
	var text:=await _read("蓄力预警",["双角蓄力","断角打断或防御"])
	_test(not text.contains("双角过载"),"隐藏下次选招")
	_key(KEY_1)
	_test(c.runner.event.get("interrupted",false) and c.state.part==0 and c.state.horns==1,"断角并打断")
	_test(c._target_point(c.runner.event)==Stage.anchor(1) and c._field_state().horns==2,"落点与命中前不穿帮")
	c._process(.45)
	await _read("断角演出",["左角断裂","引雷中断"])
	c._process(.18)
	await _read("碎片",["左角断裂"])
	_choice()
	_key(KEY_W)
	_test(c.state.part==0 and c.state.parts[1].hp==0,"不再选断角")
	await _read("断角无效操作",["左角已击破，请改选其他部位"])
	_key(KEY_E)
	enemy.staggered=false
	enemy.stage=2
	enemy.charging=true
	enemy.parts[2].hp=1
	c._sync()
	await _read("独角",["狂雷","单角蓄力","已击破"])
	_key(KEY_1)
	c._process(.47)
	await _read("第二次断角",["右角断裂"])
	_choice()
	_test(c.state.horns==0,"双角已断")
	_key(KEY_Q)
	var settled:=bosses
	_fight()
	_test(bosses==settled+1,"boss_finished 一次")
	c._process(10)
	_test(bosses==settled+1 and c.intro_left==0,"结束后不再进入开场")
	_test(c.state.outcome=="won","困难机组胜场")
	c.route_report="雾礁线恢复通行   ·   过载挑战开放"
	c.summary="首胜  +180 金币  ·  轮机轴承"
	c.xp_report="参战伙伴每只获得 120 经验，后备伙伴获得 90 经验。"
	c.prize_report="+32 金币"
	text=await _read("机组结算",["返回深海机组","战斗统计"])
	_test(not text.contains("灯塔") and not text.contains("专属技能已解锁"),"机组结算无错误文案")
	c.unlock_report="解锁专属技能 · 浪花獭、灯囊螺、磁砂蚤、苇笛鹭、炉脊巨獾、凌风笙鹭"
	await _read("首胜同时解锁",["过载挑战开放","专属技能已解锁","凌风笙鹭","首胜","+32 金币"])
	_key(KEY_B)
	await _read("机组统计",["轰雷巨鹿","战斗统计"])
	_key(KEY_ESCAPE)
	c.tools.prefs.simple=true
	var weak:=_unit("crag",1)
	weak.hp=1
	c.start_reactor([weak],false,false)
	_test(c.intro_left==0 and not c.state.hard and not c.state.grounded and c.state.horns==2 and c.route_report=="","简化跳过开场并重置")
	_fight()
	await _read("败场",["直接重试","返回深海机组"])
	_key(KEY_R)
	_test(retries==1 and bosses==settled+2,"败场重试信号")
	c.start_reactor([weak],true,false)
	_fight()
	_test(c.state.hard and c.state.outcome=="lost" and bosses==settled+3,"困难败场单次结算")
	await _read("困难败场",["调整阵容，再战一次","直接重试"])
	c.tools.prefs.simple=false
	c.start_reactor(team)
	c._process(3)
	_test(c.intro_left==0 and c.state.turns==0,"开场自然结束")
	# 从完整普通机组自然引雷到释放，覆盖攻击动作、预警与名牌。
	var seen:={}
	for step in 65:
		if c.runner.phase=="action" and c.runner.event.side==1:
			var name: String=c.runner.event.name
			var releasing: bool=c.runner.before.charging
			if name not in seen:
				seen[name]=true
				c._process(.28)
				await _read("首领起手 "+name,[name])
				c._process(.15)
				await _read("首领命中 "+name)
				if releasing: break
		elif c.runner.phase=="choice":
			if c.state.charging: await _read("蓄力回合",["双角蓄力"])
			_key(KEY_3)
		elif c.runner.phase=="result": break
		c._process(3)
	_test("双角引雷" in seen and "双角过载" in seen,"自然引雷和释放")
	c.start_boss(team)
	_choice()
	await _read("旧首领",["灯塔","巨钳","本体"])
	_test(not c.state.reactor and c.intro_left==0,"不会残留机组")


func _run() -> void:
	c=Screen.new()
	root.add_child(c)
	c.set_process(false)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.battle_speed=1
	c.boss_finished.connect(func(_s): bosses+=1)
	c.wild_finished.connect(func(_s): wilds+=1)
	c.retry_requested.connect(func(): retries+=1)
	await _island()
	await _bells()
	await _items()
	await _feature()
	await _reactor()
	print("P14_BUI checks=%d errors=%d frames=%d wild=%d bosses=%d"%[checks,errors,c.frames,wilds,bosses])
	c.queue_free()
	await process_frame
	quit(1 if errors else 0)
