extends RefCounted
## 旅行海图的底版。坐标为 414 × 252 的图上像素，放大两倍后叠加可操作的地名。
## 地标、道路和地名共用锚点。单独的随机序列只用来给纸面加细节，不消耗旅行中的随机数。
const SIZE := Vector2i(414,252)
const POINTS := [
	Vector2i(42,194), Vector2i(68,125), Vector2i(37,58), Vector2i(101,36),
	Vector2i(165,65), Vector2i(171,128), Vector2i(112,190), Vector2i(191,214),
	Vector2i(253,172), Vector2i(330,202), Vector2i(377,140), Vector2i(316,89),
	Vector2i(249,62), Vector2i(335,35),
]
const LINKS := [[0,1],[1,2],[2,3],[3,4],[4,5],[1,6],[6,7],[7,8],[8,9],[9,10],[10,11],[11,12],[12,13]]
const LAND := [
	[43,57,32,29],[73,61,43,32],[108,39,43,28],[152,65,44,34],[169,97,26,32],
	[158,126,43,24],[97,87,44,31],[68,119,55,42],[64,169,46,35],[46,192,33,25],[106,187,32,27],
]
const ISLE := [
	[253,168,34,27],[275,148,27,34],[287,186,35,25],[329,199,37,23],[354,174,29,29],[373,144,28,29],
	[365,116,29,36],[318,96,47,31],[265,77,33,36],[248,61,24,27],[300,51,38,24],[337,38,37,25],
]
const REEFS := [[24,106,9,4],[144,16,6,3],[142,156,10,6],[187,156,6,4],[171,178,13,7],
	[203,35,9,4],[213,107,5,3],[225,123,9,5],[301,142,6,4],[405,98,4,3],[387,51,10,5],[383,209,7,4]]
const INK := Color("193f56")
const W := Color("fff9dc")
const GOLD := Color("ffcd62")
const RED := Color("e86347")
const BLUE := Color("318ca0")
const FROST := Color("94f9ef")
const STONE := Color("65799c")
const MOSS := Color("a9ce78")
const HEATH := Color("73b19b")
const SAND := Color("f6d893")
const SPRUCE := Color("226668")
const RAIL := Color("705755")
const TILE := Color("ad473f")
var paper: Image
var rng := RandomNumberGenerator.new()
static var _texture: Texture2D


static func map_texture() -> Texture2D:
	if not _texture:
		_texture = ImageTexture.create_from_image(new().render())
	return _texture


func render() -> Image:
	rng.seed = 2707
	paper = Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	_water()
	for layer in [[6,2,"48afbb"],[4,1,"79d6ce"],[2,2,"d7fae7"],[0,4,"427888"],[0,2,"b58970"],[0,0,SAND],[-2,-1,"ffe8a7"]]:
		_shore(LAND+ISLE+REEFS,layer[0],layer[1],Color(layer[2]))
	for side in [LAND,ISLE]:
		var west: bool = side==LAND
		_shore(side,-4,0,Color("668e61") if west else Color("467a80"))
		_shore(side,-5,-1,MOSS if west else HEATH)
		_shore(side,-9,-1,Color("c6df8c") if west else Color("94ccb0"))
	_shore([[107,35,27,15],[326,200,25,15]],0,0,SAND)
	_meadows()
	_tracks()
	for i in POINTS.size(): _landmark(i,POINTS[i])
	return paper


func _rect(x:int,y:int,w:int,h:int,c:Color) -> void:
	paper.fill_rect(Rect2i(x,y,w,h),c)


func _spot(p:Vector2i,r:int,c:Color) -> void:
	for k in range(-r,r+1):
		var n:=roundi(sqrt(float(r*r-k*k)))
		_rect(p.x-n,p.y+k,2*n+1,1,c)


func _line(a:Vector2i,b:Vector2i,c:Color,width:=1) -> void:
	var n:=maxi(absi(a.x-b.x),absi(a.y-b.y))
	for i in n+1:
		var p:=Vector2(a).lerp(Vector2(b),float(i)/maxi(1,n)).round()
		_rect(int(p.x),int(p.y),width,width,c)


