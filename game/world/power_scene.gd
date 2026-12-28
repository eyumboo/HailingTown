extends RefCounted
## 脚下阴影、场景物件和能力动画均用地图像素。绘制不改调用方的变换、材质或随机数。
const INK := Color("172d44")
const PALE := Color("fff4c7")
const GOLD := Color("ffc354")
const OCHRE := Color("b75b29")
const COPPER := Color("e58336")
const WOOD := Color("8b412c")
const DARK := Color("562c30")
const IRON := Color("395473")
const STEEL := Color("7497b0")
const SILVER := Color("b4d9d9")
const WHITE := Color("ffffea")
const LIME := Color("c4ed6a")
const LEAF := Color("64b34c")
const PINE := Color("246640")
const CYAN := Color("6ffbff")
const SEA := Color("228cba")
const BLUE := Color("19497c")
const LILAC := Color("c6adff")
const VIOLET := Color("694caa")
const PEACH := Color("ff8162")
const TONES := {"火":Color("ff9169"),"水":Color("76dbff"),"木":LIME,"雷":Color("ffe262"),
	"冰":Color("affdff"),"风":Color("92f8c6"),"土":Color("edb383"),"光":PALE,"暗":LILAC,"无":Color("ffe2b9")}
static var _font: SystemFont
var c: CanvasItem
var base: Vector2
var time: float
var p: float
var moving: bool


func paint(canvas: CanvasItem, at: Vector2, kind: String, clock: float, phase: float, ready: bool) -> void:
	c = canvas
	base = at.round()
	time = floorf(clock*24.0)/24.0
	p = maxf(0.0,phase)
	moving = phase>=0.0 and phase<1.0
	_rect(-19,-3,38,7,Color("18263b65"))
	_rect(-14,4,28,2,Color("18263b45"))
	match kind:
		"火": _burn()
		"水": _wheel()
		"木": _vine()
		"雷": _signal()
		"冰": _freeze()
		"风": _clear_fog()
		"土": _split()
		"光": _light()
		"暗": _unlock()
		"无": _unearth()
	if phase<0: _badge(kind,ready)
	if moving:
		for i in 6:
			var k := p*1.55-float(i%3)*0.1
			if k<=0 or k>=1: continue
			var point := Vector2.from_angle(i*TAU/6.0)*Vector2(28,14)*(1.2-0.9*k)
			_star(point+Vector2(0,-13-8*k),2+roundi(sin(k*PI)*2),TONES[kind])


func _rect(x: float,y: float,w: float,h: float,tone: Color) -> void:
	if w>=.5 and h>=.5: c.draw_rect(Rect2(base+Vector2(x,y).round(),Vector2(w,h).round()),tone)


func _line(a: Vector2,b: Vector2,tone: Color,width := 2.0) -> void:
	c.draw_line(base+a.round(),base+b.round(),tone,width)


func _disc(pos: Vector2, radius: float, tone: Color) -> void:
	if radius>0: c.draw_circle(base+pos.round(),radius,tone)


func _star(pos: Vector2,r: int,tone: Color) -> void:
	_rect(pos.x-r,pos.y-1,2*r,2,tone)
	_rect(pos.x-1,pos.y-r,2,2*r,tone)
	_rect(pos.x-1,pos.y-1,2,2,WHITE)


func _badge(kind: String, ready: bool) -> void:
	if not _font:
		_font = SystemFont.new()
		_font.font_names = ["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"]
		_font.font_weight = 700
	var y := -56+roundi(2*sin(time*3+base.x))
	var tone: Color = TONES[kind]
	_rect(-2,y+11,4,4,INK)
	_rect(-1,y+14,2,2,INK)
	_rect(-12,y-9,24,18,INK)
	_rect(-9,y-12,18,24,INK)
	_rect(-10,y-8,20,16,tone if ready else IRON)
	_rect(-8,y-10,16,20,tone if ready else IRON)
	_rect(-7,y-10,14,1,WHITE if ready else SILVER)
	c.draw_string(_font,base+Vector2(-7,y+5),kind,HORIZONTAL_ALIGNMENT_CENTER,14,14,INK if ready else tone)
	if ready: _star(Vector2(11,y-9),3,PALE)


