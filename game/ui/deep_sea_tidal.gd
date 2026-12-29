extends RefCounted
## 只绘制专属技的物种特征。属性主弹道、受击与真实的回血和防御仍由战场处理。
const Fx := preload("res://battle/fx.gd")
const Bloom := preload("bloom_ultimate.gd")
const Amber := preload("amber_ultimate.gd")


static func paint(c,family: String,e: Dictionary,t: float,source: Vector2,target: Vector2) -> void:
	if t<=0 or t>=1 or (t>=Fx.HIT and e.damage==0): return
	if Amber.available(family):
		Amber.signature(c,family,e,t,source,target)
		return
	if Bloom.available(family):
		Bloom.signature(c,family.trim_suffix("_2"),e,t,source,target)
		return
	if family.begins_with("sky"):
		if t < (.70 if e.get("ko",false) else .79) and source.distance_squared_to(target) > 1.:
			SkyCast.new(c,e,t,source,target).draw(family)
		return
	var u := smoothstep(.09,Fx.HIT,t)
	var age := clampf((t-Fx.HIT)/(1.-Fx.HIT),0.,1.)
	var alpha := smoothstep(0.,.17,t)*(1.-smoothstep(.04,.64,age))
	var pale := Color(Fx.PALETTES[e.element][3],alpha)
	var hue := Color(Fx.PALETTES[e.element][2],alpha)
	var forward := (target-source).normalized()
	var side := forward.orthogonal()
	var spot := source.lerp(target,u)
	match family:
		"bay01","bay07":
			var n: int = e.get("hits",3 if family=="bay01" else 2)
			for i in n:
				var curve := (i-(n-1)*.5)*sin(u*PI)
				var at := spot+side*curve*102
				c.draw_line(at-forward*81,at,hue,10.)
				if family=="bay01":
					c.draw_circle(at,15,hue)
					c.star(at,12,pale)
				else:
					c.draw_colored_polygon(PackedVector2Array([at+forward*20,at+side*14-forward*53,at-side*14-forward*53]),pale)
		"bay02","bay09":
			for i in 3:
				var x := spot-forward*(13+i*19)+side*sin(t*21+i)*28.
				c.draw_arc(x,36+13*i,t*14+i*2,t*14+i*2+2.,19,pale,5.)
		"bay03":
			for i in 9:
				var v := float(i)/8.
				var stem := source.lerp(spot,v)+side*25.*sin(v*9.+t*4.)
				c.diamond(stem,7+i,hue)
				c.star(stem+side*14*signf(cos(i*PI)),8,pale)
		"bay04":
			for i in range(1,5):
				var pt := spot-forward*i*24.
				for d in [-1,1]: c.draw_line(pt,pt-forward*24.+side*16.*d,pale,5.)
		"bay05","bay10":
			for i in 10:
				var v := Vector2.from_angle(i*TAU/10+t*12)
				var radius := 38.+age*95
				c.draw_line(spot+v*radius,spot+v*(radius+28.),hue,9.)
				c.draw_line(spot+v*radius,spot+v*(radius+36.),pale,3.)
		"bay06":
			for d in [-1,1]:
				c.draw_line(spot,spot-forward*130.+side*d*59.,pale,6.)
				c.draw_line(spot-forward*28.,spot-forward*142.+side*d*28.,hue,8.)
		"bay08":
			for i in 3:
				var radius := 22.+i*20.+age*90
				c.draw_circle(spot-forward*i*18.,radius,pale,false,4.)

