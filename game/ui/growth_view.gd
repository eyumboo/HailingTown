extends "res://ui/porcelain.gd"
## 同一精灵在队伍与仓库中共用一份成长数据。修改后立即通知外层保存。

signal changed
signal closed
signal gear_requested

const Forms := preload("../core/forms.gd")
const Gear := preload("../core/gear.gd")
const Growth = preload("res://battle/growth.gd")
const Roster = preload("res://art/duel/roster.gd")
const Relay := preload("../battle/relay.gd")
const Loadouts := preload("../core/loadouts.gd")
const Advice := preload("training_advice.gd")
const TrainingCard := preload("training_card.gd")
const ULTIMATE := Rect2(86,286,342,43)
const BACK := Rect2(1093,40,132,50)
const STATS := Rect2(487,40,91,50)
const MOVES := Rect2(584,40,91,50)
const RELAY := Rect2(681,40,77,50)
const LOADOUTS := Rect2(764,40,94,50)
const SUGGEST := Rect2(864,40,80,50)
const GEAR := Rect2(950,40,137,50)
const STORE := Rect2(519,601,270,51)
const AUTO := Rect2(822,120,184,43)
const REFUND := Rect2(1020,120,180,43)
const EQUIP := Rect2(990,601,204,51)
const FREE_RULE := "至少保留一招 0 EP 技能，防御也算。"
const TYPES := {"水":"82dbfa","火":"ff9a65","风":"89edd9","土":"ffbc7e","雷":"ffe78d","木":"b5ed79","冰":"a4edff","光":"ffec9e","暗":"cfacff","无":"eee5d2"}
var unit: Dictionary
var skills: Array
enum Page { STATS, MOVES, RELAY, SUGGEST, LOADOUTS }
var page := Page.STATS
var trip
var setup_slot := 0
var confirming := false
var training: bool:
	get: return page == Page.STATS
var relays: Array
var relay_pick := 0
var advice: Dictionary
var ultimate: Dictionary
var training_card: TrainingCard
var row := 0
var slot := 0
var pick := 0
var tip := ""
var pointer := Vector2(-1,-1)


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func show_unit(u: Dictionary, progress = null) -> void:
	if training_card: _close_training()
	trip = progress
	setup_slot = 0
	confirming = false
	unit = u
	Growth.ensure(unit)
	skills = Growth.skills(unit)
	pick = unit.moves[slot]
	relays = Relay.pool(unit.id)
	relay_pick = relays.find(Relay.selected(unit))
	advice = Advice.plan(unit)
	ultimate = TrainingCard.Ultimate.info(unit.id)
	tip = ""
	queue_redraw()


func show_advice() -> void:
	_page(Page.SUGGEST)


func _training() -> void:
	if ultimate.is_empty() or training_card or confirming: return
	training_card=TrainingCard.new()
	add_child(training_card)
	training_card.closed.connect(_close_training)
	training_card.open(unit,false)
	queue_redraw()


func _close_training() -> void:
	training_card.hide()
	training_card.queue_free()
	training_card=null
	queue_redraw()


func _choose_tab(stats: bool) -> void:
	_page(Page.STATS if stats else Page.MOVES)


func _page(selected: Page) -> void:
	page = selected
	confirming = false
	# 手动加点、洗点和按定位分配都会改变高阶本系招的物理 / 特殊类别。
	if page != Page.STATS: skills = Growth.skills(unit)
	if page==Page.SUGGEST: advice=Advice.plan(unit)
	if page == Page.RELAY: relay_pick = relays.find(Relay.selected(unit))
	tip = ""
	queue_redraw()


func _choose_slot(i: int) -> void:
	slot = i
	pick = unit.moves[slot]
	tip = ""
	queue_redraw()


