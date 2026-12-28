extends RefCounted
## 织澜翼鳐。躯干、左右胸鳍、两道长飘带及尾叶有各自的骨骼和遮挡层。
const ATLAS := preload("res://art/motion/ray_2.png")
const MIRROR := Transform2D(Vector2.LEFT,Vector2.DOWN,Vector2.ZERO)
const BODY := Rect2(55,177,499,392)
const PETALS := [Rect2(738,767,410,150),Rect2(775,962,343,140)]
const TIPS := [Vector2(760,877),Vector2(795,1075)]
const WING_RECTS := [Rect2(680,58,446,515),Rect2(18,751,581,367)]
const WING_PIVOTS := [Vector2(900,560),Vector2(31,1048)]
const ROOTS := [Vector2(-95,-66),Vector2(-87,-70)]
const SCALE := [0.332,0.399]
const ANGLE := [0.068,0.149]
const SECTIONS := 7
# 胸鳍从脊线向外逐节接力。每片鳍的原始贴图坐标只分段一次。
static var _meshes := []

# 俯仰角、近翼上扬、远翼上扬、尾部收紧。动作在 0.42 接触。
const REST := Vector4(0,0.2,0.07,0)
const KEYS := {
	"physical": [
		[0.0,REST], [0.21,Vector4(-0.13,0.94,0.24,0.29)],
		[0.34,Vector4(0.09,0.51,0.10,0.51)], [0.42,Vector4(0.15,-0.12,-0.28,0.77)],
		[0.59,Vector4(0.045,0.10,-0.22,0.53)], [0.78,Vector4(-0.09,0.68,0.26,-0.04)], [1.0,REST]],
	"special": [
		[0.0,REST], [0.22,Vector4(0.11,-0.14,-0.46,-0.22)],
		[0.36,Vector4(-0.03,0.72,0.18,0.05)], [0.42,Vector4(-0.09,1.04,0.38,0.33)],
		[0.57,Vector4(-0.07,0.81,0.32,0.52)], [0.81,Vector4(0.045,-0.09,-0.31,0.14)], [1.0,REST]],
	"signature": [
		[0.0,REST], [0.14,Vector4(0.08,-0.12,-0.26,-0.14)],
		[0.27,Vector4(-0.16,1.06,0.23,0.55)], [0.37,Vector4(-0.04,0.90,-0.39,0.88)],
		[0.42,Vector4(0.12,1.06,-0.74,1.0)], [0.54,Vector4(0.14,0.54,-0.45,0.87)],
		[0.68,Vector4(0.015,-0.07,0.28,0.46)], [0.83,Vector4(-0.09,0.71,0.15,-0.1)], [1.0,REST]],
	"guard": [
		[0.0,REST], [0.18,Vector4(-0.12,1.03,-0.54,-0.47)],
		[0.33,Vector4(-0.075,0.84,-0.43,-0.30)], [0.76,Vector4(-0.09,0.91,-0.49,-0.28)], [1.0,REST]],
	"hit": [
		[0.0,REST], [0.105,Vector4(0.19,0.03,-0.66,0.19)],
		[0.30,Vector4(-0.12,0.83,0.21,-0.30)], [0.57,Vector4(0.045,-0.055,-0.35,0.06)], [1.0,REST]],
	"faint": [
		[0.0,REST], [0.18,Vector4(0.08,0.75,0.16,0.23)],
		[0.52,Vector4(-0.18,0.07,-0.82,-0.41)], [0.72,Vector4(-0.12,0.14,-0.91,-0.6)],
		[1.0,Vector4(-0.14,-0.06,-1.0,-0.72)]]
}

# 星点在浪上依次破开、起沫、分叉、散开。逐帧绘制各帧内的水平像素段。
const SPARKLE := [
	[-1,0,2],
	[0,-1,1, -1,0,3, 0,1,1],
	[0,-2,1, -1,-1,2, -2,0,5, 0,1,1, 0,2,1],
	[0,-3,1, 0,-2,1, -1,-1,3, -3,0,7, -1,1,3, 0,2,1, 0,3,1],
	[-2,-2,1, 1,-2,1, 0,-1,1, -3,0,2, 1,0,2, -1,1,1, 1,2,1],
	[-3,-2,1, 2,-3,1, -1,0,1, 3,1,1, -2,2,1],
	[-3,-3,1, 4,1,1]
]


