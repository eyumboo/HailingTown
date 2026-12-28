extends "res://ui/porcelain.gd"
## 海铃旅行线。数字 1–6 沿用旧站序，打开时直接回车仍能到竞技场门口。
signal close_map
signal chosen(zone:String, at:Vector2)

const Route := preload("res://world/route.gd")
const Art := preload("atlas_art.gd")
const Log := preload("atlas_log.gd")
const Railway := preload("res://core/railway.gd")
const CHART := Rect2(34,106,828,504)
const BACK := Rect2(1096,27,142,42)
const GO := Rect2(907,652,334,47)
const HERE := Rect2(704,652,166,47)
const SPAWN := Railway.START
const FIND_BOX:=Rect2(37,653,164,44)
const FIND_NEW:=Rect2(212,653,148,44)
const DIVE:=Rect2(740,26,330,43)
const RIDGE:=Rect2(371,653,299,44)
var highland
var pinned:=""
var info:=""
const STOPS := [
	["town","海铃竞技场","海滨步道 · 海铃杯报名台",Vector2(583,666)],
	["town","海铃镇","喷泉广场 · 恢复全队",Vector2(764,444)],
	["meadow","滨海草原","西侧小径 · 风车和盐穗田",Route.MEADOW_WEST],
	["shore","退潮石滩","西侧沙路 · 潮汐礁台",Route.SHORE_WEST],
	["forest","海岸森林","林间入口 · 听潮花径",Route.FOREST_WEST],
	["vault","潮钟遗窟","来时的渡口 · 双钟机关",Route.VAULT_WEST],
	["town","潮汐站","海铃镇北 · 委托板与跨海列车",Railway.STATION],
	["train","跨海列车","潮汐站 ⇄ 雾礁岛车站",SPAWN],
	["depot","雾礁岛车站","站台 · 磁砂海岸入口",SPAWN],
	["magnet","磁砂海岸","晶礁浅滩 · 野生精灵 Lv.7",SPAWN],
	["rail","高架铁路","迎风桥栏 · 野生精灵 Lv.9",SPAWN],
	["pump","发电所泵房","发电所 · 进水阀与旁路",SPAWN],
	["grid","配电层","发电所 · 电闸与升降梯",SPAWN],
	["core","深海机组","发电所深处 · 首领挑战",SPAWN],
]
const STOP_HINTS := [
	"进门一直往北走，在报名台选赛制。",
	"从喷泉往北走，可以到精灵研究所。",
	"沿东边的沙路走，可以抵达退潮石滩。",
	"穿过东边的林道，可以抵达海岸森林。",
	"战胜巡林人后，从听潮花径进入遗窟。",
	"敲响两座潮钟，再挑战守桥精英。",
	"普通巨龟首胜后进站按 T 乘车。",
	"在车厢两端按 Enter 下车。",
	"接通站台电源，开启岛上快速旅行。",
	"从海岸向东，沿着铁轨登上高架。",
	"扳动道岔后，沿铁轨前往发电所。",
	"关闭进水再排水，或接通旁路。",
	"修好接地装置可以削弱机组首领。",
	"普通首胜后可以挑战过载模式。",
]
var focus_idx:=0
var t
var hover:=Vector2(-1,-1)
var report:Dictionary
var chart_texture:Texture2D
var current:=1


static func visited(progress,id:String) -> bool:
	return Log.blockage(progress,id).is_empty()


func open(progress) -> void:
	t=progress
	focus_idx=0
	hover=Vector2(-1,-1)
	report=Log.index_for(t)
	current=1
	if t.zone!="town":
		for i in STOPS.size():
			if STOPS[i][0]==t.zone: current=i
	chart_texture=Art.map_texture()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _key_at(i:int) -> String:
	if i==0: return "arena"
	if i==6: return "station"
	return STOPS[i][0]


func _anchor(i:int) -> Vector2:
	return CHART.position + Vector2(Art.POINTS[i])*2


func _stop(i:int) -> Rect2:
	var width:int=STOPS[i][1].length()*17+40
	return Rect2(_anchor(i)+Vector2(-floori(width*0.5),6),Vector2(width,33))


func _hit(at:Vector2) -> int:
	for i in STOPS.size():
		if _stop(i).has_point(at) or Rect2(_anchor(i)-Vector2(33,49),Vector2(66,55)).has_point(at): return i
	return -1


func _go() -> void:
	var s:Array=STOPS[focus_idx]
	if visited(t,s[0]): chosen.emit(s[0],s[3])


