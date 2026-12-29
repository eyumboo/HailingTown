extends RefCounted
## 门后的倒影 · 19 s。水面、人物与门在下一段《邮票上的小镇》保持同一镜位。
const Art := preload("res://art/life/sprites.gd")
const Letter := preload("res://art/story/letters.gd")
const Lantern := preload("res://art/medusa/lantern.gd")
const DIR := "res://art/story/mother/"
const VIEW := Rect2(0,0,1280,720)
const MID := Vector2(640,360)
const NIGHT := Color("071632")
const LIT := Color("e6fffd")
const MINT := Color("68fff6")
const GOLD := Color("ffd371")
const GLOW := Color("fff5c4")
const PORTRAITS := [
	Rect2(163,6,202,497),Rect2(632,5,247,502),Rect2(1097,43,341,460),
	Rect2(145,517,231,501),Rect2(630,515,258,505),Rect2(1105,537,360,483)
]
const FEET := [Vector2(274,493),Vector2(760,497),Vector2(1235,494),
	Vector2(275,1007),Vector2(759,1008),Vector2(1230,1006)]
const LIGHTS := [1.40,4.60,5.02,5.43,5.87]
const CHART := [Vector2(-78,-28), Vector2(-17,3), Vector2(63,-85), Vector2(82,-1),
	Vector2(33,63), Vector2(-32,42), Vector2(-57,111)]
var fx := Letter.new()
var c: CanvasItem
var t := 0.0
var girl := false
var temple: Texture2D
var travelers: Texture2D
var fixtures: Texture2D
var depth: Texture2D
var maple: Texture2D


func begin(canvas, seconds: float, hero: String) -> void:
	if travelers == null:
		travelers = Art._sheet(DIR+"travelers.png")
		temple = Art._sheet("res://art/bay/temple.png")
		fixtures = Art._sheet("res://art/bay/fixtures.png")
		depth = Art._sheet(DIR+"depth.png")
		fx._load()
	c = canvas
	t = clampf(seconds,0.,19.)
	girl = hero=="c2"
	fx._c = c
	fx._female = girl
	fx._t = t
	fx._reset()


func end(warm := false) -> void:
	fx._reset()
	c.draw_texture_rect(fx._shade,Rect2(-206,-106,1692,932),false,
		Color("4c173352") if warm else Color("03092c73"))
	fx._c = null
	c = null


func draw(canvas, seconds: float, hero: String) -> void:
	begin(canvas,seconds,hero)
	if not maple: maple=Art._sheet(DIR+"autumn.png")
	if t<4.2: _reveal()
	elif t<7.4: _choir()
	elif t<14.2: _surface()
	else: _north()
	end()


# 脚底固定。头和肩以下分别取图，视线在躯干先停住之后才抬起。
func person(pose: int, at: Vector2, k: float, tilt := 0., turn := 0., tint := Color.WHITE) -> void:
	var i := pose+(3 if girl else 0)
	var part: Rect2 = PORTRAITS[i]
	var point: Vector2 = FEET[i]
	var cut: float = [165.,177.,224.,691.,697.,725.][i]
	var pivot := Vector2(point.x,cut)
	var size := Vector2(k,k)
	var lower := Rect2(Vector2(part.position.x,cut-3),Vector2(part.size.x,part.end.y-cut+3))
	var upper := Rect2(part.position,Vector2(part.size.x,cut-part.position.y+1))
	c.draw_set_transform(at,tilt,size)
	c.draw_texture_rect_region(travelers,Rect2(lower.position-point,lower.size),lower,tint)
	c.draw_set_transform(at+((pivot-point)*k).rotated(tilt),tilt+turn,size)
	c.draw_texture_rect_region(travelers,Rect2(upper.position-pivot,upper.size),upper,tint)
	fx._reset()


