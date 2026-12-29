extends "res://ui/porcelain.gd"
## 方向键与 Enter 能完成全部操作。数字键或点击队员可替换默认人选。
signal closed(message: String)
signal cue(key: String)

const Work := preload("res://core/pair_work.gd")
const Sites := preload("res://world/pair_sites.gd")
const Actor := preload("res://art/life/pair_actor.gd")
const Roster := preload("res://art/duel/roster.gd")
const Tidal := preload("res://art/tidal/atlas.gd")
const Catalog := preload("res://art/rare/catalog.gd")
const JourneyZones := preload("res://core/journey.gd")
const AMBER_TONE := Color("f58838")
const EXIT := Rect2(1070,19,174,47)
const RESET := Rect2(418,628,140,45)
const HELP := Rect2(570,628,168,45)
const GO := Rect2(960,628,262,45)
const CENTER := Vector2(820,279)
const ACTION_SECONDS := 1.55
const MOVE_CUE := {"水":"water","火":"fire","木":"switch","雷":"thunder","冰":"water",
	"光":"sonar","风":"switch","暗":"sonar","土":"switch","无":"confirm",
	"ex11":"switch","ex34":"switch","bay03":"water","bay08":"sonar","sky03":"water","sky11":"switch"}
const LABELS := {
	"steam":"水 4 格    汽 3 格","magnetite":"左北 · 中南 · 右北","prism":"向右 · 向上 · 向右",
	"canopy":"奏出四拍风声","eclipse":"排好三道星轨","maple":"左缘 1 道   中脉 3 道   右缘 2 道",
	"burrow":"找出五层铜脉","sprout":"每畦 2 滴水","chime":"回敲五声贝鸣",
	"dew":"大杯 4 滴    小杯 3 滴","rotor":"三轮全部上右轴",
}
const MOTION := {
	"steam":["把海水注入铜釜","点燃炉芯，汽哨响了"],
	"magnetite":["稳住砂里的底座","放出电弧，校正磁针"],
	"prism":["凝出一排冰镜","让光穿过盐晶"],
	"canopy":["牵起垂下的藤管","送一阵风穿过琴管"],
	"eclipse":["在日轮上投下星影","用岩钉固定三道星轨"],
	"maple":["沿叶脉裁出枫叶邮戳"],"burrow":["听着地下的振动挖出铜脉"],
	"sprout":["踩实种荚，催发新芽"],"chime":["开合贝壳，为古钟和声"],
	"dew":["用须尖的露珠引回清泉"],"rotor":["卷起旋风，升起引航帆"],
}
const TONES := {"水":"ace6fa","火":"ffc1a1","木":"bceba7","雷":"ffdf83","土":"e9c49b",
	"冰":"d6f4ff","风":"b5ecda","光":"fff3ab","暗":"dbc6fa","无":"dce6eb"}
var trip
var row: Dictionary
var spec: Dictionary
var board := Work.new()
var slots: Array[int] = []
var actors := [Actor.new(),Actor.new()]
var scene: Texture2D
var focus := 0
var pointer := Vector2(-1,-1)
var notice := ""
var message := ""
var seconds := 0.
var cast := -1.
var finished := false
var leaving := false


func setup(t, id: String) -> void:
	trip=t
	board.reset(id)
	row=Work.SITES[id]
	spec=Work.PUZZLES[id]
	notice=""
	message=""
	pointer=Vector2(-1,-1)
	focus=0
	seconds=0.
	cast=-1.
	leaving=false
	finished=Work.info(t,id).done
	slots.clear()
	for role in row.roles: slots.append(Work.find_member(t.party,role))
	var folder: String = "world"
	if row.zone in JourneyZones.BAY_ZONES: folder="art/bay"
	elif row.zone in JourneyZones.SKY_ZONES: folder="art/sky_world"
	elif row.zone=="mine": folder="art/ridge"
	scene=load("res://%s/%s.png"%[folder,row.zone])
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()


