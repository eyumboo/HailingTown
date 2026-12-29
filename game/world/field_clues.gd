extends "biology_ink.gd"
## 同一处痕迹在地图与巢内使用同一画法。只读已探索标志和当前潮位。
const PairWork := preload("res://core/pair_work.gd")
const BARB := ["....0.....","...030....","..0220....",".02120.00.","0211200220","011120220.","00110230..",".002030...","..010.....",".00......."]
const KERNEL := ["...00...",".00230..","0222230.","0222210.",".012100.","..010...","...0...."]
const FINDINGS := {
	"ex50":["果皮上沾了一圈麦粉。","绒羽底下压着一根粗牛毛。","翻开叶子，底下藏着一整穗麦。"],
	"sky15":["果皮上映出五道细细的彩光。","羽尖有个圆圆的金斑。","叶背的两道光都停在巢沿。"],
	"bay03":["红果里空了，籽都落进泥里。","羽梗沾着潮水带来的细沙。","苇叶的折痕里卡着半片种壳。"],
}
const LEVELS := ["低潮 · 一排籽坑露出了泥面。","平潮 · 坑里各有两片嫩芽。","高潮 · 两片嫩芽卡在巢边。"]


static func nest_line(id: String, flags: Dictionary, tide: int) -> String:
	match id:
		"ex50":
			return "牛背上的麦穗正好垂到洞口。" if flags.has("field_meadow_trail") else "这么高的麦穗，它怎么够得着？"
		"sky15": return "巢边亮得刺眼，窝里恰好背阴。"
		"bay03":
			if not flags.has("pair_done_sprout"): return "西南的苗床里，有同样的种壳。"
			return LEVELS[tide]
	return ""


static func lead(id: String, flags: Dictionary, tide: int) -> String:
	match id:
		"ex50": return "穗梗上还缠着一根牛毛。" if flags.has("field_meadow_trail") else "去西南找白沙小蹄印。"
		"sky15": return "日斑雏挡住直射的光，晶角羔把余光分成五色。"
		"bay03":
			if not flags.has("pair_done_sprout"): return "带芽耳兔去归根苗床，帮幼苗分到水。"
			return ["去苗床看籽坑，在调潮闸换到平潮。","沿潮沟看过去。涨到高潮，幼苗会在哪儿停下？","芽耳兔借涨潮，把幼苗送到新家。"][tide]
	return ""


static func _sprig(c, at: Vector2, lean: float) -> void:
	var tip := at+Vector2(lean,-11)
	stroke(c,at,tip,INK,3)
	stroke(c,at,tip,LIME,1)
	for j in [-1,1]:
		stamp(c,tip+Vector2(4*j,j-2),BARB,LIME,LEAF,HONEY,j)


static func _grain(c, at: Vector2, upright: bool) -> void:
	var axis := Vector2(.7,-.85) if upright else Vector2(.92,-.24)
	stroke(c,at-axis*9,at+axis*9,BARK,3)
	for j in range(-2,3):
		var p := at+axis*j*3.8+axis.orthogonal()*(-2 if j%2==0 else 2)
		stamp(c,p,KERNEL,GOLD,BARK,HONEY,1 if j%2 else -1)
	arc(c,at,5,4,-1.2,2.4,BARK,1.5)
	stroke(c,at+Vector2(-4,3),at+Vector2(-13,2),BARK,1.5)


static func _light(c, at: Vector2, time: float) -> void:
	var glow := .5+.5*sin(time*2.3)
	oval(c,at-Vector2(13,6),4,4,GOLD)
	fleck(c,at-Vector2(13,6),HONEY,2+roundi(glow*2))
	for i in 5:
		var p := at+Vector2(16+i*2,-4-i*2)
		stroke(c,p,p+Vector2(11,3),Color(SUN[i],.65+.35*glow),2)


static func nearby(c, zone: String, kind: String, p: Vector2, flags: Dictionary, tide: int, t: float) -> void:
	if kind=="rock" and zone=="shore" and flags.has("field_shore_rock"):
		var groove := p+Vector2(-2,-7)
		oval(c,groove,8,4,INK)
		oval(c,groove,6,2,SEA)
		if flags.has("field_shore_trail"):
			oval(c,groove,6,3,BARK)
			_sprig(c,groove,sin(t*2))
			fleck(c,groove+Vector2(6,-2),GEM,1)
	if kind!="nest": return
	match zone:
		"meadow": _grain(c,p+Vector2(-10,-10),flags.has("field_meadow_trail"))
		"boltisle": _light(c,p-Vector2(0,5),t)
		"mangrove":
			if flags.has("pair_done_sprout") and tide==2:
				_sprig(c,p+Vector2(-13,-11),sin(t*2))
				ripple(c,p,fposmod(.64*t,1.),17.)


static func nursery(c, tide: int, t: float) -> void:
	var bed: Vector2 = PairWork.SITES.sprout.at
	for i in 3:
		# 苗床的木框由协作点绘在上层，芽尖也需完整露在框前的泥面上。
		var at := bed+Vector2(i*16-16,23+3*(i%2))
		oval(c,at,6,3,BARK)
		oval(c,at+Vector2.UP,4,2,INK)
		if tide==0: stamp(c,at,KERNEL,GOLD)
		elif tide==1: _sprig(c,at,sin(t+i))
		else: ripple(c,at,fposmod(t*.48+i*.27,1.),9.)


static func detail(c, id: String, index: int, p: Vector2, t: float, tide: int, watered: bool) -> void:
	c.draw_set_transform(p.round(),0.,Vector2(2.6,2.6))
	oval(c,Vector2(0,7),16,4,SHADE)
	match id:
		"ex50":
			if index==0:
				stamp(c,Vector2.ZERO,FRUIT,ROSE)
				for j in 4: pixel(c,Vector2(j*3-4,4-j%2),HONEY,2,1)
			elif index==1:
				arc(c,Vector2(1,3),10,6,-1.7,2.7,BARK,2)
				stamp(c,Vector2(-3,-3),BARB,HONEY,BARK)
			else: _grain(c,Vector2.ZERO,false)
		"sky15":
			if index==0:
				stamp(c,Vector2.ZERO,FRUIT,ROSE)
				for i in 5: stroke(c,Vector2(5,-3+i),Vector2(14,-7+i*3),SUN[i],1)
			elif index==1:
				stamp(c,Vector2.ZERO,BARB,GEM,SEA,FROST)
				fleck(c,Vector2(3,-2),GOLD,4)
			else:
				stamp(c,Vector2.ZERO,LEAFLET,LIME,LEAF)
				_light(c,Vector2(-6,3),t)
		"bay03":
			var pos := Vector2(0,3)
			if watered and index==2 and tide>0:
				_sprig(c,pos+Vector2(0,4),sin(t))
				if tide==2: ripple(c,pos,fposmod(t*.6,1.),13.)
			else:
				stamp(c,pos,FRUIT if index==0 else (BARB if index==1 else LEAFLET),ROSE if index==0 else LIME)
				stamp(c,pos+Vector2(6,-2),KERNEL,GOLD)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
