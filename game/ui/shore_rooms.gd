extends "res://ui/porcelain.gd"
## 海铃镇、旧货运站、贝灯港的室内漫步。外层保留原地图和落脚点。
signal closed(message: String)
signal cue(key: String)

const Art := preload("res://art/life/sprites.gd")
const PEOPLE := {"a1":preload("res://art/a1.png"),"c2":preload("res://art/c2.png")}
const TRAIN := preload("res://art/story/turtle/coach.png")
const ROOMS := {"town":"海风工坊","yard":"旧轨调度室","port":"潮光温室"}
const DEVICE := {"town":"校准风轮","yard":"货车试轨","port":"珊瑚配水"}
const NAMES := {
	"town":["风筝图纸","风洞台","试航帆船","风筝回信"],
	"yard":["发车簿","转辙台","信号机","随车短笺"],
	"port":["引水泵","珊瑚缸","潮晶柱","贝壳留言"]
}
const CLUES := {
	"town":["纸鸢的红尾指向正东。把风轮先对准东。","帆尖比红尾再向北偏一格。"],
	"yard":["发车簿上，货车要经过上方的黄铜仓。","红叉是检修段。三处道岔都要绕过它。"],
	"port":["水泵接着五格主罐，灌一次就满。","量杯只能装三格。珊瑚要主罐里的四格水。"]
}
const FINISH := {
	"town":"风轮转起来了。地毯上落下一封小信。",
	"yard":"货车进站了。轨道旁掉下一张短笺。",
	"port":"珊瑚舒展开了。贝壳里藏着字条。"
}
const MEMORY := {
	"town":["风筝送到海边了。","昨天是我跟着爸爸跑，今天换他追着我跑。"],
	"yard":["铜铃装了满满一箱。","沿路的孩子听到响声，就知道车要来了。"],
	"port":["第一枝珊瑚是从旧渔网上捡回来的。","等它再长一截，就能搬回港湾了。"]
}
# 脚下可达轮廓已为鞋底留出余量。上侧沿工作台绕行，两只门柱之间单独留出口。
const FLOOR := {
	"town":[Vector2(230,256),Vector2(485,256),Vector2(485,270),Vector2(790,270),Vector2(790,257),
		Vector2(905,257),Vector2(905,291),Vector2(1170,291),Vector2(1180,319),Vector2(1180,531),
		Vector2(1209,566),Vector2(1185,622),Vector2(913,622),Vector2(886,597),Vector2(756,595),
		Vector2(750,657),Vector2(532,657),Vector2(526,595),Vector2(395,595),Vector2(370,621),
		Vector2(106,621),Vector2(104,500),Vector2(112,385),Vector2(217,379),Vector2(230,339)],
	"yard":[Vector2(252,294),Vector2(375,294),Vector2(375,304),Vector2(912,304),Vector2(912,294),
		Vector2(1057,294),Vector2(1074,354),Vector2(1106,360),Vector2(1107,421),Vector2(1181,448),
		Vector2(1182,581),Vector2(1217,593),Vector2(1217,615),Vector2(901,615),Vector2(882,592),
		Vector2(763,592),Vector2(746,655),Vector2(534,655),Vector2(518,592),Vector2(379,592),
		Vector2(354,615),Vector2(60,615),Vector2(61,586),Vector2(120,578),Vector2(119,493),
		Vector2(178,491),Vector2(186,458),Vector2(234,408),Vector2(234,326)],
	"port":[Vector2(224,285),Vector2(473,285),Vector2(493,299),Vector2(640,308),Vector2(793,299),
		Vector2(811,285),Vector2(1022,285),Vector2(1029,326),Vector2(1110,355),Vector2(1150,360),
		Vector2(1154,416),Vector2(1190,450),Vector2(1232,465),Vector2(1231,598),Vector2(1143,598),
		Vector2(1123,623),Vector2(905,623),Vector2(878,593),Vector2(756,593),Vector2(746,655),
		Vector2(534,655),Vector2(521,593),Vector2(374,593),Vector2(347,623),Vector2(158,623),
		Vector2(126,598),Vector2(49,598),Vector2(50,522),Vector2(167,482),Vector2(207,393)]
}
const STAND := {
	"town":[Vector2(267,355),Vector2(640,318),Vector2(1052,327),Vector2(640,450)],
	"yard":[Vector2(257,435),Vector2(640,352),Vector2(1044,369),Vector2(640,485)],
	"port":[Vector2(252,379),Vector2(640,356),Vector2(1061,392),Vector2(640,468)]
}
const TARGET := {
	"town":[Vector2(143,247),Vector2(638,118),Vector2(1063,159),Vector2(642,402)],
	"yard":[Vector2(104,365),Vector2(640,160),Vector2(1145,203),Vector2(641,436)],
	"port":[Vector2(172,250),Vector2(642,158),Vector2(1168,207),Vector2(641,421)]
}
const TURN := ["北","东北","东","东南","南","西南","西","西北"]
const TRACK := [1,0,1]
const EXIT := Rect2(1102,18,158,47)
const DOOR := Rect2(532,609,216,104)
const FOOT := Rect2(509,646,262,51)
const BACK := Rect2(881,111,162,42)
const TEST := Rect2(787,532,242,54)
const PAD := Rect2(211,95,858,531)
const SLOT := [Rect2(249,446,244,53),Rect2(518,446,244,53),Rect2(787,446,244,53)]
const MOVE := {KEY_W:Vector2.UP,KEY_A:Vector2.LEFT,KEY_S:Vector2.DOWN,KEY_D:Vector2.RIGHT,
	KEY_UP:Vector2.UP,KEY_LEFT:Vector2.LEFT,KEY_DOWN:Vector2.DOWN,KEY_RIGHT:Vector2.RIGHT}
