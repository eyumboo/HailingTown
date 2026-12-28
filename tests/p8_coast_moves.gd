extends SceneTree
## 独立验证只需 battle/coast_moves.gd 和 battle/show_fx_ink.gd。
## 带渲染器运行并传入 -- --shots 时，另存一张四时点样张到 user:// 目录。
const FX = preload("res://battle/coast_moves.gd")
const IDS := ["tide","lamp","oat","spark"]
const A := Vector2(298,344)
const B := Vector2(976,318)
const HIT := 0.42


class Probe:
	extends "res://battle/show_fx_ink.gd"
	var commands := 0
	var fingerprint := 1
	var valid := true
	var bright := 0
	var max_alpha := 0.0
	var contact := false
	var area := Rect2i()
	var pigment := Color.TRANSPARENT
	var matched := false
	var target := Vector2.ZERO

	func _emit(x: int, y: int, w: int, h: int, color: Color) -> void:
		commands += 1
		if x<0 or x+w>COLS or y<0 or y+h>ROWS or w<=0 or h<=0: valid = false
		if not (color.a>0 and color.a<=1): valid = false
		if color.a>0.75 and color.r>0.78 and color.g>0.78 and color.b>0.60:
			bright += w*h
		max_alpha = maxf(max_alpha,color.a)
		var left := COLS-x-w if flip else x
		var rect := Rect2i(LEFT+left*STEP,TOP+y*STEP,w*STEP,h*STEP)
		if color.a>0.4 and rect.grow(4).has_point(Vector2i(target)): contact = true
		if area.has_area() and rect.intersects(area) and Color(color,1.0)==pigment and color.a>0.23:
			matched = true
		var signature := left+y*512+w*65536+h*33554432
		fingerprint = ((fingerprint*31+signature)*31+color.to_rgba32())&0x7fffffff


var checks := 0
var errors := 0
var frames := 0
var peak := 0
var high := 0
var painted := 0
var grid_font: SystemFont


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, desc: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors<=16: push_error(desc)


func _frame(id: String, p: float, damage:=55, side:=0, a:=A, b:=B,
		area:=Rect2i(), color:=Color.TRANSPARENT) -> Probe:
	var k := Probe.new(null,side)
	k.area = area
	k.pigment = color
	k.target = b
	FX.compose(k,id,p,k.local(a),k.local(b),damage)
	frames += 1
	peak = maxi(peak,k.commands)
	high = maxi(high,k.bright)
	_check(k.valid,"%s %.3f 越界或透明度异常" % [id,p])
	return k


func _sequence(id: String) -> int:
	for p in [-0.01,0.0,1.0,1.01,NAN,INF]:
		_check(_frame(id,p).commands==0,id+" 非活动区间有残留")
	_check(_frame(id,0.15,55,0,Vector2(INF,0)).commands==0,id+" 非法起点")
	_check(_frame(id,0.45,55,0,A,Vector2(0,NAN)).commands==0,id+" 非法终点")
	var hit := _frame(id,HIT)
	_check(hit.contact,id+" 命中帧偏离目标中心")
	_check(_frame(id,HIT,1).fingerprint!=_frame(id,HIT,90).fingerprint,id+" 伤害未改变命中强度")
	for i in 101:
		var p := i*0.01
		var left := _frame(id,p)
		var right := _frame(id,p,55,1)
		_check(left.fingerprint==right.fingerprint and left.commands==right.commands,id+" 未镜像 "+str(i))
		if i>=6 and i<=80:
			_check(left.commands>0,id+" 中途空帧 "+str(i))
		if i%5==0 or i==42:
			var miss := _frame(id,p,0)
			_check(miss.max_alpha<=0.681 and (p<HIT or miss.commands==0),id+" 零伤害仍有命中")
			if i==30: _check(miss.commands>0 and not miss.contact,id+" 零伤害前摇异常")
	for p in [0.06,0.19,0.30,0.39,HIT,0.47,0.59,0.69,0.77,0.85]:
		var x := smoothstep(0.13,0.42,p)-smoothstep(0.49,0.9,p)
		var rush := _frame(id,p,91,0,A.lerp(Vector2(797,301),x))
		if p==HIT: _check(rush.contact,id+" 近身时落点偏移")
		_frame(id,p,109,1,Vector2(125,462),Vector2(1198,129))
		_frame(id,p,32,0,B,B)
	_check(_frame(id,HIT,-5).commands==0,id+" 非正伤害残留")
	_check(_frame(id,HIT).fingerprint==hit.fingerprint,id+" 停顿、回放结果变化")
	return hit.fingerprint


func _mark(id: String, p: float, rect: Rect2i, color: Color) -> bool:
	return _frame(id,p,55,0,A,B,rect,color).matched