static func _pose(clip: String, p: float, clock: float) -> Vector4:
	var phase := 3.85*clock
	var idle := Vector4(0.029*sin(phase-0.8),0.23+0.35*sin(phase),0.028+0.18*sin(phase-0.24),0.025*cos(phase))
	if clip=="move":
		var dart := 7.15*clock
		return Vector4(0.028+0.05*sin(dart-0.4),0.38+0.52*sin(dart),0.03+0.29*sin(dart-0.28),0.35)
	if clip=="low":
		return Vector4(-0.085+0.018*sin(phase),0.07+0.12*sin(phase*0.63),-0.33+0.12*sin(phase*0.63),-0.29)
	if not KEYS.has(clip):
		return idle
	var frames: Array = KEYS[clip]
	for i in range(1,frames.size()):
		if p<=frames[i][0]:
			var a: Vector4 = idle if i==1 else frames[i-1][1]
			var b: Vector4 = idle if i==frames.size()-1 and clip!="faint" else frames[i][1]
			return a.lerp(b,smoothstep(frames[i-1][0],frames[i][0],p))
	return idle


# 按翼展坐标裁分四边形。斜着分区能让翼根沿背脊固定，不因拍动而露缝。
static func _clip(points: PackedVector2Array, axis: Vector2, plane: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	var a := points[-1]
	var da := a.dot(axis)-plane
	for b in points:
		var db := b.dot(axis)-plane
		if (da<0)!=(db<0):
			result.append(a.lerp(b,da/(da-db)))
		if db>=0:
			result.append(b)
		a = b
		da = db
	return result


static func _make_wing(side: int) -> Dictionary:
	var r: Rect2 = WING_RECTS[side]
	var origin: Vector2 = WING_PIVOTS[side]
	var chord := Vector2(216,-238).normalized() if side==0 else Vector2(214,-263).normalized()
	var span := Vector2(-chord.y,chord.x)*(1.0 if side>0 else -1.0)
	var corners := PackedVector2Array([r.position,r.position+Vector2(r.size.x,0),r.end,r.position+Vector2(0,r.size.y)])
	var bands := []
	var width := (412.0 if side==0 else 316.0)/SECTIONS
	var start := origin.dot(span)
	for i in SECTIONS:
		var patch := corners
		if i>0:
			patch = _clip(patch,span,start+width*i)
		if i<SECTIONS-1:
			patch = _clip(patch,-span,-start-width*(i+1))
		var uv := PackedVector2Array()
		var xy := PackedVector2Array()
		for v in patch:
			uv.append(v/1254.0)
			xy.append(Vector2((v-origin).dot(span)-width*i,(v-origin).dot(chord)))
		bands.append([xy,uv])
	return {"bands":bands,"width":width,"s":span.rotated(ANGLE[side]),"c":chord.rotated(ANGLE[side])}


static func _star(c: CanvasItem, anchor: Vector2, t: float, color: Color) -> void:
	if t<0 or t>=1:
		return
	var pixels: Array = SPARKLE[int(t*7)]
	for i in range(0,pixels.size(),3):
		var at := anchor+Vector2(pixels[i],pixels[i+1])*1.72
		var extent := Vector2(pixels[i+2]*1.74,1.82)
		c.draw_rect(Rect2(at+Vector2(0,1.45),extent),color*Color("38e9ff"))
		c.draw_rect(Rect2(at,extent),color*Color("ffffeb"))


static func _wing(c: CanvasItem, spine: Transform2D, side: int, action: String, p: float, clock: float, tint: Color) -> void:
	var shape: Dictionary = _meshes[side]
	var bands: Array = shape.bands
	var scale: float = SCALE[side]
	var start: Vector2 = ROOTS[side]
	var span: Vector2 = shape.s
	var chord: Vector2 = shape.c
	var gleam := fposmod(clock+0.9*side,2.6)*1.1
	if action in ["signature","special","physical"]:
		gleam = (p-0.16)*1.82
	if action in ["low","hit","faint"]:
		gleam = -1
	var prev := start
	var colors := PackedColorArray([tint])
	var joints: Array[Transform2D] = []
	c.draw_set_transform_matrix(spine)
	# 远端关节延迟接力，鳍面随上扬角做透视缩短，整片鳍的根始终钉住脊线。
	for i in SECTIONS:
		var off := float(i)/(SECTIONS-1)
		var delay := 0.076*off
		var lp := maxf(0.0,p-delay*(1-smoothstep(0.75,1,p)))
		var state := _pose(action,lp,clock-0.27*off)
		var angle := clampf((state.y if side==1 else state.z)*(0.76+0.53*off),-0.81,0.86)
		var tangent := Vector2(span.x*(0.54+0.46*cos(angle)),span.y*cos(angle)-0.72*sin(angle))
		var bone := Transform2D(tangent*scale,chord*scale,prev)
		joints.append(bone)
		var patch: Array = bands[i]
		c.draw_polygon(bone*patch[0],colors,patch[1],ATLAS)
		prev = bone*Vector2(shape.width,0)
	# 从第一道卷浪滑至第二道浪尖的三粒逐帧星沫。
	for j in 3:
		var bone := joints[j+1]
		var place := Vector2(16+3*j,(106+75*j) if side==1 else (73+32*j))
		_star(c,bone*place,(gleam-0.21*j)*2.8,tint)


# 飘带横截面从深色轮廓过渡到蓝色高光。沿弧线逐渐收细，摆动时高光偏向外缘。
const EDGE := [-1.0,-0.79,-0.55,-0.26,0.08,0.51,0.77,1.0]
const INK := [Color("0b1240"),Color("121c57"),Color("1c438c"),Color("638de7"),
	Color("3872c3"),Color("203679"),Color("111d55"),Color("0b133e")]


static func _taper(c: CanvasItem, path: PackedVector2Array, swing: float, tint: Color) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var count := EDGE.size()
	for i in path.size():
		var t := float(i)/(path.size()-1)
		var tangent := path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]
		var radius := lerpf(5.4,2.45,t)+0.67*sin(12*t+swing)
		var normal := Vector2(-tangent.y,tangent.x).normalized()*radius
		for j in count:
			var shift: float = EDGE[j]
			var shade: Color = INK[j]
			if j==3 or j==4:
				shift += 0.17*cos(10*t+swing)
				shade = shade.lerp(Color("7effff"),maxf(0.0,sin(swing-12*t))*0.55)
			points.append(path[i]+normal*shift)
			colors.append(shade*tint)
			if i>0 and j>0:
				var a := i*count+j
				indices.append_array(PackedInt32Array([a,a-1,a-count-1,a-count-1,a-count,a]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),indices,points,colors)


