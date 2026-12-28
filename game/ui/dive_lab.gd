extends "porcelain.gd"
## 所有选项在开始时才提交，普通存档和既有航次都不接收调试参数。
signal closed
signal begin(single:bool)
const Trip=preload("res://core/test_trip.gd")
const Run=preload("res://core/dive_run.gd")
const KEYS:=["D","B","P","U"]
const LABELS:=["远征难度","试战首领","使用队伍","能量初值"]
const EXIT:=Rect2(1045,43,136,45)
const RESET:=Rect2(78,592,171,55)
const FIGHT:=Rect2(276,592,416,55)
const GO:=Rect2(720,592,480,55)
var trip
var cursor:=Vector2(-800,-800)
var selected:=0
var picks:=[]
var values:=[]
var locked:=false
var note:=""
var ids:=Run.BUFFS.keys()


func open(state) -> void:
	trip=state
	picks=trip.presets.duplicate()
	values=[trip.depth,trip.boss,int(trip.sample_team),int(trip.charged)]
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()


func _cell(i:int) -> Rect2:
	return Rect2(78+(i%6)*189,235+(i/6)*54,177,46)


func _tab(i:int) -> Rect2:
	return Rect2(78+i*284,112,269,77)


func _step(i:int,by:=1) -> void:
	values[i]=posmod(int(values[i])+by,[3,Trip.BOSSES.size(),2,2][i])
	note=""


func _toggle() -> void:
	note=""
	var code:String=ids[selected]
	if code in picks: picks.erase(code)
	elif picks.size()<5: picks.append(code)
	else: note="最多携带 5 种。点击已选强化可移除。"


func _start(single:bool) -> void:
	if locked: return
	locked=true
	trip.depth=values[0]
	trip.boss=values[1]
	trip.sample_team=bool(values[2])
	trip.charged=bool(values[3])
	trip.presets=picks.duplicate()
	begin.emit(single)


func handle(event:InputEvent) -> void:
	if locked: return
	if event is InputEventKey and event.pressed and not event.echo:
		cursor=Vector2(-800,-800)
		match event.keycode:
			KEY_ESCAPE,KEY_F2: closed.emit()
			KEY_ENTER,KEY_KP_ENTER: _start(false)
			KEY_T: _start(true)
			KEY_SPACE: _toggle()
			KEY_R:
				picks.clear()
				note=""
			KEY_D: _step(0)
			KEY_B: _step(1)
			KEY_P: _step(2)
			KEY_U: _step(3)
			KEY_LEFT: selected=posmod(selected-1,ids.size())
			KEY_RIGHT: selected=posmod(selected+1,ids.size())
			KEY_UP: selected=posmod(selected-6,ids.size())
			KEY_DOWN: selected=posmod(selected+6,ids.size())
	elif event is InputEventMouse:
		cursor=event.position
		var click:bool=event is InputEventMouseButton and event.pressed
		if click and event.button_index==MOUSE_BUTTON_RIGHT:
			closed.emit()
			return
		var tap:bool=click and event.button_index==MOUSE_BUTTON_LEFT
		if tap:
			if EXIT.has_point(cursor): closed.emit()
			elif RESET.has_point(cursor):
				picks.clear()
				note=""
			elif FIGHT.has_point(cursor): _start(true)
			elif GO.has_point(cursor): _start(false)
		for i in 4:
			if click and _tab(i).has_point(cursor):
				if tap: _step(i,1 if cursor.x>=_tab(i).get_center().x else -1)
				elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
					_step(i,-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
		for i in ids.size():
			if _cell(i).has_point(cursor):
				selected=i
				if tap: _toggle()
				break
	queue_redraw()


func _draw() -> void:
	if trip==null: return
	wash()
	shell(Rect2(43,19,1194,680))
	bell(Vector2(101,66),3)
	caption("远征调试",Vector2(214,63),31,TEXT,title_face)
	badge(Rect2(320,45,129,37),"临时旅行",SUN,17,RUST)
	caption("只改变测试副本    ·    试战中按 F6 充满能量",Vector2(749,65),18,SUB)
	command(EXIT,"Esc","返回",false,EXIT.has_point(cursor),16)
	var names:=[Trip.DEPTHS[values[0]],Trip.BOSSES[values[1]],["当前队伍","五只王牌"][values[2]],["正常积累","每场充满"][values[3]]]
	for i in 4:
		var r:=_tab(i)
		var p:=r.get_center()
		tile(r,false,r.has_point(cursor),GLASS)
		caption(KEYS[i]+"   "+LABELS[i],p-Vector2(0,17),16,SUB)
		caption("‹",p-Vector2(111,0),26,TIDE)
		caption("›",p+Vector2(111,0),26,TIDE)
		caption(names[i],p+Vector2(0,13),20,TEXT)
	caption("预选强化   %d / 5"%picks.size(),Vector2(162,212),19,TIDE)
	caption("方向键选择    ·    空格或单击添加、移除    ·    出航后仍可正常三选一",Vector2(879,213),16,SUB)
	for i in ids.size():
		var key:String=ids[i]
		var r:=_cell(i)
		var on:=key in picks
		tile(r,i==selected,r.has_point(cursor),MINT if on else FOAM)
		if on: diamond(r.position+Vector2(18,23),6,RUST)
		caption(Run.BUFFS[key][0],r.get_center(),17,TIDE if on else TEXT)
	tile(Rect2(78,464,1122,64),false,false,GLASS)
	var info:Array=Run.BUFFS[ids[selected]]
	caption(info[0],Vector2(201,495),21,TIDE)
	caption(info[1],Vector2(730,495),fit_px(info[1],827,19),TEXT)
	var depth:int=values[0]
	var title:String=Trip.BOSSES[values[1]]
	var detail:="单场试战使用战斗类强化。补给、探索及结算类强化在完整远征中生效。"
	if values[1]!=3:
		detail="单场试战沿用首领原有档位与规则。预选强化仅用于远征及巨鲸战。"
		if depth==2: detail+=" 本场按困难。"
	caption(note if note!="" else detail,Vector2(640,558),17,RUST if note!="" else SUB)
	command(RESET,"R","清空",false,RESET.has_point(cursor),17)
	command(FIGHT,"T","单场试战   "+title,false,FIGHT.has_point(cursor),18)
	command(GO,"Enter","完整远征   "+names[0],true,GO.has_point(cursor),19)
	caption("离开测试时按 F2 → Backspace，恢复正式旅行。",Vector2(640,670),16,SUB)
