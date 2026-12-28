extends RefCounted
## 技能像素笔。按水平色带提交，不改调用方的矩阵、裁剪或混色模式。
## 四边内缩，给战场推镜和震动留余量。坐标始终使用战场的 1280 × 720 空间。

const STEP := 3
const LEFT := 91
const TOP := 159
const COLS := 366
const ROWS := 106

var canvas: CanvasItem
var flip := false
var opacity := 1.0


func _init(c: CanvasItem = null, side := 0) -> void:
	canvas = c
	flip = side == 1


func local(point: Vector2) -> Vector2:
	return Vector2(1280.0 - point.x, point.y) if flip else point


func _span(x: int, y: int, w: int, h: int, color: Color) -> void:
	if y >= ROWS or x >= COLS or w < 1 or h < 1: return
	var x2 := mini(COLS, x+w)
	var y2 := mini(ROWS, y+h)
	x = maxi(0, x)
	y = maxi(0, y)
	if x2 <= x or y2 <= y: return
	color.a *= opacity
	if color.a < 0.025: return
	_emit(COLS-x2 if flip else x, y, x2-x, y2-y, color)


func _emit(x: int, y: int, w: int, h: int, color: Color) -> void:
	canvas.draw_rect(Rect2(LEFT+x*STEP, TOP+y*STEP, w*STEP, h*STEP), color)


func box(at: Vector2, w: float, h: float, color: Color) -> void:
	if w < 0.8 or h < 0.8: return
	var nx := maxi(1, roundi(w/STEP))
	var ny := maxi(1, roundi(h/STEP))
	_span(roundi((at.x-LEFT)/STEP - nx*0.5), roundi((at.y-TOP)/STEP - ny*0.5), nx, ny, color)


## 横向长线只按跨过的行数提交，陡线在相邻行中心之间补齐像素。
func line(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	if width < 0.8 or color.a*opacity < 0.025: return
	if a.y > b.y:
		var tmp := a
		a = b
		b = tmp
	var x := floori((a.x-LEFT)/STEP)
	var y := floori((a.y-TOP)/STEP)
	var dx := floori((b.x-LEFT)/STEP)-x
	var dy := floori((b.y-TOP)/STEP)-y
	var size := maxi(1, roundi(width/STEP))
	var half := size >> 1
	if dy == 0 or dx == 0:
		_span(x + mini(dx, 0)-half, y-half, absi(dx)+size, dy+size, color)
		return
	var slope := float(dx) / dy
	if absi(dx) > dy:
		var last := x
		for i in dy+1:
			var end := x + roundi(slope * minf(i+0.5, dy))
			_span(mini(last, end)-half, y+i-half, absi(end-last)+size, size, color)
			last = end
	else:
		for i in dy+1:
			_span(x + roundi(slope*i)-half, y+i, size, 1, color)


func tri(a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	if color.a * opacity < 0.025: return
	var tmp: Vector2
	if a.y > b.y:
		tmp = a
		a = b
		b = tmp
	if b.y > c.y:
		tmp = b
		b = c
		c = tmp
	if a.y > b.y:
		tmp = a
		a = b
		b = tmp
	if c.y - a.y < 1: return
	var ab := (b.x-a.x) / maxf(0.001, b.y-a.y)
	var bc := (c.x-b.x) / maxf(0.001, c.y-b.y)
	var ac := (c.x-a.x) / (c.y-a.y)
	var first := maxi(0, ceili((a.y-TOP)/STEP-0.5))
	var stop := mini(ROWS, ceili((c.y-TOP)/STEP-0.5))
	for y in range(first, stop):
		var row := TOP + (y+0.5)*STEP
		var start := roundi((a.x+(row-a.y)*ac-LEFT)/STEP)
		var ex := a.x + (row-a.y)*ab if row < b.y else b.x + (row-b.y)*bc
		var end := roundi((ex-LEFT)/STEP)
		_span(mini(start,end), y, maxi(1, absi(end-start)), 1, color)


func spike(base: Vector2, tip: Vector2, radius: float, color: Color) -> void:
	if radius < 0.75: return
	var normal := (tip-base).orthogonal().normalized()*radius
	tri(base+normal, tip, base-normal, color)


func arc(at: Vector2, radii: Vector2, start: float, sweep: float, width: float, color: Color, tilt := 0.0) -> void:
	if radii.x < 1.0 or radii.y < 1.0 or width < 0.8 or color.a*opacity < 0.025: return
	var count := maxi(5, ceili(absf(sweep)*5.0))
	var prev := at + (Vector2.from_angle(start)*radii).rotated(tilt)
	for i in range(1, count+1):
		var point := at + (Vector2.from_angle(start+sweep*i/count)*radii).rotated(tilt)
		var taper := 1.0 if absf(sweep) >= TAU-0.01 else 0.32+0.68*sin(PI*(i-0.5)/count)
		line(prev, point, width*taper, color)
		prev = point


func glint(at: Vector2, radius: float, edge: Color, core: Color) -> void:
	if radius < 2: return
	box(at, radius*1.5, 3.0, edge)
	box(at, 3.0, radius*2.0, edge)
	box(at, radius*0.61, radius*0.61, edge)
	box(at, 3.0, maxf(3.0,radius*0.68), core)
	box(at, radius*0.52, 3.0, core)


## 手绘小块按同色像素合并为一行。图案的句点为透明区域。
func stamp(at: Vector2, sprite: Array, palette: Array, alpha: float, reverse := false, scale := 1) -> void:
	if alpha*opacity < 0.025: return
	var width: int = sprite[0].length()
	var left := roundi((at.x-LEFT)/STEP - width*scale*0.5)
	var top := roundi((at.y-TOP)/STEP - sprite.size()*scale*0.5)
	for i in sprite.size():
		var row: String = sprite[i]
		var x := 0
		while x < width:
			var v := row.unicode_at(x)
			var end := x+1
			while end < width and row.unicode_at(end) == v: end += 1
			if v >= 48:
				var offset := width-end if reverse else x
				_span(left + offset*scale, top+i*scale, (end-x)*scale, scale, Color(palette[v-48],alpha))
			x = end
