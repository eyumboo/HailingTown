extends "porcelain.gd"
## 试映只使用临时战斗实例。连续播放按实际出招进度切换，手动试战保留换人、EP、接力和战报。
signal closed
signal cue(key:String)
const Trip = preload("res://core/test_trip.gd")
const Ultimate = preload("res://battle/ultimate.gd")
const Roster = preload("res://art/duel/roster.gd")
const Stage = preload("res://art/abyss/hall.png")
const ELEMENTS:=["全部","火","水","木","雷","冰","风","土","光","暗","无"]
const INKS:={"火":"ff9458","水":"68eeda","木":"a7ee79","雷":"ffdb58","冰":"96d8ff","风":"88f1b5","土":"e3b78c","光":"fff0ad","暗":"ba9fff","无":"f0d5c1"}
const PREV:=Rect2(529,28,84,44)
const NEXT:=Rect2(727,28,84,44)
const SERIES:=Rect2(826,28,216,44)
var catalog:=Trip.showcase_ids()
var pool:=[]
var filter_index:=0
var end_index:=-1
const BACK := Rect2(1063,38,146,44)
const ONCE := Rect2(71,584,334,63)
const FULL := Rect2(425,584,376,63)
const TRY := Rect2(822,584,387,63)
var team:Array
var selected:=0
var pointer:=Vector2(-999,-999)
var screen
var automatic:=false
var together:=false
var delay:=0.0
var launched:=false
var stopped:=false
var closing:=false
var elapsed:=0.0
var error:=""


func _ready() -> void:
	super()
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_filter(0)


func _filter(index:int) -> void:
	filter_index=posmod(index,ELEMENTS.size())
	pool.clear()
	team.clear()
	for id in catalog:
		if filter_index==0 or Trip.Species.DATA[id][1]==ELEMENTS[filter_index]:
			pool.append(id)
			team.append(Trip.star(id))
	selected=0
	error=""
	queue_redraw()


func _page(by:int) -> void:
	var pages:=ceili(pool.size()/5.0)
	selected=posmod(selected/5+by,pages)*5
	queue_redraw()


func _tab(i:int) -> Rect2:
	return Rect2(71+i*104,88,98,41)


func _series(all_pages:bool) -> void:
	selected=0 if all_pages else selected/5*5
	end_index=pool.size()-1 if all_pages else mini(selected+4,pool.size()-1)
	_play(true,true)


func _tint(i:int) -> Color:
	if pool[i]=="ex45": return Color("ff809e")
	return Color(INKS[team[i].element])


func _card(i:int) -> Rect2:
	var count:=mini(5,pool.size()-i/5*5)
	return Rect2(71+(5-count)*115.5+231*(i%5),150-(9 if selected==i else 0),214,289)


func _detach() -> void:
	if screen!=null:
		screen.hide()
		screen.queue_free()
		screen=null
	automatic=false
	launched=false
	stopped=false
	delay=0
	queue_redraw()


func _back() -> void:
	if screen!=null:
		_detach()
		together=false
	elif not closing:
		closing=true
		closed.emit()


func _play(auto:bool,series:=false) -> void:
	_detach()
	error=""
	together=series
	automatic=auto
	screen=load("res://ui/duel_view.gd").new()
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.cue.connect(func(id):cue.emit(id))
	screen.return_requested.connect(_back)
	screen.contest_id="sandbox"
	screen.contest_title="终极技试映" if auto else "王牌试战"
	screen.item_bag={"potion":3,"tonic":2,"revive":2,"cleanse":2,"group":1}
	var party:=Trip.cast_team(catalog.find(pool[selected]),catalog)
	# 治疗与吸血在有损耗的样本上展示实际生效量。
	for u in party:
		if pool[selected] in ["tide","ex12"] or u.id=="ex45": u.hp=roundi(u.max_hp*0.55)
	var foes:=[]
	for id in ["crag","oat","ex18","tide","ex44"]:
		var foe:=Trip.Cup.player(Trip.Species.make(id),true)
		foes.append(foe)
	screen.start_dive(party,foes)
	screen.fill_ultimate()
	if auto:
		screen.set_process(false)
		screen.tools.prefs=screen.tools.prefs.duplicate(true)
		screen.tools.prefs.simple=false
		# 试映从首个可操作时刻开始。准备阶段只推进临时实例，不模拟伤害。
		for i in 48:
			if screen.runner.phase=="choice": break
			screen.runner.advance(3.0)
		screen._sync()
		if not screen.ultimate_move.get("enabled",false):
			error="这次试映未能开始，按 Enter 重新播放。"
			_detach()
			together=false
			return
		screen.ultimate_hint=true
		delay=0.73
		cue.emit("confirm")


