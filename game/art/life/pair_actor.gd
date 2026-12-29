extends RefCounted
## 协作伙伴在场地脚底附近出场，向前方装置施放，最后原地收回。
## 只读个体。所有位置只由传入的秒数决定，外层负责交互、进度和奖励。
const Forms := preload("res://core/forms.gd")
const Roster := preload("res://art/duel/roster.gd")
const Catalog := preload("res://art/rare/catalog.gd")
const Tidal := preload("res://art/tidal/atlas.gd")
const Portraits := preload("res://ui/deep_sea_portraits.gd")
const DURATION := 1.55
const ELEMENTS := ["火","水","木","雷","冰","风","土","光","暗","无"]
const UNIQUE := {"maple":"ex11","burrow":"ex34","sprout":"bay03","chime":"bay08","dew":"sky03","rotor":"sky11"}
const TARGET := Vector2(68,-20)
const INK := Color("20203f")
const MILK := Color("ffffdb")
const GOLD := Color("ffc844")
const MINT := Color("92ffce")
const JADE := Color("229675")
const DEEP := Color("196aa7")
const SKY := Color("66ebff")
const FLAME := Color("ff702c")
const RUBY := Color("ab2e44")
const PLUM := Color("553382")
const ROSE := Color("fa91bc")
const LILAC := Color("c29cfd")
const BRONZE := Color("ad5938")
const SAND := Color("ffbc66")
const HUES := {"火":FLAME,"水":SKY,"木":MINT,"雷":GOLD,"冰":Color("c6f7ff"),"风":Color("8affd4"),
	"土":SAND,"光":Color("fff198"),"暗":LILAC,"无":Color("fff1d0"),
	"maple":FLAME,"burrow":SAND,"sprout":MINT,"chime":ROSE,"dew":SKY,"rotor":MINT}
# 格内锚点以未翻转的图集裁框为准，前三项普通、后三项珍稀。
const WHISKERS := [
	[Vector2(.063,.78),Vector2(.27,.8)], [Vector2(.06,.88),Vector2(.126,.979)],
	[Vector2(.27,.735),Vector2(.18,.906)], [Vector2(.09,.784),Vector2(.49,.746)],
	[Vector2(.032,.88),Vector2(.11,.964)], [Vector2(.094,.388),Vector2(.216,.80)]
]
const SEAMS := [
	[Vector2(0,.423),Vector2(.18,.45),Vector2(.27,.43),Vector2(.40,.493),Vector2(.57,.567),Vector2(.74,.632),Vector2(.96,.703),Vector2(1,.69)],
	[Vector2(0,.54),Vector2(.12,.47),Vector2(.22,.53),Vector2(.35,.51),Vector2(.53,.62),Vector2(.68,.674),Vector2(.76,.73),Vector2(1,.54)],
	[Vector2(0,.62),Vector2(.16,.59),Vector2(.25,.56),Vector2(.4,.653),Vector2(.59,.56),Vector2(.74,.56),Vector2(.88,.665),Vector2(1,.652)],
	[Vector2(0,.46),Vector2(.24,.33),Vector2(.42,.38),Vector2(.63,.52),Vector2(.93,.69),Vector2(1,.69)],
	[Vector2(0,.54),Vector2(.13,.49),Vector2(.24,.55),Vector2(.39,.54),Vector2(.61,.68),Vector2(.75,.745),Vector2(1,.584)],
	[Vector2(0,.46),Vector2(.17,.51),Vector2(.3,.534),Vector2(.44,.65),Vector2(.61,.533),Vector2(.818,.467),Vector2(1,.477)]
]
const Art := preload("res://art/life/sprites.gd")
static var _tokens: Texture2D
var _canvas: CanvasItem
var _base := Transform2D.IDENTITY
var _pose := Transform2D.IDENTITY
var _size := Vector2.ZERO
var _id := ""
var _stage := -1
var _rare := false
var _left := true
var _tex: Texture2D
var _eye := Vector2(.30,.43)
var _tone := MILK
var _move := ""
var _time := 0.0
var _opacity := 1.0
var _nose := Vector2.ZERO


