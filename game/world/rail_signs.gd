extends Node2D
const Line=preload("res://core/railway.gd")
const People=preload("res://art/life/sprites.gd")
const Roster=preload("res://art/duel/roster.gd")
var z:=""
var flags:Dictionary
var sites:Dictionary
var timer:=0.0
var actor:Texture2D
var font:=SystemFont.new()


func update_for(region:String,progress:Dictionary,points:Dictionary) -> void:
	z=region
	flags=progress
	sites=points
	font.font_names=["Microsoft YaHei","Noto Sans CJK SC"]
	font.font_weight=700
	if z=="core": actor=load("res://art/reactor/stag.png")
	queue_redraw()


func _process(dt:float) -> void:
	if not is_visible_in_tree():return
	var frame:=floori(timer*20)
	timer+=dt
	if frame!=floori(timer*20): queue_redraw()


func _picture(tex:Texture2D,foot:Vector2,w:float,h:float) -> void:
	if not tex: return
	var extent:=tex.get_size()
	extent*=minf(w/extent.x,h/extent.y)
	draw_set_transform(foot,0,Vector2(1,.3))
	draw_circle(Vector2.ZERO,minf(w,extent.x)*.42,Color("081d3977"))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_texture_rect(tex,Rect2((foot-Vector2(extent.x*.5,extent.y)).round(),extent.round()),false)


func _label(at:Vector2,value:String,done:=false) -> void:
	var p:=at.round()
	var w:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	var bg:=Rect2(p-Vector2(w*.5+10,13),Vector2(w+20,26))
	draw_rect(bg,Color("062d42eb"))
	draw_rect(bg,Color("83ebce" if done else "fed47a"),false,2)
	draw_string(font,p+Vector2(-w*.5,6),value,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("d9fff1" if done else "fff5d5"))


func _draw() -> void:
	for id in sites:
		var pos:Vector2=sites[id]
		var done:bool=flags.has(Line.flag(z,id))
		var y:=0.0
		var text:=""
		match id:
			"guest","keeper","rival":
				var n:int={"guest":5,"keeper":7,"rival":9 if z=="magnet" else 0}[id]
				_picture(People.person(n),pos-Vector2(0,23),56,64)
				text=Line.TITLES[z] if id=="rival" else "乘客 · 小沫" if id=="guest" else "值班员"
				y=106
			"elite":
				_picture(Roster.texture("ex28"),pos-Vector2(0,20+sin(timer*2)*3),98,94)
				text="守闸精英"
				y=132
			"boss":
				_picture(actor,pos-Vector2(0,60),422,264)
				text="轰雷巨鹿"
				y=46
			"hard":
				var ring:=pos-Vector2(0,32)
				var tint:=Color("ffb248") if flags.has("isle_boss") else Color("98afbf")
				draw_circle(ring,25,Color("092d47"))
				draw_arc(ring,23,0,TAU,24,tint,3)
				draw_colored_polygon([ring+Vector2(3,-19),ring+Vector2(-12,3),ring+Vector2(-1,3),ring+Vector2(-4,18),ring+Vector2(12,-5),ring+Vector2(1,-5)],tint)
				text="过载挑战" if flags.has("isle_boss") else "过载 · 未开"
				y=78
			"cache":
				if not done: _picture(People.prop("chest"),pos-Vector2(0,19),51,46)
			"cave":
				text="磁晶暗洞"
				y=39
			"switch":
				var a:=pos-Vector2(0,17)
				draw_rect(Rect2(a-Vector2(17,7),Vector2(34,14)),Color("3e302d"))
				var b:=a+Vector2(14 if done else -14,-35)
				draw_line(a,b,Color("ffcd76"),6)
				draw_circle(b,8,Color("1efeca" if done else "ff5c34"))
				text="检修道岔"
				y=80
			"west","east":
				if z in ["rail","magnet"]:
					text=("‹ "+("车站" if z=="magnet" else "磁砂海岸")) if id=="west" else ("高架铁路" if z=="magnet" else "泵房")+" ›"
					y=45
		if text!="": _label(pos-Vector2(0,y),text,done)
