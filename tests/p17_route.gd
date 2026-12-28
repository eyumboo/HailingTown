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
	path="user://nature-%s-%s.json"%[OS.get_process_id(),Time.get_ticks_usec()]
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


const Line=preload("res://core/rust_line.gd")
const Journey=preload("res://core/journey.gd")
var t
var entry:=0


func _at(id:String)->bool:
	if not ui.ridge.sites.has(id): return false
	var pt:Vector2=ui.ridge.sites[id]
	var x=ui.explorer
	for n in 8:
		for k in 16:
			var pos:=pt+Vector2.from_angle(TAU*k/16.0)*(n*10)
			if x._can_stand(pos):
				x.player.position=pos
				if ui._context()!=id: continue
				x._follow_player()
				x.camera.force_update_scroll()
				x.set_companion(t.party[0],t.following,true)
				return true
	return false


func _press(id:String)->void:
	_check(ui.mode==ui.Mode.WALK and _at(id),"可接近 "+t.zone+" "+id)
	if errors: return
	_key(KEY_ENTER)


func _play(id:String)->void:
	_press(id)
	if ui.mode!=ui.Mode.LIFE or not ui.life.panel:
		_check(false,"没有启动 "+id+" "+ui.message)
		return
	var panel=ui.life.panel
	panel.set_process(false)
	await _hold(15,id)
	if id=="cart":
		_key(KEY_ENTER)
		for tick in 950:
			if panel.done or panel.failure!="": break
			if panel.passed<panel.FORKS.size():
				_key(KEY_UP if panel.ROUTE[panel.passed]==0 else KEY_DOWN)
			panel.advance(DT)
			if panel.done: break
			if movie and tick>190 and tick<558: continue
			await _frame("driving" if tick==208 or (movie and tick==170) else "")
	elif id=="lift":
		for i in 4:
			for turn in 420:
				if absf(panel.deck_y(i)-panel.deck_y(i+1))<0.1: break
				panel.advance(DT)
				if i==1: await _frame("rising" if turn==20 else "")
			panel._key(KEY_E,true)
			panel._key(KEY_RIGHT,true)
			var target:float=(panel.EDGES[i+1].x+panel.EDGES[i+1].y)*.5 if i<3 else 1154.0
			for j in 150:
				if panel.feet.x>=target or panel.done or panel.failure!="": break
				panel.advance(DT)
				if i==1: await _frame()
			panel._key(KEY_RIGHT,false)
			if panel.done or panel.failure!="": break
			panel._key(KEY_E,true)
	else:
		for tick in 14:
			if panel.done: break
			var best:int=panel.hint()
			_key(KEY_1+best as Key)
			if not panel.done: await _hold(8)
	_check(panel.won and ui.mode==ui.Mode.WALK and t.marks.has(Line.flag(t.zone,id)),"完成机关 "+id)


func _battle(id:String)->void:
	_press(id)
	_check(ui.ridge.brief!=null and ui.mode==ui.Mode.LIFE,"战前 "+id)
	if errors: return
	await _hold(48 if id=="boss" else 12,"card-"+id)
	if id=="scout":
		_key(KEY_P)
		_key(KEY_ESCAPE)
		_check(ui.ridge.brief!=null and ui.ridge.brief.visible,"备战返回")
	_key(KEY_ENTER)
	if ui.duel==null:
		_check(false,"未进战斗 "+id)
		return
	var battle=ui.duel
	battle.set_process(false)
	if battle.intro_left>0:
		if id=="boss" and movie:
			for i in 162:
				battle._process(DT)
				await _hold(1,"arrival" if i==96 else "")
		else: _key(KEY_ENTER)
	var first:=true
	for i in 2600:
		if battle.runner.phase=="result": break
		if battle.runner.phase=="replace":
			_key(KEY_ENTER)
			continue
		if battle.runner.phase=="choice":
			if first:
				await _hold(72 if id=="boss" else (26 if movie else 3),"battle-"+id)
				first=false
			if not battle.runner.submit_auto(): break
			battle._sync()
		if id=="boss" and i<220 and movie:
			battle._process(DT)
			await _hold(1)
		else: battle._process(3.0)
	print("FINISH ",id," ",battle.state.outcome, " ",battle.summary)
	_check(battle.state.outcome=="won" and t.marks.has(Line.flag(t.zone,id)),"真实战斗 "+id)
	_key(KEY_ENTER)
	_check(ui.duel==null and ui.mode==ui.Mode.WALK and t.party[0].hp==t.party[0].max_hp,"恢复队伍 "+id)