func draw(c, unit: Dictionary, kind: String, at: Vector2, sec: float, scale_factor: float=1.0, flip: bool=false) -> void:
	if sec <= 0 or sec >= DURATION or scale_factor<=0 or unit.is_empty(): return
	if not _select(unit): return
	_move = kind
	if not HUES.has(_move):
		_move = UNIQUE.find_key(_id) if _id in UNIQUE.values() else "无"
	_tone = HUES[_move]
	_canvas = c
	_time = sec
	_base = Transform2D(0,Vector2(-1 if flip else 1,1)*scale_factor,0,at)
	_opacity = _step(0,.16)*(1-_step(1.37,DURATION))
	_locate()
	_canvas.draw_set_transform_matrix(_base)
	_gate()
	_body()
	_canvas.draw_set_transform_matrix(_base)
	if _rare: _glitter()
	if sec>.31 and sec<1.42: _ability()
	_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	_canvas = null


# 不取 unit.art 的缓存，直接按当前家族与实际阶段选片，保留珍稀立绘独立的朝向。
func _select(unit: Dictionary) -> bool:
	var family: String = unit.get("id","")
	if family not in Catalog.ORDER: return false
	var stage := clampi(int(unit.get("stage",0)),0,Forms.count_for(family)-1)
	var rare: bool = unit.get("rare",false)
	if _tex and _id==family and _stage==stage and _rare==rare: return true
	_id = family
	_stage = stage
	_rare = rare
	_tex = null
	if _rare:
		var result := Catalog.get_form(_id,_stage)
		if result.is_empty(): return false
		_tex = result.rare
		_left = result.left
		_eye = result.eye
	else:
		var art:=Forms.art(_id,_stage)
		_tex = Roster.texture(art)
		if not _tex: return false
		if _id.begins_with("bay") or _id.begins_with("sky") or (_id.length() >= 5 and (_id.begins_with("bud") or _id.begins_with("sun"))):
			_left = Tidal.left(_id,_stage)
			_eye = Tidal.eye(_id,_stage)
		else:
			_left = _id not in ["ember","tide"]
			_eye = Portraits.region(art,_tex.get_size()).get_center()/_tex.get_size()
	if not _tex: return false
	var extent := _tex.get_size()
	_size = (extent*minf(50.0/extent.y,72.0/extent.x)).round()
	return true


func _step(a: float,b: float) -> float:
	return smoothstep(a,b,_time)


func _pulse(center: float,width: float) -> float:
	return 1.0-smoothstep(0,width,absf(_time-center))


func _air(u: float) -> float:
	return 4*u*(1-u)


func _locate() -> void:
	var enter := _step(.04,.32)
	var leave := _step(1.27,DURATION)
	var ready := _pulse(.47,.145)
	var strike := _pulse(.72,.23)
	var arch := _air(_step(.49,1.04))
	var lunge := 5*strike-2*ready
	var height := 0.0
	var tilt := .1*strike-.08*ready
	match _move:
		"火","水","dew":
			tilt += -.15*arch+.13*_pulse(.87,.25)
			lunge += 2.0*_pulse(.84,.34)
			height = arch*(6 if _move=="dew" else 2)
		"雷","光","暗","风":
			height = 12*arch
			tilt = -.16*arch+.05*cos(_time*15)
		"土","sprout":
			height = 17*_air(_step(.4,.69))
			lunge = 10*_pulse(.73,.34)
			tilt += .11*_pulse(.69,.12)
		"maple":
			var tap := _pulse(.64,.13)+_pulse(.86,.14)
			tilt = .28*tap-.12*ready
			lunge = 13*tap
			height = 4*arch
		"burrow":
			tilt = .33*_pulse(.53,.24)+.21*_pulse(.82,.21)
			lunge = 5*_step(.54,.70)+6*_step(.76,.89)-11*_step(1,1.27)
			height = -2*absf(sin(_time*29))*arch
		"chime":
			tilt = .08*sin((_time-.52)*TAU/.16)*arch
			height = 4*arch
		"rotor":
			var spin := _step(.46,1.18)
			lunge = 5*sin(TAU*spin)
			tilt = -TAU*spin
			height = 17*_air(spin)
		"无": tilt = .12*cos(_time*15)*arch
	var lift := 11*_air(enter)+height+10*_air(leave)
	var amount := .50+.50*enter-.44*leave
	var foot := Vector2(lunge-22*(1-enter)-16*leave,-lift)
	var offset := Vector2(0,-_size.y*.5*amount)
	_pose = Transform2D(tilt,Vector2(-amount if _left else amount,amount),0,foot+offset)
	_nose = _attach(Vector2(.07 if _left else .93,clampf(_eye.y+.11,.3,.74)))


