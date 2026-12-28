extends "porcelain.gd"
## 锈潮专线的世界地图分区。地区和委托共用实时进度，标记已到访的站点才开放往返。
signal back
signal leave
signal depart(zone:String,focus:String)
const Line=preload("res://core/rust_line.gd")
const Art=preload("rust_atlas.gd")
const CHART:=Rect2(34,106,828,504)
const WORLD:=Rect2(740,25,161,44)
const BOOK:=Rect2(909,25,166,44)
const BACK:=Rect2(1098,25,144,44)
const GO:=Rect2(907,652,334,47)
const BOX:=Rect2(38,652,154,47)
const TRACK:=Rect2(204,652,155,47)
const MAGIC:=Rect2(371,652,172,47)
const CURRENT:=Rect2(688,652,175,47)
var t
var here:=0
var index:=0
var hover:=Vector2(-1,-1)
var journal:=false
var rows:=[]
var tasks:=[]
var goal:=""
var tip:=""
var percent:=0
var visits:=0
var jobs:=0


func open(team)->void:
	t=team
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	here=Line.IDS.find(t.zone)
	index=maxi(0,here)
	tasks=Line.Story.journal(t)
	var total:=0
	var done:=0
	for z in Line.IDS:
		var stats:=Line.stats(t,z)
		rows.append(stats)
		total+=stats.total
		done+=stats.done
		visits+=int(Line.visited(t,z))
	for job in tasks: jobs+=int(job.done)
	percent=floori(100.0*(done+jobs)/(total+tasks.size()))


func _anchor(i:int)->Vector2:
	return CHART.position+Vector2(Art.STATIONS[i])*2


func _pin(i:int)->Rect2:
	var w:int=Line.NAMES[i].length()*18+43
	return Rect2(_anchor(i)+Vector2(-w*.5,9),Vector2(w,35))


func _hit(p:Vector2)->int:
	for i in Line.IDS.size():
		if _pin(i).has_point(p) or Rect2(_anchor(i)-Vector2(44,55),Vector2(88,67)).has_point(p): return i
	return -1


func _select(i:int)->void:
	index=posmod(i,Line.IDS.size())
	tip=""
	goal=""
	journal=false
	queue_redraw()


func _find(kind:String)->void:
	var first:=-1
	for offset in range(1,Line.IDS.size()+1):
		var i:=posmod(index+offset,Line.IDS.size())
		var z:String=Line.IDS[i]
		var ids:=Line.elements(z) if kind=="skill" else [kind]
		for id in ids:
			if t.marks.has(Line.flag(z,id)): continue
			if first<0: first=i
			if not Line.allowed(t,z): continue
			_select(i)
			goal=id
			tip="抵达后跟随橙色方向标" if kind!="skill" else "队伍带上"+Line.Power.element(z,id)+"属性伙伴"
			return
	_select(maxi(first,0))
	tip="此类地点已全部探索" if first<0 else "需先走到这张地图"


func _go()->void:
	var z:String=Line.IDS[index]
	if Line.allowed(t,z): depart.emit(z,goal)
	else:
		tip="先击败普通轰雷巨鹿" if not t.marks.has("isle_boss") else Line.HINTS[index]


