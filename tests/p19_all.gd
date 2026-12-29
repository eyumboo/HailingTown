extends SceneTree
## F2 → 3 → 9 114 野外族实战与 6 列传限定族入口。只把测试角色移到该处接触点，以可复现种子投铃。
const Habitats=preload("res://core/habitats.gd")
const Forms=preload("res://core/forms.gd")
var ui
var errors:=0
var checks:=0
var path:="user://p19-each-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]


func _initialize() -> void:
	root.set_meta("journey_file",path)
	root.set_meta("review_file","")
	root.set_meta("audio_file","")
	_run.call_deferred()


func _check(ok:bool,message:String) -> void:
	checks+=1
	if not ok:
		errors+=1
		push_error(message)


func _key(key:int) -> void:
	var e:=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	ui._input(e)


func _choice(d) -> void:
	for i in 500:
		if d.intro_left<=0 and d.runner.phase in ["result","choice"]: return
		d._process(.09)
	_check(false,"野战行动超时 "+str(d.runner.phase))


func _capture(i:int) -> void:
	var id:String=Habitats.IDS[i]
	var z:String=Habitats.zone(id)
	_key(KEY_F2)
	_key(KEY_3)
	for step in i: _key(KEY_RIGHT)
	_key(KEY_9)
	var j=ui.journey
	if id in Habitats.TALES:
		_check(ui.mode==ui.Mode.LIFE and ui.life.panel!=null and j.marks.has("tale_trial"),"列传测试入口 "+id)
		if ui.life.panel==null: return
		if ui.life.panel.tab=="film":
			_check(ui.life.panel.clip=="intro","首次列传序章")
			_key(KEY_ESCAPE)
		_check(ui.life.panel.tab=="book" and ui.life.panel._id()==id and ui.legend.near(ui)==id,"列传目录与所选现场 "+id)
		_check(not j.hunt.is_event(z,id) and j.hunt.target!=id and not j.hunt.caught.has(id),"列传无野外遭遇 "+id)
		_key(KEY_ESCAPE)
		_check(ui.mode==ui.Mode.WALK,"关闭列传 "+id)
		return
	var ex=ui.explorer
	# 保留两个首发，不让低等级借用伙伴在高架铁路被先攻击倒。
	if i==0:
		for lead in j.party:
			j.Growth.award(lead,100000)
			j.Growth.auto_spend(lead)
		j.collect_evolutions()
		j.evolutions.clear()
	j.heal()
	_check(j.hunt.is_event(z,id),"控制台事件 "+id)
	_check(j.hunt.target==id and ui.mode==ui.Mode.WALK,"选中家族 "+id)
	if z in Habitats.PARENT:
		_check(ui.life.room==z,"隐藏区域 "+id)
		ex.player.position=ui.life.props.pins["wild_"+id]
		ui._process(.01)
		_key(KEY_ENTER)
	else:
		_check(j.zone==z,"主栖息地 "+id)
		var field=ex.town
		if Habitats.trace(id):
			ex.player.position=field._traces.spots[id]
			ui.grace=4.0
			for k in 12: ui._process(.091)
			_check(field.is_present(id),"静观 "+id)
		ex.player.position=field.positions[id]
		ui.grace=0.0
		ui._process(.001)
	_check(ui.duel!=null and ui.duel.state.teams[1][0].get("id")==id,"进入对应战斗 "+id)
	if ui.duel==null: return
	var d=ui.duel
	d.set_process(false)
	_check(d.state.teams[1][0].get("rare",false),"珍稀登场 "+id)
	_check(d.rare_skin==(i>=30),"战斗主题 "+id)
	_choice(d)
	var probe:=RandomNumberGenerator.new()
	for k in 512:
		probe.seed=k
		if probe.randi_range(1,100)<=d.state.chance:
			d.runner._duel.rng.seed=k
			break
	_key(KEY_C)
	_choice(d)
	_check(d.state.outcome=="caught","成功捕获 "+id)
	_check(j.hunt.caught.has(id) and j.hunt.caught.size()==i+1 and j.hunt.event.is_empty(),"事件结算 "+id)
	if d.state.outcome!="caught": return
	var u:Dictionary=j.party.back() if i<4 else j.storage.back()
	_check(u.id==id and u.get("rare",false) and not u.loan and j.hunt.caught[id]==u.stage,"珍稀阶段 "+id)
	_key(KEY_ENTER)
	if ui.comic!=null: _key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK,"野战返回 "+id)
	_check(j.bag.get("lure",0)==(5 if i>=4 else 0),"里程碑不重复 "+id)


func _run() -> void:
	seed(1919)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_key(KEY_ENTER)
	var original=ui.journey
	var raw:=FileAccess.get_file_as_string(path)
	for i in Habitats.IDS.size():
		if i==100: _check(ui.journey.hunt.caught.size()==100 and ui.journey.storage.size()==96,"原 100 族与仓库")
		if i==114:
			_check(ui.journey.hunt.caught.size()==114 and ui.journey.storage.size()==110,"野外收集 114 族")
		_capture(i)
		if errors: break
		await process_frame
	if errors==0:
		_check(ui.journey.hunt.caught.size()==114 and not ui.journey.hunt.caught.keys().any(func(id):return id in Habitats.TALES),"限定族不计入野外收集")
		_check(FileAccess.get_file_as_string(path)==raw,"旧档隔离")
		_key(KEY_F2)
		_key(KEY_BACKSPACE)
		_check(ui.journey==original and original.hunt.caught.is_empty() and original.party.size()==2,"正式档恢复")
	print("P19_ALL checks=",checks," errors=",errors)
	quit(1 if errors else 0)
