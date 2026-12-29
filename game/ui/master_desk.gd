extends Control
## 大师赛报名台。世界菜单负责显示、保存与创建战斗，本面板只转交这次报名的副本。
signal closed
signal compete(entry: Dictionary)

const Masters := preload("res://core/masters.gd")
const Supplies := preload("res://core/supplies.gd")
const Venues := preload("cup_venues.gd")
const Style := preload("porcelain.gd")
const Portrait := preload("unit_portrait.gd")
const Life := preload("res://art/life/sprites.gd")
const NAVY := Color("0c334a")
const GOLD := Color("ffdb87")
const PAPER := Color("fff6df")
const MINT := Color("9cebe0")
const TYPE_COLORS := {"火":"ffcc95","水":"99e6ff","木":"b1ec8f","雷":"ffe674","土":"edc389",
	"风":"a9f0d4","冰":"c7f4ff","光":"fff0a8","暗":"dbc1f8","无":"dde4e7"}
const RECORD := Rect2(890,16,168,46)
const BACK := Rect2(1072,16,181,46)
const ROTATE := Rect2(987,179,127,36)
const RESET := Rect2(1121,179,116,36)
const GO := Rect2(918,636,329,59)
const MEDALS := [
	Rect2(46,15,437,447),Rect2(550,15,440,447),Rect2(1053,15,441,447),
	Rect2(45,532,441,453),Rect2(550,531,440,454),Rect2(1041,535,463,446)]
var t
var index := 0
var picks := []
var candidates := []
var rivals := []
var invited := []
var card := {}
var portrait: Texture2D
var venue: Texture2D
var _medals: Texture2D
var _ticket: Masters
var _book := false
var _cursor := 0
var _note := ""
var _hover := -1
var _pointer := Vector2(-1,-1)
var _pad: Style


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	_pad=Style.new()
	add_child(_pad)
	_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pad.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_pad.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	_pad.draw.connect(_paint)
	_medals=Life._sheet("res://art/masters/medals.png")


func setup(progress) -> void:
	t=progress
	_ticket=null
	_book=false
	_select(Masters.next_match(t))


func _select(n: int, keep:=false) -> void:
	index=posmod(n,Masters.COUNT)
	card=Masters.card(index)
	candidates=Masters.roster(t,index)
	rivals=Masters.team(index)
	invited=Masters.guests(index)
	if not keep or not Masters.reason(t,index,candidates,picks).is_empty():
		picks=range(mini(card.size,candidates.size()))
	portrait=load("res://art/arena/rival%02d.png"%card.rival)
	venue=Venues.ART[card.venue]
	_hover=-1
	_note=""
	_pad.queue_redraw()


func resume() -> void:
	_ticket=null
	_pointer=Vector2(-1,-1)
	_select(index,true)


func settle(state: Dictionary) -> Dictionary:
	if _ticket==null: return {}
	return _ticket.settle(state)


func _start() -> void:
	if _ticket!=null: return
	_note=Masters.reason(t,index,candidates,picks)
	if not _note.is_empty():
		_pad.queue_redraw()
		return
	var application := Masters.new()
	if not application.register(t,index,picks):
		_select(index)
		_note="队伍已变化，请重新确认。"
		return
	_ticket=application
	compete.emit({"lineup":application.lineup,"opponents":application.opponents,
		"bag":application.bag,"title":"大师赛 · "+card.name+"  "+card.coach.name,
		"portrait":portrait,"venue":venue})


func _choose(i: int) -> void:
	if i<0 or i>=candidates.size(): return
	_note=""
	_hover=i
	if i in picks: picks.erase(i)
	elif picks.size()<card.size: picks.append(i)
	else: _note="已选满，请先点一位已选伙伴，再选替换者。"
	_pad.queue_redraw()


func _rotate() -> void:
	if picks.size()>=2: picks.append(picks.pop_front())
	_note=""
	_pad.queue_redraw()


func _records() -> void:
	_book=not _book
	_cursor=index
	_pointer=Vector2(-1,-1)
	_pad.queue_redraw()


func _exit() -> void:
	if _book: _records()
	else: closed.emit()


