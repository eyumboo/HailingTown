extends "porcelain.gd"
## 目录、现场机关和放映共用一个页面。只有现场机关的完成边能请求结算。
const Tales:=preload("res://core/legends.gd")
const Puzzle:=preload("legend_board.gd")
const Stage:=preload("res://art/legends/stage.gd")
const EXIT:=Rect2(1110,32,128,46)
const INTRO:=Rect2(746,32,158,46)
const ENDING:=Rect2(920,32,168,46)
const PLAY:=Rect2(472,569,171,52)
const RISE:=Rect2(651,569,147,52)
const TRACK:=Rect2(806,569,169,52)
const START:=Rect2(983,569,245,52)
const BATTLE:=Rect2(817,542,350,63)
const STOP:=Rect2(918,638,154,48)
const SKIP:=Rect2(1084,638,157,48)
const HELP:=Rect2(936,631,157,49)
const AGAIN:=Rect2(653,631,261,49)
const UNDO:=Rect2(478,631,153,49)
const NAVY:=Color("102b40")
var board:=Puzzle.new()
var stage:=Stage.new()
var driver
var host
var journey
var index:=0
var tab:="book"
var clip:=""
var note:=""
var reward_text:=""
var hover:=Vector2(-200,-200)
var clock:=0.
var film_time:=0.
var paused:=false
var focus:=0
var _outro:=false
var _delay:=0.
var _closed:=false


func setup(trip,c,id:String,onsite:bool)->void:
	driver=trip
	host=c
	journey=c.journey
	index=maxi(0,Tales.IDS.find(id))
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if onsite: _onsite()
	elif not journey.marks.has("tale_intro"): _play("intro")
	elif Tales.can_watch(journey,"end") and not journey.marks.has("tale_end"): _play("end")


func _id()->String:
	return Tales.IDS[index]


func _info()->Dictionary:
	return Tales.row(journey,_id())


func _onsite()->void:
	if driver.near(host)!=_id(): return
	var info:=_info()
	if info.complete:
		_play(_id()+"_rise" if _id() in Tales.AWAKEN else _id())
		return
	note=""
	focus=0
	if info.challenge:
		tab="challenge"
		return
	tab="puzzle"
	board.reset(_id()+("_rise" if info.awake else ""))


func _play(key:String,prize:="")->void:
	if not Tales.can_watch(journey,key):
		note="走完相应的故事，就能在这里回看。"
		return
	tab="film"
	clip=key
	film_time=0.
	paused=false
	note=""
	reward_text=prize
	if key in Tales.BOOKENDS and not journey.marks.has("tale_"+key):
		journey.marks["tale_"+key]=true
		host._save()


func _end_clip()->void:
	if _outro:
		_outro=false
		_play("end")
		return
	tab="book"
	note=reward_text
	reward_text=""


func _process(dt:float)->void:
	if _closed: return
	clock+=dt
	board.flash=maxf(0.,board.flash-dt)
	if _delay>0:
		_delay=maxf(0.,_delay-dt)
		if _delay==0: _play(board.clip,reward_text)
	elif tab=="film" and not paused:
		film_time+=dt
		if film_time>=stage.duration(clip): _end_clip()
	queue_redraw()


func _close()->void:
	_closed=true
	driver.close(host,self)


func _back()->void:
	if _delay>0:
		_delay=0.
		_play(board.clip,reward_text)
	elif tab=="film": _end_clip()
	elif tab=="book": _close()
	else:
		tab="book"
		note=""


func _pick(k:int)->void:
	index=posmod(k,Tales.IDS.size())
	note=""
	host._cue("click")


func _button(key:Key)->void:
	var id:=_id()
	var info:=_info()
	match key:
		KEY_I: _play("intro")
		KEY_O: _play("end")
		KEY_R: _play(id)
		KEY_T:
			if id in Tales.AWAKEN: _play(id+"_rise")
		KEY_F:
			if info.complete: return
			var off:bool=driver.pin(journey)==id
			Tales.track(journey,"" if off else id)
			host._save()
			note="已取消追踪" if off else "已追踪  ·  抵达"+info.region+"后，跟随金边菱标。"
		KEY_UP,KEY_W,KEY_LEFT,KEY_A: _pick(index-1)
		KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D: _pick(index+1)
		KEY_ENTER,KEY_SPACE,KEY_KP_ENTER:
			if info.complete: _onsite_replay()
			elif driver.near(host)==id: _onsite()
			elif not driver.travel(host,self,id):
				note="先沿主线抵达"+info.region+"，再从这里直达。"
				if info.zone in Tales.Amber.NAMES:
					var why:String=host.amber.lock_reason(journey,info.zone)
					if why!="": note=why
			else: _closed=true