func _attach(uv: Vector2) -> Vector2:
	return _pose*((uv-Vector2(.5,.5))*_size)


func _body() -> void:
	_canvas.draw_set_transform_matrix(_base*_pose)
	if _move=="chime" and _id=="bay08":
		var close:=_pulse(.48,.083)+_pulse(.64,.083)+_pulse(.80,.083)
		if close>.01:
			_shell(close)
			return
	_canvas.draw_texture_rect(_tex,Rect2(-.5*_size,_size),false,Color(1,1,1,_opacity))


# 以贝壳后缘为铰点，沿真实壳缝分出上壳。下壳、眼睛与软体始终保持原图比例。
func _shell(close: float) -> void:
	var atlas:=_tex as AtlasTexture
	var edge: Array=SEAMS[_stage+(3 if _rare else 0)]
	var pivot: Vector2=(edge.back()-Vector2(.5,.5))*_size
	var angle:=-.19*close
	for top in [false,true]:
		var shape:=edge.duplicate()
		if top:
			_canvas.draw_set_transform_matrix(_base*_pose*Transform2D(angle,pivot-pivot.rotated(angle)))
			shape.reverse()
			shape.append_array([Vector2.ZERO,Vector2.RIGHT])
		else:
			shape.append_array([Vector2.ONE,Vector2.DOWN])
		var points:=PackedVector2Array()
		var uvs:=PackedVector2Array()
		for v in shape:
			points.append((v-Vector2(.5,.5))*_size)
			uvs.append((atlas.region.position+v*atlas.region.size)/atlas.atlas.get_size())
		_canvas.draw_polygon(points,PackedColorArray([Color.WHITE]),uvs,atlas.atlas)


func _line(a: Vector2,b: Vector2,color: Color,width:=1.0) -> void:
	if color.a<.01 or width<.1: return
	_canvas.draw_line(a.round(),b.round(),Color(color,_opacity*color.a),width)


func _dot(p: Vector2,r: float,color: Color) -> void:
	if r>=.4 and color.a>.01: _canvas.draw_circle(p.round(),r,Color(color,_opacity*color.a))


func _orbit(p: Vector2,axes: Vector2,col: Color,thick:=1.0,start:=0.0,span:=TAU,angle:=0.0) -> void:
	if col.a<.01 or axes.x<.3 or axes.y<.3: return
	var points := PackedVector2Array()
	var n := maxi(5,ceili(5*span))
	for i in n+1:
		points.append((p+(Vector2.from_angle(start+span*i/n)*axes).rotated(angle)).round())
	_canvas.draw_polyline(points,Color(col,col.a*_opacity),thick)


func _shine(p: Vector2,r: float,col:=MILK) -> void:
	if r<=.5: return
	_line(p-Vector2(0,r),p+Vector2(0,r),col,1.4)
	_line(p-Vector2(r*.77,0),p+Vector2(r*.77,0),col,1.4)
	_dot(p,r*.36,MILK)


