extends RefCounted
## 海底轨道机库。地图与对战共用同一套原画关节，运行时不改动素材。
const Body:=preload("res://art/beetle/rail_body.gd")
const INTRO_SECONDS:=2.6
const BOX:=Rect2(803,193,454,250)
const FOOT:=Vector2(1029,440)
const ROOMS:={"ridge_scout":"rust","ridge_guard":"dock","ridge_elite":"works"}
const ZONES:={"yard":"废弃货运站","rust":"锈轨峡谷","loft":"风鸣栈桥","mine":"赤铜矿场","dock":"沉船坞","cold":"霜晶洞窟","works":"地下维修区","hangar":"海底轨道机库"}


static func exhibit(c:CanvasItem, box:Rect2, clock:float) -> void:
	Body.paint(c,box,clock)


static func anchor(part:int) -> Vector2:
	return Body.point(BOX,clampi(part,0,2))


static func is_boss(snapshot:Dictionary) -> bool:
	return not snapshot.get("beetle",{}).is_empty()


static func intro(c, p:float) -> void:
	var tex:=Body.texture()
	if not tex: return
	var t:=p*INTRO_SECONDS
	var heat:=Color("ff9054") if c.state.hard else Color("7dfff8")
	# 从复眼切入，第二格拉开至整张原画。
	var reveal:=smoothstep(.31,.79,p)
	var size:=Vector2(1280,720)*(2.24-1.24*reveal)
	var pos:=Vector2(640,360)-size*Vector2(.37+.13*reveal,.604-.104*reveal)
	c.draw_texture_rect(tex,Rect2(pos.round(),size.round()),false,Color("344775").lerp(Color.WHITE,smoothstep(0,.22,p)))
	if p<.47:
		var lift:=smoothstep(.0,.16,p)*121+smoothstep(.28,.47,p)*351
		for d in [-1,1]:
			var a:=Vector2(-5,421+d*lift)
			var b:=Vector2(1285,298+d*lift)
			c.draw_colored_polygon(PackedVector2Array([a,b,b+Vector2(0,540*d),a+Vector2(0,540*d)]),Color("091328"))
			c.draw_line(a,b,heat,5)
		Body.arc(c,Vector2(495,390),Vector2(816,322),t,Color(heat,sin(p*PI/.47)),3)
	else:
		var drop:=smoothstep(.47,.6,p)
		var x:=248.0-22*(1-drop)
		c.plaque(Rect2(x-218,618,436,88),Color("0d1835ed"),10)
		c.draw_line(Vector2(x-206,619),Vector2(x+206,619),heat,4)
		c.caption("锈潮群山    /    海底轨道机库",Vector2(x,640),18,heat)
		c.caption("磁轨天牛",Vector2(x-39,678),36,c.WHITE,c.title_face)
		c.caption("Lv.20" if c.state.hard else "Lv.17",Vector2(x+105,681),22,heat)
	c.panel(Rect2(1056,641,193,51),Color("091328dd"),heat,false)
	c.key_hint("Space","跳过",Vector2(1152,666),c.WHITE)


const GOLD:=Color("ffcb70")
const ALERT:=Color("ff8151")
const ARC:=Color("67fff8")
const DARK:=Color("111630")


static func _spark(c:CanvasItem,origin:Vector2,clock:float,tint:Color,shatter:bool) -> void:
	if clock<=0 or clock>=1: return
	for i in 25:
		var d:=Vector2.from_angle(i*2.4)
		var travel:=d*(33+(i*43)%93)*clock
		var p:=(origin+travel+Vector2.DOWN*clock*(98*clock-46)).round()
		var shade:=Color(tint if i%3 else Color.WHITE,1-clock)
		c.draw_line(p,(p-travel*.14).round(),shade,1.9+(i%3))
		if shatter and i%2: c.draw_rect(Rect2(p,Vector2(4,4)),shade)