const SPEED := 268.
const CENTER := Vector2(640,308)
const NAV_STEP := 16
const DARK := Color("06334be9")
const HONEY := Color("ffd682")
const SKY := Color("83f5e6")
var t
var zone: String
var feet := Vector2(640,559)
var look := 3
var walking := false
var travel := 0.
var secs := 0.
var backdrop: Texture2D
var actor: Texture2D
var floor_shape: PackedVector2Array
var navigation := AStarGrid2D.new()
var path := PackedVector2Array()
var keys: Dictionary={}
var pointer := Vector2(-1,-1)
var screen_id := -1
var pending := -1
var toast := ""
var time_left := 0.
var turned := 4
var points := [0,1,0]
var tank := 0
var cup := 0
var level := 0.
var small_level := 0.
var message := ""
var is_closed := false
var solved_at := -20.
var crank_at := -4.
var just_done := false
var arrival := Vector2.ZERO


func _ready() -> void:
	super()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter=Control.MOUSE_FILTER_IGNORE


func setup(trip,room: String) -> void:
	t=trip
	zone=room
	assert(ROOMS.has(zone))
	backdrop=Art._sheet("res://art/shore_rooms/"+zone+".png")
	actor=PEOPLE.get(t.hero,PEOPLE.a1)
	feet=Vector2(640,559)
	look=3
	pointer=Vector2(-1,-1)
	secs=0.
	solved_at=-20.
	crank_at=-4.
	screen_id=-1
	is_closed=false
	just_done=false
	message=""
	time_left=0.
	_stop()
	floor_shape=PackedVector2Array(FLOOR[zone])
	_build_nav()
	_read_device()
	set_process(true)
	queue_redraw()


func _done() -> bool:
	return t.marks.has("room16_done_"+zone)


func _seen(i: int) -> bool:
	return t.marks.has("room16_seen_%s_%d"%[zone,i]) or (i<3 and _done())


func _read_device() -> void:
	turned=4
	points=[0,1,0]
	tank=0
	cup=0
	for i in 24:
		if not t.marks.has("room16_set_%s_%d"%[zone,i]): continue
		if zone=="town": turned=i%8
		elif zone=="yard": points=[i&1,(i>>1)&1,(i>>2)&1]
		else:
			tank=floori(i/4.)
			cup=i%4
		break
	level=tank
	small_level=cup


func _save_device() -> void:
	# 一次只保留一个布尔标志，半途离开也能继续当前刻度。
	var value:=turned
	if zone=="yard": value=int(points[0])+int(points[1])*2+int(points[2])*4
	elif zone=="port": value=tank*4+cup
	for i in 24: t.marks.erase("room16_set_%s_%d"%[zone,i])
	t.marks["room16_set_%s_%d"%[zone,value]]=true


func _walkable(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p,floor_shape)


