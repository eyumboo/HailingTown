extends "res://ui/porcelain.gd"
## 只预览传入的队伍。整队返回时读最新的我方成员，出战对手仍为同一份 rivals。
signal closed
signal enter
signal manage

const Teams := preload("res://battle/field_teams.gd")
const Rivals := preload("res://world/field_rivals.gd")
const Roster := preload("res://art/duel/roster.gd")
const Journey := preload("res://core/journey.gd")
const Challenge := preload("res://ui/challenge.gd")
const COLORS := preload("res://ui/field_guide.gd").COLORS
const FIGHT := Challenge.FIGHT
const PARTY := Challenge.PARTY
const BACK := Challenge.BACK
const LOCATIONS := {"meadow":"滨海草原", "shore":"退潮石滩", "qinglan":"海岸森林"}
const SCENERY := {
	"meadow": preload("res://ui/hills.png"),
	"shore": preload("res://ui/shore_duel.png"),
	"qinglan": preload("res://ui/forest_duel.png"),
}
const GREETINGS := {
	"meadow": "要是我输了，就怪今天的风！",
	"shore": "这枚贝壳一响，算我们开打。",
	"qinglan": "这次六位都上场。你想先派谁？",
}
const REMATCH := {
	"meadow": "这回是顺风，我可没借口了！",
	"shore": "我又捡到一枚贝壳。听，开场了！",
	"qinglan": "还是这六位。你猜这回我怎么换？",
}

var journey
var rivals: Array = []
var ready_to_fight := true
var _id := ""
var _wins := 0
var _hover := Rect2()