func _process(delta: float) -> void:
	if trip==null or leaving: return
	seconds+=delta
	if cast>=0:
		var before:=cast
		cast+=delta
		for i in slots.size():
			var beat:=i*ACTION_SECONDS+.63
			if before<beat and cast>=beat: cue.emit(MOVE_CUE[row.roles[i]])
		if cast>=slots.size()*ACTION_SECONDS:
			cast=-1.
			cue.emit("chest")
	queue_redraw()


func _leave() -> void:
	if leaving: return
	leaving=true
	closed.emit(message)


func _team(i: int) -> Rect2:
	return Rect2(47,151+66*i,303,60)


func _action(i: int) -> Rect2:
	return Rect2(418+272*i,562,260,48)


func _name(unit: Dictionary) -> String:
	var actual := Work.Forms.title(unit.id,unit.get("stage",0))
	return unit.nickname if not unit.get("nickname","").is_empty() else actual


func _pick(i: int) -> void:
	if finished or i<0 or i>=trip.party.size(): return
	var unit: Dictionary=trip.party[i]
	for n in slots.size():
		if Work.matches(unit,row.roles[n]):
			slots[n]=i
			notice=_name(unit)+"已就位。"
			cue.emit("click")
			return
	notice=_name(unit)+"不符合这处机关的要求。"


func _press(i: int) -> void:
	if i not in [0,1,2] or finished or -1 in slots or board.solved(): return
	focus=i
	notice=board.move(i)
	cue.emit("cancel" if notice else ("confirm" if board.solved() else "click"))


func _hint() -> void:
	if finished or -1 in slots or board.solved(): return
	var best:=board.suggestion()
	if best>=0:
		focus=best
		notice="下一步可以试试「"+spec.keys[best]+"」。"


func _reset() -> void:
	if finished or -1 in slots: return
	board.reset(board.id)
	notice="机关已复位，伙伴选择保留。"
	focus=0


func _accept() -> void:
	if cast>=0:
		cast=-1.
		cue.emit("chest")
		return
	if finished or -1 in slots:
		_leave()
		return
	if not board.solved():
		_press(focus)
		return
	var helpers: Array = []
	for slot in slots:
		if slot>=trip.party.size():
			notice="队伍有变化，请重新选伙伴。"
			return
		helpers.append(trip.party[slot])
	# 确认时统一结算。演出即使被跳过也不会少发或多发。
	notice=board.settle(trip,helpers)
	if not notice.is_empty(): return
	finished=true
	message="%s完成协作，获得%s。"%[row.title,Work.reward_text(board.id)]
	cast=0.


func handle(e: InputEvent) -> void:
	if trip==null or leaving: return
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int=e.keycode
		pointer=Vector2(-1,-1)
		if k==KEY_ESCAPE: _leave()
		elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: _accept()
		elif not finished:
			if k>=KEY_1 and k<=KEY_6: _pick(k-KEY_1)
			elif k in [KEY_LEFT,KEY_UP,KEY_A]: focus=posmod(focus-1,3)
			elif k in [KEY_RIGHT,KEY_DOWN,KEY_D,KEY_TAB]: focus=(focus+1)%3
			elif k==KEY_R: _reset()
			elif k==KEY_H: _hint()
			elif k in [KEY_Q,KEY_W,KEY_E]: _press([KEY_Q,KEY_W,KEY_E].find(k))
	elif e is InputEventMouseMotion:
		pointer=e.position
	elif e is InputEventMouseButton and e.pressed:
		pointer=e.position
		if e.button_index==MOUSE_BUTTON_RIGHT: _leave()
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if EXIT.has_point(pointer): _leave()
			elif GO.has_point(pointer): _accept()
			elif not finished:
				if RESET.has_point(pointer): _reset()
				elif HELP.has_point(pointer): _hint()
				for i in trip.party.size():
					if _team(i).has_point(pointer): _pick(i)
				for i in 3:
					if _action(i).has_point(pointer): _press(i)
	if not leaving: queue_redraw()


func _text(s: String, x: float, y: float, w: float, size_px: int, color:=TEXT) -> void:
	caption(s,Vector2(x,y),fit_px(s,w,size_px),color)


