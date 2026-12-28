extends RefCounted
## 委托簿和研究所共用一张手记，签字只在研究员面前进行。
const Pair = preload("res://core/adoption.gd")
const Jobs = preload("res://core/commissions.gd")
const Forms = preload("res://core/forms.gd")
const Roster = preload("res://art/duel/roster.gd")
const OPEN := Rect2(415,57,197,46)
const LAB := Rect2(371,567,220,55)
const JUDGE := Rect2(609,567,197,55)
const SIGN := Rect2(732,545,331,57)
const TRACK := Rect2(222,545,277,57)


static func action(p) -> void:
	var t=p.trip
	if t.marks.has("adopted"):
		p.scene=p.before_card
		return
	if p.at_lab and not t.marks.has("adopt_start"):
		t.marks.adopt_start=true
		t.tracked="adopt"
		p.tip="委托已记下。按 M 找到栖息地，也可以先去另一处。"
	elif p.at_lab and Pair.ready(t):
		if not t.adopt_pair():
			p.tip="还没有找到两位借用伙伴，请检查队伍和仓库。"
			return
		if t.tracked=="adopt": t.tracked=""
		p.tip=Jobs.sync_rewards(t)
	else:
		p.finished.emit("locate","adopt")
		return
	p.changed.emit()


static func handle(p,code:int,click:bool,yes:bool) -> void:
	if code==KEY_A:
		p.scene=p.before_card
	elif yes or (click and SIGN.has_point(p.hover)): action(p)
	elif (code==KEY_T or (click and TRACK.has_point(p.hover))) and not p.trip.marks.has("adopted") and p.trip.marks.has("adopt_start"):
		p.trip.tracked="" if p.trip.tracked=="adopt" else "adopt"
		p.tip=""
		p.changed.emit()
	elif code==KEY_M and not p.trip.marks.has("adopted"):
		p.finished.emit("locate","adopt")


static func draw(p) -> void:
	var t=p.trip
	var signed:bool=t.marks.has("adopted")
	var started:bool=t.marks.has("adopt_start")
	var complete:=Pair.ready(t)
	p.shell(Rect2(117,38,1084,634))
	p.bell(Vector2(174,90),3)
	p.caption("精灵研究所",Vector2(282,91),25,p.TIDE,p.title_face)
	p.caption("同一页上的脚印",Vector2(640,101),36,p.TEXT,p.title_face)
	var story:="它们是从哪里来的？带它们回去看一看，在这页纸上各留一枚脚印。"
	if started: story="把对应的借用伙伴带在队伍里，走近它的故乡，停下脚步一秒。"
	if complete: story="它们都认得回家的路，却还是跟你回来了。愿意一起走下去吗？" if p.at_lab else "把手记带回海铃镇的精灵研究所。研究员在等你们。"
	if signed: story="研究员合上了借出名册。以后，你们三个的名字就写在一起了。"
	p.caption(story,Vector2(640,163),21,p.TEXT,p.regular)
	for i in 2:
		var id:String=Pair.PAIR[i]
		var done:bool=t.marks.has("adopt_"+id)
		var x:=414+452*i
		var unit:=Pair.partner(t,id)
		var stage:int=unit.get("stage",0)
		var name:String=unit.get("nickname","")
		if name=="": name=Forms.title(id,stage)
		if signed: name=Forms.title(id,0)
		p.tile(Rect2(x-210,205,420,298),false,false,p.PALE if i else Color("fff9ee"))
		p.badge(Rect2(x-98,220,196,36),["滨海草原 · 暖石坡","退潮石滩 · 贝壳浅湾"][i],p.SUN if not i else p.GLASS,17,p.TIDE if i else p.RUST)
		p.medallion(Vector2(x,332),62,Color("ffebcd") if not i else p.MINT)
		p._image(Roster.texture(Forms.art(id,stage)),Vector2(x,331),Vector2(194,130))
		p.caption(name,Vector2(x,426),23,p.TEXT,p.title_face)
		var status:="等待出发"
		if started: status="已在队伍 · 靠近同族栖息地" if Pair.traveling(t,id) else "在仓库 · 请先带上它"
		if done: status=["暖沙上留下了爪印","湿沙上的贝壳印"][i]
		if signed: status="初遇留影 · 已正式收养"
		p.caption(status,Vector2(x,469),18,p.TIDE if done else p.SUB)
		if done:
			var ink:Color=p.RUST if not i else p.TIDE
			var pad:=Vector2(x+135,335)
			p.draw_arc(pad,30,0,TAU,48,ink,2.0,true)
			p.draw_circle(pad+Vector2(0,7),10,ink)
			for toe in [-1,0,1]: p.draw_circle(pad+Vector2(12*toe,abs(toe)*4-11),4.5,ink)
	var label:="查看路线"
	if signed: label="收好手记"
	elif p.at_lab and not started: label="接受委托"
	elif p.at_lab and complete: label="签字收养两位伙伴"
	if started and not signed: p.command(TRACK,"T","取消追踪" if t.tracked=="adopt" else "追踪委托",false,TRACK.has_point(p.hover))
	else: p.badge(TRACK,"结伴旅行" if signed else "研究所特别委托",p.GLASS,19,p.TIDE)
	p.command(SIGN,"Enter",label,true,SIGN.has_point(p.hover))
	var note:String=p.tip if p.tip!="" else Pair.directions(t)
	if p.at_lab and not started: note="带上借来的伙伴就好。它们不必领队，也不用和野生同族交手。"
	elif p.at_lab and complete and not signed and p.tip=="": note="签字后，两只伙伴会留在原来的位置，保留名字和所有成长记录。"
	p.caption(note,Vector2(640,630),p.fit_px(note,952,18),p.TIDE if signed else p.RUST)
