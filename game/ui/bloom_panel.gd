extends RefCounted
## 互动占用整屏输入。左侧近景演示机关，右侧始终留出操作和退出位置。
const Trip := preload("bloom_trip.gd")
const Art := preload("bloom_symbols.gd")
const Hud := preload("coast_hud.gd")
const Roster := preload("res://art/duel/roster.gd")
const Forms := preload("res://core/forms.gd")
# 与外层 BloomRoute.fight 的守桥队伍同序，沿用图鉴的终阶立绘。
const ELITE := ["bud04","bud05","bud08"]
const TEAL := Color("093c4c")
const NIGHT := Color("062b40")
const GOLD := Color("ffdf8d")
const MINT := Color("87f4d6")
const FOAM := Color("fffaf0")
const CENTER := Vector2(352,346)


static func _words(b: Trip, m: Dictionary) -> Array:
	match b.dialog:
		"next":
			if b.room == 0: return ["水刚冲走最后一层泥沙。","听，里面好像有树叶合拢的声音。","进入共生林"]
			return ["卷叶相接，桥那头传来微弱的水声。","巢室的地面上，拖着一道湿漉漉的网痕。","进入巢室"]
		"start":
			return ["原路上的贝箱还可以回去找。","再次从岸上进入时，会从最深的已开层继续。","回到岸上" if b.room == 0 else "返回上一层"]
		"left","right":
			if b.room == 0:
				return ["鳃片被碎壳卡住，水只在原地打转。","按 A / D 转动蓝色鳃片，对准%s边的金色水痕。"%("右" if b.flow() == 1 else "左"),"试放水"]
			return ["它一呼气，孢子就从橙色囊里浮起来。","等孢子飘进浅绿光带，按 Enter 送往卷叶。","送出孢子"]
		"chest": return ["两片贝壳之间，压着一包干燥的补给。",b.loot_text(),"收下补给"]
		"elite": return ["三只精灵守在井口，身后是最后的巢室。","战败会回到礁岸，已经搭好的叶桥会保留。","迎战精英"]
		"boss":
			if m.has("bloom_net"): return ["盛放挑战  ·  Lv.40    双生兰向你伸出花冠。","旧网已经解开。这次切磋不会惊动水里的卵。","开始挑战"]
			return ["普通  ·  Lv.38    水越退越低，花须护住了卵。","等双生兰让开，再去水口解开旧网。","迎战双生兰"]
		"net":
			if m.has("bloom_net"): return ["几枚卵静静浮在水面。","靠近水口，还能听见巨兽的歌声。","再听一次"]
			return [
				["旧网兜住了碎壳。再一拉，绳圈就会收紧。","先取下两边的碎壳，减轻网上的重量。","取下碎壳"],
				["碎壳取净了，橘红的网结露了出来。","用手托住网底，顺着水流慢慢松开结。","松开网结"],
				["卵贴着掌心，轻轻地动了一下。","把旧网从下方抽走，等水重新托住卵。","抽走旧网"]
			][b.step]
	return []


static func _key(c, b: Trip, box: Rect2, key: String, title: String, main := false) -> void:
	var focus := box.has_point(b.pointer)
	c.plaque(Rect2(box.position+Vector2(0,3),box.size),Hud.RUST if main else Hud.DEEP,9)
	c.plaque(box,Hud.ACCENT if main else Hud.RIM,9)
	c.plaque(box.grow(-2),Hud.GLASS if focus else (Color("ffefd4") if main else Hud.LIGHT),7)
	Hud.key(c,key,title,box.get_center(),main,17)


