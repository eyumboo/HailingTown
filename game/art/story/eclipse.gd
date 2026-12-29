extends RefCounted
## 吞日。所有镜头只读绝对时间，字幕和声效由播放器统一调度。

const Bird := preload("res://art/sky_boss/actor.gd")
const FUR := preload("res://art/motion/ember_2.gd")
const COURT := preload("res://art/sky_boss/arena.png")
const TEMPLE := preload("res://art/sky_world/skytemple.png")
const EYE := preload("eclipse/eye.png")
const CLOUDS := preload("eclipse/clouds.png")
const CLOUD_BANKS := [Rect2(8,9,1516,330),Rect2(8,354,1516,313),Rect2(8,672,1516,333)]
const HEROES := {"a1":preload("res://art/a1.png"),"c2":preload("res://art/c2.png")}
const FRAME := Rect2(0,0,1280,720)
const I := Transform2D.IDENTITY
const GOLD := Color("ffc558")
const IVORY := Color("fff7ca")
const RED := Color("fd5443")
const NIGHT := Color("190f31")
const SUN := Vector2(640,326)
const PUPIL := Vector2(826,469)
const LEAF := [Vector2(0,-12),Vector2(2,-5),Vector2(5,-7),Vector2(4,-2),Vector2(11,-4),
	Vector2(7,1),Vector2(9,3),Vector2(3,4),Vector2(4,7),Vector2(0,5),Vector2(-4,7),
	Vector2(-3,4),Vector2(-9,3),Vector2(-7,1),Vector2(-10,-4),Vector2(-4,-2),Vector2(-5,-7),Vector2(-2,-5)]
const CREST := [Vector2(559,343),Vector2(613,358),Vector2(667,360),Vector2(692,372),Vector2(731,401),
	Vector2(759,402),Vector2(765,427),Vector2(739,440),Vector2(703,429),Vector2(677,419),
	Vector2(634,433),Vector2(609,434),Vector2(651,416),Vector2(593,430),Vector2(568,425),
	Vector2(620,402),Vector2(589,399),Vector2(562,385),Vector2(603,382),Vector2(578,369)]
var _actor_pixels: Dictionary={}


func draw(c, t: float, hero: String) -> void:
	t=clampf(t,0.,19.)
	var sheet: Texture2D = HEROES.get(hero,HEROES.a1)
	c.draw_set_transform_matrix(I)
	if t<3.6: _court(c,t,sheet)
	elif t<6.8: _alarm(c,t,sheet)
	elif t<10.5: _black_sun(c,minf(t,9.6))
	elif t<13.4: _gaze(c,minf(t,12.8))
	else: _arrival(c,t)
	c.draw_set_transform_matrix(I)


func _scale(at: Vector2,k: float,turn:=0.) -> Transform2D:
	return Transform2D(turn,Vector2.ONE*k,0.,at)


func _pulse(t: float, a: float, b: float, d: float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(b,d,t))


func _bank(c: CanvasItem,row: int,pos: Vector2,width: float,tint: Color) -> void:
	var src: Rect2=CLOUD_BANKS[row]
	var size:=Vector2(width,absf(width)*src.size.y/src.size.x)
	c.draw_texture_rect_region(CLOUDS,Rect2(pos-size.abs()*.5,size),src,tint)


func _flare(c: CanvasItem,at: Vector2,r: float,amount: float) -> void:
	if amount<.01: return
	for i in range(22,0,-1):
		c.draw_circle(at,r*i/22.,Color(GOLD,amount*(.055-.0024*i)))
	for v: Vector2 in [Vector2.RIGHT,Vector2.DOWN*.45]:
		var a := v*r
		var b := a.orthogonal()*.034
		c.draw_colored_polygon(PackedVector2Array([at+a,at+b,at-a,at-b]),Color(IVORY,amount))
	c.draw_circle(at,r*.07,Color(Color.WHITE,amount))


