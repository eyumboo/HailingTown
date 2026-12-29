extends "res://ui/duel_field.gd"
## 这条时间线只操作本地的姿势、镜头和道具，T 另开一场用真实规则结算的试战。
signal closed
signal practice(index: int)

const CLIPS := ["all","idle","move","physical","special","guard","hit","low","signature","faint"]
const LABELS := ["连播","待机","移动","普攻","特攻","防御","受击","濒危","专属技","倒下"]
const SPANS := [0.0,1.50,1.50,1.28,1.38,1.18,1.02,1.32,2.48,1.45]
const SPEEDS := [1.0,2.0,3.0,0.5]
const BACK := Rect2(1120,23,135,52)
const TRACK := Rect2(298,517,739,32)
const PLAY := Rect2(374,646,168,51)
const TICK := Rect2(555,646,139,51)
const SPEED := Rect2(706,646,155,51)
const REPLAY := Rect2(874,646,152,51)
const DUEL := Rect2(1041,646,211,51)
const NAV := Color("0b2439")
const LINE := Color("3c677c")
const FIG := Color("1b415c")
var selected := 0
var clip := 0
var paused := false
var playhead := 0.0
var loop_seconds := 0.0
var rate := 0
var duration := 0.0
var current := 1
var clip_time := 0.0
var pointer := Vector2(-30,-30)
var scrub := false
var resume_after_drag := false
var samples := []


const OPEN_FAMILY := Rect2(17,53,170,36)
const PAGING := [Rect2(22,563,69,52),Rect2(1189,563,69,52)]
var families := Motion.families()
var family_mode := false
var family_index := 0
var form_index := 0
var family_unit := {}
var family_skill := {}
var prior_clip := 0


func _form_box(i: int) -> Rect2:
	return Rect2(402+206*i,12,196,75)


func _family_box(i: int) -> Rect2:
	return Rect2(100+i*135,562,130,53)


func _show_family(index: int, stage := 0) -> void:
	if not family_mode: prior_clip = clip
	family_mode = true
	family_index = posmod(index,families.size())
	var id: String = families[family_index]
	form_index = posmod(stage,Motion.Forms.count_for(id))
	if id in Motion.Growth.SIGNATURES:
		var unit := Motion.Species.make(id)
		unit.level = 8
		unit.stage = form_index
		unit.iv = [1,1,1,1,1,1]
		unit["trait"] = {"name":"专注"}
		Motion.Growth.ensure(unit)
		family_skill = Motion.Growth.skills(unit)[Motion.Growth.SIGNATURE_INDEX]
		runner.start_trainer([unit],[samples[1 if id=="ember" else 0]])
	else:
		var unit := Motion.Registry.sample(int(id.substr(2))-1)
		unit.art = Motion.Forms.art(id,form_index)
		unit.name = Motion.Forms.title(id,form_index)
		family_skill = unit.trial_moves[3]
		runner.start_trial(unit)
	state = runner.snapshot()
	# 所有试播均为本地快照，允许看尚未学会的专属技，不能向冒险队伍写入。
	family_unit = state.teams[0][0]
	arena = "shore" if family_unit.element in ["水","冰","土"] else ("forest" if family_unit.element in ["雷","木","暗"] else "meadow")
	state.trainer = true
	runner.before = state
	_select_clip(8)


func _exit_family() -> void:
	family_mode = false
	clip = prior_clip
	_choose(selected)


func _family_key(key: Key) -> bool:
	match key:
		KEY_F,KEY_ESCAPE: _exit_family()
		KEY_RIGHT,KEY_D: _show_family(family_index+1)
		KEY_LEFT,KEY_A: _show_family(family_index-1)
		KEY_UP,KEY_W: _show_family(family_index,form_index-1)
		KEY_DOWN,KEY_S,KEY_TAB: _show_family(family_index,form_index+1)
		KEY_Q: _page(-1)
		KEY_E: _page(1)
		KEY_HOME: _show_family(0)
		KEY_END: _show_family(families.size()-1)
		_:
			if key>=KEY_1 and key<=KEY_8:
				var index := family_index-family_index%8+key-KEY_1
				if index<families.size(): _show_family(index)
			else: return key in [KEY_0,KEY_T]
	return true


func _page(dir: int) -> void:
	var pages := ceili(families.size()/8.0)
	_show_family(posmod(floori(family_index/8.0)+dir,pages)*8)


func _pick_family() -> void:
	for i in Motion.Forms.count_for(family_unit.id):
		if _form_box(i).has_point(pointer): _show_family(family_index,i)
	for i in 8:
		var index := family_index-family_index%8+i
		if index<families.size() and _family_box(i).has_point(pointer): _show_family(index)
	for i in 2:
		if PAGING[i].has_point(pointer): _page(i*2-1)


