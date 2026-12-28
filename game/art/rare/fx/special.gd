extends "grand.gd"
## S 档。造型上的物件先随本体蓄势，随后在落点重现并消散。
func special(front: bool) -> void:
	if not skill: return
	var a := pulse(hit-.036,hit+.06,hit+.297,p) if front else energy
	if a<.005: return
	var c := point if front else body
	var r := maxf(body_size.x,body_size.y)*(.54+charge*.092)
	if front:
		r = (53.+96.*smoothstep(hit-.042,hit+.253,p))*(1. if ult else .79)
		if support:
			c = foot-Vector2(0,r*.17)
			a*=.8
	var col := Color(hot,a)
	var edge := Color(second,a)
	var light := Color(bright,a)
	var spin := tick*(1. if ult else .5)
	var ground := Vector2(c.x,c.y+r*.65) if front else Vector2(c.x,439.)
	match id:
		"reed": # 喇叭花羽与三声笙鸣
			for j in 3:
				var ang := -2.59+j*.97+sin(spin+j)*.21
				var end := c+v(ang,r*1.14)
				line(c,end,r*.023,edge)
				spike(end,c+v(ang,r*.46),r*.43,col)
				flower(end,ang,r*.29,Color("e295ff",a),5)
				ring(end,r*(.36+.081*sin(3.*spin+j)),3.,light,.67)
		"crag": # 岩柱、潮池与浪沫
			for j in range(-4,5):
				var at := ground+Vector2(j*r*.303,-r*(.86+.53*sin(j*1.48+spin*.28))*a)
				var z := r*.137
				rect(at.x-z,at.y,2.*z,ground.y-at.y,Color("3e4261",a))
				rect(at.x-z,at.y,z*.48,ground.y-at.y,edge)
				disc(at,z*1.16,Color("54f7e1",a),.43,6)
				ring(at,z*1.07,2.,light,.26,0,TAU,6)
			ring(ground,r*1.49,5.,Color("75edff",a),.17)
		"ray": # 珊瑚舞裙
			for side in [-1.,1.]:
				coral(ground+Vector2(side*r*.62,0),r*1.12,side,a,Color("ff7888"))
				swirl(c,r*1.21,spin+side*1.57,r*.17,col,.72,-.31)
				swirl(c,r*1.37,spin+side*1.57,6.,light,.72,-.31)
		"spark": # 磁晶弓足
			for side in [-1.,1.]:
				var crown := c+Vector2(side*r*.69,-r*.87)
				var ankle := c+Vector2(side*r*.86,r*.63)
				var pivot := c+Vector2(side*r*(1.08+.12*sin(spin)),0)
				line(crown,ankle,2.3,light)
				bolt(crown,pivot,5.,col,spin)
				bolt(pivot,ankle,5.,edge,spin+2.)
				jewel(crown,-.91,r*.29,col)
				jewel(ankle,.8,r*.21,edge)
		"ex01": # 窑火青瓷
			for side in [-1.,1.]:
				var o := c+Vector2(side*r*.43,0)
				ring(o,r*.78,r*.192,Color("5bc3ba",a),1.22,spin+side*PI*.5,4.97)
				ring(o,r*.755,3.,light,1.22,spin+side*PI*.5,4.97)
			for j in 9: leaf(c+v(j*.38+PI,r),j*.38+PI,r*.276,r*.071,col)
		"ex04": # 流焰琥珀
			for i in 8:
				var rad := i*PI*.25+spin
				var z := c+v(rad,r)
				jewel(z,rad,r*.41,Color("f7a22b",a))
				leaf(z,rad+PI*.5,r*.42,r*.068,light)
				spike(z,z+v(rad-1.1,r*.71),14.,col)
		"ex06": # 海林弦月
			for i in 6:
				var z := c+v(i*.49+spin,r*.99)
				line(z,c+v(PI-i*.49+spin,r),2.,light)
				disc(z,r*.069,edge)
				glint(z,r*.113,light)
			swirl(c,r*1.27,spin+1.71,r*.114,col)
		"ex08": # 蓝洞石鼓
			for side in [-1.,1.]:
				var pit := c+Vector2(side*r*.88,0)
				disc(pit,r*.544,Color(INK,a),.79,8)
				for i in 4:
					var k := fposmod(p*4.+i*.25,1.)
					ring(pit,r*(.22+.58*k),r*.037,Color(hot,a*(1.-k)),.79,0,TAU,12)
				bolt(pit,pit+Vector2(side*r*.31,-r*.72),3.,light,spin)
		"ex10": # 珠母双拳
			for side in [-1.,1.]:
				var shell := c+Vector2(side*r*.92,side*r*.24)
				for i in 7:
					leaf(shell,-2.78+i*.4,r*.66,r*.09,Color("ffafba",a))
				disc(shell,r*.266,col)
				disc(shell,r*.228,light)
				glint(shell-Vector2.ONE*r*.089,r*.146,Color(ICE,a))
		"ex11": # 银杏风斧
			for i in 9:
				var ang := spin*.54+TAU*i/9.
				var z := c+v(ang,r*.86)
				var e := z+v(ang,r*.458)
				spike(e,z,r*.49,Color("ffc331",a))
				for j in [-1,0,1]: line(z,e+v(ang+1.57,r*.19*j),2.,light)
			if front: strike(c,-1.28,r*1.29,a)
		"ex12": # 集露凤梨
			for j in 11:
				var ang := -PI+j*.314
				seedling(ground,ang,r*(1.42+.23*cos(j*2.6)),col)
				var bead := ground+v(ang,r*(1.42+.23*cos(j*2.6)))
				disc(bead,r*.071,Color(ICE,a))
				glint(bead,r*.108,light)
		"ex19": # 螺心雷闩
			for side in [-1.,1.]:
				var jaw := c+Vector2(r*side*(.89+.22*cos(spin*2.)),0)
				swirl(jaw,.55*r,side*spin,r*.117,col)
				swirl(jaw,.33*r,side*spin+3.,r*.064,edge)
				bolt(jaw,jaw+Vector2(-side*.67*r,r*.38),4.,edge,spin)
		"ex23": # 冰窟风琴
			if front:
				for i in 5:
					jewel(c+Vector2((i-2)*r*.54,13.-5.*absf(i-2)),PI*.5,31.,light)
				return
			for j in range(-5,6):
				var h := r*(.94+.14*absf(j)+.12*cos(j*1.5+spin))*a
				var x := ground.x+j*r*.229
				rect(x-r*.1,ground.y-h,r*.2,h,Color("459dd6",a*.63))
				rect(x-r*.1,ground.y-h,r*.04,h,light)
				jewel(Vector2(x,ground.y-h),-PI*.5,r*.21,col)
				ring(Vector2(x,ground.y-h+r*.27),r*.07,2.,light)
		"ex27": # 枫籽风帆
			for i in 7:
				var ang := i*TAU/7.+spin*.78
				var z := c+v(ang,r*.883)
				for j in [-1,1]: seedling(z,ang+j*.97,r*.48,Color("ff973e",a))
				disc(z,r*.063,light)
				ring(c,r*1.18,3.,edge,1.,ang,.66,11)
		"ex31": # 赤缟叠鳞
			for i in 9:
				var z := ground+Vector2((i-4)*r*.28,-r*(.63+.42*sin(i*.83+spin)))
				for j in 4:
					var tip := z+Vector2(j*r*.047,j*r*.15)
					jewel(tip,-.29,r*.238,Color("bf4733",a) if j%2==0 else edge)
					line(tip,tip+v(-.29,r*.2),2.,light)
		"ex35": # 赤砂风塔
			for j in 6:
				var h := fposmod(j/6.+p*1.17,1.)
				var at := ground+Vector2(r*.24*sin(11.*h+spin),-r*h*1.87)
				swirl(at,r*(.48+.78*h),spin*2.+j,r*.18,Color("e4854c",a),.26,-.08)
				ring(at,r*(.53+.77*h),3.,edge,.27,0.,4.4,28,-.08)
		"ex37": # 虹盐日晷
			for i in 24:
				var ang := i*TAU/24.+spin*.38
				var col_s := Color(Color.from_hsv(i/24.,.58,1.),a)
				jewel(c+v(ang,r),ang,r*(.29 if i%3==0 else .15),col_s)
			ring(c,r*.916,5.,light)
			line(c,c+v(-spin,r*1.12),6.,edge)
		"ex40": # 极光风铃
			for j in range(-1,2):
				var z := c+Vector2(r*j,r*(-.52+.27*cos(j+spin)))
				line(Vector2(z.x,0),z,2.,light)
				spike(z,z-Vector2(0,.43*r),r*.395,col)
				ring(z,r*.224,4.,edge,.32)
				jewel(z+Vector2(0,.171*r),1.58,r*.125,light)
				for i in 3: ring(z,r*(.293+i*.12),3.,Color(second,a*(1.-i*.26)),.67,.13,2.89,19)
		"ex45": # 月下昙刃
			for i in 3:
				var z := c+v(2.094*i+spin*.58,r*.91)
				flower(z,spin,r*.38,Color("f8dafe",a),9)
				flower(z,-spin,r*.24,Color("c190ff",a))
			swirl(c,r*1.28,spin,r*.08,light,.83)
			if front: strike(c,.79,r*1.19,a)
		"ex48": # 月汐流砂
			for sign_y in [1,-1]:
				var apex := c+Vector2(0,r*sign_y*.98)
				ring(apex,r*.844,6.,edge,.17)
				spike(apex,c,r*1.33,Color(hot,a*.41))
				for j in 19:
					var t := fposmod(j*.31+2.*p,1.)
					var pos := c.lerp(apex,t)+Vector2(sin(j*2.4)*r*.56*t,0)
					disc(pos,4.,light,1.,5)
