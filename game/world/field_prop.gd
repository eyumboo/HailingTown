extends RefCounted
## 以脚底为原点的像素画。每种状态只烘焙三张小图，所有地图共用；不改画布、滤镜或随机数。
const ANCHOR := Vector2i(34,64)
const SIZE := Vector2i(68,80)
# 阴影半宽、最高处。高光留在主体的斜上方，不盖住玩家。
const SHAPES := {
	"tree":[21,51],"grass":[17,22],"rock":[19,29],"nest":[18,25],
	"bloom":[15,34],"fish":[21,31],"shell":[16,27],"bell":[17,45],
	"tablet":[18,41],"vine":[18,33],"camp":[23,38],"trail":[15,25],
}
const INK := Color("182740")
const CREAM := Color("fff9d3")
const GOLD := Color("ffd362")
const AMBER := Color("de8533")
const RUST := Color("a44932")
const BARK := Color("572d34")
const WOOD := Color("915034")
const TAN := Color("d59049")
const STRAW := Color("ffe28c")
const PINE := Color("154749")
const JADE := Color("18745b")
const LEAF := Color("50ad53")
const LIME := Color("a2dc52")
const TIP := Color("edf87c")
const SLATE := Color("3c4666")
const STEEL := Color("7183a0")
const SILVER := Color("b6cccf")
const CORAL := Color("f4514a")
const ROSE := Color("ffa480")
const WINE := Color("98264a")
const OCEAN := Color("225895")
const TEAL := Color("109ba7")
const AQUA := Color("55e7da")
const ICE := Color("cbfff1")
const PURPLE := Color("8451b4")
const LILAC := Color("de9dff")
static var _textures := {}
var _img: Image


static func draw(c, kind: String, p: Vector2, t: float, done: bool, near: bool) -> void:
	if not SHAPES.has(kind): return
	var sway := roundi(sin(t*4.1 + p.x*.13 + p.y*.09))
	var key := "%s:%d%d:%d" % [kind,int(done),int(near),sway]
	if not _textures.has(key):
		var art := render(kind,done,near,sway)
		# 镜头通常放大两倍。即使父节点采用线性过滤，像素边缘也保持清晰。
		art.resize(SIZE.x*2,SIZE.y*2,Image.INTERPOLATE_NEAREST)
		_textures[key] = ImageTexture.create_from_image(art)
	c.draw_texture_rect(_textures[key],Rect2(p.round()-Vector2(ANCHOR),Vector2(SIZE)),false)


static func render(kind: String, done: bool, near: bool, sway: int) -> Image:
	var brush = new()
	return brush._paint(kind,done,near,sway)


func _canvas() -> Image:
	return Image.create_empty(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)


func _paint(kind: String, done: bool, near: bool, s: int) -> Image:
	_img = _canvas()
	match kind:
		"tree": _tree(done,s)
		"grass": _grass(done,s)
		"rock": _rock(done,s)
		"nest": _nest(done,s)
		"bloom": _bloom(done,s)
		"fish": _fish(done,s)
		"shell": _shell(done,s)
		"bell": _bell(done,s)
		"tablet": _tablet(done,s)
		"vine": _vine(done,s)
		"camp": _camp(done,s)
		"trail": _trail(done,s)
		_: return _img
	var sprite := _img
	var w: int = SHAPES[kind][0]
	var h: int = SHAPES[kind][1]
	_img = _canvas()
	var tint := AQUA if done else GOLD
	if near:
		_oval(0,0,w+6+s,9,Color("172344bb"))
		_oval(0,0,w+5+s,8,tint)
		_oval(0,0,w+4+s,6,Color("19384293"))
		_box(-8,7,16,2,CREAM)
	if kind!="trail":
		_oval(0,0,w,5,Color("11243d81"))
		_oval(0,0,w-5,3,Color("10193998"))
	# 遮罩只取实体轮廓。走近后描一层暖白或薄荷色边，已用过的物件仍可辨认。
	var solid := _canvas()
	var rect := Rect2i(Vector2i.ZERO,SIZE)
	if near:
		solid.fill(ICE if done else CREAM)
		for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			_img.blit_rect_mask(solid,sprite,rect,dir*2)
	solid.fill(INK)
	for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		_img.blit_rect_mask(solid,sprite,rect,dir)
	_img.blit_rect_mask(sprite,sprite,rect,Vector2i.ZERO)
	if not done or near:
		_star(w-4,-h+2+s*2,4 if near else 3,tint)
	if near: _star(-w-1,-14-s*3,3,tint)
	return _img


