extends RefCounted
## 同族个体共享普通 art 编号，珍稀外观只读取本只伙伴的标记。
const Catalog = preload("res://art/rare/catalog.gd")
const Roster = preload("res://art/duel/roster.gd")


static func texture(unit:Dictionary) -> Texture2D:
	if unit.get("rare",false):
		return Catalog.get_form(unit.id,unit.get("stage",0)).rare
	return Roster.texture(unit.get("art",unit.id))


static func mark(canvas:CanvasItem, p:Vector2) -> void:
	canvas.draw_circle(p,10,Color("153a51"))
	for axis in [Vector2.UP,Vector2.DOWN]:
		canvas.draw_colored_polygon(PackedVector2Array([p+axis*9,p+Vector2(-6,0),p+Vector2(6,0)]),Color("ffd373"))
	canvas.draw_circle(p,3,Color("fffde1"))
