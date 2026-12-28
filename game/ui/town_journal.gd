extends "res://ui/porcelain.gd"
## 公共委托在潮汐站登记一次，之后随身接取。居民委托需要先找到本人。
const Adoption = preload("adoption_card.gd")
const Jobs = preload("res://core/commissions.gd")
const Gear = preload("res://core/gear.gd")
const Growth = preload("res://battle/growth.gd")
const Forms = preload("res://core/forms.gd")
const Roster = preload("res://art/duel/roster.gd")
const ART := "res://art/life/sprites.gd"
const CLOSE := Rect2(1040,58,144,46)
const ACTION := Rect2(925,548,232,55)
const LOCATE := Rect2(655,548,234,55)
const SPEAK := Rect2(847,567,265,55)
const SECOND := Rect2(555,567,254,55)
const LEFT := Rect2(286,535,158,51)
const RIGHT := Rect2(482,535,158,51)
const LIST := ["生命","物攻","物防","特攻","特防","速度"]
signal finished(next: String, target: String)
signal changed
var trip
var sheet
var tab := 0
var index := 0
var scene := "list"
var tip := ""
var who := 0
var speaker := ""
var words := ""
var button := ""
var route := ""
var job := ""
var hover := Vector2(-1,-1)
var elapsed := 0.0
var preview := 0
var at_lab := false
var before_card := "list"


func _adopt() -> void:
	before_card=scene
	scene="adopt"
	tip=""
	queue_redraw()


func setup(data, selected := "") -> void:
	trip=data
	if ResourceLoader.exists(ART): sheet=load(ART)
	if selected=="": selected=trip.tracked
	if selected in Jobs.IDS:
		index=Jobs.IDS.find(selected)
		tab=index/6
	queue_redraw()


func talk(actor:int, title:String, copy:String, label:String, action:String, task := "") -> void:
	scene="talk"
	who=actor
	speaker=title
	words=copy
	button=label
	route=action
	job=task
	queue_redraw()


func _process(dt:float) -> void:
	if elapsed<0.35:
		elapsed+=dt
		queue_redraw()


func _row(i:int) -> Rect2:
	return Rect2(98,184+71*i,443,62)


func _page(i:int) -> Rect2:
	return Rect2(99+i*226,118,216,52)


func _jump(page:int) -> void:
	index=page*6+(index%6)
	tab=page
	tip=""
	queue_redraw()


func _action() -> void:
	var id: String=Jobs.IDS[index]
	if Jobs.status(trip,id) in ["去潮汐站","待发现"]:
		finished.emit("locate",id)
		return
	tip=Jobs.act(trip,id)
	if not tip.is_empty(): changed.emit()
	queue_redraw()


func _reply() -> void:
	if route=="task":
		scene="list"
		setup(trip,job)
		return
	if route=="board":
		scene="list"
		_jump(0)
		index=0
		return
	finished.emit(route,job)


func handle(e:InputEvent) -> void:
	var code:=KEY_NONE
	var click:=false
	if e is InputEventKey and e.pressed and not e.echo: code=e.keycode
	elif e is InputEventMouseMotion:
		hover=e.position
		queue_redraw()
		return
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		click=true
		hover=e.position
	else: return
	var yes:=code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	var delta:=int(code in [KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D])-int(code in [KEY_UP,KEY_W,KEY_LEFT,KEY_A])
	if code in [KEY_ESCAPE,KEY_Q] or (click and CLOSE.has_point(hover)):
		if scene=="judge": scene="talk"
		elif scene=="adopt":
			scene=before_card
			tip=""
		else: finished.emit("","")
	elif scene=="adopt": Adoption.handle(self,code,click,yes)
	elif scene=="talk":
		if at_lab and (code==KEY_A or (click and Adoption.LAB.has_point(hover))): _adopt()
		elif (code==KEY_I or (click and Adoption.JUDGE.has_point(hover))) and route=="guide": scene="judge"
		elif yes or (click and SPEAK.has_point(hover)): _reply()
	elif scene=="judge":
		if yes: scene="talk"
		else:
			if click and LEFT.has_point(hover): delta=-1
			if click and RIGHT.has_point(hover): delta=1
			preview=posmod(preview+delta,trip.party.size())
	elif code==KEY_A or (click and Adoption.OPEN.has_point(hover)): _adopt()
	elif yes or (click and ACTION.has_point(hover)): _action()
	elif code==KEY_M or (click and LOCATE.has_point(hover)):
		if Jobs.status(trip,Jobs.IDS[index])!="已完成": finished.emit("locate",Jobs.IDS[index])
	elif code in [KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]: _jump(1-tab)
	else:
		tip=""
		if code>=KEY_1 and code<=KEY_6: index=tab*6+code-KEY_1
		elif delta: index=tab*6+posmod(index+delta,6)
		elif click:
			for i in 2:
				if _page(i).has_point(hover): _jump(i)
			for i in 6:
				if _row(i).has_point(hover): index=tab*6+i
	queue_redraw()


