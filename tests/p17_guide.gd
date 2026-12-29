extends SceneTree
## 仅内存旅程，按最新战斗、能力表和分镜实际绘制。-- --shots 供隔离图形副本检查画面。
const Journey := preload("res://core/journey.gd")
const Gear := preload("res://core/gear.gd")
const Forms := preload("res://core/forms.gd")
const Habitats := preload("res://core/habitats.gd")
const Growth := preload("res://battle/growth.gd")
const Species := preload("res://battle/species.gd")
const Ultimate := preload("res://battle/ultimate.gd")
const Party := preload("res://ui/party_view.gd")
const Guide := preload("res://ui/field_guide.gd")
const Powers := preload("res://ui/guide_powers.gd")
const Advice := preload("res://ui/training_advice.gd")
const Preview := preload("res://ui/guide_preview.gd")
const Filters := preload("res://ui/guide_filters.gd")
const FieldPower := preload("res://core/field_power.gd")
var checks:=0
var errors:=0
var films:=0
var moved:=[]
var writes:=0


class Labels:
	var words:=PackedStringArray()
	var boxes:Array[Rect2]=[]
	var issue:=""
	func record(value:String,at:Vector2,px:int,font:Font,stroke:int) -> void:
		var size:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var box:=Rect2((at-size/2).round(),size).grow(stroke)
		if not Rect2(0,0,1280,720).encloses(box): issue="出界 "+value
		for i in boxes.size():
			if boxes[i].intersects(box): issue=words[i]+" 与 "+value+" 重叠"
		words.append(value)
		boxes.append(box)


class Card extends "res://ui/training_card.gd":
	var labels:=Labels.new()
	func _draw() -> void:
		labels=Labels.new()
		super()
	func caption(value:String,at:Vector2,px:int,color:Color,font:Font=null,stroke:=0,outline:=INK) -> void:
		labels.record(value,at,px,font if font else heavy,stroke)
		super(value,at,px,color,font,stroke,outline)


class Lab extends "res://ui/team_lab.gd":
	var labels:=Labels.new()
	func _draw() -> void:
		labels=Labels.new()
		super()
	func caption(value:String,at:Vector2,px:int,color:Color,font:Font=null,stroke:=0,outline:=INK) -> void:
		labels.record(value,at,px,font if font else heavy,stroke)
		super(value,at,px,color,font,stroke,outline)


class Filter extends "res://ui/guide_filters.gd":
	var labels:=Labels.new()
	func _draw() -> void:
		labels=Labels.new()
		super()
	func caption(value:String,at:Vector2,px:int,color:Color,font:Font=null,stroke:=0,outline:=INK) -> void:
		labels.record(value,at,px,font if font else heavy,stroke)
		super(value,at,px,color,font,stroke,outline)


class Book extends "res://ui/field_guide.gd":
	var labels:=Labels.new()
	func _draw() -> void:
		labels=Labels.new()
		super()
	func caption(value:String,at:Vector2,px:int,color:Color,font:Font=null,stroke:=0,outline:=INK) -> void:
		labels.record(value,at,px,font if font else heavy,stroke)
		super(value,at,px,color,font,stroke,outline)


class Film extends "res://ui/guide_preview.gd":
	var labels:=Labels.new()
	func _draw() -> void:
		labels=Labels.new()
		super()
	func caption(value:String,at:Vector2,px:int,color:Color,font:Font=null,stroke:=0,outline:=INK) -> void:
		labels.record(value,at,px,font if font else heavy,stroke)
		super(value,at,px,color,font,stroke,outline)


func _initialize() -> void:
	_run.call_deferred()


