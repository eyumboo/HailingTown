extends "res://ui/porcelain.gd"
## 队伍页的只读分析。统计基础招式，不推演战中变招、临时状态或参赛副本。

signal closed

const Duel := preload("../battle/duel.gd")
const Growth := preload("../battle/growth.gd")
const GearEffects := preload("../battle/gear_effects.gd")
const Gear := preload("../core/gear.gd")
const Relay := preload("../battle/relay.gd")
const Roster := preload("../art/duel/roster.gd")
const Powers := preload("guide_powers.gd")
const TrainingCard := preload("training_card.gd")
const Ultimate := Powers.Ultimate
const TYPES := Powers.TYPES
const TONES := ["ffb788","9be0ff","b5ed97","ffdf80","b8efff","89edd9","efc79d","fff0ad","d9c2ff","eee5d2"]
const OVERVIEW := Rect2(535,33,174,51)
const FAMILY := Rect2(720,33,174,51)
const ABILITIES := Rect2(905,33,159,51)
const INSPECT := Rect2(971,598,232,49)
const BACK := Rect2(1078,33,159,51)
const PREV := Rect2(555,124,108,41)
const NEXT := Rect2(1102,124,108,41)

var journey
var members: Array = []
var matchup: Dictionary = {}
var relatives: Array = []
var slot := 0
var column := 0
var comparing := false
var coverage := false
var field_column := 0
var field_crew := {}
var field_count := 0
var ultimates := []
var unlocked := 0
var standing := 0
var modes := {}
var active_families := {}
var active_types := {}
var training_card:TrainingCard
var other := 0
var fastest := 0
var slowest := 0
var physical := 0
var special := 0
var covered := 0
var pointer := Vector2(-1,-1)


func _ready() -> void:
	super()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func open(progress,selected:=0) -> void:
	if training_card: _close_training()
	journey = progress
	comparing = false
	coverage = false
	_refresh()
	_select(clampi(selected,0,maxi(0,members.size()-1)))


# 装备对速度的影响在战斗副本上计算，原个体的面板和存档不变。
func _member(source: Dictionary) -> Dictionary:
	var u := source.duplicate(true)
	Growth.ensure(u)
	GearEffects.new().register(0,u,true)
	var skills := Growth.skills(u)
	var attacks := []
	for key in u.moves:
		if skills[key].kind == "attack": attacks.append(skills[key])
	return {"unit":u,"skills":skills,"attacks":attacks}


func _refresh() -> void:
	members.clear()
	physical = 0
	special = 0
	for u in journey.party:
		var member := _member(u)
		members.append(member)
		for move in member.attacks:
			if move.physical: physical += 1
			else: special += 1
	_refresh_abilities()
	var scores := members.map(func(m): return m.unit.speed)
	fastest = scores.max() if not scores.is_empty() else 0
	slowest = scores.min() if not scores.is_empty() else 0
	column = 0
	covered = 0
	var priority := -1
	for element in TYPES:
		var weak := []
		var resist := []
		var counters := {}
		for i in members.size():
			var incoming := Duel.multiplier(element,members[i].unit.element)
			if incoming > 1: weak.append(i)
			if incoming < 1: resist.append(i)
			# 一名队员对同一属性只计一次。示例选能克制且耗能较少的招式。
			for move in members[i].attacks:
				if Duel.multiplier(move.element,element) <= 1: continue
				if not counters.has(i) or move.cost < counters[i].cost: counters[i] = move
		matchup[element] = {"weak":weak,"resist":resist,"counters":counters}
		if not counters.is_empty(): covered += 1
		var score := weak.size()*10 + int(resist.is_empty())*2 + int(counters.is_empty())
		if element != "无" and score > priority:
			priority = score
			column = TYPES.find(element)


func _select(i: int) -> void:
	if i < 0 or i >= members.size(): return
	slot = i
	field_column = TYPES.find(Powers.element(members[slot].unit.id))
	relatives.clear()
	other = 0
	for in_box in [false,true]:
		var group: Array = journey.storage if in_box else journey.party
		for n in group.size():
			if not in_box and n == slot: continue
			if group[n].id == members[slot].unit.id:
				relatives.append({"unit":group[n],"place":("仓库" if in_box else "队伍")+str(n+1)})
	queue_redraw()


