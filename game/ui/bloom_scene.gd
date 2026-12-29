extends RefCounted
## 绘制在宿主 1280 × 720 画布上。地形、首领与交互美术分别加载，互不改变对方的坐标。
const Trip := preload("bloom_trip.gd")
const Art := preload("bloom_symbols.gd")
const Detail := preload("bloom_panel.gd")
const Call := preload("bloom_call.gd")
const Hud := preload("coast_hud.gd")
const Portrait := preload("unit_portrait.gd")
const Forms := preload("res://core/forms.gd")
const PEOPLE := {"a1":preload("res://art/a1.png"),"c2":preload("res://art/c2.png")}
const MAP_ART := "res://world/bloom/scenery.gd"
const ORCHID := "res://art/orchid/actor.gd"
const SHADE := Color("042737e8")
const DEEP := Color("073345")
const WHITE := Color("fffae7")
const GOLD := Color("ffda87")
const MINT := Color("91f4db")
var scenery
var orchid


func _init() -> void:
	if ResourceLoader.exists(MAP_ART): scenery = load(MAP_ART)
	if ResourceLoader.exists(ORCHID): orchid = load(ORCHID)


func draw(c, b: Trip) -> void:
	var m: Dictionary = c.journey.marks
	if scenery != null: scenery.draw_scene(c,b.room,b.clock,m)
	else: c.draw_rect(Rect2(0,0,1280,720),DEEP)
	var song := b.effect == "song"
	if b.room == 1: _leaf_tips(c,b,m)
	if b.room == 2 and m.has("bloom_net"): _returning_tide(c,b)
	_path(c,b)
	var hovered := b.hit_site(b.pointer,m.has("bloom_boss"))
	for site in b.sites:
		if not song or site in ["boss","net"]: _station(c,b,m,site,site == hovered)
	if b.effect in ["left","right"] and b.age < 2.3: _current(c,b)
	if b.effect in ["chest","win"] and b.age < 1.6: _prize(c,b)
	_travelers(c,b)
	if song:
		_whalesong(c,b)
		return
	var near := b.nearest()
	for site in b.sites: _label(c,b,m,site,site == hovered,site == near)
	if b.dialog != "":
		Detail.draw(c,b,m,orchid)
	else:
		_hud(c,b,m,near)


func _travelers(c, b: Trip) -> void:
	var t = c.journey
	var feet := b.pos.round()
	if t.following and not t.party.is_empty() and not b.trail.is_empty():
		var lead: Dictionary = t.party[0]
		var icon: Texture2D
		if lead.get("rare",false): icon = Portrait.texture(lead)
		else: icon = Portrait.Roster.texture(Forms.art(lead.id,lead.get("stage",0)))
		if icon != null:
			var point: Vector2 = b.trail.front().round()
			var size := icon.get_size()
			size = (size * minf(59.0/size.x,51.0/size.y)).round()
			Art.oval(c,point,Vector2(size.x*0.32,5),Color("031c30a0"))
			var r := Rect2((point-Vector2(size.x*0.5,size.y+1)).round(),size)
			if (point.x < feet.x) != (lead.id in ["tide","ember"]) and not lead.get("rare",false):
				r.size.x = -size.x
			c.draw_texture_rect(icon,r,false)
			var pin := point-Vector2(0,size.y+9)
			c.diamond(pin,6,DEEP)
			c.diamond(pin,4,GOLD if lead.get("rare",false) else MINT)
			c.diamond(pin,2,Color.WHITE)
	Art.oval(c,feet,Vector2(22,7),Color("011930a0"))
	Art.halo(c,feet,Vector2(23,7),Color(MINT,0.85),1.5)
	var frame := floori(b.travel/15.0)%4 if b.walking else 0
	var hero: Texture2D = PEOPLE.get(t.hero,PEOPLE.a1)
	c.draw_texture_rect_region(hero,Rect2(feet-Vector2(40,77),Vector2(80,80)),Rect2(48*frame,48*b.look,48,48))


