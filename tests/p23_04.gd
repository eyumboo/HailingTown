extends SceneTree
## 无 Journey。按公开接口查绘制边界，再将真实 RoadScene 加到 Explorer 的当前地图上。
const Roads := preload("res://art/story/roads.gd")
const Player := preload("res://ui/road_scene.gd")
const Explorer := preload("res://core/explorer.gd")
const Zones := ["shore","vault","train","magnet","rail","pump","grid","rust",
	"loft","mine","dock","flats","mangrove","coral"]
const START := [
	Vector2(184,512),Vector2(172,485),Vector2(247,442),Vector2(184,512),Vector2(184,512),
	Vector2(210,514),Vector2(768,820),Vector2(315,488),Vector2(747,748),Vector2(210,375),
	Vector2(257,512),Vector2(198,424),Vector2(203,490),Vector2(171,644),
]
var errors := 0
var checks := 0
var frames := 0


class Capture:
	var matrix := Transform2D.IDENTITY
	var calls := 0
	var signature := 0
	var rect := Rect2()
	var clipping := false
	var player := Rect2()
	var partner := Rect2()
	var partner_hidden := false
	var peak := 0.0
	var ink := []

	func reset(at: Vector2) -> void:
		calls = 0
		signature = 0
		rect = Rect2()
		player = Rect2(at+Vector2(-20,-49),Vector2(40,55))
		clipping = false
		partner_hidden = false
		peak = 0
		ink.clear()

	func draw_set_transform(at: Vector2, angle: float, scale: Vector2) -> void:
		matrix = Transform2D(angle,scale,0,at)

	func draw_set_transform_matrix(m: Transform2D) -> void:
		matrix = m

	func _record(local: Rect2, color: Color, data: Array) -> void:
		if color.a<=0: return
		var r := matrix*local
		peak = maxf(peak,color.a)
		clipping = clipping or player.intersects(r)
		# 只排除精灵立绘与机关主体，经过脚边的细线、水波和光点可被伙伴遮挡。
		if partner.has_area() and (data[0]=="actor" or (r.size.y>=9 and r.size.x>=9 and color.a>=.95)):
			partner_hidden = partner_hidden or partner.intersects(r)
		rect = rect.merge(r) if calls else r
		calls += 1
		signature = hash([signature,matrix,color,data])
		ink.append([matrix,color,data])

	func draw_rect(r: Rect2, color: Color) -> void:
		_record(r,color,["box",r])

	func draw_circle(p: Vector2, radius: float, color: Color) -> void:
		_record(Rect2(p,Vector2.ZERO).grow(radius),color,["disc",p,radius])

	func draw_line(a: Vector2, b: Vector2, color: Color, width: float) -> void:
		_record(Rect2(a,b-a).abs().grow(width*.5),color,["line",a,b,width])

	func draw_texture_rect(tex: Texture2D, r: Rect2, tile: bool, color: Color) -> void:
		assert(tex and not tile)
		_record(r,color,["actor",r,tex])


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, msg: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors<=28: printerr("FAIL ",msg)


func _run() -> void:
	if "--atlas" in OS.get_cmdline_user_args():
		_atlas()
		quit(1 if errors else 0)
		return
	_check(Player.ROADS==Zones and Roads.IDS==Zones and Roads.DURATION==Player.DURATION,"14 区 6 秒")
	var roads := Roads.new()
	for id in Roads.CAST:
		var tile := Roads._cast[id]
		_check(tile.atlas!=null and tile.atlas.get_size()==Vector2(400,144),id+" 图集可读")
		_check(Rect2(Vector2.ZERO,tile.atlas.get_size()).encloses(tile.region),id+" 切片完整")
	var probe := Capture.new()
	var signatures := {}
	for i in Zones.size():
		var z: String = Zones[i]
		var at: Vector2 = START[i]
		var bounds := Rect2(at+Vector2(-105,-78),Vector2(210,113))
		for t in [-1.,0.,6.,12.]:
			probe.reset(at)
			roads.draw(probe,z,at,t,"a1")
			_check(probe.calls==0,z+" 起止清空")
		var poses := {}
		var ref := []
		var outer := Rect2(at,Vector2.ZERO)
		var clean := true
		var reset := true
		var matches := true
		var fade := true
		for hero in ["a1","c2"]:
			# 第二遍倒序抽样，复核 F8 重播、跨主角及跳帧没有累积状态。
			for k in range(1,180):
				var n := k if hero=="a1" else 180-k
				probe.reset(at)
				roads.draw(probe,z,at,n/30.,hero)
				frames += 1
				outer = outer.merge(probe.rect)
				clean = clean and not probe.clipping and probe.calls>0
				reset = reset and probe.matrix==Transform2D.IDENTITY
				if n in [1,179]: fade = fade and probe.peak<.05
				if hero=="a1":
					poses[probe.signature] = true
					ref.append(probe.signature)
				else: matches = matches and probe.signature==ref[n-1]
		_check(bounds.encloses(outer),z+" 范围 "+str(Rect2(outer.position-at,outer.size)))
		if z=="mine":
			_check(outer.end.x<=at.x+78 and outer.end.y<=at.y+10,"赤铜矿场土堆留在桥桩左侧，避开斜崖")
		_check(clean,z+" 主角留空且持续有画面")
		_check(fade,z+" 自然淡入淡出")
		_check(matches,z+" 双主角与绝对取样")
		_check(reset,z+" 变换复位")
		_check(poses.size()>=90,z+" 姿态变化 "+str(poses.size()))
		_check(not signatures.has(hash(ref)),z+" 独立动作")
		signatures[hash(ref)] = z
		for origin in [Vector2(4,8),Vector2(1532,1016),Vector2(810,1016),Vector2(810,8)]:
			var inside := true
			for n in range(1,60):
				probe.reset(origin)
				roads.draw(probe,z,origin,n*.1,"a1")
				inside = inside and Rect2(0,0,1536,1024).encloses(probe.rect) and not probe.clipping
			_check(inside,z+" 靠边重放 "+str(origin))
	probe.reset(Vector2.ZERO)
	roads.draw(probe,"town",Vector2.ZERO,2.0,"a1")
	_check(probe.calls==0 and roads._c==null,"未分配区域不绘制，释放画布引用")
	await _walk()
	if "--preview" in OS.get_cmdline_user_args(): _preview()
	print("P23_04 checks=",checks," errors=",errors," scenes=",signatures.size()," frames=",frames)
	quit(1 if errors else 0)


