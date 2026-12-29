extends SceneTree
## 正式档与内存旅行相互隔离。逐项点击跳转、工具、试用精灵，验证热区、存档和回程。
## --shots / --frames 仅用于记录实机画面，不改变战斗与进化结算。
const Journey = preload("res://core/journey.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const NPC = preload("res://world/residents.gd")
const Jobs = preload("res://core/commissions.gd")
const Gear = preload("res://core/gear.gd")
const Places = preload("res://core/cup.gd")
const Cup = preload("res://core/cup.gd")
const Pointer = preload("res://ui/bell_pointer.gd")
var life
const DT := 1.0/60.0
var ui
var ex
var journey
var errors := 0
var checks := 0
var shots := false
var film := false
var output := ""
var frames := 0
var tag := ""
var args := OS.get_cmdline_user_args()


func _initialize() -> void:
	seed(141414)
	tag = str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	root.set_meta("journey_file","user://console-test-"+tag+".json")
	root.set_meta("review_file","")
	shots = "--shots" in args
	film = "--frames" in args
	output = ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"):
		output = OS.get_executable_path().get_base_dir().get_base_dir()
	if film:
		if DirAccess.make_dir_recursive_absolute(output.path_join("isle-frames")) != OK:
			quit(1)
			return
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("console " + reason)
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


func _tool(index:int) -> void:
	_key(KEY_F2)
	_key(KEY_2)
	_click(ui.console._cell(index).get_center())
	_check(ui.console==null,"工具执行关闭控制台 "+str(index))


func _saved(before:String) -> void:
	_check(FileAccess.get_sha256(journey.file_path)==before,"正式存档未改")
	_check(ui.journey.file_path=="" and ui.journey!=journey,"无写入地址")
	_check(ui.journey.party!=[] and not is_same(ui.journey.party,journey.party),"队伍独立")


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	life=ui.life
	journey=ui.journey
	_key(KEY_2)
	_key(KEY_ENTER)
	ex=ui.explorer
	ex.set_physics_process(false)
	ui._go("meadow",Vector2(130,440))
	journey.cooldowns["reed"]=6.4
	journey.save_preset(0)
	ui._save()
	var before:=FileAccess.get_sha256(journey.file_path)
	var old_party:Array=journey.party.duplicate(true)
	var initial:Vector2=ex.player.position
	_key(KEY_F2)
	_key(KEY_ESCAPE)
	_check(ui.testing.original==null and ui.journey==journey,"仅打开无副作用")
	for i in ui.testing.REGIONS.size():
		_key(KEY_F2)
		_key(KEY_1)
		var region:String=ui.testing.REGIONS[i]
		_click(ui.console._cell(i).get_center())
		if ui.console!=null: break
		_check(ui.mode==ui.Mode.WALK,"跳转后游走 "+region)
		_check(ex.current_zone==region,"到达 "+region)
		_check(ex._can_stand(ex.player.position),"可走 "+region)
		ui._process(.02)
		await process_frame
		if i==0:
			_check(ui.journey.presets[0].size()==2 and is_same(ui.journey.presets[0][0],ui.journey.party[0]),"副本预设")
			ui.journey.party[0].hp=1
			_check(old_party==journey.party,"不改正式队伍")
			_key(KEY_O)
			_key(KEY_ENTER)
			_key(KEY_ENTER)
			_check(ui.journey.coins<journey.coins and ui.journey.bag.potion==4,"药店测试购买")
			_key(KEY_ESCAPE)
		_key(KEY_F2)
		_key(KEY_ESCAPE)
		ui._save()
		_saved(before)
	_tool(0)
	_tool(1)
	_check(ui.journey.bag.tonic>=99 and ui.journey.coins>=10000,"测试补给")
	_tool(2)
	_check(ui.journey.party.size()==6 and ui.journey.party.all(func(u):return u.level==Growth.MAX_LEVEL and u.hp==u.max_hp),"满级测试队")
	_tool(3)
	_check(ui.journey.vault.boss and life.room=="station","解锁列车")
	_tool(5)
	_check(ui.journey.zone=="core" and ui.journey.marks.has("isle_boss"),"直达困难")
	_tool(4)
	_check(ui.journey.zone=="depot" and not ui.journey.marks.has("isle_boss"),"重置机关")
	for i in ui.Habitats.IDS.size():
		_key(KEY_F2)
		_key(KEY_3)
		for n in (i/20): _key(KEY_E)
		var lv:=1 if i%2==0 else Growth.MAX_LEVEL
		for n in Growth.MAX_LEVEL: _key(KEY_MINUS if lv==1 else KEY_EQUAL)
		_click(ui.console._cell(i%20).get_center())
		_check(ui.journey.party[0].id==ui.Habitats.IDS[i] and ui.journey.party[0].level==lv,"试用精灵 "+str(i))
		_check(ui.journey.party.size()==6,"满队转仓")
	_saved(before)
	_key(KEY_F2)
	_key(KEY_BACKSPACE)
	_check(ui.testing.original==null and ui.journey==journey,"原档对象")
	_check(ex.current_zone=="meadow" and ex.player.position==initial and journey.hero=="c2","原地点")
	_check(old_party==journey.party and journey.storage.is_empty() and journey.cooldowns.reed==6.4,"培养与刷新")
	_check(is_same(journey.presets[0][0],journey.party[0]),"阵容引用不变")
	_check(FileAccess.get_sha256(journey.file_path)==before,"退出副本后存档不变")
	for room in ["station","arena","cavern"]:
		if room=="cavern":
			journey.vault.boss=true
			ui._go("magnet",Vector2(518,263))
			ui.rail.enter_cave(ui)
		else:
			ui._go("town",Vector2(658,338))
			life.enter_room(ui,room)
		var at:Vector2=ex.player.position
		_tool(1)
		_tool(6)
		_check(ui.journey==journey and ex.current_zone==room and ex.player.position==at,"还原室内 "+room)
		_key(KEY_ESCAPE)
		_check(life.room=="","正常离开 "+room)
	print("P14_CONSOLE checks=",checks," errors=",errors)
	quit(0 if errors==0 else 1)
