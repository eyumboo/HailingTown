extends RefCounted
## 八处景观按地图时钟演出。回溯时取同一套青金石铺面，桥板与碰撞共用四角。
const SceneryArt := preload("backdrop.gd")
const Layout := preload("layout.gd")
const Outlines := preload("outlines.gd")
const GOLD := Color("ffcc54")
const IVORY := Color("fff9c7")
const TEAL := Color("5affee")
const BLUE := Color("2354bc")
const DEEP := Color("2d386d")
# 取自古都主路同一行。图案左右保留素砖，短桥和长桥的边线不会被切断。
const MAIN_ROAD := Rect2(367,467,207,110)
const EMBLEM := Rect2(241,467,126,110)
static var _halo: GradientTexture2D


static func paint(c, zone: String, flags: Dictionary, t: float) -> void:
	var old:=Layout.past(zone,flags)
	var restored:=Layout.done(zone,"dial",flags)
	if old:
		c.draw_rect(Rect2(0,0,1536,1024),Color("1e307c29"))
		_glow(c,Layout.SITES[zone].dial,Vector2(210,111),TEAL,.36)
	if old or (zone=="sunken" and flags.has("amber_bridge")):
		for row: Array in Outlines.MAPS[zone].past: _causeway(c,row,t,old)
	match zone:
		"sands":
			_wind(c,Vector2(750,339),t,old)
			_wind(c,Vector2(1067,696),t+2.,old)
			if old or restored: _rays(c,Vector2(769,502),t,old,126.)
		"moonwell":
			_water(c,Vector2(797,680),Vector2(57,21),t)
			_fall(c,Vector2(824,746),8,40,t,TEAL)
			_fall(c,Vector2(767,797),13,225,t,IVORY)
			_twink(c,Vector2(769,750),t)
		"bonefield":
			_wind(c,Vector2(738,681),t,old)
			for p: Vector2 in [Vector2(841,32),Vector2(1073,41),Vector2(1093,101),Vector2(1179,186)]:
				_twink(c,p,t*.76)
			if old or restored:
				for i in 3:
					var f:=fposmod(t*.38+i/3.,1.)
					var r:=28.+145.*f
					c.draw_arc(Vector2(555,639),r,.18,1.84,24,Color(TEAL if old else IVORY,1.-f),2.)
		"jadepool":
			_water(c,Vector2(761,49),Vector2(215,43),t)
			_water(c,Vector2(1257,200),Vector2(58,22),t*.7)
			_fall(c,Vector2(334,60),16,85,t,IVORY)
			_fall(c,Vector2(1260,71),21,84,t+.5,IVORY)
			_fall(c,Vector2(1454,796),23,113,t+.91,IVORY)
			if old or flags.has("amber_well"):
				_glow(c,Vector2(768,676),Vector2(232,96),TEAL,.34+.14*sin(2.*t))
				_water(c,Vector2(767,665),Vector2(183,55),t)
		"sandrift":
			_fall(c,Vector2(768,92),19,308,t,IVORY)
			_fall(c,Vector2(761,647),23,155,t+.7,GOLD)
			_fall(c,Vector2(774,879),25,149,t+.2,IVORY)
			_wind(c,Vector2(365,680),t,old)
			_wind(c,Vector2(1157,297),t+.9,old)
			_twink(c,Vector2(831,157),t)
		"mirage":
			_water(c,Vector2(248,883),Vector2(133,35),t)
			_water(c,Vector2(1280,886),Vector2(137,34),t)
			for i in 8:
				var p:=Vector2(768,532)+Vector2.from_angle(PI*i/4.)*Vector2(253,171)
				_twink(c,p,t*.78)
			if flags.has("amber_door"): _rays(c,Vector2(768,531),t,false,180.)
		"sunken":
			_water(c,Vector2(729,96),Vector2(324,47),t)
			_water(c,Vector2(591,880),Vector2(126,73),t+.5)
			_water(c,Vector2(1043,854),Vector2(78,57),t)
			if not old and not flags.has("amber_bridge"):
				for p: Vector2 in [Vector2(779,208),Vector2(776,309),Vector2(781,368)]:
					_water(c,p,Vector2(60,11),t)
		"hourtemple":
			_fall(c,Vector2(770,133),2,39,t,GOLD)
			for x in [181,260,341,1192,1273,1350]:
				var p:=Vector2(x,258)
				_glow(c,p,Vector2(51,54),GOLD,.37+.17*sin(6*t+x))
				for j in 4:
					var u:=fposmod(t*.76+j*.33+x*.002,1.)
					var q:=p+Vector2(sin(t+j+x)*11,-45*u)
					c.draw_rect(Rect2(q.round(),Vector2(2,3)),Color(IVORY,1.-u))
			if flags.has("amber_altar"): _rays(c,Vector2(768,510),t,true,175.)
	if old:
		for i in 32:
			var u:=fposmod(t*(.13+.018*(i%5))+.618*i,1.)
			var p:=Vector2(30.+fposmod(619.*i,1476.)+sin(5*u+i)*24.,245.+fposmod(257.*i,746.)-226.*u)
			var tint:=Color(TEAL if i%3 else IVORY,sin(u*PI)*.95)
			if i%4: c.draw_rect(Rect2(p.round(),Vector2(2,3)),tint)
			else: c._glint(p,3,tint)


