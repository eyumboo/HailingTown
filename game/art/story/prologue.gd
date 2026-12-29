extends RefCounted
## 漂流信 · 20 秒。所有运动按绝对时间求值，可从选片、时间轴或旅途中直接进入。
const Lens := preload("res://art/story/prologue/lens.gd")
const Letters := preload("res://art/story/letters.gd")
const FILES := ["plaza","stride","catch","crew","drift","leaflet","palms","hem"]
const HEM := [Rect2(80,26,1042,598),Rect2(80,664,1042,594)]
const RUN := [
	Rect2(97,7,291,431),Rect2(509,5,319,432),Rect2(942,21,305,417),Rect2(1384,4,307,434),
	Rect2(92,447,312,435),Rect2(514,443,333,435),Rect2(974,451,281,432),Rect2(1380,448,322,435)]
const PULL := [Rect2(17,92,449,338), Rect2(509,98,490,323)]
const OTTER := [Rect2(17,557,457,351),Rect2(529,518,434,393),Rect2(1034,568,463,372)]
const CREW := [Rect2(74,525,393,480),Rect2(643,519,239,488),Rect2(1099,534,330,473)]
const FLASK := Rect2(59,34,397,449)
const FOLDED := Rect2(1011,102,504,318)
const FOAM := Rect2(16,558,471,413)
const DEW := Rect2(578,636,337,267)
const ROSE := Rect2(983,541,533,446)
const PINCH := [Rect2(39,65,425,418),Rect2(25,553,439,448)]
const CUP := [Rect2(490,93,496,390),Rect2(465,581,493,420)]
const SIT := Rect2(1067,62,409,404)
const PAPER := Rect2(19,16,1499,989)
const MILL: Rect2 = Letters.REGIONS[Letters.MILL]
const SUN := Color("fff6bc")
const SEA := Color("d7ffff")
const SOOT := Color("3a1321")
const MIRROR := Vector2(-1,1)
var g := Lens.new("prologue",FILES)


func _init() -> void:
	g.tex["tokens"]=Lens.Art._sheet("res://art/story/letters/tokens.png")
	g.tex["friends"]=Lens.Art._sheet("res://art/story/adopt/friends.png")
	g.tex["family"]=Lens.Art._sheet("res://art/story/adopt/family.png")


func draw(c, t: float, hero: String) -> void:
	t=clampf(t,0.,19.2)
	var who:=int(hero=="c2")
	g.c=c
	if t<4.8:
		_run(t,who)
	elif t<8.6:
		_wind(t,who)
	elif t<13.4:
		_salt(t,who)
	else:
		_unfold(t,who)
	g.view()
	_air(t)
	g.finish(Color("401c3e"))


func _square(t: float, rect: Rect2, tint:=Color.WHITE) -> void:
	# 喷泉的每股水从同一出水口沿抛物线进入下层水盘。
	g.c.draw_texture_rect(g.tex.plaza,rect,false,tint)
	var k:=rect.size.x/1672.
	for i in 64:
		var q:=fposmod(i*.61803+t*(.84+.12*(i%4)),1.)
		var dx:=1. if i%2==1 else -1.
		var p:=Vector2(153+dx*(20.+65.*q),274-33.*q+132.*q*q)
		if i>=32: p=Vector2(158+dx*(84.+55.*q),380-56.*q+196.*q*q)
		p.x+=sin(i*17.)*5.
		g.c.draw_rect(Rect2(rect.position+p*k,Vector2(2,2+q*6)*k),Color(SEA,.73))
	for i in 20:
		var x:=492.+fmod(i*173.,282.)
		var y:=356.+fmod(i*47.,76.)
		var p:=rect.position+Vector2(x+5.*sin(t+i),y)*k
		g.glint(p,6.*pow(maxf(0.,sin(t*2.6+i*8.9)),8.)*k,SUN)