# 两条飘带由近脊、外摆、回卷和叶梗接力。最后一节与叶片的细柄共用切线。
static func _ribbon(c: CanvasItem, spine: Transform2D, which: int, state: Vector4, clock: float, down: float, tint: Color) -> void:
	var swing := clock*3.05-which*1.13
	var trail := state.w
	var drag := maxf(0,trail)
	var sag := down*56+maxf(-trail,0)*18
	var sway := sin(swing)*8*(1-down)
	var anchors: Array[Vector2] = [Vector2(1,-121)]
	if which==0:
		anchors.append_array([Vector2(63+drag*10,-153+sway*0.42+sag*0.4),
			Vector2(56+drag*27,-197+sway+sag*0.74),Vector2(-4+drag*68,-220+8*cos(swing)+sag)])
	else:
		anchors.append_array([Vector2(-52+drag*77,-157+sway*0.5+sag*0.4),
			Vector2(-26+drag*57,-179+sway+sag*0.75),Vector2(39+drag*23,-160-sway*0.5+sag*0.85),
			Vector2(104+drag*9,-197+sway+sag),Vector2(128+4*sin(swing),-189+7*cos(swing)+sag),
			Vector2(116+5*sin(swing),-168+7*cos(swing)+sag)])
	var tilt := 0.34+0.19*sin(swing-1.2) if which==0 else -0.32+0.2*sin(swing-0.4)
	var rot := PI+tilt+0.19*down
	var turn := 0.91+0.19*sin(swing-0.9)
	var leaf := Transform2D(rot,Vector2(0.166,0.168*turn),0,anchors[-1])
	var stem := leaf.basis_xform(Vector2(0.80,-0.60)).normalized()
	var path := PackedVector2Array()
	for i in range(anchors.size()-1):
		var a := anchors[maxi(0,i-1)]
		var b := anchors[i]
		var end := anchors[i+1]
		var d := anchors[i+2] if i+2<anchors.size() else end+stem*b.distance_to(end)
		for j in 10:
			path.append(b.cubic_interpolate(end,a,d,j*0.1))
	path.append(anchors[-1])
	path.append(anchors[-1]+stem*3.3)
	c.draw_set_transform_matrix(spine)
	_taper(c,path,swing,tint)
	var r: Rect2 = PETALS[which]
	c.draw_set_transform_matrix(spine*leaf)
	c.draw_texture_rect_region(ATLAS,Rect2(r.position-TIPS[which],r.size),r,tint)


static func draw(c: CanvasItem, root: Transform2D, action: String, p: float, clock: float, tint: Color) -> void:
	if _meshes.is_empty():
		_meshes = [_make_wing(0),_make_wing(1)]
	var pose := _pose(action,p,clock)
	var down := smoothstep(0.23,0.78,p) if action=="faint" else 0.0
	var center := Vector2(-6,-103)
	var spine := root*MIRROR*Transform2D(pose.x,Vector2.ONE*0.941,0,center+Vector2(6,7+down*2))*Transform2D(0,-center)
	_ribbon(c,spine,0,pose,clock,down,tint)
	_ribbon(c,spine,1,pose,clock,down,tint)
	_wing(c,spine,0,action,p,clock,tint)
	var body := Transform2D(0,Vector2.ONE*0.343,0,Vector2(-106,-57))
	c.draw_set_transform_matrix(spine*body)
	c.draw_texture_rect_region(ATLAS,Rect2(BODY.position-Vector2(126,494),BODY.size),BODY,tint)
	_wing(c,spine,1,action,p,clock,tint)
	c.draw_set_transform_matrix(root)
