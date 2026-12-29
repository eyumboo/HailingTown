extends "biology_ink.gd"
const Pair := preload("biology_pair.gd")
const Buds := preload("bud_ecology.gd")


## 足迹、觅食处、窝和群体位于身体下层。传递物只让发起方绘一次。
static func ground(c, a, actors: Dictionary, size: Vector2) -> void:
	var at: Vector2 = a.at.round()
	var home: Vector2 = a.nest
	var t: float = a.t
	var u: float = a.phase
	var dir := 1 if a.right else -1
	var wind := sin(t*3.6)
	if a.calling and actors.has(a.peer) and c.is_present(a.peer): Pair.exchange(c,a,actors[a.peer])
	if a.id=="ex14": Pair.warning(c,a,actors)
	if a.id.begins_with("bud"): Buds.draw(c,a,size)
	if a.pace>.13:
		if a.gait=="游":
			ripple(c,at,fposmod(t*1.07,1.0),size.x*.48+8)
		elif a.gait not in ["翼","爬"]:
			for i in 2:
				var age := fposmod(t*1.6+i*.5,1.0)
				var p := at+Vector2(-dir*(size.x*.29+12*age),3-6*sin(age*PI))
				pixel(c,p,Color(HONEY,a.pace*sin(PI*age)*.86),3 if a.gait=="重" else 2,2)
	match a.id:
		"reed","ex11":
			nest(c,home,8+roundi(5*smoothstep(.40,.66,u)),GOLD if a.id=="reed" else ROSE)
			if u>.61:
				stamp(c,home+Vector2(-6,-4),LEAFLET,LIME if a.id=="reed" else ROSE)
		"ex14":
			grass(c,home,16,wind)
		"ex50":
			oval(c,home,14,5,BARK)
			oval(c,home+Vector2.UP,10,3,INK)
			for j in 3: stamp(c,home+Vector2(j*6-7,2-4*(j%2)),GRAIN,GOLD,BARK,HONEY,1 if j==1 else -1)
		"ember":
			for j in 4:
				var p := home+Vector2(j*7-10,1-j%2*2)
				stamp(c,p,ROCK,Color("8f5e58"),BARK,ROSE)
				pixel(c,p+Vector2(-2,wind*2),GOLD,4,2)
			for j in 7:
				var v := fposmod(t*(.72+.03*j)+.34*j,1.0)
				var p := home+Vector2(9*sin(5*v+j)+v*11,-v*(18+9*sin(j)+12*a.approach))
				pixel(c,p,Color(ROSE,1-v),3,5)
				pixel(c,p,Color(HONEY,1-v),2,3)
		"ex02":
			for i in range(-1,2):
				var root := home+Vector2(i*17,5+absi(i)*4)
				var sprout := smoothstep(.49,.68,u-i*.032)*(1-smoothstep(.88,1,u))
				oval(c,root,5,2,SHADE)
				if sprout>.05:
					var tip := root+Vector2(wind*1.8,-(12-absi(i)*3)*sprout)
					stroke(c,root,tip,LEAF,2)
					for k in [-1,1]:
						leaf(c,tip,tip+Vector2(7*k,-5)*sprout,2.6,ROSE if k==1 else GOLD,BARK)
		"bay03":
			var g := smoothstep(.44,.64,u)*(1-smoothstep(.88,1,u))
			var s := home+Vector2(12,3)
			oval(c,s,12,4,BARK)
			oval(c,s+Vector2.UP*2,8,2,Color("b27e44"))
			if g>.06:
				var bud := s+Vector2(2*wind,-23*g)
				stroke(c,s,bud,LEAF,3)
				for j in [-1,1]:
					var base := s.lerp(bud,.34 if j==1 else .51)
					leaf(c,base,base+Vector2(j*11,-6)*g,3.8,LIME)
				if g>.68:
					for i in 5:
						var blossom := bud+Vector2.from_angle(i*TAU/5+wind*.2)*6*g
						oval(c,blossom,4,4,Color("ffbde3"))
					oval(c,bud,4,4,GOLD)
					fleck(c,bud,HONEY)
		"ray","ex18","ex16":
			_school(c,a)
		"ex42":
			# 纺锤固定在巢边枝条下，虫与丝线相遇时从线前经过。
			var root := home+Vector2(45,0)
			var high := root+Vector2(3,-29)
			var tip := at+Vector2(dir*size.x*.32,-size.y*.49)
			stroke(c,root,high,LEAF,3)
			leaf(c,root+Vector2.UP*12,high+Vector2.RIGHT*11,4,LIME)
			stroke(c,high,tip,Color(INK,.65),2.5)
			stroke(c,high,tip,FROST,1)
			var rows := 2+floori(5*smoothstep(.13,.79,u))
			for i in range(1,rows):
				var f := fposmod(u+i/6.0,1.0)
				arc(c,high+Vector2.DOWN*(6+i*2),3+4*sin(PI*i/7),4,0,TAU,Color(MINT,.45+.54*f))
			fleck(c,tip.lerp(high,fposmod(t*.55,1.0)),FROST,2)
		"ex26","sky05":
			if a.fold>.04:
				for j in [-1,1]:
					leaf(c,at+Vector2(j*7,0),at+Vector2(j*19,(-size.y-5)*a.fold),6*a.fold,LIME)
		"bay05":
			var g := smoothstep(.23,.72,u)*(1-smoothstep(.89,1,u))
			for j in 5:
				var p := home+Vector2(7*j-13,5-9*sin(PI*j/4)*g)
				oval(c,p,7,4,BARK)
				oval(c,p+Vector2.UP,6,3,Color("efb66c"))
				pixel(c,p+Vector2(-3,-3),HONEY,5,1)
		"bay09":
			oval(c,at,18+11*a.fold,6+3*a.fold,Color("302849aa"))
			for i in 4:
				var spot: Vector2 = at+Vector2.from_angle(i*1.96+t*.5)*Vector2(26,10)*a.fold
				oval(c,spot,6,3,Color("553976a8"))
		"sky07":
			for i in [-1,1]:
				var root := home+Vector2(24*i,4)
				var tip := root+Vector2(4*i,-17)
				leaf(c,root,tip,6,GEM,SEA)
				stroke(c,root,root+Vector2(9*i,-8),SKY,3)
				if u>.43 and u<.6: fleck(c,tip,HONEY,4)
		"sky15":
			var g := smoothstep(.11,.23,u)*(1-smoothstep(.81,.94,u))
			for j in 5:
				var axis := -PI*.5+(j-2)*.61
				var root := at+Vector2(0,-14)
				var p := root+Vector2.from_angle(axis)*(9+25*g)
				stroke(c,root,p,Color(SUN[j],g*.8),2)
				if g>.4:
					leaf(c,p,p+Vector2.from_angle(axis)*10,3.8,SUN[j],SEA)
					fleck(c,p,SUN[j],2)


