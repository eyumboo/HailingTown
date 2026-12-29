extends SceneTree
## 单独旅行档，验证队伍与仓库中的形态、检索、锁定和来历。-- --shots 输出实机图。
const Journey := preload("res://core/journey.gd")
const Duel := preload("res://battle/duel.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Forms := preload("res://core/forms.gd")
const Collection := preload("res://core/collection.gd")
const Dialog := preload("res://ui/collection_dialog.gd")
const Party := preload("res://ui/party_view.gd")
const Atlas := preload("res://art/tidal/atlas.gd")
const SkyLayout := preload("res://world/sky/layout.gd")
const Habitats := preload("res://core/habitats.gd")
const LEVELS := [9,10,19,20,40]
var file := "user://p20_04_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var checks := 0
var errors := 0
var changes := 0
var shots := ""
var trip := Journey.new()
var panel: Party


class RoutedParty:
	extends "res://ui/party_view.gd"
	func _input(event: InputEvent) -> void:
		handle_input(event)


func _initialize() -> void:
	if "--shots" in OS.get_cmdline_user_args():
		if DisplayServer.get_name() == "headless":
			quit(2)
			return
		shots = ProjectSettings.globalize_path("user://p20_04_shots")
		DirAccess.make_dir_recursive_absolute(shots)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	panel.handle_input(e)


func _click(rect: Rect2) -> void:
	var e := InputEventMouseButton.new()
	e.position = rect.get_center()
	e.button_index = MOUSE_BUTTON_LEFT
	for down in [true,false]:
		e.pressed = down
		panel.handle_input(e)


func _snap(label: String) -> void:
	await process_frame
	await process_frame
	if shots == "": return
	await RenderingServer.frame_post_draw
	var photo := root.get_texture().get_image()
	_check(photo and photo.get_size() == Vector2i(1280,720) and photo.save_png(shots+"/"+label+".png") == OK,"截图 "+label)


func _unit(id: String) -> Dictionary:
	var u := Species.make(id)
	u.level = 10
	Growth.ensure(u)
	u.hp = u.max_hp
	return u


func _catalog() -> void:
	_check(Habitats.IDS.size()==120 and Journey.VERSION==17 and Growth.MAX_LEVEL==40,"V17 共 120 族，等级上限 40")
	var stages := 0
	for family in Habitats.IDS:
		var count := Forms.count_for(family)
		stages += count
		var fixed: bool = family in ["sun15","sun16","sun18","sun19"]
		_check((count==1 if family in ["sun16","sun18"] else count in [2,3]) and Forms.threshold(family,0)==(0 if fixed else 10) and Forms.crystal_level(family,0)==(0 if fixed else 8)
				and Forms.threshold(family,1)==(20 if count==3 else 0) and Forms.crystal_level(family,1)==(18 if count==3 else 0)
				and Forms.threshold(family,count-1)==0 and Forms.crystal_level(family,count-1)==0,"进化与潮晶等级 "+family)
	_check(stages==344,"全族共 344 阶段")
	var families := []
	for n in range(1,11): families.append("bay%02d" % n)
	for n in range(1,21): families.append("sky%02d" % n)
	for n in range(1,13): families.append("bud%02d" % n)
	for id: String in families:
		_check(Forms.count_for(id)==3,"遗湾、浮空与腹地家族三阶段 "+id)
		for step in 3:
			var f := Dialog.Catalog.get_form(id,step)
			var label := "%s 第 %d 阶段" % [id,step+1]
			_check(not f.is_empty() and f.rare == Atlas.texture(id,step,true) and f.normal == Atlas.texture(id,step)
					and f.rare!=f.normal and not f.rare.region.intersects(f.normal.region),"两图 "+label)
			for rare in [false,true]:
				var tex := Atlas.texture(id,step,rare)
				var eye := Atlas.eye(id,step,rare)
				var variant_label := label+(" 珍稀" if rare else " 普通")
				_check(tex and tex.filter_clip and tex.get_width()>100 and Atlas.left(id,step,rare),"原画 "+variant_label)
				_check(tex and Rect2(0,0,1,1).has_point(eye) and tex.get_image().get_pixelv(Vector2i(tex.get_size()*eye)).a > 0.45,"眼位 "+variant_label)
	for zone in Journey.ZONES+["grove","grotto"]:
		var place := Collection.capture_place(zone)
		var desert = preload("res://world/amber/layout.gd").NAMES
		if zone in desert: _check(place==desert[zone],"沙海地图名 "+zone)
		_check(place!="未记录" and (zone not in SkyLayout.NAMES or place==SkyLayout.NAMES[zone]),"地名 "+zone)


func _sky_capture() -> bool:
	# 保留原有 8 格遗湾仓库用例，另用满队隔离档验证新世界的普通和珍稀捕获结算。
	var j := Journey.new()
	j.restore(file+".sky")
	for id in ["ex26","ray","ex38","ex50"]: j.party.append(_unit(id))
	j.collect_evolutions()
	for i in 20:
		var id := "sky%02d" % (i+1)
		var level: int = LEVELS[i%LEVELS.size()]
		var stage := 0 if level<10 else (1 if level<20 else 2)
		j.travel_to(Habitats.zone(id))
		_check(j.zone in SkyLayout.NESTS and SkyLayout.NESTS[j.zone].has(id),"捕获地图与巢位一致 "+id)
		for rare in [false,true]:
			var duel := Duel.new()
			duel.start_wild(j.party,id,level,rare)
			var state := duel.snapshot()
			state.outcome = "caught"
			if not j.finish(state,j.zone).contains("仓库"): return false
			var unit: Dictionary = j.storage.back()
			_check(unit.id==id and unit.level==level and unit.stage==stage and unit.name==Forms.title(id,stage)
					and unit.captured.zone==j.zone and unit.captured.level==level and unit.captured.date==Time.get_date_string_from_system(),
					"浮空伙伴来历与形态 "+id)
			_check(unit.get("rare",false)==rare and unit.get("favorite",false)==rare and unit.get("locked",false)==rare
					and j.hunt.caught.get(id,-1)==(stage if rare else -1),"普通与珍稀独立 "+id)
	j.travel_to("town")
	if not j.save(): return false
	var restored := Journey.new()
	restored.restore(j.file_path)
	if not restored.loaded or restored.storage.size()!=40: return false
	_check(restored.hunt.caught.size()==20 and restored.zone=="town","带回海铃镇仍收录 20 个珍稀家族")
	for i in 40:
		var saved: Dictionary = restored.storage[i]
		var source: Dictionary = j.storage[i]
		_check(saved.id==source.id and saved.captured==source.captured and saved.stage==source.stage
				and saved.get("rare",false)==(i%2==1) and saved.get("locked",false)==(i%2==1)
				and saved.get("favorite",false)==(i%2==1) and saved.moves==source.moves and saved.points==source.points,
				"跨区重读第 %d 只"%(i+1))
	return true


func _capture() -> void:
	trip.restore(file)
	for id in ["ex26","ray","ex38","ex50"]: trip.party.append(_unit(id))
	trip.zone = "coral"
	for rare in [true,false]:
		var duel := Duel.new()
		duel.start_wild(trip.party,"bay01",11,rare)
		var s := duel.snapshot()
		s.outcome = "caught"
		_check(trip.finish(s,"coral").contains("仓库"),"战后进入仓库")
		var u: Dictionary = trip.storage.back()
		_check(u.get("favorite",false)==rare and u.get("locked",false)==rare,"仅珍稀自动收藏并锁定")
		_check(u.captured.zone=="coral" and u.captured.level==11 and u.captured.date==Time.get_date_string_from_system(),"捕获来历")
		_check(u.stage==1 and u.name==Forms.title("bay01",1),"11 级伙伴保留中间形态")
	for id in ["bay03","bay04","bay06","bay07","bay10","ex50"]:
		trip.storage.append(_unit(id))
	trip.storage[0].nickname = "岛风Pxf"
	trip.collect_evolutions()
	trip.evolutions.clear()
	trip.hunt.record(trip.storage[0])
	_check(trip.save(),"写入独立测试档")
	var restored := Journey.new()
	restored.restore(file)
	_check(restored.loaded and restored.storage.size()==8 and restored.storage[0].locked and restored.storage[0].captured==trip.storage[0].captured,"恢复锁定和原始来历")


func _search(text: String, accept := true) -> void:
	_key(KEY_SLASH)
	panel.dialog.edit.text = text
	_key(KEY_ENTER if accept else KEY_ESCAPE)


func _workflows() -> bool:
	var target: Dictionary = trip.storage[0]
	var normal: Dictionary = trip.storage[1]
	panel = RoutedParty.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.browse(trip)
	panel.changed.connect(func(): changes+=1)
	_key(KEY_TAB)
	await _snap("storage")
	_check(panel.visible_slots.size()==8,"全部")
	_key(KEY_M)
	_check(panel.visible_slots.size()==7 and 0 not in panel.visible_slots,"普通")
	_click(Party.FILTER_FORM)
	_check(panel.visible_slots==[0],"珍稀")
	_click(Party.FAVORITE)
	_check(target.favorite and target.locked and changes==0 and panel.note.contains("锁定"),"不误取消收藏")
	await _snap("locked")
	_click(Party.APPEARANCE)
	_check(panel.dialog.revealed and panel.dialog.form.rare!=panel.dialog.form.normal and panel.dialog.unit.captured==target.captured,"珍稀与普通形态并列")
	await _snap("appearance")
	_key(KEY_Y)
	_key(KEY_K)
	_check(target.favorite and not target.locked and changes==1,"解锁保留收藏")
	_key(KEY_F)
	_check(not target.favorite and changes==2,"手动取消收藏")
	_check(trip.save(),"保存解锁")
	var restored := Journey.new()
	restored.restore(file)
	_check(restored.loaded and not restored.storage[0].favorite and not restored.storage[0].locked,"重读后不自动加锁")
	_click(Party.LOCK)
	_check(target.favorite and target.locked and not normal.get("favorite",false),"重新锁定只选中的个体")
	_key(KEY_V)
	_key(KEY_U)
	_click(Party.SEARCH)
	_check(panel.dialog.kind==Dialog.Kind.SEARCH and panel.dialog.edit.has_focus(),"鼠标搜索")
	panel.dialog.edit.text = "岛风"
	await _snap("search")
	_key(KEY_ENTER)
	_check(panel.visible_slots==[0] and panel.catalog.query=="岛风","叠加收藏、重复、珍稀、昵称搜索")
	_key(KEY_G)
	_check(panel.dialog.draft.query=="岛风" and panel.dialog.draft.appearance==2,"筛选草稿继承")
	await _snap("filters")
	_key(KEY_ENTER)
	_check(panel.visible_slots==[0],"确认筛选")
	_search("无结果")
	_check(panel.visible_slots.is_empty(),"搜索无结果")
	_key(KEY_Y)
	_key(KEY_K)
	_check(panel.dialog==null and target.locked,"无结果禁止误操作")
	_search("炭喙雏")
	_check(panel.visible_slots==[0],"零结果可继续按初形原名找回进化伙伴")
	_search("别的",false)
	_check(panel.catalog.query=="炭喙雏","取消搜索")
	_search(" pXf ")
	_check(panel.visible_slots==[0],"昵称大小写与去空格")
	_key(KEY_Z)
	_check(panel.catalog.query=="" and panel.catalog.appearance==0 and panel.visible_slots.size()==8,"重置")
	_search("焙阳海鹦")
	_check(panel.visible_slots==[0,1],"同族不同个体")
	_key(KEY_2)
	_key(KEY_Y)
	_check(panel.dialog.revealed and panel.dialog.unit==normal,"普通伙伴展示已获得的同阶段珍稀")
	_click(Dialog.COMPARE_BACK)
	_key(KEY_Z)
	_key(KEY_3)
	var before := trip.hunt.pack()
	_key(KEY_Y)
	_check(not panel.dialog.revealed and before==trip.hunt.pack(),"未知珍稀沿用图鉴剪影且只读")
	await _snap("silhouette")
	_key(KEY_ESCAPE)
	_key(KEY_1)
	for code in [KEY_SLASH,KEY_P,KEY_X,KEY_F,KEY_ENTER]:
		var event := InputEventKey.new()
		event.keycode = code
		if code!=KEY_ENTER: event.unicode = code+32 if code!=KEY_SLASH else code
		event.pressed = true
		root.push_input(event,true)
		event.pressed = false
		root.push_input(event,true)
		await process_frame
	_check(panel.catalog.query=="pxf" and panel.visible_slots==[0] and target.locked,"真实键入不误触快捷键")
	_key(KEY_N)
	panel.dialog.edit.text = "新昵称"
	_key(KEY_ENTER)
	_check(panel.visible_slots.is_empty(),"昵称修改立即刷新过滤")
	_key(KEY_Z)
	_key(KEY_ENTER)
	_key(KEY_2)
	_key(KEY_ENTER)
	_check(is_same(trip.party[1],target) and target.locked,"锁定伙伴仍能换队员")
	_key(KEY_X)
	_check(is_same(trip.storage.back(),target) and target.locked,"锁定伙伴可存入")
	_key(KEY_TAB)
	_search("新昵称")
	_key(KEY_ENTER)
	_check(is_same(trip.party.back(),target) and target.locked and target.captured.level==11,"锁定伙伴可取出，来历保留")
	await _snap("party")
	panel.free()
	return true


func _run() -> void:
	_catalog()
	_check(_sky_capture(),"浮空二十族双外观捕获与重读")
	_capture()
	_check(await _workflows()==true,"完成输入流程")
	for suffix in ["",".tmp",".bak",".sky",".sky.tmp",".sky.bak"]:
		if FileAccess.file_exists(file+suffix): DirAccess.remove_absolute(file+suffix)
	if shots: print("shots ",shots)
	print("P20_04 checks=%d errors=%d" % [checks,errors])
	quit(1 if errors else 0)
