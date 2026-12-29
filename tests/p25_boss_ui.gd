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
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://orchid"))
	_run.call_deferred()


func _scene(label: String, words: Array, layout:=true) -> void:
	await _frame(label,words,layout,false)
	if shots:
		var pic := root.get_texture().get_image()
		_check(pic!=null and pic.save_png("user://orchid/"+label+".png")==OK,label+" 截图")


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
	var team := [_unit("sky07",40),_unit("sky11",38),_unit("sky20",40)]
	c.contest_id="orchid"
	_check(c.start_orchid_boss(team,false) and c.arena=="orchid" and c.intro_left>0,"正常开场")
	var entry := c.runner.snapshot()
	c._process(.42)
	await _scene("00-pod",["跳过"])
	c._process(1.75)
	await _scene("00-title",["悬蜜双生兰","蜜脉巢室","Lv.38"])
	_key(KEY_SPACE)
	_check(c.intro_left==0 and c.runner.snapshot()==entry,"跳过开场不读条")
	_turn()
	await _scene("01-choose",["悬蜜双生兰","悬花","护叶","普通","初绽","截断供能","储蜜","0 / 2","垂蔓横扫"])
	c.tools.pointer=Vector2(931,167)
	await _scene("01-read",["花茎供能","首领招式"])
	c.tools.pointer=Vector2.ZERO
	_key(KEY_ESCAPE)
	await _scene("02-pause",["Q 本体","W 悬花","E 护叶","防御"])
	_key(KEY_ESCAPE)
	_key(KEY_E)
	_check(c.state.part==2,"护叶")
	await _scene("02-leaf",["护叶"])
	_key(KEY_Q)
	_check(c.state.part==0,"本体")
	var boss=c.runner._duel._boss
	_boss_turn()
	await _scene("03-vine",["即将吸能"],false)
	c._process(3.)
	_turn()
	_key(KEY_W)
	_check(c.state.part==1 and c.state.charging,"悬花")
	await _scene("04-warning",["即将吸能","2 EP","防御挡吸取"])
	_key(KEY_3)
	c._process(3.)
	_boss_turn()
	_check(c.runner.event.orchid_blocked and c.state.orchid.stored==0,"主动防御挡吸取")
	await _scene("05-block",["保住 EP"],false)
	c._process(3.)
	_boss_turn()
	c._process(3.)
	_turn()
	_key(KEY_W)
	_key(KEY_1)
	c._process(.36)
	_check(c.runner.event.part==1 and c._target_point(c.runner.event)==c.Orchid.anchor(1,true),"垂落悬花落点")
	await _scene("06-hit",[],false)
	c._process(3.)
	_boss_turn()
	await _scene("07-drain",["吸走 2 EP"],false)
	c._process(3.)
	_turn()
	await _scene("08-stored",["已吸 2 EP","击破悬花清空储能","2 / 2","蜜脉振藤"])
	_boss_turn()
	await _scene("09-strong",["蜜脉振藤"],false)
	c._process(3.)
	_turn()
	boss.parts[1].hp=1
	_key(KEY_W)
	_key(KEY_1)
	c._process(.47)
	_check(c.runner.event.get("interrupted",false) and c.runner.event.part==1,"截断供能")
	await _scene("10-shatter",["供能中断"],false)
	c._process(3.)
	_turn()
	await _scene("11-cut",["已击破","花茎断裂"])
	_key(KEY_W)
	_check(c.state.part==0 and c.warning_reason.contains("已击破"),"破损目标不可选")
	boss.finish_action()
	boss.take_hit(540)
	_turn()
	await _scene("12-phase",["蜜涌","不再吸能"])
	boss.select_part(2)
	boss.take_hit(10000)
	boss.take_hit(510)
	_turn()
	await _scene("13-last",["盛放","集中攻击本体"])
	boss.take_hit(boss.body.hp-1)
	_turn()
	_key(KEY_Q)
	_key(KEY_1)
	c._process(4.)
	c._process(4.)
	_check(bosses.size()==1 and bosses[0].outcome=="won","仅一次胜利信号")
	await _scene("14-win",["悬蜜双生兰已平息","返回蜜脉巢室"])
	_key(KEY_ENTER)
	_check(returned==1,"返回地图")
	c.contest_id="orchid_hard"
	c.tools.prefs.simple=true
	team[0].hp=1
	_check(c.start_orchid_boss([team[0]],true) and c.state.parts[2].hp>0 and c.state.stage==1 and c.intro_left==0,"挑战战重置及简化开场")
	_turn()
	await _scene("15-hard",["挑战","悬花","护叶"])
	_turn(1)
	for i in 4: c._process(3.)
	_check(bosses.size()==2 and bosses[1].outcome=="lost" and c._can_retry(),"仅一次战败信号")
	await _scene("16-loss",["保住 EP","直接重试","返回珊瑚墓园"])
	_key(KEY_R)
	_check(retries==1,"战败重试")
	_check(not c._tidal_family("bud") and not c._tidal_family("bud_0"),"旧芽冠鹿独立")
	for i in range(1,13):
		for stage in 3:
			var art := "bud%02d_%d"%[i,stage]
			_check(c._tidal_family(art) and c._mirror_actor(art,0)!=c._mirror_actor(art,1),art+" 双方镜像")
	c.tools.prefs.simple=false
	_check(c.start_orchid_boss([_unit("bud06",40)],false),"新族参战")
	_key(KEY_SPACE)
	_turn()
	_key(KEY_4)
	c._process(.4)
	_check(c._feature().begins_with("bud06"),"新族专属演出")
	await _scene("17-bud",[],false)
	c._process(.93)
	await _scene("18-bud",[],false)
	print("P25_BOSS_UI checks=",checks," errors=",errors," frames=",c.frames," shots=",shots)
	c.queue_free()
	await process_frame
	quit(1 if errors else 0)
