extends "biology_ink.gd"
## 伙伴互相递物、竞逐、应和。只在同一画面时钟下取真实端点，不在地面添加新遭遇。
static func _path(a: Vector2, b: Vector2, f: float, high: float) -> Vector2:
	var u := clampf(f,0,1)
	return a.lerp(b,u)+Vector2(0,-4*u*(1-u)*high)


static func _ribbon(c, a: Vector2, b: Vector2, f: float, high: float, tint: Color) -> void:
	for i in 7:
		var u := f-.023*i
		if u<.021: break
		var p := _path(a,b,u,high)
		var q := _path(a,b,u-.021,high)
		stroke(c,q,p,Color(INK,.47-.06*i),4-i*.4)
		stroke(c,q,p,Color(tint,.97-.13*i),3-i*.39)


static func _note(c, p: Vector2, tint: Color) -> void:
	oval(c,p,4,3,INK)
	oval(c,p,3,2,tint)
	pixel(c,p+Vector2(2,-10),INK,3,10)
	pixel(c,p+Vector2(3,-9),tint,1,9)
	pixel(c,p+Vector2(3,-11),INK,6,4)
	pixel(c,p+Vector2(3,-10),tint,5,2)


static func _signal(c, source: Vector2, target: Vector2, timer: float, tint: Color) -> void:
	if timer<=0 or timer>=1.46: return
	var axis := source.angle_to_point(target)
	for i in 3:
		var p := timer-i*.2
		if p<=0 or p>=1: continue
		var radius := 6+9*p
		var at := source.lerp(target,p)
		var alpha := sin(PI*p)
		arc(c,at,radius,radius,axis-.65,axis+.65,Color(INK,alpha*.6),4)
		arc(c,at,radius,radius,axis-.65,axis+.65,Color(tint,alpha),2)


static func warning(c, a, actors: Dictionary) -> void:
	var source: Vector2 = a.at-Vector2(0,30)
	for id: String in ["ex01","lamp"]:
		if not actors.has(id) or not c.is_present(id): continue
		var target: Vector2 = actors[id].at-Vector2(0,24)
		var delay := .58 if id=="ex01" else .89
		_signal(c,source,target,a.alarm/delay,HONEY)
		if id=="lamp": _signal(c,target,source,(a.alarm-1.05)/.94,MINT)


static func exchange(c, a, b) -> void:
	var u: float = a.phase
	var t: float = a.t
	var dir := 1 if b.at.x>a.at.x else -1
	var start: Vector2 = a.at+Vector2(dir*13,-21-a.lift)
	var end: Vector2 = b.at+Vector2(-dir*13,-21-b.lift)
	var pass_out := (u-.25)/.24
	var pass_back := (u-.565)/.23
	match a.id:
		"oat":
			if pass_out>=0 and pass_out<=1:
				_ribbon(c,start,end,pass_out,42,HONEY)
				var p := _path(start,end,pass_out,42)
				stamp(c,p,GRAIN,GOLD,BARK,HONEY,dir)
				for i in 4:
					var q := _path(start,end,pass_out-.02*i,38+i*2)
					pixel(c,q+Vector2(4*sin(i+t*8),12*sin(i+t*3)),HONEY,3,2)
			petals(c,end,20,(u-.49)*10,GOLD)
		"crag":
			start.y+=12
			end.y+=12
			for i in 6:
				var spot := start.lerp(end,.5)+Vector2((i%2)*3-2,5*i-14)
				pixel(c,spot,SHADE,5,3)
				pixel(c,spot,HONEY,4,1)
			var f := pass_out if u<.53 else pass_back
			if f>=0 and f<=1:
				var v := f if u<.53 else 1-f
				var jump := absf(sin(PI*3*f))*16
				var q := start.lerp(end,v)
				oval(c,q+Vector2.DOWN*8,7,2,SHADE)
				stamp(c,q+Vector2.UP*jump,ROCK,Color("9fb6c5"),SEA,FROST)
				ripple(c,q+Vector2.DOWN*8,fposmod(f*3,1),11.0)
			for hit in [[start,.25],[end,.49],[end,.565],[start,.795]]:
				petals(c,hit[0],22,(u-hit[1])*12,ROSE,8)
		"tide":
			if pass_out>=0 and pass_out<=1:
				for k in 3:
					var f := maxf(0,pass_out-k*.08)
					var p := _path(start,end,f,24)+Vector2(0,4*sin(f*PI*4))
					if k==0:
						oval(c,p,5,5,SEA)
						oval(c,p-Vector2.ONE,4,4,HONEY)
						fleck(c,p-Vector2(2,3),FROST)
					bubble(c,p,10.0-k*3)
			petals(c,end,25,(u-.49)*10,MINT,9)
			for i in 3:
				var f := pass_back-i*.15
				if f>0 and f<1: _note(c,_path(end,start,f,21+7*i),[MINT,ROSE,HONEY][i])
		"ex04":
			for i in 4:
				var f := pass_out-i*.1
				if f<0 or f>1: continue
				var p := _path(start,end,f,46-i*7)
				p += Vector2(sin(f*PI*3)*9,5*sin(f*TAU))
				stamp(c,p,LEAFLET,[ROSE,GOLD,PEACH,ROSE][i],BARK,HONEY,1 if sin(f*PI*3)>0 else -1)
		"ex19":
			for i in 3:
				var f := pass_out-i*.23
				if f<=0 or f>=1: continue
				var p := _path(start,end,f,-10)
				ripple(c,p+Vector2(0,11),sin(PI*f)*.8,23.0,HONEY)
				fleck(c,p, GOLD)
			if pass_back>0 and pass_back<1:
				var p := _path(end,start,pass_back,18)
				_ribbon(c,end,start,pass_back,18,MINT)
				stamp(c,p,ROCK,Color("86dfcb"),SEA,FROST)
				petals(c,p,10,fposmod(pass_back*5.0,1.0),MINT,4)
		"sky15":
			start.y-=7
			end.y-=11
			var ray := smoothstep(.20,.41,u)*(1-smoothstep(.54,.66,u))
			if ray>0:
				var tip := start.lerp(end,smoothstep(.25,.49,u))
				stroke(c,start,tip,Color(GOLD,ray*.48),7)
				stroke(c,start,tip,Color(HONEY,ray),3)
				stroke(c,start,tip,Color(FROST,ray),1)
				fleck(c,tip,Color(HONEY,ray),7)
			# 让棱角分出的各色光在空中相接，弧尾从羔羊一端渐隐。
			for j in 5:
				var f := pass_back-.03*j
				if f<=0 or f>=1.48: continue
				var height := 21+j*6
				for k in 14:
					var v := f-.035*k
					if v<=0 or v>1.035: continue
					var p := _path(end,start,v,height)
					var q := _path(end,start,v-.035,height)
					stroke(c,p,q,Color(SUN[j],1-k/14.0),3.5)
				if f<1: fleck(c,_path(end,start,f,height),SUN[j],4)
