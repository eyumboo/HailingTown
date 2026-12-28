extends "res://ui/ridge_game.gd"
## 过尖轨时才锁定这一岔。先选线，再开车，可以停车看清前方。
const FORKS := [395.0,1015.0,1635.0]
const ROUTE := [0,1,0]
const SPAN := 432.0
const END := 2240.0
const AXLE := 291.0
const BUTTONS := [Rect2(36,631,208,57),Rect2(255,631,208,57),Rect2(474,631,207,57),Rect2(695,631,232,57)]
var distance := 0.0
var lane := 1
var locked := -1
var passed := 0
var running := false
var _slow := false
var _braking := false
var _boost := false


func _restart() -> void:
	title = "锈轨快车"
	briefing = "看绿灯选上轨或下轨，在岔口前换线。断轨有红叉。"
	distance = 0
	locked = -1
	passed = 0
	lane = 1
	running = false
	_slow = false
	_braking = false
	_boost = false


func _key(code: Key, down: bool) -> void:
	if code in [KEY_A,KEY_LEFT]: _braking = down
	if code in [KEY_D,KEY_RIGHT]: _boost = down
	if not down: return
	match code:
		KEY_UP,KEY_W,KEY_1: lane = 0
		KEY_DOWN,KEY_S,KEY_2: lane = 1
		KEY_ENTER,KEY_SPACE,KEY_E: running = not running
		KEY_SHIFT: _slow = not _slow


func _mouse(p: Vector2, down: bool) -> void:
	if not down: return
	for i in BUTTONS.size():
		if BUTTONS[i].has_point(p):
			if i<2: lane = i
			elif i==2: _slow = not _slow
			else: running = not running
			return
	if p.y>169 and p.y<600: lane = 0 if p.y<423 else 1


func advance(delta: float) -> void:
	if done or not running or failure!="" or delta<=0: return
	var speed := 86.0 if _braking or _slow else (284.0 if _boost else 171.0)
	distance = minf(END,distance+speed*delta)
	if passed<FORKS.size():
		var local: float = distance-FORKS[passed]
		if local>=0 and locked<0: locked = lane
		if local>=184 and locked!=ROUTE[passed]:
			distance = FORKS[passed]+184.0
			failure = "第 %d 岔遇到断轨。重试时在岔口前选%s。" % [passed+1,"上轨" if ROUTE[passed]==0 else "下轨"]
			running = false
			return
		if local>=SPAN:
			passed += 1
			locked = -1
	if distance>=END and passed==FORKS.size(): _finish(true)


func auto_complete() -> bool:
	if done: return won
	reset()
	_key(KEY_ENTER,true)
	for tick in 950:
		if done or failure!="": break
		if passed<FORKS.size(): _key(KEY_UP if ROUTE[passed]==0 else KEY_DOWN,true)
		advance(1./60)
	return won


func _slope(local: float, side: int) -> float:
	var t := clampf(minf(local,SPAN-local)/144.,0,1)
	return (1.0 if side==1 else -1.0)*80*t*t*(3-2*t)


func _bridge() -> void:
	# 近景铆接桥墩，断轨的车辙与危险判定使用相同里程。
	for i in 10:
		var x := floorf(i*156-fmod(distance,156))
		draw_line(Vector2(x,543),Vector2(x+156,665),STEEL,9)
		draw_line(Vector2(x,665),Vector2(x+156,543),STEEL,9)
		draw_rect(Rect2(x-11,544,22,177),NIGHT)
		draw_rect(Rect2(x-5,544,6,177),STEEL)
		draw_rect(Rect2(x-21,536,42,18),NIGHT)
		_lamp(Vector2(x,545),true,4)
	draw_rect(Rect2(0,533,1280,7),NIGHT)
	var west := AXLE-distance
	for i in FORKS.size():
		var start: float = AXLE+FORKS[i]-distance
		if start>1280 or start+SPAN<0: continue
		draw_line(Vector2(start,240),Vector2(start,531),NIGHT,9)
		draw_line(Vector2(start+3,240),Vector2(start+3,531),COPPER,3)
		_plate(Rect2(start-41,202,82,49))
		caption("%02d" % (i+1),Vector2(start,226),21,CREAM)
		for side in 2:
			var y := 423+_slope(204,side)
			var open: bool = ROUTE[i]==side
			var p := Vector2(start+166,y-38)
			draw_line(p,p+Vector2(0,33),INK,7)
			_plate(Rect2(p-Vector2(19,19),Vector2(38,38)),NIGHT,TEAL if open else CORAL)
			if open:
				var a := 1 if side else -1
				draw_polyline(PackedVector2Array([p+Vector2(-10,-a*4),p+Vector2(0,a*6),p+Vector2(10,-a*4)]),ICE,5)
			else:
				for a in [-1,1]: draw_line(p+Vector2(-9,9*a),p+Vector2(9,-9*a),ALERT,5)
				for j in 4:
					var pt := Vector2(start+191+j*18,y+18+sin(j)*11)
					draw_line(pt,pt+Vector2(12,-6),BRASS,5)
	for x in range(-16,1300,12):
		var world := floorf((x-west)/12.0)*12.0
		var sx := roundf(world+west)
		var fork := -1
		for i in FORKS.size():
			if world>=FORKS[i] and world<FORKS[i]+SPAN: fork = i
		for side in (2 if fork>=0 else 1):
			var local: float = world-FORKS[fork] if fork>=0 else 0.0
			var p := Vector2(sx,423+_slope(local,side))
			if fork>=0 and ROUTE[fork]!=side and local>=190 and local<270: continue
			var q := Vector2(sx+12,423+(_slope(local+12,side) if fork>=0 else 0.0))
			if int(world/12)%4==0:
				draw_rect(Rect2(sx-5,p.y+7,10,536-p.y),NIGHT)
				draw_rect(Rect2(sx-2,p.y+7,4,530-p.y),STEEL)
			draw_line(p+Vector2.DOWN*13,q+Vector2.DOWN*13,NIGHT,15)
			draw_line(p+Vector2.DOWN*13,q+Vector2.DOWN*13,BRASS,5)
			draw_rect(Rect2(p+Vector2(-4,-3),Vector2(8,13)),COPPER)
			draw_line(p,q,NIGHT,9)
			draw_line(p-Vector2.DOWN*2,q-Vector2.DOWN*2,DIM,4)
	var end := roundf(west+END)
	if end<1360:
		_plate(Rect2(end-79,245,158,44),BLUE,CREAM)
		caption("赤铜矿场",Vector2(end,267),20,WHITE)
		for x in [-62,62]: draw_rect(Rect2(end+x,288,7,132),NIGHT)


