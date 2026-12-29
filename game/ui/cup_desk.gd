extends "res://ui/porcelain.gd"
## 赛程、报名和对手预览共用同一个报名顺序，实际比赛只读本页确认的名单。
signal depart
signal manage
signal compete

const Cup = preload("res://core/cup.gd")
const Rivals = Cup.Rivals
const Roster = preload("res://art/duel/roster.gd")
const Relay = preload("res://battle/relay.gd")
const TYPES := {"火":"ffce97","水":"9de5ff","木":"ade790","雷":"ffe272","冰":"c9f8ff","风":"a9ead3","土":"eac595","光":"fff3b5","暗":"d7c5f8","无":"dee4e7"}
const Venues=preload("cup_venues.gd")
const VIEW_ART:=Rect2(283,22,178,48)
var venue_picker
const MODE := Rect2(473,22,161,48)
const FORMAT := Rect2(644,22,183,48)
const PREP := Rect2(840,22,177,48)
const EXIT := Rect2(1030,22,205,48)
const GO := Rect2(884,627,347,60)
const RESET := Rect2(1117,180,100,30)
const NAVY := Color("11394c")
const GOLDEN := Color("ffdf87")
const PHOTOS := "res://art/arena/"
var t
var index := 0
var free := false
var count := 3
var picks := []
var pointer:=Vector2(-1,-1)
var rivals:=[]
var players:=[]
var photos:={}
var venue:Texture2D
var hint_text:=""
var hover_player:=-1
var old_order:=[]


func _ready() -> void:
	super()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter=Control.MOUSE_FILTER_IGNORE


func _display_venue() -> void:
	venue=Venues.ART[Venues.active(index/3)]


func _select_venue() -> void:
	venue_picker=Venues.new()
	venue_picker.style=Venues.active(index/3)
	add_child(venue_picker)
	venue_picker.dismissed.connect(_close_venue)


func _close_venue() -> void:
	venue_picker.queue_free()
	venue_picker=null
	pointer=Vector2(-1,-1)
	queue_redraw()


func setup(progress) -> void:
	t=progress
	index=mini(Cup.next_match(t),Cup.COUNT-1)
	refresh(true)


func refresh(reset:=false) -> void:
	if reset or old_order.size()!=t.party.size() or not _same_order():
		picks=range(mini(count,t.party.size()))
	old_order=t.party.duplicate()
	players.clear()
	for u in t.party: players.append(Cup.player(u,free))
	_display_venue()
	rivals=Rivals.team(index,count,free)
	hint_text=""
	hover_player=-1
	queue_redraw()


func _same_order() -> bool:
	for i in t.party.size():
		if not is_same(old_order[i],t.party[i]): return false
	return true


func portrait(i:int) -> Texture2D:
	if i not in photos:
		var path:=PHOTOS+"rival%02d.png"%i
		if ResourceLoader.exists(path): photos[i]=load(path)
	return photos.get(i)


func choose(i:int) -> void:
	if i<0 or i>=t.party.size(): return
	if count==6:
		picks.erase(i)
		picks.push_front(i)
	elif i in picks:
		picks.erase(i)
	elif picks.size()<count:
		picks.append(i)
	else:
		hint_text="先取消一位已选伙伴，再选替换者。"
		queue_redraw()
		return
	hint_text=""
	hover_player=i
	queue_redraw()


func _at(i:int) -> void:
	index=posmod(i,Cup.COUNT)
	refresh()


func _format() -> void:
	count=9-count
	refresh(true)


func _mode() -> void:
	free=not free
	refresh()


func _reason() -> String:
	if not Cup.eligible(t,index,free): return "先战胜上一位对手，或切换自由赛。"
	if t.party.size()<count: return "队伍还缺 %d 只，按 P 整队或先去野外捕获。"%(count-t.party.size())
	if picks.size()!=count: return "请再选择 %d 位参赛伙伴。"%(count-picks.size())
	return ""


func _accept() -> void:
	hint_text=_reason()
	if hint_text.is_empty(): compete.emit()
	else: queue_redraw()


func _tier(i:int) -> Rect2:
	return Rect2(35+305*i,91,295,56)


func _rival(i:int) -> Rect2:
	return Rect2(48,224+121*i,252,110)


func _unit(i:int) -> Rect2:
	return Rect2(844,221+i*60,376,54)


