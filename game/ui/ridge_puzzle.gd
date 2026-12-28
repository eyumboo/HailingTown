extends "res://ui/ridge_game.gd"
## 道岔看轨道连通，冰镜按入射方向折光，配电盘翻转相邻开关，绞盘保持总配重。
const START := Vector2(170,128)
const CELL := 141
const DIR := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const TRACK := [6,12,0,9,5,6,0,3,9]
const MIRRORS := [0,0,1,2,0,0,2,0,1]
const USE := Rect2(737,450,357,58)
const HELP := Rect2(737,523,357,49)
const INFO := {
	"lever":["锈轨道岔","将西侧信号送到东侧绿灯","转动一小段铁轨","亮起的金线就是已接通的路线。","让弯轨首尾相接，绕开两块封板。"],
	"winch":["船坞绞盘","让三只吊钩同时停在白色刻线","调平水下配重","本钩升一格，右边一钩降一格。","最右一钩牵动最左一钩。"],
	"lens":["霜晶折射镜","将左侧光束送入右上方的冰晶","调整镜面","光遇斜镜转弯，穿过透明冰格。","先观察光束停住的位置。"],
	"relay":["机库配电盘","同时点亮九盏灯，接通检修线","切换十字电路","按下一格，本格与上下左右翻转。","亮灯有光芯，暗灯只有空环。"]
}
var cursor := 0
var tiles := []
var turns := 0
var _odd := []
var _hint := ""
var _path := PackedVector2Array()
var _flow_ok := false


func _restart() -> void:
	title = INFO[kind][0]
	briefing = INFO[kind][1]
	cursor = 0
	turns = 0
	_hint = ""
	_path.clear()
	_flow_ok = false
	_odd.clear()
	match kind:
		"lever": tiles = [3,12,0,12,10,3,0,3,9]
		"lens":
			tiles = [0,0,2,1,0,0,1,0,2]
			cursor = 3
		"winch": tiles = [1,4,1]
		"relay":
			tiles = [1,1,1,1,1,1,1,1,1]
			for n in [0,4,5,7]: _flip(n)
	_trace()


func _box(i: int) -> Rect2:
	if kind=="winch": return Rect2(139+161*i,138,151,410)
	return Rect2(START+Vector2(i%3,i/3)*CELL+Vector2.ONE*4,Vector2.ONE*(CELL-8))


func _trace() -> void:
	if kind not in ["lever","lens"]: return
	_path.clear()
	_flow_ok = false
	var at := Vector2i(0,1)
	var d := 1
	var target := Vector2i(3,1 if kind=="lever" else 0)
	_path.append(_box(3).get_center()-Vector2(132,0))
	# 每格四个入射方向，闭环也不会无限追踪。
	for step in 36:
		var n := at.y*3+at.x
		var center := _box(n).get_center()
		var mask: int = tiles[n]
		if kind=="lever":
			var incoming := (d+2)%4
			if not (mask & (1<<incoming)):
				_path.append(center-Vector2(DIR[d])*70)
				return
			for candidate in 4:
				if candidate!=incoming and (mask & (1<<candidate)):
					d = candidate
					break
		elif mask:
			d = posmod((1 if mask==1 else 3)-d,4)
		_path.append(center)
		at += DIR[d]
		if at==target:
			_path.append(center+Vector2(117,0))
			_flow_ok = true
			return
		if at.x<0 or at.x>2 or at.y<0 or at.y>2:
			_path.append(center+Vector2(DIR[d])*70)
			return


func _flip(n: int) -> void:
	for j in 9:
		if absi(n%3-j%3)+absi(n/3-j/3)<=1: tiles[j] = 1-tiles[j]
	if n in _odd: _odd.erase(n)
	else: _odd.append(n)


func solved() -> bool:
	if kind=="relay": return not tiles.has(0)
	if kind=="winch": return tiles==[2,2,2]
	return _flow_ok