func _apply() -> void:
	if page == Page.LOADOUTS:
		_apply_setup()
		return
	if page == Page.RELAY:
		_set_relay()
		return
	if page == Page.SUGGEST:
		_use_advice()
		return
	if training:
		if Growth.spend(unit,row):
			tip = "%s已分配 1 点，实际值 +%d。" % [Growth.STAT_NAMES[row],3 if row == 0 else 1]
		else:
			tip = "速度已达上限，请选择其他属性。" if row == 5 and unit.speed >= Growth.Battle.BAR_SIZE else _empty_tip()
			queue_redraw()
			return
	else:
		if skills[pick].level > unit.level:
			tip = "达到 Lv.%d 后解锁" % skills[pick].level
			queue_redraw()
			return
		if unit.moves[slot] == pick:
			tip = "这招已在第 %d 槽" % (slot+1)
			queue_redraw()
			return
		if not Growth.equip(unit,slot,pick):
			tip = FREE_RULE
			queue_redraw()
			return
		tip = "%s已装备至第 %d 槽" % [skills[pick].name,slot+1]
	changed.emit()
	queue_redraw()


func _set_relay() -> void:
	if relay_pick < 0 or relay_pick >= relays.size(): return
	var key: String = relays[relay_pick]
	if key == Relay.selected(unit):
		tip = "这招已在接力槽中。"
	else:
		unit.relay = key
		tip = "已装备「%s」，四个主动槽保持不变。" % Relay.info(key).name
		changed.emit()
	queue_redraw()


func _use_advice() -> void:
	var moves: Array = advice.moves
	if moves == unit.moves:
		tip = "当前四招已与推荐一致。"
	elif Growth.valid_moves(unit,moves):
		# 第一槽是免费技。先在副本依次通过原配招检查，全部成功才通知一次保存。
		var draft := unit.duplicate(true)
		for i in moves.size():
			if not Growth.equip(draft,i,moves[i]): return
		unit.moves = draft.moves
		pick = unit.moves[slot]
		tip = "已采用四招。接力、装备和配招组保持不变。"
		changed.emit()
	else: tip = "当前等级无法使用这套配招。"
	queue_redraw()


func _empty_tip() -> String:
	return "暂无可用点数，升级后会自动加点。" if unit.level == 1 else "暂无剩余点数，可按 R 洗点后重新分配。"


func _auto_spend() -> void:
	var spent := Growth.auto_spend(unit)
	if spent > 0:
		tip = "已按「%s」定位分配剩余 %d 点。" % [Growth.role_name(unit),spent]
		changed.emit()
	else:
		tip = _empty_tip()
	queue_redraw()


func _refund() -> void:
	var before := Growth.free_points(unit)
	if unit.points.max() > 0:
		Growth.refund(unit)
		tip = "已返还 %d 点，可手动分配或按 A 一键加点。" % (Growth.free_points(unit)-before)
		changed.emit()
	else:
		tip = "暂无已分配的属性点。"
	queue_redraw()


func _stat_box(i:int) -> Rect2:
	return Rect2(519,228+57*i,674,51)


func _slot_box(i:int) -> Rect2:
	return Rect2(516+172*i,128,165,68)


func _skill_box(i:int) -> Rect2:
	return Rect2(519,229+36*i,674,33)


func _relay_box(i: int) -> Rect2:
	return Rect2(519,233+86*i,674,77)


func _setup_box(i: int) -> Rect2:
	return Rect2(519,240+103*i,674,94)


func _choose_setup(i: int) -> void:
	setup_slot = posmod(i,Loadouts.COUNT)
	confirming = false
	tip = ""
	queue_redraw()


func _same(row_data: Dictionary) -> bool:
	return not row_data.is_empty() and row_data.moves == unit.moves and row_data.relay == Relay.selected(unit)


func _store_setup() -> void:
	var saved := Loadouts.get_slot(unit,setup_slot)
	if _same(saved):
		tip = "该组已保存当前配招。"
	elif not saved.is_empty() and not confirming:
		confirming = true
		tip = "用当前四招和接力覆盖第 %d 组？" % (setup_slot+1)
	elif trip.save_loadout(unit,setup_slot) if trip != null else Loadouts.store(unit,setup_slot):
		confirming = false
		tip = "已保存到第 %d 组。" % (setup_slot+1)
		changed.emit()
	else:
		confirming = false
		tip = "无法保存，请检查已解锁的四招、0 EP 技能和接力。"
	queue_redraw()


