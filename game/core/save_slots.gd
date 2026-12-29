extends RefCounted
## 旅行档的三个独立命名空间。主档与自动备份的序列化、迁移仍由 Journey 管理。
const Journey = preload("res://core/journey.gd")
const COUNT := 3
const MANUAL := ".manual"
const BEFORE := ".before"
const AUTO := ".bak"
# 按旧档格式 V1 到 V15 查找 Journey 保存的升级前原件。
const ARCHIVES := [3,4,5,6,9,10,11,12,13,14,15,16,18,19,20]
var current := 0
var walking := false
var error := ""
var _base := ""
var _journey
var _pending := {}


static func path_for(slot: int, base: String = Journey.DEFAULT_FILE) -> String:
	if base.is_empty() or slot < 1 or slot > COUNT: return ""
	return base if slot == 1 else base + ".slot%d" % slot


static func index_of(path: String, base: String = Journey.DEFAULT_FILE) -> int:
	if path.is_empty(): return 0
	for i in range(1, COUNT + 1):
		if path == path_for(i, base): return i
	return 0


static func active_slot(base: String = Journey.DEFAULT_FILE) -> int:
	if base.is_empty() or not FileAccess.file_exists(base + ".slot"): return 1
	var value := FileAccess.get_file_as_string(base + ".slot").strip_edges()
	return value.to_int() if value in ["1","2","3"] else 1


static func active_path(base: String = Journey.DEFAULT_FILE) -> String:
	return path_for(active_slot(base),base)


func bind(journey, base: String, on_road: bool, temporary: bool) -> bool:
	cancel()
	_base = ""
	current = 0
	walking = on_road
	_journey = journey
	error = "临时旅行不开放存档管理"
	if temporary or base.is_empty() or journey == null: return false
	current = index_of(journey.file_path,base)
	if current == 0:
		# 主档和自动备份同时损坏时 Journey 会主动清掉 file_path，选角仍须能救回手动备份。
		if walking or not journey.file_path.is_empty() or journey.loaded or journey.error.is_empty():
			return false
		current = active_slot(base)
	_base = base
	error = ""
	return true


func _allowed(slot: int) -> bool:
	if _base.is_empty() or slot < 1 or slot > COUNT or (walking and slot != current): return false
	if _journey.file_path.is_empty():
		return not walking and not _journey.loaded and not _journey.error.is_empty()
	return _journey.file_path == path_for(current,_base)


# 读一份确切的文件。损坏的快照不能偷偷改读它旁边的 .bak。
static func _inspect(path: String) -> Dictionary:
	var data := {"state":"empty", "time":0}
	if not FileAccess.file_exists(path): return data
	data.time = FileAccess.get_modified_time(path)
	var trip := Journey.new()
	trip.restore(path)
	if not trip.loaded or not trip.error.is_empty():
		data.state = "damaged"
		return data
	var level := 0
	for unit in trip.party: level = maxi(level,int(unit.level))
	data.merge({"hero":trip.hero, "zone":trip.zone, "level":level, "party":trip.party.size(),
		"storage":trip.storage.size(), "caught":trip.collection().size(), "rare":trip.hunt.caught.size(),
		"coins":trip.coins, "portal":trip.marks.has("bay_portal"), "dive":not trip.dive.is_empty()})
	data.state = "saved"
	return data


func overview(slot: int) -> Dictionary:
	if not _allowed(slot): return {}
	var path := path_for(slot,_base)
	var data := _inspect(path)
	if data.state != "saved" and FileAccess.file_exists(path + AUTO):
		data = _inspect(path + AUTO)
		if data.state == "saved": data.state = "fallback"
	return data


func _sources() -> Dictionary:
	var labels := {MANUAL:"手动备份"}
	if not walking:
		labels[BEFORE] = "恢复前留档"
		labels[AUTO] = "自动备份"
		for v in range(ARCHIVES.size(),0,-1):
			labels[".p%d.bak" % ARCHIVES[v-1]] = "升级前备份 · V%d" % v
	return labels


func snapshots(slot: int) -> Array:
	if not _allowed(slot): return []
	var path := path_for(slot,_base)
	var labels := _sources()
	var items := []
	for suffix in labels:
		if not FileAccess.file_exists(path + suffix): continue
		var data := _inspect(path + suffix)
		data.label = labels[suffix]
		data.suffix = suffix
		items.append(data)
	return items


func _fail(message: String) -> bool:
	error = message
	return false


# 先写同目录临时文件并逐字节回读，写入或重命名失败时原件不动。
static func _stage(path: String, bytes: PackedByteArray) -> bool:
	var temp := path + ".writing"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file == null: return false
	file.store_buffer(bytes)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok and FileAccess.get_file_as_bytes(temp) == bytes


