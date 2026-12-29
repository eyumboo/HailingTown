extends SceneTree
## 复核对白、回访、字幕和音效节拍。只建内存旅程，不接触玩家档。
const Chapters := preload("res://core/chapters.gd")
const Course := preload("res://ui/story_course.gd")
const Book := preload("res://art/story/script.gd")
const Player := preload("res://ui/story_screen.gd")
const Sound := preload("res://audio/soundscape.gd")
const Fonts := preload("res://ui/station_skin.gd")
const SkyChart := preload("res://ui/sky_chart.gd")
const Journey := preload("res://core/journey.gd")
const Residents := preload("res://world/residents.gd")
const Jobs := preload("res://core/commissions.gd")
const Ridge := preload("res://core/ridge_story.gd")
const ORDER := [["prologue"],["meadow","crab"],["forest","turtle"],["isle","deer"],
	["ridge","beetle"],["bay","mother"],["skydock","epilogue"]]
const CLIPS := ["adopt","eclipse","letters"]
const LENGTHS := [18.,19.,21.]
var checks := 0
var errors := 0
var dialogs := 0
var captions := 0
var events := 0
var max_width := 0.
var faces := Fonts.new()


func _initialize() -> void:
	for id in ["journey_file","review_file","rare_review_file","audio_file"]: root.set_meta(id,"")
	call_deferred("_run")


