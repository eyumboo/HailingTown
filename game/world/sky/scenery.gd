extends RefCounted
## 风标、金羽路和跨岛气流的方向与碰撞共用同一张表。动作按地图时钟更新。
const Layout := preload("layout.gd")
const Terrain := preload("terrain.gd")
const Backdrop := preload("backdrop.gd")
const Art := preload("res://art/life/sprites.gd")
const Breeze := preload("breeze.gd")
const Bay := preload("res://world/bay/scenery.gd")
const Bird := preload("res://art/sky_boss/actor.gd")
const TITLES := {"portal":"星界门", "board":"风邮局","shop":"补给铺","box":"拾羽宝箱",
	"beacon":"风标","elite":"巡风使 · 棠叶","duel":"王城擂台","door":"神殿风门","boss":"吞日神鸟","altar":"回风祭坛"}
const GOLD := Color("ffda77")
const CYAN := Color("9cfff5")
const INK := Color("14314e")
const WHITE := Color("ffffee")
static var _font: SystemFont
static var _props: Texture2D
var zone: String
var ground: Terrain


func setup(region: String, terrain: Terrain) -> Texture2D:
	zone = region
	ground = terrain
	if _font==null:
		_font = SystemFont.new()
		_font.font_names = ["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"]
		_font.font_weight = 700
		_props = Art._sheet("res://art/bay/fixtures.png")
	return Backdrop.texture(zone,terrain)


func paint(c,flags: Dictionary,t: float,feet: Vector2) -> void:
	var open := Layout.wind_open(zone,flags)
	Breeze.stream(c,ground.span,false,t)
	if open: Breeze.stream(c,ground.branch,true,t)
	var south := ground.launch
	var label := "金羽风路" if open else "点亮风标"
	var tint := GOLD if open else Color("c9d5e7")
	for sign_x in [-1,1]:
		var post := south+Vector2(sign_x*39,29)
		Breeze.post(c,post,tint)
		if open: Breeze.gem(c,ground.landing+Vector2(sign_x*39,3),5,tint)
	if feet.distance_to(south)<183:
		_plate(c,south+Vector2(-104,61),label,tint)
	if open:
		for i in 7:
			var phase := fposmod(t*.43+i/7.0,1.)
			var at := south+Vector2(9*sin(t+4*i),phase*154-136)
			Breeze.feather(c,at,Vector2.DOWN,Color(GOLD,sin(phase*PI)))
	if zone=="skydock" and feet.distance_to(ground.rift)<300:
		_plate(c,ground.rift-Vector2(0,86),"顺风滑翔 · 可折返",CYAN)
	for id: String in Layout.SITES[zone]:
		if id=="box" and not open: continue
		var site: Vector2 = Layout.SITES[zone][id]
		var target := Terrain.fixture(id,site)
		var done := Layout.done(zone,id,flags)
		var color := CYAN if done else GOLD
		if id=="board" and flags.has("sky_altar"):
			preload("res://world/leaf_ticket.gd").counter(c,target+Vector2(52,0))
		var above := 55.0
		var title: String = TITLES[id]
		var phase := t*2.6+site.x
		match id:
			"beacon":
				Breeze.rotor(c,target,t,done)
				above = 84
				title += " · 已亮" if done else " · 点亮"
			"shop","duel","elite":
				var actor := Art.person({"shop":2,"duel":7,"elite":9}[id])
				var size := Vector2(54*actor.get_size().aspect(),54+roundf(sin(phase)))
				c._shadow(target,15)
				c.draw_texture_rect(actor,Rect2(target-Vector2(size.x*.5,size.y),size),false)
				if done: title+=" · 胜"
			"door":
				# 风门设在王城金柱上，沿柱身升起的风环表示开门状态。
				above = 89
				title += " · 已开" if done else " · 封"
				_seal(c,target,t,done)
			"portal":
				# 星落平台的石盘靠地图左端，立式门会藏在小地图后面。
				above = 14
				_portal(c,target,t)
			"board","box":
				if id=="box" and done:
					c.draw_rect(Rect2(target-Vector2(14,10),Vector2(28,13)),INK)
					c.draw_rect(Rect2(target-Vector2(12,8),Vector2(24,3)),GOLD)
					c._glint(target-Vector2(0,5),3,CYAN)
					continue
				above = 30 if id=="box" else 54
				var cut: Rect2 = Bay.ATLAS[id]
				var width := above*cut.size.aspect()
				c._shadow(target,width*.4)
				c.draw_texture_rect_region(_props,Rect2(target-Vector2(width*.5,above),Vector2(width,above)),cut)
			"boss":
				above = 82
				_guardian(c,target,phase,done)
			"altar":
				above = 63
				c._shadow(target,28)
				var center := target-Vector2(0,32+4*sin(phase))
				for i in 2:
					var rot := t*(.52 if i==0 else -.42)
					c.draw_arc(center,22+i*6,rot,rot+TAU*.87,36,color,2)
				Breeze.gem(c,center,17,WHITE)
				Breeze.gem(c,center,10,color)
		if not done and id not in ["boss","portal"]: c._glint(target-Vector2(0,above+5),3+roundi(sin(phase)),color)
		if site.distance_to(feet)>55:
			var plate := target-Vector2(0,above+22)
			if id=="box": plate+=Vector2(65,12)
			if id=="portal": plate=target+Vector2(83,-18)
			if id=="boss": plate=target+Vector2(-95,1)
			if id=="door": plate=target+Vector2(-86,7)
			if id in ["beacon","board","shop","duel","elite","altar"] and feet.y>site.y+10:
				plate=target+Vector2(-87,18)
			_plate(c,plate,title,color)


