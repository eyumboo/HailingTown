extends RefCounted
## 生态异象固定在栖息地，不随精灵漂移。动画由场景时钟生成，不消耗战斗和遭遇的随机数。
const DARK := Color("192344")
const GLOW := Color("fff6cb")
const MINT := Color("a0fbe1")
static var SHARD := PackedVector2Array([Vector2(-5,0),Vector2(-5,-12),Vector2(0,-20),Vector2(5,-13),Vector2(4,-2)])


static func theme(id: String) -> String:
	match id:
		"ember","lamp","ex01","ex02","ex03","ex04","ex05": return "vent"
		"tide","ray","ex06","ex09","ex10","ex38": return "reef"
		"reed","ex12","ex13","ex15","ex25","ex26","ex41","ex45": return "bloom"
		"ex44","ex08","ex18","ex19","ex28","ex40": return "chime"
		"oat","ex14","ex46","ex50": return "seed"
		"ex11","ex16","ex20","ex27","ex29","ex30","ex49": return "wind"
		"ex21","ex22","ex23","ex24": return "frost"
		"crag","ex07","ex31","ex32","ex43","ex48": return "tide"
		"spark","ex17","ex33","ex34","ex35","ex47": return "coil"
		_: return "prism"


static func draw(c: CanvasItem, form: Dictionary, at: Vector2, time: float) -> void:
	var tone: Color = form.accent
	var light := tone.lerp(GLOW,.46)
	var phase := time*1.7
	var theme_id: String = form.theme
	var factor := 1.0 if theme_id in ["reef","chime","tide"] else .64
	c.draw_set_transform(at,0,Vector2(1,.32))
	for ring in 3:
		var u := fposmod(phase*.23+ring/3.0,1.0)
		var color := Color(light.lerp(MINT,ring%2*.5),factor*sin(PI*u)*.91)
		var start := phase*.6+ring*2
		c.draw_arc(Vector2.ZERO,24+73*u,start,start+PI*.91,32,color,2.4)
		c.draw_arc(Vector2.ZERO,24+73*u,start+PI,start+PI*1.91,32,color,2.4)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 6:
		var side := -1 if i%2==0 else 1
		var spot := at+Vector2((48+14*floori(i/2.0)+4*sin(i*1.7))*side,23*cos(i*2.67+.65)-5)
		var scale := (.64+.45*absf(sin(i*5.3))) * (1.2 if theme_id=="reef" else 1.0)
		var breath := .5+.5*sin(phase+i*2)
		c.draw_set_transform(spot.round(),0,Vector2(scale,scale*.31))
		c.draw_circle(Vector2.ZERO,14,Color(DARK,.19))
		c.draw_circle(Vector2.ZERO,10,Color(tone,.12+breath*.16))
		c.draw_set_transform(spot.round(),0,Vector2(side,1)*scale)
		match theme_id:
			"vent":
				var vein := PackedVector2Array([Vector2(-20,1),Vector2(-12,-2),Vector2(-11,0),Vector2(-7,0),Vector2(0,1),Vector2(10,-2)])
				c.draw_polyline(vein,Color(DARK,.8),2)
				c.draw_polyline(vein,tone.lerp(GLOW,breath),1)
				_crystal(c,Color("34263a"),tone.lerp(GLOW,breath*.7),breath)
			"reef":
				var branch := Color("f97587") if i%3 else Color("4bead4")
				if form.id!="tide": branch = tone.lerp(branch,.5)
				_coral(c,branch,breath)
			"bloom":
				_bloom(c,tone.lerp(Color("ffc1de"),.6 if form.id=="ex26" else .12),breath)
			"chime":
				if i%3==1: _chime(c,light,breath)
				else: _ripple(c,light,breath)
			"seed":
				_husk(c,breath)
			"wind":
				for leaf in 3:
					var stem := Vector2(2*leaf-5,1)
					var tip := Vector2(9*leaf-11+5*breath,-12-6*(leaf%2))
					c.draw_line(stem,tip,Color("194842"),4)
					c.draw_line(stem,tip,tone,2)
					c.draw_circle(tip,3.0,light)
			"frost":
				for j in 6:
					var ray := Vector2.from_angle(j*TAU/6)
					var root := Vector2(0,-9)
					c.draw_line(root,root+ray*10,tone,2)
					for sign_x in [-1,1]:
						c.draw_line(root+ray*5,root+ray*7+ray.orthogonal()*sign_x*3,GLOW,1)
				c.draw_circle(Vector2(0,-9),1+breath,GLOW)
			"tide":
				_ripple(c,tone.lerp(MINT,.47),breath)
			"coil":
				var bolt := PackedVector2Array([Vector2(-12,-3),Vector2(-4,-10*breath-4),Vector2(-7,-3),Vector2(5,-13),Vector2(16,1)])
				c.draw_polyline(bolt,DARK,3)
				c.draw_polyline(bolt,light,1.5)
				c.draw_circle(Vector2(5,-13),3,tone)
				c.draw_circle(Vector2(5,-13),1.5,GLOW)
			_:
				_crystal(c,tone.darkened(.4),light,breath)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 16:
		var u := fposmod(time*(.37+.022*(i%4))+i*.618,1.0)
		var side := -1 if i%2==0 else 1
		var pos := at+Vector2(side*(28+fposmod(17*i,65.0)+6*cos(TAU*u+i)),5-73*u)
		var fade := sin(PI*u)
		var color := Color(light if i%3 else GLOW,fade)
		match theme_id:
			"bloom","wind","seed":
				pos.y = at.y-74+u*88
				var edge := Vector2.from_angle(i+u*5)*3.0
				c.draw_line(pos-edge,pos+edge,color,2)
				c.draw_line(pos,pos+edge,Color(GLOW,fade),1)
			"reef","tide","chime":
				c.draw_circle(pos,1.4+2*u,color,false,1)
				c.draw_rect(Rect2((pos-Vector2.ONE).round(),Vector2(1,1)),Color(GLOW,fade))
			_:
				c.draw_rect(Rect2(pos.round(),Vector2(2,2+(i%2))),color)