static func _school(c, a) -> void:
	var spread: float = a.approach
	var t: float = a.t
	var home: Vector2 = a.at
	if a.id=="ex16":
		for i in 4:
			var k := -1.0 if i%2==0 else 1.0
			var v := t*1.95+i*1.5
			var target := home+Vector2(k*(21+floorf(i*.5)*14+12*spread)+6*sin(v),-22-floorf(i*.5)*13+8*cos(v)-13*spread)
			bird(c,target,sin(t*12+i),1 if cos(v)>0 else -1)
		return
	if a.id=="ex18":
		var beat := fposmod(t*.56,1.0)
		ripple(c,home,beat,38,GOLD)
		for j in 5:
			var v := t*1.33+j*TAU/5
			var pulse := maxf(0.0,1-absf(beat-.5)*5)
			var p := home+Vector2(cos(v),.48*sin(v))*(26+12*spread+6*pulse)
			var tail := Vector2(sin(v)*8,-cos(v)*5+sin(12*t+j)*2)
			stroke(c,p,p+tail,SEA,2)
			oval(c,p,4,3,INK)
			oval(c,p,2,2,GOLD if pulse>.45 else GEM)
			if pulse>.55: fleck(c,p,HONEY,3)
		return
	for j in 5:
		var v := t*1.62+j*.62
		var s := -1.0 if j%2 else 1.0
		var p: Vector2 = home+Vector2(43*sin(v),s*(4+3*j+14*spread)+6*cos(v))-a.bearing*spread*12
		fish(c,p,1 if cos(v)>0 else -1,PEACH if j%2==0 else MINT,t)
		if j==0: ripple(c,p,fposmod(t*1.4,1),11)