func _box(x: int, y: int, w: int, h: int, color: Color) -> void:
	_img.fill_rect(Rect2i(ANCHOR.x+x,ANCHOR.y+y,w,h),color)


func _oval(x: int, y: int, rx: int, ry: int, color: Color) -> void:
	for j in range(-ry,ry+1):
		var r := floori(rx*sqrt(1.0-pow(float(j)/(ry+.3),2)))
		_box(x-r,y+j,r*2+1,1,color)


func _stroke(x: int, y: int, u: int, v: int, w: int, color: Color) -> void:
	var n := maxi(1,maxi(absi(u-x),absi(v-y)))
	for i in n+1:
		var f := float(i)/n
		_box(roundi(lerpf(x,u,f))-(w>>1),roundi(lerpf(y,v,f))-(w>>1),w,w,color)


func _star(x: int, y: int, r: int, tone: Color) -> void:
	_box(x-1,y-r-1,3,2*r+3,Color("34415a91"))
	_box(x-r-1,y-1,2*r+3,3,Color("34415a91"))
	_box(x-r,y,2*r+1,1,tone)
	_box(x,y-r,1,2*r+1,tone)
	_box(x-1,y-1,3,3,Color.WHITE)


func _leaf(x: int, y: int, side: int, rise: int, lit := true) -> void:
	_stroke(x,y,x+side*6,y-rise,3,PINE)
	_stroke(x+side*2,y-2,x+side*5,y-rise,4,LEAF if lit else JADE)
	_stroke(x+side*3,y-3,x+side*7,y-rise-2,2,LIME if lit else LEAF)
	_box(x+side*7,y-rise-2,1,1,TIP)


func _tree(done: bool, s: int) -> void:
	for d in [-1,1]:
		_stroke(0,-5,9*d,0,4,BARK)
		_stroke(0,-14,d*13,-26,5,BARK)
		_stroke(0,-15,d*12,-26,2,TAN)
	_stroke(-1,-2,2,-22,9,BARK)
	_stroke(-3,-3,0,-21,5,WOOD)
	_stroke(-4,-5,-3,-12,2,TAN)
	_box(0,-10,2,3,BARK)
	_stroke(-2,-10,0,-13,1,TAN)
	_stroke(1,-7,3,-9,1,BARK)
	_stroke(0,-4,-1,-1,1,TAN)
	for b in [[1,-39,13],[-11,-32,12],[12,-30,11],[-3,-28,12]]:
		var x: int = b[0]+s
		var y: int = b[1]
		var r: int = b[2]
		_oval(x,y,r,r-1,PINE)
		_oval(x-1,y-2,r-1,r-3,JADE)
		_oval(x-2,y-4,r-3,r-5,LEAF)
		_oval(x-4,y-6,r-6,3,LIME)
		_box(x-6,y-8,4,2,TIP)
		_box(x+4,y-4,3,2,LIME)
		_box(x+2,y+4,3,2,LEAF)
		_box(x-6,y+3,2,2,LEAF)
		_box(x-9,y-3,2,2,LIME)
		_box(x-7,y-4,3,1,TIP)
		_box(x+1,y-9,3,2,LIME)
		_box(x+4,y-8,2,1,TIP)
		_stroke(x+6,y+2,x+8,y,2,LEAF)
		_stroke(x-2,y+5,x-4,y+3,2,LEAF)
		_box(x-3,y+3,2,1,LIME)
	for a in [[-13,-30],[3,-40],[12,-25],[-3,-20]]:
		var x: int = a[0]+s
		var y: int = a[1]
		_box(x,y-6,2,4,BARK)
		_box(x-4,y-6,4,2,TIP)
		if done:
			_box(x,y-2,2,2,LIME)
			continue
		_oval(x,y,5,5,WINE)
		_oval(x,y-1,4,4,CORAL)
		_oval(x-1,y-2,3,2,AMBER)
		_box(x+2,y+1,1,2,ROSE)
		_box(x-3,y-3,3,2,CREAM)
	_leaf(-6,1,-1,4)
	_leaf(7,1,1,2,false)