func _air(t: float) -> void:
	var wind:=smoothstep(5.18,7.88,t)
	for i in 42:
		var z:=1.+i%3
		var phase:=i*.618+t*(.04+z*.024)
		var p:=Vector2(fposmod(518.*i-12.*z*t-wind*124.*z+18.*sin(phase*6.),1280.),
			fposmod(357.*i-15.*z*t+33.*cos(phase*5.),720.))
		var a:=.38+.30*sin(phase*TAU)
		if i%7==0 and t<13.4:
			var dir:=Vector2.from_angle(phase*9.)*(3.+z)
			var side:=dir.orthogonal()*(.45+.23*cos(phase*11.))
			g.strip([p-dir,p-side,p+dir,p+side],Color("ffddbc"))
		else:
			g.c.draw_rect(Rect2(p.round(),Vector2.ONE*z),Color(SUN,a))
	g.lit(Vector2(125,15),Vector2(1170,780),Color("ffce6b",.18))


func _run(t: float, who: int) -> void:
	var tug:=g.beat(t,1.4,.23)+.43*g.beat(t,2.94,.18)
	var stop:=smoothstep(2.8,3.32,t)
	var x:=179.+238.*smoothstep(-.48,1.36,t)+149.*smoothstep(1.42,3.36,t)+9.*tug
	var phase:=t*19.
	var step:=absf(sin(phase))*(1.-stop)
	var low:=1.-smoothstep(.24,1.13,t)
	var close:=1.-smoothstep(.64,1.84,t)
	var cam:=Vector2(x+44.+129.*(1.-low),334.+90.*close+53.*low)
	g.view(cam,1.+.94*close+1.05*low+.047*tug,Vector2(640,343))
	_square(t,Rect2(-275.+(x-410.)*.34,-122.,1752.,986.))
	var laugh:=sin(t*15.)*smoothstep(1.3,2.39,t)
	g.ground(Vector2(1057,476),117.)
	g.pose("crew",CREW[2],Vector2(1046,477),333.+3.8*laugh,.028*sin(t*5.5))
	# 在前后景之间错开出发位置，先见鞋，再露出是谁在拽着走。
	g.ground(Vector2(x,551),119.,.51)
	var idx:=int(floor(t*6.04))%2 if t<3.05 else 2
	var runner:=g.pose("stride",RUN[4*who+idx],Vector2(x,550.-15.*step),
		365.-16.*stop+2.*sin(t*5.),.042*tug+.013*sin(phase)*(1.-stop))
	var hem:=runner*Vector2(.49,.548 if who==0 else .504)
	if idx==2 and who==1: hem=runner*Vector2(.45,.51)
	var snout:=Vector2(x+93.+42.*tug+8.*cos(t*7.3),446.-6.*step-12.*tug)
	_badger(t,who,hem,snout,1.,tug,1.)
	g.view()
	var pos:=Vector2(280.-505.*smoothstep(0.,1.13,t),635.)
	g.pose("drift",ROSE,pos,304.,-.14,Lens.CENTER,Vector2.ONE,Color("f8bf94"))
	g.pose("drift",ROSE,Vector2(1256.,704.+14.*sin(t*2.)),265.,.03,Lens.CENTER,MIRROR)


