extends RefCounted
## 海滨站台。只使用调用方传入的时间与行动进度，暂停或重开不留粒子。

const FIELD := Rect2(0, 142, 1280, 352)
const HIT := 0.42
const TrialFx = preload("res://battle/trial_fx.gd")
const HEAVY := ["破阵冲","烈焰冲撞", "涌浪回旋", "翠枝突刺", "赤焰奔袭","穿云长鸣","断崖横冲","熔光螺旋","青芒角击","双潮回旋","雷弧连闪",
	"灯塔怒潮","裂礁连钳","翻甲冲撞"]
const RUSH := ["炭鳞暴冲","陶角裂盾","白礁重压","青芒角击","撞击", "烈焰冲撞", "熔火角", "赤焰奔袭","碎石钳","断崖横冲","破阵冲"]
# 从外轮廓到亮芯。小图案内每个数字指向同一列色阶，点号留空。
const PALETTES := {
	"冰": [Color("424183"),Color("7194ec"),Color("99eaff"),Color("d2fdff"),Color("ffffff")],
	"光": [Color("984731"),Color("f29e2e"),Color("ffda56"),Color("fffdb7"),Color("ffffff")],
	"暗": [Color("261750"),Color("502380"),Color("9e45de"),Color("ff94e8"),Color("ffeaff")],
	"风": [Color("075e70"),Color("13bbaa"),Color("7ce8b5"),Color("bcffee"),Color("ffffff")],
	"土": [Color("602c30"),Color("ba5636"),Color("f39250"),Color("ffd397"),Color("fff4da")],
	"雷": [Color("372075"),Color("7656bd"),Color("fcd441"),Color("fffa95"),Color("ffffff")],
	"火": [Color("92273b"), Color("f44423"), Color("ff8c1d"), Color("ffdf48"), Color("fffde1")],
	"水": [Color("16458a"), Color("197fd7"), Color("1ccdfc"), Color("96ffff"), Color("f7ffff")],
	"木": [Color("185548"), Color("119362"), Color("71cf3e"), Color("def554"), Color("ffffd8")],
	"无": [Color("49395f"), Color("c36a32"), Color("ffbb49"), Color("ffeb95"), Color("fffff0")],
}
const MOTIFS := {
	"冰": [
		"...00............",
		"....023000.......",
		"....01244300.....",
		".0000112234300...",
		"0344444333344300.",
		"..012233444443310",
		"....011233332100.",
		"...0123221100....",
		"..01211000.......",
		".01000...........",
	],
	"光": [
		"........0........",
		".......030.......",
		".......0420......",
		"....002343300....",
		".00233444443200..",
		"03444444444444330",
		".00233444443200..",
		"....002343300....",
		".......0420......",
		".......030.......",
		"........0........",
	],
	"暗": [
		"....00000000.....",
		".....123333200...",
		"........0012320..",
		"..........012320.",
		"...00200...01240.",
		"..0233320..012340",
		"...00200...01240.",
		"..........012320.",
		"........0012320..",
		".....123333200...",
		"....00000000.....",
	],
	"土": [
		".......000000....",
		".....033333210...",
		"....03443211220..",
		"...033321112220..",
		"...033210112210..",
		"....01221022110..",
		".....010111110...",
		"......0000000....",
	],
	"无": [
		".......00........",
		".......04300.....",
		"........043300...",
		"....00000243300..",
		"0233333344444330.",
		"01222222344444330",
		"....00000243300..",
		"........043300...",
		".......04300.....",
		".......00........",
	],
	"火": [
		".....0...........",
		"......000..000...",
		"..00..011001210..",
		"...1001122113210.",
		"....0122222333210",
		"00111123323344310",
		"..012223344444310",
		"....0012333443210",
		"...0111223332210.",
		"..00...01111110..",
		".........00000...",
	],
	"水": [
		"........00000....",
		"......003444300..",
		".....03442223440.",
		"...0034233322240.",
		"..034331111332240",
		"03443110001122230",
		"..01110.043112230",
		"....00..033122310",
		"......0112233310.",
		"....01223331100..",
		"..00333110000....",
	],
	"木": [
		"..............000",
		"..........0000330",
		"........003333420",
		".....000333344210",
		"....033322442210.",
		"...0332244211210.",
		"...032442111110..",
		"..034411121110...",
		".044011111000....",
		"040..00000.......",
		"0................",
	],
}


# 坐标取自 beacon.png 的 1254 × 1254 原稿。瞄准、灯光、碎片和攻击共用一套锚点。
const PARTS := [Vector2(581, 849), Vector2(301, 753), Vector2(942, 207)]


static func part_point(box: Rect2, index: int) -> Vector2:
	var anchor: Vector2 = PARTS[index if index >= 0 and index < PARTS.size() else 0]
	return (box.position + anchor * box.size / 1254.0).round()


