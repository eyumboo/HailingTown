extends RefCounted
## 珍稀形态展馆的地图镜头。外部可随时暂停、倒回和切换阶段。
const Trail := preload("res://world/rare_trail.gd")
const HEROES := [preload("res://art/a1.png"),preload("res://art/c2.png")]
const CYCLE := Trail.CYCLE
const MAP := Vector2(1536,1024)
const FRAME := Vector2(448,252)
const SEA := Color("83ffdf")
const GOLD := Color("ffdc87")
const INK := Color("0b2841")
const FOAM := Color("ddffff")
const WATER := ["shore","magnet","grotto"]
static var _last_zone := ""
static var _backdrop: Texture2D
static var _legend_font: SystemFont
static var _current := 0
static var _filtered: Texture2D


static func _background(zone: String) -> Texture2D:
	if zone!=_last_zone or not _backdrop:
		if zone in Trail.Sand.NAMES:
			_backdrop = load("res://art/amberland/"+zone+".png")
		elif zone in Trail.SkyMap.NAMES:
			var terrain := preload("res://world/sky/terrain.gd").new(zone)
			_backdrop = preload("res://world/sky/backdrop.gd").texture(zone,terrain)
		else:
			if zone=="town": zone="harbor"
			var path := "res://art/alcove/" if zone in ["grove","grotto"] else "res://world/"
			if zone in preload("res://world/bay/layout.gd").NAMES: path = "res://art/bay/"
			_backdrop = load(path+zone+".png")
		_last_zone = zone
	return _backdrop


# 图集没有缩小采样层。仅为当前格的纹理副本生成 mipmap，防止细线闪烁和相邻图格串色。
static func _sprite(source: Texture2D) -> Texture2D:
	if source.get_instance_id()==_current: return _filtered
	_current = source.get_instance_id()
	_filtered = source
	var pixels := source.get_image()
	if pixels!=null and not pixels.is_empty() and not pixels.is_compressed():
		if pixels.has_mipmaps() or pixels.generate_mipmaps()==OK:
			_filtered = ImageTexture.create_from_image(pixels)
	return _filtered


# 896×504 的展台与实际探索同为两倍镜头。特别宽的画稿只拉远镜头，双方比例不变。
static func _view(q: Dictionary, size: Vector2) -> Rect2:
	var home: Vector2 = q.base
	var wild: Vector2 = q.origin
	var drift: Vector2 = (q.pair.leader+q.pair.pet)*.5-home
	var reach: float = q.wild_size.x*.5+q.span+23
	var lo := Vector2(minf(home.x-111,wild.x-reach),minf(home.y-105,wild.y-q.wild_size.y-30))
	var hi := Vector2(maxf(home.x+111,wild.x+reach),maxf(home.y+43,wild.y+23)+25)
	var extent := FRAME.max(hi-lo)
	var viewport := size/minf(size.x/extent.x,size.y/extent.y)
	var center := (home+wild)*.5+Vector2(drift.x*.20,-21+drift.y*.09)
	center = center.clamp(hi-.5*viewport,lo+.5*viewport)
	var start := (center-.5*viewport).round().clamp(Vector2.ZERO,(MAP-viewport).max(Vector2.ZERO))
	return Rect2(start,viewport)


static func _local(c: Control, box: Rect2, view: Rect2) -> void:
	var scale := box.size.x/view.size.x
	c.draw_set_transform(box.position-view.position*scale,0,Vector2.ONE*scale)


static func draw(c: Control, box: Rect2, form: Dictionary, elapsed: float) -> void:
	if not box.has_area() or not form.get("rare") is Texture2D: return
	if not Trail.Habitats.DATA.has(form.get("id","")) or form.rare.get_width()<=0 or form.rare.get_height()<=0: return
	var q := Trail.sample(form,elapsed)
	var view := _view(q,box.size)
	var bg := _background(q.zone)
	var ratio := bg.get_size()/MAP
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	c.draw_texture_rect_region(bg,box,Rect2(view.position*ratio,view.size.min(MAP)*ratio))
	_local(c,box,view)
	_ambient(c,q,view)
	_tracks(c,q)
	_shadows(c,q,view)
	var front: bool = q.pair.pet.y>q.pair.leader.y+1
	if front: _hero(c,q)
	_creature(c,box,view,form,q,true)
	if not front: _hero(c,q)
	_creature(c,box,view,form,q,false)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	_labels(c,box,q)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _glint(c: Control, at: Vector2, r: float, tint: Color) -> void:
	if r<.4: return
	var p := at.round()
	c.draw_rect(Rect2(p.x-r,p.y-.5,2*r,1),tint)
	c.draw_rect(Rect2(p.x-.5,p.y-r,1,2*r),tint)


