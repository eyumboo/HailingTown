extends RefCounted
## 山线战场。天空、水面与机库按 4 像素阶梯分层，所有灯光、云和机件共用战场时钟。
const INK:=Color("101931")
const NAVY:=Color("1d2749")
const PLATE:=Color("384063")
const RUST:=Color("a8573e")
const BRASS:=Color("ffb661")
const LAMP:=Color("fff1b1")
const GREEN:=Color("67f6e5")
const BLUE:=Color("298bb9")
const SKY:={
	"yard":["385b94","9cdaec","e1f5e6","619096","38566c","ffcc78"],
	"rust":["984359","f38554","ffe99e","b76554","763e48","ffd765"],
	"loft":["4068b8","6cceea","f1fff4","81b4cb","456b8d","ffdd87"],
	"mine":["692f4b","ba6046","ffb767","873e46","482839","f3a95c"],
	"dock":["1a3966","417f9b","efab8e","355b78","243958","ff9251"],
	"cold":["16193f","274a8e","42dbec","2273a2","1e356c","a5fbff"],
	"works":["161a2c","412945","dc6f46","794547","3b293d","ff9446"],
	"hangar":["181639","252853","443870","262850","181937","4bfafa"]}
const METAL:=[Color("323754"),Color("464667"),Color("393e63"),Color("343556")]


static func _r(c:CanvasItem,x:float,y:float,w:float,h:float,color:Color) -> void:
	c.draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(h)),color)


static func _quad(c:CanvasItem,a:Vector2,b:Vector2,d:Vector2,e:Vector2,col:Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([a.round(),b.round(),d.round(),e.round()]),col)


static func _gradient(c:CanvasItem,top:Color,bottom:Color,y:int,h:int,step:=8) -> void:
	for dy in range(0,h,step):
		_r(c,-20,y+dy,1320,step,top.lerp(bottom,float(dy)/h))


static func _bolt(c:CanvasItem,x:float,y:float,col:Color) -> void:
	_r(c,x-3,y-3,7,8,INK)
	_r(c,x-2,y-3,5,5,col)
	_r(c,x-2,y-3,3,2,LAMP)


static func _light(c:CanvasItem,x:float,y:float,col:Color,energy:float,small:=false) -> void:
	var k:=.5 if small else 1.0
	var p:=Vector2(x,y).round()
	for i in 4:
		c.draw_circle(p,(11+13*i)*k,Color(col,(.18-.043*i)*energy))
	_r(c,x-10*k,y-13*k,20*k,25*k,INK)
	_r(c,x-8*k,y-10*k,16*k,19*k,col)
	_r(c,x-6*k,y-7*k,10*k,14*k,LAMP)
	_r(c,x-14*k,y-14*k,28*k,4*k,PLATE)
	_r(c,x-12*k,y-15*k,24*k,2*k,BRASS)


static func _girder(c:CanvasItem,x:int,y:int,n:int,paint:Color) -> void:
	for i in n:
		var at:=x+i*52
		var a:=Vector2(at,y+25*(i%2))
		var b:=Vector2(at+52,y+25*(1-i%2))
		c.draw_line(a,b,INK,11)
		c.draw_line(a,b,paint,6)
		_r(c,at-3,y,6,26,INK)
		_r(c,at-2,y,3,26,paint)
	for k in [y,y+25]:
		_r(c,x,k-4,n*52+2,10,INK)
		_r(c,x,k-3,n*52,5,paint)
		_r(c,x,k-3,n*52,2,paint.lightened(.24))
		for i in n: _r(c,x+5+52*i,k,4,3,INK)


static func _column(c:CanvasItem,x:int,light:Color) -> void:
	_r(c,x-20,35,40,362,INK)
	_r(c,x-13,45,26,340,NAVY)
	_r(c,x-10,45,5,340,PLATE)
	for y in [78,170,286,356]:
		_r(c,x-21,y,42,15,INK)
		_r(c,x-20,y+1,40,5,PLATE)
		_bolt(c,x-11,y+5,light)
		_bolt(c,x+11,y+5,light)
	for i in 4: _r(c,x-8,211+i*7,16,4,Color(light,.78-.13*i))


