extends SceneTree
## 只创建内存旅行记录。可选 -- --terrain 在隔离的 user:// 留一张两倍像素海图。
const Map := preload("res://ui/waypoints.gd")
const SkyMap := preload("res://world/sky/layout.gd")
const Guide := preload("res://ui/field_guide.gd")
const Log := Map.Log
const Art := Map.Art
const Journey := preload("res://core/journey.gd")
const Explorer := preload("res://core/explorer.gd")
const Town := preload("res://world/town.gd")
const Habitats := Guide.Habitats
const Species := Guide.Species
const Ecology := Guide.Ecology
var checks:=0
var errors:=0
var rides:=[]
var located:=[]
var closed:=0


class Words:
	var texts:=[]
	var rects:=[]
	var problems:=[]
	func record(s:String,at:Vector2,px:int,font:Font,stroke:int) -> void:
		var extent:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var box:=Rect2(at-extent*0.5,extent).grow(stroke)
		if not Rect2(0,0,1280,720).encloses(box): problems.append("出界 "+s)
		for i in rects.size():
			if rects[i].intersects(box): problems.append(texts[i]+" / "+s)
		texts.append(s)
		rects.append(box)


class Board extends "res://ui/waypoints.gd":
	var labels:=Words.new()
	func _draw() -> void:
		labels=Words.new()
		super()
	func caption(s:String,at:Vector2,px:int,color:Color,font:Font=null,stroke:=0,outline:=INK) -> void:
		labels.record(s,at,px,font if font else heavy,stroke)
		super(s,at,px,color,font,stroke,outline)


class Book extends "res://ui/field_guide.gd":
	var labels:=Words.new()
	func _draw() -> void:
		labels=Words.new()
		super()
	func caption(s:String,at:Vector2,px:int,color:Color,font:Font=null,stroke:=0,outline:=INK) -> void:
		labels.record(s,at,px,font if font else heavy,stroke)
		super(s,at,px,color,font,stroke,outline)


class Filter extends "res://ui/guide_filters.gd":
	var labels:=Words.new()
	func _draw() -> void:
		labels=Words.new()
		super()
	func caption(s:String,at:Vector2,px:int,color:Color,font:Font=null,stroke:=0,outline:=INK) -> void:
		labels.record(s,at,px,font if font else heavy,stroke)
		super(s,at,px,color,font,stroke,outline)


var board:=Board.new()
var guide:=Book.new()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok:bool,label:String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=24: push_error("P14_ATLAS "+label)


func _frame(view,label:String) -> String:
	view.queue_redraw()
	await process_frame
	await process_frame
	_check(not view.labels.texts.is_empty() and view.labels.problems.is_empty(),label+" "+str(view.labels.problems))
	return " ".join(view.labels.texts)


func _key(view,key:Key,echo:=false) -> void:
	var e:=InputEventKey.new()
	e.physical_keycode=key
	e.pressed=true
	e.echo=echo
	if view==board: view.handle(e)
	else: view.handle_input(e)


func _click(view,box:Rect2,twice:=false) -> void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=box.get_center()
	e.double_click=twice
	if view==board: view.handle(e)
	else: view.handle_input(e)