func _check(ok: bool, note: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=20: push_error("P22_02 "+note)


func _width(words: String, px: int) -> float:
	return faces.heavy.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x


func _run() -> void:
	root.add_child(faces)
	_dialogues()
	_triggers()
	_scenes()
	_optional()
	faces.free()
	print("P22_02 checks=",checks," errors=",errors," chapters=",ORDER.size()," scenes=",Chapters.SCENES.size(),
		" lines=",dialogs," captions=",captions," cues=",events," max_subtitle_px=",max_width)
	quit(1 if errors else 0)


func _dialogues() -> void:
	var ids := []
	for chapter: Array in ORDER:
		ids.append_array(chapter)
	_check(Chapters.SCENES.size()==13 and Chapters.SCENES.has_all(ids) and Course.CHAPTERS.has_all(ids),"七章场景键")
	for id: String in ids:
		var rows: Array = Chapters.SCENES[id]
		_check(rows.size()>=2 and rows.size()<=4,id+" 场长")
		_check(_width(Course.CHAPTERS[id],17)<=244,id+" 章名")
		for row: Array in rows:
			dialogs+=1
			_check(row.size()==2 and row[0] is String and row[1] is String,id+" 对白结构")
			_check(not row[0].strip_edges().is_empty() and _width(row[0],20)<=134.,id+" 署名")
			_check(not row[1].strip_edges().is_empty() and _width(row[1],22)<=635.,id+" 正文宽度")
			_check(not row[1].contains("\n") and not row[1].contains("{hero}"),id+" 双主角共用")
	for lines: Array in [SkyChart.INTRO,SkyChart.ENDING]:
		_check(lines.size()==6,"航图标题及五行")
		for i in lines.size():
			var px := 19 if i>0 else 28
			_check(_width(lines[i],px)<=562.,"航图 "+lines[i])
	_check(str(Chapters.SCENES.prologue).contains("漂流信") and str(SkyChart.INTRO).contains("漂流瓶"),"来信")
	_check(str(Chapters.SCENES.isle).contains("叶子") and str(Chapters.SCENES.beetle).contains("叶子票"),"等车")
	_check(str(Chapters.SCENES.epilogue).contains("风车面包") and str(SkyChart.ENDING).contains("风车面包"),"回镇赴约")
	_check(str(Chapters.SCENES.epilogue).contains("叶子票") and str(Chapters.SCENES.epilogue).contains("风车还转"),"回信与两位乘客")
	_check(str(Book.LINES.letters).contains("风车面包") and not str(SkyChart.INTRO).contains("风车面包"),"短片里才许诺面包")


func _triggers() -> void:
	var t := Journey.new()
	var course := Course.new()
	course._start("prologue")
	var seen := [course.current]
	for zone: String in ["meadow","forest","depot","yard","port","skydock"]:
		t.zone=zone
		course.travel(t,true)
		var id: String = Course.ARRIVAL[zone]
		_check(course.current==id,zone+" 初入")
		seen.append(id)
		for row in Chapters.SCENES[id]: course.step(t)
		course.travel(t,false)
		_check(course.current=="",zone+" 回访不强制播放")
		course.step(t)
		_check(course.current==id,zone+" 复听")
		for row in Chapters.SCENES[id]: course.tick(t,12.)
		_check(course.current=="",zone+" 自动走完")
	# 寄居蟹可晚于巨龟。失败和复战都不能变成首胜。
	for key: String in ["turtle","crab","deer","beetle","mother"]:
		course.reset()
		course.before=course.victories(t)
		course.battle_end(t)
		_check(course.current=="",key+" 未胜")
		course.before=course.victories(t)
		match key:
			"crab": t.boss_won=true
			"turtle": t.vault.boss=true
			"deer": t.marks.isle_boss=true
			"beetle": t.marks.rt_hangar_boss=true
			"mother": t.marks.bay_boss=true
		course.battle_end(t)
		_check(course.current==key,key+" 首胜")
		seen.append(course.current)
		course.reset()
		course.before=course.victories(t)
		course.battle_end(t)
		_check(course.current=="",key+" 复战")
	t.zone="plumetown"
	course.travel(t,true)
	_check(course.current=="" and not t.marks.has("story_bread"),"未放白羽")
	t.marks.sky_altar=true
	t.zone="skytemple"
	course.travel(t,false)
	_check(course.current=="","祭坛后仍在神殿")
	t.zone="plumetown"
	course.travel(t,false)
	_check(course.current=="epilogue" and t.marks.has("story_bread"),"回镇才兑现约定")
	seen.append(course.current)
	course.reset()
	course.travel(t,false)
	_check(course.current=="","尾声只自动播一次")
	course.step(t)
	_check(course.current=="epilogue","重读尾声")
	_check(seen.size()==13 and Chapters.SCENES.has_all(seen),"13 个实际触发")


func _scenes() -> void:
	_check(Book.LINES.keys()==CLIPS and Book.CUES.keys()==CLIPS and Player.IDS.slice(0,3)==CLIPS,"三部原片编号不变")
	_check(Player.LENGTH.slice(0,3)==LENGTHS,"时长")
	for i in CLIPS.size():
		var id: String = CLIPS[i]
		var duration: float = LENGTHS[i]
		var cursor := 0.
		for line: Array in Book.LINES[id]:
			captions+=1
			_check(line.size()==4 and line[0]>=cursor and line[0]<line[1] and line[1]<=duration,id+" 进出点")
			cursor = line[1]
			var len_s: float = line[1]-line[0]
			var width := _width(line[2],21)+_width(line[3],27)+99.
			max_width = maxf(width,max_width)
			_check(width<=1168. and not line[2].is_empty() and not line[3].is_empty(),id+" 字幕安全区")
			_check(len_s>=1.8 and line[3].length()<=len_s*6.,id+" 阅读时长 "+line[3])
		_check(duration-cursor>=.3,id+" 落幅留白")
		cursor = 0.
		var wanted := []
		for cue: Array in Book.CUES[id]:
			events+=1
			_check(cue.size()==2 and cue[0]>cursor and cue[0]<duration and cue[1] in Sound.CUES,id+" 音效")
			cursor = cue[0]
			wanted.append(cue[1])
		for hz in [24.,30.,60.]:
			# 无需加载美术。直接用播放器的时间轴和信号检验暂停、跨帧、结束时的音效次数。
			var page := Player.new()
			page.preview = false
			page.reel = i
			var fired := []
			var end := []
			page.cue.connect(func(key): fired.append(key))
			page.finished.connect(func(): end.append(1))
			page.paused = true
			page._process(1.)
			_check(page.sec==0. and fired.is_empty(),id+" 暂停")
			page.paused = false
			for frame in ceili(hz*duration)+3: page._process(1./hz)
			_check(fired==wanted and end.size()==1,id+" 片长与音效 "+str(hz))
			page.free()


func _optional() -> void:
	for first in [true,false]:
		var t := Journey.new()
		var old := t.coins
		if first: Jobs.inspect(t,"letter")
		_check(Jobs.meet(t,"post")=="mail","可选漂流信入口")
		Jobs.act(t,"mail")
		if not first:
			_check(Jobs.status(t,"mail")=="进行中","不因序章自动交信")
			Jobs.inspect(t,"letter")
			Jobs.meet(t,"post")
		_check(Jobs.status(t,"mail")=="可领取" and Jobs.count(t,"mail")==2,"先接或先拾都可")
		Jobs.act(t,"mail")
		Jobs.meet(t,"post")
		Jobs.act(t,"mail")
		_check(t.coins==old+85 and t.marks.has("paid_mail"),"海铃镇回访不重复发奖")
		t.marks.adopt_start=true
		t.marks["adopt_ember" if first else "adopt_tide"]=true
		_check(not t.adopt_pair(),"不能缺一枚脚印")
		t.marks["adopt_tide" if first else "adopt_ember"]=true
		_check(t.adopt_pair() and not t.adopt_pair(),"两伙伴同时登记一次")
		t.zone="yard"
		Ridge.interact(t,"chief")
		_check(Ridge.interact(t,"chief").text.contains("尾灯"),"首胜前的线索")
		t.marks.rt_hangar_boss=true
		Ridge.interact(t,"chief")
		var paid := t.coins
		_check(Ridge.interact(t,"chief").text.contains("双人票") and paid==t.coins,"站长回访")
	for spot: Dictionary in Residents.sites("town"):
		if spot.kind!="npc": continue
		_check(spot.talk!=spot.after and _width(spot.talk,22)<=717 and _width(spot.after,22)<=717,spot.id+" 居民对白一行")