func setup(id: String, opponents: Array, wins: int) -> void:
	_id = id
	rivals = opponents
	_wins = wins
	ready_to_fight = true
	_hover = Rect2()
	queue_redraw()


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func handle(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var box := Rect2()
		for rect: Rect2 in [PARTY, FIGHT, BACK]:
			if rect.has_point(event.position): box = rect
		if box != _hover:
			_hover = box
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if FIGHT.has_point(event.position): enter.emit()
		elif PARTY.has_point(event.position): manage.emit()
		elif BACK.has_point(event.position): closed.emit()
	elif event is InputEventKey and event.pressed and not event.echo:
		_hover = Rect2()
		match event.keycode:
			KEY_ESCAPE, KEY_J: closed.emit()
			KEY_P: manage.emit()
			KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D:
				ready_to_fight = not ready_to_fight
				queue_redraw()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if ready_to_fight: enter.emit()
				else: manage.emit()


func _draw() -> void:
	if not LOCATIONS.has(_id) or rivals.is_empty(): return
	draw_texture_rect(SCENERY[_id], VIEW, false)
	draw_rect(VIEW, Color("08273b69"))
	shell(Rect2(48,38,345,56))
	badge(Rect2(65,49,145,32), LOCATIONS[_id], MINT, 18)
	caption("进阶邀战" if _id == "qinglan" else "野外邀战", Vector2(295,65), 21, TEXT)
	command(BACK, "Esc", "返回", false, _hover == BACK)
	_portrait()
	shell(Rect2(608,104,632,460))
	caption("对手阵容", Vector2(685,140), 24, TEXT)
	badge(Rect2(758,125,82,30), "%d 只" % rivals.size(), MINT, 17)
	var wins := "累计 %d 胜" % _wins
	var width := maxf(124, heavy.get_string_size(wins,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x + 26)
	badge(Rect2(1216-width,124,width,32), wins, SUN if _wins > 0 else GLASS, 17)
	_opponents()
	divider(633,379,582)
	_my_party()
	_reward()
	command(PARTY, "P", "调整阵容", not ready_to_fight, _hover == PARTY or not ready_to_fight, 21)
	command(FIGHT, "Enter" if ready_to_fight else "", "再战一场" if _wins else "接受挑战",
		ready_to_fight, _hover == FIGHT or ready_to_fight, 21)
	caption("← → 选择       Enter 确认", Vector2(925,687), 17, WHITE, heavy, 3)


func _portrait() -> void:
	var portrait: Texture2D = preload("res://art/ranger.png") if _id == "qinglan" else Rivals.portrait(_id)
	for i in 3:
		draw_set_transform(Vector2(314,523),0,Vector2(104+19*i,8+3*i))
		draw_circle(Vector2.ZERO,1,Color("06273748"))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_fit(portrait, Rect2(86,105,456,423))
	shell(Rect2(48,548,532,110))
	var low: int = rivals.front().level
	var high: int = low
	for unit: Dictionary in rivals:
		low = mini(low,unit.level)
		high = maxi(high,unit.level)
	caption(Teams.title(_id), Vector2(231,581), 29, TEXT, title_face)
	badge(Rect2(350,564,150,35),"Lv.%d – %d" % [low,high], MINT, 19)
	caption(REMATCH[_id] if _wins else GREETINGS[_id], Vector2(314,625), 21, TIDE, regular)


func _fit(art: Texture2D, frame: Rect2, tint := Color.WHITE) -> void:
	var dims := art.get_size() * minf(frame.size.x / art.get_width(), frame.size.y / art.get_height())
	draw_texture_rect(art, Rect2((frame.get_center()-dims*0.5).round(),dims.round()),false,tint)


func _opponents() -> void:
	# 两三只用大图单排。六只用两排，名字与属性列放在立绘右侧。
	var compact := rivals.size() > 3
	var cols := mini(3, rivals.size())
	var step := 588.0 / cols
	for i in rivals.size():
		var unit: Dictionary = rivals[i]
		var art := preload("unit_portrait.gd").texture(unit)
		var tone := Color(COLORS[unit.element])
		var box := Rect2(635 + (i%cols)*step, 168 + floori(float(i)/cols)*104, step-10, 96 if compact else 200)
		tile(box, false, false, PALE.lerp(tone,0.16))
		var at := box.get_center()
		if compact:
			_fit(art, Rect2(box.position+Vector2(6,9),Vector2(74,78)))
			at += Vector2(39,-17)
		else:
			_fit(art, Rect2(at-Vector2(77,90),Vector2(154,118)))
			at.y += 47
		var name_px := fit_px(unit.name, 98 if compact else 164, 18 if compact else 21)
		caption(unit.name, at, name_px, TEXT)
		badge(Rect2(at+Vector2(-42,19),Vector2(30,26)),unit.element,tone,16)
		caption("Lv.%d" % unit.level, at+Vector2(18,32), 16, TIDE)


func _my_party() -> void:
	var party: Array = journey.party if journey != null else []
	caption("我方阵容",Vector2(684,411),20,TEXT)
	badge(Rect2(640,435,88,29), "%d / 6" % party.size(), GLASS, 17)
	for i in 6:
		var at := Vector2(784+i*78,434)
		tile(Rect2(at-Vector2(35,45),Vector2(70,91)),false,false,PALE)
		if i >= party.size():
			diamond(at,6,LINE)
			continue
		var unit: Dictionary = party[i]
		var tone := Color.WHITE if unit.hp > 0 else Color("687e8b")
		_fit(preload("unit_portrait.gd").texture(unit),Rect2(at-Vector2(30,40),Vector2(60,50)),tone)
		caption("Lv.%d" % unit.level,at+Vector2(0,20),15,TEXT)
		bar(Rect2(at+Vector2(-27,32),Vector2(54,8)),float(unit.hp)/unit.max_hp)


func _reward() -> void:
	var received := _wins > 0
	tile(Rect2(633,491,582,53),false,false,SUN if received else GLASS)
	var at := Vector2(665,516)
	for side in [-1,1]:
		diamond(at+Vector2(side*5,9),7,RUST if received else TIDE)
	draw_circle(at,12,BRASS if received else TIDE)
	draw_circle(at,10,GOLD if received else MINT)
	star(at,6,FOAM)
	var label := "已获得" if received else "首胜纪念"
	caption(label+"  ·  "+Journey.MEDALS[_id],Vector2(803,517),19,RUST if received else TEXT)
	caption("战后恢复全队",Vector2(1109,517),17,TIDE,regular)