func _travel() -> void:
	var t:=Journey.new()
	var town:=Town.new()
	board.open(t)
	_key(board,KEY_ENTER)
	_check(rides==[["town",Vector2(583,666)]],"竞技场一键直达")
	_key(board,KEY_6)
	_key(board,KEY_ENTER)
	_check(rides.size()==1,"未去过潮钟遗窟")
	_key(board,KEY_7)
	_key(board,KEY_ENTER)
	var station=Guide.Residents.sites("town").filter(func(x): return x.id=="station")[0].pos
	_check(rides.back()==["town",station],"潮汐站准确落点")
	for offset in Explorer.FOOTPRINT:
		_check(town.can_walk(station+offset),"站前脚底 "+str(offset))
	town.free()
	for i in Map.STOPS.size():
		_check(Map.CHART.encloses(board._stop(i)) and board._hit(board._stop(i).get_center())==i,"地名点击区 "+str(i))
		_check(board._hit(board._anchor(i)-Vector2(0,17))==i,"图标点击区 "+str(i))
		for j in i: _check(not board._stop(i).intersects(board._stop(j)),"地名相交")
		_click(board,board._stop(i))
		_check(board.focus_idx==i and rides.size()==2,"只选地点不立即出发")
		var words:=await _frame(board,Map.STOPS[i][1]+" 初见")
		_check(words.contains(Map.STOPS[i][1]),"主标题 "+str(i))
		if i>6: _check(words.contains("普通潮钟巨龟"),"初始开启条件 "+str(i))
	_check(t.marks.is_empty(),"查地图未写入到访")
	_key(board,KEY_DOWN)
	_check(board.focus_idx==0,"末站回环")
	_key(board,KEY_RIGHT,true)
	_check(board.focus_idx==0,"忽略长按")
	_key(board,KEY_H)
	_check(board.focus_idx==1,"回到所在地")
	_key(board,KEY_ESCAPE)
	_click(board,Map.BACK)
	_check(closed==2,"两种关闭方式")
	for area in Log.ISLAND:
		for bits in 16:
			t.vault.boss=bool(bits&1)
			t.marks={"visit_depot":bool(bits&2),"isle_power":bool(bits&4)}
			if area!="depot": t.marks["visit_"+area]=bool(bits&8)
			var expected:bool=bits==15 or (area=="depot" and bits==7)
			_check(Map.visited(t,area)==expected,"岛上传送 "+area+" "+str(bits))
			_check(not Map.visited(t,"train"),"车厢不可快旅")
		t.zone=area
		t.marks={"isle_power":true}
		_check(not Map.visited(t,area),"当前岛区不能替代车站到访 "+area)
	t.zone="town"
	t.marks={"visit_depot":true}
	_check(Log.blockage(t,"depot").contains("电源"),"未通电指引")
	t.marks.isle_power=true
	_check(Log.blockage(t,"grid").contains("泵房"),"未到访引导")
	t.zone="rail"
	for area in Journey.ZONES: t.marks["visit_"+area]=true
	t.marks.board=true
	t.marks.job_leaves=true
	t.marks.found_grove=true
	t.marks.found_grotto=true
	t.marks.isle_grid=true
	t.marks.isle_grounded=true
	t.marks.isle_rail_switch=true
	t.marks.isle_boss=true
	t.marks.cup_win_0=true
	t.marks.cup_3_0=true
	t.marks.cup_6_0=true
	var before:=t.marks.duplicate()
	board.open(t)
	_key(board,KEY_H)
	_check(board.focus_idx==10,"所在地为铁路")
	for i in Map.STOPS.size():
		board.focus_idx=i
		var words:=await _frame(board,Map.STOPS[i][1]+" 到访")
		var stop:Array=Map.STOPS[i]
		var n:=rides.size()
		_click(board,Map.GO)
		if i==7:
			_check(n==rides.size() and words.contains("仅可"),"车厢仅供查看")
			continue
		_check(rides.size()==n+1 and rides.back()==[stop[0],stop[3]],"前往 "+stop[1])
		if i>7: _check(rides.back()[1]==Vector2(-100,-100),"由新地图返回默认落脚点")
		if i==0: _check(words.count("1 / 12")==3,"杯赛成绩")
		if i==6: _check(words.contains("第一枚脚印"),"普通委托")
		if i==9 or i==10: _check(words.contains("野生精灵") and words.contains("已见"),"岛上生态")
	_check(t.marks==before,"标注只读")
	var info:Dictionary=board.report
	_check(info.forest.boxes==2 and info.shore.boxes==1 and info.vault.boxes==1,"本岛已知宝箱")
	_check(info.forest.wild.extra==4 and info.shore.wild.extra==4,"发现隐藏支路后计入当地家族")
	_check(info.meadow.tasks.size()==1 and info.station.tasks.size()==6 and info.train.tasks.size()==1,"分区显示可接及未完委托")
	_check(info.grid.boxes==1 and info.magnet.boxes==1 and info.rail.boxes==1 and info.depot.boxes==0,"岛上实际宝箱")
	t.vault.hidden=true
	for flag in ["field_box","wood_box","grove_box","grotto_box","isle_chest","isle_magnet_cache","isle_rail_cache","isle_cave","isle_post","paid_leaves"]:
		t.marks[flag]=true
	info=Log.index_for(t)
	for area in info: _check(info[area].boxes==info[area].opened,"已开箱 "+area)
	_check(info.train.tasks.is_empty() and info.depot.tasks.size()==1 and info.meadow.tasks.is_empty(),"明信片由列车转交值班员")
	t.marks.isle_letter=true
	_check(Log.index_for(t).depot.tasks.is_empty(),"明信片交付即消除")
	_click(board,board._stop(11),true)
	_check(rides.back()==["pump",Map.SPAWN],"双击前往")


