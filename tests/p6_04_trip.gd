extends SceneTree
## 通过实际菜单按键检查存档与图鉴。可用 -- --write 数字 和 -- --read 相同数字 分进程运行。

const Journey = preload("res://core/journey.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Route = preload("res://world/route.gd")
var mode := ""
var path := ""
var ui
var j: Journey
var checks := 0
var failures := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	# 发布回归还会附带 --lab，仍须严格拆分写入和重读进程。
	args.erase("--lab")
	var tag := "%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if args.size() == 2 and args[0] in ["--write","--read"] and args[1].is_valid_int():
		mode = args[0]
		tag = str(int(args[1]))
	elif not args.is_empty():
		printerr("参数应为 --write 数字或 --read 数字")
		quit(2)
		return
	path = "user://trip-test-06-04-" + tag + ".json"
	root.set_meta("journey_file", path)
	root.set_meta("review_file", "")
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _tap(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		root.push_input(e, true)


func _open() -> bool:
	if change_scene_to_file("res://main.tscn") != OK: return false
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	j = ui.journey
	_tap(KEY_ENTER)
	if ui.explorer == null: return false
	ui.explorer.set_physics_process(false)
	return j.loaded and ui.mode == ui.Mode.WALK and ui.comic == null


func _menus(zone: String) -> void:
	_check(j.zone == zone and ui.mode == ui.Mode.WALK, "地图 " + zone)
	_tap(KEY_F)
	_check(ui.mode == ui.Mode.GUIDE and ui.guide.seen.has("ex07"), "跨区图鉴 " + zone)
	_tap(KEY_Q)
	_tap(KEY_E)
	_tap(KEY_2)
	_tap(KEY_R)
	_check(ui.guide.unit.id == "ex07" and ui.guide.stage == 1, "跨区形态 " + zone)
	_tap(KEY_TAB)
	_check(ui.guide.chart, "跨区克制表 " + zone)
	_tap(KEY_ESCAPE)
	_tap(KEY_I)
	_check(ui.mode == ui.Mode.BAG and ui.bag_panel.journey == j, "跨区背包 " + zone)
	var before := j.bag.duplicate()
	_tap(KEY_E)
	_check(ui.bag_panel.item == 4 and ui.bag_panel._page() == 1, "进阶药品 " + zone)
	_tap(KEY_TAB)
	_check(ui.bag_panel.item == 7 and ui.bag_panel._page() == 2, "捕获铃分类 " + zone)
	_tap(KEY_9)
	_tap(KEY_ENTER)
	_check(ui.bag_panel.item == 8 and not ui.bag_panel.targeting and j.bag == before, "背包不投掷特殊铃 " + zone)
	_tap(KEY_Q)
	_tap(KEY_1)
	_check(ui.bag_panel.item == 0 and ui.bag_panel._page() == 0, "旧快捷键回常用页 " + zone)
	_tap(KEY_I)
	_check(ui.mode == ui.Mode.WALK and j.zone == zone, "关闭菜单仍在原地 " + zone)


func _write() -> bool:
	var progress := Journey.new()
	progress.restore(path)
	_check(progress.bag == {"potion":3,"revive":1,"crystal":0,"chest":1}, "新档只含四种原物品")
	_check(progress._receive({"tonic":2,"lure":1}), "模拟岛上补给")
	progress.trainer_won = true
	progress.party[0].hp = 20
	progress.party[1].hp = 0
	var fish := Species.make("ex07")
	Growth.ensure(fish)
	for level in range(1,8): Growth.award(fish,Growth.needed(level))
	progress.bag.crystal = 1
	progress.party.append(fish)
	if not progress.save() or not await _open(): return false
	_menus("town")
	_tap(KEY_I)
	_tap(KEY_4)
	_tap(KEY_ENTER)
	_check(j.bag.chest == 0 and j.bag.crystal == 1 and j.bag.potion == 5, "开箱加药不加晶")
	_tap(KEY_1)
	_tap(KEY_ENTER)
	_tap(KEY_ENTER)
	_check(j.party[0].hp == 70, "使用回血药")
	_tap(KEY_2)
	_tap(KEY_ENTER)
	_tap(KEY_ENTER)
	_check(j.party[1].hp == 49, "使用复活药")
	_tap(KEY_3)
	_tap(KEY_ENTER)
	_check(ui.bag_panel.targeting and ui.bag_panel.slot==2 and fish.level==8,"仅 8 级的两段家族可用")
	_tap(KEY_UP)
	_tap(KEY_ENTER)
	_check(ui.comic==null and ui.bag_panel.targeting and j.bag.crystal==1,"低级目标不扣潮晶")
	_tap(KEY_DOWN)
	_tap(KEY_ENTER)
	_check(ui.comic != null and j.party[2].stage == 1 and j.bag.crystal == 0, "使用潮晶后播放演出")
	var now := Journey.new()
	now.restore(path)
	_check(now.party[2].stage == 1 and now.evolutions.is_empty() and now.bag == j.bag, "演出期间已经落盘")
	_tap(KEY_ESCAPE)
	_check(ui.comic == null and ui.mode == ui.Mode.BAG, "演出结束回背包")
	_tap(KEY_I)
	_tap(KEY_G)
	_menus("meadow")
	_tap(KEY_L)
	_menus("shore")
	_tap(KEY_L)
	_menus("forest")
	ui.explorer.player.position = Route.GARDEN
	_tap(KEY_ENTER)
	_menus("vault")
	j.vault_action("bell_a")
	ui._save()
	_check(j.error == "" and j.zone == "vault", "副本保存")
	return true


func _read() -> bool:
	if not await _open(): return false
	_check(j.zone == "vault" and j.vault.bell_a and not j.vault.bell_b, "继续遗窟")
	_check(j.positions.has_all(["town","meadow","shore","forest","vault"]) and j.positions.vault == j.feet,
			"重启保留已到达区域和遗窟脚底")
	_check(j.party.size() == 3 and j.party[2].id == "ex07" and j.party[2].stage == 1, "材料进化形态")
	_check(j.bag.chest == 0 and j.bag.crystal == 0 and j.bag.potion == 4 and j.bag.revive == 1, "重启保持物品数")
	_check(j.bag.size() == 6 and j.bag.tonic == 2 and j.bag.lure == 1, "新增物品按需存盘")
	_check(j.evolutions.is_empty() and ui.comic == null, "不重复播放")
	_menus("vault")
	var before := j.bag.duplicate()
	if "--lab" not in OS.get_cmdline_user_args():
		_tap(KEY_B)
		_check(ui.mode == ui.Mode.WALK and ui.duel == null, "普通模式隐藏练习入口")
		ui.lab_mode = true
	_tap(KEY_B)
	_tap(KEY_I)
	_tap(KEY_F)
	_check(ui.mode == ui.Mode.DUEL and ui.bag_panel == null and ui.guide == null and j.bag == before, "战斗中不能开包用药")
	return true


func _run() -> void:
	var files := [path, path+".bak", path+".tmp"]
	if mode == "--read" and not FileAccess.file_exists(path):
		printerr("没有上个进程写入的存档")
		quit(1)
		return
	if mode != "--read" and files.any(func(file): return FileAccess.file_exists(file)):
		quit(1)
		return
	if mode != "--read": _check(await _write() == true, "完成写入")
	if mode != "--write" and failures == 0: _check(await _read() == true, "完成重启")
	if current_scene != null:
		unload_current_scene()
		await process_frame
	if mode != "--write" or failures > 0:
		for file in files:
			if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	print("P6_04_TRIP checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