func _chip(at: Vector2, edge: Color, face: Color, shine: Color) -> void:
	_rect(at.x-4,at.y-2,8,4,edge)
	_rect(at.x-2,at.y-4,4,8,edge)
	_rect(at.x-2,at.y-2,4,4,face)
	_rect(at.x-2,at.y-2,2,2,shine)


func _foot() -> void:
	_rect(-15,-5,30,9,INK)
	_rect(-12,-9,24,5,INK)
	_rect(-13,-3,26,5,IRON)
	_rect(-10,-7,20,6,STEEL)
	_rect(-9,-7,18,2,SILVER)
	for s in [-1,1]: _rect(9*s-1,-3,2,3,GOLD)


func _leaf(pos: Vector2,side: int,gold := false) -> void:
	var x := pos.x-4+side*3
	var y := pos.y-5
	_rect(x,y,8,6,PINE)
	_rect(x+2*side,y-2,7,4,PINE)
	_rect(x+1,y,6,3,GOLD if gold else LEAF)
	_rect(x+2+2*side,y-1,4,2,PALE if gold else LIME)


func _burn() -> void:
	# 两道枯藤由中间向两端烧断。箱盖弹起，余烬沿热气升起。
	var lid := smoothstep(0.48,0.78,p)
	var y := -26-10*lid-4*sin(lid*PI)
	if lid>0:
		_rect(-16,y+11,32,-23-y,DARK)
		_rect(-13,y+13,26,-27-y,INK)
		for s in [-1,1]:
			_rect(13*s-2,y+11,4,-24-y,OCHRE)
			_rect(13*s-1,y+11,2,-25-y,GOLD)
	_rect(-17,y,34,14,INK)
	_rect(-15,y+2,30,10,WOOD)
	_rect(-13,y+2,26,3,COPPER)
	for s in [-1,1]:
		_rect(11*s-2,y+1,4,12,OCHRE)
		_rect(11*s-1,y+1,2,9,GOLD)
	_rect(-18,-15,36,18,INK)
	_rect(-16,-13,32,14,WOOD)
	_rect(-15,-11,30,4,COPPER)
	_rect(-15,-6,30,3,OCHRE)
	if lid>0:
		_rect(-15,-14,30,4,DARK)
		_rect(-13,-14,26,2,INK)
	for s in [-1,1]:
		_rect(s*13-2,-12,4,13,OCHRE)
		_rect(s*13-1,-11,2,10,GOLD)
	_chip(Vector2(0,-10),INK,GOLD,PALE)
	for i in 2:
		for j in 18:
			if p>0 and absf(j-8.5)<p*16: continue
			var point := Vector2(j*2-17,-13+(j-9)*(0.7 if i==0 else -0.7)+sin(j*0.63+i)*3)
			_rect(point.x-2,point.y-2,5,5,DARK)
			_rect(point.x-1,point.y-2,3,2,Color("b98a41"))
			if j%5==1: _leaf(point,-1 if i else 1,true)
	if moving:
		for i in 12:
			var v := p*1.58-i%4*0.1
			if v<0 or v>=1: continue
			var x := (i%6-2.5)*5.7+2*sin(i+v*8)
			var h := 4+sin(v*PI)*(12+i*7%15)
			var y0 := -8-i%3*4-15*v
			_rect(x-3,y0-h,7,h,Color("e64224",1-v*v))
			_rect(x-1,y0-h-3,4,h,Color("ff9a32",1-v*v))
			_rect(x-1,y0-h*0.6,3,h*0.5,PALE)
			_rect(x+3,y0-h-9,2,3,GOLD)