func _water() -> void:
	for y in SIZE.y:
		var middle:=1.0-absf(y/126.0-1.0)
		_rect(0,y,SIZE.x,1,Color("2b80ab").lerp(Color("40aabc"),middle))
	for i in 1080:
		var x:=rng.randi_range(0,410)
		var y:=rng.randi_range(1,249)
		var w:=rng.randi_range(1,6)
		_rect(x,y,w,1,paper.get_pixel(x,y).lightened(0.1))
		if i%7==0:
			_rect(x,y,w,1,Color("8ddad7"))
			_rect(x-2,y+1,2,1,Color("68c3cf"))
		if i%37==0:
			_rect(x,y,3,1,W)
			_rect(x+1,y-1,1,3,W)
	# 罗盘与远处的小帆。
	var rose:=Vector2i(20,18)
	for r in [13,10]:
		for i in 72:
			var pt:=rose+Vector2i((Vector2.from_angle(i*TAU/72)*r).round())
			_rect(pt.x,pt.y,1,1,Color("a7e4db"))
	for k in 4:
		var d:Vector2i=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT][k]
		var t:=Vector2i(d.y,-d.x)
		for n in range(-3,4):
			_line(rose+t*n,rose+d*(17 if k==0 else 14),GOLD if n<0 else W)
	_spot(rose,3,INK)
	_spot(rose,2,RED)
	for p in [Vector2i(93,230),Vector2i(251,219),Vector2i(214,73),Vector2i(389,68),Vector2i(109,151)]:
		_rect(p.x-5,p.y,11,2,INK)
		_rect(p.x-3,p.y+2,7,1,GOLD)
		_rect(p.x,p.y-9,1,9,INK)
		for j in 6:
			_rect(p.x+1,p.y-8+j,1+floori(j*0.7),1,W)
			_rect(p.x-1-floori(j*0.6),p.y-8+j,1+floori(j*0.6),1,RED)
		_rect(p.x-10,p.y+3,8,1,FROST)


func _shore(parts:Array,extra:int,dy:int,c:Color) -> void:
	for e in parts:
		var ry:int=e[3]+extra
		for k in range(-ry,ry+1):
			var edge:float=sqrt(maxf(0,1.0-pow(float(k)/ry,2)))*(e[2]+extra)
			var t:float=k+e[0]
			var left:=roundi(edge+sin(t*0.63)*1.5+sin(t*2.6))
			var right:=roundi(edge+cos(t*0.48)*1.5+sin(t*1.79))
			_rect(e[0]-left,e[1]+dy+k,maxi(1,1+left+right),1,c)


func _meadows() -> void:
	for i in 2200:
		var x:=rng.randi_range(6,407)
		var y:=rng.randi_range(10,241)
		var c:=paper.get_pixel(x,y)
		if c.g<c.b or (x<38 and y<35): continue
		_rect(x,y,2,1,c.darkened(0.09))
		if i%5==0: _rect(x+1,y-1,1,1,W)
		if i%12==0 and c.g>c.r: _tree(x,y,false)
	for group in [[142,52],[168,59],[154,76],[180,94],[40,160],[86,96],[117,91],[65,58],[281,170],[355,116],[300,79],[367,158]]:
		for n in 8:
			_tree(group[0]+rng.randi_range(-13,13),group[1]+rng.randi_range(-7,7),group[0] in [142,168,154])
	for p in [[167,120],[144,120],[363,126],[344,78],[333,39],[319,191],[270,70]]:
		for n in 5:
			_mountain(p[0]+rng.randi_range(-12,12),p[1]+rng.randi_range(-4,4),rng.randi_range(6,12))
	# 穿过林间的细溪、梯田和检修线。保持图标间的路口可辨。
	for n in 64:
		var x:=128+floori(n/4.0)+roundi(sin(n*0.14)*6)
		var y:=57+n
		if y>=103: break
		_rect(x-2,y,6,1,SPRUCE)
		_rect(x-1,y,4,1,Color("66cbdf"))
		if n%8==3: _rect(x,y,3,1,W)
	for field in [Vector2i(66,78),Vector2i(81,78),Vector2i(73,89)]:
		_rect(field.x-1,field.y-1,15,10,Color("778753"))
		for j in 4:
			_rect(field.x,field.y+j*2,13,2,Color("c89544"))
			_rect(field.x,field.y+j*2,13,1,GOLD)
			_rect(field.x+1+j*3,field.y+2*j,1,1,W)
	for point in [Vector2i(32,115),Vector2i(46,118),Vector2i(71,168),Vector2i(93,172),Vector2i(264,157)]:
		_house(point.x,point.y,4,9,RED if point.x%2 else BLUE)
	for p in [[282,75],[295,89],[349,111],[352,164]]:
		_rect(p[0]-1,p[1]-12,3,12,INK)
		_rect(p[0],p[1]-12,1,12,STONE)
		_rect(p[0]-4,p[1]-11,9,2,INK)
		_rect(p[0]-2,p[1]-7,5,1,INK)
		for d in [-1,1]: _rect(p[0]+3*d-1,p[1]-12,2,2,GOLD)


