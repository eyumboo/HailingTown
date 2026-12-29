extends SceneTree
## --headless --path game --quit-after 2400 --script ../tests/p13_lab.gd
## 仅使用本进程独立创建的档案。用实际字体边界检查面板文字。
const Journey := preload("res://core/journey.gd")
const Gear := preload("res://core/gear.gd")
const Growth := preload("res://battle/growth.gd")
const Species := preload("res://battle/species.gd")
const Relay := preload("res://battle/relay.gd")
const Party := preload("res://ui/party_view.gd")
const Advice := preload("res://ui/training_advice.gd")
var path := "user://p13-lab-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var checks := 0
var errors := 0
var writes := 0


class Labels:
	var words := PackedStringArray()
	var boxes: Array[Rect2] = []
	var issue := ""

	func check(value: String, pos: Vector2, px: int, face: Font) -> void:
		var size := face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var bounds := Rect2((pos-size/2).round(),size)
		if not Rect2(0,0,1280,720).encloses(bounds): issue = value+" 超出窗口"
		for i in boxes.size():
			if bounds.intersects(boxes[i]): issue = value+" 与 "+words[i]+" 重叠"
		words.append(value)
		boxes.append(bounds)


class Analysis:
	extends "res://ui/team_lab.gd"
	var labels := Labels.new()

	func _draw() -> void:
		labels = Labels.new()
		super()

	func caption(value: String, center: Vector2, px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.check(value,center,px,face if face else heavy)
		super(value,center,px,color,face,stroke,outline)


class Detail:
	extends "res://ui/growth_view.gd"
	var labels := Labels.new()

	func _draw() -> void:
		labels = Labels.new()
		super()

	func caption(value: String, center: Vector2, px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		labels.check(value,center,px,face if face else heavy)
		super(value,center,px,color,face,stroke,outline)


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	push_error("P13_LAB " + reason)


func _read(panel, where: String) -> String:
	panel.queue_redraw()
	await process_frame
	await process_frame
	_check(not panel.labels.words.is_empty() and panel.labels.issue.is_empty(),where+" "+panel.labels.issue)
	return " ".join(panel.labels.words)


func _key(code: Key) -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = code
	k.pressed = true
	return k


func _click(box: Rect2, double := false) -> InputEventMouseButton:
	var mouse := InputEventMouseButton.new()
	mouse.position = box.get_center()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.double_click = double
	return mouse


func _unit(id: String, level := 5) -> Dictionary:
	var u := Species.make(id)
	u.level = level
	u.iv = [1,1,1,1,1,1]
	u["trait"] = {"name":"省力"}
	Growth.ensure(u)
	return u


func _save(j: Journey) -> void:
	writes += 1
	_check(j.save(),"写入独立存档")


func _integration() -> bool:
	var j := Journey.new()
	j.file_path = path
	j.party[0].level = 5
	j.party[0].hp = 12
	Growth.ensure(j.party[0])
	j.storage.append(_unit("ember"))
	var panel := Party.new()
	root.add_child(panel)
	panel.browse(j)
	panel.changed.connect(_save.bind(j))
	panel.handle_input(_key(KEY_H))
	_check(panel.lab!=null and panel.lab.members.size()==2,"P → H 使用当前队伍")
	panel.handle_input(_key(KEY_TAB))
	panel.handle_input(_key(KEY_ESCAPE))
	_check(panel.lab==null and not panel.box_mode and writes==0,"返回队伍，不写存档")
	panel.handle_input(_click(panel.LAB))
	panel.handle_input(_click(panel.lab.BACK))
	_check(panel.lab==null,"鼠标进入与返回")
	panel.handle_input(_key(KEY_I))
	var active: Dictionary = j.party[0]
	var old := active.duplicate(true)
	panel.handle_input(_key(KEY_J))
	panel.handle_input(_key(KEY_DOWN))
	_check(panel.detail.relay_pick==1 and active==old and writes==0,"选择中不改个体")
	panel.handle_input(_key(KEY_ENTER))
	var chosen: String = Relay.pool(active.id)[1]
	old.relay = chosen
	_check(active==old and writes==1 and not j.storage[0].has("relay"),"接力不占主动槽，不改变同族")
	panel.handle_input(_key(KEY_ENTER))
	_check(writes==1,"重复装备不存盘")
	panel.handle_input(_key(KEY_B))
	_check(writes==1 and active==old,"只看建议不修改")
	panel.handle_input(_click(panel.detail.EQUIP))
	old.moves = Advice.plan(active).moves
	_check(active==old and writes==2,"一次确认只修改四招")
	panel.handle_input(_key(KEY_ENTER))
	_check(writes==2,"重复采用不存盘")
	panel.handle_input(_key(KEY_TAB))
	_check(panel.detail.pick==active.moves[0],"主动招式页选中当前招式")
	panel.handle_input(_key(KEY_ESCAPE))
	panel.handle_input(_key(KEY_TAB))
	panel.handle_input(_key(KEY_I))
	panel.handle_input(_click(panel.detail.RELAY))
	panel.handle_input(_click(panel.detail._relay_box(2),true))
	_check(writes==3 and j.storage[0].relay==Relay.pool("ember")[2],"仓库双击装备独立接力")
	panel.handle_input(_click(panel.detail.SUGGEST))
	panel.handle_input(_key(KEY_ENTER))
	_check(writes==4 and Growth.SIGNATURE_INDEX in j.storage[0].moves,"仓库采用推荐")
	var loaded := Journey.new()
	loaded.restore(path)
	_check(loaded.loaded and loaded.error=="" and loaded.party[0].relay==chosen
			and loaded.storage[0].relay==Relay.pool("ember")[2] and not loaded.party[1].has("relay")
			and loaded.party[0].moves==active.moves and loaded.party[0].hp==12,"读档还原接力、四招、体力和默认槽")
	panel.free()
	return true


func _analysis() -> bool:
	var panel := Analysis.new()
	root.add_child(panel)
	var j := Journey.new()
	j.party = [_unit("ember")]
	j.party[0].gear = "feather"
	j.party[0].nickname = "潮水捎来的小星星"
	j.storage = [_unit("ex01"),_unit("oat"),_unit("ember",20)]
	j.storage[2].stage = 2
	j.storage[2].gear = "lens"
	j.storage[2].nickname = j.party[0].nickname
	Growth.auto_spend(j.storage[2])
	var single := j.party.duplicate(true)
	panel.open(j)
	_check(panel.fastest==14 and panel.slowest==14 and panel.physical==2 and panel.special==1,"单只 · 羽毛加速且防御排除")
	_check(panel.matchup["水"].weak==[0] and panel.matchup["土"].weak==[0] and panel.matchup["木"].resist==[0],"攻守方向")
	_check(panel.covered==2 and panel.matchup["木"].counters.size()==1,"重复属性按人去重")
	panel.handle_input(_click(panel._column(panel.TYPES.find("雷"))))
	var text := await _read(panel,"单人覆盖建议")
	_check(text.contains("碎岩爪") and text.contains("雷系"),"仅建议可解锁的克制技")
	panel.handle_input(_click(panel._column(panel.TYPES.find("水"))))
	text = await _read(panel,"仓库抵抗建议")
	_check(text.contains("盐穗牛") and j.party==single,"可从仓库换入，不改现有个体")
	j.party[0].moves.assign([0,1,2,5])
	panel.open(j)
	_check(panel.covered==4 and panel.matchup["雷"].counters[0].name=="碎岩爪","换招后重算打击覆盖")
	for id in ["tide","ex42","ex38","ember","oat"]:
		j.party.append(_unit(id))
		panel.open(j)
		await _read(panel,"%d 人队伍" % j.party.size())
	j.party[5].hp = 0
	panel.open(j)
	_check(panel.matchup["光"].weak==[2] and panel.matchup["光"].counters.has(2)
			and panel.matchup["光"].resist.is_empty() and panel.matchup["暗"].weak==[3],"光暗双向克制")
	_check(panel.relatives.size()==2 and is_same(panel.relatives[0].unit,j.party[4])
			and is_same(panel.relatives[1].unit,j.storage[2]),"同族按原位区分队伍和仓库")
	var before := j.party.duplicate(true)
	var stored := j.storage.duplicate(true)
	for i in panel.TYPES.size():
		panel.handle_input(_click(panel._column(i)))
		_check(panel.column==i,"鼠标切换第 %d 列" % (i+1))
		text = await _read(panel,panel.TYPES[i]+" 属性")
		if panel.TYPES[i]=="无": _check(text.contains("没有弱点"),"中立说明")
	panel.handle_input(_key(KEY_RIGHT))
	_check(panel.column==0,"键盘切换属性")
	panel.handle_input(_click(panel.FAMILY))
	panel.handle_input(_click(panel.NEXT))
	text = await _read(panel,"同族跨队伍与仓库")
	_check(text.contains("仓库3") and text.contains("个体值差") and text.contains("加点差"),"实际差值与个体差值")
	panel.handle_input(_key(KEY_LEFT))
	_check(panel.other==0,"上一个同族")
	panel.handle_input(_key(KEY_3))
	text = await _read(panel,"缺少同族")
	_check(text.contains("暂时没有"),"无同族提示")
	panel.handle_input(_key(KEY_6))
	panel.handle_input(_key(KEY_DOWN))
	_check(panel.slot==0,"循环选择队员")
	panel.handle_input(_click(panel._row(2)))
	_check(panel.slot==2 and j.party==before and j.storage==stored,"鼠标选队员不写原队伍")
	panel.free()
	return true


func _families() -> bool:
	var detail := Detail.new()
	root.add_child(detail)
	var keys := {}
	for id in Species.WILD:
		var u := _unit(id)
		for level in range(1,Growth.MAX_LEVEL+1):
			u.level = level
			var plan := Advice.plan(u)
			_check(Growth.valid_moves(u,plan.moves) and (Growth.SIGNATURE_INDEX in plan.moves)==(level>=5),
					"%s 等级 %d 只用已解锁的四个合法招式" % [id,level])
			_check(plan.gear.size()==2 and plan.gear[0].id!=plan.gear[1].id
					and plan.gear[0].id in Gear.IDS and plan.gear[1].id in Gear.IDS,id+" 装备建议")
		var pool := Relay.pool(id)
		_check(pool.size()>=2 and pool.size()<=4 and Relay.selected(u)==pool[0],id+" 默认接力")
		u.gear = "lens"
		u.nickname = "潮水捎来的小星星"
		detail.show_unit(u)
		detail.handle(_key(KEY_J))
		var text := await _read(detail,id+" 接力")
		_check(text.contains("2 EP") and text.contains("1 次行动") and text.contains("每只每战 1 次"),id+" 接力代价")
		for i in pool.size():
			var info := Relay.info(pool[i])
			_check(info.name!="" and text.contains(info.name) and text.contains(info.desc),id+" 接力说明")
			detail.handle(_click(detail._relay_box(i)))
			detail.handle(_click(detail.EQUIP))
			_check(Relay.selected(u)==pool[i] and u.moves==Growth.DEFAULT_MOVES,id+" 改接力不动四招")
			keys[pool[i]] = true
		detail.handle(_key(KEY_B))
		text = await _read(detail,id+" 推荐")
		_check(text.contains(Growth.role_name(u)) and text.contains(detail.advice.gear[0].name),id+" 推荐显示定位与装备")
		detail.handle(_key(KEY_ENTER))
		_check(u.moves==detail.advice.moves and u.gear=="lens" and Relay.selected(u)==pool.back(),id+" 推荐不改装备接力")
	_check(keys.size()==15 and Species.WILD.size()==120,"120 族覆盖 15 种接力")
	detail.free()
	return true


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(13026)
	for test: Callable in [_integration,_analysis,_families]:
		_check(await test.call()==true,"完成 "+test.get_method())
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):
			_check(DirAccess.remove_absolute(path+suffix)==OK,"清理独立档案")
	print("P13_LAB checks=%d errors=%d" % [checks,errors])
	quit(int(errors>0))