func _walk() -> void:
	var ex := Explorer.new()
	var probe := Capture.new()
	root.add_child(ex)
	for hero in ["a1","c2"]:
		ex.start(hero)
		for i in Zones.size():
			var id: String = Zones[i]
			var tag: String = hero+" "+id
			var flags := {}
			ex.visit_zone(id,START[i],{},false,{},flags)
			ex.set_companion({"id":"ember","stage":0},true,true)
			var p := ex.player.position
			_check(p==START[i] and p==ex.town.spawn_position(),tag+" 入场位置")
			var scene := Player.new()
			ex.town.add_child(scene)
			var heard := []
			scene.cue.connect(func(key: String): heard.append(key))
			scene.begin(id,p,hero)
			_check(scene.artist is Roads,tag+" 真实播放入口")
			var size: Vector2 = ex.companion.body_size
			probe.partner = Rect2(ex.companion.position-Vector2(size.x*.5,size.y),size)
			var clear: bool = ex.companion.visible and probe.partner.has_area()
			for n in range(1,36):
				probe.reset(p)
				scene.artist.draw(probe,id,p,n/6.,hero)
				clear = clear and not probe.partner_hidden
			_check(clear,tag+" 入场伙伴与演出主体分开")
			for dt in [.55,1.55,1.2,1.7,.92]:
				scene.tick(dt,ex.player.position)
				await process_frame
				_check(scene.visible and ex._active and scene.at==p,tag+" 不锁输入且不跟随玩家")
				_check(scene.artist._c==null,tag+" 不保留地图引用")
				var dir := Vector2.RIGHT if ex.player.position==p else Vector2.LEFT
				var target := ex.player.position+dir*4
				ex._advance(dir,4./Explorer.MOVE_SPEED)
				_check(ex.player.position.distance_to(target)<.01 and scene.at==p,tag+" 实际移动")
			scene.tick(.1,ex.player.position)
			var wanted := []
			for hit in Player.CUES[id]: wanted.append(hit[1])
			_check(heard==wanted,tag+" 跳帧仍按节拍各发一次")
			_check(scene.is_queued_for_deletion() and not scene.visible and flags.is_empty(),tag+" 到时退出且进度不变")
			await process_frame
			_check(not is_instance_valid(scene),tag+" 已释放")
			heard.clear()
			scene = Player.new()
			ex.town.add_child(scene)
			scene.cue.connect(func(key: String): heard.append(key))
			scene.begin(id,ex.player.position,hero)
			scene.tick(4.95,p+Vector2(176,0))
			_check(heard.is_empty() and ex._active,tag+" 走远后无残留声响")
			scene.finish()
			await process_frame
			_check(not is_instance_valid(scene) and ex._active,tag+" 中途结束可继续行走")
	ex.free()


# 可选的源码预览。headless 不回读显卡，按记录的绘图指令合成底图小样，不包含动态 NPC 和 UI。
var sprites := {}


func _read(path: String) -> Image:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	image.convert(Image.FORMAT_RGBA8)
	return image


