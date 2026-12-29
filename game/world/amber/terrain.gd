extends RefCounted
## 复用群岛的像素中心扫描线，避免对每次脚底检测逐条求交。
const Shelf := preload("res://world/sky/terrain.gd").Shelf
const Outlines := preload("outlines.gd")
const Layout := preload("layout.gd")
const WIDTH := {"boss":45,"portal":28,"dial":24,"door":27,"bridge":24,"well":24,"altar":24,
	"board":23,"shop":12,"elite":12,"box":16,"tale":18}
var ground: Shelf
var obstacles: Array[Shelf] = []
var fixtures: Array[Rect2] = []
var memory: Array[Shelf] = []


static func fixture(id: String, site: Vector2) -> Vector2:
	match id:
		"boss": return site-Vector2(0,61)
		"box": return site+Vector2(22,-26)
		"tale": return site+Vector2(-43,-21)
		_: return site-Vector2(0,34)


func _init(zone: String) -> void:
	var shape: Dictionary = Outlines.MAPS[zone]
	ground = Shelf.new(shape.floor)
	for hole: Array in shape.get("holes",[]): obstacles.append(Shelf.new(hole))
	for slab: Array in shape.get("past",[]): memory.append(Shelf.new(slab))
	for id: String in Layout.SITES[zone]:
		var shoe := fixture(id,Layout.SITES[zone][id])
		var width: int = WIDTH[id]
		var back := 19 if id in ["boss","well","bridge","portal","dial"] else 11
		fixtures.append(Rect2(shoe.x-width,shoe.y-back,width*2,back+7))


func walkable(p: Vector2, past: bool) -> bool:
	for obstacle in fixtures:
		if obstacle.has_point(p): return false
	if past:
		for slab in memory:
			if slab.contains(p): return true
	if not ground.contains(p): return false
	for hole in obstacles:
		if hole.contains(p): return false
	return true
