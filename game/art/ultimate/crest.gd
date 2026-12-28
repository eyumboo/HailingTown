extends RefCounted
## 每族的实体图形在分镜、出手和落点之间复用。局部坐标约为半径 100 的圆。
const Ink := preload("ink.gd")
const Book := preload("folio.gd")
const O := Vector2.ZERO
var c: Control
var basis: Transform2D
var scale: float
var dark: Color
var mid: Color
var hot: Color
var light: Color
var t: float


static func draw(canvas: Control, f: Book, at: Vector2, size: float, turn: float, tick: float, alpha:=1.0) -> void:
	if alpha<.012 or size<1.8: return
	var pen := new()
	pen.c=canvas
	pen.scale=size*.01
	pen.basis=Transform2D(turn,Vector2.ONE*pen.scale,0,at)
	pen.t=tick
	pen.dark=Color(f.dark,alpha)
	pen.mid=Color(f.mid,alpha)
	pen.hot=Color(f.hot,alpha)
	pen.light=Color(f.light,alpha)
	pen._paint(f.n)


func _bar(a: Vector2, b: Vector2, color: Color, w:=5.0) -> void:
	c.draw_line(basis*a,basis*b,color,maxf(.62,w*scale),true)


func _gem(at: Vector2, tip: Vector2, width: float, a: Color, b: Color) -> void:
	var v := tip-at
	var y := v.orthogonal().normalized()*width
	var waist := at+v*.43
	Ink.tri(c,basis*at,basis*(waist+y),basis*tip,a)
	Ink.tri(c,basis*at,basis*(waist-y),basis*tip,b)


func _lens(at: Vector2, r: float, a: Color, b: Color) -> void:
	var pos := basis*at
	c.draw_circle(pos,scale*r,dark)
	c.draw_circle(pos,scale*r*.86,a)
	c.draw_circle(pos,scale*r*.62,b)
	c.draw_circle(pos-Vector2.ONE*scale*r*.24,scale*r*.23,light)


func _arc(at: Vector2, r: float, col: Color, w: float, start:=0.0, span:=TAU, squash:=1.0) -> void:
	Ink.orbit(c,basis*at,Vector2(r,r*squash)*scale,col,w*scale,start,span,basis.get_rotation())


func _bloom(at: Vector2, r: float, count: int, turn: float) -> void:
	for j in count:
		var v := Vector2.from_angle(turn+TAU*j/count)
		_gem(at,at+v*r,r*1.72/count,hot,light)
	_lens(at,r*.3,mid,light)


func _star(at: Vector2, r: float) -> void:
	Ink.gleam(c,basis*at,scale*r,light,basis.get_rotation(),1.15)


func _grain(at: Vector2, angle: float, length: float) -> void:
	var v := Vector2.from_angle(angle)
	_bar(at,at+v*length,light,4)
	for i in 6:
		var node := at+v*length*(i*.132)
		for side in [-1,1]:
			var tip := node+v.rotated(.62*side)*length*.31
			_gem(node,tip,.075*length,hot,light)
	_gem(at+v*length*.74,at+v*length*1.12,.069*length,light,hot)