static func _skyline(c:CanvasItem,zone:String,pal:Array,t:float) -> void:
	_gradient(c,pal[0],pal[1],0,246)
	_gradient(c,pal[1],pal[2],246,166,4)
	if zone not in ["cold","works","mine","hangar"]:
		c.draw_circle(Vector2(710,239),63,Color(pal[2],.18))
		c.draw_circle(Vector2(710,239),47,Color(pal[2],.27))
		c.draw_circle(Vector2(710,239),34,Color("fff3ca"))
		for k in 18:
			var origin:=fposmod(137*k+t*(5+k%3),1540)-160
			var y:=171+(k*33)%136
			for j in 4:
				var width:=31+(k*47+j*57)%101
				_r(c,origin-16*j,y+j*5,width,5,Color(pal[2],.36))
	# 远近错开的山峰，边缘以方格咬合。
	for layer in 2:
		var tint:Color=pal[3+layer]
		for i in range(-2,162):
			var noise:=sin(i*.116+layer*1.8)*.64+sin(i*.387+layer)*.28+sin(i*1.17)*.08
			var ridge:=309+layer*48+noise*56
			if zone=="rust" or zone=="mine": ridge=250+layer*56+clampf(noise*208,-52,71)
			if zone=="loft": ridge+=36
			if zone=="dock": ridge+=33
			var y:=mini(396,roundi(ridge/6)*6)
			_r(c,i*8,y,8,408-y,tint)
			if i%3==0 or y<288: _r(c,i*8,y,8,int(1+absf(noise)*4)*4,tint.lightened(.09))
			if zone in ["rust","mine"]:
				var shadow:=Color(INK,.12 if i%7 else .25)
				_r(c,i*8,y+16,8,402-y,shadow)
				for j in 4:
					if y+26+j*23<388: _r(c,i*8,y+22+j*23,8,4,Color(BRASS,.15))


static func _wheel(c:CanvasItem,at:Vector2,r:float,spin:float,tint:Color) -> void:
	c.draw_circle(at,r+19,INK)
	for i in 18:
		var dir:=Vector2.from_angle(i*PI/9+spin)
		c.draw_line(at+dir*(r-3),at+dir*(r+11),tint,12)
	c.draw_arc(at,r-6,0,TAU,48,tint,14)
	for i in 6:
		c.draw_line(at,at+Vector2.from_angle(i*PI/3+spin)*(r-8),tint,11)
	c.draw_circle(at,24,tint)
	c.draw_circle(at,18,NAVY)
	c.draw_circle(at,11,BRASS)
	c.draw_arc(at,r-12,0,TAU,36,BRASS,2)


static func _porthole(c:CanvasItem,x:int,y:int,r:int,t:float) -> void:
	var center:=Vector2(x,y)
	for j in 4:
		var trim:Color=[INK,Color("3c416f"),Color("26264c"),INK][j]
		c.draw_circle(center,r+27-j*7,trim)
	# 舷窗以内的光柱、海藻和鱼群。
	for k in range(-r,r,4):
		var w:=roundf(sqrt(r*r-k*k))
		var f:=float(k+r)/(2*r)
		var col:=Color("15ccdd").lerp(Color("053361"),pow(f,.66))
		_r(c,x-w,y+k,w*2,4,col)
		for j in 3:
			var ray:=x-r*.47+j*r*.49+k*.26
			var length:=maxf(0,minf(ray+8+j*4,x+w)-maxf(ray-8-j,x-w))
			if length>0: _r(c,maxf(ray-8-j,x-w),y+k,length,4,Color("68ebfa",.15*(1-f)))
	for i in 9:
		var u:=i*.195-.78
		var high:=18+(i*29)%49
		var bottom:=y+int(sqrt(1-u*u)*r)
		for j in range(0,high,5):
			var dx:=sin(i+j*.081+t*.52)*7
			_r(c,x+r*u+dx,bottom-j-7,5,9,Color("092e58"))
			if j%15==0: _r(c,x+r*u+dx-7,bottom-j-5,15,5,Color("092e58"))
	for i in 5:
		var xx:=x+sin(i*1.73+t*.27)*r*.64
		var yy:=y+sin(i*4.5+t*.42)*r*.32
		_r(c,xx,yy,13,4,Color("0d416b"))
		_r(c,xx+13,yy-2,4,8,Color("0d416b"))
	for i in 16:
		var bolt:=center+Vector2.from_angle(i*PI/8)*(r+17)
		_bolt(c,bolt.x,bolt.y,Color("566895"))
	c.draw_arc(center,r+1,0,TAU,48,Color("121939"),4)