static func _cover(c, a, at: Vector2, size: Vector2) -> void:
	var amount: float = a.fold
	if amount<.03: return
	var t: float = a.t
	for i in range(-2,3):
		var base := at+Vector2(i*6,1)
		var tip := base+Vector2(i*(6-8*amount)+2*sin(t*2+i),-size.y*amount*(.27+.17*absi(i)))
		match a.id:
			"sky05":
				leaf(c,base,tip,5.6,Color("fff3eb") if i%2 else Color("ffb2da"),Color("b65b89"))
				if i==0: oval(c,tip,3,3,GOLD)
			"ex26":
				leaf(c,base,tip,4.5,LIME,Color("215c3e"))
				stroke(c,base,base.lerp(tip,.54),LEAF,2)
			"bay09":
				stamp(c,base.lerp(tip,.52),ROCK,Color("77658d"),INK,Color("cfadd3"))
				if i*signf(a.bearing.x)<0: bubble(c,tip+Vector2.UP*(5+4*sin(t*3+i)),2.4,amount*.9)
			"ex01": leaf(c,base,tip,3.6,GOLD,Color("99602d"))
			"lamp": pixel(c,base.lerp(tip,.5),MINT)


static func _hunter(c, a, at: Vector2, mouth: Vector2, dir: int) -> void:
	var u: float = a.phase
	var t: float = a.t
	var out := fposmod(u+.57,1.0)
	var reach := 17+19*sin(out*PI)
	var p := mouth+Vector2(dir*reach,7*cos(t*6)-4)
	if a.id=="ex29":
		# 枕尾貂在落叶贴地时扑住它，松开爪后再被尾风卷起。
		p = at+Vector2(dir*(31+13*sin(out*TAU)),-4-38*pow(sin(out*PI),2))
		mouth = at+Vector2(dir*11,-4)
	elif a.id=="ex17":
		p.y-=10+7*cos(3*t)
		p.x+=7*sin(2*t)
	p = p.lerp(mouth,smoothstep(.25,.41,u)*(1-smoothstep(.62,.85,u)))
	var caught := u>=.41 and u<.62
	if not caught:
		match a.id:
			"ex07":
				stroke(c,p-Vector2(4,0),p+Vector2(5,0),INK,3)
				for k in [-1,1]:
					stroke(c,p,p+Vector2(k*5,-4-3*sin(t*27)),MINT,3)
				pixel(c,p+Vector2(dir*4,-1),ROSE)
			"ex17":
				stamp(c,p,GRAIN,GOLD)
				stroke(c,p+Vector2.UP*4,p+Vector2.UP*10,FROST)
				arc(c,p+Vector2.UP*7,6,4,PI,TAU,FROST)
			"ex29":
				stamp(c,p,LEAFLET,ROSE)
				var trail := p+Vector2(0,8)
				arc(c,trail,13,4,.5,2.8,MINT)
	petals(c,mouth,19,(u-.41)*8,MINT if a.id=="ex07" else GOLD)
	if a.id=="ex07": ripple(c,at,clampf((u-.5)/.32,0,1),33)


