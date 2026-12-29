extends "station_skin.gd"
## 海铃旅行簿。选区只读取进度，跳转和领取均交给旅行控制器。
signal closed
signal action(verb:String,row:Dictionary)
const Log=preload("voyage_log.gd")
const People=preload("res://art/life/sprites.gd")
const Masters=preload("res://core/masters.gd")
const Scenery=preload("res://world/sky/scenery.gd")
const EXIT=Rect2(1098,28,134,44)
const MAIN=Rect2(859,548,326,58)
const PIN=Rect2(563,548,282,58)
const PREV=Rect2(70,578,91,40)
const NEXT=Rect2(376,578,91,40)
const HUE=Color("afece0")
const DARK=Color("0b3047")
const MUTED=Color("496d72")
const LEGENDS:=Rect2(610,29,170,42)
var per_page:=7
var ctx
var tab:=0
var index:=0
var items:=[]
var note:=""
var over:=Vector2(-2,-2)
var picture:Texture2D
var card:={}
var primary:=[]
var secondary:=[]
var intro:=""
var tally:=0


func setup(c,start:int)->void:
	ctx=c
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_switch(start)


func _switch(i:int)->void:
	if i==6:
		action.emit("masters",{})
		return
	tab=posmod(i,6)
	ctx.homecoming.section=tab
	items=Log.rows(ctx,tab)
	per_page=9 if tab==0 else 7
	tally=0
	for d in items: tally+=int(d.done)
	var selected:int=ctx.homecoming.bookmark[tab]
	if selected==0 and tab==0:
		for j in items.size():
			if items[j].state=="进行中":
				selected=j
				break
	if selected==0 and tab==4:
		selected=ctx.journey.ZONES.find(ctx.journey.zone)
	_select(selected)


func _path(z:String)->String:
	if z in ctx.journey.AMBER_ZONES: return "res://art/amberland/"+z+".png"
	if z in ctx.journey.SKY_ZONES: return Scenery.Backdrop.path(z)
	if z in ctx.journey.BAY_ZONES: return "res://art/bay/"+z+".png"
	if z in ctx.journey.RIDGE_ZONES: return "res://art/ridge/"+z+".png"
	if z in ["train","depot","pump","grid","core"]: return "res://art/isle/"+z+".png"
	return "res://world/"+("harbor" if z=="town" else z)+".png"


func _select(i:int)->void:
	index=posmod(i,items.size())
	ctx.homecoming.bookmark[tab]=index
	card=items[index]
	note=""
	var z:String=card.zone
	if z=="":
		z="town" if tab==1 else ["town","town","town","vault","depot","core","hangar","sanctum","skydock","skytemple","plumetown","plumetown","shore","depot"][index]
	var pic:=_path(z)
	if card.kind=="bloom" and card.open: pic="res://world/bloom/grove.png"
	if card.kind=="door" and card.open: pic="res://art/shore_rooms/"+z+".png"
	picture=load(pic) if ResourceLoader.exists(pic) else ctx.HARBOR
	secondary=[]
	primary=[]
	intro=""
	var reason:=Log.restriction(ctx,z)
	var here:bool=ctx.journey.zone==z
	var pinned:bool=ctx.journey.marks.has(Log.PREFIX+card.kind+"_"+card.id)
	match card.kind:
		"job":
			primary=["journal","打开委托簿"]
			if card.status in ["可接取","进行中","可领取"]:
				primary=["job",{"可接取":"接取委托","进行中":"取消追踪" if ctx.journey.tracked==card.id else "追踪委托","可领取":"领取报酬"}[card.status]]
				secondary=["journal","委托簿"]
		"movie":
			if card.open: primary=["movie","播放短片"]
		_:
			if card.open:
				if reason=="" or (ctx.homecoming.preview and z=="train"):
					primary=["jump",("回到地图" if card.done or card.kind=="chapter" else "定位目标") if here else "前往"+ctx.ZONE_NAMES[z]]
					if ctx.homecoming.preview and card.kind in ["bloom","door","pair","story"]:
						primary=["pair_test" if card.kind=="pair" else "jump","配队并体验" if card.kind=="pair" else "直接体验"]
				else: intro=reason
				if card.kind in ["bloom","story","door","pair","area","chapter","errand"] and not card.done:
					secondary=["pin","取消追踪" if pinned else "追踪目标"]
				if card.kind=="pair" and not card.ready and not card.done and not ctx.homecoming.preview:
					secondary=["party","调整队伍"]
	queue_redraw()


