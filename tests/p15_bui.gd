extends SceneTree
## 使用内存队伍与空偏好路径。--shots 仅供带渲染器的隔离目录检查。
const Growth=preload("res://battle/growth.gd")
const Species=preload("res://battle/species.gd")
const Whale=preload("res://ui/abyss_stage.gd")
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
var chiefs:=0
var trainers:=0
var returns:=0
var retries:=0
var cues:=PackedStringArray()
var shots:=false


func _initialize() -> void:
	root.set_meta("journey_file","")
	shots="--shots" in OS.get_cmdline_user_args()
	seed(280015)
	_run.call_deferred()


func _check(ok:bool,label:String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<22: push_error("P15_BUI "+label)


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


func _team() -> Array:
	var team:=[]
	for id in ["spark","ember","reed","tide","ex11","crag"]: team.append(_unit(id))
	return team


func _choice() -> void:
	for i in 55:
		if c.runner.phase in ["choice","result"]: break
		if c.switch_panel: _key(KEY_ENTER)
		else: c._process(4)
	_check(c.runner.phase=="choice","进入选招 "+c.runner.phase)


func _best() -> int:
	var result:=-1
	for i in 4:
		var move:Dictionary=c.moves[i]
		if not move.enabled: continue
		if result<0 or move.get("damage",0)>c.moves[result].get("damage",0): result=i
	return result


func _finish() -> void:
	for i in 900:
		if c.runner.phase=="result": break
		if c.switch_panel: _key(KEY_ENTER)
		elif c.runner.phase=="choice":
			if c.state.whale:
				for part in [1,2,0]:
					if c.state.parts[part].hp==0: continue
					c._choose_target(part)
					break
			var slot:=_best()
			_check(slot>=0,"有合法招式")
			if slot<0: break
			c._submit(slot)
		else: c._process(4)
	_check(c.runner.phase=="result","战斗结算")


func _speed() -> void:
	c.start_wild(_team(),"spark",8)
	var before:=c.runner.snapshot()
	for rate in [2,3,4]:
		_key(KEY_X)
		_check(c.battle_speed==rate and c.runner.snapshot()==before,"键盘切换 "+str(rate))
	await _frame("speed",["倍速 4×"])
	_key(KEY_O)
	_key(KEY_5)
	_check(c.battle_speed==1,"从四倍回一倍")
	_key(KEY_O)
	for rate in [2,3,4,1]:
		_click(c.SPEED_BOX)
		_check(c.battle_speed==rate and c.runner.snapshot()==before,"鼠标切换 "+str(rate))
	var dummy:=func(n:int,enabled:=true):return {"enabled":enabled,"kind":"attack","damage":n}
	_check(Hud.damage_range([dummy.call(7),dummy.call(72,false),dummy.call(15)])=="7–15","区间只取可用攻击")
	_check(Hud.damage_range([dummy.call(0),dummy.call(0)])=="0","固定免伤区间")
	_check(Hud.damage_range([{"kind":"guard","enabled":true}])=="","仅防守不显示区间")
	_check(Hud.effect("破绽2",{}).remain=="受击剩 2 次" and Hud.effect("灼伤2",{}).remain=="攻击剩 2 次","状态倒计数按触发条件")
	_check(Hud.effect("岩甲2",{}).remain=="2 / 3 层" and Hud.effect("护盾10",{}).remain=="剩 10 点","层数与吸收量分开")


func _dive() -> void:
	var team:=_team()
	team[0].hp=0
	team[1].hp-=48
	var snapshot:=team.duplicate(true)
	c.contest_title="深渊精英"
	c.contest_id="dive"
	c.item_bag={"tonic":1,"group":1}
	_check(c.start_dive(team,[_unit("crag",9),_unit("ex31",9)],["edge","pulse","tide"]),"远征精英战")
	_check(c.state.trainer and c.state.dive and not c.state.whale and c.state.active[0]==1,"跳过已倒下的首发")
	_check(c.state.teams[0][1].hp==snapshot[1].hp and c.state.teams[0][0].hp==0,"保持伤势")
	_choice()
	await _frame("dive",["深渊精英","可用招式伤害","预计伤害"])
	_key(KEY_ESCAPE)
	await _frame("dive-pause",["返回航线","继续挑战","共振脉冲","深渊锋刃"])
	_click(c.DIVE_RESUME)
	_check(not c.runner.paused,"继续对战")
	_key(KEY_I)
	_check(c.switch_panel!=null,"战斗道具可用")
	_key(KEY_ESCAPE)
	c.runner._duel._teams[1][0].hp=1
	c._sync()
	c.selected=0
	await _frame("replacement",["击倒","替补"])
	var total:=cues.size()
	c._submit(0)
	c._process(.02)
	_check(cues.size()==total,"命中前不响")
	c._process(.42)
	_check(cues.size()==total+1 and cues[-1]=="hit","命中时播放")
	c._process(.13)
	_check(cues.size()==total+1,"一击一次")
	c.battle_speed=4
	_finish()
	_check(c.state.outcome=="won" and trainers==1 and chiefs==0 and cues[-1]=="win","普通胜利只结算一次")
	_check(team==snapshot,"胜利不改原队")
	await _frame("dive-end",["航路已打通","返回航线","战斗统计"])
	_key(KEY_ENTER)
	_check(returns==1,"结算返回")
	c.battle_speed=1


func _whale() -> void:
	for id in ["arrival","whale","hall"]: _check(Whale.texture(id)!=null,"远征美术 "+id)
	var team:=_team()
	team[0].hp=0
	var before:=team.duplicate(true)
	c.contest_title="深渊涡轮鲸"
	c.contest_id="whale"
	c.item_bag={"group":1,"potion":2}
	var old:=cues.size()
	_check(c.start_whale(team,["breaker","cell","pulse","edge","shell"]),"启动首领")
	_check(c.state.dive and c.state.whale and c.state.boss and c.state.active[0]==1 and c.intro_left>0,"首领自动补位")
	_check(cues.size()==old+1 and cues[-1]=="sonar","入场声呐一次")
	var initial:=c.runner.snapshot()
	c._process(.3)
	await _frame("eye",["跳过"])
	_key(KEY_ESCAPE)
	var remaining:=c.intro_left
	c._process(3)
	_check(c.runner.paused and c.intro_left==remaining and c.runner.snapshot()==initial,"入场暂停")
	await _frame("pause",["深渊涡轮鲸","鸣囊","涡轮","返回航线","破甲猎手","继续挑战"])
	_key(KEY_ESCAPE)
	c._process(1.6)
	await _frame("intro",["跳过","深海远征","深渊涡轮鲸"])
	_key(KEY_SPACE)
	_check(c.intro_left==0 and c.runner.snapshot()==initial,"跳过不改变行动")
	_choice()
	var text:=await _frame("whale",["深渊涡轮鲸","鸣囊","涡轮","本体","浅层","储能","可用招式伤害"])
	_check(not text.contains("灯塔") and not text.contains("左角"),"不显示上一只的说明")
	_key(KEY_H)
	await _frame("status",["深渊涡轮鲸","出战状态"])
	_key(KEY_H)
	var whale=c.runner._duel._boss
	# 单独固定部位血量与蓄力，只核对命中点和画面时序。
	whale.charging=true
	whale.parts[1].hp=1
	whale.parts[2].hp=1
	_key(KEY_W)
	_check(c.state.part==1 and c.moves[0].damage==1,"选中涡轮")
	await _frame("charge",["旋涡","击破","储能"])
	var breaks:=cues.count("break")
	_key(KEY_1)
	_check(c.runner.event.broken_part==1 and c.runner.event.interrupted and c.state.part==0,"涡轮打断旋涡")
	_check(c._field_state().parts[1].hp==1 and c._target_point(c.runner.event)==Whale.anchor(1),"命中前原部位")
	c._process(.45)
	await _frame("turbine",["涡轮破裂","旋涡中断"])
	_check(cues.count("break")==breaks+1 and c._field_state().parts[1].hp==0,"击破时点")
	_choice()
	_key(KEY_W)
	await _frame("invalid",["涡轮已击破"])
	_click(c._target_box(2))
	_check(c.state.part==2,"点击选择鸣囊")
	_key(KEY_1)
	c._process(.43)
	await _frame("sac",["鸣囊破裂","吸能停止"])
	_check(cues.count("break")==breaks+2 and c._target_point(c.runner.event)==Whale.anchor(2),"鸣囊独立落点与音效")
	_choice()
	_key(KEY_Q)
	whale.body.hp=whale.body.max_hp/2+1
	whale.parts[0].hp=whale.body.hp
	c._sync()
	_key(KEY_1)
	c._process(.41)
	await _frame("depth",["巨鲸潜入深层"])
	_choice()
	await _frame("deep",["深层","双部位已破","已击破"])
	_finish()
	c._process(20)
	_check(chiefs==1 and c.state.outcome=="won" and c.state.teams[0][0].hp==0,"鲸战胜利只结算一次")
	_check(team==before,"未改写原队")
	c.summary="成功抵达深渊，守卫信号消散。"
	c.prize_report="+ 220 金币"
	await _frame("win",["巨鲸已平息","返回航线","战斗统计","金币"])
	_key(KEY_B)
	await _frame("report",["深渊涡轮鲸","伤害","治疗","承伤"])
	_key(KEY_ESCAPE)
	_click(c.EXIT_WILD)
	_check(returns==2,"鼠标返回航线")


func _pressure() -> void:
	c.tools.prefs.simple=true
	var weak:=_unit("tide",1)
	weak.hp=1
	c.start_whale([weak])
	_check(c.intro_left==0 and c.state.whale and c.state.boons.is_empty(),"简化跳过入场且清除强化")
	_finish()
	var loss:=await _frame("lost",["挑战失利","返回航线"])
	_key(KEY_R)
	_click(c.RETRY_BOX)
	_check(c.state.outcome=="lost" and chiefs==2 and retries==0 and not loss.contains("重试"),"败场不提供重试")
	c.tools.prefs.simple=false
	c.start_whale(_team())
	c._process(3)
	_check(c.intro_left==0 and c.state.turns==0,"入场自然结束")
	var seen:={}
	for turn in 96:
		if c.runner.phase=="result": break
		if c.switch_panel: _key(KEY_ENTER)
		elif c.runner.phase=="choice":
			if c.state.charging and not seen.has("charging"):
				await _frame("vortex-warning",["旋涡","防御"])
				seen.charging=true
			_key(KEY_3)
		elif c.runner.phase=="action" and c.runner.event.side==1:
			var move:=c.runner.event
			var move_name:String=move.name
			if not seen.has(move_name):
				seen[move_name]=true
				c._process(.19)
				await _frame("windup-"+str(turn),[move_name])
				c._process(.23)
				await _frame("strike-"+str(turn))
				if move.get("vortex",false): break
			c._process(2)
		else: c._process(2)
	_check(seen.has("鸣囊虹吸") and seen.has("深渊旋涡"),"自然施放虹吸和旋涡")
	_key(KEY_ESCAPE)
	_click(c.DIVE_BACK)
	_check(returns==3 and chiefs==2,"战中暂停可退回航线")
	c.contest_id="sandbox"
	c.contest_title="模拟对战"
	c.start_dive(_team(),[_unit("ray",2)])
	_key(KEY_ESCAPE)
	var page:=await _frame("sandbox",["开发者测试","模拟对战","返回测试"])
	_check(not page.contains("航线"),"控制台独立返回")
	_key(KEY_T)
	_check(returns==4 and trainers==1,"T 退出战斗不结算")
	c.start_whale([weak])
	_key(KEY_SPACE)
	_finish()
	await _frame("trial",["返回测试"])
	_check(chiefs==3 and not c._can_retry(),"模拟鲸战仅结算一次")
	c.contest_title=""
	c.contest_id=""
	c.start_boss(_team())
	_choice()
	await _frame("legacy",["巨钳","灯塔"])
	_check(not c.state.whale and not c.state.dive and c.intro_left==0,"回到旧首领无远征残留")


func _run() -> void:
	c=Screen.new()
	root.add_child(c)
	c.set_process(false)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.battle_speed=1
	c.boss_finished.connect(func(_s):chiefs+=1)
	c.trainer_finished.connect(func(_s):trainers+=1)
	c.return_requested.connect(func():returns+=1)
	c.retry_requested.connect(func():retries+=1)
	c.cue.connect(func(key):cues.append(key))
	await _speed()
	await _dive()
	await _whale()
	await _pressure()
	print("P15_BUI checks=%d errors=%d frames=%d bosses=%d trainers=%d"%[checks,errors,c.frames,chiefs,trainers])
	c.queue_free()
	await process_frame
	quit(1 if errors else 0)