func _gate() -> void:
	var ground := Vector2(_pose.origin.x,0)
	var shade := Vector2(minf(21,_size.x*.39),3.7)
	_canvas.draw_set_transform_matrix(_base*Transform2D(0,shade,0,ground))
	_dot(Vector2.ZERO,1.0,Color("19153766"))
	_canvas.draw_set_transform_matrix(_base)
	var u := _step(0,.45) if _time<.8 else 1.0-_step(1.20,DURATION)
	var k := _air(u)
	if k<.02: return
	_orbit(ground,Vector2(33,7)*u,Color(INK,.76*k),3)
	_orbit(ground,Vector2(33,7)*u,Color(_tone,k),1.6)
	for i in 9:
		var p := ground+Vector2.from_angle(i*TAU/9.0+_time*3)*Vector2(26,5)*u
		_shine(p-Vector2(0,u*(19+21*absf(sin(i)))),(i%3+1)*k,_tone)


func _glitter() -> void:
	for i in 5:
		var f:=fposmod(.93*_time+i*.2,1.0)
		var offset:=Vector2((.49+.08*sin(TAU*f))*(1 if i%2 else -1),.39-.78*f)
		_shine(_pose.origin+offset*_size,3.4*sin(f*PI),GOLD)


func _ability() -> void:
	var power := _step(.34,.6)*(1-_step(1.12,1.41))
	var front := _step(.49,.88)
	match _move:
		"火": _flame(power)
		"水": _stream(power)
		"木": _vine(power)
		"雷": _arc(power)
		"冰": _frost(power)
		"风": _gust(power,false)
		"土": _stone(power)
		"光": _sun(power,front)
		"暗": _moon(power,front)
		"无": _focus(power,front)
		"maple": _postmark(power)
		"burrow": _copper(power)
		"sprout": _saplings(power)
		"chime": _echo()
		"dew": _collect(power)
		"rotor": _gust(power,true)


func _jewel(p: Vector2,size: Vector2,col: Color) -> void:
	if col.a<.01 or size.y<.5: return
	var diamond := PackedVector2Array([p-Vector2(0,size.y),p+Vector2(size.x,0),
		p+Vector2(0,size.y),p-Vector2(size.x,0)])
	_canvas.draw_colored_polygon(diamond,Color(col,col.a*_opacity))
	_line(diamond[3],diamond[0],Color(MILK,col.a))


func _burst(p: Vector2,start: float,col: Color,n:=9) -> void:
	var u:=_step(start,start+.40)
	if u<=0 or u>=1: return
	for i in n:
		var dir:=Vector2.from_angle(i*TAU/n+.61)*Vector2(1,.67)
		var tip:=p+dir*(6+u*(13+6*sin(3.11*i)))-Vector2(0,8*_air(u))
		_shine(tip,(2+i%3)*_air(u),col)


func _pearl(p: Vector2,r: float,col: Color) -> void:
	if r<.65: return
	_dot(p,r,DEEP)
	_dot(p-Vector2(.4,.6),r*.82,col)
	_dot(p-Vector2(.28,.36)*r,.23*r,MILK)
	_line(p+Vector2(0,.61*r),p+Vector2(.41,.52)*r,MILK)


func _flame(power: float) -> void:
	# 抛起三团弧焰，外焰、亮焰与焰心各沿同一条轨迹收尖。
	for i in 3:
		var f:=_step(.43+i*.105,.91+i*.10)
		if f>0 and f<1:
			for layer in 3:
				for j in range(10,-1,-1):
					var u:=maxf(0,f-j*.028)
					var p:=_nose.lerp(TARGET,u)-Vector2(0,(14+i*5)*_air(u))
					var size:=(7-layer*2)*(1-j*.09)*sin(PI*(.12+.75*f))
					_dot(p,size,[RUBY,FLAME,MILK][layer])
	var burn:=_step(.69,.94)*power
	if burn<=.01: return
	for layer in 3:
		var color:Color=[RUBY,FLAME,GOLD][layer]
		for i in 5:
			var p:=TARGET+Vector2((i-2)*4,7)
			var height:=(18+6*cos(5*i+_time*15)-absf(i-2)*3)*burn
			for j in 8:
				var t:=j/8.
				var offset:=Vector2(4*sin(15*_time+i-5*t)*t,-height*t*(1.35-layer*.38))
				_dot(p+offset,(6.5-1.4*layer)*(1.0-t)*burn,color)
	for i in 8:
		var f:=fposmod(_time*2.2+i*.125,1.)
		var p:=TARGET+Vector2(12*sin(i*2.46+f*2),-9-27*f)
		_shine(p,2*burn*_air(f),GOLD)
	_burst(TARGET,.87,GOLD)