func _apply_setup() -> void:
	if confirming:
		_store_setup()
		return
	var saved := Loadouts.get_slot(unit,setup_slot)
	if saved.is_empty(): tip = "此组尚无可用配招，按 S 保存当前配招。"
	elif _same(saved): tip = "当前已使用这组配招。"
	elif trip.apply_loadout(unit,setup_slot) if trip != null else Loadouts.apply(unit,setup_slot):
		pick = unit.moves[slot]
		relay_pick = relays.find(Relay.selected(unit))
		tip = "已应用第 %d 组，装备和属性点保持不变。" % (setup_slot+1)
		changed.emit()
	else: tip = "该组暂不可用，已保留当前配招。"
	queue_redraw()


func handle(event: InputEvent) -> void:
	if training_card:
		training_card.handle(event)
		return
	if event is InputEventMouseMotion:
		pointer = event.position
		queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = event.position
		pointer = at
		if page == Page.LOADOUTS and event.double_click: return
		if confirming:
			if BACK.has_point(at) or STORE.has_point(at): _choose_setup(setup_slot)
			elif EQUIP.has_point(at): _apply_setup()
			return
		if BACK.has_point(at): closed.emit()
		elif ULTIMATE.has_point(at) and not ultimate.is_empty(): _training()
		elif GEAR.has_point(at): gear_requested.emit()
		elif STATS.has_point(at): _choose_tab(true)
		elif MOVES.has_point(at): _choose_tab(false)
		elif RELAY.has_point(at): _page(Page.RELAY)
		elif LOADOUTS.has_point(at): _page(Page.LOADOUTS)
		elif SUGGEST.has_point(at): _page(Page.SUGGEST)
		elif page == Page.LOADOUTS:
			for i in Loadouts.COUNT:
				if _setup_box(i).has_point(at): _choose_setup(i)
			if STORE.has_point(at): _store_setup()
			elif EQUIP.has_point(at): _apply_setup()
		elif page == Page.RELAY:
			for i in relays.size():
				if _relay_box(i).has_point(at):
					relay_pick = i
					tip = ""
					if event.double_click: _apply()
			if EQUIP.has_point(at): _apply()
		elif page == Page.SUGGEST:
			if EQUIP.has_point(at): _apply()
		elif training:
			if REFUND.has_point(at): _refund()
			elif AUTO.has_point(at): _auto_spend()
			for i in 6:
				if _stat_box(i).has_point(at):
					row = i
					tip = ""
					if at.x >= 1120: _apply()
		else:
			for i in 4:
				if _slot_box(i).has_point(at): _choose_slot(i)
			for i in skills.size():
				if _skill_box(i).has_point(at):
					pick = i
					tip = ""
					if event.double_click: _apply()
			if EQUIP.has_point(at): _apply()
		queue_redraw()
		return
	if not (event is InputEventKey and event.pressed and not event.echo): return
	pointer = Vector2(-1,-1)
	var key: int = event.keycode if event.keycode else event.physical_keycode
	var direction := int(key in [KEY_DOWN,KEY_S])-int(key in [KEY_UP,KEY_W])
	if confirming:
		if key == KEY_ESCAPE: _choose_setup(setup_slot)
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: _apply_setup()
		return
	tip = ""
	if key in [KEY_ESCAPE,KEY_I]: closed.emit()
	elif key == KEY_E: gear_requested.emit()
	elif key == KEY_J: _page(Page.RELAY)
	elif key == KEY_K: _page(Page.LOADOUTS)
	elif key == KEY_B: _page(Page.SUGGEST)
	elif key == KEY_U: _training()
	elif key == KEY_TAB: _choose_tab(page == Page.MOVES)
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: _apply()
	elif page == Page.LOADOUTS:
		if key >= KEY_1 and key <= KEY_3: _choose_setup(key-KEY_1)
		elif key == KEY_S: _store_setup()
		elif key in [KEY_LEFT,KEY_UP,KEY_A,KEY_W]: _choose_setup(setup_slot-1)
		elif key in [KEY_RIGHT,KEY_DOWN,KEY_D]: _choose_setup(setup_slot+1)
	elif page == Page.RELAY and not relays.is_empty():
		if key >= KEY_1 and key < KEY_1 + relays.size(): relay_pick = key-KEY_1
		elif direction: relay_pick = posmod(relay_pick+direction,relays.size())
	elif training:
		if key == KEY_R: _refund()
		elif key == KEY_A: _auto_spend()
		elif key in [KEY_RIGHT,KEY_D]: _apply()
		elif key >= KEY_1 and key <= KEY_6: row = key-KEY_1
		elif direction: row = posmod(row+direction,6)
	elif page == Page.MOVES:
		if key >= KEY_1 and key <= KEY_4: _choose_slot(key-KEY_1)
		elif key in [KEY_RIGHT,KEY_D]: _choose_slot((slot+1)%4)
		elif key in [KEY_LEFT,KEY_A]: _choose_slot(posmod(slot-1,4))
		elif direction: pick = posmod(pick+direction,skills.size())
	queue_redraw()