func _tour()->void:
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	t=ui.journey
	t.storage.append_array(t.party)
	t.party=[]
	for family in ["ex26","ex31","ex23","ex45","ember","tide"]:
		t.party.append(Trip.star(family))
	t.trainer_won=true
	for key in ["bell_a","bell_b","elite","boss"]: t.vault[key]=true
	for key in ["isle_pass","visit_depot","isle_power","isle_boss"]: t.marks[key]=true
	ui._go("depot",Vector2(-1,-1))
	_key(KEY_M)
	_key(KEY_T)
	await _hold(56 if movie else 16,"world")
	_key(KEY_B)
	_check(ui.routes.highland!=null and ui.routes.highland.visits==0,"从世界地图看新专线")
	if errors: return
	await _hold(74,"region")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_key(KEY_B)
	_check(t.zone=="yard","从雾礁岛车站登车")
	if errors: return
	ui._set_view(true)
	for z in ["yard","rust","loft","rust","mine","dock","cold","dock","works","hangar"]:
		if errors: return
		_check(t.zone==z,"抵达 "+z+" 实际 "+t.zone)
		if errors: return
		print("SITE ",z," ",frames)
		var first:bool=not t.marks.has(Line.flag(z,"box"))
		if first:
			_check(_at("wild"),"奇遇位置 "+z)
			await _hold(52,z)
			if z=="yard":
				_press("wild")
				_check(ui.duel!=null,"野生相遇")
				if not ui.duel: return
				var wild=ui.duel
				wild.set_process(false)
				for i in 120:
					if wild.runner.phase=="result": break
					if wild.runner.phase=="choice": _key(KEY_F)
					wild._process(3.)
				_key(KEY_ENTER)
				_check(not t.marks.has("rt_yard_wild") and _at("wild"),"逃走可重试")
			if z=="cold": await _play("lens")
			_press("box")
			var bag:Dictionary=t.bag.duplicate()
			_press("box")
			_check(t.bag==bag and t.marks.has(Line.flag(z,"box")),"宝箱只开一次 "+z)
			if z=="rust":
				_press("skill")
				await _hold(36,"wind")
				_check(t.marks.has("rt_rust_skill"),"风属性散雾")
			if z=="yard":
				_press("skill")
				_check(not t.marks.has("rt_yard_skill"),"缺无属性不消耗")
		match z:
			"yard":
				_press("chief")
				_press("cargo")
				_press("nurse")
			"rust":
				if first:
					await _battle("scout")
					await _play("lever")
					_press("extra")
					continue
				_press("scout")
				await _play("cart")
			"loft":
				_press("bell")
				_press("nest")
				_press("back")
				continue
			"mine":
				_press("foreman")
				_press("ore")
				await _play("lift")
			"dock":
				if first:
					await _play("winch")
					_press("extra")
					continue
				await _battle("guard")
			"cold":
				_press("core")
				_press("back")
				continue
			"works":
				_press("fuse")
				await _play("relay")
				_press("power")
				_check(t.marks.has("rt_works_power"),"关闭供电")
				await _battle("elite")
			"hangar":
				_press("log")
				await _battle("boss")
				break
		if errors: return
		_press("next")
	if errors: return
	for n in [KEY_4,KEY_1]:
		_key(KEY_B)
		_key(n)
		_key(KEY_ENTER)
		if n==KEY_4: _press("foreman")
		else:
			_press("chief")
			_press("nurse")
	var journal:=Line.Story.journal(t)
	_check(journal.size()==4 and journal.all(func(row):return row.done),"四份委托结清")
	_key(KEY_B)
	_key(KEY_Q)
	await _hold(105 if movie else 66,"journal")
	if movie: return
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_key(KEY_M)
	await _hold(4,"local")
	_key(KEY_M)
	_key(KEY_B)
	_key(KEY_8)
	_key(KEY_ENTER)
	var saved:=Journey.new()
	saved.restore(path)
	_check(saved.loaded and saved.zone=="hangar" and saved.marks.has("rt_hangar_boss") and saved.coins==t.coins,"关底重开")
	var digest:=FileAccess.get_sha256(path)
	_key(KEY_F2)
	_key(KEY_7)
	await _hold(5,"console")
	_key(KEY_ENTER)
	_check(ui.testing.original==t and ui.journey.zone=="yard","新区测试旅行")
	_key(KEY_F2)
	_key(KEY_7)
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	_check(ui.journey.zone=="rust","前置开通")
	_key(KEY_F2)
	_key(KEY_BACKSPACE)
	_check(ui.journey==t and t.zone=="hangar" and FileAccess.get_sha256(path)==digest,"正式旅行仍在机库")


func _run()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	await _tour()
	if ui.sound!=null:
		ui.sound.stop_all()
		if not movie and DisplayServer.get_name()!="headless":
			OS.delay_msec(300)
			await process_frame
	print("P17_ROUTE checks=",checks," errors=",errors," frames=",frames)
	quit(0 if errors==0 else 1)
