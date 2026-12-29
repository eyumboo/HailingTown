extends "res://ui/station_skin.gd"

signal closed
signal enter
signal manage

const Roster = preload("res://art/duel/roster.gd")
const SKY := preload("res://ui/breakwater.png")
const BOSS := preload("res://art/duel/beacon.png")
const FIGHT := Rect2(930,588,277,70)
const PARTY := Rect2(644,588,263,70)
const BACK := Rect2(1067,42,139,46)
var journey
var ready_to_fight := true


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func handle(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if FIGHT.has_point(event.position): enter.emit()
		elif PARTY.has_point(event.position): manage.emit()
		elif BACK.has_point(event.position): closed.emit()
	if not (event is InputEventKey and event.pressed and not event.echo): return
	match event.keycode:
		KEY_ESCAPE, KEY_J: closed.emit()
		KEY_P: manage.emit()
		KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D:
			ready_to_fight = not ready_to_fight
			queue_redraw()
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
			if ready_to_fight: enter.emit()
			else: manage.emit()


func _draw() -> void:
	draw_texture_rect(SKY,VIEW,false)
	draw_rect(VIEW,Color("071b3277"))
	panel(Rect2(47,42,531,48),INK,GOLD,false)
	caption("首 领 挑 战      /      海 铃 镇 · 防 波 堤",Vector2(313,66),21,GOLD)
	panel(BACK,BLUE,PAPER,false)
	key_hint("Esc","返回",BACK.get_center())
	draw_texture_rect(BOSS,Rect2(76,102,470,470),false)
	panel(Rect2(53,587,515,71),INK,TEAL)
	caption("灯塔寄居蟹",Vector2(278,622),35,WHITE,title_face)
	diamond(Vector2(418,622),23,Color("83dfff"))
	caption("水",Vector2(418,622),19,INK)
	panel(Rect2(643,107,565,459),Color("102c43f7"),GOLD)
	caption("潮汐将至",Vector2(926,150),30,PAPER,title_face)
	caption("建议携带三只 Lv.5 以上伙伴，木、雷克制水。",Vector2(926,194),19,TEAL)
	for i in 3:
		var y := 245+i*40
		plaque(Rect2(688,y-15,76,31),SEA,5)
		caption(["本体","巨钳","灯塔"][i],Vector2(726,y),17,WHITE)
		caption(["击倒即获胜，半血以下转入狂潮","击破后，物理攻击威力减半","击破后，打断并封锁蓄力怒潮"][i],Vector2(971,y),19,WHITE,regular)
	draw_line(Vector2(685,358),Vector2(1166,358),Color("51728a"),2)
	_team_strip()
	caption("已获纪念品   ·   引潮灯芯" if journey.boss_won else "首胜奖励   ·   引潮灯芯、潮晶 ×1",Vector2(925,510),21,GOLD)
	caption("首领无法捕获，败北后全队恢复，可直接重试。",Vector2(925,540),16,PAPER,regular)
	_buttons("开始挑战")


func _team_strip() -> void:
	var team: Array = journey.party
	for i in 6:
		var pos := Vector2(726+i*80,405)
		plaque(Rect2(pos-Vector2(36,33),Vector2(72,66)),Color("22536a"),7)
		if i < team.size():
			var u: Dictionary = team[i]
			var tex := preload("unit_portrait.gd").texture(u)
			var scale_px := minf(65.0/tex.get_width(),54.0/tex.get_height())
			var size_px := tex.get_size()*scale_px
			draw_texture_rect(tex,Rect2(pos-size_px*0.5,size_px),false,WHITE if u.hp else Color("677d89"))
			caption("Lv.%d" % u.level,pos+Vector2(0,49),16,PAPER)
			draw_rect(Rect2(pos+Vector2(-31,64),Vector2(62,6)),INK)
			draw_rect(Rect2(pos+Vector2(-31,64),Vector2(62.0*u.hp/u.max_hp,6)),TEAL)
		else: caption("◇",pos,20,Color("658699"))


func _buttons(action: String) -> void:
	for i in 2:
		var on := ready_to_fight == (i == 1)
		var rect := FIGHT if i else PARTY
		panel(rect,GOLD if on else BLUE,WHITE if on else TEAL)
		caption(action if i else "P   调整阵容",rect.get_center(),23,INK if on else WHITE)
	caption("← → 选择       Enter 确认",Vector2(928,687),17,WHITE,heavy,3)