func _leaves(c: CanvasItem,t: float,count: int,speed: float,nearby: bool) -> void:
	for i in count:
		var size := (.48 if not nearby else 1.13)+.18*(i%5)
		var drift := t*speed*(1.+size*.44)
		var at := Vector2(fposmod(i*697.53+drift,1530.)-125.,fposmod(i*395.4+t*31.2*size,820.)-55.)
		at.y+=27.*sin(i+drift*.018)
		var angle := sin(i*6.2+t*2.1)*1.47+.53*t
		var spin := .16+.84*absf(sin(t*3.+i*2.6))
		var basis := Transform2D(angle,Vector2(size,size*spin),0.,at)
		var shape := PackedVector2Array()
		for point: Vector2 in LEAF: shape.append(basis*point)
		var color := RED.lerp(GOLD,.18*(i%5))
		c.draw_colored_polygon(shape,color)
		c.draw_line(basis*Vector2(0,9),basis*Vector2(0,-7),Color("811f47"),maxf(.8,size))
		c.draw_line(basis*Vector2(0,2),basis*Vector2(6,-1),IVORY,maxf(.65,size*.67))


## 月影沿右上至左下行进。用两圆交集得到真实弧边，不让月影在日轮外留下黑块。
func _disc(c: CanvasItem,at: Vector2,r: float,cover: float,t: float) -> void:
	var close := smoothstep(.74,1.,cover)
	var rim := GOLD.lerp(Color("ff6429"),close*.74)
	for i in range(40,0,-1):
		c.draw_circle(at,r*(1.+i*.023),Color(rim,.032-.00075*i))
	for i in 149:
		var a := TAU*i/149.+.023*t
		var ray := Vector2.from_angle(a)
		var length := (1.04+.09*sin(i*8.71+t*3.)+.14*absf(cos(i*43.9-t*2.))+float(i%3)*.043)
		if i%17==0: length+=.42
		var tip := at+ray*length*r
		c.draw_line(at+ray*r*.97,tip,Color(rim,.38+.39*close),maxf(1.,r*.012))
		if i%7==0: c.draw_line(at+ray*r,tip,Color(IVORY,.68),1.5)
	c.draw_circle(at,r*1.026,GOLD,true,-1,true)
	c.draw_circle(at,r,IVORY,true,-1,true)
	if cover<=.001: return
	var azimuth := -.58
	var shade := Color("4a254b").lerp(Color("100d20"),smoothstep(.1,.86,cover))
	var outer := r*.96
	var dist := (1.-cover)*2.*outer
	if dist<.15: c.draw_circle(at,outer,shade,true,-1,true)
	else:
		var half := acos(dist/(2.*outer))
		var center := at+Vector2.from_angle(azimuth)*dist
		var mask := PackedVector2Array()
		for i in 73:
			mask.append(at+Vector2.from_angle(azimuth-half+2.*half*i/72.)*outer)
		for i in range(1,72):
			mask.append(center+Vector2.from_angle(azimuth+PI-half+2.*half*i/72.)*outer)
		c.draw_colored_polygon(mask,shade)
	if close>0.:
		c.draw_arc(at,r*1.02,0.,TAU,128,Color(IVORY,.86*close),r*.02,true)
		var bead := at+Vector2.from_angle(azimuth+PI+.54*(1.-cover))*r
		_flare(c,bead,r*(.62+1.25*_pulse(cover,.88,.972,1.)),.91*close)


func _hero(c: CanvasItem,base: Transform2D,sheet: Texture2D,turn: float,step: int,tint: Color) -> void:
	# 沿原图逐行取像素，避免播放器线性采样在贴脸镜头抹掉眼神。
	# 头、领口分别绕颈根转动，马尾跟随头部，脚底与步行动画仍用同一行。
	if not _actor_pixels.has(sheet):
		var src:=sheet.get_image()
		if src.is_compressed(): src.decompress()
		var phases:=[]
		for frame in 4:
			var pieces:=[[],[]]
			for y in 48:
				for x in 48:
					var color:=src.get_pixel(frame*48+x,96+y)
					if color.a<.08: continue
					var neck: int=1 if y<=26 or (x<=14 and y<=29) else 0
					pieces[neck].append([Rect2(x-24,y-46,1,1),color])
			phases.append(pieces)
		_actor_pixels[sheet]=phases
	var frame: Array=_actor_pixels[sheet][step]
	var joint:=Vector2(1,-19)
	for j in 2:
		c.draw_set_transform_matrix(base if j==0 else base*Transform2D(turn,joint-joint.rotated(turn)))
		if j==0:
			c.draw_rect(Rect2(-4,-23,10,6),Color("301d35"))
			c.draw_rect(Rect2(-3,-21,8,4),Color("d68c62")*tint)
		for px in frame[j]: c.draw_rect(px[0],px[1]*tint)
	c.draw_set_transform_matrix(I)


