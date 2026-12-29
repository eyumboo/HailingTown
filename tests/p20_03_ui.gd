extends SceneTree
## 真实战斗控件逐帧核对。-- --shots 在隔离的渲染视口输出 PNG。
const Screen := preload("p17_bui.gd").Screen
const Growth := preload("res://battle/growth.gd")
const Species := preload("res://battle/species.gd")
var c: Screen
var checks := 0
var errors := 0
var shots := false
var returned := 0
var bosses := []
var wilds := []


func _initialize() -> void:
	seed(200313)
	root.set_meta("journey_file","")
	shots = "--shots" in OS.get_cmdline_user_args()
	if shots:
		if DisplayServer.get_name()=="headless":
			quit(2)
			return
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://p20_03"))
	_run.call_deferred()


func _check(ok: bool,label: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<24: printerr("FAIL ",label)


func _frame(name: String, expected := [], layout := true, record := true) -> void:
	var before := c.runner.snapshot()
	var n := c.frames
	c.queue_redraw()
	await process_frame
	await process_frame
	_check(c.runner.snapshot()==before and c.frames>n,name+" 重绘只读")
	var line := " ".join(c.labels)
	for item in expected:
		_check(line.contains(item),name+" 缺少 "+item)
	if layout: _check(c.issues.is_empty(),name+" 版面 "+" / ".join(c.issues))
	if shots and record:
		var pic := root.get_texture().get_image()
		_check(pic!=null and pic.save_png("user://p20_03/"+name+".png")==OK,name+" 实机截图")


func _unit(id: String,level := 20) -> Dictionary:
	var u := Species.make(id)
	u.stage=Growth.Forms.count_for(id)-1
	u.level=level
	u.iv=[2,2,2,2,2,2]
	u["trait"]={"name":"坚韧"}
	Growth.ensure(u)
	Growth.auto_spend(u)
	Growth.equip(u,3,Growth.SIGNATURE_INDEX)
	u.hp=u.max_hp
	return u


func _key(code: Key) -> void:
	var key := InputEventKey.new()
	key.pressed=true
	key.keycode=code
	c.handle_input(key)


func _turn(side := 0) -> void:
	var d := c.runner._duel
	d._battle.shift_bar(1-side,-200)
	d._battle.shift_bar(side,100)
	d._battle.recover_ep(side,5)
	c.runner._resume_battle()
	c._sync()


func _boss() -> void:
	var party := [_unit("bay04"),_unit("bay06"),_unit("ex18")]
	c.contest_id="medusa"
	_check(c.start_medusa(party,false,0) and c.intro_left>0,"普通开场")
	var initial := c.runner.snapshot()
	c._process(.48)
	await _frame("01-eyes",["跳过"])
	c._process(1.73)
	await _frame("02-intro",["千腕灯母","潮汐神殿","Lv.18"])
	_key(KEY_ESCAPE)
	await _frame("03-pause",["Q 本体","W 触手","E 幻象","低潮"])
	_key(KEY_ESCAPE)
	_key(KEY_SPACE)
	_check(c.runner.snapshot()==initial and c.intro_left==0,"开场和跳过不读条")
	_turn()
	await _frame("04-first",["千腕灯母","触手","未现身","低潮"])
	_key(KEY_E)
	_check(c.state.part==0 and c.warning_reason.contains("七成"),"幻象尚未现身")
	_key(KEY_W)
	_check(c.state.part==1,"选中触手")
	_key(KEY_1)
	c._process(.36)
	_check(c.runner.event.part==1 and c._target_point(c.runner.event)==c.Lamp.anchor(1),"命中位置")
	await _frame("05-hit",[],false)
	c._process(4.)
	var boss=c.runner._duel._boss
	boss.select_part(0)
	boss.take_hit(320)
	_turn()
	_key(KEY_E)
	await _frame("06-echo",["幻象护体","解除本体减伤","千腕灯母"])
	_check(c.state.part==2 and c.state.stage==2,"可选中幻象")
	boss._beats=1
	_turn(1)
	c._process(1.)
	_check(c.runner.event.name=="引潮蓄雷","第二阶段开始蓄雷")
	c._process(.42)
	await _frame("07-wind",["引潮蓄雷"],false)
	c._process(3.)
	for i in 8:
		if c.runner.phase=="choice": break
		c._process(1.)
	_check(c.runner.phase=="choice" and c.state.charging,"有反制时间")
	await _frame("08-warning",["雷暴将至","55","击破部位"])
	boss.parts[2].hp=1
	_key(KEY_E)
	_key(KEY_1)
	c._process(.47)
	_check(c.runner.event.get("interrupted",false) and c.runner.event.part==2 and c._target_point(c.runner.event)==c.Lamp.anchor(2),"破幻打断")
	await _frame("09-break",["蓄雷中断"],false)
	c._process(3.)
	_turn()
	await _frame("10-stagger",["已击破","灯芯暗淡"])
	boss.take_hit(boss.body.hp-1)
	_turn()
	_key(KEY_Q)
	_key(KEY_1)
	c._process(4.)
	c._process(4.)
	_check(bosses.size()==1 and bosses[0].outcome=="won","普通只结算一次")
	await _frame("11-win",["千腕灯母已平息","返回潮汐神殿"])
	_key(KEY_ENTER)
	_check(returned==1,"返回地图")
	c.contest_id="medusa_hard"
	c.start_medusa(party,true,2)
	c._process(2.1)
	await _frame("12-hard",["困难","Lv.20","高潮"])
	_key(KEY_SPACE)
	boss=c.runner._duel._boss
	_check(boss.parts[1].hp>0 and boss.stage==1 and not boss.charging,"重新挑战不继承战况")
	boss.take_hit(roundi(boss.body.hp*.7))
	_turn(1)
	c._process(.5)
	c._process(2.)
	_check(c.state.stage==3 and c.state.charging,"三阶段连续蓄雷")
	_turn()
	_key(KEY_3)
	c._process(2.)
	_turn(1)
	c._process(.5)
	c._process(.394)
	await _frame("13-strike",["千灯雷暴"],false)
	c._process(2.)
	var weak := _unit("bay01")
	weak.hp=1
	c.tools.prefs.simple=true
	c.start_medusa([weak],true,1)
	_check(c.intro_left==0,"简化跳过首领入场")
	_turn(1)
	for i in 4: c._process(3.)
	_check(bosses.size()==2 and bosses[1].outcome=="lost" and c._can_retry(),"战败只结算一次，可重赛")
	await _frame("14-lost",["提前防御","直接重试"])
	c.tools.prefs.simple=false
	c.contest_id=""


func _options() -> void:
	var party := [_unit("bay04")]
	c.quick_wild=true
	c.rare_intro_enabled=false
	c.start_wild(party,"bay02",12,"flats",true)
	_check(c.intro_left==0 and c.state.teams[1][0].rare,"关闭珍稀开场不影响个体")
	_turn()
	_key(KEY_F)
	c._process(.34)
	_check(c.runner.phase=="action","珍稀结算不加速")
	c._process(3.)
	c.rare_intro_enabled=true
	c.start_wild(party,"bay01",13,"coral",true)
	_check(c.intro_left>0.,"珍稀开场可重启")
	_key(KEY_SPACE)
	_turn()
	await _frame("15-rare",["珍稀"])
	c.start_wild(party,"bay02",12,"flats")
	_turn()
	await _frame("16-wild",["镜盐滩"])
	_key(KEY_F)
	c._process(.34)
	_check(c.runner.phase=="result" and wilds.size()==2 and wilds[-1].outcome=="escaped","普通野战快速返回")
	c.quick_wild=false
	for i in range(1,11):
		var id := "bay%02d"%i
		var u := _unit(id)
		c.start_trainer([u],[_unit("oat")])
		_turn()
		var preview: Dictionary=c.moves[3]
		_key(KEY_4)
		_check(c.runner.event.name==preview.name and c.runner.event.hits==preview.hits and c.runner.event.damage==preview.damage,id+" 成长专属")
		c._process(.37)
		await _frame(id+"-title",["专属"],false,i==1)
		c._process(.94)
		await _frame(id+"-attack",[],false,i==1)
		c._process(5.)


func _run() -> void:
	c=Screen.new()
	root.add_child(c)
	c.set_process(false)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.battle_speed=1
	c.tools.prefs.simple=false
	c.boss_finished.connect(func(s): bosses.append(s))
	c.wild_finished.connect(func(s): wilds.append(s))
	c.return_requested.connect(func(): returned+=1)
	await _boss()
	await _options()
	print("P20_03_UI checks=",checks," errors=",errors," frames=",c.frames," shots=",shots)
	c.queue_free()
	await process_frame
	quit(1 if errors else 0)