static func _causeway(c, row: Array, t: float, old: bool) -> void:
	var rect:=Rect2(Vector2(row[0],row[1]),Vector2(row[4]-row[0],row[5]-row[1]))
	var vertical:=rect.size.y>rect.size.x
	var length:=maxf(rect.size.x,rect.size.y)
	var w:=minf(rect.size.x,rect.size.y)
	if length<120.:
		# 沙丘与骨脊是从路沿接到低处的台阶，沿纵轴顺铺，不能把圆盘拉长。
		var stairs:=SceneryArt.texture("bonefield")
		c.draw_rect(rect.grow_individual(3,0,3,3),Color(DEEP,.45))
		var n:=roundi(length/27.)
		for j in n:
			var edge:=roundf(j*length/n)
			var tile:=Rect2(rect.position+Vector2(0,edge),Vector2(w,roundf((j+1)*length/n)-edge))
			c.draw_texture_rect_region(stairs,tile,Rect2(258,545,112,30),Color("cfddfb"))
			c.draw_line(tile.position,tile.position+Vector2(w,0),Color(TEAL,.45+.3*sin(j-t*4.)),1.5)
		for side: float in [rect.position.x+1.,rect.end.x-2.]:
			c.draw_line(Vector2(side,rect.position.y),Vector2(side,rect.end.y),Color(TEAL,.7),2.)
			c._glint(Vector2(side,rect.position.y+length*fposmod(.4*t,1.)),3,IVORY)
		return
	var start:=rect.position+Vector2(w,0) if vertical else rect.position
	var tex:=SceneryArt.texture("sunken")
	var ink:=TEAL if old else GOLD
	var a:=.93 if old else 1.
	c.draw_set_transform(start,PI/2 if vertical else 0.)
	# 背阴面和错落的包边石，延伸到台沿下方。
	var depth:=6. if vertical else 10.
	c.draw_rect(Rect2(4,w,length-8,depth+3),Color(DEEP,.48))
	var blocks:=ceili(length/25.)
	for i in blocks:
		var x:=roundf(i*length/blocks)
		var dx:=roundf((i+1)*length/blocks)-x
		c.draw_rect(Rect2(x,w,dx,depth),Color("634876"))
		c.draw_rect(Rect2(x+1,w,dx-1,depth-2),Color("97708a") if i%3 else Color("b58084"))
		c.draw_rect(Rect2(x,w,dx,2),Color("eeb48c"))
	var marks:=3 if length>=w*8. else 1
	var seal_width:=roundf(w*EMBLEM.size.aspect())
	var panel:=(length-marks*seal_width)/(marks+1.)
	var x0:=0.
	for i in marks+1:
		var x1:=roundf(panel*(i+1)+seal_width*i)
		c.draw_texture_rect_region(tex,Rect2(x0,0,x1-x0,w),MAIN_ROAD,Color(1.,1.,1.,a))
		if i<marks:
			c.draw_texture_rect_region(tex,Rect2(x1,0,seal_width,w),EMBLEM,Color(1.,1.,1.,a))
		x0=x1+seal_width
	if old: c.draw_rect(Rect2(0,0,length,w),Color("3bdde442"))
	for side: float in [2.,w-3.]:
		c.draw_line(Vector2(0,side),Vector2(length,side),Color(ink,.87),2.)
		for i in maxi(2,ceili(length/34.)):
			var u:=fposmod(i*.618+t*.41,1.)
			c._glint(Vector2(length*u,side),3,Color(IVORY,sin(PI*u)))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	# 桥端鎏金石钉。立柱放在通行宽度以外，古都左下方留出沙漏机关。
	for x: float in [rect.position.x,rect.end.x]:
		for y: float in [rect.position.y,rect.end.y]:
			var p:=Vector2(x,y)
			if vertical and x==rect.position.x and y==rect.end.y: continue
			_post(c,p,ink,t)