static func breakwater(canvas: CanvasItem, time: float, storm: bool) -> void:
	var t := floorf(time * 18.0) / 18.0
	if storm:
		canvas.draw_rect(Rect2(0,-36,1280,720), Color("0b285969"))
		# 涨潮后的斜雨。仅绘制在精灵后方，不随帧数积累。
		for i in 52:
			var drift := t * (1.0 + (i % 4) * 0.1)
			var p := Vector2(fposmod(i*471-drift*95,1280),140+fposmod(i*73+drift*284,334))
			_stroke(canvas,p,p+Vector2(-5,15),2,Color("a1eaff87"))
	for i in 33:
		var age := fposmod(t * (0.56 + (i%3)*0.11) + i*0.41,1)
		var x := 72 + (i * 139) % 1136 - age * 32
		var pos := Vector2(x, 235 + (i*19)%89)
		var color := Color("9ef7ff") if storm or absf(x-291)>58 else Color("fff4ae")
		var shine := sin(age*PI)
		_box(canvas,pos,Vector2(18*shine,2),_fade(color,shine*0.82))
		if i%5 == 1: _spark(canvas,pos,shine*5,_fade(color,shine))


## 背光、引潮光束和水线在角色后方。塔破坏后立刻停止照明。
static func tide(canvas: CanvasItem, box: Rect2, state: Dictionary, time: float, alpha: float) -> void:
	var storm: bool = state.stage == 2
	var t := floorf(time * 24.0) / 24.0
	if storm:
		var base := box.get_center() + Vector2(12,130)
		for i in 3:
			var u := fposmod(t*0.57 + i/3.0, 1)
			var radii := Vector2(115 + 91*u, 12 + 22*u)
			var wave := PackedVector2Array()
			for j in 48:
				var ray := Vector2.from_angle(TAU*j/47.0)
				wave.append((base + ray*radii).round())
			var fade := sin(PI*u)*alpha
			canvas.draw_polyline(wave,_fade(Color("126fa6"),fade),7)
			canvas.draw_polyline(wave,_fade(Color("95fbff"),fade),3)
	if state.parts[2].hp <= 0: return
	var lamp := part_point(box, 2)
	var power := 1.0 if state.charging else 0.26
	var direction := Vector2(cos(t*1.6), 0.14+0.06*sin(t*2.0))
	for i in 3:
		var tip := lamp + direction*(400 + i*25)
		var edge := direction.orthogonal() * (63 - i*18)
		canvas.draw_colored_polygon(PackedVector2Array([lamp,tip-edge,tip+edge]),
			Color(1.0,0.91,0.53,alpha*power*0.17))


## 镜片破碎时遮住原画中发亮的玻璃，保留栏杆、屋脊和底座。
static func _darken_lamp(canvas: CanvasItem, at: Vector2, alpha: float) -> void:
	for i in 3:
		var center := at + Vector2(15*i - 15,0)
		_box(canvas,center,Vector2(16,21),_fade(Color("243048"),alpha))
		_box(canvas,center+Vector2(-3,-4),Vector2(4,9),_fade(Color("4b6481"),alpha))
		_box(canvas,center+Vector2(7,0),Vector2(2,21),_fade(Color("121934"),alpha))
		_box(canvas,center+Vector2(0,18),Vector2(13,8),_fade(Color("1d2c44"),alpha))
	for p: Vector2 in [Vector2(-22,49), Vector2(11,67)]:
		_box(canvas,at+p,Vector2(8,13),_fade(Color("372c44"),alpha))
	_crack(canvas,at-Vector2(9,11),[Vector2(6,7),Vector2(-1,8),Vector2(8,10)],alpha)


static func _crack(canvas: CanvasItem, at: Vector2, segments: Array, alpha: float) -> void:
	for segment: Vector2 in segments:
		var to := at + segment
		_stroke(canvas,at+Vector2(2,1),to+Vector2(2,1),3,_fade(Color("aff4ff"),alpha*0.84),2)
		_stroke(canvas,at,to,4,_fade(Color("121b39"),alpha),4)
		at = to


