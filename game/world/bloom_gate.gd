extends Node2D
## 侧鳃贴着干礁。外滩的引路孢子与室内叶脉同色，退潮涨潮都不移动落脚点。
const Beast=preload("res://art/bloom/gate.png")
var clock:=0.
var landing:=Vector2(406,620)
var freed:=false

func tick(dt:float)->void:
	clock=fmod(clock+dt,120.)
	queue_redraw()

func _draw()->void:
	var swell:=sin(clock*1.65)
	var origin:=Vector2(198,675+3*swell)
	draw_texture_rect(Beast,Rect2(origin,Vector2(405,228)),false)
	var light:=Color("ffda74") if not freed else Color("73fff1")
	for i in 3:
		var k:=fmod(clock*.37+i/3.,1.)
		var wave:=origin+Vector2(211,116)
		draw_arc(wave,17+k*44,PI*.95,TAU,38,Color(light,(1.-k)*.74),2.5,true)
	for i in 12:
		var k:=fmod(clock*.24+i/12.,1.)
		var at:Vector2=(origin+Vector2(212,105)).lerp(landing,k)
		at.x+=sin(clock*1.8+i*1.8)*(8+16*(1-k))
		var alpha:=sin(PI*k)
		draw_circle(at,7+alpha*3,Color(light,.23*alpha))
		draw_rect(Rect2(at.round()-Vector2(2,2),Vector2(5,5)),Color(light,alpha))
	draw_arc(landing,20+swell*2,0,TAU,32,Color("0d3447"),5.)
	draw_arc(landing,20+swell*2,0,TAU,32,light,2.5)
	for n in 3:
		var a:=landing+Vector2(0,-6+n*7+2*swell)
		draw_polyline(PackedVector2Array([a-Vector2(7,4),a,a+Vector2(7,-4)]),Color("0d3447"),5.)
		draw_polyline(PackedVector2Array([a-Vector2(7,4),a,a+Vector2(7,-4)]),light,2.)