func _build_nav() -> void:
	navigation.region=Rect2i(0,0,81,46)
	navigation.cell_size=Vector2.ONE*NAV_STEP
	navigation.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	navigation.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	navigation.update()
	for y in 46:
		for x in 81:
			navigation.set_point_solid(Vector2i(x,y),not _walkable(Vector2(x,y)*NAV_STEP))


func _clear(a: Vector2,b: Vector2) -> bool:
	var n:=maxi(1,ceili(a.distance_to(b)/3.))
	for i in range(1,n+1):
		if not _walkable(a.lerp(b,float(i)/n)): return false
	return true


func _grid_point(p: Vector2) -> Vector2i:
	var center:=Vector2i((p/NAV_STEP).round())
	var best:=Vector2i(-1,-1)
	var score:=INF
	for y in range(maxi(0,center.y-2),mini(center.y+3,46)):
		for x in range(maxi(0,center.x-2),mini(center.x+3,81)):
			var id:=Vector2i(x,y)
			var pos:=Vector2(id)*NAV_STEP
			var d:=pos.distance_squared_to(p)
			if d<score and not navigation.is_point_solid(id) and _clear(p,pos):
				best=id
				score=d
	return best


func _stop() -> void:
	keys.clear()
	path.clear()
	pending=-1
	walking=false


func _walk_to(dest: Vector2,inspect: int) -> void:
	_stop()
	time_left=0.
	if not _walkable(dest):
		var closest:=feet
		var score:=INF
		for i in floor_shape.size():
			var q:=Geometry2D.get_closest_point_to_segment(dest,floor_shape[i],floor_shape[(i+1)%floor_shape.size()])
			var d:=q.distance_squared_to(dest)
			if d<score:
				closest=q
				score=d
		dest=closest.move_toward(Vector2(640,474),3.)
		if not _walkable(dest): return
	if _clear(feet,dest):
		path.append(dest)
	else:
		var start:=_grid_point(feet)
		var end:=_grid_point(dest)
		if start.x<0 or end.x<0: return
		var nodes:=navigation.get_point_path(start,end)
		if nodes.is_empty(): return
		nodes.append(dest)
		var from:=feet
		for i in range(1,nodes.size()):
			if _clear(from,nodes[i]): continue
			path.append(nodes[i-1])
			from=nodes[i-1]
		path.append(dest)
	pending=inspect
	arrival=dest
	cue.emit("click")


func _nearest() -> int:
	var choice:=-1
	var dist:=104.
	for i in (4 if _done() else 3):
		var d:=feet.distance_to(STAND[zone][i])
		if i==3 and d>68.: continue
		if d<dist:
			dist=d
			choice=i
	if DOOR.grow(1).has_point(feet) and choice<0: return 4
	return choice


func _move(dt: float) -> void:
	var old:=feet
	var speed:=dt*SPEED
	var dir:=Vector2.ZERO
	for key in keys: dir+=MOVE[key]
	if dir!=Vector2.ZERO:
		var shift:=dir.normalized()*speed
		# 沿桌角分轴滑行，逐小步求碰撞以免低帧率穿过门柱。
		var steps:=maxi(1,ceili(shift.length()/3.))
		for i in steps:
			var x:=Vector2(shift.x/steps,0.)
			var y:=Vector2(0.,shift.y/steps)
			if _walkable(feet+x): feet+=x
			if _walkable(feet+y): feet+=y
	elif not path.is_empty():
		while not path.is_empty() and speed>.001:
			var step:=feet.move_toward(path[0],speed)
			speed-=feet.distance_to(step)
			feet=step
			if feet.distance_to(path[0])<.01: path.remove_at(0)
		if path.is_empty() and pending>=0:
			var target:=pending
			pending=-1
			_interact(target)
			return
	var delta:=feet-old
	walking=delta.length_squared()>.0001
	if walking:
		travel+=delta.length()
		if absf(delta.x)>absf(delta.y): look=2 if delta.x>0. else 1
		else: look=0 if delta.y>0. else 3


func _process(dt: float) -> void:
	if t==null or is_closed or not is_visible_in_tree(): return
	secs+=dt
	time_left=maxf(0.,time_left-dt)
	level=move_toward(level,tank,dt*13.)
	small_level=move_toward(small_level,cup,dt*13.)
	if screen_id<0: _move(minf(.08,dt))
	queue_redraw()


func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: _stop()


func _notify(text: String,seconds:=3.5) -> void:
	toast=text
	time_left=seconds


