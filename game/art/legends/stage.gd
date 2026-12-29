extends RefCounted
## 背景剪自当前地区，所有物件、角色和印迹在独立图层上重绘。
const Ink:=preload("score.gd")
const Tales:=preload("res://core/legends.gd")
const Roster:=preload("res://art/duel/roster.gd")
const Atlas:=preload("res://art/tidal/atlas.gd")
const D:=Color("11263f")
const BR:=Color("6b3c32")
const COPPER:=Color("cf7946")
const AMBER:=Color("ffc756")
const LEAF:=Color("65dbaf")
const SKIN:=Color("ffe8aa")
const LIGHT:=Color("fff6db")
const SURF:=Color("9ef4f9")
const DEEP:=Color("115367")
const RED:=Color("fa7856")
var maps:={}
var reel


func duration(key:String)->float:
	return Ink.BEAT*Ink.LINES[key].size()


func line(key:String,time:float)->String:
	return Ink.LINES[key][clampi(floori(time/Ink.BEAT),0,Ink.LINES[key].size()-1)]


func _ground(c,b:Rect2,z:String,at:Vector2,time:float,tone:Color,zoom:=1.)->void:
	if not maps.has(z):
		var path:="res://world/%s.png"%("harbor" if z=="town" else z)
		if z in Tales.Amber.NAMES: path="res://art/amberland/"+z+".png"
		elif z=="flats": path="res://art/bay/flats.png"
		elif z in ["cloudfield","skytemple","skycity"]: path="res://art/sky_world/"+z+".png"
		if ResourceLoader.exists(path): maps[z]=load(path)
		elif FileAccess.file_exists(path): maps[z]=ImageTexture.create_from_image(Image.load_from_file(path))
	if maps.has(z):
		var sheet:Texture2D=maps[z]
		var sz:=sheet.get_size()
		var s:=b.size*minf(850/b.size.x,530/b.size.y)/zoom
		var crop:=(at-s*.5+Vector2(27*sin(time*.43),14*cos(time*.64))).clamp(Vector2.ZERO,Vector2(1536,1024)-s)
		c.draw_texture_rect_region(sheet,b,Rect2(crop*sz/Vector2(1536,1024),s*sz/Vector2(1536,1024)),tone)
	else: c.draw_rect(b,DEEP)
	for i in 8:
		var tint:=Color(D,.105-i*.011)
		var h:=b.size.y*.042
		c.draw_rect(Rect2(b.position+Vector2(0,h*i),Vector2(b.size.x,h+1)),tint)
		c.draw_rect(Rect2(b.position+Vector2(0,b.size.y-h*(i+1)),Vector2(b.size.x,h+1)),tint)


func _pet(c,id:String,stage:int,feet:Vector2,bounds:Vector2,right:bool,shiny:=false,tint:=Color.WHITE,shadow:=true)->void:
	var ext:=id.begins_with("sun") or id.begins_with("bud") or id.begins_with("sky")
	var tex:Texture2D=Atlas.texture(id,stage,true) if shiny else Roster.texture(Tales.Forms.art(id,stage))
	if not tex: return
	var left:bool=Atlas.left(id,stage,shiny) if ext else id in Roster.WILD
	var sz:=tex.get_size()
	var size:Vector2=(sz*minf(bounds.x/sz.x,bounds.y/sz.y)).round()
	if shadow:
		for j in 4:
			var width:=size.x*(.45-.05*j)
			c.draw_rect(Rect2(feet-Vector2(width,1+j*2),Vector2(width*2,3+4*j)),Color(D,.085*tint.a))
	if left==right:
		c.draw_texture_rect(tex,Rect2((feet-Vector2(size.x*.5,size.y)).round(),Vector2(-size.x,size.y)),false,tint)
	else:
		c.draw_texture_rect(tex,Rect2((feet-Vector2(size.x*.5,size.y)).round(),size),false,tint)


