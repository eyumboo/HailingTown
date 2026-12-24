extends "res://ui/station_skin.gd"
## 同一精灵在队伍与仓库中共用一份成长数据。修改后立即通知外层保存。

signal changed
signal closed

const Growth = preload("res://battle/growth.gd")
const Roster = preload("res://art/duel/roster.gd")
const BACK := Rect2(1050,40,175,50)
const STATS := Rect2(487,40,216,50)
const MOVES := Rect2(715,40,216,50)
const REFUND := Rect2(1020,120,180,43)
const EQUIP := Rect2(990,601,204,51)
const TYPES := {"水":"82dbfa","火":"ff9a65","风":"89edd9","土":"ffbc7e","雷":"ffe78d","木":"b5ed79"}
var unit: Dictionary
var skills: Array
var training := true
var row := 0
var slot := 0
var pick := 0
var tip := ""


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func show_unit(u: Dictionary) -> void:
	unit = u
	Growth.ensure(unit)
	skills = Growth.skills(unit)
	pick = unit.moves[slot]
	queue_redraw()


func _choose_tab(stats: bool) -> void:
	training = stats
	tip = ""
	queue_redraw()


func _choose_slot(i: int) -> void:
	slot = i
	pick = unit.moves[slot]
	tip = ""
	queue_redraw()


func _apply() -> void:
	if training:
		if Growth.spend(unit,row):
			tip = "%s已提升" % Growth.STAT_NAMES[row]
		else:
			tip = "暂无可用点数，升级可获得 3 点"
			queue_redraw()
			return
	else:
		if skills[pick].level > unit.level:
			tip = "达到 Lv.%d 后解锁" % skills[pick].level
			queue_redraw()
			return
		if not Growth.equip(unit,slot,pick):
			tip = "需留一招 0 EP 攻击"
			queue_redraw()
			return
		tip = "%s已装备至第 %d 槽" % [skills[pick].name,slot+1]
	changed.emit()
	queue_redraw()


func _refund() -> void:
	Growth.refund(unit)
	tip = "已返还全部属性点"
	changed.emit()
	queue_redraw()


func _stat_box(i:int) -> Rect2:
	return Rect2(519,213+61*i,674,54)


func _slot_box(i:int) -> Rect2:
	return Rect2(516+172*i,128,165,68)


func _skill_box(i:int) -> Rect2:
	return Rect2(519,229+45*i,674,41)


