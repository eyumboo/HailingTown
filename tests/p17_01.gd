extends SceneTree
## 只创建自绘控件，不启动主场景。--shots 使用可渲染的隔离实例，将关键帧存到 user://samples。
const FX := preload("res://art/ultimate/ultimate_fx.gd")
const Roster := preload("res://art/duel/roster.gd")
const Habitats := preload("res://core/habitats.gd")
const Ultimate := preload("res://battle/ultimate.gd")
const Book := preload("res://art/ultimate/folio.gd")
const STAGE := preload("res://ui/hills.png")
const FRAMES := [0.0,.065,.104,.194,.268,.369,.427,.483,.541,.59,.614,.64,.688,.762,.864,.96,1.0]
var checks := 0
var errors := 0
var shots := false


class Board:
	extends Control
	var id := "ember"
	var art := "ember_2"
	var side := 0
	var p := 0.0
	var small := false
	var serial := 0

	func _stand(tex: Texture2D, foot: Vector2, mirror: bool) -> Vector2:
		var dim := tex.get_size()
		dim = (dim*minf(264/dim.x,221/dim.y)).round()
		var pos := foot-Vector2(0,dim.y*.5)
		draw_set_transform(pos,0,Vector2(-1 if mirror else 1,1))
		draw_texture_rect(tex,Rect2(-dim*.5,dim),false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		return pos

	func _draw() -> void:
		serial += 1
		draw_texture_rect(STAGE,Rect2(0,-36,1280,720),false)
		var hero := Vector2(298,464)
		var rival := Vector2(976,427)
		var src := _stand(Roster.texture(art),hero if not side else rival,art.begins_with("ex")!=(side==1))
		var dst := _stand(Roster.texture("crag_2"),rival if not side else hero,side==1)
		FX.paint(self,id,p,side,src,dst,small)
		draw_rect(Rect2(0,0,1280,127),Color("0a253ae8"))
		draw_rect(Rect2(0,508,1280,212),Color("0a253ae8"))
		if not small: FX.cutin(self,id,p,side)


var board: Board


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors<=10: push_error("P17_01 "+label)


func _initialize() -> void:
	shots = "--shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	if shots: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://samples"))
	_run.call_deferred()


func _frame(p: float, label: String) -> Image:
	var last := board.serial
	board.p=p
	board.queue_redraw()
	if shots:
		await RenderingServer.frame_post_draw
	else:
		await process_frame
		if board.serial==last: await process_frame
	_check(board.serial>last,label+" 画布更新")
	if not shots: return null
	var frame := root.get_texture().get_image()
	_check(frame!=null and frame.get_size()==Vector2i(1280,720),label+" 视口")
	return frame


func _diff(a: Image, b: Image, area: Rect2i) -> int:
	var changed := 0
	for y in range(area.position.y,area.end.y,8):
		for x in range(area.position.x,area.end.x,8):
			var delta := a.get_pixel(x,y)-b.get_pixel(x,y)
			if absf(delta.r)+absf(delta.g)+absf(delta.b)>.14: changed+=1
	return changed


var sheet: Image
var details: Image
var reversed: Image
var tag := "all"


func _add(img: Image, i: int, heading: bool, destination: int) -> void:
	var sample := img if heading else img.get_region(Rect2i(0,128,1280,379))
	sample.convert(Image.FORMAT_RGB8)
	sample.resize(512 if heading else 480,288 if heading else 142,Image.INTERPOLATE_BILINEAR)
	var offset := Vector2i(6+(i%2)*1004,6+int((i%10)/2)*294)
	if not heading: offset+=Vector2i(518,146*destination)
	sheet.blit_rect(sample,Rect2i(Vector2i.ZERO,sample.get_size()),offset)


func _review(img: Image, i: int, p: float) -> void:
	var strip := p==.104
	var sample := img.get_region(Rect2i(0,201 if strip else 0,1280,318 if strip else 720))
	sample.convert(Image.FORMAT_RGB8)
	sample.resize(356,88 if strip else 200,Image.INTERPOLATE_BILINEAR)
	var pos := Vector2i(2+(i%5)*360,2+int(i/5)*(92 if strip else 204))
	var board_image := details if strip else reversed
	board_image.blit_rect(sample,Rect2i(Vector2i.ZERO,sample.get_size()),pos)