func _portrait(unit: Dictionary, box: Rect2, facing:=0) -> void:
	var family: String=unit.id
	var stage: int=unit.get("stage",0)
	var tex: Texture2D
	var faces_left: bool
	if unit.get("rare",false):
		var card:=Catalog.get_form(family,stage)
		if card.is_empty(): return
		tex=card.rare
		faces_left=card.left
	else:
		tex=Roster.texture(Work.Forms.art(family,stage))
		faces_left=Tidal.left(family,stage) if family.begins_with("sky") or family.begins_with("bay") or (family.length() >= 5 and (family.begins_with("bud") or family.begins_with("sun"))) else family not in ["ember","tide"]
	if not tex: return
	var size:=tex.get_size()
	size=(size*minf(box.size.x/size.x,box.size.y/size.y)).round()
	var at:=box.get_center()
	if facing!=0: at.y=box.end.y-size.y*.5
	var flip:=facing!=0 and (facing==1)==faces_left
	draw_set_transform(at.round(),0,Vector2(-1 if flip else 1,1))
	draw_texture_rect(tex,Rect2((-size/2).round(),size),false)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw() -> void:
	if trip==null: return
	wash()
	draw_rect(Rect2(0,0,1280,82),Color("103d51"))
	draw_rect(Rect2(0,79,1280,3),GOLD)
	bell(Vector2(55,41),2)
	caption("伙伴协作",Vector2(169,41),34,GOLD,title_face)
	badge(Rect2(279,22,165,38),Work.Habitats.ZONES.get(row.zone,"赤铜矿场"),GLASS,19)
	caption(row.title,Vector2(595,41),30,FOAM)
	badge(Rect2(812,22,232,38),("已领取  " if finished and cast<0 else "首次  ")+Work.reward_text(board.id),SUN,18,RUST)
	command(EXIT,"Esc","返回地图",false,EXIT.has_point(pointer))
	_draw_team()
	_draw_stage()
	shell(Rect2(389,359,863,337))
	if finished: _result()
	elif -1 in slots: _absent()
	else: _puzzle()


func _draw_team() -> void:
	shell(Rect2(28,98,341,598))
	caption("同行队伍",Vector2(106,124),22,TEXT)
	var revisit:=finished and message.is_empty()
	_text("回访" if revisit else ("当前人选" if finished else "按 1–6 或点选"),268,125,156,16,SUB)
	for i in 6:
		var box:=_team(i)
		var y:=box.get_center().y
		if i>=trip.party.size():
			tile(box,false,false,WASH)
			caption("空位",box.get_center(),17,SUB)
			continue
		var unit: Dictionary=trip.party[i]
		var n:=-1 if revisit else slots.find(i)
		var kind: String=Work.Species.DATA[unit.id][1]
		var rare: bool=unit.get("rare",false)
		tile(box,n>=0,not finished and box.has_point(pointer))
		cap(Rect2(57,y-13,26,27),str(i+1),n>=0,15)
		_portrait(unit,Rect2(88,y-25,57,50))
		_text(_name(unit),219,y-10,142,19,TEXT)
		var detail:=("珍稀 · " if rare else "")+Work.Forms.title(unit.id,unit.get("stage",0))
		_text(detail if unit.get("nickname","") or rare else "Lv. %d"%unit.get("level",1),219,y+13,138,15,RUST if rare else SUB)
		badge(Rect2(299,y-15,39,30),kind,Color(TONES[kind]),18)
	divider(49,557,297)
	if revisit:
		_text("协作已完成",198,592,300,22,TIDE)
		_text("回访无需带上原来的伙伴。",198,641,300,17,SUB)
		return
	for i in slots.size():
		var y:=588+44*i
		badge(Rect2(51,y-15,140,30),Work.role_name(row.roles[i]),MINT if slots[i]>=0 else SUN,17)
		var owner: String=_name(trip.party[slots[i]]) if slots[i]>=0 else "未在队中"
		_text(owner,270,y,144,17,TIDE if slots[i]>=0 else RUST)
	if slots.size()==1: _text("家族所有进化阶段均可协作",198,630,295,16,SUB)
	_text("保留形态，不耗 EP 或技能槽",198,665,299,16,SUB)


