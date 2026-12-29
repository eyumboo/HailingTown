extends "res://ui/station_skin.gd"
## 战斗表现只读规则快照。行动在规则层一次结算，画面在命中时切换血量。

const Motion = preload("motion_set.gd")
const RareActor = preload("res://art/rare/field_actor.gd")
const UnitPortrait = preload("unit_portrait.gd")
const CoastMoves = preload("../battle/coast_moves.gd")
const Comic = preload("motion_comic.gd")
const Runner = preload("res://battle/runner.gd")
const Roster = preload("res://art/duel/roster.gd")
const Fx = preload("res://battle/fx.gd")
const Storm = preload("res://ui/reactor_stage.gd")
const Rail = preload("res://ui/beetle_stage.gd")
const Lamp = preload("res://ui/medusa_stage.gd")
const Eclipse = preload("res://art/sky_boss/stage.gd")
const Orchid = preload("res://art/orchid/stage.gd")
const Hour = preload("res://art/hourglass/stage.gd")
const AmberLayout=preload("res://world/amber/layout.gd")
const SkyLayout=preload("res://world/sky/layout.gd")
const Bay = preload("res://world/bay/layout.gd")
const Tidal = preload("res://art/tidal/atlas.gd")
const LineScenery = preload("res://art/beetle/line_scenery.gd")
const Abyss = preload("res://ui/abyss_stage.gd")
const Island = preload("res://ui/isle_duel.gd")
const PIER := preload("res://ui/pier.png")
const HILLS := preload("res://ui/hills.png")
const BREAKWATER := preload("res://ui/breakwater.png")
const BEACON := preload("res://art/duel/beacon.png")
const Icons := preload("res://ui/supply_icons.gd")
# 给部位选择区 (450,190)–(830,322) 和顶部状态栏留出空间。
const BEACON_BOX := Rect2(868, 156, 314, 314)
const TRIAL_FIT := Vector2(276, 244)
const FEET := [Vector2(298, 464), Vector2(976, 427)]
const HEIGHT := {"ember":239,"tide":246,"bud":246,"kiln":210,
	"reed":248,"crag":224,"lamp":175,"oat":205,"ray":205,"spark":161}
const IMPACT := Fx.HIT
const ULTIMATE_HIT := 0.64
const ULTIMATE_FX := "res://art/ultimate/ultimate_fx.gd"
var ultimate_fx: Script
const REPLACE := 0.74
const ENTRY_SECONDS := 0.21

var runner := Runner.new()
var tools := preload("battle_tools.gd").new()
var entry_left := 0.0
var state: Dictionary
var clock := 0.0
var rotor_angle := 0.0
var arena := "town"
var is_arena := false
var arena_field: Texture2D
var bay_field: Texture2D
const ARENA_ART := "res://art/arena/duel.png"
const ISLANDS := ["train","depot","magnet","rail","pump","grid","core","cavern"]
const BACKDROPS := {"meadow":HILLS, "shore":preload("res://ui/shore_duel.png"), "forest":preload("res://ui/forest_duel.png"),
	"vault":preload("res://ui/vault_duel.png")}


# 只按动作事件的对象身份播放一次。原有行动条、选招、命中比例和结算次序不变。
var _featured_event := {}
var _cut_elapsed := 0.0
var _seen_features := {}
var contest_title := ""
var _ultimate_event:Dictionary={}
var _seen_ultimates:Dictionary={}
var _repeated_ultimate:=false
var _rare_caster: RareActor


func _load_arena() -> void:
	if not arena_field and ResourceLoader.exists(ARENA_ART):
		arena_field=load(ARENA_ART)


func _is_ultimate() -> bool:
	return runner.phase=="action" and runner.event.get("ultimate",false)


func _preview_show() -> bool:
	return contest_title in ["终极技试映","王牌试战"]


func _small_ultimate() -> bool:
	if _preview_show(): return false
	return tools.ultimate_mode==2 or (tools.ultimate_mode==1 and _repeated_ultimate)


func _in_cutin() -> bool:
	return _is_ultimate() and not _small_ultimate() and not runner.paused and (ultimate_fx!=null or _rare_caster!=null) and runner.progress>=.08 and runner.progress<.58


# 01 的终极动画按真实进度播放。将角色受击、血量、部位和换人姿态映射至同一命中点。
func _pose_time() -> float:
	var p:=runner.progress
	if not _is_ultimate(): return p
	if p<ULTIMATE_HIT: return p*IMPACT/ULTIMATE_HIT
	return remap(p,ULTIMATE_HIT,1.0,IMPACT,1.0)


func _feature() -> String:
	if tools.prefs.simple or _is_ultimate(): return ""
	if runner.phase != "action" or runner.event.kind != "attack": return ""
	if _short_cast(): return ""
	var side: int = runner.event.side
	var source: Dictionary = runner.before.teams[side][runner.before.active[side]]
	var art: String = source.get("art",source.id)
	return art if Motion.is_feature(art,runner.event) else ""


func _short_cast() -> bool:
	if runner.phase!="action" or runner.event.kind!="attack": return false
	# 破角、击倒有独立时长，仍须按同一槽位记住专属首演。
	if runner.event.get("repeat",false): return true
	if not runner.event.get("signature",false): return false
	var side: int=runner.event.side
	return _seen_features.has(Vector2i(side,runner.before.active[side])) and not is_same(_featured_event,runner.event)


func _advance_stage(delta: float) -> void:
	if runner.paused: return
	entry_left = maxf(0,entry_left-delta)
	var frame:=_field_state()
	if frame.get("whale",false) and frame.parts[1].hp>0:
		rotor_angle = fposmod(rotor_angle+delta*(4.4 if frame.charging or frame.stage==2 else 1.18),TAU)
	if runner.phase=="action" and (_small_ultimate() if _is_ultimate() else tools.prefs.simple): delta *= 2.2
	if not _feature().is_empty():
		if not is_same(_featured_event,runner.event):
			_featured_event = runner.event
			_cut_elapsed = 0.0
			var side: int=runner.event.side
			_seen_features[Vector2i(side,runner.before.active[side])]=true
		var used := minf(maxf(0.0,Motion.CUT_SECONDS-_cut_elapsed),delta)
		_cut_elapsed += used
		delta = (delta-used) * (Runner.ACTION_SECONDS/Motion.ATTACK_SECONDS)
	runner.advance(delta)


func _intro_progress() -> float:
	if not is_same(_featured_event,runner.event): return 0.0
	return clampf(_cut_elapsed/Motion.CUT_SECONDS,0,1)


