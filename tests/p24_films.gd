extends SceneTree
## 第九道光 / 留给你的那块面包。用 -- --shots 输出代表帧，用 -- --table 输出全片抽帧拼图。
const Ninth := preload("res://art/story/ninth.gd")
const Bread := preload("res://art/story/bread.gd")
const Score := preload("res://art/story/return_score.gd")
const TIMES := [
	[.0,.92,1.,1.52,2.37,3.57,3.62,4.,4.91,5.6,6.17,6.76,
	7.59,7.81,8.,8.22,8.97,9.84,10.37,10.49,11.1,11.36,11.65,12.32,
	12.84,13.4,13.59,14.55,14.72,14.97,15.16,15.44,15.89,16.72,17.65,18.],
	[.0,.91,1.44,1.96,2.74,3.72,3.81,4.29,4.73,5.41,6.02,6.4,
	6.92,7.55,7.65,8.04,8.5,9.12,9.49,10.36,11.23,11.42,11.93,12.32,
	12.82,13.25,13.54,14.33,15.16,15.91,16.61,17.15,17.69,18.27,18.93,20.]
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


func _light(img: Image, box: Rect2i) -> int:
	var bright := 0
	for y in range(box.position.y,box.end.y,2):
		for x in range(box.position.x,box.end.x,2):
			var pixel := img.get_pixel(x,y)
			if pixel.b>.85 and pixel.g>.9 and pixel.r>.6: bright+=1
	return bright


func _check_beacon(img: Image, i: int) -> void:
	if not i in [14,17,19,20,26,27]: return
	# 八秒浪花的假信号不应点亮桅灯。浪沉下和反打两拍保持青白亮点。
	var bright := _light(img,Rect2i(542,199,232,126))
	if (bright>28)!=(i>=19):
		printerr("ship light at ",t,"s has ",bright," bright samples")
		errors+=1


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
	var details := "--details" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	var render := table or shots or details
	var dest := OS.get_environment("APPDATA").path_join("shots")
	if render: DirAccess.make_dir_recursive_absolute(dest)
	for clip in 2:
		var name := "ninth" if clip==0 else "bread"
		if not Score.LINES.has(name) or not Score.CUES.has(name): errors+=1
		for line in Score.LINES.get(name,[]):
			if line[0]<0. or line[0]>=line[1] or line[1]>TIMES[clip].back(): errors+=1
		for cue in Score.CUES.get(name,[]):
			if cue[0]<0. or cue[0]>TIMES[clip].back(): errors+=1
		var portrait := PackedByteArray()
		var same := PackedByteArray()
		if clip==0: film=Ninth.new()
		else: film=Bread.new()
		for hero in ["a1","c2"]:
			actor = hero
			var contact := Image.create(1440,810,false,Image.FORMAT_RGB8)
			for i in TIMES[clip].size():
				t=TIMES[clip][i]
				stage.queue_redraw()
				await process_frame
				if not render: continue
				await RenderingServer.frame_post_draw
				var img := frame.get_texture().get_image()
				if img.get_size()!=Vector2i(1280,720): errors+=1
				if clip==0: _check_beacon(img,i)
				if i==1:
					if actor=="a1": portrait=img.get_data()
					elif portrait==img.get_data(): errors+=1
				if i==14: same=img.get_data()
				var detail: bool = i in ([19,22,33] if clip==0 else [11,16,22,32])
				if shots or (details and detail):
					if img.save_png(dest.path_join("%s-%s-%04d.png"%[name,actor,roundi(t*100)]))!=OK:
						errors+=1
				if table:
					img.convert(Image.FORMAT_RGB8)
					img.resize(360,202,Image.INTERPOLATE_BILINEAR)
					var row := floori((i%16)/4.)
					contact.blit_rect(img,Rect2i(0,0,360,202),Vector2i((i%4)*360,row*202))
					if i%16==15 or i==35:
						if contact.save_png(dest.path_join("%s-%s-%d.png"%[name,actor,floori(i/16.)]))!=OK:
							errors+=1
						contact.fill(Color.BLACK)
			for sec in [TIMES[clip].back(),15.3,7.8,0.1,TIMES[clip][14]]:
				t=sec
				stage.queue_redraw()
				await process_frame
				if render: await RenderingServer.frame_post_draw
			if render:
				if same!=frame.get_texture().get_image().get_data(): errors+=1
	if count<144: errors+=1
	print("P24 ninth + bread ",count," frames, ",errors," failed")
	quit(1 if errors else 0)