static func _crystal(c: CanvasItem, body: Color, edge: Color, light: float) -> void:
	c.draw_colored_polygon(SHARD,body)
	c.draw_colored_polygon(PackedVector2Array([SHARD[1],SHARD[2],SHARD[4],SHARD[0]]),body.lerp(edge,.26))
	c.draw_polyline(SHARD,body.darkened(.5),1.3)
	c.draw_polyline(PackedVector2Array([SHARD[1],SHARD[2],SHARD[3],Vector2.ZERO]),edge,1.4)
	c.draw_circle(SHARD[2],1.2+light,edge)


static func _coral(c: CanvasItem, tone: Color, light: float) -> void:
	var tip := Vector2(-1+light*2,-18)
	for width in [4,2]:
		var color := tone.darkened(.56) if width==4 else tone
		c.draw_polyline(PackedVector2Array([Vector2.ZERO,Vector2(0,-8),Vector2(2,-11),tip]),color,width)
		for side in [-1,1]:
			var endpoint := Vector2(side*7,-14+side*2)
			c.draw_polyline(PackedVector2Array([Vector2(0,-4),Vector2(side*7,-8),endpoint]),color,width)
			c.draw_circle(endpoint,width*.66,tone.lightened(.38) if width==2 else color)
	c.draw_circle(tip,2.1,GLOW)


static func _bloom(c: CanvasItem, tone: Color, light: float) -> void:
	var head := Vector2(2*light,-13)
	c.draw_line(Vector2.ZERO,head,Color("185848"),2)
	for j in [-1,1]:
		c.draw_line(Vector2(0,-1),Vector2(j*7,-6),Color("59bc75"),3)
	for j in 5:
		var ray := Vector2.from_angle(-PI/2+j*TAU/5)
		var tip := head+ray*(4.5+light)
		c.draw_line(head,tip,tone.darkened(.33),5)
		c.draw_line(head,tip,tone,3)
		c.draw_circle(tip,1.6,tone.lerp(Color.WHITE,.65))
	c.draw_circle(head,2.5,Color("ec8259"))
	c.draw_circle(head,1.35,GLOW)


static func _husk(c: CanvasItem, light: float) -> void:
	var husk := Color("9b5a2e")
	for j in 7:
		var thorn := Vector2.from_angle(-PI+j*PI/6)
		c.draw_line(Vector2.ZERO,thorn*(8+j%2*2),husk,3)
		c.draw_line(thorn*5,thorn*(8+j%2*2),Color("e2b254"),1)
	c.draw_arc(Vector2(0,-3),7,0,PI,12,husk,4)
	c.draw_arc(Vector2(0,-4),6,0,PI,12,Color("dd994d"),2)
	c.draw_circle(Vector2(1,-1),2.3,Color("713936"))
	c.draw_circle(Vector2(0,-2),1.1,GLOW)
	for j in 3:
		var p := Vector2(5+j*3,5+j%2*3)
		c.draw_circle(p,2.25,husk)
		c.draw_circle(p-Vector2.UP,1.5,Color("f6cf73").lerp(GLOW,light))


static func _ripple(c: CanvasItem, tone: Color, light: float) -> void:
	for j in 3:
		var y := -j*3
		var half := 7+3*light-j*2
		c.draw_line(Vector2(-half,y),Vector2(half,y),Color(tone,.76),1.5)
	c.draw_rect(Rect2(-1,-9-3*light,2,2),GLOW)


static func _chime(c: CanvasItem, tone: Color, light: float) -> void:
	var center := Vector2(3*light-1.5,-14)
	c.draw_circle(center,5,Color("745037"))
	c.draw_circle(center,4,Color("e8ad56"))
	c.draw_rect(Rect2(center+Vector2(-6,-1),Vector2(12,3)),tone)
	c.draw_circle(center+Vector2(0,4),2,GLOW)
	_ripple(c,tone,light)