func _swing(art: String, e: Dictionary, t: float, source: Vector2, target: Vector2) -> void:
	var family := art.get_slice("_",0)
	var approved := Motion.FAMILY.find(family)
	if approved>=0:
		preload("res://battle/show_fx.gd").paint(self,Motion.IDS[approved],t,source,target,e.side,e.damage)
	elif _tidal_family(family):
		if e.damage>0 or t<IMPACT: Fx.action(self,e,t,source,target,state.get("boss",false))
		preload("deep_sea_tidal.gd").paint(self,family,e,t,source,target)
	elif family in CoastMoves.FAMILIES:
		CoastMoves.paint(self,family,t,source,target,e.side,e.damage)
	else:
		# 保留已有的属性弹道，命中特征层由各族身份选择。
		if e.damage>0 or t<IMPACT:
			Fx.action(self,e,t,source,target,state.get("boss",false))
		preload("../battle/family_crest.gd").paint(self,int(family.substr(2)),t,source,target,e.side,e.damage)


func _visible_slot(side: int) -> int:
	if runner.phase == "action":
		var swap_at := REPLACE if runner.event.ko else IMPACT
		if _pose_time() < swap_at:
			return runner.before.active[side]
	return state.active[side]


func _visible_unit(side: int) -> Dictionary:
	if runner.phase == "action" and _pose_time() < IMPACT:
		return runner.before.teams[side][runner.before.active[side]]
	return state.teams[side][_visible_slot(side)]


func _display_hp(side: int, slot: int) -> int:
	var hp: int = state.teams[side][slot].hp
	if runner.phase != "action":
		return hp
	var start: int = runner.before.teams[side][slot].hp
	return roundi(lerpf(start,hp,smoothstep(IMPACT,0.64,_pose_time())))


func _field_state() -> Dictionary:
	if runner.phase == "action" and _pose_time() < IMPACT:
		return runner.before
	return state


func _actor_size(id: String, tex: Texture2D) -> Vector2:
	if id in Motion.IDS: return Vector2(272,218)
	if id == "beacon":
		return BEACON_BOX.size
	var size_px := tex.get_size()
	if id in HEIGHT:
		return (size_px * (float(HEIGHT[id]) / size_px.y)).round()
	# 展厅包含修长、扁平、展开翅膀的不同轮廓，横纵两个方向都要限幅。
	var fit := (Vector2(387,278) if id == "warden" else TRIAL_FIT) / size_px
	return (size_px * minf(fit.x, fit.y)).round().max(Vector2.ONE)


func _tidal_family(art: String) -> bool:
	var id := art.get_slice("_",0)
	return id.begins_with("bay") or id.begins_with("sky") or (id.length()==5 and (id.begins_with("bud") or id.begins_with("sun")))


func _mirror_actor(id: String, side: int) -> bool:
	if id in ["ember","tide"]: return side==1
	if _tidal_family(id):
		var stage := int(id.get_slice("_",1)) if id.contains("_") else 2
		return Tidal.left(id.left(5),stage)==(side==0)
	return side == 0 and (id in Roster.WILD or id.begins_with("ex"))


func _target_point(event: Dictionary) -> Vector2:
	# 破坏后状态会自动选回本体。整次攻击的落点仍由出手记录决定。
	if event.side == 0 and state.get("boss", false):
		if Orchid.is_boss(state): return Orchid.anchor(event.get("part",0),runner.before.charging)
		if Hour.is_boss(state): return Hour.anchor(event.get("part",0))
		if Eclipse.is_boss(state): return Eclipse.anchor(event.get("part",0))
		if Lamp.is_boss(state): return Lamp.anchor(event.get("part",0))
		if state.get("whale",false): return Abyss.anchor(event.get("part",0))
		if Rail.is_boss(state): return Rail.anchor(event.get("part",0))
		if state.get("reactor",false): return Storm.anchor(event.get("part",0))
		return Fx.part_point(BEACON_BOX, event.get("part", 0))
	var side: int = 1 - event.side
	var actor: Dictionary = runner.before.teams[side][runner.before.active[side]]
	var form := RareActor.appearance(actor)
	if not form.is_empty():
		return FEET[side]-Vector2(0,RareActor.dimensions(form).y*.5)
	var id: String = actor.get("art",actor.id)
	var height: float = HEIGHT[id] if id in HEIGHT else _actor_size(id, Roster.texture(id)).y
	return FEET[side] - Vector2(0, height * 0.5)


## 只重排命中之后的表现帧。规则时间、扣血点和替补入场点保持一致。
func _effect_time() -> float:
	var p := _pose_time()
	if _is_ultimate(): return p
	if not tools.prefs.freeze or runner.phase != "action" or runner.event.kind != "attack" or p <= IMPACT or p >= 0.71 or _short_cast():
		return p
	var hold := 0.064 if Fx.is_heavy(runner.event) else 0.032
	return remap(maxf(p,IMPACT+hold),IMPACT+hold,0.71,IMPACT,0.71)


func _field_camera() -> Transform2D:
	if runner.phase != "action" or runner.event.kind != "attack":
		return Transform2D.IDENTITY
	var p := _pose_time()
	if _is_ultimate() and _small_ultimate(): return Transform2D.IDENTITY
	var power := 1.0 if _is_ultimate() or Fx.is_heavy(runner.event) else 0.54
	if _short_cast(): power=.36
	var direction := 1.0 if runner.event.side == 0 else -1.0
	var ease := smoothstep(0.05,IMPACT,p) - smoothstep(0.52,0.86,p)
	var feature := not _feature().is_empty()
	var travel := smoothstep(.05,IMPACT,p)
	var zoom := 1.0+(.104 if feature else .056)*power*ease
	var focus := Vector2(640+direction*(lerpf(-190.0,218.0,travel) if feature else 170.0),325)
	var offset := focus*(1.0-zoom)
	if tools.prefs.shake and p >= IMPACT and runner.event.damage>0:
		var jolt := clampf((p-IMPACT)/0.235,0,1)
		offset += Vector2(-direction*8*cos(jolt*PI*4),4*sin(jolt*PI*5))*power*(1-jolt)**2
	return Transform2D(0.0,Vector2.ONE*zoom,0.0,offset.round())


