extends RefCounted
## 《邮票上的小镇》 · 19 s。穿门沿用前段的门、星图与取景，过门后采用霞光色温。
const Surface := preload("res://art/story/mother.gd")
const Art := preload("res://art/life/sprites.gd")
const Letter := preload("res://art/story/letters.gd")
const Run := preload("res://art/story/prologue.gd")
const FULL := Rect2(0,0,1280,720)
const MID := Vector2(640,360)
const SUN := Color("ffda87")
const LIGHT := Color("fff8cb")
const AMBER := Color("ffa64a")
const BLUE := Color("92f8ff")
const PURPLE := Color("351934")
var sea := Surface.new()
var fx := sea.fx
var deck: Texture2D
var island: Texture2D
var stride: Texture2D
var c: CanvasItem
var t := 0.0
var girl := false


func draw(canvas, seconds: float, hero: String) -> void:
	if not deck:
		deck = Art._sheet("res://art/sky_world/skydock.png")
		stride = Art._sheet("res://art/story/prologue/stride.png")
		island = Art._sheet("res://art/story/skydock/postage.png")
	sea.begin(canvas,seconds,hero)
	c = canvas
	t = sea.t
	girl = sea.girl
	if t<3.9: _crossing()
	elif t<5.06: _step_down()
	elif t<7.9: _landing()
	elif t<10.5: _postage()
	elif t<14.6: _turn_east()
	elif t<16.15: _feather()
	else: _lane()
	sea.end(t>1.4)
	c = null


func _clouds(p: float, front: bool, intensity := 1.) -> void:
	for i in 6:
		var lane := float(i%3)
		var side := -1. if i<3 else 1.
		var y := 279.*lane+68*side+52
		var x := (459.+398*p-54*lane)*side
		var w := 1.46+.38*lane
		var tint := Color(1,1,1,.83) if front else Color(.97,.91,.98,.69)
		tint.a *= intensity
		if front: y += 82+109*p
		fx._sprite(Letter.CLOUD,Vector2(640+x,y),w,.083*side,tint,1.,side)


func _crossing() -> void:
	var step := smoothstep(.18,1.38,t)
	var wave := smoothstep(1.19,2.21,t)
	var rush := smoothstep(1.21,2.92,t)
	var glow := smoothstep(1.37,2.52,t)
	var flight := smoothstep(1.61,3.88,t)
	var gate := Vector2(640,274+67*rush)
	var k := 1.04+.32*step+7.82*rush*rush
	c.draw_texture_rect(sea.temple,FULL,false)
	c.draw_rect(FULL,Color("06153051"))
	sea.bubbles(34)
	sea.gate(gate,k,1.,1.-wave,wave)
	var bob := absf(sin(PI*2*step))
	var p := Vector2(468+151*step,738-183*step-29*bob-202*rush)
	if t<1.8:
		fx._glow(p,179,Color(PURPLE,.71),.21)
		sea.person(0 if t<.42 else 1,p,.949-.414*step,-.043+.056*step,-.021*bob,Color(1.,1.,1.,1.-rush))
	fx._glow(gate,242+681*wave,Color(LIGHT,wave*.91))
	if glow>0:
		# 穿过门时云层分开。远山、云墙、主角脚下的近云分别使用不同的视差。
		var sky := 1.58-.58*flight
		c.draw_texture_rect(fx._sunset,Rect2(MID*(1.-sky),FULL.size*sky),false,Color(1,1,1,glow))
		for i in 39:
			var angle := .9591*i
			var f := fposmod(t*.87+i*.718,1.)
			var q := MID+Vector2.from_angle(angle)*pow(f,1.5)*812.
			var length := 141.*f
			c.draw_line(q,q+Vector2.from_angle(angle)*length,Color(LIGHT,sin(PI*f)*.67*glow*(1.-flight)),3)
		if t>1.83: _clouds(flight-.49,false,smoothstep(1.83,2.35,t))
		if t>2.13:
			var at := Vector2(640+41*sin(5*flight),410+286*flight)
			sea.person(1,at,.32+.49*flight,-.095+.16*flight,.065,Color(1,1,1,glow))
			_clouds(.25+flight*.38,true,smoothstep(2.13,2.52,t))
	fx._glow(MID,1116,Color(LIGHT,sin(PI*wave)*.69))
	fx._motes(.85)