func beam(source: Vector2, to: Vector2, width: float, ink: Color) -> void:
	var v := (to-source).normalized().orthogonal()*width
	var colors := PackedColorArray([Color(ink,ink.a),Color(ink,0),Color(ink,0),Color(ink,ink.a)])
	c.draw_polygon(PackedVector2Array([source+v*.09,to+v,to-v,source-v*.09]),colors)
	c.draw_line(source,to,Color(ink,ink.a*.58),1.6,true)


func bubbles(amount: int, opacity:=1.) -> void:
	for i in amount:
		var f := fposmod(i*.7153+t*(.08+.019*(i%6)),1)
		var a := sin(PI*f)*opacity
		var p := Vector2(fposmod(253.73*i,1331)-27+sin(i*13.7+f*6)*31,762-f*814)
		var r := 1.5+fposmod(i*2.922,8)
		fx._glow(p,r*2.1,Color(MINT,.15*a))
		c.draw_arc(p,r,.48,5.6,16,Color(MINT,.4*a),1.3,true)
		c.draw_arc(p,r,3.29,4.63,9,Color(LIT,.85*a),1.6,true)
		if i%3==1: c.draw_circle(p-Vector2(r*.19,r*.38),1.45,Color(LIT,.92*a))


func _waterline(y: float, gain: float) -> void:
	for i in 120:
		var a := 1.42*i
		var line := fposmod(51.27*i,720.-y)
		var p := Vector2(fposmod(97.71*i+t*(11.+4*sin(a)),1352.)-39.,y+line+2*sin(a+t*3))
		var width := 5+line*.07+14.0*absf(sin(a*2.37+t*2.2))
		var power := gain*(.114+.102*cos(a+t*3.7))
		c.draw_line(p,p+Vector2(width,0),Color(LIT,power),1.5)
		if i%12==1: fx._star(p,2+3*absf(sin(t*4+a)),power*3)


func _reveal() -> void:
	var up := smoothstep(.18,3.95,t)
	var r := 1.05+.21*up
	c.draw_texture_rect(temple,Rect2(MID*(1.-r)-Vector2(15*up,0),VIEW.size*r),false)
	c.draw_rect(VIEW,Color("02092c56"))
	fx._glow(Vector2(641,55),522,Color("54fbff4d"))
	bubbles(39,.71)
	var eyes := Vector2(729-39*up,310-43*up+11*sin(2.35*t))
	fx._glow(eyes+Vector2(0,236),455,Color("051331de"),.15)
	_matriarch(eyes,.551+.073*up,Vector2(668,34),false)
	var gaze := smoothstep(1.43,2.51,t)
	person(0,Vector2(161-32*up,747),1.024,.021-.046*gaze,-.024*gaze,Color("d0ddf6"))
	fx._glow(Vector2(223,276),198,Color(GOLD,.2*gaze))
	bubbles(11,.61)
	fx._motes(.34)


