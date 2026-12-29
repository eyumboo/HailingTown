extends SceneTree
## 使用内存队伍与空偏好路径。--shots 仅供带渲染器的隔离目录检查。
const Growth=preload("res://battle/growth.gd")
const Species=preload("res://battle/species.gd")
const Ultimate=preload("res://battle/ultimate.gd")
const Hud=preload("res://ui/deep_sea.gd")


class Screen:
	extends "res://ui/duel_view.gd"
	var frames:=0
	var labels:=PackedStringArray()
	var areas:Array[Rect2]=[]
	var issues:=PackedStringArray()

	func _clear_words() -> void:
		areas.clear()
		labels.clear()
		issues.clear()

	func _draw() -> void:
		_clear_words()
		super()
		frames+=1

	func panel(box:Rect2,fill:=BLUE,edge:=GOLD,shadow:=true) -> void:
		if roundi(box.size.x) in [1196,954,726,688,606,564]: _clear_words()
		super(box,fill,edge,shadow)

	func caption(line:String, at:Vector2, size:int, color:Color, face:Font=null, stroke:=0, outline:=INK) -> void:
		if line.is_empty(): return
		var width:float=(face if face else heavy).get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		var bounds:=Vector2(width,size)
		var rect:=Rect2((at-bounds*.5).round(),bounds)
		if not VIEW.encloses(rect) or size<12: issues.append("过小或越界 "+line)
		for i in areas.size():
			if rect.intersects(areas[i]): issues.append(labels[i]+" / "+line)
		areas.append(rect)
		labels.append(line)
		super(line,at,size,color,face,stroke,outline)


var c:Screen
var checks:=0
var errors:=0
var returns:=0
var retries:=0
var cues:=PackedStringArray()
var shots:=false


func _initialize() -> void:
	root.set_meta("journey_file","")
	shots="--shots" in OS.get_cmdline_user_args()
	seed(290016)
	_run.call_deferred()


