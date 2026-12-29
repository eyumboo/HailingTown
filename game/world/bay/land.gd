extends "res://world/wilderness.gd"
## 潮汐海湾。世界时钟、存档及交互结算由 Outing 持有。本层只消费潮位和已完成标记。
const Layout := preload("layout.gd")
const Terrain := preload("terrain.gd")
const Scenery := preload("scenery.gd")
const Tidal := preload("res://art/tidal/atlas.gd")
const Ecology := preload("ecology.gd")
const Art := preload("res://art/life/sprites.gd")
const WAVE := preload("tide.gdshader")
const SEA_Y := {"port":704,"flats":752,"mangrove":673,"coral":713,"belfry":778,"arcade":590,"sanctum":879}

var zone: String
var sites: Dictionary
var flags := {}
var tide := 1
var anchor: Vector2
var _scenery := Scenery.new()
var _surface: ShaderMaterial
var _level := 1.0
var _transition := -5.0


func _init(region := "port") -> void:
	zone = region
	sites = Layout.SITES[zone]
	anchor = Layout.ANCHOR[zone]
	_setup("res://art/bay/%s.png"%zone,Layout.NESTS[zone])
	_ground = Outline.new(Terrain.LAND[zone])
	for coords in Terrain.BLOCKS.get(zone,[]): _blocks.append(Outline.new(coords))
	for id: String in sites:
		if id in ["box","ferry"]: continue
		var p := Vector2(sites[id])-Vector2(0,Scenery.offset(id))
		var w := 72 if id=="boss" else (26 if id in ["board","portal"] else 16)
		_blocks.append(Outline.new([p.x-w,p.y-7,p.x+w,p.y-7,p.x+w,p.y+8,p.x-w,p.y+8]))


func _ready() -> void:
	ground_texture = Art._sheet(_map_path)
	_scenery.setup(zone)
	var base := Sprite2D.new()
	base.name = "TidalGround"
	base.centered = false
	base.show_behind_parent = true
	base.texture = ground_texture
	_surface = ShaderMaterial.new()
	_surface.shader = WAVE
	_surface.set_shader_parameter("shore",float(SEA_Y[zone]))
	_surface.set_shader_parameter("level",float(tide))
	base.material = _surface
	add_child(base)


func spawn_position() -> Vector2:
	return Layout.SPAWN[zone]


func bridge_open() -> bool:
	return tide==Layout.BOX_TIDE[zone]


func _on_bridge(p: Vector2) -> bool:
	if p.y<anchor.y or absf(p.x-anchor.x)>57: return false
	var offset := p-Layout.landing(zone,tide)
	if offset.y < -31: return absf(offset.x)<=22
	if offset.y>18: return false
	return absf(offset.x) <= 54 - absf(offset.y+8)*.61


func can_walk(point: Vector2) -> bool:
	return super.can_walk(point) or _on_bridge(point)


func set_tide(level: int, feet: Vector2) -> Vector2:
	# 存读档时也可能从旧桥面进图，不能只在 level 改变的帧校验。
	var next := clampi(level,0,2)
	if next!=tide:
		tide = next
		_transition = _clock
		for id: String in positions:
			if not _can_stand(positions[id]): _reset_creature(id)
		queue_redraw()
	if _can_stand(feet): return feet
	var box: Vector2 = sites.box
	if absf(feet.x-anchor.x)<76 and feet.y>=anchor.y-4 and feet.y<=box.y+35:
		return anchor
	return spawn_position()


func area_at(p: Vector2) -> String:
	if _on_bridge(p): return Layout.ROADS[tide]
	var patch := _habitat_at(p)
	if not patch.is_empty(): return patch
	match zone:
		"port": return "归航码头" if p.x<320 else "珠贝灯市"
		"flats": return "晾盐坡" if p.y<330 else "玫瑰盐田"
		"mangrove": return "莲池桥" if p.y>550 else "灯笼树根"
		"coral": return "鲸骨碑林" if p.y<352 else "残星沙岸"
		"belfry": return "钟摆环桥" if p.y<450 else "金钟广场"
		"arcade": return "水镜柱廊" if p.x<1150 else "月扉"
		_: return "银月祭坛" if p.y<300 else "万灯殿"


func landmarks() -> Array:
	var out := []
	for id: String in sites:
		var pin := {"site":id,"pos":sites[id],"title":Scenery.title(id,zone)}
		pin.tag = "完成" if Scenery.done(id,zone,flags) else "互动"
		if id=="box" and pin.tag!="完成": pin.tag=Layout.TIDES[Layout.BOX_TIDE[zone]]
		if id=="seal" and pin.tag!="完成": pin.tag=Layout.TIDES[Layout.SEAL_TIDE[zone]]
		out.append(pin)
	out.append_array(super.landmarks())
	return out


