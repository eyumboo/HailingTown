extends RefCounted
## 只读展览用外观。id 与阶段号与正式物种共用，不创建或更改个体。
const Forms = preload("res://core/forms.gd")
const Species = preload("res://battle/species.gd")
const Roster = preload("res://art/duel/roster.gd")
const Source = preload("res://art/rare/regions.gd")
const ORDER := ["ember","tide","ex26","ex44","ex50","reed","crag","lamp","oat","ray","spark","ex01","ex02","ex03","ex04","ex05","ex06","ex07","ex08","ex09","ex10","ex11","ex12","ex13","ex14","ex15","ex16","ex17","ex18","ex19","ex20","ex21","ex22","ex23","ex24","ex25","ex27","ex28","ex29","ex30","ex31","ex32","ex33","ex34","ex35","ex36","ex37","ex38","ex39","ex40","ex41","ex42","ex43","ex45","ex46","ex47","ex48","ex49"]
const FEATURE := ["ember","tide","ex26","ex44","ex50","ex18","ex38","ex42"]
const CUSTOM := ["reed","crag","ray","spark","ex01","ex04","ex06","ex08","ex10","ex11","ex12","ex19","ex23","ex27","ex31","ex35","ex37","ex40","ex45","ex48"]
static var _recent := {}

static func ids() -> Array:
	return ORDER.duplicate()


static func get_form(id: String, stage: int) -> Dictionary:
	if not id in ORDER: return {}
	var count := Forms.count_for(id)
	var at := clampi(stage if stage >= 0 else count - 1, 0, count - 1)
	var key := "%s_%d" % [id,at]
	if _recent.has(key): return _recent[key].duplicate()
	var normal := Roster.texture(Forms.art(id, at))
	var doc: Array = Source.STORY[id]
	var row: Array = Source.CUTS[key]
	var sheet := load("res://art/rare/sheets/%s.png" % row[0]) as Texture2D
	if sheet == null or normal == null: return {}
	var tex := AtlasTexture.new()
	tex.atlas = sheet
	tex.region = row[1]
	tex.filter_clip = true
	var result := {"id":id, "stage":at, "count":count, "name":Forms.title(id, at),
		"title":doc[0], "story":doc[1], "element":Species.DATA[id][1],
		"grade":"EX" if id in FEATURE else ("S" if id in CUSTOM else "A"),
		"normal":normal, "rare":tex, "left":row[2], "eye":row[3],
		"accent":row[4], "ready":true}
	if _recent.size() >= 15: _recent.erase(_recent.keys()[0])
	_recent[key] = result
	return result.duplicate()
