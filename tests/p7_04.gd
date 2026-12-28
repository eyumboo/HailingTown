extends SceneTree
## 使用真实战斗界面，控制每帧传入的时间。只创建内存队伍，不读取旅行档。

const VIEW := "res://ui/duel_view.gd"
const Growth = preload("res://battle/growth.gd")
const Species = preload("res://battle/species.gd")
const Trainer = preload("res://battle/trainer.gd")
const Showcase = preload("res://battle/showcase.gd")
const Runner = preload("res://battle/runner.gd")
const MODES := ["practice", "wild", "trial", "trainer", "boss", "elite", "warden", "reactor", "reactor_hard"]
const DT := 1.0 / 240.0
var checks := 0
var failures := 0
var expected_scale: float


func _initialize() -> void:
	root.set_meta("journey_file", "")
	root.set_meta("review_file", "")
	expected_scale = Engine.time_scale
	_run.call_deferred()


func _run() -> void:
	_check(_speed() == 1, "启动默认为一倍")
	_check(await _inputs() == true, "按键、鼠标和界面测试完成")
	for test: Callable in [_timing, _switching, _wild, _compare]:
		if test.call() != true:
			failures += 1
			printerr("未执行完 ", test.get_method())
	if "--comic" in OS.get_cmdline_user_args():
		_check(_comic() == true, "漫画计时接口")
	_check(await _entry() == true, "主场景键鼠路由")
	await process_frame
	_check(Engine.time_scale == expected_scale, "全局时钟不变")
	print("P7_04 checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _speed() -> int:
	return load(VIEW).battle_speed


func _unit(id: String, level := 12) -> Dictionary:
	var u := Species.make(id)
	u.level = level
	u.stage = 2 if level >= 8 else 0
	u.iv = [1,1,1,1,1,1]
	u["trait"] = {"name":"强力"}
	Growth.ensure(u)
	u.hp = u.max_hp
	return u


func _view(kind := "practice"):
	var v = load(VIEW).new()
	root.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.set_process(false)
	var party := [_unit("tide"), _unit("oat"), _unit("crag")]
	match kind:
		"wild": v.start_wild(party, "ex01", 3, "meadow")
		"trial": v.start_trial(Showcase.sample(17))
		"trainer": v.start_trainer(party, Trainer.team())
		"boss": v.start_boss(party)
		"elite": v.start_vault(party, "elite")
		"warden": v.start_vault(party, "boss")
		"reactor", "reactor_hard": v.start_reactor(party, kind == "reactor_hard", false)
	return v


func _key(v, key: Key, down := true, echo := false) -> void:
	var event := InputEventKey.new()
	event.pressed = down
	event.echo = echo
	event.keycode = key
	event.physical_keycode = key
	v.handle_input(event)


func _mouse(v, at: Vector2, button := MOUSE_BUTTON_LEFT, down := true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = at
	event.pressed = down
	v.handle_input(event)


func _set_speed(v, rate: int) -> void:
	for i in 3:
		if _speed() == rate: break
		_key(v, KEY_X)
	_check(_speed() == rate and Engine.time_scale == expected_scale, "仅切换战斗速度 %d×" % rate)


func _state(v) -> Array:
	return [v.runner.phase, v.runner.paused, v.runner.snapshot(), v.runner.progress,
			v.runner.event.duplicate(true), v.runner.before.duplicate(true), v.selected, v.example_step]


func _blocked(v, label: String) -> void:
	var original := _state(v)
	var rate := _speed()
	var clock: float = v.clock
	_key(v, KEY_X)
	_check(_speed() == rate, label + "忽略 X")
	_mouse(v, v.SPEED_BOX.get_center())
	v._process(30.0)
	_check(_speed() == rate and _state(v) == original and clock == v.clock, label + "忽略点击且不推进")


func _inputs() -> bool:
	var v = _view()
	var pause: Rect2 = v.PAUSE_BOX
	var speed: Rect2 = v.SPEED_BOX
	_check(speed.end.x <= pause.position.x and pause.merge(speed).get_center().x == 640, "暂停与倍速同排居中")
	for box: Rect2 in [pause, speed]:
		_check(Rect2(501, 4, 278, 64).encloses(box), "位于状态条之间，避开标题、特效和目标")
		for i in 3: _check(not box.intersects(v._target_box(i)), "不覆盖首领目标")
		for i in 5: _check(not box.intersects(v._move_box(i)), "不覆盖招式")
		_check(not box.intersects(v.CAPTURE) and not box.intersects(v.ESCAPE), "不覆盖野战按钮")
	var initial := _state(v)
	var motion := InputEventMouseMotion.new()
	motion.position = speed.get_center()
	v.handle_input(motion)
	_check(v.hover_speed and not v.hover_pause and _speed() == 1, "悬停只高亮倍速")
	_key(v, KEY_X, false)
	_key(v, KEY_X, true, true)
	_mouse(v, speed.get_center(), MOUSE_BUTTON_LEFT, false)
	_mouse(v, speed.get_center(), MOUSE_BUTTON_RIGHT)
	_check(_speed() == 1, "释放、键盘重复、右键不改变速度")
	for rate in [1,2,3,4]:
		if rate == 2: _key(v, KEY_X)
		if rate >= 3: _mouse(v, speed.get_center())
		await process_frame
		var width: float = 31 + 9 + v.regular.get_string_size("倍速 %d×" % rate, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_check(width <= speed.size.x - 10, "倍速文字保留边距 %d×" % rate)
		_check(_speed() == rate and _state(v) == initial, "蓄力中切速不改变动作 %d×" % rate)
	_mouse(v, speed.get_center())
	_check(_speed() == 1, "四倍循环到一倍")
	_key(v, KEY_X)
	_mouse(v, pause.get_center())
	_check(v.runner.paused and not v.hover_speed, "点击暂停")
	_blocked(v, "暂停中")
	_key(v, KEY_DOWN)
	_key(v, KEY_ENTER)
	_check(_state(v) == initial and _speed() == 2, "暂停菜单重开保留倍率")
	v.free()
	await process_frame
	# 模拟 Outing 释放旧战斗，下一场通过 load 重新取得脚本。
	var other = _view("wild")
	_check(_speed() == 2 and other.runner.phase == "charge", "跨战斗类型保留倍率")
	_key(other, KEY_ESCAPE)
	_blocked(other, "野战暂停中")
	_mouse(other, other.EXIT_WILD.get_center())
	_check(not other.runner.paused and _speed() == 2, "野战继续按钮")
	other.free()
	return true


func _timing() -> bool:
	var v = _view()
	_set_speed(v, 1)
	var control := Runner.new()
	for delta in [0.0,0.03,0.04,0.005,0.075,0.061,0.1,1.0]:
		v._process(delta)
		control.advance(delta)
		_check(v.runner.phase == control.phase and v.runner.snapshot() == control.snapshot(), "一倍原时间步 %s" % delta)
	_check(v.runner.phase == "choice", "就绪后等待手动选择")
	var choice := _state(v)
	_key(v, KEY_X)
	v._process(90.0)
	_check(_state(v) == choice and _speed() == 2, "选择期间不自动行动")
	_mouse(v, v._move_box(0).get_center())
	_check(v.runner.event.name == "撞击" and v.runner.phase == "action", "点击出招")
	v._process(0.10)
	_check(is_equal_approx(v.runner.progress, 0.2 / Runner.ACTION_SECONDS), "两倍推进动画")
	var before := _state(v)
	_mouse(v, v.SPEED_BOX.get_center())
	_check(_speed() == 3 and _state(v) == before, "动画中切速不跳帧")
	v._process(0.05)
	_check(is_equal_approx(v.runner.progress, 0.35 / Runner.ACTION_SECONDS), "按下一帧新倍率继续")
	_key(v, KEY_ESCAPE)
	_blocked(v, "行动中暂停")
	_key(v, KEY_ESCAPE)
	_check(is_equal_approx(v.runner.progress, 0.35 / Runner.ACTION_SECONDS), "恢复不补算暂停时间")
	var turns: int = v.state.turns
	v._process(300.0)
	_check(v.runner.phase != "action" and v.state.turns == turns, "长帧最多结束一次行动")
	if v.runner.phase == "charge": v._process(300.0)
	_check(v.runner.phase == "thinking" and v.state.turns == turns, "长帧不跳过电脑思考")
	_set_speed(v, 1)
	v._process(Runner.THINK_SECONDS - 0.03)
	_check(_speed() == 1 and v.runner.phase == "thinking", "思考时实时切回一倍")
	_key(v, KEY_X)
	v._process(0.015)
	_check(v.runner.phase == "action" and v.state.turns == turns + 1 and v.runner.progress == 0, "电脑只行动一次")
	v.free()
	return true


func _choice(v) -> bool:
	for i in 1000:
		if v.runner.phase == "choice": return true
		if v.runner.phase == "result": return false
		v._process(0.025)
	return false


func _switching() -> bool:
	var v = _view("trainer")
	_set_speed(v, 4)
	if not _choice(v): return false
	_key(v, KEY_5)
	_check(v.switch_panel != null, "打开换人选择")
	_blocked(v, "换人面板")
	_key(v, KEY_ESCAPE)
	_check(v.switch_panel == null and v.runner.phase == "choice", "取消换人")
	_mouse(v, v._move_box(4).get_center())
	_key(v, KEY_2)
	_check(v.switch_panel == null and v.runner.event.kind == "switch" and v.state.active[0] == 1, "选择替补只换一次")
	_key(v, KEY_X)
	_check(_speed() == 1 and v.runner.phase == "action", "换人演出中可恢复一倍")
	v.free()
	var boss = _view("boss")
	if not _choice(boss): return false
	_mouse(boss, boss._target_box(1).get_center())
	_mouse(boss, boss.SPEED_BOX.get_center())
	_check(boss.state.part == 1 and boss.runner.phase == "choice" and _speed() == 2, "首领部位与倍速互不干扰")
	boss.free()
	return true


func _wild() -> bool:
	for action in ["caught","miss","escape"]:
		var v = _view("wild")
		var finishes := []
		v.wild_finished.connect(func(s): finishes.append(s.outcome))
		_set_speed(v, 4)
		if not _choice(v): return false
		var kind := "escape" if action == "escape" else "capture"
		if kind == "capture":
			var probe := RandomNumberGenerator.new()
			for n in 100:
				probe.seed = n
				if (probe.randi_range(1,100) <= v.state.chance) == (action == "caught"):
					v.runner._duel.rng.seed = n
					break
		_mouse(v, (v.CAPTURE if kind == "capture" else v.ESCAPE).get_center())
		_check(v.runner.phase == "action" and v.runner.event.kind == kind, "野战按钮 " + action)
		if kind == "capture":
			_check(v.runner.event.caught == (action == "caught"), "捕获结果 " + action)
		_key(v, KEY_X)
		_key(v, KEY_F)
		_check(_speed() == 1 and v.runner.event.kind == kind, "切速不重复提交 " + action)
		v._process(5.0)
		if v.runner.phase != "result":
			_check(action == "miss" and finishes.is_empty(), "捕获失败继续战斗且不提前通知")
			if not _choice(v): return false
			_key(v, KEY_F)
			v._process(5.0)
		_blocked(v, "野战结算")
		_check(v.runner.phase == "result" and finishes == ["caught" if action == "caught" else "escaped"], "野外结果仅通知一次")
		v.free()
	return true


func _match(kind: String, rate: int) -> Dictionary:
	seed(704)
	var v = _view(kind)
	var signals := []
	v.wild_finished.connect(func(s):signals.append(["wild", s.duplicate(true)]))
	v.boss_finished.connect(func(s):signals.append(["boss", s.duplicate(true)]))
	v.trainer_finished.connect(func(s):signals.append(["trainer", s.duplicate(true)]))
	_set_speed(v, rate)
	if kind in ["reactor","reactor_hard"]:
		_check(v.state.boss and v.state.reactor and v.state.hard == (kind == "reactor_hard"), "深海机组难度 " + kind)
	var frames := 0
	var history := []
	while v.runner.phase != "result" and frames < 48000:
		var phase: String = v.runner.phase
		if history.is_empty() or history.back()[0] != phase:
			history.append([phase, v.runner.snapshot(), v.runner.event.duplicate(true)])
		if v.runner.phase == "replace":
			_key(v,KEY_ENTER)
			_check(v.runner.phase!="replace","确认补位")
			continue
		if v.runner.phase == "choice":
			var attack := 3 if v.moves[3].enabled else (1 if v.moves[1].enabled else (0 if v.moves[0].enabled else 2))
			_mouse(v, v._move_box(attack).get_center())
			if v.runner.phase != "action": break
			continue
		v._process(DT)
		frames += 1
	_check(v.runner.phase == "result" and v.state.winner >= 0, "对战有终局 " + kind)
	_blocked(v, kind + " 终局")
	var expected := ""
	if kind in ["wild","boss"]: expected = kind
	elif kind in ["reactor","reactor_hard"]: expected = "boss"
	elif kind in ["trainer","elite","warden"]: expected = "trainer"
	_check(signals == ([] if expected == "" else [[expected, v.state]]), "结算信号和快照 " + kind)
	var result := {"frames":frames, "history":history, "state":v.runner.snapshot()}
	if kind in ["practice","trial"]:
		_key(v, KEY_R)
		_check(v.runner.phase == "charge" and _speed() == rate and v.state.turns == 0, "再来一局 " + kind)
	v.free()
	return result


func _compare() -> bool:
	for kind in MODES:
		var base := _match(kind, 1)
		var samples := [base.frames]
		for rate in [2,3,4]:
			var fast := _match(kind, rate)
			samples.append(fast.frames)
			_check(fast.history == base.history and fast.state == base.state, "%s %d× 逐阶段行动、换人、EP、HP、胜负一致" % [kind,rate])
			# 每次换阶段会丢弃不到一帧的尾数，允许该范围内的取整误差。
			_check(fast.frames < samples[rate-2] and absi(fast.frames * rate - base.frames) <= rate * base.history.size(),
					"%s %d× 用时按比例缩短" % [kind,rate])
		print("P7_04 ", kind, " frames @240Hz ", samples, " turns=", base.state.turns)
	return true


func _comic() -> bool:
	var cut: float = load("res://ui/motion_set.gd").CUT_SECONDS
	for rate in [1,2,3,4]:
		var v = _view("trial")
		_set_speed(v, rate)
		if not _choice(v): return false
		_key(v, KEY_4)
		_check(v._feature() == "ex18", "试战触发雷鼓熊蛙专属分镜")
		var after := _state(v)
		v._process(cut * 0.25 / rate)
		_check(is_equal_approx(v._intro_progress(), 0.25) and _state(v) == after, "命中前按倍率推进漫画 %d×" % rate)
		_key(v, KEY_ESCAPE)
		_blocked(v, "漫画暂停")
		_key(v, KEY_ESCAPE)
		_check(is_equal_approx(v._intro_progress(), 0.25), "暂停期间漫画不推进")
		_key(v, KEY_X)
		var next: int = rate % 4 + 1
		v._process(cut * 0.5 / next)
		_check(is_equal_approx(v._intro_progress(), 0.75) and _state(v) == after, "漫画中切速连续且不重复结算")
		v._process((cut * 0.25 + 0.07) / next)
		_check(is_equal_approx(v._intro_progress(), 1.0) and v.runner.progress > 0 and v.runner.progress < 0.1
				and v.runner.snapshot() == after[2], "跨出分镜后同帧正常衔接招式")
		v.free()
	return true


func _tap(code: Key) -> void:
	for down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		root.push_input(key, true)


func _entry() -> bool:
	if change_scene_to_file("res://main.tscn") != OK: return false
	await scene_changed
	var ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_tap(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	var speed := _speed()
	var party: Array = ui.journey.party.duplicate(true)
	_tap(KEY_X)
	_check(ui.mode == ui.Mode.WALK and _speed() == speed, "探索时 X 不影响倍速")
	if "--lab" not in OS.get_cmdline_user_args():
		_tap(KEY_B)
		_check(ui.mode == ui.Mode.WALK and ui.duel == null, "普通流程隐藏练习入口")
		ui.lab_mode = true
	_tap(KEY_B)
	if ui.mode != ui.Mode.DUEL or ui.duel == null: return false
	ui.duel.set_process(false)
	_tap(KEY_X)
	_check(_speed() == speed % 4 + 1, "游戏主界面转发 X")
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = ui.duel.SPEED_BOX.get_center()
		root.push_input(event, true)
	_check(_speed() == (speed + 1) % 4 + 1, "主界面点击一次只切一档")
	speed = _speed()
	_tap(KEY_ESCAPE)
	_tap(KEY_UP)
	_tap(KEY_ENTER)
	await process_frame
	_check(ui.mode == ui.Mode.WALK and ui.duel == null and ui.journey.party == party, "退出练习不更改旅行队伍")
	_tap(KEY_B)
	_check(_speed() == speed and ui.duel.runner.snapshot().turns == 0, "从主场景再次进入保留倍率")
	unload_current_scene()
	await process_frame
	return true
