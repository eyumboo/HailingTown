extends RefCounted
## 只读展览用外观。id 与阶段号与正式物种共用，不创建或更改个体。
const Forms = preload("res://core/forms.gd")
const Species = preload("res://battle/species.gd")
const Roster = preload("res://art/duel/roster.gd")
const Source = preload("res://art/rare/regions.gd")
const ORDER := ["ember","tide","ex26","ex44","ex50","reed","crag","lamp","oat","ray","spark","ex01","ex02","ex03","ex04","ex05","ex06","ex07","ex08","ex09","ex10","ex11","ex12","ex13","ex14","ex15","ex16","ex17","ex18","ex19","ex20","ex21","ex22","ex23","ex24","ex25","ex27","ex28","ex29","ex30","ex31","ex32","ex33","ex34","ex35","ex36","ex37","ex38","ex39","ex40","ex41","ex42","ex43","ex45","ex46","ex47","ex48","ex49","bay01","bay02","bay03","bay04","bay05","bay06","bay07","bay08","bay09","bay10","sky01","sky02","sky03","sky04","sky05","sky06","sky07","sky08","sky09","sky10","sky11","sky12","sky13","sky14","sky15","sky16","sky17","sky18","sky19","sky20","bud01","bud02","bud03","bud04","bud05","bud06","bud07","bud08","bud09","bud10","bud11","bud12",
	"sun01","sun02","sun03","sun04","sun05","sun06","sun07","sun08","sun09","sun10","sun11","sun12","sun13","sun14","sun15","sun16","sun17","sun18","sun19","sun20"]
const FEATURE := ["ember","tide","ex26","ex44","ex50","ex18","ex38","ex42"]
const CUSTOM := ["reed","crag","ray","spark","ex01","ex04","ex06","ex08","ex10","ex11","ex12","ex19","ex23","ex27","ex31","ex35","ex37","ex40","ex45","ex48"]
const BAY_COLORS := {
	"sun01":"40D3E4",
	"sun02":"C8A2F6",
	"sun03":"89DAF1",
	"sun04":"F19C80",
	"sun05":"A788DD",
	"sun06":"F58576",
	"sun07":"B6AAED",
	"sun08":"E87892",
	"sun09":"92DACA",
	"sun10":"EDA94D",
	"sun11":"59DCD4",
	"sun12":"8ECFEC",
	"sun13":"EF7290",
	"sun14":"7BD8AC",
	"sun15":"F59384",
	"sun16":"54E1DD",
	"sun17":"FA9EBB",
	"sun18":"E5B95A",
	"sun19":"FF8191",
	"sun20":"76DBB1",
	"bud01":"B58CFA",
	"bud02":"A3DB54",
	"bud03":"F68A83",
	"bud04":"92CEF5",
	"bud05":"66E7CC",
	"bud06":"52CAC7",
	"bud07":"F5674E",
	"bud08":"63CEB5",
	"bud09":"F183A4",
	"bud10":"EBA646",
	"bud11":"85E8DB",
	"bud12":"E9C075",
	"sky01":"ff8a41",
	"sky02":"ff6952",
	"sky03":"5ccde9",
	"sky04":"67b2ff",
	"sky05":"91cf58",
	"sky06":"62bc7c",
	"sky07":"ffd33e",
	"sky08":"b8a1ff",
	"sky09":"d9a36b",
	"sky10":"e99a68",
	"sky11":"58CFA8",
	"sky12":"A7D351",
	"sky13":"76CCF4",
	"sky14":"BFB8FC",
	"sky15":"FFBC4F",
	"sky16":"58D6DE",
	"sky17":"A976D4",
	"sky18":"726DCD",
	"sky19":"EC7653",
	"sky20":"E9C994",
	"bay01":"ff9651",
	"bay02":"46d6ed",
	"bay03":"97dc73",
	"bay04":"ffe465",
	"bay05":"e3b778",
	"bay06":"79f3cf",
	"bay07":"92e4ff",
	"bay08":"fff5a3",
	"bay09":"c894eb",
	"bay10":"f0d6bf",
}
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
	if id in BAY_COLORS:
		var atlas=preload("res://art/tidal/atlas.gd")
		var rare:Texture2D=atlas.texture(id,at,true)
		if not normal or not rare: return {}
		return {"id":id,"stage":at,"count":count,"name":Forms.title(id,at),"title":doc[0],
			"story":doc[1],"element":Species.DATA[id][1],"grade":"A","normal":normal,
			"rare":rare,"left":atlas.left(id,at,true),"eye":atlas.eye(id,at,true),
			"accent":Color(BAY_COLORS[id]),"ready":true}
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
