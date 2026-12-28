extends SceneTree
## 不读写旅行档。--shots 时额外在独立用户目录保存 1280×720 的各面板画面。
const Journey := preload("res://core/journey.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Party := preload("res://ui/party_view.gd")
const Bag := preload("res://ui/satchel.gd")
const Guide := preload("res://ui/field_guide.gd")
var journey := Journey.new()
var errors := 0
var checks := 0
var chosen_slot := -1
var shots := "--shots" in OS.get_cmdline_user_args()


func _initialize() -> void:
	seed(2081)
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error("panels " + message)
		errors += 1


func _show(view: Control) -> void:
	root.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _capture(label: String) -> void:
	if not shots: return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.get_size()==Vector2i(1280,720),label+" size")
	_check(image.save_png("user://p8-panels/"+label+".png")==OK,label+" png")


func _key(code: Key) -> InputEventKey:
	var input := InputEventKey.new()
	input.keycode = code
	input.pressed = true
	return input


func _click(r: Rect2) -> InputEventMouseButton:
	var input := InputEventMouseButton.new()
	input.button_index = MOUSE_BUTTON_LEFT
	input.pressed = true
	input.position = r.get_center()
	return input


func _unit(id: String, level: int, stage: int) -> Dictionary:
	var u: Dictionary = Species.make(id)
	u.level = level
	u.stage = stage
	Growth.ensure(u)
	u.hp = u.max_hp
	return u


func _party() -> void:
	var view := Party.new()
	_show(view)
	view.browse(journey)
	await _capture("party-start")
	view.handle_input(_click(view.BOX))
	_check(view.box_mode and view._group().is_empty(),"empty storage")
	await _capture("empty")
	view.handle_input(_key(KEY_TAB))
	for id in ["ex18","reed","crag","ray"]:
		journey.party.append(_unit(id,9,2))
	for id in ["ex10","ex07","lamp","oat","spark","ex01","ex11"]:
		journey.storage.append(_unit(id,1 if id=="ex11" else 2,0))
	journey.party[2].xp = 39
	journey.party[3].hp = 0
	journey.party[4].hp = 31
	view.handle_input(_click(view._row(2)))
	_check(view.index==2,"select third party member")
	await _capture("party")
	view.handle_input(_click(view.DETAILS))
	var details = view.detail
	_check(details != null and details.unit.id=="ex18","growth details")
	await _capture("growth")
	var hp_row: Rect2 = details._stat_box(0)
	details.handle(_click(Rect2(hp_row.end.x-66,hp_row.position.y,60,hp_row.size.y)))
	_check(details.unit.points[0]==1,"spend")
	details.handle(_key(KEY_R))
	_check(details.unit.points[0]==0,"refund")
	details.handle(_click(details.MOVES))
	details.handle(_click(details._slot_box(3)))
	details.handle(_click(details._skill_box(Growth.SIGNATURE_INDEX)))
	_check(not details.training and details.pick==Growth.SIGNATURE_INDEX,"select signature")
	await _capture("moves")
	details.handle(_click(details.EQUIP))
	_check(details.unit.moves[3]==Growth.SIGNATURE_INDEX,"equip signature")
	details.handle(_key(KEY_ESCAPE))
	view.handle_input(_key(KEY_TAB))
	_check(view.box_mode and view.index==0,"storage")
	await _capture("storage")
	view.handle_input(_click(view.NEXT))
	_check(view.index==6,"next storage page")
	view.handle_input(_key(KEY_ENTER))
	_check(view.exchange==6 and not view.box_mode,"start swap")
	await _capture("swap")
	view.handle_input(_key(KEY_ESCAPE))
	_check(view.box_mode and view.index==6,"cancel swap restores slot")
	view.handle_input(_click(view.PRIMARY))
	view.handle_input(_key(KEY_2))
	view.handle_input(_click(view.PRIMARY))
	_check(journey.party[1].id=="ex11" and journey.storage[6].id=="tide","complete swap")
	view.handle_input(_key(KEY_I))
	view.detail.handle(_key(KEY_ENTER))
	_check(view.detail.tip.contains("暂无") and view.detail.unit.points[0]==0,"no free points")
	await _capture("no-points")
	view.detail.handle(_key(KEY_TAB))
	view.detail.handle(_click(view.detail._skill_box(Growth.SIGNATURE_INDEX)))
	view.detail.handle(_key(KEY_ENTER))
	_check(view.detail.tip.contains("解锁"),"locked signature")
	await _capture("locked")
	view.free()


