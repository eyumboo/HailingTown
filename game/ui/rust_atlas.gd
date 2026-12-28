extends "atlas_art.gd"
## 独立手绘线路图。叠色山脊、栈桥、矿坑与海面通道共享旧地图的调色和针脚。
const STATIONS:=[Vector2i(47,186),Vector2i(111,126),Vector2i(82,53),Vector2i(190,84),Vector2i(239,165),Vector2i(315,55),Vector2i(329,120),Vector2i(367,209)]
const TERRACES:=[[62,172,54,46],[115,118,67,54],[85,80,47,49],[171,109,48,63],[190,81,42,46],[217,143,44,44],[245,165,38,29],[146,169,34,36]]
const NORTH:=[[301,58,61,39],[319,89,40,40],[335,119,46,29],[372,112,27,18]]
const PIER:=[[366,204,34,23],[342,213,24,14]]
const SPURS:=[[0,1],[1,2],[1,3],[3,4],[4,5],[4,6],[6,7]]
static var relief:Texture2D


static func chart()->Texture2D:
	if not relief: relief=ImageTexture.create_from_image(new().render())
	return relief


func render()->Image:
	rng.seed=17107
	paper=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	_water()
	var isles:=TERRACES+NORTH+PIER+[[167,225,16,8],[363,54,13,8],[380,166,16,8],[269,202,10,7],[36,91,12,7]]
	for k in [[7,4,"47adb8"],[4,4,"7bdbc7"],[2,5,"cefbe7"],[0,7,"21546b"],[0,5,"735464"],[0,3,"b57252"],[0,0,"ffe999"]]:
		_shore(isles,k[0],k[1],Color(k[2]))
	for layers in [[TERRACES,["9b5b4a","dc9056","faaf63","ffce76"]],[NORTH,["2d6977","5998a4","70cacc","b1f2db"]],[PIER,["285567","446780","5a8993","72a3a6"]]]:
		for n in 4:
			_shore(layers[0],-3-n*3,-n,Color(layers[1][n]))
	for y in range(17,222):
		for x in range(11,399):
			var col:=paper.get_pixel(x,y)
			if col.r>.68 and col.g>.48 and col.b<.65 and rng.randf()<.09:
				_rect(x,y,rng.randi_range(1,3),1,col.darkened(.09))
	for strip in [[127,72,24,1],[182,66,22,1],[295,52,22,0],[280,60,13,0],[87,114,20,1],[63,151,12,1],[182,145,17,1],[152,177,17,1],[364,115,12,0]]:
		for n in 6:
			var x:int=strip[0]+(n-3)*9
			var y:int=strip[1]+rng.randi_range(-5,11)
			var h:int=strip[2]+rng.randi_range(-5,9)
			_peak(x,y,h,strip[3]==0)
	for group in [[42,191],[40,164],[84,94],[101,166],[135,91],[227,139],[163,95],[197,119],[152,183],[303,102],[337,95],[345,64]]:
		for j in 8:
			_tree(group[0]+rng.randi_range(-14,14),group[1]+rng.randi_range(-6,5),group[0]<220 and j%3!=0)
	for i in SPURS.size(): _route(i)
	for i in STATIONS.size(): _station(i,STATIONS[i])
	return paper


func _peak(x:int,y:int,h:int,snow:bool)->void:
	for d in h:
		var a:=int(d*.81)
		var w:=int(d*.6+sin(d*.38)*1.8)
		var edge:=int(.28*h+sin(d)*1.4)
		_rect(x-a,y-h+d,a+w+2,1,INK)
		_rect(x-a+1,y-h+d,a,1,W if d<edge else Color("99dcde" if snow else "edaa63"))
		_rect(x+1,y-h+d,maxi(w,0),1,Color("bee8e3") if d<edge else Color("5292ae" if snow else "a15b52"))
		if d>edge: _rect(x-a+2,y-h+d,2,1,Color("d1ffff") if snow else GOLD)


func _route(i:int)->void:
	var start:=Vector2(STATIONS[SPURS[i][0]])
	var end:=Vector2(STATIONS[SPURS[i][1]])
	var side:=start.direction_to(end).orthogonal()
	var steps:=ceili(start.distance_to(end))
	var bridge:=i>=4
	for layer in 3:
		for j in steps:
			var p:=start.lerp(end,float(j)/steps)+side*sin(PI*j/steps)*(-6.0 if i%2==0 else 7.0)
			var q:=Vector2i(p.round())
			if layer==0:
				if bridge and j%10==0: _rect(q.x-1,q.y,3,8,INK)
				_spot(q,3,INK)
			elif layer==1: _spot(q,2,Color("755565"))
			elif j%4==0: _line(Vector2i((p-side*3).round()),Vector2i((p+side*3).round()),GOLD if bridge else W)
			else:
				for s in [-1.0,1.0]: _spot(Vector2i((p+side*s).round()),0,FROST if bridge else SAND)


func _station(i:int,p:Vector2i)->void:
	var x:=p.x
	var y:=p.y
	match i:
		0:
			_landmark(8,p)
			_landmark(7,p+Vector2i(17,5))
		1:
			_landmark(10,p)
			_house(x+15,y-4,6,12,TILE)
		2:
			_landmark(10,p)
			for shift in [-9,9]:
				_rect(x+shift,y-29,2,15,INK)
				_rect(x+shift+2,y-29,6,3,RED)
		3:
			_landmark(5,p)
			_tower(x+13,y-2,RED)
		4:
			_landmark(9,p)
			_line(p+Vector2i(8,-25),p+Vector2i(8,-1),INK,3)
			_line(p+Vector2i(6,-24),p+Vector2i(26,-24),INK,3)
			_line(p+Vector2i(26,-22),p+Vector2i(26,-15),RAIL)
			_rect(x+24,y-15,6,6,GOLD)
		5:
			_landmark(5,p)
			for k in 5:
				var a:=p+Vector2i(k*7-14,-15-(k%2)*3)
				_line(a,a+Vector2i(0,6),INK,3)
				_line(a,a+Vector2i(0,4),FROST,2)
		6: _landmark(12,p)
		7:
			_landmark(13,p)
			_line(p+Vector2i(-12,-9),p+Vector2i(-20,-24),GOLD,2)
			_line(p+Vector2i(12,-9),p+Vector2i(20,-24),GOLD,2)