static func draw(c, t:float, clock:float) -> Vector2:
	var state:Dictionary=c._field_state()
	var info:Dictionary=state.beetle
	var e:Dictionary=c.runner.event
	var attacking:bool=c.runner.phase=="action" and e.kind=="attack"
	var taking:bool=attacking and e.side==0
	var own:bool=attacking and e.side==1
	var action:bool=own and e.name=="磁轨冲锋"
	var hot:bool=info.overload
	var charging:bool=state.charging or (action and t<c.IMPACT)
	var horns:=int(state.parts[1].hp>0)+2*int(state.parts[2].hp>0)
	var box:=BOX
	var f:=clampf((t-c.IMPACT)/(1-c.IMPACT),0,1)
	var p:=0.0
	var tint:=Color.WHITE
	var split:=-1
	var plates:=1.0 if info.armor>0 else 0.0
	var hue:=ALERT if hot else (GOLD if charging else ARC)
	if taking and t>=c.IMPACT:
		if e.get("broken_part",0)>0: split=e.broken_part-1
		if e.damage>0 or e.get("magnet_absorbed",0)>0:
			box.position+=Vector2(17*sin(f*PI*2)*(1-f),-6*sin(f*PI)).round()
			tint=Color(2.22,1.82,1.44).lerp(Color.WHITE,smoothstep(0,.2,f))
		if e.ko:
			tint.a=1-smoothstep(.22,.85,f)
			box.position.y+=roundf((1-tint.a)*37)
		elif c.runner.before.beetle.armor>0 and info.armor==0:
			plates=1-smoothstep(0,.31,f)
			_spark(c,anchor(0)-Vector2(0,55),f,GOLD,true)
	if own:
		if action:
			p=smoothstep(.13,c.IMPACT,t)-smoothstep(.51,.97,t)
			box.position+=Vector2(21*sin(PI*minf(t/.16,1))-412*p,9*p).round()
		elif e.name=="失衡空转":
			box.position.y+=roundf(9*absf(sin(PI*t*4)))
		else:
			var jump:=smoothstep(.05,.29,t)-smoothstep(.3,.45,t)
			box.position+=Vector2(-23*sin(t*PI),-29*jump).round()
	if state.parts[0].hp==0 and not attacking: tint.a=0
	var center:=box.get_center()
	var ground:=Vector2(center.x,441)
	for i in range(5,-1,-1):
		var radius:=i*7.5+154.0
		c.draw_line(ground+Vector2(-radius,i*2-5),ground+Vector2(radius,i*2-5),Color("151031",.63*tint.a),3)
	if charging or p>.01:
		for i in 2:
			var y:=436+i*10
			c.draw_line(Vector2(198,y),Vector2(1280,y),Color(hue,.25),8)
			c.draw_line(Vector2(198,y),Vector2(1280,y),Color(hue,.84),2)
			for j in 8:
				var x:=1202-fposmod(230*clock+j*125,949)
				c.draw_line(Vector2(x,y),Vector2(x+34,y),Color.WHITE,3)
	if p>.03 and not c.tools.prefs.simple:
		for j in 28:
			var x:=center.x+22+fposmod(277*t+j*25,312)
			var y:=239+fmod(j*39,185)
			c.draw_line(Vector2(x,y),Vector2(x+157*p,y),Color(GOLD if j%2 else ARC,.67*p),2.0+j%3)
	Body.paint(c,box,clock,horns,plates,p,hot,charging,tint,split,f)
	if plates>0 and not own:
		for k in 3:
			var angle:=clock*1.75+TAU*k/3
			var glow:=.55+.31*sin(clock*3+k)
			c.draw_arc(anchor(0),44+3*k,angle,angle+.76,11,Color(ARC,glow*plates*tint.a),2)
	if split>=0: _spark(c,anchor(split+1),f,GOLD,true)
	if taking and t>=c.IMPACT and e.get("magnet_absorbed",0)>0:
		for i in 3:
			var life:=f*1.8-i*.14
			if life<0 or life>1: continue
			c.draw_arc(anchor(0),18+74*life,.63*PI,1.38*PI,17,Color(ARC,1-life),3+2*i)
	if state.parts[0].hp>0 and c.runner.phase=="choice" and c.tools.page.is_empty():
		var at:=anchor(state.part)
		var r:=26+1.6*sin(clock*5.0)
		for i in 4:
			var angle:=i*PI*.5
			c.draw_arc(at,r,angle+.27,angle+1.29,5,DARK,6)
			c.draw_arc(at,r,angle+.27,angle+1.29,5,GOLD if state.part else ARC,2.7)
	# 攻击源固定在眼部，角、身、地面效果随前冲位移。
	return center+Vector2(-56,32)


static func strike(c,origin:Vector2,target:Vector2,t:float,clock:float) -> void:
	var power:=smoothstep(.05,c.IMPACT,t)-smoothstep(c.IMPACT,.79,t)
	var attack:String=c.runner.event.name
	var dest:=origin.lerp(target,smoothstep(.16,c.IMPACT,t))
	var tint:=ALERT if c._field_state().beetle.overload else GOLD
	if power>.025 and attack!="失衡空转":
		if attack=="裂枕重踏":
			for i in 8:
				var x:=lerpf(origin.x,dest.x,float(i)/7)
				var y:=445+8*sin(i*1.83)
				c.draw_line(Vector2(x-26,y),Vector2(x+7,y-28*power),Color(tint,power),6)
		else:
			Body.arc(c,origin,dest,clock,Color(tint,power),3)
			Body.arc(c,origin-Vector2(35,54),dest,clock-1,Color(ARC,power),1.5)
	if t>=c.IMPACT: _spark(c,target,(t-c.IMPACT)/(1-c.IMPACT),tint,false)


static func announcement(c,e:Dictionary) -> void:
	var note:=""
	var color:=GOLD
	if e.has("broken_part"):
		note=c.state.parts[e.broken_part].name+"折断"
		if e.get("interrupted",false): note+=" · 冲锋中断"
	if c.state.stage!=c.runner.before.stage:
		if not note.is_empty(): note+=" · "
		note+="余电过载" if c.state.beetle.overload else "磁极反转"
		color=ALERT if c.state.beetle.overload else ARC
	if note.is_empty() and c.state.charging and not c.runner.before.charging:
		note="蓄轨 · 下一击冲锋"
		color=ALERT
	if note.is_empty() and e.get("magnet_absorbed",0)>0:
		note="磁甲吸附 %d"%e.magnet_absorbed
		color=ARC
	if not note.is_empty():
		var width:=clampf(c.heavy.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+45,191,385)
		c.plaque(Rect2(640-width*.5,242,width,43),DARK,8)
		c.caption(note,Vector2(640,263),19,color)