static func beacon(canvas: CanvasItem, box: Rect2, state: Dictionary, time: float,
		target: int, fracture: float, alpha: float) -> void:
	var t := floorf(time*24.0)/24.0
	var lamp := part_point(box,2)
	var claw := part_point(box,1)
	if state.parts[1].hp <= 0:
		_crack(canvas,claw+Vector2(-18,-35),[Vector2(6,14),Vector2(-5,8),Vector2(15,8),Vector2(-4,17)],alpha)
		_crack(canvas,claw+Vector2(-4,-5),[Vector2(9,-9),Vector2(11,0),Vector2(6,-7)],alpha)
		_crack(canvas,claw+Vector2(-21,37),[Vector2(-5,7),Vector2(3,9),Vector2(-6,9)],alpha)
	if state.parts[2].hp <= 0:
		_darken_lamp(canvas,lamp,alpha)
	else:
		var pulse := 0.5 + 0.5*sin(t*(7 if state.charging else 3))
		var glow := (21.0 + pulse*9) if state.charging else (7.0 + pulse*4)
		_gleam(canvas,lamp,glow,_fade(Color("fffdc4"),alpha))
		if state.charging:
			for i in 10:
				var u := fposmod(i*0.1+t*0.72,1.0)
				var ray := Vector2.from_angle(i*2.4 + t*1.7)
				var peak := lamp + ray*Vector2(90,55)*(1-u)
				var opacity := alpha*sin(u*PI)
				_stroke(canvas,peak,peak+ray*12,5,_fade(Color("25d2fa"),opacity))
				_spark(canvas,peak,6,_fade(Color("fff5ad"),opacity))
			for i in 3:
				var start := i*TAU/3.0-t*2.4
				canvas.draw_arc(lamp,35+4*pulse,start,start+1.4,12,Color(0.6,1,1,alpha),3)
	if state.stage == 2:
		# 涨潮时水滴沿螺壳外侧逆流而上，避开头部与目标区域。
		for i in 15:
			var u := fposmod(i*0.39 + t*0.7, 1.0)
			var x := box.end.x-7 if i%2 else box.position.x+3
			var p := Vector2(x+12*sin(i+u*6),box.end.y-16-u*(100+i*4))
			_fragment(canvas,p,u,i,"水",alpha*sin(PI*u)*0.94)
	if target < 0: return
	var point := part_point(box,target)
	if fracture >= 0:
		var palette: Array = PALETTES["水" if target == 1 else "光"]
		for i in 15:
			var u := minf(1.0,fracture*(1 + (i%3)*0.16))
			var ray := Vector2.from_angle(i*2.4)
			var chip := point + ray*Vector2(82,48)*u + Vector2.DOWN*(150*u*u-48*u)
			_spike(canvas,chip,chip-ray*14,9,_fade(palette[2+i%3],(1-u)*alpha))
	elif state.parts[target].hp > 0:
		# 四道短角标只围住当前部位，留出中央形状。
		var radius := (24 if target == 2 else 32) + roundi(2.0*sin(t*5.0))
		for axis: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var corner := point + axis*radius
			for arm: Vector2 in [Vector2(axis.x,0),Vector2(0,axis.y)]:
				var end := corner - arm*10
				_stroke(canvas,corner+arm,end-arm,6,Color("1a233b"),6)
				_stroke(canvas,corner,end,3,Color("fff194"),3)


static func ambient(canvas: CanvasItem, time: float) -> void:
	var t := floorf(time * 16.0) / 16.0
	# 闪光沿海面反光带错时亮起，避开船帆、缆绳和近景。
	for i in 16:
		var phase := fposmod(t * (0.46 + 0.04 * (i % 3)) + i * 0.618, 1.0)
		if phase > 0.48:
			continue
		var shine := sin(phase * PI / 0.48)
		var x := 470 + (i * 101) % 360
		if i == 13:
			x = 1173
		var point := Vector2(x + phase * 18, 297 + (i * 13 + 5) % 31)
		var pearl := Color(1.0, 1.0, 0.87, 0.88 * shine)
		_box(canvas, point, Vector2(4 + shine * 13, 2), pearl)
		_box(canvas, point + Vector2(-6, 4), Vector2(5, 2), pearl * Color(1, 1, 1, 0.6))
		if i % 3 == 0 and shine > 0.56:
			_spark(canvas, point, shine * 5, pearl)
	# 花架吹落的金叶，明暗两面交替翻动。
	for i in 5:
		var age := fposmod(t * (0.107 + i * 0.006) + i * 0.4, 1.0)
		if age > 0.72:
			continue
		var turn := age * TAU * 3 + i
		var x := 36 + i * 112 + age * 172 + sin(turn) * 17
		var y := 150 + age * 399 + cos(turn) * 5
		var fade := smoothstep(0.0, 0.09, age) * (1.0 - smoothstep(0.57, 0.72, age))
		_leaf(canvas, Vector2(x, y), turn, 2.0, PALETTES["无"], fade * 0.86)


static func is_heavy(event: Dictionary) -> bool:
	return event.get("signature",false) or event.get("trial_number", 0) in TrialFx.HEAVY or event.get("name", "") in HEAVY


static func is_rush(event: Dictionary) -> bool:
	return event.get("trial_number", 0) in TrialFx.RUSH or event.get("name", "") in RUSH