func _row(i: int) -> Rect2:
	return Rect2(64,164+71*i,426,65)


func _tab(family:bool,abilities:bool) -> void:
	comparing=family
	coverage=abilities


func _training() -> void:
	if members.is_empty() or training_card: return
	training_card=TrainingCard.new()
	add_child(training_card)
	training_card.closed.connect(_close_training)
	training_card.open(journey.party[slot],false)
	queue_redraw()


func _close_training() -> void:
	training_card.hide()
	training_card.queue_free()
	training_card=null
	queue_redraw()


# 野外只看同行者的基础属性。终极技解锁看等级，能否上场另看存活状态。
func _refresh_abilities() -> void:
	field_count=0
	unlocked=0
	standing=0
	active_families.clear()
	active_types.clear()
	ultimates.clear()
	for element in TYPES: field_crew[element]=[]
	for mode in Powers.MODES: modes[mode]=0
	for i in members.size():
		var u:Dictionary=members[i].unit
		var kind:=Powers.element(u.id)
		if field_crew[kind].is_empty(): field_count+=1
		field_crew[kind].append(i)
		var move:=Ultimate.info(u.id)
		ultimates.append(move)
		if move.is_empty() or u.level<Ultimate.LEVEL: continue
		unlocked+=1
		if u.hp<=0: continue
		standing+=1
		active_families[u.id]=true
		active_types[move.element]=true
		modes[Powers.mode(u.id,move)]+=1


func _ability_box(i:int) -> Rect2:
	return Rect2(554+(i%5)*132,165+floori(i/5.0)*70,125,63)


func _field_tip(element:String) -> String:
	var slots:Array=field_crew[element]
	if slots: return "%s具备此能力，靠近对应地点按 Enter。"%_numbers(slots)
	for u in journey.storage:
		if Powers.element(u.id)==element:
			return "队伍缺%s属性。可从仓库换入%s。"%[element,_title(u)]
	return "队伍缺%s属性。到图鉴按 G，选择「%s系」查找已见伙伴。"%[element,element]


func _draw_abilities() -> void:
	caption("队员终极技",Vector2(138,134),21,TEXT)
	badge(Rect2(293,117,188,34),"已解锁  %d / %d"%[unlocked,members.size()],MINT,18,TIDE)
	for i in 6:
		var box:=_row(i)
		if i>=members.size():
			plaque(box,WASH,7)
			caption("空位",box.get_center(),15,SUB,regular)
			continue
		var u:Dictionary=members[i].unit
		var move:Dictionary=ultimates[i]
		var ready:bool=not move.is_empty() and u.level>=Ultimate.LEVEL
		var y:=box.get_center().y
		tile(box,i==slot,box.has_point(pointer))
		cap(Rect2(77,y-13,26,26),str(i+1),false,15)
		_portrait(u,Vector2(136,y),54)
		caption(_title(u),Vector2(232,y-12),fit_px(_title(u),129,18),TEXT)
		var level:="Lv.%d"%u.level
		if u.hp<=0: level+=" · 已倒下"
		caption(level,Vector2(232,y+13),15,RUST if u.hp<=0 else SUB)
		badge(Rect2(304,y-16,32,32),u.element,Color(TONES[TYPES.find(u.element)]),17)
		var label:String=move.get("name","")
		caption(label,Vector2(408,y-12),fit_px(label,123,18),TEXT)
		var status:="Lv.%d 解锁"%Ultimate.LEVEL
		if ready: status=Powers.mode(u.id,move)+" · 已解锁"
		caption(status,Vector2(408,y+13),15,TIDE if ready else RUST)
	hint("↑ ↓","选队员",Vector2(170,625))
	hint("← →","查能力",Vector2(381,625))
	caption("野外能力",Vector2(610,135),21,TEXT)
	caption("有对应属性的伙伴同行即可",Vector2(811,135),16,SUB,regular)
	badge(Rect2(1000,117,207,35),"已覆盖  %d / %d 系"%[field_count,TYPES.size()],MINT,18,TIDE)
	for i in TYPES.size():
		var type:String=TYPES[i]
		var box:=_ability_box(i)
		var center:=box.get_center()
		var n:int=field_crew[type].size()
		tile(box,field_column==i,box.has_point(pointer),FOAM if n else PALE)
		badge(Rect2(box.position+Vector2(9,11),Vector2(37,40)),"",Color(TONES[i]) if n else WASH)
		Powers.icon(self,type,box.position+Vector2(27,31))
		caption(Powers.NAMES[type],center+Vector2(20,-12),16,TEXT)
		caption("%s · %d 只"%[type,n] if n else type+" · 缺",center+Vector2(20,12),15,TIDE if n else RUST)
	var selected:String=TYPES[field_column]
	_line(327,selected+"系",Powers.NAMES[selected]+"    ·    "+Powers.places(selected,journey.marks),Color(TONES[field_column]),TEXT)
	_line(366,"同行",_field_tip(selected),GLASS,TIDE)
	divider(554,398,655)
	caption("终极技",Vector2(598,427),21,TEXT)
	caption("共 %d 种招式   ·   覆盖 %d 系"%[active_families.size(),active_types.size()],Vector2(817,427),17,SUB,regular)
	badge(Rect2(1000,410,207,35),"已解锁且存活  %d / %d"%[standing,members.size()],MINT if standing else SUN,17,TIDE if standing else RUST)
	for i in Powers.MODES.size():
		var mode:String=Powers.MODES[i]
		badge(Rect2(555+i*165,460,157,36),"%s   %d 只"%[mode,modes[mode]],GLASS if modes[mode] else WASH,17,TIDE if modes[mode] else SUB)
	var focus:Dictionary=ultimates[slot]
	var unit:Dictionary=members[slot].unit
	_line(530,"%d 号"%(slot+1),"%s   ·   %s   ·   %s"%[focus.name,focus.role,Powers.mode(unit.id,focus)],GLASS,TIDE)
	caption(focus.desc,Vector2(882,567),fit_px(focus.desc,650,17,regular),TEXT,regular)
	var note:="全队共用 %d 点能量，满后可选一只施放。"%Ultimate.MAX_CHARGE
	if unit.level<Ultimate.LEVEL: note="再升 %d 级自动解锁，可先查看演出。"%(Ultimate.LEVEL-unit.level)
	elif unit.hp<=0: note="已倒下，恢复生命后可上场。野外能力仍可用。"
	caption(note,Vector2(754,622),fit_px(note,395,17),SUB)
	command(INSPECT,"Enter","查看与预览",true,INSPECT.has_point(pointer),18)