func _check(ok:bool,label:String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<22: push_error("P16_BUI "+label)


func _key(code: Key) -> void:
	var key:=InputEventKey.new()
	key.pressed=true
	key.keycode=code
	c.handle_input(key)


func _click(rect: Rect2) -> void:
	var mouse:=InputEventMouseButton.new()
	mouse.position=rect.get_center()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	c.handle_input(mouse)


func _frame(name:String,expect:Array=[],layout:=true) -> String:
	var last:=c.frames
	var battle:=c.runner.snapshot()
	var total:=cues.size()
	c.queue_redraw()
	await process_frame
	await process_frame
	if shots: _check(root.get_texture().get_image().save_png("user://bui-"+name+".png")==OK,"保存 "+name)
	var words:=" ".join(c.labels)
	_check(c.frames>last and not words.is_empty(),name+" 绘制")
	if layout: _check(c.issues.is_empty(),name+" "+", ".join(c.issues))
	_check(c.runner.snapshot()==battle and total==cues.size(),name+" 仅重绘")
	for item in expect: _check(words.contains(item),name+" 缺少 "+item)
	return words


func _unit(id:String,level:=20) -> Dictionary:
	var unit:=Species.make(id)
	unit.level=level
	unit.stage=Growth.Forms.count_for(id)-1
	unit.iv=[1,1,1,1,1,1]
	unit.trait={"name":"坚韧"}
	Growth.ensure(unit)
	Growth.auto_spend(unit)
	if level>=5: Growth.equip(unit,3,Growth.SIGNATURE_INDEX)
	unit.hp=unit.max_hp
	return unit


func _choice() -> void:
	for i in 50:
		if c.runner.phase in ["choice","result"]: break
		if c.switch_panel: _key(KEY_ENTER)
		else: c._process(4.0)
	_check(c.runner.phase=="choice","进入选招")


func _hover(box: Rect2) -> void:
	var mouse:=InputEventMouseMotion.new()
	mouse.position=box.get_center()
	c.handle_input(mouse)


func _roster() -> Array:
	var team:=[]
	for id in ["ember","ex18","tide","ex44","ex45","reed"]:
		team.append(_unit(id,14 if id=="ex45" else 20))
	return team


func _guards() -> void:
	c.start_wild([_unit("tide",14)],"spark",10)
	_choice()
	_check(c.fill_ultimate(),"预充满")
	var state:=c.runner.snapshot()
	_key(KEY_U)
	_check(c.runner.phase=="choice" and state==c.runner.snapshot(),"未达级不行动")
	await _frame("locked",["15 级解锁","潮汐回响","野生不释放"])
	_key(KEY_F)
	_check(c.runner.event.kind=="escape","保留 F 逃跑")
	c.start_wild([_unit("reed"),_unit("ex44")],"reed",16)
	_choice()
	_check(c.state.charge[0]<100,"新场能量重置")
	c.fill_ultimate()
	var before:=c.runner.snapshot()
	_check(c.ultimate_move.enabled and c.ultimate_move.name==Ultimate.info("reed").name,"新家族已开放")
	await _frame("released",[Ultimate.info("reed").name,"100 / 100","F7","本场自动"])
	_key(KEY_I)
	_check(c.switch_panel!=null,"道具")
	_key(KEY_ESCAPE)
	_key(KEY_R)
	_check(c.switch_panel!=null,"接力")
	_key(KEY_ESCAPE)
	_key(KEY_5)
	_check(c.switch_panel!=null,"换人")
	await _frame("swap",[],false)
	_key(KEY_2)
	if c.switch_panel!=null: _key(KEY_ENTER)
	_choice()
	_check(c.state.active[0]==1 and c.state.charge[0]==100 and c.ultimate_move.enabled,"换人继承全队能量")
	await _frame("transfer",["深海寂静","100 / 100"])
	c.start_trainer(_roster(),_roster())
	_choice()
	before=c.runner.snapshot()
	_key(KEY_U)
	_check(c.runner.snapshot()==before and c.runner.phase=="choice","能量不足不扣行动")
	await _frame("charging",["还差","不耗 EP","100 能量"])
	_check(c.fill_ultimate() and c.fill_ultimate(1),"双方蓄满")
	_key(KEY_H)
	await _frame("status",["全队觉醒","出战状态"])
	_key(KEY_TAB)
	var teams:=await _frame("roster",["全队觉醒","15 级解锁",Ultimate.info("reed").name,"替补","可释放","上场后可用"])
	for u in _roster(): _check(teams.contains(Ultimate.info(u.id).name),"觉醒列表 "+u.id)
	_click(c.tools.ultimate_tab(c))
	_check(c.tools.page=="status","鼠标切换至状态")
	_key(KEY_H)
	_hover(Hud.RIVAL_ULTIMATE)
	await _frame("danger",["对手 · 终极","就绪"])
	_click(Hud.RIVAL_ULTIMATE)
	_check(c.tools.page=="ultimate","查看对手")
	_key(KEY_ESCAPE)
	_check(c.tools.page.is_empty(),"退出列表")


func _unlock() -> void:
	c.start_wild([_unit("ember",14)],"reed",1)
	for i in 36:
		if c.runner.phase=="result": break
		if c.runner.phase=="choice": _key(KEY_1)
		else: c._process(4)
	_check(c.runner.phase=="result" and c.state.outcome=="won","升级前战斗")
	c.show_training([_unit("ember",15)])
	await _frame("unlock",["熔炉暴走","终极技已解锁","自动加点","Lv.14"])


func _high_level() -> void:
	var unit:=_unit("sky01",40)
	_check(Growth.equip(unit,1,9) and unit.moves==[0,9,2,8],"高阶和专属共存")
	c.start_wild([unit],"sky06",24,"invertwood")
	_choice()
	var d:=c.runner._duel
	d._battle.recover_ep(0,5)
	c._sync()
	c.fill_ultimate()
	var skill:Dictionary=c.moves[1]
	_check(c.moves[3].get("upgraded",false) and skill.get("advanced",false) and skill.enabled,"40 级四招和独立觉醒槽")
	await _frame("sky-ready",[skill.name,c.moves[3].name,Ultimate.info(unit.id).name,"100 / 100","本场自动"])
	_key(KEY_2)
	_check(c.runner.event.get("advanced",false) and c.runner.event.damage==skill.damage and c.runner.event.name==skill.name,"高阶招实伤")
	_check(c.runner.snapshot().charge[0]==100 and c.runner.event.get("ultimate",false)==false,"高阶招不消耗觉醒能量")
	c._process(3.)


func _cast(id:String) -> void:
	var own:=_unit(id,15 if id=="ex18" else 20)
	own.hp-=51
	var friend:=_unit("reed")
	friend.hp-=36
	var inactive:=_unit("spark")
	inactive.hp=0
	c.start_trainer([own,friend,inactive],[_unit("crag")])
	_choice()
	c.fill_ultimate()
	var move:=c.ultimate_move
	var prev:=c.runner.snapshot()
	_check(move.enabled and move.name==Ultimate.DATA[id].name,id+" 可以施放")
	_hover(c.ULTIMATE)
	var words:=await _frame(id+"-preview",[move.name,"终极","100 / 100","不耗 EP"])
	_check(c.runner.snapshot()==prev,id+" 预览不改变状态")
	_check(words.contains(str(move.total_heal if id=="tide" else move.damage)),id+" 数值预览")
	var turns:int=prev.turns
	var records:=c.tools.entries.size()
	var sound:=cues.size()
	if id in ["ex18","tide"]: _click(c.ULTIMATE)
	else: _key(KEY_U)
	_check(c._is_ultimate() and c.runner.event.side==0 and c.runner.event.family==id,id+" 发招")
	_check(c.state.charge[0]==0 and c.state.turns==turns+1 and c.state.teams[0][0].ep==prev.teams[0][0].ep,id+" 只消耗全队能量和行动")
	c._process(.12)
	_check(cues.size()==sound and c._field_state().charge[0]==100,id+" 演出前段")
	c._process(.79)
	await _frame(id+"-cut",["跳过演出"],false)
	_check(c._in_cutin() and cues.size()==sound+1,id+" 专属镜头开场")
	_key(KEY_ESCAPE)
	var p:=c.runner.progress
	c._process(1.6)
	_check(c.runner.paused and c.runner.progress==p and not c._in_cutin(),id+" 镜头暂停")
	_key(KEY_ESCAPE)
	c._process(.72)
	await _frame(id+"-windup",[move.name])
	_check(cues.size()==sound+2 and c._field_state().charge[0]==100 and c._display_hp(0,0)==prev.teams[0][0].hp,id+" .64 前不提前消耗")
	_check(c.tools.entries.size()==records,id+" 未完成不写战报")
	c._process(.17)
	await _frame(id+"-impact",[move.name])
	var impact:String={"ember":"fire","ex18":"thunder","tide":"water","ex44":"sonar","ex45":"skill"}[id]
	_check(cues.size()==sound+3 and cues[-1]==impact and c._field_state().charge[0]==0,id+" 命中同步")
	if id=="tide":
		_check(c.state.teams[0][2].hp==0 and c.state.teams[0][1].hp==friend.max_hp,"只治疗存活队员")
	else: _check(c.runner.event.damage==move.damage and c.state.teams[1][0].hp==prev.teams[1][0].hp-move.damage,id+" 实伤等于预览")
	c._process(.36)
	await _frame(id+"-exit",[move.name])
	_check(cues.size()==sound+3,id+" 同次命中音只响一次")
	c._process(1)
	_check(c.tools.ultimates[0].get(0,0)==1 and c.tools.entries[-1].contains("终极") and c.tools.entries[-1].contains(move.name),id+" 战报记录")
	_key(KEY_L)
	await _frame(id+"-log",["终极",move.name])
	_key(KEY_ESCAPE)


func _pace() -> void:
	c.start_wild([_unit("ex18")],"tide",2)
	c.fill_ultimate()
	_choice()
	c.battle_speed=4
	_key(KEY_U)
	c._process(.23)
	await _frame("fast",["跳过演出"],false)
	c.contest_title="终极技试映"
	var film:=await _frame("movie",[],false)
	_check(not film.contains("跳过演出"),"自动试映隐藏跳过提示")
	c.contest_title=""
	var last:=cues.size()
	_click(c.SKIP_ULTIMATE)
	_check(c.runner.phase=="result" and cues.size()==last+2 and cues[-1]=="win","四倍速跳过只触发一次击破和胜利")
	_key(KEY_B)
	await _frame("stats",["战斗统计","终极 × 1"])
	_key(KEY_ESCAPE)
	c.tools.ultimate_mode=2
	c.start_trainer([_unit("ex44")],[_unit("crag")])
	_choice()
	c.fill_ultimate()
	last=cues.size()
	_key(KEY_U)
	c._process(.08)
	_check(cues.size()==last and not c._in_cutin(),"精简跳过蓄力和特写")
	await _frame("quick",["深海寂静"])
	_key(KEY_SPACE)
	_check(cues.size()==last+1 and cues[-1]=="sonar" and c.tools.ultimates[0].get(0,0)==1,"空格跳过只响命中")
	c.battle_speed=1
	c.tools.ultimate_mode=0


func _mirror() -> void:
	c.start_trainer([_unit("tide")],[_unit("ex18")])
	c.fill_ultimate(1)
	for i in 16:
		if c._is_ultimate(): break
		if c.runner.phase=="choice": _key(KEY_1)
		else: c._process(4)
	_check(c._is_ultimate() and c.runner.event.side==1,"对手自动发招")
	c._process(.99)
	await _frame("mirror",["跳过演出"],false)
	c._process(.85)
	await _frame("mirror-impact",["万雷震鼓","对手行动"])
	c._process(2)
	_check(c.tools.ultimates[1].get(0,0)==1,"对手统计")


func _sandbox() -> void:
	c.contest_id="sandbox"
	c.contest_title="模拟对战"
	_check(c.start_dive(_roster(),[_unit("crag")],["sparkle"],1) and c.state.difficulty==1 and c.state.charge[0]==30,"困难远征强化")
	_check(c.start_whale(_roster(),[],2) and c.state.difficulty==2,"大师巨鲸")
	_key(KEY_SPACE)
	_choice()
	_key(KEY_W)
	c.fill_ultimate()
	_hover(c.ULTIMATE)
	await _frame("whale",["大师","涡轮","预计伤害"])
	var damage:int=c.ultimate_move.damage
	var hp:int=c.state.parts[1].hp
	_key(KEY_U)
	c._process(1.85)
	await _frame("whale-impact",["熔炉暴走"])
	_check(c.state.parts[1].hp==hp-damage,"鲸战精确打击部位")
	c.start_boss(_roster())
	_key(KEY_ESCAPE)
	await _frame("sandbox",["开发者测试","返回测试","继续挑战"])
	_key(KEY_T)
	_click(c.DIVE_BACK)
	_check(returns==2,"普通首领返回测试")
	var weak:=_unit("tide",1)
	weak.hp=1
	c.start_boss([weak])
	for i in 18:
		if c.runner.phase=="result": break
		if c.runner.phase=="choice": _key(KEY_1)
		else: c._process(4.0)
	_check(c.state.outcome=="lost" and not c._can_retry(),"普通首领测试场禁用重试")
	var words:=await _frame("sandbox-loss",["返回测试","模拟失利"])
	_key(KEY_R)
	_check(not words.contains("重试") and retries==0,"无重赛")
	_key(KEY_ENTER)
	_check(returns==3,"结算返回测试")


func _run() -> void:
	c=Screen.new()
	root.add_child(c)
	c.set_process(false)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.battle_speed=1
	c.return_requested.connect(func():returns+=1)
	c.retry_requested.connect(func():retries+=1)
	c.cue.connect(func(key):cues.append(key))
	await _guards()
	await _unlock()
	_check(Ultimate.DATA.size()==120 and Ultimate.DATA.has_all(Species.WILD) and Species.WILD.size()==120,"全部 120 族")
	for id in ["ember","tide","ex18","ex44","ex45"]: await _cast(id)
	await _pace()
	await _mirror()
	await _sandbox()
	await _high_level()
	print("P16_BUI checks=%d errors=%d frames=%d"%[checks,errors,c.frames])
	c.queue_free()
	await process_frame
	quit(1 if errors else 0)