func _onsite_replay()->void:
	var id:=_id()
	_play(id+"_rise" if id in Tales.AWAKEN else id)


func _press(k:int)->void:
	focus=k
	board.press(k)
	host._cue("click")
	if not board.solved(): return
	var msg:String=driver.solve(host,self,_id(),board.clip)
	if msg=="":
		board.reset(board.clip)
		board.feedback="未能领取。请检查背包余量或伙伴，再回到这里。"
		return
	_outro=Tales.can_watch(journey,"end") and not journey.marks.has("tale_end")
	reward_text=msg
	board.feedback=msg
	_delay=.62


func _duel()->void:
	if not journey.party.any(func(u):return u.hp>0):
		note="先让伙伴恢复体力。"
		return
	_close()
	if not driver.fight(host,_id()): host._notice("挑战尚未开始，请回到菱标处重试。")


func _row(i:int)->Rect2:
	return Rect2(48,120+51*i,382,47)


func _move(i:int)->Rect2:
	return Rect2(479+i*250,539,238,63)


func handle(event:InputEvent)->void:
	if _closed: return
	if event is InputEventMouseMotion:
		hover=event.position
		return
	var click:bool=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	var key:Key=KEY_NONE
	if event is InputEventKey and event.pressed and not event.echo: key=event.keycode
	elif event is InputEventMouseButton and event.pressed:
		hover=event.position
		if event.button_index==MOUSE_BUTTON_RIGHT: key=KEY_ESCAPE
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP: key=KEY_UP
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: key=KEY_DOWN
		elif not click: return
	else: return
	if key==KEY_ESCAPE or (click and tab!="film" and EXIT.has_point(hover)):
		_back()
		return
	if _delay>0:return
	if tab=="film":
		if key==KEY_SPACE or (click and STOP.has_point(hover)): paused=not paused
		elif key in [KEY_ENTER,KEY_KP_ENTER] or (click and SKIP.has_point(hover)): _end_clip()
		elif key==KEY_LEFT: film_time=maxf(0.,film_time-2.8)
		elif key==KEY_RIGHT: film_time=minf(stage.duration(clip)-.05,film_time+2.8)
		return
	if tab=="challenge":
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or (click and BATTLE.has_point(hover)): _duel()
		return
	if tab=="puzzle":
		if key==KEY_H or (click and HELP.has_point(hover)): board.suggest()
		elif key==KEY_Z or (click and UNDO.has_point(hover)): board.undo()
		elif key==KEY_BACKSPACE or (click and AGAIN.has_point(hover)): board.reset(board.clip)
		elif key in [KEY_A,KEY_LEFT,KEY_UP]: focus=posmod(focus-1,3)
		elif key in [KEY_D,KEY_RIGHT,KEY_DOWN]: focus=posmod(focus+1,3)
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: _press(focus)
		elif key in [KEY_1,KEY_2,KEY_3]: _press(key-KEY_1)
		elif key in [KEY_KP_1,KEY_KP_2,KEY_KP_3]: _press(key-KEY_KP_1)
		elif click:
			for i in 3:
				if _move(i).has_point(hover): _press(i)
		return
	if click:
		for i in Tales.IDS.size():
			if _row(i).has_point(hover):
				_pick(i)
				return
		for pair in [[INTRO,KEY_I],[ENDING,KEY_O],[START,KEY_ENTER],[TRACK,KEY_F],[PLAY,KEY_R],[RISE,KEY_T]]:
			if pair[0].has_point(hover): key=pair[1]
	_button(key)


