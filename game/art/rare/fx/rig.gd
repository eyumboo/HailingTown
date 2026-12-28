extends "score.gd"
## 只从 rare 解开图集，眼、剪影、动作与残像共用同一份 UV。模型统一面向右。
## 只缓存拓扑，不缓存纹理或阶段。四肢绕关节转动，头脸保持刚性。
const N := 16
const STRIP := [0,1,2,0,2,3]
static var grid := PackedInt32Array()
var atlas: Texture2D
var region: Rect2
var eye: Vector2
var left: bool
var coords := PackedVector2Array()
var sprite := PackedVector2Array()


func bind(form: Dictionary) -> bool:
	atlas = form.get("rare")
	if atlas==null: return false
	region = Rect2(Vector2.ZERO,atlas.get_size())
	if not region.has_area(): return false
	while atlas is AtlasTexture:
		var page := atlas as AtlasTexture
		region.position += page.region.position
		atlas = page.atlas
		if not atlas: return false
	left = form.left
	eye = form.eye
	if left: eye.x = 1.-eye.x
	eye_uv = uv_of(eye)
	position_actor(region.size,eye)
	if grid.is_empty():
		for y in N:
			for x in N:
				var i := x+y*(N+1)
				grid.append_array(PackedInt32Array([i,i+1,i+N+2,i,i+N+2,i+N+1]))
	_build()
	return true


func uv_of(q: Vector2) -> Vector2:
	if left: q.x = 1.-q.x
	var inset := Vector2(.68,.68).min(region.size*.25)
	var px := (q*region.size).clamp(inset,region.size-inset)
	return (region.position+px)/atlas.get_size()


func _bone(a: Vector2,b: Vector2,r: float,rad: float,axis: Vector3) -> void:
	var rot := Basis(axis.normalized(),rad)
	var pivot := Vector3(a.x*body_size.x,a.y*body_size.y,0)
	var reach := Vector2(r*body_size.x,r*body_size.y)
	var end := b*body_size
	var j := 0
	for y in N+1:
		for x in N+1:
			var q := Vector2(x,y)/N
			var dist := ((q*body_size-end)/reach).length_squared()
			if dist<1.:
				var weight := (1.-smoothstep(.07,1.,dist))*smoothstep(.105,.27,q.distance_to(eye))
				var arm := Vector3(sprite[j].x,sprite[j].y,0)-pivot
				var delta := rot*arm-arm
				var z := maxf(body_size.x,body_size.y)*3.8
				var view := z/(z+delta.z*weight)
				sprite[j] += (Vector2(delta.x,delta.y)*weight+sprite[j]*(1.-view)*.27)*view
			j+=1


func _build() -> void:
	for y in N+1:
		for x in N+1:
			var q := Vector2(x,y)/N
			sprite.append(q*body_size)
			coords.append(uv_of(q))
	var run := act=="move"
	var swing := sin(step)
	var drive := .46*charge-release*.49+shock*.22
	var stride := (.138 if run else .019)*swing+drive*.092
	var flap := (.226 if run else .113)*sin(step-.38)+drive*.196
	var tail := Vector3(.36,.57,1)
	var front := Vector3(.21,.85,-1)
	match gait:
		Gait.SWIM, Gait.FLOAT:
			_bone(Vector2(.39,.54),Vector2(.095,.57),.41,flap,tail)
			_bone(Vector2(.55,.65),Vector2(.52,.96),.39,.116*sin(step-.75)+drive*.11,front)
			_bone(Vector2(.51,.4),Vector2(.35,.09),.31,-flap*.56,tail)
		Gait.FLY:
			_bone(Vector2(.43,.48),Vector2(.22,.175),.422,flap,Vector3(1.5,.37,.63))
			_bone(Vector2(.58,.46),Vector2(.788,.154),.354,-flap,Vector3(1.35,.44,.62))
			_bone(Vector2(.39,.59),Vector2(.146,.805),.32,-flap*.52,tail)
		_:
			if gait!=Gait.SPIN:
				_bone(Vector2(.31,.67),Vector2(.25,.95),.285,stride,tail)
				_bone(Vector2(.671,.612),Vector2(.737,.92),.315,stride,front)
			_bone(Vector2(.32,.51),Vector2(.114,.32),.337,flap*.64,tail)
			if id in ["ex26","ex19","ex10","ex18","crag","ex50"]:
				_bone(Vector2(.651,.545),Vector2(.903,.64),.31,.163*drive+stride,tail)
	# 整体绕质心旋转并做透视投影，关节只在翼缘、尾端和腿端参与。
	var center := body_size*.5
	var yaw := .049*sin(step-.38)+drive*.129
	var basis := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,.033*cos(step))
	var radius := maxf(body_size.x,body_size.y)*4.1
	var l := SIZE
	var h := Vector2.ZERO
	for i in sprite.size():
		var d := sprite[i]-center
		var vertex := basis*Vector3(d.x,d.y,0)
		sprite[i] = body+Vector2(vertex.x,vertex.y).rotated(tilt)*radius/(radius+vertex.z)
		l = l.min(sprite[i])
		h = h.max(sprite[i])
	# 平移整个骨架，禁止将越界的肢端挤扁在画框上。
	var bars := Vector2(0,cut*35.)
	var offset := (bars-l).max(Vector2.ZERO)+(SIZE-h-bars).min(Vector2.ZERO)
	for i in sprite.size(): sprite[i] += offset
	face_pos = attach(sight())
	source = attach(Vector2(.79,clampf(eye.y+.06,.33,.62)))