static func draw(c, b: Trip, m: Dictionary, orchid) -> void:
	var words := _words(b,m)
	c.draw_rect(Rect2(0,0,1280,720),Color("041c30a8"))
	Hud.frame(c,Rect2(156,162,968,385),Hud.IVORY,Hud.DEEP)
	c.plaque(Rect2(181,186,342,335),TEAL,13)
	c.plaque(Rect2(188,193,328,321),NIGHT,11)
	for i in 22:
		c.diamond(Vector2(210+i*31%281,216+i*53%278+roundf(3*sin(i+b.clock))),2,Color(MINT,0.28))
	var title := b.title(m,b.dialog)
	c.plaque(Rect2(551,201,180,32),Hud.GLASS,6)
	c.caption("巨兽腹地  /  "+b.ROOMS[b.room],Vector2(641,217),16,Hud.DEEP)
	c.caption(title,Vector2(818,269),30,Hud.INK)
	c.draw_rect(Rect2(555,298,529,2),Color("b6d8d1"))
	for i in 2:
		c.caption(words[i],Vector2(818,331+i*34),19,Hud.INK if i == 1 else Hud.SUB,c.regular)
	var hint := b.feedback
	match b.dialog:
		"left","right":
			if b.room == 0:
				_valve(c,b)
				if b.flow() == b.dial: hint = "水痕接上了，现在可以放水。"
			else:
				_wind(c,b)
				if b.gust() >= 0.75: hint = "风托住了孢子，趁现在！"
		"start","next":
			for i in 3:
				var at := Vector2(352,255+94*i)
				if i != 2: c.draw_line(at,at+Vector2(0,94),Hud.RIM,3)
				c.plaque(Rect2(at-Vector2(107,29),Vector2(214,58)),TEAL,9)
				var next := i == b.room+(1 if b.dialog == "next" else -1)
				c.caption(b.ROOMS[i],at,20,GOLD if next else (MINT if i == b.room else FOAM))
				if next: Art.arrow(c,at-Vector2(85,0),Vector2.RIGHT,13,GOLD)
				elif i == b.room: c.diamond(at-Vector2(85,0),7,MINT)
			if b.dialog == "start" and b.room == 0: c.caption("回到珊瑚墓园",Vector2(352,212),16,GOLD)
		"chest": Art.shell(c,CENTER+Vector2(0,69),4.4,false)
		"elite":
			for i in ELITE.size():
				var y := 254 + 97*i
				var at := Vector2(252,y)
				c.draw_circle(at,46,TEAL)
				c.draw_arc(at,45,0,TAU,40,Hud.RIM,2)
				guardian(c,i,at,84)
				c.caption(Forms.title(ELITE[i],2),Vector2(398,y-12),19,FOAM)
				c.caption("Lv.%d"%(34+i),Vector2(398,y+15),17,GOLD)
		"boss":
			if orchid != null: orchid.draw_fit(c,Rect2(199,210,306,282))
			else: Art.spore(c,CENTER+Vector2(0,90),4.5,b.clock,false)
		"net":
			var cleared := m.has("bloom_net")
			var shift := (1.0-smoothstep(0,0.5,b.breath))*9.0
			Art.eggs(c,CENTER+Vector2(0,47+shift),4.1,b.clock,float(cleared),b.step)
			if not cleared:
				for i in 3: c.diamond(Vector2(321+i*31,469),8 if i == b.step else 5,GOLD if i <= b.step else TEAL)
	if hint != "": c.caption(hint,Vector2(818,411),17,Hud.RUST if b.feedback == hint else Hud.DEEP)
	_key(c,b,b.OK,"Enter",words[2],true)
	_key(c,b,b.CANCEL,"Esc","返回")


static func guardian(c, i: int, at: Vector2, span: float) -> void:
	var tex := Roster.texture(ELITE[i])
	if tex == null:
		Art.badge(c,at,span/61,false)
		return
	var size := tex.get_size()
	size = (size*span/maxf(size.x,size.y)).round()
	c.draw_texture_rect(tex,Rect2((at-size*0.5).round(),size),false)


static func _valve(c, b: Trip) -> void:
	var center := CENTER-Vector2(0,31)
	c.draw_circle(center,111,TEAL)
	c.draw_arc(center,105,0,TAU,48,Hud.DEEP,2)
	for i in 4:
		var dir: Vector2 = Art.DIAL[i]
		var edge := center+dir*(113 if i%2 == 0 else 134)
		c.draw_line(center,edge,NIGHT,26)
		if i == b.flow():
			c.draw_line(center,edge,GOLD,14)
			for j in 3:
				c.diamond(center+dir*(85+16*j),5,FOAM)
		if i == b.dial:
			c.draw_line(center,edge,Art.SEA,11)
			for j in 4:
				var t := fposmod(b.clock*0.69+j/4.0,1)
				c.draw_circle(center+dir*(50+t*(61 if i%2 == 0 else 78)),3,MINT)
	c.draw_circle(center,57,NIGHT)
	c.draw_circle(center,52,Art.SEA)
	c.draw_arc(center,51,0,TAU,48,MINT,3)
	Art.arrow(c,center+Art.DIAL[b.dial]*7,Art.DIAL[b.dial],37,Art.ICE)
	_key(c,b,b.CCW,"A","左转")
	_key(c,b,b.CW,"D","右转")


static func _wind(c, b: Trip) -> void:
	var mid := Vector2(352,403)
	var p := b.gust()
	c.plaque(Rect2(209,237,286,56),Color("2a796f"),8)
	c.draw_rect(Rect2(216,290,272,3),MINT)
	c.draw_line(mid,mid-Vector2(0,152),Hud.RIM,2)
	for i in 9:
		var f := fposmod(b.clock*0.76+i/9.0,1.0)
		var q := mid+Vector2(sin(i*83+f*5.6)*66,-148*f)
		c.draw_line(q,q-Vector2(0,9),Color(FOAM,0.28+0.36*p),2)
	Art.spore(c,mid+Vector2(0,77),2.0,b.clock,false)
	var fruit := mid-Vector2(0,148*p)
	c.draw_circle(fruit,20,Color(GOLD,0.27))
	Art.pearl(c,fruit,13,Art.SUN)
	for i in [-1,1]:
		var anchor := Vector2(352+i*135,268)
		Art.leaf(c,anchor,anchor+Vector2(-57*i,-13),12,MINT)
	c.caption("呼气" if p >= 0.75 else "等待呼气",Vector2(352,219),18,MINT if p >= 0.75 else GOLD)