func _image(tex:Texture2D,center:Vector2,limit:Vector2) -> void:
	if tex==null: return
	var dims:=tex.get_size()
	var sz:Vector2=(dims*minf(limit.x/dims.x,limit.y/dims.y)).round()
	draw_texture_rect(tex,Rect2((center-sz*.5).round(),sz),false)


func _person(i:int, center:Vector2, height:float) -> void:
	if sheet: _image(sheet.person(i),center,Vector2(height*.91,height))
	else: bell(center,4)


func _lines(copy:String, center:Vector2, width:float, px:int, gap:=31) -> void:
	var block:=PackedStringArray()
	# 在句号、逗号附近断行，避免末尾只剩一个字。
	var rest:=copy
	while regular.get_string_size(rest,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
		var limit:=mini(rest.length()-1,floori(width/px))
		var split:=mini(limit,ceili(rest.length()/2.0))
		for i in range(limit,maxi(3,limit/3),-1):
			if rest[i-1] in "。！？…，、" and rest.length()-i>=5:
				split=i
				if rest[i-1] in "。！？…" or i<=rest.length()/2+4: break
		if split<rest.length() and rest[split] in "，。！？”、…": split+=1
		block.append(rest.left(split))
		rest=rest.substr(split)
	block.append(rest)
	for i in block.size():
		caption(block[i],center+Vector2(0,(i-(block.size()-1)*.5)*gap),px,TEXT,regular)


func _draw() -> void:
	if trip==null: return
	if scene=="talk":
		_dialogue()
		return
	draw_rect(VIEW,SCRIM)
	if scene=="adopt": Adoption.draw(self)
	elif scene=="judge": _assessment()
	else: _journal()
	command(CLOSE,"Esc","返回",false,CLOSE.has_point(hover))


func _dialogue() -> void:
	draw_rect(VIEW,Color("00283840"))
	shell(Rect2(99,403,1082,259))
	medallion(Vector2(255,492),118,MINT)
	_person(who,Vector2(255,463),268)
	badge(Rect2(138,596,234,41),speaker,GLASS,19,TIDE)
	_lines(words,Vector2(762,493),717,22,35)
	if route=="guide":
		command(Adoption.JUDGE,"I","队员鉴定",false,Adoption.JUDGE.has_point(hover))
		command(Adoption.LAB,"A","收养手记" if trip.marks.has("adopted") else "收养委托",not trip.marks.has("adopted"),Adoption.LAB.has_point(hover))
	command(SPEAK,"Enter",button,true,SPEAK.has_point(hover))
	command(CLOSE,"Esc","离开",false,CLOSE.has_point(hover))


func _assessment() -> void:
	var u:Dictionary=trip.party[preview]
	shell(Rect2(200,116,880,532))
	caption("精灵研究所  ·  个体鉴定",Vector2(640,164),30,TEXT,title_face)
	divider(251,199,774)
	medallion(Vector2(450,341),112,MINT)
	_image(Roster.texture(Forms.art(u.id,u.stage)),Vector2(450,342),Vector2(242,196))
	var name_text:String=u.get("nickname","")
	if name_text=="": name_text=Forms.title(u.id,u.stage)
	caption("%s  Lv.%d"%[name_text,u.level],Vector2(450,483),23,TEXT)
	var best:=0
	var sum:=0
	for i in 6:
		var y:=247+i*41
		if u.iv[i]>u.iv[best]: best=i
		sum+=int(u.iv[i])
		caption(LIST[i],Vector2(695,y),18,SUB)
		bar(Rect2(740,y-7,176,15),float(u.iv[i])/3)
		caption("%d / 3"%u.iv[i],Vector2(960,y),17,TIDE)
	caption("个体合计 %d / 18    ·    %s"%[sum,Growth.role_name(u)],Vector2(828,507),18,TIDE)
	var note: String = "六维均衡" if u.iv.min()==u.iv.max() else LIST[best]+"资质突出"
	badge(Rect2(710,539,236,42),note,SUN,19,RUST)
	command(LEFT,"←","上一只",false,LEFT.has_point(hover))
	command(RIGHT,"→","下一只",false,RIGHT.has_point(hover))
	caption("队伍  %d / %d"%[preview+1,trip.party.size()],Vector2(463,610),16,SUB)


func _journal() -> void:
	shell(Rect2(59,37,1162,644))
	bell(Vector2(121,80),3)
	caption("海铃委托簿",Vector2(263,82),32,TEXT,title_face)
	var finished_count:=0
	for i in Jobs.IDS:
		if trip.marks.has("paid_"+i): finished_count+=1
	command(Adoption.OPEN,"A","收养手记" if trip.marks.has("adopted") else "收养委托",trip.tracked=="adopt",Adoption.OPEN.has_point(hover))
	badge(Rect2(641,63,163,37),"已完成  %d / 13"%(finished_count+int(trip.marks.has("adopted"))),GLASS,18,TIDE)
	badge(Rect2(822,63,188,37),"%d 金币"%trip.coins,SUN,18,RUST)
	for i in 2: tab_key(_page(i),["潮汐站","居民与探索"][i],tab==i)
	for i in 6:
		var box:=_row(i)
		var k:=tab*6+i
		var entry:String=Jobs.IDS[k]
		var status:=Jobs.status(trip,entry)
		var ready:=status=="可领取"
		tile(box,k==index,box.has_point(hover))
		var at:=box.get_center()
		cap(Rect2(at.x-200,at.y-14,31,28),str(i+1),trip.tracked==entry)
		var name_text:String=Jobs.JOBS[entry][0] if status!="待发现" else "未发现的委托"
		caption(name_text,at-Vector2(45,0),20,TEXT if status!="待发现" else SUB)
		if trip.tracked==entry: star(at+Vector2(54,0),8,BRASS)
		badge(Rect2(at.x+81,at.y-16,119,32),status,SUN if ready else (GLASS if status in ["可接取","进行中"] else WASH),16,RUST if ready else TIDE)
	hint("Tab","切换栏目",Vector2(198,637),false,16)
	hint("↑ ↓","选择委托",Vector2(425,637),false,16)
	var id:String=Jobs.IDS[index]
	var row:Array=Jobs.JOBS[id]
	var state:=Jobs.status(trip,id)
	var locked:=state=="待发现"
	tile(Rect2(574,119,611,502),false,false,PALE)
	medallion(Vector2(694,222),76,MINT)
	_person(row[8],Vector2(694,213),155)
	caption(row[0] if not locked else "居民的心愿",Vector2(957,172),28,TEXT,title_face)
	_lines(row[1] if not locked else "和附近的居民聊聊，或在野外寻找线索。",Vector2(967,241),347,18,27)
	divider(606,309,548)
	var progress:int=row[4] if state=="已完成" else Jobs.count(trip,id)
	var objective:String="先去找委托人或调查石碑" if locked else row[2]
	caption(objective,Vector2(842,344),fit_px(objective,436,20),TEXT)
	caption("%d / %d"%[0 if locked else progress,row[4]],Vector2(1105,344),18,TIDE)
	bar(Rect2(626,374,505,12),0 if locked else float(progress)/row[4])
	var clue:=Jobs.hint(trip,id)
	caption(clue,Vector2(876,413),fit_px(clue,515,18),SUB)
	badge(Rect2(624,456,117,55),"报  酬",SUN,18,RUST)
	if sheet and row[6]!="": _image(sheet.item(Gear.index(row[6])),Vector2(793,484),Vector2(61,61))
	caption(Jobs.reward(id),Vector2(980,485),19,TEXT)
	var act:String={"去潮汐站":"前往登记","待发现":"寻找线索","可领取":"领取奖励","已完成":"已结清","进行中":"取消追踪" if trip.tracked==id else "设为追踪","可接取":"接取委托"}[state]
	if state!="已完成": command(LOCATE,"M","查看路线",false,LOCATE.has_point(hover))
	if state!="已完成": command(ACTION,"Enter",act,true,ACTION.has_point(hover))
	else: badge(ACTION,"已结清",GLASS,20,TIDE)
	caption(tip if tip else ("橙色序号表示正在追踪" if trip.tracked else "接取后可在途中查看进度"),Vector2(884,646),17,RUST if tip else SUB)