## 在角色背后压暗场地，前冲时让远景的速度线向后掠过。
static func backdrop(canvas: CanvasItem, event: Dictionary, t: float) -> void:
	var heavy := is_heavy(event)
	var windup := smoothstep(0,0.16,t) - smoothstep(0.48,0.78,t)
	var depth := 0.39 if heavy else 0.16
	canvas.draw_rect(Rect2(0,-36,1280,720),Color(0.03,0.09,0.22,depth*windup))
	var speed := smoothstep(0.11,0.24,t) - smoothstep(HIT,0.53,t)
	if speed <= 0: return
	var side := 1.0 if event.side == 0 else -1.0
	var palette: Array = PALETTES[event.element]
	for i in (26 if heavy else 13):
		var y := 148.0 + (i*61)%342
		var x := fposmod(i*273.0 - side*t*(910.0 + (i%4)*419.0), 1520.0) - 120.0
		var head := Vector2(x,y)
		var tail := head + Vector2(side * (52+i%5*36), (320-y)*0.07)
		var color := _fade(palette[4 if i%3 else 2],(0.18+0.09*(i%4))*speed)
		_spike(canvas,head,tail,3.0+i%4,color)


## 冲撞时在身后绘制沿地面掠过的光带和碎焰，前景保留完整动作轮廓。
static func wake(canvas: CanvasItem, event: Dictionary, t: float, center: Vector2) -> void:
	var alpha := smoothstep(0.14,0.28,t)-smoothstep(HIT,0.62,t)
	if alpha <= 0: return
	var palette: Array = PALETTES[event.element]
	var side := 1.0 if event.side == 0 else -1.0
	var heavy := is_heavy(event)
	for i in (15 if heavy else 9):
		var u := fposmod(i*0.37+t*3.4,1)
		var at := center+Vector2(-side*45,-69.0+(i*31)%158)
		var tip := at+Vector2(-side*(132+u*187)*alpha,-42*u*u)
		var width := 12.0 + (i%5)*4.0
		_spike(canvas,at,tip,width,_fade(palette[1],alpha*0.94))
		_spike(canvas,at,at.lerp(tip,0.87),width*0.54,_fade(palette[3],alpha))
		_fragment(canvas,tip,u,i,event.element,(1-u)*alpha)


static func action(canvas: CanvasItem, event: Dictionary, progress: float, source: Vector2, target: Vector2, boss := false) -> void:
	if progress <= 0.0 or progress >= 1.0 or event.is_empty():
		return
	var element: String = event.get("element", "无")
	if not PALETTES.has(element):
		element = "无"
	match event.get("kind", ""):
		"guard":
			_guard(canvas, progress, source, 1.0 if source.x < 640.0 else -1.0)
		"switch":
			_switch(canvas, progress, source, PALETTES[element])
		"attack":
			var heavy := is_heavy(event)
			var rush := not boss and is_rush(event)
			var number: int = event.get("trial_number", 0)
			var aim := (target - source).normalized()
			var origin := source + aim * 128.0 + Vector2(0, 9)
			var contact := target - aim * (92.0 if rush else 50.0) + Vector2(0, 25)
			if boss:
				# 首领战始终走到真实落点，不能沿用普通精灵中心的留白补偿。
				if event.side == 0: contact = target
				else: origin = source
			if progress < HIT:
				if rush:
					_rush(canvas,progress,origin,signf(aim.x),element,heavy)
				elif number == 0 or not TrialFx.launch(canvas, number, progress/HIT, origin, contact, PALETTES[element],event.get("trial_hits",1)):
					_launch(canvas, progress, origin, contact, element, heavy)
			else:
				# 击倒时提早让出画面给退场与替补。
				var finish := 0.71 if event.get("ko", false) else 0.91
				var age := (progress - HIT) / (finish - HIT)
				if age < 1.0:
					_impact(canvas, age, contact, signf(aim.x), element, heavy)
					if number > 0:
						TrialFx.finish(canvas, number, age, source, target, PALETTES[element])


static func _rush(canvas: CanvasItem, t: float, origin: Vector2, side: float, element: String, heavy: bool) -> void:
	var palette: Array = PALETTES[element]
	var charge := smoothstep(0.0,0.14,t)
	var fly := smoothstep(0.13,0.27,t)
	var power := 1.0 if heavy else 0.72
	# 先把火星吸向前爪，再在前方形成一弯火刃。
	if t < 0.2:
		for i in 9:
			var d := Vector2.from_angle(TAU*i/9.0 + t*4.0)
			var pos := origin + d * lerpf(98,12,charge)
			_spike(canvas,pos,pos+d*32,8,_fade(palette[3],charge*(1-fly)))
		_gleam(canvas,origin,36*charge,_fade(palette[4],charge*(1-fly)))
	if fly <= 0: return
	var r := power*fly
	var blade := PackedVector2Array()
	for i in range(-16,17):
		var v := float(i)/16.0
		var front := origin + Vector2(side*(26-103*v*v),v*104)*r
		blade.append(front)
		if i%4 == 0:
			var tip := front + Vector2(-side*(67+25*sin(t*40+i)),v*38)*r
			_spike(canvas,front,tip,22*r,palette[1])
			_spike(canvas,front,tip.lerp(front,0.1),12*r,palette[3])
	canvas.draw_polyline(blade,palette[1],maxf(1,29*r))
	canvas.draw_polyline(blade,palette[2],maxf(1,21*r))
	canvas.draw_polyline(blade,palette[3],maxf(1,14*r))
	canvas.draw_polyline(blade,palette[4],maxf(1,7*r))


