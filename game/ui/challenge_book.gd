extends "res://ui/station_skin.gd"
## 胜场只读取冒险档。普通首胜和挑战首胜互不替代。
const H = preload("coast_hud.gd")
const Roster = preload("res://art/duel/roster.gd")
const Teams = preload("res://battle/field_teams.gd")
const Book = preload("res://core/journey.gd")
const IDS := ["meadow","shore","qinglan","crab","turtle"]
const REGIONS := ["滨海草原","退潮石滩","海岸森林","防波堤","潮钟遗窟"]
const LEVELS := ["2–3","4","8–10","11","14"]
const CONDITIONS := ["在滨海草原与训练师对战获胜","在退潮石滩与训练师对战获胜","在海岸森林战胜青岚","在防波堤战胜灯塔寄居蟹","在潮钟遗窟战胜潮钟巨龟"]
const RULES := [
	["草原切磋    /    两名伙伴","按 M 找到训练师，靠近后按 Enter 邀战。"],
	["石滩切磋    /    三名伙伴","观察对手属性，留意后备的招式和能量。"],
	["六人轮换    /    青岚会按属性切换伙伴","预留一名能克制对手后备的队员。"],
	["塔钳联动    /    击破其中一处可解除合击","破钳可卸甲并削弱物攻，破塔可打断怒潮。"],
	["三阶段    /    潮盾使下一次受击伤害减半","生命低至四分之一时，地裂后将再次蓄力。"],
]
const BACK := Rect2(1040,63,140,47)
const GO := Rect2(877,557,288,62)
const TEAM := Rect2(660,557,198,62)
signal closed
signal selected(id: String)
signal manage
var trip
var focus := 0
var portraits := []


func setup(data, index: int) -> void:
	trip = data
	focus = clampi(index,0,4)
	for i in 3: portraits.append(Teams.team(IDS[i]))
	queue_redraw()


func available(i: int) -> bool:
	match i:
		2: return trip.trainer_won
		3: return trip.boss_won
		4: return trip.vault.boss
	return trip.records.get(IDS[i],0)>0


func _activate() -> void:
	if available(focus): selected.emit(IDS[focus])


func row(i: int) -> Rect2:
	return Rect2(101,158+i*95,500,84)


func handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.keycode
		if key in [KEY_ESCAPE,KEY_N]: closed.emit()
		elif key in [KEY_UP,KEY_W,KEY_LEFT]: focus = posmod(focus-1,5)
		elif key in [KEY_DOWN,KEY_S,KEY_RIGHT,KEY_TAB]: focus = (focus+1)%5
		elif key>=KEY_1 and key<=KEY_5: focus = key-KEY_1
		elif key == KEY_P: manage.emit()
		elif key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]: _activate()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if BACK.has_point(event.position): closed.emit()
		elif GO.has_point(event.position): _activate()
		elif TEAM.has_point(event.position): manage.emit()
		else:
			for i in 5:
				if row(i).has_point(event.position):
					focus = i
					if event.double_click: _activate()
	queue_redraw()


func _label(i: int) -> String:
	if i<2: return Teams.title(IDS[i])
	return ["青岚 · 进阶","灯塔寄居蟹 · 困难","潮钟巨龟 · 困难"][i-2]


func _draw() -> void:
	if trip==null: return
	H.frame(self,Rect2(68,39,1144,642),H.IVORY)
	bell(Vector2(125,90),3)
	caption("挑战手册",Vector2(242,89),34,H.INK,title_face)
	caption("选择对手    ↑ ↓    或    1 – 5",Vector2(485,92),18,H.SUB)
	H.frame(self,BACK,H.LIGHT,H.RIM,false)
	H.key(self,"Esc","返回",BACK.get_center())
	draw_line(Vector2(102,132),Vector2(1178,132),H.RIM,2)
	for i in 5:
		var rect := row(i)
		var wins: int = trip.records.get(IDS[i],0)
		H.frame(self,rect,H.MINT if focus==i else H.LIGHT,H.DEEP if focus==i else H.GLASS,false)
		var pos := rect.position
		diamond(pos+Vector2(42,42),23,H.DEEP if available(i) else H.SUB)
		caption(str(i+1),pos+Vector2(42,42),19,H.LIGHT)
		caption(_label(i),pos+Vector2(216,29),22,H.INK)
		caption("%s    /    Lv.%s" % [REGIONS[i],LEVELS[i]],pos+Vector2(216,57),16,H.SUB)
		caption("%d 胜"%wins if wins else ("可挑战" if available(i) else ("去邀战" if i<2 else "未解锁")),pos+Vector2(429,43),18,H.RUST if available(i) else H.SUB)
	var id: String = IDS[focus]
	var open := available(focus)
	var earned: bool = trip.records.get(id,0)>0
	H.frame(self,Rect2(639,158,543,379),H.GLASS,H.RIM,false)
	caption(_label(focus),Vector2(911,195),26,H.INK)
	if focus<3:
		var squad: Array = portraits[focus]
		for i in squad.size():
			H.icon(self,squad[i],Vector2(911+float(i-(squad.size()-1)*.5)*minf(128,475.0/squad.size()),279),Vector2(minf(116,457.0/squad.size()),101))
	else:
		var tex: Texture2D = preload("res://art/duel/beacon.png") if focus==3 else Roster.texture("warden")
		var fit := tex.get_size()*minf(211.0/tex.get_width(),119.0/tex.get_height())
		draw_texture_rect(tex,Rect2(Vector2(911,278)-fit*.5,fit),false)
	caption(RULES[focus][0],Vector2(911,356),19,H.INK)
	caption(RULES[focus][1],Vector2(911,389),18,H.SUB)
	draw_line(Vector2(668,420),Vector2(1154,420),H.RIM,1)
	caption(("已获纪念品" if earned else "首胜纪念品")+"  ·  "+Book.MEDALS[id],Vector2(911,455),19,H.RUST)
	caption("战后全队恢复，胜场自动保存" if open else "解锁条件    "+CONDITIONS[focus],Vector2(911,496),17,H.SUB)
	H.frame(self,TEAM,H.LIGHT,H.DEEP,false)
	H.key(self,"P","整队",TEAM.get_center())
	H.frame(self,GO,H.SAND if open else H.IVORY,H.RUST if open else H.RIM,false)
	if open: H.key(self,"Enter","查看阵容" if focus<3 else "开始挑战",GO.get_center(),true)
	else: caption("先在当地赢得首胜",GO.get_center(),19,H.SUB)
	caption("切磋与进阶挑战均可重战    ·    不消耗潮晶",Vector2(638,650),16,H.SUB)
