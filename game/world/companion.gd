extends Node2D
## 只回放主角已通过的脚印。跟随者没有碰撞、门点或遇敌判定。
const Roster = preload("../art/duel/roster.gd")
const Forms = preload("../core/forms.gd")
const Presence := preload("res://world/rare_presence.gd")
const SIZES := {"ember":32,"tide":30,"reed":34,"crag":29,"lamp":26,"oat":37,
	"ray":29,"spark":22,"ex01":29,"ex14":27,"ex16":24,"ex29":29,"ex50":22,
	"ex06":28,"ex07":25,"ex10":31,"ex25":27,"ex31":24,"ex11":25,"ex18":31,
	"ex26":31,"ex38":28,"ex42":23}
const FLY := ["ray","ex16","ex38","ex31"]
const BOUNCE := ["spark","ex07","ex11","ex18","ex25","ex50"]
const SPOTS := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN,
	Vector2(-.8,-.6),Vector2(.8,-.6),Vector2(.8,.6),Vector2(-.8,.6)]
var family := ""
var stage := 0
var art := ""
var body_size := Vector2.ZERO
var trail: Array[Vector2] = []
var distance := 0.0
var spacing := 0.0
var right := true
var reverse := 0.0
var next_turn := .0
var time := 0.0
var stride := .0
var pace := .0
var since_step := .0
var reveal := .0
var settling := false
var rest_checked := false
var tex: Texture2D
var variant := {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide()


static func footprint(id: String, step: int) -> Vector2:
	var sprite := Roster.texture(Forms.art(id,step))
	return _fit(id,step,sprite.get_size())


static func _fit(id: String, step: int, original: Vector2) -> Vector2:
	var max_h := minf(51, float(SIZES.get(id,29)) + step * 7.0)
	var max_w := 43.0+float(step)*9
	return (original * minf(max_w/original.x, max_h/original.y)).round()


func sync(world, lead: Dictionary, enabled: bool, restart := false) -> void:
	if not enabled or lead.is_empty():
		hide()
		trail.clear()
		return
	var level: int = lead.get("stage",0)
	var key := Forms.art(lead.id,level)
	var rare: bool = lead.get("rare",false)
	var was_rare := not variant.is_empty()
	if restart or not visible or key!=art or rare!=was_rare or trail.is_empty():
		family = lead.id
		stage = level
		art = key
		variant = Presence.sprite(family,stage) if rare else {}
		tex = Roster.texture(key) if variant.is_empty() else variant.tex
		body_size = _fit(family,stage,tex.get_size())
		spacing = clampf(25+maxf(body_size.x,body_size.y)*.45,36,53)
		if not variant.is_empty(): spacing = ceilf(spacing)
		_spawn(world)
		show()


func _spawn(world) -> void:
	var feet: Vector2 = world.player.position
	trail.clear()
	reveal = 0.0
	reverse = 0.0
	pace = 0.0
	settling = false
	rest_checked = false
	next_turn = 0
	distance = 0
	# 窄栈桥或门口优先选能连通主角的最远安全点，不跨过墙。
	var best := Vector2.ZERO
	for dir: Vector2 in SPOTS:
		var reach := 0
		for j in range(1,ceili(spacing)+1):
			if not world._can_stand(feet+dir*j): break
			reach = j
		if reach>distance:
			best = dir
			distance = reach
		if reach>=spacing: break
	position = feet+best*distance
	right = position.x<=feet.x
	for i in range(int(distance),-1,-1):
		trail.append(feet+best*i)
	queue_redraw()


func footprint_step(at: Vector2) -> void:
	if not visible or trail.is_empty(): return
	var gap := at.distance_to(trail[-1])
	if gap <= .0001: return
	if gap > 5.0:
		trail.clear()
		return
	settling = false
	rest_checked = false
	distance += gap
	trail.append(at)
	# 队列保留一段路程，走弯道和贴障碍时也经过相同路径。
	var prior := position
	while trail.size()>1:
		var length := trail[0].distance_to(trail[1])
		if distance-length < spacing: break
		distance -= length
		trail.pop_front()
	position = trail[0]
	var moved := position-prior
	if moved.is_zero_approx(): return
	stride += moved.length()*.154
	since_step = 0
	reverse = maxf(0,reverse+(-moved.x if right else moved.x))
	if reverse>=4 and time>=next_turn:
		right = not right
		reverse = 0
		next_turn = time+.22


# 在原路折返的中点停下时，伙伴可能正好被主角挡住。
# 只在脚底之间也是通路时，才缩短折线，沿相同方向小步让开。
func _step_aside(world, delta: float) -> void:
	var feet: Vector2 = world.player.position
	var dir := feet.direction_to(position)
	if not rest_checked:
		rest_checked = true
		var gap := feet.distance_to(position)
		if gap>=spacing*.68: return
		var line: Array[Vector2] = [feet]
		for j in range(1,ceili(gap)):
			var p := feet+dir*j
			if not world._can_stand(p): return
			line.append(p)
		if gap>.001: line.append(position)
		line.reverse()
		trail = line
		distance = gap
		settling = true
	if not settling: return
	if dir.is_zero_approx():
		for side: Vector2 in SPOTS:
			if world._can_stand(feet+side*3):
				dir = side
				break
	var advance := minf(spacing-distance,delta*90)
	while advance>.001:
		var length := minf(1.0,advance)
		var next := position+dir*length
		if dir.is_zero_approx() or not world._can_stand(next):
			settling = false
			return
		trail.push_front(next)
		position = next
		distance += length
		stride += length*.154
		advance -= length
	if distance>=spacing-.001: settling = false


func animate(world, delta: float) -> void:
	if not visible: return
	if trail.is_empty() or trail[-1].distance_squared_to(world.player.position)>16: _spawn(world)
	time += delta
	reveal = minf(1,reveal+delta*5)
	since_step += delta
	if since_step>=.16 and (not rest_checked or settling): _step_aside(world,delta)
	pace = move_toward(pace,1.0 if since_step<=.09 or settling else 0.0,delta*10)
	z_index = world.player.z_index + (1 if position.y>world.player.position.y+1 else 0)
	queue_redraw()


func _draw() -> void:
	if not visible or tex==null: return
	var air := family in FLY or (family=="ex42" and stage>0)
	var jump := family in BOUNCE
	var bob := sin(time*3.4)
	var beat := absf(sin(stride))
	var lift := (6+2.5*bob if air else 0.0) + pace * beat * (7.0 if jump else 2.4)
	var w := body_size.x*.35
	var color := Color("0d2e4b",.32*reveal)
	for row in range(-3,4):
		var extent := w*sqrt(1-pow(row/3.4,2))
		draw_rect(Rect2(-extent,row,extent*2,1),color)
	var flip: bool = right != (family in ["ember","tide"]) if variant.is_empty() else right==variant.left
	var dir := 1.0 if right else -1.0
	var origin := Vector2(0,-roundf(lift))
	draw_set_transform(origin,dir*(.018*bob+.065*pace*sin(stride)),Vector2(-1 if flip else 1,1+.015*bob))
	draw_texture_rect(tex,Rect2(Vector2(-body_size.x*.5,-body_size.y),body_size),false,Color(Color.WHITE,reveal))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if not variant.is_empty() and reveal>.75: Presence.glimmer(self,variant,origin,body_size,time,true)
	if pace>.2 and not air:
		var at := Vector2(-dir*(w+3+beat*4),-1-beat*4)
		draw_rect(Rect2(at,Vector2(2+beat,2)),Color("fff2ce",reveal*pace*.82))
	# 一颗小小的海玻璃菱形，区分同种野生精灵和首发伙伴。
	var p := Vector2(0,-body_size.y-7-lift+roundf(bob))
	for radius in [4,3,1]:
		var tint := Color("125363") if radius==4 else (Color("8affd2") if radius==3 else Color.WHITE)
		draw_colored_polygon(PackedVector2Array([p+Vector2.UP*radius,p+Vector2.RIGHT*radius,
			p+Vector2.DOWN*radius,p+Vector2.LEFT*radius]), Color(tint,reveal))