func _badger(t: float, who: int, hem: Vector2, mouth: Vector2, scale: float, pull: float, bite: float) -> void:
	var idx:=int(pull>.36 or (t<3. and sin(t*13.)>.06))
	var h:=(154.-7.*idx+sin(t*10.)*2.)*scale
	var pivot:=Vector2(.062,.268) if idx==0 else Vector2(.075,.285)
	g.ground(mouth+Vector2(96.,109.)*scale,114.*scale)
	var pet:=g.pose("catch",PULL[idx],mouth,h,-.047*pull,pivot)
	_embers(t,pet*Vector2(.53,.21),scale)
	# 拽紧时消除布料的余垂，松口时衣摆先回弹，再贴回身上。
	if bite<.015: return
	var end:=hem.lerp(mouth,bite)
	var sag:=(18.-17.*pull+sin(t*9.)*3.)*scale*bite
	var cloth: Rect2=HEM[who]
	var upper:=Vector2.ZERO
	var lower:=Vector2.ZERO
	var width:=(49.-10.*pull)*bite*scale
	var normal:=(end-hem).normalized().orthogonal()*width
	var split:=.56 if who==0 else .546
	for j in 11:
		var q:=float(j)/10.
		var p:=hem.lerp(end,q)+Vector2(0.,sag*4.*q*(1.-q))
		var a:=p-normal*split
		var b:=p+normal*(1.-split)
		if j>0:
			var strip:=Rect2(cloth.position+Vector2(cloth.size.x*(q-.1),0),Vector2(cloth.size.x*.1,cloth.size.y))
			_quad("hem",strip,[upper,a,b,lower],Color.WHITE)
		upper=a
		lower=b


func _embers(t: float, pos: Vector2, scale: float) -> void:
	g.lit(pos,Vector2(169,118)*scale,Color("ff8526",.28+.07*sin(14.*t)))
	for i in 10:
		var q:=fposmod(t*1.12+i*.391,1.)
		var p:=pos+Vector2(27.*sin(8.*i+3.*q)+27.*q,-16.-q*57.)*scale
		g.c.draw_rect(Rect2(p,Vector2(2,4)*scale),Color("ffb935",1.-q))

func _wind(t: float, who: int) -> void:
	var takeoff:=smoothstep(6.16,6.7,t)
	var land:=smoothstep(7.45,7.98,t)
	var leap:=clampf((t-6.28)/1.62,0.,1.)
	var arc:=4.*leap*(1.-leap)
	var gust:=g.beat(t,5.47,.35)
	var push:=smoothstep(5.7,6.88,t)-smoothstep(7.44,8.53,t)
	g.view(Vector2(640.+27.*push,360.+8.*push),1.+.135*push,Vector2(640,360))
	_square(t,Rect2(-82.+12.*push,-39.,1420.,799.),Color("fff6e9"))
	g.ground(Vector2(1045,535),129.)
	var staff:=g.pose("crew",CREW[0],Vector2(1053.-23.*gust,534.),412.+sin(t*4.)*3.,-.065*gust)
	var hand:=staff*Vector2(.105,.32)
	g.ground(Vector2(248,540),119.)
	var runner:=g.pose("stride",RUN[who*4+2],Vector2(246.-7.*gust,541.),
		404.+5.*sin(7.*t),-.05*gust+.02*sin(t*3.))
	var hem:=runner*Vector2(.47,.515)
	var bite:=1.-smoothstep(5.15,5.38,t)
	if t<5.34:
		_badger(t,who,hem,Vector2(349.+26.*(1.-bite),439.),1.,.9*bite,bite)
	else:
		var sit:=clampf((t-5.34)/.42,0.,1.)
		var pet:=Vector2(461.+51.*sit,556.-128.*sit*(1.-sit))
		g.ground(Vector2(pet.x,557),114.)
		var badger:=g.pose("palms",SIT,pet,177.+4.*sin(7.*t),-.23*(1.-sit),Lens.FEET,MIRROR)
		_embers(t,badger*Vector2(.39,.20),1.)
	# 风卷信纸，浪花獭判断落点、蹲身、跃起，再将信收进双爪。
	var launch:=g.beat(t,6.28,.20)
	var x:=648.+100.*leap-18.*launch
	var y:=556.-166.*arc
	g.ground(Vector2(x,555.),122.-39.*arc,.61-.24*arc)
	var caught:=Vector2.ZERO
	var reaching:=Transform2D.IDENTITY
	if t<6.30:
		g.pose("friends",Rect2(59,579,395,372),Vector2(x,y),
			177.-35.*launch+sin(t*5.)*3.,-.065*gust,Lens.FEET,MIRROR)
	elif t<7.78:
		var pose:=int(t>=6.96)
		var p:=g.pose("catch",OTTER[pose],Vector2(x,y),185.+26.*takeoff,
			-.10+.37*(leap-.42)-.16*land)
		caught=p*(Vector2(.935,.23) if pose==0 else Vector2(.926,.223))
		if pose==1: reaching=p
		var tail:=p*Vector2(.24,.19)
		if t>=7.23:
			var fan:=smoothstep(7.23,7.48,t)
			g.pose("drift",FOAM,tail,177.*fan+.5,.32-.69*fan,Vector2(.08,.95),MIRROR,Color(Color.WHITE,1.-land))
	else:
		var p:=g.pose("catch",OTTER[2],Vector2(x,y),199.-25.*g.beat(t,7.94,.14),-.03*sin(t*9.))
		caught=p*Vector2(.89,.424)
	var flight:=smoothstep(5.32,6.935,t)
	var flutter:=sin(flight*PI)
	var paper:=hand+Vector2(-30.,-27.+sin(t*11.)*4.)
	paper=paper.lerp(Vector2(803,164),flight)+Vector2(-102.*flutter,-66.*flutter)
	if t>=6.3:
		var grip:=smoothstep(6.41,6.96,t)
		var offset:=Vector2(24.,-23.) if t<7.78 else Vector2(29.,-18.)
		paper=paper.lerp(caught+offset,grip)
	var turn:=.2+.115*sin(t*9.)-.54*flutter+.16*land
	g.pose("drift",FOLDED,paper,79.+9.*arc,turn,Lens.CENTER,Vector2(1.,1.-.75*absf(sin(flight*TAU))*flutter))
	if reaching!=Transform2D.IDENTITY:
		# 信的下沿压到掌心，前爪扣在纸上。
		_overlap("catch",OTTER[1],reaching,Rect2(.843,.163,.152,.116))
	if t>=7.4: _spray(t)
	g.view()
	# 大朵前景水花先掠过镜头，随后切到护脸。
	var wipe:=smoothstep(8.19,8.76,t)
	if wipe>0.:
		g.pose("drift",FOAM,Vector2(1340.-1360.*wipe,920.-870.*wipe),
			570.+660.*wipe,-.72,Lens.CENTER,MIRROR,Color(Color.WHITE,.86))