func _path(c, b: Trip) -> void:
	if b.path.is_empty(): return
	var from := b.pos
	var gap := 9.0+fposmod(b.clock*37.0,18.0)
	for to in b.path:
		var d := from.distance_to(to)
		while gap < d:
			var p := from.move_toward(to,gap).round()
			c.diamond(p,4,DEEP)
			c.diamond(p,2,WHITE)
			gap += 18.0
		gap -= d
		from = to
	Art.halo(c,from,Vector2(14,6),WHITE)
	Art.halo(c,from,Vector2(24,12)*(0.85+0.12*sin(b.clock*6)),MINT)


func _station(c, b: Trip, m: Dictionary, site: String, hover: bool) -> void:
	var p: Vector2 = b.sites[site]
	var done := m.has(b.flag(site))
	var open := b.locked(m,site).is_empty()
	var active := open and not done
	var shine := GOLD if active else (MINT if open else Color("a9bcce"))
	var t := b.clock
	if b.effect != "song":
		Art.oval(c,p,Vector2(31,10),Color("041c32ad"))
		Art.halo(c,p,Vector2(30,9),Color(shine,0.85))
	if b.effect != "song" and (hover or (active and site != "start")):
		var f := fposmod(t*0.72,1.0)
		Art.halo(c,p,Vector2(33+f*15,11+f*7),Color(shine,1.0-f),2.0)
	match site:
		"start","next":
			var dy := -1 if site == "next" else 1
			for i in 2:
				var q := p+Vector2(0,-21+dy*(i*10+roundf(2*sin(t*3))))
				var pts := PackedVector2Array([q+Vector2(-13,-dy*4),q+Vector2(0,dy*3),q+Vector2(13,-dy*4)])
				c.draw_polyline(pts,DEEP,8.0)
				c.draw_polyline(pts,shine,4.0)
		"chest": Art.shell(c,p-Vector2(0,3),1.15,done)
		"left","right":
			if b.room == 0:
				Art.sluice(c,p-Vector2(0,16),1.28,(1 if site == "left" else 3) if done else 2,done)
			else: Art.spore(c,p,1.07,t,done)
		"elite":
			if done:
				Art.badge(c,p-Vector2(0,27),1.15,true)
			else:
				for i in 3:
					var at := p+Vector2((i-1)*48,-28 if i == 1 else -21)
					Art.oval(c,at+Vector2(0,20),Vector2(22,6),Color("03293c93"))
					Detail.guardian(c,i,at,63 if i == 1 else 53)
		"net":
			var height := smoothstep(0.4,2.8,b.age) if b.effect == "song" and not b.replay else float(done)
			Art.eggs(c,p+b.POOL*height,1.3,t,height)
		"boss":
			var box := b.actor_box(done)
			box.position.y += roundf(3.0*sin(2.2*t))
			Art.oval(c,Vector2(box.get_center().x,p.y-9),Vector2(86,17),Color("041c325a"))
			if orchid != null: orchid.draw_fit(c,box)
			else: Art.spore(c,p,3.1,t,done)


func _label(c, b: Trip, m: Dictionary, site: String, hover: bool, near: bool) -> void:
	var text := b.title(m,site)
	if site == "start" and b.room > 0: text = "上一层"
	var box := b.label_box(site)
	var blocked := not b.locked(m,site).is_empty()
	var done := m.has(b.flag(site))
	if site == "boss" and m.has("bloom_net"): done = m.has("bloom_hard")
	var tint := Color("b7c5d1") if blocked else (MINT if done else GOLD)
	if site == "start": tint = MINT
	if hover or near: c.plaque(box.grow(2),WHITE if hover else tint,7)
	c.plaque(box,SHADE,6)
	var p := box.get_center()-Vector2(47,0)
	if blocked:
		c.draw_arc(p-Vector2(0,1),4,PI,TAU,8,tint,2)
		c.draw_rect(Rect2(p-Vector2(6,1),Vector2(12,8)),tint)
		c.draw_rect(Rect2(p+Vector2(-1,1),Vector2(2,4)),DEEP)
	elif done:
		c.draw_polyline(PackedVector2Array([p-Vector2(6,0),p+Vector2(-1,4),p+Vector2(7,-5)]),tint,3.0)
	else:
		c.diamond(p,6,tint)
		c.diamond(p,3,Color.WHITE)
	c.caption(text,box.get_center()+Vector2(9,-1),16,WHITE if hover or near else tint)