func _column(i: int) -> Rect2:
	return Rect2(684+53*i,164,49,174)


func _step(direction: int) -> void:
	if coverage: field_column = posmod(field_column+direction,TYPES.size())
	elif not comparing: column = posmod(column+direction,TYPES.size())
	elif not relatives.is_empty(): other = posmod(other+direction,relatives.size())


func handle_input(event: InputEvent) -> void:
	if training_card:
		training_card.handle(event)
		return
	if event is InputEventMouseMotion:
		pointer = event.position
	elif event is InputEventMouseButton and event.pressed:
		pointer = event.position
		if event.button_index == MOUSE_BUTTON_LEFT:
			if BACK.has_point(pointer): closed.emit()
			elif OVERVIEW.has_point(pointer): _tab(false,false)
			elif FAMILY.has_point(pointer): _tab(true,false)
			elif ABILITIES.has_point(pointer): _tab(false,true)
			elif coverage and INSPECT.has_point(pointer): _training()
			elif comparing and PREV.has_point(pointer): _step(-1)
			elif comparing and NEXT.has_point(pointer): _step(1)
			else:
				for i in members.size():
					if _row(i).has_point(pointer): _select(i)
				if coverage:
					for i in TYPES.size():
						if _ability_box(i).has_point(pointer): field_column=i
				elif not comparing:
					for i in TYPES.size():
						if _column(i).has_point(pointer): column = i
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var delta_index := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
			if pointer.x < 510 and not members.is_empty(): _select(posmod(slot+delta_index,members.size()))
			else: _step(delta_index)
	elif event is InputEventKey and event.pressed and not event.echo:
		pointer = Vector2(-1,-1)
		var key: int = event.keycode if event.keycode else event.physical_keycode
		if key in [KEY_ESCAPE,KEY_H,KEY_P]: closed.emit()
		elif key == KEY_TAB: _tab(not comparing,false)
		elif key == KEY_U: _tab(false,not coverage)
		elif coverage and key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: _training()
		elif key in [KEY_LEFT,KEY_A]: _step(-1)
		elif key in [KEY_RIGHT,KEY_D]: _step(1)
		elif key >= KEY_1 and key <= KEY_6: _select(key-KEY_1)
		elif not members.is_empty():
			if key in [KEY_UP,KEY_W]: _select(posmod(slot-1,members.size()))
			elif key in [KEY_DOWN,KEY_S]: _select((slot+1)%members.size())
	else: return
	queue_redraw()