func _tab(i: int) -> Rect2:
	return Rect2(24+i*248,89,240,65)


func _race(i: int) -> Rect2:
	return Rect2(24+371*i,166,364,53)


func _row(i: int) -> Rect2:
	return Rect2(789,224+i*56,448,52)


func _record_row(i: int) -> Rect2:
	return Rect2(44+603*(i%2),165+85*floori(i/2.),587,77)


func _key(key: Key) -> void:
	if key==KEY_ESCAPE:
		_exit()
		return
	if key==KEY_TAB:
		_records()
		return
	if _book:
		match key:
			KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D: _cursor=_cursor^1
			KEY_UP,KEY_W: _cursor=posmod(_cursor-2,Masters.COUNT)
			KEY_DOWN,KEY_S: _cursor=posmod(_cursor+2,Masters.COUNT)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				_book=false
				_select(_cursor)
		return
	match key:
		KEY_LEFT,KEY_A: _select(index-2)
		KEY_RIGHT,KEY_D: _select(index+2)
		KEY_UP,KEY_DOWN,KEY_W,KEY_S: _select(index^1)
		KEY_R: _select(index)
		KEY_F: _rotate()
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: _start()
		_:
			if key>=KEY_1 and key<=KEY_6: _choose(key-KEY_1)


func _mouse(button: MouseButton) -> void:
	if button==MOUSE_BUTTON_RIGHT:
		_exit()
		return
	if button==MOUSE_BUTTON_WHEEL_UP or button==MOUSE_BUTTON_WHEEL_DOWN:
		var step := 1 if button==MOUSE_BUTTON_WHEEL_DOWN else -1
		if _book: _cursor=posmod(_cursor+step,Masters.COUNT)
		else: _select(index+step)
		return
	if button!=MOUSE_BUTTON_LEFT: return
	if BACK.has_point(_pointer):
		_exit()
		return
	if RECORD.has_point(_pointer):
		_records()
		return
	if _book:
		for i in Masters.COUNT:
			if _record_row(i).has_point(_pointer):
				_book=false
				_select(i)
		return
	if GO.has_point(_pointer): _start()
	elif RESET.has_point(_pointer): _select(index)
	elif ROTATE.has_point(_pointer): _rotate()
	else:
		for i in 5:
			if _tab(i).has_point(_pointer): _select(i*2)
		for i in 2:
			if _race(i).has_point(_pointer): _select(index-index%2+i)
		for i in candidates.size():
			if _row(i).has_point(_pointer): _choose(i)


func handle(e: InputEvent) -> void:
	if t==null or _ticket!=null or not visible: return
	if e is InputEventKey and e.pressed and not e.echo:
		_pointer=Vector2(-1,-1)
		_hover=-1
		_key(e.keycode)
	elif e is InputEventMouse:
		_pointer=e.position
		_hover=-1
		if not _book:
			for i in candidates.size():
				if _row(i).has_point(_pointer): _hover=i
		if e is InputEventMouseButton and e.pressed: _mouse(e.button_index)
	else: return
	_pad.queue_redraw()


func _icon(tex: Texture2D, box: Rect2) -> void:
	if tex==null: return
	var size := tex.get_size()
	var extent := size*minf(box.size.x/size.x,box.size.y/size.y)
	_pad.draw_texture_rect(tex,Rect2((box.get_center()-.5*extent).round(),extent.round()),false)


func _stamp(i: int, p: Vector2, width: float, tone:=Color.WHITE) -> void:
	var size: Vector2 = MEDALS[i].size
	size*=width/maxf(size.x,size.y)
	_pad.draw_texture_rect_region(_medals,Rect2((p-size*.5).round(),size.round()),MEDALS[i],tone)


func _text(value: String, box: Rect2, px: int, color:=Style.TEXT, face: Font=null) -> void:
	_pad.caption(value,box.get_center(),_pad.fit_px(value,box.size.x,px,face),color,face)


func _tag(unit: Dictionary, p: Vector2) -> void:
	_pad.diamond(p,15,NAVY)
	_pad.diamond(p,13,Color(TYPE_COLORS[unit.element]))
	_pad.caption(unit.element,p,14,NAVY)