func _draw_stage() -> void:
	shell(Rect2(389,98,863,246))
	var view:=Rect2(401,110,839,220)
	var crop:=Rect2(row.at-Vector2(228,94),Vector2(456,120))
	draw_texture_rect_region(scene,view,crop)
	draw_rect(view,Color("062f443d"))
	for i in 3:
		var p:=CENTER-Vector2(0,3)
		draw_set_transform(p,0,Vector2(1,.23))
		draw_circle(Vector2.ZERO,140-10*i,Color("07273933"))
		draw_arc(Vector2.ZERO,140-10*i,0,TAU,64,GOLD if i==0 else Color("eefff9a3"),2.)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	var acting:=floori(cast/ACTION_SECONDS) if cast>=0 else -1
	var restored:=finished and (cast<0 or cast>=ACTION_SECONDS*slots.size()-.73)
	var stage_label: String="家族专属" if slots.size()==1 else "双属性装置"
	if finished: stage_label="协作中" if cast>=0 else "协作完成"
	badge(Rect2(414,122,134,31),stage_label,DEEP,17,FOAM)
	if acting>=0: badge(Rect2(1080,122,144,31),"协作 %d / %d"%[acting+1,slots.size()],GOLD,17)
	if finished and message.is_empty():
		Sites.paint(self,board.id,CENTER,seconds,true,2.8)
		return
	var device:=CENTER+Vector2(68 if slots.size()==1 else 0,0)
	Sites.paint(self,board.id,device,seconds,restored,2.5)
	for n in slots.size():
		var spot:=device+Vector2(-136 if n==0 else 136,2)
		var role: String=row.roles[n]
		var member: Dictionary=trip.party[slots[n]] if slots[n]>=0 else {}
		if member.is_empty():
			medallion(spot-Vector2(0,51),37,IVORY)
			caption("？",spot-Vector2(0,51),36,DEEP)
		elif acting==n:
			var kind:=role if role in Work.EXAMPLE else board.id
			actors[n].draw(self,member,kind,spot,cast-ACTION_SECONDS*n,2.,n==1)
		else:
			var lift:=roundf(sin(seconds*3+2*n)*2)
			draw_set_transform(spot,0,Vector2(1,.18))
			draw_circle(Vector2.ZERO,58,Color("11224379"))
			draw_set_transform_matrix(Transform2D.IDENTITY)
			_portrait(member,Rect2(spot.x-71,spot.y-99+lift,142,99),1 if n==0 else -1)
		badge(Rect2(spot.x-110,293,220,28),Work.role_name(role) if member.is_empty() else _name(member),SUN if member.is_empty() else GLASS,16)


func _result() -> void:
	var mid:=Vector2(820,436)
	medallion(mid,42,GOLD)
	if cast>=0:
		var n:=floori(cast/ACTION_SECONDS)
		bell(mid,3)
		_text(_name(trip.party[slots[n]])+"    "+MOTION[board.id][n],820,518,740,27,TIDE)
		bar(Rect2(600,568,440,14),cast/(ACTION_SECONDS*slots.size()))
	else:
		star(mid,23,AMBER_TONE)
		_text(row.result,820,516,784,24,TIDE)
		badge(Rect2(664,556,312,42),"已领取   "+Work.reward_text(board.id),SUN,21,RUST)
	_text("机关的变化会保留在这片区域。",633,650,405,17,SUB)
	command(GO,"Enter","跳过演出" if cast>=0 else "返回地图",true,GO.has_point(pointer))


func _absent() -> void:
	_text("请把对应伙伴带进队伍",820,397,780,24,TIDE)
	for i in slots.size():
		var role: String=row.roles[i]
		var y:=449+i*64 if slots.size()>1 else 480
		tile(Rect2(429,y-26,782,52),false,false,PALE if slots[i]>=0 else SUN)
		_text(Work.role_name(role),532,y,172,19)
		var msg: String
		if slots[i]>=0: msg=_name(trip.party[slots[i]])+"已就位"
		elif Work.find_member(trip.storage,role)>=0:
			var helper: Dictionary=trip.storage[Work.find_member(trip.storage,role)]
			msg="仓库中有"+_name(helper)+"，回到地图后按 P 调入队伍。"
		else: msg="寻找"+Work.Forms.title(Work.family(role),0)+"    "+Work.location(role)
		_text(msg,907,y,554,19,TIDE if slots[i]>=0 else RUST)
	_text(notice if notice else "任意进化阶段和珍稀形态都能帮忙。",820,586,759,19,SUB)
	command(GO,"Enter","返回地图",true,GO.has_point(pointer))


