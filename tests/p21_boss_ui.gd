extends "p20_03_ui.gd"
## 沿用上版的隔离战斗视口、按键和文字越界检查。

var retries := 0


func _initialize() -> void:
	seed(214)
	root.set_meta("journey_file","")
	shots = "--shots" in OS.get_cmdline_user_args()
	if shots:
		if DisplayServer.get_name()=="headless":
			quit(2)
			return
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://p21_boss"))
	_run.call_deferred()


func _scene(label: String, words: Array, layout:=true) -> void:
	await _frame(label,words,layout,false)
	if shots:
		var pic := root.get_texture().get_image()
		_check(pic!=null and pic.save_png("user://p21_boss/"+label+".png")==OK,label+" 截图")


func _run() -> void:
	c=Screen.new()
	root.add_child(c)
	c.set_process(false)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.battle_speed=1
	c.tools.prefs.simple=false
	c.boss_finished.connect(func(s): bosses.append(s))
	c.return_requested.connect(func(): returned+=1)
	c.retry_requested.connect(func(): retries+=1)
	var team := [_unit("sky01",36),_unit("sky11",38),_unit("sky20",40)]
	c.contest_id="sky_boss"
	_check(c.start_sky_boss(team,false) and c.arena=="skytemple" and c.intro_left>0,"正常开场")
	var entry := c.runner.snapshot()
	c._process(.46)
	await _scene("00-sun",["跳过"])
	c._process(1.72)
	await _scene("00-title",["吞日神鸟","苍穹神殿","Lv.35"])
	_key(KEY_SPACE)
	_check(c.intro_left==0 and c.runner.snapshot()==entry,"跳过开场不读条")
	_turn()
	await _scene("01-enter",["吞日神鸟","白昼翼","黑夜翼","白昼护体","普通","朝晖"])
	c.clock=PI*1.5/3.55
	await _scene("01b-apex",["吞日神鸟","白昼护体"])
	_key(KEY_ESCAPE)
	await _scene("02-pause",["Q 本体","W 白昼翼","E 黑夜翼","转暗"])
	_key(KEY_ESCAPE)
	_key(KEY_E)
	_check(c.state.part==2,"E 选右部")
	_key(KEY_Q)
	_check(c.state.part==0,"Q 选本体")
	_key(KEY_W)
	_check(c.state.part==1,"W 选左部")
	_key(KEY_1)
	c._process(.36)
	_check(c.runner.event.part==1 and c._target_point(c.runner.event)==c.Eclipse.anchor(1),"昼翼落点")
	await _scene("03-hit",[],false)
	c._process(3.)
	var boss=c.runner._duel._boss
	boss._beats=2
	_turn(1)
	c._process(1.)
	c._process(.42)
	await _scene("04-gather",["日蚀蓄力"],false)
	c._process(3.)
	for i in 8:
		if c.runner.phase=="choice": break
		c._process(1.)
	_check(c.runner.phase=="choice" and c.state.charging,"日蚀反制机会")
	await _scene("05-warning",["日蚀将至","70","击破任一翼"])
	boss.parts[2].hp=1
	_key(KEY_E)
	_key(KEY_1)
	c._process(.47)
	_check(c.runner.event.get("interrupted",false) and c.runner.event.part==2 and c._target_point(c.runner.event)==c.Eclipse.anchor(2),"破坏仍落在夜翼")
	await _scene("06-break",["日蚀中断"],false)
	c._process(3.)
	_turn()
	await _scene("07-stagger",["已击破","日蚀中断"])
	_key(KEY_E)
	_check(c.state.part==0 and c.warning_reason.contains("已击破"),"破损目标不可选")
	boss.finish_action()
	boss.take_hit(540)
	_turn()
	await _scene("07b-night",["暮影","暗","白昼护体"])
	boss.take_hit(510)
	_turn(1)
	c._process(.55)
	c._process(3.)
	_turn()
	_check(c.state.stage==3 and c.state.charging and c.state.sky_boss.dark,"全蚀形态")
	await _scene("07c-eclipse",["全蚀","日蚀将至"])
	_key(KEY_3)
	c._process(3.)
	_turn(1)
	c._process(.5)
	c._process(.41)
	await _scene("07d-strike",["吞天日蚀"],false)
	c._process(3.)
	_check(not c.state.sky_boss.dark,"日蚀后回光")
	boss.take_hit(boss.body.hp-1)
	_turn()
	_key(KEY_Q)
	_key(KEY_1)
	c._process(4.)
	c._process(4.)
	_check(bosses.size()==1 and bosses[0].outcome=="won","仅一次胜利信号")
	await _scene("08-win",["吞日神鸟已平息","返回苍穹神殿"])
	_key(KEY_ENTER)
	_check(returned==1,"返回地图")
	c.contest_id="sky_hard"
	c.tools.prefs.simple=true
	team[0].hp=1
	_check(c.start_sky_boss([team[0]],true) and c.state.parts[2].hp>0 and c.state.stage==1 and c.intro_left==0,"天穹战重置及简化开场")
	_turn()
	await _scene("09-hard",["天穹","白昼翼","黑夜翼"])
	_turn(1)
	for i in 4: c._process(3.)
	_check(bosses.size()==2 and bosses[1].outcome=="lost" and c._can_retry(),"仅一次战败信号")
	await _scene("10-lost",["打断","直接重试"])
	_key(KEY_R)
	_check(retries==1,"战败重试")
	print("P21_BOSS_UI checks=",checks," errors=",errors," frames=",c.frames," shots=",shots)
	c.queue_free()
	await process_frame
	quit(1 if errors else 0)
