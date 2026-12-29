extends RefCounted
## 翠色双向主风道与南侧金羽支路。边索压着实际通行边缘，流光留出人物脚下空间。
const TEAL := Color("8dfaf8")
const GOLD := Color("ffcc60")
const IVORY := Color("fff8d2")
const SHADE := Color("37243d")
const VERMILION := Color("c53f25")
const BLUE := Color("0c6679")


static func stream(c: CanvasItem, r: Rect2, south: bool, t: float) -> void:
	var axis := Vector2.DOWN if south else Vector2.RIGHT
	var across := axis.orthogonal()
	var length := r.size.dot(axis)
	var half := absf(r.size.dot(across))*.5
	var mid := r.get_center()
	var hue := GOLD if south else TEAL
	var shade := Color("c2491a") if south else Color("176790")
	# 中央透出云海，边缘加深，迎着霞光也能分辨出可走宽度。
	c.draw_rect(r,Color(shade,.14))
	for side: int in [-1,1]:
		var norm := across*side
		var start := mid-axis*length*.5+norm*(half-1)
		for band in [[8,.14],[4,.24],[1,.74]]:
			var edge := start-norm*float(band[0])
			c.draw_line(edge,edge+axis*length,Color(shade,band[1]),2*band[0]+2)
		c.draw_line(start,start+axis*length,hue,2.)
		for end: Vector2 in [start,start+axis*length]:
			gem(c,end,5,hue)
		var trail := PackedVector2Array()
		for i in 27:
			var u := i/26.0
			var wave := (10.0+6.0*sin(9.1*u-2.7*t*side))*sin(PI*u)
			trail.append((start+axis*length*u-norm*(wave+3.0)).round())
		c.draw_polyline(trail,Color(hue,.45),3.)
		c.draw_polyline(trail,Color(IVORY,.74),1.)
		for i in 12:
			var u := fposmod(t*(.51+.09*(i%3))+i*.618,1.)
			var at := mid+axis*(u-.5)*side*(length-16)
			at += norm*(7+(i%4)*(half-19.0)/4+2.6*sin(u*TAU))
			var alpha := sin(u*PI)
			if i%4==0:
				feather(c,at,axis*side,Color(GOLD if side>0 else IVORY,alpha))
			else:
				c.draw_line(at.round(),(at+axis*(4+i%5)).round(),Color(hue,alpha),2)


static func feather(c: CanvasItem, q: Vector2, dir: Vector2, col: Color) -> void:
	var p := q.round()
	var side := dir.orthogonal()
	var arrow := PackedVector2Array([p-dir*3-side*4,p+dir*4,p-dir*3+side*4])
	c.draw_polyline(arrow,Color(SHADE,col.a*.7),4)
	c.draw_line(p-dir*7,p+dir*5,Color(SHADE,col.a*.66),4)
	c.draw_polyline(arrow,col,2)
	c.draw_line(p-dir*7,p+dir*4,Color(IVORY,col.a),2)


static func gem(c: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	var points := PackedVector2Array([at+Vector2.UP*r*1.32,at+Vector2.RIGHT*r,
		at+Vector2.DOWN*r*1.32,at+Vector2.LEFT*r])
	c.draw_colored_polygon(points,color)
	points.append(points[0])
	c.draw_polyline(points,SHADE,1.5)
	c.draw_line(at-Vector2(0,r*.6),at+Vector2(0,r*.3),IVORY,2)


static func post(c: CanvasItem, foot: Vector2, hue: Color) -> void:
	c.draw_rect(Rect2(foot-Vector2(3,29),Vector2(6,30)),SHADE)
	c.draw_rect(Rect2(foot-Vector2(1,29),Vector2(2,29)),VERMILION)
	for h in [1,6,23,27]:
		c.draw_rect(Rect2(foot-Vector2(5,h),Vector2(10,3)),SHADE)
		c.draw_rect(Rect2(foot-Vector2(4,h),Vector2(8,1)),GOLD)
	gem(c,foot-Vector2(0,32),6,hue)


static func rotor(c, at: Vector2, t: float, lit: bool) -> void:
	var metal := TEAL if lit else GOLD
	var edge := BLUE if lit else VERMILION
	c._shadow(at,23)
	c.draw_rect(Rect2(at-Vector2(6,56),Vector2(12,55)),SHADE)
	c.draw_rect(Rect2(at-Vector2(4,56),Vector2(8,54)),VERMILION)
	c.draw_rect(Rect2(at-Vector2(3,56),Vector2(2,54)),GOLD)
	for h: int in [3,8,16]:
		var w := 15-h/3
		c.draw_rect(Rect2(at-Vector2(w,h+2),Vector2(w*2,5)),SHADE)
		c.draw_rect(Rect2(at-Vector2(w-1,h+1),Vector2(w*2-2,2)),GOLD)
	var hub := at-Vector2(0,54)
	if lit: c.draw_circle(hub,33+2*sin(t*3),Color(TEAL,.46),false,2)
	c.draw_circle(hub,25,SHADE,false,4)
	c.draw_circle(hub,25,GOLD,false,1)
	# 绸面、金线和朱漆叶根同轴转动。未校准的风车只作小幅摆动。
	for i in 6:
		var d := Vector2.from_angle(i*PI/3+(.4+1.98*t if lit else .65+.075*sin(t)))
		var n := d.orthogonal()
		var tip := hub+d*31
		var sail := PackedVector2Array([hub+d*6,tip-n*2,tip-d*2+n*8,tip-d*7+n*14,
			hub+d*11+n*6,hub+d*6])
		c.draw_colored_polygon(sail,IVORY)
		c.draw_polyline(sail,SHADE,2)
		c.draw_line(hub+d*7,tip-n,metal,2)
		c.draw_line(hub+d*9+n*4,tip-d*5+n*11,edge,2)
		c.draw_line(hub+d*9+n*2,tip-d*5+n*5,GOLD,1)
		c.draw_circle(tip,2,GOLD)
	c.draw_circle(hub,10,SHADE)
	c.draw_circle(hub,9,edge)
	c.draw_circle(hub,9,GOLD,false,2)
	gem(c,hub,6,metal)