func _draw_field() -> void:
	var art := _feature()
	var camera := _field_camera()
	var t := _effect_time()
	draw_set_transform_matrix(camera)
	var boss: bool = state.get("boss", false)
	var reactor: bool = state.get("reactor",false)
	var whale: bool = state.get("whale",false)
	var beetle:=Rail.is_boss(state)
	var medusa:=Lamp.is_boss(state)
	var sky := Eclipse.is_boss(state)
	var orchid := Orchid.is_boss(state)
	var hour := Hour.is_boss(state)
	if hour: Hour.background(self,clock)
	elif orchid: Orchid.background(self,clock)
	elif sky: Eclipse.background(self,clock)
	elif medusa or (arena=="sanctum" and not is_arena and (state.wild or state.trainer)):
		Lamp.background(self,clock,_field_state().charging)
	elif arena in AmberLayout.NAMES and not is_arena and (state.wild or state.trainer):
		bay_field=preload("res://world/amber/backdrop.gd").texture(arena)
		draw_texture_rect(bay_field,Rect2(0,-100,1280,853),false,Color("b5bace"))
		_breeze()
	elif arena in SkyLayout.NAMES and not is_arena and (state.wild or state.trainer):
		if not bay_field: bay_field=preload("guide_route.gd").sheet(arena)
		draw_texture_rect(bay_field,Rect2(0,-100,1280,853),false,Color("a0bace"))
		_breeze()
	elif arena in Bay.NAMES and not is_arena and (state.wild or state.trainer):
		var path := "res://art/bay/%s.png"%arena
		if not bay_field or bay_field.resource_path!=path: bay_field=load(path)
		draw_texture_rect(bay_field,Rect2(0,-82,1280,853),false,Color("a5c4db"))
		_breeze()
	elif beetle or (arena in Rail.ZONES and not is_arena and (state.wild or state.trainer)):
		var frame:=_field_state()
		LineScenery.draw(self,arena,clock,beetle and (frame.charging or frame.beetle.overload))
	elif state.get("dive",false):
		Abyss.background(self,clock)
	elif reactor or (not is_arena and arena in ISLANDS and (state.wild or state.trainer)):
		Island.background(self,arena,clock,_field_state())
	elif boss:
		draw_texture_rect(BREAKWATER,Rect2(0,-36,1280,720),false)
		Fx.breakwater(self,clock,_field_state().stage == 2)
	elif is_arena and state.get("trainer",false):
		_draw_court()
	elif (state.wild or state.get("trainer",false)) and arena in BACKDROPS:
		draw_texture_rect(BACKDROPS[arena],Rect2(0,-36,1280,720),false)
		if arena!="meadow": _breeze()
	else:
		draw_texture_rect(HILLS if state.wild else PIER,Rect2(0,-36,1280,720),false)
		if not state.wild: Fx.ambient(self,clock)
	var attack: bool = runner.phase == "action" and runner.event.kind == "attack"
	var ultimate:=_is_ultimate()
	if attack and not ultimate and not _short_cast(): Fx.backdrop(self,runner.event,t)
	if state.get("vault","") == "boss" and _field_state().get("charging",false):
		_ripples(FEET[1],fposmod(clock,1.0),181)
	_rare_caster = null
	var left := _actor(0,t)
	var right: Vector2
	if hour: right=Hour.draw(self,t,clock)
	elif orchid: right=Orchid.draw(self,t,clock)
	elif sky: right=Eclipse.draw(self,t,clock)
	elif medusa: right=Lamp.draw(self,t,clock)
	elif beetle: right=Rail.draw(self,t,clock)
	elif whale: right=Abyss.draw(self,t,clock)
	elif reactor: right=Storm.draw(self,t,clock)
	else: right=_beacon(t) if boss else _actor(1,t)
	if runner.phase == "action":
		var e := runner.event
		var target := right if e.side == 0 else left
		if attack:
			# 落点留在命中处，避免爆点跟随被击飞的目标移动。
			target = _target_point(e)
		if _rare_caster:
			# 特写尚未结束，真实弹道由随后开始的行动帧绘制。
			if art.is_empty() or _intro_progress()>=1.: _rare_caster.cast(self,camera,target)
			if not ultimate and t>=IMPACT and (e.get("heal",0)>0 or e.get("shield",false)):
				_signature_effect(e,t,left if e.side==0 else right,target)
		elif ultimate:
			# 资源按首次出招加载，场上实际坐标同时支持镜像与首领部位。
			if not ultimate_fx and ResourceLoader.exists(ULTIMATE_FX): ultimate_fx=load(ULTIMATE_FX)
			if ultimate_fx:
				var source:=left if e.side==0 else right
				ultimate_fx.paint(self,e.family,runner.progress,e.side,source,source if e.kind=="support" else target,_small_ultimate())
				draw_set_transform_matrix(camera)
		elif e.kind == "capture": _draw_bell_cast(left,right,t,e.caught)
		elif e.kind in ["item","relay"]: _support_effect(e,t)
		elif attack and e.damage==0 and t>=IMPACT:
			if e.get("heal",0)>0 or e.get("shield",false):
				_signature_effect(e,t,left if e.side==0 else right,target)
		elif not art.is_empty():
			_swing(art,e,t,left if e.side==0 else right,target)
			if e.get("heal",0)>0 or e.get("shield",false):
				_signature_effect(e,t,left if e.side==0 else right,target)
		else:
			if hour and attack and e.side==1 and not tools.prefs.simple:
				Hour.strike(self,right,target,t,clock)
			elif orchid and attack and e.side==1 and not tools.prefs.simple:
				Orchid.strike(self,right,target,t,clock)
			elif sky and attack and e.side==1 and not tools.prefs.simple:
				Eclipse.strike(self,right,target,t,clock)
			elif whale and attack and e.side==1 and not tools.prefs.simple and (e.has("ep_drain") or e.get("vortex",false)):
				Abyss.strike(self,right,target,t)
			elif _short_cast() and e.has("trial_number"):
				var plain:=e.duplicate()
				plain.erase("trial_number")
				Fx.action(self,plain,t,left if e.side == 0 else right,target,boss)
			else: Fx.action(self,e,t,left if e.side == 0 else right,target,boss)
		if beetle and attack and e.side==1 and not tools.prefs.simple:
			Rail.strike(self,right,target,t,clock)
		if medusa and attack and e.side==1 and not tools.prefs.simple:
			Lamp.strike(self,right,target,t,clock)
		if reactor and attack and e.side==1 and not tools.prefs.simple:
			Storm.strike(self,right,target,t,clock)
		if attack and e.name == "沉钟地裂":
			_sunder(t,target)
		if not _rare_caster and not ultimate and art.is_empty() and e.get("signature",false) and (t<IMPACT or e.damage>0) and not _short_cast():
			_signature_effect(e,t,left if e.side == 0 else right,target)
		if attack and not ultimate and e.damage>0 and t>=IMPACT and not tools.prefs.simple:
			_contact(e,target,t)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if runner.phase=="action" and runner.event.kind in ["item","relay"]:
		_support_feedback(runner.event)
	if attack or ultimate:
		if not art.is_empty() and _intro_progress()<1:
			var caster: Dictionary = runner.before.teams[runner.event.side][runner.before.active[runner.event.side]]
			var form := RareActor.appearance(caster)
			if not form.is_empty(): RareActor.new().reveal(self,form,_intro_progress(),runner.event.name,runner.event.side)
			elif _tidal_family(art): preload("family_comic.gd").paint(self,art,runner.event.side,_intro_progress(),caster.name,caster.element,runner.event.name)
			else: Comic.paint(self,art,runner.event.side,_intro_progress(),clock,caster)
		else: _technique(runner.event)
		if _pose_time()>=IMPACT:
			if ultimate: _ultimate_feedback(runner.event)
			if tools.prefs.numbers and attack: _damage_number(runner.event)
			if runner.event.ko: _knockout_title(runner.event)
			if reactor: Storm.announcement(self,runner.event)
			if whale: Abyss.announcement(self,runner.event)
			if beetle: Rail.announcement(self,runner.event)
			if medusa: Lamp.announcement(self,runner.event)
			if sky: Eclipse.announcement(self,runner.event)
			if orchid: Orchid.announcement(self,runner.event)
			if hour: Hour.announcement(self,runner.event)


