extends RefCounted
## 只管理栖息点的静观进度。冷却计时、个体位置和战斗接触仍归野区。
const Habitats := preload("res://core/habitats.gd")
const RANGE := 150.0
const REVEAL_TIME := 1.0
const LEAVE := 236.0
const HOLD_RADIUS := 0.35
const INK := Color("163646")
const MINT := Color("96ffdc")
const GOLD := Color("ffdb75")
const FOAM := Color("dafffb")
const LEAF := Color("c5f674")
const EARTH := Color("854731")
const CORAL := Color("ff7760")

var spots: Dictionary[String, Vector2] = {}
var visible := {}
var elapsed := {}
var nearest := ""
var _origin := Vector2.INF
var _feet := Vector2.INF
var _font := SystemFont.new()


func _init(nests: Dictionary, region: String = "") -> void:
	_font.font_names = ["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "SimHei"]
	_font.font_weight = 700
	for id: String in nests:
		if Habitats.trace_in(id,region if region!="" else Habitats.zone(id)): spots[id] = nests[id]


func reset(land) -> void:
	for id in visible: land._reset_creature(id)
	visible.clear()
	elapsed.clear()
	nearest = ""
	_origin = Vector2.INF


func update(land, feet: Vector2, dt: float) -> void:
	var still := _origin==Vector2.INF or feet.distance_squared_to(_origin) <= HOLD_RADIUS * HOLD_RADIUS
	if not still or _origin==Vector2.INF: _origin = feet
	_feet = feet
	nearest = ""
	var best := RANGE * RANGE
	for id in spots:
		var d := feet.distance_squared_to(spots[id])
		if land.hidden_for.has(id) or d > LEAVE * LEAVE:
			if visible.erase(id): land._reset_creature(id)
			elapsed.erase(id)
			continue
		if visible.has(id): continue
		if d > RANGE * RANGE:
			elapsed.erase(id)
			continue
		var seconds: float = elapsed.get(id,0.0) + dt if still else 0.0
		if seconds >= REVEAL_TIME - 0.00001:
			visible[id] = land._clock
			elapsed.erase(id)
			land._emerge(id, feet)
			continue
		elapsed[id] = seconds
		if d < best or nearest.is_empty():
			nearest = id
			best = d


func draw(land, id: String) -> void:
	var at: Vector2 = spots[id]
	var t: float = land._clock + at.x*.013
	var pulse := sin(t*3.4)
	var active := elapsed.has(id)
	land._shadow(at,16)
	land.draw_set_transform(at,0,Vector2.ONE)
	_sign(land,id,t)
	land.draw_set_transform_matrix(Transform2D.IDENTITY)
	var mark := at+Vector2(0,-21-roundf(pulse*1.5))
	# 双色问号跟随足迹。静观范围内有多个足迹时，各自显示进度环。
	land.draw_circle(mark,8,INK)
	land.draw_arc(mark,7,0,TAU,20,MINT if active else GOLD,1.5)
	if active:
		var ratio: float = elapsed[id]/REVEAL_TIME
		land.draw_arc(mark,10,-PI/2,TAU-PI/2,30,Color("18374bd5"),2.5)
		if ratio>0: land.draw_arc(mark,10,-PI/2,ratio*TAU-PI/2,30,MINT,2)
	land.draw_polyline(PackedVector2Array([mark+Vector2(-2,-2),mark+Vector2(-2,-3),
		mark+Vector2(2,-3),mark,mark+Vector2(0,1)]),Color("fff3c3"),2)
	land.draw_rect(Rect2(mark+Vector2(-1,3),Vector2(2,2)),GOLD)
	land._glint(at+Vector2(12,-6-pulse*3),2,Color("fffcd2",.7+.3*pulse))


func draw_hint(land) -> void:
	if nearest.is_empty(): return
	var at := spots[nearest]
	var ratio: float = elapsed[nearest]/REVEAL_TIME
	var center := at - Vector2(0,46)
	# 贴近主角或顶端 HUD 时改在地面下方提示。地图为二倍缩放，字按屏幕像素绘制。
	var screen: Transform2D = land.get_global_transform_with_canvas()
	var top := (screen*center).y
	var above := Rect2(_feet-Vector2(21,57),Vector2(42,64))
	if top < 156 or above.intersects(Rect2(center-Vector2(39,11),Vector2(78,22))):
		center = at + Vector2(0,21)
	if above.intersects(Rect2(center-Vector2(39,11),Vector2(78,22))):
		center.y = _feet.y+20
	var caption := "停步观察 1 秒" if ratio<=0 else "静观中…"
	land.draw_set_transform(center,0,Vector2(.5,.5))
	land.draw_rect(Rect2(-77,-21,154,43),INK)
	land.draw_rect(Rect2(-75,-19,150,39),MINT,false,2)
	land.draw_string(_font,Vector2(-70,6),caption,HORIZONTAL_ALIGNMENT_CENTER,140,18,Color("fff9de"))
	land.draw_rect(Rect2(-66,11,132,4),Color("346676"))
	land.draw_rect(Rect2(-66,11,roundf(132*ratio),4),GOLD)
	land.draw_set_transform_matrix(Transform2D.IDENTITY)


func draw_reveal(land,id: String,at: Vector2) -> void:
	var age: float = land._clock-visible[id]
	if age>.62: return
	var a := age/.62
	for side in [-1,1]:
		var q := at+Vector2(side*(14+13*a),-5-30*a)
		land._glint(q,3,Color(MINT,1-a))
		land._glint(q+Vector2(side*6,10),2,Color(GOLD,1-a))


# 与图鉴的线索相呼应，不在痕迹阶段显示名字或精灵轮廓。
func _sign(c,id: String,t: float) -> void:
	var sway := roundf(2*sin(t*3))
	match id:
		"ex05":
			c.draw_rect(Rect2(-8,-6,16,8),EARTH)
			c.draw_rect(Rect2(-6,-7,12,7),INK)
			for x in [-4,2]: c.draw_rect(Rect2(x,-7,2,4),CORAL)
		"ex35":
			for x in [-9,0,9]:
				c.draw_rect(Rect2(x-4,-2,8,3),EARTH)
				c.draw_rect(Rect2(x-3,-5,6,4),GOLD)
				c.draw_rect(Rect2(x-1,-7,2,2),Color("fff9c6"))
		"ex37":
			for i in 6:
				var p := Vector2.from_angle(i*TAU/6)*Vector2(9,4)
				c.draw_line(p,p+Vector2(sway,-4),LEAF,3)
			c.draw_circle(Vector2.ZERO,3,GOLD)
		"ex20","ex47","ex33","ex12":
			if id=="ex47": c.draw_line(Vector2(-12,2),Vector2(12,-2),GOLD,2)
			for j in 4:
				var q := Vector2(j*6-9,2-j)
				if id in ["ex47","ex33"]:
					for side in [-1,1]:
						var p := q+Vector2(0,side*3)
						c.draw_rect(Rect2(p-Vector2(2,1),Vector2(4,3)),EARTH)
						c.draw_rect(Rect2(p-Vector2.ONE,Vector2(2,2)),GOLD)
				else:
					c.draw_circle(q,3,EARTH)
					c.draw_circle(q,1.6,GOLD if id=="ex20" else LEAF)
					if id=="ex12": c.draw_line(q,q+Vector2(sway,-5),LEAF,2)
		"ex34","ex39":
			c.draw_rect(Rect2(-8,-1,16,3),EARTH)
			if id=="ex39":
				var tip := Vector2(sway*3,-10)
				c.draw_line(Vector2.ZERO,tip,INK,4)
				c.draw_line(Vector2.ZERO,tip,GOLD,2)
			else:
				for x in [-6,0,6]: c.draw_line(Vector2(x,0),Vector2(x+sway,-7),GOLD,2)
		"ex03","ex48":
			for i in 3:
				var a := fposmod(t*.7+i/3.0,1)
				var p := Vector2(7*(i-1),1-10*a)
				c.draw_circle(p,4,Color("2589a3"))
				c.draw_arc(p,4,0,TAU,12,FOAM,1.5)
				c.draw_circle(p,1.5,GOLD if id=="ex48" else FOAM)
		"ex09","ex21","ex22":
			var p := Vector2(sway,-4)
			c.draw_arc(Vector2.ZERO,11,0,PI,16,FOAM,1.5)
			c.draw_line(Vector2(-6,0),p+Vector2(6,0),FOAM if id=="ex22" else LEAF,6)
			if id!="ex09": c.draw_arc(p,3,0,TAU,12,Color("53afdb"),2)
		"ex28":
			for side in [-1,1]:
				var p := Vector2(side*(6+sway),-3)
				c.draw_rect(Rect2(p-Vector2.ONE*3,Vector2(7,6)),FOAM)
				c.draw_rect(Rect2(p-Vector2(3,2),Vector2(7,2)),Color("699fd8"))
		"ex46","ex13":
			c.draw_line(Vector2(-11,0),Vector2(10,-4),EARTH,6)
			if id=="ex46":
				c.draw_circle(Vector2(0,-2),3,INK)
				if fposmod(t,2)<1.2 and fposmod(t,.3)<.15: c._glint(Vector2(4,-6),2,GOLD)
			else:
				for x in [-6,2,7]: c.draw_arc(Vector2(x,-3),4,-1,PI+.7,10,LEAF,2)
		"ex49","ex15":
			c.draw_line(Vector2(-10,0),Vector2(sway,-5),LEAF,4)
			c.draw_line(Vector2(10,0),Vector2(sway,-5),LEAF,4)
			if id=="ex49": c.draw_line(Vector2(sway,-5),Vector2(-sway,-12),CORAL,2)
			else: c.draw_circle(Vector2(sway,-6),4,Color("ffb4bb"))
		"ex32":
			c.draw_line(Vector2(-12,0),Vector2(5,0),FOAM,2)
			c.draw_circle(Vector2(5+sway,-3),5,LEAF)
		"ex41":
			c.draw_circle(Vector2(sway,-4),6,GOLD)
			c.draw_circle(Vector2(sway+2,-6),5,INK)