func _tab_box(i:int)->Rect2:
	return Rect2(47+170*i,93,163,51)


func _row_box(i:int)->Rect2:
	return Rect2(64,170+44*i,408,41) if tab==0 else Rect2(64,177+56*i,408,52)


func _slide(di:int)->void:
	var page:=posmod(int(index/per_page)+di,ceili(float(items.size())/per_page))
	_select(mini(page*per_page+index%per_page,items.size()-1))


func _act(btn:Array)->void:
	if not btn.is_empty(): action.emit(btn[0],card)
	else:
		note=card.lock if not card.open else intro
		queue_redraw()


func handle(e:InputEvent)->void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE,KEY_F1: closed.emit()
			KEY_F6: action.emit("legends",{})
			KEY_LEFT,KEY_Q,KEY_A: _switch(posmod(tab-1,6))
			KEY_RIGHT,KEY_E,KEY_D,KEY_TAB: _switch(posmod(tab+1,6))
			KEY_UP,KEY_W: _select(index-1)
			KEY_DOWN,KEY_S: _select(index+1)
			KEY_PAGEUP: _slide(-1)
			KEY_PAGEDOWN: _slide(1)
			KEY_HOME: _select(0)
			KEY_END: _select(items.size()-1)
			KEY_T: _act(secondary)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: _act(primary)
			_:
				if e.keycode>=KEY_1 and e.keycode<=KEY_7: _switch(e.keycode-KEY_1)
	elif e is InputEventMouse:
		over=e.position
		queue_redraw()
		if not (e is InputEventMouseButton and e.pressed): return
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: _select(index-1)
			MOUSE_BUTTON_WHEEL_DOWN: _select(index+1)
			MOUSE_BUTTON_RIGHT: closed.emit()
			MOUSE_BUTTON_LEFT:
				if LEGENDS.has_point(over): action.emit("legends",{})
				elif EXIT.has_point(over): closed.emit()
				elif MAIN.has_point(over): _act(primary)
				elif PIN.has_point(over): _act(secondary)
				elif PREV.has_point(over): _slide(-1)
				elif NEXT.has_point(over): _slide(1)
				else:
					for i in 7:
						if _tab_box(i).has_point(over):
							_switch(i)
							return
					for i in per_page:
						var n:=int(index/per_page)*per_page+i
						if n<items.size() and _row_box(i).has_point(over):
							if n==index and e.double_click: _act(primary)
							else: _select(n)
							return


func _type(s:String,at:Vector2,px:int,col:Color,w:float,f:Font=null)->void:
	if f==null: f=heavy
	while f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w and px>13: px-=1
	var width:=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	caption(s,at+Vector2(width*.5,0),px,col,f)


