extends "res://ui/station_skin.gd"
## 战斗表现只读规则快照。行动在规则层一次结算，画面在命中时切换血量。

const Runner = preload("res://battle/runner.gd")
const Roster = preload("res://art/duel/roster.gd")
const Fx = preload("res://battle/fx.gd")
const PIER := preload("res://ui/pier.png")
const HILLS := preload("res://ui/hills.png")
const FEET := [Vector2(298, 464), Vector2(976, 427)]
const HEIGHT := {"ember":239,"tide":246,"bud":246,"kiln":210,
	"reed":248,"crag":224,"lamp":175,"oat":205,"ray":205,"spark":161}
const IMPACT := Fx.HIT
const REPLACE := 0.74

var runner := Runner.new()
var state: Dictionary
var clock := 0.0


func _visible_slot(side: int) -> int:
	if runner.phase == "action":
		var swap_at := REPLACE if runner.event.ko else IMPACT
		if runner.progress < swap_at:
			return runner.before.active[side]
	return state.active[side]


func _visible_unit(side: int) -> Dictionary:
	if runner.phase == "action" and runner.progress < IMPACT:
		return runner.before.teams[side][runner.before.active[side]]
	return state.teams[side][_visible_slot(side)]


func _display_hp(side: int, slot: int) -> int:
	var hp: int = state.teams[side][slot].hp
	if runner.phase != "action":
		return hp
	var start: int = runner.before.teams[side][slot].hp
	return roundi(lerpf(start,hp,smoothstep(IMPACT,0.64,runner.progress)))


## 只重排命中之后的表现帧。规则时间、扣血点和替补入场点保持一致。
func _effect_time() -> float:
	var p := runner.progress
	if runner.phase != "action" or runner.event.kind != "attack" or p <= IMPACT or p >= 0.71:
		return p
	var hold := 0.064 if runner.event.name in Fx.HEAVY else 0.032
	return remap(maxf(p,IMPACT+hold),IMPACT+hold,0.71,IMPACT,0.71)


func _field_camera() -> Transform2D:
	if runner.phase != "action" or runner.event.kind != "attack":
		return Transform2D.IDENTITY
	var p := runner.progress
	var power := 1.0 if runner.event.name in Fx.HEAVY else 0.54
	var direction := 1.0 if runner.event.side == 0 else -1.0
	var ease := smoothstep(0.05,IMPACT,p) - smoothstep(0.52,0.86,p)
	var zoom := 1.0+0.056*power*ease
	var focus := Vector2(640+direction*170,325)
	var offset := focus*(1.0-zoom)
	if p >= IMPACT:
		var jolt := clampf((p-IMPACT)/0.235,0,1)
		offset += Vector2(-direction*8*cos(jolt*PI*4),4*sin(jolt*PI*5))*power*(1-jolt)**2
	return Transform2D(0.0,Vector2.ONE*zoom,0.0,offset.round())


func _draw_field() -> void:
	var camera := _field_camera()
	var t := _effect_time()
	draw_set_transform_matrix(camera)
	draw_texture_rect(HILLS if state.wild else PIER,Rect2(0,-36,1280,720),false)
	if not state.wild: Fx.ambient(self,clock)
	var attack: bool = runner.phase == "action" and runner.event.kind == "attack"
	if attack: Fx.backdrop(self,runner.event,t)
	var left := _actor(0,t)
	var right := _actor(1,t)
	if runner.phase == "action":
		var e := runner.event
		var target := right if e.side == 0 else left
		if attack:
			# 落点留在命中处，避免爆点跟随被击飞的目标移动。
			var side: int = 1-e.side
			var victim: Dictionary = runner.before.teams[side][runner.before.active[side]]
			target = FEET[side] - Vector2(0,HEIGHT[victim.id]*0.5)
		if e.kind == "capture": _draw_bell_cast(left,right,t,e.caught)
		else: Fx.action(self,e,t,left if e.side == 0 else right,target)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if attack:
		_technique(runner.event)
		if runner.progress >= IMPACT: _damage_number(runner.event)