func _step_down() -> void:
	# 真实鞋底的落点固定，后脚先踏实再收前脚。
	var drop := smoothstep(3.91,4.4,t)
	var flex := sin(PI*smoothstep(4.4,4.69,t))
	c.draw_texture_rect_region(deck,FULL,Rect2(268,218,302,170))
	c.draw_rect(FULL,Color("4a1f4045"))
	fx._glow(Vector2(160,99),744,Color("ffce8b9e"))
	for i in 2:
		var fall := drop if i==0 else smoothstep(4.03,4.64,t)
		var sole := Vector2(472+259*i,458+56*i-664*(1.-fall))
		var atlas := Rect2(1173,310,120,188) if not girl else Rect2(1165,823,127,189)
		var foot := Vector2(1234,493) if not girl else Vector2(1230,1007)
		var tint := Color("b08b93") if i==1 else Color.WHITE
		var k := 3.15 if i==0 else 3.67
		fx._glow(Vector2(sole.x,467+56*i),230,Color(PURPLE,.69*fall),.18)
		c.draw_set_transform(sole,.28*(1.-fall),Vector2(k,k*(1.-.08*flex)))
		c.draw_texture_rect_region(sea.travelers,Rect2(atlas.position-foot,atlas.size),atlas,tint)
		fx._reset()
	for i in 15:
		var blast := clampf((t-4.39-.055*sin(i*.89))/.78,0.,1.)
		var a := 2.718*i
		var base := Vector2(567+239*cos(a),471+54*sin(a))
		var p := base+Vector2(cos(a)*237*blast,-sin(blast*PI)*(94+101*absf(sin(a*1.33))))
		fx._sprite(Letter.LEAF,p,.042+.098*fposmod(i*.473,1),a+7*blast,Color.WHITE,.4+.55*absf(sin(a+blast*6)))
	fx._motes()


func _landing() -> void:
	var pull := smoothstep(5.06,7.06,t)
	var look := smoothstep(6.83,7.74,t)
	var k := 1.73-.63*pull+.21*look
	var src := Rect2(37+36*pull,15+31*look,1280/k,720/k)
	c.draw_texture_rect_region(deck,FULL,src)
	fx._glow(Vector2(131,56),455,Color(SUN,.37))
	fx._sprite(Letter.CLOUD,Vector2(1180-449*pull,551+25*look),1.32,0,Color(1,.95,.97,.52))
	var feet := (Vector2(575,421)-src.position)*k
	var pos := feet+Vector2(-157+114*pull,0)
	var size := .94-.33*pull+.17*look
	fx._glow(pos+Vector2(32,7),172*size,Color(PURPLE,.65),.21)
	if t<7.1:
		sea.person(0,pos,size,.03-.054*pull,-.041*pull)
	else:
		sea.person(2,pos,size,-.19+.24*look,.015+.052*look)
	fx._sprite(Letter.BRANCH,Vector2(-39,279-275*pull),2.47-.63*pull,.028)
	fx._leaves(18,.82,17.39)
	fx._motes(.78)
	var over := smoothstep(7.52,7.91,t)
	if over>0:
		fx._sprite(Letter.CLOUD,Vector2(658,1431-1111*over),2.72,0,Color(1,1,1,over),1.55)