func _stream(power: float) -> void:
	var points:=PackedVector2Array()
	var head:=_step(.4,.85)
	var tail:=_step(.87,1.33)
	for i in 18:
		var u:=lerpf(tail,head,i/17.0)
		var p:=_nose.lerp(TARGET,u)-Vector2(0,23*_air(u))
		if points.is_empty() or points[-1]!=p.round(): points.append(p.round())
	if points.size()>1:
		_canvas.draw_polyline(points,Color(DEEP,power),7)
		_canvas.draw_polyline(points,Color(SKY,power),4.5)
		_canvas.draw_polyline(points,Color(MILK,power),1)
		_pearl(points[-1],4*power,SKY)
	for i in 8:
		var f:=_step(.76+i*.046,1.12+i*.041)
		var p:=TARGET+Vector2((22 if i%2 else -13)*f,(i%3-19)*_air(f)+16*f)
		_pearl(p,(2+i%3)*_air(f)*power,SKY)
	_orbit(TARGET,Vector2(24,7)*_step(.75,1.24),Color(SKY,power),2)


func _leaf(p: Vector2,d: Vector2,alpha: float) -> void:
	if d.length()<1 or alpha<.01: return
	var mid:=p+d*.49
	var n:=d.orthogonal()*.26
	_canvas.draw_colored_polygon(PackedVector2Array([p,mid+n,p+d,mid-n]),Color(JADE,alpha*_opacity))
	_canvas.draw_colored_polygon(PackedVector2Array([p,mid+n,p+d]),Color(MINT,alpha*_opacity))
	_line(p,p+d*.85,Color(MILK,.84*alpha))


func _vine(power: float) -> void:
	for j in 2:
		var root:=Vector2(14+j*8,1)
		var last:=root
		for i in 26:
			var u:=i/25.0
			var f:=_step(.41+.44*u+.07*j,.51+.44*u+.07*j)
			if f<=.0: break
			var tip:=root.lerp(TARGET+Vector2(5*j,-20+9*j),u)
			tip+=Vector2(sin(u*TAU*1.6+PI*j)*7,9*sin(PI*u))
			tip=last.lerp(tip,f)
			_line(last,tip,Color(INK,power),4)
			_line(last,tip,Color(JADE,power),2)
			_line(last-Vector2(1,1),tip-Vector2(1,1),Color(MINT,power))
			if i%5==4:
				var leaf:=Vector2(12 if i%2 else -12,-7+2*cos(_time*11+i))*f
				_leaf(tip,leaf,power)
			last=tip
		_shine(last,4*power,GOLD)


func _arc(power: float) -> void:
	var charge:=_step(.44,.71)
	var hub:=_nose.lerp(TARGET,charge)
	for i in 3:
		var head:=_nose
		for j in range(1,10):
			var u:=j/9.0
			var delta:=sin(i*16.33+j*3.74+floorf(_time*19)*.9)
			var p:=_nose.lerp(hub,u)+Vector2(1,(i-1)*12+delta*9)*_air(u)
			_line(head,p,Color(PLUM,power),4.0)
			_line(head,p,Color(GOLD,power),2.3)
			_line(head,p,Color(MILK,power))
			head=p
	_shine(hub,9*power)
	_burst(TARGET,.71,GOLD)
	_burst(TARGET,.99,MILK,6)