func _leave() -> void:
	if is_closed: return
	is_closed=true
	_stop()
	set_process(false)
	cue.emit("cancel")
	closed.emit(str(ROOMS[zone])+"的机关已修复。" if just_done else "离开了"+str(ROOMS[zone])+"。")


func _interact(i: int) -> void:
	_stop()
	time_left=0.
	if i<0:
		_notify("走到菱形标记旁，或直接点它。",2.)
		return
	if i==4:
		_leave()
		return
	look=3 if i==1 else (1 if i==0 else (2 if i==2 else 0))
	if i==1:
		if _done():
			solved_at=secs
			cue.emit("confirm")
			_notify(["风轮稳稳地朝东北送风。","列车沿上、下、上的线路驶过。","珍珠边又冒出一串小气泡。"][ROOMS.keys().find(zone)])
			return
		if not _seen(0) or not _seen(2):
			var missing: String=NAMES[zone][0 if not _seen(0) else 2]
			_notify("先到"+("左边" if not _seen(0) else "右边")+"看看"+missing+"。")
			cue.emit("click")
			return
		message=""
		screen_id=1
		cue.emit("switch")
		return
	if i==3 and not _done(): return
	var first:=not _seen(i)
	t.marks["room16_seen_%s_%d"%[zone,i]]=true
	crank_at=secs
	if i==3:
		screen_id=3
		cue.emit("chest" if first else "click")
	else:
		_notify(CLUES[zone][0 if i==0 else 1],4.6)
		cue.emit("water" if zone=="port" and i==0 else "confirm")


func _attempt() -> void:
	if _done() or screen_id!=1: return
	if zone=="town" and turned!=1:
		message="尾绳打结了。先找东，再往北回一格。"
	elif zone=="yard" and points!=TRACK:
		for i in 3:
			if points[i]!=TRACK[i]:
				message="第 %d 段会驶入检修线，换到另一条轨道。"%(i+1)
				break
	elif zone=="port" and tank!=4:
		message="主罐还差 %d 格水。"%(4-tank) if tank<4 else "主罐多了一格，试着让量杯只剩一个空位。"
	else:
		t.marks["room16_done_"+zone]=true
		solved_at=secs
		just_done=true
		screen_id=-1
		_notify(FINISH[zone],4.4)
		cue.emit("win")
		return
	cue.emit("cancel")


func _adjust(i: int) -> void:
	if screen_id!=1 or i<0 or i>2: return
	message=""
	if zone=="town":
		turned=4 if i==2 else posmod(turned+(1 if i else -1),8)
	elif zone=="yard":
		points[i]=1-int(points[i])
	else:
		if i==0:
			if tank==5: message="主罐已满，可以往量杯里倒。"
			tank=5
		elif i==1:
			var poured:=mini(tank,3-cup)
			if poured==0: message="量杯满了，先排空。" if cup==3 else "主罐空了，先从水泵引水。"
			tank-=poured
			cup+=poured
		else:
			if cup==0: message="量杯已经空了。"
			cup=0
	_save_device()
	cue.emit("water" if zone=="port" else "switch")


func _hot(p: Vector2) -> int:
	# 标签、实物和靠近后的底部提示都可点击。
	for i in (4 if _done() else 3):
		var at: Vector2=TARGET[zone][i]
		var radius:=Vector2(107,92) if i<3 else Vector2(46,39)
		if Rect2(_label_at(i)-Vector2(71,22),Vector2(142,44)).has_point(p): return i
		if Rect2(at-radius,radius*2.).has_point(p): return i
	if DOOR.has_point(p): return 4
	return -1


func _click(p: Vector2) -> void:
	if EXIT.has_point(p):
		_leave()
		return
	if screen_id>=0:
		if BACK.has_point(p) or not PAD.has_point(p):
			_close_panel()
		elif screen_id==3:
			if TEST.has_point(p): _close_panel()
		elif TEST.has_point(p): _attempt()
		elif zone=="town" and p.distance_to(CENTER)<128. and p.distance_to(CENTER)>15.:
			turned=posmod(roundi(((p-CENTER).angle()+PI*.5)*8./TAU),8)
			message=""
			_save_device()
			cue.emit("click")
		else:
			for i in 3:
				if SLOT[i].has_point(p) or (zone=="yard" and Rect2(SLOT[i].position.x,196,244,239).has_point(p)):
					_adjust(i)
					return
		return
	var near:=_nearest()
	if FOOT.has_point(p) and near>=0:
		_interact(near)
		return
	var target:=_hot(p)
	if target>=0:
		if near==target: _interact(target)
		else: _walk_to(Vector2(640,641) if target==4 else STAND[zone][target],target)
	else:
		_walk_to(p,-1)