func _ultimate_feedback(e: Dictionary) -> void:
	var p:=(_pose_time()-IMPACT)/(1-IMPACT)
	var amount:=0
	var tint:=TEAL
	var suffix:=""
	if e.kind=="support":
		amount=e.get("total_heal",0)
		suffix=Runner.Ultimate.DATA[e.family].role
		if e.family=="tide": suffix="全队回复" if e.get("cleared",[]).is_empty() else "全队回复 · 净化"
		if e.get("total_ep",0)>0: suffix+=" · +%d EP"%e.total_ep
	elif e.family=="ember":
		amount=e.get("hp_cost",0)
		tint=Color("ffac80")
		suffix="消耗生命"
	elif e.get("heal",0)>0:
		amount=e.heal
		suffix=Runner.Ultimate.DATA[e.family].role
	var x:=152 if e.side==0 else 1128
	if tools.prefs.numbers and (amount>0 or e.kind=="support"):
		var at:=Vector2(x,303-49*sqrt(p))
		var alpha:=1-smoothstep(.78,1,p)
		if amount>0: caption(("−" if e.family=="ember" else "+")+str(amount),at,38,Color(tint,alpha),heavy,7,Color(INK,alpha))
		caption(suffix,at+Vector2(0,37),19,Color(WHITE,alpha),heavy,5,Color(INK,alpha))


# 爆点固定在本次攻击的落点。碎光在替补出现前散尽，不跟随刚换入的队员。
func _contact(e: Dictionary, point: Vector2, t: float) -> void:
	var heavy_hit: bool=e.ko or Fx.is_heavy(e)
	var span:=.155 if heavy_hit else .10
	var age:=clampf((t-IMPACT)/span,0,1)
	var lit: Color=Fx.PALETTES[e.element][3]
	if age<1:
		var radius:=84 if heavy_hit else 56
		var reach:=radius*sqrt(age)
		var rays:=12 if heavy_hit else 8
		for i in rays:
			var dir:=Vector2.from_angle(TAU*i/rays+.18)*Vector2(1.15,.85)
			var tail:=point+dir*(reach+16)
			var head:=tail+dir*(radius*(.34+.23*(i%2))*(1-age))
			draw_line(tail,head,Color(lit,1-age),4)
			draw_line(tail,tail.lerp(head,.65),Color(Color.WHITE,1-age),2)
	if not e.ko or t<.52: return
	var side: int=1-e.side
	var base: Vector2=BEACON_BOX.get_center()+Vector2.DOWN*133 if side==1 and state.boss else FEET[side]
	if side==1 and Rail.is_boss(state): base=Rail.FOOT
	if side==1 and Lamp.is_boss(state): base=Lamp.FOOT
	if side==1 and Eclipse.is_boss(state): base=Eclipse.FOOT
	if side==1 and Orchid.is_boss(state): base=Orchid.FOOT
	if side==1 and Hour.is_boss(state): base=Hour.FOOT
	if side==1 and state.get("reactor",false): base=Storm.FOOT
	if side==1 and state.get("whale",false): base=Abyss.FOOT
	if t<REPLACE:
		var exit:=clampf((t-.52)/(REPLACE-.52),0,1)
		var glow:=sin(PI*exit)
		_ripples(base,exit,128)
		for i in 22:
			var start:=Vector2((i*73)%179-89,-18-(i*19)%126)
			var stop:=Vector2(start.x*1.5,-172-(i*41)%70)
			var pos: Vector2=base+start.lerp(stop,exit*exit)
			diamond(pos,3+i%4,Color(WHITE if i%3 else lit,glow))
	elif e.replaced:
		_ripples(base,(t-REPLACE)/(1-REPLACE),98)


func _knockout_title(e: Dictionary) -> void:
	var side: int=1-e.side
	var fallen: Dictionary=runner.before.teams[side][runner.before.active[side]]
	var fade:=smoothstep(IMPACT,.55,_pose_time())-smoothstep(.85,1,_pose_time())
	if fade<.01: return
	var base:=Vector2(640,282+12*(1-fade))
	var tone:=GOLD if side else Color("ffad89")
	var word: String=fallen.name+" 倒下了"
	if e.replaced and _pose_time()>=REPLACE:
		word=state.teams[side][state.active[side]].name+" 接替上场"
	var width:=maxf(180,heavy.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+52)
	plaque(Rect2(base-Vector2(width*.5,21),Vector2(width,42)),Color(INK,.93*fade),9)
	for direction in [-1,1]:
		diamond(base+Vector2(direction*(width*.5-14),0),4,Color(tone,fade))
	caption(word,base,21,Color(tone,fade))