func _spark(c,p:Vector2,r:float,color:Color)->void:
	var at:=p.round()
	var d:=maxf(1.,roundf(r*.24))
	c.draw_rect(Rect2(at-Vector2(d,r),Vector2(d*2,r*2)),color)
	c.draw_rect(Rect2(at-Vector2(r,d),Vector2(r*2,d*2)),color)


func _motes(c,b:Rect2,t:float,bright:Color)->void:
	for i in 36:
		var f:=fposmod(t*.14+i*.037,1.)
		var x:=.05+.9*fposmod(i*.618+sin(t+i)*.022,1.)
		var y:=.93-.84*f
		var point:Vector2=b.position+b.size*Vector2(x,y)
		_spark(c,point,(.006+.003*(i%3))*b.size.y,Color(bright,sin(PI*f)*.9))


func preview(c,b:Rect2,info:Dictionary,t:float)->void:
	var id:String=info.id
	var stage:=2 if id in ["bud01","bud08"] else 0
	if info.done and info.limited: stage=Tales.Forms.count_for(id)-1
	var rare:bool=info.rare or info.challenge
	_ground(c,b,info.zone,info.at,t,Color("b3c0c9") if not rare else Color("99afc6"))
	_motes(c,b,t,SKIN if not rare else SURF)
	var center:=b.get_center()+Vector2(0,b.size.y*.018)
	var r:=b.size.y*.406
	var tone:=SURF if rare else LIGHT
	c.draw_circle(center,r,Color(D,.22))
	for j in 2:
		var a:=t*.11*(1 if j==0 else -1)
		for i in 4:
			var k:=a+i*PI/2
			c.draw_arc(center,r-6*j,k+.09,k+1.48,25,Color(tone,.67-.28*j),2.)
			if j==0: _spark(c,center+Vector2.from_angle(k)*r,6,tone)
	var drift:=sin(t*2.2)*b.size.y*.014
	_pet(c,id,stage,center+Vector2(0,b.size.y*.343+drift),b.size*Vector2(.73,.733),false,rare)
	c.draw_rect(b,Color(DEEP,.75),false,2.)


func _ring(c,p:Vector2,r:float,tone:Color)->void:
	c.draw_circle(p,r+3,D)
	c.draw_circle(p,r+1,tone)
	c.draw_circle(p,r-3,DEEP)


