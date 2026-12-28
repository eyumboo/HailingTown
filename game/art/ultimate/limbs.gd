extends RefCounted
## 原有三套分件关节沿用动作脚本。别的终形按翼根、角、颊、尾等位置建立局部骨架。
## 只缓存静止顶点、纹理坐标和权重。每帧重新解算肢端在景深内的转动，不累积状态。
const Book := preload("folio.gd")
const Ink := preload("ink.gd")
const Roster := preload("res://art/duel/roster.gd")
const PARTS := {
	51: preload("res://art/motion/reed_2.gd"),
	52: preload("res://art/motion/crag_2.gd"),
	55: preload("res://art/motion/ray_2.gd")
}
const GRID := 24
static var rigs := {}
var rest := PackedVector3Array()
var uv := PackedVector2Array()
var indices := PackedInt32Array()
var weights := []
var pivots := PackedVector3Array()
var axes := PackedVector3Array()
var anchors := PackedInt32Array()


func _bind(f: Book, tex: AtlasTexture) -> void:
	var ratio := tex.region.size/maxf(tex.region.size.x,tex.region.size.y)
	for j: Array in f.joints:
		var a := (Vector2(j[0],j[1])-Vector2(50,50))*ratio
		var b := (Vector2(j[2],j[3])-Vector2(50,50))*ratio
		var z := (b-a).normalized().orthogonal()
		pivots.append(Vector3(a.x,a.y,0))
		axes.append(Vector3(z.x*.7,z.y*.7,1).normalized())
		anchors.append(roundi(j[3]*GRID*.01)*(GRID+1)+roundi(j[2]*GRID*.01))
		weights.append(PackedFloat32Array())
	for y in GRID+1:
		for x in GRID+1:
			var coord := Vector2(x,y)/GRID
			var point := (coord*100-Vector2(50,50))*ratio
			rest.append(Vector3(point.x,point.y,0))
			uv.append((tex.region.position+coord*tex.region.size)/tex.atlas.get_size())
			for k in f.joints.size():
				var j: Array=f.joints[k]
				var distance := (100*coord).distance_to(Vector2(j[2],j[3]))
				weights[k].append(1.0-smoothstep(.19*j[5],1.46*j[5],distance))
			if x and y:
				var i := rest.size()-1
				indices.append_array(PackedInt32Array([i-GRID-2,i-1,i,i-GRID-2,i,i-GRID-1]))


func _body(c: Control, f: Book, tex: AtlasTexture, center: Vector2, size: float, tilt: float, t: float) -> void:
	var rotations := []
	var flex := Ink.pulse(.04,.43,.74,t)
	var drive := Ink.pulse(.59,.82,1.19,t)
	var breath := sin(t*TAU*f.beat)
	for k in pivots.size():
		var lag := .35*k if f.act!=Book.Act.沉肩 else 0.0
		var twist := .57*sin(t*TAU*f.beat-lag)+.58*flex-.75*drive
		rotations.append(Basis(axes[k],deg_to_rad(f.joints[k][4])*twist))
	var points := PackedVector2Array()
	points.resize(rest.size())
	var view := Transform2D(tilt,Vector2(-size,size)*.01,0,center)
	for i in rest.size():
		var v := rest[i]
		for k in pivots.size():
			var w: float=weights[k][i]
			if w<=.002: continue
			var arm := v-pivots[k]
			v += ((rotations[k] as Basis)*arm-arm)*w
		var z := 275.0/(275.0+v.z)
		points[i] = view*(Vector2(v.x,v.y*(1+.021*breath))*z)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),indices,points,PackedColorArray([Color.WHITE]),uv,PackedInt32Array(),PackedFloat32Array(),tex.atlas.get_rid())
	_accents(c,f,points,view,t)


