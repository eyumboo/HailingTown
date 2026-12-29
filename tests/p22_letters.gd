extends SceneTree
## 样板 C 双主角随机定位、绘制和动作边界检查。-- --shots 额外写图至隔离运行目录。
const Film := preload("res://art/story/letters.gd")
const TIMES := [0.0,.86,1.63,2.0,2.42,2.72,3.41,3.95,4.03,4.44,5.53,6.41,7.02,7.88,8.01,8.28,8.59,8.63,9.27,10.34,11.17,11.99,12.57,12.61,12.89,13.32,13.94,14.28,14.72,15.59,16.19,16.21,17.36,17.48,18.5,19.88,20.92,21.0]
var film := Film.new()
var stage: Node2D
var actor := "a1"
var time := 0.0
var count := 0
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func _paint() -> void:
	film.draw(stage,time,actor)
	count+=1


func _run() -> void:
	root.size = Vector2i(1280,720)
	var frame := SubViewport.new()
	frame.size = Vector2i(1280,720)
	frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(frame)
	stage = Node2D.new()
	frame.add_child(stage)
	stage.draw.connect(_paint)
	var shots := "--shots" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	var capture := OS.get_environment("APPDATA").path_join("shots")
	if shots: DirAccess.make_dir_recursive_absolute(capture)
	var reference := {}
	for hero in ["a1","c2"]:
		actor = hero
		for sec in TIMES:
			time=sec
			stage.queue_redraw()
			await process_frame
			if shots:
				await RenderingServer.frame_post_draw
				var img := frame.get_texture().get_image()
				if img.get_size()!=Vector2i(1280,720) or img.save_png(capture.path_join("%s-%04d.png"%[actor,roundi(time*100)]))!=OK:
					errors+=1
				if sec in [1.63,7.88,13.94,17.36]:
					if actor=="a1":
						reference[sec]=img.get_data()
					else:
						var same: bool = reference[sec]==img.get_data()
						if same != (sec in [7.88,17.36]): errors+=1
		for sec in [12.6,4.0,8.0,0.2,20.8,16.2,2.4]:
			time = sec
			stage.queue_redraw()
			await process_frame
		if shots:
			time=17.36
			stage.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			if frame.get_texture().get_image().get_data()!=reference[17.36]: errors+=1
	if count<2*TIMES.size(): errors+=1
	if film._sheets.size()!=3 or film._town==null or film._temple==null or film._sunset==null: errors+=1
	for i in Film.REGIONS.size():
		var page : Texture2D = film._sheets[0 if i<9 else 1 if i<18 else 2]
		if not page or not Rect2(Vector2.ZERO,page.get_size()).encloses(Film.REGIONS[i]): errors+=1
	print("P22-letters ",count," frames / ",errors," failed")
	quit(1 if errors else 0)