func _title(u: Dictionary) -> String:
	return u.nickname if u.get("nickname","") != "" else u.name


func _portrait(u: Dictionary, center: Vector2, limit: float) -> void:
	var art := preload("unit_portrait.gd").texture(u)
	var extent := art.get_size() * limit / maxf(art.get_width(),art.get_height())
	draw_texture_rect(art,Rect2(center-extent/2,extent),false)


func _draw() -> void:
	if journey == null or training_card: return
	wash()
	bell(Vector2(71,58),3)
	caption("队伍分析",Vector2(188,58),31,TEXT)
	badge(Rect2(278,40,207,37),"当前队伍   %d / 6" % members.size(),FOAM,18,TIDE)
	tab_key(OVERVIEW,"属性与配招",not comparing and not coverage,20)
	tab_key(FAMILY,"Tab  同族对比",comparing,18)
	tab_key(ABILITIES,"U  能力覆盖",coverage,18)
	command(BACK,"Esc","返回",false,BACK.has_point(pointer))
	if members.is_empty(): return
	shell(Rect2(42,101,470,576))
	shell(Rect2(530,101,707,576))
	if coverage:
		_draw_abilities()
		return
	_draw_team()
	if comparing: _draw_family()
	else: _draw_chart()


func _draw_team() -> void:
	caption("速度分布",Vector2(127,134),21,TEXT)
	var spread := "%d – %d" % [slowest,fastest] if slowest != fastest else str(fastest)
	badge(Rect2(203,118,106,32),spread,GLASS,18,TIDE)
	caption("含装备加成",Vector2(424,135),16,SUB)
	for i in 6:
		var box := _row(i)
		var y := box.get_center().y
		if i >= members.size():
			plaque(box,WASH,7)
			caption("空位",box.get_center(),15,SUB,regular)
			continue
		var u: Dictionary = members[i].unit
		tile(box,i==slot,box.has_point(pointer))
		cap(Rect2(77,y-13,26,26),str(i+1),false,15)
		_portrait(u,Vector2(139,y),55)
		var title := _title(u)
		caption(title,Vector2(231,y-11),fit_px(title,121,18),TEXT)
		var level := "Lv.%d" % u.level if u.hp else "已倒下"
		caption(level,Vector2(231,y+14),15,SUB if u.hp else RUST)
		badge(Rect2(305,y-16,32,32),u.element,Color(TONES[TYPES.find(u.element)]),17)
		caption(str(u.speed),Vector2(412,y-11),19,TEXT)
		bar(Rect2(356,y+8,112,10),float(u.speed)/fastest,SPRING if u.speed==fastest else OCEAN)
	hint("↑ ↓","选队员",Vector2(170,625))
	hint("← →","换同族" if comparing else "选属性",Vector2(381,625))