func _court(c: CanvasItem,t: float,sheet: Texture2D) -> void:
	var fail := smoothstep(1.84,2.18,t)
	var bite := .37*smoothstep(.29,1.11,t)+fail*.09
	var pull := smoothstep(.05,3.6,t)
	var focus := Vector2(630,368)
	var cam := _scale(-focus*.085*pull,1.+.085*pull)
	var tint := Color.WHITE.lerp(Color("a594ca"),fail*.86)
	c.draw_set_transform_matrix(cam)
	c.draw_texture_rect(COURT,FRAME,false,tint)
	_disc(c,Vector2(899,151),67.,bite,t)
	_bank(c,0,Vector2(1076+t*34.,244),842.,Color(tint,.83))
	# 沿云羽刻线取纹，避免神殿俯视地砖在低机位镜头切成矩形。
	for d in [-1,1]:
		c.draw_set_transform_matrix(cam*Transform2D(0.,Vector2(-d,1),0.,Vector2(640,511)))
		var xy:=PackedVector2Array()
		var uv:=PackedVector2Array()
		for v: Vector2 in CREST:
			xy.append((v-Vector2(849,387))*Vector2(1.19,.82))
			uv.append(v/TEMPLE.get_size())
		c.draw_polygon(xy,PackedColorArray([Color(tint,.87)]),uv,TEMPLE)
	c.draw_set_transform_matrix(cam)
	var width := 294.-275.*fail
	for i in range(6,0,-1):
		var a:=Vector2(892.,251.)
		var b:=Vector2(154.,736.)
		var offset:=Vector2.RIGHT*width*i/6.
		c.draw_colored_polygon(PackedVector2Array([a-offset*.09,a+offset*.09,b+offset,b-offset]),Color(IVORY,.067))
	_flare(c,Vector2(638,531),148.-126.*fail,.54-.24*fail)
	_leaves(c,t,13,48.,false)
	var walk := smoothstep(0.,.79,t)
	var hero_at:=Vector2(430.+74.*walk,527.)
	var look := smoothstep(1.92,2.53,t)
	var buddy := Vector2(585.+46.*walk,540.)
	for a: Vector2 in [hero_at,buddy]:
		var shade := Transform2D(-.12,Vector2(1.+fail*.43,.18),0.,a-Vector2(24,2))
		c.draw_set_transform_matrix(cam*shade)
		c.draw_circle(Vector2.ZERO,64.,Color(NIGHT,.47))
	_hero(c,cam*_scale(hero_at,3.1),sheet,-.108+.34*look,int(t*9.)%4 if walk<1. else 0,tint)
	var pet:=cam*_scale(buddy,.49)
	FUR.draw(c,pet,"move" if walk<1. else "guard",.2*look,t,Color("57394e"))
	c.draw_set_transform_matrix(cam)
	_leaves(c,t,6,108.,true)