func _draw() -> void:
	if unit.is_empty() or training_card: return
	wash()
	shell(Rect2(54,40,405,636))
	shell(Rect2(487,103,738,573))
	command(BACK,"Esc","返回",false,BACK.has_point(pointer))
	tab_key(STATS,"成长属性",training,18)
	tab_key(MOVES,"主动招式",page==Page.MOVES,18)
	tab_key(RELAY,"J  接力",page==Page.RELAY,18)
	tab_key(LOADOUTS,"K  配招组",page==Page.LOADOUTS,17)
	tab_key(SUGGEST,"B  推荐",page==Page.SUGGEST,18)
	command(GEAR,"E",Gear.name_of(unit.get("gear","")) if unit.get("gear","") else "穿戴装备",false,GEAR.has_point(pointer),16)
	var tone := Color(TYPES[unit.element])
	var title: String = unit.nickname if unit.get("nickname","") else unit.name
	caption(title,Vector2(208,88),fit_px(title,252,31),TEXT)
	badge(Rect2(346,70,64,37),unit.element+"系",tone,18)
	var art := preload("unit_portrait.gd").texture(unit)
	var featured:=not ultimate.is_empty()
	var center:=Vector2(256,198 if featured else 223)
	var size_px := art.get_size()*minf(318.0/art.get_width(),(158.0 if featured else 208.0)/art.get_height())
	medallion(center,79 if featured else 104,tone)
	draw_texture_rect(art,Rect2(center-size_px*0.5,size_px),false)
	if featured:
		var status:="已解锁" if unit.level>=TrainingCard.Ultimate.LEVEL else "Lv.%d 解锁"%TrainingCard.Ultimate.LEVEL
		command(ULTIMATE,"U","终极技  %s  ·  %s"%[ultimate.name,status],true,ULTIMATE.has_point(pointer),16)
	if unit.get("loan",false):
		badge(Rect2(88,336,338,30),"借用伙伴 · 到精灵研究所查看收养委托",SUN,16,RUST)
	elif unit.get("rare",false):
		badge(Rect2(88,336,338,30),"珍稀伙伴  ·  "+preload("unit_portrait.gd").Catalog.Source.STORY[unit.id][0],SUN,16,RUST)
	else:
		badge(Rect2(198,336,116,30),"正式伙伴",MINT,16,TIDE)
	var need := Growth.needed(unit.level)
	caption("Lv.%d" % unit.level,Vector2(133,387),23,TEXT)
	caption("HP   %d / %d" % [unit.hp,unit.max_hp],Vector2(321,387),20,TIDE)
	var ratio: float = float(unit.xp)/need if need else 1.0
	bar(Rect2(88,410,338,11),ratio,OCEAN)
	caption("经验    %d / %d" % [unit.xp,need] if need else "已达等级上限  Lv.%d" % Growth.MAX_LEVEL,Vector2(256,443),17,SUB)
	for i in 2:
		var perk: Dictionary = unit.talent if i == 0 else unit["trait"]
		var y := 492 + i*74
		divider(87,y-25,338)
		var enhanced: bool = i == 0 and perk.enhanced
		badge(Rect2(92,y-8,76,35),"天赋" if i == 0 else "词条",SUN if enhanced else (MINT if i==0 else GLASS),17,RUST if enhanced else TEXT)
		caption(perk.name + ("  ·  已强化" if enhanced else ""),Vector2(287,y-1),20,TEXT)
		caption(perk.desc,Vector2(287,y+28),fit_px(perk.desc,257,16,regular),SUB,regular)
	var stage: int = unit.get("stage",0)
	var next := Forms.threshold(unit.id,stage)
	var label := "最终形态"
	if unit.id in Forms.AWAKEN and stage==0: label="列传觉醒 → "+Forms.title(unit.id,1)
	if next:
		label = "%d 级 → %s  ·  %d 级起可用潮晶" % [next,Forms.title(unit.id,stage+1),Forms.crystal_level(unit.id,stage)]
	badge(Rect2(73,621,367,37),label,GLASS,17,TIDE)
	match page:
		Page.STATS: _stats()
		Page.MOVES: _moves()
		Page.RELAY: _draw_relay()
		Page.SUGGEST: _draw_advice()
		Page.LOADOUTS: _draw_setups()


