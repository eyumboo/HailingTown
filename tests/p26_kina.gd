extends SceneTree
## 琥珀沙海精灵甲组。沿正式读取路径验证各帧和眼位，图形模式可选 -- --preview 保存隔离抽帧。
const Atlas := preload("res://art/tidal/atlas.gd")
const Regions := preload("res://art/amberkin/regions_a.gd")
var count := 0
var issues := 0
var frames: Array[AtlasTexture] = []
var eyes: Array[Vector2] = []
var canvas: Node2D


func _initialize() -> void:
	call_deferred("_check")


func _error_if(bad: bool, label: String) -> void:
	if bad:
		issues+=1
		printerr(label)


func _check() -> void:
	_error_if(Regions.CUTS.size()!=10,"sun01–10")
	for n in range(1,11):
		var key := "sun%02d"%n
		if not Regions.CUTS.has(key) or Regions.CUTS[key].size()!=6:
			_error_if(true,key+" missing stages")
			continue
		var found: Array[Rect2] = []
		var image: Image
		for i in 6:
			var tag := "%s #%d "%[key,i]
			var a := i%3
			var rare := i>=3
			var clip := Atlas.texture(key,a,rare)
			if not clip or not clip.atlas:
				_error_if(true,tag+"missing")
				continue
			if not image: image=clip.atlas.get_image()
			if not image or image.is_empty():
				_error_if(true,tag+"empty image")
				continue
			if image.is_compressed(): image.decompress()
			if i==0:
				_error_if(image.get_size()!=Vector2i(1536,1024),tag+"sheet size")
				_error_if(image.detect_alpha()==Image.ALPHA_NONE,tag+"alpha")
			var rect := clip.region
			_error_if(not rect.has_area() or rect.size.x<128 or rect.size.y<128,tag+"empty or undersized")
			_error_if((rect.get_center().y>512)!=rare,tag+"row")
			if a>0: _error_if(rect.get_area()<=found[i-1].get_area(),tag+"size progression")
			_error_if(rect!=Regions.CUTS[key][i][0] or not clip.filter_clip,tag+"region")
			_error_if(not Rect2(Vector2.ZERO,image.get_size()).encloses(rect),tag+"bounds")
			for other: Rect2 in found:
				_error_if(other.intersects(rect),tag+"overlap")
			found.append(rect)
			var eye := Atlas.eye(key,a,rare)
			var p := Vector2i((rect.position+rect.size*eye).round())
			_error_if(not Atlas.left(key,a,rare) or not rect.has_point(p),tag+"direction or eye")
			_error_if(image.get_pixelv(p).a<.9,tag+"eye alpha")
			var area := image.get_region(Rect2i(rect))
			var max_edge := 0.
			for x in area.get_width():
				max_edge=maxf(max_edge,maxf(area.get_pixel(x,0).a,area.get_pixel(x,area.get_height()-1).a))
			for y in area.get_height():
				max_edge=maxf(max_edge,maxf(area.get_pixel(0,y).a,area.get_pixel(area.get_width()-1,y).a))
			_error_if(max_edge>.08,tag+"visible edge")
			frames.append(clip)
			eyes.append(eye)
			count+=1
	if "--preview" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		var frame := SubViewport.new()
		frame.size=Vector2i(1536,1700)
		frame.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(frame)
		canvas=Node2D.new()
		frame.add_child(canvas)
		canvas.draw.connect(_draw)
		await process_frame
		await RenderingServer.frame_post_draw
		var file := OS.get_environment("APPDATA").path_join("kina.png")
		_error_if(frame.get_texture().get_image().save_png(file)!=OK,"preview")
	print("P26_KINA frames=%d errors=%d"%[count,issues])
	quit(1 if issues or count!=60 else 0)


func _draw() -> void:
	for i in frames.size():
		var img := frames[i]
		var col := i%6
		var at := Vector2((col+.5)*256.,(floori(i/6.)+.5)*170.)
		canvas.draw_rect(Rect2(at-Vector2(128,85),Vector2(256,170)),Color("1c3651") if col<3 else Color("ffeacf"))
		var size := img.get_size()
		size*=minf(248./size.x,160./size.y)
		var area := Rect2(at-size*.5,size)
		canvas.draw_texture_rect(img,area,false)
		canvas.draw_arc(area.position+size*eyes[i],7.,0.,TAU,28,Color("ff3ab2"),1.34)
