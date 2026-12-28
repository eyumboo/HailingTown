extends SceneTree
## 独立账号目录运行。加 -- --hud-capture 时把实机画面存到 user://，不会碰旅行档。
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Gear = preload("res://core/gear.gd")
const Hud = preload("res://ui/deep_sea.gd")

class Probe:
	extends "res://ui/duel_view.gd"
	var words := PackedStringArray()
	var issues := PackedStringArray()
	var boxes: Array[Rect2] = []
	var positions := {}
	var panel_active := false
	var frames := 0

	func _draw() -> void:
		words.clear()
		boxes.clear()
		positions.clear()
		issues.clear()
		panel_active=false
		super()
		frames+=1

	func panel(box: Rect2, fill := BLUE, edge := GOLD, shadow := true) -> void:
		if ((box.size.x==1196 or box.size.x==954) and tools.page!="") or (
				runner.phase=="result" and tools.page.is_empty() and not panel_active and box.size.x in [530,564,606,688,726]):
			words.clear()
			panel_active=true
		super(box,fill,edge,shadow)

	func caption(text: String, center: Vector2, px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		if panel_active:
			var f := face if face else heavy
			var dim := Vector2(f.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x,px)
			var box := Rect2((center-dim*.5).round(),dim)
			if not VIEW.encloses(box) or px<12: issues.append(text+" 越界或字号太小")
			for i in boxes.size():
				if boxes[i].intersects(box): issues.append(words[i]+" / "+text)
			boxes.append(box)
			positions[center]=text
		words.append(text)
		super(text,center,px,color,face,stroke,outline)

var c: Probe
var checks := 0
var errors := 0
var shots := false
var returns := 0
var inspections := 0
var retries := 0


func _initialize() -> void:
	seed(24011)
	root.set_meta("journey_file","")
	shots="--hud-capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=20: push_error("P11_HUD "+label)


func _key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode=k
	e.pressed=true
	c.handle_input(e)


func _point(box: Rect2, click := false) -> void:
	if click:
		var e := InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=true
		e.position=box.get_center()
		c.handle_input(e)
	else:
		var e := InputEventMouseMotion.new()
		e.position=box.get_center()
		c.handle_input(e)


func _read(label: String, required: Array = [], shot := "") -> String:
	var before := c.runner.snapshot()
	var frame := c.frames
	c.queue_redraw()
	await process_frame
	await process_frame
	var text := " ".join(c.words)
	_check(c.frames>frame and c.words.size()>4,label+" 绘制")
	_check(c.issues.is_empty(),label+" "+", ".join(c.issues))
	_check(c.runner.snapshot()==before,label+" 只读")
	for word in required: _check(text.contains(word),label+" 缺 "+word)
	if shots and not shot.is_empty():
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png("user://hud-"+shot+".png")==OK,"截图")
	return text


func _team(ids: Array, gear: Array, level: int) -> Array:
	var team := []
	for i in ids.size():
		var unit := Species.make(ids[i])
		unit.level=level
		unit.stage=2 if level>=10 else 0
		unit.trait={"name":"坚韧"}
		unit.iv=[1,1,1,1,1,1]
		unit.moves=[0,1,2,8]
		if i<gear.size(): unit.gear=gear[i]
		Growth.ensure(unit)
		unit.hp=unit.max_hp
		team.append(unit)
	return team


func _fight() -> void:
	for i in 750:
		if c.runner.phase=="result": break
		if c.switch_panel: _key(KEY_ENTER)
		elif c.runner.phase=="choice":
			var best := 0
			for move in 4:
				if c.moves[move].enabled and c.moves[move].get("damage",0)>c.moves[best].get("damage",0): best=move
			_key(c.NUMBERS[best])
		else: c._process(3.0)
	_check(c.runner.phase=="result","战斗结算")