func _wheel() -> void:
	# 水从引水槽落下，轮缘先加速再平稳转动，网兜升至架上。
	var flow := smoothstep(0.04,0.36,p)
	var hub := Vector2(-3,-15)
	_rect(-24,-3,48,6,BLUE)
	_rect(-21,-3,43,4,SEA)
	for i in 3: _rect(-17+i*13+3*sin(time*2+i),-3,9,1,CYAN)
	for s in [-1,1]:
		_rect(s*12-6,-21,6,24,INK)
		_rect(s*12-5,-20,3,21,WOOD)
		_rect(s*12-4,-20,1,19,COPPER)
	_rect(-25,-36,16,7,INK)
	_rect(-24,-35,14,3,STEEL)
	_rect(-24,-35,12,1,SILVER)
	if flow>0:
		_rect(-18,-30,6,29*flow,SEA)
		for i in 5:
			var s := fposmod(time*1.9+i*.2,1.0)
			_rect(-17+i%3,-30+s*23*flow,2,6*flow,CYAN if i%2 else WHITE)
	# 稳定转速取世界时钟，初段用入场时的时钟保持相位连续。
	var angle := 0.0
	if p>0:
		var run := time*1.55
		var offset := fposmod(run-p*2.4,TAU/8.0)
		angle = run-(1-flow)*(offset+2.4*p)
	_disc(hub,16,INK)
	_disc(hub,14,WOOD)
	_disc(hub,12,COPPER)
	_disc(hub,10,IRON)
	for i in 8:
		var radial := Vector2.from_angle(i*PI/4+angle)
		var tip := hub+radial*15
		_line(hub,tip,DARK,4)
		_line(hub,tip,GOLD,2)
		_line(tip-radial.orthogonal()*4,tip+radial.orthogonal()*4,INK,5)
		_line(tip-radial.orthogonal()*3,tip+radial.orthogonal()*3,COPPER,3)
	_chip(hub,DARK,GOLD,PALE)
	var y := -3-17*smoothstep(.23,.78,p)
	_line(Vector2(12,-26),Vector2(21,-26),INK,3)
	_line(Vector2(19,-26),Vector2(19,y),GOLD)
	_rect(14,y-4,10,8,WOOD)
	_rect(15,y-3,8,4,Color("db9750"))
	_rect(14,y-5,10,2,GOLD)
	if flow>0:
		for i in 5:
			var k := fposmod(time*1.35+i*.2,1.0)
			_rect(-19+10*k,-4-6*sin(k*PI),2,2,WHITE)


func _vine() -> void:
	_rect(-16,-5,32,8,WOOD)
	_rect(-14,-6,27,5,Color("c77746"))
	_rect(-9,-7,18,3,DARK)
	_leaf(Vector2(-2,-4),-1)
	_leaf(Vector2(2,-4),1)
	var rise := smoothstep(.03,.72,p)
	for side in [-1,1]:
		var last := Vector2(side*3,-5)
		for i in 16:
			var f := (i+1)/16.0
			if f>rise: break
			var at := Vector2(side*(7+5*sin(f*TAU-1.2)+4*f)+sin(time*2+f)*1.5,-5-33*f)
			_line(last,at,PINE,5)
			_line(last-Vector2(1,0),at-Vector2(1,0),LIME,2)
			if i%4==2: _leaf(at,side if i%8==2 else -side)
			last = at
		if p>.55:
			var r := smoothstep(.55,.87,p)*4
			for i in 5: _disc(last+Vector2.from_angle(i*TAU/5)*r,r*.84,PEACH if side==-1 else PALE)
			_disc(last,r*.8,GOLD)
	if rise>0:
		var y := -4-16*rise
		_rect(-9,y,18,9,WOOD)
		_rect(-8,y+1,16,5,OCHRE)
		for i in 3:
			_disc(Vector2(i*5-5,y-1),4,DARK)
			_disc(Vector2(i*5-5,y-2),3,PEACH if i!=1 else GOLD)
			_rect(i*5-6,y-4,2,2,PALE)
		_rect(-10,y,20,2,GOLD)
	if moving:
		for i in 5:
			var k := fposmod(p+i*.2,1.0)
			_leaf(Vector2(22*sin(k*TAU+i),-4-k*39),-1 if i%2 else 1)