func _spray(t: float) -> void:
	for i in 44:
		var q:=(t-7.4-.39*fmod(.618*i,1.))/(1.+.031*(i%10))
		if q<0. or q>1.24: continue
		var d:=fposmod(.37*i,1.)
		var p:=Vector2(689.-q*(412.+151.*d),251.+368.*q-(596.+284.*d)*q*(1.-q))
		p+=Vector2(29.*sin(i*14.+q),17.*cos(i*11.))
		var h:=5.+4.*(i%5)
		g.pose("drift",DEW,p,h,1.-q*1.4,Lens.CENTER,Vector2(1.1,.82),Color(Color.WHITE,.92))
		if i%6==0: g.glint(p,10.*sin(q*PI),SEA)

func _overlap(key: String, region: Rect2, pose: Transform2D, part: Rect2) -> void:
	g.c.draw_set_transform_matrix(g.cam*pose)
	g.c.draw_texture_rect_region(g.tex[key],part,Rect2(region.position+region.size*part.position,region.size*part.size))
	g.c.draw_set_transform_matrix(g.cam)


func _salt(t: float, who: int) -> void:
	if t>=12.38:
		_receive(t,who)
		return
	var duck:=g.beat(t,8.84,.26)
	var pour:=smoothstep(9.22,10.02,t)-smoothstep(10.63,11.45,t)
	var inspect:=smoothstep(9.21,9.95,t)-smoothstep(10.65,11.6,t)
	var take:=smoothstep(11.41,12.28,t)
	var focus:=Vector2(613,352).lerp(Vector2(893,306),inspect).lerp(Vector2(447,406),take)
	g.view(focus,1.+1.24*inspect+.52*take,Vector2(640,360))
	_square(t,Rect2(-86,-49,1420,799),Color("f8e5d2"))
	g.ground(Vector2(1002,535),115.)
	var officer:=g.pose("crew",CREW[1],Vector2(1000.,534.),434.+sin(t*6.)*3.,-.064*pour)
	var hand:=officer*Vector2(.119,.345)
	var tilt:=-.26-2.52*pour-.10*g.beat(t,10.17,.12)
	var bottle:=g.pose("drift",FLASK,hand-Vector2(37.,0.),124.,tilt,Vector2(.50,.47))
	# 拇指在玻璃前，瓶颈与砂粒运动共享同一个旋转枢轴。
	_overlap("crew",CREW[1],officer,Rect2(.025,.286,.161,.093))
	g.glint(bottle*Vector2(.23,.48),g.beat(t,9.9,.41)*6.,SEA)
	if t>9.85 and t<10.96:
		var q:=maxf(0.,t-10.2)
		var sand:=bottle*Vector2(.50,lerpf(.36,.062,smoothstep(9.87,10.2,t)))
		if q>0.:
			# 出瓶后砂粒保持 10.2 秒的起点，不再跟随手腕回转。
			var hold:=Vector2(1000.,534.)+(Vector2(.119,.345)-Lens.FEET)*Vector2(CREW[1].size.aspect(),1.)*(434.+sin(10.2*6.)*3.)
			hold=Vector2(1000.,534.)+(hold-Vector2(1000.,534.)).rotated(-.064)
			var rim:=Vector2(0.,-.408)*124.
			sand=hold-Vector2(37.,0.)+rim.rotated(-2.78-.10*g.beat(10.2,10.17,.12))+Vector2(-37.*q,990.*q*q+39.*q)
		g.c.draw_circle(sand,3.95,Color("7e432a"))
		g.c.draw_circle(sand+Vector2(-.4,-.71),2.85,Color("ffcc6a"))
		g.glint(sand,10.*g.beat(t,10.30,.22),Color("ffffcb"))
	g.ground(Vector2(289,548),145.)
	var palm:=Vector2.ZERO
	if t<9.53:
		var raised:=g.pose("stride",RUN[who*4+3],Vector2(284.-16.*duck,547.),429.-22.*duck,-.051*duck)
		palm=raised*Vector2(.872,.535)
	elif t<10.88:
		var src:=Rect2(141,15,292,487) if who==0 else Rect2(114,521,291,492)
		g.pose("family",src,Vector2(290,549),415.-57.*pour,-.016,Lens.FEET,MIRROR)
	else:
		var src:=Rect2(572,25,392,473) if who==0 else Rect2(555,532,412,481)
		var kneel:=g.pose("family",src,Vector2(318.+20.*take,550.),352.+4.*cos(5.*t),.04*take)
		palm=kneel*Vector2(.895,.56 if who==0 else .541)
	g.ground(Vector2(636.,555.),117.)
	var pet:=g.pose("catch",OTTER[2],Vector2(644.-34.*take,553.),218.+4.*cos(t*5.),
		.017+.126*take,Lens.FEET,MIRROR)
	var clutched:=pet*Vector2(.90,.443)
	var paper:=(clutched+Vector2(-8.,-23.)).lerp(palm+Vector2(2.,-20.),take)
	g.pose("drift",FOLDED,paper,85.,-.13+.19*take,Lens.CENTER)
	if t<9.49:
		for i in 23:
			var q:=(t-8.58)-.13*(i%4)
			if q<=0. or q>.60: continue
			var p:=Vector2(437.-q*450.+71.*cos(i*3.7),186.+fposmod(i*17.,113.)+710.*q*q-110.*q)
			g.pose("drift",DEW,p,8.+i%5*5.,-.45+q*3.,Lens.CENTER,Vector2.ONE,Color(Color.WHITE,1.-q*1.65))
		g.view()
		g.pose("drift",FOAM,Vector2(426.-2330.*(t-8.6),324.),935.,-.80,Lens.CENTER,MIRROR,Color(Color.WHITE,.65))


