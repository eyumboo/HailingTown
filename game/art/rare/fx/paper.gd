extends RefCounted
## 960 × 540 的局部画布。三角形批绘，跨边界的面先裁切。
## 不更改展览馆的 clip_contents、着色器、纹理过滤、缩放或坐标。
const SIZE := Vector2(960,540)
const MID := Vector2(480,270)
const INK := Color("071528")
const PEARL := Color("fff6d8")
const ICE := Color("c2fcff")
var origin: Vector2
var scale: float
var item: RID
var verts := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var faces := 0
var pictures := 0
var eye_uv := Vector2.ZERO
var lo := SIZE
var hi := Vector2.ZERO


func mount(c: Control, box: Rect2) -> void:
	item = c.get_canvas_item()
	scale = minf(box.size.x/SIZE.x,box.size.y/SIZE.y)
	origin = box.get_center()-SIZE*scale*.5
	RenderingServer.canvas_item_add_set_transform(item,Transform2D.IDENTITY)
	RenderingServer.canvas_item_add_rect(item,box,INK)
	RenderingServer.canvas_item_add_set_transform(item,Transform2D(0,Vector2.ONE*scale,0,origin))


func flush() -> void:
	if indices.is_empty(): return
	faces += indices.size()/3
	RenderingServer.canvas_item_add_triangle_array(item,indices,verts,colors)
	verts.clear()
	colors.clear()
	indices.clear()


func finish() -> void:
	flush()
	RenderingServer.canvas_item_add_set_transform(item,Transform2D.IDENTITY)


func image(tex: Texture2D, points: PackedVector2Array, uv: PackedVector2Array,
		mesh: PackedInt32Array, tint := Color.WHITE) -> void:
	if tint.a < .002: return
	flush()
	pictures += 1
	for point in points:
		lo = lo.min(point)
		hi = hi.max(point)
	RenderingServer.canvas_item_add_triangle_array(item,mesh,points,PackedColorArray([tint]),
		uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())


static func pulse(a: float,b: float,d: float,t: float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(b,d,t))


static func v(angle: float, radius := 1.0) -> Vector2:
	return Vector2.from_angle(angle)*radius


static func _clip(p: PackedVector2Array, axis: int, edge: float, signum: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if p.is_empty(): return out
	var a := p[-1]
	for b in p:
		var inside := (b[axis]-edge)*signum>=0
		if inside != ((a[axis]-edge)*signum>=0):
			out.append(a.lerp(b,(edge-a[axis])/(b[axis]-a[axis])))
		if inside: out.append(b)
		a = b
	return out


## 仅接受凸多边形。用同一几何批存放不透明底色、半透明辉光与粒子。
func face(points: PackedVector2Array, col: Color) -> void:
	if col.a < .002: return
	for x in points:
		if x.x<0 or x.x>960 or x.y<0 or x.y>540:
			points = _clip(_clip(_clip(_clip(points,0,0,1),0,960,-1),1,0,1),1,540,-1)
			break
	if points.size()<3: return
	var first := verts.size()
	verts.append_array(points)
	for j in points.size():
		colors.append(col)
		if j>=2:
			indices.append(first)
			indices.append(first+j-1)
			indices.append(first+j)


func quad(a: Vector2,b: Vector2,d: Vector2,e: Vector2,col: Color) -> void:
	face(PackedVector2Array([a,b,d,e]),col)


func rect(x: float,y: float,w: float,h: float,col: Color) -> void:
	if w<.02 or h<.02: return
	quad(Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h),col)


func line(a: Vector2,b: Vector2,w: float,col: Color) -> void:
	if w<.05 or col.a<.002: return
	var n := (b-a).orthogonal().normalized()*(w*.5)
	quad(a+n,a-n,b-n,b+n,col)


func spike(a: Vector2,b: Vector2,w: float,col: Color) -> void:
	if w<.05 or col.a<.002: return
	var n := (b-a).orthogonal().normalized()*(w*.5)
	face(PackedVector2Array([a+n,a-n,b]),col)


func leaf(at: Vector2,angle: float,r: float,w: float,col: Color) -> void:
	var end := v(angle,r)
	var n := v(angle+PI*.5,w)
	quad(at,at+end*.56+n,at+end,at+end*.56-n,col)


func disc(at: Vector2,r: float,col: Color,flat := 1.0,segments := 22,rot := 0.0) -> void:
	if r<.08 or col.a<.002: return
	var points := PackedVector2Array()
	for i in segments:
		points.append(at+v(rot+TAU*i/segments,r)*Vector2(1,flat))
	face(points,col)


func ring(at: Vector2,r: float,weight: float,col: Color,flat := 1.0,rot := 0.0,
		arc := TAU,segments := 32,tilt := 0.0) -> void:
	if weight<.03 or r<.1 or col.a<.002: return
	var inner := maxf(0,r-weight)
	var a := (v(rot)*Vector2(1,flat)).rotated(tilt)
	for i in range(1,segments+1):
		var b := (v(rot+arc*i/segments)*Vector2(1,flat)).rotated(tilt)
		quad(at+a*inner,at+a*r,at+b*r,at+b*inner,col)
		a = b


func glow(at: Vector2,r: float,col: Color,flat := 1.0) -> void:
	if r<.1 or col.a<.002: return
	for j in 6:
		disc(at,r*(1.0-.14*j),Color(col,col.a*(.045+.026*j)),flat,20)


func glint(at: Vector2,r: float,col: Color,angle := 0.0) -> void:
	if r<.08: return
	for i in 4:
		spike(at,at+v(angle+i*PI*.5,r*(1.0 if i%2 else .63)),r*.29,col)
	disc(at,r*.13,Color(PEARL,col.a),1.0,4)


func bolt(a: Vector2,b: Vector2,w: float,col: Color,seed_value: float) -> void:
	var last := a
	var n := (b-a).orthogonal().normalized()
	for i in range(1,10):
		var p := i/9.
		var dst := a.lerp(b,p)+n*sin(p*PI)*sin(4.7*i+seed_value)*(b-a).length()*.101
		line(last,dst,w*3.2,Color(col,col.a*.22))
		line(last,dst,w,col)
		line(last,dst,w*.37,Color(PEARL,col.a))
		last = dst