static func _launch(canvas: CanvasItem, t: float, origin: Vector2, contact: Vector2, element: String, heavy: bool) -> void:
	var palette: Array = PALETTES[element]
	var side := signf(contact.x - origin.x)
	if t < 0.13:
		var draw_in := t / 0.13
		var glow := sin(draw_in * PI)
		for i in 6:
			var ray := Vector2.from_angle(TAU * i / 6.0 + draw_in)
			var point := origin + ray * lerpf(56.0, 8.0, draw_in)
			_stroke(canvas, point, point + ray * 15, 5.0, _fade(palette[2], glow))
		_spark(canvas, origin, 22 * glow, _fade(palette[4], glow))
	if t < 0.08:
		return
	var u := (t - 0.08) / (HIT - 0.08)
	var unit := maxi(1, roundi((6 if heavy else 4) * smoothstep(0.0, 0.16, u)))
	var lift := 9.0
	match element:
		"火": lift = 28.0
		"水": lift = 54.0
		"木": lift = 40.0
	var point := origin.lerp(contact, u) + Vector2.UP * (4.0 * u * (1.0 - u) * lift)
	var back := (origin - contact + Vector2.DOWN * (4.0 * (1.0 - 2.0 * u) * lift)).normalized()
	var normal := Vector2(back.y, -back.x) * side
	var length := minf(u * 540.0, 230.0 if heavy else 142.0)
	# 飞行轨迹沿抛物线切线拉长。短促的高光条和外焰方向一致。
	if length > 4.0:
		_stroke(canvas, point, point + back * length, 7.0 * unit, palette[1])
		_stroke(canvas, point, point + back * length * 0.85, 4.0 * unit, palette[3])
		for j: float in [-1.0, 1.0]:
			var edge := point + normal * j * (unit * 4 + sin(u * 17.0) * 3)
			_stroke(canvas, edge, edge + back * length * (0.76 + 0.18 * j), 5, palette[2])
			_stroke(canvas, edge, edge + back * length * 0.48, 2, palette[4])
	for i in (8 if heavy else 5):
		var age := fposmod(u * 1.65 + i * 0.381, 1.0)
		var offset := sin(i * 8.3 + 0.4) * (13 + age * 28)
		var mote := point + back * (length * age) + normal * offset
		_fragment(canvas, mote, age, i, element, 1.0 - age)
	if heavy:
		# 水浪围绕弹道翻卷，飞叶分两翼合击。
		for j: float in [-1.0,1.0]:
			var curve := PackedVector2Array()
			for i in 24:
				var v := i/23.0
				var spread := sin(v*TAU-u*6)*minf(v*6,1.0) if element == "水" else sin(v*PI)
				var tip := point + back*length*v + normal*j*spread*unit*8.0
				curve.append(tip)
				if i%3 == 0:
					_fragment(canvas,tip+normal*j*12,v,i,element,1-v)
			canvas.draw_polyline(curve,palette[1],unit*2.3)
			canvas.draw_polyline(curve,palette[2],unit*1.5)
			canvas.draw_polyline(curve,palette[3],unit*0.58)
	if element == "雷":
		var previous := point
		for i in range(1,9):
			var end := point+back*length*i/8.0+normal*sin(i*4+t*47)*22
			_stroke(canvas,previous,end,12,palette[0],9)
			_stroke(canvas,previous,end,7,palette[3],4)
			previous = end
		_gleam(canvas,point,38,palette[4])
	elif element == "风":
		for i in 3:
			var a := t*18+TAU*i/3.0
			canvas.draw_arc(point,unit*8,a,a+1.8,14,palette[3],8)
			canvas.draw_arc(point,unit*7,a,a+1.6,14,palette[1],4)
	else:
		_stamp(canvas,point,MOTIFS[element],palette,unit,side)


