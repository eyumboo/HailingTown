extends SceneTree
## 从项目根目录运行 Godot --headless --path game --script ../tests/runner/run.gd

const Runner := preload("res://battle/runner.gd")

# 只指定同一步内尚待处理的行动顺序，覆盖当前试玩配速下不容易出现的连动。
class QueuedDuel extends RefCounted:
	const ORDER := [0, 1, 1, 0, 0, -1]
	var state: Dictionary

	func reset() -> void:
		state = {"ready": -1, "winner": -1, "ticks": 0, "turns": 0}

	func tick() -> int:
		state.ticks += 1
		state.ready = ORDER[0]
		return state.ready

	func snapshot() -> Dictionary:
		return state.duplicate()

	func options(side: int) -> Array:
		return [{"enabled": side == state.ready}, {"enabled": true}, {"enabled": false}]

	func choose_ai() -> int:
		return 0

	func resolve(side: int, index: int) -> Dictionary:
		if index != 0 or side != state.ready:
			return {}
		state.turns += 1
		state.ready = ORDER[state.turns]
		return {"side": side, "ko": false, "replaced": false}


class QueuedRunner extends Runner:
	func _make_duel() -> RefCounted:
		return QueuedDuel.new()


var _checks := 0
var _failures := 0


func _initialize() -> void:
	for test: Callable in [_test_timing, _test_queued, _test_reset, _test_matches, _test_repeat]:
		if test.call() != true:
			_failures += 1
			printerr("未执行完毕 ", test.get_method())
	print("runner checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL ", label)


func _view(r: Runner) -> Array:
	return [r.phase, r.progress, r.snapshot(), r.before, r.event].duplicate(true)


func _check_pause(r: Runner) -> void:
	var frozen := _view(r)
	r.set_paused(true)
	r.advance(60.0)
	_check(r.paused and not r.submit(0) and _view(r) == frozen, "暂停冻结 " + r.phase)
	r.set_paused(false)
	_check(not r.paused and _view(r) == frozen, "恢复无补算 " + r.phase)


func _test_timing() -> bool:
	var r := Runner.new()
	var initial := _view(r)
	for delta in [0.0, -2.0, NAN, INF]:
		r.advance(delta)
	_check(not r.submit(0) and _view(r) == initial, "未就绪输入与异常时间不改状态")
	r.advance(0.03)
	_check_pause(r)
	r.advance(0.044)
	_check(r.snapshot().ticks == 0, "不足一个时间步")
	r.advance(0.001)
	_check(r.snapshot().ticks == 1, "暂停前的不足一步时间保留")
	r.advance(0.3)
	_check(r.snapshot().ticks == 5, "长帧补齐四步")
	r.advance(60.0)
	var pending := r.snapshot()
	_check(r.phase == "choice" and pending.ready == 0, "长帧停在首个玩家选择")
	_check_pause(r)
	var menu := r.options()
	_check(menu.size() == 5 and menu[0].enabled, "玩家选项")
	menu[0].enabled = false
	var copy := r.snapshot()
	copy.teams[0][0].hp = -1
	r.advance(60.0)
	_check(r.snapshot() == pending and r.options()[0].enabled, "选择中冻结且外部副本隔离")
	_check(not r.submit(-1) and not r.submit(5) and r.snapshot() == pending, "越界输入不消耗行动")
	_check(r.submit(0) and r.phase == "action" and r.progress == 0.0, "合法提交立即播放")
	_check(r.before == pending and r.event.side == 0, "行动前快照与事件")
	var action := _view(r)
	_check(not r.submit(0) and not r.submit(4) and _view(r) == action, "连按和换人不重复结算")
	r.advance(0.4)
	_check_pause(r)
	_check(is_equal_approx(r.progress, 0.5), "普通动画中点")
	r.advance(0.4)
	_check(r.progress == 1.0 and r.phase == "charge", "普通动画播完再蓄力")
	r.advance(60.0)
	var ai := r.snapshot()
	_check(r.phase == "thinking" and ai.ready == 1 and not r.submit(0), "电脑就绪拒绝玩家输入")
	r.advance(0.2)
	_check_pause(r)
	r.advance(0.174)
	_check(r.phase == "thinking" and r.snapshot() == ai, "电脑提示期间不推进规则")
	r.advance(0.001)
	_check(r.phase == "action" and r.event.side == 1 and r.before == ai, "电脑接管并留下正确快照")
	return true