func _grass(done: bool, s: int) -> void:
	_oval(0,-2,15,4,PINE)
	for i in range(-4,5):
		var x := i*3
		var y := -(6+(i*i+2)%4) if done else -(21-absi(i)*2+i%3)
		var tip := x+i*2+s
		_stroke(x,-2,tip,y,4,PINE)
		_stroke(x-1,-3,tip,y,2,LEAF)
		_stroke(tip,y,tip+s-1,y-2,2,LIME if done else TIP)
		if not done and i in [-2,1,3]:
			_oval(tip+s,y-3,2,4,AMBER)
			_box(tip+s-1,y-6,2,5,GOLD)
			_box(tip+s-1,y-6,2,2,CREAM)
	for x in [-9,0,8]: _leaf(x,1,1 if x>0 else -1,3 if done else 6)
	if not done:
		for x in [-13,-4,5,13]:
			var y := -8+absi(x)%3
			_oval(x,y,2,2,CREAM)
			_box(x-1,y,2,2,AMBER)


func _gem(x: int, y: int, w: int, h: int, dark: Color, mid: Color, light: Color) -> void:
	for i in h:
		var r := mini(w,1+floori(i*.8))
		_box(x-r,y-h+i,2*r+1,1,dark)
		_box(x-r,y-h+i,r+1,1,mid)
		if i<w+1: _box(x-r,y-h+i,r+1,1,light)
	_box(x-1,y-h+2,1,h-3,light)
	_stroke(x-w+1,y-h+w,x-1,y-h+w+3,1,dark)
	_stroke(x,y-h+w+3,x+w-1,y-h+w,1,mid)


func _rock(done: bool, s: int) -> void:
	_oval(-1,-6,18,8,SLATE)
	if not done:
		_gem(-10,-8,5,13,OCEAN,TEAL,ICE)
		_gem(1,-9,7,22,OCEAN,AQUA,ICE)
		_gem(10,-6,5,12,PURPLE,LILAC,CREAM)
		_star(2,-23+s*3,2,ICE)
	for x in [-11,11,-1]:
		var r := 9 if x==-1 else 8
		_oval(x,-4,r,6,SLATE)
		_oval(x-1,-6,r-2,5,STEEL)
		_box(x-4,-10,6,2,SILVER)
		_stroke(x,-8,x+3,-6,1,SLATE)
		_box(x-4,-5,2,1,SILVER)
		_box(x+4,-3,2,2,INK)
	if done:
		_stroke(-5,-8,1,-5,2,INK)
		_stroke(1,-5,-2,0,2,INK)
		_box(14,2,3,2,AQUA)


func _nest(done: bool, s: int) -> void:
	_oval(0,-7,18,9,WOOD)
	_oval(0,-9,18,7,STRAW)
	_oval(0,-8,15,6,BARK)
	for d in [-1,1]:
		_stroke(d*6,-4,d*19,-12,2,TAN)
		_leaf(13*d,-8,d,7,d==1)
	if not done:
		# 一片衔回巢内的蓝羽，羽轴在风里颤动。
		_stroke(-5,-8,6+s,-23,6,OCEAN)
		_stroke(-2,-13,7+s,-24,5,TEAL)
		_stroke(2,-19,8+s,-25,3,AQUA)
		_stroke(-7,-6,8+s,-25,1,CREAM)
		_box(3,-14,3,1,OCEAN)
		_box(-5,-18,3,1,ICE)
	else:
		for a in [[-7,-10],[-2,-9],[4,-11],[8,-9]]:
			_oval(a[0],a[1],2,1,GOLD)
			_box(a[0]-1,a[1]-1,2,1,CREAM)
	_oval(0,-4,15,5,WOOD)
	for i in range(-3,4):
		var x := i*4
		var y := -3-absi(i)
		_stroke(x-3,y+1,x+2,y-2,2,TAN)
		_stroke(x-3,y-1,x+2,y-4,1,STRAW)
		_box(x,y+2,3,1,AMBER)
	_box(-8,-3,5,1,STRAW)
	_box(1,-4,6,1,STRAW)