## 靠左的爪尖与靠右的耳朵共用一条斜切线。主角抬头时沿这条线换镜。
func _alarm(c: CanvasItem,t: float,sheet: Texture2D) -> void:
	var grip:=_pulse(t,3.6,3.89,4.54)
	var ears:=_pulse(t,3.72,3.89,4.34)
	var jump:=_pulse(t,4.69,4.93,5.44)
	var up:=smoothstep(4.69,4.95,t)
	var swap:=smoothstep(5.25,5.49,t)
	var glance:=smoothstep(5.45,5.97,t)
	c.draw_texture_rect_region(COURT,FRAME,Rect2(779,96,829,467),Color("b198b5"))
	_bank(c,1,Vector2(1100+(t-4.)*83.,376.),1280.,Color("df9bba"))
	var head:=_scale(Vector2(815.+15.*up,412.-23.*jump),1.49+.05*sin(t*3.4),.108-.43*up-.056*jump)
	c.draw_set_transform_matrix(head)
	c.draw_texture_rect_region(FUR.PARTS,Rect2(-432,-64,493,350),FUR.BODY,Color("1b102c"))
	var bristle := up+ears*.43
	var mane:=head*Transform2D(.39*bristle,Vector2(-116.,1.))
	c.draw_set_transform_matrix(mane)
	var tuft:=Rect2(-61.-bristle*23.,-51.,141,178)
	var edge:=PackedVector2Array()
	var tufts:=PackedVector2Array()
	var shades:=PackedColorArray()
	for v: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
		edge.append(tuft.position+v*tuft.size)
		tufts.append((Vector2(452,157)+v*Vector2(131,187))/FUR.PARTS.get_size())
		shades.append(Color("492b44",1.-v.x))
	c.draw_polygon(edge,shades,tufts,FUR.PARTS)
	var skull:=head*Transform2D(-ears*.095,Vector2.ZERO)
	c.draw_set_transform_matrix(skull)
	c.draw_texture_rect_region(FUR.PARTS,Rect2(-139,-189,364,325),FUR.HEAD,Color(1.9,1.4,.73))
	c.draw_texture_rect_region(FUR.PARTS,Rect2(-141,-185,364,325),FUR.HEAD,Color(.25+.13*up,.17+.08*up,.31+.11*up))
	var pupil := skull*Vector2(112,-11)
	c.draw_set_transform_matrix(I)
	_flare(c,pupil,36.+49.*jump,.15+.6*up)
	var cut := 683.-103.*swap+70.*sin(swap*PI)
	var corners:=PackedVector2Array([Vector2.ZERO,Vector2(cut,0),Vector2(cut-234.,720),Vector2(0,720)])
	var src:=Rect2(499,587,348,340) if swap<.5 else Rect2(453,176,480,559)
	var uvs:=PackedVector2Array()
	for v in corners: uvs.append((src.position+v*src.size/720.)/COURT.get_size())
	c.draw_polygon(corners,PackedColorArray([Color("c29cbe")]),uvs,COURT)
	if swap<.5:
		var arm:=_scale(Vector2(206,459.+34.*grip),1.08,-.31+.18*grip)
		c.draw_set_transform_matrix(arm)
		c.draw_texture_rect_region(FUR.PARTS,Rect2(-176,-539,306,354),FUR.ARM,Color("402446"))
		c.draw_texture_rect_region(FUR.PARTS,Rect2(-176,-260,370,341),FUR.PAW,Color("84434a"))
		c.draw_set_transform_matrix(I)
		for i in 3:
			var start:=arm*Vector2(68+i*47.,44-i*22.)
			c.draw_line(start,start+Vector2(19,-4),Color(GOLD,grip),3.)
			_flare(c,start,41.,grip)
	else:
		c.draw_set_transform_matrix(Transform2D(0.,Vector2(1.,.143),0.,Vector2(232,575)))
		c.draw_circle(Vector2.ZERO,103.,Color(NIGHT,.59))
		var person:=_scale(Vector2(246,579.),9.25)
		_hero(c,person,sheet,.18-.43*glance,0,Color("fff0d9"))
		_flare(c,Vector2(330.,348.-42.*glance),85.,_pulse(t,5.76,6.03,6.4))
	c.draw_line(corners[1],corners[2],NIGHT,12.)
	c.draw_line(corners[1],corners[2],Color(GOLD,.94),3.)
	_leaves(c,t,7,173.,true)


func _black_sun(c: CanvasItem,t: float) -> void:
	var p := smoothstep(6.8,9.6,t)
	var wind := (t-6.8)*(1.-.28*p)
	var tone := Color("ffc9bd").lerp(Color("715693"),p)
	var bg := Rect2(1116,46,537,302)
	c.draw_texture_rect_region(COURT,FRAME,bg,tone)
	c.draw_rect(FRAME,Color(NIGHT,.29*p))
	_bank(c,2,Vector2(1133.+60.*wind,80.),1215.,Color(tone,.96))
	_bank(c,1,Vector2(150.+96.*wind,441.),1124.,tone)
	var pos:=SUN+Vector2(71.,-28.)*(1.-p)
	_disc(c,pos,lerpf(132.,161.,p),.46+.54*p,t)
	_bank(c,0,Vector2(1036.+118.*wind,508.),-1192.,tone)
	_bank(c,2,Vector2(203.+126.*wind,645.),1720.,tone)
	_leaves(c,wind,17,104.,false)
	_leaves(c,wind,7,176.,true)


## 每列分别记录睑缘上下轮廓。合眼时上睑前压，下睑只抬起少许，眼球与反光不变形。
const LIDS := [Vector3(264,569,573),Vector3(337,465,611),Vector3(430,384,638),
	Vector3(531,333,683),Vector3(622,288,711),Vector3(729,251,732),Vector3(790,241,741),
	Vector3(824,258,741),Vector3(903,223,738),Vector3(1028,217,709),Vector3(1125,222,666),
	Vector3(1192,238,599),Vector3(1268,243,499),Vector3(1319,260,390),Vector3(1347,283,287)]