# 每帧只依赖快照与进度。双向共用朝目标的局部坐标，抛物线峰顶始终朝上。
class SkyCast:
	var c
	var e: Dictionary
	var t: float
	var src: Vector2
	var dst: Vector2
	var f: Vector2
	var up: Vector2
	var start: Vector2
	var at: Vector2
	var flight: float
	var arc: float
	var age: float
	var opacity: float
	var rim: Color
	var base: Color
	var hue: Color
	var pale: Color
	var white: Color

	func _init(canvas, event: Dictionary, progress: float, source: Vector2, target: Vector2) -> void:
		c = canvas
		e = event
		t = progress
		src = source
		dst = target
		f = (dst-src).normalized()
		up = f.orthogonal() * (-1. if f.x < 0. else 1.)
		start = src + f * minf(124., src.distance_to(dst)*.24)
		flight = clampf((t-.08)/(Fx.HIT-.08),0.,1.)
		arc = 4.*flight*(1.-flight)
		at = start.lerp(dst, flight)
		age = smoothstep(Fx.HIT, .70 if e.get("ko",false) else .79, t)
		opacity = smoothstep(0.,.12,t) * (1.-smoothstep(.14,1.,age))
		var colors: Array = Fx.PALETTES[e.element]
		rim = Color(colors[0],opacity)
		base = Color(colors[1],opacity)
		hue = Color(colors[2],opacity)
		pale = Color(colors[3],opacity)
		white = Color(colors[4],opacity)

	func draw(id: String) -> void:
		match id:
			"sky01": _wicks()
			"sky02": _melon()
			"sky03": _water_whips()
			"sky04": _ink()
			"sky05": _orchids()
			"sky06": _pounce()
			"sky07": _drill()
			"sky08": _seals()
			"sky09": _stomp()
			"sky10": _pincers()
			"sky11": _rotors()
			"sky12": _swing()
			"sky13": _tusks()
			"sky14": _mirrors()
			"sky15": _sun_fan()
			"sky16": _constellation()
			"sky17": _roots()
			"sky18": _ambush()
			"sky19": _sails()
			"sky20": _cotton()

	func _rad(a: float) -> Vector2:
		return f*cos(a) + up*sin(a)

	func _glow(p: Vector2, r: float, light: Color) -> void:
		c.draw_circle(p,r*1.7,Color(light,light.a*.13))
		c.draw_circle(p,r+2.,Color(rim,light.a*.85))
		c.draw_circle(p,r,light)
		c.star(p,r*1.15,white)

	func _stripe(points: PackedVector2Array, w: float, body: Color, shine: Color) -> void:
		c.draw_polyline(points,Color(rim,body.a*.75),w+3.)
		c.draw_polyline(points,body,w)
		c.draw_polyline(points,shine,maxf(1.5,w*.34))

	func _curve(p: Vector2, rx: float, ry: float, a: float, b: float, width: float, color: Color) -> void:
		var path := PackedVector2Array()
		for i in 25:
			var angle := lerpf(a,b,i/24.)
			path.append(p+f*rx*cos(angle)+up*ry*sin(angle))
		_stripe(path,width,color,Color(white,color.a*.85))

	# 折出亮脊和背光面，长度由首尾两点控制。
	func _blade(root: Vector2, tip: Vector2, w: float, fill: Color, light: Color) -> void:
		var axis := tip-root
		if axis.length_squared()<1. or w<.5: return
		var offset := axis.normalized().orthogonal() * (w if f.x>=0 else -w)
		var a := root + axis*.33 + offset
		var b := root + axis*.46 - offset*.81
		var path := PackedVector2Array([root,a,tip,b])
		c.draw_colored_polygon(path,fill)
		c.draw_colored_polygon(PackedVector2Array([root,a,tip]),light)
		path.append(root)
		c.draw_polyline(path,Color(rim,fill.a*.94),3.)
		c.draw_line(root.lerp(tip,.12),root.lerp(tip,.84),Color(white,fill.a),2.)

	func _spark_ring(p: Vector2, n: int, reach: float, angle: float, color: Color) -> void:
		for i in n:
			var dir := _rad(angle + i*TAU/n)
			var r := reach * (.72 if i%2 else 1.)
			_blade(p + dir*r*.46, p + dir*r, 4.+r*.038, color, pale)

	# 只有真实回复时才让能量回流。命中前、满血、闪避均不显示。
	func _return_flow(n: int, color: Color) -> void:
		if age<=0. or e.get("heal",0)<=0: return
		for i in n:
			var v := clampf((age-.065*i)*1.6,0.,1.)
			var p := dst.lerp(src,v) + up*sin(PI*v)*(44.-37.*i)
			_blade(p+f*40,p-f*10,7.,color,white)
			_glow(p,6.,color)


	# 火 · 三束飞行轨迹分开，随后在同一个命中点收束，火芯依次上窜。
	func _wicks() -> void:
		var count := clampi(e.get("hits",3),1,5)
		for i in count:
			var spread := (i-(count-1)*.5)*76.
			var path := PackedVector2Array()
			for j in 12:
				var v := flight*(.63+j*.37/11.)
				var lift := sin(PI*v)*(25.+spread)+sin(v*13.+i*2.)*8.*sin(PI*v)
				path.append(start.lerp(dst,v)+up*lift)
			if flight>.01: _stripe(path,9.,base if i%2 else hue,pale)
			var pulse := sin(PI*clampf((age-.1*i)*2.1,0.,1.))
			var fork := spread*smoothstep(0.,.31,age)
			var p := path[-1] + up*(pulse*52.+age*27.) + f*fork
			_blade(p-f*61.-up*12.,p+f*18.,19.+pulse*6.,base,hue)
			_blade(p-f*33.,p+f*11.+up*8.,9.,pale,white)
			_glow(p,8.+pulse*5.,pale)
			if age>0.:
				_blade(dst+f*(fork*.36)-up*31.,p+up*(21.+39.*pulse)+f*7.,19.,base,hue)
				_blade(dst+f*(fork*.43)-up*27.,p+up*8.,9.,pale,white)

	# 火 · 瓜荚落地压扁，再弹向目标。第一跳只扬尘，命中才裂果。
	func _melon() -> void:
		var n := clampi(e.get("hits",2),1,4)
		var hop := flight*n
		var phase := hop-floorf(hop)
		var lift := 4.*phase*(1.-phase)
		var p := at + up*(lift*110.-arc*42.)
		if n>1 and flight>.35 and flight<.88:
			var mark := start.lerp(dst,.5)-up*42.
			_curve(mark,18.+(flight-.35)*104.,9.,0.,TAU,4.,hue)
		if age<.19:
			var r := 31.+(1.-lift)*5.
			c.draw_circle(p,r+3.,rim)
			c.draw_circle(p,r,base)
			_curve(p,r*.55,r*.84,-PI*.5,PI*.5,5.,hue)
			_curve(p,r*.55,r*.84,PI*.5,PI*1.5,5.,hue)
			for angle: float in [1.02,2.31]:
				var stem := _rad(angle+sin(t*19.)*.44)
				_blade(p+up*r*.74,p+stem*59.,10.,Color("28864d",opacity),Color("b8ea60",opacity))
			c.star(p+up*8.-f*9.,8.,white)
		else:
			_spark_ring(dst,9,49.+age*109.,.4,hue)
			for i in 6:
				var dir := _rad(i*TAU/6.+.2)
				var chip := dst+dir*(31.+age*72.)-up*age*age*33.
				_blade(chip-dir*19.,chip+dir*22.,13.,base,pale)
				c.diamond(chip,5.,rim)

	# 水 · 双须在水珠后反向甩动，鞭尖翻成回浪。
	func _water_whips() -> void:
		for sign_: float in [-1.,1.]:
			var path := PackedVector2Array()
			for i in 25:
				var u := i/24.
				var bend := 59.*sin(PI*u)*sin(6.*u-t*12.) + 29.*sin(PI*u*.8)
				var point := start.lerp(at,u)+up*(sign_*bend*(1.-age)+arc*33.)
				path.append(point)
			_stripe(path,12.-4.*age,base if sign_>0. else hue,pale)
			var tip := path[-1]
			_curve(tip,29.+age*52.,21.+age*38.,-.61*sign_,3.2*sign_,7.,hue)
			for j in [5,11,16,21,24]: _glow(path[j],3.+j*.18,pale)
		_return_flow(3,Color("64fbd1",opacity))

	# 水 · 朱、靛、青三色笔触有意错开，甩出的墨点勾出扇面。
	func _ink() -> void:
		var colors := [Color("eb5973",opacity),Color("4451b3",opacity),hue]
		for j in 3:
			var line := PackedVector2Array()
			var paint: Color = colors[j]
			var dir := _rad((j-1)*.95 + .52*age)
			var tip := at+up*((j-1)*58.+32.)*arc+dir*(age*105.)
			for i in 14:
				var u := i/13.
				var p := tip - f*(1.-u)*minf(190.,60.+flight*210.)
				p += up*sin(u*4.8+j+t*8.)*(1.-u)*46.
				line.append(p)
			_stripe(line,13.,paint,paint.lerp(pale,.49))
			_blade(tip-f*40.,tip+dir*37.,21.,paint,paint.lerp(white,.34))
			for i in 4:
				var dot := tip+_rad((j-1)*.95+.43*i-.58)*(32.+(i%3)*10.+age*21.)
				c.draw_circle(dot,2.+i*1.3,paint)

	# 木 · 真假兰花一分为三，两侧花影折回，正中花蕊舒展。
	func _orchids() -> void:
		var pink := Color("ff8dbc",opacity)
		for k: int in [-1,1,0]:
			var bud := at + up*(arc*40.+k*(arc*74.+age*68.))-f*(absf(k)*arc*50.)
			var r := (32.+age*60.+21.*arc) * (.71 if k else 1.)
			for i in 5:
				var dir := _rad(i*TAU/5.+t*3.4+k)
				_blade(bud-dir*3.,bud+dir*r,r*.31,base if k else pink,hue if k else white)
			_glow(bud,6. if k else 11.,pale)
			if k==0:
				for j: float in [-1.,1.]:
					_blade(bud-f*8.,bud-f*64.+up*j*19.,13.,base,hue)

	# 木 · 蕨芽沿跃起的弧线翻开，最后一段收成三道斜爪。
	func _pounce() -> void:
		var p := at+up*arc*107.
		var axis := (f+up*(1.-flight*2.)*.96).normalized()
		var normal := axis.orthogonal()
		for i in 3:
			var tip := p+normal*((i-1)*23.)+axis*(age*86.-13.*absf(i-1))
			var root := tip-axis*(85.+i*10.+age*64.) + up*18.
			_blade(root,tip,11.,base,white)
			c.star(tip,8.,white)
		for i in 6:
			var v := maxf(0.,flight-i*.058)
			var q := start.lerp(dst,v)+up*(v*(1.-v)*428.)
			_blade(q,q-f*25.+up*(27. if i%2 else -26.),9.,base,hue)


	# 雷 · 电弧绕着锥尖旋进，环节越靠前越小，穿刺时向外崩开。
	func _drill() -> void:
		var tip := at+f*(24.+age*83.)
		_blade(tip-f*132.,tip,37.,base,hue)
		for i in 5:
			var r := 10.+i*7.+age*41.
			var spin := t*23.+i*.97
			var p := tip-f*(21.+23.*i)
			_curve(p,r*.37,r,spin,spin+PI*1.65,6.,hue)
			c.star(p+up*r*sin(spin),6.,white)
		for k: float in [-1.,1.]:
			var bolt := PackedVector2Array()
			for i in 9:
				var d := k*(24.+i*4.+13.*sin(i*11.+t*63.))
				bolt.append(tip-f*i*22.+up*d)
			_stripe(bolt,5.,base,pale)

	# 雷 · 羽纹像两枚鸮眼，雷电在复写出的两个印记之间跳转。
	func _seals() -> void:
		var n := clampi(e.get("hits",2),1,4)
		var prev := start
		for i in n:
			var turn := (i-(n-1)*.5)
			var p := at+(up*cos(t*6.)+f*sin(t*6.))*turn*(58.+94.*arc+age*44.)
			var r := 27.+age*32.+7.*sin(t*28.+i*PI)
			var bolt := PackedVector2Array()
			for j in 13:
				var x := j/12.
				bolt.append(prev.lerp(p,x)+up*15.*sin(j*7.9+t*34.)*sin(PI*x))
			if prev.distance_squared_to(p)>1.: _stripe(bolt,5.,base,pale)
			_curve(p,r,r,0.,TAU,7.,base)
			_curve(p,r*.74,r*.74,t*12.+i,t*12.+i+5.,4.,hue)
			for j in 4:
				c.diamond(p+_rad(t*4.+j*PI/2.)*r,6.,pale)
			_blade(p-up*r*.53,p+up*r*.53,r*.31,hue,white)
			prev = p

	# 土 · 一列层岩跟随引力先拱后落，震圈贴地扩散。
	func _stomp() -> void:
		var ground := at + Vector2.DOWN*minf(65.,maxf(10.,443.-at.y))
		var rise := 54.*sin(PI*flight)+74.*(1.-age)
		_curve(ground,53.+110.*age,13.+18.*age,0.,TAU,6.,hue)
		for i in 5:
			var p := ground-f*float(i)*41.
			var h := maxf(9.,rise*(1.-.15*i)+sin(i*1.7+t*29.)*15.)
			var a := p-f*24.
			var b := p+f*17.
			var top := p+up*h+f*(7.+i%3*4.)
			var peak := top+up*(11.+i%2*10.)-f*5.
			var path := PackedVector2Array([a,b,top+f*16.,peak,top-f*23.])
			c.draw_colored_polygon(path,base)
			c.draw_colored_polygon(PackedVector2Array([a,top-f*23.,peak]),rim)
			c.draw_colored_polygon(PackedVector2Array([top+f*16.,peak,top-f*23.]),pale)
			c.draw_polyline(path,rim,3.)
			var mid := p.lerp(top,.5)
			c.draw_polyline(PackedVector2Array([top+f*4.,mid-f*7.,mid+f*9.,p]),hue,4.)
			_blade(peak+up*5.,peak+up*22.-f*19.,7.,hue,pale)
		if age>0.:
			for i in 7:
				var dir := _rad(.23+i*.44)
				var pos := ground+dir*(54.+age*88.)
				_blade(pos,pos+dir*19.,8.,hue,pale)

	# 土 · 两只晶颚先张开，合拢时齿峰交错，砂晶在锁芯里闪亮。
	func _pincers() -> void:
		var gap := 18.+arc*62.+age*21.
		for k: float in [-1.,1.]:
			var edge := up*k
			var pivot := at-f*65.+edge*gap
			var corner := at+edge*(gap+24.)
			var claw := at+f*56.+edge*(gap-20.)
			_stripe(PackedVector2Array([pivot,corner,claw,claw-f*13.-edge*18.]),16.,base,hue)
			for j in 4:
				var root := corner+f*(j*19.-34.+k*5.)-edge*8.
				_blade(root,root-edge*(32.-absf(j-1.5)*8.)+f*3.,10.,hue,pale)
			_glow(pivot,9.,pale)
		for i in 8:
			var angle := i*TAU/8.+t*14.
			c.diamond(at+_rad(angle)*(gap+37.),4.+i%3,pale)
		if flight>.85: _glow(at,15.,white)

	# 风 · 两个翅果风轮走交叉曲线，桨叶与弧形尾迹反向转动。
	func _rotors() -> void:
		var n := clampi(e.get("hits",2),1,4)
		for i in n:
			var k := 1. if i%2==0 else -1.
			var p := at+up*(k*sin(flight*PI*1.45)*70.*(1.-smoothstep(.81,1.,flight)))+f*k*(17.+age*53.)
			var spin := t*25.*k
			var r := 46.+age*39.
			for j in 3:
				var angle := spin+j*TAU/3.
				var root := p+_rad(angle)*9.
				var tip := p+_rad(angle+.42)*r
				_blade(root,tip,10.,base if i else hue,pale)
				_curve(p,r,r,angle+.35,angle+1.93,4.,hue)
			_glow(p,10.,pale)

	# 风 · 钩藤绕高处的支点荡过低点，再扬向目标。
	func _swing() -> void:
		var anchor := start.lerp(dst,.49)+up*122.
		var swing := .5-.5*cos(flight*PI)
		var p := start.lerp(dst,swing)-up*(arc*72.)
		var dir := (p-anchor).normalized()
		var root := anchor.lerp(p,age*.86)
		_curve(root,17.,17.,-.3,4.9,7.,base)
		var vine := PackedVector2Array()
		for i in 14:
			var v := i/13.
			var node := root.lerp(p,v)+f*(12.*sin(PI*v)*cos(t*10.))
			vine.append(node)
			if i%3==1:
				_blade(node,node-dir*19.+dir.orthogonal()*(22. if i%2 else -22.),7.,hue,pale)
		_stripe(vine,7.,base,pale)
		_curve(p,28.,28.,-2.8,1.05,12.,hue)
		_blade(p+_rad(1.05)*28.,p-f*13.,9.,base,white)
		for i in 3:
			var end := p-f*(i*17.)+up*(i-1)*21.
			_blade(end-f*68.+up*15.,end,5.,base,hue)


	# 冰 · 两根獠牙向中心挑起，触地后冰棱拔出，只有汲取成功才有回流。
	func _tusks() -> void:
		for k: float in [-1.,1.]:
			var path := PackedVector2Array()
			for j in 13:
				var v := j/12.
				var tip := at-f*(1.-v)*118.+up*(k*(9.+44.*(1.-v*v))-39.*sin(v*PI)+age*46.)
				path.append(tip)
			_stripe(path,12.,hue,white)
			_blade(path[9],path[12]+up*12.+f*22.,10.,base,white)
		for i in 5:
			var point := at-f*(145.-i*36.)-up*57.
			var h := (42.+(i%3)*26.)*(1.+age*.52)
			_blade(point,point+up*h+f*21.,14.,base,hue)
		_return_flow(3,pale)

	# 冰 · 两面椭圆冰镜，长耳幻影入镜、短暂消失、从另一侧跃出。
	func _mirrors() -> void:
		for i in 2:
			var gate := start.lerp(dst,.27 if i==0 else .73) + up*(27. if i else -21.)
			var size := .39+.61*sin(PI*clampf(flight-(.18 if i else -.18),0.,1.))
			var r := (69.+age*33.)*size
			_curve(gate,r*.44,r,0.,TAU,8.,base)
			_curve(gate,r*.33,r*.87,t*14.,t*14.+4.9,4.,pale)
			for j in 6:
				var a := j*TAU/6.+t*5.
				c.diamond(gate+f*(cos(a)*r*.44)+up*(sin(a)*r),6.,white)
		var v := flight/.32 if flight<.32 else (flight-.68)/.32
		if v>=0.:
			var p := at+up*(52.*sin(v*PI))
			for k: float in [-1.,1.]:
				_blade(p,p+up*(43.+k*8.)-f*(19.+k*13.),8.,hue,white)
			_glow(p,16.,pale)
		else:
			for j in 5:
				c.star(at+_rad(j*TAU/5.+t*8.)*29.,8.,white)
		if age>0.: _spark_ring(dst,6,34.+age*91.,.67,hue)

	# 光 · 金翎张成尾屏，日斑逐枚点亮，翎剑齐射。
	func _sun_fan() -> void:
		var open := .18+arc*1.09+smoothstep(0.,.46,age)*1.24
		var sun := at+up*(54.*arc)-f*(17.+arc*30.)
		_curve(sun,36.,36.,0.,PI,5.,hue)
		for i in range(-3,4):
			var angle := i*.41*open
			var d := _rad(angle)
			var root := sun+d*(13.+age*44.)
			var tip := root+d*(85.-absf(i)*6.+age*33.)
			_blade(root,tip,13.,base,pale)
			var eye := root.lerp(tip,.56)
			c.draw_circle(eye,6.,rim)
			c.diamond(eye,4.5,Color("72ece0",opacity))
		_glow(sun,16.+age*7.,hue)

	# 光 · 两道盘角从星链两端向内生长，宝石逐颗亮起。
	func _constellation() -> void:
		var cyan := Color("4fd6e6",opacity)
		var prev := start
		for i in 7:
			var v := i/6.
			var node := start.lerp(at,v) + up*48.*sin(PI*v)*cos(i*2.6+t*5.)
			if i>0 and prev.distance_to(node)>1.:
				_stripe(PackedVector2Array([prev,node]),4.,hue,pale)
			var r := 6.+6.*maxf(0.,cos(i*1.3-t*21.))
			c.diamond(node,r+3.,rim)
			c.diamond(node,r,cyan if i%2 else pale)
			c.star(node,r*.57,white)
			prev = node
		for k: float in [-1.,1.]:
			var thread := PackedVector2Array()
			for j in 22:
				var v := j/21.
				var dir := _rad(k*(v*TAU+t*3.))
				var node := at+up*k*(27.+age*24.)+dir*(46.-v*38.)
				thread.append(node)
			_stripe(thread,7.,base,hue)
			for j in [1,6,11,16,21]: c.diamond(thread[j],6.,cyan)
		_glow(at,12.,white)

	# 暗 · 带刺根须缠住两侧。横向假眼张开，根须汲取时向施术者收拢。
	func _roots() -> void:
		var acid := Color("cefa7d",opacity)
		var n := clampi(e.get("hits",2),1,4)
		for i in n:
			var v := (i-(n-1.)*.5)*2.
			var path := PackedVector2Array()
			for j in 23:
				var u := j/22.
				var height := 40.+21.*sin(u*10.-t*22.)
				var p := start.lerp(at,u)+up*v*(sin(PI*u)*height+19.*u)
				path.append(p)
				if j%3==2:
					_blade(p,p-f*12.+up*v*17.,5.,base,pale)
			_stripe(path,11.,base,hue)
			_curve(path[-1],32.,23.,v*.24,v*3.8,7.,hue)
		var open := 13.+9.*sin(t*18.)
		_blade(at-f*42.,at+f*42.,open+7.,rim,hue)
		c.draw_circle(at,open*.71,acid)
		c.draw_line(at-up*open*.54,at+up*open*.54,rim,5.)
		_return_flow(n,acid)

	# 暗 · 影沿地面潜行，再由目标背后向上反卷成尾刃。
	func _ambush() -> void:
		var pop := smoothstep(.68,1.,flight)
		var p := at-up*(minf(71.,maxf(12.,443.-at.y))*arc)+f*(arc*54.)
		var pink := Color("ff689b",opacity)
		var body := PackedVector2Array()
		for j in 17:
			var u := j/16.
			var a := (u-.5)*PI*pop
			body.append(p-f*138.*(1.-u)+f*57.*cos(a)*pop+up*(9.*sin(u*9.+t*16.)+sin(a)*(95.+age*20.)*pop))
		_stripe(body,21.,rim,hue)
		_blade(body[13],body[16]+_rad(pop*2.26)*40.,13.,hue,pink)
		for i in 2:
			var eye := p - f*(29.+i*26.) + up*6.
			_blade(eye-f*9.,eye+f*7.+up*(9. if i else -9.),4.,white,pink)
		if pop>.15:
			_curve(p,82.+age*41.,78.,-1.3,-1.3+2.9*pop,8.,pink)

	# 无 · 鼓喉蓄压，两侧展开风帆；低血量触发防御时保留较大囊体。
	func _sails() -> void:
		var red := Color("ed4947",opacity)
		var size := (1. if e.get("shield",false) else .82)
		var r := (18.+smoothstep(.01,.32,t)*23.)*size*(1.-.66*age)
		var center := at+up*arc*25.
		for k: float in [-1.,1.]:
			var joint := center-up*k*9.-f*19.
			var tip := center+up*k*(49.+arc*41.+age*32.)-f*67.
			var root := center-f*(111.+arc*25.)+up*k*34.
			var fold := joint.lerp(root,.66) + up*k*11.
			var path := PackedVector2Array([joint,tip,root,fold])
			c.draw_colored_polygon(path,rim)
			c.draw_colored_polygon(PackedVector2Array([fold,tip,root]),base)
			_stripe(PackedVector2Array([root,tip,center]),5.,rim,pale)
			_blade(center,tip,11.,red,hue)
		c.draw_circle(center,r+4.,rim)
		c.draw_circle(center,r,red)
		c.draw_circle(center+up*r*.17,r*.72,Color("f96b43",opacity))
		_curve(center,r*.78,r*.79,1.,2.6,6.,pale)
		c.star(center+up*r*.61-f*6.,6.,white)
		for i in 3:
			var p := center+f*(r+12.+i*16.+age*78.)
			var wave := r*.8+i*14.+age*62.
			_curve(p,wave*.49,wave,-1.22,1.22,6.-i,hue)

	# 无 · 两缕棉絮从上下绕来抱合，环抱的内侧出现一颗暖心。
	func _cotton() -> void:
		var rose := Color("f88587",opacity)
		var p := at+up*arc*29.
		for k: float in [-1.,1.]:
			for j in 9:
				var v := j/8.
				var a := k*(PI-v*(2.+flight*1.11))
				var root := p+_rad(a)*(41.+arc*31.+age*32.)-f*(1.-v)*43.
				var r := 11.+7.*v+3.*sin(j*4.+t*15.)
				c.draw_circle(root,r+2.,base)
				c.draw_circle(root,r,pale)
				c.draw_circle(root+up*r*.25,r*.74,white)
				if j%4==2: c.star(root+up*k*19.,7.,hue)
		c.draw_circle(p-f*8.+up*7.,11.,rose)
		c.draw_circle(p+f*8.+up*7.,11.,rose)
		c.draw_colored_polygon(PackedVector2Array([p-f*18.+up*4.,p+f*18.+up*4.,p-up*18.]),rose)
		c.star(p+up*10.-f*7.,5.,white)
		_return_flow(2,pale)
