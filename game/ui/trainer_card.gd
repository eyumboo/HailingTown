extends "res://ui/challenge.gd"
## 林间邀战。战前能查看对手阵容，退回整队时沿用本次预览数据。

const Trainer = preload("res://battle/trainer.gd")
const ELEMENTS := preload("res://ui/duel_view.gd").ELEMENT_COLORS
var rivals: Array = Trainer.team()
const FOREST := preload("res://ui/forest_duel.png")


func _draw() -> void:
	draw_texture_rect(FOREST,VIEW,false)
	draw_rect(VIEW,Color("08223977"))
	panel(Rect2(58,42,505,50),INK,GOLD,false)
	caption("海 岸 森 林    /    训 练 师 挑 战",Vector2(310,67),21,GOLD)
	panel(BACK,BLUE,PAPER,false)
	key_hint("Esc","返回",BACK.get_center())
	_portrait()
	panel(Rect2(643,107,565,459),Color("102c43f7"),GOLD)
	caption("青岚的伙伴",Vector2(926,151),29,PAPER,title_face)
	for i in rivals.size():
		var unit: Dictionary = rivals[i]
		var x := 762 + i*164
		var tint: Color = ELEMENTS[unit.element]
		var center := Vector2(x,222)
		plaque(Rect2(center-Vector2(75,46),Vector2(150,92)),Color("204c63"),8)
		var tex := preload("unit_portrait.gd").texture(unit)
		var dims := tex.get_size()*minf(124.0/tex.get_width(),81.0/tex.get_height())
		draw_texture_rect(tex,Rect2(center-dims*0.5,dims),false)
		diamond(Vector2(x-49,287),16,tint)
		caption(unit.element,Vector2(x-49,287),15,INK)
		caption(unit.name,Vector2(x+11,287),19,WHITE)
		caption("Lv.%d" % unit.level,Vector2(x,316),17,tint)
	draw_line(Vector2(688,343),Vector2(1164,343),Color("437286"),2)
	_team_strip()
	var reward := "已获青岚叶章   ·   听潮花径已开放" if journey.trainer_won else "首胜获得青岚叶章，开放听潮花径"
	caption(reward,Vector2(925,510),21,GOLD)
	caption("单打轮换，整队倒下判负。战后恢复全队。",Vector2(925,539),16,TEAL)
	_buttons("再战青岚" if journey.trainer_won else "接受挑战")


func _portrait() -> void:
	var portrait := preload("res://art/ranger.png")
	var dims := portrait.get_size()*minf(486.0/portrait.get_width(),432.0/portrait.get_height())
	var at := Vector2(313,329)
	for i in 3:
		var v := Vector2(180+i*18,12+i*3)
		draw_set_transform(Vector2(313,539),0,v)
		draw_circle(Vector2.ZERO,1,Color("08283b41"))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_texture_rect(portrait,Rect2(at-dims*0.5,dims),false)
	panel(Rect2(50,557,531,104),INK,TEAL)
	plaque(Rect2(199,531,230,49),TEAL,9)
	caption("巡林人  ·  青岚",Vector2(314,555),23,INK)
	if journey.trainer_won:
		caption("花径那边，能听到浪打在松林底下。",Vector2(314,602),20,PAPER)
		caption("这次换谁来打头阵？",Vector2(314,634),19,WHITE,regular)
	else:
		caption("你听，林子里的风换向了。",Vector2(314,602),20,PAPER)
		caption("我也会换上更合适的伙伴。你呢？",Vector2(314,634),19,WHITE,regular)