func _locate(boxes:bool) -> void:
	pinned=""
	for offset in range(1,STOPS.size()+1):
		var i:=posmod(focus_idx+offset,STOPS.size())
		var row:Dictionary=report[_key_at(i)]
		if boxes:
			if not row.arrived or row.opened>=row.boxes: continue
			var key:=_key_at(i)
			pinned={"meadow":"field_box","shore":"grotto","forest":"grove" if t.marks.has("wood_box") else "wood_box","magnet":"cache","rail":"cache","grid":"chest","vault":"hidden"}.get(key,"")
		else:
			if row.arrived or i in [0,6,7]: continue
		focus_idx=i
		info="抵达后可按 M 查看宝箱位置" if boxes else "沿主线前往，初次到访后登记"
		if pinned=="hidden": info="遗窟宝箱   ·   听见两声钟鸣后看南岸"
		if pinned in ["grotto","grove"]: info="宝箱就在已发现的隐藏区里"
		return
	info="已发现的宝箱都已打开" if boxes else "所有旅行站点均已到访"


func _submarine() -> void:
	focus_idx=9
	pinned="cave"
	info="北崖暗洞   ·   检查潜艇，开启远征" if t.marks.get("isle_boss",false) else "击败普通轰雷巨鹿后可下潜"


func _step(direction:int) -> void:
	focus_idx=posmod(focus_idx+direction,STOPS.size())


func open_ridge()->void:
	if highland!=null: return
	highland=preload("rust_board.gd").new()
	add_child(highland)
	highland.open(t)
	highland.back.connect(_world)
	highland.leave.connect(func(): close_map.emit())
	highland.depart.connect(_summit)


func _summit(z:String,focus:String)->void:
	pinned=focus
	chosen.emit(z,SPAWN)


func _world()->void:
	highland.hide()
	highland.queue_free()
	highland=null
	queue_redraw()


