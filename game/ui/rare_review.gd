extends RefCounted
## 展览馆验收簿。按家族 ID 和阶段定位，每次只提交当前一格，保留其他阶段和未知配置。
const Forms := preload("res://core/forms.gd")
const FILE := "user://rare_review_0211.cfg"
const LABELS := ["未看","通过","待改"]
const MAX_NOTE := 96
var path := ""
var ids := []
var keys := []
var marks := {}
var notes := {}
var last := ""
var problem := ""


static func key(id: String, at: int) -> String:
	return "%s_%d" % [id,at]


func open(order: Array, file: String) -> void:
	path = file
	ids = order.duplicate()
	keys.clear()
	marks.clear()
	notes.clear()
	last = ""
	problem = ""
	for id in ids:
		for at in Forms.count_for(id): keys.append(key(id,at))
	var cfg := _load()
	if not cfg: return
	var saved: Variant = cfg.get_value("room","last","")
	if saved is String and saved in keys: last = saved
	for k in keys:
		var value: Variant = cfg.get_value("marks",k,0)
		if value is int and value in [1,2]: marks[k] = value
		var text: Variant = cfg.get_value("notes",k,"")
		if text is String and not text.is_empty(): notes[k] = _clean(text)


func _load() -> ConfigFile:
	var cfg := ConfigFile.new()
	if path!="" and FileAccess.file_exists(path):
		if cfg.load(path)!=OK:
			problem = "验收记录无法读取，已保留原文件"
			return null
	return cfg


func _clean(text: String) -> String:
	return text.replace("\r"," ").replace("\n"," ").replace("\t"," ").strip_edges().left(MAX_NOTE)


func mark(k: String) -> int:
	return marks.get(k,0)


func note(k: String) -> String:
	return notes.get(k,"")


func counts() -> Array:
	var result := [keys.size()-marks.size(),0,0]
	for value in marks.values(): result[value] += 1
	return result


func next_pending(k: String) -> String:
	var first := keys.find(k)
	for i in range(1,keys.size()+1):
		var candidate: String = keys[posmod(first+i,keys.size())]
		if mark(candidate)==0: return candidate
	return ""


func _commit(cfg: ConfigFile, k: String) -> bool:
	cfg.set_value("room","last",k)
	if not path.is_empty():
		problem = "验收记录未保存，请检查磁盘后重试"
		var temp := path+".%d.%d.tmp" % [OS.get_process_id(),Time.get_ticks_usec()]
		if cfg.save(temp)!=OK or FileAccess.get_file_as_string(temp)!=cfg.encode_to_text(): return false
		if DirAccess.rename_absolute(temp,path)!=OK: return false
	problem = ""
	last = k
	return true


func remember(k: String) -> bool:
	if k not in keys or k==last: return true
	var cfg := _load()
	return cfg!=null and _commit(cfg,k)


func set_mark(k: String,value: int) -> bool:
	if value not in [0,1,2] or k not in keys: return false
	var cfg := _load()
	if not cfg: return false
	if value: cfg.set_value("marks",k,value)
	elif cfg.has_section_key("marks",k): cfg.erase_section_key("marks",k)
	if not _commit(cfg,k): return false
	if value: marks[k] = value
	else: marks.erase(k)
	return true


func set_note(k: String,value: String) -> bool:
	if k not in keys: return false
	var cfg := _load()
	if not cfg: return false
	var text := _clean(value)
	if text!="": cfg.set_value("notes",k,text)
	elif cfg.has_section_key("notes",k): cfg.erase_section_key("notes",k)
	if not _commit(cfg,k): return false
	if text!="": notes[k] = text
	else: notes.erase(k)
	return true


func report() -> String:
	var n := counts()
	var out := PackedStringArray(["海铃镇 0.2.11 · 珍稀形态验收","已通过 %d，待改 %d，未看 %d。" % [n[1],n[2],n[0]]])
	for i in ids.size():
		var id: String = ids[i]
		var count := Forms.count_for(id)
		for at in count:
			var k := key(id,at)
			if mark(k)!=2 and note(k)=="": continue
			var line := "%02d · %s（%s，%d/%d） [%s]" % [i+1,Forms.title(id,at),id,at+1,count,LABELS[mark(k)]]
			if note(k)!="": line += "  "+note(k)
			out.append(line)
	return "\n".join(out)
