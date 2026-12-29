extends SceneTree
## 只写独立的 user://p12-guide 测试档。图形模式加 -- --shots 保存原尺寸画面。
const SkyMap = preload("res://world/sky/layout.gd")
const Guide = preload("res://ui/field_guide.gd")
const Journey = preload("res://core/journey.gd")
const Species = Guide.Species
const Growth = Guide.Growth
const Forms = Guide.Forms
const Ecology = Guide.Ecology
const Habitats = Guide.Habitats
const Jobs = Guide.Jobs
const FILE := "user://p12-guide.json"
var checks := 0
var errors := 0
var closed := 0
var located: Array[String] = []
var shots := "--shots" in OS.get_cmdline_user_args()


class Probe extends "res://ui/field_guide.gd":
	var labels: Array[String] = []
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
		if errors < 15: push_error(description)
		errors += 1


func _frame(shot := "") -> void:
	g.queue_redraw()
	await process_frame
	await process_frame
	_check(g.problems.is_empty() and not g.labels.is_empty(),"%s 形态%d %s" % [g.unit.id,g.stage,g.problems])
	if shots and not shot.is_empty():
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		_check(image.get_size()==Vector2i(1280,720),shot+" 画幅")
		_check(image.save_png("user://p12-guide-"+shot+".png")==OK,shot+" 导出")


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


func _wild(id: String) -> Dictionary:
	var member := Species.make(id)
	Growth.ensure(member)
	return member


func _adoption() -> bool:
	var j := Journey.new()
	j.file_path = FILE
	j.storage.append(j.party.pop_front())
	g.browse(j)
	await _frame("loan")
	_check(g.seen.size()==2 and g.owned.is_empty() and g.unit.id=="ember","借用开局、仓库合并")
	_check(g.labels.has("借用中") and "".join(g.labels).contains("研究所"),"借用与收养引导")
	_key(KEY_M)
	_check(g.destination=="meadow","借用期间可找野外同族")
	_key(KEY_DOWN)
	_check(g.unit.id=="tide","借用原编号")
	_click(Guide.MAP)
	_check(g.destination=="shore","浪花獭主栖息地")
	j.party.append(_wild("ember"))
	j.storage.append(_wild("ember"))
	j.discover("ex44")
	_check(j.save(),"借用同族写档")
	var before := Journey.new()
	before.restore(FILE)
	g.browse(before)
	await _frame("same-family")
	_check(before.loaded and g.labels.has("已获同族") and g.owned.size()==1 and g.seen.size()==3,"野外同族独立计入且只算一次")
	_check(g._status("tide")=="借用" and g._status("ember")=="已获","图鉴不混淆两位借用伙伴")
	for mark in ["adopt_start","adopt_ember","adopt_tide"]: before.marks[mark] = true
	_check(before.adopt_pair() and before.save(),"完成委托并保存")
	var after := Journey.new()
	after.restore(FILE)
	g.browse(after)
	_key(KEY_DOWN)
	await _frame("adopted")
	_check(after.loaded and g.labels.has("已收养") and g.owned.size()==2,"收养后同族去重、档案更新")
	_check(g._loans.is_empty() and g._status("ex44")=="已见","借用标记清除，保留已见")
	return true


func _progress() -> bool:
	var j := Journey.new()
	j.file_path = "user://p12-guide-complete.json"
	_check(Jobs.MILESTONES.keys()==[3,8,15,21,32,45,58,68,88,100,120],"十一档奖励")
	for total in range(121):
		if total:
			var member := _wild(Species.WILD[total-1])
			j.storage.append(member)
			if total==1: j.party.append(member.duplicate(true))
		if total==15:
			for id in ["ex18","ex27","ex41","ex42","ex44"]: j.discover(id)
		g.browse(j)
		_key(KEY_C)
		await _frame({0:"empty",15:"partial",88:"sky",100:"bloom",120:"complete"}.get(total,""))
		_check(g.owned.size()==total and g.progress and not g.chart,"进度 "+str(total))
		var done := 0
		for target in Jobs.MILESTONES:
			if target <= total: done += 1
			_check(g.labels.has("%d 族" % target) and g.labels.has("%d 金币" % Jobs.MILESTONES[target]),"里程碑金额 "+str(target))
		_check(g.labels.count("已达成")==done,"里程碑点亮 "+str(total))
		_check(g.labels.has("已集齐 120 族")==(total==120),"集齐标志")
		var initial := g.cursor
		_key(KEY_N)
		var expected := initial if total==120 else (initial+1 if total==0 else total)
		_check(g.cursor==expected,"下一个未收集 "+str(total))
		if total==15:
			_click(Guide.OPEN)
			_check(not g.progress and g.index==15,"查阅未收集")
	_check(j.coins==Journey.START_COINS and j.marks.is_empty(),"浏览进度不发奖")
	var reward := 0
	for amount in Jobs.MILESTONES.values(): reward += amount
	Jobs.sync_rewards(j)
	_check(j.coins==Journey.START_COINS+reward and Jobs.sync_rewards(j).is_empty(),"实发与图鉴一致，无重复奖励")
	_key(KEY_UP)
	_check(g.cursor==108,"首列向上回绕")
	_key(KEY_LEFT)
	_key(KEY_DOWN)
	_check(g.cursor==119,"末列落在整行末格")
	_key(KEY_ENTER)
	_check(not g.progress and g.index==119 and g.unit.id==Species.WILD[119],"键盘查阅")
	for i in Species.WILD.size():
		_click(Guide.PROGRESS)
		_check(g.progress and g.cursor==g.index,"鼠标进度保留当前条目")
		_click(g._stamp(i))
		_check(not g.progress and g.index==i,"图章跳转 "+str(i))
	_check(j.save(),"全图鉴写档")
	var restored := Journey.new()
	restored.restore(j.file_path)
	g.browse(restored)
	_check(restored.loaded and g.owned.size()==120 and g.seen.size()==120,"全图鉴读档")
	return true