func _paint() -> void:
	if t==null or card.is_empty(): return
	_pad.wash()
	_pad.draw_rect(Rect2(0,0,1280,77),NAVY)
	_pad.draw_rect(Rect2(0,75,1280,3),GOLD)
	_stamp(5,Vector2(60,38),64)
	_pad.caption("航线大师赛",Vector2(188,40),34,GOLD,_pad.title_face)
	var passes := Masters.total(t)
	_pad.caption("航线大师" if passes==Masters.COUNT else "通过 %02d / 10"%passes,Vector2(386,38),19,Style.WHITE)
	for i in Masters.COUNT:
		_pad.draw_rect(Rect2(463+37*i,33,29,10),GOLD if Masters.cleared(t,i) else Color("346375"))
	_pad.command(RECORD,"Tab","报名台" if _book else "战绩册",_book,RECORD.has_point(_pointer))
	_pad.command(BACK,"Esc","返回报名" if _book else "返回地图",false,BACK.has_point(_pointer))
	if _book:
		_draw_book()
		return
	for i in Masters.GROUPS.size():
		var box := _tab(i)
		var pos := box.get_center()
		var on := index/2==i
		_pad.tile(box,on,box.has_point(_pointer))
		_stamp(i,pos-Vector2(86,0),49)
		_pad.caption(Masters.GROUPS[i],pos-Vector2(2,0),19,Style.TIDE if on else Style.TEXT)
		var done := int(Masters.cleared(t,2*i))+int(Masters.cleared(t,2*i+1))
		_pad.badge(Rect2(pos+Vector2(59,-13),Vector2(47,26)),"%d/2"%done,GOLD if done==2 else Style.WASH,15)
	_matches()
	_side()
	_footer()


func _matches() -> void:
	for i in 2:
		var n := index-index%2+i
		var r := _race(i)
		var p := r.position
		_pad.tile(r,n==index,r.has_point(_pointer))
		_pad.caption("%02d"%(n+1),p+Vector2(34,26),19,Style.TIDE)
		_pad.caption(Masters.DATA[n].name,p+Vector2(148,26),21,Style.TEXT)
		var verdict := "已通过" if Masters.cleared(t,n) else ("可报名" if Masters.unlocked(t) else "待开放")
		_pad.badge(Rect2(p+Vector2(258,11),Vector2(90,30)),verdict,
			GOLD if Masters.cleared(t,n) else Style.GLASS,16)
	_pad.shell(Rect2(24,228,735,381))
	var box := Rect2(34,238,715,154)
	var width := float(venue.get_width())
	_pad.draw_texture_rect_region(venue,box,Rect2(0,venue.get_height()*.24,width,width*box.size.y/box.size.x))
	_pad.draw_primitive(PackedVector2Array([box.position,Vector2(749,238),box.end,Vector2(34,392)]),
		PackedColorArray([Color("06314a0a"),Color("06182bfc"),Color("001e32ff"),Color("01335649")]),PackedVector2Array())
	_icon(portrait,Rect2(48,238,180,154))
	_pad.caption(card.coach.title+" · "+card.coach.name,Vector2(480,278),30,Style.WHITE,_pad.title_face,2,NAVY)
	_text("「"+card.line+"」",Rect2(213,302,525,32),18,PAPER,_pad.regular)
	_pad.caption("%s   ·   Lv.%d   ·   %d 对 %d"%[Venues.TITLES[card.venue],card.level,card.count,rivals.size()],Vector2(480,360),18,MINT)
	_pad.caption("对方首发在左",Vector2(111,416),16,Style.TIDE)
	_text(card.rule,Rect2(196,396,545,39),18)
	var dx := 704./rivals.size()
	for j in rivals.size():
		var foe: Dictionary = rivals[j]
		var rect := Rect2(42+j*dx,437,dx-7,105)
		var mid := rect.get_center()
		_pad.tile(rect,false,false,Style.PALE)
		_icon(Portrait.texture(foe),Rect2(mid-Vector2(40,47),Vector2(80,68)))
		_tag(foe,rect.position+Vector2(20,21))
		_text(foe.name,Rect2(rect.position+Vector2(3,72),Vector2(rect.size.x-6,26)),16)
	_pad.divider(46,552,685)
	var received: bool = Masters.cleared(t,index) and not Masters.prize_pending(t,index)
	var word := "已领" if received else ("待补领" if Masters.prize_pending(t,index) else "首胜")
	_pad.badge(Rect2(45,565,76,28),word,Style.GLASS if received else GOLD,16)
	_text("%d 金币  +  %s ×1"%[card.coins,card.prize_name],Rect2(128,558,276,41),18)
	var meds := []
	for key in card.bag: meds.append(Supplies.name_of(key)+"×"+str(card.bag[key]))
	_text("场内  "+("无药品" if meds.is_empty() else "  ".join(meds)),Rect2(400,558,345,42),17,Style.SUB)