func _run() -> void:
	board=Board.new()
	root.add_child(board)
	board.size=Vector2(1280,720)
	var ids := Habitats.IDS.duplicate()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			ids=Array(arg.trim_prefix("--only=").split(","))
			tag=ids[0]
	if tag=="all":
		_check(ids.size()==120 and Book.SCORE.size()==85 and Book.SCORE.has_all(range(89,121)) and FX.FILMS.size()==5,"总数")
		_check(not FX.available("warden") and not FX.available("ex99"),"无关物种不播放")
	if shots:
		details=Image.create(1800,ceili(ids.size()/5.0)*92,false,Image.FORMAT_RGB8)
		reversed=Image.create(1800,ceili(ids.size()/5.0)*204,false,Image.FORMAT_RGB8)
	var terms: Array[String]=[]
	for i in ids.size():
		board.id=ids[i]
		board.art=board.id if board.id.begins_with("ex") or board.id.begins_with("bay") or board.id.begins_with("sky") or board.id.begins_with("bud") or board.id.begins_with("sun") else board.id+"_2"
		var spec := Ultimate.info(board.id)
		_check(FX.available(board.id) and FX.available(board.art),board.id+" 接口")
		if not FX.available(board.id): continue
		_check(spec.name not in terms,board.id+" 招名重复")
		terms.append(spec.name)
		_check(Roster.texture(board.art) is AtlasTexture,board.art+" 有终形")
		if not FX.FILMS.has(board.id):
			var entry: Book=Book.get_film(board.id)
			_check(entry.title==spec.name and entry.art==board.art and entry.support==(spec.kind!="attack"),board.id+" 分镜绑定")
			_check(entry.joints.size()>=2 or entry.n in [51,52,55],board.id+" 关节")
			_check(0<entry.eye.x and entry.eye.x<1 and 0<entry.eye.y and entry.eye.y<1,board.id+" 取景中心")
		if shots and i%10==0:
			sheet=Image.create(2014,6+294*mini(5,ceili((ids.size()-i)/2.0)),false,Image.FORMAT_RGB8)
			sheet.fill(Color("081328"))
		for side in 2:
			board.side=side
			for mode in 2:
				board.small=mode==1
				var label := "%s-%d-%d"%[board.id,side,mode]
				var frames := FRAMES
				if shots:
					frames=[0.0,.256,.417,.64,1.0] if mode or side else [0.0,.104,.256,.417,.605,.64,.754,1.0]
				var ref: Image
				var panel: Image
				for t: float in frames:
					var image := await _frame(t,label)
					if not image: continue
					if t==0: ref=image
					if t==.256:
						panel=image
						var hidden := _diff(ref,panel,Rect2i(0,0,1280,112))
						_check(hidden==0 if mode else hidden>500,label+" HUD")
					if t==.417: _check(_diff(panel,image,Rect2i(0,0,1280,720))>(9 if mode else 1200),label+" 运动")
					if t==.64:
						var left: bool = (side==1)!=(spec.kind!="attack")
						var box := Rect2i(178 if left else 856,223,240,217)
						_check(_diff(ref,image,box)>42,label+" 实际落点")
						if mode and spec.kind!="attack":
							box.position.x=856 if left else 178
							_check(_diff(ref,image,box)==0,label+" 支援不碰对手")
					if t==1: _check(_diff(ref,image,Rect2i(0,0,1280,720))==0,label+" 结束原景")
					if not mode and ((side==0 and t==.104) or (side==1 and t==.417)): _review(image,i,t)
					if not side and not mode:
						if t==.256: _add(image.duplicate(),i,true,0)
						if t==.605 or t==.64: _add(image,i,false,0 if t==.605 else 1)
		if shots and (i%10==9 or i==ids.size()-1):
			var path := "user://samples/%s-%02d.png"%[tag,1+int(i/10)]
			_check(sheet.save_png(path)==OK,path)
			print("P17_01 ",ProjectSettings.globalize_path(path))
	if shots:
		_check(details.save_png("user://samples/"+tag+"-eyes.png")==OK,"特写检查")
		_check(reversed.save_png("user://samples/"+tag+"-mirror.png")==OK,"反方动作检查")
	print("P17_01 checks=%d errors=%d"%[checks,errors])
	quit(1 if errors else 0)