static func _post(c, at: Vector2, hue: Color, t: float) -> void:
	c.draw_rect(Rect2(at+Vector2(-8,0),Vector2(17,5)),Color(DEEP,.45))
	c.draw_rect(Rect2(at+Vector2(-7,-14),Vector2(14,16)),Color("64435b"))
	c.draw_rect(Rect2(at+Vector2(-6,-12),Vector2(11,12)),Color("ba7967"))
	c.draw_rect(Rect2(at+Vector2(-6,-10),Vector2(9,9)),Color("f2b167"))
	c.draw_rect(Rect2(at+Vector2(-4,-10),Vector2(5,8)),BLUE)
	c.draw_rect(Rect2(at+Vector2(-8,-16),Vector2(16,5)),Color("924c35"))
	c.draw_rect(Rect2(at+Vector2(-8,-16),Vector2(16,3)),IVORY)
	c.draw_circle(at-Vector2(0,18),5.,Color("965335"))
	c.draw_circle(at-Vector2(0,19),4.,hue)
	c._glint(at-Vector2(1,20),3+roundi(2*sin(at.x+t*3.)),IVORY)


static func _glow(c, p: Vector2, radius: Vector2, hue: Color, alpha: float) -> void:
	if _halo==null:
		_halo=GradientTexture2D.new()
		_halo.width=96
		_halo.height=96
		_halo.fill=GradientTexture2D.FILL_RADIAL
		_halo.fill_from=Vector2(.5,.5)
		_halo.fill_to=Vector2(1,.5)
		_halo.gradient=Gradient.new()
		_halo.gradient.offsets=PackedFloat32Array([0.,.36,.68,1.])
		_halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.49),Color(1,1,1,.11),Color.TRANSPARENT])
	c.draw_texture_rect(_halo,Rect2(p-radius,radius*2),false,Color(hue,alpha))


static func _rays(c, p: Vector2, t: float, old: bool, radius: float) -> void:
	var hue:=TEAL if old else GOLD
	_glow(c,p,Vector2(radius,radius*.64),hue,.32+.12*sin(t*2.))
	for j in 12:
		var a:=PI*j/6.+t*(-.37 if old else .25)
		var v:=Vector2.from_angle(a)*Vector2(radius,radius*.62)
		var u:=fposmod(t*.33+j*.59,1.)
		c.draw_line(p+v*.21,p+v*(.58+.44*u),Color(hue,.46*sin(u*PI)),2.)
		c._glint(p+v*(.58+.44*u),3,Color(IVORY,sin(u*PI)))


static func _twink(c,p: Vector2,t: float) -> void:
	var alpha:=pow(maxf(sin(t*2.5+p.x*.37+p.y),0.),6.)
	if alpha<.07: return
	_glow(c,p,Vector2(28,28),GOLD,.7*alpha)
	c._glint(p,3+roundi(3*alpha),Color(IVORY,alpha))


static func _fall(c,p: Vector2,r: float,height: float,t: float,tint: Color) -> void:
	for i in 16:
		var u:=fposmod(t*(.64+i%4*.11)+i*.618,1.)
		var q:=p+Vector2(sin(i*11.6)*r,height*u)
		c.draw_rect(Rect2(q.round(),Vector2(2,2+height*.04)),Color(tint,.71*sin(u*PI)))


static func _water(c,p: Vector2,r: Vector2,t: float) -> void:
	for i in 14:
		var u:=fposmod(t*.52+.347*i,1.)
		var q:=p+Vector2.from_angle(2.4*i)*r*sqrt(i/14.)+Vector2(9*u-5,sin(PI*u)*2)
		c.draw_rect(Rect2(q.round(),Vector2(2+11*sin(PI*u),2)),Color(IVORY,.81*sin(PI*u)))
		if i%5==0: _twink(c,q,t)


static func _wind(c,p: Vector2,t: float,old: bool) -> void:
	for i in 19:
		var u:=fposmod(t*(.22+.04*(i%4))+.618*i,1.)
		var q:=p+Vector2((u-.5)*552.*(-1 if old else 1)+sin(i*7.)*102,94*sin(i*17.3)+19*sin(u*3.))
		c.draw_rect(Rect2(q.round(),Vector2(4+i%4*6,2)),Color(IVORY,sin(u*PI)*.55))