static func _impact(canvas: CanvasItem, t: float, contact: Vector2, side: float, element: String, heavy: bool) -> void:
	var palette: Array = PALETTES[element]
	var power := 1.36 if heavy else 1.0
	if t < 0.74:
		_shock(canvas,contact,t/0.74,side,power,palette)
	# 命中第一帧就有亮芯；碎片弹开后只留短暂的属性余波。
	if t < 0.51:
		var p := t / 0.51
		var flare := 1.0 - smoothstep(0.15, 0.95, p)
		var radius := power * (70.0 + 45.0 * (1.0 - (1.0 - p) ** 3))
		if element == "水" or element == "木":
			radius *= 0.59
		var inner := radius * smoothstep(0.03, 1.0, p) * 0.77
		var rays := 10 if element == "火" else 8
		for i in rays:
			var angle := TAU * i / rays + 0.34
			var ray := Vector2(cos(angle) * side, sin(angle))
			if element == "火":
				ray.y -= 0.22
				ray.x += sin(i * 3.7 + p) * 0.13
			elif element == "无":
				ray *= Vector2(1.15, 0.74)
			var tip := contact + ray * radius * (0.62 if i % 2 else 1.0)
			var base := contact + ray * inner * 0.7
			var width := (13 if i % 2 else 27) * power * flare
			_stroke(canvas, base, tip, width + 4, _fade(palette[0], flare))
			_stroke(canvas, base, tip.lerp(base, 0.06), width, _fade(palette[2], flare))
			_stroke(canvas, base, tip.lerp(base, 0.29), width * 0.63, _fade(palette[3], flare))
		_gleam(canvas,contact,47.0*power*flare,_fade(palette[4],flare))
	if element == "水" and t < 0.67:
		_splash(canvas, t / 0.67, contact, power, palette)
	if element == "木" and t < 0.55:
		var cut := Vector2(side * 91, -69) * power
		var alpha := 1.0 - smoothstep(0.21, 0.55, t)
		var head := contact + cut * minf(1.0, 0.47 + t * 2.8)
		var tail := contact - cut * (1.0 - t * 1.6)
		var shift := Vector2(side * 8, 17)
		_stroke(canvas, head, tail, 17, _fade(palette[0], alpha))
		_stroke(canvas, head, tail, 13, _fade(palette[2], alpha))
		_stroke(canvas, head, tail, 7, _fade(palette[4], alpha))
		_stroke(canvas, head + shift, contact.lerp(tail, 0.7) + shift, 6, _fade(palette[3], alpha))
		if heavy and t > 0.1:
			var second := Vector2(cut.x,-cut.y) * minf(0.91,(t-0.1)*7)
			_spike(canvas,contact+second,contact-second,23,_fade(palette[0],alpha))
			_spike(canvas,contact+second,contact-second,14,_fade(palette[3],alpha))
	for i in (22 if heavy else 12):
		var age := minf(1.0, t * (1.0 + 0.12 * (i % 4)))
		var ray := Vector2.from_angle(i * 2.4 + 0.42)
		var offset := Vector2(ray.x * side, ray.y * 0.78) * power * (24 + 127 * age)
		offset.y += (78 * age * age - 47 * age) if element != "火" else -42 * age
		if element == "水":
			offset.y = -absf(offset.y) * 1.26 + age * age * 90
		var point := contact + offset
		_fragment(canvas, point, age, i, element, 1.0 - smoothstep(0.42, 1.0, age))


static func _shock(canvas: CanvasItem, center: Vector2, t: float, side: float, power: float, palette: Array) -> void:
	# 命中点先亮起，弧线向外扩散，碎光沿打击方向飞散。
	var travel := 1.0 - (1.0-t)**3
	var radius := (44.0+91*travel)*power
	var fade := 1-smoothstep(0.22,1.0,t)
	for i in 3:
		var angle := TAU*i/3.0 - 0.5 + t*0.66
		var arc := PackedVector2Array()
		for j in 19:
			var ray := Vector2.from_angle(angle + j*0.089)
			var point := center + ray*Vector2(side,0.73)*radius
			arc.append(point.round())
		canvas.draw_polyline(arc,_fade(palette[1],0.74*fade),8*fade+1)
		canvas.draw_polyline(arc,_fade(palette[4],0.93*fade),4*fade+1)
	for i in 14:
		var ray := Vector2.from_angle(2.4*i+0.18)
		ray *= Vector2(side,0.68)
		ray.x += side*0.18
		var end := center+ray*(radius*(1.0+(i%4)*0.17)+12)
		var start := center.lerp(end,0.24+0.75*t)
		_spike(canvas,start,end,10*fade,_fade(palette[3],fade))
		_spike(canvas,start,end,4*fade,_fade(palette[4],fade))


static func _spike(canvas: CanvasItem, start: Vector2, end: Vector2, width: float, color: Color) -> void:
	if width < 0.5 or color.a < 0.01 or start.distance_squared_to(end) < 1.0: return
	var edge := (end-start).normalized().orthogonal()*width*0.5
	canvas.draw_colored_polygon(PackedVector2Array([start-edge,start+edge,end]),color)


static func _splash(canvas: CanvasItem, t: float, contact: Vector2, power: float, palette: Array) -> void:
	# 六股水花从同一落点向外抛出，水柱从根部断开，水珠继续下落。
	var alpha := 1.0 - smoothstep(0.45, 1.0, t)
	for i in 6:
		var speed := Vector2((i - 2.5) * 37.0, -148.0 + absf(i - 2.35) * 43.0)
		var start := maxf(0, t * 1.2 - 0.23)
		var end := 0.33 + t * 0.78
		var last := contact
		for j in 6:
			var age := lerpf(start, end, j * 0.2)
			var point := contact + (speed * age + Vector2.DOWN * 67.0 * age * age) * power
			if j > 0:
				var width := (18.0 - j * 2) * (1.0 - t)
				_stroke(canvas, last, point, width + 3, _fade(palette[1], alpha), width + 2)
				_stroke(canvas, last, point, width, _fade(palette[3], alpha), width)
			last = point
		_spark(canvas, last, 6.0, _fade(palette[4], alpha))