func _close_panel() -> void:
	_stop()
	screen_id=-1
	cue.emit("cancel")


func handle(e: InputEvent) -> void:
	if t==null or is_closed: return
	if e is InputEventMouseMotion:
		pointer=e.position
		return
	if e is InputEventMouseButton:
		if e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			pointer=e.position
			_click(pointer)
		elif e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
			if screen_id>=0: _close_panel()
			else: _stop()
		return
	if not e is InputEventKey or e.echo: return
	var k: int=e.keycode if e.keycode else e.physical_keycode
	if not e.pressed:
		keys.erase(k)
		return
	if k==KEY_ESCAPE:
		_leave()
		return
	var accept:=k in [KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if screen_id>=0:
		if k in [KEY_BACKSPACE,KEY_TAB] or (screen_id==3 and accept):
			_close_panel()
		elif screen_id==1:
			if accept: _attempt()
			elif k in [KEY_1,KEY_2,KEY_3]: _adjust(k-KEY_1)
			elif zone=="town" and k in [KEY_A,KEY_LEFT,KEY_RIGHT,KEY_D]: _adjust(int(k in [KEY_D,KEY_RIGHT]))
		return
	if k in MOVE:
		pending=-1
		path.clear()
		keys[k]=true
	elif accept: _interact(_nearest())


func _pulse(at: Vector2,r: float,col: Color) -> void:
	for i in range(10,0,-1):
		draw_circle(at,r*.1*i,Color(col,.115-.01*i))
	star(at,minf(8.,r*.16),WHITE)


func _spin(origin: Vector2,radius: float,theta: float) -> void:
	# 原图的轮毂、扇叶与铜阀一同旋转，铆接外圈静止。
	var pts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in 48:
		var dist:=Vector2.from_angle(TAU*i/48.)*radius
		pts.append(origin+dist.rotated(theta))
		uv.append((origin+dist)/backdrop.get_size())
	draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,backdrop)


