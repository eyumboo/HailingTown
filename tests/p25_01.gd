extends SceneTree
## 只依赖场景与路网。-- --shots 另绘制三个房间的通行轮廓、站位和环境前后对照。
const Layout := preload("res://world/bloom/layout.gd")
const Scenery := preload("res://world/bloom/scenery.gd")
const KEYS := [
	["start","next","left","right","chest"],
	["start","next","left","right","chest","elite"],
	["start","boss","net","chest"]
]
const DONE := {"bloom_0_left":true,"bloom_0_right":true,"bloom_1_left":true,
	"bloom_1_right":true,"bloom_elite":true,"bloom_boss":true,"bloom_net":true}
const OFF_PATH := [
	[Vector2(304,487),Vector2(764,422),Vector2(840,240)],
	[Vector2(635,425),Vector2(359,313),Vector2(868,355)],
	[Vector2(1088,350),Vector2(633,184),Vector2(353,578)]
]
var checks := 0
var errors := 0
var pairs := 0
var samples := 0
var shots := false
var canvas := Node2D.new()
var room := 0
var moment := 0.
var marks := {}
var diagnostics := false
var frame_count := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(test: bool, label: String) -> void:
	checks += 1
	if test: return
	errors += 1
	if errors<20: push_error("P25_01 "+label)


func _clear(a: Vector2, route: PackedVector2Array, step: float) -> bool:
	if route.is_empty(): return false
	for b in route:
		while not a.is_equal_approx(b):
			a = a.move_toward(b,step)
			if not Layout.walkable(room,a): return false
	return true


func _routes() -> void:
	var sites := Layout.sites(room)
	var label := "R%d "%room
	_ok(sites.size()==KEYS[room].size() and sites.has_all(KEYS[room]),label+"keys")
	var backup := Layout.sites(room)
	backup.clear()
	_ok(Layout.sites(room)==sites,label+"independent")
	for a: String in sites:
		var p: Vector2 = sites[a]
		_ok(Rect2(100,120,1080,496).has_point(p) and Layout.walkable(room,p),label+a)
		for b: String in sites:
			if a==b: continue
			var q: Vector2 = sites[b]
			var route := Layout.path(room,p,q)
			var name := label+a+" -> "+b
			_ok(q.distance_to(p)>2.*74.,name+" interaction clearance")
			_ok(not route.is_empty() and route[-1]==q and _clear(p,route,.7),name+" continuous")
			_ok(_clear(p,route,3.),name+" trip stride")
			pairs += 1
	for point: Vector2 in OFF_PATH[room]:
		_ok(not Layout.walkable(room,point),label+"landmarks "+str(point))
		var route := Layout.path(room,sites.start,point)
		_ok(_clear(sites.start,route,2.2),label+"edge approach "+str(point))
	for dir: Vector2 in [Vector2.DOWN,Vector2.DOWN.rotated(.63),Vector2.RIGHT,Vector2.UP]:
		var p: Vector2 = sites.start
		for step in 100:
			var q := Layout.slide(room,p,dir*3.)
			if not Layout.walkable(room,q) or p.distance_to(q)>3.01:
				_ok(false,label+"slide")
				break
			p=q
		_ok(p.y<=618.,label+"south band")
		if dir.x<0: _ok(p.x<sites.start.x-48.,label+"moves along wall")
	if room==1:
		var p := Layout.slide(room,sites.start,Vector2.UP*540.)
		_ok(p.y>500. and p.y<545.,label+"no jump over pit")
		for site: String in ["left","right"]:
			var route := Layout.path(room,sites[site],sites.elite)
			var local_loop := route.size()>=2
			for q in route:
				if q.y>395. or (site=="left" and q.x>680.) or (site=="right" and q.x<597.):
					local_loop = false
			_ok(local_loop,label+site+" upper loop")


