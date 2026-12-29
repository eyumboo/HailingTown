extends RefCounted
## 岛面与实绘地标的碰撞。风道、起飞位和站点与动态绘制共用脚底坐标。
const Layout := preload("layout.gd")
const Outlines := preload("outlines.gd")
const WIDTH := 86.0
const SOUTH := 35.0
const BRINK := 706.0
const HALF := {"tree":20,"stone":23,"spire":18,"house":65,"shop":13,
	"portal":22,"board":22,"beacon":15,"duel":12,"elite":12,"boss":48,"door":32,"altar":20,"box":14}

class Shelf:
	# 同一行的水平交点两两配对，左右分别闭、开。用像素中心取样，避免射线恰好
	# 命中顶点时在岛内出现只有一个亚像素宽的假空洞。
	var rows: Array[PackedInt32Array] = []
	var bounds: Rect2i

	func _init(xy: Array) -> void:
		var points := PackedVector2Array()
		bounds = Rect2i(xy[0],xy[1],0,0)
		for i in range(0,xy.size(),2):
			var p := Vector2i(xy[i],xy[i+1])
			points.append(p)
			bounds = bounds.expand(p)
		for y in range(bounds.position.y,bounds.end.y):
			var hits := PackedInt32Array()
			var sample_y := y+.5
			var prev := points[-1]
			for end in points:
				if (prev.y<sample_y)!=(end.y<sample_y):
					hits.append(roundi(lerpf(prev.x,end.x,(sample_y-prev.y)/(end.y-prev.y))))
				prev = end
			hits.sort()
			rows.append(hits)

	func contains(p: Vector2) -> bool:
		var row := floori(p.y)-bounds.position.y
		if row<0 or row>=rows.size(): return false
		var hits := rows[row]
		for i in range(1,hits.size(),2):
			if p.x>=hits[i-1] and p.x<hits[i]: return true
		return false


var west: Shelf
var east: Shelf
var islet: Shelf
var props := []
var rift: Vector2
var launch: Vector2
var landing: Vector2
var span: Rect2
var branch: Rect2


static func fixture(id: String, site: Vector2) -> Vector2:
	match id:
		"boss": return site-Vector2(0,58)
		# 箱体在落地点侧面。按住向下可直达互动位，也可沿原路起飞。
		"box": return site+Vector2(31,-19)
		_: return site-Vector2(0,34)


func _init(zone: String) -> void:
	rift = Vector2(Layout.RIFT[zone],Layout.WEST.y)
	launch = Layout.anchor(zone)
	var chest: Vector2 = Layout.SITES[zone].box
	var shape: Dictionary = Outlines.MAPS[zone]
	span = shape.span
	landing = Vector2(chest.x,shape.landing)
	west = Shelf.new(shape.west)
	east = Shelf.new(shape.east)
	islet = Shelf.new(shape.islet)
	for item: Array in shape.props:
		_place(item[0],Vector2(item[1],item[2]),item[3] if item.size()>3 else 0,item[4] if item.size()>4 else 0)
	var edge := launch.y+40
	branch = Rect2(launch.x-SOUTH,edge,SOUTH*2,landing.y-edge)
	for id: String in Layout.SITES[zone]:
		_place(id,fixture(id,Layout.SITES[zone][id]))


func _place(id: String, pos: Vector2, half:=0, back:=0) -> void:
	if not half: half = HALF[id]
	if not back: back = 44 if id=="house" else (18 if id in ["stone","tree","boss","spire"] else 9)
	props.append({"kind":id,"at":pos,"rect":Rect2(pos.x-half,pos.y-back,half*2,back+7)})


func walkable(p: Vector2, open: bool) -> bool:
	if span.has_point(p) or (open and branch.has_point(p)): return true
	if not (west.contains(p) or east.contains(p) or (open and islet.contains(p))): return false
	for prop: Dictionary in props:
		if prop.rect.has_point(p): return false
	return true


func lane(p: Vector2, open: bool) -> Vector2:
	if span.has_point(p): return Vector2.RIGHT
	if open and branch.has_point(p): return Vector2.DOWN
	return Vector2.ZERO
