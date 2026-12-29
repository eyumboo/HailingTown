extends SceneTree
## 0.2.9 选角试映与 F2 入口。通过真实按键触发战斗脚本和演出，断言能量与实际效果。
const Trip=preload("res://core/test_trip.gd")
const Run=preload("res://core/dive_run.gd")
const DT:=1.0/60
var ui
var checks:=0
var errors:=0
var shots:=false
var movie:=false
var frames:=0
var output:=""
var args:=OS.get_cmdline_user_args()
var path:=""


func _initialize() -> void:
	seed(160016)
	path="user://awakening-%s-%s.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	root.set_meta("journey_file",path)
	root.set_meta("review_file","")
	shots="--shots" in args
	movie="--film" in args
	output=ProjectSettings.globalize_path("res://../build").simplify_path() if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().get_base_dir()
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("awake " + reason)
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


func _frame(label:="") -> void:
	if movie or (shots and label!=""):
		await process_frame
		if shots and label!="":
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png(output.path_join("awake-"+label+".png"))==OK,label)
	frames+=1


func _hold(n:int,label:="") -> void:
	for i in n:
		ui._process(DT)
		if ui.theater!=null: ui.theater._process(DT)
		await _frame(label if i==n-1 else "")


func _film() -> void:
	await _hold(16,"title")
	_key(KEY_U)
	_check(ui.theater!=null and ui.mode==ui.Mode.SELECT and ui.explorer==null,"选角页直达")
	if ui.theater==null: return
	var room=ui.theater
	room.set_process(false)
	await _hold(83,"room")
	_key(KEY_SPACE)
	var starts:={}
	var hits:={}
	var cast:=[]
	var cuts:={}
	for i in 1600:
		ui._process(DT)
		room._process(DT)
		if room.screen==null: break
		var s=room.screen
		var current:int=room.selected
		var name:String=Trip.SAMPLES[current]
		var label:=""
		if not starts.has(name):
			starts[name]=true
			label="ready-"+name
			_check(s.runner.phase=="choice" and s.state.charge[0]==100 and s.ultimate_move.enabled,"可施放 "+name)
		if s.runner.phase=="action":
			var p:float=s.runner.progress
			var event:Dictionary=s.runner.event
			if not name in cast:
				cast.append(name)
				print("CUE ",frames," ",name," dmg=",event.damage," heal=",event.get("heal",0))
				_check(event.get("ultimate",false) and event.family==name and s.runner.snapshot().charge[0]==0,"真实终极结算 "+name)
				if name=="tide": _check(event.get("heal",0)>0 and s.runner.snapshot().teams[0][0].hp>s.runner.before.teams[0][0].hp,"治疗生效")
				else: _check(event.damage>0,"命中 "+name)
			if p>=.32 and not cuts.has(name):
				cuts[name]=true
				label="cut-"+name
			if p>=.655 and not hits.has(name):
				hits[name]=true
				label="hit-"+name
		await _frame(label)
	_check(cast==Trip.SAMPLES and hits.size()==5 and cuts.size()==5 and room.screen==null,"五只依次出招")
	_check(room.error.is_empty(),"试映未报错")
	await _hold(66,"last")
	_check(not FileAccess.file_exists(path),"试映不创建旅行档")


func _manual() -> void:
	var room=ui.theater
	_key(KEY_2)
	_check(room.selected==1 and room.screen!=null,"按二单播")
	_key(KEY_SPACE)
	await _hold(6)
	_check(room.stopped,"暂停")
	_key(KEY_RIGHT)
	_check(room.selected==2 and not room.stopped,"切换")
	_key(KEY_R)
	_check(room.selected==2 and room.delay>0,"重播")
	_key(KEY_ESCAPE)
	_key(KEY_T)
	var battle=room.screen
	battle.set_process(false)
	for i in 50:
		if battle.runner.phase=="choice": break
		battle._process(2.0)
	_check(battle.ultimate_move.get("enabled",false),"试战直接出招")
	_key(KEY_U)
	_check(battle.runner.event.get("ultimate",false) and battle.runner.event.get("family","")=="ex18","手动 U 释放")
	_key(KEY_T)
	_key(KEY_ESCAPE)
	_check(ui.theater==null and not FileAccess.file_exists(path),"离开不留存档")
	_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	var before=ui.journey
	var party:Array=before.party.duplicate(true)
	var digest:=FileAccess.get_sha256(path)
	_key(KEY_F2)
	await _hold(2,"console")
	_key(KEY_5)
	_check(ui.theater!=null and ui.testing.original==null,"控制台试映")
	_key(KEY_ESCAPE)
	_key(KEY_6)
	var panel=ui.simulator
	_check(panel!=null and not panel.trip.original,"调试未提交")
	_key(KEY_D)
	_key(KEY_D)
	_key(KEY_U)
	for i in [0,1,9,11,23]:
		_click(panel._cell(i).get_center())
	_click(panel._cell(5).get_center())
	_check(panel.picks.size()==5 and not "hunter" in panel.picks,"自选卡上限")
	await _hold(2,"tune")
	_key(KEY_T)
	for i in 5:
		var view=ui.duel
		if view==null:
			_check(false,"未进入试战")
			return
		view.set_process(false)
		var s:Dictionary=view.state
		_check(ui.practice and ui.testing.original==before and s.charge[0]==100 and s.teams[0][0].level==40,"单独模拟 "+str(i))
		if i==0:
			_check(s.whale and s.teams[1][0].level==20 and "ram" in s.boons,"大师巨鲸与指定强化")
		elif i==1: _check(s.boss and not s.beetle.is_empty(),"天牛")
		elif i==2: _check(s.boss and not s.reactor and not s.whale and s.beetle.is_empty(),"寄居蟹")
		elif i==3: _check(s.vault=="boss","巨龟")
		else: _check(s.reactor,"巨鹿")
		if view.intro_left>0: _key(KEY_ENTER)
		_key(KEY_ESCAPE)
		_key(KEY_T)
		if ui.simulator==null:
			_check(false,"暂停返回单独模拟")
			return
		if i<4:
			_key(KEY_B)
			_key(KEY_T)
	_key(KEY_ENTER)
	_check(ui.dive.page=="port" and ui.dive.chart.difficulty==2,"预设远征")
	await _hold(1,"port")
	_key(KEY_ENTER)
	var d:Dictionary=ui.journey.dive
	_check(d.chart==1 and d.difficulty==2 and d.boons==ui.testing.presets,"带强化远征")
	await _hold(1,"route")
	_key(KEY_H)
	await _hold(1,"cards")
	_key(KEY_H)
	_key(KEY_ENTER)
	_check(ui.duel!=null and ui.duel.state.teams[1][0].level==17 and ui.duel.state.charge[0]==100,"首战等级")
	_key(KEY_ESCAPE)
	_key(KEY_T)
	_key(KEY_ESCAPE)
	_key(KEY_2)
	_key(KEY_ENTER)
	_key(KEY_F2)
	_key(KEY_BACKSPACE)
	_check(ui.journey==before and ui.journey.party==party and ui.testing.presets.is_empty() and FileAccess.get_sha256(path)==digest,"测试结束与正式档隔离")


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	await _film()
	if errors==0 and not movie: await _manual()
	if ui.sound!=null:
		ui.sound.stop_all()
		if not movie and DisplayServer.get_name()!="headless":
			OS.delay_msec(220)
			await process_frame
	print("P16_TOUR checks=",checks," errors=",errors," frames=",frames)
	quit(0 if errors==0 else 1)
