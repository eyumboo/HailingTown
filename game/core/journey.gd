extends RefCounted
## 长期队伍与进度。战斗副本只在野外或首领结算时写回。

const Species = preload("../battle/species.gd")
const Growth = preload("../battle/growth.gd")
const LIMIT := 6
# 保留 P3 的文件路径。内部版本号区分旧的二元组和新的养成数据。
const DEFAULT_FILE := "user://prairie-v1.json"
const VERSION := 2
const WIN_XP := 32
const CATCH_XP := 24
const BOSS_XP := 64
const BOSS_REWARD := "引潮灯芯"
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
var last_report := ""
var boss_won := false
var souvenir: String:
	get: return BOSS_REWARD if boss_won else ""
var _last := ""


func _init() -> void:
	for unit in party:
		Growth.ensure(unit)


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


func _copy_hp(state: Dictionary) -> bool:
	if not state.get("teams") is Array or state.teams.size() != 2: return false
	if not state.teams[0] is Array or state.teams[0].size() != party.size(): return false
	for i in party.size():
		var row: Variant = state.teams[0][i]
		if not row is Dictionary or row.get("id") != party[i].id: return false
		if not _whole(row.get("hp"), 0, party[i].max_hp): return false
	for i in party.size():
		party[i].hp = int(state.teams[0][i].hp)
	return true


func _grant(state: Dictionary, amount: int) -> void:
	# used 按开战时的槽位记录。须先发经验，再调整首发、加入新伙伴。
	var used: Array = state.get("used", [0])
	var upgraded := 0
	var detail := ""
	var reserve := false
	var active := false
	for i in party.size():
		var unit: Dictionary = party[i]
		if not unit.has("stats"): Growth.ensure(unit)
		if unit.level >= Growth.MAX_LEVEL: continue
		var old: int = unit.level
		var participated := i in used
		Growth.award(unit, amount if participated else amount >> 1)
		reserve = reserve or not participated
		active = active or participated
		if unit.level > old:
			upgraded += 1
			detail = "%s升至 Lv.%d" % [unit.name, unit.level]
	if not active and not reserve:
		last_report = "全队已达等级上限"
		return
	last_report = "参战经验 +%d" % amount if active else "后备经验 +%d" % (amount >> 1)
	if active and reserve: last_report += " · 后备 +%d" % (amount >> 1)
	if upgraded > 1: detail = "%d 只升级" % upgraded
	if upgraded > 0: last_report += " · " + detail


func finish(state: Dictionary) -> String:
	if not state.get("wild", true) or state.get("boss", false) or state.get("trial", false): return ""
	if state.get("outcome") not in ["won", "caught", "escaped", "lost"]: return ""
	if not state.get("teams") is Array or state.teams.size() != 2: return ""
	if not state.teams[1] is Array or state.teams[1].is_empty(): return ""
	if not state.teams[1][0] is Dictionary: return ""
	var rival: Dictionary = state.teams[1][0]
	if rival.get("id") not in Species.WILD or not _copy_hp(state): return ""
	last_report = ""
	if state.outcome == "lost" or not party.any(func(u): return u.hp > 0):
		heal()
		meadow = false
		feet = Vector2(764,444)
		return "全队已在海铃镇恢复，伙伴都在。"
	if state.outcome == "won": _grant(state, WIN_XP)
	if state.outcome == "caught": _grant(state, CATCH_XP)
	_fit_leader()
	cooldowns[rival.id] = 7.0 if state.outcome == "escaped" else 32.0
	if state.outcome == "caught":
		var recruit := rival.duplicate(true)
		recruit.erase("ep")
		recruit.guard = false
		Growth.ensure(recruit)
		if party.size() < LIMIT:
			party.append(recruit)
			return "%s加入队伍，按 P 可调整首发。" % rival.name
		storage.append(recruit)
		return "队伍已满，%s已送入仓库。" % rival.name
	if state.outcome == "escaped": return "已脱离战斗，保留当前 HP。"
	return "击退了%s，队伍保留当前 HP。" % rival.name


func finish_boss(state: Dictionary) -> String:
	if not state.get("boss", true) or state.get("trial", false) or state.get("wild", false): return ""
	if state.get("outcome") not in ["won", "lost"] or not _copy_hp(state): return ""
	last_report = ""
	if state.outcome == "lost":
		heal()
		return "伙伴已全部恢复，调整队伍后可以再次挑战。"
	_grant(state, BOSS_XP)
	_fit_leader()
	if boss_won:
		return "再次击败灯塔寄居蟹！"
	boss_won = true
	return "首次击败灯塔寄居蟹！获得纪念品「%s」。" % souvenir


func _pack(team: Array) -> Array:
	var rows := []
	for u in team:
		if not u.has("level"): Growth.ensure(u)
		rows.append({"id": u.id, "hp": u.hp, "level": u.level, "xp": u.xp,
			"iv": u.iv, "points": u.points, "trait": u["trait"].name, "moves": u.moves})
	return rows