func _wrap(s:String,y:int)->void:
	var line:=""
	for ch in s:
		if regular.get_string_size(line+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x>602:
			_type(line,Vector2(577,y),21,INK,610,regular)
			line=""
			y+=29
		line+=ch
	_type(line,Vector2(577,y),21,INK,610,regular)


func _button(box:Rect2,label:String,hot:bool)->void:
	var fill:=GOLD if hot else Color("d6efe4")
	if box.has_point(over): fill=WHITE if hot else HUE
	panel(box,fill,BRASS if hot else SEA,false)
	caption(label,box.get_center(),20 if box.size.y>50 else 16,INK)


func _art()->void:
	var box:=Rect2(543,182,661,152)
	draw_rect(box.grow(4),DARK)
	var src:=picture.get_size()
	var size_px:=Vector2(src.x,src.x*box.size.y/box.size.x)
	var y:=clampf(src.y*.45-size_px.y/2.,0,src.y-size_px.y)
	draw_texture_rect_region(picture,box,Rect2(Vector2(0,y),size_px),Color.WHITE if card.open else Color("8298aa"))
	for i in 24:
		draw_rect(Rect2(box.position+Vector2(0,box.size.y-3*i-3),Vector2(box.size.x,3)),Color(INK,.94-.037*i))
	if card.has("art") or card.kind=="job":
		var art:int=card.art if card.has("art") else ctx.Jobs.JOBS[card.id][8]
		var portrait:=People.person(art)
		var scale_px:=139./portrait.get_height()
		draw_texture_rect(portrait,Rect2(Vector2(1120,195),portrait.get_size()*scale_px),false)
	var where:String=ctx.ZONE_NAMES[card.zone] if card.zone!="" else card.detail
	plaque(Rect2(556,194,176,35),Color("0c2c44eb"),6)
	caption(where,Vector2(644,211),17,HUE)
	caption("%02d"%[index+1],Vector2(579,303),23,GOLD)
	_type(card.title,Vector2(611,302),33,WHITE,495,title_face)


func _draw()->void:
	if not ctx or items.is_empty(): return
	draw_rect(VIEW,Color("071d32f9"))
	for i in 18:
		draw_rect(Rect2(0,40*i,1280,40),Color(.12,.41,.47,i*.021))
	for i in 82:
		var x:=posmod(i*211,1320)-20
		var y:=posmod(i*67,720)
		star(Vector2(x,y),2+i%4,Color(.78,1.,.96,.13))
	bell(Vector2(69,47),3)
	_type("旅行簿",Vector2(112,48),36,PAPER,210,title_face)
	_button(LEGENDS,"F6   精灵列传",false)
	_type("琥珀沙海    /    "+ctx.ZONE_NAMES[ctx.journey.zone],Vector2(265,51),18,HUE,380)
	var status:String="临时体验   ·   不写入存档" if ctx.testing.original!=null else "大师赛   %d / %d"%( [Masters.total(ctx.journey),Masters.COUNT] )
	caption(status,Vector2(926,51),18,GOLD)
	_button(EXIT,"Esc   返回",false)
	for i in 7:
		var box:=_tab_box(i)
		var on:=i==tab
		var edge:=GOLD if on or i==6 else TEAL if box.has_point(over) else Color("366479")
		panel(box,GOLD if on else BLUE,edge,false)
		caption("%d    %s"%[i+1,Log.TABS[i]],box.get_center(),21,INK if on else GOLD if i==6 else WHITE)
	panel(Rect2(45,157,446,480),Color("10344a"),Color("45838d"))
	for i in per_page:
		var n:=int(index/per_page)*per_page+i
		if n>=items.size(): break
		var row:Dictionary=items[n]
		var box:=_row_box(i)
		var on:=n==index
		plaque(box,Color("fff4d7") if on else Color("26627a") if box.has_point(over) else Color("194559"),7)
		var sub:Color=SEA if on else HUE if row.done else GOLD if row.open else Color("9aafbc")
		if on: diamond(box.position+Vector2(18,box.size.y/2.),7,BRASS)
		else: diamond(box.position+Vector2(18,box.size.y/2.),4,sub)
		_type(row.title,box.position+Vector2(38,box.size.y/2.),20,INK if on else WHITE if row.open else Color("bccfd3"),252)
		caption(row.state,box.position+Vector2(348,box.size.y/2.),16,sub)
	if items.size()>per_page:
		_button(PREV,"上一页",false)
		_button(NEXT,"下一页",false)
	caption("第  %d / %d  页"%[int(index/per_page)+1,ceili(float(items.size())/per_page)],Vector2(268,598),17,HUE)
	panel(Rect2(516,157,716,480),Color("fff6dc"),Color("84cfbd"))
	_art()
	_type(card.detail,Vector2(577,369),19,SEA,466)
	var progress:="%d / %d"%[tally,items.size()]
	caption("已完成  "+progress if tab!=5 else "已看  "+progress,Vector2(1110,369),16,MUTED)
	draw_line(Vector2(569,393),Vector2(1181,393),Color("b6cfbf"),2.)
	_wrap(card.hint if card.open else card.lock,420)
	var bottom:String=note if note!="" else intro if intro!="" else card.bottom
	_type(bottom,Vector2(577,507),17,BRASS if note!="" else MUTED,606)
	if not secondary.is_empty(): _button(PIN,"T     "+secondary[1],false)
	if not primary.is_empty(): _button(MAIN,"Enter    "+primary[1],true)
	else: caption("尚未开通" if not card.open else "请沿原路线前往",MAIN.get_center(),19,MUTED)
	caption("1 – 7  切换栏目      Q / E  切换      ↑ ↓  选择      PgUp / PgDn  翻页      Enter  确认",Vector2(640,676),18,WHITE)