func _bloom(done: bool, s: int) -> void:
	var top := -12 if done else -24
	_stroke(0,0,s*2,top,4,PINE)
	_stroke(-1,-1,s*2-1,top,2,LIME)
	for d in [-1,1]:
		_leaf(3*d,-1,d,3)
		_leaf(1,-7,d,6,false)
	if done:
		_oval(2*s,top-3,4,6,JADE)
		_oval(2*s-1,top-5,2,4,LIME)
		return
	for i in 6:
		var v := (Vector2.UP.rotated(i*TAU/6)*8).round()
		var x := int(v.x)+2*s
		var y := int(v.y)+top
		_oval(x,y,5,5,PURPLE)
		_oval(x,y-1,4,4,LILAC)
		_box(x-2,y-4,4,2,CREAM)
		_stroke(x,y,x-signi(int(v.x))*3,y-signi(int(v.y))*3,1,ROSE)
	_oval(s*2,top,6,6,WINE)
	_oval(s*2,top-1,5,5,AMBER)
	_oval(s*2-1,top-2,4,3,GOLD)
	_box(s*2-2,top-3,3,2,CREAM)


func _fish(done: bool, s: int) -> void:
	# 近岸的水纹、鱼影、竹竿和浮子组成同一处钓位。收竿后只余小水圈。
	_oval(2,-2,20,5,OCEAN)
	_oval(2,-3,18,4,TEAL)
	for x in [-10,7]:
		_box(x+s*2,-1,8,1,AQUA)
		_box(x-s*2,-6,6,1,ICE)
	_stroke(-15,0,-10,-12,4,BARK)
	_stroke(-15,-1,-11,-11,2,STRAW)
	if done:
		_stroke(-15,-9,8,-6,3,WOOD)
		_stroke(-15,-10,8,-7,1,STRAW)
		_box(9,-7+s,5,2,ICE)
		return
	_stroke(-16,-5,-4,-28+s,4,BARK)
	_stroke(-16,-6,-4,-29+s,2,TAN)
	_stroke(-4,-29+s,6,-32+s,3,WOOD)
	_stroke(-4,-30+s,6,-33+s,1,STRAW)
	_stroke(6,-32+s,12,-30+s,2,TAN)
	_stroke(12,-30+s,12,-6+s,2,SLATE)
	_stroke(12,-29+s,12,-6+s,1,ICE)
	_oval(12,-9+s,3,5,CORAL)
	_box(9,-9+s,7,3,CREAM)
	_box(11,-14+s,2,2,GOLD)
	_oval(-12,-13,4,4,INK)
	_oval(-12,-13,3,3,GOLD)
	_box(-13,-14,3,3,RUST)
	var x := s*3-2
	_oval(x,-4,5,2,OCEAN)
	for d in [-1,1]: _stroke(x-4,-4,x-7,-4+2*d,2,OCEAN)
	_box(x+2,-5,2,1,CREAM)


func _shell(done: bool, s: int) -> void:
	# 扇壳的肋从铰合处向外展开，珠心随涌浪轻晃。
	var y := -12 if done else -16
	for i in range(-2,3):
		var x := i*5
		var top := y-6+absi(i)*3
		_stroke(0,-5,x,top,7,WINE)
		_oval(x,top,5,5,WINE)
		_oval(x,top-1,4,4,ROSE)
		_stroke(0,-6,x,top-1,4,CORAL)
		_stroke(-1,-7,x-1,top-2,2,ROSE)
		_box(x-2,top-4,4,2,CREAM)
	_oval(0,-5,16,6,WINE)
	_oval(0,-6,14,5,ROSE)
	_oval(0,-6,11,4,PURPLE)
	_box(-7,-2,14,2,CREAM)
	for x in [-12,-9,9,12]: _box(x,-4,2,2,CREAM)
	if not done:
		_oval(0,-10+s,7,7,OCEAN)
		_oval(0,-11+s,6,6,AQUA)
		_oval(-1,-12+s,5,5,ICE)
		_oval(-3,-14+s,2,2,Color.WHITE)
	else: _box(-4,-7,6,1,LILAC)


