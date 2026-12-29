extends SceneTree
## 不开旅行档。逐镜从统一播放器取帧，地图层只绘实际底图、当前角色和入场短演出。
const Film := preload("res://art/story/epilogue.gd")
const Clouds := preload("res://art/story/clouds.gd")
const Layout := preload("res://world/sky/layout.gd")
const Screen := preload("res://ui/story_screen.gd")
const Road := preload("res://ui/road_scene.gd")
const Score := preload("res://art/story/score.gd")
const Art := preload("res://art/life/sprites.gd")
const SHOTS := [.52,1.00,1.60,2.62,3.52,4.34,5.06,5.42,5.76,6.1,6.5,7.96,
	9.10,9.83,10.22,10.82,11.78,12.44,13.17,13.73,14.67,15.5,15.85,16.55,
	17.44,18.1,19.45]
const C2 := [1.6,3.56,6.43,9.08,9.94,17.72,19.4]
const HEROES := [preload("res://art/a1.png"),preload("res://art/c2.png")]
var errors := 0
var checks := 0
var shots := 0
var output := ""


class Postcard extends Node2D:
	var feet: Vector2
	var bg: Texture2D
	var hero := 0
	func _draw() -> void:
		draw_texture(bg,Vector2.ZERO)
		draw_texture_rect_region(HEROES[hero],Rect2(feet-Vector2(24,46),Vector2(48,48)),Rect2(0,0,48,48))


func _initialize() -> void:
	if "--shots" in OS.get_cmdline_user_args():
		if DisplayServer.get_name()=="headless":
			quit(2)
			return
		output=ProjectSettings.globalize_path("user://epilogue/")
		DirAccess.make_dir_recursive_absolute(output)
		print("FRAMES ",output)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<20: printerr("FAIL ",label)


func _shot(node: CanvasItem, label:= "") -> int:
	node.queue_redraw()
	await process_frame
	await process_frame
	if output.is_empty(): return 0
	await RenderingServer.frame_post_draw
	var pixels:=root.get_texture().get_image()
	_check(pixels.get_size()==Vector2i(1280,720),label+" 分辨率")
	if label!="":
		_check(pixels.save_png(output+label+".png")==OK,label+" 保存")
		shots+=1
	return hash(pixels.get_data())


func _run() -> void:
	var page:=Screen.new()
	root.add_child(page)
	page.setup("a1","epilogue")
	page.set_process(false)
	_check(page.reel==Screen.IDS.find("epilogue") and Screen.LENGTH[page.reel]==Film.DURATION,"统一播放器 20 秒")
	var art: Film = page.directors[page.reel]
	art._load()
	for source in art._art+[art._desk,art._letter]:
		_check(source!=null and source.get_width()>1200,"载入贴图")
	for i in Film.CUTS.size():
		var bounds:=Rect2(Vector2.ZERO,art._art[i/6].get_size())
		_check(bounds.encloses(Film.CUTS[i]),"图集边界 "+str(i))
	_check(Score.CUES.epilogue.map(func(pair): return pair[0])==[1.,6.1,9.8,15.5,18.1],"五处音效")
	for who in ["a1","c2"]:
		page.hero=who
		var keyframe:=0
		for t: float in SHOTS if who=="a1" else C2:
			page.sec=t
			var signature:=await _shot(page,"%s_%04d"%[who,roundi(t*100)])
			if is_equal_approx(t,1.60): keyframe=signature
			_check(art._c==null and art._wind._c==null and is_equal_approx(art._t,t),"绝对秒取样 "+who+" "+str(t))
		page.sec=1.6
		_check(keyframe==await _shot(page),"乱序重播同帧 "+who)
	page.free()
	_check(Road.CLOUDS==Clouds.IDS and Road.DURATION==Clouds.DURATION,"六地图 6 秒")
	for id: String in Clouds.IDS:
		var stage:=Postcard.new()
		stage.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		stage.feet=Layout.SPAWN[id]
		stage.bg=Art._sheet("res://art/sky_world/"+id+".png")
		stage.scale=Vector2(2,2)
		stage.position=Vector2(0,360-stage.feet.y*2)
		root.add_child(stage)
		var scene:=Road.new()
		stage.add_child(scene)
		scene.begin(id,stage.feet,"a1")
		_check(scene.artist is Clouds,id+" 地图入口")
		scene.sec=.0
		var base:=await _shot(scene)
		for t in [1.72,2.91,4.70]:
			scene.sec=t
			var signature:=await _shot(scene,"%s_%03d"%[id,roundi(100*t)] if t==2.91 else "")
			_check((output=="" or signature!=base) and scene.artist._c==null and is_equal_approx(scene.artist._t,t),id+" 路遇 "+str(t))
		scene.sec=6.0
		_check(base==await _shot(scene),id+" 离场无残留")
		stage.feet=Vector2(1492,975)
		stage.position=Vector2(1280-1536*2,720-1024*2)
		stage.hero=1
		stage.queue_redraw()
		scene.at=stage.feet
		scene.hero="c2"
		scene.sec=3.21
		await _shot(scene)
		_check(scene.artist._origin.x.x<0,id+" 东界调整")
		stage.free()
	print("P23_EPILOGUE checks=",checks," errors=",errors," shots=",shots)
	quit(int(errors>0))