func _paving(t: float) -> void:
	g.view()
	g.c.draw_texture_rect_region(g.tex.plaza,Lens.SCREEN,Rect2(490.+t*5.,561.,661.,372.),Color("c49177"))
	g.c.draw_rect(Lens.SCREEN,Color("763327",.22))
	g.lit(Vector2(640,279),Vector2(1510,1000),Color("faca7b",.63))
	g.pose("drift",ROSE,Vector2(-31,172),344.,-.36+.03*sin(4.*t),Lens.CENTER)
	g.pose("drift",ROSE,Vector2(1320,480),441.,.07*sin(3.*t),Lens.CENTER,MIRROR)


func _receive(t: float, who: int) -> void:
	_paving(t)
	var bring:=smoothstep(12.38,13.37,t)
	var size:=255.+94.*bring
	var center:=Vector2(724.-84.*bring,274.+64.*bring)
	for side in [-1,1]:
		var grip:=center+Vector2(side*size*.62,size*.32+30.*(1.-bring))
		g.pose("palms",CUP[who],grip,574.,-.036*side,Vector2(.68,.32),Vector2(-side,1))
	g.pose("drift",FOLDED,center,size,-.15+.185*bring,Lens.CENTER)
	for i in 12:
		var p:=Vector2(.022+i*.004,.67-i*.038)*size
		var speck:=center+Vector2(-size*.708,0.)+p-Vector2(0,size*.5)
		g.glint(speck,g.beat(t,12.56+i*.052,.155)*(4.+i%4),SUN)


