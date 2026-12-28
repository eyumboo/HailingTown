extends SceneTree
## 在正式试战界面按操作说明出招。按游戏时序等双方就绪，不直接设置生命、行动条或技能状态。
const Showcase = preload("res://battle/showcase.gd")
const View = preload("res://ui/duel_view.gd")
var view := View.new()
var errors := 0
var checks := 0
var output := ""


func _initialize() -> void:
	if "--shots" in OS.get_cmdline_user_args():
		output = ProjectSettings.globalize_path("res://../build").simplify_path() if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().get_base_dir()
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		push_error(label)
		errors += 1


func _ready_to_act() -> bool:
	for i in 100:
		if view.runner.phase=="choice": return true
		if view.runner.phase=="result": return false
		view._process(0.15)
	return false


func _start(number: int) -> void:
	view.start_trial(Showcase.sample(number-1))
	_check(_ready_to_act() and view.selected==3,"试战聚焦专属招式 %d" % number)


func _play(index: int) -> void:
	_check(_ready_to_act() and view.moves[index].enabled,"行动与能量 "+view.trial_unit.id)
	var predicted: int = view.moves[index].get("damage",0)
	var key := InputEventKey.new()
	key.keycode = [KEY_1,KEY_2,KEY_3,KEY_4][index]
	key.pressed = true
	view.handle_input(key)
	var event := view.runner.event
	_check(view.runner.phase=="action" and event.side==0 and event.damage==predicted,"伤害预告 "+view.trial_unit.id)
	_check(event.has("trial_number")==(index==3),"区分普通攻击和专属技能")


func _paint(label: String) -> void:
	await process_frame
	if output.is_empty(): return
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	_check(shot.save_png(output.path_join("wave2-"+label+".png"))==OK,label)


func _run() -> void:
	root.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.set_process(false)
	_start(5)
	_play(3)
	_check(_ready_to_act() and view.moves[0].element=="火","淬火后的撞击")
	_play(0)
	_check(view.runner.event.element=="火","火属性追击生效")
	_start(7)
	_play(3)
	for i in 120:
		if view.runner.phase=="action" and view.runner.event.side==1 and view.runner.event.kind=="attack": break
		if view.runner.phase=="choice": _play(2)
		view._process(0.075)
	_check(view.runner.event.side==1 and view.runner.event.damage==0 and view.runner.before.teams[0][0].get("evade",false),"飞鱼首击闪避")
	view._process(0.36)
	await _paint("evade")
	_start(16)
	_play(3)
	_play(2)
	_play(3)
	_check(view.runner.event.get("trial_hits")==3,"第三次行动应有三束针雷")
	view._process(0.22)
	await _paint("triple")
	_start(36)
	_play(3)
	_check(view.runner.event.get("trial_hits")==3,"满血分虹")
	for i in 3:
		if not _ready_to_act() or view.moves[3].enabled: break
		_play(2)
	_play(3)
	_check(view.runner.event.get("trial_hits")==1,"目标受伤后聚光")
	view._process(0.22)
	await _paint("focus")
	_start(48)
	if view.state.teams[0][0].hp==view.state.teams[0][0].max_hp: _play(2)
	_check(_ready_to_act(),"回流前有行动机会")
	var lost: int = view.state.teams[0][0].get("last_hit",0)
	var hp: int = view.state.teams[0][0].hp
	_play(3)
	_check(lost>0 and view.state.teams[0][0].hp==hp+lost,"回流恢复实伤")
	view._process(0.44)
	await _paint("heal")
	for n in range(1,51):
		_start(n)
		_check(view.example_step==0 and "4" in view.example,"切换精灵重置试招提示 %02d" % n)
		for i in view.example.length():
			_play(int(view.example[i])-1)
			_check(view.example_step==i+1,"示例按键未生效 %02d 第 %d 招" % [n,i+1])
	view.queue_free()
	await process_frame
	await process_frame
	print("TRIAL feedback checks=%d errors=%d" % [checks,errors])
	quit(1 if errors else 0)