func handle(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k:int=event.keycode
		match k:
			KEY_B,KEY_BACKSPACE: back.emit()
			KEY_M,KEY_ESCAPE,KEY_T: leave.emit()
			KEY_Q: journal=not journal
			KEY_HOME,KEY_H: _select(maxi(0,here))
			KEY_LEFT,KEY_A,KEY_UP,KEY_W: _select(index-1)
			KEY_RIGHT,KEY_D,KEY_DOWN,KEY_S,KEY_TAB: _select(index+1)
			KEY_C: _find("box")
			KEY_F: _find("wild")
			KEY_E: _find("skill")
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: _go()
			_:
				if k in range(KEY_1,KEY_9): _select(k-KEY_1)
	elif event is InputEventMouse:
		hover=event.position
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT: back.emit()
			elif event.button_index==MOUSE_BUTTON_WHEEL_UP: _select(index-1)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: _select(index+1)
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if BACK.has_point(hover): leave.emit()
				elif WORLD.has_point(hover): back.emit()
				elif BOOK.has_point(hover): journal=not journal
				elif BOX.has_point(hover): _find("box")
				elif TRACK.has_point(hover): _find("wild")
				elif MAGIC.has_point(hover): _find("skill")
				elif CURRENT.has_point(hover): _select(maxi(0,here))
				elif GO.has_point(hover): _go()
				else:
					var n:=_hit(hover)
					if n>=0:
						_select(n)
						if event.double_click: _go()
	queue_redraw()


func _draw()->void:
	if not t: return
	wash()
	shell(Rect2(20,12,1240,70))
	bell(Vector2(61,46),2)
	caption("锈潮群山",Vector2(158,45),31,TEXT,title_face)
	caption("到访  %d / 8"%visits,Vector2(309,45),18,TIDE)
	caption("委托  %d / %d"%[jobs,tasks.size()],Vector2(446,45),18,TIDE)
	caption("区域探索    %d%%"%percent,Vector2(619,35),18,TEXT)
	bar(Rect2(535,53,168,10),percent*.01,SPRING)
	command(WORLD,"B","世界地图",false,WORLD.has_point(hover),16)
	command(BOOK,"Q","站点" if journal else "委托簿",journal,BOOK.has_point(hover),16)
	command(BACK,"Esc","返回",false,BACK.has_point(hover),16)
	shell(Rect2(20,91,856,535))
	_bevel(CHART.grow(3),DEEP,3)
	draw_texture_rect(Art.chart(),CHART,false)
	var over:=_hit(hover)
	for i in Line.IDS.size():
		var z:String=Line.IDS[i]
		var r:=_pin(i)
		var fill:=SUN if index==i else MINT if Line.allowed(t,z) else FOAM
		_bevel(r.grow(3),RUST if index==i else DEEP if over==i else TEXT,6)
		_bevel(r,fill,5)
		caption(str(i+1),r.position+Vector2(16,17),17,RUST)
		caption(Line.NAMES[i],r.get_center()+Vector2(11,0),18,TEXT)
		if i==here or index==i:
			var at:=_anchor(i)-Vector2(0,65)
			diamond(at,12,TEXT)
			diamond(at,8,GOLD if i==here else ACCENT)
	shell(Rect2(888,91,372,535))
	if journal: _jobs()
	else: _info()
	shell(Rect2(20,639,1240,72))
	command(BOX,"C","宝箱",false,BOX.has_point(hover))
	command(TRACK,"F","足迹",false,TRACK.has_point(hover))
	command(MAGIC,"E","属性互动",false,MAGIC.has_point(hover),16)
	caption("1–8   选站",Vector2(614,676),17,TIDE)
	command(CURRENT,"H","所在地",false,CURRENT.has_point(hover),16)
	var chosen:String=Line.IDS[index]
	if Line.allowed(t,chosen): command(GO,"Enter","前往"+Line.NAMES[index],true,GO.has_point(hover))
	else: badge(GO,"快旅未开放",WASH,19,SUB)


func _jobs()->void:
	caption("沿线委托",Vector2(1074,133),27,TEXT,title_face)
	var i:=0
	for row in tasks:
		var y:=170+109*i
		var box:=Rect2(907,y,334,99)
		tile(box,false,false,WASH if row.done else FOAM)
		caption(row.title,Vector2(1017,y+23),19,TEXT)
		caption("已交付" if row.done else "追踪中",Vector2(1179,y+23),16,TIDE if row.done else RUST)
		var parts:PackedStringArray=row.text.split(" · ")
		caption(parts[0],Vector2(1074,y+52),fit_px(parts[0],311,17),TIDE)
		caption(parts[-1],Vector2(1074,y+78),16,SUB)
		i+=1


func _info()->void:
	var z:String=Line.IDS[index]
	caption(Line.NAMES[index],Vector2(1074,137),29,TEXT,title_face)
	var note:String=Line.HINTS[index]
	caption(note,Vector2(1074,177),fit_px(note,326,17),SUB)
	var data:Dictionary=rows[index]
	var ratio:=float(data.done)/float(data.total)
	var base:=Line.flag(z,"")
	divider(914,198,321)
	caption("本站探索   %d / %d"%[data.done,data.total],Vector2(995,227),19,TIDE)
	caption("%d%%"%floori(100*ratio),Vector2(1191,227),19,TEXT)
	bar(Rect2(913,248,320,10),ratio)
	var list:=[["到访",Line.visited(t,z)],["班组补给箱",t.marks.has(base+"box")],["足迹奇遇",t.marks.has(base+"wild")]]
	for id in Line.elements(z):
		var e:=Line.Power.element(z,id)
		list.append([e+"系   ·   "+Line.Power.ACTIONS[e],t.marks.has(base+id)])
	for id in {"rust":["scout"],"dock":["guard"],"works":["elite","power"],"hangar":["boss","hard"]}.get(z,[]):
		list.append([Line.title(z,id),t.marks.has(base+id)])
	for i in list.size():
		var y:=289+i*34
		var ok:bool=list[i][1]
		diamond(Vector2(926,y),5,SPRING if ok else LINE)
		caption(list[i][0],Vector2(1020,y),17,TEXT)
		caption("已完成" if ok else "未完成",Vector2(1174,y),16,TIDE if ok else RUST)
	tile(Rect2(908,497,332,105),false,false,GLASS)
	var line:String=Line.TIPS[z]
	if t.marks.has(base+"wild"): line="已完成奇遇 · "+Line.Story.Species.DATA[Line.PICKS[z]][0]
	caption(line,Vector2(1074,528),fit_px(line,313,18),TIDE)
	var help:="到访后开放站点传送"
	if not t.marks.has("isle_boss"): help="击败普通轰雷巨鹿后通车"
	elif Line.allowed(t,z): help="按 Enter 前往，Q 查看委托"
	if tip!="": help=tip
	caption(help,Vector2(1074,570),fit_px(help,310,17),TEXT)
