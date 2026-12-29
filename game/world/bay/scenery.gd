extends RefCounted
## 机关、潮路及环境动画均以当前潮位为准。HUD 和按键留给旅行界面。
const Layout := preload("layout.gd")
const Terrain := preload("terrain.gd")
const Art := preload("res://art/life/sprites.gd")
const ATLAS := {
	"valve":Rect2(34,5,458,482), "seal":Rect2(564,30,431,453),
	"box":Rect2(1076,100,415,306), "board":Rect2(14,556,461,438),
	"open":Rect2(530,511,474,498), "closed":Rect2(1049,511,466,485),
}
const TITLES := {"ferry":"回海铃镇", "shop":"商店与诊所", "board":"潮汐调查站", "valve":"调潮闸",
	"seal":"回声潮印", "box":"潮汐宝箱", "elite":"守礁人", "door":"神殿水门", "boss":"千腕灯母", "portal":"星界门"}
const PEARL := Color("fff9de")
const BRASS := Color("ffce71")
const MINT := Color("86ffdb")
const INDIGO := Color("0b263de8")
const TINT := [Color("ffce71"),Color("9cffe4"),Color("9eeaff")]
static var _font: SystemFont
static var _props: Texture2D
static var _roads: Texture2D
var zone: String
var boss: Texture2D
var water := []


static func title(id: String, region: String) -> String:
	if id=="seal": return {"flats":"盐镜","mangrove":"红树","coral":"珊瑚","belfry":"沉钟"}[region]+"潮印"
	return TITLES.get(id,"")


static func done(id: String, region: String, flags: Dictionary) -> bool:
	if id in ["box","seal"]: return flags.has("bay_"+id+"_"+region)
	return flags.has("bay_"+id)


static func offset(id: String) -> int:
	return 56 if id=="boss" else (25 if id=="box" else 34)


static func _sheet(path: String) -> Texture2D:
	var tex := Art._sheet(path)
	var bitmap := tex.get_image()
	if bitmap != null and not bitmap.has_mipmaps() and bitmap.generate_mipmaps()==OK:
		return ImageTexture.create_from_image(bitmap)
	return tex


func setup(region: String) -> void:
	zone = region
	if _font==null:
		_font = SystemFont.new()
		_font.font_names = ["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"]
		_font.font_weight = 700
		_props = _sheet("res://art/bay/fixtures.png")
		_roads = _sheet("res://art/bay/crossings.png")
	if zone=="sanctum":
		var file := "res://art/medusa/body.png"
		if ResourceLoader.exists(file) or FileAccess.file_exists(file): boss=_sheet(file)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(zone)
	for rect in Terrain.WATER[zone]:
		for i in maxi(4,int(rect[2]*rect[3]/3600.0)):
			water.append(Vector2(rng.randf_range(rect[0],rect[0]+rect[2]),rng.randf_range(rect[1],rect[1]+rect[3])))


func paint(c, flags: Dictionary, level: int, t: float, feet: Vector2, change: float) -> void:
	c._shimmer(water)
	_ambient(c,t)
	_bridge(c,level,t,change,feet)
	for id: String in Layout.SITES[zone]:
		if id=="box" and level!=Layout.BOX_TIDE[zone]: continue
		var site: Vector2 = Layout.SITES[zone][id]
		var target := site-Vector2(0,offset(id))
		var complete := done(id,zone,flags)
		var label := title(id,zone)
		var tone := MINT if complete else BRASS
		var color := Color.WHITE
		var top := 56.0
		var active: bool = level==Layout.SEAL_TIDE.get(zone,-1)
		var seed := t*2.2+site.x
		if id=="box" and complete:
			c._glint(target,2,MINT)
			continue
		var sprite := id
		match id:
			"seal":
				if not complete and not active: color = Color(.68,.8,.96)
				if not complete: label += " · "+Layout.TIDES[Layout.SEAL_TIDE[zone]]
				else: label += " · 已亮"
				if active or complete: _ripple(c,target,39,t,tone)
			"valve":
				label += " · "+Layout.TIDES[level]
				tone = TINT[level]
			"box":
				top = 31
				target.y += roundf(1.5*sin(seed))
			"board": top = 63
			"portal","door":
				top = 94
				var lit := complete or (id=="portal" and flags.has("bay_boss"))
				sprite = "open" if lit else "closed"
				if lit: _ripple(c,target,64,t,MINT)
			"ferry","elite","shop":
				var person: int = {"ferry":0,"shop":1,"elite":7}[id]
				top = 56
				var actor := Art.person(person)
				var width := top*actor.get_size().aspect()
				c._shadow(target,16)
				c.draw_texture_rect(actor,Rect2(target-Vector2(width*.5,top+roundf(sin(seed))),Vector2(width,top)),false)
			"boss":
				# 近景保留 HUD 下的观察空间，远景放大到圆形祭坛的尺度。
				var zoom: float = c.get_canvas_transform().x.length()
				var size := minf(222,248.0/maxf(1,zoom))
				top = size+27-offset(id)
				_ripple(c,target,size*.56,t,MINT)
				if boss!=null:
					var p := target-Vector2(size*.5,top+5*sin(t*1.5))
					if absf(feet.x-site.x)<102 and feet.y<target.y and feet.y>target.y-top:
						color.a=.49
					c.draw_texture_rect(boss,Rect2(p,Vector2(size,size)),false,color)
				label = "千腕灯母 · 狂潮" if complete else label
		if sprite in ATLAS:
			var clip: Rect2 = ATLAS[sprite]
			var width := top*clip.size.aspect()
			c._shadow(target,width*.45)
			c.draw_texture_rect_region(_props,Rect2(target-Vector2(width*.5,top),Vector2(width,top)),clip,color)
			if id=="valve": _dial(c,target,level)
			if id=="seal" and (complete or active): c._glint(target-Vector2(0,31),4+roundi(sin(seed)*2),PEARL)
		var distance := site.distance_to(feet)
		if not complete and id!="valve":
			c._glint(target+Vector2(0,-top-5),3+roundi(2*sin(seed)),tone)
		if id=="boss":
			if distance>84: _nameplate(c,site+Vector2(0,26),label,tone)
		elif distance>50:
			var anchor:Vector2=target-Vector2(0,top+23)
			if zone=="port" and id in ["ferry","board"]:
				# 从西码头入场时，门牌上方正好是小地图或菜单栏。
				var screen:Vector2=c.get_canvas_transform()*anchor
				if screen.y<104 or (screen.x<295 and screen.y<276):
					anchor=target+Vector2(0,24)
			_nameplate(c,anchor,label,tone)