# 后备治疗只在目标头像旁亮起，场上的使用者不会冒出回血数字。
func _support_effect(e: Dictionary, t: float) -> void:
	if tools.prefs.simple: return
	var relay: bool=e.kind=="relay"
	var bench: bool=not relay and e.slot!=e.from_slot and e.item!="group"
	var foot: Vector2=FEET[e.side]
	var center:=Vector2(542,262) if bench else foot-Vector2(0,91)
	var light: Color=Fx.PALETTES[e.element][3] if relay else (GOLD if e.item=="revive" else TEAL)
	if e.item=="cleanse": light=Color("cfacff")
	if t<IMPACT:
		var u:=smoothstep(0,IMPACT,t)
		var source:=foot-Vector2(0,97) if bench or relay else Vector2(640,263)
		var end:=center if not relay else center-Vector2(0,78)
		var at:=source.lerp(end,u)-Vector2(0,55*sin(PI*u))
		draw_circle(at,16,Color(light,.32))
		star(at,11,WHITE)
		return
	var age:=(t-IMPACT)/(1-IMPACT)
	var strength:=sin(PI*age)
	var radius:=79 if bench else 137
	for i in 15:
		var angle:=TAU*i/15+age*2.5
		var point:=center+Vector2.from_angle(angle)*Vector2(radius,radius*.56)
		point.y+=radius*(.84-age*1.72)
		star(point,(4+i%4)*strength,Color(light,strength))
	if relay:
		for i in 3:
			var start:=TAU*i/3+age*1.5
			draw_arc(center,radius+33*(1-age),start,start+1.43,23,Color(light,strength),4)


func _support_feedback(e: Dictionary) -> void:
	var target: Dictionary=state.teams[e.side][e.slot]
	var relay: bool=e.kind=="relay"
	var label: String=("我方接力" if e.side==0 else "对手接力") if relay else "使用道具"
	var box:=Rect2(487,185,306,145)
	var accent:=GOLD if e.side else TEAL
	panel(box,Color("0a263ff2"),accent,false)
	var title: String=label+" · "+e.name
	caption(title,Vector2(640,214),20,PAPER)
	var ready:=runner.progress>=IMPACT
	if e.item=="group":
		var affected:=PackedInt32Array()
		for i in e.heals.size():
			if e.heals[i]>0: affected.append(i)
		for i in affected.size():
			var member: Dictionary=state.teams[e.side][affected[i]]
			var pic:=UnitPortrait.texture(member)
			var shape:=pic.get_size()*minf(41.0/pic.get_width(),39.0/pic.get_height())
			var x:=640.0+(i-(affected.size()-1)*.5)*46
			draw_texture_rect(pic,Rect2(Vector2(x,253)-shape*.5,shape),false)
			if ready: caption("+%d"%e.heals[affected[i]],Vector2(x,283),15,TEAL)
		caption("全队共恢复 %d HP"%e.total_heal if ready else "治疗存活伙伴",Vector2(640,308),17,accent)
		return
	var tex:=UnitPortrait.texture(target)
	var dim:=tex.get_size()*minf(90.0/tex.get_width(),73.0/tex.get_height())
	draw_texture_rect(tex,Rect2((Vector2(550,276)-dim*.5).round(),dim.round()),false)
	if not relay:
		draw_texture_rect(Icons.icon(e.item),Rect2(497,282,37,37),false)
	var who: String=target.get("nickname","")
	if who.is_empty(): who=target.name
	var px:=mini(19,floori(171.0/maxi(1,who.length())))
	caption(who,Vector2(687,251),px,WHITE)
	var detail: String="准备接棒" if relay else ("后备伙伴" if e.slot!=e.from_slot else "当前出战")
	if ready:
		detail="行动条 %d%%"%e.bar if relay else "恢复 %d HP"%e.heal
		if e.item=="cleanse": detail="已净化 %d 项状态"%e.cleared.size()
		if relay and e.ep_gain: detail+="  +%d EP"%e.ep_gain
		elif relay and e.heal: detail+="  +%d HP"%e.heal
	caption(detail,Vector2(687,281),17,accent)
	var bar:=Rect2(606,302,162,8)
	var value: float=float(_display_hp(e.side,e.slot))/maxi(1,target.max_hp)
	draw_rect(bar,INK)
	if value>0: draw_rect(Rect2(bar.position,Vector2(bar.size.x*value,8)),TEAL)


func _ripples(origin: Vector2, t: float, radius: float) -> void:
	for i in 3:
		var phase := fposmod(t+float(i)/3,1)
		var ring := PackedVector2Array()
		for k in 65:
			ring.append(origin+Vector2.from_angle(k*TAU/64)*Vector2(1,0.22)*radius*(0.54+phase*0.55))
		draw_polyline(ring,Color(1,0.76,0.2,1-phase),5.0-3.0*phase,true)


func _sunder(t: float, target: Vector2) -> void:
	var force := clampf((t-IMPACT+0.04)/0.44,0,1)
	for i in 13:
		var advance := clampf((t*1.28-float(i)*0.028)/0.34,0,1)
		if advance <= 0 or advance >= 1: continue
		var p: Vector2 = FEET[1].lerp(FEET[0],float(i)/12) + Vector2(0,(i*43%51)-17)
		var tip := p + Vector2(-34,-87-i*31%86)*sin(advance*PI)
		draw_colored_polygon(PackedVector2Array([p-Vector2(41,0),tip,p+Vector2(32,7)]),Color("9c4e2f"))
		draw_colored_polygon(PackedVector2Array([p-Vector2(41,0),tip,p+Vector2(-4,-5)]),Color("ffa934"))
		draw_line(p-Vector2(41,0),tip,Color("fff1b9"),4)
	if force>0: _ripples(target+Vector2(0,65),force,270*force)


func _breeze() -> void:
	var forest := arena == "forest"
	for i in 20:
		var angle := i * 3.81 + clock * (1.5 + i % 5 * 0.27)
		var x := fposmod(i*389.0+24*clock+25*sin(angle),1290)-5
		var y: float = fposmod(i*103.0+19*clock+14*sin(angle*0.5),460) if forest else 344+i*47%133
		if forest:
			var leaf := Color("f7e495bb") if i % 3 else Color("97cb6ec9")
			draw_rect(Rect2(x,y,3+4*absf(sin(angle)),3),leaf)
			draw_rect(Rect2(x+3,y-2,3,3),leaf)
		elif cos(angle)>0.4:
			draw_rect(Rect2(x,y,11*cos(angle),2),Color(1.0,1.0,0.93,0.67*cos(angle)))


