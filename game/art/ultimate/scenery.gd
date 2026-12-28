extends RefCounted
## 分镜的远景和近景分别在动作前后绘制。线条、云层和山脊随镜头分层移动。
const Ink := preload("ink.gd")
const Book := preload("folio.gd")
const Crest := preload("crest.gd")
const S := Book.Scene
const P := Ink.PAPER


static func _ribbon(c: Control, f: Book, t: float, layer: int, rocks: bool) -> void:
	var prev := Vector2(-63,691)
	var col := f.mid.lerp(f.dark,.3*layer+.17)
	var drift := t*(35+32*layer)
	var edge := PackedVector2Array()
	for i in range(-1,67):
		var x := i*24-drift
		var y := 403+98*layer+48*sin(i*.28+layer*5+(.0 if rocks else t*4))+sin(i*.71)*23
		y += 37*sin(i*6.52)*cos(i*11) if rocks else 12*cos(i*.13+t*5)
		var next := Vector2(x,y)
		Ink.quad(c,prev,next,Vector2(x,829),Vector2(prev.x,829),col)
		if rocks:
			Ink.tri(c,prev,next,next+Vector2(40,144),Color(f.light,.15 if i%2 else .04))
		edge.append(next)
		prev=next
	c.draw_polyline(edge,Color(f.light,.51),4)


static func _heavens(c: Control, f: Book, origin: Vector2, t: float) -> void:
	for i in 51:
		var v := Vector2(fposmod(i*893.45+t*71,1280),fposmod(i*313.78-t*62,720))
		Ink.gleam(c,v,3+(i%8)*(.95+.7*sin(17*t+i)),f.light,t*.3,1.32)
		if i%6==0:
			var start := v-Vector2(61,41)
			c.draw_polyline(PackedVector2Array([start,v,v+Vector2(50,-31),v+Vector2(71,34)]),Color(f.hot,.43),2)
	for j in 4:
		var r := 288+38*j
		Ink.orbit(c,origin,Vector2(r,r*.82),Color(f.hot,.62),3-j*.43,j+t,5.4,-.7)
		var bead := origin+(Vector2(r,r*.82)*Vector2.from_angle(j+t+.32)).rotated(-.7)
		Ink.gleam(c,bead,18+j*4,f.light,t,1.3)


