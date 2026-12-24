extends Node2D
## 滨海草原。碰撞与相遇均按地图原始像素和脚底定位。

const Outline = preload("res://world/town.gd").Outline
const Roster = preload("res://art/duel/roster.gd")
const Species = preload("res://battle/species.gd")
const GROUND := preload("res://world/meadow.png")
const EXIT := Vector2(51,437)
const NESTS := {
	"reed":Vector2(1126,236), "crag":Vector2(1246,756),"lamp":Vector2(333,441),
	"oat":Vector2(597,242),"ray":Vector2(480,662),"spark":Vector2(880,430),
}
const SIZES := {"reed":54,"crag":45,"lamp":34,"oat":48,"ray":41,"spark":31}
var positions: Dictionary = NESTS.duplicate()
var hidden_for: Dictionary
var _face_right := {}
var _clock := 0.0
var _ground := Outline.new([
	9,422, 97,405, 135,307, 112,282, 131,253, 188,228, 278,221, 334,181,
	456,154, 476,95, 567,88, 646,70, 760,103, 892,96, 979,118, 1098,87,
	1223,87, 1293,115, 1231,214, 1298,218, 1322,235, 1420,251, 1426,286,
	1364,317, 1424,357, 1394,438, 1373,469, 1393,526, 1377,555, 1284,594,
	1247,623, 1264,664, 1340,638, 1384,644, 1320,728, 1338,759, 1489,776,
	1518,785, 1444,783, 1393,805, 1343,831, 1222,816, 1152,841, 1059,884,
	923,861, 837,866, 702,899, 539,890, 364,875, 287,866, 217,843, 113,825,
	60,818, 11,765, 12,524, 90,478, 9,459])
var _blocks := [
	Outline.new([33,615, 101,554, 224,528, 267,554, 264,598, 326,600, 316,621, 231,622, 157,655, 61,634]),
	Outline.new([147,730, 171,702, 247,686, 309,720, 291,758, 224,777, 174,754]),
	Outline.new([340,812, 366,786, 424,744, 512,721, 540,745, 490,779, 393,817]),
	Outline.new([1040,768,1119,740,1128,774,1040,806]),
	Outline.new([1284,323,1360,299,1363,321,1288,350]),
	Outline.new([1265,610,1396,579,1397,611,1262,647]),
	Outline.new([75,703,128,682,147,698,92,726]),
]


func spawn_position() -> Vector2:
	return Vector2(130,440)


func can_walk(at: Vector2) -> bool:
	if not _ground.contains(at): return false
	for block in _blocks:
		if block.contains(at): return false
	return true


func area_at(at: Vector2) -> String:
	if at.y >= 675: return "白沙海岸" if at.x > 600 else "潮池浅滩"
	if at.x > 1012 and at.y < 344: return "风车丘"
	if at.y < 318: return "盐穗坡"
	if at.x < 230: return "西侧小径"
	return "滨海草原"


func landmarks() -> Array:
	var points := [{"pos":EXIT,"title":"回海铃镇"}]
	for id in Species.WILD:
		points.append({"pos":NESTS[id],"title":Species.DATA[id][0],"species":id})
	return points


func _destination(id: String, t: float) -> Vector2:
	var offset := Vector2.ZERO
	match id:
		"reed": # 觅食时迈几步再停下
			offset = Vector2(roundf(sin(t*0.6)*5)*9 + 6*sin(t*1.1),sin(t*0.88)*24)
		"crag": offset = Vector2(sin(t*1.18)*54,sin(t*2.36)*7)
		"lamp": offset = Vector2(sin(t*0.46)*42,8*sin(t*0.84))
		"oat": offset = Vector2(cos(t*0.39)*61,sin(t*0.53)*31)
		"ray": offset = Vector2(cos(t*0.79)*97,sin(t*1.58)*35)
		"spark":
			var step := floorf(t/1.65)
			var jump := smoothstep(0.05,0.47,fmod(t,1.65))
			offset = Vector2(sin(step*2.1)*54,cos(step*2.1)*29).lerp(Vector2(sin((step+1)*2.1)*54,cos((step+1)*2.1)*29),jump)
	return NESTS[id]+offset


func advance(delta: float, feet: Vector2, allow_encounter: bool) -> String:
	_clock += delta
	var contact := ""
	for id in Species.WILD:
		if hidden_for.has(id):
			hidden_for[id] -= delta
			if hidden_for[id] <= 0 and feet.distance_to(NESTS[id]) > 115:
				hidden_for.erase(id)
			else: continue
		var previous: Vector2 = positions[id]
		var next := _destination(id,_clock)
		if id == "reed": next = previous.move_toward(next,delta*46)
		if can_walk(next):
			if absf(next.x-previous.x) > 0.005: _face_right[id] = next.x>previous.x
			positions[id] = next
		if allow_encounter and feet.distance_to(positions[id]) < 25: contact = id
	queue_redraw()
	return contact


func _draw() -> void:
	draw_texture(GROUND,Vector2.ZERO)
	for i in 20:
		var t := _clock*0.6+i*0.618
		var spot := Vector2(21+(i*137)%1477,930+(i*37)%85)
		var glow := maxf(0,sin(TAU*t))
		draw_rect(Rect2(spot,Vector2(2+glow*11,2)),Color(1,1,0.83,0.84*glow))
	for i in 34:
		var spot := Vector2(fposmod(i*283+_clock*28,1400),144+i*53%618+sin(_clock*2+i)*9)
		draw_rect(Rect2(spot,Vector2(4,2)),Color(1,1,0.7,0.56))
	for id in Species.WILD:
		if hidden_for.has(id): continue
		var p: Vector2 = positions[id].round()
		var tex := Roster.texture(id)
		var size := (tex.get_size()*float(SIZES[id])/tex.get_height()).round()
		var rise := 0.0
		match id:
			"ray": rise = 12+sin(_clock*3)*5
			"spark": rise = 22*sin(PI*smoothstep(0.05,0.47,fmod(_clock,1.65)))
			"reed": rise = maxf(0,sin(_clock*6))*2
			"crag": rise = absf(sin(_clock*9))*2
			"oat": rise = maxf(0,sin(_clock*4))*1.5
		draw_set_transform(p,0,Vector2(size.x*0.44,4))
		draw_circle(Vector2.ZERO,1,Color("17244363"))
		draw_set_transform(p-Vector2(0,roundf(rise)),0,Vector2(-1 if _face_right.get(id,false) else 1,1))
		draw_texture_rect(tex,Rect2(Vector2(-size.x/2,-size.y),size),false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