func advance(delta: float, feet: Vector2, allow_encounter: bool) -> String:
	_level = move_toward(_level,float(tide),delta*1.8)
	if _surface:
		_surface.set_shader_parameter("phase",_clock)
		_surface.set_shader_parameter("level",_level)
	return super.advance(delta,feet,allow_encounter)


func behavior(id: String) -> String:
	return Ecology.behavior(id,tide)


func _roam(id: String, feet: Vector2, delta: float) -> void:
	var at: Vector2 = positions[id]
	var nest: Vector2 = _nests[id]
	var plan: Array = Ecology.PLAN[id]
	var rhythm: Array = Habits.RHYTHM[id]
	if not _motion.has(id):
		_motion[id] = Motion.new()
		_motion[id].next_rest = _clock+2.5+float(id.hash()%19)*.13
	var m := _motion[id]
	var kind := behavior(id)
	var active: bool = tide==plan[0]
	var aware: bool = _aware.get(id,false)
	var radius := 99.0 if active else 77.0
	if _clock>=m.next_reaction:
		var now := kind!="悠闲" and _clock>=_clear_until and at.distance_to(feet)<(radius+RELEASE_MARGIN if aware else radius)
		if now!=aware:
			aware = now
			m.escape = Vector2.ZERO
			m.focus = feet
			m.next_reaction = _clock+REACTION_INTERVAL
	_aware[id] = aware
	if aware or nest.distance_to(feet)<134:
		m.activity = ""
		m.next_rest = _clock+1.8
	elif not m.activity.is_empty() and _clock>=m.rest_end:
		m.activity = ""
		m.next_rest = _clock+float(rhythm[1])*(1.0 if active else .65)
	elif m.activity.is_empty() and _clock>=m.next_rest:
		m.activity = rhythm[3]
		m.rest_started = _clock
		m.rest_end = _clock+float(rhythm[2])*(.55 if active else 1.0)
	if not m.activity.is_empty():
		m.elapsed_rest += delta
		return
	var target := nest+Ecology.route(id,_route_clock(id),active)
	var speed := 59.0 if active else 39.0
	if aware:
		m.focus = m.focus.clamp(feet-FOOT_DRIFT,feet+FOOT_DRIFT)
		match kind:
			"护巢":
				target = nest+(m.focus-nest).limit_length(57)
				speed=76.0
			"好奇":
				target = nest+(m.focus-nest).limit_length(34)
				speed=28.0
			_:
				target = _evade(m,at,nest,target,radius,51,delta)
				speed=74.0
	target = _give_way(at,nest,target,feet)
	target = nest+(target-nest).limit_length(float(rhythm[0]))
	var next := _move(at,target,nest,speed*minf(delta,.25))
	positions[id] = next
	_turn_after_travel(id,m,next.x-at.x)


func _draw() -> void:
	_scenery.paint(self,flags,tide,_clock,_last_feet,_clock-_transition)
	for id: String in _nests:
		if not is_present(id): continue
		var p: Vector2 = positions[id].round()
		var rare: Dictionary = _rare.visible.get(id,{})
		if not rare.is_empty():
			rare.theme = Ecology.PLAN[id][2]
			Presence.ground(self,rare,_nests[id],_clock)
		var texture: Texture2D = Tidal.texture(id,0) if rare.is_empty() else rare.tex
		if texture==null: continue
		var right: bool = _facing_right.get(id,false)
		var left: bool = Tidal.left(id,0) if rare.is_empty() else rare.left
		var rest: String = _motion[id].activity if _motion.has(id) else ""
		var age := _clock-_motion[id].rest_started if not rest.is_empty() else 0.0
		var size := Ecology.field_size(texture.get_size())
		var rise := Ecology.lift(id,_clock,not rest.is_empty())
		_shadow(p,size.x*.42)
		Ecology.draw(self,id,p,_clock,tide==Ecology.PLAN[id][0],_aware.get(id,false))
		var tilt := .035*sin(2*_clock) if not rest.is_empty() else 0.0
		var origin := _biology.paint(self,id,texture,p,size,-1 if left==right else 1,rise,tilt,rest,age)
		if not rare.is_empty(): Presence.glimmer(self,rare,origin,size,_clock,false,true)