func _setup_line(data: Dictionary, y: float) -> void:
	for i in 4:
		var move: Dictionary = skills[data.moves[i]]
		var x := 654+113*i
		var label := Growth.skill_label(move)
		caption(label,Vector2(x,y-14),fit_px(label,106,17),TEXT)
		badge(Rect2(x-30,y+3,60,26),"%d EP" % move.cost,MINT if move.cost==0 else WASH,15,TIDE if move.cost==0 else SUB)
	var relay := Relay.info(data.relay)
	caption(relay.name,Vector2(1119,y-14),fit_px(relay.name,129,17),TIDE)
	badge(Rect2(1083,y+3,72,26),"接力",SUN,15,RUST)


func _draw_setups() -> void:
	caption("当前配招",Vector2(583,139),20,TEXT)
	caption("只为这位伙伴保存四个主动招式和接力",Vector2(1002,139),16,SUB)
	plaque(Rect2(519,160,674,70),GLASS,8)
	badge(Rect2(531,179,60,31),"使用中",MINT,15,TIDE)
	_setup_line({"moves":unit.moves,"relay":Relay.selected(unit)},195)
	for i in Loadouts.COUNT:
		var box := _setup_box(i)
		var y := box.get_center().y
		var data := Loadouts.get_slot(unit,i)
		tile(box,i==setup_slot,box.has_point(pointer))
		cap(Rect2(543,y-28,34,30),str(i+1),i==setup_slot)
		var status := "相同" if _same(data) else ("空位" if data.is_empty() else "已存")
		caption(status,Vector2(560,y+18),15,SUB)
		if data.is_empty():
			caption("按 S 将当前配招保存到这里",Vector2(886,y),17,SUB,regular)
		else:
			_setup_line(data,y)
	var selected := Loadouts.get_slot(unit,setup_slot)
	var line := tip if tip else "1 – 3  选择配招组     ·     每组至少一招 0 EP 技能，防御也算。"
	caption(line,Vector2(856,570),fit_px(line,670,17),RUST if tip else SUB)
	if confirming:
		command(STORE,"Esc","取消",false,STORE.has_point(pointer))
		command(EQUIP,"Enter","确认覆盖",true,EQUIP.has_point(pointer))
	else:
		command(STORE,"S","保存当前配招" if selected.is_empty() else "覆盖此组",selected.is_empty(),STORE.has_point(pointer))
		if selected.is_empty(): badge(EQUIP,"尚未保存",WASH,17,SUB)
		else: command(EQUIP,"Enter","应用此组",not _same(selected),EQUIP.has_point(pointer))