func _tree(x:int,y:int,autumn:bool) -> void:
	_rect(x-2,y,6,1,Color("638964"))
	_rect(x,y-4,1,4,RAIL)
	_spot(Vector2i(x,y-4),3,TILE if autumn else SPRUCE)
	_spot(Vector2i(x-1,y-6),2,RED if autumn else Color("429569"))
	_rect(x-2,y-7,2,1,GOLD if autumn else Color("abe272"))


func _mountain(x:int,y:int,h:int) -> void:
	for dy in h:
		var a:=floori(dy*0.75)
		_rect(x-a,y-h+dy,2*a+2,1,INK)
		_rect(x-a+1,y-h+dy,a,1,W if dy<3 else Color("a0b6be"))
		_rect(x+1,y-h+dy,a,1,STONE)


func _tracks() -> void:
	for link in LINKS:
		var start:Vector2=POINTS[link[0]]
		var end:Vector2=POINTS[link[1]]
		var bridge:bool=link[1] in [7,8,10,11]
		var side:=start.direction_to(end).orthogonal()
		var tangent:=side.orthogonal()
		var dist:=roundi(start.distance_to(end))
		for i in dist:
			var p:=start.lerp(end,float(i)/dist)
			if not bridge: p+=side*4.0*sin(i*PI/dist)
			_spot(Vector2i(p.round()),2,RAIL if bridge else Color("a07a50"))
			if bridge and i%11==0: _rect(roundi(p.x),roundi(p.y)+1,3,6,INK)
		for i in dist:
			var p:=start.lerp(end,float(i)/dist)
			if not bridge: p+=side*4.0*sin(i*PI/dist)
			if bridge:
				_line(Vector2i((p-side).round()),Vector2i((p+side).round()),GOLD if i%4==0 else INK)
				if i%4==0: _line(Vector2i((p-side*2).round()),Vector2i((p+side*2).round()),W)
			else:
				_spot(Vector2i(p.round()),1,W)
				if i%5==0: _line(Vector2i(p.round()),Vector2i((p+tangent).round()),TILE)


func _house(x:int,y:int,w:int,h:int,roof:Color) -> void:
	_rect(x-w,y-h,w*2+1,h+1,INK)
	_rect(x-w+1,y-h+1,w*2-1,h-1,W)
	_rect(x+1,y-h+1,w-1,h-1,Color("ecb778"))
	for k in range(0,w+2):
		var rise:=floori(0.68*k)
		_rect(x-k,y-h+rise,k*2+1,2,INK)
		if k>1:
			_rect(x-k+1,y-h+rise,2*k-1,1,roof)
			_rect(x-k+1,y-h+rise,2,1,GOLD)
	_rect(x-2,y-5,5,5,INK)
	_rect(x-1,y-4,2,3,BLUE)
	if w>=7:
		for d in [-1,1]:
			_rect(x+d*5-1,y-5,2,3,INK)
			_rect(x+d*5-1,y-5,1,2,FROST)


func _tower(x:int,y:int,roof:Color) -> void:
	_house(x,y,5,20,roof)
	_rect(x-5,y-9,11,2,roof)
	_spot(Vector2i(x,y-13),4,INK)
	_spot(Vector2i(x,y-13),3,W)
	_rect(x,y-15,1,3,INK)
	_rect(x,y-13,2,1,INK)
	_rect(x,y-25,1,6,INK)
	_rect(x+1,y-25,5,3,RED)