func _draw_family() -> void:
	_draw_field()
	draw_rect(Rect2(0,0,1280,100),NAV)
	draw_rect(Rect2(0,98,1280,3),GOLD)
	caption("家族专属技",Vector2(111,37),29,PAPER,title_face)
	caption("%02d   /   %d" % [family_index+1,families.size()],Vector2(111,72),18,TEAL)
	caption(family_skill.name,Vector2(296,37),22,GOLD)
	caption("预览   ·   "+family_unit.element+" 系",Vector2(296,70),16,TEAL)
	var id: String = family_unit.id
	var total := Motion.Forms.count_for(id)
	for i in total:
		var r := _form_box(i)
		var on := form_index==i
		panel(r,GOLD if on else (SEA if r.has_point(pointer) else FIG),GOLD if on else LINE,false)
		var tex := Roster.texture(Motion.Forms.art(id,i))
		var factor := Vector2(70,60)/tex.get_size()
		var dim := (tex.get_size()*minf(factor.x,factor.y)).round()
		draw_texture_rect(tex,Rect2(r.position+Vector2(41,38)-dim*.5,dim),false)
		caption(Motion.Forms.title(id,i),r.position+Vector2(131,28),18,INK if on else WHITE)
		caption("终形" if i==total-1 else ("初形" if i==0 else "中形"),r.position+Vector2(131,54),16,INK if on else TEAL)
	_button(BACK,"Esc","返回")
	_draw_track("专属技    /    "+family_skill.name)
	for i in 8:
		var index := family_index-family_index%8+i
		if index>=families.size(): break
		var box := _family_box(i)
		var selected_id: String = families[index]
		var focus := family_index==index
		panel(box,GOLD if focus else (SEA if box.has_point(pointer) else FIG),GOLD if focus else LINE,false)
		caption("%d  %s"%[i+1,Motion.Forms.title(selected_id,0)],box.get_center(),18,INK if focus else WHITE)
	for i in 2: _button(PAGING[i],"Q" if i==0 else "E","‹" if i==0 else "›")
	key_hint("← →","切家族",Vector2(106,672),TEAL)
	key_hint("↑ ↓","切形态",Vector2(275,672),TEAL)
	_draw_playback()
	_button(DUEL,"F","五只样板",true)


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	samples = Motion.squad(0,Motion.IDS.size())
	_choose(0)


func _slot(i: int) -> Rect2:
	return Rect2(205+181*i,12,174,75)


func _chip(i: int) -> Rect2:
	return Rect2(26+123*i,562,118,53)


func _choose(i: int) -> void:
	selected = posmod(i,Motion.IDS.size())
	arena = Motion.TERRAIN[selected]
	runner.start_trainer([samples[selected]],[samples[(selected+1)%samples.size()]])
	state = runner.snapshot()
	runner.before = state
	_select_clip(clip)


func _select_clip(i: int) -> void:
	loop_seconds = 0.0
	clip = posmod(i,CLIPS.size())
	duration = SPANS[clip] if clip else SPANS.reduce(func(a,b): return a+b)
	paused = false
	scrub = false
	_seek(0)


func _seek(seconds: float) -> void:
	playhead = clampf(seconds,0.0,duration)
	clock = loop_seconds + playhead
	current = clip if clip else 1
	clip_time = playhead
	if not clip:
		while current<CLIPS.size()-1 and clip_time>=SPANS[current]:
			clip_time -= SPANS[current]
			current += 1
	var action: String = CLIPS[current]
	if action in ["physical","special","signature"]: _stage_duet(action)
	else: runner.phase = "choice"
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or paused or scrub: return
	_step_clip(delta*SPEEDS[rate])


func _step_clip(seconds: float) -> void:
	# 呼吸、步态、拍翼和飘带跨循环连续计时，按重播才恢复第一帧。
	var next := playhead+seconds
	var wrapped := fposmod(next,duration)
	loop_seconds += next-wrapped
	_seek(wrapped)


func _frame() -> void:
	paused = true
	_step_clip(1.0/60.0)


func _drag(x: float) -> void:
	_seek((x-TRACK.position.x)/TRACK.size.x*duration)


func _battle() -> void:
	scrub = false
	practice.emit(selected)


