extends SceneTree
## 默认跑节拍与地图回归。另在隔离图形运行时传 -- --shots，读回透明像素并保存实机核稿图。
## 并行制作中可用 --shots --proof=mother,skydock 等单验已到位的片段，每句字幕各取一帧。
const Score := preload("res://art/story/score.gd")
const Approved := preload("res://art/story/script.gd")
const Meetings := preload("res://art/story/meetings.gd")
const Road := preload("res://ui/road_scene.gd")
const Course := preload("res://ui/story_course.gd")
const Film := preload("res://ui/story_screen.gd")
const Book := preload("res://core/chapters.gd")
const Sound := preload("res://audio/soundscape.gd")
const Journey := preload("res://core/journey.gd")
const Explorer := preload("res://core/explorer.gd")
const Way := preload("res://world/route.gd")
const Ridge := preload("res://world/ridge_layout.gd")
const Bay := preload("res://world/bay/layout.gd")
const LENGTHS := {"prologue":20,"crab":17,"turtle":18,"isle":18,"deer":17,
	"beetle":21,"mother":19,"skydock":19,"epilogue":20}
const ENTRIES := {"meadow":Way.MEADOW_WEST,"forest":Way.FOREST_WEST,"yard":Ridge.SPAWN.yard,"port":Bay.SPAWN.port}
const FRAMES := {"meadow":[.55,1.23,2.87,4.54,5.23],"forest":[.72,1.19,1.75,2.35,4.5],
	"yard":[.6,1.48,2.61,3.32,4.61],"port":[.46,1.19,2.5,3.73,4.99]}
var failures := 0
var checks := 0
var captions := 0
var cues := 0
var longest := 0.0
var snaps := 0
var shots := false
var folder := ""
var board := CanvasLayer.new()
var speech := Dialogue.new()


class Dialogue extends "res://ui/station_skin.gd":
	var script_book := Course.new()
	func _draw() -> void:
		script_book.draw(self)


class Stage extends Node2D:
	var artist := Meetings.new()
	var sec := 0.
	var zone := ""
	var feet := Vector2.ZERO
	var lead := "a1"
	var dot := false
	var draws := 0
	func _draw() -> void:
		artist.draw(self,zone,feet,sec,lead)
		if dot: draw_rect(Rect2(feet+Vector2(0,21),Vector2(3,3)),Color.MAGENTA)
		draws+=1


func _initialize() -> void:
	for id in ["journey_file","review_file","rare_review_file","audio_file"]: root.set_meta(id,"")
	call_deferred("_test")


func _check(ok: bool, note: String) -> void:
	checks+=1
	if ok: return
	failures+=1
	if failures<=24: push_error("P23_02 "+note)


func _test() -> void:
	shots="--shots" in OS.get_cmdline_user_args()
	if shots:
		var home := OS.get_environment("APPDATA")
		if home.is_empty() or DisplayServer.get_name()=="headless":
			push_error("核稿需要图形驱动和隔离 APPDATA")
			quit(1)
			return
		folder=home.path_join("frames")
		_check(DirAccess.make_dir_recursive_absolute(folder)==OK,"建立截图目录")
	root.add_child(board)
	board.add_child(speech)
	_score()
	_chapters()
	var proof := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--proof="): proof=arg.trim_prefix("--proof=")
	if proof!="":
		_check(shots,"核稿须同时启用 --shots")
		if shots: await _proof(proof.split(","))
	else:
		await _motion()
		await _visits()
	board.free()
	print("P23_02 checks=",checks," errors=",failures," clips=",LENGTHS.size()," captions=",captions,
		" cues=",cues," max_width=",longest," maps=",ENTRIES.size() if proof=="" else 0," heroes=2 shots=",snaps)
	quit(1 if failures else 0)