func _bridge(c, level: int, t: float, change: float, feet: Vector2) -> void:
	var base: Vector2 = Layout.ANCHOR[zone]
	var end := Layout.landing(zone,level)
	var source := Rect2(level*512+64,0,384,1024)
	var length := end.y-base.y
	var height := length/.849
	var motion := roundf(1.25*sin(t*2)) if level==2 else 0.0
	# 目的端总是同样的落脚大小，短潮桥裁去多余桥身。
	var crop := maxf(0,1024.0*(.849-length/304.0))
	height = maxf(304,height)
	var top := base.y-height*.037+motion
	if crop>0:
		# 在直线桥身内裁接，保留整段栏杆渐宽的过渡。
		var start := 82.0
		var h := height*start/1024.0
		c.draw_texture_rect_region(_roads,Rect2(base.x-89,top,178,h+.5),Rect2(source.position,Vector2(384,start)))
		top += h
		source.position.y = crop+start
		source.size.y -= crop+start
	var bottom := height*source.size.y/1024.0
	c.draw_texture_rect_region(_roads,Rect2(base.x-89,top,178,bottom),source)
	_ripple(c,end-Vector2(0,3),83,t,Color("c6ffff"))
	if change<1.3:
		for i in 14:
			var point := base+Vector2((31+i%3*6)*(-1 if i%2 else 1),i/14.0*length)
			point.y -= 16*sin(change*PI/1.3)
			c._glint(point,3,Color(PEARL,1.0-change/1.3))
	if level!=Layout.BOX_TIDE[zone] and feet.distance_to(end)<171:
		var tide: String = Layout.TIDES[Layout.BOX_TIDE[zone]]
		_nameplate(c,end+Vector2(0,40),tide+"通往宝箱",TINT[Layout.BOX_TIDE[zone]])


func _nameplate(c, point: Vector2, text: String, tone: Color) -> void:
	var width := ceilf(_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)
	var p := point.round()
	p.x = clampf(p.x,width*.5+13,1523-width*.5)
	p.y = clampf(p.y,19,1005)
	var rect := Rect2(p-Vector2(width*.5+9,12),Vector2(width+18,24))
	c.draw_rect(rect,INDIGO)
	c.draw_rect(rect.grow(-1),Color(tone,.7),false,1)
	c.draw_rect(Rect2(rect.position+Vector2(-1,8),Vector2(3,8)),tone)
	c.draw_rect(Rect2(rect.end-Vector2(2,16),Vector2(3,8)),tone)
	c.draw_string(_font,p+Vector2(-width*.5,5),text,HORIZONTAL_ALIGNMENT_LEFT,-1,14,PEARL)


func _dial(c, target: Vector2, level: int) -> void:
	for i in 3:
		var center := target+Vector2(31,-11-9*i)
		c.draw_circle(center,5,INDIGO)
		c.draw_circle(center,3,TINT[level] if i<=level else Color("506a81"))


func _ripple(c, point: Vector2, radius: float, t: float, tint: Color) -> void:
	c.draw_set_transform(point,0,Vector2(1,.44))
	for i in 2:
		var u := fposmod(t*.56+i*.5,1.0)
		c.draw_arc(Vector2.ZERO,radius+u*16.0,.12,PI-.12,44,Color(tint,.88*(1-u)),2.6)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _ambient(c,t: float) -> void:
	if zone=="belfry":
		# 暖色钟盘的秒针带动水中倒影。
		var origin := Vector2(779,149)
		var end := origin + Vector2.from_angle(t*TAU/60-PI/2)*28
		c.draw_line(origin,end,INDIGO,3)
		c.draw_line(origin,end,BRASS,1.5)
		c.draw_circle(origin,3,PEARL)
	if zone=="port":
		var p := Vector2(785,199)
		c.draw_circle(p,16,Color(PEARL,.20+.16*sin(t*2)))
		c._glint(p-Vector2(7,6),3+roundi(sin(t*3)*2),PEARL)
	for i in 68:
		var x := fposmod(i*751.8+t*9,1536)
		var y := fposmod(i*447.7+t*(17+i%6),1024)
		var u := .5+.5*sin(t*2+i)
		if zone=="mangrove":
			var p := Vector2(x+sin(t*2+i)*11,y)
			c.draw_line(p,p+Vector2(3*sin(t+i),3),Color("ff7852",u),2.5)
			c.draw_rect(Rect2(p,Vector2(1,2)),BRASS)
		elif zone in ["arcade","sanctum"]:
			var p := Vector2(x+sin(t*1.3+i)*5,1024-y)
			c.draw_circle(p,1.5+2.5*u,Color("bcffff",u*.6),false,1)
			c.draw_rect(Rect2(p-Vector2(1,2),Vector2(2,1)),Color(PEARL,u*.93))
		elif zone in ["flats","coral"] and u>.84:
			c._glint(Vector2(x,y),2,Color(PEARL,(u-.84)*5))