func _stats() -> void:
	var points := Growth.free_points(unit)
	badge(Rect2(519,122,148,38),"定位 · "+Growth.role_name(unit),GLASS,17,TIDE)
	caption("剩余点数",Vector2(716,142),17,TEXT)
	badge(Rect2(760,122,49,38),str(points),MINT if points else WASH,21)
	command(AUTO,"A","按定位加点",points>0,AUTO.has_point(pointer),17)
	command(REFUND,"R","免费洗点",false,REFUND.has_point(pointer),17)
	caption("每次升级按定位自动分配 %d 点。洗点后可手动加点，按 A 分配剩余点数。" % Growth.POINTS_PER_LEVEL,Vector2(856,181),16,SUB,regular)
	for pair in [["属性",578],["实际值",698],["个体值",922],["已分配",1053]]:
		caption(pair[0],Vector2(pair[1],211),16,SUB)
	for i in 6:
		var box := _stat_box(i)
		var y := box.get_center().y
		var on := i == row
		tile(box,on,box.has_point(pointer))
		if on: diamond(Vector2(537,y),5,DEEP)
		caption(Growth.STAT_NAMES[i],Vector2(584,y),20,TEXT)
		caption(str(unit.stats[i]),Vector2(698,y),22,TEXT)
		var ratio := clampf(float(unit.stats[i])/[480,180,180,180,180,55][i],0.0,1.0)
		bar(Rect2(742,y-5,116,10),ratio,SPRING if i < 3 else OCEAN)
		caption(str(unit.iv[i]),Vector2(922,y),18,SUB)
		var allocated: int = unit.points[i]
		if allocated:
			badge(Rect2(1015,y-15,76,30),"%d 点" % allocated,MINT,17,TIDE)
		else:
			caption("0 点",Vector2(1053,y),17,SUB)
		var add := Rect2(1120,y-20,66,40)
		if i == 5 and unit.speed >= Growth.Battle.BAR_SIZE: badge(add,"已满",WASH,16,SUB)
		elif points > 0: cap(add,"＋",on,22)
		else: badge(add,"＋",WASH,22,SUB)
	var levels := [Growth.ADVANCED_LEVEL,Growth.TALENT_LEVEL,Growth.SIGNATURE_UPGRADE_LEVEL]
	var milestones := ["高阶本系招","天赋强化","专属威力 +20%"]
	for i in levels.size():
		var reached: bool = unit.level >= levels[i]
		var text := "Lv.%d  %s" % [levels[i],milestones[i]]
		badge(Rect2(519+227*i,572,220,27),text,MINT if reached else WASH,16,TIDE if reached else SUB)
	caption(tip if tip else "生命每点 +3，其他属性每点 +1。洗点不补充 HP。",Vector2(855,614),16,RUST if tip else SUB)
	hint("↑ ↓","选择属性",Vector2(640,640))
	hint("Enter","加点",Vector2(856,640),points>0)
	hint("Tab","配置招式",Vector2(1076,640))


func _moves() -> void:
	for i in 4:
		var box := _slot_box(i)
		var name_text := Growth.skill_label(skills[unit.moves[i]])
		tab_key(box,"%d   %s" % [i+1,name_text],i==slot,18)
	caption("← → 选择要替换的槽位       ↑ ↓ 选择招式       Enter 装备或调换",Vector2(856,212),16,SUB)
	for i in skills.size():
		var skill: Dictionary = skills[i]
		var can_use: bool = unit.level >= skill.level
		var box := _skill_box(i)
		var y := box.get_center().y
		tile(box,pick==i,box.has_point(pointer),FOAM if can_use else WASH)
		var tint := TEXT if can_use else SUB
		var advanced: bool = skill.get("advanced",false)
		var marked: bool = advanced or skill.get("signature",false)
		if marked:
			var kind_tag := "高阶" if advanced else ("专属+" if skill.get("upgraded",false) else "专属")
			badge(Rect2(529,y-12,53,24),kind_tag,MINT if advanced else SUN,14,TIDE if advanced else RUST)
		var w := 103 if marked else 148
		caption(skill.name,Vector2(638 if marked else 612,y),fit_px(skill.name,w,18),tint)
		var kind := "物理" if skill.physical else "特殊"
		caption(skill.element+" · "+kind if skill.power else "防御",Vector2(754,y),16,tint)
		caption("威力 %d" % skill.power if skill.power else "减伤 50%",Vector2(884,y),16,tint)
		if skill.cost == 0 and can_use: badge(Rect2(960,y-12,64,24),"0 EP",GLASS,16,TIDE)
		else: caption("%d EP" % skill.cost,Vector2(992,y),16,tint)
		var idx: int = unit.moves.find(i)
		var tag := "槽位 %d" % (idx+1) if idx >= 0 else ("可装备" if can_use else "Lv.%d 解锁" % skill.level)
		if idx >= 0: badge(Rect2(1072,y-12,88,24),tag,MINT,15)
		else: caption(tag,Vector2(1115,y),16,tint)
	var move: Dictionary = skills[pick]
	var text := tip if tip else String(move.get("description",move.get("info","")))
	if text and text != FREE_RULE:
		caption(text,Vector2(745,611),fit_px(text,454,17),RUST if tip else TEXT)
		caption(FREE_RULE,Vector2(745,641),16,SUB)
	else:
		caption(FREE_RULE,Vector2(745,626),17,RUST if tip else TEXT)
	var unlocked: bool = unit.level >= move.level
	command(EQUIP,"Enter","装备" if unlocked else "未解锁",unlocked,EQUIP.has_point(pointer),19)


