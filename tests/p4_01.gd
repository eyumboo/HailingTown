extends SceneTree
## 只验证场地绘图层，既不启动主场景也不读取旅行存档。

const Species = preload("res://battle/species.gd")
const Showcase = preload("res://battle/showcase.gd")
const Fx = preload("res://battle/fx.gd")
const PANEL := Rect2(450, 190, 380, 132)

class Field:
	extends "res://ui/duel_field.gd"

	var frames := 0
	var figures: Array = []

	func _draw() -> void:
		figures.clear()
		_draw_field()
		frames += 1

	func _figure(tex: Texture2D, rect: Rect2, tint: Color, mirror: bool) -> void:
		figures.append({"rect":rect, "mirror":mirror})
		super._figure(tex,rect,tint,mirror)

	func _paint_parts(art: String, pose: Transform2D, action: String, t: float, tint: Color) -> void:
		# 展厅 18 号改用分层图。用实渲染待机轮廓外包框检查面板遮挡。
		# 分层原点朝右，正 x 对应旧展厅中朝左原图的镜像。
		var bounds := pose * Rect2(-151,-260,302,264)
		figures.append({"rect":bounds, "mirror":pose.x.x>0, "art":art})
		super._paint_parts(art,pose,action,t,tint)


var field: Field


func _initialize() -> void:
	_run.call_deferred()


func _paint() -> void:
	var count := field.frames
	field.clock += 0.1
	field.queue_redraw()
	await process_frame
	await process_frame
	assert(field.frames > count)


func _strike(element: String, title: String, side: int, part: int) -> void:
	field.runner.before = field.state.duplicate(true)
	field.runner.phase = "action"
	field.runner.progress = 0
	field.runner.event = {
		"element":element, "name":title, "kind":"attack", "side":side, "part":part,
		"damage":31, "multiplier":1.0, "ko":false, "replaced":false,
	}


func _run() -> void:
	field = Field.new()
	field.state = field.runner.snapshot()
	root.add_child(field)
	await _paint()
	assert(field.figures.size() == 2 and not field.figures[0].mirror)
	_strike("火","烈焰冲撞",0,0)
	field.runner.progress = 0.28
	await _paint()
	assert(field.figures.size() == 4)
	assert(field.BEACON.has_alpha() or field.BEACON.get_image().detect_alpha() != Image.ALPHA_NONE)
	assert(not PANEL.intersects(field.BEACON_BOX))
	assert(field.FEET == [Vector2(298,464), Vector2(976,427)])
	for id: String in field.HEIGHT:
		var texture := field.Roster.texture(id)
		assert(field._actor_size(id,texture).y == field.HEIGHT[id])
	assert(field._mirror_actor("ex01",0) and field._mirror_actor("ex50",0))
	assert(not field._mirror_actor("ex01",1) and not field._mirror_actor("ember",0))
	assert(field._mirror_actor("ray",0))
	for dims: Vector2 in [Vector2(400,50),Vector2(50,400),Vector2(450,520)]:
		var sample := GradientTexture2D.new()
		sample.width = int(dims.x)
		sample.height = int(dims.y)
		var size_px := field._actor_size("ex01",sample)
		assert(size_px.x <= field.TRIAL_FIT.x and size_px.y <= field.TRIAL_FIT.y)
		assert(absf(size_px.aspect()/dims.aspect()-1.0) < 0.02)
	var party := [Species.make("reed"),Species.make("ray")]
	field.runner.start_wild(party,"crag")
	field.state = field.runner.snapshot()
	await _paint()
	assert(field.figures[0].mirror and not field.figures[1].mirror)
	for caught in [true,false]:
		_strike("无","潮铃",0,0)
		field.runner.event.kind = "capture"
		field.runner.event.caught = caught
		field.runner.progress = 0.57
		await _paint()
	field.runner.start_boss(party)
	field.state = field.runner.snapshot()
	assert(field.state.boss and field.state.teams[1][0].id == "beacon")
	assert(field.state.teams[1][0].element == "水")
	var initial := field.state.duplicate(true)
	var points := []
	for index in 3:
		field.runner.phase = "choice"
		field.state = initial.duplicate(true)
		field.state.part = index
		field.state.charging = true
		await _paint()
		_strike("木","试验攻击",0,index)
		field.state.part = 0
		if index > 0:
			field.state.parts[index].hp = 0
			if index == 2: field.state.charging = false
		else:
			field.state.stage = 2
		var at := field._target_point(field.runner.event)
		assert(field.BEACON_BOX.has_point(at) and not PANEL.has_point(at))
		assert(at not in points)
		points.append(at)
		for p: float in [0.20,0.41,0.42,0.53,0.82]:
			field.runner.progress = p
			assert(field._target_point(field.runner.event) == at)
			assert(field._field_state() == (field.runner.before if p < field.IMPACT else field.state))
			await _paint()
	assert(points[1].x < points[0].x and points[2].y < points[0].y)
	field.state = initial.duplicate(true)
	field.state.stage = 2
	for move: String in ["引潮微光", "灯塔怒潮", "裂礁连钳", "翻甲冲撞"]:
		_strike("水" if move in ["引潮微光","灯塔怒潮"] else "无",move,1,0)
		field.state.charging = move == "引潮微光"
		for p: float in [0.15,0.32,0.42,0.54,0.8]:
			field.runner.progress = p
			await _paint()
	field.runner.reset()
	field.state = field.runner.snapshot()
	for element: String in ["火","水","木","雷","冰","风","土","光","暗","无"]:
		assert(Fx.PALETTES[element].size() == 5)
		_strike(element,"自定义招式",0,0)
		for p: float in [0.25,0.42,0.55,0.70]:
			field.runner.progress = p
			await _paint()
	field.runner.reset()
	field.state = field.runner.snapshot()
	assert(not field._field_state().boss and field._field_camera() == Transform2D.IDENTITY)
	await _paint()
	var previews := 0
	if ResourceLoader.exists("res://art/duel/cases.gd"):
		for i in 50:
			var sample := Showcase.sample(i)
			field.runner.start_trial(sample)
			field.state = field.runner.snapshot()
			await _paint()
			assert(field.figures.size()==2)
			if sample.id=="ex18": assert(field.figures[0].get("art")=="ex18")
			assert(field.state.trial and field.figures[0].mirror and not field.figures[1].mirror)
			assert(not PANEL.intersects(field.figures[0].rect))
			_strike(sample.element,sample.trial_moves[3].name,0,0)
			field.runner.event.trial_number = i+1
			for p: float in [0.12,0.27,0.39,0.42,0.55,0.73]:
				field.runner.progress = p
				await _paint()
			_strike("木","飞叶斩",1,0)
			field.runner.progress = 0.46
			await _paint()
			previews += 1
	print("P4-01 OK frames=",field.frames," contacts=",points," trials=",previews)
	quit()