func _catalog() -> bool:
	var j := Journey.new()
	j.party = []
	j.seen = {"warden":true,"bud":true,"lamp":false}
	g.browse(j)
	_check(g.seen.is_empty(),"未见时排除首领与练习物种")
	var traces := 0
	for id: String in Species.WILD:
		_key(KEY_R)
		_key(KEY_I)
		await _frame()
		_check(g.stage==0 and not g.notes and g.skills.is_empty(),"未见不可看形态与技能 "+id)
		_check(g.unit.id==id and g.labels.has(Ecology.HINTS[id]),"逐族线索与编号 "+id)
		_check(not g.labels.has(Forms.title(id,0)) and g.labels.has("未知精灵"),"未见隐藏名字 "+id)
		var trace := Habitats.trace(id)
		_check("".join(g.labels).contains("走近痕迹，停下脚步约 1 秒")==trace,"静观条件 "+id)
		if trace: traces += 1
		_key(KEY_DOWN)
	_check(g.index==0 and traces==21,"全名录回环及 21 种静观")
	_key(KEY_B,true)
	_check(not g.regional,"忽略长按")
	_key(KEY_B)
	var spots:=[]
	for id in Habitats.DATA:
		if Habitats.spot(id) not in spots: spots.append(Habitats.spot(id))
	_check(g.regional and g._pages.size()==spots.size() and spots.size()==80,"含沙海和列传八十个分组")
	_key(KEY_Q)
	_check(g.unit.id=="sun20" and Habitats.spot(g.unit.id)=="列传·没有国王的王冠","末页回绕到列传·没有国王的王冠")
	_click(Guide.NEXT)
	var visited := []
	for p in spots.size():
		var spot := Habitats.spot(g.unit.id)
		_check(g.page==p and spot==spots[p],"地区页顺序")
		if p==47: _check(g.unit.id=="sky20" and spot=="回音廊","原浮空末页回音廊")
		if p==59: _check(g.unit.id=="bud12" and spot=="望风崖","原腹地末页望风崖")
		for i in g._page_size():
			_key(KEY_1+i)
			var id: String = g.unit.id
			_check(Habitats.spot(id)==spot and id not in visited,"地区数字选择 "+id)
			visited.append(id)
			_click(g._card(i))
			_check(g.unit.id==id,"鼠标点选地貌条目 "+id)
		await _frame()
		_key(KEY_E)
	_check(visited==Habitats.DATA.keys() and visited.size()==120,"地区名录覆盖且不重复")
	_click(Rect2(),MOUSE_BUTTON_WHEEL_UP)
	_check(g.unit.id==visited.back(),"滚轮向前回环")
	_click(Rect2(),MOUSE_BUTTON_WHEEL_DOWN)
	_check(g.unit.id==visited.front(),"滚轮向后回环")
	_click(Guide.INFO)
	_click(g._stamp(67))
	_check(g.regional and g.unit.id==Species.WILD[67],"地区名录经进度跳转")
	_click(Guide.BOOK)
	_check(not g.regional and g.index==67,"编号与地区模式共享当前条目")
	_key(KEY_PAGEDOWN)
	_check(g.index==68 and g.unit.id=="sky01","遗湾下一页进入浮空群岛")
	_click(Guide.PROGRESS)
	_click(g._stamp(87))
	_check(g.index==87 and g.unit.id=="sky20","原浮空末族图章跳转")
	_key(KEY_PAGEDOWN)
	_check(g.index==88 and g.unit.id=="bud01","群岛下一页进入腹地新族")
	_click(Guide.PROGRESS)
	_click(g._stamp(99))
	_check(g.index==99 and g.unit.id=="bud12","第一百族图章跳转")
	_key(KEY_PAGEDOWN)
	_check(g.index==100 and g.unit.id=="sun01","腹地下一页进入沙海")
	_click(Guide.PROGRESS)
	_click(g._stamp(119))
	_check(g.index==119 and g.unit.id=="sun20","列传末族图章跳转")
	_key(KEY_PAGEDOWN)
	_check(g.index==0,"编号名录末页环绕")
	_click(Guide.PREV)
	_check(g.index==Guide.STARTS.back(),"鼠标翻至末页")
	return true