func instrument(c,board,t:float)->void:
	var data:Dictionary=board.data
	var value:Array=board.value
	c._bevel(Rect2(485,233,744,230),D,10)
	c._bevel(Rect2(488,236,738,224),Color("16475a"),8)
	for i in 7:
		c.draw_line(Vector2(503,260+i*29),Vector2(1208,260+i*29),Color("205164"),1.)
	var n:int=data.labels.size()
	var jump:=sin(board.flash*PI/.35)*3.
	match data.kind:
		"balance":
			for j in n:
				var mid:=848+(j-(n-1)*.5)*(590./n)
				c.caption(data.labels[j],Vector2(mid,269),18,LIGHT)
				for i in 6:
					var point:=Vector2(mid-27,404-i*20)
					var color:Color=AMBER if board.clip in ["ember","sun15"] else SURF
					if board.clip=="ember" and j==0: color=RED
					if board.clip=="bud08":
						var at:=point+Vector2(27,0)
						c.draw_circle(at,8,Color("112e3e"))
						if i<value[j]:
							c.draw_arc(at,7.,0,TAU,16,color,2.)
							c.draw_circle(at+Vector2(-2,-2),2,LIGHT)
					else:
						c._bevel(Rect2(point+Vector2(0,-7),Vector2(54,15)),D,3)
						if i<value[j]:
							c.draw_rect(Rect2(point+Vector2(2,-5),Vector2(50,10)),color)
							c.draw_rect(Rect2(point+Vector2(3,-5),Vector2(47,2)),LIGHT)
				var y:float=414-data.goal[j]*20
				c.draw_line(Vector2(mid-44,y),Vector2(mid+45,y),AMBER,2.)
				c.diamond(Vector2(mid+45,y),5,AMBER)
				c.caption("%d  /  %d"%[value[j],data.goal[j]],Vector2(mid,437-jump),17,LEAF if data.goal[j]==value[j] else LIGHT)
		"dial":
			for j in 2:
				var p:=Vector2(692+324*j,333)
				_ring(c,p,72,COPPER)
				for i in 6:
					var step:=Vector2.from_angle(i*PI/3-PI/2)
					var goal:bool=i==data.goal[j]
					c.diamond(p+step*57,9 if goal else 5,AMBER if goal else LEAF)
				var d:=Vector2.from_angle(value[j]*PI/3-PI/2)
				c.draw_line(p,p+d*(46-jump),LIGHT,5.)
				c.draw_circle(p,8,AMBER)
				c.caption(data.labels[j],p+Vector2(0,95),18,LIGHT)
		"switch":
			for i in 5:
				var q:=Vector2(595+130*i,343)
				var on:bool=value[i]==1
				var target:bool=data.goal[i]==1
				var lit:=AMBER if on else Color("526b78")
				if board.clip=="sun16":
					c.draw_line(q-Vector2(0,99),q-Vector2(0,48),Color("bd9263"),3.)
					c._bevel(Rect2(q-Vector2(36,52),Vector2(72,103)),D,11)
					c._bevel(Rect2(q-Vector2(31,45),Vector2(62,89)),lit,10)
					if on: _spark(c,q,13+sin(5*t+i)*3,LIGHT)
					for s in [-1,1]: c.draw_rect(Rect2(q+Vector2(-23,48*s-3),Vector2(46,6)),COPPER)
				else:
					q.y+=13*(2-abs(i-2))
					var h:=83 if on else 22
					c._bevel(Rect2(q+Vector2(-47,37-h),Vector2(94,h)),lit,5)
					for j in 3: c.draw_rect(Rect2(q+Vector2(-47+j*36,25-h),Vector2(22,13)),lit)
					if i==2 and not on: _spark(c,q-Vector2(0,28),12,LEAF)
				c.caption(data.labels[i],Vector2(q.x,429),19,LEAF if on==target else LIGHT)
		"orbit":
			var p:=Vector2(855,346)
			var shape:=PackedVector2Array()
			for i in 5:
				var point:=p+Vector2.from_angle(i*TAU/5-PI*.5)*Vector2(221,78)
				shape.append(point)
			c.draw_arc(p,53,0,TAU,36,COPPER,3.)
			for i in range(1,value.size()): c.draw_line(shape[value[i-1]],shape[value[i]],AMBER,3.)
			for i in 5:
				c.draw_circle(shape[i],22,D)
				if i in value: _spark(c,shape[i],15,AMBER)
				else: c.caption(str(i+1),shape[i],19,LIGHT)
				if i==value.back(): c.draw_arc(shape[i],25+sin(t*3)*2,0,TAU,32,LEAF,2.)
		"echo":
			var total:int=data.order.size()
			for i in total:
				var x:=856+(i-(total-1)*.5)*111.
				var pos:=Vector2(x,303+3*sin(t*2+i))
				var who:int=data.order[i]
				_ring(c,pos,37,SURF if board.clip=="sun17" else SKIN)
				c.caption(data.labels[who],pos,19,LIGHT)
				var y:=Vector2(x,402)
				var active:int=total-1-i if board.clip=="sun19" else i
				var hot:=active==value.size()
				c.draw_line(pos+Vector2(0,44),y-Vector2(0,32),AMBER if hot else DEEP,2.)
				c._bevel(Rect2(y-Vector2(44,25),Vector2(88,50)),LEAF if active<value.size() else (AMBER if hot else D),6)
				var symbol:String="?" if hot else str(active+1)
				if active<value.size(): symbol=data.actions[value[active]]
				c.caption(symbol,y,18,D if active<=value.size() else LIGHT)


func paint(c,b:Rect2,key:String,time:float)->void:
	if not reel: reel=preload("res://art/legends/reel.gd").new()
	reel.paint(self,c,b,key,time)