func _unpack(rows: Variant, version: int) -> Array:
	var team := []
	if not rows is Array: return []
	for row in rows:
		if version == 1:
			if not row is Array or row.size() != 2 or not row[0] is String: return []
			if not Species.DATA.has(row[0]) or not _whole(row[1], 0, Species.DATA[row[0]][2]): return []
			var legacy := Species.make(row[0], int(row[1]))
			Growth.ensure(legacy)
			team.append(legacy)
		else:
			if not row is Dictionary: return []
			var unit := _unpack_unit(row)
			if unit.is_empty(): return []
			team.append(unit)
	return team


func _unpack_unit(row: Dictionary) -> Dictionary:
	if not row.get("id") is String or not Species.DATA.has(row.id): return {}
	if not _whole(row.get("level"), 1, Growth.MAX_LEVEL): return {}
	var unit := Species.make(row.id)
	unit.level = int(row.level)
	if not _whole(row.get("xp"), 0, maxi(0, Growth.needed(unit.level) - 1)): return {}
	unit.xp = int(row.xp)
	if not row.get("trait") is String or not Growth.TRAITS.has(row["trait"]): return {}
	unit["trait"] = {"name": row["trait"]}
	unit.iv = _integers(row.get("iv"), 6, Growth.IV_MAX)
	unit.points = _integers(row.get("points"), 6, (unit.level - 1) * Growth.POINTS_PER_LEVEL)
	if unit.iv.is_empty() or unit.points.is_empty(): return {}
	if Growth.free_points(unit) < 0: return {}
	# 面板、天赋和技能效果由当前规则重建，存档不提供最终战斗数值。
	Growth.ensure(unit)
	unit.moves = _integers(row.get("moves"), 4, Growth.skills(unit).size() - 1)
	if not Growth.valid_moves(unit, unit.moves) or not _whole(row.get("hp"), 0, unit.max_hp): return {}
	unit.hp = int(row.hp)
	return unit


func _integers(values: Variant, count: int, maximum: int) -> Array[int]:
	var result: Array[int] = []
	if not values is Array or values.size() != count: return []
	for value in values:
		if not _whole(value, 0, maximum): return []
		result.append(int(value))
	return result


func _whole(n: Variant, minimum: int, maximum: int) -> bool:
	return _numeric(n) and n >= minimum and n <= maximum and n == floor(n)


func _numeric(n: Variant) -> bool:
	return (n is float or n is int) and is_finite(float(n))


func _load_file(path: String) -> bool:
	if not FileAccess.file_exists(path): return false
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary: return false
	var data: Dictionary = json.data
	if not _whole(data.get("version"), 1, VERSION) or not data.get("hero") in ["a1","c2"]: return false
	var version := int(data.version)
	if version == VERSION and not data.get("boss_won") is bool: return false
	if not data.get("meadow") is bool or not data.get("wide") is bool: return false
	if not _numeric(data.get("x")) or not _numeric(data.get("y")): return false
	if not Vector2(data.x, data.y).is_finite(): return false
	if not data.get("storage") is Array or not data.get("cooldowns") is Dictionary: return false
	var group := _unpack(data.get("party"), version)
	var box := _unpack(data.storage, version)
	if group.is_empty() or group.size() > LIMIT or group[0].hp <= 0 or box.size() != data.storage.size(): return false
	party = group
	storage = box
	boss_won = version == VERSION and data.boss_won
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
	loaded = false
	error = ""
	_last = ""
	last_report = ""
	if path.is_empty() or _load_file(path): return
	if _load_file(path+".bak"):
		error = "已从备用存档恢复"
	elif FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"):
		error = "存档无法读取，已保留原文件"
		file_path = ""


func save() -> bool:
	if file_path.is_empty(): return false
	var text := JSON.stringify({"version":VERSION,"boss_won":boss_won,"hero":hero,"meadow":meadow,"wide":wide,
		"x":feet.x,"y":feet.y,"party":_pack(party),"storage":_pack(storage),"cooldowns":cooldowns})
	if _last == text and FileAccess.file_exists(file_path):
		error = ""
		return true
	var temp := file_path+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	error = "自动保存失败"
	if file == null: return false
	file.store_string(text)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok or FileAccess.get_file_as_string(temp) != text or not _valid_save(temp): return false
	# 写入完整临时文件后再轮换。若上次从备份恢复，保留健康的备份。
	if FileAccess.file_exists(file_path) and _valid_save(file_path):
		# 首次迁移后另留一个只写一次的 P3 原件，日常备份仍按次轮换。
		var previous: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file_path))
		var archive := file_path + ".p3.bak"
		if previous.version == 1 and not FileAccess.file_exists(archive):
			if DirAccess.copy_absolute(file_path,archive) != OK: return false
		if DirAccess.rename_absolute(file_path,file_path+".bak") != OK: return false
	if DirAccess.rename_absolute(temp,file_path) != OK: return false
	error = ""
	loaded = true
	_last = text
	return true


func _valid_save(path: String) -> bool:
	var previous = get_script().new()
	return previous._load_file(path)