func handle(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		pointer = event.position
		if scrub: _drag(pointer.x)
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		pointer = event.position
		if not event.pressed:
			if scrub:
				scrub = false
				paused = not resume_after_drag
			return
		if (BACK.has_point(pointer) or DUEL.has_point(pointer)) and family_mode: _exit_family()
		elif BACK.has_point(pointer): closed.emit()
		elif not family_mode and OPEN_FAMILY.has_point(pointer): _show_family(family_index)
		elif DUEL.has_point(pointer): _battle()
		elif PLAY.has_point(pointer): paused = not paused
		elif TICK.has_point(pointer): _frame()
		elif REPLAY.has_point(pointer): _select_clip(clip)
		elif SPEED.has_point(pointer): rate = (rate+1)%SPEEDS.size()
		elif TRACK.has_point(pointer):
			scrub = true
			resume_after_drag = not paused
			_drag(pointer.x)
		elif family_mode: _pick_family()
		else:
			for i in samples.size():
				if _slot(i).has_point(pointer): _choose(i)
			for j in CLIPS.size():
				if _chip(j).has_point(pointer): _select_clip(j)
		queue_redraw()
	elif event is InputEventKey and event.pressed:
		var key: Key = event.keycode if event.keycode!=KEY_NONE else event.physical_keycode
		if event.echo and key!=KEY_PERIOD: return
		if family_mode and _family_key(key): return
		if key==KEY_F: _show_family(family_index)
		elif key in [KEY_K,KEY_ESCAPE]: closed.emit()
		elif key>=KEY_1 and key<=KEY_5: _choose(key-KEY_1)
		elif key in [KEY_RIGHT,KEY_D]: _choose(selected+1)
		elif key in [KEY_LEFT,KEY_A]: _choose(selected-1)
		elif key in [KEY_TAB,KEY_DOWN,KEY_UP]:
			_select_clip(clip+(-1 if key==KEY_UP or event.shift_pressed else 1))
		elif key==KEY_SPACE: paused = not paused
		elif key==KEY_PERIOD: _frame()
		elif key==KEY_X: rate = (rate+1)%SPEEDS.size()
		elif key in [KEY_R,KEY_ENTER,KEY_KP_ENTER]: _select_clip(clip)
		elif key==KEY_T: _battle()
		elif key==KEY_0: _select_clip(0)
		queue_redraw()


func _trail(art: String, lift_px: float) -> void:
	# 镜头跟住身体，近地飞沫和远处叶片提供速度参照，循环时不会跳回屏幕左侧。
	var flying := art in ["reed_2","ray_2"]
	var breeze := 78.0 if flying else 18.0
	for i in 18:
		var t := fposmod(clock*(.69+.14*(i%4))+.618*i,1)
		var at := Vector2(1002-723*t,466-(i%5)*6-breeze*(sin(PI*t)+.31*(i%3)))
		var a := sin(PI*t)*(.45 if flying else .32)
		draw_line(at,at+Vector2(16+8*(i%6),-3),Color(PAPER,a),2.5 if i%3 else 4.0)
	if flying: return
	for i in 10:
		var t := fposmod(clock*1.92+i*.298,1)
		var at := Vector2(570-114*t-17*(i%4),457-(18+11*(i%3))*sin(PI*t))
		draw_circle(at,(3+2*(i%3))*(1-t),Color(PAPER,.7*(1-t)*(1-clampf(lift_px/20,0,1))))


func _solo(art: String, action: String) -> void:
	var bg := BACKDROPS.get(arena,HILLS) as Texture2D
	draw_texture_rect(bg,Rect2(0,-40,1280,720),false)
	_breeze()
	var t := clampf((clip_time-.12)/(SPANS[current]-.34),0,1)
	var pos := Vector2(640,464)
	var tint := Color.WHITE
	match action:
		"hit":
			var force := smoothstep(0,.16,t)-smoothstep(.22,.96,t)
			pos.x -= 103*force
			pos.y -= 32*force
			if clip_time < .12: action = "idle"
			else: tint = Color(2.1,1.7,1.5).lerp(Color.WHITE,smoothstep(.01,.36,t))
		"faint":
			tint.a = 1.0-smoothstep(.72,.99,t)
			pos.y += (1.0-tint.a)*20
		"guard":
			var shield := sin(PI*clampf(t*1.22,0,1))
			if shield>.01:
				draw_arc(pos+Vector2(34,-146),185,-.86,.86,36,Color(TEAL,shield),10)
				draw_arc(pos+Vector2(34,-146),197,-.82,.82,36,Color(PAPER,shield),3)
	var lift := Motion.lift(art,action,t,clock)
	if action=="move": _trail(art,lift)
	_shadow(Vector2(pos.x,453),157-lift*.61,tint.a)
	var zoom := 1.32 if art in ["reed_2","ex18"] else 1.4
	Motion.body(self,art,Transform2D(0,Vector2.ONE*zoom,0,pos-Vector2(0,lift)),action,t,clock,tint)
	if action=="hit" and t<.57:
		for i in 12:
			var ray := Vector2.from_angle(i*TAU/12)
			draw_line(pos+Vector2(98,-110)+ray*(32+t*208),pos+Vector2(98,-110)+ray*(85+t*166),Color(GOLD,1-t/.57),5)


func _stage_duet(action: String) -> void:
	# 练习镜头只预览击中动作，不伪造伤害数字。对战模式按实际配招和 EP 结算。
	var unit: Dictionary = family_unit if family_mode else samples[selected]
	var feature := action=="signature"
	var move: Dictionary = family_skill if family_mode else Motion.Growth.skills(unit)[8 if feature else (0 if action=="physical" else 6)]
	var delay := Motion.CUT_SECONDS if feature else 0.0
	var windup := clip_time-.17
	var t := (windup-delay)/(Motion.ATTACK_SECONDS if feature else .86)
	runner.phase = "action" if windup>=0 and t<1.0 else "choice"
	runner.event = {"side":0,"kind":"attack","name":move.name,"element":move.element,
		"physical":move.physical,"damage":1,"multiplier":1.0,"ko":false,"replaced":false,"signature":feature}
	if family_mode and unit.id.begins_with("ex"):
		runner.event.trial_number = int(unit.id.substr(2))
		runner.event.trial_hits = 1
	runner.progress = clampf(t,0,1)
	_featured_event = runner.event
	_cut_elapsed = clampf(windup,0,Motion.CUT_SECONDS)


func _damage_number(_event: Dictionary) -> void:
	pass


func _button(box: Rect2, key: String, title: String, primary := false) -> void:
	var hover := box.has_point(pointer)
	panel(box,GOLD if primary else (SEA if hover else FIG),WHITE if hover else (GOLD if primary else LINE),false)
	key_hint(key,title,box.get_center(),INK if primary else WHITE)


func _draw() -> void:
	if samples.is_empty(): return
	if family_mode:
		_draw_family()
		return
	var art: String = Motion.IDS[selected]
	var action: String = CLIPS[current]
	if action in ["physical","special","signature"]: _draw_field()
	else: _solo(art,action)
	draw_rect(Rect2(0,0,1280,100),NAV)
	draw_rect(Rect2(0,98,1280,3),GOLD)
	caption("动作验收",Vector2(103,36),32,PAPER,title_face)
	_button(OPEN_FAMILY,"F","家族专属技")
	for i in samples.size():
		var box := _slot(i)
		var focus := i==selected
		var color := INK if focus else WHITE
		panel(box,GOLD if focus else (SEA if box.has_point(pointer) else FIG),GOLD if focus else LINE,false)
		var unit: Dictionary = samples[i]
		var face := Roster.texture(unit.art)
		var fit := Vector2(66,60)/face.get_size()
		var size_px := (face.get_size()*minf(fit.x,fit.y)).round()
		draw_texture_rect(face,Rect2(box.position+Vector2(40,38)-size_px*.5,size_px),false)
		caption(unit.name,box.position+Vector2(119,28),20,color)
		caption("%d  ·  %s" % [i+1,unit.element],box.position+Vector2(117,54),16,INK if focus else TEAL)
	_button(BACK,"Esc","返回")
	_draw_track(LABELS[current]+"    /    "+(Motion.MOVES[selected] if current==8 else Motion.SHAPES[selected]))
	for j in CLIPS.size():
		var r := _chip(j)
		var on := j==clip
		panel(r,GOLD if on else (SEA if r.has_point(pointer) else FIG),PAPER if on else LINE,false)
		caption(LABELS[j],r.get_center(),20,INK if on else WHITE)
		if not clip and current==j: draw_rect(Rect2(r.position.x+16,r.end.y-6,r.size.x-32,4),TEAL)
	key_hint("1–5","选择精灵",Vector2(104,672),TEAL)
	key_hint("Tab","切换动作",Vector2(276,672),TEAL)
	_draw_playback()
	_button(DUEL,"T","进入试战",true)


func _draw_track(info: String) -> void:
	draw_rect(Rect2(0,498,1280,222),NAV)
	draw_rect(Rect2(0,497,1280,4),GOLD)
	caption(info,Vector2(155,533),22,GOLD)
	var x := TRACK.position.x+TRACK.size.x*playhead/duration
	draw_rect(Rect2(TRACK.position.x,530,TRACK.size.x,7),FIG)
	draw_rect(Rect2(TRACK.position.x,530,x-TRACK.position.x,7),TEAL)
	if clip==0:
		var elapsed := .0
		for j in range(1,SPANS.size()-1):
			elapsed += SPANS[j]
			draw_rect(Rect2(TRACK.position.x+elapsed/duration*TRACK.size.x,525,2,17),LINE)
	diamond(Vector2(x,533),11,GOLD if TRACK.has_point(pointer) or scrub else PAPER)
	caption("%.2f   /   %.2f s" % [playhead,duration],Vector2(1147,533),20,WHITE)


func _draw_playback() -> void:
	_button(PLAY,"空格","继续" if paused else "暂停")
	_button(TICK,".","单帧")
	_button(SPEED,"X",str(SPEEDS[rate]).trim_suffix(".0")+" 倍速")
	_button(REPLAY,"R","重播")