static func _underground(c:CanvasItem,zone:String,t:float,alert:bool) -> void:
	var heat:=Color("ff8b43") if zone=="works" or alert else GREEN
	_gradient(c,Color("12112c"),Color("352d60") if zone=="hangar" else Color("542e46"),88,311)
	for i in 17:
		var x:=i*79
		_r(c,x,70,73,322,Color("171932",.51 if i%2 else .29))
		_r(c,x+3,70,3,305,Color("736387",.37))
		for y in [186,314]: _r(c,x,y,73,4,NAVY)
	if zone=="hangar":
		for i in 3: _porthole(c,223+i*416,245,93+i%2*9,t+i)
	else:
		for i in 4:
			_wheel(c,Vector2(107+i*332,272-i%2*18),71+i%2*17,t*(.21 if i%2 else -.21),Color("804249"))
		for i in 14:
			var y:=310+roundf(sin(t*2+i)*22)
			_r(c,18+i*101,46,21,y-46,Color("12172d"))
			_r(c,22+i*101,53,6,y-53,Color("8f5161"))
			_r(c,17+i*101,y-9,27,12,BRASS)
			_r(c,11+i*101,y,39,14,INK)
	for x in [39,443,837,1245]:
		_column(c,x,heat)
		for d in [-1,1]:
			var xx:int=x+d*36
			_r(c,xx-9,66,18,291,INK)
			_r(c,xx-5,67,11,291,PLATE)
			for y in [164,267,339]:
				_r(c,xx-12,y,24,15,INK)
				_r(c,xx-8,y+3,16,7,Color(heat,.71+.21*sin(t*3+x)))
				_r(c,xx-4,y+4,6,4,Color.WHITE)
		var lamp_y:=309 if x in [443,837] else 254
		_r(c,x-2,160,4,lamp_y-165,INK)
		_light(c,x,lamp_y,ALERT if alert else BRASS,.83+.14*sin(t*3+x))
	for i in 20:
		var x:=i*68
		_r(c,x,349,5,43,NAVY)
		_r(c,x+1,349,2,42,RUST)
	_r(c,0,347,1280,5,RUST)
	_r(c,0,361,1280,4,PLATE)
	_girder(c,-12,125,26,Color("554167"))


static func _crystal(c:CanvasItem,x:float,y:float,scale:float,angle:float,light:Color) -> void:
	var foot:=Vector2(x,y)
	var tip:=foot+Vector2(angle,-1)*scale
	var n:=Vector2(1,angle)*scale*.17
	var a:=tip.lerp(foot,.24)
	var shade:=light.darkened(.5)
	_quad(c,tip,a+n,foot+n*.76,foot,light.darkened(.23))
	_quad(c,tip,a-n,foot-n*.5,foot,shade)
	c.draw_line(tip,a-n,light,3)
	c.draw_line(tip,foot,Color(light,.68),3)
	c.draw_line(a+n*.56,a-n*.56,light.lightened(.52),2)