func _line(s:String,x:float,y:float,w:float,px:int,color:Color,face:Font=null)->void:
	if not face: face=heavy
	var f:=fit_px(s,w,px,face)
	caption(s,Vector2(x+face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x*.5,y),f,color,face)


func _cmd(box:Rect2,key:String,text:String,enabled:=true,main:=false)->void:
	if enabled: command(box,key,text,main,box.has_point(hover))
	else: badge(box,text,WASH,17,SUB)


func _draw()->void:
	if not journey or _closed: return
	if tab=="film":
		_film()
		return
	wash()
	var info:=_info()
	shell(Rect2(24,16,1232,80))
	_line("精灵列传",54,54,235,35,DEEP,title_face)
	_cmd(EXIT,"Esc","离开" if tab=="book" else "目录")
	if tab=="book": _book(info)
	else:
		_line(info.title+"   /   "+info.region+" · "+info.place,256,55,803,24,TIDE)
		if tab=="puzzle": _puzzle(info)
		else: _challenge(info)


func _book(info:Dictionary)->void:
	var count:=Tales.count(journey)
	var collected:=0
	for id:String in Tales.EXCLUSIVE: collected+=int(Tales.rare(journey,id))
	badge(Rect2(251,35,163,39),"正篇   %d / 10"%count,GLASS,18,TIDE)
	badge(Rect2(427,35,163,39),"珍稀   %d / 6"%collected,SUN,18,RUST)
	_cmd(INTRO,"I","序章")
	_cmd(ENDING,"O","尾声" if count==10 else "尾声 · 待解锁",count==10)
	shell(Rect2(29,105,420,537))
	var target:String=driver.pin(journey)
	for i in Tales.IDS.size():
		var data:=Tales.row(journey,Tales.IDS[i])
		var rect:=_row(i)
		tile(rect,i==index,rect.has_point(hover))
		var tone:=TIDE if data.open else SUB
		var center:=rect.get_center()
		var at:=Vector2(79,center.y)
		if data.id==target: diamond(at,20,ACCENT)
		else: diamond(at,17,DEEP if data.limited else RIM)
		caption("%02d"%(i+1),at,14,FOAM)
		_line(data.title,107,center.y,210,19,TEXT if data.open else SUB)
		var status:="已收录" if data.complete else ("珍稀战" if data.challenge else ("待觉醒" if data.awake else ("未抵达" if not data.open else "可前往")))
		badge(Rect2(327,center.y-15,88,30),status,SUN if data.challenge or data.awake else (GLASS if data.open else WASH),15,RUST if data.challenge or data.awake else tone)
	shell(Rect2(458,105,794,537))
	var preview:=Rect2(473,119,764,286)
	stage.preview(self,preview,info,clock)
	var label:String=("限定   " if info.limited else "同行   ")+info.subject
	if info.limited and info.done: label="珍稀   "+Tales.Forms.title(info.id,Tales.Forms.count_for(info.id)-1)
	badge(Rect2(487,133,170,34),label,NAVY,16,FOAM)
	_line(info.title,484,440,386,30,DEEP,title_face)
	badge(Rect2(902,420,322,40),info.region+"  ·  "+info.place,GLASS,18,TIDE)
	_line(info.line,484,486,731,20,TEXT,regular)
	_line(info.hint,484,531,422,18,TIDE)
	badge(Rect2(913,510,311,41),Tales.reward(info),SUN,17,RUST)
	_cmd(PLAY,"R","重看" if Tales.can_watch(journey,info.id) else "正篇待解锁",Tales.can_watch(journey,info.id))
	if info.id in Tales.AWAKEN: _cmd(RISE,"T","觉醒",info.done)
	elif info.limited: badge(RISE,"单形态" if info.id in ["sun16","sun18"] else "三阶段",WASH,17,TIDE)
	else: badge(RISE,"同行故事",WASH,17,TIDE)
	_cmd(TRACK,"F","取消追踪" if info.id==target else "追踪",not info.complete)
	var local:bool=driver.near(host)==info.id
	var action:="前往现场" if info.open else "查看条件"
	if local: action="珍稀挑战" if info.challenge else "开始调查"
	if info.complete: action="重看终章" if info.id in Tales.AWAKEN else "重看故事"
	_cmd(START,"Enter",action,true,true)
	if note!="": badge(Rect2(214,653,852,46),note,NAVY,19,FOAM)
	else:
		hint("↑ ↓","选择篇目",Vector2(150,676))
		hint("F","追踪菱标",Vector2(445,676))
		hint("Enter","前往已到访的地区",Vector2(748,676),true)
		hint("右键","返回",Vector2(1128,676))