func _landmark(i:int,p:Vector2i) -> void:
	var x:=p.x
	var y:=p.y
	_rect(x-10,y,22,2,INK)
	_rect(x-8,y+2,17,1,RAIL)
	match i:
		0: # 杯赛场和看台
			for d in [-1,1]:
				_house(x+d*10,y,4,13,RED)
				_rect(x+d*10,y-19,1,7,INK)
				_rect(x+d*10+1,y-19,5,3,RED)
				_rect(x+d*10-1,y-8,3,4,BLUE)
			_rect(x-8,y-10,17,10,INK)
			_rect(x-7,y-9,15,7,BLUE)
			_rect(x-4,y-11,9,4,GOLD)
			_rect(x-3,y-7,7,2,GOLD)
			_rect(x,y-5,1,2,GOLD)
			_rect(x-2,y-3,5,1,GOLD)
		1: # 层层红瓦
			_house(x-8,y-9,7,11,BLUE)
			_house(x+7,y-7,7,13,RED)
			_house(x-10,y,7,12,RED)
			_house(x+7,y,7,12,BLUE)
			_tower(x,y,RED)
		2:
			_house(x,y,6,17,RED)
			for axis:Vector2i in [Vector2i(9,5),Vector2i(-5,9),Vector2i(-9,-5),Vector2i(5,-9)]:
				var hub:=Vector2i(x,y-14)
				_line(hub,hub+axis,INK,3)
				_line(hub+axis/3,hub+axis,W,2)
			_spot(Vector2i(x+1,y-13),2,GOLD)
		3: # 退潮后只露出石滩、浅水和贝壳。
			for d in [-1,1]: _mountain(x+d*10,y,8)
			_rect(x-8,y-3,17,3,BLUE)
			_rect(x-11,y-2,9,1,FROST)
			_rect(x+3,y,7,1,W)
			_spot(p+Vector2i(0,-10),8,INK)
			_spot(p+Vector2i(0,-10),7,Color("ffab86"))
			for k in range(-2,3):
				_line(p+Vector2i(0,-4),p+Vector2i(k*3,-16+absi(k)*2),W)
			_rect(x-4,y-4,9,2,W)
		5:
			_mountain(x-7,y,17)
			_mountain(x+5,y,21)
			_spot(Vector2i(x,y-5),7,INK)
			_rect(x-7,y-5,15,6,INK)
			_rect(x-5,y-3,11,4,BLUE)
			_rect(x-3,y-3,5,2,FROST)
			_spot(Vector2i(x,y-11),3,GOLD)
			_rect(x-4,y-9,9,2,W)
		4:
			for d in [-1,1]: _tree(x+d*8,y,true)
			_rect(x-2,y-13,5,14,RAIL)
			for b in [Vector2i(-5,-11),Vector2i(5,-11),Vector2i(0,-16)]:
				_spot(p+b,6,TILE)
				_spot(p+b+Vector2i(-1,-2),5,RED)
				_rect(x+b.x-4,y+b.y-5,5,2,GOLD)
		6,8:
			var roof:=BLUE if i==6 else RED
			_house(x-8,y,7,12,roof)
			_house(x+8,y,7,12,roof)
			_tower(x,y,roof)
		7:
			_rect(x-15,y-11,29,12,INK)
			_rect(x-14,y-10,27,8,W)
			_rect(x-14,y-4,27,2,RED)
			_rect(x-16,y-12,31,2,BLUE)
			for k in 5: _rect(x-13+k*5,y-9,4,4,INK)
			for k in 3: _spot(Vector2i(x-10+k*10,y),2,INK)
		9:
			_mountain(x-8,y,11)
			_mountain(x+9,y,14)
			_rect(x-7,y-14,15,14,INK)
			_rect(x-6,y-13,13,12,RED)
			_rect(x-2,y-14,5,8,INK)
			for d in [-1,1]: _rect(x+d*5-1,y-13,3,4,W)
		10:
			for k in 3:
				_rect(x-12+k*10,y-14,5,15,INK)
				_rect(x-11+k*10,y-10,3,10,STONE)
			_rect(x-15,y-15,31,5,INK)
			_rect(x-15,y-14,31,2,GOLD)
			for k in 7: _rect(x-13+4*k,y-18,1,4,INK)
			_rect(x-14,y-18,29,1,W)
		11,12:
			for d in [-1,1]:
				_rect(x+d*8-2,y-19,5,19,INK)
				for k in 4: _rect(x+d*8-1,y-18+k*4,3,3,W if k%2 else RED)
			_house(x,y,9,15,BLUE)
			_spot(Vector2i(x,y-9),5,INK)
			_spot(Vector2i(x,y-9),4,FROST if i==11 else GOLD)
			if i==11:
				for n in 5: _rect(x-n/2,y-13+n,1+(n/2)*2,1,BLUE)
				_spot(Vector2i(x,y-8),2,BLUE)
				_rect(x-1,y-9,1,2,W)
			else:
				_line(Vector2i(x+1,y-12),Vector2i(x-2,y-9),BLUE,2)
				_line(Vector2i(x+1,y-9),Vector2i(x-1,y-6),BLUE,2)
		13:
			for r in [13,11,9,7,5,3]:
				_spot(Vector2i(x,y-10),r,{13:INK,11:STONE,9:INK,7:BLUE,5:FROST,3:W}[r])
			for d in [-1,1]:
				_rect(x+d*12-2,y-12,5,12,INK)
				_rect(x+d*12-1,y-11,3,5,GOLD)
