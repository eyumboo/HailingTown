extends SceneTree
## 海玻璃战斗 HUD。只观察临时战斗，既可单跑也可在输入层接入后回归。
const HUD = preload("res://ui/deep_sea.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Showcase = preload("res://battle/showcase.gd")
const Trainer = preload("res://battle/trainer.gd")

class Probe:
	extends "res://ui/duel_view.gd"
	var hud_01 = HUD.new()
	var words := PackedStringArray()
	var boxes: Array[Rect2] = []
	var active := false
	var issues := PackedStringArray()
	var frame := 0
	var size_min := 99

	func _draw() -> void:
		_draw_field()
		words.clear()
		boxes.clear()
		issues.clear()
		active=true
		hud_01.draw(self)
		active=false
		frame+=1

	func caption(value: String, center: Vector2, px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		if active:
			var f: Font = face if face else heavy
			var width := f.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
			var dim := Vector2(width,px)
			var box := Rect2((center-dim/2).round(),dim)
			size_min=mini(size_min,px)
			if px<12: issues.append("字号 %d %s"%[px,value])
			if not VIEW.encloses(box): issues.append("越界 "+value)
			for i in boxes.size():
				if boxes[i].intersects(box): issues.append(words[i]+" / "+value)
			words.append(value)
			boxes.append(box)
		super(value,center,px,color,face,stroke,outline)

var c: Probe
var checks := 0
var errors := 0
var shots := false


func _initialize() -> void:
	seed(1001)
	root.set_meta("journey_file","user://p10_01-isolated.json")
	shots="--hud-capture" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	_run.call_deferred()


func _check(ok: bool, msg: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=16: push_error("P10_01 "+msg)


func _read(label: String, required: Array = [], capture := "") -> String:
	var old := c.frame
	var before := c.runner.snapshot()
	c.queue_redraw()
	await process_frame
	await process_frame
	var line := " ".join(c.words)
	_check(c.frame>old and c.words.size()>26,label+" 未绘制")
	_check(c.issues.is_empty(),label+" "+", ".join(c.issues))
	_check(before==c.runner.snapshot(),label+" 修改战斗快照")
	for value in required: _check(line.contains(value),label+" 缺 "+value)
	if not capture.is_empty() and shots:
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png("user://"+capture+".png")==OK,"截图")
	return line


func _choice(index: int) -> void:
	for i in 40:
		if c.runner.phase in ["choice","replace","result"]: break
		c.runner.advance(1)
	c._sync()
	c.selected = index
	_check(c.runner.phase=="choice","玩家行动")


func _team() -> Array:
	var p := Species.make("tide")
	p.level=10
	p.stage=2
	p.points=[5,0,4,12,4,2]
	p.iv=[2,1,1,2,0,2]
	p.trait={"name":"省力"}
	p.hp=116
	p.moves=[0,1,2,8]
	Growth.ensure(p)
	return [p,Species.make("ember")]


func _boxes() -> void:
	var boxes := [HUD.PAUSE_BOX,HUD.SPEED_BOX,HUD.LOG,HUD.OPTIONS,HUD.CAPTURE,HUD.ESCAPE]
	for i in 5: boxes.append(HUD.move_box(i))
	for i in 3: boxes.append(c._target_box(i))
	for i in boxes.size():
		_check(c.VIEW.encloses(boxes[i]) and boxes[i].has_area(),"热区 %d"%i)
		for j in i: _check(not boxes[i].intersects(boxes[j]),"热区 %d 与 %d"%[i,j])
	_check(HUD.PLATES.get_size()==Vector2(2048,1760),"纹理")
	_check(HUD.move_box(-1)==Rect2() and HUD.move_box(5)==Rect2(),"边界")


func _portraits() -> void:
	var ids := {}
	var forms = preload("res://core/forms.gd")
	for id in Growth.PROFILES:
		for stage in forms.count_for(id):
			ids[forms.art(id,stage)] = true
	for i in 50: ids[Showcase.id_for(i)] = true
	ids.beacon=true
	ids.warden=true
	for id in ids:
		_check(id in HUD.Portraits.PIXELS or id in HUD.Portraits.PORTRAITS or ((id.begins_with("bay") or id.begins_with("sky") or id.begins_with("bud") or id.begins_with("sun")) and not preload("res://art/tidal/atlas.gd")._cuts(id.left(5)).is_empty()),id+" 头像位置")
		var tex: Texture2D = c.BEACON if id=="beacon" else HUD.Roster.texture(id)
		var dim := tex.get_size()
		var r := HUD.Portraits.region(id,dim)
		_check(r.has_area() and is_equal_approx(r.size.x,r.size.y) and Rect2(Vector2.ZERO,dim).grow(.01).encloses(r),id+" 头像范围")
	_check(ids.size()==348,"当前形态总数 %d"%ids.size())


func _basic() -> void:
	await _read("开场",["行动蓄力","战报","设置","暂停","倍速","EP","HP"])
	_choice(1)
	for i in 5:
		c.selected=i
		var text := await _read("练习 %d"%i,["海滨练习赛","我方行动","换人后" if i==4 else "后续","换人","50%"],"practice" if i==1 else "")
		_check(not text.contains("预计伤害"),"练习不显示伤害预测")
	_check(c.runner.submit(4),"练习换人")
	c._sync()
	await _read("换人前",["炭团獾"])
	c.runner.advance(.53)
	c._sync()
	await _read("换人后",["浪花獭","50%"])
	var novice := _team()[0] as Dictionary
	novice.trait={"name":"坚韧"}
	novice.moves[3]=3
	c.start_wild([novice],"spark",4,"shore")
	_choice(3)
	await _read("技能不可用",["还差 1 EP","EP 不足","没有替补"])
	c.start_wild(_team(),"spark",4,"shore")
	_choice(1)
	await _read("野外",["退潮石滩","潮铃捕获","逃跑","净潮","灼伤与破绽","预计伤害"],"wild")
	c.selected=2
	await _read("防御",["减伤 50%","换人解除防御"])
	c.selected=4
	await _read("主动换人",["各自保留 EP","50%"])
	c.contest_id="forest"
	c.contest_title="青岚 · 进阶练习"
	c.start_trainer(_team(),Trainer.team())
	_choice(1)
	await _read("训练师",["青岚 · 进阶练习","对手 3/3"],"trainer")
	c.contest_id=""
	c.contest_title=""


func _bosses() -> void:
	for hard in [false,true]:
		c.start_boss(_team(),hard)
		_choice(1)
		for part in 3:
			c._choose_target(part)
			var text := await _read("灯塔 %d"%part,["本体","巨钳","灯塔","Q","W","E","预计伤害"],"beacon" if hard and part==2 else "")
			_check(text.contains("困难")==hard,"难度")
		c.state.charging=true
		await _read("灯塔蓄力",["破塔或防御"])
		c.start_vault(_team(),"boss",hard)
		_choice(3)
		var text := await _read("巨龟",["回澜巨獭","潮钟巨龟","贝心回潮","水克土 ×1.5","回复"])
		_check(not text.contains("岩甲踏"),"隐藏敌方招式")
		c.state.charging=true
		c.state.vault_hint="已蓄力 · 沉钟地裂（土），建议防御"
		c.state.teams[0][0].status_labels=["护盾6"]
		c.state.teams[1][0].status_labels=["灼伤2"]
		text=await _read("巨龟蓄力",["灼伤 2 次","护盾 6","首领蓄力","当心重击"],"warden" if not hard else "")
		_check(not text.contains("沉钟地裂"),"提示泄漏")
		c.state.stage=3 if hard else 2
		c.state.teams[0][0].status_labels=["坚甲2","夜幕1","灼伤2","破绽2","反击1","蓄势1"]
		await _read("多状态",["夜幕 1","灼伤 2 次","破绽 2 次","三阶段" if hard else "二阶段"])
	c.start_vault(_team(),"elite")
	_choice(1)
	await _read("守桥",["守桥精英","岩甲"])


func _trial() -> void:
	for i in 50:
		var sample: Dictionary = Showcase.sample(i)
		c.start_trial(sample)
		_choice(3)
		var damage_label := "合计伤害" if c.moves[3].bonus.get("hits",1)>1 else "预计伤害"
		var text := await _read("试战 %d"%i,[sample.name,sample.motif,"示例按键","返回展厅",damage_label],"trial" if i==17 else "")
		_check(text.replace(" ","").contains(Showcase.EFFECTS[sample.motif].replace(" ","")),sample.motif+" 专属说明")
		if i==17:
			c.selected=4
			await _read("返回原格",["回到原来的展厅格子","5  /  T"])
	c.trial_unit={}
	c._restart()


func _species() -> void:
	for id in preload("res://battle/tactics.gd").FAMILY:
		var p := Species.make(id)
		p.level=10
		p.stage=2
		p.moves=[0,1,2,8]
		Growth.ensure(p)
		p.hp=p.max_hp
		c.start_trainer([p],Trainer.team())
		_choice(3)
		for i in [1,3]:
			c.selected=i
			var m: Dictionary = c.moves[i]
			var text := await _read(p.name+" "+m.name,[p.name,m.name,str(m.damage),"预计伤害" if m.get("hits",1)==1 else "合计伤害"])
			if i==1: _check(text.contains(m.tactic),p.name+" 战术")
			if i==3: _check(text.replace(" ","").contains(m.info.replace(" ","")),p.name+" 说明")
			_check(HUD.skill_icon(m) in range(23),p.name+" 招式图标")


func _action() -> void:
	c.start_vault(_team(),"boss")
	_choice(3)
	var skills := await _read("选中预估",["68","回复 34 HP","116 / 187","520 / 520"])
	_check(skills.contains("水克土 ×1.5"),"属性克制")
	_check(c.runner.submit(3),"专属行动")
	c._sync()
	await _read("命中前",["116 / 187","520 / 520","本次行动","贝心回潮"])
	c.runner.advance(.41)
	c._sync()
	await _read("命中",["HP","本次行动"],"impact")
	c.runner.advance(.2)
	c._sync()
	await _read("命中后",["150 / 187","452 / 520"])
	c.runner.advance(1)
	c._sync()
	await _read("结算",["上次行动"])
	c.start_wild(_team(),"oat",1,"meadow")
	_choice(3)
	_check(c.runner.submit(6),"撤离")
	c._sync()
	await _read("撤离中",["准备撤离"])
	c.runner.advance(2)
	c._sync()
	await _read("结束",["战斗结束"])


func _click(box: Rect2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=box.get_center()
	c.handle_input(e)


func _input_check() -> void:
	c.start_wild(_team(),"spark",5,"forest")
	_choice(1)
	_click(HUD.LOG)
	_check(c.tools.page=="log","L 热区")
	c.tools.page=""
	_click(HUD.OPTIONS)
	_check(c.tools.page=="prefs","O 热区")
	c.tools.page=""
	_click(HUD.PAUSE_BOX)
	_check(c.runner.paused,"暂停热区")
	c._toggle_pause()
	var old_speed: int = c.battle_speed
	c.tools.path=""
	_click(HUD.SPEED_BOX)
	_check(c.battle_speed==old_speed%4+1,"倍速热区")
	c.battle_speed=old_speed
	_click(HUD.move_box(4))
	_check(c.switch_panel!=null,"换人热区")
	if c.switch_panel: c._close_party()
	for i in 4:
		var e := InputEventMouseMotion.new()
		e.position=HUD.move_box(i).get_center()
		c.handle_input(e)
		_check(c.selected==i,"悬停 %d"%i)
	_click(HUD.CAPTURE)
	_check(c.runner.event.get("kind")=="capture","捕获热区")
	c.start_wild(_team(),"spark",5,"forest")
	_choice(1)
	_click(HUD.ESCAPE)
	_check(c.runner.event.get("kind")=="escape","撤离热区")
	c.start_boss(_team(),true)
	_choice(1)
	_click(c._target_box(2))
	_check(c.state.part==2,"灯塔目标")
	_click(HUD.move_box(3))
	_check(c.runner.event.get("name")=="贝心回潮","第四招热区")


func _simulate() -> void:
	for kind in ["boss","beacon","trainer"]:
		if kind=="beacon": c.start_boss(_team(),true)
		if kind=="boss": c.start_vault(_team(),"boss",true)
		if kind=="trainer": c.start_trainer(_team(),Trainer.team())
		var seen_opponent := false
		for i in 52:
			c._sync()
			if c.runner.phase=="choice": c.selected=3 if c.moves[3].enabled else 0
			var text := await _read(kind+" / "+c.runner.phase)
			if c.runner.phase=="action" and c.runner.event.side==1: seen_opponent=true
			if c.runner.phase=="choice":
				if c.state.vault=="boss" and c.state.charging:
					_check(not text.contains("沉钟地裂"),"蓄力时隐藏下一招")
				_check(c.runner.submit(c.selected),"行动")
			elif c.runner.phase=="replace":
				_check(c.runner.replace_with(1),"补位")
			elif c.runner.phase=="result":
				break
			else: c.runner.advance(2)
		_check(seen_opponent,kind+" 对方出手")


func _run() -> void:
	c=Probe.new()
	root.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.set_process(false)
	_boxes()
	_portraits()
	await _basic()
	await _bosses()
	await _trial()
	await _species()
	await _action()
	_input_check()
	await _simulate()
	print("P10_01 checks=%d errors=%d frames=%d min_px=%d"%[checks,errors,c.frame,c.size_min])
	c.queue_free()
	await process_frame
	quit(1 if errors else 0)
