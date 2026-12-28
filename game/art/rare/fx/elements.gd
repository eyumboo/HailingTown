extends "shore.gd"
## 招式的蓄力、轨迹、分段受力和残留。普通动作与招式共用同一只模型。
func seedling(at: Vector2,angle: float,r: float,col: Color) -> void:
	leaf(at,angle,r,r*.31,col)
	line(at,at+v(angle,r*.84),r*.055,Color(bright,col.a*.69))


func flower(at: Vector2,angle: float,r: float,col: Color,n := 5) -> void:
	for i in n:
		var a := angle+i*TAU/n
		leaf(at,a,r,r*.35,col)
		spike(at,at+v(a,r*.69),r*.22,Color(bright,col.a*.72))
	disc(at,r*.18,Color(PEARL,col.a),1.,6)


func jewel(at: Vector2,angle: float,r: float,col: Color) -> void:
	var axis := v(angle,r)
	var n := axis.orthogonal()*.46
	quad(at+axis,at+n,at-axis,at-n,col)
	face(PackedVector2Array([at+axis,at+n,at-axis*.33]),Color(PEARL,col.a*.75))
	face(PackedVector2Array([at-axis,at-n,at+axis*.53]),Color(dark,col.a*.36))


func swirl(at: Vector2,r: float,phase: float,w: float,col: Color,flat := 1.,tilt_angle := 0.) -> void:
	var prev := (v(phase)*Vector2(1,flat)).rotated(tilt_angle)
	for j in range(1,25):
		var t := j/24.
		var seg := (v(phase+t*3.87)*Vector2(1,flat)).rotated(tilt_angle)
		var b := r*(.78+.22*t)
		var thickness := sin(PI*t)*w
		quad(at+prev*(b-thickness),at+prev*b,at+seg*b,at+seg*(b-thickness),col)
		prev=seg


func strike(at: Vector2,angle: float,r: float,a: float) -> void:
	var dir := v(angle,r)
	var n := dir.orthogonal()
	var b := at-dir
	for i in range(1,15):
		var q := i/14.
		var e := at+dir*(q*2.-1.)-n*sin(q*PI)*.23
		var width := 2.+r*.068*sin(q*PI)
		line(b,e,width*1.72,Color(hot,a*.5))
		line(b,e,width,Color(second,a))
		line(b,e,width*.47,Color(bright,a))
		b=e


func motes() -> void:
	# 形态的光点沿关节末端生发，镜头稳定后才向施放中心聚集。
	if not skill: return
	var focus := body if support else source
	for j in 19:
		var u := fposmod(p*3.1+j*.63,1.)
		var src := attach(Vector2(.5,.5)+v(j*2.4,.41))
		var end := src.lerp(focus,u)+Vector2(-33.,-85.)*sin(PI*u)
		var alpha := charge*sin(PI*u)
		if j%3: spike(end,end+Vector2(-11,18),5.,Color(hot,alpha))
		else: glint(end,14.,Color(second,alpha),tick)
	if charge>.025:
		glow(focus,108.+44.*charge,Color(hot,charge*.66))
		if not support:
			ring(focus,57.*(1.19-charge),3.,Color(bright,charge*.72),1.,tick,4.35,22)
			glint(focus,24.*charge,Color(bright,charge),-tick)


func arc_point(t: float,j: int) -> Vector2:
	var start := source if act!="hurt" else Vector2(951.,168.)
	var at := start.lerp(point,t)
	var h := sin(t*PI)
	if act=="hurt": return at-Vector2(0,43.*h)
	match path:
		Path.ORB: at.y-=119.*h
		Path.SCYTHE: at.y-=h*(98.-(j%2)*166.)
		Path.JET: at.y+=h*sin(t*TAU+j)*57.
		Path.SEED: at.y-=h*(162.-j*31.)
		Path.WIRE: at.y+=79.*h
		Path.WHEEL: at+=v(t*TAU*1.63,72.*h)
		Path.DIVE: at.y-=h*99.
		Path.POUND, Path.DROP: at=point+Vector2(96.*(j-1),-302.)*(1.-t)
		Path.RUSH: at.y-=19.*h
	if hits>1: at.y+=(j-(hits-1)*.5)*15.*sin(t*PI*.67)
	return at


