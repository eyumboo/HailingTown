extends "res://ui/station_skin.gd"
## 战斗表现只读规则快照。行动在规则层一次结算，画面在命中时切换血量。

const Runner = preload("res://battle/runner.gd")
const Roster = preload("res://art/duel/roster.gd")
const Fx = preload("res://battle/fx.gd")
const PIER := preload("res://ui/pier.png")
const FEET := [Vector2(298, 464), Vector2(976, 427)]
const HEIGHT := {"ember": 239, "tide": 246, "bud": 246, "kiln": 210}
const IMPACT := 0.42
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


func _draw_field() -> void:
	draw_texture_rect(PIER,Rect2(0,-36,1280,720),false)
	Fx.ambient(self,clock)
	var left := _actor(0)
	var right := _actor(1)
	if runner.phase == "action":
		var e := runner.event
		var target := right if e.side == 0 else left
		Fx.action(self,e,runner.progress,left if e.side == 0 else right,target)
		if e.kind == "attack" and runner.progress >= IMPACT:
			_damage_number(e)


func _shadow(at: Vector2, width: float, alpha: float) -> void:
	for row in range(-5,6):
		var extent := roundf(width * sqrt(1 - row*row/32.0))
		draw_rect(Rect2(at.x-extent,at.y+3*row,2*extent,3),Color(0.21,0.12,0.25,0.28*alpha))


func _actor(side: int) -> Vector2:
	var unit := _visible_unit(side)
	var tex := Roster.texture(unit.id)
	var size_px := (tex.get_size() * (float(HEIGHT[unit.id]) / tex.get_height())).round()
	var at: Vector2 = FEET[side]
	var facing := 1 if side == 0 else -1
	var rise := 0.0
	var tint := Color.WHITE
	if runner.phase == "action":
		var e := runner.event
		var p := runner.progress
		if e.side == side:
			match e.kind:
				"attack":
					var lunge := smoothstep(0.04,0.29,p) - smoothstep(0.35,0.77,p)
					at.x += facing * (64*lunge - 12*sin(PI*clampf(p/0.2,0,1)))
					rise = 17*sin(PI*clampf((p-0.07)/0.43,0,1))
				"switch":
					var fade := smoothstep(0.04,IMPACT,p) - smoothstep(IMPACT,0.86,p)
					at.x -= facing * 84*fade
					tint.a = 1-fade
		elif e.kind == "attack" and p >= IMPACT:
			var hit := clampf((p-IMPACT)/0.30,0,1)
			at.x -= facing*27*sin(PI*hit)
			rise = 12*sin(PI*hit)
			tint = Color(1.8,1.28,1.08).lerp(Color.WHITE,clampf(hit*2.5,0,1))
			if e.ko:
				if p < REPLACE or not e.replaced:
					tint.a = 1-smoothstep(0.53,REPLACE,p)
					rise -= 23*(1-tint.a)
				else:
					tint.a = smoothstep(REPLACE,0.96,p)
					at.x -= facing*74*(1-tint.a)
					rise = 10*sin(PI*tint.a)
	elif unit.hp == 0:
		tint.a = 0
	at = at.round()
	var box := Rect2(at-Vector2(roundf(size_px.x/2),size_px.y+roundf(rise)),size_px)
	_shadow(at+Vector2(0,-8),size_px.x*0.51,tint.a)
	draw_texture_rect(tex,box,false,tint)
	if unit.guard and tint.a > 0.7:
		var sign_at := at + Vector2(facing * (size_px.x/2 + 26), -62)
		panel(Rect2(sign_at-Vector2(41,18),Vector2(82,36)),BLUE,TEAL,false)
		caption("防御",sign_at,18,TEAL)
	return box.get_center()


func _damage_number(event: Dictionary) -> void:
	var p := clampf((runner.progress-IMPACT)/(1.0-IMPACT),0,1)
	var pos: Vector2 = FEET[1-event.side]
	pos += Vector2(170 if event.side else -170,-167-64*sqrt(p))
	var alpha := 1-smoothstep(0.74,1.0,p)
	var color := GOLD if event.multiplier > 1 else WHITE
	caption("-%d" % event.damage,pos,43,Color(color,alpha),heavy,9,Color(INK,alpha))
	var label := ""
	if event.ko: label = "击倒"
	elif event.multiplier > 1: label = "克制"
	elif event.multiplier < 1: label = "抵抗"
	if label: caption(label,pos+Vector2(0,39),23,Color(color,alpha),heavy,6,Color(INK,alpha))