func _lids(c: CanvasItem,opened: float) -> void:
	if opened>=.999: return
	var seam := PackedVector2Array()
	for i in LIDS.size()-1:
		var a: Vector3=LIDS[i]
		var b: Vector3=LIDS[i+1]
		var da := (a.z-a.y)*(1.-opened)
		var db := (b.z-b.y)*(1.-opened)
		var fa := Vector2(a.x,a.y+da*.79)
		var fb := Vector2(b.x,b.y+db*.79)
		for top in [true,false]:
			var up_a := Vector2(a.x,a.y if top else a.z)
			var up_b := Vector2(b.x,b.y if top else b.z)
			var edge_a := fa if top else Vector2(a.x,a.z-da*.215)
			var edge_b := fb if top else Vector2(b.x,b.z-db*.215)
			var xy:=PackedVector2Array([up_a,up_b,edge_b,edge_a])
			var uv:=PackedVector2Array()
			for v in xy:
				var point:=Vector2(1424.+(v.y-465.)*.28,403.-(v.x-812.)*.32)
				uv.append(point/EYE.get_size())
			c.draw_polygon(xy,PackedColorArray([Color("543153") if top else Color("412446")]),uv,EYE)
		seam.append(fa)
		if i==LIDS.size()-2: seam.append(fb)
	c.draw_polyline(seam,Color("160d23"),16.)
	c.draw_polyline(seam,Color("ffc45c",.75),3.)


func _reflection(c: CanvasItem,t: float,amount: float) -> void:
	if amount<=.01: return
	var center:=PUPIL+Vector2(-4.+14.*amount,14.-20.*amount)
	var radius:=100.+37.*amount
	# 球面中的翼纹台映像。外圈更暗，映像在瞳孔内轻微追随视线。
	for i in 5:
		var xy:=PackedVector2Array()
		var uv:=PackedVector2Array()
		var edge:=1.-i*.056
		for j in 56:
			var d:=Vector2.from_angle(j*TAU/56.)*edge
			xy.append(center+d*radius)
			uv.append((Vector2(874.,427.)+Vector2(452.,450.)*d)/TEMPLE.get_size())
		c.draw_polygon(xy,PackedColorArray([Color(.98,.76,.64,amount*.145)]),uv,TEMPLE)
	var star := PUPIL + Vector2(73.,-117.)+Vector2(20.,17.)*amount
	_flare(c,star,84.+24.*sin(t*4.),amount*.90)
	c.draw_circle(star+Vector2(-62.,-21.),9.,Color(IVORY,.74*amount))
	c.draw_arc(PUPIL,149.,1.52,2.64,38,Color(GOLD,.53*amount),3.)


func _gaze(c: CanvasItem,t: float) -> void:
	var opened:=smoothstep(10.829,10.986,t)
	var focus:=smoothstep(10.92,12.8,t)
	var recoil:=_pulse(t,10.84,10.95,11.26)
	var size:=.99+focus*.56+.125*recoil
	var center:=SUN+Vector2(-23.*focus+14.*recoil,7.-9.*recoil)
	var camera:=_scale(center-PUPIL*size,size)
	c.draw_set_transform_matrix(camera)
	var backlit:=Color("775370").lerp(Color.WHITE,opened)
	c.draw_texture_rect(EYE,Rect2(Vector2.ZERO,EYE.get_size()),false,backlit)
	_reflection(c,t,smoothstep(11.,11.8,t))
	_lids(c,opened)
	c.draw_set_transform_matrix(I)
	if recoil>.01:
		_flare(c,SUN,538.,.72*recoil)
		c.draw_rect(FRAME,Color(IVORY,recoil*.10))


func _wind_lines(c: CanvasItem,origin: Vector2,t: float,power: float) -> void:
	if power<.005: return
	for i in 82:
		var v := Vector2.from_angle(i*2.39996)
		var section := fposmod(t*2.7+.312*i,1.)
		var start := origin+v*(258.+section*322.+(i%4)*27.)
		var end := start+v*(35.+120.*section)
		var edge:=v.orthogonal()*(1.+i%4)
		var color:=IVORY if i%3 else RED
		c.draw_colored_polygon(PackedVector2Array([start,end+edge,end-edge]),Color(color,power*(1.-section)*.8))