# 一次投影两半纸，用同样的二面角在页上投影风车，让中央折线始终吻合。
func _unfold(t: float, who: int) -> void:
	_paving(t)
	var open:=smoothstep(13.40,14.20,t)
	var flat:=g.beat(t,14.24,.135)
	var closer:=smoothstep(14.14,14.63,t)-smoothstep(14.87,15.68,t)
	var pull:=smoothstep(15.62,19.20,t)
	var w:=427.-31.*pull+3.*flat
	var h:=w*PAPER.size.y/PAPER.size.x
	var pos:=Vector2(640.,321.+10.*(1.-open)+7.*pull)
	var crease:=cos((1.-open)*1.16)
	var edge:=w*crease
	var lift:=sin((1.-open)*1.16)
	var lower:=h+lift*28.
	var center:=pos+Vector2(0.,lift*34.)
	var follow:=smoothstep(14.49,15.47,t)
	var origin:=pos+Vector2(237.-295.*follow,118.-123.*follow)*closer
	g.view(origin,1.+.65*closer,Vector2(640,345.-22.*open*(1.-closer)))
	g.lit(pos+Vector2(0,55),Vector2(edge*3.59,2.96*h),Color(SOOT,.82))
	for side in [-1,1]:
		var rim:=pos+Vector2(edge*side,-lift*29.)
		var a:=center-Vector2(0.,h)
		var b:=center+Vector2(0.,h)
		var d:=rim+Vector2(0.,lower)
		var e:=rim-Vector2(0.,lower)
		var half:=Rect2(PAPER.position+Vector2(PAPER.size.x*.5*(1 if side==1 else 0),0.),
			Vector2(PAPER.size.x*.5,PAPER.size.y))
		var shadow:=Color.WHITE.lerp(Color("a36e5d") if side==1 else Color("ffc875"),lift*.65)
		var corners:=PackedVector2Array([a,e,d,b] if side==1 else [e,a,b,d])
		_quad("leaflet",half,corners,shadow)
		# 取回信里同一枚风车，页中央的五瓣始终静止。
		var rotor:=152.-10.*pull
		var start:=center+Vector2(-.13*w*crease,-.04*h)
		var wheel:=Rect2(start-Vector2(rotor*crease,rotor),Vector2(2.*rotor*crease,2.*rotor))
		var r:=Rect2(MILL.position+Vector2(MILL.size.x*.5*(1 if side==1 else 0),0.),Vector2(MILL.size.x*.5,MILL.size.y))
		var rect:=Rect2(wheel.position+Vector2(wheel.size.x*.5*(1 if side==1 else 0),0.),Vector2(wheel.size.x*.5,wheel.size.y))
		g.c.draw_texture_rect_region(g.tex.tokens,Rect2(rect.position+Vector2(2,6),rect.size),r,Color(SOOT,.18))
		g.c.draw_texture_rect_region(g.tex.tokens,rect,r,shadow)
		var grip:=rim+Vector2(-side*31.,lower*.31+16.*sin(t*3.)*(1.-open))
		g.pose("palms",PINCH[who],grip,451.,.03*side,Vector2(.962,.145),Vector2(-side,1))
	if t>=14.20 and t<15.69:
		_drop(t,pos,w,h)
	if t>=15.62:
		_shadows(t)
	g.glint(pos+Vector2(w*.818,h*.494),9.*g.beat(t,15.88,.5),SUN)
	g.glint(pos+Vector2(-.135*w,-.042*h),10.*g.beat(t,16.49,.43),SUN)