func _postage() -> void:
	var reveal := smoothstep(7.91,8.69,t)
	var lean := smoothstep(7.9,10.47,t)
	var k := 1.15-.144*lean
	var screen := Rect2(MID*(1.-k),FULL.size*k)
	c.draw_texture_rect(island,screen,false)
	var lamp := screen.position+Vector2(928,333)*k
	var fountain := screen.position+Vector2(799,303)*k
	var engine := screen.position+Vector2(499,120)*k
	var rotate := t*3.5
	sea.beam(lamp,lamp+Vector2(cos(rotate),.51*sin(rotate))*192,52,Color(LIGHT,.47))
	fx._star(lamp,8+3*cos(rotate),.91)
	for i in 19:
		var f := fposmod(t*1.27+i*.619,1.)
		var p := fountain+Vector2((16+5*sin(i))*f*cos(2.39*i),-12*sin(PI*f)+f*16)
		c.draw_rect(Rect2(p,Vector2(2,3)),Color(LIGHT,sin(f*PI)*.86))
	for i in 10:
		var u := fposmod(t*.58+.1*i,1.)
		var p := engine+Vector2(54*u,-17-u*37)
		fx._glow(p,8+19*u,Color(LIGHT,.49*(1-u)))
	for i in 45:
		var p := Vector2(121+i*23,544+59*sin(i*3.94))
		if p.x>434 and p.x<744: p.y+=65
		fx._star(p,1.4+2.1*absf(sin(i)),absf(sin(t*2+i))*.86)
	_clouds(-.82+2.9*reveal,true)
	# 食指从两侧框住云隙，其间一直露出喷泉、灯塔和码头。
	var pose := Letter.LIFT if girl else Letter.POINT
	var hold := smoothstep(7.97,8.82,t)-smoothstep(10.08,10.46,t)
	fx._sprite(pose,Vector2(-97+361*hold,362-74*hold),1.38,-.117)
	fx._sprite(pose,Vector2(1407-369*hold,393+24*hold),1.28,.19,Color.WHITE,1,-1)
	fx._motes(.55)
	var leaf := smoothstep(10.12,10.59,t)
	if leaf>0: fx._sprite(Letter.LEAF,Vector2(-220+1292*leaf,246+217*leaf),.17+1.73*leaf,3.9*leaf)

var leaflet: Texture2D
var palms: Texture2D


func _mail(p: Vector2, k: float, wheel: float) -> Vector2:
	# 序章同一封有盐渍的信，风车印对齐远处静止的轮毂。
	if not leaflet:
		leaflet = Art._sheet("res://art/story/prologue/leaflet.png")
		palms = Art._sheet("res://art/story/prologue/palms.png")
	var paper := Rect2(p-Vector2(768,512)*k,Vector2(1536,1024)*k)
	var cuff := Vector2(454,616 if girl else 124)
	var grip := Rect2(21,548,445,446) if girl else Rect2(36,60,437,417)
	var holding := p+Vector2(687,137)*k
	c.draw_texture_rect(leaflet,paper,false)
	c.draw_set_transform(holding,.31,Vector2(-1.79,1.79))
	c.draw_texture_rect_region(palms,Rect2(grip.position-cuff,grip.size),grip)
	fx._reset()
	fx._sprite(Letter.MILL,p+Vector2(-100,-20)*k,wheel,0,Color("ffd8b4"))
	return p+Vector2(565,294)*k


func _turn_east() -> void:
	var pan := smoothstep(10.51,11.47,t)
	var show := smoothstep(11.18,12.51,t)
	var line_up := smoothstep(12.85,13.91,t)
	var k := 1.23-.22*pan
	var at := Vector2(-23+16*pan,-72+70*pan)
	c.draw_set_transform(at,0,Vector2(k,k))
	c.draw_texture_rect(fx._sunset,FULL,false)
	fx._reset()
	var hub := at+Vector2(224,247)*k
	# 只有云在移动。风车既无旋转，也无摆动。
	fx._sprite(Letter.MILL,hub,.52*k)
	fx._sprite(Letter.CLOUD,Vector2(1097-94*pan,494),1.06,0,Color(1,.92,.98,.46))
	fx._sprite(Letter.CLOUD,Vector2(889-51*pan,539),1.27,0,Color(1,.92,.98,.76))
	fx._glow(Vector2(1134,115),314,Color(SUN,.34))
	if show>0.0:
		var p := hub+Vector2(100,20)*.39+Vector2(293,701)*(1.-show)+Vector2(434,148)*line_up
		var scale := .39+.063*line_up
		p.y+=6*line_up*sin(t*3.)
		var seal := _mail(p,scale,.52*k+.073*line_up)
		fx._star(seal+Vector2(19,-32),11.2,show)
	var leaf := smoothstep(10.5,10.98,t)
	if leaf<1.: fx._sprite(Letter.LEAF,Vector2(965+887*leaf,447-380*leaf),1.75-1.1*leaf,3.97+1.6*leaf)
	fx._motes(.56)