func handle(event:InputEvent) -> void:
	if venue_picker:
		venue_picker.handle(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		pointer=Vector2(-1,-1)
		var key:int=event.keycode
		match key:
			KEY_ESCAPE: depart.emit()
			KEY_P: manage.emit()
			KEY_V: _select_venue()
			KEY_TAB: _mode()
			KEY_F: _format()
			KEY_LEFT, KEY_A: _at(index-3)
			KEY_RIGHT, KEY_D: _at(index+3)
			KEY_UP, KEY_W: _at(index-1)
			KEY_DOWN, KEY_S: _at(index+1)
			KEY_R: refresh(true)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _accept()
			_:
				if key>=KEY_1 and key<=KEY_6: choose(key-KEY_1)
		queue_redraw()
		return
	if event is InputEventMouseMotion:
		pointer=event.position
		hover_player=-1
		for i in players.size():
			if _unit(i).has_point(pointer): hover_player=i
		queue_redraw()
	if not (event is InputEventMouseButton and event.pressed): return
	pointer=event.position
	match event.button_index:
		MOUSE_BUTTON_RIGHT: depart.emit()
		MOUSE_BUTTON_WHEEL_UP: _at(index-1)
		MOUSE_BUTTON_WHEEL_DOWN: _at(index+1)
		MOUSE_BUTTON_LEFT:
			if VIEW_ART.has_point(pointer): _select_venue()
			elif MODE.has_point(pointer): _mode()
			elif FORMAT.has_point(pointer): _format()
			elif PREP.has_point(pointer): manage.emit()
			elif EXIT.has_point(pointer): depart.emit()
			elif GO.has_point(pointer): _accept()
			elif RESET.has_point(pointer): refresh(true)
			else:
				for i in 4:
					if _tier(i).has_point(pointer): _at(i*3)
				for i in 3:
					if _rival(i).has_point(pointer): _at(index-index%3+i)
				for i in players.size():
					if _unit(i).has_point(pointer): choose(i)


func _photo(tex:Texture2D,box:Rect2) -> void:
	if not tex: return
	var s:=tex.get_size()
	var extent:=s*minf(box.size.x/s.x,box.size.y/s.y)
	draw_texture_rect(tex,Rect2((box.get_center()-extent/2).round(),extent.round()),false)


func _tag(element:String,center:Vector2,px:=15) -> void:
	diamond(center,px+2,DEEP)
	diamond(center,px,Color(TYPES.get(element,"ffffff")))
	caption(element,center,px,TEXT)


func _label(value:String,box:Rect2,px:int,col:Color=TEXT,face:Font=null) -> void:
	caption(value,box.get_center(),fit_px(value,box.size.x,px,face),col,face)


func _draw() -> void:
	if not t: return
	wash()
	draw_rect(Rect2(0,0,1280,84),NAVY)
	draw_rect(Rect2(0,81,1280,3),GOLDEN)
	bell(Vector2(60,44),2)
	caption("海 铃 杯",Vector2(171,45),36,GOLDEN,title_face)
	var style:=Venues.active(index/3)
	command(VIEW_ART,"V",Venues.TITLES[style],false,VIEW_ART.has_point(pointer))
	command(MODE,"Tab","自由赛" if free else "闯关赛",true,MODE.has_point(pointer))
	command(FORMAT,"F","六选三" if count==3 else "六对六",true,FORMAT.has_point(pointer))
	command(PREP,"P","整理队伍",false,PREP.has_point(pointer))
	command(EXIT,"Esc","离开报名台",false,EXIT.has_point(pointer))
	for i in 4:
		var box:=_tier(i)
		var on:=i==index/3
		var done:=Cup.cleared(t,i*3+2)
		var mid:=box.get_center()
		tile(box,on,box.has_point(pointer))
		diamond(mid+Vector2(-103,0),15,DEEP if on else LINE)
		if done: star(mid+Vector2(-103,0),10,GOLD)
		else: caption(str(i+1),mid+Vector2(-103,0),14,WHITE if on else TEXT)
		caption(Cup.TIERS[i]+"组",mid+Vector2(-39,0),22,TIDE if on else TEXT)
		badge(Rect2(mid+Vector2(20,-15),Vector2(109,30)),"Lv.%d"%Cup.Growth.MAX_LEVEL if free else "Lv."+Cup.RANGES[i],DEEP if on else WASH,16,WHITE if on else SUB)
	shell(Rect2(33,162,283,443))
	shell(Rect2(328,162,488,443))
	shell(Rect2(828,162,409,443))
	_opponents()
	_lineup()
	_footer()


func _opponents() -> void:
	caption("已胜 %02d / 12"%Cup.next_match(t),Vector2(111,194),18,TEXT)
	caption("↑ ↓    换组 ← →",Vector2(241,196),14,SUB)
	for i in 3:
		var n:int=index-index%3+i
		var card:=Rivals.card(n)
		var rect:=_rival(i)
		var on:=index==n
		tile(rect,on,rect.has_point(pointer),PALE)
		var corner:=rect.position
		var art:=portrait(n)
		if art: _photo(art,Rect2(corner+Vector2(10,10),Vector2(87,91)))
		else: bell(corner+Vector2(48,52),3)
		_label(card.title+"  "+card.name,Rect2(corner+Vector2(98,8),Vector2(144,36)),20,TEXT)
		_label(card.style,Rect2(corner+Vector2(99,41),Vector2(142,24)),17,TIDE)
		var status:="自由挑战" if free else ("待解锁" if not Cup.eligible(t,n,false) else "可挑战")
		if not free and Cup.cleared(t,n):
			var stamps:=[]
			for size_id in [3,6]:
				if t.marks.has("cup_%d_%d"%[size_id,n]): stamps.append("三人" if size_id==3 else "六人")
			status="已胜  "+" · ".join(stamps)
		badge(Rect2(corner+Vector2(105,72),Vector2(128,26)),status,SUN if n%3==2 else WASH,14)
	var selected:=Rivals.card(index)
	var box:=Rect2(343,177,458,161)
	draw_rect(box,NAVY)
	if venue:
		var crop:=Rect2(0,venue.get_height()*0.19,venue.get_width(),venue.get_width()*box.size.y/box.size.x)
		draw_texture_rect_region(venue,box,crop)
		draw_rect(box,Color("002e4380"))
	draw_primitive(PackedVector2Array([box.position,Vector2(801,177),box.end,Vector2(343,338)]),
		PackedColorArray([Color("102e4900"),Color("021626fa"),Color("071f34ff"),Color("12374a00")]),PackedVector2Array())
	_photo(portrait(index),Rect2(353,177,161,161))
	caption("第 %02d 场   /   %s"%[index+1,selected.title],Vector2(646,213),19,GOLDEN)
	caption(selected.name,Vector2(646,256),40,WHITE,title_face,2,NAVY)
	caption("%s   ·   Lv.%d"%[selected.style,rivals[0].level],Vector2(646,302),19,TEAL)
	_label("「"+selected.line+"」",Rect2(341,342,462,48),17,TEXT,regular)
	divider(351,394,439)
	caption("对方阵容",Vector2(406,415),17,TIDE)
	caption("首发在左上   ·   %d 只"%count,Vector2(695,415),15,SUB)
	for i in rivals.size():
		var foe:Dictionary=rivals[i]
		var large:=count==3
		var x:=346+152*(i%3)
		var y:=434+(i/3)*77
		var r:=Rect2(x,y,146,148 if large else 72)
		tile(r,false,false,WASH)
		var icon:=Rect2(x+14,y+9,116,97) if large else Rect2(x+3,y+5,62,62)
		_photo(Roster.texture(foe.art),icon)
		_tag(foe.element,Vector2(x+120,y+22) if large else Vector2(x+97,y+21))
		_label(foe.name,Rect2(x+4,y+107,138,34) if large else Rect2(x+61,y+37,83,26),19 if large else 15,TEXT)


func _lineup() -> void:
	caption("出战顺序",Vector2(911,194),22,TEXT)
	badge(Rect2(983,180,78,30),"%d / %d"%[picks.size(),count],MINT,17)
	command(RESET,"R","重置",false,RESET.has_point(pointer),15)
	for i in 6:
		var r:=_unit(i)
		var y:=r.get_center().y
		if i>=players.size():
			tile(r,false,false,WASH)
			caption("%d   ·   空位"%(i+1),r.get_center(),16,SUB)
			continue
		var member:Dictionary=players[i]
		var pos:=picks.find(i)
		tile(r,pos>=0,r.has_point(pointer),FOAM)
		cap(Rect2(855,y-14,28,28),str(i+1),false,15)
		_photo(preload("unit_portrait.gd").texture(member),Rect2(889,y-24,54,48))
		_tag(member.element,Vector2(959,y))
		var title:String=member.get("nickname","")
		if title=="": title=member.name
		_label(title,Rect2(980,y-21,108,41),18,TEXT)
		caption("Lv.%d"%member.level,Vector2(1121,y),16,SUB)
		badge(Rect2(1153,y-15,57,30),"首发" if pos==0 else (str(pos+1)+" 位" if pos>0 else "候补"),DEEP if pos==0 else (MINT if pos>0 else WASH),15,WHITE if pos==0 else TEXT)


func _footer() -> void:
	draw_rect(Rect2(0,617,1280,103),NAVY)
	var top:="1–6 取消或加入，按选择顺序出场" if count==3 else "1–6 选择首发，六只伙伴全部出场"
	if hover_player>=0 and hover_player<players.size():
		var u:Dictionary=players[hover_player]
		var relay:=Relay.info(Relay.selected(u))
		top="%s  ·  %s  ·  接力「%s」  %s"%[u.name,Cup.Growth.role_name(u),relay.name,relay.desc]
	var why:=_reason()
	if hint_text!="": top=hint_text
	elif why!="": top=why
	_label(top,Rect2(33,627,826,34),19,GOLDEN)
	var note:="实际等级   ·   使用背包药品   ·   战后恢复   ·   胜利经验 %d"%Cup.XP[index/3]
	if not Cup.cleared(t,index): note+="   ·   首胜 %d 金币"%Cup.COINS[index/3]
	if free: note="临时满级终形   ·   低等级伙伴试用专属技   ·   回血药 ×2、复活药 ×1   ·   不计成绩"
	_label(note,Rect2(33,666,826,30),17,WHITE,regular)
	command(GO,"Enter","开始比赛" if why.is_empty() else "查看报名条件",why.is_empty(),GO.has_point(pointer),22)
