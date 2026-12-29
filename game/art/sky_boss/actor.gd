extends RefCounted
## 吞日神鸟。航图及地图用完整立绘，战斗单独绑定昼翼、夜翼、躯干与尾羽。

const BODY := preload("res://art/sky_boss/body.png")
const FACE := Rect2(342,237,453,453)
const SHEET := preload("res://art/sky_boss/parts.png")
const DAY := Rect2(20,0,525,620)
const NIGHT := Rect2(690,0,550,620)
const CHEST := Rect2(30,637,520,608)
const TAIL := Rect2(604,645,644,609)
const CORNERS := [Vector2(-.5,-.5),Vector2(.5,-.5),Vector2(.5,.5),Vector2(-.5,.5)]
const GOLD := Color("ffd67e")
const DUSK := Color("f27db9")


static func texture() -> Texture2D:
	return BODY


static func draw_fit(c: CanvasItem, box: Rect2) -> void:
	var side := minf(box.size.x,box.size.y)
	c.draw_texture_rect(BODY,Rect2(box.get_center()-Vector2.ONE*(side*.5),Vector2.ONE*side),false)


static func _piece(c: CanvasItem, source: Rect2, pivot: Vector2, at: Vector2, turn: float, scale: float, ink: Color) -> void:
	var basis := Transform2D(turn,Vector2.ONE*scale,0.,at)
	var xy := PackedVector2Array()
	var uv := PackedVector2Array()
	for corner: Vector2 in CORNERS:
		var point := source.get_center()+source.size*corner
		xy.append(basis*(point-pivot))
		uv.append(point/SHEET.get_size())
	c.draw_polygon(xy,PackedColorArray([ink]),uv,SHEET)


static func eclipse(c: CanvasItem,center: Vector2,r: float,t: float,shadow: float,alpha: float,calm:=false) -> void:
	if alpha<=.01: return
	var rim := Color("ffb42e").lerp(Color("ff654e"),shadow)
	for i in range(5,0,-1):
		c.draw_circle(center,r*(1.+i*.084),Color(rim,alpha*(.21-.032*i)))
	if not calm:
		for i in 76:
			var v := Vector2.from_angle(i*TAU/76.+.13*t)
			var reach := 1.06+.14*absf(sin(7.51*i+t*1.9))+.07*(i%3)+shadow*.08
			if r<54.: reach=minf(reach,1.23)
			c.draw_line(center+v*r,center+v*r*reach,Color(rim,.83*alpha),1.7 if i%4 else 3.1)
	c.draw_circle(center,r*1.03,Color("fff3bd",alpha),true,-1,true)
	c.draw_circle(center,r*.96,Color("110b20",alpha),true,-1,true)
	c.draw_arc(center,r,0,TAU,80,Color(GOLD,alpha),r*.052,true)
	var gleam := Vector2.from_angle(-.5+t*.7)
	var spark := center+gleam*r
	for v in [Vector2.RIGHT,Vector2.DOWN]:
		c.draw_line(spark-v*r*.21,spark+v*r*.21,Color(Color.WHITE,.98*alpha),2.1)


## 胸前黑日为身体基点。两翼以各自肩关节合拢，尾羽在扑翼最低点后才荡回。
static func paint(c: CanvasItem,core: Vector2,t: float,zoom: float,day: float,night: float,
		dark: bool,charge: float,thrust: float,tint: Color,hit: int,calm: bool) -> void:
	var beat := sin(t*3.55)
	var tilt := .026*beat-.13*thrust
	var pivot := Transform2D(tilt,Vector2.ONE*zoom,0.,core)
	# 神殿战斗区从 y=190 开始。留出蓄力日冕和扑翼上扬的空间，开场特写不受此约束。
	var compact := zoom<1.
	var moon := core+Vector2(7.,-75.+3.*beat if compact else -84.+5.*beat)*zoom
	eclipse(c,moon,(55.+(5. if compact else 12.)*charge)*zoom,t,charge,tint.a,calm)
	var sway := .14*sin(t*2.2-.94)+.085*thrust
	_piece(c,TAIL,Vector2(985,685),pivot*Vector2(15,29),sway,.247*zoom,tint)
	for i in [1,2]:
		var left: bool = i==1
		var strength := day if left else night
		var side := -1. if left else 1.
		var hue := Color(1.24,1.12,.93) if left else Color(.83,.74,1.05)
		if dark: hue=Color(.78,.78,.97) if left else Color(1.31,1.11,1.15)
		hue=hue.lerp(Color(.37,.29,.55,.76),1.-strength)*tint
		if hit==i: hue=Color(2.6,2.2,1.65,tint.a)
		var rest := .448+.109*beat if compact else .155+.165*beat
		var angle := rest+.54*(1.-strength)+.21*charge+.32*thrust
		var shoulder := pivot*Vector2(16*side,-12)
		var joint := Vector2(487,499) if left else Vector2(747,501)
		_piece(c,DAY if left else NIGHT,joint,shoulder,tilt+side*angle,(.27+.07*strength)*zoom,hue)
	var body := Color(2.7,1.95,1.6,tint.a) if hit==0 else tint
	_piece(c,CHEST,Vector2(373,951),core,tilt,.295*zoom,body)
	var glow := DUSK if dark else GOLD
	var r := (9.2+.84*beat+charge*5.)*zoom
	for j in 2:
		var a := t*2.7+j*PI
		c.draw_arc(core,r,a,a+2.4,16,Color(glow,tint.a),1.7*zoom)
	if charge>.01:
		c.draw_circle(core,r*.52,Color(Color.WHITE,tint.a*charge))