func _side() -> void:
	_pad.shell(Rect2(774,166,482,443))
	_pad.caption("参赛顺序",Vector2(852,197),22,Style.TEXT)
	_pad.badge(Rect2(913,183,61,29),"%d/%d"%[picks.size(),card.size],Style.MINT,17)
	_pad.command(ROTATE,"F","换首发",false,ROTATE.has_point(_pointer),15)
	_pad.command(RESET,"R","重置",false,RESET.has_point(_pointer),15)
	var borrowed := 0
	for i in candidates.size():
		var row := _row(i)
		var y := row.get_center().y
		var member: Dictionary = candidates[i]
		var unit: Dictionary = member.unit
		var order := picks.find(i)
		var loan: bool = member.slot<0
		if loan: borrowed+=1
		_pad.tile(row,order>=0,row.has_point(_pointer))
		_pad.cap(Rect2(801,y-14,28,28),str(i+1),false,15)
		_icon(Portrait.texture(unit),Rect2(835,y-23,55,46))
		if unit.get("rare",false): Portrait.mark(_pad,Vector2(882,y-13))
		_tag(unit,Vector2(911,y))
		var name_text: String = unit.get("nickname","")
		if name_text=="": name_text=unit.name
		_text(name_text,Rect2(931,y-18,132,36),18)
		_pad.badge(Rect2(1068,y-14,71,28),"借将" if loan else "队伍 "+str(member.slot+1),
			Style.SUN if loan else Style.WASH,15)
		var pos := "候补" if order<0 else ("首发" if order==0 else "第 %d 位"%(order+1))
		_pad.badge(Rect2(1147,y-14,79,28),pos,Style.DEEP if order==0 else (Style.MINT if order>0 else Style.WASH),
			16,Style.WHITE if order==0 else Style.SUB)
	var filled := candidates.size()
	if not invited.is_empty() and filled<=4:
		for i in invited.size():
			var row := _row(filled)
			var y := row.get_center().y
			var unit: Dictionary = invited[i]
			_pad.tile(row,false,false,Style.SUN)
			_pad.star(Vector2(815,y),12,Style.BRASS)
			_icon(Portrait.texture(unit),Rect2(835,y-23,55,46))
			_tag(unit,Vector2(911,y))
			_text(unit.name,Rect2(931,y-18,132,36),18)
			_pad.badge(Rect2(1068,y-14,71,28),"特邀",GOLD,15)
			_pad.badge(Rect2(1147,y-14,79,28),"第 %d 位"%(3+i),Style.WHITE,16)
			filled+=1
	if filled<6: _scout(filled)
	var note := "仅列符合条件的伙伴  ·  缺额补入 %d 位借将"%borrowed
	if not invited.is_empty() and candidates.size()>4:
		note="特邀   ③ "+invited[0].name+"    ④ "+invited[1].name
	elif not invited.is_empty(): note="仅选前两位  ·  特邀伙伴固定出场"
	elif borrowed==0: note="1–6  加入或取消  ·  按选择先后上场"
	_text(note,Rect2(791,566,443,29),16,Style.TIDE)