func attach(q: Vector2) -> Vector2:
	var at := q.clamp(Vector2.ZERO,Vector2.ONE)*N
	var col := mini(N-1,floori(at.x))
	var row := mini(N-1,floori(at.y))
	var i := col+row*(N+1)
	return sprite[i].lerp(sprite[i+1],at.x-col).lerp(sprite[i+N+1].lerp(sprite[i+N+2],at.x-col),at.y-row)


func actor() -> void:
	if (contact() and release>.1 and not support) or act=="move" and sky:
		var strength := release*.2 if act!="move" else .068
		for i in [2,1]:
			var shift := Vector2(-34.*i,5.*i)
			if act=="hurt": shift.x=-shift.x
			if body.x-body_size.x*.53+shift.x<1 or body.x+body_size.x*.53+shift.x>959: continue
			var copy := sprite.duplicate()
			var inside := true
			for j in copy.size():
				copy[j] += shift
				if copy[j].x<0 or copy[j].x>960 or copy[j].y>540:
					inside = false
					break
			if inside: image(atlas,copy,coords,grid,Color(hot,strength/i))
	var flash := shock if act=="hurt" else 0.
	image(atlas,sprite,coords,grid,Color(1.+flash*.6,1.-flash*.36,1.-flash*.48))
	if skill and charge>.32:
		var flare := pulse(hit-.21,hit-.129,hit-.073,p)
		glint(face_pos,18.*flare,Color(bright,flare*.94),-.18)


## 特写框按图集实际裁切尺寸求等比放大倍率。偏边眼位优先向框内平移。
func sight() -> Vector2:
	# 三个近景原锚点落在眉梢，瞳孔略低。仅匹配这批锚点，图册重校后自动沿用新值。
	var q := eye
	if id=="ex32" and stage==0 and is_equal_approx(q.y,.58): q.y+=.08
	if id=="ex16" and stage==0 and is_equal_approx(q.y,.54): q.y+=.06
	if id=="ex29" and stage==1 and is_equal_approx(q.y,.29): q.y+=.04
	return q


func closeup() -> void:
	var open := pulse(.069,.132,.202,p) if ult else 0.
	if open<.001: return
	var half := 8.+open*110.
	var angle := 46. if code%2 else -46.
	var corners := PackedVector2Array([Vector2(0,270-half+angle),Vector2(960,270-half-angle),
		Vector2(960,270+half-angle),Vector2(0,270+half+angle)])
	var visible := .48-.12*open+.12*(1.-growth)
	var ext := region.size*maxf(960./(region.size.x*visible),(2.*half+94.)/region.size.y)
	var edge := Vector2(480,half+absf(angle))/ext
	var aim := sight()
	var focus := aim.clamp(edge,Vector2.ONE-edge)
	var uv := PackedVector2Array()
	for corner in corners: uv.append(uv_of(focus+(corner-MID)/ext))
	rect(0,0,960,540,Color(INK,.75*open))
	face(corners,dark)
	for i in 17:
		var x := fposmod(i*177.+p*1300.,1120.)-90.
		var a := Vector2(x,270.+angle*(1.-x/480.)+half*(sin(28.*i)*.88))
		spike(a,a+Vector2(192,-angle*.4),3+i%5,Color(hot,.47))
	image(atlas,corners,uv,PackedInt32Array(STRIP))
	var pos := MID+(aim-focus)*ext
	if pos.distance_to(MID)<half*.92: glint(pos,46.*open,Color(bright,.57*open),-.32)
	for i in [0,2]:
		line(corners[i],corners[i+1],11.,INK)
		line(corners[i],corners[i+1],5.,hot)
		line(corners[i],corners[i+1],1.6,PEARL)
