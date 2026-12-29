extends "p20_03_ui.gd"
## 真实战斗控件。参数 -- --shots 在独立用户目录输出逐帧画面。
var retries := 0


func _initialize() -> void:
	seed(217)
	root.set_meta("journey_file","")
	shots = "--shots" in OS.get_cmdline_user_args()
	if shots:
		if DisplayServer.get_name()=="headless":
			quit(2)
			return
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://hour"))
	_run.call_deferred()


func _scene(label: String, words: Array, layout:=true) -> void:
	await _frame(label,words,layout,false)
	if shots:
		var pic := root.get_texture().get_image()
		_check(pic!=null and pic.save_png("user://hour/"+label+".png")==OK,label+" 截图")


func _boss_turn() -> void:
	_turn(1)
	c._process(.64)
	c._process(.44)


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
	var team := [_unit("sky01",40),_unit("sky11",40),_unit("sky20",40)]
	c.contest_id="amber_boss"
	_check(c.start_hour_boss(team,false) and c.arena=="hourtemple" and c.intro_left>0,"普通入口")
	var entry := c.runner.snapshot()
	c._process(.28)
	await _scene("00-dial",["跳过"])
	c._process(1.85)
	await _scene("00-title",["噬时沙龙","永恒沙漏神殿","Lv.40"])
	_key(KEY_SPACE)
	_check(c.intro_left==0 and c.runner.snapshot()==entry,"跳过开场不读条")
	_turn()
	await _scene("01-choose",["噬时沙龙","沙漏","镰尾","普通","初砂","阻止回溯","剩 2 次","沙海噬咬"])
	c.tools.pointer=Vector2(931,167)
	await _scene("01-read",["逆刻回砂","首领招式"])
	c.tools.pointer=Vector2.ZERO
	_key(KEY_ESCAPE)
	await _scene("02-pause",["Q 本体","W 沙漏","E 镰尾","防御"])
	_key(KEY_ESCAPE)
	_key(KEY_E)
	_check(c.state.part==2,"镰尾")
	await _scene("02-tail",["镰尾"])
	_key(KEY_Q)
	_check(c.state.part==0,"本体")
	var boss=c.runner._duel._boss
	_key(KEY_1)
	c._process(.37)
	_check(c.runner.event.part==0 and c.state.hour.heal>0,"本体命中记录")
	await _scene("03-first",[],false)
	c._process(3.)
	_boss_turn()
	await _scene("03-bite",["即将回溯"],false)
	c._process(3.)
	_turn()
	_key(KEY_W)
	_check(c.state.part==1 and c.state.charging,"沙漏")
	await _scene("04-warning",["即将回溯","将恢复","W 击破沙漏"])
	_key(KEY_Q)
	_key(KEY_1)
	c._process(3.)
	_turn()
	await _scene("04-history",[" + ","回溯","本招后可回"])
	_boss_turn()
	_check(c.runner.event.rewound>0 and c.state.hour.shots==1 and c.state.parts[0].hp==1600,"回溯")
	await _scene("05-rewind",["回溯 · 恢复"],false)
	c._process(3.)
	_turn()
	await _scene("06-tailwarn",["镰尾发亮","防御追斩","剩 1 次"])
	_key(KEY_3)
	c._process(3.)
	_boss_turn()
	_check(c.runner.event.scythe,"镰尾追斩")
	await _scene("07-scythe",["镰尾追斩"],false)
	c._process(3.)
	_boss_turn()
	c._process(3.)
	_turn()
	boss.parts[1].hp=1
	_key(KEY_W)
	_key(KEY_1)
	c._process(.47)
	_check(c.runner.event.get("interrupted",false) and c.runner.event.part==1,"打断回溯")
	_check(c._target_point(c.runner.event)==c.Hour.anchor(1),"沙漏破碎落点")
	await _scene("08-break",["回溯停止"],false)
	c._process(3.)
	_turn()
	await _scene("09-nodial",["沙漏已破","招式中断"])
	_key(KEY_W)
	_check(c.state.part==0 and c.warning_reason.contains("已击破"),"破损目标不可选")
	_boss_turn()
	c._process(3.)
	_turn()
	boss.parts[2].hp=1
	_key(KEY_E)
	_key(KEY_1)
	c._process(.49)
	_check(c.runner.event.get("interrupted",false) and c.runner.event.part==2,"打断追斩")
	_check(c._target_point(c.runner.event)==c.Hour.anchor(2),"镰尾破碎落点")
	await _scene("10-cut",["追斩停止"],false)
	c._process(3.)
	boss.finish_action()
	boss.take_hit(550)
	_turn()
	await _scene("11-phase",["逆流","追斩均已停"])
	boss.take_hit(545)
	_turn()
	await _scene("12-last",["终刻","集中攻击本体"])
	boss.take_hit(boss.body.hp-1)
	_turn()
	_key(KEY_Q)
	_key(KEY_1)
	c._process(4.)
	c._process(4.)
	_check(bosses.size()==1 and bosses[0].outcome=="won","仅一次胜利信号")
	await _scene("13-win",["噬时沙龙已平息","返回永恒沙漏神殿"])
	_key(KEY_ENTER)
	_check(returned==1,"返回地图")
	c.contest_id="amber_hard"
	c.tools.prefs.simple=true
	team[0].hp=1
	_check(c.start_hour_boss([team[0]],true) and c.state.parts[2].hp>0 and c.state.stage==1 and c.intro_left==0,"强化战重置及简化开场")
	_turn()
	await _scene("14-hard",["强化","沙漏","镰尾","剩 3 次"])
	_turn(1)
	for i in 4: c._process(3.)
	_check(bosses.size()==2 and bosses[1].outcome=="lost" and c._can_retry(),"仅一次战败信号")
	await _scene("15-loss",["阻止生命回溯","直接重试","返回永恒沙漏神殿"])
	_key(KEY_R)
	_check(retries==1,"战败重试")
	c.tools.prefs.simple=false
	_check(c.start_hour_boss([_unit("sun01",40)],false),"沙海参战")
	_key(KEY_SPACE)
	_turn()
	_key(KEY_4)
	c._process(.40)
	_check(c._feature().begins_with("sun01"),"沙海专属演出")
	await _scene("16-sun",[],false)
	c._process(.93)
	await _scene("17-sun",[],false)
	print("P26_BOSS_UI checks=",checks," errors=",errors," frames=",c.frames," shots=",shots)
	c.queue_free()
	await process_frame
	quit(1 if errors else 0)