func _routes() -> void:
	var t:=Journey.new()
	t.seen.clear()
	t.party.clear()
	guide.browse(t)
	var nests := Guide.NESTS.merged(SkyMap.NESTS)
	nests.merge(preload("res://world/amber/layout.gd").NESTS)
	var secondary:=0
	for i in Species.WILD.size():
		var id:String=Species.WILD[i]
		guide._select(i)
		var places:=guide._habitats(id)
		var areas:=Habitats.zones(id)
		_check(places.size()==areas.size() and places[0]==Habitats.route(id),"主栖息地 "+id)
		_check(areas.size() in [1,2],"一至两张地图 "+id)
		_check(guide.skills.is_empty() and guide.stage==0,"未见只读线索 "+id)
		var words:=await _frame(guide,"未见 "+id)
		_check(words.contains(Ecology.HINTS[id]) and not words.contains(Guide.Forms.title(id,0)),"未见线索 "+id)
		for p in places.size():
			var area:String=areas[p]
			var target:String=places[p]
			_check(words.contains(Habitats.spot_in(id,area)) and words.contains(Guide.REGIONS[area]),"列出全部区域和地貌 "+id)
			if id in Habitats.TALES:
				located.clear()
				_click(guide,guide._habitat_box(p))
				_check(located==[id] and guide.destination.is_empty() and words.contains("列传"),id+" 点击列传")
				continue
			_click(guide,guide._habitat_box(p))
			_check(guide.destination==target and guide._route_point().is_finite() and guide._region_map!=null,"地区预览 "+id+" "+target)
			if area not in Habitats.PARENT:
				_check(guide._route_point()==nests[target][id],"实地坐标 "+id+" "+target)
			else:
				_check(Guide.Residents.sites(target).any(func(s):return s.id==area and s.pos==guide._route_point()),"隐藏区入口 "+id)
			var view:=await _frame(guide,"路线 "+id+" "+area)
			_check(view.contains(guide._directions()),"路径 "+id)
			_check(view.contains("走近痕迹")==Habitats.trace_in(id,area),"按实际地点静观 "+id+" "+area)
			if target in ["rail","magnet"]:
				_check(view.contains("普通潮钟巨龟") and Ecology.site_note(id,area)!="","岛上路线及生态 "+id)
			if p==1:
				secondary+=1
				_key(guide,KEY_X)
				_check(guide.destination==places[0],"切回主栖息地 "+id)
			_key(guide,KEY_M)
			_check(guide.destination.is_empty(),"收起 "+id)
	_check(secondary==Habitats.SECONDARY.size(),"跨区数据表")
	for area in nests:
		t.zone=area
		guide.browse(t)
		for id in nests[area]:
			guide._select(Species.WILD.find(id))
			located.clear()
			_key(guide,KEY_M)
			_check(located==[id] and guide.destination.is_empty(),"实际地图定位 "+id+" "+area)
			_check(guide._local_area(id)==area,"当地生态 "+id)
	t.zone="town"
	t.vault.boss=true
	t.marks={"visit_depot":true,"isle_power":true,"visit_rail":true}
	for id in Species.WILD: t.discover(id)
	guide.browse(t)
	guide._select(Species.WILD.find("ex16"))
	_key(guide,KEY_M)
	_check(guide._directions().contains("快速旅行"),"已到访铁路")
	_key(guide,KEY_M)
	for id in Habitats.IDS:
		guide._select(Species.WILD.find(id))
		var words:=await _frame(guide,"已见 "+id)
		_check(words.contains(Guide.Forms.title(id,0)),"已见可查 "+id)
		if Habitats.zone(id) in Log.ISLAND:
			var note:=Ecology.site_note(id,Habitats.zone(id))
			_check("".join(guide.labels.texts).contains(note),"岛上生态 "+id)
		_key(guide,KEY_I)
		await _frame(guide,"生态 "+id)
		_key(guide,KEY_I)