func _signal() -> void:
	# 两个绝缘子拉起电弧。铜触点接通后，绿灯和三格电量常亮。
	var on := p>.46
	_foot()
	_rect(-11,-27,22,24,INK)
	_rect(-9,-25,18,20,STEEL)
	_rect(-7,-23,14,16,IRON)
	for side in [-1,1]:
		_rect(14*side-2,-24,5,18,INK)
		_rect(14*side-1,-23,2,15,COPPER)
		for i in 3:
			_rect(14*side-4,-25+4*i,9,3,BLUE)
			_rect(14*side-3,-25+4*i,7,1,CYAN if on else SILVER)
		_chip(Vector2(14*side,-28),INK,GOLD,WHITE)
	for i in 3:
		_rect(-5,-12-i*4,10,3,LIME if p>.21+i*.12 else INK)
	_rect(-8,-36,16,10,INK)
	_rect(-6,-38,12,3,INK)
	if on: _disc(Vector2(0,-31),12+sin(time*3),Color("82ff8840"))
	_rect(-6,-35,12,7,Color("14725a") if on else Color("8b3a38"))
	_rect(-4,-36,8,6,LIME if on else PEACH)
	_rect(-3,-35,3,3,WHITE)
	_rect(-10,-28,20,3,OCHRE)
	_rect(-9,-28,17,1,GOLD)
	if moving and p<.79:
		var spark := floori(p*25)
		for s in [-1,1]:
			var from := Vector2((spark*11)%13-6,-56-spark%5)
			var kink := Vector2(s*(5+(spark*7+s)%9),-50+spark%4)
			for to in [kink,Vector2(s*(spark%4),-44),Vector2((16-spark%5)*s,-38+s),Vector2(s*14,-28)]:
				_line(from,to,Color("fff16c91") if s==1 else Color("71f7ffc0"),6)
				_line(from,to,WHITE,2)
				from = to
		_star(Vector2(0,-31),8,PALE)


func _freeze() -> void:
	# 冰晶由中心向外生长，水波分段凝结，小包裹随冰面升起。
	var fill := smoothstep(.05,.68,p)
	_rect(-20,-10,40,15,BLUE)
	_rect(-24,-7,48,9,BLUE)
	_rect(-17,-12,34,5,BLUE)
	_rect(-19,-9,38,12,SEA)
	_rect(-22,-6,44,6,SEA)
	for i in 4:
		_rect(-17+i*9+(1-fill)*3*sin(time*3+i),-7+(i%2)*6,6,2,CYAN)
	if fill>0:
		_rect(-21*fill,-6,42*fill,7,SILVER)
		_rect(-18*fill,-10,36*fill,12,Color("a2eaff"))
		for i in 6:
			var ray := Vector2.from_angle(i*TAU/6+.2)*Vector2(19,9)*fill
			_line(Vector2(0,-4),Vector2(0,-4)+ray,WHITE)
			var at := Vector2(0,-4)+ray*.7
			for s in [-1,1]: _line(at,at+ray.rotated(s*.7)*.25,WHITE)
		for i in 3:
			var h := (10+i*9%14)*smoothstep(.22+i*.09,.68+i*.08,p)
			var x := -14+i*15
			_rect(x-3,-9-h,7,h,SEA)
			_rect(x-2,-10-h,5,h,CYAN)
			_rect(x-2,-9-h,2,h*.82,WHITE)
			_rect(x,-13-h,2,4,WHITE)
	var y := -3-8*fill
	_rect(-7,y-6,14,9,DARK)
	_rect(-6,y-5,12,6,PEACH)
	_rect(-6,y-5,11,2,GOLD)
	_rect(-1,y-6,3,9,PALE)
	if moving:
		for i in 8:
			var t := fposmod(p*.9+i*.125,1.0)
			_star(Vector2((i*17)%49-24,-56+49*t),2+roundi(2*sin(t*PI)),WHITE)
	elif fill>0: _star(Vector2(13,-10),3+roundi(sin(time*3)),CYAN)


