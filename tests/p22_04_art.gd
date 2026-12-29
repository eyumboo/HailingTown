extends SceneTree
## 无窗口测试直接核对游戏使用的逐像素原图。源码加 -- --preview 可在专项隔离目录查看点位底色。
const Sites := preload("res://world/field_sites.gd")
const Prop := Sites.Prop
const Bay := preload("res://world/bay/layout.gd")
const SkyMap := preload("res://world/sky/layout.gd")
const Ridge := preload("res://world/ridge_layout.gd")
var checks := 0
var errors := 0


class Recorder:
	var calls := 0
	var dest: Rect2
	var last: Texture2D

	func draw_texture_rect(tex: Texture2D, rect: Rect2, tile: bool) -> void:
		assert(not tile)
		calls += 1
		dest = rect
		last = tex


class Sample extends Node2D:
	var paints := 0
	var sites := Sites.new()

	func _draw() -> void:
		for kind in Prop.SHAPES:
			for done in [false,true]:
				for near in [false,true]:
					var p := Vector2(50+110*(paints%10),80+100*floori(paints/10.))
					sites.draw(self,kind,p,1.5,done,near)
					paints += 1


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _run() -> void:
	var recorder := Recorder.new()
	var sites := Sites.new()
	var silhouettes := {}
	var bounds := Rect2i(Vector2i.ONE,Prop.SIZE-Vector2i(2,2))
	for kind: String in Prop.SHAPES:
		var frames := {}
		for done in [false,true]:
			for near in [false,true]:
				var poses := []
				for s in [-1,0,1]:
					var art := Prop.render(kind,done,near,s)
					var rect := art.get_used_rect()
					_check(bounds.encloses(rect),kind+" 像素不触边")
					_check(rect.size.x>=28 and rect.size.y>=14,kind+" 轮廓可辨")
					_check(art.get_pixelv(Prop.ANCHOR).a>0,kind+" 对准脚底")
					poses.append(art.get_data())
					var count := recorder.calls
					var p := Vector2(730,573)
					var t := (TAU*30+asin(float(s))-p.x*.13-p.y*.09)/4.1
					sites.draw(recorder,kind,p,t,done,near)
					var tex := recorder.last
					_check(recorder.calls==count+1 and tex!=null and tex.get_size()==Vector2(Prop.SIZE*2),kind+" 单张贴图")
					_check(recorder.dest==Rect2(p-Vector2(Prop.ANCHOR),Vector2(Prop.SIZE)),kind+" 坐标恢复")
					sites.draw(recorder,kind,p,t,done,near)
					_check(recorder.last==tex,kind+" 复用贴图")
				if not done or near: _check(poses[0]!=poses[2],kind+" 动态")
				var key := int(done)*2+int(near)
				for other in frames: _check(frames[other]!=poses[1],kind+" 靠近、完成分别可辨")
				frames[key] = poses[1]
		_check(not silhouettes.has(frames[0]),kind+" 类型可辨")
		silhouettes[frames[0]] = true
	var before := recorder.calls
	sites.draw(recorder,"",Vector2.ZERO,0,false,true)
	_check(before==recorder.calls,"未知类型不画")
	for region: String in Sites.SITES:
		for row in Sites.SITES[region]:
			var n := recorder.calls
			sites.draw(recorder,row[0],row[1],123.4,false,false)
			_check(recorder.calls==n+1 and recorder.dest.position+Vector2(Prop.ANCHOR)==row[1],region+" 点位")
	_check(Prop._textures.size()==144,"12 种 × 2 个进度 × 2 个距离 × 3 个姿态，不按坐标增长")
	var sample := Sample.new()
	root.add_child(sample)
	await process_frame
	await process_frame
	_check(sample.paints>=48,"真实 Node2D 绘制")
	sample.free()
	if "--preview" in OS.get_cmdline_user_args(): _preview()
	print("P22_04_ART checks=",checks," errors=",errors," cached=",Prop._textures.size())
	quit(1 if errors else 0)


func _background(z: String) -> Image:
	var path := "res://world/"
	if z in SkyMap.NAMES: path = "res://art/sky_world/"
	elif z in Bay.NAMES: path = "res://art/bay/"
	elif z in Ridge.SITES: path = "res://art/ridge/"
	var img := Image.load_from_file(ProjectSettings.globalize_path(path+z+".png"))
	img.convert(Image.FORMAT_RGBA8)
	return img


func _preview() -> void:
	var folder := OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var test_dir := ProjectSettings.globalize_path("res://../.tools/runtime-p22-04").simplify_path()
	if folder!=test_dir:
		_check(false,"预览只写入专项隔离目录")
		return
	var sheet := Image.create_empty(6*108,10*86,false,Image.FORMAT_RGBA8)
	var poses := Image.create_empty(8*78,6*80,false,Image.FORMAT_RGBA8)
	var count := 0
	var seen := []
	for z: String in Sites.SITES:
		var ground := _background(z)
		for row in Sites.SITES[z]:
			var p := Vector2i(row[1])
			var kind: String = row[0]
			var cell := Vector2i(count%6*108,floori(count/6.)*86)
			var rect := Rect2i(Vector2i.ZERO,Prop.SIZE)
			sheet.blit_rect(ground,Rect2i(p-Vector2i(54,65),Vector2i(108,86)),cell)
			sheet.blend_rect(Prop.render(kind,false,false,1),rect,cell+Vector2i(54,65)-Prop.ANCHOR)
			count += 1
			if seen.has(kind): continue
			var i := seen.size()
			seen.append(kind)
			for j in 4:
				var at := Vector2i((i%2*4+j)*78,floori(i/2.)*80)
				poses.blit_rect(ground,Rect2i(p-Vector2i(39,64),Vector2i(78,80)),at)
				poses.blend_rect(Prop.render(kind,j>=2,j%2==1,0),rect,at+Vector2i(5,0))
	_check(count==60 and seen.size()==12,"全点位与十二种原图")
	for img in [sheet,poses]:
		img.resize(img.get_width()*2,img.get_height()*2,Image.INTERPOLATE_NEAREST)
		var name := "field.png" if img==sheet else "states.png"
		_check(img.save_png(folder.path_join(name))==OK,"写入 "+name)