func _draw_relay() -> void:
	if relays.is_empty():
		caption("这位伙伴暂无可用的接力招式。",Vector2(856,390),20,SUB)
		return
	var current := Relay.selected(unit)
	var chosen := Relay.info(current)
	badge(Rect2(519,125,118,40),"接力槽",MINT,19,TIDE)
	caption(chosen.name,Vector2(739,145),23,TEXT)
	badge(Rect2(860,125,333,40),"%d EP   ·   1 次行动   ·   每只每战 1 次" % chosen.cost,SUN,17,RUST)
	caption("使用时换入一只可出战的后备。接力不占主动槽，不传递负面状态。",Vector2(856,195),17,SUB,regular)
	for i in relays.size():
		var move := Relay.info(relays[i])
		var box := _relay_box(i)
		var y := box.get_center().y
		tile(box,i==relay_pick,box.has_point(pointer))
		cap(Rect2(536,y-15,30,30),str(i+1))
		caption(move.name,Vector2(649,y-14),19,TEXT)
		caption("%d EP" % move.cost,Vector2(762,y-14),16,TIDE)
		caption(move.desc,Vector2(873,y+15),fit_px(move.desc,588,17,regular),TEXT,regular)
		if relays[i]==current: badge(Rect2(1075,y-27,98,26),"已装备",MINT,16,TIDE)
		elif relay_pick==i: badge(Rect2(1075,y-27,98,26),"待确认",SUN,16,RUST)
	divider(519,584,674)
	caption(tip if tip else "↑ ↓ 选择接力，双击或按 Enter 装备。",Vector2(744,625),17,RUST if tip else SUB)
	command(EQUIP,"Enter","装备接力",relays[relay_pick]!=current,EQUIP.has_point(pointer))


func _draw_advice() -> void:
	badge(Rect2(519,125,155,37),"定位 · "+Growth.role_name(unit),MINT,17,TIDE)
	caption("推荐配招",Vector2(775,143),22,TEXT)
	caption("Lv.%d  已解锁招式中选取" % unit.level,Vector2(1057,143),17,SUB)
	for i in 4:
		var move: Dictionary = skills[advice.moves[i]]
		var box := Rect2(519,177+63*i,674,56)
		var y := box.get_center().y
		tile(box,false,false,PALE)
		cap(Rect2(532,y-14,28,28),str(i+1))
		var label := Growth.skill_label(move)
		caption(label,Vector2(628,y),fit_px(label,120,18),TEXT)
		badge(Rect2(700,y-15,61,30),"%d EP" % move.cost,GLASS,16,TIDE)
		caption(advice.reasons[i],Vector2(973,y),fit_px(advice.reasons[i],402,16,regular),TEXT,regular)
	divider(519,440,674)
	caption("装备建议",Vector2(579,467),20,TEXT)
	caption("每只限一件，按 E 查看已有装备。",Vector2(1017,467),16,SUB)
	for i in 2:
		var item: Dictionary = advice.gear[i]
		var y := 511+43*i
		badge(Rect2(519,y-17,126,34),item.name,MINT if i==0 else GLASS,17,TIDE)
		caption(item.desc,Vector2(851,y),fit_px(item.desc,397,17),TEXT)
		var source := "工坊 · %d 金币" % item.price
		if unit.get("gear","")==item.id: source = "当前已装备"
		caption(source,Vector2(1127,y),16,SUB)
	divider(519,584,674)
	var focus:String=advice.focus
	if not focus.is_empty():
		caption(focus,Vector2(744,610),fit_px(focus,435,17),TIDE)
	caption(tip if tip else "采用后按上述顺序替换四招，保留装备与接力。",Vector2(744,640 if focus else 626),17,RUST if tip else SUB)
	command(EQUIP,"Enter","采用四招",advice.moves!=unit.moves,EQUIP.has_point(pointer))
