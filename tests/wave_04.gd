extends SceneTree
## 默认在一次运行中完成。加 -- --write 数字、-- --read 同一数字可跨进程检查。

const Review = preload("res://core/folio_review.gd")
const Showcase = preload("res://battle/showcase.gd")
const FIRST := {"ex18": 1, "ex11": 2, "ex10": 0, "ex44": 1, "ex45": 2}
const TRAVEL := '{"version":1,"hero":"a1","meadow":false,"wide":false,"x":764,"y":444,"party":[["ember",94]],"storage":[],"cooldowns":{}}'

var checks := 0
var failures := 0
var path: String
var travel: String
var mode := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := "%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if args.size() == 2 and args[0] in ["--write", "--read"] and args[1].is_valid_int():
		mode = args[0]
		tag = str(int(args[1]))
	path = "user://review-isolated-04-" + tag + ".cfg"
	travel = path + ".travel.json"
	root.set_meta("journey_file", travel)
	root.set_meta("review_file", path)
	_run.call_deferred()


func _check(valid: bool, label: String) -> void:
	checks += 1
	if not valid:
		failures += 1
		printerr("FAIL ", label)


func _run() -> void:
	_check(Showcase.LIST.size() == 50 and Showcase.FEATURED == FIRST.keys(), "首批五个编号和顺序")
	_check(Showcase.WAVE2.size() == 45 and Showcase.WAVE2 == _second_marks().keys(), "第二批按一基编号升序，覆盖其余 45 格")
	var files := [path, path + ".wave1", path + ".wave2", travel]
	if mode != "--read":
		if files.any(func(file): return FileAccess.file_exists(file)):
			printerr("测试路径已使用，请换一个编号")
			quit(1)
			return
		_write_text(travel, TRAVEL)
		_check(_malformed(), "空配置与损坏配置")
		_check(_upgrade(), "旧版升级")
	if mode != "--write":
		_check(_restart_and_rollback(), "重启、退回 0.1.6 和 0.1.5 后再升级")
	_check(FileAccess.get_file_as_string(travel) == TRAVEL, "旅行存档原文未改变")
	if mode != "--write" or failures > 0:
		for file in files:
			if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	print("WAVE_04 checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _write_text(file_path: String, text: String) -> void:
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _legacy_marks() -> Dictionary:
	var marks := {}
	for n in range(1, 51):
		marks["ex%02d" % n] = 1 if n % 2 else 2
	return marks


func _second_marks() -> Dictionary:
	# 与 0.1.5 的同编号原标记反向，另保留一格主动清零。
	var marks := {}
	for n in range(1, 51):
		var id := "ex%02d" % n
		if id not in FIRST:
			marks[id] = 0 if n == 3 else (2 if n % 2 else 1)
	return marks


func _mark(gallery, value: int) -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = [KEY_0, KEY_1, KEY_2][value]
	gallery.handle(key)


func _upgrade() -> bool:
	var old := _legacy_marks()
	old["other-id"] = "keep"
	var cfg := ConfigFile.new()
	cfg.set_value("exhibit", "marks", old)
	cfg.set_value("exhibit", "last", 43)
	cfg.set_value("exhibit", "unknown", [1, 2, 3])
	cfg.set_value("extra", "theme", "海铃")
	_check(cfg.save(path) == OK, "准备原有 50 格")
	var fresh := {}
	_check(Review.restore(path, fresh) == 43 and fresh.is_empty(), "从 0.1.5 直接升级只读取位置")
	var wave := ConfigFile.new()
	wave.set_value("wave1", "marks", FIRST)
	wave.set_value("wave1", "unknown", "首批")
	_check(wave.save(path + ".wave1") == OK, "准备 0.1.6 五格选择")
	var ui = load("res://ui/outing.gd").new()
	root.add_child(ui)
	_check(ui._review_file() == path, "按测试 meta 定位")
	ui.marks = _legacy_marks()
	ui._enter_gallery()
	_check(ui.gallery.selected == 43 and ui.marks == FIRST, "保留第 44 格焦点和首批标记，清除内存残留")
	for i in 50:
		var id := "ex%02d" % (i + 1)
		_check(ui.gallery._status(i) == FIRST.get(id, 0), "首次进入 " + id)
	ui._store_review()
	_check(not FileAccess.file_exists(path + ".wave2"), "仅浏览不会代替用户填写标记")
	var expected := _second_marks()
	expected.merge(FIRST)
	for i in 50:
		var id := "ex%02d" % (i + 1)
		ui.gallery.selected = i
		for status in [1, 2, 0, expected[id]]:
			_mark(ui.gallery, status)
			var readback := {}
			Review.restore(path, readback)
			_check(ui.gallery._status(i) == status and readback == ui.marks and readback[id] == status,
				"%s 切换至 %d，界面与文件一致" % [id, status])
	ui._close_gallery()
	_check(ui.folio_at == 49, "关闭时记住最后一格")
	root.remove_meta("review_file")
	_check(ui._review_file().is_empty(), "旅行测试未指定展厅路径时禁止写入")
	ui._enter_gallery()
	ui.gallery.selected = 17
	ui.gallery._set_mark(2)
	ui._close_gallery()
	ui._enter_gallery()
	_check(ui.marks.ex18 == 2 and ui.gallery.selected == 17, "无持久化路径时仅在会话内保留标记和位置")
	ui._close_gallery()
	root.set_meta("review_file", path)
	ui.free()
	_check(cfg.load(path) == OK and cfg.get_value("exhibit", "marks") == old, "原 50 格全部保留，原字典未知项仍在")
	_check(cfg.get_value("extra", "theme") == "海铃" and cfg.get_value("exhibit", "unknown") == [1, 2, 3], "保留未知键和节")
	_check(wave.load(path + ".wave1") == OK and wave.get_value("wave1", "marks") == FIRST and
		wave.get_value("wave1", "unknown") == "首批", "首批五格和未知键独立保留")
	var second := ConfigFile.new()
	_check(second.load(path + ".wave2") == OK and second.get_value("wave2", "marks") == _second_marks(),
		"第二批 45 格单独写入，含主动重置")
	return true


func _restart_and_rollback() -> bool:
	var expected := _second_marks()
	expected.merge(FIRST)
	var ui = load("res://ui/outing.gd").new()
	root.add_child(ui)
	ui._enter_gallery()
	_check(ui.gallery.selected == 49 and ui.marks == expected, "重启显示 50 格与上次位置")
	ui._close_gallery()
	# 0.1.6 修改原 45 格及首批五格。只有首批和浏览位置应在新版同步。
	var untouched := FileAccess.get_file_as_string(path + ".wave2")
	var original := ConfigFile.new()
	var wave := ConfigFile.new()
	if original.load(path) != OK or wave.load(path + ".wave1") != OK: return false
	var saved: Dictionary = original.get_value("exhibit", "marks")
	var first: Dictionary = wave.get_value("wave1", "marks")
	var old := _legacy_marks()
	for id in old:
		_check(saved[id] == old[id], "旧版看到原标记 " + id)
	saved.ex02 = 0
	first.ex18 = 0
	original.set_value("exhibit", "marks", saved)
	original.set_value("exhibit", "last", 17)
	wave.set_value("wave1", "marks", first)
	_check(original.save(path) == OK and wave.save(path + ".wave1") == OK, "模拟 0.1.6 改标记")
	expected.ex18 = 0
	ui._enter_gallery()
	_check(ui.gallery.selected == 17 and ui.marks == expected, "0.1.6 后只同步五格和焦点")
	ui._close_gallery()
	# 0.1.5 每次都重建主文件，两批独立记录不应受影响。
	var old_version := ConfigFile.new()
	saved.ex18 = 1
	saved.ex01 = 0
	old_version.set_value("exhibit", "marks", saved)
	old_version.set_value("exhibit", "last", 0)
	_check(old_version.save(path) == OK, "模拟 0.1.5 重新保存")
	ui._enter_gallery()
	_check(ui.gallery.selected == 0 and ui.marks == expected, "0.1.5 后只同步焦点")
	_check(FileAccess.get_file_as_string(path + ".wave2") == untouched, "回退期间第二批文件保持原文")
	_mark(ui.gallery, 1)
	ui._close_gallery()
	ui.free()
	var marks := {}
	expected.ex01 = 1
	_check(Review.restore(path, marks) == 0 and marks == expected, "再进新版可单独改第二批的一格")
	_check(original.load(path) == OK and original.get_value("exhibit", "marks") == saved, "旧稿改动不被写回覆盖")
	return true


func _malformed() -> bool:
	var base := path + ".bad"
	var wave := base + ".wave1"
	var second := base + ".wave2"
	var marks := {"ex18": 1}
	_check(Review.restore(base, marks) == 0 and marks.is_empty(), "无文件时默认待验收")
	_check(Review.store(base, {"ex01": 1, "ex44": 2}, 99), "首次保存")
	_check(Review.restore(base, marks) == 49 and marks == {"ex01": 1, "ex44": 2}, "新建配置与焦点边界")
	var config := ConfigFile.new()
	_check(config.load(base) == OK and not config.has_section_key("exhibit", "marks"), "新进度不向旧配置填入标记")
	DirAccess.remove_absolute(base)
	_check(Review.restore(base, marks) == 0 and marks == {"ex01": 1, "ex44": 2}, "缺少位置文件不丢两批标记")
	_write_text(base, "[exhibit]\nmarks=[1, 2]\nlast=17\n")
	var original := FileAccess.get_file_as_string(base)
	_check(Review.restore(base, marks) == 17 and marks == {"ex01": 1, "ex44": 2}, "损坏的旧标记字典不影响新稿")
	marks.ex18 = 1
	marks.ex02 = 2
	_check(not Review.store(base, marks, 4) and FileAccess.get_file_as_string(base) == original, "不覆盖损坏原件")
	_check(Review.restore(base, marks) == 17 and marks.ex18 == 1 and marks.ex02 == 2, "仍可独立保存新稿")
	_write_text(base, '[exhibit]\nmarks={"ex10":2, "ex02":1, "ex03":3, "ex51":1}\nlast="bad"\n')
	_write_text(wave, '[wave1]\nmarks={"ex02":1, "ex10":2, "ex11":"1"}\nextra=7\n')
	_write_text(second, '[wave2]\nmarks={"ex02":2, "ex10":1, "ex18":2, "ex03":5, "ex51":2}\nextra=8\n')
	_check(Review.restore(base, marks) == 0 and marks == {"ex02": 2, "ex10": 2}, "只取本批有效标记，忽略异批、越界编号及错误类型")
	_check(Review.store(base, {"ex10": 0, "ex11": 2, "ex02": 1}, 9), "允许清零或纠正类型错误的标记")
	_check(Review.restore(base, marks) == 9 and marks == {"ex02": 1, "ex10": 0, "ex11": 2}, "修正后重读")
	_check(config.load(wave) == OK and config.get_value("wave1", "extra") == 7, "保留首批文件未知键")
	_check(config.load(second) == OK and config.get_value("wave2", "extra") == 8, "保留第二批文件未知键")
	DirAccess.remove_absolute(wave)
	_check(Review.restore(base, marks) == 9 and marks == {"ex02": 1}, "首批丢失时不从第二批或旧版借用标记")
	_write_text(wave, "[wave1]\nmarks=[1, 2]\n")
	var damaged := FileAccess.get_file_as_string(wave)
	_check(not Review.store(base, {"ex18": 1, "ex02": 2}, 10) and FileAccess.get_file_as_string(wave) == damaged,
		"首批类型损坏时保留原件")
	_check(Review.restore(base, marks) == 10 and marks == {"ex02": 2}, "首批损坏仍可保存第二批和位置")
	_write_text(wave, '[wave1]\nmarks={"ex18":1, "ex02":2}\n')
	_write_text(second, "[wave2]\nmarks={")
	# ConfigFile 对故意截断的输入会打印解析错误。只静默这两个预期失败的调用。
	var printing := Engine.print_error_messages
	Engine.print_error_messages = false
	var selected := Review.restore(base, marks)
	var saved := Review.store(base, {"ex18": 2, "ex02": 1}, 12)
	Engine.print_error_messages = printing
	_check(selected == 10 and marks == {"ex18": 1}, "第二批损坏时不回退到同号旧稿")
	_check(not saved and FileAccess.get_file_as_string(second) == "[wave2]\nmarks={", "保留截断原件")
	DirAccess.remove_absolute(second)
	_check(Review.restore(base, marks) == 12 and marks == {"ex18": 2}, "第二批损坏仍保留首批变更和焦点")
	for file in [base, wave, second]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	return true