func _signature_effect(e: Dictionary, t: float, source: Vector2, target: Vector2) -> void:
	var tint: Color = Fx.PALETTES[e.element][3]
	if t < IMPACT:
		var charge := t / IMPACT
		for i in 12:
			var at := source + Vector2.from_angle(i*TAU/12+charge*1.1)*(165-98*charge)
			diamond(at,3+4*charge,Color(tint,charge))
		return
	var age := (t-IMPACT)/(1.0-IMPACT)
	if e.get("hits",1) > 1:
		for i in 3:
			var u := (age-i*0.125)/0.42
			if u > 0 and u < 1:
				draw_arc(target,50+108*u,-2.9+i*2.1+u,-0.2+i*2.1+u,26,Color(tint,1-u),8)
	if e.get("heal",0)>0 or e.get("shield",false):
		var strength := sin(PI*age)
		for i in 9:
			var at := source+Vector2.from_angle(i*TAU/9+age)*Vector2(110,78)
			star(at-Vector2(0,age*51),8*strength,TEAL)
		if e.get("shield",false):
			draw_arc(source,132,0,TAU,50,Color(tint,0.8*strength),6)


func _beacon(p: float) -> Vector2:
	var visible_state := _field_state()
	var box := BEACON_BOX
	var tint := Color.WHITE
	var origin_part := 0
	var fracture := -1.0
	var target := -1
	if runner.phase == "choice":
		target = visible_state.part
	if runner.phase == "action" and runner.event.kind == "attack":
		var e := runner.event
		if e.side == 1:
			if e.name in ["引潮微光", "灯塔怒潮"]: origin_part = 2
			elif e.name in ["巨钳横扫", "裂礁连钳"]: origin_part = 1
			var push := smoothstep(0.12, 0.29, p) - smoothstep(0.38, 0.72, p)
			box.position.x -= roundf(19 * push)
		else:
			target = clampi(e.get("part", 0), 0, 2)
			if p >= IMPACT:
				var hit := clampf((p - IMPACT) / 0.26, 0, 1)
				box.position.x += roundf(12 * sin(hit * PI) * (1 - hit))
				tint = Color(1.92, 2.18, 2.45).lerp(Color.WHITE, smoothstep(0, 0.36, hit))
				if target > 0 and runner.before.parts[target].hp > 0 and state.parts[target].hp == 0:
					fracture = (p - IMPACT) / (1 - IMPACT)
				if e.ko:
					tint.a = 1 - smoothstep(0.53, REPLACE, p)
					box.position.y += roundf(20 * (1 - tint.a))
	elif visible_state.parts[0].hp <= 0:
		tint.a = 0
	if tint.a > 0:
		var base := box.get_center() + Vector2(13, 138)
		_shadow(base, 133, tint.a)
		Fx.tide(self, box, visible_state, clock, tint.a)
		draw_texture_rect(BEACON, box, false, tint)
		Fx.beacon(self, box, visible_state, clock, target, fracture, tint.a)
	return Fx.part_point(box, origin_part)


func _draw_court() -> void:
	if not arena_field:
		draw_texture_rect(PIER,Rect2(0,-36,1280,720),false)
		return
	# 天际线留在状态栏下面，缩小远景纵深，近景保留选手脚下的地面。
	var path:=arena_field.resource_path
	var courtyard:=path.ends_with("venue_A.png")
	var glass:=path.ends_with("venue_C.png")
	var extent:=arena_field.get_size()
	var line:=0.625 if courtyard else (0.6 if glass else 0.57)
	var rim:=404 if courtyard else 393
	var top:=110 if courtyard else (96 if glass else 46)
	draw_rect(Rect2(-60,-64,1400,820),Color("0b253a"))
	var edge:=extent.y*line
	draw_texture_rect_region(arena_field,Rect2(0,0,1280,top),Rect2(0,0,extent.x,extent.y*.08))
	draw_texture_rect_region(arena_field,Rect2(0,top,1280,rim-top+1),Rect2(0,extent.y*.08,extent.x,edge-extent.y*.08))
	draw_texture_rect_region(arena_field,Rect2(0,rim,1280,720-rim),Rect2(0,edge,extent.x,extent.y-edge))
	for i in 21:
		var p:=fposmod(i*.343+clock*(.085+(i%4)*.01),1.0)
		var strength:=sin(PI*p)*.76
		var x:=fposmod(i*317.0,1250.0)+18
		if glass:
			var point:=Vector2(x+sin(p*6+i)*9,389-245*p)
			var radius:=float(2+i%5)
			draw_arc(point,radius,0,TAU,14,Color("d2ffff",strength*.68),1.5)
			draw_circle(point-Vector2.ONE*radius*.4,1.4,Color("ffffff",strength))
		elif courtyard:
			var point:=Vector2(fposmod(x+140*p+13*sin(p*15),1280.0),108+327*p)
			draw_rect(Rect2(point,Vector2(4+3*cos(p*23),4)),Color("ffb8c8" if i%3 else "fff4e4",strength))
		else:
			star(Vector2(x,230+fmod(i*107.0,218.0)),(3+i%5)*strength,Color("ffefac",strength))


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
		if caught and progress>0.47:
			# 潮铃合拢后沿斜后方荡开两道水纹，朝上喷出金色亮片。
			var beat:=smoothstep(0.47,1.0,progress)
			at.y+=8*sin(beat*TAU)
			var center:=at+Vector2.DOWN*30
			for j in 2:
				var flash:=clampf((beat-j*0.16)*1.22,0,1)
				for k in 4:
					var wave:=PackedVector2Array()
					for m in 13:
						var a:float=k*PI/2.0+m*0.107+0.8*beat
						wave.append(center+Vector2(cos(a),sin(a)*.36)*(17+flash*(103+j*26)))
					draw_polyline(wave,Color(TEAL if j==0 else WHITE,(1-flash)*.94),maxf(1,5*(1-flash)))
			for j in 18:
				var angle:float=-PI+.16+(j%9)*.35
				var pos:=at+Vector2.from_angle(angle)*((47+((j*53)%102))*beat)+Vector2.DOWN*(42*beat*beat-9)
				var shine:=Color(GOLD if j%2==0 else WHITE,maxf(0.0,sin(beat*2.9)))
				if j%3: diamond(pos,4+(j%3),shine)
				else: star(pos,11-(j%4),shine)
			for j in 3:
				var kx:=j-1
				var flare:=smoothstep(0.13+j*.06,.77,beat)
				star(at+Vector2(kx*48,-54-26*(1-absf(kx)))*flare,14*flare,GOLD)
			draw_arc(at,21+6*beat,0,TAU,32,WHITE,2)
	var key: String=runner.event.get("bell","")
	if key.is_empty(): bell(at,4)
	else: draw_texture_rect(Icons.icon(key),Rect2(at-Vector2(38,38),Vector2(76,76)),false)


