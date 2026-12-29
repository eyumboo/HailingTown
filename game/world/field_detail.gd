extends Node2D
## 只从已保存的点位状态复原外观。地形检测与桥面使用同一条中心线。
const Sites=preload("field_sites.gd")
const Clues=preload("field_clues.gd")
const REACH:=60.
const HALF_WIDTH:=19.
var art:=Sites.new()
var zone:=""
var elapsed:=0.
var flags:Dictionary
var near_index:=-1
var track:=""
var destination:=Vector2.ZERO
var origin:=Vector2.ZERO
var burst:=-1
var flash:=0.


static func key(z:String,kind:String)->String:
	return "field_"+z+"_"+kind


static func bridge(z:String,marks:Dictionary)->PackedVector2Array:
	var pair:=PackedVector2Array()
	if marks.has(key(z,"vine")):
		for row in Sites.SITES.get(z,[]):
			if row[0]=="vine": pair.append(row[1])
	return pair


static func on_bridge(path:PackedVector2Array,p:Vector2)->bool:
	return path.size()==2 and p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,path[0],path[1]))<=HALF_WIDTH*HALF_WIDTH


func prepare(z:String,marks:Dictionary)->void:
	if marks!=flags or zone!=z: track=""
	flags=marks
	zone=z
	near_index=-1
	queue_redraw()


func find(p:Vector2)->int:
	var best:=REACH*REACH
	var index:=-1
	var rows:Array=Sites.SITES.get(zone,[])
	for i in rows.size():
		var distance:=p.distance_squared_to(rows[i][1])
		if distance<=best:
			best=distance
			index=i
	return index


func tick(dt:float,p:Vector2)->void:
	near_index=find(p)
	elapsed+=dt
	flash=maxf(0.,flash-dt)
	queue_redraw()


func _deck(a:Vector2,b:Vector2)->void:
	var across:=(b-a).normalized()
	var side:=across.orthogonal()
	var n:=ceili(a.distance_to(b)/10.)
	for h in [-16,16]:
		draw_line(a+side*h,b+side*h,Color("264746"),6)
	for i in n+1:
		var p:=a.lerp(b,float(i)/n)
		var l:=side*(HALF_WIDTH+sin(i*9.6)*2.)
		var tint:Color=[Color("bb6b40"),Color("cf8647"),Color("da9254"),Color("bd793e"),Color("e09b54")][i%5]
		draw_line(p-l+Vector2(0,3),p+l+Vector2(0,3),Color("312d29"),10)
		draw_line(p-l,p+l,Color("59362f"),10)
		draw_line(p-l,p+l,tint,8.5)
		draw_line(p-l-across*3,p+l-across*3,Color("ffcc74"),1.6)
		for grain in 3:
			var offset:=p+across*(grain*2.1-1.)+side*(sin(i*13.7+grain*3.)*8.-4.)
			draw_line(offset,offset+side*(4+i%7),Color("77441c7d"),1.)
		for h:int in [-1,1]:
			draw_circle(p+l*h*.8,1.7,Color("75512f"))
	for h:int in [-1,1]:
		var edge:=side*(HALF_WIDTH+2.)*h
		draw_line(a+edge,b+edge,Color("173d37"),6.)
		draw_line(a+edge,b+edge,Color("538645"),3.)
		for i in n+1:
			var p:=a.lerp(b,float(i)/n)+edge
			var swing:=sin(i*1.73+h)*4.
			var axis:=side*h
			draw_line(p-axis*2,p+axis*2+across*4,Color("9bc759"),2.)
			if i%3==0:
				draw_line(p-axis*7,p+axis*3,Color("443729"),4.)
				draw_line(p-axis*7,p+axis*3,Color("d8ad65"),2.)
			for d:int in [-1,1]:
				var v:=axis*(7.+swing)+across*d*(5.+sin(elapsed*1.5+i))
				var flank:=v.orthogonal().normalized()*3.8
				var mid:=p+v*.47
				draw_colored_polygon(PackedVector2Array([p,mid+flank,p+v,mid-flank]),Color("185442"))
				draw_colored_polygon(PackedVector2Array([p,mid+flank*.7,p+v*.88,mid-flank*.7]),Color("78be4c") if d==1 else Color("388f54"))
				draw_line(p,p+v*.72,Color("b7d65c"),1.)
			if i%5==2:
				draw_circle(p,3.4,Color("f4a95b"))
				draw_circle(p,1.8,Color("fff1b1"))


func _draw()->void:
	var tide: int = get_parent().tide if zone=="mangrove" and "tide" in get_parent() else 1
	if zone=="mangrove" and flags.has("pair_done_sprout"):
		Clues.nursery(self,tide,elapsed)
	var pair:=bridge(zone,flags)
	if pair.size()==2: _deck(pair[0],pair[1])
	if track!="":
		var dir:=origin.direction_to(destination)
		var n:=clampi(int(origin.distance_to(destination)/23.),1,90)
		for j in n:
			var p:=origin.lerp(destination,float(j+1)/n)+dir.orthogonal()*(-4 if j%2==0 else 4)
			var lit:=fposmod(elapsed*9-j,8.)<2.
			var color:=Color("fff9b1") if lit else Color("ffc261")
			draw_line(p,p+dir*4,Color("5b3317"),8.)
			draw_line(p,p+dir*4,color,4.)
			for q in [-1,1]: draw_circle(p+dir*9+dir.orthogonal()*q*2,1.7,color)
		draw_arc(destination,20+sin(elapsed*4)*3,0,TAU,24,Color("ffe69d"),2.)
	var rows:Array=Sites.SITES.get(zone,[])
	for i in rows.size():
		var row:Array=rows[i]
		var p:Vector2=row[1]
		art.draw(self,row[0],p,elapsed,flags.has(key(zone,row[0])),i==near_index)
		Clues.nearby(self,zone,row[0],p,flags,tide,elapsed)
		if flash<=0 or i!=burst: continue
		var u:=1.-flash/.85
		for j in 9:
			var d:=Vector2.from_angle(TAU*j/9.)
			var at:=p+Vector2(0,-16)+d*Vector2(33,21)*u+Vector2(0,-sin(PI*u)*20.)
			draw_rect(Rect2(at.round(),Vector2(3,3)),Color(1.,.84,.45,1.-u))