static func _crane(c:CanvasItem,x:float,y:float,t:float) -> void:
	var red:=Color("873c39")
	for side in [-1,1]:
		var a:=Vector2(x+side*23,y+36)
		var b:=Vector2(x+side*69,381)
		c.draw_line(a,b,INK,18)
		c.draw_line(a,b,red,9)
	_girder(c,roundi(x)-97,roundi(y)+2,6,red)
	c.draw_line(Vector2(x-60,y),Vector2(x,y-74),INK,5)
	c.draw_line(Vector2(x,y-74),Vector2(x+187,y),INK,4)
	_r(c,x-34,y-31,64,45,INK)
	_r(c,x-30,y-27,56,33,RUST)
	_r(c,x-25,y-20,44,16,Color("67a6c2"))
	var hook:=Vector2(x+145,y+97+sin(t*.8)*19)
	c.draw_line(Vector2(x+145,y+14),hook,INK,4)
	_r(c,hook.x-9,hook.y-6,18,11,BRASS)
	c.draw_arc(hook+Vector2(3,12),8,0,TAU*.75,12,INK,5)


static func _ridge(c:CanvasItem,z:String,t:float) -> void:
	match z:
		"cold","mine":
			var jewel:=Color("7ff2fc") if z=="cold" else Color("ffa65b")
			for i in 43:
				var high:=37+(i*67)%112
				var x:=i*31
				_r(c,x,0,32,91+high,Color("192042") if z=="cold" else Color("562839"))
				if i%2==0: _crystal(c,x,144,-61-(i*73)%106,.24,jewel.darkened(.42))
				_crystal(c,x,399,55+(i*13)%56,sin(i)*.31,jewel.darkened(.18))
				if i%11==0: _crystal(c,x,403,164,.18,jewel)
			if z=="mine":
				_girder(c,-5,174,25,RUST)
				for x in [30,408,866,1250]:
					_column(c,x,BRASS)
					_light(c,x,232,BRASS,1)
			else:
				for i in 44:
					_r(c,fposmod(i*232+t*11,1280),187+fposmod(i*43+t*21,179),3,3,LAMP)
		"loft":
			for i in 4:
				var hub:=Vector2(70+i*370,251+(i%2)*23)
				c.draw_line(hub,hub+Vector2(0,170),Color("dae2ed"),10)
				for j in 3:
					var d:=Vector2.from_angle(j*TAU/3+t*.81+i)
					var n:=d.orthogonal()*7
					_quad(c,hub,hub+d*20+n,hub+d*85,hub+d*24-n,LAMP)
				c.draw_circle(hub,9,RUST)
			for i in 36:
				_r(c,fposmod(t*133+i*431,1410)-110,223+i*4,38+(i*48)%88,2,Color("dbfff889"))
		"yard","dock":
			_crane(c,146,198,t)
			_crane(c,853,217,t+3)
			if z=="dock":
				_gradient(c,Color("1a3957"),Color("46728b"),346,64,3)
				for j in 34:
					_r(c,fposmod(t*49+j*743,1340),349+j%13*3,44+j%4*16,2,Color("ffd48973"))
				var keel:=Vector2(596,345)
				_quad(c,keel-Vector2(173,31),keel+Vector2(131,-81),keel+Vector2(115,2),keel-Vector2(114,-2),NAVY)
				c.draw_line(keel,keel+Vector2(-28,-132),INK,6)
				c.draw_line(keel-Vector2(28,132),keel-Vector2(130,21),INK,2)
				c.draw_line(keel-Vector2(28,132),keel+Vector2(114,-58),INK,2)
			else:
				for i in 8:
					var x:=i*169
					var shade:=RUST if i%3 else Color("3a797d")
					_r(c,x,308,161,76,INK)
					_r(c,x+3,311,155,69,shade)
					for k in 12: _r(c,x+7+k*12,316,4,60,shade.darkened(.24))
					_r(c,x+4,310,154,4,BRASS)
		"rust":
			_girder(c,-8,267,26,Color("7a4040"))
			for i in 6:
				var x:=14+239*i
				_r(c,x,296,33,104,Color("542c39"))
				_r(c,x,297,9,103,RUST)
				_r(c,x-6,293,45,12,RUST)
			for i in 7:
				var x:=roundi(fposmod(64*t+i*121,2110))-855
				_r(c,x,228,111,34,Color("56303e"))
				_r(c,x+3,225,107,7,Color("7f4443"))
				for j in 6: _r(c,x+5+17*j,233,12,10,BRASS)
				for j in 2: c.draw_circle(Vector2(x+22+j*71,262),7,INK)


