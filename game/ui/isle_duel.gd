extends RefCounted
## 岛上场地沿用对战脚底线和旧图的像素比例。光照和天气只读演出时钟。
const Storm := preload("res://ui/reactor_stage.gd")
const TOP := {"train":11,"depot":32,"rail":91,"magnet":76,"cavern":62,"grid":75,"pump":51}
const HALL := Rect2(0,-36,1280,720)
static var _grounds: Dictionary={}


static func terrain(region: String) -> Texture2D:
	if region=="core": return Storm.texture("hall")
	if region=="cavern": return Storm.texture("cavern")
	if not _grounds.has(region):
		var base:="res://world/" if region in ["magnet","rail"] else "res://art/isle/"
		_grounds[region]=load(base+region+".png")
	return _grounds[region]


static func background(c, region: String, clock: float, state: Dictionary) -> void:
	var tex:=terrain(region)
	var moment:=floorf(clock*20)/20
	if region=="core":
		c.draw_texture_rect(tex,HALL,false)
		_hall(c,moment,state)
		return
	# 在地图上取远端地标和中央的空地，略压低远景亮度，让队员轮廓与地面分开。
	var y: int=TOP[region]
	c.draw_rect(Rect2(-20,-30,1320,760),Color("122442"))
	c.draw_texture_rect(tex,Rect2(0,y,1280,853),false,Color("ccd9ef"))
	for i in 6:
		c.draw_rect(Rect2(0,y+34*i,1280,34),Color(.04,.12,.29,.028*(6-i)))
	if region in ["magnet","cavern"]:
		_crystals(c,moment,region=="cavern")
	elif region in ["train","rail","depot"]:
		for i in 23:
			var phase:=fposmod(moment*.44+i*.156,1.0)
			var x:=fposmod(1541+91*i-phase*315,1280.0)
			var angle:=i*1.65+phase*TAU
			var shape:=Vector2(5+10*absf(sin(angle)),2)
			var color:=Color(1,.96,.77,.64*sin(phase*PI))
			c.draw_rect(Rect2(Vector2(x,182+i*53%196+sin(angle)*8).round(),shape),color)
	else:
		for i in 20:
			var phase:=fposmod(moment*.72+i*.232,1.0)
			var x:=174 if i%2 else 1106
			var at:=Vector2(x+48*sin(i*2.8+phase),354-147*phase)
			c.star(at,2+i%4,Color(.73,.82,1,sin(phase*PI)))


static func _crystals(c, t: float, cave: bool) -> void:
	var accents:=([Vector2(93,203),Vector2(536,143),Vector2(760,148),Vector2(994,215)] if cave else
		[Vector2(309,254),Vector2(721,218),Vector2(1195,149),Vector2(1110,272),Vector2(453,182)])
	for i in accents.size():
		var glow:=.5+.5*sin(t*3+i*2.0)
		c.draw_circle(accents[i],15+glow*12,Color(.5,.84,1.0,glow*.18))
		c.star(accents[i],11*glow,Color(.9,1,1,glow))
	for j in 24:
		var u:=fposmod(j*.64+t*.27,1)
		var point:=Vector2(fposmod(593*j+37*sin(TAU*u),1280),442-u*(121+j*197%163))
		c.diamond(point.round(),2+j%3,Color(.5,.92,1,sin(PI*u)*.75))


static func _hall(c, t: float, state: Dictionary) -> void:
	var danger: bool=state.get("charging",false)
	var fierce: bool=state.stage==2
	var safety: bool=state.get("grounded",false)
	if fierce: c.draw_rect(HALL,Color("ac3b581f"))
	for x in [189,287,429,548,640,732,851,993,1090]:
		var glow:=.5+.5*sin(t*(8 if danger else 3)+x*.14)
		var tone:=Storm.BLUE if safety else (Color("ff7955") if fierce else Storm.GOLD)
		c.draw_circle(Vector2(x,291),12+10*glow,Color(tone,.14*glow))
		c.star(Vector2(x,291),5+7*glow,tone)
	for i in 28:
		var u:=fposmod(i*.19+t*.24,1.0)
		var at:=Vector2(122+i*139%1094+sin(9*u+i)*8,278-183*u)
		c.draw_circle(at,1+i%3,Color(.67,.89,1,.44*sin(PI*u)),false,1.2)
	if danger:
		for sign_x in [-1,1]:
			var post:=Vector2(640+sign_x*590,181)
			Storm._bolt(c,post,post+Vector2(-sign_x*121,-83),t,Storm.BLUE,.71)