static func _ambient(c: Control, q: Dictionary, view: Rect2) -> void:
	# 风、荧光、花瓣的轨迹都用地图坐标，镜头移动时不会贴在屏幕上。
	var center: Vector2 = (q.base+q.origin)*.5
	var phase: float = q.phase
	var garden: bool = q.zone in ["grove","forest","meadow"]
	for i in 15:
		var u := fposmod(phase/TAU+i*.381966,1.)
		var p := center+Vector2((i*197)%434-217,(i*59)%232-136)
		var fade := sin(PI*u)
		if garden:
			p += Vector2(63*u+7*sin(phase*2+i),55*u+4*cos(phase*4+i))
		else: p += Vector2(7*sin(phase*2+i),-35*u)
		if not view.grow(-7).has_point(p): continue
		var tint := Color("fff5c5") if garden or q.zone=="rail" else FOAM
		if garden and i%3==0:
			var edge := Vector2.from_angle(phase*2+i)*2.3
			c.draw_line(p-edge,p+edge,Color("f3d478",fade*.74),2)
			c.draw_line(p,p+edge,Color("fffae4",fade*.8),1.2)
		else:
			_glint(c,p,(1.6+.8*cos(4*phase+i))*fade,Color(tint,fade*.83))
	if q.zone=="grotto":
		for j in 3:
			var u := fposmod(phase*2/TAU+j/3.,1.)
			var p: Vector2 = q.origin+Vector2(43+4*sin(phase*3+j),-72*u)
			if view.grow(-5).has_point(p): c.draw_circle(p,1.6+u,Color(FOAM,.7*sin(u*PI)),false,1)


static func _tracks(c: Control, q: Dictionary) -> void:
	var pair: Dictionary = q.pair
	if pair.pace<.03: return
	var dust := Color("633924") if q.zone in WATER else Color("203033")
	for i in 3:
		var step := floorf(pair.distance/10.)-i
		var at: Vector2 = q.base+Trail._track(step*10)
		var side := (Trail._track(step*10+.5)-Trail._track(step*10-.5)).orthogonal()
		var mark := at+side*(3 if int(step)%2==0 else -3)
		c.draw_line(mark-side*1.4,mark+side*1.4,Color(dust,.24*pair.pace*(1-i*.28)),2)


static func _oval(c: Control, at: Vector2, w: float, h: float, color: Color) -> void:
	for i in range(-ceili(h)+1,ceili(h)):
		var extent := w*sqrt(1.-i*i/(h*h))
		c.draw_rect(Rect2(at.x-extent,at.y+i,extent*2,1),color)


static func _shadows(c: Control, q: Dictionary, view: Rect2) -> void:
	_oval(c,q.pair.leader+Vector2.UP,10,3.8,Color("11193058"))
	_oval(c,q.pair.pet,q.pet_size.x*.35,3.4,Color("0d2e4b56"))
	var at: Vector2 = q.wild.feet
	if q.mode=="web":
		var root := Vector2(453,maxf(286,view.position.y+3))
		var thread := at-Vector2(0,q.wild_size.y-4)
		c.draw_line(root,thread,Color("24425a98"),2.5)
		c.draw_line(root,thread,Color("edffff"),1)
		_glint(c,root.lerp(thread,fposmod(q.phase/PI,1)),2,FOAM)
	else:
		_oval(c,at,q.wild_size.x*.44,4,Color("17244363"))


static func _hero(c: Control, q: Dictionary) -> void:
	var p: Dictionary = q.pair
	var frame := Rect2(48*p.frame,48*p.facing,48,48)
	c.draw_texture_rect_region(HEROES[q.hero],Rect2(p.leader.round()-Vector2(24,46),Vector2(48,48)),frame)