func projectile(j: int) -> void:
	var t := (p-beat(j))/.175+1.
	if t<0 or t>1.41: return
	var end := minf(1.,t)
	var tail := clampf(t-.42,0.,1.)
	var alpha := smoothstep(0.,.18,t)*(1.-smoothstep(1.,1.37,t))
	var head := arc_point(end,j)
	var angle := (head-arc_point(end-.02,j)).angle()
	var r := 17. if not skill else (27. if ult else 22.)
	if hits>2: r*=.71
	if element=="雷" and skill:
		bolt(arc_point(tail,j),head,8.,Color(hot,alpha),floorf(p*51.)+j)
	else:
		var prev := arc_point(tail,j)
		for k in range(1,13):
			var d := k/12.
			var at := arc_point(lerpf(tail,end,d),j)
			line(prev,at,r*d*1.66,Color(hot,alpha*.23))
			line(prev,at,r*d*.74,Color(hot,alpha*.9))
			line(prev,at,r*d*.24,Color(bright,alpha))
			prev=at
	if path==Path.WIRE and skill:
		for k in 9:
			var at := arc_point(end*k/9.,j)
			ring(at,r*.42,3.,Color(second,alpha),.56,0.,TAU,10,angle+PI*.5*(k%2))
	glow(head,2.*r,Color(hot,alpha))
	if not skill:
		glint(head,r*1.3,Color(PEARL,alpha),angle)
		return
	var col := Color(second,alpha)
	match element:
		"木","风": seedling(head-v(angle,r),angle,r*2.4,col)
		"火":
			for i in 5:
				spike(head,head-v(angle+.19*(i-2),r*(1.4+sin(i+tick)*.43)),r*.87,Color(hot,alpha*.77))
			disc(head,r*.52,Color(bright,alpha),1.,8)
		"水":
			disc(head,r,Color(hot,alpha*.42))
			ring(head,r,4.,col)
			glint(head-Vector2(5,8),12.,Color(bright,alpha))
		"暗":
			disc(head,r,Color(dark,alpha),1.,12)
			swirl(head,r*1.56,angle+tick*4.,8.,col)
		"土","冰": jewel(head,angle,r*1.33,col)
		"光","雷": glint(head,r*1.77,Color(bright,alpha),angle)
		_: ring(head,r,7.,col,1.,tick*3.,TAU* .86,12)


func impact(j: int) -> void:
	var t := (p-beat(j))/(.219 if ult else .309)
	if t<0 or t>1: return
	var a := 1.-smoothstep(.04,1.,t)
	var r := (128. if ult else (96. if skill else 68.))*(.77 if hits>2 else 1.)
	var at := point+(v(j*2.4,23.) if hits>1 else Vector2.ZERO)
	var h := 1.-(1.-t)*(1.-t)
	var angle := (j*1.36+code*.47)
	if support:
		var y := foot+Vector2(0,8)
		ring(y,r*(1.1+1.4*h),10.*a,Color(hot,.84*a),.21)
		for k in 12:
			var x := y+Vector2(cos(k*TAU/12.+tick)*182.,-h*(154.+87.*sin(k*2.73)))
			if k%2:
				glint(x,18.*a,Color(second,a))
				continue
			match id:
				"ex23","ex27":
					ring(x,14.,3.,Color(bright,a),1.16,-PI*.5,TAU,6)
					disc(x,10.,Color(hot,.36*a),1.16,6,-PI*.5)
				"ex50":
					spike(x-Vector2(3,-1),x+Vector2(6,-16),10.,Color(hot,a))
					spike(x+Vector2(3,-1),x-Vector2(6,-16),10.,Color(bright,a))
				_:
					line(x-Vector2(8,0),x+Vector2(8,0),5.,Color(bright,a))
					line(x-Vector2(0,8),x+Vector2(0,8),5.,Color(bright,a))
		return
	glow(at,r*1.53,Color(hot,a*.86))
	ring(at,r*(.41+.79*h),r*.113*a,Color(hot,.71*a),1.,angle,TAU,23)
	if path in [Path.SCYTHE,Path.DIVE] and skill:
		strike(at,-.73+j*1.24,1.32*r,1.-t)
	elif element=="雷" and skill:
		bolt(at+Vector2(17,-164.),at,9.,Color(second,a),floorf(p*44.))
	else:
		glint(at,r*(1.15-h),Color(bright,a),angle)
	for i in (18 if skill else 10):
		var u := i*2.399+angle
		var start := (.24+.64*h+.12*cos(i*2.2))*r
		var d := v(u)
		var pos := at+d*start+Vector2.DOWN*53.*t*t
		var col := Color(bright if i%2 else second,a)
		if i%3==0: jewel(pos,u,r*.13*a,col)
		else: spike(pos,pos+d*(22.+(i%4)*11.)*a,r*.057,col)