func _clear_fog() -> void:
	# 雾团向右散开。风向标从侧面旋正，红布尾随风摆动。
	var turn := smoothstep(.18,.74,p)
	_foot()
	_rect(-3,-33,7,28,DARK)
	_rect(-1,-33,3,28,COPPER)
	_rect(-1,-30,1,22,GOLD)
	var length := 6+11*turn+2*sin(time*2)
	var tip := Vector2(length,-28)
	_line(Vector2(-length,-28),tip,INK,5)
	_line(Vector2(-length,-28),tip,GOLD,2)
	for s in [-1,1]:
		_line(tip-Vector2(7,s*6),tip,DARK,5)
		_line(tip-Vector2(7,s*6),tip,GOLD)
	for i in 7:
		var x := -length+6-i*2
		var y := -28+sin(5*time-.75*i)*(1+turn*i*.55)
		_rect(x,y-5,3,10,DARK)
		_rect(x,y-4,2,7,PEACH)
		_rect(x,y-3,2,2,PALE)
	_chip(Vector2(0,-28),INK,CYAN,WHITE)
	_star(Vector2(0,-38),4,GOLD)
	if turn<1:
		for i in 9:
			var pos := Vector2((i*23)%37-18+sin(2*time+i)*4+turn*(32+i*4),-7-i%3*10)
			_disc(pos,9+i%4,Color("acccde",.86*(1-turn)))
			_disc(pos-Vector2(1,3),7+i%4,Color("f8f5e5",.78*(1-turn)))
	if p>0:
		for i in 3:
			var k := fposmod(time*(1.3 if moving else .55)+i*.33,1.0)
			var x := -31+k*59
			_rect(x-9,-33+i*10,14,2,Color("c2ffdc",sin(k*PI)*.9))
			_rect(x+5,-35+i*10,4,2,Color("feffee",sin(k*PI)))


func _rock(x: float,y: float,r: int) -> void:
	_rect(x-r,y-r*.6,2*r,r*1.4,INK)
	_rect(x-r*.6,y-r,r*1.3,r*2,INK)
	_rect(x-r+2,y-r*.6+1,r*2-4,r,IRON)
	_rect(x-r*.6,y-r+2,r*1.2,r,STEEL)
	_rect(x-r*.5,y-r+2,r,2,SILVER)
	_rect(x-r+2,y-r*.4,3,r*.56,STEEL)


func _split() -> void:
	# 岩缝先闪光，再沿裂隙分开，碎块按抛物线落在两侧。
	var split := smoothstep(.18,.72,p)
	var shake := roundf(2*sin(67*p)*(1-split)) if moving else 0.0
	for i in 3:
		var h := [15,26,19][i] as int
		var x := i*9-10
		var y := -h*split
		_rect(x-4,y,9,1-y,BLUE)
		_rect(x-3,y,6,1-y,Color("2fc4b3"))
		_rect(x-2,y+1,2,-y*.7,CYAN)
		if split>.35: _chip(Vector2(x,y),BLUE,CYAN,WHITE)
	for s in [-1,1]:
		_rock(shake+s*(6+11*split),-14+12*split,12-roundi(split*6))
		_rock(s*(16+6*split),-4+split*6,7)
	if split<.88:
		var crack := GOLD if moving else DARK
		_line(Vector2(shake,-24),Vector2(shake-3,-15),crack)
		_line(Vector2(shake-3,-15),Vector2(shake+3,-12),crack)
		_line(Vector2(shake+3,-12),Vector2(shake-1,-5),crack)
	if moving:
		for i in 9:
			var k := clampf((p-.19-i%3*.05)*1.9,0,1)
			if k<=0 or k>=1: continue
			var pt := Vector2((-1 if i%2 else 1)*(6+(i*11%25)*k),-16-(20+i%5*4)*4*k*(1-k)+17*k)
			_rect(pt.x,pt.y,4,4,IRON)
			_rect(pt.x,pt.y,3,2,SILVER)
	elif split>0: _star(Vector2(-1,-26),4+roundi(2*sin(time*3)),GOLD)


func _light() -> void:
	# 引航灯逐级聚光，旋转的投影从灯芯扫向远处。
	var bright := smoothstep(.1,.68,p)
	var source := Vector2(0,-24)
	if bright>0:
		_disc(source,28+2*sin(time*3),Color("ffea65",bright*.22))
		_disc(source,19,Color("fff3ad",bright*.45))
		for s in [-1,1]:
			var length: float = (42+21*sin(time*1.85)*s)*bright
			for i in 5:
				_line(source,source+Vector2(length*s,i*3-6),Color("fff3ae",bright*.21),3)
	_foot()
	_rect(-6,-16,12,10,DARK)
	_rect(-4,-14,8,6,COPPER)
	_rect(-11,-33,22,20,INK)
	_rect(-9,-31,18,15,BLUE.lerp(GOLD,bright))
	_rect(-7,-28,14,10,STEEL.lerp(PALE,bright))
	for s in [-1,1]:
		_rect(s*6-1,-31,2,16,WOOD)
		_rect(s*6-1,-30,1,13,GOLD)
	for i in 4:
		var half := 14-i*3
		_rect(-half,-34-i*2,2*half,3,INK)
		_rect(-half+1,-34-i*2,2*half-2,2,COPPER if i%2 else OCHRE)
	_rect(-12,-33,24,2,GOLD)
	_rect(-2,-44,4,4,INK)
	var drawer := roundi(smoothstep(.48,.85,p)*7)
	if drawer>0:
		_rect(-9,-8,18,5+drawer,INK)
		_rect(-7,-7+drawer,14,3,COPPER)
		_rect(-3,-7+drawer,6,2,GOLD)
		if moving: _star(Vector2(0,-7),5,WHITE)
	if bright>0:
		_star(source,5+roundi(2*sin(time*3)),WHITE)
		for i in 5:
			var k := fposmod(time*.45+i*.2,1.0)
			_star(source+Vector2.from_angle(i*TAU/5+time*.25)*(19+12*k),roundi(4*sin(k*PI)),PALE)