func _filtering() -> void:
	var t:=Journey.new()
	guide.browse(t)
	var panel:=Filter.new()
	root.add_child(panel)
	panel.setup(guide.seen,Guide.Filters.ALL,Guide.TYPES,Guide.COLORS)
	await _frame(panel,"新筛选页")
	panel.free()
	for area in Habitats.ZONES:
		var expected:=Habitats.members(area)
		for story in Habitats.TALES:
			if Habitats.zone(story)==area: expected.append(story)
		_key(guide,KEY_G)
		var f=guide.filter_panel
		_click(guide,f._box(3,f.choices[3].find(area)))
		_check(f.count==expected.size(),"所有主次目击 "+area)
		_key(guide,KEY_ENTER)
		_key(guide,KEY_B)
		var ids:=[]
		for page in guide._pages:
			for entry in page: ids.append(Species.WILD[entry])
		_check(ids.size()==expected.size() and ids.all(func(x): return x in expected),"分区全集 "+area)
		_check(guide.region_filter==area,"按区域筛选 "+area)
		await _frame(guide,"区域筛选 "+area)
		if area=="rail":
			guide._select(Species.WILD.find("ex37"))
			var text:=await _frame(guide,"副区筛选")
			_check(text.contains("直接接触") and not text.contains("走近痕迹") and text.contains("未知精灵"),"未见副区的接触方式")
		_key(guide,KEY_B)
	_key(guide,KEY_G)
	_key(guide,KEY_RIGHT)
	_key(guide,KEY_ENTER)
	_check(guide.filter_panel and guide.filter_panel.count==0,"战斗筛选不暴露未见属性")
	_key(guide,KEY_R)
	_key(guide,KEY_DOWN)
	_key(guide,KEY_DOWN)
	_key(guide,KEY_DOWN)
	_key(guide,KEY_LEFT)
	_key(guide,KEY_ENTER)
	_check(guide.region_filter=="rail","键盘选地区")
	_key(guide,KEY_C)
	_click(guide,guide._stamp(0))
	_check(guide.region_filter=="" and guide.index==0,"跨筛选跳回图鉴")
	_key(guide,KEY_G)
	_key(guide,KEY_RIGHT)
	_key(guide,KEY_ENTER)
	_check(guide.unit.id=="ember" and guide.filters[0]=="火","保留原筛选")
	_check(t.marks.is_empty(),"翻阅图鉴不写入档案")


func _run() -> void:
	root.add_child(board)
	board.chosen.connect(func(zone,at): rides.append([zone,at]))
	board.close_map.connect(func(): closed+=1)
	var terrain:=Art.new().render()
	_check(terrain.get_size()==Art.SIZE and Art.POINTS.size()==Map.STOPS.size(),"海图底版")
	if "--terrain" in OS.get_cmdline_user_args():
		terrain.resize(828,504,Image.INTERPOLATE_NEAREST)
		_check(terrain.save_png("user://atlas.png")==OK,"导出海图")
	await _travel()
	board.free()
	root.add_child(guide)
	guide.locate.connect(func(id): located.append(id))
	await _routes()
	await _filtering()
	guide.free()
	print("P14_ATLAS checks=%d errors=%d"%[checks,errors])
	quit(int(errors>0))