func _puzzle() -> void:
	var solved:=board.solved()
	badge(Rect2(419,379,93,32),"目标",DEEP,18,FOAM)
	_text(LABELS[board.id],812,395,568,23)
	badge(Rect2(1111,379,111,32),"%d 步"%board.steps,WASH,17,SUB)
	_text(spec.clue,820,433,790,19,SUB)
	_diagram()
	var status: String=notice
	if status.is_empty():
		status="机关已就位，按 Enter 请伙伴启动。" if solved else "← → 选择，Enter 执行。也可直接按 Q、W、E。"
	_text(status,820,539,788,17,RUST if notice else TIDE)
	if solved:
		badge(Rect2(418,562,804,48),"调试完成    ·    "+Work.info(trip,board.id).need,MINT,21)
	else:
		for i in 3:
			var box:=_action(i)
			command(box,["Q","W","E"][i],spec.keys[i],focus==i,box.has_point(pointer) or focus==i,19)
	command(RESET,"R","复位",false,RESET.has_point(pointer))
	if not solved: command(HELP,"H","下一步提示",false,HELP.has_point(pointer))
	command(GO,"Enter","启动协作" if solved else "执行选中操作",true,GO.has_point(pointer))


func _diagram() -> void:
	var a:=board.cells
	var goal: Array=spec.goal
	if board.id=="rotor":
		for i in 3:
			var x:=574+246*i
			_bevel(Rect2(x-96,455,192,64),SUN if a[3]==i+1 else WASH,8)
			draw_rect(Rect2(x-3,461,6,49),DEEP)
			draw_rect(Rect2(x-70,510,140,4),DEEP)
			var base:=505
			for j in [2,1,0]:
				if a[j]!=i+1: continue
				var w: int=30+17*j
				_bevel(Rect2(x-w,base-8,2*w,12),TEXT,4)
				_bevel(Rect2(x-w+2,base-7,2*w-4,9),[GOLD,MINT,ACCENT][j],3)
				base-=14
		return
	var span:=minf(247,780./a.size())
	for i in a.size():
		var x:=820+(i-(a.size()-1)*.5)*span
		var y:=488
		var v: int=a[i]
		var ok: bool=v==goal[i]
		tile(Rect2(x-span*.47,456,span*.94,62),ok,false,PALE)
		if board.id=="burrow":
			for j in 3:
				var px:=x+(j-1)*26
				diamond(Vector2(px,y),9,AMBER_TONE if j+1==goal[i] else LINE)
				if v==j+1: star(Vector2(px,y),6,FOAM)
			continue
		var label: String
		if board.id in ["steam","sprout","dew","maple"]:
			var names: Array={"steam":["水","汽"],"dew":["大杯","小杯"],"sprout":["左畦","中畦","右畦"],"maple":["左缘","中脉","右缘"]}[board.id]
			var count: int=6
			if board.id=="dew": count=5 if i==0 else 3
			if board.id=="maple": count=3
			for j in count:
				var bx:=x+(j-(count-1)*.5)*22
				_bevel(Rect2(bx-9,y+9,18,9),DEEP if j<v else LINE,3)
			label="%s   %d / %d"%[names[i],v,count]
			y-=9
		else:
			match board.id:
				"magnetite": label=["南 ↓","北 ↑"][v]
				"prism": label=["↑ 上","→ 右","↓ 下","← 左"][v]
				"eclipse": label=["内轨","中轨","外轨"][i]+"   "+["","日","月","星"][v]
				"canopy": label=["·","中","低","高"][v]
				"chime": label=["·","白","金","青"][v]
		_text(label,x,y,span*.86,20,TIDE if ok else TEXT)