func _atlas() -> void:
	# 可复现的小图集只输出至专项隔离目录。大图直接最近邻缩到二十多像素时眼睛容易闪烁。
	var folder := OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if folder!=ProjectSettings.globalize_path("res://../.tools/runtime-p23-04").simplify_path():
		_check(false,"只允许专项目录")
		return
	var sheet := Image.create_empty(400,144,false,Image.FORMAT_RGBA8)
	var entries := {"ex07":27,"ex39":26,"ex17":26,"ex33":23,"ex28":24,"ex34":22,"ex48":30,"bay06":26,"bay03":27,"bay08":25}
	var i := 0
	for id in entries:
		var src := preload("res://art/duel/roster.gd").texture(id+"_0") as AtlasTexture
		var cut := _read(src.atlas.resource_path).get_region(Rect2i(src.region))
		var sz := Vector2i((src.get_size()*minf(entries[id]/float(src.get_height()),36./src.get_width())).round())*2
		cut.fix_alpha_edges()
		cut.resize(sz.x,sz.y,Image.INTERPOLATE_LANCZOS)
		var at := Vector2i(i%5*80+3,floori(i/5.)*72+3)
		sheet.blit_rect(cut,Rect2i(Vector2i.ZERO,sz),at)
		print('    "%s":Rect2(%d,%d,%d,%d),'%[id,at.x,at.y,sz.x,sz.y])
		i+=1
	_check(sheet.save_png(folder.path_join("cast.png"))==OK,"小图集写入")


func _stamp(img: Image, at: Vector2, entry: Array) -> void:
	var m: Transform2D = entry[0]
	m.origin -= at
	m = m.scaled(Vector2(2,2))
	var inv := m.affine_inverse()
	var tint: Color = entry[1]
	var d: Array = entry[2]
	var bounds: Rect2
	var actor: Image
	match d[0]:
		"box": bounds=d[1]
		"disc": bounds=Rect2(d[1],Vector2.ZERO).grow(d[2])
		"line": bounds=Rect2(d[1],d[2]-d[1]).abs().grow(d[3]*.5)
		"actor":
			bounds=d[1]
			var tex: AtlasTexture = d[2]
			if not sprites.has(tex):
				sprites[tex] = _read(Roads.SHEET).get_region(Rect2i(tex.region))
			actor=sprites[tex]
	var region := Rect2i((m*bounds).grow(1)).intersection(Rect2i(Vector2i.ZERO,img.get_size()))
	for y in range(region.position.y,region.end.y):
		for x in range(region.position.x,region.end.x):
			var p := inv*(Vector2(x,y)+Vector2(.5,.5))
			var color := tint
			match d[0]:
				"box":
					if not bounds.has_point(p): continue
				"disc":
					if p.distance_to(d[1])>d[2]: continue
				"line":
					if p.distance_to(Geometry2D.get_closest_point_to_segment(p,d[1],d[2]))>d[3]*.5: continue
				"actor":
					if not bounds.has_point(p): continue
					var uv := (p-bounds.position)/bounds.size
					color *= actor.get_pixelv(Vector2i(uv*Vector2(actor.get_size())))
			img.set_pixel(x,y,img.get_pixel(x,y).blend(color))


func _preview() -> void:
	var folder := OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	if folder!=ProjectSettings.globalize_path("res://../.tools/runtime-p23-04").simplify_path():
		_check(false,"预览仅写入专项隔离目录")
		return
	var roads := Roads.new()
	var recorder := Capture.new()
	var hero := _read("res://art/a1.png").get_region(Rect2i(0,0,48,48))
	hero.resize(96,96,Image.INTERPOLATE_NEAREST)
	var frame := Vector2i(212,116)
	var offset := Vector2i(106,79)
	for page in 2:
		var sheet := Image.create_empty(8*frame.x,14*frame.y,false,Image.FORMAT_RGBA8)
		for i in 7:
			var index := page*7+i
			var id: String = Zones[index]
			var feet: Vector2 = START[index]
			var path := "res://world/"
			if id in ["train","pump","grid"]: path="res://art/isle/"
			if id in ["rust","loft","mine","dock"]: path="res://art/ridge/"
			if id in ["flats","mangrove","coral"]: path="res://art/bay/"
			var origin := Vector2i(feet)-offset
			var bg := _read(path+id+".png").get_region(Rect2i(origin,frame))
			bg.resize(frame.x*2,frame.y*2,Image.INTERPOLATE_NEAREST)
			for j in 4:
				var sample := bg.duplicate() as Image
				recorder.reset(feet)
				roads.draw(recorder,id,feet,[.86,1.93,3.63,4.79][j],"a1")
				for entry in recorder.ink: _stamp(sample,Vector2(origin),entry)
				sample.blend_rect(hero,Rect2i(0,0,96,96),(offset-Vector2i(24,46))*2)
				sheet.blit_rect(sample,Rect2i(Vector2i.ZERO,frame*2),frame*Vector2i(j,i)*2)
		_check(sheet.save_png(folder.path_join("roads-%d.png"%(page+1)))==OK,"保存预览")