func _effects() -> void:
	var done:=_done()
	var elapsed:=maxf(0.,secs-solved_at)
	draw_set_transform(Vector2.ZERO,0.,VIEW.size/backdrop.get_size())
	if zone=="town":
		if done:
			_spin(Vector2(834,140),84.,elapsed*2.37)
			for i in 22:
				var phase:=fposmod(i*.133+elapsed*.43,1.)
				var origin:=Vector2(850.,147.)+Vector2(489.,113.)*phase
				origin+=Vector2(0.,sin(phase*TAU+i)*27.-i*2.)
				draw_arc(origin,31.,3.73,4.82,9,Color(Color.WHITE,.66*sin(PI*phase)),2.)
				star(origin-Vector2(13,29),3.,Color(WHITE,sin(PI*phase)))
		for i in 19:
			var origin:=Vector2(382.+fmod(13.*secs+i*97.,289.),310.+fmod(22.*secs+i*37.,204.))
			draw_rect(Rect2(origin,Vector2(3,3)),Color(WHITE,.42+.31*sin(i+secs*3.)))
	elif zone=="yard":
		var lamp:=Vector2(1505,264 if done else 198)
		_pulse(lamp,38.+6.*sin(secs*4.),SKY if done else CORAL)
		draw_circle(Vector2(1505,198 if done else 264),18.,Color("222132c7"))
		if done:
			var progress:=fposmod(elapsed*.22,1.)
			var xp:=1520.-progress*424.
			var src:=Rect2(32,162,774,405)
			var clip:=Rect2(xp-137.,176.,137.,72.).intersection(Rect2(1110,170,305,90))
			if clip.size.x>0.:
				var origin:=Rect2(src.position+Vector2(clip.position.x-(xp-137.),0)*src.size.x/137.,
					Vector2(src.size.x*clip.size.x/137.,src.size.y))
				draw_texture_rect_region(TRAIN,clip,origin,Color("d8d6d6e7"))
				# 窗框在轨道前。窗外列车被立柱依次遮挡。
				for x: float in [1128.,1188.,1248.,1308.,1368.]:
					var rail:=Rect2(x,167,8,95)
					draw_texture_rect_region(backdrop,rail,rail)
			for i in 9:
				var phase:=fposmod(float(i)*.11+elapsed*.39,1.)
				var p:=Vector2(829.,782.-phase*398.)
				if phase>.59: p.x-=194.*smoothstep(.59,1.,phase)
				star(p,4.+2.*sin(PI*phase),Color(HONEY,sin(PI*phase)))
	else:
		var turn:=PI*.68*smoothstep(.0,.75,secs-crank_at)
		if _seen(0): _spin(Vector2(227,336),38.,turn)
		for i in 29:
			var phase:=fposmod(i*.157+secs*(.83+.044*(i%5)),1.)
			var p:=Vector2(109.+fmod(i*9.,39.),344.+91.*phase)
			draw_line(p,p+Vector2(0.,10.),Color(WHITE,.58*sin(PI*phase)),2.)
		for i in (44 if done else 12):
			var phase:=fposmod(.719*i+secs*(.16+.025*(i%6)),1.)
			var p:=Vector2(722.+fmod(i*77.3,228.)+sin(i+secs*3.)*4.,281.-phase*131.)
			draw_arc(p,1.7+i%4,0,TAU,12,Color(SKY,.9*sin(PI*phase)),1.6)
		if done:
			_pulse(Vector2(836,278),63.+13.*sin(secs*2.),WHITE)
			for i in 28:
				var a:=i*.416
				var p:=Vector2(840.+sin(a)*(45.+i*2.2),183.+cos(a*2.1)*27.)
				star(p,2.+5.*absf(sin(secs*2.+i)),Color("fff0ab"))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _player() -> void:
	var pos:=feet.round()
	draw_set_transform(pos,0.,Vector2(1.,.32))
	draw_circle(Vector2.ZERO,22.,Color("17243b4f"))
	draw_circle(Vector2.ZERO,15.,Color("1f293244"))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var frame:=floori(travel/18.)%4 if walking else 0
	var bob:=0. if walking else roundf(sin(secs*2.7)*.9)
	var rect:=Rect2(pos-Vector2(48.,92.+bob),Vector2(96,96+bob))
	draw_texture_rect_region(actor,rect,Rect2(48*frame,48*look,48,48))


func _label_at(i: int) -> Vector2:
	var p: Vector2=TARGET[zone][i]
	p.y-=39.
	if i==1: p.y=30. if zone=="town" else 59.
	elif i==2: p.y=86. if zone!="port" else 119.
	return p+Vector2(0.,3.*sin(3.*secs+i))


func _tag(i: int) -> void:
	var at: Vector2=TARGET[zone][i]
	var status:=_seen(i)
	var hover:=_hot(pointer)==i
	var close:=_nearest()==i
	var pos:=_label_at(i)
	var active:=close or hover
	var tone:=SKY if status else HONEY
	if i==3:
		draw_set_transform(at,.06*sin(3.*secs),Vector2.ONE)
		draw_rect(Rect2(-22,-13,44,28),BRASS)
		draw_rect(Rect2(-20,-11,40,24),WHITE)
		draw_polyline(PackedVector2Array([Vector2(-21,-11),Vector2(0,4),Vector2(21,-11)]),BRASS,2.)
		draw_circle(Vector2(0,3),4.,CORAL)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	var title: String=NAMES[zone][i]
	var wide:=heavy.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+46.
	var box:=Rect2(pos-Vector2(wide*.5,17.),Vector2(wide,34.))
	_bevel(box.grow(1.6),tone if active else Color("ffffffb0"),7)
	_bevel(box,IVORY if active else DARK,6)
	var tick:=Vector2(box.position.x+17.,pos.y)
	if status:
		draw_polyline(PackedVector2Array([tick+Vector2(-6.,0.),tick+Vector2(-1.,5.),tick+Vector2(7.,-5.)]),TIDE if active else SKY,3.)
	else:
		diamond(tick,7.,BRASS if active else HONEY)
		diamond(tick,3.,WHITE if active else DARK)
	caption(title,pos+Vector2(10,-1),18,TEXT if active else WHITE)
	diamond(pos+Vector2(0,25),8.,INK)
	diamond(pos+Vector2(0,25),5.,tone)