func _routes() -> bool:
	var j := Journey.new()
	j.storage.append(_wild("reed"))
	j.storage.append(_wild("ex29"))
	j.discover("ex16")
	g.browse(j)
	g._select(Species.WILD.find("ex37"))
	await _frame("clue")
	_key(KEY_B)
	await _frame("regional")
	for zone in Journey.ZONES:
		j.travel_to(zone)
		g.browse(j)
		for i in Species.WILD.size():
			g._select(i)
			var id: String = Species.WILD[i]
			var places := g._habitats(id)
			var areas := Habitats.zones(id)
			var expected := [Habitats.route(id)]
			if id in Habitats.SECONDARY: expected.append(Habitats.SECONDARY[id][0])
			_check(places==expected and areas.size()==places.size() and places.size() in [1,2],"主栖息地在前，次栖息地完整 "+id)
			if id in Habitats.SECONDARY: _check(places[0]!=places[1],"两处栖息地不重复 "+id)
			located.clear()
			_key(KEY_M)
			if id in Guide.Habitats.TALES:
				_check(located==[id] and g.destination.is_empty(),"M 键转列传 "+id)
				located.clear()
				_click(g._habitat_box(0))
				_check(located==[id] and g.destination.is_empty(),"点击列传 "+id)
				continue
			if zone in places:
				_check(located==[id] and g.destination.is_empty(),"本地原 ID 定位 "+id)
			else:
				_check(located.is_empty() and g.destination in places,"跨区路线 "+id)
				_click(Guide.MAP)
				_check(g.destination.is_empty(),"关闭路线 "+id)
			for p in places.size():
				located.clear()
				_click(g._habitat_box(p))
				if places[p]==zone: _check(located==[id],"当地点击 "+id)
				else:
					_check(g.destination==places[p] and g._region_map!=null and located.is_empty(),"跨区点击 "+id)
					_check(g._route_point().is_finite(),"目标位置有效 "+id)
					if zone=="town":
						var shot: String = {"ex44":"grotto","ex23":"grove","ex47":"trace"}.get(id,"")
						if id=="crag" and places[p]=="meadow": shot = "secondary"
						await _frame(shot)
						_check(g.labels.has(g._directions()) and g.labels.has(Guide.REGIONS[places[p]]),"路线与区域 "+id)
						var words:="".join(g.labels)
						_check(Habitats.spot_in(id,areas[p]) in words,"定位后保留实际地貌 "+id+" "+areas[p])
						_check(("走近痕迹" in words)==Habitats.trace_in(id,areas[p]),"当地静观条件 "+id+" "+areas[p])
						var area := Habitats.zone(id)
						if area in Habitats.PARENT:
							var gate := Guide.Residents.sites(places[p]).filter(func(s): return s.id==area)
							_check(gate.size()==1 and gate[0].pos==g._route_point() and "".join(g.labels).contains("入口"),"路线指向父图入口 "+id)
						else:
							var nests: Dictionary = SkyMap.NESTS if places[p] in SkyMap.NESTS else preload("res://world/amber/layout.gd").NESTS if places[p] in Journey.AMBER_ZONES else Guide.NESTS
							_check(g._route_point()==nests[places[p]][id],"路线指向活动点 "+id)
							_check(g.labels.has(Guide.REGIONS[places[p]]+"也有同族")==(area!=places[p]),"主次地区清晰 "+id)
	located.clear()
	_key(KEY_TAB)
	_key(KEY_M)
	_key(KEY_C)
	_key(KEY_M)
	_check(located.is_empty(),"属性表和收集册不可误触地图")
	_click(Guide.BACK)
	_key(KEY_ESCAPE)
	_click(Rect2(),MOUSE_BUTTON_RIGHT)
	_check(closed==3,"图鉴可由外层关闭")
	return true