func _status() -> void:
	var before := c.runner.snapshot()
	var own: Dictionary = c.state.teams[0][0]
	var foe: Dictionary = c.state.teams[1][0]
	# 压测以快照副本模拟同一行的多种状态，不动 Runner。
	own.status_labels=["灼伤2","护盾10","夜幕1","坚甲2","蓄势1","反击1","根笼1","护层16"]
	own.layers=2
	foe.status_labels=["岩甲3","破绽1","钟链1","防御1"]
	await _read("装备栏",["晨曦指环","岩礁甲片","灼伤 2 次","+4"])
	_point(c.ocean.status_boxes[1])
	await _read("悬停",["攻击造成的伤害降低 15%","剩 2 次"],"hover")
	_point(c.ocean.status_boxes[0])
	await _read("装备悬停",["携带装备","攻击伤害提高 6%"])
	_point(c.ocean.status_boxes[0],true)
	_check(c.tools.page=="status","点击装备")
	await _read("双方状态",["出战状态","剩 10 点","每次受击抵消 16 点伤害","3 / 3 层","岩礁甲片"],"status")
	_key(KEY_1)
	c._process(4)
	_check(c.runner.snapshot()==before and c.tools.page=="status","状态页阻断行动")
	_point(c.ocean.back_box(c,"status"),true)
	_check(c.tools.page.is_empty(),"点击返回")
	_point(Hud.STATUS,true)
	_key(KEY_H)
	_check(c.tools.page.is_empty(),"H 收起")
	for id in Gear.IDS:
		own.gear=id
		await _read(id,[Gear.name_of(id)])
		_check(c.ocean._gear_for_line(Gear.name_of(id)+" · 效果")==id,id+" 触发文字识别")
		if c.ocean._items: _check(c.ocean._icons.get(id)!=null,id+" 装备图标")
	c._sync()
	_key(KEY_B)
	_check(c.tools.page.is_empty(),"结算前不显示统计")


func _trigger() -> void:
	_key(KEY_1)
	_check(c.runner.phase=="action" and c.runner.event.get("gear_lines",[]).size()==2,"双方真实装备同时触发")
	var text := await _read("命中前")
	_check(not text.contains("减伤35%") and c.tools.flash.is_empty() and c.tools.entries.is_empty(),"不提前显示")
	_key(KEY_H)
	var progress := c.runner.progress
	c._process(1)
	_check(c.runner.progress==progress and c.tools.page=="status","演出暂停")
	_key(KEY_ESCAPE)
	c._process(.42)
	await _read("命中反馈",["伤害+6%","减伤35%"],"gear")
	_check(c.tools.entries.is_empty(),"动画结束才写入战报")
	c._process(1.1)
	_check(c.tools.entries.size()==1 and c.tools.entries[0].count("岩礁甲片")==1,"同行反馈不重复")
	_key(KEY_L)
	await _read("战报",["晨曦指环","岩礁甲片","最近行动"])
	_point(c.tools.DETAILS_TAB,true)
	_check(c.tools.page=="status","战报转详情")
	_key(KEY_ENTER)
	_check(c.tools.page.is_empty() and returns==0,"详情返回")
	# 保留八条完整行动，包含双方装备和旧首领文案。
	for i in 9:
		c.tools.append_event({"kind":"attack","side":i%2,"name":"示例","damage":24,
			"text":"蓄势后发动攻击，造成 24 点伤害，护盾吸收 10 点。  下击沉钟地裂！",
			"gear_lines":["回响铃铛 · 回复1 EP","深海锚 · 免疫震退"]})
	_check(c.tools.entries.size()==8,"八次行动")
	_key(KEY_L)
	text=await _read("完整战报",["深海锚","回响铃铛"],"log")
	_check(not text.contains("沉钟地裂"),"隐藏首领下招")
	_key(KEY_TAB)
	_check(c.tools.page=="prefs","旧设置入口")
	_key(KEY_ESCAPE)


