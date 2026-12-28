extends SceneTree
## 只创建自绘控件，不启动主场景。--shots 使用可渲染的隔离实例，将关键帧存到 user://samples。
const FX := preload("res://art/ultimate/ultimate_fx.gd")
const Roster := preload("res://art/duel/roster.gd")
const IDS := ["ember","tide","ex18","ex44","ex45"]
const ARTS := ["ember_2","tide_2","ex18","ex44","ex45"]
const STAGE := preload("res://ui/hills.png")
const FRAMES := [0,.055,.083,.104,.121,.136,.158,.196,.235,.273,.32,.368,.417,.467,.505,.536,.553,.579,.605,.633,.64,.655,.683,.724,.761,.816,.871,.93,.967,1.0]
const POSES := [235,320,235,235,417]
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
	if errors<=10: push_error("P16_01 "+label)


func _initialize() -> void:
	shots = "--shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	if shots: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://samples"))
	_run.call_deferred()


func _frame(p: float, label: String) -> Image:
	var old := board.serial
	board.p=p
	board.queue_redraw()
	await process_frame
	await process_frame
	_check(board.serial>old,label+" 画布未更新")
	if not shots: return null
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image!=null and image.get_size()==Vector2i(1280,720),label+" 视口")
	if image==null: return null
	var file := "user://samples/%s-%03d.png"%[label,roundi(p*1000)]
	_check(image.save_png(file)==OK,file)
	return image


func _diff(a: Image, b: Image, area: Rect2i) -> int:
	var changed := 0
	for y in range(area.position.y,area.end.y,8):
		for x in range(area.position.x,area.end.x,8):
			var delta := a.get_pixel(x,y)-b.get_pixel(x,y)
			if absf(delta.r)+absf(delta.g)+absf(delta.b)>.14: changed+=1
	return changed


# 从隔离视口实拍拼版。左为特写，右为接回场地和主命中，右列裁去模拟 HUD 的色带。
func _overview() -> void:
	var sheet := Image.create(1586,12+462*IDS.size(),false,Image.FORMAT_RGB8)
	sheet.fill(Color("091329"))
	for i in IDS.size():
		var y := 12+462*i
		for j in 3:
			var stamp: int = [POSES[i],605,640][j]
			var frame := Image.load_from_file("user://samples/%s-0-0-%03d.png"%[IDS[i],stamp])
			if not frame or frame.is_empty():
				_check(false,IDS[i]+" 关键帧缺失")
				return
			if j: frame=frame.get_region(Rect2i(0,128,1280,379))
			frame.convert(Image.FORMAT_RGB8)
			frame.resize(750 if j else 800,222 if j else 450,Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,frame.get_size()),Vector2i(12,y) if not j else Vector2i(824,y+228*(j-1)))
	_check(sheet.save_png("user://samples/overview.png")==OK,"分镜总览")


func _run() -> void:
	board=Board.new()
	root.add_child(board)
	board.size=Vector2(1280,720)
	for i in IDS.size():
		board.id=IDS[i]
		board.art=ARTS[i]
		_check(Roster.texture(board.art)!=null,board.art+" 缺少终形")
		for side in 2:
			board.side=side
			for mode in 2:
				board.small=mode==1
				var label := "%s-%d-%d"%[board.id,side,mode]
				var frames := FRAMES
				if shots:
					frames=[0.0,.235,.417,.64,.761,1.0] if side or mode else [0.0,.104,.158,.235,.32,.417,.467,.505,.553,.605,.64,.683,.761,.871,1.0]
				var ref: Image
				var close: Image
				var scene := Rect2i(0,0,1280,720)
				for t: float in frames:
					var image := await _frame(t,label)
					if not image: continue
					if t==0: ref=image
					if t==.235:
						close=image
						var hidden := _diff(ref,close,Rect2i(0,0,1280,112))
						_check(hidden==0 if mode else hidden>500,label+" 特写的界面覆盖")
					if t==.417:
						_check(_diff(close,image,scene)>(15 if mode else 1200),label+" 动作帧有变化")
					if t==.64:
						var left := (side==1)!=(board.id=="tide")
						var box := Rect2i(178 if left else 856,223,240,217)
						_check(_diff(ref,image,box)>45,label+" 主命中可见")
					if t==1: _check(_diff(ref,image,scene)==0,label+" 恢复场景")
	if shots:
		_overview()
		print("P16_01 ",ProjectSettings.globalize_path("user://samples"))
	print("P16_01 checks=%d errors=%d"%[checks,errors])
	quit(1 if errors else 0)
