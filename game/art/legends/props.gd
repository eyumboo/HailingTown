extends RefCounted
## 以 960 × 420 为镜头坐标，帆、铰链、门片、灯芯和星轮都能独立运动。
const INK:=Color("12273e")
const RIM:=Color("503343")
const RED:=Color("ed634e")
const COAL:=Color("753b2f")
const REDWOOD:=Color("9e4e37")
const BRASS:=Color("df9249")
const GOLD:=Color("ffca5d")
const HONEY:=Color("ffeda4")
const MILK:=Color("fff4d8")
const MINT:=Color("5defc7")
const FOAM:=Color("a0f7ff")
const WAVE:=Color("429194")
const NIGHT:=Color("154057")
const DEEP:=Color("195864")
const SKY:=Color("92bafc")
const LILAC:=Color("efc8fe")
const SHADOW:=Color("0f1d3988")
var c
var s
var t:=0.


func rect(at:Vector2,size:Vector2,color:Color)->void:
	c.draw_rect(Rect2(at.round(),size.round()),color)


func oval(p:Vector2,w:float,h:float,tone:Color)->void:
	if w<=0 or h<=0: return
	var n:=clampi(ceili(h*.55),3,18)
	for j in range(-n,n):
		var dx:=maxf(1.,roundf(w*sqrt(maxf(.0,1.-pow((j+.5)/n,2.)))))
		rect(p+Vector2(-dx,roundf(j*h/n)),Vector2(dx*2,ceilf(h/n)+.3),tone)


func line(a:Vector2,b:Vector2,tone:Color,width:=3.)->void:
	c.draw_line(a.round(),b.round(),tone,width)


func jewel(at:Vector2,r:float,tone:=GOLD)->void:
	c.diamond(at,r+3,INK)
	c.diamond(at,r,tone)
	c.diamond(at-Vector2(r*.18,r*.22),r*.5,MILK)


func glint(at:Vector2,r:float,tone:=HONEY)->void:
	s._spark(c,at,r,tone)


func burst(at:Vector2,amount:float,span:=110.,color:=HONEY)->void:
	if amount<=0 or amount>=1: return
	for i in 19:
		var ray:=Vector2.from_angle(i*2.4)*Vector2(1.,.72)
		var p:=at+ray*span*sqrt(amount)*(.62+.38*sin(i*6.9))
		glint(p,1+sin(amount*PI)*(4+i%5),Color(color,1.-amount))


func pet(id:String,at:Vector2,width:float,height:float,face_right:bool,stage:=0,opacity:=1.)->void:
	if opacity<=0: return
	s._pet(c,id,stage,at,Vector2(width,height),face_right,false,Color(Color.WHITE,opacity),opacity>.7)


func paw(p:Vector2,k:float,tone:Color,angle:=0.)->void:
	oval(p,10*k,8*k,tone)
	for i in 3:
		var a:=angle-PI/2+(i-1)*.78
		oval(p+Vector2.from_angle(a)*14*k,4*k,5*k,tone)


func bubble(p:Vector2,r:float,color:=FOAM)->void:
	if r<1: return
	c.draw_circle(p,r,Color(color,.19))
	c.draw_arc(p,r,0,TAU,32,color,2.)
	c.draw_arc(p,r-5,3.6,4.88,16,MILK,3.)
	c.draw_arc(p,r*.8,.65,1.7,16,Color(color,.88),3.)
	glint(p-Vector2(.47,.5)*r,maxf(1.,r*.13),MILK)


func flame(p:Vector2,k:float,core:=RED)->void:
	if k<.05: return
	oval(p-Vector2(0,17)*k,48*k,51*k,Color(GOLD,.12))
	var sway:=k*5*sin(6*t+p.x)
	var h:float=1+.13*sin(t*8+p.x)
	for i in 13:
		var w:=roundf(k*14*(1.-i/14.)*minf(1.,(i+2.)/4.))
		var y:float=-i*3*h*k
		var at:=p+Vector2(sway*i/9.+sin(.7*i+t*7)*i*.3,y)
		rect(at-Vector2(w,3*k),Vector2(w*2,4*k),core)
		if i<9: rect(at-Vector2(w*.57,2*k),Vector2(1.+w,4*k),GOLD if i>3 else HONEY)


func lamp(p:Vector2,k:float,strength:float)->void:
	rect(p+Vector2(-5,-103)*k,Vector2(10,106)*k,INK)
	for j in 3:
		rect(p+Vector2(-18+j*5,-j*5)*k,Vector2(36-j*10,6)*k,BRASS if j==1 else INK)
	rect(p+Vector2(-20,-114)*k,Vector2(40,60)*k,RIM)
	rect(p+Vector2(-16,-110)*k,Vector2(32,50)*k,NIGHT)
	flame(p+Vector2(0,-66)*k,.91*k*strength)
	for i in 6:
		rect(p+Vector2(-28+i*4,-117-4*i)*k,Vector2(56-8*i,5)*k,BRASS if i==1 else INK)
	jewel(p-Vector2(0,143*k),4*k)