func _forms() -> bool:
	var j := Journey.new()
	for id in Species.WILD: j.discover(id)
	var party: Array = j.party.duplicate(true)
	seed(2512)
	var expected := randi()
	seed(2512)
	g.browse(j)
	_key(KEY_I)
	var count := 0
	for id: String in Species.WILD:
		_check(g.unit.id==id and g.notes and g.skills.size()==10,"形态与技能 "+id)
		for rank in Forms.count_for(id):
			var record: Array = Ecology.RECORDS[id][rank]
			var label := id+" "+str(rank)
			await _frame("notes" if id=="ex43" and rank==2 else "")
			_check(g.stage==rank and g.unit.name==Forms.title(id,rank) and g.labels.has(Growth.role_name(g.unit)),"形态与定位 "+label)
			_check(g.labels.has("身高  %.2f m" % record[0]) and g.labels.has("体重  %.1f kg" % record[1]),"身高体重 "+label)
			_check("".join(g.labels).contains(record[2]),"完整习性 "+label)
			for stat in Growth.STAT_NAMES: _check(g.labels.has(stat),"六维 "+label)
			var sample := Species.make(id)
			sample.iv = [0,0,0,0,0,0]
			sample.stage = rank
			sample["trait"] = {"name":"省力"}
			Growth.ensure(sample)
			_check(g._base_stats()==sample.stats and g.skills[3].cost==4,"基础值不含随机加成 "+label)
			var level := Forms.threshold(id,rank)
			if level:
				_check(g.labels.has("Lv.%d  自动进化为%s" % [level,Forms.title(id,rank+1)]),"进化等级 "+label)
				_check(g.labels.has("Lv.%d 起可用 1 块潮晶提前进化" % (level-2)),"潮晶等级 "+label)
			elif id in ["sun16","sun18"]:
				_check(g.labels.has("单一形态") and g.labels.has("只在列传中结为伙伴，无需潮晶"),"单形态 "+label)
			elif id in ["sun15","sun19"] and rank==0:
				_check(g.labels.has("列传觉醒   ·   "+Forms.title(id,1)) and g.labels.has("完成《"+Guide.Habitats.TALE_TITLES[id]+"》即可觉醒"),"列传觉醒 "+label)
			else: _check(g.labels.has("已是本族最终形态"),"终形 "+label)
			_key(KEY_R)
			count += 1
		_check(g.stage==0,"形态回环 "+id)
		_click(Guide.INFO)
		for i in g.skills.size():
			_click(g._chip(i))
			await _frame("skills" if id=="ex49" and i==8 else "")
			_check(g.skill==i and g.labels.has(g.skills[i].name),"技能点选 "+id+" "+str(i))
			if i==Growth.SIGNATURE_INDEX: _check(g.labels.has(g.skills[i].info),"专属说明 "+id)
			if i==Growth.ADVANCED_INDEX: _check(g.skills[i].level==25 and g.labels.has("Lv.25") and g.skills[i].advanced,"高阶技能 "+id)
		_key(KEY_I)
		_key(KEY_DOWN)
	_check(count==344 and g.index==0,"120 族 344 形态")
	_check(j.party==party and j.storage.is_empty() and j.evolutions.is_empty() and expected==randi(),"浏览只读且不消耗随机数")
	_click(g._form_box(2))
	_key(KEY_RIGHT)
	_check(not g.notes and g.skill==Growth.ADVANCED_INDEX and g.stage==2,"专属向右切到高阶招式")
	_key(KEY_RIGHT)
	_check(not g.notes and g.skill==0 and g.stage==2,"右键切到首个招式")
	_key(KEY_LEFT)
	_click(Guide.REGIONAL)
	_key(KEY_TAB)
	_click(g._cell(0,2))
	_key(KEY_UP)
	_key(KEY_RIGHT)
	await _frame("chart")
	_check(g.chart and g.attack==9 and g.defense==3 and g.labels.count("×1.5")==14 and g.labels.count("×0.75")==12,"十属性表点选与方向键")
	_key(KEY_ENTER)
	_check(g.regional and g.stage==2 and g.skill==Growth.ADVANCED_INDEX,"查表返回后保留目录、形态和技能")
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
	_check(Species.WILD==Habitats.IDS and Species.WILD.size()==120,"全名录")
	for task: Callable in [_adoption,_progress,_catalog,_routes,_forms]:
		_check(await task.call()==true,"完整执行 "+task.get_method())
	g.free()
	print("P12_GUIDE checks=%d errors=%d" % [checks,errors])
	quit(1 if errors else 0)