func _feather() -> void:
	var gold := smoothstep(14.96,15.37,t)
	var out := smoothstep(15.31,16.11,t)
	c.draw_texture_rect(fx._sunset,FULL,false)
	fx._sprite(Letter.MILL,Vector2(224,247),.514)
	c.draw_rect(FULL,Color(PURPLE,.26))
	var p := Vector2(305,194)+Vector2(-630,982)*out
	var seal := _mail(p,.611,.58)
	var base := seal-Vector2(101,84)
	fx._glow(seal,143+341*gold,Color(SUN,.18+gold*.68))
	fx._star(seal+Vector2(22,-47),15.+82*gold,gold)
	var f := smoothstep(15.08,16.17,t)
	var quill := base.lerp(Vector2(1248,265),f)+Vector2(-47,-120)*sin(PI*f)
	var size := .36+.46*sin(PI*f)
	var angle := .076+.44*f
	fx._sprite(Letter.FEATHER,quill,size,angle,Color(1,.83,.41,gold))
	for i in 29:
		var trail := fposmod(.047*i+t*1.4,1)
		var q := quill+Vector2(-357*trail,-61*trail*sin(2*i+7*t))
		fx._star(q,5+6*sin(2.3*i),gold*sin(PI*trail))
	fx._glow(MID,954,Color(LIGHT,.73*out))


func _lane() -> void:
	var march := smoothstep(16.29,18.26,t)
	var road := smoothstep(16.15,17.46,t)
	var zoom := 1.161-.226*march
	var region := Rect2(25+64*march,47-38*march,1280/zoom,720/zoom)
	c.draw_texture_rect_region(deck,FULL,region)
	fx._glow(Vector2(132,45),453,Color(SUN,.31))
	var ledge := (Vector2(651,511)-region.position)*zoom
	var span := 612*zoom
	for i in 8:
		var prev := ledge+Vector2(-238,-32)
		var strand := PackedVector2Array()
		var colors := PackedColorArray()
		for j in 46:
			var f := minf(j/45.,road)
			var a := 7.22*f-3.7*t+i*.81
			var p := ledge+Vector2(-107+span*f,-31-91*sin(PI*f)+sin(a)*27+8*i)
			strand.append(p)
			var hue := LIGHT if i%3==0 else SUN if i%3==1 else BLUE
			colors.append(Color(hue,sin(PI*f)*.68))
			if j%9==2:
				var delta := (p-prev).normalized()
				c.draw_line(p-delta*8,p,Color(LIGHT,.55),3)
			prev = p
			if f>=road: break
		if strand.size()>=2: c.draw_polyline_colors(strand,colors,2.2,true)
	for i in 39:
		var f := fposmod(t*.48+i*.618,1.)
		if f>road: continue
		var p := ledge+Vector2(-96+span*f,-17-84*sin(PI*f)+39*sin(i*1.51))
		fx._star(p,7+3*sin(t*4+i),sin(PI*f)*.82)
		if i%7==1: fx._sprite(Letter.FEATHER,p,.129,.68+.26*sin(t*3.3+i),Color(1,.88,.51,sin(PI*f)))
	var feet := ledge+Vector2(-352*(1.-march)-21,2)
	var h := 205*zoom
	var bounce := 12.*absf(sin(march*6*PI))
	fx._glow(feet,68*zoom,Color(PURPLE,.58),.27)
	if t>16.32 and t<18.13:
		var cell: Rect2 = Run.RUN[(4 if girl else 0)+int(floor(march*6.))%2]
		var size := Vector2(h*cell.size.aspect(),h)
		c.draw_texture_rect_region(stride,Rect2(feet-Vector2(size.x*.5,h+bounce),size),cell)
	else:
		sea.person(0,feet,h/483.,.032*(1.-smoothstep(18.13,18.36,t)),-.018)
	fx._sprite(Letter.BRANCH,Vector2(-77,176-86*march),1.39,-.04)
	fx._leaves(16,1.21)
	fx._motes(.7)
	fx._glow(MID,990,Color(LIGHT,.74*(1.-smoothstep(16.15,16.47,t))))