func _puzzle(info:Dictionary)->void:
	shell(Rect2(28,107,425,510))
	stage.preview(self,Rect2(42,121,397,244),info,clock)
	_line(info.subject+"  ·  "+board.data.name,55,400,373,23,DEEP)
	var sentence:String=info.line
	var stop:=sentence.find("。")
	if stop<0 or stop>=sentence.length()-1: stop=sentence.find("，")
	if stop<0 or stop>18: stop=15
	_line(sentence.left(stop+1),56,454,371,20,TEXT,regular)
	_line(sentence.substr(stop+1),56,492,371,20,TEXT,regular)
	badge(Rect2(53,542,374,57),Tales.reward(info),SUN,18,RUST)
	shell(Rect2(462,107,790,510))
	_line(info.hint,494,156,723,26,DEEP,title_face)
	_line(board.data.rule,494,201,711,18,SUB)
	stage.instrument(self,board,clock)
	if board.feedback!="": badge(Rect2(493,478,718,43),board.feedback,GLASS,18,TIDE)
	else: caption("按 1、2、3 或点选下方操作",Vector2(853,498),17,SUB)
	for i in 3:
		var box:=_move(i)
		if board.hint==i: _bevel(box.grow(4),ACCENT,11)
		_cmd(box,str(i+1),board.data.actions[i],true,focus==i)
	_cmd(UNDO,"Z","撤回",not board.history.is_empty())
	_cmd(AGAIN,"Backspace","重置机关")
	_cmd(HELP,"H","提示")
	hint("← →","选动作",Vector2(107,654))
	hint("空格","执行",Vector2(335,654),true)
	hint("右键","目录",Vector2(1185,654))


func _challenge(info:Dictionary)->void:
	shell(Rect2(28,107,1224,540))
	stage.preview(self,Rect2(45,123,660,504),info,clock)
	badge(Rect2(751,152,178,43),"珍稀挑战",SUN,21,RUST)
	_line(info.skin,750,251,432,42,DEEP,title_face)
	_line(info.rare_line,752,321,447,20,TEXT,regular)
	_line("对手   ·   %d 位伙伴    最高 Lv.%d"%[info.allies.size()+1,info.rank],752,382,450,21,TIDE)
	_line("首胜获得独立珍稀伙伴，原伙伴保留。",752,447,441,18,TEXT)
	_line("战后恢复体力，失利可以再试。",752,483,440,18,SUB)
	_cmd(BATTLE,"Enter","接受挑战",true,true)
	if note!="": badge(Rect2(310,654,660,43),note,NAVY,18,FOAM)
	else: hint("Esc","返回目录，准备好再来",Vector2(640,678))


func _film()->void:
	draw_rect(VIEW,Color("091c2c"))
	var key:=clip.trim_suffix("_rise")
	var title:String=Tales.BOOKENDS.get(clip,"")
	if title=="": title=Tales.TALES[key].title+("  ·  觉醒" if clip!=key else "")
	_line("精灵列传     /     "+title,51,36,798,24,FOAM,title_face)
	if reward_text!="": badge(Rect2(858,14,373,44),reward_text,Color("193f4a"),18,GOLD)
	stage.paint(self,Rect2(40,70,1200,525),clip,film_time)
	var speech:String=stage.line(clip,film_time)
	var font_px:=fit_px(speech,1066,26)
	panel(Rect2(91,507,1098,67),Color("0b293af4"),Color("b49461"),false)
	caption(speech,Vector2(640,540),font_px,FOAM)
	bar(Rect2(41,603,1198,6),film_time/stage.duration(clip),GOLD)
	_line("←  →   前后一句",56,664,300,18,FOAM)
	_cmd(STOP,"空格","继续" if paused else "暂停")
	_cmd(SKIP,"Enter","略过")