func _cart() -> void:
	var local: float = distance-FORKS[passed] if locked>=0 else 0.0
	var y := 423+(_slope(local,locked) if locked>=0 else 0.0)
	var angle := atan2(_slope(local+16,locked)-_slope(local-16,locked),32) if locked>=0 else 0.0
	draw_set_transform(Vector2(AXLE,y),angle)
	for side in [-1,1]:
		var c := Vector2(36*side,-14)
		draw_circle(c,17,NIGHT)
		draw_circle(c,12,STEEL)
		for j in 4: draw_line(c,c+Vector2.from_angle(distance/14+j*PI/2)*10,CREAM,3)
		draw_circle(c,4,COPPER)
	_hero(Vector2(0,-49),0,2,1.8)
	var body := PackedVector2Array([Vector2(-65,-69),Vector2(65,-69),Vector2(49,-22),Vector2(-49,-22)])
	draw_colored_polygon(body,COPPER)
	draw_polyline(PackedVector2Array([body[0],body[1],body[2],body[3],body[0]]),NIGHT,6)
	draw_rect(Rect2(-68,-72,136,12),NIGHT)
	draw_rect(Rect2(-64,-70,128,5),GOLD)
	draw_rect(Rect2(-42,-57,84,30),BLUE)
	caption("07",Vector2(0,-42),20,CREAM)
	for x in [-33,33]: _lamp(Vector2(x,-42),true,4)
	_lamp(Vector2(60,-53),true,8)
	if running and failure=="":
		for i in 10:
			var t := fmod(clock*2.2+i*0.17,1.)
			draw_rect(Rect2(-37-66*t,-5-25*sin(t*PI),6,3),Color(GOLD,1-t))
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if kind=="": return
	_valley(distance)
	_bridge()
	_cart()
	_plate(Rect2(32,93,552,68))
	var report := "三处断轨已过，前方到站"
	if passed<FORKS.size():
		var side := "上轨" if ROUTE[passed]==0 else "下轨"
		if locked<0:
			report = "第 %d 岔   ·   绿灯在%s   ·   距岔口 %d 米" % [passed+1,side,ceili((FORKS[passed]-distance)/12)]
		else: report = "第 %d 岔已锁定%s  ·  可预选下一岔" % [passed+1,"上轨" if locked==0 else "下轨"]
	caption(report,Vector2(308,127),21,CREAM)
	_plate(Rect2(670,93,575,68))
	draw_rect(Rect2(710,126,495,6),STEEL)
	draw_rect(Rect2(710,126,495*distance/END,6),TEAL)
	for fork in FORKS: diamond(Vector2(710+fork/END*495,129),8,GOLD)
	var car := Vector2(710+distance/END*495,129)
	draw_circle(car,10,NIGHT)
	draw_circle(car,6,WHITE)
	_plate(Rect2(33,565,1214,43))
	caption("↑ ↓  预选轨道     ·     ←  刹车     →  加速     ·     按空格或 Enter 发车、停车    ·    可点击上下轨",Vector2(640,586),17,WHITE)
	_button(BUTTONS[0],"↑   上轨",lane==0)
	_button(BUTTONS[1],"↓   下轨",lane==1)
	_button(BUTTONS[2],"Shift   慢行",_slow)
	_button(BUTTONS[3],"Enter   停车" if running else "Enter   发车",not running)
	_plate(Rect2(944,631,303,57),BLUE)
	caption("通过  %d / 3      ·      %d%%" % [passed,int(distance/END*100)],Vector2(1096,659),18,ICE)
	_hud()