func _draw_bell_cast(source: Vector2, target: Vector2, t: float, caught: bool) -> void:
	var u := smoothstep(0,IMPACT,t)
	var at := (source+Vector2(74,-60)).lerp(target,u)+Vector2.UP*103*sin(u*PI)
	if t >= IMPACT:
		var progress := (t-IMPACT)/(1-IMPACT)
		var tint := GOLD if progress < 0.64 or caught else Color("ff987b")
		var radius := 145*(1.0-smoothstep(0.0,0.67,progress))
		if not caught: radius += 152*smoothstep(0.64,1,progress)
		for i in 14:
			var point := at+Vector2.from_angle(i*TAU/14.0+t*4)*(radius+22)
			star(point,6+i%3,tint)
		draw_arc(at,radius+18,0,TAU,48,Color(tint,0.8),4)
		if progress > 0.65 and not caught: at.y -= smoothstep(0.65,1,progress)*95
	bell(at,4)


func _figure(tex: Texture2D, rect: Rect2, tint: Color, mirror: bool) -> void:
	if mirror:
		var flip := Transform2D(Vector2.LEFT,Vector2.DOWN,Vector2(rect.get_center().x*2,0))
		draw_set_transform_matrix(_field_camera()*flip)
	draw_texture_rect(tex,rect,false,tint)
	if mirror: draw_set_transform_matrix(_field_camera())


func _technique(event: Dictionary) -> void:
	if event.element == "无" or runner.progress > 0.66: return
	var p := runner.progress
	var fade := smoothstep(0,0.085,p)-smoothstep(0.54,0.66,p)
	var side := 1 if event.side == 0 else -1
	var center := Vector2(640-side*68*(1.0-fade),159)
	var bright: Color = Fx.PALETTES[event.element][3]
	var big: bool = event.name in Fx.HEAVY
	var width := 105 if big else 87
	if fade < 0.01: return
	var ribbon := PackedVector2Array([center+Vector2(-width+16,-21),center+Vector2(width+16,-21),
		center+Vector2(width-16,21),center+Vector2(-width-16,21)])
	draw_colored_polygon(ribbon,Color(INK,0.88*fade))
	draw_line(ribbon[0],ribbon[1],Color(bright,fade),3)
	draw_line(ribbon[2],ribbon[3],Color(bright,fade),3)
	caption(event.name,center,27 if big else 23,Color(WHITE,fade),heavy,4,Color(INK,fade))


func _shadow(at: Vector2, width: float, alpha: float) -> void:
	for row in range(-5,6):
		var extent := roundf(width * sqrt(1 - row*row/32.0))
		draw_rect(Rect2(at.x-extent,at.y+3*row,2*extent,3),Color(0.21,0.12,0.25,0.28*alpha))


func _rush_path(side: int, p: float) -> Vector2:
	var direction := 1.0 if side == 0 else -1.0
	var takeoff := smoothstep(0.125,IMPACT,p)
	var landing := smoothstep(0.47,0.89,p)
	var start: Vector2 = FEET[side]
	var end: Vector2 = FEET[1-side]-Vector2(224*direction,0)
	var lead := start.lerp(end,takeoff-landing)
	lead.x -= direction*26*sin(PI*clampf(p/0.20,0,1))
	return lead