func _post(x: int, top: int) -> void:
	_box(x-3,top,7,-top+1,BARK)
	_box(x-2,top,4,-top,WOOD)
	_box(x-2,top,1,-top,TAN)
	_box(x-4,top-1,9,4,AMBER)
	_box(x-3,top-1,6,2,STRAW)
	_box(x-4,-5,9,5,SLATE)
	_box(x-4,-5,9,2,STEEL)
	_box(x-3,-5,3,2,SILVER)


func _bell(done: bool, s: int) -> void:
	_post(-11,-37)
	_box(-17,-39,35,4,BARK)
	_box(-18,-39,36,2,CORAL)
	_stroke(-14,-41,0,-44,4,PINE)
	_stroke(0,-44,14,-41,4,PINE)
	_box(-18,-43,36,2,JADE)
	_box(-19,-44,5,3,AQUA)
	_box(14,-44,5,3,AQUA)
	_box(-3,-47,7,3,GOLD)
	for x in [-15,-10,-5,0,5,10,15]: _box(x,-42,2,2,TEAL)
	_box(-13,-34,5,2,AMBER)
	_box(-14,-12,7,2,GOLD)
	_box(2,-35,2,6,STRAW)
	var x := 3+s
	_oval(x,-25,7,7,OCEAN if done else RUST)
	_box(x-7,-25,15,5,OCEAN if done else RUST)
	_oval(x-1,-26,5,5,TEAL if done else AMBER)
	_box(x-4,-28,4,6,AQUA if done else GOLD)
	_box(x-9,-21,19,4,PINE if done else BARK)
	_box(x-8,-21,17,2,ICE if done else GOLD)
	_box(x-5,-28,2,3,CREAM)
	_oval(x,-16,3,2,STRAW)
	_stroke(x,-14,x+s*4,-6,4,WINE)
	_stroke(x,-14,x+s*4,-7,2,CORAL)
	_box(x+s*4-2,-7,4,2,GOLD)
	_box(x+s*4-2,-5,1,2,CORAL)
	_box(x+s*4+1,-5,1,2,CORAL)
	_leaf(-13,0,-1,4)
	if done: _star(15,-25+s,2,AQUA)


func _tablet(done: bool, s: int) -> void:
	# 海浪刻纹点亮后沿着凿痕透出青光。
	_box(-12,-35,25,31,SLATE)
	_box(-9,-39,18,33,SLATE)
	_box(-6,-41,11,5,STEEL)
	_box(-11,-34,20,27,STEEL)
	_box(-8,-38,15,8,STEEL)
	_box(-10,-33,2,24,SILVER)
	_box(-6,-39,10,2,SILVER)
	_box(-8,-32,15,22,INK)
	_box(-7,-31,13,20,PINE if done else SLATE)
	_gem(-1,-23,4,7,TEAL if done else WOOD,AQUA if done else AMBER,ICE if done else STRAW)
	var cut := AQUA if done else SILVER
	for i in 2:
		var y := -21+i*5
		_stroke(-6,y+2,-2,y,2,cut)
		_stroke(-2,y,2,y+2,2,cut)
		_stroke(2,y+2,5,y,2,cut)
	_box(-15,-8,31,7,SLATE)
	_box(-16,-8,31,3,SILVER)
	_box(-13,-5,22,3,STEEL)
	_box(-13,-36,8,3,JADE)
	_box(-11,-37,9,2,LIME)
	_box(-13,-35,3,7,LEAF)
	_box(3,-36,4,1,SILVER)
	_box(8,-30,2,3,SLATE)
	_box(8,-17,1,2,SILVER)
	_box(-10,-5,3,1,SLATE)
	_box(-8,-4,2,2,SLATE)
	_box(6,-9,4,2,JADE)
	_box(9,-10,2,2,LIME)
	_leaf(9,-1,1,5)
	_leaf(-11,0,-1,2,false)
	if done: _star(-1,-27+s,2,AQUA)


