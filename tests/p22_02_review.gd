extends SceneTree
## 默认无头复画关键时刻。图形模式用 -- --shots all，在隔离 APPDATA 中保存核稿图。
## 可将 all 换成 panels、adopt、eclipse、letters，仅核对相应段落。
const Film := preload("res://ui/story_screen.gd")
const Journey := preload("res://core/journey.gd")
const Journal := preload("res://ui/town_journal.gd")
const Jobs := preload("res://core/commissions.gd")
const Residents := preload("res://world/residents.gd")
const BayChart := preload("res://ui/bay_chart.gd")
const BayTrip := preload("res://ui/bay_trip.gd")
const SkyChart := preload("res://ui/sky_chart.gd")
const SkyTrip := preload("res://ui/sky_trip.gd")
const CUTS := {
	"adopt":[2.,5.2,7.6,8.2,10.,11.6,13.3,15.6,17.7],
	"eclipse":[2.4,4.3,5.9,8.6,10.,11.2,12.9,15.3,17.8],
	"letters":[1.6,3.2,5.4,7.4,9.5,11.6,13.9,17.6,20.5],
}
var shots := false
var errors := 0
var drawn := 0
var out := ""


func _initialize() -> void:
	for key in ["journey_file","review_file","rare_review_file","audio_file"]: root.set_meta(key,"")
	call_deferred("_run")


func _assert(ok: bool,label: String) -> void:
	if ok: return
	errors+=1
	push_error("P22_02_REVIEW "+label)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	shots = "--shots" in args
	var single := args[-1] if args.size()>0 and args[-1] in ["panels","adopt","eclipse","letters"] else "all"
	out = OS.get_environment("APPDATA")
	if shots and (DisplayServer.get_name()=="headless" or out.is_empty()):
		push_error("--shots 需可渲染的隔离环境")
		quit(1)
		return
	if single in ["all","panels"]: await _panels()
	for id: String in CUTS:
		if single not in ["all",id]: continue
		for hero in ["a1","c2"]: await _clip(id,hero)
		if shots:
			var a1 := Image.load_from_file(out.path_join(id+"_a1_00.png"))
			var c2 := Image.load_from_file(out.path_join(id+"_c2_00.png"))
			_assert(a1.get_data()!=c2.get_data(),id+" 首镜随当前主角变化")
	await process_frame
	print("P22_02_REVIEW draws=",drawn," errors=",errors," selection=",single," screenshots=",shots)
	quit(1 if errors else 0)


func _frame(c: Control, title: String) -> Image:
	c.queue_redraw()
	await process_frame
	drawn+=1
	if not shots: return null
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_assert(frame.get_size()==Vector2i(1280,720),title+" 画幅")
	_assert(frame.save_png(out.path_join(title+".png"))==OK,title+" 截图")
	return frame


func _clip(id: String,hero: String) -> void:
	var page := Film.new()
	root.add_child(page)
	page.set_process(false)
	page.setup(hero,id)
	var sheet: Image
	if shots: sheet=Image.create(1440,810,false,Image.FORMAT_RGB8)
	for i in CUTS[id].size():
		page.sec=CUTS[id][i]
		var img := await _frame(page,"%s_%s_%02d"%[id,hero,i])
		if not shots: continue
		img.resize(480,270,Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img,Rect2i(0,0,480,270),Vector2i(i%3*480,i/3*270))
	if shots:
		_assert(sheet.save_png(out.path_join("%s_%s.png"%[id,hero]))==OK,"分镜核稿")
		# 从末帧跳回中途，画面应按绝对时间还原，不能重复累积相机变换。
		page.sec=CUTS[id][3]
		var replay := await _frame(page,id+"_"+hero+"_replay")
		var source := Image.load_from_file(out.path_join(id+"_"+hero+"_03.png"))
		replay.convert(source.get_format())
		_assert(source.get_data()==replay.get_data(),id+" "+hero+" 回放不一致")
	page.free()


func _panels() -> void:
	var t := Journey.new()
	Jobs.meet(t,"post")
	var book := Journal.new()
	root.add_child(book)
	book.setup(t,"mail")
	await _frame(book,"mail")
	for site: Dictionary in Residents.sites("town"):
		if not site.id in ["post","tourist"]: continue
		book.talk(site.art,site.title,site.after if site.id=="tourist" else site.talk,"再见","")
		await _frame(book,site.id)
	book.free()
	t.zone="port"
	t.marks.rt_hangar_boss=true
	var bay := BayChart.new()
	root.add_child(bay)
	bay.open(BayTrip.new(),t,"board",false)
	await _frame(bay,"port")
	bay.free()
	t.marks.bay_boss=true
	t.marks.bay_portal=true
	t.marks.visit_skydock=true
	t.marks.visit_plumetown=true
	for step in ["intro","boss","altar","ending"]:
		t.zone="plumetown" if step=="intro" else "skytemple"
		if step=="boss":
			for zone in SkyTrip.ROUTES: t.marks["visit_"+zone]=true
			for zone in SkyTrip.BEACONS: t.marks["sky_beacon_"+zone]=true
			for id in ["sky_intro","sky_elite","sky_duel","sky_door"]: t.marks[id]=true
		if step=="ending": t.marks.sky_altar=true
		if step in ["altar","ending"]: t.marks.sky_boss=true
		var sky := SkyChart.new()
		root.add_child(sky)
		sky.open(SkyTrip.new(),t,step if step!="ending" else "altar",false)
		await _frame(sky,step)
		sky.free()