func _frost(power: float) -> void:
	for i in 6:
		var f:=_step(.46+i*.05,.81+i*.05)
		var end:=TARGET+Vector2.from_angle(TAU*i/6)*14
		var p:=_nose.lerp(end,f)-Vector2(0,16*_air(f))
		_jewel(p,Vector2(5,9)*power,Color(DEEP,power))
		_jewel(p,Vector2(3,7)*power,Color(SKY,power))
		if f>=1:
			_line(p,TARGET,Color(DEEP,power),3)
			_line(p,TARGET,Color(MILK,power),1.5)
	var radius:=_step(.80,1.04)
	_orbit(TARGET,Vector2(21,21)*radius,Color(SKY,power),1.8)
	_shine(TARGET,11*radius*power)
	_burst(TARGET,.96,SKY,6)


func _gust(power: float,rotor: bool) -> void:
	# 风沿三条藤管吹过，翅籽仔的风从翅果尾梢卷起。
	if rotor:
		var pins: Array=[Vector2(.87,.39),Vector2(.74,.19),Vector2(.57,.28)]
		var root:=_attach(pins[_stage]) if _id=="sky11" else _nose
		var flight:=_step(.46,.86)
		var center:=root.lerp(TARGET,flight)
		for j in 4:
			var u:=fposmod(_time*1.78+j*.25,1.)
			var p:=center+Vector2(sin(TAU*u)*4,6-47*u*flight)
			var rad:=Vector2(7+18*u,4+4*u)*(.5+.5*flight)
			var start:=j*PI/2-_time*16
			var strength:=power*_air(u)
			_orbit(p,rad,Color(JADE,strength),4,start,5.3,-.18)
			_orbit(p,rad,Color(MINT,strength),2.3,start,5.1,-.18)
			_orbit(p,rad,Color(MILK,strength),1,start+.3,4.1,-.18)
			var tip:=p+(Vector2.from_angle(start)*rad).rotated(-.18)
			_leaf(tip,Vector2(9,-5).rotated(start),strength)
		_burst(TARGET-Vector2(0,37),.93,MINT)
		return
	for j in 3:
		var u:=_step(.4+.05*j,.78+.05*j)
		var spiral:=_step(.64+.05*j,.94+.05*j)
		var tip:=_nose.lerp(TARGET+Vector2(8-j*6,(j-1)*12),u)
		var tail:=_nose.lerp(tip,_step(.88,1.29))
		var points:=PackedVector2Array([tail,tip])
		for k in range(1,17):
			var curl:=k*spiral/16.
			points.append(tip+Vector2(0,6)+Vector2.from_angle(-PI*.5+curl*TAU)*(6-4*curl))
		_canvas.draw_polyline(points,Color(JADE,power),4.)
		_canvas.draw_polyline(points,Color(MINT,power),2.5)
		_canvas.draw_polyline(points,Color(MILK,power),1.)
		var travel:=fposmod(_time*2+j*.33,1.)
		_leaf(tail.lerp(tip,travel),Vector2(9,-3).rotated(TAU*travel),power*_air(travel))
	_burst(TARGET,.92,MINT)


func _stone(power: float) -> void:
	for i in 5:
		var u:=_step(.61+i*.057,.86+i*.057)
		if u==0: continue
		var base:=Vector2(24+i*13,0)
		var top:=base-Vector2(0,(8+4*i+5*sin(i))*u*power)
		_line(base,top,Color(INK,power),11)
		_line(base,top,Color(BRONZE,power),8)
		_line(base+Vector2(3,-2),top+Vector2(3,0),Color(SAND,power),2)
		_jewel(top,Vector2(6,3)*u,Color(SAND,power))
		for k in 2:
			var f:=_step(.7+.068*i,1.03+.065*i)
			var chip:=top+Vector2((11 if k else -12)*f,-(17-4*k)*_air(f))
			_jewel(chip,Vector2(3,4)*_air(f),Color(BRONZE,power))
	_burst(TARGET,.97,SAND)


