extends SceneTree
## --headless 逐帧扫过两片，-- --shots 用隔离窗口实渲关键帧和回退对照。
const Ink := preload("res://art/story/deer/rail_ink.gd")
const Cues := preload("res://art/story/score.gd")
const FRAMES := {
	"deer":[0.,.38,.86,1.22,1.68,2.02,2.51,3.48,3.69,3.92,4.36,4.61,
		4.97,5.32,5.88,6.48,6.91,7.22,7.57,7.8,7.99,8.36,8.58,9.22,
		9.56,10.38,11.23,11.85,12.57,12.85,13.36,14.11,14.68,15.42,16.31,17.],
	"beetle":[0.,.86,1.39,2.,2.51,2.98,3.51,4.31,4.71,5.1,5.58,6.18,
		6.89,7.07,7.42,7.81,8.13,8.45,8.8,9.19,9.69,10.74,11.34,11.6,
		12.1,12.76,13.71,14.87,16.22,16.56,16.79,17.1,17.76,18.59,20.4,21.]
}
const CUE_TIMES := {"deer":[1.2,3.9,4.6,7.8,12.8],"beetle":[2.,5.1,7.,8.8,11.6,17.1]}
var counters := 0
var checks := 0
var errors := 0
var rendered := 0
var output := ""
var viewport := SubViewport.new()
var scene := Node2D.new()
var t := 0.
var hero := "a1"
var film
var verify := false


func _initialize() -> void:
	verify = "--shots" in OS.get_cmdline_user_args()
	if verify and DisplayServer.get_name()=="headless":
		quit(2)
		return
	if verify:
		output = ProjectSettings.globalize_path("user://p23_03/")
		DirAccess.make_dir_recursive_absolute(output)
		print("SCREENS ",output)
	_run.call_deferred()


func _check(ok: bool, subject: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors<15: printerr("FAIL ",subject)


func _paint() -> void:
	film.draw(scene,t,hero)
	_check(film.ink.camera==Transform2D.IDENTITY,"镜头复位 "+str(t))
	counters += 1


func _frame(at: float) -> void:
	t = at
	var n := counters
	scene.queue_redraw()
	await process_frame
	_check(counters==n+1,"绘制 "+str(t))


func _capture() -> Image:
	RenderingServer.force_draw(false)
	var picture := viewport.get_texture().get_image()
	_check(picture.get_size()==Vector2i(1280,720),"全屏尺寸")
	rendered += 1
	return picture


func _resources() -> void:
	var pens := Ink.new()
	for path in ["isle/look","isle/station","isle/platform","isle/door","letters/arms","adopt/family",
			"deer/paws","deer/mice","deer/keeper","deer/platform","beetle/tail"]:
		var atlas := pens.tex(path)
		_check(atlas!=null and atlas.get_width()>1000,"图集 "+path)
	for n in Ink.CLIPS.size():
		var r: Rect2 = Ink.CLIPS[n]
		_check(Rect2(0,0,1536,1024).encloses(r) and r.has_point(Ink.FEET[n]),"抱珠鼠锚点 "+str(n))
	for n in Ink.GUARD.size():
		_check(Ink.GUARD[n].has_point(Ink.BOOTS[n]),"值班员 "+str(n))
	var leaf := pens.tex("isle/station").get_image()
	if leaf.is_compressed(): leaf.decompress()
	for p: Vector2 in Ink.HOLES:
		_check(leaf.get_pixelv(Vector2i(p)).a<.10,"保留真穿孔")
		_check(leaf.get_pixelv(Vector2i(p)+Vector2i(4,50)).a>.92,"叶背补孔")


func _photos(id: String) -> void:
	var leads := PackedByteArray()
	for who: String in ["a1","c2"]:
		hero = who
		var table := Image.create(1920,1080,false,Image.FORMAT_RGB8)
		var prior := PackedByteArray()
		var same := PackedByteArray()
		for i in FRAMES[id].size():
			await _frame(FRAMES[id][i])
			var frame := _capture()
			var raw := frame.get_data()
			if id=="beetle" and t==21.:
				_check(prior==raw,"铜羽从 20.4 秒起定格")
			else:
				_check(prior!=raw,"连续取样 "+str(t))
			prior = raw
			if i==0:
				if who=="a1": leads=raw
				else: _check(leads!=raw,"主角切换 "+id)
			if i==19: same = raw
			if i in [0,3,11,15,19,22,26,28,32,34]:
				_check(frame.save_png(output+id+"_"+who+"_"+str(i)+".png")==OK,"存帧")
			frame.convert(Image.FORMAT_RGB8)
			frame.resize(320,180,Image.INTERPOLATE_BILINEAR)
			table.blit_rect(frame,Rect2i(0,0,320,180),Vector2i(i%6*320,floori(i/6.)*180))
		_check(table.save_png(output+id+"_"+who+".png")==OK,"联系表 "+id)
		await _frame(FRAMES[id][19])
		_check(_capture().get_data()==same,"回退复现 "+id+who)


func _run() -> void:
	viewport.size = Vector2i(1280,720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(scene)
	scene.draw.connect(_paint)
	_resources()
	for id: String in FRAMES:
		if "--deer" in OS.get_cmdline_user_args() and id!="deer": continue
		var duration := 17 if id=="deer" else 21
		var script := load("res://art/story/"+id+".gd") as GDScript
		_check(script!=null and script.can_instantiate(),"载入 "+id)
		if not script or not script.can_instantiate(): continue
		film = script.new()
		var timing: Array = []
		for cue: Array in Cues.CUES[id]: timing.append(cue[0])
		_check(timing==CUE_TIMES[id],"对齐音效 "+id)
		if verify: await _photos(id)
		else:
			for who: String in ["a1","c2"]:
				hero = who
				for i in range(0,duration*24+1): await _frame(i/24.)
				for at: float in [duration+5.,7.8,.1,0.,-1.]: await _frame(at)
	print("P23_03 checks=",checks," errors=",errors," frames=",counters," rendered=",rendered)
	quit(int(errors>0))