func _hud() -> void:
	var done:=_done()
	var total:=int(_seen(0))+int(_seen(2))+int(done)
	shell(Rect2(20,17,253,57))
	caption(ROOMS[zone],Vector2(107,44),24,TEXT,title_face)
	badge(Rect2(186,30,69,28),"已修复" if done else "%d / 3"%total, MINT if done else HONEY,16)
	var near:=_nearest()
	if screen_id<0:
		command(EXIT,"Esc","出门",false,EXIT.has_point(pointer))
		if near>=0:
			var text: String=NAMES[zone][near] if near!=4 else "返回门口"
			var action:="查看"+text if near<4 else text
			if near==1 and not done: action=DEVICE[zone]
			command(FOOT,"E",action,true,FOOT.has_point(pointer))
		else:
			_bevel(Rect2(425,651,430,44),DARK,8)
			caption("WASD  移动     E  调查     或点地面与标记",Vector2(640,672),18,WHITE)
	if time_left>0. and screen_id<0:
		var w:=clampf(heavy.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+62.,349.,768.)
		_bevel(Rect2(640.-w*.5,555.,w,49.),DARK,8)
		caption(toast,Vector2(640,579),19,WHITE)


func _wind() -> void:
	var at:=CENTER
	draw_circle(at,124.,DEEP)
	draw_circle(at,120.,INK)
	for i in 32:
		var v:=Vector2.from_angle(i*TAU/32.)
		draw_line(at+v*108.,at+v*(115. if i%4==0 else 111.),HONEY,2.)
	for i in 8:
		var p:=at+Vector2.from_angle((i-2)*TAU/8.)*87.
		if turned==i:
			draw_circle(p,21.,HONEY)
		caption(TURN[i],p,17,INK if turned==i else WHITE)
	var d:=Vector2.from_angle((turned-2)*TAU/8.)
	var n:=d.orthogonal()*10.
	draw_colored_polygon(PackedVector2Array([at+n,at+d*61.,at-n,at-d*34.]),GOLD)
	draw_colored_polygon(PackedVector2Array([at+n,at-d*34.,at-n]),RIM)
	draw_circle(at,7.,WHITE)
	for i in 2:
		var x:=378.+524.*i
		draw_texture_rect_region(backdrop,Rect2(x-72.,211,144.,113.),
			Rect2(182,84,238,180) if i==0 else Rect2(1241,108,266,190))
		caption("先循红尾向东" if i==0 else "再向北偏一格",Vector2(x,359),21,TEXT)
		caption("风筝图纸" if i==0 else "试航帆船",Vector2(x,392),17,SUB,regular)
	command(SLOT[0],"A","逆时针",false,SLOT[0].has_point(pointer))
	command(SLOT[1],"D","顺时针",false,SLOT[1].has_point(pointer))
	command(SLOT[2],"3","指针归南",false,SLOT[2].has_point(pointer))


func _rail_board() -> void:
	_bevel(Rect2(250,185,780,239),INK,12)
	for i in 3:
		var x: float=SLOT[i].get_center().x
		var a:=Vector2(x-93.,305.)
		var b:=Vector2(x+93.,305.)
		if i>0: draw_line(a-Vector2(83,0),a,SKY,5.)
		for j in 2:
			var dir:=Vector2(0.,56.*(1-2*j))
			var left:=a+dir+Vector2(42,0)
			var right:=b+dir-Vector2(42,0)
			var active: bool=points[i]==j
			var blocked: bool=TRACK[i]!=j
			var color:=Color("597382")
			if active: color=Color("ff916d") if blocked else SKY
			var line:=PackedVector2Array([a,left,right,b])
			draw_polyline(line,color,6. if active else 3.)
			var m:=(left+right)*.5
			draw_circle(m,15.,INK)
			if blocked:
				for f in [-1.,1.]:
					draw_line(m+Vector2(-8,8*f),m+Vector2(8,-8*f),Color("ff997e"),5.)
			else:
				diamond(m,12.,HONEY)
				diamond(m,5.,INK)
			diamond(a,8.,WHITE)
			diamond(b,8.,WHITE)
		var name: String=["红杆","黄杆","绿杆"][i]
		caption(name,Vector2(x,305),19,FOAM)
		command(SLOT[i],str(i+1),name+"  ·  "+("上轨" if points[i] else "下轨"),false,SLOT[i].has_point(pointer))
	caption("黄菱为通行点，红叉为检修段。拨动三支转辙杆。",Vector2(640,404),17,WHITE,regular)