static func _fragment(canvas: CanvasItem, point: Vector2, age: float, index: int, element: String, alpha: float) -> void:
	if alpha <= 0.02:
		return
	var palette: Array = PALETTES[element]
	var size := 2.0 if index % 3 == 0 else 3.0
	match element:
		"冰":
			var axis := Vector2.from_angle(index * 1.7 + age * 3) * size
			_spike(canvas, point - axis * 3, point + axis * 4, size * 3, _fade(palette[1],alpha))
			_spike(canvas, point - axis * 2, point + axis * 4, size * 1.5, _fade(palette[4],alpha))
		"光":
			_gleam(canvas,point,4 + size * 3,_fade(palette[3],alpha))
		"暗":
			_box(canvas, point, Vector2.ONE * size * 4, _fade(palette[0],alpha))
			_box(canvas, point + Vector2.UP * size, Vector2.ONE * size * 2, _fade(palette[2],alpha))
			_box(canvas, point - Vector2.ONE * size, Vector2.ONE * size, _fade(palette[3],alpha))
		"木":
			_leaf(canvas, point, index + age * 7, size, palette, alpha)
		"水":
			_box(canvas, point, Vector2(3, 5) * size, _fade(palette[1], alpha))
			_box(canvas, point, Vector2(5, 3) * size, _fade(palette[1], alpha))
			_box(canvas, point, Vector2(3, 3) * size, _fade(palette[2], alpha))
			_box(canvas, point - Vector2.ONE * size * 0.65, Vector2(1.6, 1.6) * size, _fade(palette[4], alpha))
		"火":
			var tip := Vector2(sin(age * 8 + index) * 7, -size * 5)
			_stroke(canvas, point, point + tip, size * 3, _fade(palette[1], alpha))
			_box(canvas, point, Vector2.ONE * size * 2, _fade(palette[3], alpha))
		_:
			_spark(canvas, point, size * 3, _fade(palette[2], alpha))
			_box(canvas, point, Vector2.ONE * size, _fade(palette[4], alpha))


static func _guard(canvas: CanvasItem, t: float, source: Vector2, side: float) -> void:
	var opened := 1.0 - (1.0 - minf(1.0, t / 0.31)) ** 3
	var alpha := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.67, 1.0, t))
	var pulse := 1.0 - smoothstep(0.0, 0.22, absf(t - HIT))
	var center := source + Vector2(side * (146 + 16 * opened), -48 + 36 * (1.0 - opened))
	center = center.clamp(FIELD.position + Vector2(46, 70), FIELD.end - Vector2(46, 70))
	var scale := Vector2(side, 0.86) * (0.58 + opened * 0.42 + pulse * 0.07)
	# 两列切面在脊线交汇，盾面保留透明度，只让边缘闪亮。
	const OUTLINE := [
		Vector2(0, -74), Vector2(39, -51), Vector2(34, 18), Vector2(21, 49),
		Vector2(0, 72), Vector2(-21, 49), Vector2(-34, 18), Vector2(-39, -51),
	]
	var outline := PackedVector2Array()
	for corner: Vector2 in OUTLINE:
		outline.append((center + corner * scale).round())
	canvas.draw_colored_polygon(outline, Color(0.02, 0.51, 0.72, alpha * 0.28))
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		_stroke(canvas, a, b, 9, Color(0.06, 0.30, 0.48, alpha), 9)
		_stroke(canvas, a, b, 5, Color(0.31, 1.0, 0.94, alpha), 5)
		_stroke(canvas, a.lerp(center, 0.17), b.lerp(center, 0.17), 2, Color(1, 1, 0.83, alpha), 2)
	_stroke(canvas, outline[0], outline[4], 4, Color(0.6, 1, 1, 0.7 * alpha), 2)
	_gleam(canvas, center, 17 + pulse * 15, Color(1, 0.99, 0.76, alpha))
	for i in 5:
		var step := fposmod(t + i * 0.2, 1.0)
		var p := center + Vector2(side * (49 + (i % 2) * 13), 70 - 145 * step)
		_spark(canvas, p, 6 * sin(step * PI), Color(0.85, 1.0, 1.0, alpha))