func _score() -> void:
	_check(Score.LINES.keys()==LENGTHS.keys() and Score.CUES.keys()==LENGTHS.keys(),"只新增九段")
	var page := Film.new()
	var seconds := 0
	for id: String in Approved.LINES:
		_check(id not in Score.LINES and page._book(Film.IDS.find(id))==Approved,"保留原片 "+id)
	for id: String in LENGTHS:
		var n := Film.IDS.find(id)
		var total: int = LENGTHS[id]
		seconds+=total
		_check(n>=3 and Film.LENGTH[n]==total and page._book(n)==Score,id+" 时长与脚本")
		var prev := 0.
		for words: Array in Score.LINES[id]:
			captions+=1
			_check(words.size()==4 and words[0]>=prev and words[1]<=total and words[0]<words[1],id+" 字幕区间")
			prev=words[1]
			var span: float = words[1]-words[0]
			_check(span>=1.75 and words[3].length()<=span*6.,id+" 阅读时间 "+words[3])
			var extent := 99.0
			for i in [2,3]:
				_check(words[i] is String and not words[i].is_empty() and not words[i].contains("\n"),id+" 单行")
				extent+=speech.heavy.get_string_size(words[i],HORIZONTAL_ALIGNMENT_LEFT,-1,21 if i==2 else 27).x
			longest=maxf(longest,extent)
			_check(extent<=1168.,id+" 宽度 "+str(extent))
		_check(total-prev>=.35,id+" 片尾留白")
		prev=0.
		var expected := []
		for sound: Array in Score.CUES[id]:
			cues+=1
			_check(sound.size()==2 and sound[0]>prev and sound[0]<total and sound[1] in Sound.CUES,id+" 声音")
			expected.append(sound[1])
			prev=sound[0]
		for fps in [24,30,60]:
			var screen := Film.new()
			screen.preview=false
			screen.reel=n
			var heard := []
			var ended := []
			screen.cue.connect(func(key): heard.append(key))
			screen.finished.connect(func(): ended.append(true))
			screen.paused=true
			screen._process(1.)
			_check(screen.sec==0. and heard.is_empty(),id+" 暂停")
			screen.paused=false
			for frame in total*fps+3: screen._process(1./fps)
			_check(heard==expected and ended.size()==1,id+" 播放 "+str(fps))
			screen.free()
	_check(seconds==169,"九段时长合计")
	page.free()


func _chapters() -> void:
	var course := Course.new()
	_check(Meetings.IDS==Road.MEETINGS and Road.MEETINGS==ENTRIES.keys() and Meetings.DURATION==Road.DURATION,"地图接口")
	for key: String in Book.SCENES:
		course._start(key)
		_check(course.current==key,key+" 可播放")
		if key in LENGTHS:
			_check(course.take_film()==key and course.current=="",key+" 交给全屏演出")
		else:
			_check(course.take_film()=="" and course.current==key,key+" 保留地图对白")
		course._start(key,false)
		_check(course.pending=="",key+" 重读不重播")
	for id in ["mill","letter","wind","bell","silk","leaf","grub","chest","herb","burrow","bottle"]:
		var tex := Meetings._tile(id)
		_check(tex!=null and maxi(tex.get_width(),tex.get_height())==96,id+" 纹理")


func _motion() -> void:
	var view := SubViewport.new()
	view.transparent_bg=true
	view.size=Vector2i(256,160)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var stage := Stage.new()
	stage.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	view.add_child(stage)
	var center := Vector2(128,96)
	for id: String in ENTRIES:
		var all := Rect2i()
		for x in [130.,1460.]:
			stage.feet=Vector2(x,445)
			stage.lead="c2" if x>1000 else "a1"
			stage.position=center-stage.feet
			stage.zone=id
			var ref := PackedByteArray()
			var prior := PackedByteArray()
			for i in range(182):
				stage.sec=i/30.0 if i<=180 else 2.5
				var count := stage.draws
				stage.queue_redraw()
				await process_frame
				if shots: await RenderingServer.frame_post_draw
				_check(stage.draws>count,id+" 绘制 "+str(i))
				if not shots: continue
				var frame := view.get_texture().get_image()
				var rect := frame.get_used_rect()
				if i in [0,180]:
					_check(not rect.has_area(),id+" 起止透明")
					continue
				rect.position-=Vector2i(center)
				_check(rect.has_area(),id+" 中途有画面")
				_check(Rect2i(-105,-78,211,114).encloses(rect),id+" 范围 "+str(rect)+" @"+str(i))
				_check(not rect.intersects(Rect2i(-21,-46,43,49)),id+" 主角留空 "+str(rect))
				all=all.merge(rect) if all.has_area() else rect
				if i==75: ref=frame.get_data()
				if i==181: _check(frame.get_data()==ref,id+" 倒放应逐像素一致")
				if i%15==0 and i<180:
					_check(frame.get_data()!=prior,id+" 动作持续更新")
					prior=frame.get_data()
			_check(stage.artist._root.x==Vector2.RIGHT,id+" 两侧不镜像票面")
			if shots:
				stage.dot=true
				stage.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				var img := view.get_texture().get_image()
				_check(img.get_pixel(129,118).is_equal_approx(Color.MAGENTA),id+" 绘制矩阵复原")
				stage.dot=false
		if shots: print("ALPHA ",id," ",all)
	view.free()