## 双肩先收紧再向外扇动，躯干在下扑后上升，尾羽滞后回摆。太阳始终悬在背后。
func _bird(c: CanvasItem,t: float,core: Vector2,k: float,spread: float,stroke: float,breath: float) -> void:
	var hold:=smoothstep(17.,17.5,t)
	var tilt:=.08*(1.-spread)-.04*stroke+.012*breath
	var pivot:=_scale(core,k,tilt)
	var lag:=_pulse(t,15.4,16.11,16.95)
	var swing:=.23*lag+.10*sin(t*3.-.7)*(1.-.75*hold)-.14*(1.-spread)
	var tail:=pivot*Vector2(15,29)
	Bird._piece(c,Bird.TAIL,Vector2(985,685),tail,swing,.247*k,Color.WHITE)
	for left in [true,false]:
		var side: float=-1. if left else 1.
		var joint:=Vector2(487,499) if left else Vector2(747,501)
		var shoulder:=pivot*Vector2(16.*side,-12.-5.*spread)
		var delay:=sin(t*3.2+side*.4)*.066*(1.-.76*hold)
		var angle:=1.32*(1.-spread)+.138+.56*stroke+delay
		var hue:=Color(1.19,1.11,.97) if left else Color(.96,.91,1.03)
		var wing:=Bird.DAY if left else Bird.NIGHT
		Bird._piece(c,wing,joint,shoulder,tilt+angle*side,.371*k,hue)
	Bird._piece(c,Bird.CHEST,Vector2(373,951),core,tilt,.295*k,Color.WHITE)
	var shine:=.18+_pulse(t,13.82,14.40,14.9)*.8+_pulse(t,15.,15.23,16.1)*.6
	_flare(c,core,46.*k,shine)
	if t<14.23:
		var eye:=pivot*((Vector2(252,842)-Vector2(373,951))*.295)
		_flare(c,eye,68.,.55*(1.-smoothstep(13.54,14.22,t)))


func _arrival(c: CanvasItem,t: float) -> void:
	var snap:=smoothstep(13.4,14.05,t)
	var pull:=smoothstep(14.18,15.2,t)
	var spread:=smoothstep(14.46,15.2,t)
	var stroke:=_pulse(t,15.22,15.84,16.51)+.24*_pulse(t,16.54,17.05,17.58)
	var fly:=_pulse(t,15.42,16.18,17.24)
	var breath:=sin(t*3.42)
	var release:=smoothstep(15.12,16.69,t)
	var flash:=_pulse(t,15.09,15.20,15.51)
	var force:=_pulse(t,13.4,13.57,14.04)+_pulse(t,14.66,15.2,15.77)
	var shake:=Vector2(7.*cos(t*59.),6.*sin(t*43.))*flash
	var cam:=_scale(shake-Vector2(32,18),1.05)
	c.draw_set_transform_matrix(cam)
	var tone:=Color("7c547d").lerp(Color("ffdac6"),.64*pull+.16*flash)
	c.draw_texture_rect(COURT,FRAME,false,tone)
	_bank(c,1,Vector2(630.+t*19.,352.),-1435.,Color("dc7b86",.82))
	_bank(c,2,Vector2(190.,422.),1411.,Color("9982ba",.83))
	c.draw_set_transform_matrix(I)
	var k:=lerpf(10.4,3.07,snap)-1.71*pull+.022*force
	var at:=Vector2(641.+364.*(1.-snap),325.+318.*(1.-snap)+25.*(1.-pull))
	at+=Vector2(6.*stroke,3.8*breath-19.*fly)+shake
	var disc:=at+Vector2(9.,-80.)*k
	_disc(c,disc,k*(62.+5.*flash),1.,t)
	_bird(c,t,at,k,spread,stroke,breath)
	# 气浪先向左右分开，再卷起近景的第二层云峰。
	for side in [-1.,1.]:
		var roll:=_pulse(t,15.21,15.88,17.43)
		var edge:=Vector2(640.+side*(482.+249.*release),490.-185.*roll+17.*side)
		_bank(c,1,edge,-side*735.,Color("ffdddc",.91))
		var second:=Vector2(640.+side*(298.+373.*smoothstep(15.26,17.34,t)),627.-127.*fly)
		_bank(c,0,second,-side*1024.,Color("ffe8d6",.98))
	_bank(c,2,Vector2(535.+64.*release,754.),1824.,Color("ebcfdc"))
	_wind_lines(c,at,t,force)
	_leaves(c,(t-13.4)+release*1.9,13,63.,false)
	if flash>.01: c.draw_rect(FRAME,Color(IVORY,.18*flash))
