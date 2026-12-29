extends "res://ui/station_skin.gd"
## 目录与旅途共用时间轴。前三个内部编号保持原样，放映按 ORDER 排列。
signal finished
signal cue(key: String)
const ScriptBook = preload("res://art/story/script.gd")
const IDS := ["adopt","eclipse","letters","prologue","crab","turtle","isle","deer","beetle","mother","skydock","epilogue","ninth","bread"]
const LENGTH := [18.,19.,21.,20.,17.,18.,18.,17.,21.,19.,19.,20.,18.,20.]
const ORDER := [3,0,4,5,6,7,8,9,10,1,2,11]
const GROUPS := ["海铃镇的风","开往雾礁岛","门的另一边","风羽镇的回信"]
const TITLES := ["同一页上的脚印","吞日","风羽镇的回信","漂流信","第八道光","海峡那头的汽笛","一张叶子票","亮起的站台","最后一位乘客","门后的倒影","邮票上的小镇","风车面包","第九道光","留给你的那块面包"]
const PLACES := ["海铃镇  /  精灵研究所","浮空群岛  /  苍穹神殿","浮空群岛  /  风羽镇",
	"海铃镇  /  研究所前","海铃镇  /  防波堤","潮钟遗窟  /  海峡","雾礁岛  /  站台","雾礁岛  /  深海发电所",
	"锈潮群山  /  机库","潮汐遗湾  /  神殿","浮空群岛  /  星落平台","风羽镇  /  风邮局","退潮石滩  /  信标前","雾礁岛  /  站台"]
const MUSIC := ["town","boss","wild","town","coast","dive","train","dive","train","dive","wild","town","coast","train"]
const STILLS := [2.5,16.7,9.5,6.5,12.5,10.5,8.5,9.5,12.,9.5,8.5,6.5,11.,12.]
const PALETTE := [Color("ffce84"),Color("ff9969"),Color("8ef0da"),Color("8ef0da"),Color("ffa784"),Color("90dbed"),
	Color("ffc383"),Color("9fd4ff"),Color("ffd783"),Color("85eedf"),Color("ffcaba"),Color("ffce84"),Color("7ce2ea"),Color("ffd08a")]
const CLOSE := Rect2(1106,40,117,41)
const PLAY := Rect2(457,580,366,58)
const HERO := Rect2(56,580,295,58)
const NEW_ONLY := Rect2(929,580,295,58)
const BAR := Rect2(79,680,1122,33)
var directors := {}
const Score = preload("res://art/story/score.gd")
var hero := "a1"
var preview := true
var reel := -1
var choice := 0
var page := 0
var sec := 0.
var paused := false
var screen_time := 0.
var controls := 0.
var over := Vector2(-1,-1)
var closing := false
var completed := false
var covered := 0.
var playlist := []
var postcards := []


class Frame extends Node2D:
	var artist
	var sec: float
	var hero: String
	func _draw() -> void:
		if artist: artist.draw(self,sec,hero)


func _book(n: int):
	if n>=12: return load("res://art/story/return_score.gd")
	return ScriptBook if n<3 else Score


func _director(n: int):
	if not directors.has(n):
		directors[n]=load("res://art/story/"+IDS[n]+".gd").new()
	return directors[n]


func theme()->String:
	return MUSIC[reel] if reel>=0 else "town"


func setup(who: String, scene := "") -> void:
	hero=who
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview=scene.is_empty()
	if preview: _stills()
	else: play(IDS.find(scene))


func _stills() -> void:
	# 只保留本页的三张底片，让上一页的大图集可以释放。
	var visible_ids:=ORDER.slice(page*3,page*3+3)
	for id in directors.keys():
		if id not in visible_ids: directors.erase(id)
	for n in 3:
		var box: SubViewport
		if postcards.size()<=n:
			box=SubViewport.new()
			box.size=Vector2i(1280,720)
			box.disable_3d=true
			add_child(box)
			postcards.append(box)
			box.add_child(Frame.new())
		else: box=postcards[n]
		var frame:=box.get_child(0)
		var id:int=visible_ids[n]
		frame.artist=_director(id)
		frame.sec=STILLS[id]
		frame.hero=hero
		frame.queue_redraw()
		box.render_target_update_mode=SubViewport.UPDATE_ONCE
	queue_redraw()