func _join(b: Trip) -> Vector2:
	# 两片卷叶合在上方的细桥处，不在呼吸井的空洞上画出可走的假路。
	return b.sites.next.lerp(b.sites.elite,0.27)


func _leaf_tips(c, b: Trip, m: Dictionary) -> void:
	var middle := _join(b)
	for site in ["left","right"]:
		var side := -1 if site == "left" else 1
		var p := middle + Vector2(side*111,20)
		var k := smoothstep(0.65,1.9,b.age) if b.effect == site else float(m.has(b.flag(site)))
		var tip := p.lerp(middle+Vector2(-side*4,0),0.12+k*0.88)
		for i in 6:
			var base := p.lerp(tip,i/6.0)
			var sprout := p.lerp(tip,(i+1)/6.0)
			var arch := 13.0*sin((i+0.5)*PI/6)
			var span := 0.3+0.7*k
			base.y -= arch*span
			sprout.y -= arch*span
			for j in [-1,1]:
				Art.leaf(c,base,sprout+Vector2(-side*7,j*(10+arch*0.8))*span,4+6*span,MINT if i%2 else Art.LEAF)
			c.draw_line(base,sprout,DEEP,5)
			c.draw_line(base,sprout,GOLD,2)
		Art.pearl(c,tip,6,GOLD if k < 1.0 else MINT)
		if k < 1.0: continue
		for j in 6:
			var f := fposmod(b.clock*0.37+j/6.0,1.0)
			c.star(p.lerp(tip,f)+Vector2(0,sin(j*67+b.clock*2.5)*8-9),3,WHITE)


func _returning_tide(c, b: Trip) -> void:
	var lift := smoothstep(0,1.9,b.age) if b.effect == "song" and not b.replay else 1.0
	var p: Vector2 = b.sites.net+b.POOL*lift
	if lift < 0.06: return
	Art.oval(c,p,Vector2(88,31)*lift,Color("54ffde37"))
	for i in 3:
		var t := fposmod(b.clock*0.44+i/3.0,1.0)
		Art.halo(c,p,Vector2(56+73*t,18+32*t)*lift,Color(MINT,0.82*(1-t)),2.0)
	for i in 22:
		var u := fposmod(b.clock*0.31+i*0.23,1.0)
		var q := p+Vector2(sin(i*31.1+b.clock*1.4)*88,-129*u)
		c.draw_arc(q,2+3*sin(i*5.83)*sin(i*5.83),0.0,TAU,9,Color(MINT,(1-u)*lift),1.5)


func _current(c, b: Trip) -> void:
	var p: Vector2 = b.sites[b.effect]
	var q: Vector2 = b.sites.next if b.room == 0 else _join(b)
	var color := MINT if b.room == 0 else GOLD
	for i in 33:
		var d := (b.age-0.028*i)/1.31
		if d <= 0.0 or d >= 1.0: continue
		var a := p.lerp(q,d)+Vector2(sin(i*5.8)*17,-sin(PI*d)*(77+24*sin(i*13.0))-13)
		c.draw_circle(a,6,Color(color,0.25))
		c.star(a,4 if i%3 == 0 else 2,color)
		c.diamond(a,2,WHITE)


