extends SceneTree
## 门后的倒影 / 邮票上的小镇。用 -- --shots 输出代表帧，用 -- --table 输出全片抽帧拼图。
const Mother := preload("res://art/story/mother.gd")
const Dock := preload("res://art/story/skydock.gd")
const TIMES := [
	[.0,.92,1.41,2.21,3.25,4.19,4.24,4.62,5.23,5.69,6.11,6.82,
	7.29,7.54,7.81,8.30,8.99,9.88,10.5,11.59,12.09,12.59,12.79,13.42,
	13.92,14.19,14.24,14.67,15.,15.29,15.91,16.27,17.01,17.81,18.3,19.],
	[0.,.49,1.17,1.47,1.91,2.17,2.61,3.31,3.88,4.16,4.4,4.79,
	5.,5.22,6.42,7.,7.22,7.57,7.93,8.36,8.91,9.72,10.37,10.72,
	11.15,11.78,12.57,13.12,14.36,14.76,15.2,15.72,16.35,17.16,18.30,19.]
]
var film
var stage: Node2D
var actor := "a1"
var t := 0.0
var count := 0
var errors := 0
var frame: SubViewport


func _initialize() -> void:
	call_deferred("_run")


func _paint() -> void:
	film.draw(stage,t,actor)
	count+=1


func _run() -> void:
	frame = SubViewport.new()
	frame.size = Vector2i(1280,720)
	frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(frame)
	stage = Node2D.new()
	frame.add_child(stage)
	stage.draw.connect(_paint)
	var shots := "--shots" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	var table := "--table" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	var dest := OS.get_environment("APPDATA").path_join("shots")
	if table or shots: DirAccess.make_dir_recursive_absolute(dest)
	for clip in 2:
		var name := "mother" if clip==0 else "skydock"
		var portrait := PackedByteArray()
		var same := PackedByteArray()
		if clip==0: film=Mother.new()
		else: film=Dock.new()
		for hero in ["a1","c2"]:
			actor = hero
			var contact := Image.create(1440,810,false,Image.FORMAT_RGB8)
			for i in TIMES[clip].size():
				t=TIMES[clip][i]
				stage.queue_redraw()
				await process_frame
				if not shots and not table: continue
				await RenderingServer.frame_post_draw
				var img := frame.get_texture().get_image()
				if img.get_size()!=Vector2i(1280,720): errors+=1
				if i==1:
					if actor=="a1": portrait=img.get_data()
					elif portrait==img.get_data(): errors+=1
				if i==14: same=img.get_data()
				if shots and img.save_png(dest.path_join("%s-%s-%04d.png"%[name,actor,roundi(t*100)]))!=OK: errors+=1
				if table:
					img.convert(Image.FORMAT_RGB8)
					img.resize(360,202,Image.INTERPOLATE_BILINEAR)
					var row := floori((i%16)/4.)
					contact.blit_rect(img,Rect2i(0,0,360,202),Vector2i((i%4)*360,row*202))
					if i%16==15 or i==35:
						if contact.save_png(dest.path_join("%s-%s-%d.png"%[name,actor,floori(i/16.)]))!=OK:
							errors+=1
						contact.fill(Color.BLACK)
			for sec in [19.,15.3,7.8,0.1,TIMES[clip][14]]:
				t=sec
				stage.queue_redraw()
				await process_frame
			if table or shots:
				await RenderingServer.frame_post_draw
				if same!=frame.get_texture().get_image().get_data(): errors+=1
	if count<144: errors+=1
	print("P23 mother + skydock ",count," frames, ",errors," failed")
	quit(1 if errors else 0)
