extends SceneTree
## 只需 battle/show_fx*.gd。无窗口运行，不依赖贴图、战斗状态或存档。
const FX = preload("res://battle/show_fx.gd")
const Ink = preload("res://battle/show_fx_ink.gd")
const IDS := ["ember_2", "reed_2", "crag_2", "ray_2", "ex18"]
const ORIGIN := Vector2(300, 340)
const TARGET := Vector2(950, 320)

# 替换最后一条 draw_rect，直接统计经过裁切、映射与透明度调整的像素指令。
class Probe:
	extends "res://battle/show_fx_ink.gd"
	var count := 0
	var fingerprint := 1
	var valid := true
	var contact := false
	var brightness := 0
	var max_alpha := 0.0
	var near_target: Rect2i
	var sample := Color.TRANSPARENT
	var found := false

	func _emit(x: int, y: int, w: int, h: int, color: Color) -> void:
		count += 1
		if w <= 0 or h <= 0 or x < 0 or y < 0 or x+w > COLS or y+h > ROWS:
			valid = false
		if not (color.a > 0.0 and color.a <= 1.0): valid = false
		max_alpha = maxf(max_alpha,color.a)
		if color.r > .78 and color.g > .78 and color.b > .60 and color.a > .75:
			brightness += w*h
		var left := COLS-x-w if flip else x
		if (not contact or sample.a > 0) and color.a > .25:
			if near_target.intersects(Rect2i(LEFT+left*STEP,TOP+y*STEP,w*STEP,h*STEP)):
				if color.a > .4: contact = true
				if sample.a > 0 and Color(color,1.0) == sample: found = true
		# 消除镜像后比较位置、形状、色彩和顺序。命中停顿时整张图应完全一致。
		var pos := left + y*512 + w*65536 + h*33554432
		fingerprint = ((fingerprint*31 + pos)*31 + color.to_rgba32()) & 0x7fffffff


var checks := 0
var failures := 0
var frames := 0
var peak := 0
var light := 0
var draws := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	if failures < 12: push_error(message)


func _frame(art: String, p: float, damage := 54, side := 0, source := ORIGIN, target := TARGET, area := Rect2i(), pigment := Color.TRANSPARENT) -> Probe:
	var probe := Probe.new(null,side)
	probe.near_target = area if area.has_area() else Rect2i(Vector2i(target)-Vector2i(24,24),Vector2i(48,48))
	probe.sample = pigment
	if side == 1:
		source.x = 1280-source.x
		target.x = 1280-target.x
	FX.compose(probe,art,p,source,target,damage)
	frames += 1
	peak = maxi(peak,probe.count)
	light = maxi(light,probe.brightness)
	_check(probe.valid,"%s %.4f 绘制越界或透明度非法" % [art,p])
	return probe


func _scope() -> void:
	_check(FX.ARTS == IDS and FX.HIT == 0.42,"样板名单或命中时间变更")
	for art in ["","ember","ember_1","ray","crag_1","reed_1","ex18_1","ex17","warden"]:
		_check(_frame(art,.42).count == 0,"不在名单的美术编号 " + art)
	# 独立验证最坏放大、震动和取整余量，不读取游戏相机或改变其矩阵。
	var top_left := Vector2(Ink.LEFT,Ink.TOP)
	var bottom_right := top_left+Vector2(Ink.COLS,Ink.ROWS)*Ink.STEP
	for x in [422,450,830,858]:
		var offset := Vector2(x,325)*(1.0-1.104)
		var low := top_left*1.104+offset-Vector2(8.5,4.5)
		var high := bottom_right*1.104+offset+Vector2(8.5,4.5)
		_check(low.x >= 0 and low.y >= 136 and high.x <= 1280 and high.y <= 498,"镜头余量不足")


