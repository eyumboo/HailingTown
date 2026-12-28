extends RefCounted
## 只由展厅专属招式调用。用展厅编号绑定动作，技能改名不影响动画。
## launch 的进度从蓄力到命中，finish 从命中到收招，暂停时两者都不再前进。

const HEAVY := [2,3,5,8,10,11,13,18,19,23,24,25,28,32,33,35,36,39,42,44,45,46,50]
const RUSH := [5,7,10,11,17,25,26,28,29,30,32,33,34,39,41,45,49]
const CHAINS := [9,13,20,43,44]
const VOLLEYS := {2:5,4:2,12:3,14:4,15:6,16:3,21:1,24:6,31:4,35:3,38:5,50:7}
const WAVES := {3:4,6:3,8:2,22:2,27:3,40:5,46:4}
const ORBITS := [1,22,23,37,39,47,48]
const BLADES := {5:1,7:2,10:2,11:5,17:3,25:1,26:3,28:5,29:2,30:4,32:1,33:6,34:3,41:2,45:3,49:1}


static func _line(c: CanvasItem, points: PackedVector2Array, pal: Array, width: float, alpha := 1.0) -> void:
	if alpha < 0.03 or width < 0.5: return
	c.draw_polyline(points, Color(pal[0], alpha*0.85), width+4)
	c.draw_polyline(points, Color(pal[2], alpha), width)
	c.draw_polyline(points, Color(pal[4], alpha), maxf(1.0,width*0.38))


static func _gem(c: CanvasItem, center: Vector2, radius: float, pal: Array, alpha := 1.0) -> void:
	if radius < 1 or alpha < 0.03: return
	for depth in 3:
		var r := radius * (1.0-depth*0.34)
		var at := center.round()
		var diamond := PackedVector2Array([at+Vector2.UP*r,at+Vector2.RIGHT*r*0.77,
			at+Vector2.DOWN*r,at+Vector2.LEFT*r*0.77])
		c.draw_colored_polygon(diamond,Color(pal[depth*2],alpha))


static func _circle(c: CanvasItem, center: Vector2, span: Vector2, pal: Array, alpha: float, tilt := 0.0) -> void:
	if span.x < 1 or span.y < 1: return
	var path := PackedVector2Array()
	for j in 33:
		path.append((center + (Vector2.from_angle(TAU*j/32.0)*span).rotated(tilt)).round())
	_line(c,path,pal,5.0,alpha)


static func launch(c: CanvasItem, num: int, u: float, origin: Vector2, end: Vector2, pal: Array, hits: int) -> bool:
	# 预热时沿用属性火花。近战的位移、残像与刀弧由战场根据 RUSH 绘制。
	if u < 0.18: return false
	var fly := clampf((u-0.18)/0.82,0.0,1.0)
	var at := origin.lerp(end,fly)
	var arch := sin(PI*fly)
	if num in CHAINS:
		# 锚、支柱根、磁舌、灯链、钟链各用不同的垂度。
		var reach := 1.0-(1.0-fly)**2
		var links := PackedVector2Array([origin])
		var sag: float = [48,-35,15,64,-58][CHAINS.find(num)]
		for i in range(1,18):
			var f := i/17.0
			var link := origin.lerp(end,f*reach) + Vector2.DOWN*(sin(PI*f)*sag*reach)
			links.append(link.round())
		_line(c,links,pal,7)
		for j in range(1,17,2):
			_circle(c,links[j],Vector2(12,7)*reach,pal,1.0,0.25*sin(j*0.8))
		_gem(c,links[17],18*reach,pal)
	elif num in VOLLEYS:
		var count: int = hits if num==16 else VOLLEYS[num]
		for i in count:
			var spread := (i - (count-1)*0.5)/maxf(1.0,(count-1)*0.5)
			var lift := spread*(56+num%4*13) - (22 if num in [2,12,14,38,50] else 0)
			var tip := at+Vector2(0,arch*lift)
			var prior := PackedVector2Array()
			for j in 8:
				var phase := maxf(0,fly-j*0.03)
				prior.append((origin.lerp(end,phase)+Vector2.DOWN*sin(PI*phase)*lift).round())
			_line(c,prior,pal,6 if count>2 else 12)
			_gem(c,tip,11+22.0/count,pal)
	elif num in WAVES:
		var pulses: int = WAVES[num]
		for i in pulses:
			var phase := fly-i*0.55/pulses
			if phase <= 0: continue
			var wave := origin.lerp(end,phase)
			var radius := (28+50*phase)*(1.0-i*0.075)
			_circle(c,wave,Vector2(radius*0.34,radius),pal,1.0-i*0.10,-0.15)
			_gem(c,wave+Vector2.UP*radius,9,pal)
		_gem(c,at,18,pal)
	elif num in [36,42]:
		var focus := origin.lerp(end,0.4)
		var colors := [Color("ff698b"),Color("ffe66e"),Color("62caff")]
		var beams := 5 if num==42 else hits
		for i in beams:
			var offset := (i-(beams-1)*0.5)*(36 if num==42 else 62)
			var tint: Color = colors[i] if num==36 else pal[1+i%3]
			var apex := focus+Vector2.DOWN*offset
			var ray := PackedVector2Array([origin,origin.lerp(apex,minf(1,fly*2.5))])
			if fly > 0.4: ray.append(apex.lerp(end,(fly-0.4)/0.6))
			if beams==1: tint = pal[2]
			c.draw_polyline(ray,Color(pal[0],0.8),12)
			c.draw_polyline(ray,tint,8)
			c.draw_polyline(ray,Color.WHITE,3)
			_gem(c,ray[-1],10,pal)
	else:
		return false
	return true


static func finish(c: CanvasItem, num: int, t: float, source: Vector2, target: Vector2, pal: Array) -> void:
	var fade := 1.0-smoothstep(0.42,1.0,t)
	var travel := 1.0-(1.0-t)**3
	if num in BLADES:
		var count: int = BLADES[num]
		for i in count:
			var direction := Vector2.from_angle(PI*i/count + (-0.7 if num%2 else 0.9))
			var reach := direction*Vector2(152,110)
			var a := target-reach*(1.0-1.9*t)
			var b := target+reach*minf(1.0,0.3+travel)
			_line(c,PackedVector2Array([a,b]),pal,14.0*fade,fade)
	elif num in CHAINS or num==24:
		for i in 3:
			var tilt := i*PI/3.0 + t*0.36
			var span := Vector2(142-45*travel,46-19*travel)
			_circle(c,target,span,pal,fade,tilt)
			_gem(c,target+Vector2.from_angle(tilt)*span.x,14,pal,fade)
	elif num in ORBITS or num in [6,12,27,38]:
		var defense := num in [1,6,12,22,23,27,37,38,48]
		var center := source if defense else target
		var radius := (63+travel*62) if not defense else (138-travel*28)
		var tilt := -t*1.3 if num==48 else t*0.75
		_circle(c,center,Vector2.ONE*radius,pal,fade*0.85)
		var total := 12 if num==48 else 4+num%6
		for i in total:
			var ray := Vector2.from_angle(tilt+TAU*i/total)
			_gem(c,center+ray*radius,15,pal,fade)
		if num==48:
			_line(c,PackedVector2Array([center+Vector2.UP*63,center,center+Vector2.from_angle(-t*TAU)*71]),pal,6,fade)
	elif num in WAVES or num in [18,19,35,36,50]:
		var count := 4 if num==46 else 2
		for i in count:
			var u := travel-i*0.13
			if u>0:
				_circle(c,target+Vector2(0,88-i*18),Vector2(186,31)*u,pal,fade)
