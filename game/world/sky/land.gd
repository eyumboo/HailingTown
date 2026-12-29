extends "res://world/wilderness.gd"
## 浮空群岛。普通明雷、刷新和捕捉沿用旧野区，风路只读本区风标。
const Layout := preload("layout.gd")
const Terrain := preload("terrain.gd")
const Ecology := preload("ecology.gd")
const Scenery := preload("scenery.gd")
const Atlas := preload("res://art/stratus/atlas.gd")
var zone: String
var sites: Dictionary
var flags := {}
var terrain: Terrain
var _scenery := Scenery.new()


func _init(region := "skydock") -> void:
	zone = region
	sites = Layout.SITES[zone]
	terrain = Terrain.new(zone)
	_setup(Scenery.Backdrop.path(zone),Layout.NESTS[zone])


func _ready() -> void:
	ground_texture = _scenery.setup(zone,terrain)


func spawn_position() -> Vector2:
	return Layout.SPAWN[zone]


func wind_open() -> bool:
	return Layout.wind_open(zone,flags)


func can_walk(p: Vector2) -> bool:
	return terrain.walkable(p,wind_open())


func gliding(p: Vector2) -> bool:
	return terrain.lane(p,wind_open())!=Vector2.ZERO


func lift_at(p: Vector2) -> float:
	var axis := terrain.lane(p,wind_open())
	if axis.is_zero_approx(): return 0.0
	var rect := terrain.span if axis==Vector2.RIGHT else terrain.branch
	var edge := minf((p-rect.position).dot(axis),(rect.end-p).dot(axis))
	return smoothstep(0,29,edge)


func wind_speed(p: Vector2, heading: Vector2) -> float:
	# 两岸起飞与落地平滑变速。顺风加速，横移只用步行速度，松手悬停。
	var axis := terrain.lane(p,wind_open())
	if axis.is_zero_approx(): return 1.0
	return 1.0+.46*lift_at(p)*absf(heading.dot(axis))


func area_at(p: Vector2) -> String:
	if terrain.span.has_point(p): return "双向风廊"
	if wind_open() and (terrain.branch.has_point(p) or p.y>=terrain.landing.y):
		return "拾羽台" if p.y>=terrain.landing.y else "金羽风路"
	var patch := _habitat_at(p)
	if not patch.is_empty(): return patch
	return Layout.NAMES[zone]


func landmarks() -> Array:
	var out := []
	for id: String in sites:
		var tag := "完成" if Layout.done(zone,id,flags) else "互动"
		if id=="box" and not wind_open(): tag = "风标"
		out.append({"site":id,"pos":sites[id],"title":Scenery.TITLES[id],"tag":tag})
	out.append_array(super.landmarks())
	return out


func behavior(id: String) -> String:
	if Species.is_scarce(zone,id): return "好奇"
	return "悠闲" if id in ["sky02","sky03","sky05","sky08","sky10","sky12","sky13","sky15","sky19","bud01","bud06","bud10"] else "胆小"


func _wander(id: String) -> Vector2:
	return Ecology.route(id,_route_clock(id))


func _draw() -> void:
	draw_texture_rect(ground_texture,MAP,false)
	_scenery.paint(self,flags,_clock,_last_feet)
	for id: String in _nests:
		if is_present(id): _draw_creature(id,positions[id].round())


func _draw_creature(id: String, at: Vector2) -> void:
	var rare: Dictionary = _rare.visible.get(id,{})
	var texture: Texture2D
	var left := true
	if not rare.is_empty():
		rare.theme = Ecology.THEMES[Ecology.element(id)]
		Presence.ground(self,rare,_nests[id],_clock)
		texture = rare.tex
		left = rare.left
	else:
		texture = Atlas.texture(id,0)
		left = Atlas.left(id,0)
	if texture==null: return
	var right: bool = _facing_right.get(id,false)
	var rest: String = _motion[id].activity if _motion.has(id) else ""
	var rise := Ecology.lift(id,_route_clock(id),not rest.is_empty())
	var size := Ecology.field_size(texture.get_size())
	_shadow(at,size.x*.39)
	var tilt := .04*sin(3*_clock) if not rest.is_empty() else 0.0
	var age := _clock-_motion[id].rest_started if not rest.is_empty() else 0.0
	var origin := _biology.paint(self,id,texture,at,size,-1 if left==right else 1,rise,tilt,rest,age)
	if not rare.is_empty(): Presence.glimmer(self,rare,origin,size,_clock,false,true)
	if Species.is_scarce(zone,id):
		_glint(origin+Vector2(size.x*.55,-size.y+3),3,Color("fff795"))