func _sun(power: float,front: float) -> void:
	var gem:=_nose.lerp(TARGET,front)
	_line(_nose,gem,Color(GOLD,power*.53),7)
	_line(_nose,gem,Color(MILK,power),2)
	var split:=_step(.71,1.0)
	var colors:=[ROSE,FLAME,GOLD,MINT,SKY,LILAC]
	for i in 6:
		var ray:=Vector2(0,-24).rotated(-.88+.34*i)
		_line(gem,gem+ray*split,Color(colors[i],power*.9),3)
		_shine(gem+ray*split,3*power*split)
	_jewel(gem,Vector2(8,12)*power,Color(GOLD,power))
	_shine(gem,14*power)
	_burst(TARGET,.92,MILK)


func _moon(power: float,front: float) -> void:
	var moon:=_nose.lerp(TARGET,front)-Vector2(0,15*_air(front))
	var r:=15*power
	_dot(moon,r+1,LILAC)
	_dot(moon,r,PLUM)
	_dot(moon+Vector2(4*power,-1),r*.93,INK)
	_orbit(moon,Vector2(25,7)*power,Color(LILAC,power),1.6,0,TAU,-.41)
	for i in 6:
		var p:=moon+(Vector2.from_angle(i*TAU/6+7*_time)*Vector2(25,7)).rotated(-.41)
		_shine(p,(2+i%3)*power,ROSE if i%2 else MILK)


func _focus(power: float,front: float) -> void:
	# 探查失物时收拢四角，也可用于磁砂罗盘的底座定位。
	for i in 4:
		var n:=Vector2.from_angle(i*PI/2+.7854)
		var point:=TARGET+n*(34-19*front)
		var p:=_nose.lerp(point,front)+n*10*(1-front)
		for dir in [Vector2(signf(n.x),0),Vector2(0,signf(n.y))]:
			_line(p,p-dir*8,Color(INK,power),4)
			_line(p,p-dir*8,Color(MILK,power),2)
	var pulse:=_step(.78,1.28)
	_orbit(TARGET,Vector2(28,9)*pulse,Color(GOLD,power*(1-pulse)),2)
	_shine(TARGET,8*front*power,GOLD)
	_burst(TARGET,.90,MILK,5)



func _postmark(power: float) -> void:
	# 喙尖轻啄两次，从信纸上方裁下枫叶。封缄沿用灯塔回信的原图。
	if not _tokens: _tokens=Art._sheet("res://art/story/letters/tokens.png")
	if not _tokens: return
	var cut:=_pulse(.64,.13)+_pulse(.86,.14)
	var fly:=_step(.86,1.14)
	var from:=_nose+Vector2(8,-4)
	var p:=from.lerp(TARGET,fly)-Vector2(0,24*_air(fly))
	var size:=(12+13*_step(.51,.63)-9*fly)*power
	var anchor:=TARGET+Vector2(0,16*(1-fly))
	var alpha:=power*_step(.64,1.01)
	_canvas.draw_texture_rect_region(_tokens,Rect2(anchor-Vector2(21,13),Vector2(42,26)),
		Rect2(7,505,404,257),Color(1,1,1,alpha))
	_canvas.draw_set_transform_matrix(_base*Transform2D(-.25+.5*cut+TAU*fly,p))
	_canvas.draw_texture_rect_region(_tokens,Rect2(-.5*Vector2.ONE*size,Vector2.ONE*size),
		Rect2(420,0,412,405),Color(1,1,1,power))
	_canvas.draw_set_transform_matrix(_base)
	_shine(_nose,7*cut)
	_burst(from,.62,SAND,5)
	_burst(TARGET,1.04,GOLD)