func _matriarch(eyes: Vector2, k: float, north: Vector2, low: bool) -> void:
	var relax := smoothstep(.34,1.73,t)
	var targets: Array[Vector2] = []
	# 五盏灯。腕根、腕端、卷灯与灯芯的锚点连在一起，转腕带动灯尖。
	for i in 4:
		var side := -1. if i%2==0 else 1.
		var front := i>=2
		var motion := sin(t*2.6+i*3.7)
		var rotate := smoothstep(LIGHTS[i]-.12,LIGHTS[i]+.74,t)
		var fold := (1.22 if front else .51)*(1.-relax)
		var angle := (fold-.24*relax-rotate*(1.52 if front else 1.09)+.067*motion)*side
		var origin := eyes+Vector2(side*(84 if front else 192),29+8*motion)*k
		var size := k*(.68 if front else .89)
		var wrist := origin+Vector2(side*355,270).rotated(angle)*size
		var around := -side*(.31+rotate*1.64)+.074*motion
		var lamp := size*(.61 if i==0 else .93)
		var bulb := wrist+Vector2(-39*side,72).rotated(around)*lamp
		var color := Color.WHITE if front else Color("a8d0e6")
		Lantern._piece(c,Lantern.ARM,Vector2(1280,160),origin,angle,size,color,side>0)
		Lantern._piece(c,Lantern.CURL,Vector2(974,310),wrist,around,lamp,color,side>0)
		targets.append(bulb)
	var pendant := eyes+Vector2(0,79)*k
	var swing := .13*sin(2.32*t)+.51*smoothstep(5.86,6.73,t)
	Lantern._piece(c,Lantern.CORE,Vector2(444,495),pendant,swing,.99*k,Color.WHITE)
	targets.append(pendant+Vector2(0,188*k).rotated(swing))
	Lantern._piece(c,Lantern.CAP,Vector2(444,377),eyes,.017*sin(t*2.7)-.063*relax,k,Color.WHITE)
	for i in targets.size():
		var loc := targets[i]
		var ignite := smoothstep(LIGHTS[i]-.04,LIGHTS[i]+.47,t)
		var power := .63+.23*sin(t*4.3+i)
		var size := (145 if i==4 else 86)*k
		fx._glow(loc,size*(1.+ignite),Color(GOLD,.29+power*ignite*.69))
		if ignite>.0:
			var dest := north
			if not low:
				dest = Vector2(620+39*i,-89)
			beam(loc,loc.lerp(dest,ignite),45+17*ignite,Color(GLOW,ignite*.76))
			fx._star(loc,size*(.23+.24*power),ignite)
			for j in 7:
				var u := fposmod(.72*t+j*.14285+.039*i,1.)
				fx._star(loc.lerp(dest,u),3.+sin(u*PI)*4.7,sin(u*PI)*ignite)
		if low:
			var reflect := Vector2(loc.x,692-loc.y*.26)
			if i==4: reflect.y=maxf(reflect.y,loc.y+205)
			var strength := ignite*(1.-smoothstep(6.24,7.22,t))
			fx._glow(reflect,size*.93,Color(GOLD,strength*.67),2.38)
			# 倒置灯穗逐级展开，碎成水面的金线。
			if i==4:
				c.draw_set_transform(reflect,.06*sin(t*2.7),Vector2(.34,-.31))
				c.draw_texture_rect_region(Lantern.SHEET,Rect2(-124,-188,250,398),Rect2(320,489,250,398),Color(1.,.85,.67,strength*.68))
				fx._reset()
			for j in 20:
				var y := float(j)*9
				var span := (20.+24*sin(y*.46+t*7+i))*(1.-j/24.)
				var p := reflect+Vector2(11*sin(y*.29+t*3),y-32)
				c.draw_line(p-Vector2(span,0),p+Vector2(span,0),Color(GLOW,strength*(.38-.016*j)),3)
	fx._glow(eyes+Vector2(0,2),143*k,Color(GOLD,.47+.23*sin(t*2.7)),.47)


func _choir() -> void:
	var plane := smoothstep(4.2,7.4,t)
	var slide := smoothstep(6.15,7.41,t)
	var north := Vector2(637,88+166*slide)
	c.draw_texture_rect(depth,VIEW,false)
	fx._glow(Vector2(635,254),589,Color("0b1339da"))
	var eyes := Vector2(630,286+109*plane-578*slide+6*sin(3*t))
	_matriarch(eyes,.69+.091*plane,north,true)
	var lit := smoothstep(4.57,6.52,t)
	fx._glow(north,197,Color(GOLD,lit*.7))
	fx._star(north,16.+36.*lit,lit)
	_waterline(465.-261*slide,.76)
	if slide>0: _reflection(202,slide*.36,.93)
	bubbles(33,.43)
	fx._glow(Vector2(653,260),593,Color(LIT,.25*sin(PI*slide)),.44)