func _paint(n: int) -> void:
	var swing := sin(t*TAU)
	match n:
		32: # 柱状山壳
			for j in 4:
				var low := Vector2(j*42-63,74)
				var high := low-Vector2(24,78+66*absf(sin(j+t*2)))
				_bar(low,high,dark,48)
				_bar(low,high,mid,39)
				_bar(low+Vector2(11,0),high+Vector2(11,0),hot,11)
				_gem(high-Vector2(20,2),high+Vector2(23,2),11,hot,light)
		33: # 朝外弹起的棘轮
			_lens(O,69,mid,dark)
			for j in 9:
				var v := Vector2.from_angle(j*TAU/9)
				_gem(v*48,v.rotated(.38)*103,19,hot,light)
			_arc(O,41,hot,9,t*4,5.38)
		34: # 音叉双爪与星状鼻
			_bloom(Vector2(0,-46),55,11,t)
			for k in [-1,1]:
				_bar(Vector2(56*k,-9),Vector2(24*k,83),hot,19)
				_gem(Vector2(56*k,6),Vector2(24*k,94),11,mid,light)
		35: # 触角、腰节与带刺的沙蚁
			for j in [-1,1]:
				_bar(Vector2(31,0),Vector2(78,34*j),light,5)
				for i in 3:
					var x := 36*i-54
					_bar(Vector2(x,0),Vector2(x+12*swing,j*48),hot,8)
			_lens(Vector2(-51,0),34,mid,hot)
			_lens(O,21,hot,mid)
			_lens(Vector2(38,0),27,mid,light)
		36: # 折光棱锥
			_gem(Vector2(-79,0),Vector2(107,0),43,hot,light)
			_gem(Vector2(-83,0),Vector2(51,0),21,mid,hot)
			for j in 3:
				var rainbow := [Color("ff6f80"),Color("fff784"),Color("72fff5")]
				_bar(Vector2(-41,0),Vector2(-105,-39+j*39),Color(rainbow[j],light.a),9)
		37: # 日盘的双层花冠
			_bloom(O,95,14,-t*.48)
			_bloom(O,78,10,t*.73)
			_lens(O,41,mid,hot)
			_star(O,27)
		39: # 磁针与方位环
			_arc(O,78,light,8)
			for j in 8:
				var v := Vector2.from_angle(j*PI/4)
				_gem(v*59,v*94,7,mid,light)
			var v := Vector2.from_angle(t*6.3)
			_gem(-v*71,v*71,17,hot,light)
			_lens(O,16,dark,hot)
		40: # 月牙下垂着花铃
			_arc(Vector2(0,-12),68,light,19,.04,3.12)
			for j in range(-1,2):
				var v := Vector2(j*48,44-11*abs(j))
				_bar(v,v+Vector2(swing*12,36),hot,6)
				_lens(v+Vector2(swing*12,38),17,hot,light)
			_star(Vector2(0,-32),34)
		41: # 影尾剪出两个月牙
			for k in [-1,1]:
				var at := Vector2(31*k,0)
				_arc(at,60,hot,24,-PI*.5 if k==1 else PI*.5,PI)
				_gem(at+Vector2(1,67),Vector2(-82*k,24),16,mid,light)
			_gem(Vector2(0,-62),Vector2(0,47),13,dark,hot)
		42: # 复眼垂幕
			_gem(Vector2(-102,0),Vector2(102,0),51,hot,mid)
			_lens(O,39,light,dark)
			for j in range(-2,3):
				var v := Vector2(31*j,48-12*abs(j))
				_gem(v,v+Vector2(3*swing,41),8,light,hot)
		43: # 骨链吊灯
			for j in 4: _arc(Vector2(12*sin(t+j*.6),j*21-96),14,light,6,0,TAU,.82)
			_lens(Vector2(0,32),59,mid,hot)
			_star(Vector2(0,32),33)
		46: # 一端悬坠的木槌
			var v := Vector2.from_angle(.92+.47*swing)
			_gem(-v*51,v*105,27,hot,light)
			_bar(-v*38,-v*86,mid,12)
			_lens(-v*76,22,hot,light)
			for j in 4: _bar(Vector2(-84+j*19,51),Vector2(-84+j*19,73),light,7)
		47: # 两枚互为配重的滚珠
			for k in [-1,1]:
				var rad: float = (k+1)*PI*.25
				var v := Vector2.from_angle(rad+t*5)
				_arc(O,82,light,7,0,TAU,.6 if k==1 else .93)
				_lens(Vector2(82*v.x,61*v.y),19,mid,hot)
		48: # 沙漏反卷
			for k in [-1,1]:
				_bar(Vector2(-67,81*k),Vector2(67,81*k),light,11)
				Ink.tri(c,basis*Vector2(-58,74*k),basis*Vector2(58,74*k),basis*O,hot if k==1 else mid)
			for j in 7: _star(Vector2(9*sin(j*4),fposmod(j*18-t*117,118)-59),8)
		49: # 针眼与红线
			_arc(Vector2(-63,0),24,light,7,0,TAU,.54)
			_gem(Vector2(-43,0),Vector2(111,0),8,hot,light)
			var path := Ink.bezier(basis*Vector2(-85,83),basis*Vector2(-2,17),basis*Vector2(-135,-36),basis*Vector2(-8,-63))
			Ink.stroke(c,path,11*scale,hot)
		11: # 掌状枫叶与斧刃
			_bar(Vector2(-89,75),Vector2(41,-47),dark,18)
			_bar(Vector2(-89,75),Vector2(41,-47),light,8)
			for j in 5:
				_gem(O,Vector2.from_angle(-2.41+j*.79)*(98-absf(j-2)*7),22,mid,hot)
			_arc(O,88,light,8,-1.26,1.78)
		13: # 支柱根形成上下颚
			for k in [-1,1]:
				_arc(O,88,mid,17,.23 if k==1 else PI+.23,2.68)
				for j in 5:
					var v := Vector2.from_angle(.56+j*.51)*Vector2(1,k)
					_gem(v*85,v*(34+9*swing),13,light,hot)
		14: # 苍耳外的警戒刻度
			_lens(O,58,mid,hot)
			for j in 13:
				var v := Vector2.from_angle(j*TAU/13)
				_gem(v*41,v*92,11,hot,light)
				_bar(v*92,v*82+v.orthogonal()*14,light,4)
			_arc(O,99,light,4,t,2.48)
		15: # 合欢细蕊，籽粒飘离花心
			var foot := Vector2(0,44)
			for j in 18:
				var v := Vector2.from_angle(-2.69+j*.134)
				var tip := foot+v*(109+21*sin(j*3.75+t*4))
				_bar(foot,tip,hot,5)
				_lens(tip,7,light,light)
			_gem(foot,Vector2(-64,77),17,mid,hot)
		16: # 三叶转子
			for j in 3:
				var v := Vector2.from_angle(t*4+j*TAU/3)
				_gem(O,v*91,17,hot,light)
				_gem(v*64,v*87+v.orthogonal()*27,9,mid,light)
				_arc(O,86,hot,6,v.angle()+.19,1.09)
			_lens(O,24,mid,light)
		17: # 脚踝的弹射线圈
			for j in 4:
				var x := (j-2)*28
				_arc(Vector2(x,0),51+7*swing,hot,10,-1.42,4.2,1.15)
			_gem(Vector2(-54,-5),Vector2(96,-1),12,mid,light)
		19: # 蟹钳两极
			for k in [-1,1]:
				var pos := Vector2(57,k*(34+11*swing))
				_bar(Vector2(-62,0),Vector2(-12,58*k),mid,37)
				_bar(Vector2(-12,58*k),pos,hot,26)
				_gem(pos-Vector2(14,0),pos+Vector2(29,-17*k),13,light,hot)
			_bar(Vector2(64,-30),Vector2(37,6),light,8)
			_bar(Vector2(37,6),Vector2(68,41),light,8)
		20: # 蹄铁与分离的两极
			_arc(Vector2(-23,0),51,hot,31,PI*.5,PI)
			for k in [-1,1]:
				_bar(Vector2(-24,51*k),Vector2(54,51*k),hot,31)
				_bar(Vector2(54,51*k),Vector2(87,51*k),light,31)
			_star(Vector2(67,0),22)
		21: # 虹膜瞄具与冰箭
			_arc(O,64,hot,5)
			_arc(O,77,light,4,-1.14,2.28)
			_bar(Vector2(-97,0),Vector2(91,0),light,8)
			_gem(Vector2(16,0),Vector2(107,0),23,mid,light)
			for k in [-1,1]: _gem(Vector2(-87,23*k),Vector2(-44,0),13,light,hot)
		22: # 冰卵中盛放的雪莲
			for j in 7:
				var v := Vector2.from_angle(-2.83+j*.42)
				_gem(Vector2(0,48),Vector2(0,48)+v*(128-absf(j-3)*9),26,hot,light)
			_arc(Vector2(0,23),74,light,13,.06,3.02,.87)
			_star(O,34)
		24: # 六棱梭与冰丝
			_gem(Vector2(0,99),Vector2(0,-99),46,mid,hot)
			for j in 5: _bar(Vector2(-48,34*j-77),Vector2(47,j*34-47),light,8)
			_arc(O,72,light,4,t,4.78,1.26)
		25: # 滚绒缠雪
			_lens(O,78,hot,light)
			for j in 3:
				var pos := Vector2.from_angle(j*2.1+t)*16
				_arc(pos,57,mid,10,j*2+t,2.78)
				_bloom(pos*5,16,6,t)
		27: # 蒲公英撑开的伞
			_arc(O,85,hot,16,PI,PI,.77)
			for j in 7:
				var v := Vector2.from_angle(j*PI/6)*Vector2(87,-63)
				_bar(O,v,light,4)
				_star(v,16)
			_bar(O,Vector2(0,57),light,8)
			_arc(Vector2(-17,57),17,light,7,0,PI)
		28: # 瓷羽榫合
			for j in 5:
				var offset := Vector2(8*j,-31*j)
				_gem(Vector2(-69,52)+offset,Vector2(22+16*j,74)+offset*.93,13,mid,hot)
				_bar(Vector2(-61,51)+offset,Vector2(-43,53)+offset,light,6)
			_star(Vector2(-49,21),27)
		29: # 回旋的两道尾影
			for k in [-1,1]:
				_arc(Vector2(9*k,0),69,hot,18,t+PI*.5*k,2.48)
				var v := Vector2.from_angle(t+PI*.5*k)
				_gem(v*69,v*47+v.orthogonal()*69,17,light,hot)
		30: # 风向标
			_arc(O,68,hot,5,t,5.28)
			_gem(Vector2(-88,0),Vector2(14,0),27,mid,light)
			_gem(Vector2(-36,0),Vector2(106,0),28,hot,light)
			_lens(O,17,dark,light)
		1: # 松果炉膛的多层鳞片
			for j in 4:
				var y := 92-j*38
				for k in [-1,1]:
					_gem(Vector2(0,y),Vector2(k*(67-7*j),y-65),21,hot,light)
			_gem(Vector2(0,31),Vector2(0,-97),31,mid,hot)
			_arc(O,88,light,6,.15,2.85)
		2: # 带冠火籽
			_lens(Vector2(-14,2),56,mid,hot)
			for j in 3:
				var v := Vector2.from_angle(-1.91+.52*j)
				_gem(v*32,v*100,16,mid,light)
			_gem(Vector2(-18,4),Vector2(103,28*swing),24,light,hot)
		3: # 压力表与排气喷嘴
			_arc(O,68,hot,19,-PI*.8,PI*1.62)
			for j in 8:
				var v := Vector2.from_angle(-2.47+j*.71)
				_bar(v*59,v*83,light,6)
			_gem(O,Vector2.from_angle(.21+.96*swing)*101,13,hot,light)
			_lens(O,24,mid,light)
		4: # 炽翼与脱壳缝
			for k in [-1,1]:
				_gem(O,Vector2(94*k,-64+22*swing),29,mid,hot)
				_gem(Vector2(0,21),Vector2(88*k,12),18,hot,light)
			_gem(Vector2(0,92),Vector2(0,-73),14,light,hot)
		5: # 钢砧战锤
			_bar(Vector2(-39,85),Vector2(25,-59),dark,34)
			_bar(Vector2(-39,85),Vector2(25,-59),hot,17)
			_bar(Vector2(-59,-79),Vector2(86,-23),mid,71)
			_bar(Vector2(-59,-79),Vector2(86,-23),light,45)
			_gem(Vector2(-59,-71),Vector2(85,-23),18,hot,mid)
		6: # 水弦逐根震动
			_arc(O,83,light,9,-1.44,4.51)
			for j in 5:
				var x := j*27-52
				_bar(Vector2(x,-61),Vector2(x+9*swing,62),hot,5)
				_lens(Vector2(x+3*swing,39*sin(j+t*8)),13,hot,light)
		7: # 弹簧浪
			for j in 4:
				var gap := 39+8*swing
				_arc(Vector2((j-1.5)*gap,0),61-6*j,light if j%2 else hot,10,0,TAU,.53)
			_star(Vector2(73,0),39)
		8: # 八臂拍响鼓膜
			for j in 8:
				var v := Vector2.from_angle(j*TAU/8)
				_bar(v*30,v*83,mid,15)
				_lens(v*(78+11*sin(j*3+t*9)),15,hot,light)
			_lens(O,54,hot,light)
		9: # 回钩
			_bar(Vector2(-72,-4),Vector2(59,-4),hot,17)
			_arc(Vector2(56,33),38,light,13,-PI*.5,PI*1.38)
			_gem(Vector2(36,62),Vector2(2,11),15,hot,light)
			_lens(Vector2(-73,-4),19,mid,hot)
		10: # 灯笼果拳套
			_lens(O,82,mid,hot)
			for j in 4: _arc(O,69-j*16,light,4,-PI*.5,TAU,1+float(j)*.82)
			_star(Vector2(31,-14),38)
		51: # 不等长的笙管
			for j in 5:
				var v := Vector2.from_angle(-2.21+j*.32)
				var end := v*(82+14*sin(6*t+j))
				_bar(Vector2(0,61),end,mid,21)
				_bar(Vector2(0,61),end,hot,11)
				_lens(end,12,light,dark)
			_arc(Vector2(0,52),37,light,9,.01,PI)
		52: # 石拱与浪尖
			_arc(Vector2(0,38),68,mid,42,PI,PI)
			for j in 7:
				var v := Vector2.from_angle(PI+j*PI/6)
				_gem(Vector2(0,38)+v*46,Vector2(0,38)+v*97,16,light,hot)
			_arc(O,61,light,11,.37,2.36)
		53: # 螺旋灯丝
			for j in 4: _arc(O,19+j*19,light if j%2 else hot,9,j*.82+t,4.81)
			_star(O,48)
		54: # 一对穗角
			for j in [-1,1]:
				_arc(Vector2(58*j,-9),48,hot,13,-PI*.5 if j==1 else PI*.5,PI)
			_grain(Vector2(1,97),-PI*.5+.17*swing,149)
		55: # 纱网蓝鳐
			for j in 5:
				var pt := Vector2(-89,j*18-39)
				var path := Ink.bezier(basis*pt,basis*(pt+Vector2(63,-123)),basis*(pt+Vector2(106,136)),basis*(pt+Vector2(177,0)))
				Ink.stroke(c,path,12*scale,hot if j%2 else light)
		56: # 磁场压缩线圈
			for j in 6:
				var x := (j-2.5)*(22+swing*8)
				_arc(Vector2(x,0),29,light if j%2 else hot,8,0,TAU,1.83)
			_gem(Vector2(-72,-34),Vector2(98,42),13,hot,light)
		12: # 浇水后主茎先长，再向两侧抽芽
			var bud := Vector2(18*swing,-69)
			_bar(Vector2(0,93),bud,dark,13)
			_bar(Vector2(0,93),bud,hot,6)
			for j in 4:
				var base := Vector2(0,78).lerp(bud,.16*j)
				_gem(base,base+Vector2(71 if j%2 else -71,-52-22*swing),19,mid,hot)
			_bloom(bud,42,6,t)
		23: # 合扇的两扇雪门
			for side in [-1,1]:
				var offset := Vector2(side*(12+11*swing),0)
				var tip := offset+Vector2(0,93)
				var wing := offset+Vector2(79*side,-78)
				_gem(tip,wing,38,mid,hot)
				for i in 3:
					_bar(tip+Vector2(side*14*i,-26*i),offset+Vector2(side*14*i,-37-9*i),light,5)
			_bloom(O,36,6,t)
		26: # 竹扇展开，叶脉也作刀锋
			var heel := Vector2(-55,72)
			for j in 8:
				var shaft := Vector2.from_angle(-1.97+(.35+swing*.044)*j)
				_bar(heel,heel+shaft*96,light,6)
				_gem(heel+shaft*52,heel+shaft*153,15,hot,mid)
			_lens(heel,16,mid,light)
		31: # 编织的梭鳞
			for j in 7:
				var a := j*.48+t-.34
				var tip := Vector2.from_angle(a)*90
				_gem(tip,tip+Vector2.from_angle(a-2.04)*91,21,mid,hot)
				_bar(tip,tip+Vector2.from_angle(a-2.04)*63,light,4)
			_gem(Vector2(-25,32),Vector2(53,-77),22,hot,light)
		38: # 露珠坠向花托
			for j in 2:
				_arc(O,82+12*j,hot,3,t*4+j*PI,4.75)
				_star(Vector2.from_angle(t*4+j*PI)*86,20)
			_bloom(Vector2(0,37),52,7,t)
			var bead := Vector2(0,-42+19*swing)
			_gem(bead-Vector2(0,48),bead+Vector2(0,25),17,hot,light)
			_lens(bead,19,mid,hot)
		50: # 双穗与粮仓
			for side in [-1,1]: _grain(Vector2(0,76),-PI*.5+side*(.41+.067*swing),138)
			_lens(Vector2(0,48),25,mid,light)