# 从本帧变换后的关节远端取点，让蓄力时的光和水珠跟随翅尖、脚踝或触须。
func _accents(c: Control, f: Book, points: PackedVector2Array, view: Transform2D, t: float) -> void:
	var pulse := Ink.pulse(.13,.49,.84,t)
	if pulse<.01: return
	var tip := points[anchors[0]]
	var far := points[anchors[1]]
	var a := Color(f.light,pulse*.92)
	var b := Color(f.hot,pulse*.81)
	match f.n:
		1,2,4,5,11,53:
			for i in 10:
				var u := fposmod(t*2+i*.381,1)
				var joint := far if f.n in [4,5,11] and i%2 else tip
				var dust := joint+Vector2(31*sin(u*5+i),-122*u)
				Ink.spike(c,dust,dust+Vector2(-7,19),10,Color(f.light,sin(u*PI)*pulse))
			Ink.glow(c,tip,68,b)
		3,7,12,15,38,40:
			for i in 6:
				var u := fposmod(t*1.65+i/6.0,1)
				var fall := f.n in [12,38]
				var water := tip+Vector2(23*sin(u*5+i),(108 if fall else -109)*u)
				c.draw_circle(water,(6+i)*sin(PI*u),Color(f.hot,.51*pulse))
				Ink.orbit(c,water,Vector2.ONE*(6+i)*sin(PI*u),a,2,3.61,1.89)
		6,8,14,17,19,20,34,46,56:
			for i in 3:
				var u := fposmod(t*2+i/3.0,1)
				var at := far if f.n==34 and i%2 else tip
				Ink.orbit(c,at,Vector2(83,46)*u,Color(f.light,pulse*(1-u)),6*(1-u),0,TAU,-.39)
		13,16,21,23,24,26,28,30,36,39,49:
			Ink.gleam(c,tip,53*pulse,a,-.39,.49)
			Ink.gleam(c,far,37*pulse,b,.34,.74)
		27,29,41,42,43,47,48:
			for v in [tip,far]:
				Ink.glitter(c,v,Vector2(57,59),t*1.14,a,12)
		9,10,22,25,32,33,35,37,50,54:
			var center := view.origin
			for v: Vector2 in [tip,far]:
				var axis := (v-center).normalized()
				for i in 3:
					var q := v+axis.rotated(.27*(i-1))*18
					Ink.spike(c,q,q+axis.rotated((i-1)*.59)*51,13*pulse,a)


static func draw(c: Control, f: Book, base: Transform2D, origin: Vector2, span: float, t: float) -> void:
	var tex := Roster.texture(f.art) as AtlasTexture
	var wind := Ink.pulse(.0,.46,.83,t)
	var shoot := smoothstep(.62,1,t)
	var phase := t*f.beat*TAU
	var delta := Vector2.ZERO
	var turn := 0.0
	var scale := 1.0
	match f.act:
		Book.Act.冲撞:
			delta=Vector2(-wind*.64+shoot*2.4,wind-.9*shoot)
			turn=.12*wind-.25*shoot
		Book.Act.游弋:
			delta=Vector2(-.6*cos(t*PI),sin(phase-.5)*.79)
			turn=.17*cos(phase-.54)
		Book.Act.飞掠:
			delta=Vector2(t-.56+1.35*shoot,.42*sin(phase)-shoot)
			turn=.14*sin(phase)-.23*shoot
		Book.Act.轮转:
			delta=Vector2(t-.57+1.26*shoot,-sin(t*PI))
			turn=TAU*(smoothstep(-.19,.22,t)+smoothstep(.59,1.09,t))
		Book.Act.点头:
			delta=Vector2(.59*sin(phase),.5-.73*cos(phase))
			turn=.19*sin(phase)
		Book.Act.俯冲:
			delta=Vector2(-.53*wind+2.4*shoot,-.66*wind+1.95*shoot)
			turn=-.19*wind+.53*shoot
		Book.Act.横劈:
			delta=Vector2(-.52*wind+1.91*shoot,.4*cos(phase))
			turn=.15-.36*wind+.61*shoot
		Book.Act.弹跳:
			delta=Vector2(.42*sin(phase),.54-absf(sin(phase*.5)))
			turn=.11*cos(phase)
		Book.Act.沉肩:
			delta=Vector2(.32*sin(phase),-.5+wind-.34*shoot)
			scale=1.0-.08*wind+.15*shoot
		Book.Act.跃起:
			delta=Vector2(t-.52+.84*shoot,.48-sin(PI*t))
			turn=-.27*wind+.34*shoot
	var enter := 1-smoothstep(0,.19,t)
	var center := origin+delta*f.travel-Vector2(105,29)*enter
	var size := span*scale*(.9+.13*smoothstep(.01,.54,t)+.061*shoot)
	if PARTS.has(f.n):
		var foot := center+Vector2(0,size*.4)
		var root := base*Transform2D(turn,Vector2.ONE*size/278,0,foot)
		PARTS[f.n].draw(c,root,"signature",.05+.29*t+.11*shoot,t*1.73,Color.WHITE)
		c.draw_set_transform_matrix(base)
		return
	if not rigs.has(f.n):
		var puppet := new()
		puppet._bind(f,tex)
		rigs[f.n]=puppet
	if f.act in [Book.Act.冲撞,Book.Act.横劈,Book.Act.飞掠,Book.Act.俯冲,Book.Act.轮转]:
		for j in [2,1]:
			var w := size*tex.region.size.x/maxf(tex.region.size.x,tex.region.size.y)
			Ink.echo(c,tex,center-Vector2(27,6)*j*(.75+2*shoot),w,turn-.073*j,true,Color(f.hot,.29-.093*j))
	rigs[f.n]._body(c,f,tex,center,size,turn,t)