func _reflection(horizon: float, visibility: float, zoom: float) -> void:
	# 倒影按水平水线反向采样。接触先打乱邻近水线，波峰通过后重回平静。
	if visibility<.001: return
	var extent := (720-horizon)*zoom
	var bounce := maxf(0.,t-12.6)
	var start := maxi(0,int(horizon))
	for y in range(start,720,3):
		var f := (y-horizon)/extent
		if f>=1.: break
		var phase := 2.74*t+y*.133
		var edge := smoothstep(.0,.16,f)
		var ring := clampf(absf(float(y)-342)-bounce*152,-72,72)
		var ripple := sin(ring*.22)*(1.-absf(ring)/72.)*smoothstep(12.59,12.73,t)
		var x := 5.8*sin(phase)+3.6*sin(4.89*t+y*.353)+31*ripple
		var wave := 2.25*sin(phase*.71)+1.5*cos(phase*.29)+7.*ripple
		var from := maple.get_height()*(.946-.94*f)-wave
		var alpha := visibility*(.82+.057*sin(phase)+.05*sin(y*1.65))*edge
		var size := 1320.*zoom
		var rect := Rect2(640.-size*.5+x,y,size,3.)
		var strip := Rect2(0,from,maple.get_width(),3*maple.get_height()/extent)
		c.draw_texture_rect_region(maple,rect,strip,Color(.93,.98,1.,alpha))


func _splash(p: Vector2, dt: float, extent: float) -> void:
	if dt<0 or dt>1.6: return
	for i in 3:
		var f := clampf((dt-.099*i)/1.2,0,1)
		if f<=0 or f>=1: continue
		var r := extent*sqrt(f)
		var a := sin(pow(f,.58)*PI)
		fx._circle(p,r,.37,0,Color(MINT,a*.92),TAU,(3-i)*2)
		fx._circle(p,r+6,.37,dt,Color(LIT,a*.7),PI*.8,3.2)
		fx._circle(p,r+6,.37,dt+PI,Color(LIT,a*.7),PI*.8,3.2)
	for i in 22:
		var u := clampf(dt*1.71,0,1)
		var q := p+Vector2(sin(i*1.754)*131*u,-sin(PI*u)*(26+fposmod(19.*i,85.)))
		fx._star(q,6*(1-u),sin(PI*u))
		c.draw_circle(q,2.6*sin(PI*u),LIT)


func _surface() -> void:
	c.draw_texture_rect(depth,VIEW,false)
	var tilt := smoothstep(7.58,10.12,t)
	var hit := smoothstep(7.78,8.64,t)
	var drop := smoothstep(7.4,7.8,t)
	var power := .33+.66*hit
	_reflection(192-215*tilt,power,1+.06*tilt)
	var p := Vector2(640,324)
	if t<7.8:
		var at := Vector2(640,32).lerp(p,drop*drop)
		fx._glow(at,58,Color(LIT,.69))
		fx._star(at,15,1.)
		c.draw_line(at-Vector2(0,46),at,LIT,4,true)
	_splash(p,t-7.8,560)
	# 铜羽信的上方是水面，挂绳在倒影里向下伸到枝头。
	var show := smoothstep(9.23,10.83,t)
	p = Vector2(705+11.2*sin(t*2.34),352+3*sin(t*3.53))
	var line := p+Vector2(-3,186)*show
	c.draw_line(p,line,Color(GOLD,show),3)
	if show>0:
		fx._glow(p,321,Color(NIGHT,.58*show))
		var distance := smoothstep(12.59,13.24,t)
		c.draw_set_transform(p,-.118+.019*sin(t*4.),Vector2(.82,-.77)*show)
		for row in range(0,257,3):
			var phase := t*4.+row*.098
			var amt := .87*sin(phase)+sin(phase*.79+.41)*1.76
			amt += 13.*sin((row-121.)*.15-t*33.)*sin(PI*distance)
			var source := Rect2(7,505+row,404,3)
			c.draw_texture_rect_region(fx._sheets[0],Rect2(amt-200,row-130,404,3),source,Color(.91,1,1,.95*show))
		fx._reset()
		fx._star(p+Vector2(29,-49),8,show)
	_waterline(169-159*tilt,1.32)
	if t>=11.77:
		var touch := smoothstep(11.77,12.6,t)
		var retract := smoothstep(12.68,13.12,t)
		var q := Vector2(654,351)+Vector2(-817,334)*(1.-touch+retract)
		fx._sprite(Letter.LIFT if girl else Letter.POINT,q,1.91,-.09,Color("deecff"))
		_splash(Vector2(654,351),t-12.6,466)
	var up := smoothstep(12.86,13.27,t)-smoothstep(13.71,14.16,t)
	if up>0:
		c.draw_texture_rect(temple,Rect2(-377,-712*(1.-up),2033,1144),false,Color(1,1,1,up))
		fx._glow(Vector2(640,94),474,Color(MINT,.41*up))
		bubbles(34,up)
	fx._motes(.61)

