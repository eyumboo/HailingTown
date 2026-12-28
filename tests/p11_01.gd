extends SceneTree
## 海铃镇 0.2.4 图集验收。独立运行，不创建旅程，不写玩家存档。
const Life = preload("res://art/life/sprites.gd")
const Gear = preload("res://core/gear.gd")
const GEAR_ORDER := [
	"fang","lens","feather","vest","veil","stone","pin","scale","ring","glove",
	"plate","conch","ember","bell","thorn","anchor","spike","bud","fin","pearl",
]
const PROPS := ["chest","bottle","burrow","ore","buoy","tablet","herb","shell"]
var checks := 0
var errors := 0
var sheets := {}
var images := {}
var rects := {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	push_error("P11_01 "+label)


func _check_image(piece: AtlasTexture, key: String) -> void:
	var atlas := piece.atlas
	if not images.has(atlas):
		var bitmap := atlas.get_image()
		_check(bitmap != null and not bitmap.is_empty(),key+" 图集可读")
		if bitmap == null: return
		_check(bitmap.has_mipmaps(),key+" 缩小纹理")
		_check(bitmap.detect_alpha()!=Image.ALPHA_NONE,key+" 透明通道")
		images[atlas] = bitmap
	var image: Image = images[atlas]
	var r := Rect2i(piece.region)
	var lo := r.end
	var hi := r.position
	var solid := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var a := image.get_pixel(x,y).a8
			if a<4: continue
			if a>=224: solid+=1
			lo.x = mini(lo.x,x)
			lo.y = mini(lo.y,y)
			hi.x = maxi(hi.x,x)
			hi.y = maxi(hi.y,y)
	var top_left := lo-r.position
	var bottom_right := r.end-hi-Vector2i.ONE
	_check(solid>r.get_area()*.20,key+" 主体面积")
	for gap in [top_left.x,top_left.y,bottom_right.x,bottom_right.y]:
		_check(gap>=2 and gap<=8,key+" 透明留边 "+str(gap))


func _check_piece(texture: Texture2D, again: Texture2D, key: String, sheet: String, index: int, columns: int) -> void:
	_check(texture is AtlasTexture and texture==again,key+" 有效且复用")
	if not texture is AtlasTexture: return
	var part := texture as AtlasTexture
	_check(part.filter_clip and part.margin==Rect2(),key+" 防串色")
	_check(part.get_size()==part.region.size and part.region.has_area(),key+" 正确尺寸")
	var atlas := part.atlas
	if not sheets.has(sheet): sheets[sheet]=atlas
	_check(sheets[sheet]==atlas,key+" 共享图集")
	var bounds := Rect2(Vector2.ZERO,atlas.get_size())
	_check(bounds.encloses(part.region),key+" 边界")
	if not bounds.encloses(part.region): return
	var center := part.region.get_center()/bounds.size
	_check(int(center.x*columns)==index%columns and int(center.y*2)==floori(index/float(columns)),key+" 索引位置")
	if not rects.has(atlas): rects[atlas]=[]
	for prev in rects[atlas]:
		_check(not part.region.intersects(prev),key+" 取区互斥")
	rects[atlas].append(part.region)
	if sheet=="people":
		_check(part.get_height()>=230 and part.get_width()<part.get_height(),key+" 全身像")
		for height in [83,230]:
			var width: float = height*part.region.size.x/part.region.size.y
			_check(width>=height*.37 and width<=height*.75,key+" 显示比例 "+str(height))
	else:
		_check(mini(part.get_width(),part.get_height())>=196,key+" 图标分辨率")
	_check_image(part,key)


# 可选的实机缩放检查。上行五人用于对话，中行十人用于地图，两页各十件装备。
class Board:
	extends Control
	var page := 0
	var count := 0
	func _place(tex: Texture2D, at: Vector2, dim: Vector2, feet := false) -> void:
		if not tex: return
		var fit := dim/tex.get_size()
		var size_px := (tex.get_size()*minf(fit.x,fit.y)).round()
		var origin := at-size_px*Vector2(.5,1 if feet else .5)
		draw_texture_rect(tex,Rect2(origin.round(),size_px),false)
		count+=1
	func _draw() -> void:
		count=0
		draw_rect(Rect2(0,0,1280,720),Color("13354a"))
		draw_rect(Rect2(0,0,1280,270),Color("fef9e9"))
		draw_rect(Rect2(0,270,1280,116),Color("73ae94"))
		for i in 5: _place(Life.person(page*5+i),Vector2(128+256*i,250),Vector2(202,230),true)
		for i in 10:
			_place(Life.person(i),Vector2(64+128*i,370),Vector2(100,83),true)
			_place(Life.item(page*10+i),Vector2(64+128*i,459),Vector2(98,98))
			_place(Life.item(page*10+i),Vector2(64+128*i,543),Vector2(40,40))
		for i in PROPS.size():
			_place(Life.prop(PROPS[i]),Vector2(80+160*i,643),Vector2(90,90))
			_place(Life.prop(PROPS[i]),Vector2(139+160*i,680),Vector2(38,38))


func _run() -> void:
	_check(Gear.IDS.slice(0,26)==GEAR_ORDER+["coil","boots","shade","valve","axle","surge"],"装备固定顺序")
	for i in 10:
		_check_piece(Life.person(i),Life.person(i),"居民 %d"%i,"people",i,5)
	for i in 20:
		var id: String=GEAR_ORDER[i]
		_check(Gear.index(id)==i and Gear.DATA.has(id),id+" 对应装备表")
		_check_piece(Life.item(i),Life.item(i),id,"gear_basic" if i<10 else "gear_rare",i%10,5)
	for i in PROPS.size():
		var id: String=PROPS[i]
		_check_piece(Life.prop(id),Life.prop(id),id,"finds",i,4)
	_check(images.size()==4 and sheets.size()==4,"四张母图")
	for i in [-1,10,100]: _check(Life.person(i)==null,"居民越界")
	for i in [-1,20,999]: _check(Life.item(i)==null,"装备越界")
	for id in ["","invalid","../"]: _check(Life.prop(id)==null,"物件名异常")
	var board := Board.new()
	board.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	root.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 2:
		board.page=i
		board.count=0
		board.queue_redraw()
		await process_frame
		await process_frame
		_check(board.count==51,"缩放预览 %d"%i)
		if "--life-preview" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			_check(img.save_png("user://life-%d.png"%i)==OK,"预览截图")
	board.queue_free()
	await process_frame
	print("P11_01 checks=%d errors=%d"%[checks,errors])
	quit(1 if errors else 0)