func boat(p:Vector2,k:float,wind:float)->void:
	oval(p+Vector2(0,13*k),120*k,12*k,SHADOW)
	for j in 2:
		rect(p+Vector2(-33+j*85,-100+j*21)*k,Vector2(7,109-j*22)*k,INK)
		var root:=p+Vector2(-25+j*85,-94+j*21)*k
		for i in 14:
			var w:float=(11+i*(4.-j)+wind*8*sin(PI*i/14))*k
			rect(root+Vector2(0,i*(5-j))*k,Vector2(w,k*(6-j)),RIM)
			if i>0 and i<13: rect(root+Vector2(2,i*(5-j))*k,Vector2(w-4*k,k*(5-j)),RED if i in [6,7] else MILK)
		for i in 8:
			rect(root+Vector2(i*4,-6+3*sin(i*.5+t*6))*k,Vector2(4,11-i)*k,RED)
	for j in 8:
		var w:=104-j*5
		rect(p+Vector2(-w,-14+4*j)*k,Vector2(w*2,5)*k,INK if j in [0,7] else (BRASS if j in [2,5] else REDWOOD))
	for j in 5: jewel(p+Vector2(-62+j*30,-1)*k,k*2,SKY)


func cord(a:Vector2,b:Vector2,sag:float,tone:=BRASS)->void:
	var prev:=a
	for i in range(1,23):
		var progress:=i/22.
		var to:=a.lerp(b,progress)+Vector2(0,sin(progress*PI)*sag)
		line(prev,to,INK,7)
		line(prev,to,tone if i%3 else HONEY,3)
		prev=to


func water(height:float)->void:
	rect(Vector2(0,height),Vector2(960,420-height),Color("135570c3"))
	for i in 48:
		var x:=32+fposmod(i*149.+t*(13+i%7),889.)
		var y:=height+(i%5)*13+sin(i+3*t)*3
		var p:=Vector2(x,y)
		rect(p,Vector2(12+i%4*6,2+i%2),FOAM if i%3 else MILK)
		if i%5==0: glint(p,4+sin(i+t*3)*3)


## 旧地图没有列传设施，在交互点旁放一件和后续特写对应的小物。
func landmark(canvas,stage,id:String,at:Vector2,scale_px:float,clock:float,awake:bool)->void:
	c=canvas
	s=stage
	t=clock
	c.draw_set_transform(at.round(),0.,Vector2.ONE*scale_px)
	oval(Vector2.ZERO,39,8,SHADOW)
	var p:=Vector2(0,-12)
	match id:
		"sun15":
			if not awake:
				for i in 3:
					var q:=Vector2(-12-i*3,-9-i*4)
					c.draw_arc(q,16,0,TAU,16,INK,7.)
					c.draw_arc(q,16,0,TAU,16,BRASS,4.)
			boat(p+Vector2(0 if awake else 8,0),.36 if awake else .26,sin(t))
		"sun16": lamp(Vector2.ZERO,.56,1.)
		"sun17","bud08":
			if id=="bud08": shell(p,.85,MILK)
			for j in 3:
				var center:=p+Vector2(-20+20*j,-18-16*(j%2)+5*sin(t*2+j))
				bubble(center,16 if j%2 else 11,LILAC if id=="sun17" else FOAM)
				if j%2: glint(center,7,GOLD)
		"sun18","bud01":
			rect(Vector2(-18,-22),Vector2(36,22),INK)
			wheel(p-Vector2(0,24),26,.18*sin(2*t),5 if id=="sun18" else 6,5)
		"ember":
			for j in 4: oval(Vector2(-21+j*14,-6),12,7,INK if j%2 else COAL)
			flame(p,.97)
		"tide":
			shell(p,.76,REDWOOD)
			shell(p+Vector2(19,-9),.62,MILK)
			glint(p+Vector2(28,-26),6+3*sin(4*t))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	c=null
	s=null


func wheel(p:Vector2,r:float,angle:float,num:int,lit:float)->void:
	c.draw_circle(p,r+9,INK)
	c.draw_circle(p,r+5,BRASS)
	c.draw_circle(p,r-2,NIGHT)
	c.draw_arc(p,r*.7,0.,TAU,48,Color("62a0ac"),2.)
	for j in num:
		var step:=Vector2.from_angle(angle-PI/2+TAU*j/num)
		var at:=p+step*r*.79
		line(p+step*8,at,BRASS,4)
		jewel(at,r*.112,HONEY if j<lit else Color("4b5469"))
		if j<lit: glint(at,6+sin(t*5+j)*3)
	jewel(p,r*.16,MINT)


func shell(p:Vector2,k:float,tone:Color)->void:
	oval(p,36*k,26*k,INK)
	oval(p+Vector2(0,-2*k),33*k,24*k,tone)
	for j in range(-2,3):
		var step:=Vector2.from_angle(-PI/2+j*.49)
		line(p+Vector2(0,18*k),p+Vector2(27,21)*step*k,Color(MILK,.8),3*k)
	oval(p+Vector2(0,19*k),12*k,6*k,RIM)


func book(p:Vector2,closed:float)->void:
	var h:=153.
	oval(p+Vector2(0,73),217,28,SHADOW)
	for side in [-1,1]:
		var width:float=180*(1.-closed)
		var start:=p+Vector2(-width if side<0 else 0.,-h*.5)
		c._bevel(Rect2(start-Vector2(4,5),Vector2(width+8,h+14)),COAL,7)
		c._bevel(Rect2(start,Vector2(width,h)),HONEY,6)
		c._bevel(Rect2(start+Vector2(0,-5),Vector2(width,h)),MILK,6)
		if width>50:
			for j in 6: rect(start+Vector2(17,17+21*j),Vector2(width-34,2),Color("e9cca4"))
	rect(p-Vector2(5,82),Vector2(10,174),BRASS)