func _results() -> void:
	_fight()
	_check(c.state.outcome=="won","训练师获胜场景")
	c.prize_report="+45 金币 · 获得深海锚"
	c.xp_report="参战者获得 32 经验，后备获得 16 经验"
	c.summary="海岸森林的训练结束了。"
	c.unlock_report="解锁专属技能 · 浪花獭、灯囊螺、磁砂蚤、苇笛鹭"
	var lineup: Array = c.state.teams[0].duplicate(true)
	for unit in lineup:
		unit.level+=1
		unit.points[1]+=3
	c.show_training(lineup)
	await _read("结算并存",["战斗统计","深海锚","专属技能已解锁","自动加点","最近行动"],"result")
	var before := c.state.duplicate(true)
	_key(KEY_B)
	_check(c.tools.page=="stats","B 统计")
	await _read("六对六",["伤害","承伤","治疗","击倒","合计",c.state.teams[1][5].name],"stats")
	for side in 2:
		var sums := [0,0,0,0]
		for i in 6:
			var entry: Dictionary = c.state.stats[side][i]
			var center := Vector2(72+590*side,210+i*63)
			_check(c.positions.get(center+Vector2(142,0))==c.state.teams[side][i].name,"统计队列顺序")
			for j in 4:
				var field: String=["damage","taken","healing","kos"][j]
				sums[j]+=entry[field]
				_check(c.positions.get(center+Vector2(c.ocean.POSITIONS[j],0))==str(entry[field]),field+" 数值")
		for j in 4:
			_check(c.positions.get(Vector2(72+590*side+c.ocean.POSITIONS[j],588))==str(sums[j]),"双方各列求和")
	_key(KEY_RIGHT)
	_key(KEY_R)
	_key(KEY_ENTER)
	_check(c.state==before and c.gain_index==0 and retries==0 and returns==0 and c.tools.page=="","关闭统计不误触结算")
	_point(c.tools.STATS,true)
	_check(c.tools.page=="stats","点击统计")
	_key(KEY_L)
	_check(c.tools.page=="log","统计转战报")
	_point(c.tools.DETAILS_TAB,true)
	_point(c.ocean.back_box(c,"stats"),true)
	_check(c.tools.page=="","点击返回结算")
	_key(KEY_RIGHT)
	_check(c.gain_index==1,"旧结算加点切换")
	c.state.erase("stats")
	_key(KEY_B)
	_check(c.tools.page=="","旧结算缺统计")
	_key(KEY_ENTER)
	_check(returns==1,"旧结算退出")


func _other_results(team: Array) -> void:
	c.start_boss(team,true)
	_check(c.tools.entries.is_empty() and c.tools.flash.is_empty(),"新战斗清除上场记录")
	_check(c.prize_report.is_empty() and c.level_gains.is_empty() and c.xp_report.is_empty(),"再战清除上场奖励")
	_fight()
	await _read("首领结算",["战斗统计"])
	_key(KEY_B)
	await _read("首领统计",["灯塔寄居蟹","治疗","承伤"],"boss")
	_key(KEY_ESCAPE)
	if c.state.outcome=="lost":
		_key(KEY_R)
		_check(retries==1,"保留重试")
	c.start_wild([team[0]],"oat")
	c._process(3)
	c.runner._duel.rng.seed=0
	for i in 100:
		c.runner._duel.rng.seed=i
		if c.runner._duel.rng.randi_range(1,100)<=c.state.chance:
			c.runner._duel.rng.seed=i
			break
	_key(KEY_C)
	c._process(3)
	c.summary="已加入队伍。"
	c.xp_report="参战者获得 24 经验，后备获得 12 经验"
	c.prize_report="图鉴里程碑 +100 金币"
	await _read("捕获",["图鉴里程碑","查看新伙伴","捕获成功"],"caught")
	_key(KEY_B)
	await _read("捕获统计",["战斗统计","合计"],"small")
	_key(KEY_ESCAPE)
	_key(KEY_I)
	_check(inspections==1,"保留查看新伙伴")


func _run() -> void:
	c=Probe.new()
	root.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.set_process(false)
	c.return_requested.connect(func(): returns+=1)
	c.inspect_requested.connect(func(): inspections+=1)
	c.retry_requested.connect(func(): retries+=1)
	var team := _team(["tide","ember","crag","reed","lamp","spark"],["ring","bell","bud","feather","pin","lens"],10)
	var rivals := _team(["oat","ray","ex01","ex14","ex29","ex31"],["plate","anchor","thorn","pearl","conch","scale"],8)
	c.start_trainer(team,rivals)
	c._process(3)
	_check(c.runner.phase=="choice","我方先手")
	await _status()
	await _trigger()
	await _results()
	await _other_results(team)
	print("P11_HUD checks=%d errors=%d frames=%d"%[checks,errors,c.frames])
	c.queue_free()
	await process_frame
	quit(1 if errors else 0)