func exchange() -> void:
	if act in ["idle","move"]: return
	motes()
	for j in hits:
		if not support: projectile(j)
		impact(j)
	if shock>.1 and not support:
		var a := shock*.85
		var where := point
		for i in 6:
			spike(where,where+v(i*PI/3.+.27,62.*shock),14.,Color(PEARL,a))
	# 反冲仅作用于持有者。纯支援不会生成攻击靶与受击碎片。
	if act=="hurt":
		ring(point,94.*release,6.,Color(bright,release*.66),.52,-1.81,3.8,20,-.22)


## 基础档的施法物件。使用当前阶段的尺寸定位，不依赖外部图集区域。
func standard() -> void:
	if not skill or energy<.01: return
	var a := energy
	var focus := body if support else (source if cut<.08 else body)
	var r := (61.+94.*cut)*(1.+.27*release)
	var col := Color(hot,.82*a)
	var edge := Color(second,.82*a)
	var spin := tick+code*.34
	match id:
		"lamp","ex03","ex05":
			# 窑炉的火口与锻牙热屑
			for k in 3:
				ring(focus,r*(.88+k*.17),5.,edge,.46,spin+k*2.,4.6,15,.95)
			for i in 11:
				var at := focus+v(2.4*i,r*.8)
				spike(at,at-Vector2(13,sin(spin+i)*21.+48.),8.,col)
		"oat","ex02","ex13","ex14","ex15":
			for j in 7:
				var dir := j*TAU/7.+spin*.25
				var start := focus+v(dir,r)
				seedling(start,dir-.88,r*.46,edge)
				if id in ["ex14","ex02"]: disc(start,r*.137,col,1.28,8)
				elif id=="ex15": flower(start,dir,r*.19,col)
				elif id=="ex13": line(start,focus+v(dir+2.,r),5.,col)
		"ex07","ex09","ex29","ex30","ex41":
			for j in 3:
				swirl(focus,r*(1.2+.24*j),spin*2.+j*2.,r*.16,col if j%2 else edge,.62,-.41)
			if id=="ex41": flower(focus+Vector2(0,-r),spin,r*.49,edge,8)
		"ex16","ex17","ex20":
			for j in 3:
				var h := focus+v(spin+j*TAU/3.,r*1.18)
				bolt(h,focus+v(spin+(j+1)*TAU/3.,r*1.18),4.,edge,float(j)+spin*6.)
				leaf(h,spin+j*TAU/3.,r*.44,r*.19,col)
		"ex21","ex22","ex24","ex25":
			for j in 6:
				var dir := spin*.32+j*PI/3.
				jewel(focus+v(dir,r),dir,r*.37,edge)
				if id=="ex24": line(focus+v(dir,r),focus+v(dir+2.*PI/3.,r),3.,col)
			ring(focus,r,4.,col,1.,spin*.32,TAU,6)
			if id in ["ex22","ex25"]: flower(focus,spin,r*.55,col,6)
		"ex28","ex36","ex39","ex49":
			for i in 8:
				var ang := spin+i*PI*.25
				var pos := focus+v(ang,r)
				jewel(pos,ang+PI*.5,r*.36,Color(Color.from_hsv(fposmod(.08*i+.37,1.),.52,1.),a))
				if id=="ex49" or id=="ex39": line(pos,focus+v(ang+1.57,r),2.,edge)
		"ex32","ex33","ex34":
			for j in 9:
				var dir := j*TAU/9.+spin
				jewel(focus+v(dir,r*.98),dir,r*(.34+.13*sin(j)),edge)
			ring(focus,r*.83,7.,col,1.,spin,TAU,9)
		"ex43","ex46","ex47":
			for j in 4:
				ring(focus,r,4.,col,.38,spin,.94*TAU,18,j*PI*.25)
				disc(focus+v(spin+j*PI*.5,r),r*.1,edge,1.,8)
