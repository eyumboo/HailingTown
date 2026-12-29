extends SceneTree
## 正式入口的按键、暂停与返回。可用同一个隔离目录及 --write 编号 / --read 编号核对重启。
const Slots = preload("res://core/save_slots.gd")
const Journey = preload("res://core/journey.gd")
var checks := 0
var errors := 0
var path := ""
var reading := false
var game


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var id := "%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	if not args.is_empty():
		if args.size()!=2 or args[0] not in ["--write","--read"] or not args[1].is_valid_int():
			quit(2)
			return
		reading = args[0]=="--read"
		id = args[1]
	path = "user://p21-04-trip-"+id+".json"
	root.set_meta("journey_file",path)
	for key in ["audio_file","review_file","rare_review_file"]: root.set_meta(key,"")
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	printerr("FAIL ",label)


func _key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event,true)


func _click(box: Rect2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = box.get_center()
		root.push_input(event,true)


func _run() -> void:
	var ok: bool = await _start()
	_check(ok,"走完选角与走动入口")
	print("P21_04_TRIP checks=%d errors=%d"%[checks,errors])
	quit(1 if errors else 0)


func _start() -> bool:
	var second := Slots.path_for(2,path)
	if FileAccess.file_exists(path)!=reading or FileAccess.file_exists(second)!=reading: return false
	if not reading:
		var old := Journey.new()
		old.restore(path)
		old.coins = 456
		old.party[0].nickname = "远帆"
		if not old.save(): return false
	var original := FileAccess.get_file_as_bytes(path)
	if change_scene_to_file("res://main.tscn")!=OK: return false
	await scene_changed
	game = current_scene.get_node("Interface/Outing")
	if game.sound!=null: game.sound.audible = false
	if game.mode!=game.Mode.SELECT: return false
	if reading:
		_check(game.selected_slot==2 and game.journey.file_path==second and game.journey.loaded
				and game.journey.coins==722 and game.choice==1 and game.journey.party[0].nickname=="海星","重启从二号槽进入")
		_key(KEY_S)
		_key(KEY_1)
		_key(KEY_ENTER)
		_check(game.selected_slot==1 and game.journey.file_path==path and game.journey.coins==456
				and game.journey.party[0].nickname=="远帆" and game.choice==0,"切回一号槽的原队和主角")
		_key(KEY_S)
		_key(KEY_2)
		_key(KEY_ENTER)
		_check(game.selected_slot==2 and game.journey.file_path==second and game.journey.coins==722,"再次切回二号槽")
	else:
		_check(game.selected_slot==1 and game.journey.coins==456 and game.journey.file_path==path,"旧档默认一号槽")
		_key(KEY_S)
		if not game.slot_view: return false
		_check(game.slot_view.cards.size()==3 and game.slot_view.slot==1,"S 打开三槽")
		_click(game.slot_view.slot_box(2))
		_key(KEY_ENTER)
		_check(game.slot_view==null and game.selected_slot==2 and not game.journey.loaded and game.journey.file_path==second
				and game.journey.coins==Journey.START_COINS and not FileAccess.file_exists(second),"空槽不带旧队伍")
		await process_frame
		_key(KEY_2)
		_key(KEY_ENTER)
		if game.mode!=game.Mode.WALK or game.explorer==null: return false
		# 新建二号槽后先看见序章，跳过后再按 F5。
		await process_frame
		await process_frame
		_check(game.film!=null and game.film.IDS[game.film.reel]=="prologue","新槽触发序章")
		_key(KEY_ESCAPE)
		game.journey.coins = 722
		game.journey.party[0].nickname = "海星"
		var pos: Vector2 = game.explorer.player.position
		_key(KEY_F5)
		if not game.slot_view: return false
		var previous: float = game.clock
		_key(KEY_B)
		_key(KEY_1)
		_key(KEY_R)
		await process_frame
		await process_frame
		var back := FileAccess.get_file_as_bytes(second+Slots.MANUAL)
		_check(game.clock==previous and game.explorer.player.position==pos and not game.explorer._active,
				"管理期间世界时钟与移动暂停")
		_check(game.slot_view.slot==2 and game.slot_view.cards.size()==1 and game.slot_view.dialog==""
				and not back.is_empty() and back==FileAccess.get_file_as_bytes(second),"仅二号槽备份，不切换恢复")
		_key(KEY_ESCAPE)
		_check(game.slot_view==null and game.explorer._active and game.mode==game.Mode.WALK,"退出继续走动")
		await process_frame
		game.testing.begin(game)
		game.journey.coins = 99991
		_key(KEY_F5)
		_check(game.slot_view==null and game.journey.file_path.is_empty() and game.testing.original!=null
				and FileAccess.get_file_as_bytes(second)==back,"临时旅行禁止存档管理")
		game.testing.finish(game)
		game.journey.coins = 803
		_key(KEY_ESCAPE)
		_key(KEY_DOWN)
		_key(KEY_ENTER)
		if game.mode!=game.Mode.SELECT: return false
		_click(game.SAVE_KEY)
		if not game.slot_view: return false
		_check(game.slot_view.cards[2].coins==803 and game.slot_view.entries[0].coins==722,"重选角已同步当前位置和两份进度")
		_key(KEY_R)
		_check(game.slot_view.dialog=="restore" and game.rare_room==null,"恢复键不会穿透到展厅")
		_key(KEY_RIGHT)
		_key(KEY_ENTER)
		await process_frame
		_check(game.slot_view==null and game.mode==game.Mode.SELECT and game.journey.coins==722 and game.choice==1
				and game.journey.hero=="c2" and game.explorer==null and game.journey.feet==pos,"恢复即加载，重置旧探索引用")
		var prior := Journey.new()
		prior.restore(second+Slots.BEFORE)
		_check(prior.loaded and prior.coins==803 and FileAccess.get_file_as_bytes(second)==back,"恢复前和手动档完整保留")
		_key(KEY_ENTER)
		await process_frame
		_check(game.mode==game.Mode.WALK and game.journey.coins==722 and game.explorer._active,"恢复后可继续走动")
	_check(Slots.active_slot(path)==2 and FileAccess.get_file_as_bytes(path)==original
			and not FileAccess.file_exists(Slots.path_for(3,path)),"全过程不触及其他槽")
	return true