static func _creature(c: Control, box: Rect2, view: Rect2, form: Dictionary, q: Dictionary, pet: bool) -> void:
	var actor: Dictionary = q.pair if pet else q.wild
	var feet: Vector2 = actor.pet if pet else actor.feet
	var size: Vector2 = q.pet_size if pet else q.wild_size
	var origin := (feet-Vector2(0,actor.lift)).round()
	var flip := -1.0 if actor.right==form.left else 1.0
	var scale := box.size.x/view.size.x
	var face := Vector2((form.eye.x-.5)*size.x*flip,(form.eye.y-1)*size.y)
	var eye := origin+face.rotated(actor.tilt)
	var dir := 1 if actor.right else -1
	var tint: Color = form.accent
	if q.mode in ["swim","bell"] or (q.zone in WATER and form.id in ["ex06","ex07","ex08","tide","ex25"]):
		_ripple(c,feet,size.x,q.phase)
	elif actor.pace>.1 and q.mode not in ["web","fly"]:
		var dust := Color("fff0cb") if q.zone!="rail" else Color("e9f8ff")
		for i in 2:
			var u := fposmod(q.phase*8/TAU+i*.5,1.)
			var p := feet+Vector2(-dir*(size.x*.37+9*u),-1-5*sin(PI*u))
			c.draw_rect(Rect2(p.round(),Vector2(3,1.8)),Color(dust,sin(PI*u)*actor.pace))
	c.draw_set_transform(box.position+(origin-view.position)*scale,actor.tilt,Vector2(flip*scale,scale))
	c.draw_texture_rect(_sprite(form.rare),Rect2(Vector2(-size.x*.5,-size.y),size),false)
	_local(c,box,view)
	if pet:
		var p := origin-Vector2(0,size.y+8-roundf(sin(q.phase*4)))
		for r in [4,3,1]:
			c.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),INK if r==4 else (SEA if r==3 else Color.WHITE))
	else:
		_habit(c,q,eye,dir,tint)


static func _ripple(c: Control, p: Vector2, width: float, phase: float) -> void:
	for j in 2:
		var u := fposmod(phase*4/TAU+j*.5,1.)
		var curve := PackedVector2Array()
		for i in 15:
			var theta := PI*(.04+.92*i/14.)
			curve.append(p+Vector2(cos(theta)*(.43*width+11*u),sin(theta)*(3+3.8*u)))
		c.draw_polyline(curve,Color(FOAM,.84*sin(u*PI)),1.6)