func handle(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var at: Vector2 = event.position
		if BACK.has_point(at): closed.emit()
		elif STATS.has_point(at): _choose_tab(true)
		elif MOVES.has_point(at): _choose_tab(false)
		elif training:
			if REFUND.has_point(at): _refund()
			for i in 6:
				if _stat_box(i).has_point(at):
					row = i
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
	var key: int = event.keycode
	var direction := int(key in [KEY_DOWN,KEY_S])-int(key in [KEY_UP,KEY_W])
	tip = ""
	if key in [KEY_ESCAPE,KEY_I]: closed.emit()
	elif key == KEY_TAB: _choose_tab(not training)
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: _apply()
	elif training:
		if key == KEY_R: _refund()
		elif key in [KEY_RIGHT,KEY_D]: _apply()
		elif key >= KEY_1 and key <= KEY_6: row = key-KEY_1
		elif direction: row = posmod(row+direction,6)
	else:
		if key >= KEY_1 and key <= KEY_4: _choose_slot(key-KEY_1)
		elif key in [KEY_RIGHT,KEY_D]: _choose_slot((slot+1)%4)
		elif key in [KEY_LEFT,KEY_A]: _choose_slot(posmod(slot-1,4))
		elif direction: pick = posmod(pick+direction,skills.size())
	queue_redraw()


func _button(rect: Rect2, label: String, on: bool, text_size := 19) -> void:
	panel(rect,GOLD if on else BLUE,WHITE if on else Color("6898aa"),false)
	caption(label,rect.get_center(),text_size,INK if on else PAPER)


func _draw() -> void:
	if unit.is_empty(): return
	draw_rect(VIEW,Color("0a2133fa"))
	panel(Rect2(54,40,405,636),BLUE,TEAL)
	panel(Rect2(487,103,738,573),Color("11334d"),Color("709fae"))
	_button(BACK,"Esc   返回",false)
	_button(STATS,"成长属性",training,22)
	_button(MOVES,"主动招式",not training,22)
	caption("Tab 切换",Vector2(990,65),16,TEAL)
	var tone := Color(TYPES[unit.element])
	caption(unit.name,Vector2(231,91),33,PAPER,title_face)
	diamond(Vector2(332,91),23,tone)
	caption(unit.element,Vector2(332,91),18,INK)
	var art := Roster.texture(unit.id)
	var size_px := art.get_size()*minf(320.0/art.get_width(),211.0/art.get_height())
	for r in [100,117]:
		draw_arc(Vector2(256,249),r,0,TAU,72,Color(tone,0.14),2)
	draw_texture_rect(art,Rect2(Vector2(256,247)-size_px*0.5,size_px),false)
	var need := Growth.needed(unit.level)
	caption("Lv.%d" % unit.level,Vector2(121,388),25,GOLD)
	caption("HP   %d / %d" % [unit.hp,unit.max_hp],Vector2(323,388),20,TEAL)
	draw_rect(Rect2(88,415,338,10),INK)
	var ratio: float = float(unit.xp)/need if need else 1.0
	draw_rect(Rect2(88,415,338*ratio,10),GOLD)
	caption("经验    %d / %d" % [unit.xp,need] if need else "已达试玩等级上限",Vector2(256,446),17,PAPER)
	for i in 2:
		var perk: Dictionary = unit.talent if i == 0 else unit["trait"]
		var y := 505 + i*80
		draw_line(Vector2(88,y-28),Vector2(425,y-28),Color("44687b"),2)
		caption(("天赋   ·   " if i == 0 else "词条   ·   ")+perk.name,Vector2(256,y),19,GOLD if i==0 else TEAL)
		caption(perk.desc,Vector2(256,y+30),16,WHITE,regular)
	if training: _stats()
	else: _moves()


func _stats() -> void:
	var points := Growth.free_points(unit)
	caption("剩余属性点    %d" % points,Vector2(648,142),24,GOLD)
	caption("升级 +3",Vector2(825,142),17,TEAL)
	_button(REFUND,"R   免费洗点",false,17)
	for pair in [["属性",578],["实际值",698],["个体值",922],["已加点",1053]]:
		caption(pair[0],Vector2(pair[1],190),16,Color("aac5ce"))
	for i in 6:
		var box := _stat_box(i)
		var y := box.get_center().y
		var on := i == row
		plaque(box,Color("275e73") if on else BLUE,8)
		if on: diamond(Vector2(535,y),6,GOLD)
		caption(Growth.STAT_NAMES[i],Vector2(578,y),20,GOLD if on else WHITE)
		caption(str(unit.stats[i]),Vector2(698,y),23,WHITE)
		var ratio := clampf(float(unit.stats[i])/[290,90,90,90,90,36][i],0.0,1.0)
		draw_rect(Rect2(742,y-4,116,8),INK)
		draw_rect(Rect2(742,y-4,116*ratio,8),TEAL if i < 3 else Color("89bffc"))
		caption(str(unit.iv[i]),Vector2(922,y),18,PAPER)
		caption("+ %d" % unit.points[i],Vector2(1053,y),18,TEAL)
		_button(Rect2(1120,y-21,68,42),"＋",points>0,23)
	caption(tip if tip else "生命每点 +3，其他属性每点 +1。洗点不补充 HP。",Vector2(855,607),17,TEAL)
	caption("↑ ↓   选择属性          Enter   加点          Tab   配置招式",Vector2(855,643),18,PAPER)


func _moves() -> void:
	for i in 4:
		var box := _slot_box(i)
		_button(box,"%d   %s" % [i+1,skills[unit.moves[i]].name],i==slot,18)
	caption("← → 选择要替换的槽位       ↑ ↓ 选择招式       Enter 装备或调换",Vector2(856,212),16,TEAL)
	for i in skills.size():
		var skill: Dictionary = skills[i]
		var can_use: bool = unit.level >= skill.level
		var box := _skill_box(i)
		var y := box.get_center().y
		plaque(box,Color("2b607a") if pick == i else BLUE,6)
		if pick == i: diamond(Vector2(533,y),5,GOLD)
		var tint := WHITE if can_use else Color("88a2b4")
		caption(skill.name,Vector2(612,y),18,GOLD if pick==i else tint)
		var kind := "物理" if skill.physical else "特殊"
		caption(skill.element+" · "+kind if skill.power else "防御",Vector2(754,y),16,tint)
		caption("威力 %d" % skill.power if skill.power else "减伤 50%",Vector2(884,y),16,tint)
		caption("%d EP" % skill.cost,Vector2(992,y),16,tint)
		var idx: int = unit.moves.find(i)
		var tag := "槽位 %d" % (idx+1) if idx >= 0 else ("可装备" if can_use else "Lv.%d 解锁" % skill.level)
		caption(tag,Vector2(1115,y),16,TEAL if idx>=0 else tint)
	caption(tip if tip else "至少保留一招 0 EP 的攻击",Vector2(745,626),17,GOLD if tip else PAPER)
	_button(EQUIP,"Enter   装备",true)