func _scout(filled: int) -> void:
	var box := _row(filled)
	box.size.y=_row(5).end.y-box.position.y
	_pad.tile(box,false,false,Style.WASH)
	var focused := _hover>=0 and _hover<candidates.size()
	if not focused and picks.is_empty():
		_text("选入首发后可在这里查看临时配招。",box,17,Style.SUB)
		return
	var unit: Dictionary = candidates[_hover if focused else picks[0]].unit
	var gear: String = Masters.Gear.DATA.get(unit.get("gear",""),{}).get("name","无装备")
	var y := box.position.y
	_pad.badge(Rect2(802,y+12,65,28),"预览" if focused else "首发",Style.DEEP,15,Style.WHITE)
	_text("%s   ·   HP %d / %d   ·   %s"%[unit.name,unit.hp,unit.max_hp,gear],
		Rect2(874,y+6,352,40),16,Style.TIDE)
	if filled>4: return
	var moves := Masters.Growth.skills(unit)
	for j in unit.moves.size():
		var move: Dictionary = moves[unit.moves[j]]
		_pad.badge(Rect2(801+j*107,y+57,101,34),Masters.Growth.skill_label(move),
			GOLD if move.get("signature",false) else Style.FOAM,15)
	if filled>3: return
	var relay := Masters.Relay.info(Masters.Relay.selected(unit))
	_pad.divider(812,int(y+105),401)
	_text(relay.name+"  ·  "+relay.desc,Rect2(803,y+112,418,42),16,Style.SUB,_pad.regular)


func _footer() -> void:
	_pad.draw_rect(Rect2(0,622,1280,98),NAVY)
	var why := Masters.reason(t,index,candidates,picks)
	var top := "← →  切赛制     ↑ ↓  切对手     1–6  选退伙伴     F  轮换首发"
	if card.get("relay",0)>0: top="对战中选「接力」并指定后备，每位限一次。普通换人不计。"
	if _hover>=0 and _hover<candidates.size():
		var u: Dictionary = candidates[_hover].unit
		var relay := Masters.Relay.info(Masters.Relay.selected(u))
		top="%s   HP %d/%d   ·   %s   %s"%[u.name,u.hp,u.max_hp,relay.name,relay.desc]
	if _note!="": top=_note
	elif why!="": top=why
	_text(top,Rect2(22,630,875,37),19,GOLD)
	var copy := "初形  ·  超出等级的招式临时替换" if index in [2,3] else "终形  ·  临时补足加点"
	_text("参赛副本 Lv.%d  %s  ·  缺额自动补位  ·  不消耗旅行物资"%[card.level,copy],
		Rect2(24,672,871,31),17,Style.WHITE,_pad.regular)
	_pad.command(GO,"Enter","开始挑战" if why=="" else "查看报名条件",why=="",GO.has_point(_pointer),22)


func _draw_book() -> void:
	_pad.shell(Rect2(23,93,1234,543))
	_pad.caption("大师战绩册",Vector2(156,130),27,Style.TEXT)
	_pad.caption("每场首次通过发放一次奖励。接力未达标计入未通过。",Vector2(813,132),18,Style.SUB)
	for i in Masters.COUNT:
		var r := _record_row(i)
		var p := r.position
		var y := r.get_center().y
		var victories := Masters.record(t,i,true)
		var misses := Masters.record(t,i,false)
		var complete := Masters.cleared(t,i)
		_pad.tile(r,_cursor==i,r.has_point(_pointer))
		_stamp(i/2,p+Vector2(41,38),54,Color.WHITE if complete else Color("86a7b8"))
		_pad.caption(Masters.DATA[i].name,p+Vector2(157,38),20,Style.TEXT)
		_text("%d 通过  ·  %d 未通过"%[victories,misses],Rect2(p.x+241,y-20,235,40),16,Style.SUB)
		var verdict := "待补领" if Masters.prize_pending(t,i) else ("已领" if complete else "未通过")
		_pad.badge(Rect2(p+Vector2(479,21),Vector2(93,35)),verdict,GOLD if complete else Style.WASH,16)
	_pad.draw_rect(Rect2(0,653,1280,67),NAVY)
	var help := "方向键选择场次    ·    Enter 或点击查看报名    ·    通过十场获得「航线大师」"
	_pad.caption(help if Masters.unlocked(t) else Masters.LOCK,Vector2(640,685),19,GOLD)