static func _habit(c: Control, q: Dictionary, eye: Vector2, dir: int, tint: Color) -> void:
	var p: Vector2 = q.wild.feet
	var t: float = q.phase
	var a: float = q.wild.rest
	var head := eye+Vector2(dir*5.,0.)
	var side := p+Vector2(dir*q.wild_size.x*.43,-2)
	var light := tint.lerp(Color.WHITE,.46)
	if q.mode=="bell":
		var u := fposmod(t*2/TAU,1.)
		var gem := p-Vector2(0,6+q.wild.lift)
		c.draw_circle(gem,5+12*u,Color(light,.63*sin(u*PI)),false,1.25)
		_glint(c,gem,3*sin(u*PI),FOAM)
	if q.wild.activity in ["吐泡","引光","潜游","拍水","戏水","喷泉","破冰"]:
		for j in 3:
			var u := fposmod(t*3/TAU+j/3.,1.)
			var bubble := head+Vector2(dir*(3+4*sin(u*PI)),-15*u)
			c.draw_circle(bubble,1.5+1.6*u,Color(FOAM,.86*sin(u*PI)),false,1.)
			_glint(c,bubble-Vector2.ONE,1,Color(light,sin(u*PI)))
	if a<.01: return
	match q.wild.activity:
		"觅食":
			for i in 3:
				var stem := Vector2(dir*(i*3+2),-6-3*absf(sin(8*t+i)))
				c.draw_line(side,side+stem,Color("33724a",a),2.7)
				c.draw_line(side+stem*.57,side+stem,Color("ddff84",a),1.7)
		"探砂","拱土","啄木","掘沙","啄果":
			for i in 4:
				var u := fposmod(t*12/TAU+i*.25,1.)
				var at := side+Vector2(dir*(3+12*u),-sin(u*PI)*(6+i))
				c.draw_rect(Rect2(at.round(),Vector2(3,2)),Color("ffe4a1",a*(1-u)))
		"藏食","搬运":
			c.draw_circle(side,4,Color("633f2c",a))
			c.draw_circle(side,3,Color("f3b464",a))
			c.draw_line(side+Vector2.UP*2,side+Vector2(dir*3,-6),Color("aada5d",a),2)
		"蓄电":
			var bolt := PackedVector2Array([head,head+Vector2(dir*7,-6),head+Vector2(dir*5,1),head+Vector2(dir*12,-4)])
			c.draw_polyline(bolt,Color("fff48b",a*(.74+.26*cos(25*t))),2)
		"振翅","鸣唱","滑翔","奏鸣":
			var axis := 0. if dir>0 else PI
			for i in 2:
				c.draw_arc(head,6+i*5+2*sin(t*12),axis-.55,axis+.55,9,Color(light,a),1.5)
		"小憩":
			for i in 2:
				var u := fposmod(t*4/TAU+i*.5,1.)
				var k := head+Vector2(dir*(3+5*u),-14*u)
				c.draw_polyline(PackedVector2Array([k,k+Vector2(4,0),k+Vector2(0,4),k+Vector2(4,4)]),Color(FOAM,a*sin(PI*u)),1.5)
		"暖爪","晒背","引光","理羽","播种","潜伏","转圈":
			for i in 3:
				var u := fposmod(t*5/TAU+i/3.,1.)
				var k := p+Vector2((i-1)*q.wild_size.x*.46,-17*u-4)
				_glint(c,k,1+2*sin(PI*u),Color(light,a*sin(PI*u)))
		"守望","辨向","探头": _glint(c,head+Vector2(dir*3,-6),4*a,Color(light,a))


static func _labels(c: Control, box: Rect2, q: Dictionary) -> void:
	if box.size.x<460 or box.size.y<220: return
	if _legend_font==null:
		_legend_font = SystemFont.new()
		_legend_font.font_names = ["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"]
		_legend_font.font_weight = 700
	var px := minf(box.size.x/896.,box.size.y/504.)
	var font_px := roundi(17*px)
	var baseline := (_legend_font.get_ascent(font_px)-_legend_font.get_descent(font_px))*.5
	for side in 2:
		var pet: bool = (q.base.x<q.origin.x)==(side==0)
		var title: String = "随行" if pet else "野外  ·  "+q.spot
		var w := 88 if pet else 176
		var x := box.position.x+12*px if side==0 else box.end.x-(12+w)*px
		var bg := Rect2(Vector2(x,box.end.y-46*px).round(),Vector2(w,34)*px)
		var pos := bg.position+Vector2(18,17)*px
		var tint := SEA if pet else GOLD
		c.draw_rect(bg.grow_individual(-4,0,-4,0),Color("09293ce5"))
		c.draw_rect(Rect2(bg.position+Vector2(0,4),Vector2(4,bg.size.y-8)),Color("09293ce5"))
		c.draw_rect(Rect2(Vector2(bg.end.x-4,bg.position.y+4),Vector2(4,bg.size.y-8)),Color("09293ce5"))
		if pet:
			c.draw_colored_polygon(PackedVector2Array([pos+Vector2.UP*7*px,pos+Vector2.RIGHT*7*px,pos+Vector2.DOWN*7*px,pos+Vector2.LEFT*7*px]),tint)
		else:
			c.draw_circle(pos+Vector2.DOWN*3*px,4.3*px,tint)
			for i in 3: c.draw_circle(pos+Vector2((i-1)*5,-5+absf(i-1)*2)*px,2*px,tint)
		var text_at := Vector2(bg.position.x+26*px,bg.get_center().y+baseline)
		c.draw_string(_legend_font,text_at.round(),title,HORIZONTAL_ALIGNMENT_CENTER,(w-32)*px,font_px,Color("f5fffb"))