func _browse(index:int)->void:
	choice=posmod(index,ORDER.size())
	var next:=floori(choice/3.)
	if next==page: return
	page=next
	_stills()


func play(index: int, sequence := false) -> void:
	if index<0 or index>=IDS.size(): return
	if not sequence: playlist.clear()
	reel=index
	covered=0.
	for key in directors.keys():
		if key!=index: directors.erase(key)
	for box in postcards: box.get_child(0).artist=null
	_director(index)
	sec=0.
	paused=false
	controls=0.
	queue_redraw()


func _sequence(only_new:bool)->void:
	playlist.clear()
	for n in ORDER:
		if not only_new or n>=3: playlist.append(n)
	play(playlist.pop_front(),true)


func _done(skip := false) -> void:
	if closing: return
	if preview and reel>=0:
		if not skip and not playlist.is_empty():
			play(playlist.pop_front(),true)
		else:
			playlist.clear()
			reel=-1
			paused=false
			_stills()
	else:
		completed=not skip and not preview and reel>=0 and covered>=LENGTH[reel]
		closing=true
		finished.emit()


func sound_level()->float:
	if paused: return .28
	if reel==1: return 1.-smoothstep(9.1,9.6,sec)+smoothstep(10.5,11.,sec)
	return 1.


func _process(dt: float) -> void:
	if closing: return
	screen_time+=dt
	controls=maxf(0,controls-dt)
	if reel>=0 and not paused:
		var before:=sec
		sec+=dt
		if before<=covered+.001: covered=maxf(covered,sec)
		for hit in _book(reel).CUES[IDS[reel]]:
			if before<float(hit[0]) and sec>=float(hit[0]): cue.emit(hit[1])
		if sec>=LENGTH[reel]: _done()
	queue_redraw()


func _box(n: int) -> Rect2:
	return Rect2(56+n*397,195,374,333)


func _page_tab(i:int)->Rect2:
	return Rect2(169+237*i,117,230,43)


func handle(e: InputEvent) -> void:
	if closing: return
	var key:=0
	var hit:=false
	if e is InputEventKey and e.pressed and not e.echo: key=e.keycode
	elif e is InputEventMouse:
		over=e.position
		if reel>=0: controls=2.
		if e is InputEventMouseButton and e.pressed:
			hit=e.button_index==MOUSE_BUTTON_LEFT
			if e.button_index==MOUSE_BUTTON_RIGHT: key=KEY_ESCAPE
	else: return
	if key==KEY_ESCAPE or (hit and CLOSE.has_point(over)):
		_done(true)
		return
	var yes:=key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if reel>=0:
		if key==KEY_R: sec=0.; paused=false
		elif key in [KEY_LEFT,KEY_RIGHT]: sec=clampf(sec+(-3. if key==KEY_LEFT else 3.),0.,LENGTH[reel]-.04)
		elif hit and BAR.has_point(over): sec=(over.x-BAR.position.x)/BAR.size.x*LENGTH[reel]
		elif yes or hit: paused=not paused
		if key or hit: controls=2.
		queue_redraw()
		return
	if key==KEY_TAB or (hit and HERO.has_point(over)):
		hero="a1" if hero=="c2" else "c2"
		_stills()
	elif key in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:
		_browse(choice+(-1 if key in [KEY_A,KEY_LEFT] else 1))
	elif key in [KEY_Q,KEY_E]:
		_browse(choice+(-3 if key==KEY_Q else 3))
	elif key in [KEY_1,KEY_2,KEY_3]:
		choice=page*3+key-KEY_1
		play(ORDER[choice])
	elif key==KEY_P or (hit and PLAY.has_point(over)): _sequence(false)
	elif key==KEY_N or (hit and NEW_ONLY.has_point(over)): _sequence(true)
	elif yes: play(ORDER[choice])
	elif e is InputEventMouse:
		for i in GROUPS.size():
			if hit and _page_tab(i).has_point(over): _browse(i*3)
		for i in 3:
			if _box(i).has_point(over):
				choice=page*3+i
				if hit: play(ORDER[choice])
	queue_redraw()


func _draw() -> void:
	if closing: return
	if reel<0: _index()
	else: _shot()