func _unlock() -> void:
	# 月影围绕机关转动。对齐的月牙抬升，两侧锁舌退入石座。
	var open := smoothstep(.4,.78,p)
	_foot()
	_rect(-17,-22,34,18,INK)
	_rect(-15,-20,30,14,IRON)
	_rect(-9,-20,18,13,INK)
	for s in [-1,1]:
		var x: float = s*(6+10*open)
		_rect(x-6,-19,12,10,VIOLET)
		_rect(x-5,-18,10,2,LILAC)
		_rect(x-4,-14,8,3,Color("442563"))
		_chip(Vector2(x,-14),INK,GOLD,PALE)
	var center := Vector2(0,-23-8*open)
	_disc(center,14,INK)
	_disc(center,12,VIOLET)
	_disc(center,10,Color("342852"))
	var angle := smoothstep(.04,.57,p)*PI*1.5
	_disc(center,7,LILAC)
	_disc(center+Vector2.from_angle(angle+.6)*3,6,Color("342852"))
	for i in 4:
		var pos := center+Vector2.from_angle(i*PI*.5+angle)*11
		_rect(pos.x-1,pos.y-1,3,3,GOLD if open>0 else SILVER)
	if open>.4:
		_rect(-6,-13,12,3,VIOLET)
		_star(Vector2(0,-12),4,LILAC)
	if moving:
		for i in 8:
			var pos := center+Vector2.from_angle(i*TAU/8+angle)*(13+12*sin(PI*p))
			_disc(pos,3,Color("382351c8"))
			_rect(pos.x-1,pos.y-1,2,2,LILAC)


func _unearth() -> void:
	# 寻物留下浅坑和脚印。亮点沿足迹逐次出现，失物弹起再被收走。
	var dig := smoothstep(.18,.56,p)
	_rect(-15,-7,30,11,WOOD)
	_rect(-19,-5,38,7,OCHRE)
	_rect(-13,-8,26,9,Color("e8a961"))
	_rect(-9,-6,18,4,Color("ffda83"))
	_rect(-13*dig,-7,26*dig,9,WOOD)
	_rect(-10*dig,-6,20*dig,6,DARK)
	for i in 4:
		var x := i*8-12
		var y := -5+(i%2)*5
		var lift := sin(PI*dig)*9
		_rect(x+signf(x)*dig*8,y-lift,5,4,WOOD)
		_rect(x+signf(x)*dig*8,y-lift,4,2,GOLD)
	for i in 3:
		var pos := Vector2(-17+i*12,-14-i*5+(i%2)*5)
		var tint := GOLD if moving and p*6>i else DARK
		_rect(pos.x-2,pos.y-2,5,4,tint)
		for j in 3: _rect(pos.x-4+j*3,pos.y-6+j%2,2,2,tint)
	if p<=0:
		_star(Vector2(0,-9),4+roundi(sin(3*time)*2),PALE)
	elif moving:
		var k := clampf((p-.32)/.56,0,1)
		if k<=0 or k>=1: return
		var pos := Vector2(0,-5-11*k-26*sin(k*PI))
		_disc(pos,10,DARK)
		_disc(pos,8,GOLD)
		_disc(pos,6,OCHRE)
		_star(pos,5,PALE)
		_star(pos+Vector2(7,-6),4,WHITE)