func hint() -> int:
	if solved(): return -1
	if kind=="relay": return _odd[0] if not _odd.is_empty() else -1
	if kind=="winch":
		for j in 3:
			if tiles[j]>2 and tiles[(j+2)%3]<2: return (j+2)%3
		for j in 3:
			if tiles[j]>2: return (j+2)%3
	var target := TRACK if kind=="lever" else MIRRORS
	for i in [3,0,1,4,7,6,8,5,2]:
		if tiles[i]!=target[i]: return i
	return -1


func _help() -> void:
	cursor = maxi(0,hint())
	_hint = "下一步试试第 %d 格" % (cursor+1)


func press(n: int) -> void:
	if done or n<0 or n>=tiles.size(): return
	cursor = n
	_hint = ""
	match kind:
		"lever","lens":
			if not tiles[n]:
				_hint = "这一格不能转动。"
				return
			var mask: int = tiles[n]
			tiles[n] = (((mask<<1)&15) | (mask>>3)) if kind=="lever" else 3-mask
			_trace()
		"winch":
			var other := (n+1)%3
			if tiles[n]>=4 or tiles[other]==0:
				_hint = "绞索已到头，换一个吊钩。"
				return
			tiles[n] += 1
			tiles[other] -= 1
		"relay": _flip(n)
	turns += 1
	queue_redraw()
	if solved(): _finish(true)


func _key(code: Key, down: bool) -> void:
	if not down: return
	match code:
		KEY_ENTER,KEY_E,KEY_SPACE: press(cursor)
		KEY_H: _help()
		KEY_LEFT,KEY_A: cursor = posmod(cursor-1,tiles.size())
		KEY_RIGHT,KEY_D: cursor = (cursor+1)%tiles.size()
		KEY_UP,KEY_W: cursor = posmod(cursor-3,tiles.size())
		KEY_DOWN,KEY_S: cursor = (cursor+3)%tiles.size()
		_:
			if code>=KEY_1 and code<=KEY_9: press(code-KEY_1)


func _mouse(p: Vector2, down: bool) -> void:
	if not down: return
	if USE.has_point(p): press(cursor)
	elif HELP.has_point(p): _help()
	else:
		for i in tiles.size():
			if _box(i).has_point(p):
				press(i)
				return


func auto_complete() -> bool:
	for i in 36:
		if done: break
		press(hint())
	return won


func _draw() -> void:
	if kind=="": return
	_valley(0)
	draw_rect(VIEW,Color("111c36aa"))
	_plate(Rect2(58,97,1158,508),Color("142a40"),COPPER)
	draw_rect(Rect2(668,128,2,440),STEEL)
	for p in [Vector2(78,118),Vector2(78,581),Vector2(1195,118),Vector2(1195,581)]: _lamp(p,true,4)
	if kind=="winch": _hoist()
	else: _board()
	var info: Array = INFO[kind]
	diamond(Vector2(915,145),17,BRASS)
	diamond(Vector2(915,145),11,CREAM)
	star(Vector2(915,145),7,NIGHT)
	caption(info[2],Vector2(915,197),27,CREAM)
	for j in 2: _fit(info[3+j],Vector2(915,260+j*37),430,19,WHITE)
	var status := "已操作 %d 次" % turns
	if kind=="relay": status = "亮灯  %d / 9" % tiles.count(1)
	if kind=="winch": status = "到位  %d / 3" % tiles.count(2)
	caption(status,Vector2(915,359),20,ICE)
	caption(_hint,Vector2(915,402),18,GOLD)
	_button(USE,"Enter   "+{"lever":"顺时针转动","winch":"提升吊钩","lens":"转动镜片","relay":"切换开关"}[kind],true)
	_button(HELP,"H   提示下一步")
	_plate(Rect2(216,635,848,54))
	caption("方向键选择    ·    数字键或鼠标直接操作    ·    R 重新布置    ·    Esc 稍后再来",Vector2(640,662),18,WHITE)
	_hud()


