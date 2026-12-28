extends RefCounted
## 原配置只共享浏览位置。每批稿件的标记独立保存，旧版仍可读写当时的稿件。

const Showcase = preload("res://battle/showcase.gd")
const ORIGINAL := "exhibit"
const BATCHES := {"wave1": Showcase.FEATURED, "wave2": Showcase.WAVE2}


static func _open(path: String) -> ConfigFile:
	var config := ConfigFile.new()
	if FileAccess.file_exists(path) and config.load(path) != OK:
		return null
	return config


static func _valid(value: Variant) -> bool:
	return value is int and value >= 0 and value <= 2


static func restore(path: String, marks: Dictionary) -> int:
	marks.clear()
	if path.is_empty(): return 0
	# 缺失或受损时只让该批回到待验收，不读取同编号的其他稿件。
	for section in BATCHES:
		var config := _open(path + "." + section)
		if config == null: continue
		var saved: Variant = config.get_value(section, "marks", {})
		if not saved is Dictionary: continue
		for id in BATCHES[section]:
			if _valid(saved.get(id)):
				marks[id] = saved[id]
	var original := _open(path)
	var last: Variant = original.get_value(ORIGINAL, "last", 0) if original else 0
	return clampi(last, 0, Showcase.LIST.size() - 1) if last is int else 0


static func store(path: String, marks: Dictionary, last: int) -> bool:
	if path.is_empty(): return true
	# 分别尝试每份文件，一份损坏不阻断其余配置。
	var ok := _remember_position(path, last)
	for section in BATCHES:
		if not _merge(path + "." + section, section, marks):
			ok = false
	return ok


static func _remember_position(path: String, last: int) -> bool:
	var config := _open(path)
	if config == null or not config.get_value(ORIGINAL, "marks", {}) is Dictionary: return false
	last = clampi(last, 0, Showcase.LIST.size() - 1)
	var previous: Variant = config.get_value(ORIGINAL, "last", -1)
	if previous is int and previous == last: return true
	config.set_value(ORIGINAL, "last", last)
	return _write(path, config)


static func _merge(path: String, section: String, marks: Dictionary) -> bool:
	var config := _open(path)
	if config == null: return false
	var saved: Variant = config.get_value(section, "marks", {})
	if not saved is Dictionary: return false
	var changed := false
	for id in BATCHES[section]:
		var value: Variant = marks.get(id)
		var prior: Variant = saved.get(id)
		if _valid(value) and (not prior is int or prior != value):
			saved[id] = value
			changed = true
	if not changed: return true
	config.set_value(section, "marks", saved)
	return _write(path, config)


static func _write(path: String, config: ConfigFile) -> bool:
	var temp := path + ".%d.tmp" % OS.get_process_id()
	if config.save(temp) != OK: return false
	if FileAccess.get_file_as_string(temp) == config.encode_to_text():
		if DirAccess.rename_absolute(temp, path) == OK: return true
	DirAccess.remove_absolute(temp)
	return false