func _bag() -> void:
	var bag := Bag.new()
	bag.journey = journey
	_show(bag)
	bag.set_process(false)
	await _capture("bag")
	bag.handle(_click(bag._cell(1)))
	bag.handle(_key(KEY_ENTER))
	_check(bag.targeting and bag.slot==3,"revive targets")
	await _capture("revive")
	bag.handle(_click(bag.APPLY))
	_check(journey.party[3].hp>0 and journey.bag.revive==0,"revive")
	bag.handle(_key(KEY_3))
	bag.handle(_key(KEY_ENTER))
	_check(not bag.targeting and not bag.note.is_empty(),"empty item")
	await _capture("shortage")
	bag.handle(_key(KEY_4))
	bag.handle(_click(bag.APPLY))
	_check(journey.bag.crystal==0 and journey.bag.chest==0 and journey.bag.revive==1,"medicine only")
	await _capture("chest")
	journey.bag.crystal=1
	journey.party[5]=_unit("ray",4,0)
	bag.handle(_key(KEY_3))
	bag.handle(_click(bag.APPLY))
	await _capture("crystal")
	bag.handle(_key(KEY_ESCAPE))
	_check(not bag.targeting,"cancel bag target")
	bag.handle(_click(bag._cell(0)))
	bag.handle(_click(bag._row(4)))
	_check(journey.party[4].hp==81,"heal by clicking unit")
	bag.free()


func _guide() -> void:
	var guide := Guide.new()
	_show(guide)
	journey.discover("ex50")
	guide.browse(journey)
	guide.handle_input(_click(guide.PREV))
	_check(guide.page==Guide.STARTS.size()-1,"last page wraps")
	guide._select(Guide.STARTS[3])
	guide.handle_input(_click(guide._card(1)))
	_check(guide.unit.id=="ex18" and not guide.skills.is_empty(),"forest page")
	await _capture("guide")
	guide.handle_input(_click(guide._form_box(2)))
	_check(guide.stage==2,"view final form")
	await _capture("evolved")
	guide.handle_input(_click(guide._chip(2)))
	_check(guide.skill==2,"choose move")
	guide.handle_input(_key(KEY_UP))
	guide.handle_input(_key(KEY_E))
	guide.handle_input(_key(KEY_E))
	guide.handle_input(_key(KEY_3))
	_check(guide.skills.is_empty() and not guide.seen.has(guide.unit.id),"unknown entry")
	await _capture("unknown")
	guide.handle_input(_click(guide.TABLE))
	guide.handle_input(_click(guide._cell(0,2)))
	_check(guide.chart and guide.attack==0 and guide.defense==2,"fire vs wood")
	await _capture("chart")
	guide.handle_input(_key(KEY_RIGHT))
	_check(guide.defense==3,"move on chart")
	guide.handle_input(_key(KEY_TAB))
	_check(not guide.chart,"return from chart")
	guide.free()


func _battle_switch() -> void:
	var view := Party.new()
	_show(view)
	var team := journey.party.duplicate(true)
	for u in team: u.ep=3
	view.switch_in(team,0)
	view.chosen.connect(func(i: int): chosen_slot=i)
	await _capture("battle-switch")
	view.handle_input(_key(KEY_3))
	_check(chosen_slot==2 and view.active==0,"battle switch")
	view.free()


func _run() -> void:
	if shots:
		if DisplayServer.get_name() == "headless":
			push_error("面板截图需要图形渲染器。无窗口测试请省略 --shots。")
			quit(1)
			return
		var out := ProjectSettings.globalize_path("user://p8-panels")
		print("panels ",out)
		_check(DirAccess.make_dir_recursive_absolute(out)==OK,"output directory")
	await _party()
	await _bag()
	await _guide()
	await _battle_switch()
	print("P8 panels checks=%d errors=%d" % [checks,errors])
	quit(int(errors>0))
