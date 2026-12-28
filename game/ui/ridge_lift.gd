extends "res://ui/ridge_game.gd"
## 两座往复升降台。人物随承载面运动，齐平时能直接走过接缝，也能在空中落上移动台。
const EDGES := [Vector2(32,255),Vector2(269,504),Vector2(518,747),Vector2(761,996),Vector2(1010,1250)]
const BUTTONS := [Rect2(59,632,196,56),Rect2(270,632,196,56),Rect2(482,632,210,56),Rect2(709,632,224,56)]
const SPEED := 217.0
const GRAVITY := 990.0
var feet := Vector2.ZERO
var support := 0
var checkpoint := false
var brake := false
var _left := false
var _right := false
var _walk := 0
var _facing := 2
var _stride := 0.0
var _vy := 0.0
var _time := 0.0
var _grace := 0.0
var _buffer := 0.0


func _restart() -> void:
	title = "赤铜升降井"
	briefing = "等平台齐平再走上去，搭两次升降台，到右上方出口。"
	feet = Vector2(614,371) if checkpoint else Vector2(127,522)
	support = 2 if checkpoint else 0
	brake = false
	_left = false
	_right = false
	_facing = 2
	_stride = 0
	_walk = 0
	_time = 0
	_vy = 0
	_grace = 0.09
	_buffer = 0


func deck_y(i: int) -> float:
	if i%2==0: return 522-151*(i/2)
	var phase := fmod(_time+(2.7 if i==3 else 0.0),6.4)
	var u := clampf((minf(phase,6.4-phase)-0.85)/1.5,0,1)
	return 522-(151 if i==3 else 0)-151*(0.5-0.5*cos(PI*u))


func _on_deck(i: int) -> bool:
	return feet.x>=EDGES[i].x-8 and feet.x<=EDGES[i].y+8


func _key(code: Key, down: bool) -> void:
	if code in [KEY_LEFT,KEY_A]:
		_walk = 0
		_left = down
	if code in [KEY_RIGHT,KEY_D]:
		_walk = 0
		_right = down
	if down and code in [KEY_SPACE,KEY_UP,KEY_W,KEY_ENTER]: _buffer = 0.14
	if down and code==KEY_E: brake = not brake


func _mouse(p: Vector2, down: bool) -> void:
	if not down: return
	for i in 4:
		if not BUTTONS[i].has_point(p): continue
		match i:
			0,1:
				var sign_x := -1 if i==0 else 1
				_walk = sign_x if _walk!=sign_x else 0
			2: _key(KEY_SPACE,true)
			3: _key(KEY_E,true)


func advance(delta: float) -> void:
	if done or failure!="" or delta<=0: return
	var steps := maxi(1,ceili(delta*120))
	for tick in steps:
		_step(delta/steps)
		if done or failure!="": return


func _step(dt: float) -> void:
	if not brake: _time += dt
	if support>=0:
		feet.y = deck_y(support)
		_grace = 0.09
	else: _grace = maxf(0,_grace-dt)
	if _buffer>0 and _grace>0:
		_buffer = 0
		_grace = 0
		_vy = -356
		support = -1
	_buffer = maxf(0,_buffer-dt)
	var dir := int(_right)-int(_left) if _left or _right else _walk
	if dir!=0:
		_facing = 2 if dir>0 else 1
		_stride = fmod(_stride+dt*11,4.0)
		feet.x = clampf(feet.x+dir*dt*SPEED,54,1225)
	else: _stride = 0
	if support>=0 and not _on_deck(support):
		support = -1
		for i in 5:
			if _on_deck(i) and absf(feet.y-deck_y(i))<10:
				support = i
				feet.y = deck_y(i)
				break
	if support<0:
		var before := feet.y
		_vy += GRAVITY*dt
		feet.y += _vy*dt
		if _vy>=0:
			for i in 5:
				var y := deck_y(i)
				if _on_deck(i) and before<=y+1.5 and feet.y>=y:
					feet.y = y
					_vy = 0
					support = i
					break
	if support==2 and feet.x>538: checkpoint = true
	if support==4 and feet.x>=1150: _finish(true)
	elif feet.y>602: failure = "落在了安全网上。从中层重新出发。" if checkpoint else "落在了安全网上。等绿灯亮起再过桥。"


