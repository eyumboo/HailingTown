extends Node2D
## 海岸暗洞。玩家调查两枚磁晶后，艇身上的指示灯从蓝变金。
const Outline=preload("town.gd").Outline
const SHORE:=[643,1023,634,899,635,817,578,756,578,723,459,682,433,645,259,611,205,576,238,518,202,483,122,461,77,389,127,334,218,296,297,263,464,262,454,310,565,353,788,381,908,347,1020,304,1023,268,1266,278,1386,285,1430,300,1422,333,1453,380,1391,415,1353,459,1263,512,1277,579,1215,609,1068,635,1025,685,903,733,878,795,896,831,849,867,881,1023]
const POINTS:={"left":Vector2(185,343),"right":Vector2(1165,552),"hull":Vector2(1230,310),"exit":Vector2(767,959)}
const LABELS:={"left":"敲响西侧磁晶","right":"敲响东侧磁晶","hull":"检视潜水艇","exit":"返回海岸"}
var flags:Dictionary={}
var floor_mask:=Outline.new(SHORE)
var ground:Texture2D
var timer:=0.0


func _ready() -> void:
	ground=load("res://art/reactor/cavern.png")


func spawn_position() -> Vector2:
	return Vector2(760,814)


func can_walk(p:Vector2) -> bool:
	return floor_mask.contains(p)


func nearby(p:Vector2) -> String:
	for id in POINTS:
		if p.distance_to(POINTS[id])<80: return id
	return ""


func count_active() -> int:
	return int(flags.has("isle_crystal_left"))+int(flags.has("isle_crystal_right"))


func activate(id:String,t) -> String:
	if id in ["left","right"]:
		flags["isle_crystal_"+id]=true
		return "两片磁晶同时发亮。北面的船舱弹开了。" if count_active()==2 else "潜艇里传来一声短响。再找另一片磁晶。"
	if id!="hull": return ""
	if flags.has("isle_cave"): return "驾驶舱里还留着半张发电所的线路图。"
	if count_active()<2: return "舱盖被磁力吸住了。岸边的两块磁晶似乎能启动它。"
	if not t.grant(0,"shade"): return "装备无法放入背包。"
	flags.isle_cave=true
	return "潜艇的仪表亮了。获得特殊装备「雾灯灯罩」。"


func _process(delta:float) -> void:
	timer+=delta
	queue_redraw()


func _draw() -> void:
	if ground==null: return
	draw_texture_rect(ground,Rect2(0,0,1536,1024),false)
	for i in 24:
		var dot:=Vector2(476+fposmod(i*67+timer*8,543),217+sin(timer+i)*4+(i%5)*15)
		if dot.y<215 or dot.x<570 and dot.y>256: continue
		draw_line(dot,dot+Vector2(7+sin(timer*2+i)*5,0),Color(0.65,1,1,0.4),2)
	for id in POINTS:
		var at:Vector2=POINTS[id]
		var charging:bool=flags.has("isle_crystal_"+id)
		var bg:=Color("fbe194") if charging or id=="hull" and count_active()==2 else Color("76edff")
		if id in ["left","right"]:
			var s:=at-Vector2(0,28)
			draw_ellipse(s,bg)
			for i in 3:
				var a:=s+Vector2((i-1)*13,0)
				var top:=a-Vector2(0,43 if i==1 else 27)
				draw_colored_polygon([a+Vector2(-8,0),top,a+Vector2(9,0)],bg)
				draw_colored_polygon([a,top,a+Vector2(9,0)],bg.darkened(.46))
				draw_line(a+Vector2(-6,-3),top,Color.WHITE,2)
		else:
			if id=="hull":
				if flags.has("isle_cave"): bg=Color("7ffff5")
				at-=Vector2(0,65)
			for k in 3:
				var p:=at+Vector2(0,-18+k*6+sin(timer*4)*3)
				draw_polyline([p-Vector2(10,5),p,p+Vector2(10,-5)],bg,3)


func draw_ellipse(at:Vector2,color:Color) -> void:
	draw_set_transform(at,0,Vector2(1,.36))
	draw_circle(Vector2.ZERO,25,Color("162b4980"))
	draw_arc(Vector2.ZERO,32+sin(timer*3)*4,0,TAU,24,color,2)
	draw_set_transform_matrix(Transform2D.IDENTITY)
