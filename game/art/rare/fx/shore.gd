extends "rig.gd"
## 退潮后的海铃镇试演台。日月、远岬、云、前景浪沫分别跟随镜头。
func scenery() -> void:
	var day := Color("3287a0").lerp(second,.18)
	var cloud := Color("97e7db").lerp(bright,.31)
	var motion := act=="move"
	var drift := p if motion else 0.
	var tumble := sin(tick)
	var shade := clampf(.29*energy+.6*cut,0.,1.)
	var sea := Color("105170").lerp(dark,shade*.84)
	var horizon := 323.
	for i in 28:
		var tone := Color("102f57").lerp(day,smoothstep(-.35,.81,i/28.))
		tone = tone.lerp(cloud,smoothstep(.63,1.,i/28.))
		rect(0,i*12,960,12.05,tone.lerp(dark,shade))
	var sun := Vector2(712.+7.*tumble,126.-11.*cut)
	glow(sun,138,Color(second,.52))
	disc(sun,56,Color(bright,.78-.5*shade),1.,40)
	ring(sun,65,1.5,Color(bright,.34))
	for i in 34:
		var x := fposmod(79.*i*i+153.*i+23.*tumble+80.,1120.)-80.
		var y := 29.+fposmod(83.75*i,240.)
		var size := 1.35+1.04*sin(tick*2.+i*1.4)
		if i%6==0: glint(Vector2(x,y),size*4.,Color(ICE,.82))
		else: rect(x,y,2.*size,2.*size,Color(ICE,.54))
	for i in 14:
		var x := fposmod(183.7*i+23.+11.*tumble-27.*sin(drift*TAU),1260.)-223.
		var y := 61.+fposmod(63.*i,211.)
		for j in 4:
			var st := x+j*28.
			rect(st,y+j*6.,71.+29.*cos(i*j+.5),4.+j*.45,Color(cloud,.11*(1.-shade*.66)))
	for layer in 2:
		var spacing := 172.-layer*36.
		var travel := spacing*drift*(1+layer)
		var col := day.lerp(INK,.42+layer*.31).lerp(dark,shade)
		for i in range(-1,10):
			var x := spacing*i-travel
			var high := 45.+pow(absf(sin(x/spacing*2.7+layer)),2.)*56.-layer*26.
			var y := horizon+layer*4.-high
			quad(Vector2(x-37,horizon+2),Vector2(x+38,y+12),Vector2(x+85,y),
				Vector2(x+spacing+20,horizon+2),col)
			quad(Vector2(x+11,horizon),Vector2(x+54,y+10),Vector2(x+85,y),
				Vector2(x+57,horizon),col.lightened(.055))
			if layer==1 and i%2==1:
				for j in 3: rect(x+34+j*18,y+9-j*4,21,high*.78,col)
	# 远处航标与光束。压暗时在场景里隐去。
	var beacon := Vector2(131.-8.*tumble,206.)
	var beacon_color := Color(INK,.63*(1.-shade))
	quad(beacon+Vector2(-17,91),beacon+Vector2(-9,0),beacon+Vector2(9,0),beacon+Vector2(17,91),beacon_color)
	rect(beacon.x-16,beacon.y-2,32,6,beacon_color)
	rect(beacon.x-10,beacon.y-17,20,15,Color(bright,.81*(1.-shade)))
	spike(beacon+Vector2(0,-18),beacon+Vector2(0,-37),37,beacon_color)
	glow(beacon+Vector2(0,-10),46.,Color(PEARL,.55))
	for i in 16:
		rect(0,horizon+i*14,960,14.02,sea.lerp(INK,i*.046))
	for i in 55:
		var x := fposmod(263.3*i+12.*sin(tick+2.3*i)-1040.*drift,1040.)-70.
		var y := horizon+fposmod(17.*i,176.)+2.4*cos(i+tick)
		var hue := bright if absf(x-sun.x)<80. else ICE
		rect(x,y,6.+37.*absf(sin(2.46*i+tick)),2.1,Color(hue,.14+.14*absf(cos(i+tick))))
	disc(Vector2(480,490),581,INK,.174,48)
	disc(Vector2(480,477),574,Color("22465e").lerp(dark,shade),.171,48)
	ring(Vector2(480,477),572,5,Color(ICE,.43),.171,0,TAU,64)
	ring(Vector2(480,477),530,3,Color(ICE,.24),.171,0,TAU,64)
	for i in 49:
		var dir := v(i*TAU/48)*Vector2(1,.171)
		var at := Vector2(480,477)+dir*551.
		line(at-dir*12,at+dir*12,3.,Color(bright,.35))
	# 地面导轨沿路径反向移动，按整周期衔接。
	for j in 3:
		for i in 10:
			var x := fposmod(i*112.+55.*j-drift*1120.,1120.)-87.
			var y := 444.+j*26.
			rect(x,y,43+j*14,2,Color(bright,.13))
	if cut>.001:
		rect(0,0,960,540,Color(dark,.9*cut))
		glow(MID,403.,Color(hot,.59*cut),.84)
		for i in 41:
			var a := i*2.399+.17*tick
			var d := 246.+73.*sin(i*i+tick)
			spike(MID+v(a,593.),MID+v(a,d),27.+(i%5)*10.,Color(hot,cut*(.06+.035*(i%4))))
		ring(MID,224.,2.,Color(bright,cut*.51))
		for j in 19:
			ring(MID,242.,6.,Color(hot,cut*.61),1.,j*TAU/19.-tick*.25,.18,5)
	footprint()