const ALERT:=Color("ff6037")


static func _rails(c:CanvasItem,light:Color,t:float,indoors:bool) -> void:
	_r(c,0,382,1280,342,INK)
	for i in 7:
		var y:=386+i*24
		var w:=74+i*15
		for j in range(-2,20):
			var x:=j*w+int(i%2)*46
			if x>1280 or x+w<0: continue
			var tile:Color=METAL[(i*3+j*7)%4]
			if not indoors: tile=tile.lerp(Color("a76c4a"),.31)
			_r(c,x,y,w-2,22,tile)
			_r(c,x,y,w-2,3,tile.lightened(.17))
			_r(c,x+8,y+6,3,3,INK)
			_r(c,x+w*.35,y+15,w*.43,2,tile.darkened(.21))
	for i in 64:
		var x:=fposmod(i*887.3,1280)
		var y:=391+(i*177)%131
		_r(c,x,y,16+i%5*5,3,Color(light,.08+.06*sin(t*4+i)))
	for d in [-1,1]:
		var head:=Vector2(640+d*306,376)
		var end:=Vector2(640+d*699,519)
		for j in 13:
			var at:=head.lerp(end,float(j)/12)
			_r(c,at.x-39,at.y-4,78+j*4,9,INK)
			_r(c,at.x-35,at.y-3,71+j*4,4,RUST)
		for i in 2:
			var a:=head+Vector2(i*49,0)
			var b:=end+Vector2(i*86,0)
			c.draw_line(a,b,INK,13)
			c.draw_line(a,b,PLATE,8)
			c.draw_line(a,b,light,4)
			c.draw_line(a.lerp(b,fposmod(t*.38+i*.5,1)),a.lerp(b,fposmod(t*.38+i*.5,1)+.08),LAMP,3)
	for x in range(0,1280,96):
		_r(c,x,374,96,10,INK)
		_r(c,x,375,93,2,PLATE)
		_r(c,x+19,378,58,3,light)


static func draw(c:CanvasItem,zone:String,clock:float,alert:bool) -> void:
	var pal:Array=[]
	for color in SKY.get(zone,SKY.hangar): pal.append(Color(color))
	var indoors:=zone in ["works","hangar"]
	if indoors:
		_r(c,-50,-50,1380,770,INK)
		_underground(c,zone,clock,alert)
	else:
		_skyline(c,zone,pal,clock)
		_ridge(c,zone,clock)
		if zone not in ["mine","cold"]:
			for x in [30,1250]:
				_column(c,x,pal[5])
				_light(c,x,207,BRASS,.8)
			for i in 13:
				var x:=i*107
				_r(c,x,352,6,39,INK)
				_r(c,x,353,2,33,RUST)
			_r(c,0,351,1280,5,INK)
			_r(c,0,360,1280,3,NAVY)
	_rails(c,ALERT if alert else pal[5],clock,indoors)
	if zone in ["works","hangar","mine","rust"]:
		for i in 34:
			var p:=fposmod(clock*.22+i*.319,1.0)
			var x:=fposmod(i*317.2+sin(p*2.7+i)*16,1280)
			var y:=392-p*177
			_r(c,x,y,3,3+i%3,Color(BRASS,sin(PI*p)*.71))