static func _replace(path: String, bytes: PackedByteArray) -> bool:
	return _stage(path,bytes) and DirAccess.rename_absolute(path+".writing",path)==OK


func _remember(slot: int) -> bool:
	if active_slot(_base) == slot: return true
	if not _replace(_base + ".slot",str(slot).to_utf8_buffer()):
		return _fail("无法记录槽位，请检查磁盘空间和写入权限")
	return true


func choose(slot: int) -> bool:
	error = ""
	if walking or not _allowed(slot) or not _pending.is_empty(): return _fail("请先返回选角页")
	if overview(slot).state == "damaged": return _fail("这个槽暂时无法读取，请选择可用备份恢复")
	return _remember(slot)


func backup(slot: int) -> bool:
	if not _allowed(slot) or not _pending.is_empty(): return _fail("当前无法备份")
	if FileAccess.file_exists(path_for(slot,_base)+MANUAL):
		return _fail("已有手动备份，请确认是否替换")
	return prepare_backup(slot) and confirm_backup()


func cancel() -> void:
	_pending = {}


# 读取失败、空文件和文件不存在是三种不同情况。只有后两种可以作为恢复目标。
static func _snapshot(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {"exists":false}
	var f := FileAccess.open(path,FileAccess.READ)
	if not f: return {}
	var count := f.get_length()
	var bytes := f.get_buffer(count) if count else PackedByteArray()
	f.close()
	if bytes.size()!=count: return {}
	return {"exists":true,"bytes":bytes}


# 只接受同槽、已列出的可读来源。确认期间来源或目标发生变化都要重新选。
func _prepare(slot: int, suffix: String, restore: bool) -> bool:
	cancel()
	error = ""
	if not _allowed(slot) or (walking and restore): return _fail("当前无法进行这项操作")
	if walking and not _journey.error.is_empty(): return _fail("本次保存未完成，请先返回旅途重新保存")
	if suffix not in _sources(): return _fail("找不到可用的同槽备份")
	var path := path_for(slot,_base)
	var source := path+suffix if restore else path
	var target := path if restore else path+suffix
	if _inspect(source).state!="saved":
		return _fail("这份备份无法读取" if restore else "主档尚未保存或已损坏，原备份已保留")
	var old := _snapshot(target)
	var fresh := _snapshot(source)
	if old.is_empty() or not fresh.get("exists",false): return _fail("读取失败，原文件已保留")
	_pending = {"slot":slot,"restore":restore,"source":source,"target":target,"old":old,"fresh":fresh}
	return true


func prepare_backup(slot: int) -> bool:
	return _prepare(slot,MANUAL,false)


func prepare_restore(slot: int, suffix: String) -> bool:
	return _prepare(slot,suffix,true)


func _confirmed(restore: bool) -> Dictionary:
	var ticket := _pending
	cancel()
	if ticket.is_empty() or ticket.restore!=restore or not _allowed(ticket.slot) or (walking and restore):
		error = "请重新选择备份"
		return {}
	if _snapshot(ticket.source)!=ticket.fresh or _snapshot(ticket.target)!=ticket.old or _inspect(ticket.source).state!="saved":
		error = "存档或备份已变化，请重新核对"
		return {}
	return ticket


func confirm_backup() -> bool:
	var ticket := _confirmed(false)
	if ticket.is_empty(): return false
	if not _replace(ticket.target,ticket.fresh.bytes):
		return _fail("备份失败，请检查磁盘空间和写入权限")
	return true


func confirm_restore() -> bool:
	var ticket := _confirmed(true)
	if ticket.is_empty(): return false
	var path: String = ticket.target
	# 先为新主档预留空间，写不下时既不切槽，也不轮换撤回点。
	if not _stage(path,ticket.fresh.bytes): return _fail("恢复失败，原存档已保留，请检查磁盘空间")
	var previous := path + BEFORE
	if ticket.old.exists:
		if _inspect(path).state != "saved":
			# 损坏的主档也保留原始字节，不顶掉上一次健康的撤回点。
			previous = path + ".damaged"
			var n := 1
			while FileAccess.file_exists(previous):
				previous = path + ".damaged%d" % n
				n += 1
		if not _stage(previous,ticket.old.bytes): return _fail("无法留存恢复前的进度，主档未改动")
	var active := active_slot(_base)
	if not _remember(ticket.slot): return false
	if ticket.old.exists and DirAccess.rename_absolute(previous+".writing",previous)!=OK:
		_remember(active)
		return _fail("无法留存恢复前的进度，主档未改动")
	if DirAccess.rename_absolute(path+".writing",path)!=OK:
		if previous == ticket.source: _replace(previous,ticket.fresh.bytes)
		_remember(active)
		return _fail("恢复失败，原存档已保留，请检查磁盘空间")
	return true
