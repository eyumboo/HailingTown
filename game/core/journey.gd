extends RefCounted
## 长期队伍与进度。练习赛不接触这份数据，野外只在结算时写入一次。

const Species = preload("../battle/species.gd")
const LIMIT := 6
const DEFAULT_FILE := "user://prairie-v1.json"
var file_path := DEFAULT_FILE
var party := [Species.make("ember"),Species.make("tide")]
var storage: Array = []
var hero := "a1"
var meadow := false
var wide := false
var feet := Vector2(764,444)
var cooldowns: Dictionary = {}
var loaded := false
var error := ""
var _last := ""


func lead(slot: int) -> bool:
	if slot < 0 or slot >= party.size() or party[slot].hp <= 0: return false
	var unit: Dictionary = party.pop_at(slot)
	party.push_front(unit)
	return true


func _fit_leader() -> bool:
	for i in party.size():
		if party[i].hp > 0: return lead(i)
	return false


func deposit(slot: int) -> bool:
	if slot < 0 or slot >= party.size(): return false
	if party[slot].hp > 0 and party.filter(func(u): return u.hp > 0).size() < 2: return false
	storage.append(party.pop_at(slot))
	return _fit_leader()


func withdraw(index: int, swap := -1) -> bool:
	if index < 0 or index >= storage.size(): return false
	if party.size() < LIMIT:
		party.append(storage.pop_at(index))
	elif swap >= 0 and swap < party.size():
		if storage[index].hp == 0 and party[swap].hp > 0 and party.filter(func(u):return u.hp > 0).size() < 2:
			return false
		var unit: Dictionary = party[swap]
		party[swap] = storage[index]
		storage[index] = unit
	else:
		return false
	return _fit_leader()


func heal() -> void:
	for group in [party,storage]:
		for unit in group: unit.hp = unit.max_hp


func collection() -> Dictionary:
	var ids := {}
	for group in [party,storage]:
		for unit in group:
			if unit.id in Species.WILD: ids[unit.id] = true
	return ids


func finish(state: Dictionary) -> String:
	var rival: Dictionary = state.teams[1][0]
	for i in party.size():
		party[i].hp = state.teams[0][i].hp
	if not _fit_leader():
		heal()
		meadow = false
		feet = Vector2(764,444)
		return "全队已在海铃镇恢复，伙伴都在。"
	cooldowns[rival.id] = 7.0 if state.outcome == "escaped" else 32.0
	if state.outcome == "caught":
		var recruit := Species.make(rival.id,rival.hp)
		if party.size() < LIMIT:
			party.append(recruit)
			return "%s加入队伍，按 P 可调整首发。" % rival.name
		storage.append(recruit)
		return "队伍已满，%s已送入仓库。" % rival.name
	if state.outcome == "escaped": return "已脱离战斗，保留当前 HP。"
	return "击退了%s，队伍保留当前 HP。" % rival.name


func _pack(team: Array) -> Array:
	return team.map(func(u):return [u.id,u.hp])


func _unpack(rows: Variant) -> Array:
	var team := []
	if not rows is Array: return []
	for row in rows:
		if not row is Array or row.size() != 2 or not row[0] is String: return []
		if not Species.DATA.has(row[0]) or not _numeric(row[1]): return []
		if row[1] < 0 or row[1] > Species.DATA[row[0]][2]: return []
		team.append(Species.make(row[0],int(row[1])))
	return team


func _numeric(n: Variant) -> bool:
	return (n is float or n is int) and is_finite(float(n))


func _load_file(path: String) -> bool:
	if not FileAccess.file_exists(path): return false
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary: return false
	var data: Dictionary = json.data
	if data.get("version") != 1 or not data.get("hero") in ["a1","c2"]: return false
	if not data.get("meadow") is bool or not data.get("wide") is bool: return false
	if not _numeric(data.get("x")) or not _numeric(data.get("y")): return false
	if not data.get("storage") is Array or not data.get("cooldowns") is Dictionary: return false
	var group := _unpack(data.get("party"))
	var box := _unpack(data.storage)
	if group.is_empty() or group.size() > LIMIT or group[0].hp <= 0 or box.size() != data.storage.size(): return false
	party = group
	storage = box
	feet = Vector2(data.x,data.y)
	hero = data.hero
	meadow = data.meadow
	wide = data.wide
	cooldowns.clear()
	for id in Species.WILD:
		var seconds: Variant = data.cooldowns.get(id)
		if _numeric(seconds) and seconds > 0: cooldowns[id] = minf(seconds,32.0)
	loaded = true
	return true


func restore(path: String) -> void:
	file_path = path
	if path.is_empty() or _load_file(path): return
	if _load_file(path+".bak"):
		error = "已从备用存档恢复"
	elif FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"):
		error = "存档无法读取，已保留原文件"
		file_path = ""


func save() -> bool:
	if file_path.is_empty(): return false
	var text := JSON.stringify({"version":1,"hero":hero,"meadow":meadow,"wide":wide,
		"x":feet.x,"y":feet.y,"party":_pack(party),"storage":_pack(storage),"cooldowns":cooldowns})
	if _last == text: return true
	var temp := file_path+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	error = "自动保存失败"
	if file == null: return false
	file.store_string(text)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok or FileAccess.get_file_as_string(temp) != text: return false
	# 写入完整临时文件后再轮换。若上次从备份恢复，保留健康的备份。
	if FileAccess.file_exists(file_path) and _valid_save(file_path):
		if DirAccess.rename_absolute(file_path,file_path+".bak") != OK: return false
	if DirAccess.rename_absolute(temp,file_path) != OK: return false
	error = ""
	loaded = true
	_last = text
	return true


func _valid_save(path: String) -> bool:
	var previous = get_script().new()
	return previous._load_file(path)