func _visits() -> void:
	var t := Journey.new()
	var world := Explorer.new()
	root.add_child(world)
	world.set_physics_process(false)
	for lead in ["a1","c2"]:
		world.start(lead)
		for id: String in ENTRIES:
			var start: Vector2=ENTRIES[id]
			t.zone=id
			var original := t.marks.duplicate(true)
			world.visit_zone(id,start,{},false,{},t.marks)
			world.set_companion(t.party[0],true,true)
			_check(world.player.position==start and world._can_stand(start),id+" 出生")
			var road := Road.new()
			world.town.add_child(road)
			road.begin(id,start,lead)
			var sounds := []
			road.cue.connect(func(key): sounds.append(key))
			_check(road.artist is Meetings and road.at==start and road.hero==lead,id+" 挂载")
			var script_book := speech.script_book
			script_book.travel(t,true)
			_check(script_book.current==Course.ARRIVAL[id] and script_book.pending=="",id+" 首访")
			speech.queue_redraw()
			await process_frame
			var strip: Image
			if shots: strip=Image.create(5*304,256,false,Image.FORMAT_RGB8)
			for i in FRAMES[id].size():
				road.tick(FRAMES[id][i]-road.sec,world.player.position)
				await process_frame
				if shots:
					await RenderingServer.frame_post_draw
					var frame := root.get_texture().get_image()
					_check(frame.get_size()==Vector2i(1280,720),id+" 画幅")
					frame.convert(Image.FORMAT_RGB8)
					var pos := world.get_canvas_transform()*start
					var cut := Rect2i(Vector2i(pos)-Vector2i(92,178),Vector2i(304,256))
					strip.blit_rect(frame,cut,Vector2i(i*304,0))
					if i==2: _save(frame,id+"_"+lead+"_map")
			if shots: _save(strip,id+"_"+lead)
			_check(world._active and t.marks==original and world.player.position==start,id+" 不干预脚底及存档")
			world._advance(Vector2.RIGHT,.12)
			_check(world.player.position.x>start.x and road.at==start,id+" 演出中可走开")
			road.tick(6.01-road.sec,world.player.position)
			var expected := []
			for s in Road.CUES[id]:
				_check(s[1] in Sound.CUES and s[0]<6.0,id+" 地图音效")
				expected.append(s[1])
			_check(sounds==expected,id+" 附近只触发一次")
			_check(road.is_queued_for_deletion() and not road.visible,id+" 到时退出")
			var distant := Road.new()
			world.town.add_child(distant)
			distant.begin(id,start,lead)
			distant.cue.connect(func(key): sounds.append(key))
			distant.tick(6.01,start+Vector2(175,0))
			_check(sounds==expected,id+" 离开现场不再补发音效")
			for line in Book.SCENES[Course.ARRIVAL[id]]: script_book.step(t)
			script_book.travel(t,false)
			_check(script_book.current=="",id+" 回访不自动重播")
			await process_frame
	world.free()


func _save(image: Image,file: String) -> void:
	_check(image.save_png(folder.path_join(file+".png"))==OK,file+" 截图")
	snaps+=1


func _proof(ids: PackedStringArray) -> void:
	speech.hide()
	for id in ids:
		if not LENGTHS.has(id) or not ResourceLoader.exists("res://art/story/"+id+".gd"):
			_check(false,"缺少片段 "+id)
			continue
		var lines: Array=Score.LINES[id]
		var sheet := Image.create(1024,288*lines.size(),false,Image.FORMAT_RGB8)
		for lead in 2:
			var page := Film.new()
			root.add_child(page)
			page.set_process(false)
			page.setup("a1" if lead==0 else "c2",id)
			if page.directors.get(page.reel)==null:
				_check(false,"核稿前请检查对应脚本和资源导入缓存 "+id)
				page.free()
				continue
			for i in lines.size():
				page.sec=(lines[i][0]+lines[i][1])*.5
				page.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				var frame := root.get_texture().get_image()
				_check(frame.get_size()==Vector2i(1280,720),id+" 字幕核稿尺寸")
				var distinct := false
				for x in range(64,1280,128):
					if frame.get_pixel(x,320)!=frame.get_pixel(x,480): distinct=true
				_check(distinct,id+" 核稿主体画面存在")
				frame.convert(Image.FORMAT_RGB8)
				frame.resize(512,288,Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(frame,Rect2i(0,0,512,288),Vector2i(512*lead,288*i))
			page.free()
		_save(sheet,id)