func handle(event:InputEvent) -> void:
	if highland!=null:
		highland.handle(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key:int=event.keycode if event.keycode else event.physical_keycode
		if key not in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			info=""
			pinned=""
		match key:
			KEY_B: open_ridge()
			KEY_C: _locate(true)
			KEY_N: _locate(false)
			KEY_R: _submarine()
			KEY_ESCAPE,KEY_T,KEY_M,KEY_BACKSPACE: close_map.emit()
			KEY_LEFT,KEY_A,KEY_UP,KEY_W: _step(-1)
			KEY_RIGHT,KEY_D,KEY_DOWN,KEY_S,KEY_TAB: _step(1)
			KEY_HOME,KEY_H: focus_idx=current
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: _go()
			KEY_0: focus_idx=9
			_:
				if key>=KEY_1 and key<=KEY_9: focus_idx=key-KEY_1
	elif event is InputEventMouse:
		hover=event.position
		if event is InputEventMouseButton and event.pressed:
			if not GO.has_point(hover):
				info=""
				pinned=""
			match event.button_index:
				MOUSE_BUTTON_RIGHT: close_map.emit()
				MOUSE_BUTTON_WHEEL_UP: _step(-1)
				MOUSE_BUTTON_WHEEL_DOWN: _step(1)
				MOUSE_BUTTON_LEFT:
					if BACK.has_point(hover): close_map.emit()
					elif GO.has_point(hover): _go()
					elif HERE.has_point(hover): focus_idx=current
					elif FIND_NEW.has_point(hover): _locate(false)
					elif FIND_BOX.has_point(hover): _locate(true)
					elif RIDGE.has_point(hover): open_ridge()
					elif DIVE.has_point(hover): _submarine()
					else:
						var i:=_hit(hover)
						if i>=0:
							focus_idx=i
							if event.double_click: _go()
	else: return
	queue_redraw()


func _draw() -> void:
	if t==null: return
	wash()
	_header()
	shell(Rect2(20,91,856,535))
	_bevel(CHART.grow(3),DEEP,3)
	draw_texture_rect(chart_texture,CHART,false)
	var over:=_hit(hover)
	for i in STOPS.size(): _pin(i,over==i)
	_details()
	_footer()


func _header() -> void:
	shell(Rect2(20,12,1240,70))
	bell(Vector2(61,46),2)
	caption("世界地图",Vector2(152,45),30,TEXT,title_face)
	for n in 2:
		var areas:=Log.MAINLAND if n==0 else Log.ISLAND
		var count:=Log.visited_count(t,areas)
		var x:=256+n*235
		caption("海铃一带" if n==0 else "雾礁岛",Vector2(x+39,36),18,TIDE)
		caption("到访  %d / %d"%[count,areas.size()],Vector2(x+149,37),16,SUB)
		bar(Rect2(x,54,194,10),float(count)/areas.size(),SPRING if n==0 else OCEAN)
	var ready:bool=t.vault.boss
	var train:="列车已开通" if ready else "列车尚未开通"
	if ready and t.marks.get("isle_power",false): train="雾礁岛已供电"
	if t.marks.get("isle_boss",false):
		command(DIVE,"R","磁砂海岸   ·   深海远征",true,DIVE.has_point(hover))
	else:
		badge(Rect2(738,29,166,36),train,MINT if ready else SUN,17,TIDE if ready else RUST)
		caption("点选地名查看",Vector2(1002,47),17,SUB,regular)
	command(BACK,"Esc","返回",false,BACK.has_point(hover))


func _pin(i:int,over:bool) -> void:
	var row:Dictionary=report[_key_at(i)]
	var selected:=i==focus_idx
	var box:=_stop(i)
	var at:=_anchor(i)
	var accent:=ACCENT if selected else (MINT if row.arrived else Color("b6d1d6"))
	var edge:=Color("71382a") if selected else Color("16445a")
	_bevel(Rect2(box.position+Vector2(0,3),box.size),Color("12354970"),6)
	_bevel(box,edge,6)
	_bevel(box.grow(-2),SUN if selected else (FOAM if row.arrived or over else Color("d1e2df")),5)
	if over: _bevel(box.grow(-3),GLASS if not selected else Color("ffdbac"),4)
	var spot:=Vector2(box.position.x+16,box.get_center().y)
	if i==current:
		diamond(spot,11,TIDE)
		diamond(spot,7,MINT)
		diamond(spot,3,FOAM)
	elif i<10:
		_bevel(Rect2(spot-Vector2(10,11),Vector2(20,22)),accent,4)
		caption(str((i+1)%10),spot,15,FOAM if selected else TEXT)
	else:
		diamond(spot,7,TIDE if row.arrived else SUB)
		if not row.arrived: diamond(spot,4,Color("d1e2df"))
	caption(STOPS[i][1],box.get_center()+Vector2(11,0),17,RUST if selected else (TEXT if row.arrived else SUB))
	if selected:
		var top:=at-Vector2(0,52)
		diamond(top,11,edge)
		diamond(top,9,GOLD)
		diamond(top,5,ACCENT)
		diamond(top,2,FOAM)
	if row.arrived and row.opened<row.boxes: _chest(at+Vector2(-35,-14))
	if not row.tasks.is_empty(): _task(at+Vector2(34,-15))


func _chest(at:Vector2) -> void:
	_bevel(Rect2(at-Vector2(12,10),Vector2(24,20)),INK,4)
	_bevel(Rect2(at-Vector2(10,8),Vector2(20,16)),GOLD,3)
	draw_rect(Rect2(at-Vector2(9,5),Vector2(18,11)),Color("d4783d"))
	draw_rect(Rect2(at-Vector2(10,2),Vector2(20,3)),INK)
	draw_rect(Rect2(at-Vector2(2,3),Vector2(5,6)),GOLD)


func _task(at:Vector2) -> void:
	diamond(at,14,INK)
	diamond(at,12,ACCENT)
	draw_rect(Rect2(at-Vector2(2,7),Vector2(4,8)),FOAM)
	draw_rect(Rect2(at+Vector2(-2,3),Vector2(4,4)),FOAM)


func _details() -> void:
	shell(Rect2(888,91,372,535))
	var row:Dictionary=report[_key_at(focus_idx)]
	var stop:Array=STOPS[focus_idx]
	var heading:String=stop[1]
	caption(heading,Vector2(1017,133),fit_px(heading,199,29),TEXT,title_face)
	var status:="已到访" if row.arrived else "未到访"
	if focus_idx in [0,6]: status="公共站点"
	if focus_idx==current: status="所在地"
	badge(Rect2(1129,115,107,36),status,MINT if row.arrived else WASH,18,TIDE if row.arrived else SUB)
	caption(stop[2],Vector2(1074,175),19,SUB,regular)
	divider(913,198,321)
	caption("探索记录",Vector2(959,222),19,TEXT)
	var power:=preload("res://core/field_power.gd").spots(stop[0])
	var finds:=0
	for id in power:
		if t.marks.has("rt_"+stop[0]+"_"+id): finds+=1
	var amount:int=int(row.arrived)+row.opened+row.wild.owned+finds
	var possible:int=1+row.boxes+row.wild.total+power.size()
	for step in row.rows:
		if step[1] is bool:
			amount+=int(step[1])
			possible+=1
		elif "/" in step[1]:
			var counts:PackedStringArray=step[1].split("/")
			amount+=int(counts[0])
			possible+=int(counts[1])
	caption("%d%%"%floori(100.0*amount/possible),Vector2(1040,222),16,TIDE)
	var wild:Dictionary=row.wild
	var y:=260
	if wild.total:
		var extra:="含支路 %d 族"%wild.extra if wild.extra else "野生精灵"
		caption("%s  ·  %d 族"%[extra,wild.total],Vector2(1151,222),16,SUB)
		caption("已见  %d / %d"%[wild.seen,wild.total],Vector2(982,260),18,TIDE)
		caption("已获  %d / %d"%[wild.owned,wild.total],Vector2(1164,260),18,TIDE)
		bar(Rect2(914,278,141,10),float(wild.seen)/wild.total,OCEAN)
		bar(Rect2(1093,278,141,10),float(wild.owned)/wild.total)
		y=314
	for check in row.rows:
		var yes:bool=check[1] if check[1] is bool else true
		var value:String=("已完成" if yes else "未完成") if check[1] is bool else check[1]
		tile(Rect2(912,y-18,324,36),false,false,PALE)
		diamond(Vector2(932,y),6,DEEP if yes else LINE)
		caption(check[0],Vector2(1013,y),17,TEXT)
		caption(value,Vector2(1171,y),17,TIDE if yes else SUB)
		y+=41 if wild.total else 46
	var boxes:="宝箱  %d / %d"%[row.opened,row.boxes] if row.boxes else "宝箱  —"
	if power.size()>0:
		badge(Rect2(912,383,108,37),boxes,SUN if row.boxes>row.opened else WASH,16,TEXT)
		badge(Rect2(1026,383,102,37),"能力  %d/%d"%[finds,power.size()],MINT if finds==power.size() else WASH,16,TEXT)
		badge(Rect2(1134,383,102,37),"待办  %d"%row.tasks.size(),SUN if row.tasks else WASH,16,TEXT)
	else:
		badge(Rect2(912,383,154,37),boxes,SUN if row.boxes>row.opened else WASH,17,TEXT)
		badge(Rect2(1077,383,159,37),"未完委托  %d"%row.tasks.size(),SUN if row.tasks else WASH,17,TEXT)
	var task:String="这里没有待办委托"
	if row.tasks:
		task=row.tasks[0]
		if row.tasks.size()>1: task+="  等 %d 件"%row.tasks.size()
	caption(task,Vector2(1074,444),fit_px(task,314,17),RUST if row.tasks else SUB)
	divider(914,469,320)
	var tip:String=STOP_HINTS[focus_idx] if info=="" else info
	if focus_idx==9 and info.is_empty() and t.marks.get("isle_boss",false):
		tip="鲸歌铜章   ·   已取得" if t.marks.has("dive_whale") else "从北崖的暗洞登上潜艇"
	caption(tip,Vector2(1074,494),fit_px(tip,321,17,regular),TEXT,regular)
	var available:bool=row.locked.is_empty()
	tile(Rect2(910,523,328,81),false,false,GLASS if available else SUN)
	var heading2:="快速旅行已开放" if available else "快速旅行未开放"
	if stop[0]=="train": heading2="沿途车厢 · 不设旅行站点"
	caption(heading2,Vector2(1074,546),18,TIDE if available else RUST)
	var help:String="按 Enter 或双击地图上的地点" if available else row.locked
	caption(help,Vector2(1074,580),fit_px(help,312,17),TEXT)


func _footer() -> void:
	shell(Rect2(20,639,1240,72))
	command(FIND_BOX,"C","未开宝箱",false,FIND_BOX.has_point(hover),16)
	command(FIND_NEW,"N","未到访",false,FIND_NEW.has_point(hover),16)
	command(RIDGE,"B","锈潮群山  ·  专线",true,RIDGE.has_point(hover),17)
	command(HERE,"H","所在地",false,HERE.has_point(hover))
	var available:bool=report[_key_at(focus_idx)].locked.is_empty()
	if available: command(GO,"Enter","前往"+STOPS[focus_idx][1],true,GO.has_point(hover))
	else: badge(GO,"仅供查看" if focus_idx==7 else "尚未解锁",WASH,19,SUB)