func _check(ok:bool,where:String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=24: push_error("P17_GUIDE "+where)


func _key(code:Key) -> InputEventKey:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=true
	return e


func _click(rect:Rect2) -> InputEventMouseButton:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=rect.get_center()
	e.pressed=true
	return e


func _read(panel,where:String) -> String:
	panel.queue_redraw()
	await process_frame
	await process_frame
	_check(not panel.labels.words.is_empty() and panel.labels.issue.is_empty(),where+" "+panel.labels.issue)
	return "".join(panel.labels.words)


func _unit(id:String,level:int) -> Dictionary:
	var u:=Species.make(id)
	u.level=level
	u.iv=[2,1,1,3,2,0]
	u["trait"]={"name":"省力"}
	Growth.ensure(u)
	u.hp=u.max_hp
	return u


func _trip() -> Journey:
	var t:=Journey.new()
	t.party=[_unit("ex12",14),_unit("ex26",15),_unit("ex19",20),_unit("ex26",8),_unit("ex38",15),_unit("tide",15)]
	t.party[4].hp=0
	t.party[0].nickname="潮水捎来的小星星"
	t.storage=[_unit("ex12",15),_unit("ex31",13),_unit("ex49",15)]
	t.marks={"rt_loft_skill":true,"rt_shore_skill":true}
	return t


func _mode(id:String) -> String:
	var move:=Ultimate.info(id)
	if move.kind=="support": return "支援"
	if id in ["ex04","ex19","ex28","ex35","ex39"]: return "双攻"
	return "物攻" if move.physical else "特攻"


func _catalog() -> bool:
	var panel:=Card.new()
	root.add_child(panel)
	var names:={}
	var tips:={}
	var counts:={}
	_check(Growth.MAX_LEVEL==40 and Species.WILD.size()==120,"全 120 族至 40 级")
	for id in Species.WILD:
		var move:=Ultimate.info(id)
		_check(not move.is_empty() and not names.has(move.name),id+" 独立终极技")
		names[move.name]=true
		var kind:String=Species.DATA[id][1]
		_check(Powers.mode(id,move)==_mode(id) and Powers.element(id)==kind,id+" 物种与终极分类")
		counts[_mode(id)]=counts.get(_mode(id),0)+1
		var u:=_unit(id,1)
		for level in range(1,41):
			u.level=level
			Growth.ensure(u)
			var before:=u.duplicate(true)
			var plan:=Advice.plan(u)
			var label:="%s Lv.%d "%[id,level]
			_check(u==before and Growth.valid_moves(u,plan.moves) and Growth.skills(u)[plan.moves[0]].cost==0,label+" 保留合法四招和 0 EP")
			_check((8 in plan.moves)==(level>=5) and (not plan.timing.is_empty())==(level>=15),label+" 等级限制")
			_check(plan.gear.size()==2 and plan.gear[0].id!=plan.gear[1].id,label+" 两件备选")
			for item in plan.gear:
				var actual:Dictionary=Gear.DATA[item.id]
				_check(actual.price==item.price and item.price>0 and item.desc==actual.desc and actual.source=="装备工坊",label+" 实际装备")
			if level in [14,15]:
				panel.open(u,false)
				var shown:=await _read(panel,label)
				_check(shown.contains("已解锁" if level==15 else "Lv.15 解锁") and shown.contains(plan.focus),label+" 当前伙伴培养")
				_check(u==before and panel.unit.level==level,label+" 不改当前个体")
		var old:=u.duplicate(true)
		panel.open(u,true)
		var text:=await _read(panel,id+" 终形资料")
		_check(panel.unit.stage==Forms.count_for(id)-1 and panel.unit.level==15 and old==u,id+" 终形副本")
		_check(text.contains(move.name) and text.contains(move.desc) and text.contains(move.role) and text.contains(_mode(id)),id+" 完整说明")
		_check(text.contains(FieldPower.ACTIONS[kind]) and text.contains(Powers.places(kind)) and text.contains("免费"),id+" 野外能力与地点")
		_check(text.contains(panel.plan.timing) and not tips.has(panel.plan.timing),id+" 对应出手时机")
		tips[panel.plan.timing]=true
		_check(text.contains("100 点") and text.contains("免 EP") and text.contains("Lv.15 自动解锁"),id+" 共用能量与解锁")
		for n in panel.plan.moves: _check(text.contains(panel.skills[n].name),id+" 推荐四招")
		for item in panel.plan.gear: _check(text.contains(item.name) and text.contains(item.desc),id+" 两件装备")
	_check(names.size()==120 and tips.size()==120,"120 族招式及提示")
	print("P17_GUIDE modes=",counts)
	panel.free()
	return true


func _shelves() -> bool:
	var t:=Journey.new()
	t.party.clear()
	t.seen.clear()
	var guide:=Book.new()
	root.add_child(guide)
	guide.browse(t)
	guide.locate.connect(func(id): moved.append(id))
	guide.handle_input(_key(KEY_G))
	guide.handle_input(_key(KEY_U))
	guide.handle_input(_key(KEY_ENTER))
	_check(guide.filter_panel.count==0 and guide.filter_panel.choices[2]==[""],"无已见时终极技筛选不会暴露未知家族")
	guide.handle_input(_key(KEY_ESCAPE))
	guide.handle_input(_key(KEY_U))
	_check(not guide.training_card and not (await _read(guide,"未见")).contains("野外·"),"未知条目隐藏技能和野外能力")
	t=_trip()
	for id in Species.WILD: t.discover(id)
	guide.browse(t)
	var levels:=Powers.levels([t.party,t.storage])
	var f:=Filter.new()
	root.add_child(f)
	f.setup(guide.seen,Filters.ALL,Guide.TYPES,Guide.COLORS,"","",levels)
	for i in Powers.FILTERS.size():
		var choice:String=Powers.FILTERS[i]
		f.handle_input(_click(f._box(4,i)))
		var labels:=await _read(f,"筛选 "+choice)
		_check(f.ultimate==choice and labels.contains("终极技") and labels.contains("野外能力"),"鼠标选终极技 "+choice)
		for type in Guide.TYPES: _check(labels.contains(FieldPower.ACTIONS[type]),"筛选动作 "+type)
		var expected:=[]
		for id in Species.WILD:
			var ok:bool=choice.is_empty() or _mode(id)==choice
			if choice=="连击": ok=Ultimate.info(id).get("hits",1)>1
			if choice=="已解锁": ok=id in ["ex12","ex26","ex19","ex38","tide","ex49"]
			if choice=="待培养": ok=id=="ex31"
			if ok: expected.append(id)
		_check(f.count==expected.size() and f.count>0,"筛选人数 "+choice)
		guide.handle_input(_key(KEY_G))
		guide.handle_input(_click(guide.filter_panel._box(4,i)))
		guide.handle_input(_click(Filters.APPLY))
		var ids:=[]
		for page in guide._pages:
			for n in page: ids.append(Species.WILD[n])
		_check(ids==expected and guide.ultimate_filter==choice,"筛选结果 "+choice)
		var text:=await _read(guide,"图鉴 "+choice)
		if choice: _check(text.contains(Ultimate.info(guide.unit.id).name),"列出招式名 "+choice)
		if choice in ["已解锁","待培养"]: _check(text.contains("Lv.%d"%levels[guide.unit.id]),choice+" 显示同族最高等级")
	f.free()
	guide.handle_input(_key(KEY_G))
	guide.handle_input(_key(KEY_R))
	guide.handle_input(_key(KEY_ESCAPE))
	_check(guide.ultimate_filter=="待培养","取消保留已应用条件")
	guide.handle_input(_key(KEY_C))
	guide.handle_input(_click(guide._stamp(0)))
	_check(not guide._filtered() and guide.index==0,"里程碑跨筛选清除条件")
	guide.handle_input(_key(KEY_G))
	var p:=guide.filter_panel
	for i in 4: guide.handle_input(_key(KEY_DOWN))
	guide.handle_input(_key(KEY_LEFT))
	_check(p.ultimate=="待培养","方向键选择终极技")
	guide.handle_input(_click(p._box(4,Powers.FILTERS.find("支援"))))
	guide.handle_input(_click(p._box(0,Guide.TYPES.find("水")+1)))
	guide.handle_input(_click(p._box(3,p.choices[3].find("shore"))))
	guide.handle_input(_click(p._box(2,p.choices[2].find(Growth.role_name({"id":"tide"})))))
	guide.handle_input(_key(KEY_ENTER))
	_check(guide._pages==[[Species.WILD.find("tide")]] and guide.region_filter=="shore","地区、属性、定位、终极联合筛选")
	guide.handle_input(_key(KEY_B))
	guide.handle_input(_key(KEY_M))
	await _read(guide,"联合筛选和跨区路线")
	_check(guide.destination=="shore" and guide.regional,"筛选后仍可查跨区栖息地")
	guide.handle_input(_click(Guide.TRAINING))
	guide.handle_input(_key(KEY_ESCAPE))
	_check(guide.destination=="shore" and guide.ultimate_filter=="支援","培训详情返回原地貌和路线")
	guide.handle_input(_key(KEY_M))
	guide.zone="shore"
	guide.handle_input(_key(KEY_M))
	_check(moved==["tide"],"本地跟踪仍传原家族")
	guide.free()
	return true


func _teams() -> bool:
	var t:=_trip()
	var old:=[t.party,t.storage,t.marks].duplicate(true)
	var lab:=Lab.new()
	root.add_child(lab)
	lab.open(t)
	lab.handle_input(_key(KEY_U))
	_check(lab.coverage and lab.field_count==5 and lab.field_crew["风"]==[1,3],"同行按属性去重")
	_check(lab.field_crew["光"]==[4] and lab.field_crew["土"].is_empty(),"倒下的同行成员可协助，仓库不计入")
	_check(lab.unlocked==4 and lab.standing==3 and lab.modes=={"物攻":1,"特攻":0,"双攻":1,"支援":1},"解锁与可上场分开计算")
	var selected:=await _read(lab,"队伍初始")
	_check(selected.contains("万物复苏") and selected.contains("再升 1 级") and selected.contains("已探索"),"未解锁状态与地点进度")
	lab.handle_input(_key(KEY_5))
	_check((await _read(lab,"倒下")).contains("恢复生命后"),"倒下后提示")
	var points:=0
	for i in Powers.TYPES.size():
		var kind:String=Powers.TYPES[i]
		lab.handle_input(_click(lab._ability_box(i)))
		var text:=await _read(lab,"能力 "+kind)
		_check(lab.field_column==i and text.contains(Powers.places(kind,t.marks)) and text.contains(FieldPower.ACTIONS[kind]),"实际行动地点 "+kind)
		if kind=="土": _check(text.contains("仓库") and text.contains(t.storage[1].name),"仓库补位建议")
		var local:=0
		for zone in FieldPower.POINTS:
			for site in FieldPower.POINTS[zone]:
				if FieldPower.element(zone,site)!=kind: continue
				t.zone=zone
				var finished:=t.marks.has("rt_%s_%s"%[zone,site])
				_check(FieldPower.can_use(t,site)==(not finished and not lab.field_crew[kind].is_empty()),"能力与现场一致 "+zone+site)
				points+=1
				local+=1
		_check(local==2,"新旧地点各一处 "+kind)
	_check(points==20,"十系二十个真实能力点")
	lab.handle_input(_key(KEY_RIGHT))
	_check(lab.field_column==0,"键盘循环查能力")
	for i in t.party.size():
		lab.handle_input(_click(lab._row(i)))
		var text:=await _read(lab,"成员 %d"%i)
		_check(lab.field_column==Powers.TYPES.find(t.party[i].element) and text.contains(Ultimate.info(t.party[i].id).desc),"点击队员查看效果")
		lab.handle_input(_click(lab.INSPECT))
		_check(lab.training_card.unit.id==t.party[i].id and lab.training_card.unit.level==t.party[i].level,"成员当前个体")
		lab.handle_input(_key(KEY_ESCAPE))
	lab.handle_input(_key(KEY_TAB))
	_check(not lab.coverage and lab.comparing,"同族对比保留")
	lab.handle_input(_click(lab.OVERVIEW))
	_check(not lab.coverage and not lab.comparing,"原属性分析")
	var same:=Journey.new()
	same.party=[_unit("ex26",15),_unit("ex26",16),_unit("reed",15)]
	lab.open(same)
	lab.handle_input(_key(KEY_U))
	var summary:=await _read(lab,"同族与同属性")
	_check(lab.standing==3 and lab.field_count==1 and lab.active_types.size()==1 and lab.active_families.size()==2,"同族去重、各槽单独计数")
	_check(summary.contains("共 2 种招式") and summary.contains("覆盖 1 系"),"种数与属性覆盖")
	lab.free()
	t.zone="town"
	var panel:=Party.new()
	root.add_child(panel)
	panel.browse(t)
	panel.changed.connect(func(): writes+=1)
	panel.handle_input(_key(KEY_2))
	panel.handle_input(_key(KEY_H))
	panel.handle_input(_click(panel.lab.ABILITIES))
	_check(panel.lab.slot==1 and panel.lab.coverage,"队伍分析跟随所选伙伴")
	panel.handle_input(_key(KEY_ENTER))
	panel.handle_input(_key(KEY_ENTER))
	_check(panel.lab.training_card.preview.family=="ex26","P → H → U → Enter → Enter")
	for i in 3: panel.handle_input(_key(KEY_ESCAPE))
	_check(not panel.lab and writes==0 and old==[t.party,t.storage,t.marks],"逐层返回不写档")
	panel.handle_input(_key(KEY_B))
	panel.handle_input(_key(KEY_ENTER))
	_check(t.party[1].moves==Advice.plan(t.party[1]).moves and writes==1,"仍可采用当前四招")
	panel.free()
	return true


func _films() -> bool:
	var t:=_trip()
	for id in Species.WILD: t.discover(id)
	var originals:=[t.party,t.storage,t.seen,t.marks].duplicate(true)
	var guide:=Guide.new()
	root.add_child(guide)
	guide.browse(t)
	var film:=Film.new()
	root.add_child(film)
	seed(1710)
	var expected:=randi()
	seed(1710)
	for id in Species.WILD:
		guide._select(Species.WILD.find(id))
		guide.handle_input(_key(KEY_U))
		_check(guide.training_card.move==Ultimate.info(id),id+" 终形详情")
		_check(Preview.FX.available(id),id+" 已接入分镜")
		guide.handle_input(_click(guide.training_card.PLAY))
		var view:=guide.training_card.preview
		if not view:
			_check(false,id+" 图鉴无预览")
			guide.handle_input(_key(KEY_ESCAPE))
			continue
		view.set_process(false)
		_check(view.art==Forms.art(id,Forms.count_for(id)-1) and view.move==Ultimate.info(id),id+" 终形与技能同步")
		for p in [.19,.55,.64,.86]:
			view._process(Ultimate.DURATION*p-view.elapsed)
			await process_frame
			await process_frame
			_check(is_equal_approx(view.elapsed,Ultimate.DURATION*p),id+" 真实分镜推进")
		guide.handle_input(_key(KEY_SPACE))
		view._process(1.0)
		_check(view.paused and view.elapsed<Ultimate.DURATION,id+" 空格暂停")
		guide.handle_input(_key(KEY_R))
		_check(not view.paused and view.elapsed==0,id+" 重播")
		guide.handle_input(_click(view.BACK))
		guide.handle_input(_key(KEY_ESCAPE))
		_check(not guide.training_card and guide.unit.id==id,id+" 返回图鉴")
		_check(film.open(id),id+" 播放条")
		film.set_process(false)
		film._process(Ultimate.DURATION)
		var text:=await _read(film,id+" 演出结束")
		_check(text.contains(Ultimate.info(id).name) and text.contains(Forms.title(id,Forms.count_for(id)-1)),id+" 招式名和终形名")
		films+=1
	_check(films==120,"全量演出")
	_check(expected==randi() and [t.party,t.storage,t.seen,t.marks]==originals,"演出无写入、不消耗旅程随机序列")
	film.free()
	guide.free()
	return true


func _shot(label:String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var file:="user://guide-"+label+".png"
	_check(root.get_texture().get_image().save_png(file)==OK,"导出测试画面 "+label)
	print("P17_GUIDE frame=",ProjectSettings.globalize_path(file))


func _screens() -> void:
	var t:=_trip()
	for id in Species.WILD: t.discover(id)
	var guide:=Guide.new()
	root.add_child(guide)
	guide.browse(t)
	guide._select(Species.WILD.find("ex38"))
	await _shot("book")
	guide.handle_input(_key(KEY_G))
	guide.handle_input(_key(KEY_U))
	await _shot("filters")
	guide.handle_input(_key(KEY_ESCAPE))
	guide.handle_input(_key(KEY_U))
	await _shot("training")
	guide.handle_input(_key(KEY_ENTER))
	var view:=guide.training_card.preview
	view.set_process(false)
	view._process(.32*Ultimate.DURATION)
	await _shot("film")
	view._process(.32*Ultimate.DURATION)
	await _shot("impact")
	guide.free()
	var lab:=Lab.new()
	root.add_child(lab)
	lab.open(t)
	lab.handle_input(_key(KEY_U))
	await _shot("coverage")
	lab.free()


func _run() -> void:
	if OS.get_cmdline_user_args().has("--shots"):
		await _screens()
	else:
		for task:Callable in [_catalog,_shelves,_teams,_films]:
			_check(await task.call()==true,"完成 "+task.get_method())
	print("P17_GUIDE checks=%d errors=%d films=%d"%[checks,errors,films])
	quit(int(errors>0))
