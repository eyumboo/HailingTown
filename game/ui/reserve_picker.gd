extends "res://ui/station_skin.gd"
## 只使用当前队员和敌人属性。预览既不提交行动，也不把候选者登记成参战者。
const UnitPortrait = preload("unit_portrait.gd")
const Growth = preload("res://battle/growth.gd")
const Duel = preload("res://battle/duel.gd")
const Ultimate = preload("res://battle/ultimate.gd")
const BACK := Rect2(1040,70,139,47)
const PICK := Rect2(674,546,494,60)
const MUTED := Color("a9bed2")
signal chosen(slot: int)
signal closed
var battle
var live: Dictionary
var team: Array
var forced := false
var index := -1
var active := -1
var colors: Dictionary


func setup(engine, snapshot: Dictionary, palette: Dictionary) -> void:
	battle = engine
	live = snapshot
	colors = palette
	team = live.teams[0]
	active = live.active[0]
	forced = engine.phase == "replace"
	_step(1)


func _row(i: int) -> Rect2:
	return Rect2(92,144+i*79,503,70)


func _available(i: int) -> bool:
	return i>=0 and i<team.size() and active!=i and team[i].hp>0


func _step(delta: int) -> void:
	for i in team.size():
		index = posmod(index+delta,team.size())
		if _available(index): break
	queue_redraw()


func handle_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.keycode
		if key in [KEY_UP,KEY_LEFT,KEY_W,KEY_A]: _step(-1)
		elif key in [KEY_DOWN,KEY_RIGHT,KEY_S,KEY_D,KEY_TAB]: _step(1)
		elif key == KEY_ESCAPE and not forced: closed.emit()
		elif key in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER] and _available(index): chosen.emit(index)
		elif key>=KEY_1 and key<=KEY_6 and _available(key-KEY_1): chosen.emit(key-KEY_1)
		elif key>=KEY_KP_1 and key<=KEY_KP_6 and _available(key-KEY_KP_1): chosen.emit(key-KEY_KP_1)
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		if not forced: closed.emit()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if not forced and BACK.has_point(event.position): closed.emit()
		elif PICK.has_point(event.position) and _available(index): chosen.emit(index)
		else:
			for i in team.size():
				if _available(i) and _row(i).has_point(event.position):
					if index==i or event.double_click: chosen.emit(i)
					else:
						index = i
						queue_redraw()
					break


func _status(i: int) -> String:
	var u: Dictionary=team[i]
	return "倒下" if u.hp<=0 else ("在场" if i==active else "%d EP"%u.ep)


func _draw_list(title: String, hint: String) -> void:
	draw_rect(VIEW,Color("06172bcc"))
	panel(Rect2(56,41,1168,632),Color("102b43"),TEAL)
	caption(title,Vector2(229,92),29,WHITE,title_face)
	caption(hint,Vector2(709,93),19,TEAL)
	if not forced:
		panel(BACK,BLUE,PAPER,false)
		key_hint("Esc","返回",BACK.get_center())
	for i in 6:
		var box := _row(i)
		var p := box.position
		panel(box,Color("1a5062") if index==i else Color("132f49"),GOLD if i==index else Color("39627a"),false)
		if i>=team.size():
			caption("—",box.get_center(),18,MUTED)
			continue
		var u: Dictionary = team[i]
		var col := WHITE if _available(i) else MUTED
		caption(str(i+1),p+Vector2(22,35),18,GOLD if i==index else col)
		var tex := UnitPortrait.texture(u)
		var fit := tex.get_size()*minf(63.0/tex.get_width(),52.0/tex.get_height())
		draw_texture_rect(tex,Rect2(p+Vector2(76,35)-fit*.5,fit),false,col)
		if u.get("rare",false):
			UnitPortrait.mark(self,p+Vector2(47,17))
			if _available(i): col=GOLD
		var label: String = u.get("nickname","")
		if label.is_empty(): label = u.name
		caption(label,p+Vector2(169,24),mini(18,floori(109.0/maxi(1,label.length()))),col)
		caption("Lv.%d    %s"%[u.level,u.element],p+Vector2(169,49),15,colors[u.element])
		caption("%d / %d HP"%[u.hp,u.max_hp],p+Vector2(321,24),17,col)
		draw_rect(Rect2(p+Vector2(258,43),Vector2(126,9)),INK)
		draw_rect(Rect2(p+Vector2(258,43),Vector2(126.0*u.hp/u.max_hp,9)),TEAL)
		caption(_status(i),p+Vector2(447,35),18,GOLD if _available(i) else MUTED)


func _draw() -> void:
	if team.is_empty(): return
	var bar:=50
	var heal:=0
	if not forced and _available(index):
		var swap:Dictionary=battle.options(index)[4]
		bar+=swap.get("bar_gain",0)
		heal=swap.get("boon_heal",0)
	_draw_list("选择接替伙伴" if forced else "切换出战伙伴",
		"本次补位免费，行动条从 0% 开始" if forced else "消耗本次行动，保留各自 EP，新队员从 %d%% 开始"%bar)
	if not _available(index): return
	var unit: Dictionary = team[index]
	var foe: Dictionary = live.teams[1][live.active[1]]
	var learned := Growth.skills(unit)
	caption("%s   对   %s · %s"%[unit.name,foe.name,foe.element],Vector2(903,163),21,WHITE)
	for i in 4:
		var move: Dictionary = learned[unit.moves[i]]
		var y := 224+57*i
		var pulse:bool=move.get("signature",false) and "pulse" in live.get("boons",[]) and not live.pulse_used[index]
		var cost:=maxi(0,move.cost-(1 if pulse else 0))
		var ok: bool = cost<=unit.ep
		plaque(Rect2(649,y-24,535,48),Color("1a4358") if ok else Color("193247"),7)
		caption(move.name,Vector2(743,y),18,WHITE if ok else MUTED)
		caption(move.element,Vector2(841,y),17,colors[move.element])
		caption("%d EP"%cost,Vector2(917,y),17,(TEAL if pulse else GOLD) if ok else MUTED)
		var scale_factor := Duel.multiplier(move.element,foe.element)
		var effect := "防御" if move.kind=="guard" else ("克制" if scale_factor>1 else ("抵抗" if scale_factor<1 else "普通"))
		caption(effect,Vector2(1014,y),17,TEAL if effect=="克制" else PAPER)
		caption("可用" if ok else "缺能",Vector2(1129,y),17,TEAL if ok else Color("ffb6a6"))
	var next := PackedStringArray()
	for side in battle.forecast(index):
		next.append("我方" if side==0 else "对手")
	caption("入场后预计    "+" → ".join(next),Vector2(916,457),19,GOLD)
	var ultimate:=Ultimate.info(unit.id)
	var known:=live.has("charge") and not ultimate.is_empty()
	caption("潮汐共鸣  ·  入场额外回复 %d HP"%heal if heal>0 else "按当前能量标记可用招式，行动顺序可能随技能改变",Vector2(917,489 if known else 505),16,TEAL if heal>0 else MUTED)
	if known:
		var level_text:=" · 15 级解锁" if unit.level<Ultimate.LEVEL else ""
		var info:="终极 · %s%s     当前共用能量 %d / 100"%[ultimate.name,level_text,live.charge[0]]
		caption(info,Vector2(917,518),17,TEAL if level_text.is_empty() else MUTED)
	panel(PICK,GOLD,WHITE,false)
	caption("派出 "+unit.name+"    Enter",PICK.get_center(),22,INK)
	caption("↑ ↓ 选择队员    ·    1 – 6 直接上场    ·    点击队员后确认",Vector2(640,639),17,MUTED)
