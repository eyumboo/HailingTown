extends SceneTree
## 用图鉴的实际断行与字号核对资料。不开始旅行，不读取或写入存档。
const Habitats = preload("res://core/habitats.gd")
const Forms = preload("res://core/forms.gd")
const Ecology = preload("res://ui/ecology.gd")
const Residents = preload("res://world/residents.gd")
const Guide = preload("res://ui/field_guide.gd")
var checks := 0
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors <= 15: push_error("P12_01 " + message)


func _width(face: Font, words: String, px: int) -> float:
	return face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _ecology(g: Guide) -> void:
	_check(Habitats.IDS.size() == 120 and Ecology.RECORDS.size() == 120 and Ecology.HINTS.size() == 120, "全族资料")
	var titles: Array[String] = []
	for id: String in Habitats.IDS:
		for rank in Forms.count_for(id):
			titles.append(Forms.title(id,rank))
	var hints := {}
	var notes := {}
	var traces := 0
	var hidden := 0
	for id: String in Habitats.IDS:
		var clue: String = Ecology.HINTS.get(id,"")
		_check(not clue.is_empty() and clue.length() <= 19 and not hints.has(clue), id+" 线索长度和唯一性 "+clue)
		_check(_width(g.regular,clue,20) <= 424 and "\n" not in clue, id+" 线索完整一行")
		_check(not titles.any(func(title): return title in clue), id+" 未见不露名字")
		hints[clue] = id
		if Habitats.trace(id): traces += 1
		if Habitats.zone(id) in Habitats.PARENT: hidden += 1
		var records: Array = Ecology.RECORDS.get(id,[])
		_check(records.size() == Forms.count_for(id), id+" 每一形态均有记录")
		var previous_height := 0.0
		var previous_weight := 0.0
		for rank in records.size():
			var row: Array = records[rank]
			var label := Forms.title(id, rank)
			_check(row.size() == 3 and row[0] > previous_height and row[1] > previous_weight, label+" 身高体重递增")
			if row.size() != 3: continue
			previous_height = row[0]
			previous_weight = row[1]
			_check(_width(g.heavy,"身高  %.2f m"%row[0],17) <= 147 and _width(g.heavy,"体重  %.1f kg"%row[1],17) <= 147, label+" 数值框")
			var note: String = row[2]
			_check(note.length() > 8 and not notes.has(note) and note.ends_with("。"), label+" 独立观察记录")
			notes[note] = label
			var lines := g._bio_lines(note)
			_check(lines.size() == 2 and "".join(lines) == note and lines[0].right(1) in ["，","。"], label+" 标点断行")
			for line: String in lines:
				_check(_width(g.regular,line,18) <= 414, label+" 文字超宽 "+line)
	_check(notes.size() == 344 and hints.size() == 120, "观察与寻踪数量")
	_check(traces == 21 and hidden == 8, "静观与隐藏栖息地覆盖")
	var island_notes:={}
	for area in Habitats.ZONES:
		for id in Habitats.members(area):
			var text:=Ecology.clue(id,area)
			_check(not text.is_empty() and text.length()<=19 and _width(g.regular,text,20)<=424 and "\n" not in text,id+" "+area+" 完整一行线索")
			_check(not titles.any(func(title): return title in text),id+" "+area+" 未见不露名字")
			_check(not hints.has(text) or hints[text]==id,id+" "+area+" 线索不与别族混用")
			hints[text]=id
			if area not in ["magnet","rail"]: continue
			var record:=Ecology.site_note(id,area)
			_check(record.length()>8 and record.ends_with("。") and not island_notes.has(record),id+" "+area+" 独立生态描述")
			island_notes[record]=id
			var lines:=g._bio_lines(record)
			_check(lines.size()==2 and "".join(lines)==record and lines[0].right(1) in ["，","。"],id+" "+area+" 生态完整断行")
			for line in lines: _check(_width(g.regular,line,20)<=424,id+" "+area+" 生态行宽")
	_check(island_notes.size()==22,"两张岛上地图的十六个主栖族与六个次栖族")


func _residents(g: Guide) -> void:
	var locals := {}
	for site: Dictionary in Residents.sites("town"):
		if site.kind != "npc": continue
		locals[site.id] = site
		_check(site.talk != site.after, site.id+" 前后对白有区别")
		for line: String in [site.talk,site.after]:
			_check(not line.is_empty() and _width(g.regular,line,22) <= 717 and _width(g.heavy,line,22) <= 717, site.id+" 对白完整一行")
	_check(locals.size() == 7,"七位居民")
	var cues := {
		"sailor":["西北","东北","南边",Habitats.ZONES.grotto],
		"post":["西南角","漂流瓶",Habitats.spot("tide")],
		"cafe":["西口","北坡","南岸",Habitats.spot("ex35"),"一秒"],
		"child":[Habitats.spot("lamp"),"领队"],
		"artist":["最多","三位","困难","灯塔寄居蟹"],
		"tourist":["收养","研究所",Habitats.spot("ex39"),"一秒"],
		"granny":["叶、花、果","往北","冷泉"],
	}
	for id: String in cues:
		var words: String = locals[id].talk + locals[id].after
		for cue: String in cues[id]: _check(cue in words, id+" 指路线索 "+cue)


func _run() -> void:
	var guide := Guide.new()
	guide.hide()
	root.add_child(guide)
	_ecology(guide)
	_residents(guide)
	guide.free()
	print("P12_01 checks=%d errors=%d" % [checks,errors])
	quit(1 if errors else 0)
