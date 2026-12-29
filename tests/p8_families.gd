extends SceneTree
## 验收页、独立实战和原有冒险档的边界。逐形核对特写、命中和收势。
const Motion = preload("res://ui/motion_set.gd")
const Room = preload("res://ui/motion_room.gd")
const DuelView = preload("res://ui/duel_view.gd")
const DT := 1.0/60
var ui
var room
var checks := 0
var errors := 0
var path := "user://glass-check-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	root.set_meta("journey_file",path)
	root.set_meta("review_file","")
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("glass " + reason)
		errors += 1


func _key(key: Key) -> void:
	for down in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.pressed = down
		root.push_input(ev,true)


func _click(at: Vector2) -> void:
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.pressed = down
		root.push_input(ev,true)



func _cast(id: String, trial: bool, stage: int) -> void:
	var d = DuelView.new()
	root.add_child(d)
	d.set_process(false)
	if trial:
		d.start_trial(Motion.Registry.sample(int(id.substr(2))-1))
	else:
		var unit := Motion.Species.make(id)
		unit.level = Motion.Forms.threshold(id,stage-1) if stage>0 and id not in ["sun15","sun19"] else 5
		unit.stage = stage
		unit.iv = [1,1,1,1,1,1]
		unit["trait"] = {"name":"专注"}
		Motion.Growth.ensure(unit)
		_check(Motion.Growth.equip(unit,1,8),"equip "+id)
		unit.hp = unit.max_hp
		d.start_trainer([unit],[Motion.sample(2)])
	var slot := 3 if trial else 1
	for j in 500:
		if d.runner.phase in ["choice","result"]: break
		d._process(.08)
	_check(d.runner.phase=="choice" and d.moves[slot].enabled,"ready "+id)
	var expected: int = d.moves[slot].damage
	d._submit(slot)
	var art := Motion.Forms.art(id,stage)
	_check(d.runner.phase=="action" and d._feature()==art and d.runner.event.side==0,"cast "+art)
	_check(d.runner.event.name==Motion.signature_name(id) and d.runner.event.damage==expected,"predict "+art)
	if id.begins_with("ex"):
		_check(d.runner.event.get("trial_number",0)==int(id.substr(2)),"number "+art)
	elif id.begins_with("bay") or id.begins_with("sky") or id.begins_with("bud") or id.begins_with("sun"):
		_check(not d.runner.event.has("trial_number") and not d.state.trial,"adventure "+art)
	d._process(.48)
	_check(d._intro_progress()>.5 and d.runner.progress==0,"intro "+art)
	await process_frame
	d._process(.93)
	_check(d._intro_progress()==1 and d.runner.progress>=d.IMPACT,"impact "+art)
	await process_frame
	d.queue_free()


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	if "--lab" not in OS.get_cmdline_user_args():
		_key(KEY_K)
		_check(ui.motion_room==null,"normal title hides motion room")
		ui.lab_mode = true
	_key(KEY_K)
	room = ui.motion_room
	room.set_process(false)
	_key(KEY_F)
	_check(room.family_mode and room.families.size()==120,"start")
	_check(room.families[99]=="bud12" and room.families[100]=="sun01","腹地与沙海编号连续")
	var names := {}
	var used := {}
	for i in room.families.size():
		var id: String = room.families[i]
		var skill := Motion.signature_name(id)
		_check(not names.has(skill) and not skill.is_empty(),"name "+id)
		names[skill] = id
		for stage in Motion.Forms.count_for(id):
			var art := Motion.Forms.art(id,stage)
			_check(not used.has(art) and Room.Roster.texture(art)!=null,"atlas "+art)
			used[art] = true
			_check(room.family_unit.get("art",id)==art and room.family_unit.name==Motion.Forms.title(id,stage),"form "+art)
			_check(room.family_index==i and room.form_index==stage and room.family_skill.name==skill,"identity "+art)
			_check(not Motion.is_feature(art,{"name":"撞击","kind":"attack"}),"neutral "+art)
			room._seek(.63)
			_check(room._feature()==art and room.runner.progress==0 and room._intro_progress()>.5,"comic "+art)
			await process_frame
			room._seek(1.59)
			_check(room._feature()==art and room.runner.progress>=room.IMPACT,"hit "+art)
			await process_frame
			room._seek(2.4)
			_check(room._feature()=="" and room.runner.phase=="choice","release "+art)
			await process_frame
			_key(KEY_DOWN)
		_check(room.form_index==0,"wrap "+id)
		_key(KEY_RIGHT)
	_check(room.family_index==0 and used.size()==344 and names.size()==120,"all")
	_key(KEY_Q)
	_check(room.family_index==112,"last page")
	_key(KEY_8)
	_check(room.family_index==119 and room.family_unit.id=="sun20","last")
	_key(KEY_E)
	_click(room._family_box(3).get_center())
	_click(room._form_box(2).get_center())
	_check(room.family_unit.art=="crag_2","mouse")
	_key(KEY_ESCAPE)
	_check(not room.family_mode and room.clip==0,"back")
	_key(KEY_K)
	_check(ui.mode==ui.Mode.SELECT and ui.duel==null,"leave")
	await process_frame
	for id in Motion.Forms.NAMES:
		if id.begins_with("ex"): await _cast(id,true,Motion.Forms.count_for(id)-1)
	var field := Motion.LOCALS+Motion.Forms.IN_FIELD
	_check(field.size()==120 and Motion.Species.WILD.size()==120 and Motion.Species.WILD.all(func(id): return field.count(id)==1),
			"every family in adventure combat")
	for id in field:
		for stage in range(Motion.Forms.count_for(id)):
			var expected := 0 if stage == Motion.Forms.count_for(id)-1 or id in ["sun15","sun19"] else (10 if stage == 0 else 20)
			_check(Motion.Forms.threshold(id,stage)==expected,"threshold "+id)
			await _cast(id,false,stage)
	await process_frame
	_check(not FileAccess.file_exists(path),"unchanged")
	print("P8-FAMILY families=%d forms=%d checks=%d errors=%d"%[names.size(),used.size(),checks,errors])
	quit(0 if errors==0 else 1)