static func _switch(canvas: CanvasItem, t: float, source: Vector2, incoming: Array) -> void:
	# 前半段金色粒子向内收拢，后半段以入场单位的属性色展开。
	var enter := t >= HIT
	var phase := (t - HIT) / (1.0 - HIT) if enter else 1.0 - t / HIT
	var palette: Array = incoming if enter else PALETTES["无"]
	var spread := 1.0 - (1.0 - phase) ** 2
	var alpha := 1.0 - smoothstep(0.58, 1.0, phase)
	var origin := source + Vector2.DOWN * 91.0
	var radius := 16.0 + spread * 119.0
	for arc in 2:
		var start := t * 7.0 + arc * PI
		var previous := origin
		for i in 23:
			var angle := start + i * 0.115
			var point := origin + Vector2(cos(angle) * radius, sin(angle) * radius * 0.24)
			if i > 0:
				_stroke(canvas, previous, point, 8, _fade(palette[1], alpha * 0.84), 8)
				_stroke(canvas, previous, point, 4, _fade(palette[3], alpha), 4)
			previous = point
		_spark(canvas, previous, 11, _fade(palette[4], alpha))
	for i in 12:
		var side := -1 if i % 2 else 1
		var x := side * (12 + spread * (83 + (i * 37) % 53) + 11 * sin(phase * 9 + i))
		var rise := spread * (62 + (i * 47) % 130)
		var point := origin + Vector2(x, -rise)
		_stroke(canvas, point, point + Vector2.DOWN * (14 + 30 * phase), 6, _fade(palette[2], alpha))
		_spark(canvas, point, 5 + (i % 3) * 2, _fade(palette[4], alpha))
	_gleam(canvas, origin, 35 * (1.0 - spread), _fade(palette[4], alpha))


static func _stamp(canvas: CanvasItem, center: Vector2, rows: Array, palette: Array, unit: int, side: float) -> void:
	# 一行中连续相同的颜色合并绘制。攻击方向只改变水平坐标。
	for y in rows.size():
		var row: String = rows[y]
		var x := 0
		while x < row.length():
			var start := x
			var code := row.unicode_at(x)
			x += 1
			while x < row.length() and row.unicode_at(x) == code:
				x += 1
			if code == 46:
				continue
			var at := center + Vector2((x + start - row.length()) * side, 2 * y + 1 - rows.size()) * (unit * 0.5)
			_box(canvas, at, Vector2(x - start, 1) * unit, palette[code - 48])


static func _leaf(canvas: CanvasItem, center: Vector2, turn: float, unit: float, palette: Array, alpha: float) -> void:
	var lean := -1 if cos(turn) < 0.0 else 1
	var size := Vector2(unit * (2 + roundf(2 * absf(sin(turn)))), unit)
	_box(canvas, center + Vector2(-2 * lean, 2) * unit, Vector2.ONE * unit, _fade(palette[0], alpha))
	_box(canvas, center + Vector2(-lean, 1) * unit, size, _fade(palette[1], alpha))
	_box(canvas, center, size + Vector2(unit * 2, 0), _fade(palette[2], alpha))
	_box(canvas, center + Vector2(lean, -1) * unit, size, _fade(palette[3], alpha))
	_box(canvas, center + Vector2(2 * lean, -2) * unit, Vector2.ONE * unit, _fade(palette[3], alpha))


static func _gleam(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	for i in range(-floori(radius / 2), floori(radius / 2) + 1):
		var fraction := 1.0 - absf(i * 2.0) / maxf(1.0, radius)
		var width := 2 + roundf(radius * pow(fraction, 4.0) * 1.45)
		_box(canvas, center + Vector2.DOWN * (i * 2), Vector2(width, 2), color)


static func _spark(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	if radius < 1.0:
		return
	var core := maxf(2, roundf(radius * 0.26))
	_box(canvas, center, Vector2(core, radius * 2), color)
	_box(canvas, center, Vector2(radius * 1.6, core), color)
	_box(canvas, center, Vector2.ONE * core * 2, color)


static func _stroke(canvas: CanvasItem, a: Vector2, b: Vector2, width: float, color: Color, end_width := 1.0) -> void:
	# 分段铺像素，长边每三像素采样一次。头尾宽度独立，保证斜线不出现平滑毛边。
	var length := (b - a).abs()
	var vertical := length.y > length.x
	var steps := maxi(1, ceili(maxf(length.x, length.y) / 3.0))
	for i in steps + 1:
		var phase := float(i) / steps
		var thickness := maxf(1.0, roundf(lerpf(width, end_width, phase)))
		var size := Vector2(thickness, 3) if vertical else Vector2(3, thickness)
		_box(canvas, a.lerp(b, phase), size, color)


static func _fade(color: Color, alpha: float) -> Color:
	color.a *= clampf(alpha, 0.0, 1.0)
	return color


static func _box(canvas: CanvasItem, center: Vector2, size: Vector2, color: Color) -> void:
	var box := Rect2((center - size * 0.5).round(), size.round()).intersection(FIELD)
	if color.a > 0.0 and box.has_area():
		canvas.draw_rect(box, color)
