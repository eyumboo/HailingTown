extends "res://world/wilderness.gd"
## 琥珀沙海。沿用明雷、静观、捕捉和伙伴行走。时相和机关由旅行层写入 flags。
const Layout := preload("layout.gd")
const Terrain := preload("terrain.gd")
const Ecology := preload("ecology.gd")
const Scenery := preload("scenery.gd")
const Atlas := preload("res://art/tidal/atlas.gd")
var zone: String
var sites: Dictionary
var flags := {}
var terrain: Terrain


func _init(region := "sands") -> void:
	zone=region
	sites=Layout.SITES[zone]
	terrain=Terrain.new(zone)
	_setup(Scenery.Backdrop.path(zone),Layout.NESTS[zone])


func _ready() -> void:
	ground_texture=Scenery.setup(zone)


func spawn_position() -> Vector2:
	return Layout.SPAWN[zone]


func past() -> bool:
	return Layout.past(zone,flags)


func can_walk(p: Vector2) -> bool:
	return terrain.walkable(p,past() or (zone=="sunken" and flags.has("amber_bridge")))


func area_at(p: Vector2) -> String:
	var place:=_habitat_at(p)
	if not place.is_empty(): return place
	for id: String in sites:
		if p.distance_to(sites[id])<62.: return Scenery.title(zone,id)
	return Layout.NAMES[zone]


func landmarks() -> Array:
	var out: Array=[]
	for id: String in sites:
		var tag:="完成" if Layout.done(zone,id,flags) else "互动"
		if id=="dial": tag="过去" if past() else "现世"
		if id=="tale": tag="列传"
		out.append({"site":id,"pos":sites[id],"title":Scenery.title(zone,id),"tag":tag})
	out.append_array(super.landmarks())
	return out


func behavior(id: String) -> String:
	if Species.is_scarce(zone,id): return "好奇"
	if id in ["sun01","sun03","sun05","sun06","sun07","sun08","sun11"]: return "悠闲"
	return super.behavior(id)


func _wander(id: String) -> Vector2:
	return Ecology.route(id,_route_clock(id))


func _draw_habitat() -> void:
	Scenery.paint(self,zone,flags,_clock,_last_feet)


func _draw_creature(id: String, at: Vector2) -> void:
	var rare: Dictionary=_rare.visible.get(id,{})
	var tex: Texture2D
	var left: bool
	if rare.is_empty():
		tex=Atlas.texture(id,0)
		left=Atlas.left(id,0)
	else:
		rare.theme=Ecology.THEMES[id]
		Presence.ground(self,rare,_nests[id],_clock)
		tex=rare.tex
		left=rare.left
	if tex==null: return
	var size:=tex.get_size()
	size=(size*minf(43./size.y,55./size.x)).round()
	var facing: bool=_facing_right.get(id,false)
	var rest: String=_motion[id].activity if _motion.has(id) else ""
	var age: float=_clock-_motion[id].rest_started if not rest.is_empty() else 0.
	var rise:=Ecology.rise(id,_route_clock(id)) if rest.is_empty() else 0.
	var tilt:=.05*sin(age*3.) if not rest.is_empty() else 0.
	_shadow(at,size.x*.39)
	var origin:=_biology.paint(self,id,tex,at,size,-1. if left==facing else 1.,rise,tilt,rest,age)
	if not rare.is_empty(): Presence.glimmer(self,rare,origin,size,_clock,false,true)
	if Species.is_scarce(zone,id):
		_glint(origin+Vector2(size.x*.55,-size.y+3),3,Color("fff795"))