static func front(c, a, origin: Vector2, size: Vector2) -> void:
	var at: Vector2 = a.at.round()
	var u: float = a.phase
	var t: float = a.t
	var dir := 1 if a.right else -1
	var mouth := origin+Vector2(dir*size.x*.39,-size.y*.56)
	var edge := at+Vector2(dir*size.x*.43,-2)
	var crest := origin+Vector2(0,-size.y)
	var home: Vector2 = a.nest
	var nudge := sin(t*5)
	if a.alert: petals(c,crest+Vector2.UP*4,13,(t-a.noticed)*2.4,HONEY,4)
	if a.fold>.0: _cover(c,a,at,size)
	match a.id:
		"oat":
			var stem := edge+Vector2(6*dir,2)
			for j in [-1,1]:
				var tip := stem+Vector2(6*j+3*nudge,-18+6*sin(t*4))
				stroke(c,stem,tip,LEAF,2)
				stamp(c,tip,GRAIN,GOLD,BARK,HONEY,j)
			petals(c,mouth,15,(u-.25)*6,HONEY)
		"ex50":
			if u>.49 or a.peer.is_empty():
				var f := smoothstep(.59,.81,u)
				var paws := mouth+Vector2(dir*3,6)
				stamp(c,paws.lerp(home,f)+Vector2.UP*9*sin(PI*f),GRAIN,GOLD)
				if f<.4: petals(c,paws,10,fposmod(t*2.2,1),HONEY,3)
		"ex14":
			if a.alarm>=0 and a.alarm<2.3:
				for i in 3:
					var v: float = fposmod(a.alarm*1.4+i/3.0,1.0)
					arc(c,crest+Vector2.UP*2,6+15*v,5+8*v,3.61,5.85,Color(HONEY,1-v),2)
		"ex01":
			var hug := (mouth+Vector2(0,5)).lerp(at+Vector2(0,-9),.76*a.fold)
			stamp(c,hug,FRUIT,ROSE,BARK,HONEY,dir)
			leaf(c,hug+Vector2.UP*4,hug+Vector2(dir*6,-9),2,LIME)
		"lamp":
			var g := sin(t*2.2)*.5+.5
			if a.alarm>0 and a.alarm<1.7: g = .5+.5*sin(a.alarm*14)
			var center := origin+Vector2(-dir*size.x*.18,-size.y*.56)
			c.draw_circle(center.round(),9+9*g,Color(MINT,.1+.17*g))
			fleck(c,center,MINT,3+roundi(g*4))
			for i in 3:
				fleck(c,center+Vector2.from_angle(t+i*TAU/3)*20,Color(HONEY,.4+.5*g),2)
		"reed","ex11":
			if u>.15 and u<.71:
				var f := smoothstep(.45,.66,u)
				var p := mouth.lerp(home,f)+Vector2.UP*12*sin(PI*f)
				var w := Vector2(dir*11,4*nudge)
				stroke(c,p-w*.2,p+w,BARK,3)
				stroke(c,p-w*.2,p+w,GOLD,1)
				if a.id=="reed": leaf(c,p,p+w+Vector2.UP*6,2.5,LIME)
				else: stamp(c,p+w,LEAFLET,ROSE)
			petals(c,home,17,(u-.65)*8,HONEY,4)
		"spark","ex39":
			var axis: float = a.bearing.angle() if a.alert else t*1.35
			var radius := 24+4*nudge
			for j in 9:
				var theta := axis+j*TAU/9
				var d := Vector2(cos(theta),sin(theta)*.4)
				var p := at+d*radius
				if a.id=="spark":
					p = p.lerp(origin-Vector2(0,6),.68*smoothstep(1,14,at.y-origin.y))
				stroke(c,p,p+d*6,INK,3)
				pixel(c,p,ROSE if j in [0,1] else GEM)
			if a.id=="ex39":
				var pointer := Vector2(cos(axis),sin(axis)*.48)
				stroke(c,at+pointer*12,at+pointer*27,INK,4)
				stroke(c,at+pointer*12,at+pointer*27,ROSE,2)
				fleck(c,at+pointer*27,HONEY)
			elif at.y-origin.y>10: bolt(c,edge,origin,t)
		"ember":
			var f := smoothstep(.22,.4,u)
			if u<.44:
				var p := mouth.lerp(home,f)+Vector2.UP*12*sin(PI*f)
				stamp(c,p,ROCK,ROSE,BARK,GOLD)
			petals(c,home,25,(u-.40)*6,GOLD)
		"ex02":
			var tail := origin+Vector2(-dir*size.x*.34,-size.y*.69)
			for i in range(-1,2):
				var f := (u-i*.032-.25)/.23
				var root := home+Vector2(i*17,5+absi(i)*4)
				if f>=0 and f<1:
					var p := tail.lerp(root,f)+Vector2(0,-sin(PI*f)*23)
					oval(c,p,4,4,BARK)
					oval(c,p+Vector2.UP,3,3,ROSE)
					pixel(c,p+Vector2(-2,-2),HONEY)
				petals(c,root,12,(f-1)*2.3,GOLD,4)
		"bay03":
			if u<.46:
				var f := smoothstep(.18,.44,u)
				var p := mouth.lerp(home+Vector2(12,0),f)+Vector2.UP*sin(PI*f)*24
				stamp(c,p,DROP,LIME)
			if u>.52 and u<.82:
				for j in 3:
					var drop := fposmod(u*6+j*.33,1.0)
					var p := mouth.lerp(home+Vector2(12,-3),drop)+Vector2.UP*13*sin(drop*PI)
					pixel(c,p,GEM,2,4)
					pixel(c,p,FROST,1,2)
			petals(c,home+Vector2(12,0),15,(u-.43)*8,LIME)
		"crag","ex10":
			var p := edge+Vector2(dir*5,-9)
			var hit := .25 if a.id=="crag" else .565
			if u<hit or a.peer.is_empty(): stamp(c,p,ROCK,GEM if a.id=="ex10" else GOLD,SEA)
			if absf(u-hit)<.08: arc(c,p,14,11,-1.2 if dir>0 else 1.94,1.2 if dir>0 else 4.34,ROSE,3)
			ripple(c,at,fposmod(u*3,1),18)
		"tide","ex06":
			for j in 3:
				var f := fposmod(t*.7+j*.31,1.0)
				bubble(c,mouth+Vector2(dir*(6+f*9),-f*19+5*sin(t*4+j)),2+3*f,1-f*f)
			if a.id=="ex06":
				for j in [-1,1]:
					var p := mouth+Vector2(9*dir,j*8)
					stroke(c,p,p+Vector2(10*dir,4*nudge),HONEY)
		"ex07","ex17","ex29": _hunter(c,a,at,mouth,dir)
		"ex25","bay02":
			var jet: bool = a.id=="bay02"
			var f := fposmod(u*(4 if not jet or a.bright else 2),1.0)
			var h := 4+(4*f*(1-f))*(29 if jet and a.bright else 20)
			var p := crest+Vector2(6*nudge,-h)
			if jet:
				var base := crest+Vector2(0,6)
				stroke(c,base,p,SEA,5)
				stroke(c,base,p,MINT,3)
				petals(c,p,13,f,GEM,5)
			stamp(c,p,SHELL,PEACH if jet else ROSE)
			ripple(c,at,f,19)
		"ex04":
			for k in [-1,1]:
				var p := crest+Vector2(k*16,6)
				arc(c,p,8+3*nudge,7,.1,3.14,GOLD,2)
				if a.peer.is_empty(): stamp(c,p+Vector2(k*5,nudge*8),LEAFLET,ROSE)
		"ex19":
			for i in 2:
				var p := mouth+Vector2(dir*2,i*(5+2*sin(t*8))+3)
				stamp(c,p,ROCK,GOLD if i==0 else PEACH)
			petals(c,mouth,19,fposmod(u*5,1),HONEY,4)
		"ex31":
			var p := edge+Vector2(6*dir,0)
			var n := 1+floori(u*4)%3
			for j in n: stamp(c,p+Vector2(j*2,-j*5),ROCK,GEM,SEA)
			ripple(c,p,fposmod(u*3,1),17)
		"bay05":
			var p := edge.lerp(home,smoothstep(.26,.7,u))
			stamp(c,p,ROCK,GOLD,BARK)
			petals(c,p,14,fposmod(u*6,1),HONEY,4)
		"sky07":
			if u>.16 and u<.63:
				for j in [-1,1]:
					var tip := home+Vector2(28*j,-13)
					if u>.35: bolt(c,mouth,tip,t)
					else: fleck(c,mouth+Vector2.from_angle(t*8+j)*10,GOLD,3)
				petals(c,mouth,19,(u-.36)*4,HONEY)
		"sky15","sky16":
			var center := origin+Vector2(0,-size.y*.76)
			var g := sin(PI*u)
			if a.id=="sky15":
				arc(c,center,15+g*4,15+g*4,3.1,TAU,HONEY,2)
				fleck(c,center+Vector2.from_angle(PI+PI*u)*(15+g*4),HONEY,5)
			else:
				for k in [-1,1]:
					var p := center+Vector2(k*9,-8)
					leaf(c,p,p+Vector2(k*6,-10),4,GEM,SEA)
					fleck(c,p+Vector2(k*6,-10),FROST,2+roundi(3*g))
		"sky19":
			var swell := smoothstep(.12,.32,u)*(1-smoothstep(.38,.48,u))
			var throat := mouth+Vector2(-dir*2,3+2*swell)
			oval(c,throat,4+5*swell,4+5*swell,BARK)
			oval(c,throat+Vector2.UP,3+5*swell,3+5*swell,Color("dd4850"))
			oval(c,throat+Vector2(dir,-2),2+4*swell,2+3*swell,ROSE)
			pixel(c,throat+Vector2(dir*2-1,-3),HONEY,3,1)
			if u>.33: Pair._signal(c,mouth,mouth+Vector2(dir*61,-11),(u-.33)*2.5,FROST)