func _prize(c, b: Trip) -> void:
	var p: Vector2 = b.sites.chest if b.effect == "chest" else b.pos
	for i in 28:
		var k := b.age/1.6
		var q := p+Vector2(sin(i*42.5)*k*83,-k*(99+51*cos(i*31.8))-16)
		c.star(q,2+i%4,Color(GOLD if i%2 else MINT,1.0-k))


func _hud(c, b: Trip, m: Dictionary, near: String) -> void:
	var header := Rect2(20,16,308,56)
	c.plaque(header.grow(2),Color("74d8cbae"),10)
	c.plaque(header,SHADE,10)
	c.caption("巨兽腹地",Vector2(71,43),17,MINT)
	c.draw_rect(Rect2(121,30,2,28),Color("92dcca80"))
	c.caption(b.ROOMS[b.room],Vector2(190,43),21,WHITE)
	for i in 3:
		var at := Vector2(265+i*21,44)
		c.diamond(at,8,GOLD if b.room == i else Color("48787b"))
		c.diamond(at,4,WHITE if i <= b.room else DEEP)
	for row in [[b.PARTY,"P","队伍"],[b.BAG,"I","背包"],[b.EXIT,"Esc","离开"]]:
		Hud.frame(c,row[0],Hud.GLASS if row[0].has_point(b.pointer) else Hud.IVORY)
		Hud.key(c,row[1],row[2],row[0].get_center(),false,17)
	var foot := Rect2(22,636,927,60)
	c.plaque(foot.grow(2),Color("74d8cbae"),11)
	c.plaque(foot,SHADE,11)
	var tip := b.message if b.time_left > 0.0 else b.objective(m)
	var font: Font = c.heavy
	var px := 19
	while px > 15 and font.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > 560.0: px -= 1
	c.diamond(Vector2(50,666),8,GOLD)
	c.diamond(Vector2(50,666),4,WHITE)
	c.caption(tip,Vector2(72+font.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*0.5,665),px,WHITE)
	c.draw_rect(Rect2(651,651,2,30),Color("92dcca80"))
	c.caption("WASD 移动  ·  点地标寻路",Vector2(800,665),17,MINT)
	var action := b.title(m,near) if near != "" else "走近后互动"
	Hud.frame(c,b.USE,Hud.GLASS if b.USE.has_point(b.pointer) else Hud.IVORY)
	Hud.key(c,"Enter",action,b.USE.get_center(),near != "",18)
	if b.effect == "enter" and b.age < 0.32:
		c.draw_rect(Rect2(0,0,1280,720),Color(DEEP,0.55*(1.0-b.age/0.32)))


func _whalesong(c, b: Trip) -> void:
	var p: Vector2 = b.sites.net+b.POOL
	for i in 3:
		var k: float = (b.age-Call.START[i])/Call.DURATION[i]
		if k <= 0.0 or k >= 1.0: continue
		for j in 3:
			var v := k-j*0.08
			if v <= 0.0: continue
			Art.halo(c,p,Vector2(74+v*(1040 if i == 2 else 410),23+v*305),Color(WHITE if j == 0 else MINT,(1-k)*0.8),3.0-j*0.6)
	var third := b.age >= Call.START[2]
	c.plaque(Rect2(274,562,732,122),SHADE,13)
	var first := "潮水还在轻轻托着这窝卵。" if b.replay else "旧网松开了，潮水正托起这窝卵。"
	var last := "双生兰的花须也在轻轻打拍子。" if b.replay else "伙伴体力已恢复  ·  悬蜜双生兰的挑战已开放"
	c.caption("第三声，终于越过礁岸。" if third else first,Vector2(640,609),26,GOLD)
	c.caption(last if third else "第一声从脚下传来。第二声，穿过了那座叶桥。",Vector2(640,648),19,WHITE)
	for i in 3: c.diamond(Vector2(611+i*29,576),7 if b.age >= Call.START[i] else 4,MINT if b.age >= Call.START[i] else DEEP)
	Hud.frame(c,b.EXIT)
	Hud.key(c,"Esc","略过",b.EXIT.get_center(),false,17)