func _index() -> void:
	draw_rect(VIEW,Color("092336"))
	for i in 16:
		draw_rect(Rect2(0,float(i)*51.,1280,51),Color("155364",.023*i))
	for i in 48:
		var pt:=Vector2(fposmod(277*i+screen_time*4,1280.),fposmod(79*i*i+43*i+sin(screen_time+i)*4,720.))
		star(pt,2+i%3,Color(.86,.97,.9,.15+sin(i+screen_time)*.12))
	for side in [-1,1]:
		draw_line(Vector2(640+side*209,63),Vector2(640+side*382,63),Color("518383"),2.)
		diamond(Vector2(640+side*197,63),6,GOLD)
	caption("风带来的故事",Vector2(640,62),46,PAPER,title_face)
	panel(CLOSE,BLUE,TEAL,false)
	caption("Esc  返回",CLOSE.get_center(),17,WHITE)
	caption("剧 情 试 映",Vector2(117,60),19,TEAL)
	for i in GROUPS.size():
		var tab:=_page_tab(i)
		var on:=i==page
		panel(tab,SEA if on else BLUE,GOLD if on else (TEAL if tab.has_point(over) else Color("336174")),false)
		caption("%02d    %s"%[i+1,GROUPS[i]],tab.get_center(),18,PAPER if on else Color("b7dcdf"))
	for i in 3:
		var box:=_box(i)
		var pos:=page*3+i
		var n:int=ORDER[pos]
		var cc:Color=PALETTE[n]
		var active:=choice==pos
		if active: plaque(box.grow(6),Color(cc,.32),14)
		panel(box,Color("25546a") if active else Color("173950"),cc if active else Color("386173"))
		var origin:=box.position
		var target:=Rect2(origin+Vector2(11,11),Vector2(352,198))
		if i<postcards.size(): draw_texture_rect(postcards[i].get_texture(),target,false)
		draw_rect(Rect2(origin+Vector2(11,210),Vector2(352,2)),cc)
		plaque(Rect2(origin+Vector2(21,23),Vector2(42,32)),INK,6)
		caption("%02d"%(pos+1),origin+Vector2(42,39),18,cc)
		caption(TITLES[n],origin+Vector2(187,252),28,WHITE,title_face)
		caption(PLACES[n]+"   ·   "+str(int(LENGTH[n]))+" 秒",origin+Vector2(187,298),16,cc)
	panel(HERO,BLUE,TEAL,false)
	caption("Tab   切换主角     /     "+("男主" if hero=="a1" else "女主"),HERO.get_center(),18,WHITE)
	panel(PLAY,SEA,GOLD,false)
	caption("P    全篇连播    ·    3 分 47 秒",PLAY.get_center(),21,PAPER)
	panel(NEW_ONLY,BLUE,TEAL,false)
	caption("N    只看新增的 9 段",NEW_ONLY.get_center(),19,WHITE)
	caption("Q / E   翻页      1 – 3   选片      空格   暂停      ←  →   跳转      R   重播      Esc   跳过",Vector2(640,680),17,Color("c0dcdd"))


func _shot() -> void:
	_director(reel).draw(self,sec,hero)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var accent:Color=PALETTE[reel]
	for line in _book(reel).LINES[IDS[reel]]:
		if sec<line[0] or sec>=line[1]: continue
		var voice:String=line[2]
		var words:String=line[3]
		var width:=heavy.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,27).x
		var label:=heavy.get_string_size(voice,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
		var w:=width+label+99.
		var x:=640.-w/2.
		plaque(Rect2(x,604,w,67),Color("081927e8"),11)
		diamond(Vector2(x+20,637),5,accent)
		caption(voice,Vector2(x+37+label*.5,637),21,accent)
		draw_rect(Rect2(x+label+54,624,2,27),Color(accent,.7))
		caption(words,Vector2(x+label+73+width*.5,637),27,WHITE)
	if controls<=0 and not paused: return
	plaque(CLOSE,Color("071d2deb"),8)
	caption("Esc  跳过",CLOSE.get_center(),17,PAPER)
	plaque(Rect2(58,46,332,41),Color("071d2deb"),8)
	caption(("暂停" if paused else "播放")+"   /   "+TITLES[reel]+"   "+str(int(sec))+"  ·  "+str(int(LENGTH[reel]))+" s",Vector2(224,66),17,PAPER)
	draw_rect(Rect2(79,693,1122,6),Color("061e30d9"))
	draw_rect(Rect2(79,693,1122*sec/LENGTH[reel],6),accent)
	diamond(Vector2(79+1122*sec/LENGTH[reel],696),7,WHITE)