func _portal(c,at: Vector2,t: float) -> void:
	c.draw_set_transform(at,0,Vector2(1,.37))
	c.draw_circle(Vector2.ZERO,38,Color("ffc14c"),false,3)
	c.draw_circle(Vector2.ZERO,35,INK)
	for i in 7:
		var u := i/7.
		c.draw_circle(Vector2.ZERO,33-i*4,Color("105c9e").lerp(CYAN,u))
		var angle := u*TAU-1.5*t
		c.draw_arc(Vector2.ZERO,34-i*4,angle,angle+PI*.8,24,Color(WHITE,.75),2)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 10:
		var u := fposmod(t*.65+.618*i,1.)
		var q := at+Vector2(30*cos(i*4.2+t),-u*23+6*sin(i*4.2+t))
		c.draw_rect(Rect2(q.round(),Vector2(2,3)),Color(WHITE,sin(PI*u)))
	for side in [-1,1]:
		Breeze.gem(c,at+Vector2(36*side,0),5,GOLD)


func _seal(c,foot: Vector2,t: float,open: bool) -> void:
	var hue := CYAN if open else GOLD
	for i in 3:
		var u := fposmod(t*.55+i/3.,1.) if open else .18+i*.19
		var at := foot-Vector2(0,17+u*81)
		c.draw_set_transform(at,0,Vector2(1,.27))
		var angle := t*.9+i*PI
		c.draw_arc(Vector2.ZERO,33,angle,angle+PI*1.85,40,Color(INK,.65),4)
		c.draw_arc(Vector2.ZERO,33,angle,angle+PI*1.85,40,hue,2)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	Breeze.gem(c,foot-Vector2(0,42+3*sin(3*t)),10,hue)


func _guardian(c,foot: Vector2,phase: float,done: bool) -> void:
	c._shadow(foot,49)
	var heat := CYAN if done else Color("ffac3d")
	var center := foot-Vector2(0,7)
	# 两圈光晕贴着地面，整张翼展按原比例起伏，避免与鸟身自带的食日轮重叠。
	for side: int in [-1,1]:
		var u := fposmod(phase*.19+side*.25,1.)
		c.draw_set_transform(center,0,Vector2(1,.25))
		c.draw_circle(Vector2.ZERO,34+25*u,Color(heat,.88*sin(PI*u)),false,2)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	var perch := foot-Vector2(40,82+roundf(2*sin(phase*.8)))
	Bird.draw_fit(c,Rect2(perch,Vector2(80,80)))
	for i in 13:
		var u := fposmod(phase*.27+i*.618,1.)
		var q := center+Vector2((51+18*sin(i*7.31+u*2))*(1 if i%2 else -1),-u*52)
		c.draw_rect(Rect2(q.round(),Vector2(2,2+i%3)),Color(heat,sin(PI*u)))


func _plate(c,at: Vector2,title: String,tone: Color) -> void:
	var size := ceilf(_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x*.5)
	var p := at.round()
	p.x = clampf(p.x,size*.5+12,1524-size*.5)
	var rect := Rect2(p-Vector2(size*.5+8,11),Vector2(size+16,22))
	# 仅在文字框能完整显示时绘制。地图、主菜单和任务条占据屏幕边缘。
	var screen: Rect2 = c.get_canvas_transform()*rect
	if not Rect2(2,77,1276,543).encloses(screen): return
	if screen.intersects(Rect2(0,0,216,248)) or screen.intersects(Rect2(978,0,302,136)): return
	c.draw_rect(rect,Color(INK,.94))
	c.draw_rect(rect.grow(-1),tone,false,1)
	c.draw_set_transform(p,0,Vector2(.5,.5))
	c.draw_string(_font,Vector2(-size,10),title,HORIZONTAL_ALIGNMENT_LEFT,-1,26,WHITE)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
