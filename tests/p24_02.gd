extends SceneTree
## --roundtrip 在隔离 APPDATA 里逐节点往返 V16。--proof=ninth,bread 在图形驱动下核对两位主角的实际合成。
const Stories := preload("res://core/reunions.gd")
const Score := preload("res://art/story/return_score.gd")
const Journey := preload("res://core/journey.gd")
const Explorer := preload("res://core/explorer.gd")
const Art := preload("res://art/life/sprites.gd")
const Sound := preload("res://audio/soundscape.gd")
const Film := preload("res://ui/story_screen.gd")
const Course := preload("res://ui/story_course.gd")
const Residents := preload("res://world/residents.gd")
const Rivals := preload("res://world/field_rivals.gd")
const Logbook := preload("res://ui/voyage_log.gd")
const Routes := preload("res://world/route.gd")
const Ridge := preload("res://world/ridge_layout.gd")
const Bay := preload("res://world/bay/layout.gd")
const SkyMap := preload("res://world/sky/layout.gd")
const PLOTS := {
	"ninth":["shore","shore","shore"], "ranger":["forest","forest","forest"],
	"seat":["train","train","train"], "bell":["depot","rail","depot"],
	"empty":["yard","works","yard","yard"], "mirror":["port","sanctum","sanctum"],
	"address":["skydock","plumetown","town"], "bread":["plumetown","depot","depot"],
}
const ANSWERS := {"ninth":[1,1], "ranger":[1,1], "bell":[2,2], "empty":[2,2], "mirror":[2,0]}
const FILMS := {"ninth":18,"bread":20}
const STRIDE := 8
var checks := 0
var failures := 0
var visits := 0
var restored := 0
var width := 0.
var longest := 0.
var journey_dir := ""
var points := {}
var samples := {}


func _initialize() -> void:
	for key in ["journey_file","review_file","rare_review_file","audio_file"]:
		root.set_meta(key,"")
	call_deferred("_test")