func _test_queued() -> bool:
	var r := QueuedRunner.new()
	r.advance(5.0)
	for side in [0, 1, 1, 0, 0]:
		var state := r.snapshot()
		if side == 0:
			var prior := _view(r)
			_check(r.phase == "choice" and not r.submit(2), "禁用选项不可提交")
			_check(not r.submit(1) and _view(r) == prior, "规则拒绝后保留上次事件与当前选择")
			_check(r.submit(0), "连续玩家行动可另行提交")
		else:
			_check(r.phase == "thinking" and not r.submit(0), "连续电脑行动逐次提示")
			r.advance(5.0)
		_check(r.phase == "action" and r.progress == 0.0 and r.before == state, "每次动画从零开始")
		_check(not r.options()[0].enabled and not r.submit(0), "后续已满条仍须等待动画")
		r.advance(5.0)
		_check(r.event.side == side and r.snapshot().ticks == 1, "处理待决行动不额外走时")
	_check(r.phase == "charge" and r.snapshot().turns == 5, "队列耗尽回到蓄力")
	return true


func _test_reset() -> bool:
	var r := Runner.new()
	var initial := _view(r)
	for target in ["charge", "choice", "action", "thinking"]:
		for step in 8:
			if r.phase == target:
				break
			if r.phase == "choice":
				r.submit(0)
			else:
				r.advance(2.0)
		r.advance(0.05)
		_check(r.phase == target, "重开前到达 " + target)
		r.set_paused(true)
		r.reset()
		_check(not r.paused and _view(r) == initial, "暂停中重开 " + target)
		r.advance(0.074)
		_check(r.snapshot().ticks == 0, "重开清空计时余量")
		r.reset()
	return true


func _test_matches() -> bool:
	var r := Runner.new()
	var fresh := _view(r)
	var first_win: Array = []
	for winner in [0, 1, 0]:
		var history := _play(r, winner == 0)
		_check(r.phase == "result" and r.snapshot().winner == winner, "规定策略打到胜负 %d" % winner)
		_check(not history.is_empty() and history.size() == r.snapshot().turns, "每次结算均播放一次")
		_check(history.any(func(e: Dictionary) -> bool: return e.replaced), "出现击倒后替补")
		if winner == 0:
			_check(history.any(func(e: Dictionary) -> bool: return e.side == 0 and e.kind == "switch"), "主动换人")
			if first_win.is_empty():
				first_win = history
			else:
				_check(first_win == history, "再战按相同策略重现胜局")
		_check_pause(r)
		var final_state := _view(r)
		r.advance(60.0)
		_check(not r.submit(0) and _view(r) == final_state, "结算后停止推进")
		r.reset()
		_check(_view(r) == fresh, "胜负后重开清除旧战况")
	return true


func _play(r: Runner, attack: bool) -> Array:
	var history: Array = []
	for step in 240:
		match r.phase:
			"choice":
				var state := r.snapshot()
				var menu := r.options()
				var index := 2
				if attack:
					if state.active == [0, 1] and menu[4].enabled:
						index = 4
					else:
						index = 3 if menu[3].enabled else (1 if menu[1].enabled else 0)
				for i in menu.size():
					if not menu[i].enabled:
						_check(not r.submit(i) and r.snapshot() == state, "不合法的技能或换人被拒绝")
				_check(r.submit(index) and r.before == state, "玩家侧提交与快照一致")
			"action":
				var state := r.snapshot()
				var event := r.event
				history.append(event)
				_check(r.progress == 0.0 and state.turns == history.size(), "显示本次行动")
				if event.replaced:
					var target: int = 1 - event.side
					_check(r.before.active[target] != state.active[target] and state.bars[target] == 0,
						"替补进场前后可区分，倒下者未保留行动")
				var half := 0.55 if event.ko else 0.4
				r.advance(half)
				_check(r.phase == "action" and is_equal_approx(r.progress, 0.5), "击倒和胜负均保留动画")
				r.advance(half)
				_check(r.progress == 1.0 and (r.phase == "result") == (state.winner != -1), "胜负仅在动画后显示")
			"result":
				return history
			_:
				r.advance(10.0)
	_check(false, "实战未在 240 次阶段推进内结束")
	return history


func _test_repeat() -> bool:
	var r := Runner.new()
	var reference: Array = []
	for fps in [30, 60]:
		r.reset()
		var timeline: Array = []
		for frame in 120 * fps:
			# 每帧都提交普通攻击，包括电脑决策、行动中和结算后的帧。
			var can_submit := r.phase == "choice"
			if r.submit(0) != can_submit:
				printerr("重复输入处理异常，帧率 %d，第 %d 帧" % [fps, frame])
				return false
			if r.phase == "result":
				break
			if r.phase == "action" and r.progress == 0.0:
				timeline.append([r.before.ticks, r.event])
			r.advance(1.0 / fps)
		_check(r.phase == "result" and not timeline.is_empty(), "%d 帧持续提交可结束" % fps)
		_check(timeline.size() == r.snapshot().turns, "%d 帧持续提交无重复结算" % fps)
		if reference.is_empty():
			reference = timeline
		else:
			_check(timeline == reference, "不同帧率的行动顺序、战斗时间步和事件完全一致")
	return true