func _accents() -> void:
	_check(_mark("tide",0.15,Rect2i(323,308,105,94),FX.PEARL[2]),"缺少贝扇")
	_check(_mark("tide",0.64,Rect2i(578,174,147,91),FX.PEARL[2]),"珠心未沿高处回流")
	_check(_mark("tide",0.86,Rect2i(194,293,234,113),FX.SEA[3]),"缺少回血波纹")
	_check(_mark("lamp",0.18,Rect2i(335,228,104,97),FX.LENS[2]),"螺旋透镜未点亮")
	_check(_mark("lamp",0.39,Rect2i(560,297,154,47),FX.LENS[4]),"白炽束缺少聚光")
	_check(_mark("oat",0.39,Rect2i(542,244,229,121),FX.EAR[3]),"缺少麦浪")
	_check(_mark("oat",0.8,Rect2i(315,222,152,189),FX.FIELD[3]),"麦盾未回到出手方")
	_check(_mark("spark",0.18,Rect2i(261,254,161,136),FX.POLE[2]),"磁极未聚拢")
	_check(_mark("spark",0.39,Rect2i(500,263,182,120),FX.POLE[3]),"磁轨缺少双极")
	_check(_mark("spark",0.79,Rect2i(810,343,342,125),FX.IRON[0]),"铁砂未回落")


func _draw_api(canvas: Node2D) -> void:
	for id in IDS:
		FX.paint(canvas,id,HIT,A,B,0,55)
		FX.paint(canvas,id,0.34,B,A,1,0)
		painted += 2


func _render_grid(node: Node2D) -> void:
	var labels := ["贝心回潮","灯壳聚焰","穗浪护身","磁砂蹬射"]
	var font := grid_font
	node.draw_rect(Rect2(0,0,2182,842),Color("091b2b"))
	for col in 4:
		var px := 164+col*502
		var caption: String = ["起势   14%","出手   36%","命中   42%","余势   66%"][col]
		node.draw_string(font,Vector2(px,48),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("e5f5ff"))
	for row in 4:
		var y := 69+row*191
		node.draw_string(font,Vector2(18,y+75),labels[row],HORIZONTAL_ALIGNMENT_LEFT,-1,27,Color("eafcff"))
		node.draw_string(font,Vector2(19,y+108),IDS[row],HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("adcce6"))
		for col in 4:
			var top := Vector2(162+col*502,y)
			node.draw_rect(Rect2(top,Vector2(492,170)),Color("19415a"))
			var scale := 0.44
			node.draw_set_transform_matrix(Transform2D(0,Vector2.ONE*scale,0,top-Vector2(78,121)*scale))
			for pos in [A,B]:
				node.draw_circle(pos,60,Color("15354a"))
				node.draw_arc(pos,60,0,TAU,48,Color("527084"),2)
				node.draw_line(pos-Vector2(9,0),pos+Vector2(9,0),Color("7397ac"),3)
				node.draw_line(pos-Vector2(0,9),pos+Vector2(0,9),Color("7397ac"),3)
			FX.paint(node,IDS[row],[0.14,0.36,HIT,0.66][col],A,B,0,68)
			node.draw_set_transform_matrix(Transform2D.IDENTITY)


func _preview() -> void:
	var stage := SubViewport.new()
	grid_font = SystemFont.new()
	grid_font.font_names = PackedStringArray(["Microsoft YaHei","PingFang SC","Noto Sans CJK SC","Arial"])
	stage.size = Vector2i(2182,842)
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var canvas := Node2D.new()
	root.add_child(stage)
	stage.add_child(canvas)
	canvas.draw.connect(_render_grid.bind(canvas))
	canvas.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var path := "user://p8-coast-moves.png"
	var image := stage.get_texture().get_image()
	_check(image!=null and image.save_png(path)==OK,"样张写入失败")
	print("P8_COAST_PREVIEW ",ProjectSettings.globalize_path(path))
	stage.queue_free()


func _run() -> void:
	_check(FX.FAMILIES==IDS and FX.HIT==HIT,"家族或命中进度有误")
	for other in ["","ember","lamp_2","oat_1","ex18","crag","ray","spark_2"]:
		_check(_frame(other,HIT).commands==0,"家族越界 "+other)
	var styles := {}
	for id in IDS:
		styles[_sequence(id)] = true
	_accents()
	_check(styles.size()==IDS.size(),"四族命中帧重复")
	_check(peak<4200,"单帧像素矩形提交超出参考预算")
	_check(high<Probe.COLS*Probe.ROWS*0.14,"高亮色块覆盖过大")
	var api := Node2D.new()
	api.draw.connect(_draw_api.bind(api),CONNECT_ONE_SHOT)
	root.add_child(api)
	api.queue_redraw()
	await process_frame
	await process_frame
	_check(painted==8,"公开入口未绘制")
	api.queue_free()
	if "--shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		await _preview()
	print("P8_COAST_MOVES checks=%d errors=%d frames=%d peak_rects=%d peak_bright_cells=%d paint=%d" % [checks,errors,frames,peak,high,painted])
	quit(1 if errors else 0)