func auto_complete() -> bool:
	if done: return won
	reset()
	# 等台、刹住、步行过缝、松闸。与实际按键走同一组重力及落脚检查。
	for i in range(support,4):
		for tick in 420:
			if absf(deck_y(i)-deck_y(i+1))<0.1: break
			advance(1./60)
		_key(KEY_E,true)
		_key(KEY_RIGHT,true)
		var target: float = (EDGES[i+1].x+EDGES[i+1].y)*0.5 if i<3 else 1154.0
		for tick in 150:
			if feet.x>=target or done or failure!="": break
			advance(1./60)
		_key(KEY_RIGHT,false)
		if done or failure!="": break
		_key(KEY_E,true)
		if support!=i+1: return false
	return won


func _shaft(i: int) -> void:
	var x := int(EDGES[i].x)
	var w := int(EDGES[i].y)-x
	var top := 220 if i==1 else 109
	var y := roundf(deck_y(i))
	if i%2==0:
		draw_rect(Rect2(x+5,y,w-10,660-y),Color("20273a"))
		for k in 9:
			draw_rect(Rect2(x+8+24*k,y+12,8,585-y),Color("354051"))
		for j in 5:
			var p := Vector2(x+10,y+38+j*81)
			draw_line(p,p+Vector2(w-20,0),NIGHT,8)
			draw_line(p,p+Vector2(w-20,77),STEEL,5)
			draw_line(p+Vector2(0,77),p+Vector2(w-20,0),STEEL,5)
	else:
		for pin in [x+21,x+w-21]:
			draw_rect(Rect2(pin-5,top,10,628-top),NIGHT)
			draw_rect(Rect2(pin-2,top,4,y-top),COPPER)
			draw_circle(Vector2(pin,top),17,NIGHT)
			draw_circle(Vector2(pin,top),12,BRASS)
			var v := Vector2.from_angle(y/17.)*11
			draw_line(Vector2(pin,top)-v,Vector2(pin,top)+v,CREAM,3)
			draw_circle(Vector2(pin,top),4,NIGHT)
		draw_rect(Rect2(x+38,top-5,w-76,10),NIGHT)
		var aligned := absf(y-deck_y(i-1))<10 or absf(y-deck_y(i+1))<10
		_plate(Rect2(x+53,top-18,w-106,37),BLUE)
		caption("已制动" if brake else ("齐平" if aligned else "升降中"),Vector2(x+w*0.5,top),16,ICE if aligned else CREAM)
		for side in [x+14,x+w-14]:
			draw_circle(Vector2(side,y-10),9,NIGHT)
			draw_circle(Vector2(side,y-10),6,TEAL if aligned else CORAL)
	draw_rect(Rect2(x,y,w,30),NIGHT)
	draw_rect(Rect2(x+2,y,w-4,5),TEAL if i%2 else CREAM)
	draw_rect(Rect2(x+4,y+8,w-8,15),BRASS if i%2 else STEEL)
	for k in 9:
		var p := Vector2(x+11+k*23,y+19)
		if i%2: draw_line(p,p+Vector2(10,-10),NIGHT,6)
		else: draw_rect(Rect2(p.x,p.y-6,5,5),DIM)


func _draw() -> void:
	if kind=="": return
	_valley(335)
	draw_rect(VIEW,Color("14213952"))
	for i in 5: _shaft(i)
	for i in [0,2,4]:
		var p := Vector2([120,632,1186][i/2],deck_y(i)-24)
		draw_rect(Rect2(p.x+20,p.y-65,8,89),NIGHT)
		draw_rect(Rect2(p.x+20,p.y-64,3,84),COPPER)
		_plate(Rect2(p.x-50,p.y-103,128,40),BLUE,BRASS)
		caption(["下井口","已记录" if checkpoint else "中继台","上层出口"][i/2],p+Vector2(14,-84),16,CREAM)
		_lamp(p+Vector2(65,-85),i!=2 or checkpoint,5)
	if support>=0: draw_rect(Rect2(feet.x-20,feet.y-3,40,4),Color("021025aa"))
	_hero(feet,2 if support<0 else int(_stride),_facing)
	for i in 26:
		var p := Vector2(i*52,594)
		draw_line(p,p+Vector2(44,21),BRASS,3)
		draw_line(p+Vector2(0,21),p+Vector2(44,0),BRASS,3)
	_plate(Rect2(27,94,560,52))
	caption("等绿灯走过接缝   ·   跳跃可补高度   ·   E 可刹停平台",Vector2(307,119),18,ICE)
	_button(BUTTONS[0],"←   左行",_walk<0 or _left)
	_button(BUTTONS[1],"→   右行",_walk>0 or _right)
	_button(BUTTONS[2],"空格   跳跃")
	_button(BUTTONS[3],"E   松开制动" if brake else "E   制动",brake)
	caption("鼠标再次点方向可停步",Vector2(1071,661),17,WHITE)
	_hud()