# 以游戏里星界门的贝壳、双扇和水涡为基底。门楣、涡心与星图使用同一枢轴。
func gate(p: Vector2, size: float, opening: float, stars: float, gold := 0.) -> void:
	var ink := MINT.lerp(GOLD,gold)
	fx._glow(p,size*408,Color(ink,.33))
	c.draw_set_transform(p,0,Vector2.ONE*size)
	c.draw_texture_rect_region(fixtures,Rect2(-238,-270,474,498),Rect2(530,511,474,498))
	var uv := PackedVector2Array()
	var v := PackedVector2Array()
	var spin := -t*1.21-2.8*gold
	for i in 64:
		var d := Vector2.from_angle(i*TAU/64.)*101.
		v.append(d)
		uv.append((Vector2(768,781)+d.rotated(spin))/fixtures.get_size())
	c.draw_polygon(v,PackedColorArray([Color.WHITE]),uv,fixtures)
	if opening<.999:
		for side in [-1.,1.]:
			var w: float = 123.*(1.-opening)
			c.draw_texture_rect_region(fixtures,Rect2(-123. if side<0 else 123.-w,-162,w,335),
				Rect2(1158 if side<0 else 1281,619,123,335))
	fx._reset()
	fx._glow(p,size*(173+93*gold),Color(ink,.44+.37*gold))
	for i in 27:
		var flow := fposmod(i*.618+t*.31,1)
		var theta := i*4.532+t*3.5
		var q := p+Vector2.from_angle(theta)*(25+flow*105)*size
		fx._star(q,(1.+flow*5.)*size,opening*sin(PI*flow))
	if stars>0:
		fx._glow(p,186*size,Color(NIGHT,.91*stars),1.25)
		fx._glow(p,149*size,Color(NIGHT,.72*stars),1.22)
		for i in CHART.size():
			var progress := clampf(stars*CHART.size()-i,0.,1.)
			if progress<=0: break
			var q: Vector2 = p+CHART[i]*size
			if i>0:
				var from: Vector2 = p+CHART[i-1]*size
				c.draw_line(from,from.lerp(q,progress),Color(GLOW,.89*progress),2.4*size,true)
			fx._star(q,10.8*size,progress)


func _north() -> void:
	var aim := smoothstep(14.21,15.35,t)
	var dots := smoothstep(14.57,16.04,t)
	var shine := smoothstep(15.57,17.72,t)
	var horizon := 180+213*aim
	c.draw_texture_rect(depth,Rect2(-655,horizon-410,2590,1458),false)
	_reflection(horizon,.85-.16*aim,1.12)
	_waterline(horizon,1.08)
	var pivot := Vector2(640,horizon-154)
	var size := .821+.116*shine
	gate(pivot,size,smoothstep(14.64,16.31,t),shine)
	var source := Vector2(713,horizon+127)
	for i in 27:
		var f := clampf(dots*1.91-i*.0345,0,1)
		var p := source.bezier_interpolate(Vector2(1200,613),Vector2(295,176),pivot,f)
		fx._star(p,8.4+3*sin(4*t+i),sin(PI*f))
	if aim>0:
		person(0,Vector2(-118+321*aim,766),1.14,-.026,-.036*sin(3*t),Color(.89,.9,1,aim))
		fx._glow(Vector2(261,337),185,Color(MINT,.19*shine))
	fx._glow(pivot+Vector2(0,223),211,Color(MINT,.28*shine),.31)
	bubbles(23,.7)
	fx._motes(.45)