# 对每个折角、边中点和固定随机点连续点击，穿插斜推到墙边。复现运行时非整数脚步。
func _edges(rng: RandomNumberGenerator) -> void:
	var p: Vector2 = Layout.sites(room).start
	var contours: Array = [Layout._floor[room]]
	if room==1: contours.append(Layout._well)
	var clicks := PackedVector2Array()
	for bank: PackedVector2Array in contours:
		for i in bank.size():
			clicks.append(bank[i])
			clicks.append(bank[i].lerp(bank[i-1],.5))
	for i in 130:
		clicks.append(Vector2(rng.randf_range(0,1280),rng.randf_range(0,720)))
	for click in clicks:
		samples += 1
		var route := Layout.path(room,p,click)
		_ok(not route.is_empty(),"path %d %s -> %s"%[room,p,click])
		if route.is_empty(): continue
		if Layout.walkable(room,click):
			_ok(route[-1].is_equal_approx(click),"exact target")
		else:
			var dist := INF
			for bank: PackedVector2Array in contours:
				for i in bank.size():
					var q := Geometry2D.get_closest_point_to_segment(click,bank[i-1],bank[i])
					dist = minf(dist,click.distance_to(q))
			_ok(click.distance_to(route[-1])<=dist+2.1,"nearest bank "+str(click))
		var safe := true
		for target in route:
			while not p.is_equal_approx(target):
				p = p.move_toward(target,rng.randf_range(.4,3.))
				if not Layout.walkable(room,p): safe = false
			p = target
		_ok(safe,"step %d -> %s"%[room,click])
		if rng.randf()<.21:
			p = Layout.slide(room,p,Vector2.from_angle(rng.randf_range(-3.,3.))*216.)
			_ok(Layout.walkable(room,p),"long slide")


func _paint() -> void:
	Scenery.draw_scene(canvas,room,moment,marks)
	frame_count += 1
	if not diagnostics: return
	var contour: PackedVector2Array = Layout._floor[room].duplicate()
	contour.append(contour[0])
	canvas.draw_polyline(contour,Color("e1463b"),2.)
	if room==1:
		var well := Layout._well.duplicate()
		well.append(well[0])
		canvas.draw_polyline(well,Color("e1463b"),2.)
	var sites := Layout.sites(room)
	for s: String in sites:
		var points := PackedVector2Array([sites.start])
		points.append_array(Layout.path(room,sites.start,sites[s]))
		canvas.draw_polyline(points,Color("2a3eaa"),2.)
		canvas.draw_circle(sites[s],8,Color("291948"))
		canvas.draw_circle(sites[s],4,Color.WHITE)


func _changed(a: Image,b: Image) -> bool:
	var n := 0
	for y in range(0,720,3):
		for x in range(0,1280,3):
			if a.get_pixel(x,y).is_equal_approx(b.get_pixel(x,y)): continue
			n += 1
			if n>64: return true
	return false


func _views() -> void:
	var tex := Scenery.texture(room)
	_ok(tex!=null and tex.get_size()==Vector2(1280,720),"texture size "+str(room))
	_ok(tex==Scenery.texture(room),"cache "+str(room))
	var before: Image
	var after: Image
	for state in 4:
		var old_count := frame_count
		moment = .63 if state<=1 else 3.49
		marks = {} if state==0 else DONE.duplicate()
		var original := marks.duplicate()
		diagnostics = state==3
		canvas.queue_redraw()
		await process_frame
		await process_frame
		_ok(original==marks,"read-only")
		_ok(frame_count>old_count,"draw R%d/%d"%[room,state])
		if not shots: continue
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		_ok(frame.get_size()==Vector2i(1280,720) and frame.save_png("user://bloom_%d_%d.png"%[room,state])==OK,"frame")
		match state:
			0: before=frame
			1:
				after=frame
				_ok(_changed(before,after),"progress visible "+str(room))
			2: _ok(_changed(after,frame),"animated "+str(room))


func _run() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	if shots and (DisplayServer.get_name()=="headless" or not OS.get_user_data_dir().replace("\\","/").contains("/runtime-p25-01/")):
		push_error("截图仅供 runtime-p25-01 隔离环境")
		quit(2)
		return
	_ok(Layout.sites(3).is_empty() and not Layout.walkable(-1,Vector2.ZERO),"invalid room")
	_ok(Layout.path(2,Vector2.ZERO,Vector2.ONE).is_empty(),"outside origin")
	_ok(Layout.path(0,Layout.sites(0).start,Vector2.INF).is_empty(),"invalid destination")
	root.add_child(canvas)
	canvas.draw.connect(_paint)
	var rng := RandomNumberGenerator.new()
	rng.seed=82271
	for r in 3:
		room = r
		_routes()
		_edges(rng)
		await _views()
	canvas.free()
	_ok(pairs==62,"all pairs")
	print("P25_01 checks=%d errors=%d pairs=%d edge_paths=%d frames=%d"%[checks,errors,pairs,samples,frame_count])
	quit(0 if errors==0 else 1)
