extends "biology_ink.gd"
## 十二族巢边的可见线索。始终在身体下层，随本区时钟变化，不改变位置、朝向或遭遇状态。
static func draw(c, a, size: Vector2) -> void:
	var p: Vector2 = a.nest
	var t: float = a.t
	var u: float = a.phase
	var feet: Vector2 = a.at
	var side := 1 if a.right else -1
	var nose := feet+Vector2(side*size.x*.42,-size.y*.45)
	match a.id:
		"bud01":
			# 两排日晷刻度。金影先走、再退回第一格。
			var hand := int(round(3-3*cos(u*TAU)))
			for i in 7:
				var q := p+Vector2(i*7-21,3*sin(i*PI/6))
				for y in [-6,6]:
					var mark := q+Vector2(0,y)
					pixel(c,mark,INK,3,4)
					pixel(c,mark,Color("f8dda3") if i!=hand else FROST,2,3)
				if i==hand:
					stroke(c,p+Vector2(0,13),q-Vector2(0,6),BARK,3)
					stroke(c,p+Vector2(0,12),q-Vector2(0,6),GOLD,1)
					fleck(c,q-Vector2(0,6),HONEY,3)
		"bud02":
			# 尾绳把野莓收回，只有细丝接到腹袋高度。
			var pouch := feet-Vector2(0,size.y*.29)
			for i in 3:
				var f := sin(PI*fposmod(u*1.5+i*.17,1.))
				var berry := pouch+Vector2(-side*(13+7*i)*f,(4+i*3)*f-7*sin(PI*f))
				stroke(c,pouch,berry,Color(MINT,.85),1)
				oval(c,berry,4,4,BARK)
				oval(c,berry-Vector2.UP,3,3,ROSE)
				pixel(c,berry-Vector2.ONE,HONEY)
		"bud03":
			for i in 9:
				var f := fposmod(u*2+i*.287,1.)
				var q := nose+Vector2.from_angle(i*.83+TAU*f)*Vector2(31,17)*(1.-f)
				fleck(c,q,Color(HONEY if i%2 else GEM,sin(PI*f)),1+i%2)
			fleck(c,nose,GOLD,3+roundi(2*sin(4*t)))
		"bud04":
			var root := p+Vector2(0,5)
			for d in [-1,1]:
				stamp(c,root+Vector2(11*d,-1),ROCK,SEA,INK,FROST,d)
				leaf(c,root,root+Vector2(d*(14+4*sin(3*t)),-11),3.,LIME)
			# 两串小砾石之间留出一个空隙，接近时只在来人一侧显出细纹。
			if a.alert:
				for i in 3:
					var angle: float = a.bearing.angle()
					arc(c,nose,6+i*5,6+i*5,angle-.55,angle+.55,HONEY,1)
		"bud05":
			for i in 5:
				var f := fposmod(t*.44+i*.2,1.)
				var q := p+Vector2((i-2)*9+5*sin(t+i),7-i%2*5)
				oval(c,q,4,2,Color(LEAF,.8))
				oval(c,q+Vector2(0,-17*f),5+4*f,3+3*f,Color(MINT,.7*sin(PI*f)))
				pixel(c,q-Vector2(3,24*f),Color(FROST,1.-f))
		"bud06":
			for i in 3:
				for d in [-1,1]:
					var q := p+Vector2((i-1)*12,4*d)
					var heat := maxf(0,sin(4*t-i*.74)*d)
					oval(c,q,5,3,INK)
					oval(c,q,3,2,BARK.lerp(GOLD,heat))
					if heat>.45: fleck(c,q-Vector2(1,heat*10),ROSE,2)
		"bud07":
			for d in [-1,1]:
				var tip := p+Vector2(7*d,0)
				stroke(c,tip,p+Vector2(24*d,-5*d),INK,5)
				stroke(c,tip,p+Vector2(24*d,-5*d),PEACH,2)
				fleck(c,tip,HONEY,2)
			if sin(t*3.1)>.5: bolt(c,p-Vector2(7,0),p+Vector2(7,0),t,GEM)
		"bud08":
			for i in 3:
				var f := fposmod(t*.52+i*.33,1.)
				bubble(c,nose+Vector2(side*(6+f*9),-21*f),2+3*f,sin(PI*f))
			for d in [-1,1]:
				var reach := 16+7*sin(t*2)
				arc(c,feet,reach,6,.2 if d>0 else PI*.51,PI*.49 if d>0 else PI-.2,INK,2)
		"bud09":
			var f := .5-.5*cos(u*TAU*2)
			var q := nose+Vector2(side*26*f,-10*sin(f*PI))
			for i in 5:
				var k := i/5.
				pixel(c,nose.lerp(q,k),Color(GEM,.42+k*.5))
			stamp(c,q,DROP,GEM,SEA,FROST)
		"bud10":
			for i in 6:
				var q := p+Vector2.from_angle(i*PI/3)*Vector2(20,9)
				stamp(c,q,ROCK,Color("c19f58"),BARK,HONEY)
				if i==int(u*6): fleck(c,q+Vector2.UP*5,GOLD,3)
			leaf(c,p,p+Vector2(7,-14),4.,LIME)
		"bud11":
			for d in [-1,1]:
				var q := p+Vector2(d*17,-5)
				for j in 6:
					var v := Vector2.from_angle(j*PI/3)
					stroke(c,q,q+v*9,SEA,3)
					stroke(c,q,q+v*(6+2*sin(2*t)),FROST,1)
				oval(c,q,4,3,GEM)
				pixel(c,q-Vector2(1,2),INK,2,4)
		"bud12":
			for i in 4:
				var q := p+Vector2((i-2)*11,-11-7*sin(t*1.4+i*.73))
				stroke(c,q+Vector2(2,4),q-Vector2(2,5),INK,2)
				for d in [-1,0,1]:
					stroke(c,q-Vector2(2,4),q+Vector2(d*5-2,-8),FROST,1)
				oval(c,q,3,3,INK)
				pixel(c,q-Vector2.ONE,SKY)