func _vessel(x: float,capacity: int,value: float,label: String) -> void:
	var w:=141.
	var y:=389.-32.*capacity
	var box:=Rect2(x-w*.5,y,w,397.-y)
	_bevel(box,DEEP,8)
	_bevel(box.grow(-4),GLASS,6)
	var fill:=32.*value
	if fill>.1:
		draw_rect(Rect2(x-w*.5+6.,391.-fill,w-12.,fill),Color("4abdc0"))
		draw_rect(Rect2(x-w*.5+6.,391.-fill,w-12.,minf(fill,4.)),WHITE)
		for i in 8:
			var z:=fposmod(i*.23+secs*.41,1.)
			var p:=Vector2(x-49.+i*14.,390.-fill*z)
			draw_circle(p,2.2,Color(WHITE,.78*sin(PI*z)))
	for j in range(1,capacity+1):
		var tone:=BRASS if j==4 else DEEP
		var a:=Vector2(x-w*.5-3.,391.-j*32.)
		draw_line(a,a+Vector2(28,0),tone,3.)
		if j==4:
			draw_dashed_line(a,a+Vector2(w+6,0),CORAL,2.,5.)
			caption("目标",a-Vector2(34,0),17,RUST)
	caption("%s  %d / %d"%[label,roundi(value),capacity],Vector2(x,417),19,TEXT)


func _water_board() -> void:
	draw_texture_rect_region(backdrop,Rect2(255,234,135,149),Rect2(130,215,197,219))
	draw_texture_rect_region(backdrop,Rect2(894,234,135,149),Rect2(1410,140,212,229))
	caption("主罐留下四格水，再送到珊瑚缸。量杯装满就会停止转移。",Vector2(640,195),19,TEXT,regular)
	_vessel(514.,5,level,"主罐")
	_vessel(768.,3,small_level,"量杯")
	var a:=Vector2(609,335)
	draw_line(a,a+Vector2(58,0),TIDE,4.)
	draw_polyline(PackedVector2Array([a+Vector2(46,-11),a+Vector2(58,0),a+Vector2(46,11)]),TIDE,4.)
	for i in 3:
		command(SLOT[i],str(i+1),["灌满主罐","倒入量杯","排空量杯"][i],false,SLOT[i].has_point(pointer))


func _panel() -> void:
	draw_rect(VIEW,Color("0a2539ab"))
	shell(PAD)
	command(EXIT,"Esc","出门",false,EXIT.has_point(pointer))
	command(BACK,"Tab","收起",false,BACK.has_point(pointer),17)
	var memo:=screen_id==3
	var label: String=NAMES[zone][3] if memo else DEVICE[zone]
	caption(label,Vector2(640,135),29,TEXT,title_face)
	divider(249,168,782)
	if memo:
		medallion(Vector2(640,277),80.,HONEY)
		var src:=Art.item({"town":2,"yard":13,"port":19}[zone])
		draw_texture_rect(src,Rect2(583,221,114,114),false)
		caption(MEMORY[zone][0],Vector2(640,398),24,TEXT)
		caption(MEMORY[zone][1],Vector2(640,447),22,TEXT,regular)
		command(TEST,"E","收好",true,TEST.has_point(pointer))
		return
	if zone=="town": _wind()
	elif zone=="yard": _rail_board()
	else: _water_board()
	divider(249,516,782)
	var tip: String={"town":"点击罗盘或用 A / D 旋转指针。","yard":"点击线路或按 1、2、3 切换道岔。","port":"点击水阀或按 1、2、3 调节水量。"}[zone]
	var note:=tip if message.is_empty() else message
	caption(note,Vector2(505,559),fit_px(note,490,19),SUB if message.is_empty() else RUST)
	command(TEST,"E",{"town":"试风","yard":"发车","port":"送水"}[zone],true,TEST.has_point(pointer))


func _draw() -> void:
	if t==null or backdrop==null: return
	draw_texture_rect(backdrop,VIEW,false)
	_effects()
	if not path.is_empty():
		draw_arc(arrival,15.+2.*sin(secs*8.),0,TAU,24,Color(WHITE,.86),2.)
		diamond(arrival,4.,GOLD)
	if _done(): _tag(3)
	_player()
	for i in 3: _tag(i)
	_hud()
	if screen_id>=0: _panel()