func _vine(done: bool, s: int) -> void:
	for d in [-1,1]:
		_post(d*13,-28)
		for i in 3:
			var y := -22+i*6
			_stroke(d*10,y,d*16,y-3,3,PINE)
			_stroke(d*10,y-1,d*16,y-4,1,LIME)
		_leaf(d*14,-25,d,6)
		_leaf(d*15,-13,d,4+s,d==-1)
		_leaf(d*13,0,d,3)
		_oval(d*15,-19,2,2,ROSE)
		_box(d*15-1,-20,2,2,CREAM)
		if done:
			_gem(d*13,-28,4,8,OCEAN,AQUA,ICE)
			continue
		# 松脱的两段吊索，开通时改为绑实的踏板。
		_stroke(d*10,-21,d*5,-14+s*d,3,PINE)
		_stroke(d*10,-22,d*5,-15+s*d,2,LIME)
		_stroke(d*5,-15+s*d,d*5,-9+s*d,2,TAN)
		_box(d*5-2,-10+s*d,5,2,STRAW)
	if done:
		for i in 3:
			var y := -10+i*5
			_box(-10,y,21,5,BARK)
			_box(-9,y,19,4,TAN)
			_box(-9,y,15,1,STRAW)
			for d in [-1,1]: _box(d*7,y+1,2,2,WOOD)
	else:
		_stroke(-9,-3,0,-2,3,WOOD)
		_stroke(1,-3,10,-6,3,TAN)


func _camp(done: bool, s: int) -> void:
	_stroke(-7,-30,-7,-38,2,WOOD)
	_box(-6,-38,9,5,CORAL)
	_box(2,-37+s,5,4,CORAL)
	_box(-5,-37,3,2,STRAW)
	# 帆布帐篷的受光侧、背光侧与卷起的门帘。
	for i in 26:
		var side := roundi(i*.55)
		var y := -30+i
		_box(-7-side,y,15+side*2,1,TEAL if done else RUST)
		_box(-7-side,y,1+side*2,1,AQUA if done else AMBER)
		_box(-7-side,y,3,1,ICE if done else STRAW)
		_box(-7+side,y,2,1,PINE if done else WOOD)
		if i>7:
			var gap := roundi((i-7)*.43)
			_box(-7-gap,y,2*gap+1,1,INK)
			_box(-9-gap,y,2,1,CREAM)
	_stroke(-5,-30,8,-30,2,CREAM)
	_stroke(5,-28,16,-9,1,AQUA if done else AMBER)
	_stroke(4,-28,15,-9,1,PINE if done else WOOD)
	_box(1,-21,6,6,PINE if done else BARK)
	_box(2,-20,4,4,GOLD)
	_box(3,-20,1,4,CREAM)
	_stroke(-7,-29,-25,-4,1,STRAW)
	_box(-26,-6,2,5,WOOD)
	_box(-22,-5,25,2,BARK)
	_box(-12,-9,8,3,TAN)
	_box(-12,-9,6,1,GOLD)
	_stroke(6,1,19,-4,4,BARK)
	_stroke(6,-4,18,1,3,WOOD)
	_box(6,-5,4,2,TAN)
	if done:
		_oval(12,-4,6,2,SLATE)
		_box(11,-5,3,1,CORAL)
		_box(13+s,-10,3,2,SILVER)
		_box(14-s,-14,4,2,CREAM)
	else:
		_stroke(12,-7,14+s,-17,4,WINE)
		_oval(12,-9,6,6,CORAL)
		_oval(13,-9+s,4,5,GOLD)
		_oval(12,-7,2,3,CREAM)
		_box(9+s,-21+s*2,2,2,GOLD)
		_box(16-s,-24+s,2,2,CREAM)


func _trail(done: bool, s: int) -> void:
	# 三步交错的肉垫印，比只供静观的单一痕迹更宽。
	for v in [[-9,-2],[6,-10],[-5,-19]]:
		var x: int = v[0]
		var y: int = v[1]
		_oval(x,y,5,3,BARK)
		_oval(x,y-1,4,2,WOOD if done else AMBER)
		_box(x-3,y-2,6,2,TAN if done else GOLD)
		_box(x-1,y-3,3,1,TAN if done else CREAM)
		for dx in [-6,0,6]:
			var y1 := y-8 if dx==0 else y-6
			_oval(x+dx,y1,2,2,WOOD if done else GOLD)
			_box(x+dx-1,y1-1,2,1,TAN if done else CREAM)
	_box(0,0,2,1,TAN)
	if done:
		_leaf(-10,-7,-1,3,false)
		_leaf(5,-3,1,1)
	else:
		_box(-17,-16+s,2,2,STRAW)
		_box(10,1-s,3,2,GOLD)