func _process(delta:float) -> void:
	if closing: return
	if screen==null:
		elapsed+=delta
		queue_redraw()
		return
	if not automatic or stopped: return
	if delay>0.0:
		delay=maxf(0,delay-delta)
		if delay>0: return
		if launched:
			if together and selected<end_index:
				selected+=1
				_play(true,true)
			else: _back()
			return
		screen._submit_ultimate()
		launched=true
		if screen.runner.phase!="action":
			error="本次出招未生效。"
			_back()
		return
	# 玩家设置的战斗倍速保持不变，试映按原速呈现。
	screen._process(minf(delta,0.06)/maxi(1,screen.battle_speed))
	if screen.runner.phase!="action": delay=.51


func handle(event:InputEvent) -> void:
	if closing: return
	var press:bool=event is InputEventKey and event.pressed and not event.echo
	var key:int=event.keycode if press else 0
	var click:bool=event is InputEventMouseButton and event.pressed
	if screen!=null:
		if key==KEY_T or (click and event.button_index==MOUSE_BUTTON_RIGHT):
			_back()
			return
		if not automatic:
			if key==KEY_F6 and screen.runner.phase=="choice": screen.fill_ultimate()
			else: screen.handle_input(event)
			return
		if key==KEY_ESCAPE: _back()
		elif key==KEY_SPACE or (click and event.button_index==MOUSE_BUTTON_LEFT): stopped=not stopped
		elif key in [KEY_LEFT,KEY_RIGHT,KEY_R] or key in range(KEY_1,KEY_6):
			if key in range(KEY_1,KEY_6):
				var slot:=selected/5*5+key-KEY_1
				if slot>=pool.size(): return
				selected=slot
			elif key!=KEY_R: selected=posmod(selected+(1 if key==KEY_RIGHT else -1),pool.size())
			_play(true)
		return
	if press:
		pointer=Vector2(-999,-999)
		match key:
			KEY_ESCAPE,KEY_BACKSPACE: _back()
			KEY_RIGHT,KEY_D,KEY_TAB: selected=posmod(selected+1,pool.size())
			KEY_LEFT,KEY_A: selected=posmod(selected-1,pool.size())
			KEY_Q,KEY_PAGEUP: _page(-1)
			KEY_E,KEY_PAGEDOWN: _page(1)
			KEY_UP,KEY_W: _filter(filter_index-1)
			KEY_DOWN,KEY_S: _filter(filter_index+1)
			KEY_ENTER,KEY_KP_ENTER,KEY_R: _play(true)
			KEY_T: _play(false)
			KEY_SPACE: _series(false)
			KEY_V: _series(true)
			_:
				if key in range(KEY_1,KEY_6):
					var slot:=selected/5*5+key-KEY_1
					if slot>=pool.size(): return
					selected=slot
					_play(true)
	elif event is InputEventMouse:
		pointer=event.position
		if click:
			if event.button_index==MOUSE_BUTTON_RIGHT: _back()
			elif event.button_index==MOUSE_BUTTON_WHEEL_UP: _page(-1)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: _page(1)
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if BACK.has_point(pointer): _back()
				elif ONCE.has_point(pointer): _play(true)
				elif TRY.has_point(pointer): _play(false)
				elif FULL.has_point(pointer): _series(false)
				elif SERIES.has_point(pointer): _series(true)
				elif PREV.has_point(pointer): _page(-1)
				elif NEXT.has_point(pointer): _page(1)
				else:
					for i in ELEMENTS.size():
						if _tab(i).has_point(pointer):
							_filter(i)
							return
					for i in range(selected/5*5,mini(selected/5*5+5,pool.size())):
						if _card(i).has_point(pointer):
							if selected==i: _play(true)
							else: selected=i
							break
	queue_redraw()


func _chip(box:Rect2,key:String,txt:String,lit:=false) -> void:
	var hover:=box.has_point(pointer)
	var on:=lit or hover
	plaque(box,Color("ffe0a1") if on else Color("51989f"),9)
	plaque(box.grow(-2),Color("ebad5c") if on else Color("113c52"),8)
	if on: plaque(box.grow(-5),Color("ffda90"),7)
	var p:=box.get_center()
	var x:=box.position.x+box.size.x*.235
	var half:=31 if box.size.x>170 else 22
	plaque(Rect2(x-half,p.y-15,half*2,30),INK if on else Color("26566d"),5)
	caption(key,Vector2(x,p.y),16,GOLD if on else WHITE)
	caption(txt,p+Vector2(half-1,0),21 if box.size.x>170 else 16,INK if on else WHITE)