func _timeline(art: String) -> int:
	for p in [-.01,0.0,1.0,1.01,NAN,INF]:
		_check(_frame(art,p).count == 0,art+" 非法进度或首尾有残留")
	var hit := _frame(art,.42)
	_check(hit.contact,art+" 命中帧没有覆盖目标中心")
	for i in 101:
		var p := i*.01
		var main := _frame(art,p)
		var other := _frame(art,p,54,1)
		_check(main.count == other.count and main.fingerprint == other.fingerprint,art+" 左右不对称 "+str(i))
		if i >= 6 and i <= 80:
			_check(main.count > 0,art+" 中途空帧 "+str(i))
		if i%5 == 0 or i == 42:
			var miss := _frame(art,p,0)
			_check(miss.max_alpha <= .681 and (p < .42 or miss.count == 0),art+" 零伤害出现重击")
			if i == 30: _check(miss.count > 0 and not miss.contact,art+" 零伤害前摇异常")
	_check(_frame(art,.42,-1).count == 0,art+" 负伤害出现命中效果")
	_check(_frame(art,.42).fingerprint == hit.fingerprint,art+" 重播未复位")
	_check(_frame(art,.42,1).fingerprint != _frame(art,.42,100).fingerprint,art+" 强度未变化")
	for p in [.10,.21,.33,.41,.42,.48,.59,.70,.82]:
		var u := smoothstep(.125,.42,p)-smoothstep(.47,.89,p)
		var moving := ORIGIN.lerp(Vector2(752,318),u)
		moving.y -= 65*sin(PI*clampf((p-.083)/.341,0,1))
		var rush := _frame(art,p,77,0,moving,Vector2(976,318))
		if p == .42: _check(rush.contact,art+" 移动施术者导致落点漂移")
		_frame(art,p,100,1,ORIGIN,Vector2(1108,209))
		_frame(art,p,100,0,Vector2(115,461),Vector2(1259,148))
		_frame(art,p,10,1,TARGET,TARGET)
	return hit.fingerprint


func _marked(art: String, p: float, area: Rect2i, pigment: Color) -> bool:
	return _frame(art,p,54,0,ORIGIN,TARGET,area,pigment).found


func _accents() -> void:
	# 特定时间和位置采样。仅覆盖目标中心无法证明三段气刃、回响与地面残留出现。
	_check(_marked("ember_2",.62,Rect2i(580,385,225,48),FX.FIRE[2]),"冲刺后缺少沿路余火")
	for i in 3:
		var center := Vector2i(TARGET) + Vector2i(12,17)*(i-1)
		var area := Rect2i(center-Vector2i(4,4),Vector2i(8,8))
		var strike := .42+i*.094
		_check(not _marked("reed_2",strike-.02,area,FX.FIRE[3]),"气刃金色爆点过早 "+str(i))
		_check(_marked("reed_2",strike+.001,area,FX.FIRE[3]),"缺少气刃分段爆点 "+str(i))
	_check(_marked("crag_2",.30,Rect2i(770,165,182,96),FX.STONE[4]),"白礁缺少上抛石顶")
	for x in [780,1040]:
		_check(_marked("crag_2",.58,Rect2i(x,280,80,120),FX.STONE[2]),"白礁缺少分裂石柱")
	for y in [246,384]:
		_check(_marked("ray_2",.41,Rect2i(514,y-19,43,38),FX.TIDE[2]),"浪纱缺少上下分流")
	_check(_marked("ray_2",.76,Rect2i(750,383,340,78),FX.TIDE[1]),"浪纱缺少落水波纹")
	for age in [.0,.41,.53,.62]:
		var charge := _marked("ex18",.42+age*.58,Rect2i(900,181,110,90),FX.BOLT[2])
		_check(charge == (age != .53),"落雷主击和两道余电的节奏异常 "+str(age))


func _paint_sample(canvas: Node2D) -> void:
	for art in IDS:
		FX.paint(canvas,art,.42,ORIGIN,TARGET,0,54)
		FX.paint(canvas,art,.34,TARGET,ORIGIN,1,0)
		draws += 2


func _run() -> void:
	_scope()
	var styles := {}
	for art in IDS:
		styles[_timeline(art)] = true
	_accents()
	_check(styles.size() == 5,"五种命中效果应各自独立")
	_check(peak < 4200,"单帧矩形提交超出预算")
	_check(light < Ink.COLS*Ink.ROWS*.14,"亮色高光面积过大")
	# 真正的 CanvasItem 回调覆盖公开入口，统计探针另走相同的 compose。
	var canvas := Node2D.new()
	canvas.draw.connect(_paint_sample.bind(canvas),CONNECT_ONE_SHOT)
	root.add_child(canvas)
	canvas.queue_redraw()
	await process_frame
	await process_frame
	_check(draws == 10,"公开入口未进入 CanvasItem 绘制回调")
	canvas.queue_free()
	print("P7_03 checks=%d errors=%d frames=%d peak_rects=%d peak_bright_cells=%d paint=%d" % [checks,failures,frames,peak,light,draws])
	quit(1 if failures else 0)
