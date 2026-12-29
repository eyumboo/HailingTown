extends "res://ui/porcelain.gd"
## 预设只记队员与出场顺序。预览始终取眼下的成员、血量和配装。

signal changed(applied: bool)
signal closed

const Collection := preload("../core/collection.gd")
const Gear := preload("../core/gear.gd")
const Relay := preload("../battle/relay.gd")
const Roster := preload("../art/duel/roster.gd")
const BACK := Rect2(972,65,169,48)
const SAVE := Rect2(368,575,248,55)
const APPLY := Rect2(642,575,266,55)
var trip
var slot := 0
var confirm := false
var notice := ""


func open(journey) -> void:
	trip = journey
	queue_redraw()


func _tab(i: int) -> Rect2:
	return Rect2(145+337*i,132,316,50)


func _choose(i: int) -> void:
	slot = posmod(i,trip.presets.size())
	confirm = false
	notice = ""
	queue_redraw()


func _save() -> void:
	if not confirm and not trip.presets[slot].is_empty():
		confirm = true
		notice = ""
	elif trip.save_preset(slot):
		confirm = false
		notice = "已保存阵容 %d，共 %d 位伙伴。" % [slot+1,trip.party.size()]
		changed.emit(false)
	else:
		confirm = false
		notice = "当前队伍无法保存，请检查首发和队员。"
	queue_redraw()


func _apply() -> void:
	if confirm:
		_save()
	elif trip.presets[slot].is_empty():
		notice = "请先保存一套阵容。"
	elif trip.apply_preset(slot):
		changed.emit(true)
		closed.emit()
		return
	else:
		notice = "成员不齐或全部倒下，当前队伍保持不变。"
	queue_redraw()


func _back() -> void:
	if confirm: _choose(slot)
	else: closed.emit()


func handle_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.keycode
		if key in [KEY_ESCAPE,KEY_T,KEY_P]: _back()
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: _apply()
		elif key == KEY_S and not confirm: _save()
		elif key >= KEY_1 and key <= KEY_3: _choose(key-KEY_1)
		elif key in [KEY_LEFT,KEY_A,KEY_UP]: _choose(slot-1)
		elif key in [KEY_RIGHT,KEY_D,KEY_DOWN,KEY_TAB]: _choose(slot+1)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = event.position
		if BACK.has_point(point): _back()
		elif APPLY.has_point(point): _apply()
		elif SAVE.has_point(point):
			if confirm: _back()
			else: _save()
		else:
			for i in trip.presets.size():
				if _tab(i).has_point(point): _choose(i)


func _location(unit: Dictionary) -> String:
	for i in trip.party.size():
		if is_same(unit,trip.party[i]): return "队伍 %d" % (i+1)
	for i in trip.storage.size():
		if is_same(unit,trip.storage[i]): return "仓库 %d" % (i+1)
	return "未找到"


func _member(box: Rect2, member: Dictionary, i: int) -> void:
	var p := box.position
	tile(box,false,false,FOAM)
	var art := preload("unit_portrait.gd").texture(member)
	var size_px := art.get_size()
	size_px *= minf(88.0/size_px.x,77.0/size_px.y)
	var at := p+Vector2(56,66)
	medallion(at,40,MINT if member.hp else SUN)
	draw_texture_rect(art,Rect2(at-size_px/2,size_px),false)
	cap(Rect2(p+Vector2(8,7),Vector2(25,23)),str(i+1),i==0,14)
	var title := Collection.label(member)
	caption(title,p+Vector2(205,24),fit_px(title,194,20),TEXT)
	var source := "%s  ·  Lv.%d" % [_location(member),member.level]
	caption(source,p+Vector2(205,49),16,TIDE)
	var gear := Gear.name_of(member.gear) if member.get("gear","") != "" else "未穿戴"
	var loadout := "%s  ·  %s" % [gear,Relay.info(Relay.selected(member)).name]
	caption(loadout,p+Vector2(205,74),fit_px(loadout,193,15),SUB)
	bar(Rect2(p+Vector2(111,95),Vector2(88,9)),float(member.hp)/member.max_hp,SPRING)
	var hp := "%d / %d" % [member.hp,member.max_hp] if member.hp > 0 else "已倒下"
	caption(hp,p+Vector2(253,99),15,TEXT if member.hp else RUST)


func _draw() -> void:
	if trip == null: return
	draw_rect(VIEW,SCRIM)
	shell(Rect2(105,39,1070,638))
	caption("阵容预设",Vector2(221,89),27,TEXT)
	caption("1 – 3  选择阵容      ← →  切换",Vector2(639,89),18,SUB)
	command(BACK,"Esc","返回" if not confirm else "取消覆盖")
	for i in trip.presets.size():
		var count: int = trip.presets[i].size()
		var state := "%d / 6" % count if count else "空位"
		tab_key(_tab(i),"阵容 %d      %s" % [i+1,state],i==slot,20)
	var empty: bool = trip.presets[slot].is_empty()
	var members: Array = trip.party if empty or confirm else trip.presets[slot]
	var heading := "已保存的队员和顺序"
	if empty: heading = "空预设  ·  以下为当前队伍"
	if confirm: heading = "确认用以下队伍覆盖阵容 %d？" % (slot+1)
	caption(heading,Vector2(640,211),19,RUST if confirm else TIDE)
	for i in 6:
		var box := Rect2(145+337*(i%3),237+133*floori(i/3.0),316,120)
		if i < members.size(): _member(box,members[i],i)
		else:
			plaque(box,WASH,8)
			caption("空位",box.get_center(),17,SUB)
	var hint_text := "应用时保留当前血量、装备和招式，未入选的队员转入仓库。"
	if not empty and not confirm and members[0].hp <= 0:
		hint_text = "原首发已倒下，应用后由第一位可战队员补位。" if members.any(func(u): return u.hp > 0) else "全员倒下，请先恢复伙伴的生命。"
	if confirm: hint_text = "仅替换本套预设，其他阵容和出战队伍保持不变。"
	caption(notice if notice else hint_text,Vector2(640,534),18,RUST if notice else SUB)
	if confirm:
		command(SAVE,"Esc","取消")
		command(APPLY,"Enter","确定覆盖",true)
	else:
		command(SAVE,"S","保存当前队伍" if empty else "覆盖预设",empty)
		if empty: badge(APPLY,"尚未保存",WASH,18,SUB)
		else: command(APPLY,"Enter","应用阵容",true)