func _draw() -> void:
	if team.is_empty() or screen!=null: return
	draw_texture_rect(Stage,VIEW,false,Color("708a9e"))
	draw_rect(VIEW,Color("001628b4"))
	for i in 37:
		var dot:=Vector2(fposmod(i*142.17+sin(elapsed+i*13)*8,1280),fposmod(i*81.3-elapsed*(9+i%9),730.0))
		diamond(dot,1+i%3,Color("8ce9f26a"))
	caption("王牌觉醒",Vector2(151,48),38,PAPER,title_face,4)
	caption("终极技试映   ·   %d 族"%pool.size(),Vector2(379,49),22,TEAL)
	_chip(BACK,"Esc","返回")
	_chip(SERIES,"V","全部连播")
	for pair in [[PREV,"Q  ‹"],[NEXT,"›  E"]]:
		plaque(pair[0],TEAL if pair[0].has_point(pointer) else Color("164860"),7)
		caption(pair[1],pair[0].get_center(),19,INK if pair[0].has_point(pointer) else WHITE)
	caption("%d / %d"%[selected/5+1,ceili(pool.size()/5.0)],Vector2(670,50),19,WHITE)
	for i in ELEMENTS.size():
		var rect:=_tab(i)
		var color:=Color(INKS.get(ELEMENTS[i],"a0efdf"))
		var on:=i==filter_index
		plaque(rect,color if on else Color("468493") if rect.has_point(pointer) else Color("103749"),6)
		caption(ELEMENTS[i] if i==0 else ELEMENTS[i]+"系",rect.get_center(),18,INK if on else color)
	for i in range(selected/5*5,mini(selected/5*5+5,pool.size())):
		var r:=_card(i)
		var p:=r.get_center()
		var active:=i==selected
		var tone:=_tint(i)
		var info:=Ultimate.info(pool[i])
		if info.is_empty(): continue
		var bg:=Color("0b253a").lerp(tone,0.13 if active else 0.04)
		plaque(r.grow(3),tone if active or r.has_point(pointer) else Color("437083"),10)
		plaque(r,bg,9)
		plaque(r.grow(-5),Color("102a43").lerp(tone,.08 if active else .015),7)
		var center:=p-Vector2(0,21)
		for j in 4:
			draw_circle(center,86-j*16,Color(tone,.05))
		for j in 4:
			var ang:=j*PI*.5+(.15*elapsed if active else .14)
			draw_arc(center,82,ang,ang+1.36,32,Color(tone,.38),2,true)
			diamond(center+Vector2.from_angle(ang)*82,3,tone)
		if active: center.y-=sin(elapsed*3)*3.5
		CoastHud.icon(self,team[i],center,Vector2(199,161))
		caption("%02d"%(catalog.find(pool[i])+1),p+Vector2(-77,-120),18,tone)
		caption(info.element,p+Vector2(77,-120),18,tone)
		caption(team[i].name,p+Vector2(0,79),18,Color("c0dce3"))
		caption(info.name,p+Vector2(0,112),fit_px(info.name,196,26,title_face),tone,title_face,3)
		if active: diamond(p-Vector2(0,145),8,GOLD)
	var skill:=Ultimate.info(pool[selected])
	if skill.is_empty(): return
	plaque(Rect2(71,461,1138,103),Color("417887"),10)
	plaque(Rect2(73,463,1134,99),Color("0d293e"),8)
	var tint:=_tint(selected)
	caption(skill.role,Vector2(198,495),fit_px(skill.role,205,26,title_face),tint,title_face)
	caption("Lv.15   ·   100 能量",Vector2(194,534),17,WHITE)
	draw_rect(Rect2(311,482,1,60),Color("3f7188"))
	var line:String=skill.desc
	var size_px:=fit_px(line,841,21)
	if heavy.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x>841:
		var half:=line.length()/2
		caption(line.left(half),Vector2(753,491),fit_px(line.left(half),841,18),WHITE)
		caption(line.substr(half),Vector2(753,529),fit_px(line.substr(half),841,18),WHITE)
	else: caption(line,Vector2(753,513),size_px,WHITE)
	_chip(ONCE,"Enter","播放选中",true)
	_chip(FULL,"空格","连播本页")
	_chip(TRY,"T","亲自试战")
	caption(error if error!="" else "↑ ↓  筛选     ·     1–5  本页单播     ·     播放中空格暂停，R 重播     ·     试战 U 出招，F6 充满，T 返回     ·     不写入存档",Vector2(640,680),17,Color("b6d9e1"))
