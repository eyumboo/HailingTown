extends SceneTree
## 只读内存中的测试旅程。带图形渲染器运行时可在 -- 后加 --shots 留图。
const Guide = preload("res://ui/field_guide.gd")
const Journey = preload("res://core/journey.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Forms = preload("res://core/forms.gd")
const Ecology = preload("res://ui/ecology.gd")
var checks := 0
var errors := 0
var closed := 0
var located: Array[String] = []
var shots := "--shots" in OS.get_cmdline_user_args()


class Probe extends "res://ui/field_guide.gd":
	var labels := []
	var bounds: Array[Rect2] = []
	var problems: Array[String] = []

	func _draw() -> void:
		labels.clear()
		bounds.clear()
		problems.clear()
		super()

	func caption(value: String, center: Vector2, size_px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		if not face: face = heavy
		var extent := face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px)
		var box := Rect2(center-extent*0.5,extent).grow(stroke)
		if not VIEW.encloses(box): problems.append("出界 "+value)
		for i in bounds.size():
			if bounds[i].intersects(box): problems.append(labels[i]+" / "+value)
		labels.append(value)
		bounds.append(box)
		super(value,center,size_px,color,face,stroke,outline)


var g := Probe.new()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		push_error(description)
		errors += 1


func _frame(shot := "") -> void:
	g.queue_redraw()
	await process_frame
	await process_frame
	_check(g.problems.is_empty() and not g.labels.is_empty(),"%s %d %s" % [g.unit.id,g.stage,g.problems])
	if shots and not shot.is_empty():
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		_check(image.get_size()==Vector2i(1280,720),shot+" 画幅")
		_check(image.save_png("user://guide-"+shot+".png")==OK,shot+" 导出")


func _key(key: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.echo = echo
	event.physical_keycode = key
	g.handle_input(event)


func _click(box: Rect2, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.pressed = true
	event.button_index = button
	event.position = box.get_center()
	g.handle_input(event)


func _milestones() -> bool:
	var j := Journey.new()
	j.seen = {"warden":true,"bud":true,"lamp":false}
	g.browse(j)
	_check(g.seen.size()==2 and g.seen.has_all(Journey.LOAN_IDS) and g.owned.is_empty(),"借用一律只记已见")
	g._select(0)
	_key(KEY_R)
	_key(KEY_I)
	await _frame("unseen")
	_check(not g.seen.has("reed") and g.skills.is_empty() and g.stage==0 and not g.notes,"未见保密")
	_click(Guide.INFO)
	_check(g.progress,"首次查进度")
	_click(g._stamp(20))
	_check(g.index==20 and g.skills.is_empty() and not g.progress,"未见图章进入线索")
	for i in Species.WILD.size()+1:
		if i:
			var wild := Species.make(Species.WILD[i-1])
			j.storage.append(wild)
			if i==1: j.party.append(wild.duplicate(true))
		if i==8:
			for id in ["ex18","ex25","ex42"]: j.discover(id)
		g.browse(j)
		_key(KEY_C)
		var shot := "partial" if i==8 else ("complete" if i==Species.WILD.size() else "")
		await _frame(shot)
		_check(g.owned.size()==i and g.progress and not g.chart,"队伍与仓库合并去重 "+str(i))
		var stamps := 0
		for n in [3,8,15,21,32,45,58,68,88,100,120]:
			if i>=n: stamps += 1
		_check(g.labels.count("已达成")==stamps,"里程碑 "+str(i))
		for reward in [60,100,160,240,320,450,580,680,880,1000,1200]: _check(g.labels.has("%d 金币" % reward),"金额 "+str(i))
		var start := g.cursor
		_key(KEY_N)
		_check(g.cursor==i%Species.WILD.size() if i else g.cursor==start+1,"下一未获 "+str(i))
		if i==8:
			_click(Guide.OPEN)
			_check(g.index==8 and not g.progress,"从收集册查阅")
	_check(j.coins==Journey.START_COINS and j.marks.is_empty(),"图鉴自身不发奖")
	Guide.Jobs.sync_rewards(j)
	_check(j.coins==Journey.START_COINS+5670,"发奖系统与展示金额一致")
	_check(Guide.Jobs.sync_rewards(j).is_empty() and j.coins==Journey.START_COINS+5670,"不重复发奖")
	_key(KEY_UP)
	_key(KEY_LEFT)
	_check(g.cursor==107,"收集册环绕移动")
	_key(KEY_ENTER)
	_check(not g.progress and g.index==107 and g.unit.id==Species.WILD[107],"键盘查阅选中条目")
	return true


func _forms() -> bool:
	var j := Journey.new()
	for id in Species.WILD: j.discover(id)
	var state: Array = j.party.duplicate(true)
	seed(24011)
	var first := randi()
	seed(24011)
	g.browse(j)
	_key(KEY_I)
	var count := 0
	var unique := {}
	for id: String in Species.WILD:
		_check(g.unit.id==id and g.notes and g.skills.size()==10,"切到 "+id)
		var records: Array = Ecology.RECORDS[id]
		_check(records.size()==Forms.count_for(id),"各阶段均有资料 "+id)
		for rank in records.size():
			var record: Array = records[rank]
			var label := id+" "+str(rank)
			_check(record[0]>0 and record[1]>0 and record[2].length()>8 and not unique.has(record[2]),"观察记录 "+label)
			unique[record[2]] = true
			if rank:
				_check(record[0]>records[rank-1][0] and record[1]>records[rank-1][1],"成长 "+label)
			var shot := "notes" if id=="ex18" and rank==2 else ("loan" if id=="tide" and rank==1 else "")
			await _frame(shot)
			_check(g.stage==rank and g.unit.name==Forms.title(id,rank) and g.labels.has(Growth.role_name(g.unit)),"形态与定位 "+label)
			_check(g.labels.has("身高  %.2f m" % record[0]) and g.labels.has("体重  %.1f kg" % record[1]),"身高体重 "+label)
			_check("".join(g.labels).contains(record[2]),"完整习性 "+label)
			for stat in Growth.STAT_NAMES: _check(g.labels.has(stat),"六维 "+label)
			var sample := Species.make(id)
			sample.iv = [0,0,0,0,0,0]
			sample.stage = rank
			sample["trait"] = {"name":"省力"}
			Growth.ensure(sample)
			_check(g._base_stats()==sample.stats and g.skills[3].cost==4,"无随机词条加成和减费 "+label)
			var level := Forms.threshold(id,rank)
			if level:
				_check(g.labels.has("Lv.%d  自动进化为%s" % [level,Forms.title(id,rank+1)]),"进化等级 "+label)
				_check(g.labels.has("Lv.%d 起可用 1 块潮晶提前进化" % (level-2)),"潮晶等级 "+label)
			elif id in ["sun16","sun18"]:
				_check(g.labels.has("单一形态") and g.labels.has("只在列传中结为伙伴，无需潮晶"),"单形态 "+label)
			elif id in ["sun15","sun19"] and rank==0:
				_check(g.labels.has("列传觉醒   ·   "+Forms.title(id,1)) and g.labels.has("完成《"+Guide.Habitats.TALE_TITLES[id]+"》即可觉醒"),"列传觉醒 "+label)
			else:
				_check(g.labels.has("已是本族最终形态"),"终形 "+label)
			_key(KEY_R)
			count += 1
		_check(g.stage==0,"形态回环 "+id)
		_key(KEY_DOWN)
	_check(count==344 and unique.size()==344,"120 族 344 形态")
	_check(j.party==state and j.storage.is_empty() and j.evolutions.is_empty() and first==randi(),"浏览只读且不消耗随机数")
	g._select(Species.WILD.find("ember"))
	_key(KEY_M)
	_check(located.is_empty() and g.destination=="meadow","借用可定位野外同族")
	_key(KEY_DOWN)
	_click(Guide.REGIONAL)
	_click(Guide.INFO)
	_click(g._chip(1))
	await _frame("skills")
	_check(g.unit.id=="tide" and g.labels.has(g.skills[1].description),"借用伙伴技能与战术")
	_click(g._form_box(2))
	_key(KEY_TAB)
	_key(KEY_ENTER)
	_check(g.regional and g.stage==2 and g.skill==1 and g.unit.id=="tide","从地区名录查表返回")
	_key(KEY_B,true)
	_check(g.regional,"忽略长按")
	_key(KEY_B)
	_check(not g.regional and g.unit.id=="tide" and g.stage==2 and g.skill==1,"按编号查阅仍保留形态和技能")
	_key(KEY_UP)
	_key(KEY_B)
	_check(g.regional and g.unit.id=="ember","按栖息地查阅同行伙伴")
	_key(KEY_C)
	_click(g._stamp(17))
	_check(g.regional and g.unit.id=="ex18","从收集册查阅时保留地区分组")
	_key(KEY_B)
	_check(not g.regional and g.unit.id=="ex18","切换分组时记住条目")
	return true


func _routes() -> bool:
	var j := Journey.new()
	for zone in Journey.ZONES:
		j.travel_to(zone)
		g.browse(j)
		for i in Species.WILD.size():
			g._select(i)
			var id: String = Species.WILD[i]
			var places := g._habitats(id)
			var expected:=[Guide.Habitats.route(id)]
			for area in Guide.NESTS:
				if area!=expected[0] and id in Guide.NESTS[area]: expected.append(area)
			_check(places==expected and places.size() in [1,2],"图鉴与地图实际栖息地一致 "+id)
			located.clear()
			_key(KEY_M)
			if id in Guide.Habitats.TALES:
				_check(located==[id] and g.destination.is_empty(),"M 键转列传 "+id)
				located.clear()
				_click(g._habitat_box(0))
				_check(located==[id] and g.destination.is_empty(),"点击列传 "+id)
				continue
			if zone in places:
				_check(located==[id] and g.destination.is_empty(),"当地一键定位 "+id)
			else:
				var target:=Guide.Habitats.route(id)
				_check(located.is_empty() and g.destination==target,"跨区默认查主栖息地 "+id)
				if places.size()==2:
					_key(KEY_X)
					_check(g.destination==places[1] and located.is_empty(),"跨区切换次栖息地 "+id)
				_click(Guide.MAP)
				_check(g.destination.is_empty(),"关闭路线 "+id)
			for p in places.size():
				located.clear()
				_click(g._habitat_box(p))
				if places[p]==zone:
					_check(located==[id],"当地点击 "+id)
				else:
					_check(g.destination==places[p] and g._region_map!=null and located.is_empty(),"地图数据 "+id)
					if i<3 or i in [7,13,20] or Guide.Habitats.zone(id) in Guide.Habitats.PARENT:
						await _frame("route" if zone=="town" and id=="lamp" and p==1 else "")
						_check(g.labels.has(g._directions()) and g.labels.has(Guide.REGIONS[places[p]]),"路线与区域 "+id)
	# 列传末项也不得穿透属性表和进度页。
	located.clear()
	_key(KEY_TAB)
	_key(KEY_M)
	_check(g.chart and located.is_empty(),"属性表不误触地图")
	_key(KEY_C)
	_key(KEY_M)
	_check(g.progress and located.is_empty(),"收集进度不误触地图")
	_click(Guide.BACK)
	_key(KEY_ESCAPE)
	_click(Rect2(),MOUSE_BUTTON_RIGHT)
	_check(closed==3,"关闭交给外层")
	return true


func _rare() -> bool:
	var j := Journey.new()
	for room in Guide.Jobs.RARE:
		var id: String = Guide.Jobs.RARE[room]
		j.discover(id)
		for step in 3:
			if step==1: j.marks["found_"+room]=true
			if step==2: j.marks[room+"_wild"]=true
			g.browse(j)
			g._select(Species.WILD.find(id))
			_key(KEY_I)
			await _frame()
			var text := "".join(g.labels)
			_check(text.contains(Guide.Jobs.ROOMS[room])==(step>0),"未探访不显示隐藏区")
			if step: _check(text.contains("已完成" if step==2 else "可探访"),"奇遇状态")
	return true


func _input_key(key: Key) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		root.push_input(event,true)


func _in_game() -> bool:
	# 走实际 F → M 输入分发、信号和地图定位。空路径禁用主场景存档。
	root.set_meta("journey_file","")
	root.set_meta("review_file","")
	if change_scene_to_file("res://main.tscn")!=OK: return false
	await scene_changed
	var ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_input_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	_input_key(KEY_F)
	_input_key(KEY_M)
	_check(ui.mode==ui.Mode.GUIDE and ui.guide.destination=="meadow","镇内打开路线")
	_input_key(KEY_ESCAPE)
	for zone in ["meadow","shore","forest","magnet","rail"]:
		if zone in ["magnet","rail"]:
			# 本段只测已到达当地的 F → M 分发。跨海线路和开通条件另有完整回归。
			ui.journey.vault.boss=true
			ui.journey.marks.visit_depot=true
			ui.journey.marks.isle_power=true
			ui._go(zone,Guide.Atlas.Railway.START)
		else: _input_key(KEY_G if zone=="meadow" else KEY_L)
		_check(ui.mode==ui.Mode.WALK and ui.journey.zone==zone,"到达 "+zone)
		for id in Guide.NESTS[zone]:
			_input_key(KEY_F)
			ui.guide._select(Species.WILD.find(id))
			_input_key(KEY_M)
			_check(ui.guide==null and ui.mode==ui.Mode.MAP,"定位打开地图 "+id)
			_check(ui.places[ui.chart_index].get("species","")==id,"地图准确选中 "+id)
			var message:String=ui.life.route_message
			_check(Guide.Habitats.spot_in(id,zone) in message and ("痕迹" in message)==Guide.Habitats.trace_in(id,zone),"本地地貌和接触方式 "+id)
			_input_key(KEY_ESCAPE)
		for room in Guide.Habitats.PARENT:
			if Guide.Habitats.PARENT[room]!=zone: continue
			for id in Guide.Habitats.members(room):
				_input_key(KEY_F)
				ui.guide._select(Species.WILD.find(id))
				_input_key(KEY_M)
				_check(ui.guide==null and ui.mode==ui.Mode.MAP,"隐藏区定位打开地图 "+id)
				_check(ui.places[ui.chart_index].get("site","")==room,"地图准确选中入口 "+id)
				_input_key(KEY_ESCAPE)
		await process_frame
	return true


func _run() -> void:
	if shots and DisplayServer.get_name()=="headless":
		push_error("截图需要图形渲染器")
		quit(1)
		return
	root.add_child(g)
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.closed.connect(func(): closed+=1)
	g.locate.connect(func(id: String): located.append(id))
	for task: Callable in [_milestones,_forms,_routes,_rare]:
		_check(await task.call()==true,"完整执行 "+task.get_method())
	g.free()
	_check(await _in_game()==true,"图鉴与冒险地图联接")
	print("P11_GUIDE checks=%d errors=%d" % [checks,errors])
	quit(1 if errors else 0)