static func background(c: Control, f: Book, at: Vector2, t: float) -> void:
	var crest := at+Vector2(9-36*t,-51)
	var a := f.hot
	var b := f.light
	var d := f.dark
	var m := f.mid
	var beat := t*f.beat*TAU
	var r := 269+26*sin(PI*t)
	Ink.grad(c,d,m)
	match f.scene:
		S.放射,S.闪电:
			c.draw_circle(crest,r,a)
			c.draw_circle(crest,r-21,m)
			Ink.rays(c,crest,53,236,1230,83,Color(a,.85),.052*t)
			Ink.rays(c,crest,37,212,1310,43,d,.084*t)
			Ink.rays(c,crest,29,296,1220,27,b,.052*t)
			for i in 2:
				Ink.tones(c,Vector2(855*i,9+i*62),26,8,15,Color(d,.62),-.19)
			if f.scene==S.闪电:
				for k in 8:
					var v := Vector2.from_angle(k*.785+.43)
					var arg := v.orthogonal()*sin(k+floori(t*18))*72
					var arc := PackedVector2Array([at+v*188,at+v*351,at+v*332+arg,at+v*1100])
					c.draw_polyline(arc,d,41)
					c.draw_polyline(arc,a,24)
					c.draw_polyline(arc,b,8)
		S.潮月,S.墨岭,S.断层:
			if f.scene==S.墨岭: Ink.grad(c,P,b)
			c.draw_circle(crest,r,m if f.scene==S.墨岭 else b)
			for j in 3:
				Ink.orbit(c,crest,Vector2.ONE*(r+13*j),a,3,j+t,5.72)
			for j in 3: _ribbon(c,f,t,j,f.scene!=S.潮月)
			for j in 18:
				var point := Vector2(fposmod(631*j-351*t,1624)-188,fposmod(133*j,397))
				Ink.spike(c,point,point+Vector2(143+j%5*44,0),5+7*(j%4),Color(d if f.scene==S.墨岭 else a,.28))
		S.琉璃,S.纹章:
			c.draw_circle(crest,r+74,d)
			for j in 32:
				var angle := j*TAU/32+t*.105
				var l := Vector2.from_angle(angle)
				var v := Vector2.from_angle(angle+PI/32)
				var h := Vector2.from_angle(angle+PI/16)
				var tip := crest+v*(r+51+(31 if j%2 else 0))
				Ink.quad(c,crest,crest+l*r*.69,tip,crest+h*r*.69,m if j%2 else a)
				c.draw_line(crest+l*r*.69,tip,b,3)
				c.draw_line(crest+h*r*.69,tip,b,3)
				if f.scene==S.琉璃:
					Ink.spike(c,tip,crest+v*1366,37,Color(a,.31))
			for j in [0,20,29,51,74,86]:
				Ink.orbit(c,crest,Vector2.ONE*(r+j),b if j%2 else a,3)
			if f.scene==S.纹章:
				for k in 3:
					Ink.tones(c,Vector2(625+281*k,-6),19,51,15,Color(a,.21))
		S.极光,S.星云:
			for j in 23:
				var x := -300+j*84
				var top := Vector2(x+181*sin(t*1.7+j*.157),-27)
				var low := Vector2(x-197,426+160*sin(j*.32+t*3))
				Ink.quad(c,top,top+Vector2(158,0),low+Vector2(45,0),low,Color(a,.042+.052*absf(cos(t*5+j))))
			Ink.glow(c,crest,r*1.47,Color(a,.58))
			_heavens(c,f,crest,t)
			if f.scene==S.极光:
				for j in 32:
					var x := fposmod(193*j+49*t,1490)-73
					var high := Vector2(x+86,319+135*sin(4*j+.48*beat))
					var pale := Color(b,.37)
					Ink.tri(c,Vector2(x-101,731),high,Vector2(x,734),Color(m,.75))
					Ink.tri(c,Vector2(x,734),high,Vector2(x+62,733),Color(a,.71))
					c.draw_line(high,Vector2(x,734),pale,3)
		S.林荫:
			c.draw_circle(crest,r,b)
			for j in 17:
				var x := fposmod(j*113-76*t,1598)-122
				var top := Vector2(x+68*cos(j),-15)
				var low := Vector2(x-181,731)
				Ink.quad(c,top,top+Vector2(41,0),low+Vector2(83,0),low,Color(d,.37))
				Ink.spike(c,top,low+Vector2(-258,74),104,Color(a,.19))
				for k in 4:
					var p := top+Vector2(51*sin(j*k),k*29+37*sin(j+.1*beat))
					c.draw_circle(p,64+21*cos(k*j),m if k==3 else d)
			_ribbon(c,f,t,2,false)
		S.机芯,S.漩涡:
			Ink.glow(c,crest,r*1.6,Color(m,.83))
			for k in 6:
				var rad := 136+83*k
				var step := (-1 if k%2 else 1)*t
				Ink.orbit(c,crest,Vector2.ONE*rad,Color(b,.79),4,step,5.8)
				Ink.orbit(c,crest,Vector2.ONE*(rad+17),Color(a,.74),11,step+k,3.5)
				if f.scene==S.机芯:
					for j in 32:
						var v := Vector2.from_angle(j*TAU/32+step)
						c.draw_line(crest+v*rad,crest+v*(rad+23),a,21 if (k+j)%3 else 7)
				else:
					for j in 3:
						var start := k+t*3+j*TAU/3
						Ink.orbit(c,crest,Vector2.ONE*(rad+44),Color(a,.4),24,start,1.3)
		S.帷幕:
			for j in 22:
				var x := j*67.0-101+7*sin(.41*beat+j)
				Ink.quad(c,Vector2(x,-6),Vector2(x+57,-6),Vector2(x+166,732),Vector2(x+88,732),Color(m,.73))
				c.draw_line(Vector2(x,-6),Vector2(x+88,732),Color(a,.4),4)
			for k in 4:
				var x := (174+332*k)+92*sin(beat*.26+k)
				Ink.spike(c,Vector2(x,745),Vector2(1202-342*k,-31),483,Color(b,.14))
			Ink.orbit(c,crest,Vector2.ONE*(r+39),b,7)
			c.draw_circle(crest,r+25,d)
	# 式纹在演员背后起势，与场上的同一图形相呼应。
	for j in 3:
		var angle := .29+TAU*j/3+t*(.32+.1*(f.n%4))+f.n*.7
		var pos := at+Vector2.from_angle(angle)*Vector2(306,277)
		Crest.draw(c,f,pos,57+j*9,angle+.9,t,.78)
	Ink.glow(c,at,r,Color(a,.58))


static func front(c: Control, f: Book, at: Vector2, t: float) -> void:
	# 近景沿下缘滑入，保留脸和题字的安全区。
	var wind := t*(.55+f.beat*.127)
	for i in 22:
		var age := fposmod(i*.413+wind,1)
		var p := at+Vector2((.49-age)*1372,247+89*sin(i*7.1+age*4))
		if i%6==0:
			Crest.draw(c,f,p,26+i,age*5,t,.92)
		elif f.scene in [S.极光,S.星云,S.潮月,S.琉璃,S.帷幕]:
			Ink.gleam(c,p,6+i,Color(f.light,.83),t,1.38)
		else:
			Ink.spike(c,p,p+Vector2(106+54*sin(i),-39),4+i%4*4,Color(f.hot,.87))
