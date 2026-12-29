extends SceneTree
## 乙组只读图集和珍稀资料。--shots 生成 48 格与近眼检查帧，只写入独立的 user://。
const Atlas := preload("res://art/tidal/atlas.gd")
const Data := preload("res://art/amberkin/regions_b.gd")
const Catalog := preload("res://art/rare/catalog.gd")
const COLUMNS:=[3,3,3,3,2,1,3,1,2,3]
const TITLES:=["碧焰串灯","虹潮镜羽","月食银斑","孔雀锦扇","珊瑚缆礁","青焰垂蜡","樱云入梦","月桂五弦","绛砂双漏","碧珀穹城"]
var errors:=0
var checks:=0


class Gallery extends Node2D:
	var zoom:=false
	var group:=0
	func _draw() -> void:
		draw_rect(Rect2(0,0,1280,720),Color("122e42"))
		for i in 5:
			var index:=i+group*5
			var family:="sun%02d"%(index+11)
			var count:=int(COLUMNS[index])
			for j in (count*2):
				var stage:=j%count
				var rare:=j>=count
				var t:=Atlas.texture(family,stage,rare)
				var mid:=Vector2((j+.5)*640./count,72+144*i).round()
				var size:=Vector2(640./count-6.,138)
				var box:=Rect2(mid-.5*size,size)
				draw_rect(box,Color("e8f0e7") if not rare else Color("426070"))
				if zoom:
					var at:=t.region.position+t.region.size*Atlas.eye(family,stage,rare)
					var crop:=Rect2(at-Vector2(32,26),Vector2(64,52))
					draw_texture_rect_region(t.atlas,Rect2(mid-Vector2(64,52),Vector2(128,104)),crop)
					for n in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
						draw_line(mid+n*14,mid+n*21,Color("ffbc44"),2)
				else:
					var target:=t.get_size()
					target=(target*minf((size.x-14.)/target.x,125./target.y)).round()
					draw_texture_rect(t,Rect2(mid-.5*target,target),false)


func _initialize() -> void:
	_run.call_deferred()


func _check(condition:bool,label:String) -> void:
	checks+=1
	if condition: return
	errors+=1
	push_error("AMBERKIN_B "+label)


func _run() -> void:
	var used:={}
	_check(Data.CUTS.size()==COLUMNS.size(),"number of families")
	for i in COLUMNS.size():
		var key:="sun%02d"%(i+11)
		var count:=int(COLUMNS[i])
		_check(Data.CUTS[key].size()==count*2,key+" two rows")
		_check(Catalog.ORDER[110+i]==key,key+" order")
		var atlas:=Atlas.texture(key,0)
		if not atlas or not atlas.atlas:
			_check(false,key+" missing sheet")
			continue
		var sheet:=atlas.atlas.get_image()
		if sheet.is_compressed(): sheet.decompress()
		_check(mini(sheet.get_width(),sheet.get_height())>=800 and sheet.detect_alpha()!=Image.ALPHA_NONE,key+" RGBA")
		var imported:=ResourceLoader.exists("res://art/amberkin/"+key+".png")
		var prior:Array[Rect2]=[]
		for rare in [true,false]:
			_check(Atlas.texture(key,-1,rare)==Atlas.texture(key,0,rare),key+" lower clamp")
			_check(Atlas.texture(key,count,rare)==Atlas.texture(key,count-1,rare),key+" upper clamp")
		for j in (count*2):
			var stage:=j%count
			var rare:=j>=count
			var cut:=Atlas.texture(key,stage,rare)
			var label:="%s/%d"%[key,j]
			var eye:=Atlas.eye(key,stage,rare)
			# 未导入的原始 PNG 经 ImageTexture 逐格载入，需比对像素。正式纹理应共享实例。
			var shared:=cut.atlas==atlas.atlas if imported else cut.atlas.get_image().get_data()==sheet.get_data()
			_check(cut.filter_clip and shared,label+" atlas")
			_check(not used.has(cut) and Atlas.texture(key,stage,rare)==cut,label+" cache")
			used[cut]=true
			_check(cut.region==Data.CUTS[key][j][0] and Rect2(Vector2.ZERO,Vector2(sheet.get_size())).encloses(cut.region),label+" cut")
			for last in prior: _check(not last.intersects(cut.region),label+" separate")
			prior.append(cut.region)
			var point:=(cut.region.position+eye*cut.region.size).round()
			_check(Atlas.left(key,stage,rare) and cut.region.has_point(point) and sheet.get_pixelv(point).a>.9,label+" eye")
			var bounds:=Rect2i(cut.region)
			var edge:=0.
			for x in range(bounds.position.x,bounds.end.x):
				edge=maxf(edge,maxf(sheet.get_pixel(x,bounds.position.y).a,sheet.get_pixel(x,bounds.end.y-1).a))
			for y in range(bounds.position.y,bounds.end.y):
				edge=maxf(edge,maxf(sheet.get_pixel(bounds.position.x,y).a,sheet.get_pixel(bounds.end.x-1,y).a))
			_check(edge<=.08,label+" clear padding")
			var doc:=Catalog.get_form(key,stage)
			_check(not doc.is_empty() and doc.stage==stage and doc.count==count and doc.id==key,label+" catalog")
			if doc.is_empty(): continue
			_check(doc.get("rare" if rare else "normal")==cut,label+" linked art")
			if rare: _check(doc.eye==eye and doc.left and doc.title==TITLES[i] and not doc.story.is_empty(),label+" rare data")
	_check(used.size()==48,"all sprites")
	if ("--shots" in OS.get_cmdline_user_args() or "--preview" in OS.get_cmdline_user_args()) and not errors:
		if DisplayServer.get_name()=="headless":
			quit(2)
			return
		var page:=Gallery.new()
		page.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		root.add_child(page)
		for group in 2:
			page.group=group
			for zoom in [false,true]:
				page.zoom=zoom
				page.queue_redraw()
				await process_frame
				await process_frame
				await RenderingServer.frame_post_draw
				var file:="user://%s%d.png"%["eyes" if zoom else "six",group]
				var pixels:=root.get_texture().get_image()
				_check(pixels.save_png(file)==OK,file)
				print("FRAME ",ProjectSettings.globalize_path(file))
		page.free()
	print("AMBERKIN_B checks=",checks," forms=",used.size()," errors=",errors)
	quit(1 if errors else 0)