func _actor(side: int, p: float) -> Vector2:
	var unit := _visible_unit(side)
	var tex := Roster.texture(unit.id)
	var size_px := (tex.get_size() * (float(HEIGHT[unit.id]) / tex.get_height())).round()
	var at: Vector2 = FEET[side]
	var facing := 1 if side == 0 else -1
	var mirror: bool = side == 0 and unit.id in Roster.WILD
	var rise := 0.0
	var tint := Color.WHITE
	if runner.phase == "action":
		var e := runner.event
		if e.side == side:
			match e.kind:
				"attack":
					if e.name in Fx.RUSH:
						at = _rush_path(side,p)
						rise = 19*sin(PI*clampf((p-0.125)/(IMPACT-0.125),0,1))
						rise += 26*sin(PI*clampf((p-0.47)/0.42,0,1))
						var mid := at - Vector2(0,size_px.y*0.5+rise)
						Fx.wake(self,e,p,mid)
						if p >= 0.18 and p < IMPACT:
							for k in [2,1]:
								var old := _rush_path(side,p-0.035*k)
								var trace := Rect2(old-Vector2(size_px.x*0.5,size_px.y+rise),size_px)
								var ghost: Color = Fx.PALETTES[e.element][3]
								_figure(tex,trace,Color(ghost,0.28/k),mirror)
					else:
						var lunge := smoothstep(0.09,0.23,p) - smoothstep(0.34,0.75,p)
						at.x += facing * (79*lunge - 19*sin(PI*clampf(p/0.19,0,1)))
						rise = 22*sin(PI*clampf((p-0.07)/0.43,0,1))
				"switch":
					var fade := smoothstep(0.04,IMPACT,p) - smoothstep(IMPACT,0.86,p)
					at.x -= facing * 84*fade
					tint.a = 1-fade
		elif e.kind == "capture":
			tint.a = 1.0-smoothstep(IMPACT,0.77,p)
			if not e.caught: tint.a += smoothstep(0.79,1,p)
		elif e.kind == "attack" and p >= IMPACT:
			var hit := clampf((p-IMPACT)/0.29,0,1)
			var force := 1.0 if e.name in Fx.HEAVY else 0.67
			var recoil := smoothstep(0,0.31,hit)-smoothstep(0.36,1.0,hit)
			at.x -= facing*65*force*recoil
			rise = 25*force*4*hit*(1-hit)
			tint = Color(2.5,1.98,1.64).lerp(Color.WHITE,smoothstep(0,0.38,hit))
			if e.ko:
				if p < REPLACE or not e.replaced:
					tint.a = 1-smoothstep(0.53,REPLACE,p)
					rise -= 23*(1-tint.a)
				else:
					tint.a = smoothstep(REPLACE,0.96,p)
					at.x -= facing*74*(1-tint.a)
					rise = 10*sin(PI*tint.a)
	elif unit.hp == 0 or (side == 1 and state.outcome == "caught"):
		tint.a = 0
	at = at.round()
	var box := Rect2(at-Vector2(roundf(size_px.x/2),size_px.y+roundf(rise)),size_px)
	_shadow(at+Vector2(0,-8),size_px.x*0.51,tint.a)
	_figure(tex,box,tint,mirror)
	if unit.guard and tint.a > 0.7:
		var sign_at := at + Vector2(facing * (size_px.x/2 + 26), -62)
		panel(Rect2(sign_at-Vector2(41,18),Vector2(82,36)),BLUE,TEAL,false)
		caption("防御",sign_at,18,TEAL)
	return box.get_center()


func _damage_number(event: Dictionary) -> void:
	var p := clampf((runner.progress-IMPACT)/(1.0-IMPACT),0,1)
	var pos: Vector2 = FEET[1-event.side]
	var direction := 1 if event.side else -1
	pos.x += direction*(134+30*sqrt(p))
	pos.y = 239-67*sqrt(p)+21*p*p
	if event.name in Fx.RUSH:
		pos.x = 126 if event.side else 1154
		pos.y -= 12
	var alpha := 1-smoothstep(0.74,1.0,p)
	var color := GOLD if event.multiplier > 1 else WHITE
	var pop := 1.0-smoothstep(0.05,0.28,p)
	var size_px := 45+roundi(13*pop)
	caption("-%d" % event.damage,pos,size_px,Color(color,alpha),heavy,10,Color(INK,alpha))
	var label := ""
	if event.ko: label = "击倒"
	elif event.multiplier > 1: label = "克制"
	elif event.multiplier < 1: label = "抵抗"
	if label: caption(label,pos+Vector2(0,40+6*pop),23,Color(color,alpha),heavy,6,Color(INK,alpha))