func footprint() -> void:
	var floor_pos := foot+Vector2(0,4)
	var w := maxf(62.,body_size.x*.42)
	var link := clampf(1.-(foot.y-body.y-body_size.y*.5)/200.,.32,1.)
	disc(floor_pos,w*link,Color(INK,.52),.135)
	disc(floor_pos,w*.72*link,Color(INK,.45),.11)
	if skill:
		for i in 3:
			var k := fposmod(p*4.-i*.33,1.)
			ring(floor_pos,(w+57.)*(.69+k*.58),3.+2.*i,Color(hot,sin(k*PI)*energy*.78),.17)
	if act=="move" or release>.07:
		var intensity := 1. if act=="move" else release
		for j in 16:
			var u := fposmod(p*4.+j*.391,1.)
			var at := floor_pos+Vector2(-26.-u*(171.+(j%4)*25.),3.-19.*sin(u*PI)*(1+j%4))
			if sky: at.y-=47.+12.*(j%6)
			spike(at,at+Vector2(21.+34.*u,-3.),8.*(1.-u),Color(ICE,.56*sin(u*PI)*intensity))


## 演武用的潮晶靶，受击时短促后坐，平时只保留淡光。
func prism() -> void:
	if act in ["idle","move","hurt"] or support or cut>=.84: return
	var a := 1.-smoothstep(.12,.84,cut)
	var at := target
	var col := Color(ICE,a*(.4+shock*.48))
	var r := 52.+shock*8.
	disc(Vector2(772.,432.),71.,Color(INK,a*.38),.135)
	glow(at,108,Color(hot,a*(.38+shock*.53)))
	for j in 3:
		ring(at,r+15.,3.7,col,1.,tick*.35+j*TAU/3.,1.61,16)
		glint(at+v(tick*.35+j*TAU/3.,r+15.),8.,Color(PEARL,a*.8))
	var up := v(-PI*.5+shock*.17,r*.87)
	var l := up.orthogonal()*.67
	quad(at+up,at+l,at-up,at-l,Color(INK,a*.72))
	for i in [-1,1]:
		face(PackedVector2Array([at+l*.91*i,at+up*.93,at]),Color(ICE,a*(.69+i*.17)))
		face(PackedVector2Array([at+l*.91*i,at-up*.93,at]),Color(hot,a*(.52+i*.12)))
	glint(at,13.+26.*shock,Color(PEARL,a))


func foreground() -> void:
	for i in 16:
		var u := fposmod(.47*i+p,1.)
		var pos := Vector2(46.+fposmod(i*153.,870.)+29.*sin(u*TAU+i),526.-u*(141.+i%4*36.))
		var a := sin(u*PI)*.59
		rect(pos.x,pos.y,2+i%3,2+i%3,Color(second,a))
	if ult:
		var h := 33.*cut
		rect(0,0,960,h,INK)
		rect(0,540-h,960,h,INK)
		rect(0,h,960,2.,Color(second,cut*.66))
		rect(0,538.-h,960,2.,Color(second,cut*.66))
		closeup()