func _draw_chart() -> void:
	caption("属性攻守",Vector2(608,135),21,TEXT)
	caption("按队员计数，含倒下者",Vector2(821,135),16,SUB,regular)
	badge(Rect2(996,117,213,36),"打击覆盖   %d / 9 系" % covered,MINT,18,TIDE)
	for row in 3:
		caption(["弱点  ×1.5","抵抗  ×0.75","克制  ×1.5"][row],Vector2(612,229+43*row),17,[RUST,TIDE,TEXT][row])
	for i in TYPES.size():
		var box := _column(i)
		var data: Dictionary = matchup[TYPES[i]]
		var x := box.get_center().x
		tile(box,i==column,box.has_point(pointer),PALE)
		badge(Rect2(x-16,173,32,31),TYPES[i],Color(TONES[i]),17)
		for row in 3:
			var n: int = [data.weak,data.resist,data.counters][row].size()
			var y := 229+43*row
			if n:
				badge(Rect2(x-16,y-15,32,30),str(n),[SUN,MINT,Color("cfebfa")][row],18,[RUST,TIDE,TEXT][row])
			else: caption("–",Vector2(x,y),17,SUB)
	var element: String = TYPES[column]
	var data: Dictionary = matchup[element]
	_line(376,"接招",_defense(element,data),SUN,RUST)
	_line(416,"出招",_offense(element,data),GLASS,TIDE)
	divider(554,449,655)
	caption("攻击招式",Vector2(608,480),21,TEXT)
	var pct := roundi(100.0*physical/maxi(1,physical+special))
	caption("物攻  %d 招   %d%%" % [physical,pct],Vector2(813,481),18,RUST)
	caption("特攻  %d 招   %d%%" % [special,100-pct],Vector2(1099,481),18,TIDE)
	var ratio := float(physical)/maxi(1,physical+special)
	plaque(Rect2(560,506,647,13),SPRING,5)
	if physical: plaque(Rect2(560,506,647*ratio,13),ACCENT,5)
	caption("按已装备的攻击招式统计，不计防御、战中变招与临时效果。",Vector2(883,539),16,SUB,regular)
	var leaning := [0,0,0]
	for m in members:
		leaning[1+signi(m.unit.stats[1]-m.unit.stats[3])] += 1
	var distribution := "队员面板    物攻较高 %d 只    特攻较高 %d 只    两项相等 %d 只" % [leaning[2],leaning[0],leaning[1]]
	caption(distribution,Vector2(883,567),16,TIDE)
	var selected: Dictionary = members[slot]
	var tags := PackedStringArray()
	for move in selected.attacks:
		tags.append("%s·%s" % [move.element,"物" if move.physical else "特"])
	var weak := PackedStringArray()
	for key in TYPES:
		if slot in matchup[key].weak: weak.append(key)
	var risk := "弱点  "+"、".join(weak) if not weak.is_empty() else "没有属性弱点"
	_line(602,"%d 号" % (slot+1),risk+"      攻击  "+"   ".join(tags),GLASS,TIDE)
	_line(640,"配招",_balance(selected),MINT,TIDE)


func _line(y: int, label: String, value: String, fill: Color, ink: Color) -> void:
	badge(Rect2(555,y-15,72,30),label,fill,16,ink)
	caption(value,Vector2(924,y),fit_px(value,560,17),TEXT)


func _numbers(indices: Array) -> String:
	var ids := PackedStringArray()
	for i in indices: ids.append(str(i+1))
	return "、".join(ids)+" 号"


func _defense(element: String, data: Dictionary) -> String:
	if element == "无": return "无属性招式对全队都是普通伤害，属性倍率 ×1。"
	var note := "%s系招式克制 %s。" % [element,_numbers(data.weak)] if data.weak else "%s系招式不克制队员。" % element
	for i in data.resist:
		if members[i].unit.hp > 0: return note+"可让 %d 号%s抵抗。" % [i+1,_title(members[i].unit)]
	if data.resist: return note+"能抵抗的 %s已倒下，先恢复。" % _numbers(data.resist)
	if not data.weak: return note+"全队都按 ×1 承伤。"
	for u in journey.storage:
		if u.hp > 0 and Duel.multiplier(element,u.element) < 1:
			return note+"仓库的%s能抵抗，可换入。" % _title(u)
	for kind in TYPES:
		if Duel.multiplier(element,kind) < 1: return note+"试着带一只%s系来抵抗。" % kind
	return note+"没有抵抗属性，优先让其他属性接招。"


func _offense(element: String, data: Dictionary) -> String:
	if element == "无": return "无属性没有弱点，覆盖只统计另九系。"
	for i in data.counters:
		if members[i].unit.hp <= 0: continue
		var move: Dictionary = data.counters[i]
		return "对%s系，可用 %d 号的「%s」打克制，消耗 %d EP。" % [element,i+1,move.name,move.cost]
	if data.counters: return "能克制%s系的 %s已倒下，先恢复。" % [element,_numbers(data.counters.keys())]
	for i in members.size():
		var m: Dictionary = members[i]
		if m.unit.hp <= 0: continue
		for move in m.skills:
			if move.level <= m.unit.level and move.kind=="attack" and Duel.multiplier(move.element,element)>1:
				return "缺少对%s系的克制。给 %d 号装上已解锁的「%s」。" % [element,i+1,move.name]
	for kind in TYPES:
		if Duel.multiplier(kind,element)>1: return "还不能克制%s系。找会%s系攻击的伙伴补位。" % [element,kind]
	return ""