func _quad(key: String, region: Rect2, pts: PackedVector2Array, tint: Color) -> void:
	var uv:=PackedVector2Array()
	for pt in [region.position,Vector2(region.end.x,region.position.y),region.end,Vector2(region.position.x,region.end.y)]:
		uv.append(pt/g.tex[key].get_size())
	g.c.draw_polygon(pts,PackedColorArray([tint]),uv,g.tex[key])


func _drop(t: float, center: Vector2, w: float, h: float) -> void:
	# 水珠中心重新采样纸纹，四周留出折射的亮缘。
	var q:=smoothstep(14.20,15.62,t)
	var p:=center+Vector2(w*(.70+.113*q),h*(.397+.456*q))
	var r:=(1.-smoothstep(15.2,15.69,t))*smoothstep(14.20,14.36,t)*54.
	if r<1.: return
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for j in 32:
		var v:=Vector2.from_angle(TAU*j/32.)*Vector2(r,.78*r)
		points.append(p+v)
		var spot:=(p-center+v*.62)/Vector2(2.*w,2.*h)+Lens.CENTER
		uv.append((PAPER.position+spot*PAPER.size)/g.tex.leaflet.get_size())
	g.lit(p+Vector2(3,6),Vector2(r*2.89,r*2.3),Color(SOOT,.51))
	g.c.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,g.tex.leaflet)
	g.pose("drift",DEW,p,r*1.71,0.,Lens.CENTER,Vector2.ONE,Color(Color.WHITE,.43))
	g.glint(p+Vector2(-.43,-.53)*r,r*.26,SEA)


func _shadows(t: float) -> void:
	for i in 3:
		var q:=smoothstep(15.65+i*.31,18.39+i*.28,t)
		var p:=Vector2(1560.-1830.*q,368.-156.*q+81.*i)
		var size:=199.-i*42.
		var reach:=Vector2(.58,-.32-.31*cos(19.*t+i))*size
		var col:=Color("462533",.147-.025*i)
		# 飞鸟从纸上掠过，双翼的投影以肩为轴收拢、展开。
		g.lit(p,Vector2(size*1.64,size*.76),Color(col,.09))
		for side in [-1.,1.]:
			var elbow:=p+reach*Vector2(side,1.)
			var wing:=elbow+Vector2(.42*side,.17+.19*sin(19.*t+i))*size
			g.strip([p,elbow,wing,elbow+Vector2(-.08*side,.113)*size,p+Vector2(0,.28)*size],col)
