extends SceneTree
## 使用内存队伍与空偏好路径。--shots 仅供带渲染器的隔离目录检查。
const Growth=preload("res://battle/growth.gd")
const Species=preload("res://battle/species.gd")
const Rail=preload("res://ui/beetle_stage.gd")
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
var bosses:=0
var returns:=0
var retries:=0
var cues:=PackedStringArray()
var shots:=false


func _initialize() -> void:
	root.set_meta("journey_file","")
	shots="--shots" in OS.get_cmdline_user_args()
	seed(310017)
	_run.call_deferred()


func _check(ok:bool,label:String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<22: push_error("P17_BUI "+label)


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
	if shots and not name.begins_with("family-"): _check(root.get_texture().get_image().save_png("user://bui-"+name+".png")==OK,"保存 "+name)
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
	for id in ["ex31","ex12","ex18","ex23","ex38","ex50"]:
		team.append(_unit(id))
	return team


func _beetle() -> void:
	c.start_beetle(_roster())
	_check(Rail.is_boss(c.state) and c.state.beetle.armor>0 and c.state.horns==2,"双触角和磁甲")
	var before:=c.runner.snapshot()
	c._process(.55)
	await _frame("eye",["跳过"])
	c._process(1.67)
	await _frame("intro",["磁轨天牛","海底轨道机库","Lv.17"])
	_key(KEY_ESCAPE)
	await _frame("pause",["触角","切断","挑战暂停"])
	_key(KEY_ESCAPE)
	_key(KEY_SPACE)
	_check(c.runner.snapshot()==before,"入场未提前读条")
	_choice()
	await _frame("beetle",["磁轨天牛","磁甲","左触角","右触角","磁甲吸附","速度"])
	_key(KEY_H)
	await _frame("status",["出战状态","磁轨天牛"])
	_key(KEY_TAB)
	await _frame("roster",["全队觉醒","极寒壁垒","山海倾覆"])
	_key(KEY_H)
	c.fill_ultimate()
	_hover(c.ULTIMATE)
	await _frame("preview",["山海倾覆","磁甲吸附","预计伤害"])
	var armor:int=c.state.beetle.armor
	var absorb:int=c.ultimate_move.get("magnet_absorbed",0)
	_key(KEY_U)
	c._process(1.83)
	_check(c.runner.event.get("magnet_absorbed",0)==absorb and c.state.beetle.armor==armor-absorb,"实际扣甲")
	await _frame("absorbed",["磁甲吸附"])
	_choice()
	var boss=c.runner._duel._boss
	boss.charging=true
	boss.parts[1].hp=1
	boss.parts[2].hp=1
	c._sync()
	_key(KEY_W)
	await _frame("charge",["磁轨冲锋","左触角","击破"])
	_key(KEY_1)
	_check(c.runner.event.get("broken_part",0)==1 and c.runner.event.get("interrupted",false) and c._target_point(c.runner.event)==Rail.anchor(1),"断角打断")
	c._process(.49)
	await _frame("broken",["左触角折断","冲锋中断"])
	_choice()
	_key(KEY_W)
	await _frame("invalid",["左触角已击破"])
	_click(c._target_box(2))
	_key(KEY_1)
	c._process(.49)
	_check(c.runner.event.get("broken_part",0)==2 and c.state.horns==0 and c._target_point(c.runner.event)==Rail.anchor(2),"断右角")
	await _frame("second",["右触角折断"])
	_choice()
	boss.armor=1
	boss.body.hp=roundi(boss.body.max_hp*.58)
	boss.parts[0].hp=boss.body.hp
	c._sync()
	_key(KEY_Q)
	_key(KEY_1)
	c._process(2.0)
	_choice()
	await _frame("reverse",["磁极反转","已卸甲","双触角已断"])
	boss.body.hp=roundi(boss.body.max_hp*.30)+1
	boss.parts[0].hp=boss.body.hp
	c._sync()
	_key(KEY_1)
	c._process(.41)
	await _frame("overload",["余电过载"])
	_choice()
	await _frame("hot",["余电过载","已卸甲"])
	boss.body.hp=1
	boss.parts[0].hp=1
	c._sync()
	_key(KEY_1)
	c._process(4)
	_check(c.state.outcome=="won" and bosses==1,"胜利只发一次")
	c.summary="轨道重开，列车再次驶向群山。"
	await _frame("win",["磁轨天牛已平息","返回海底轨道机库"])
	_key(KEY_B)
	await _frame("stats",["战斗统计","磁轨天牛"])
	_key(KEY_ESCAPE)
	_key(KEY_ENTER)
	_check(returns==1,"返回地区")
	c.start_beetle(_roster(),true,true)
	_key(KEY_SPACE)
	_choice()
	await _frame("hard",["Lv.20","困难","磁甲吸附"])
	_check(c.state.beetle.weakened and c.state.beetle.armor<c.state.beetle.max_armor,"削弱开场甲量")
	var seen:={}
	for i in 68:
		if c.runner.phase=="choice": _key(KEY_3)
		elif c.runner.phase=="result": break
		elif c.switch_panel: _key(KEY_ENTER)
		elif c.runner.phase=="action" and c.runner.event.side==1:
			var action:String=c.runner.event.name
			if action not in seen:
				seen[action]=true
				c._process(.23)
				await _frame("wind-"+str(i),[action])
				c._process(.21)
				await _frame("impact-"+str(i))
				if action=="磁轨冲锋": break
			c._process(2)
		else: c._process(2)
	_check("磁轨冲锋" in seen,"自然蓄轨冲锋")
	var unit:=_unit("ember",1)
	unit.hp=1
	c.start_beetle([unit],true)
	_key(KEY_SPACE)
	for i in 20:
		if c.runner.phase=="result": break
		if c.runner.phase=="choice": _key(KEY_1)
		else: c._process(3.0)
	_check(c._can_retry() and c.state.outcome=="lost" and bosses==2,"困难失败")
	await _frame("loss",["直接重试","切断电源"])
	_key(KEY_R)
	_check(retries==1,"困难重试")
	c.contest_id="sandbox"
	c.start_beetle(_roster())
	_key(KEY_SPACE)
	_key(KEY_ESCAPE)
	await _frame("sandbox",["磁轨天牛","返回测试"])
	_key(KEY_T)
	_check(returns==2,"暂停回测试")
	c.contest_id=""


func _zones() -> void:
	for id in Rail.ZONES:
		c.start_wild(_roster(),"ember",15,id)
		_choice()
		_check(c.arena==id and c._return_location()=="返回"+Rail.ZONES[id],id+" 返回")
		await _frame(id,[Rail.ZONES[id],"逃跑","终极"])
		_key(KEY_F)
		c._process(4)
		await _frame(id+"-exit",["返回"+Rail.ZONES[id]])
	for id in Rail.ROOMS:
		c.contest_id=id
		c.start_trainer(_roster(),[_unit("ex26")])
		_choice()
		_check(c.arena==Rail.ROOMS[id],id+" 训练师场景")
		await _frame(id,[Rail.ZONES[c.arena],"训练师"])
	c.contest_id=""


func _modes() -> void:
	var first:=_unit("ex23")
	var file:=ConfigFile.new()
	var base:="user://p17-bui-"+str(OS.get_process_id())
	var path:=base+".display.cfg"
	var settings=preload("res://ui/battle_tools.gd")
	root.set_meta("journey_file",base)
	file.set_value("display","simple",true)
	_check(file.save(path)==OK,"隔离显示偏好")
	c.tools.load_settings(root,c)
	_check(c.tools.ultimate_mode==2,"迁移旧简化偏好")
	c.tools.prefs.simple=false
	c.start_trainer([first],[_unit("crag",9)])
	_choice()
	_key(KEY_O)
	_key(KEY_6)
	await _frame("settings",["终极技演出","完整","简化技能演出","战斗倍速"])
	_key(KEY_6)
	_check(c.tools.ultimate_mode==1,"首次完整档")
	await _frame("first",["首次完整","每场同一招"])
	_key(KEY_O)
	for i in 2:
		_choice()
		c.fill_ultimate()
		var n:=cues.size()
		_key(KEY_U)
		c._process(.51)
		var text:=await _frame("first"+str(i),[],false)
		_check(c._small_ultimate()==(i==1) and text.contains("跳过演出")== (i==0),"同一招仅首次显示特写")
		_key(KEY_SPACE)
		_check(cues.size()==n+(2 if i==0 else 1),"简化仅保留主命中")
	_choice()
	_key(KEY_H)
	await _frame("wall",["壁垒","受击剩"])
	_key(KEY_H)
	c.start_trainer([first],[_unit("crag",9)])
	_choice()
	c.fill_ultimate()
	_key(KEY_U)
	_check(not c._small_ultimate(),"重开一场清空首演记录")
	_key(KEY_SPACE)
	_key(KEY_O)
	_click(c.tools._box(5))
	_key(KEY_O)
	var fresh=settings.new()
	fresh.load_settings(root,c)
	_check(fresh.ultimate_mode==2 and not fresh.prefs.simple,"终极偏好单独存取")
	for label in ["终极技试映","王牌试战"]:
		c.contest_title=label
		c.tools.prefs.simple=true
		c.start_trainer([first],[_unit("crag",9)])
		_choice()
		c.fill_ultimate()
		_key(KEY_U)
		c._process(.82)
		var title:=await _frame("theater-"+str(label.length()),[],false)
		_check(c._in_cutin() and is_equal_approx(c.runner.progress,.82/2.6),"试映强制全演出")
		_check(title.contains("跳过演出")== (label=="王牌试战"),"试映提示")
		_key(KEY_O)
		_key(KEY_6)
		_key(KEY_O)
		_key(KEY_SPACE)
		fresh=settings.new()
		fresh.load_settings(root,c)
		_check(fresh.ultimate_mode==2 and not fresh.prefs.simple,"试映不改原偏好")
	c.contest_title=""
	c.tools.prefs.simple=false
	c.tools.ultimate_mode=0
	c.tools.path=""
	root.set_meta("journey_file","")


func _families() -> void:
	var art=load("res://art/ultimate/ultimate_fx.gd")
	var tidal := Ultimate.DATA.keys().filter(func(id): return id.begins_with("bay"))
	var sky := Ultimate.DATA.keys().filter(func(id): return id.begins_with("sky"))
	var bloom := Ultimate.DATA.keys().filter(func(id): return id.begins_with("bud"))
	var amber := Ultimate.DATA.keys().filter(func(id): return id.begins_with("sun"))
	_check(Ultimate.DATA.size()-tidal.size()-sky.size()-bloom.size()-amber.size()==58 and tidal.size()==10 and sky.size()==20 and bloom.size()==12 and amber.size()==20,"原 58 族、遗湾 10 族与浮岛 20 族及腹地 12 族、沙海与列传 20 族终极技")
	for i in range(1,11): _check("bay%02d"%i in tidal,"遗湾终极技 %02d"%i)
	for i in range(1,21): _check("sky%02d"%i in sky,"浮岛终极技 %02d"%i)
	for i in range(1,13): _check("bud%02d"%i in bloom,"腹地终极技 %02d"%i)
	for i in range(1,21): _check("sun%02d"%i in amber,"沙海与列传终极技 %02d"%i)
	for id in Ultimate.DATA:
		var unit:=_unit(id,40 if id in sky or id in bloom or id in amber else 20)
		if id in sky or id in bloom or id in amber: _check(Growth.equip(unit,1,9),id+" 高阶装配")
		unit.hp-=52
		var friend:=_unit("ember")
		friend.hp-=32
		c.start_trainer([unit,friend],[_unit("crag",18)])
		_choice()
		if id in sky or id in bloom or id in amber:
			_check(c.moves[1].get("advanced",false) and c.moves[3].get("upgraded",false),id+" 满级出场")
		c.fill_ultimate()
		_hover(c.ULTIMATE)
		var m:=c.ultimate_move
		var special:bool=id in ["ex12","ex23","ex26","ex31","ex38","ex50"]
		var slug:String=id if special else "family-"+id
		_check(m.enabled and art.available(id),id+" 资源")
		await _frame(slug+"-preview",[m.name,"不耗 EP"])
		var turn:int=c.state.turns
		var hp:int=c.state.teams[1][0].hp
		_key(KEY_U)
		c._process(.85)
		_check(c._is_ultimate() and c.runner.event.family==id and c.state.turns==turn+1,id+" 动作")
		await _frame(slug+"-cut",["跳过演出"],false)
		c._process(1.03)
		var text:=await _frame(slug+"-hit",[m.name])
		if m.kind=="support":
			_check(c.state.teams[1][0].hp==hp and not text.contains("格挡") and c.runner.event.total_heal==m.total_heal,id+" 支援与预览一致")
		else:
			_check(c.runner.event.damage==m.damage,id+" 攻击与预览一致")
		c._process(2)
		_check(c.tools.ultimates[0].get(0,0)==1 and c.tools.entries[-1].contains("终极"),id+" 战报")


func _run() -> void:
	c=Screen.new()
	root.add_child(c)
	c.set_process(false)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.battle_speed=1
	c.boss_finished.connect(func(_s):bosses+=1)
	c.return_requested.connect(func():returns+=1)
	c.retry_requested.connect(func():retries+=1)
	c.cue.connect(func(key):cues.append(key))
	await _beetle()
	await _zones()
	await _modes()
	await _families()
	print("P17_BUI checks=%d errors=%d frames=%d families=%d"%[checks,errors,c.frames,Ultimate.DATA.size()])
	c.queue_free()
	await process_frame
	quit(1 if errors else 0)
