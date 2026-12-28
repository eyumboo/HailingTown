extends SceneTree
## 从仓库根运行 Godot --headless --path tests/battle --script run.gd

var _battle: GDScript
var _checks := 0
var _failures := 0


func _initialize() -> void:
	# 直接加载源文件，测试目录无需导入主工程或复制战斗代码。
	var root := ProjectSettings.globalize_path("res://")
	_battle = load(root.path_join("../../game/battle/battle.gd").simplify_path())
	if _battle == null or not _battle.can_instantiate():
		quit(1)
		return

	for test: Callable in [_test_setup, _test_turns, _test_energy, _test_switch]:
		if test.call() != true:
			printerr("未执行完毕 ", test.get_method())
			_failures += 1
	print("battle checks=", _checks, " failures=", _failures)
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		printerr("FAIL ", label)
		_failures += 1


func _test_setup() -> bool:
	var b = _battle.new()
	_check(b.tick() == -1 and not b.act(-1) and not b.switch_to(0, 1), "未开战")
	var team := [60, 20, 30, 40, 50, 10]
	_check(b.start(team, [20]), "六个队员")
	team[0] = 1
	var view: Dictionary = b.state()
	view.ep[0][0] = 0
	view.active[0] = 1
	view.bars[1] = 99
	b.tick()
	var before: Dictionary = b.state()
	_check(before.ep == [[2, 2, 2, 2, 2, 2], [2]], "开局 EP 与快照隔离")
	_check(before.bars == [60, 20] and before.active == [0, 0], "输入与快照不影响战斗")
	for invalid in [[], [1, 2, 3, 4, 5, 6, 7], [0], [101], [1.5]]:
		_check(not b.start([1], invalid), "拒绝无效队伍 " + str(invalid))
	_check(not b.start([1], [1], 6, 5), "初始 EP 超限")
	_check(not b.start([1], [1], 2, 5, 0), "回能间隔为零")
	_check(not b.start([1], [1], 2, 5, 1, -1), "负换人费用")
	_check(b.state() == before, "无效开局保留原战斗")
	return true


func _test_turns() -> bool:
	var b = _battle.new()
	b.start([60], [20])
	_check(b.tick() == -1 and not b.act(0), "未满条不能行动")
	_check(b.tick() == 0, "高速方先动")
	var pending: Dictionary = b.state()
	_check(b.tick() == 0 and b.state() == pending, "等待选择期间时间暂停")
	_check(not b.act(1) and not b.act(0, -1) and not b.act(0, 3), "拒绝越权或无效消耗")
	_check(b.state() == pending, "失败不扣费、不耗行动")
	_check(b.act(0, 2) and b.state().ep == [[0], [2]], "可恰好用尽 EP")
	_check(b.state().bars == [20, 40], "保留超出满条的进度")
	_check(b.tick() == -1 and b.tick() == 0 and b.act(0), "高速方连续行动")
	_check(b.tick() == 0 and b.state().bars == [100, 100], "同一步满条先处理 0 方")
	_check(b.act(0) and b.tick() == 1 and b.state().ticks == 5, "另一次行动无需推进时间")
	_check(b.act(1) and b.ready_side() == -1, "双方行动均已结算")
	return true


func _test_energy() -> bool:
	var b = _battle.new()
	b.start([100], [25], 0, 2, 2)
	for step in range(1, 7):
		_check(b.tick() == 0 and b.act(0), "快方行动 " + str(step))
		if step == 4:
			_check(b.act(1), "慢方本段仅行动一次")
		var expected := [0, 1, 1, 2, 2, 2][step - 1] as int
		_check(b.state().ep == [[expected], [expected]], "统一回能及上限 " + str(step))
	return true


func _test_switch() -> bool:
	var b = _battle.new()
	b.start([60, 100], [20, 80], 2, 4, 3, 1)
	b.tick()
	b.tick()
	var pending: Dictionary = b.state()
	_check(not b.switch_to(0, 0) and not b.switch_to(0, -1) and not b.switch_to(0, 2), "无效位置")
	_check(not b.switch_to(1, 1) and b.state() == pending, "换人失败保留状态")
	_check(b.switch_to(0, 1) and b.state().active == [1, 0], "换人成功")
	_check(b.state().bars == [50, 40] and not b.act(0), "主动换人从半条开始并用掉行动")
	_check(b.tick() == 0 and b.state().ep == [[1, 3], [3, 2]], "新速度生效，替补不回能")
	_check(b.switch_to(0, 0) and b.state().ep == [[1, 2], [3, 2]], "离场者付费，各自保留 EP")
	_check(b.tick() == 0 and b.state().bars==[110,80], "换回后从半条重新积累")
	b.shift_bar(1,20)
	_check(b.switch_to(0, 1) and b.switch_to(1, 1), "同时满条可依序换人")
	_check(b.state().active == [1, 1] and b.state().bars == [50, 50], "两队独立轮换")
	b.start([100, 100], [50], 0, 2, 3, 1)
	_check(b.state().ticks == 0 and b.state().active == [0, 0], "重开战斗清空旧进度")
	b.tick()
	pending = b.state()
	_check(not b.switch_to(0, 1) and b.state() == pending and b.act(0), "换人 EP 不足可改选行动")
	b.start([1], [100, 10], 0)
	_check(b.tick() == 1 and b.switch_to(1, 1), "默认零 EP 也可换人")
	_check(b.state().ep == [[0], [0, 0]] and b.ready_side() == -1, "默认换人只耗行动")
	return true