func _hoist() -> void:
	for i in 3:
		var box := _box(i)
		var x := box.get_center().x
		var y: float = 451-47*tiles[i]
		_plate(box,BLUE if cursor==i else NIGHT,GOLD if cursor==i or box.has_point(pointer) else STEEL)
		caption("%d" % (i+1),Vector2(x,166),19,WHITE)
		for s in [-1,1]:
			draw_rect(Rect2(x+14*s-2,210,4,y-210),BRASS)
			for row in 5:
				draw_rect(Rect2(x+47*s-8,449-47*row,16,4),WHITE if row==2 else STEEL)
		draw_circle(Vector2(x,211),25,INK)
		draw_arc(Vector2(x,211),20,0,TAU,20,COPPER,7)
		_lamp(Vector2(x,211),tiles[i]==2,9)
		_plate(Rect2(x-35,y-22,70,44),TEAL if tiles[i]==2 else COPPER,CREAM)
		caption(str(tiles[i]),Vector2(x,y),19,NIGHT)
		draw_arc(Vector2(x,y+28),10,0,PI*1.6,12,GOLD,5)
		caption("牵动 %d" % ((i+1)%3+1),Vector2(x,511),16,ICE)
	for i in 3:
		var x := _box(i).get_center().x
		for side in [-1,1]:
			draw_dashed_line(Vector2(x+side*37,357),Vector2(x+side*74,357),Color("fff8da96"),2,8)


func _board() -> void:
	for i in 9:
		var box := _box(i)
		var p := box.get_center()
		var selected := i==cursor or box.has_point(pointer)
		var mask: int = tiles[i]
		_plate(box,BLUE if selected else NIGHT,GOLD if selected else STEEL)
		if kind=="lever":
			for j in 4:
				if (mask & (1<<j))==0: continue
				var axis := Vector2(DIR[j])
				draw_line(p,p+axis*69,BRASS,23)
				for d in [20,38,56]:
					var at: Vector2 = p+axis*d
					draw_line(at-axis.orthogonal()*16,at+axis.orthogonal()*16,COPPER,7)
				for s in [-8,8]:
					var q: Vector2 = p+axis.orthogonal()*s
					draw_line(q,q+axis*69,DIM,4)
			if not mask:
				for j in [-1,1]: draw_line(p+Vector2(-30,30*j),p+Vector2(30,-30*j),STEEL,9)
			else: draw_circle(p,14,COPPER)
		elif kind=="lens":
			if mask:
				var d := Vector2(37,-37 if mask==1 else 37)
				draw_circle(p,48,BLUE)
				draw_line(p-d,p+d,TEAL,16)
				draw_line(p-d,p+d,WHITE,5)
				star(p-d,7,WHITE)
			else: diamond(p,11,STEEL)
		else:
			draw_circle(p,41,Color("143b53"))
			draw_arc(p,39,0,TAU,24,TEAL if mask else STEEL,5)
			_lamp(p,mask!=0,21)
			if not mask: draw_circle(p,15,NIGHT)
			if absi(cursor%3-i%3)+absi(cursor/3-i/3)<=1: diamond(p+Vector2(47,47),5,GOLD)
		caption(str(i+1),box.position+Vector2(18,18),16,DIM)
	if _path.size()<2: return
	var beam := GOLD if kind=="lever" else ICE
	draw_polyline(_path,Color(beam,0.23),14)
	draw_polyline(_path,beam,5)
	for i in _path.size()-1:
		star(_path[i].lerp(_path[i+1],fmod(clock*1.55,1.0)),6,WHITE)
	var goal := _box(5 if kind=="lever" else 2).get_center()+Vector2(100,0)
	_lamp(_path[0],true,12)
	diamond(goal,21,TEAL)
	diamond(goal,13,WHITE)
	caption("起点",_path[0]+Vector2(0,39),15,PAPER)
	caption("终点",goal+Vector2(0,39),15,ICE)
