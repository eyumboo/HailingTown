extends SceneTree
## 0.2.10 选角试映与 F2 入口。通过真实按键触发战斗脚本和演出，断言能量与实际效果。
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
	seed(170017)
	path="user://cinema-%s-%s.json"%[OS.get_process_id(),Time.get_ticks_usec()]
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
			_check(root.get_texture().get_image().save_png(output.path_join("rust-"+label+".png"))==OK,label)
	frames+=1


func _hold(n:int,label:="") -> void:
	for i in n:
		ui._process(DT)
		if ui.theater!=null: ui.theater._process(DT)
		await _frame(label if i==n-1 else "")


const Films=preload("res://art/ultimate/ultimate_fx.gd")
const Arts=preload("res://battle/ultimate.gd")


func _series()->void:
	await _hold(14,"title")
	_key(KEY_U)
	var room=ui.theater
	room.set_process(false)
	_check(room.catalog.size()==120 and room.pool.size()==120,"全图鉴")
	if not movie:
		var count:=0
		var partial:=0
		for i in 10:
			_key(KEY_DOWN)
			_check(not room.pool.is_empty(),"有对应属性")
			for id in room.pool:
				_check(Trip.Species.DATA[id][1]==room.ELEMENTS[i+1],"筛选 "+id)
				count+=1
			if i==7: await _hold(2,"filter")
			if room.pool.size()%5:
				_key(KEY_Q)
				_key(KEY_5)
				_check(room.screen==null and room.selected==room.pool.size()-room.pool.size()%5,"属性筛选的未满末页不可选择空位")
				partial+=1
		_key(KEY_DOWN)
		_check(partial>0,"至少一个属性筛选覆盖未满末页")
		_check(room.pool.size()==120 and count==120,"回到全族")
		_key(KEY_Q)
		_check(room.selected==115,"反向翻页")
		_key(KEY_6)
		_check(room.screen==null,"最后一页不越界")
		_key(KEY_5)
		_check(room.screen!=null and room.selected==119,"最后一族")
		_key(KEY_ESCAPE)
		_key(KEY_E)
		_key(KEY_E)
		await _hold(2,"browse")
		_key(KEY_T)
		_check(room.screen!=null and not room.automatic,"新六族手动试战入口")
		var arena=room.screen
		for i in 30:
			if arena.runner.phase=="choice": break
			arena._process(3.0)
		_key(KEY_U)
		_check(arena.runner.event.get("family","")=="ex12","手动万物复苏")
		_key(KEY_T)
		_key(KEY_Q)
	await _hold(80,"cast")
	_key(KEY_V)
	var started:={}
	var hit:={}
	var cut:={}
	var names:={}
	for i in (room.catalog.size()+5)*240:
		ui._process(DT)
		room._process(DT)
		if not room.screen: break
		var arena=room.screen
		var slot:int=room.selected
		var id:String=room.pool[slot]
		var label:=""
		if not started.has(id):
			_check(arena.ultimate_move.enabled and arena.state.charge[0]==100,"充满 "+id)
			_check(Films.available(id) and not names.has(arena.ultimate_move.name),"分镜和招名 "+id)
			names[arena.ultimate_move.name]=true
			started[id]=true
		if arena.runner.phase=="action":
			var p:float=arena.runner.progress
			var action:Dictionary=arena.runner.event
			if not cut.has(id) and p>=.32:
				cut[id]=true
				label="cast-"+id
				_check(action.get("ultimate",false) and action.family==id and action.name==Arts.info(id).name,"事件 "+id)
				print("CUE ",frames," ",id," ",action.name)
			elif not hit.has(id) and p>=.655:
				hit[id]=true
				label="hit-"+id
				_check(arena.runner.snapshot().charge[0]==0,"扣能 "+id)
		await _frame(label)
	_check(room.screen==null and room.error=="" and started.size()==120 and cut.size()==120 and hit.size()==120 and names.size()==120,"全员实机连播 "+room.error)
	_check(not FileAccess.file_exists(path),"试播不留旅行档")
	await _hold(56,"last")


func _run()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	await _series()
	if ui.sound!=null:
		ui.sound.stop_all()
		if not movie and DisplayServer.get_name()!="headless":
			OS.delay_msec(290)
			await process_frame
	print("P17_CAST checks=",checks," errors=",errors," frames=",frames)
	quit(0 if errors==0 else 1)