func _figure(tex: Texture2D, rect: Rect2, tint: Color, mirror: bool) -> void:
	if mirror:
		var flip := Transform2D(Vector2.LEFT,Vector2.DOWN,Vector2(rect.get_center().x*2,0))
		draw_set_transform_matrix(_field_camera()*flip)
	draw_texture_rect(tex,rect,false,tint)
	if mirror: draw_set_transform_matrix(_field_camera())


func _technique(event: Dictionary) -> void:
	if (event.element=="无" and not event.has("trial_number") and not event.get("ultimate",false) and not state.get("reactor",false) and not state.get("whale",false) and not Rail.is_boss(state)) or runner.progress>.66: return
	var p := runner.progress
	var fade := smoothstep(0,0.085,p)-smoothstep(0.54,0.66,p)
	var side := 1 if event.side == 0 else -1
	var center := Vector2(640-side*68*(1.0-fade),159)
	var bright: Color = Fx.PALETTES[event.element][3]
	var big := Fx.is_heavy(event)
	var font_size := 27 if big else 23
	var name_width := heavy.get_string_size(event.name,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var width := maxf(105 if big else 87, name_width*0.5 + 20)
	if fade < 0.01: return
	var ribbon := PackedVector2Array([center+Vector2(-width+16,-21),center+Vector2(width+16,-21),
		center+Vector2(width-16,21),center+Vector2(-width-16,21)])
	draw_colored_polygon(ribbon,Color(INK,0.88*fade))
	draw_line(ribbon[0],ribbon[1],Color(bright,fade),3)
	draw_line(ribbon[2],ribbon[3],Color(bright,fade),3)
	caption(event.name,center,font_size,Color(WHITE,fade),heavy,4,Color(INK,fade))
	if event.get("signature",false):
		for side_sign in [-1,1]:
			star(center+Vector2(side_sign*width*0.80,0),8,Color(bright,fade))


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


func _body_pose(unit: Dictionary, side: int, p: float) -> String:
	var art: String = unit.get("art",unit.id)
	if runner.phase=="action":
		var e := runner.event
		if e.side == side:
			if e.kind=="attack":
				if Motion.is_feature(art,e): return "signature"
				return "physical" if e.get("physical",false) else "special"
			if e.kind=="guard": return "guard"
			if e.kind in ["switch","relay"]: return "move"
		elif e.kind=="attack" and p>=IMPACT and e.damage>0:
			if not e.ko: return "hit"
			if not e.replaced or p<REPLACE: return "faint"
			return "move"
	if unit.guard: return "guard"
	return "low" if unit.hp*4 <= unit.max_hp else "idle"


func _body_progress(action: String, p: float) -> float:
	if action=="hit": return clampf((p-IMPACT)/.47,0,1)
	if action=="faint": return clampf((p-IMPACT)/(REPLACE-IMPACT),0,1)
	if action=="guard" and (runner.phase!="action" or runner.event.kind!="guard"): return .55
	return p


func _paint_parts(art: String, pose: Transform2D, action: String, t: float, tint: Color) -> void:
	Motion.body(self,art,pose,action,t,clock+(0.71 if pose.x.x<0 else 0.0),tint)


func _body_draw(art: String, side: int, foot: Vector2, action: String, t: float, tint: Color, scale_px := 1.0) -> void:
	if tint.a<=0.005: return
	var pose := Transform2D(0,Vector2(-scale_px if side else scale_px,scale_px),0,foot)
	var camera := _field_camera()
	_paint_parts(art,camera*pose,action,t,tint)
	draw_set_transform_matrix(camera)


func _actor(side: int, p: float) -> Vector2:
	var unit := _visible_unit(side)
	var art: String = unit.get("art",unit.id)
	var form := RareActor.appearance(unit)
	var rig: RareActor
	var tex: Texture2D = Roster.texture(art) if form.is_empty() else form.rare
	var size_px := _actor_size(art,tex) if form.is_empty() else RareActor.dimensions(form)
	var at: Vector2 = FEET[side]
	var facing := 1 if side == 0 else -1
	var mirror := _mirror_actor(art if _tidal_family(art) else unit.id,side) if form.is_empty() else RareActor.facing(form,side)
	var animated := art in Motion.IDS and form.is_empty()
	var action := _body_pose(unit,side,p) if animated else ""
	var local_p := _body_progress(action,p)
	var rise := 0.0
	var tint := Color.WHITE
	if not form.is_empty():
		rig = RareActor.new()
		var detailed: bool = not _small_ultimate() if _is_ultimate() else (not tools.prefs.simple and not _short_cast())
		rig.prepare(form,side,runner.event if runner.phase=="action" else {},p,runner.progress,clock,detailed)
		if rig.skill: _rare_caster = rig
	if entry_left>0 and side==0 and runner.phase!="action":
		var arrival := 1.0-entry_left/ENTRY_SECONDS
		at.x -= 77.0*(1.0-smoothstep(0,1,arrival))
		rise += 15*sin(PI*arrival)
		_ripples(FEET[0],arrival,97)
	if runner.phase == "action":
		var e := runner.event
		if e.side == side:
			match e.kind:
				"attack":
					if not _is_ultimate() and (Fx.is_rush(e) or (_feature().begins_with("ex18"))) and not state.get("boss", false):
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
								if animated:
									var past: float = p-.035*k
									var origin := old-Vector2(0,Motion.lift(art,action,past,clock))
									_body_draw(art,side,origin,action,past,Color(ghost,.23/k))
								else: _figure(tex,trace,Color(ghost,0.28/k),mirror)
					else:
						var lunge := smoothstep(0.09,0.23,p) - smoothstep(0.34,0.75,p)
						var reach := minf(79, 445 - at.x - size_px.x*0.5) if state.get("boss", false) else 79.0
						at.x += facing * (reach*lunge - 19*sin(PI*clampf(p/0.19,0,1)))
						rise = 22*sin(PI*clampf((p-0.07)/0.43,0,1))
				"switch","relay":
					var fade := smoothstep(0.04,IMPACT,p) - smoothstep(IMPACT,0.86,p)
					at.x -= facing * 103*fade
					rise += 20*sin(PI*fade)
					_ripples(FEET[side],p,108)
					tint.a = 1-fade
		elif e.kind == "capture":
			tint.a = 1.0-smoothstep(IMPACT,0.77,p)
			if not e.caught: tint.a += smoothstep(0.79,1,p)
		elif e.kind == "attack" and e.damage==0 and not (_is_ultimate() and e.family=="tide"):
			if runner.before.teams[side][runner.before.active[side]].get("evade",false):
				# 弹潮飞鱼提早起跳，命中时已经越过弹道。完全格挡也不播放受伤闪白。
				var leap := clampf((p-0.19)/0.54,0,1)
				rise = 91*sin(PI*leap)
				at.x -= facing*54*sin(PI*leap)
			elif p>=IMPACT and p<0.75:
				var guard_at := at-Vector2(-facing*96,size_px.y/2)
				var angle:=0.0 if side==0 else PI
				draw_arc(guard_at,68,angle-1.23,angle+1.23,20,Color(TEAL,1.0-smoothstep(IMPACT,0.75,p)),10)
		elif e.kind == "attack" and p >= IMPACT:
			var hit := clampf((p-IMPACT)/0.29,0,1)
			var force := 1.0 if Fx.is_heavy(e) else 0.67
			var recoil := smoothstep(0,0.31,hit)-smoothstep(0.36,1.0,hit)
			at.x -= facing*65*force*recoil
			rise = 25*force*4*hit*(1-hit)
			tint = Color(2.5,1.98,1.64).lerp(Color.WHITE,smoothstep(0,0.38,hit))
			if e.ko:
				if p < REPLACE or not e.replaced:
					tint.a = 1-smoothstep(.624 if animated else .53,REPLACE,p)
					rise -= 23*(1-tint.a)
				else:
					tint.a = smoothstep(REPLACE,0.96,p)
					at.x -= facing*74*(1-tint.a)
					rise = 10*sin(PI*tint.a)
	elif unit.hp == 0 or (side == 1 and state.outcome == "caught"):
		tint.a = 0
	if rig and _rare_caster==rig and not _feature().is_empty():
		var intro := _intro_progress()
		tint.a *= 1.-smoothstep(0.,.22,intro)+smoothstep(.79,1.,intro)
	if animated:
		var lift := Motion.lift(art,action,local_p,clock+side*.71)
		if action in ["physical","special","signature"]: rise = lift
		else: rise += lift
	elif rig: rise += rig.bob()
	at = at.round()
	var box := Rect2(at-Vector2(roundf(size_px.x/2),size_px.y+roundf(rise)),size_px)
	var depth := 1.0-clampf(rise/180,0,.45) if animated else 1.0
	_shadow(at+Vector2(0,-8),size_px.x*.51*depth,tint.a*depth)
	if rig:
		rig.paint_body(self,_field_camera(),box,tint)
	elif animated:
		_body_draw(art,side,at-Vector2(0,rise),action,local_p,tint)
	else:
		_figure(tex,box,tint,mirror)
	if unit.guard and tint.a > 0.7:
		var sign_at := at + Vector2(facing * (size_px.x/2 + 26), -62)
		panel(Rect2(sign_at-Vector2(41,18),Vector2(82,36)),BLUE,TEAL,false)
		caption("防御",sign_at,18,TEAL)
	return box.get_center()


func _damage_number(event: Dictionary) -> void:
	var p := clampf((_pose_time()-IMPACT)/(1.0-IMPACT),0,1)
	var pos: Vector2 = FEET[1-event.side]
	var direction := 1 if event.side else -1
	pos.x += direction*(134+30*sqrt(p))
	pos.y = 239-67*sqrt(p)+21*p*p
	if Fx.is_rush(event):
		pos.x = 126 if event.side else 1154
		pos.y -= 12
	if state.get("boss", false) and event.side == 0:
		# 数字从受击部位旁升起，避开中央按钮与灯室。
		var point := _target_point(event)
		pos = Vector2(point.x + (80 if event.get("part", 0) == 2 else 6), point.y - 49)
		pos.y = maxf(183, pos.y - 72 * sqrt(p))
		if state.get("reactor",false) or state.get("whale",false) or Rail.is_boss(state) or Lamp.is_boss(state) or Eclipse.is_boss(state) or Orchid.is_boss(state) or Hour.is_boss(state): pos.x=clampf(point.x,865,1198)
	var alpha := 1-smoothstep(0.74,1.0,p)
	if state.wild or state.boss or state.trainer:
		var affected:=_visible_unit(1-event.side)
		var overflow:bool=affected.get("status_labels",[]).size()>(0 if affected.get("gear","")!="" else 1)
		pos.y=maxf((297.0 if overflow else 270.0)-47*sqrt(p),pos.y)
	if event.ko and event.replaced: alpha=1-smoothstep(.64,REPLACE,_pose_time())
	var color := GOLD if event.multiplier > 1 else (Color("a3d7f2") if event.multiplier < 1 else WHITE)
	var pop := 1.0-smoothstep(0.05,0.28,p)
	if event.get("heal",0)>0 and event.get("signature",false) and not _is_ultimate():
		var recovery := Vector2(152 if event.side==0 else 1128,285-44*sqrt(p))
		caption("+%d" % event.heal,recovery,36,Color(TEAL,alpha),heavy,7,Color(INK,alpha))
	if state.get("trial", false):
		var healed: int = state.teams[0][0].hp-runner.before.teams[0][0].hp
		if healed > 0:
			caption("+%d" % healed,Vector2(152,245-50*sqrt(p)),36,Color(TEAL,alpha),heavy,7,Color(INK,alpha))
	if event.damage==0:
		var victim: int=1-event.side
		var avoided: bool=runner.before.teams[victim][runner.before.active[victim]].get("evade",false)
		var block: String="闪避" if avoided else "格挡"
		if event.get("absorbed",0)>0: block="护盾吸收 %d"%event.absorbed
		caption(block,pos,30,Color(TEAL,alpha),heavy,7,Color(INK,alpha))
		return
	var size_px := 45+roundi(13*pop)
	caption("-%d" % event.damage,pos,size_px,Color(color,alpha),heavy,10,Color(INK,alpha))
	var label := ""
	if event.get("hits",1)>1: label = "%d 段合计" % event.hits
	elif event.get("trial_hits",1)>1: label = "%d 段合计" % event.trial_hits
	elif event.multiplier > 1: label = "克制"
	elif event.multiplier < 1: label = "抵抗"
	if label: caption(label,pos+Vector2(0,40+6*pop),23,Color(color,alpha),heavy,6,Color(INK,alpha))