func _balance(m: Dictionary) -> String:
	var wants_physical := physical < special
	if absi(physical-special) <= 1:
		return "两类招式数量接近。对手物防高用特攻，特防高用物攻。"
	var kind := "物攻" if wants_physical else "特攻"
	for id in m.skills.size():
		var move: Dictionary = m.skills[id]
		if move.kind != "attack" or move.physical != wants_physical: continue
		if move.level <= m.unit.level and id not in m.unit.moves:
			return "全队%s偏少。%d 号可选「%s」，记得留一招 0 EP。" % [kind,slot+1,move.name]
	var defense := "特防" if wants_physical else "物防"
	return "全队%s偏少。遇到%s高的对手，带上擅长%s的伙伴。" % [kind,defense,kind]


func _differences(left: Dictionary, right: Dictionary) -> String:
	var labels := PackedStringArray()
	for field in [["level","等级"],["stage","形态"],["iv","个体值"],["points","加点"],["trait","词条"],["moves","配招"]]:
		if left[field[0]] != right[field[0]]: labels.append(field[1])
	if left.get("gear","") != right.get("gear",""): labels.append("装备")
	if Relay.selected(left) != Relay.selected(right): labels.append("接力")
	if labels.is_empty(): return "双方的培养、配招与装备一致。"
	return "、".join(labels)+"不同。"


func _draw_family() -> void:
	var current: Dictionary = members[slot].unit
	if relatives.is_empty():
		medallion(Vector2(884,311),106,GLASS)
		_portrait(current,Vector2(884,311),176)
		caption("%d 号 · %s" % [slot+1,_title(current)],Vector2(884,477),24,TEXT)
		caption("队伍与仓库中暂时没有另一只同族伙伴。",Vector2(884,529),19,SUB)
		caption("同一族的不同进化形态也可以对比。",Vector2(884,567),17,SUB,regular)
		return
	var peer: Dictionary = relatives[other]
	if not peer.has("snapshot"): peer.snapshot = _member(peer.unit).unit
	var second: Dictionary = peer.snapshot
	command(PREV,"","上一只",false,PREV.has_point(pointer))
	command(NEXT,"","下一只",false,NEXT.has_point(pointer))
	caption("同族伙伴    %d / %d" % [other+1,relatives.size()],Vector2(882,144),21,TEXT)
	for i in 2:
		var u: Dictionary = current if i==0 else second
		var x := 711+336*i
		var place := ("队伍%d" % (slot+1)) if i==0 else String(peer.place)
		tile(Rect2(x-154,180,312,90),false,false,GLASS if i==0 else PALE)
		_portrait(u,Vector2(x-109,224),75)
		var title := "%s  %s  Lv.%d" % [place,_title(u),u.level]
		caption(title,Vector2(x+41,207),fit_px(title,216,18),TEXT)
		caption(u.name+" · "+u["trait"].name,Vector2(x+41,241),16,TIDE)
	for pair in [["六维",608],["左",718],["右",828],["右 − 左",935],["个体值差",1053],["加点差",1162]]:
		caption(pair[0],Vector2(pair[1],296),16,SUB)
	for i in 6:
		var y := 333 + i*37
		if i%2==0: plaque(Rect2(555,y-17,655,34),PALE,5)
		caption(Growth.STAT_NAMES[i],Vector2(608,y),17,TEXT)
		caption(str(current.stats[i]),Vector2(718,y),18,TEXT)
		caption(str(second.stats[i]),Vector2(828,y),18,TEXT)
		for index in 3:
			var key: String = ["stats","iv","points"][index]
			var diff: int = second[key][i] - current[key][i]
			caption("%+d" % diff if diff else "–",Vector2(935+index*114,y),17,TIDE if diff>0 else (RUST if diff else SUB))
	divider(555,541,655)
	_line(564,"装备","%s    /    %s" % [Gear.name_of(current.get("gear","")),Gear.name_of(second.get("gear",""))],MINT,TIDE)
	_line(599,"接力","%s    /    %s" % [Relay.info(Relay.selected(current)).name,Relay.info(Relay.selected(second)).name],GLASS,TIDE)
	_line(634,"差异",_differences(current,second),SUN,RUST)