func _copper(power: float) -> void:
	# 鼹前爪贴地听两次回振，沿地脉掀开碎土，露出铜晶簇。
	for i in 3:
		var scan:=_step(.38+i*.11,.86+i*.11)
		var q:=Vector2(14+54*scan,1)
		_orbit(q,Vector2(22,5)*scan,Color(GOLD,_air(scan)),1.7)
	var last:=Vector2(13,0)
	for i in 12:
		var f:=_step(.66+.024*i,.74+.024*i)
		if f<=0: break
		var p:=last.lerp(Vector2(18+5*i,-2 if i%2 else 2),f)
		_line(last,p,Color(INK,power),5)
		_line(last,p,Color(SAND,power),2)
		last=p
	for i in 3:
		var f:=_step(.77+.04*i,1.005+.04*i)
		var gem:=Vector2(68+(i-1)*9,0)-Vector2(0,(11 if i!=1 else 18)*f)
		_jewel(gem,Vector2(10,17)*f,Color(INK,power))
		_jewel(gem,Vector2(8,15)*f,Color(BRONZE,power))
		_jewel(gem-Vector2(1,3),Vector2(5,10)*f,Color(SAND,power))
		_shine(gem-Vector2(1,9),4*f*power)
	for i in 10:
		var f:=_step(.76+.022*i,1.1+.022*i)
		var p:=Vector2(61+(23 if i%2 else -28)*f,(i%3*6-24)*_air(f))
		_jewel(p,Vector2(3,4)*_air(f),BRONZE)
	_burst(TARGET,.95,SAND)


func _saplings(power: float) -> void:
	var pod:=Vector2(14,-4)
	var stomp:=_step(.65,.72)
	_dot(pod,6*power*(1-stomp),BRONZE)
	_dot(pod-Vector2(1,0),4*power*(1-stomp),SAND)
	_orbit(pod,Vector2(18,5)*stomp,Color(GOLD,1.0-_step(.72,.89)),1.8)
	for i in 3:
		var f:=_step(.65+.025*i,.78+i*.04)
		var rise:=_step(.77+.03*i,1.015+.043*i)
		var base:=Vector2(48+18*i,0)
		var seed:=pod.lerp(base,f)-Vector2(0,(11+6*i)*_air(f))
		_dot(seed,3.5*power*stomp,SAND)
		if rise<=0: continue
		var top:=base+Vector2(3*sin(_time*15+i),-25 if i!=1 else -42)*rise
		_line(base,top,Color(INK,power),4)
		_line(base,top,Color(MINT,power),2)
		for side in [-1,1]:
			var node:=base.lerp(top,.45+.13*side)
			_leaf(node,Vector2(11*side,-8)*rise,power)
		for j in 5:
			var petal:=top+Vector2.from_angle(j*TAU/5)*rise*4
			_dot(petal,3*rise,Color(ROSE if i==1 else MILK,power))
		_dot(top,3.1*rise,Color(GOLD,power))
	_burst(TARGET,.98,MINT,7)


func _echo() -> void:
	# 三次扣壳后按相同节拍传播，各波面独立衰减。
	for i in 3:
		var u:=_step(.47+.16*i,1.08+.16*i)
		var p:=_nose.lerp(TARGET+Vector2(15,0),u)
		var size:=Vector2(3+7*u,6+24*u)
		var ink:=_air(u)
		_orbit(p,size,Color(PLUM,ink),4)
		_orbit(p,size,Color([MILK,GOLD,SKY][i],ink),2.5)
		_orbit(p,size,Color(MILK,ink))
		_shine(p-Vector2(0,size.y),4*ink)
		_shine(_nose,5*_pulse(.5+.16*i,.11))
	_burst(TARGET,1.00,GOLD,6)


func _collect(power: float) -> void:
	# 两根须尖各自挂住水珠，合成一滴，在腾身回落时送出。
	var join:=_step(.55,.84)
	var fly:=_step(.84,1.14)
	var stream:=Vector2(42,-25)
	if join<1:
		for uv in WHISKERS[_stage+(3 if _rare else 0)]:
			var source:=_attach(uv)
			var tip:=source.lerp(stream,join)-Vector2(0,7*_air(join))
			_pearl(tip,5*power,SKY)
			_shine(tip-Vector2(2,3),3*power)
	var gem:=stream.lerp(TARGET,fly)-Vector2(0,26*_air(fly))
	var plop:=_step(1.09,1.39)
	_pearl(gem,9*join*power*(1-plop),SKY)
	if join>=1: _shine(gem-Vector2(3,4),4*power)
	_orbit(TARGET,Vector2(27,7)*plop,Color(SKY,power),2)
	_burst(TARGET,1.02,SKY)