func _check(ok: bool, text: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	if failures <= 24: push_error("P24_02 "+text)


func _test() -> void:
	var args := OS.get_cmdline_user_args()
	var proof := ""
	for arg in args:
		if arg.begins_with("--proof="): proof=arg.trim_prefix("--proof=")
	if "--roundtrip" in args or "--field" in args or "--preview-seat" in args or proof!="":
		var parent := OS.get_environment("APPDATA").replace("\\","/")
		if not parent.is_absolute_path() or not "/.tools/" in parent:
			push_error("读写测试需要项目 .tools 下的隔离 APPDATA")
			quit(1)
			return
		journey_dir=parent.path_join("p24-02")
		_check(DirAccess.make_dir_recursive_absolute(journey_dir)==OK,"隔离目录")
	if "--preview-seat" in args:
		await _preview_seat()
		print("P24_02_PREVIEW checks=",checks," errors=",failures)
		quit(0 if failures==0 else 1)
		return
	var page := Film.new()
	root.add_child(page)
	page.set_process(false)
	page.hide()
	_score(page)
	_locks()
	for hero in ["a1","c2"]:
		_story(hero,page.heavy,"--roundtrip" in args)
	page.free()
	_check(samples.size()==2 and samples.a1!=samples.c2,"两条自由选择分别改变回访")
	_paths()
	if proof!="": await _proof(proof.split(","))
	if "--field" in args: await _field()
	print("P24_02 checks=",checks," errors=",failures," stories=",Stories.IDS.size()," maps=",points.size(),
		" walks=",visits," restored=",restored," max_words=",width," max_subtitle=",longest," proof=",proof)
	quit(0 if failures==0 else 1)


func _unlock(t, id: String) -> void:
	match id:
		"ninth": t.boss_won=true
		"ranger": t.trainer_won=true
		"seat": t.vault={"bell_a":true,"bell_b":true,"hidden":false,"elite":true,"boss":true}
		"bell": t.marks.isle_boss=true
		"empty": t.marks.rt_hangar_boss=true
		"mirror": t.marks.bay_boss=true
		"address": t.marks.bay_portal=true
		"bread": t.marks.sky_altar=true


func _locks() -> void:
	_check(PLOTS.keys()==Stories.IDS and Stories.IDS.size()==8,"八条支线")
	var fresh := Journey.new()
	_check(Stories.info(fresh,"unknown").is_empty(),"未知支线")
	for film in Logbook.movies(fresh):
		if film.id in FILMS: _check(not film.open,"支线未结尾，短片未解锁")
	_no_change(fresh,"unknown",0)
	for id: String in Stories.IDS:
		var view := Stories.info(fresh,id)
		_check(not view.open and not view.done and view.step==0 and view.lock!="" and view.options.is_empty(),id+" 未开放")
		_check(view.zone==PLOTS[id][0] and view.at!=Vector2.ZERO and view.total==PLOTS[id].size(),id+" 锁定保留地图和点")
		fresh.zone=view.zone
		_no_change(fresh,id,0)
		var one := Journey.new()
		_unlock(one,id)
		for other: String in Stories.IDS:
			_check(Stories.info(one,other).open==(id==other),id+" 仅由本区条件开放 "+other)
	_check(fresh.marks.is_empty(),"预览不写标记")
	var t := Journey.new()
	_unlock(t,"bread")
	t.zone="plumetown"
	var course := Course.new()
	course.travel(t,false)
	_check(course.take_film()=="epilogue" and t.marks.story_bread and Stories.info(t,"bread").step==0,"原片先于回执")
	t.zone="depot"
	course.travel(t,false)
	t.zone="plumetown"
	course.travel(t,false)
	_check(course.take_film()=="","重返风羽镇不重复寄件")


func _no_change(t, id: String, pick: int) -> void:
	var prior: Array = [t.marks.duplicate(),t.coins,t.gear_bag.duplicate()]
	var fail := Stories.act(t,id,pick)
	_check(not fail.ok and fail.text!="" and fail.film=="",id+" 拒绝 "+str(pick))
	_check(prior==[t.marks,t.coins,t.gear_bag],id+" 拒绝时无进度、无奖励")


func _reload(t, id: String, step: int):
	var file := journey_dir.path_join("%s-%s-%d.json"%[t.hero,id,step])
	t.file_path=file
	_check(t.save(),id+" 写入独立测试档")
	var copy := Journey.new()
	copy.restore(file)
	_check(copy.loaded and copy.error.is_empty() and copy.hero==t.hero and copy.zone==t.zone,id+" V16 恢复")
	_check(copy.coins==t.coins and copy.gear_bag==t.gear_bag and copy.marks==t.marks,id+" 完整保留选择与奖励")
	_check(Stories.info(copy,id)==Stories.info(t,id),id+" 恢复到同一站")
	restored+=1
	return copy


func _story(hero: String, font: Font, persist: bool) -> void:
	var t := Journey.new()
	t.hero=hero
	t.marks={"adopt_start":true,"isle_letter":true,"story_bread":true}
	var party: Array = t.party.duplicate(true)
	var bag: Dictionary = t.bag.duplicate()
	for id: String in Stories.IDS: _unlock(t,id)
	var old: Dictionary = t.marks.duplicate()
	var routes: Array = Stories.IDS.duplicate()
	if hero=="c2": routes.reverse()
	var counters := {}
	samples[hero]={}
	for id: String in routes:
		var plot: Dictionary = Stories.STORIES[id]
		for step in PLOTS[id].size():
			var row := Stories.info(t,id)
			var note := "%s %s %d"%[hero,id,step]
			var pin := Logbook.story(t,id)
			_check(pin.at==row.at and pin.zone==row.zone and pin.state=="%d / %d"%[step,row.total],note+" 旅行簿")
			_check(row.id==id and row.title!="" and row.lock=="" and row.open and not row.done,note+" 状态")
			_check(row.zone==PLOTS[id][step] and row.step==step and row.total==PLOTS[id].size(),note+" 次序")
			_check(row.hint!="" and row.speaker!="" and row.reward!="" and Art.person(row.art)!=null,note+" 人物和提示")
			_check(row.lines.is_typed() and row.options.is_typed() and row.lines.get_typed_builtin()==TYPE_STRING and
				row.options.get_typed_builtin()==TYPE_STRING and row.options.size()<=3 and row.lines.size() in [2,3],note+" 台词选项格式")
			for s: String in row.lines+row.options:
				var w := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
				width=maxf(width,w)
				_check(s!="" and w<680.,note+" 文字长度 "+s)
			if hero=="a1":
				if not points.has(row.zone): points[row.zone]=[]
				points[row.zone].append(row)
			t.zone="meadow"
			_no_change(t,id,0)
			t.zone=row.zone
			t.feet=row.at
			_no_change(t,id,-1)
			_no_change(t,id,maxi(1,row.options.size()))
			var pick := 0
			if ANSWERS.has(id) and ANSWERS[id][0]==step:
				pick=ANSWERS[id][1]
				_check(row.options.size()>1 and row.options.size()>pick,note+" 解谜")
				for wrong in row.options.size():
					if wrong!=pick: _no_change(t,id,wrong)
			elif id in ["seat","address"] and step==0:
				_check(row.options.size()==2,note+" 自由选择")
				pick=int(hero=="c2")
			else:
				_check(row.options.is_empty(),note+" 直接互动")
			var final: bool = step+1==row.total
			var before: int = t.coins
			var gear: Dictionary = t.gear_bag.duplicate()
			if final:
				t.coins=Journey.MAX_COUNT
				_no_change(t,id,pick)
				t.coins=before
				t.gear_bag[plot.gear]=Journey.MAX_COUNT
				_no_change(t,id,pick)
				t.gear_bag=gear.duplicate()
			var reply := Stories.act(t,id,pick)
			_check(reply.ok and reply.text!="",note+" 提交")
			_check(reply.film==(id if final and FILMS.has(id) else ""),note+" 片名")
			if reply.film!="": counters[reply.film]=counters.get(reply.film,0)+1
			if final: gear[plot.gear]=gear.get(plot.gear,0)+1
			_check(t.coins==before+(plot.coins if final else 0) and t.gear_bag==gear,note+" 一次性发奖")
			_check(t.marks.has("rec_done_"+id)==final and Stories.info(t,id).step==step+1,note+" 逐步推进")
			if persist: t=_reload(t,id,step)
		var after := Stories.info(t,id)
		_check(after.done and after.open and after.step==after.total and after.options.is_empty() and
			after.zone==t.zone and after.at==t.feet and after.lines.size()==1,id+" 留在末点回访")
		if id in ["seat","address"]: samples[hero][id]=after.lines[0]
		_no_change(t,id,0)
	_check(counters=={"ninth":1,"bread":1},hero+" 两片各一次")
	for film in Logbook.movies(t):
		if film.id in FILMS: _check(film.open and not film.done,hero+" 完成支线解锁短片，观看标志留给放映器")
	for key: String in t.marks:
		_check((old.has(key) or key.begins_with("rec_")) and t.marks[key] is bool and t.marks[key],hero+" 标志 "+key)
	_check(t.marks.has_all(old.keys()) and t.bag==bag and t.party==party,hero+" 原进度、背包和队伍不变")
	if hero=="c2":
		for id in ["seat","address"]: _check(samples.a1[id]!=samples.c2[id],id+" 回访呼应选择")


func _score(page) -> void:
	_check(Score.LINES.keys()==FILMS.keys() and Score.CUES.keys()==FILMS.keys(),"两部结尾")
	for id: String in FILMS:
		var n := Film.IDS.find(id)
		var total: int = FILMS[id]
		_check(n>=0 and Film.LENGTH[n]==total and Film.TITLES[n]==Stories.STORIES[id].title and page._book(n)==Score,id+" 播放器")
		var end := 0.
		for line: Array in Score.LINES[id]:
			var span: float = line[1]-line[0]
			_check(line.size()==4 and line[0]>=end and span>=1.75 and line[1]<total,id+" 字幕次序")
			end=line[1]
			_check(line[3].length()<=6*span,id+" 阅读时间 "+line[3])
			var w: float = page.heavy.get_string_size(line[2],HORIZONTAL_ALIGNMENT_LEFT,-1,21).x + 99
			w+=page.heavy.get_string_size(line[3],HORIZONTAL_ALIGNMENT_LEFT,-1,27).x
			_check(w<=1168.,id+" 字幕宽度")
			longest=maxf(longest,w)
		_check(total-end>=.5,id+" 片尾留白")
		end=0.
		var cues := []
		for hit: Array in Score.CUES[id]:
			_check(hit[0]>end and hit[0]<total and hit[1] in Sound.CUES,id+" 音效")
			end=hit[0]
			cues.append(hit[1])
		for fps in [24,30,60]:
			var screen := Film.new()
			screen.reel=n
			screen.preview=false
			var heard := []
			var finished := []
			screen.cue.connect(func(key): heard.append(key))
			screen.finished.connect(func(): finished.append(true))
			screen.paused=true
			screen._process(1.)
			_check(screen.sec==0. and heard.is_empty(),id+" 暂停")
			screen.paused=false
			for frame in total*fps+2: screen._process(1./fps)
			_check(heard==cues and finished.size()==1 and screen.completed,id+" 播放 "+str(fps))
			screen.free()


func _proof(ids: PackedStringArray) -> void:
	if DisplayServer.get_name()=="headless":
		_check(false,"实机核稿需要图形驱动")
		return
	for id: String in ids:
		_check(id in FILMS and ResourceLoader.exists("res://art/story/"+id+".gd"),id+" 绘制脚本")
		if not id in FILMS or not ResourceLoader.exists("res://art/story/"+id+".gd"): continue
		var sheet := Image.create(1024,288*Score.LINES[id].size(),false,Image.FORMAT_RGB8)
		for hero in ["a1","c2"]:
			var screen := Film.new()
			root.add_child(screen)
			screen.setup(hero,id)
			screen.set_process(false)
			for i in Score.LINES[id].size():
				var row: Array = Score.LINES[id][i]
				screen.sec=(row[0]+row[1])*.5
				screen.queue_redraw()
				await RenderingServer.frame_post_draw
				var image := root.get_texture().get_image()
				_check(image.get_size()==Vector2i(1280,720),id+" 分辨率")
				_check(image.get_pixel(540,240)!=image.get_pixel(120,450),id+" 有画面")
				image.convert(Image.FORMAT_RGB8)
				image.resize(512,288,Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(image,Rect2i(0,0,512,288),Vector2i(0 if hero=="a1" else 512,i*288))
			screen.free()
		_check(sheet.save_png(journey_dir.path_join(id+".png"))==OK,id+" 保存核稿图")


func _old_points(z: String, map) -> Array:
	var anchors := []
	for p in Residents.sites(z): anchors.append(p.pos)
	for v in Logbook.local_checks(Journey.new(),z):
		if v[2]!=Vector2.ZERO: anchors.append(v[2])
	if z in Rivals.POINTS: anchors.append(Rivals.point(z))
	if z=="forest": anchors.append_array([Routes.TRAINER,Routes.GARDEN])
	if z in Ridge.SIGHTINGS: anchors.append(Ridge.SIGHTINGS[z])
	if z=="depot": anchors.append_array([Vector2(574,423),Vector2(632,423)])
	if z in Bay.NAMES:
		for gate in Bay.gates(z): anchors.append(gate.pos)
	else:
		for gate in Routes.gates(z): anchors.append(gate.pos)
	if z in Explorer.ISLE_AREAS or z in Bay.NAMES or z in SkyMap.NAMES or z=="rail":
		anchors.append_array(map.sites.values())
	return anchors


func _grid(world) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region=Rect2i(Vector2i.ZERO,Explorer.MAP_SIZE/STRIDE)
	grid.cell_size=Vector2(STRIDE,STRIDE)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			if not world._can_stand(Vector2(x,y)*STRIDE): grid.set_point_solid(Vector2i(x,y))
	return grid


func _walk(world, path: PackedVector2Array) -> bool:
	for dest in path:
		var delta: Vector2 = dest-world.player.position
		if delta.length()<.01: continue
		var speed := Explorer.MOVE_SPEED
		if world.current_zone in SkyMap.NAMES: speed*=world.town.wind_speed(world.player.position,delta.normalized())
		world._advance(delta,delta.length()/speed)
		# 贴墙滑移时容许路过格点偏离一帧，下一步从真实落点继续，终点仍须精确到 0.1 像素。
		if world.player.position.distance_to(dest)>Explorer.MOVE_SPEED/60. or not world._can_stand(world.player.position):
			print("  interrupted ",world.player.position," -> ",dest)
			return false
	return true


func _paths() -> void:
	var world := Explorer.new()
	root.add_child(world)
	var flags := {"isle_power":true,"rt_hangar_boss":true,"bay_boss":true,"sky_altar":true}
	var cache := {}
	for hero in ["a1","c2"]:
		world.start(hero)
		world.set_physics_process(false)
		for zone: String in points:
			world.visit_zone(zone,Vector2(-100,-100),{},true,{},flags)
			var start: Vector2 = world.player.position
			var anchors := _old_points(zone,world.town)
			if not cache.has(zone): cache[zone]=_grid(world)
			var grid: AStarGrid2D = cache[zone]
			for row: Dictionary in points[zone]:
				var note := "%s %s %d %s"%[hero,row.id,row.step,zone]
				var near := 2000.
				for old: Vector2 in anchors: near=minf(near,old.distance_to(row.at))
				for other: Dictionary in points[zone]:
					if row!=other: near=minf(near,row.at.distance_to(other.at))
				_check(near>=90.,note+" 与其他点的距离 "+str(near))
				world.visit_zone(zone,start,{},true,{},flags)
				_check(world._can_stand(row.at),note+" 脚底可站 "+str(row.at))
				if zone in SkyMap.NAMES: _check(not world.town.gliding(row.at),note+" 风道外")
				if zone in Bay.NAMES:
					for phase in 3:
						_check(world.town.set_tide(phase,row.at)==row.at and world._can_stand(row.at),note+" 全潮位")
				var path := grid.get_point_path(Vector2i((start/STRIDE).round()),Vector2i((row.at/STRIDE).round()))
				_check(not path.is_empty(),note+" 从落脚点连通")
				path.append(row.at)
				var ok := _walk(world,path) and world.player.position.distance_to(row.at)<.1
				_check(ok,note+" 实走到点")
				if ok: visits+=1
				if hero=="a1": print("PATH ",note," ",row.at," clearance=",snappedf(near,.1)," points=",path.size())
	_check(visits==50,"两位主角各走通 25 处")
	world.free()


func _key(ui, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode=key
	event.pressed=true
	ui._input(event)


func _click(ui, location: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.position=location
	ui._input(event)


func _photo(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	_check(pic.get_size()==Vector2i(1280,720) and pic.save_png(journey_dir.path_join(name+".png"))==OK,name+" 实机截图")


func _preview_seat() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	ui.sound.audible=false
	ui.sound.stop_all()
	ui._embark()
	ui.explorer.set_physics_process(false)
	ui.show_help=false
	ui.homecoming.sandbox(ui)
	var panel = ui.homecoming.panel
	_key(ui,KEY_HOME)
	for step in Stories.IDS.find("seat"): _key(ui,KEY_DOWN)
	_check(panel.card.id=="seat" and panel.card.open and panel.primary[0]=="jump","临时旅行开放列车支线")
	await _photo("seat-before")
	_key(ui,KEY_ENTER)
	await _photo("seat-after")
	print("PREVIEW seat entered=",ui.journey.zone," panel=",ui.homecoming.panel!=null)
	_check(ui.journey.zone=="train" and ui.homecoming.near(ui).get("id","")=="seat","临时旅行直达提篮奶奶")
	_check(ui.homecoming.panel!=null and ui.homecoming.panel!=panel,"临时旅行打开列车对话")
	current_scene.queue_free()
	await process_frame


func _field() -> void:
	# 在各分工落地后才跑完整场景。测试档与真实进度完全隔离。
	if DisplayServer.get_name()=="headless":
		_check(false,"地图截图需要图形驱动")
		return
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	ui.sound.audible=false
	ui.sound.stop_all()
	ui.choice=1
	ui._embark()
	ui.show_help=false
	ui.explorer.set_physics_process(false)
	ui._set_view(false)
	var t = ui.journey
	for id: String in Stories.IDS: _unlock(t,id)
	for z in t.ZONES: t.marks[("rt_visit_" if z in t.RIDGE_ZONES else "visit_")+z]=true
	for key in ["isle_pass","isle_power","rt_works_power","bay_door","sky_intro","story_bread"]: t.marks[key]=true
	var talk := ResourceLoader.exists("res://ui/reunion_talk.gd")
	var book := ResourceLoader.exists("res://ui/travel_book.gd")
	var same := 0
	var count := 0
	var answers := 0
	var projections := 0
	for id: String in Stories.IDS:
		for i in PLOTS[id].size():
			var row := Logbook.story(t,id)
			var tag := "%s-%d"%[id,i]
			ui._go(row.zone,Vector2(-100,-100))
			ui.course.reset()
			ui.message_time=0.
			var point: Dictionary = ui.homecoming.locate(row)
			ui.homecoming.track(ui,point)
			if point.at==row.at: same+=1
			else: print("ADJUST ",tag," ",row.at," => ",point.at)
			_check(ui.explorer._can_stand(point.at),tag+" 最终位置")
			for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
				var place: Vector2 = point.at+direction*44
				if not ui.explorer._can_stand(place): continue
				ui.explorer.player.position=place
				ui.explorer._face(-direction)
				ui.explorer._follow_player()
				ui.explorer.camera.force_update_scroll()
				ui.explorer.set_companion(t.party[0],t.following,true)
				break
			_check(ui._context()=="return16" and ui.homecoming.near(ui).get("id","")==id,tag+" 锁定交互")
			ui.queue_redraw()
			await _photo("map-"+tag)
			var pick: int = ANSWERS[id][1] if ANSWERS.has(id) and ANSWERS[id][0]==i else 0
			if id in ["seat","address"] and i==0: pick=1
			if talk:
				_key(ui,KEY_ENTER)
				_check(ui.homecoming.panel!=null,tag+" 原生对话")
				if ANSWERS.has(id) and ANSWERS[id][0]==i:
					_key(ui,KEY_1+(pick+1)%row.options.size())
					_check(ui.homecoming.panel!=null and ui.homecoming.panel.note!="" and Stories.info(t,id).step==i,tag+" 答错重试")
				await _photo("talk-"+tag)
				_key(ui,KEY_ESCAPE)
				_check(ui.homecoming.panel==null and Stories.info(t,id).step==i,tag+" 中途退出不提交")
			var clip: bool = id in FILMS and i+1==row.total
			if talk and (not clip or ResourceLoader.exists("res://art/story/"+id+".gd")):
				_key(ui,KEY_ENTER)
				if count%2==0:
					_click(ui,ui.homecoming.panel._box(pick).get_center())
				else:
					_key(ui,KEY_1+pick)
				_check(ui.homecoming.panel==null and Stories.info(t,id).step==i+1,tag+" 键鼠提交")
				answers+=1
				if clip:
					_check(ui.film!=null and Film.IDS[ui.film.reel]==id,tag+" 播放结尾")
					_key(ui,KEY_ESCAPE)
					_check(not t.marks.has("view16_"+id) and t.marks.has("rec_done_"+id),tag+" 跳过短片不重复发奖")
					projections+=1
				if i+1==row.total:
					var before: int = t.coins
					_key(ui,KEY_ENTER)
					_check(ui.homecoming.panel.node.done,tag+" 新回访台词")
					_key(ui,KEY_ENTER)
					_check(ui.homecoming.panel==null and ui.film==null and before==t.coins,tag+" 告别")
			else:
				_check(Stories.act(t,id,pick).ok,tag+" 脚本提交")
			count+=1
			await process_frame
	if book:
		ui.homecoming.bind(ui)
		ui.homecoming.open(ui,2)
		await _photo("return-book")
		_key(ui,KEY_PAGEDOWN)
		_check(ui.homecoming.panel.card.id=="bread" and ui.homecoming.panel.card.done,"第二页可回访")
		await _photo("return-book-2")
		_key(ui,KEY_ESCAPE)
	_check(t.file_path.is_empty(),"主场景不读写正常槽")
	print("FIELD nodes=",count," unchanged=",same," talk=",talk," book=",book," via_ui=",answers," films=",projections)
	current_scene.queue_free()
	await process_frame
