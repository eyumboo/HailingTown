extends SceneTree
## 只用隔离的、每次新建的旅程文件。-- --shots 另存实机构图。
const Slots = preload("res://core/save_slots.gd")
const SlotView = preload("res://ui/save_slots.gd")
const Journey = preload("res://core/journey.gd")
var checks := 0
var errors := 0
var base := "user://p21-04-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var panel: SlotView
var chosen := []
var closed := 0
var shots := ""


func _initialize() -> void:
	root.set_meta("journey_file",base)
	if "--shots" in OS.get_cmdline_user_args():
		if DisplayServer.get_name()=="headless":
			quit(2)
			return
		shots = ProjectSettings.globalize_path("user://p21_04_shots")
		DirAccess.make_dir_recursive_absolute(shots)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	printerr("FAIL ",label)


func _disk(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func _fixture(path: String, text: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _read(path: String) -> Journey:
	var trip := Journey.new()
	trip.restore(path)
	return trip


func _paths() -> void:
	_check(Slots.active_slot(base)==1 and Slots.active_path(base)==base,"未有偏好沿用旧路径")
	_check(Slots.active_path("")=="" and Slots.index_of("",base)==0 and Slots.path_for(2,"")=="","空测试路径不得派生任何存档")
	_check(Slots.path_for(0,base)=="" and Slots.path_for(4,base)=="" and Slots.index_of(base+".bak",base)==0,"越界与备份路径")
	for i in range(1,4):
		var path := Slots.path_for(i,base)
		_check(Slots.index_of(path,base)==i and not FileAccess.file_exists(path),"槽号反查 %d"%i)
		var j := _read(path)
		var book := Slots.new()
		_check(book.bind(j,base,false,false) and book.current==i and book.overview(i).state=="empty","空槽概况 %d"%i)
		_check(book.choose(i) and Slots.active_slot(base)==i and not FileAccess.file_exists(path),"选空槽不提前写入 %d"%i)
		_check(not book.backup(i) and not FileAccess.file_exists(path+Slots.MANUAL),"空槽不能备份 %d"%i)
		j.coins = 100*i
		j.hero = "c2" if i==2 else "a1"
		j.travel_to(["town","shore","skytemple"][i-1])
		j.feet = Vector2(123,432+i)
		_check(j.save() and book.backup(i) and _disk(path)==_disk(path+Slots.MANUAL),"独立写及备份 %d"%i)
		j.coins += i
		_check(j.save() and _disk(path+Slots.AUTO)==_disk(path+Slots.MANUAL),"自动轮换不换手动 %d"%i)
	var book := Slots.new()
	_check(book.bind(_read(Slots.active_path(base)),base,false,false) and book.current==3,"新对象记住三号槽")
	for i in range(1,4):
		var info := book.overview(i)
		_check(info.state=="saved" and info.coins==101*i and info.zone==["town","shore","skytemple"][i-1]
				and info.party==2 and info.hero==("c2" if i==2 else "a1"),"概况不串槽 %d"%i)
	_check(not book.choose(0) and not book.choose(4) and book.overview(0).is_empty(),"拒绝无效槽")
	for value in ["","0","4","2.5","bad","2\n3"]:
		_fixture(base+".slot",value)
		_check(Slots.active_path(base)==base,"非法偏好回退一号 "+value)
	_check(book.choose(2) and Slots.active_path(base)==Slots.path_for(2,base),"修复偏好并切槽")


func _guards() -> void:
	var book := Slots.new()
	var path := Slots.active_path(base)
	var copy := _disk(path+Slots.MANUAL)
	var j := _read(path)
	for disabled in [[j,base,true],[_read(""),base,false],[j,"",false],[_read(base+".foreign"),base,false]]:
		for walking in [false,true]:
			_check(not book.bind(disabled[0],disabled[1],walking,disabled[2]),"临时或路径不符禁止绑定")
			_check(book.overview(2).is_empty() and book.snapshots(2).is_empty() and not book.prepare_backup(2)
					and not book.choose(1) and not book.prepare_restore(2,Slots.MANUAL) and not book.confirm_restore(),"无读取或操作入口")
	_check(book.bind(j,base,true,false) and book.overview(2).coins==202 and book.current==2,"走动只读当前槽")
	_check(book.overview(1).is_empty() and book.snapshots(3).is_empty() and book.snapshots(2).size()==1
			and not book.prepare_backup(1) and not book.choose(2) and not book.prepare_restore(2,Slots.MANUAL),"走动不切槽、不恢复")
	j.error = "模拟自动保存失败"
	_check(not book.prepare_backup(2) and _disk(path+Slots.MANUAL)==copy,"走动保存失败不备份旧进度")
	j.error = ""
	_check(not book.backup(2) and _disk(path+Slots.MANUAL)==copy,"未经确认不替换手动备份")
	_check(book.prepare_backup(2) and not book.confirm_restore() and not book.confirm_backup(),"确认类别互斥，不能复用")
	_check(book.prepare_backup(2),"准备替换手动备份")
	_fixture(path+Slots.MANUAL,_disk(base))
	_check(not book.confirm_backup() and _disk(path+Slots.MANUAL)==_disk(base),"确认期间备份变化不覆盖")
	_fixture(path+Slots.MANUAL,copy)
	_check(book.prepare_backup(2),"准备备份后切换临时副本")
	j.file_path = ""
	_check(not book.confirm_backup() and not book.choose(1) and Slots.active_path(base)==path,"绑定后进入测试副本也禁写")


func _restore() -> void:
	var book := Slots.new()
	var path := Slots.path_for(3,base)
	var original := _disk(path)
	var manual := _disk(path+Slots.MANUAL)
	var other := _disk(base)
	var other_two := _disk(Slots.path_for(2,base))
	_check(book.bind(_read(Slots.active_path(base)),base,false,false),"选角绑定")
	for suffix in ["",base,base+Slots.MANUAL,".slot2.manual",".p999.bak","../other"]:
		_check(not book.prepare_restore(3,suffix) and not book.confirm_restore(),"拒绝未列出来源 "+suffix)
	_check(book.prepare_restore(3,Slots.MANUAL) and _disk(path)==original and Slots.active_slot(base)==2,"预览不写文件")
	book.cancel()
	_check(not book.confirm_restore() and _disk(path)==original,"取消后不能提交")
	_check(book.prepare_restore(3,Slots.MANUAL),"待确认时原件有效")
	_fixture(path,other)
	_check(not book.confirm_restore() and _disk(path)==other and Slots.active_slot(base)==2,"待确认期间主档变化拒绝恢复")
	_fixture(path,original)
	_check(book.prepare_restore(3,Slots.MANUAL),"准备再次恢复")
	_fixture(path+Slots.MANUAL,other_two)
	_check(not book.confirm_restore() and _disk(path)==original,"来源换成另一份有效备份也拒绝")
	_fixture(path+Slots.MANUAL,manual)
	_check(book.prepare_restore(3,Slots.MANUAL) and book.confirm_restore() and not book.confirm_restore(),"每次确认只消费一次")
	_check(_disk(path)==manual and _disk(path+Slots.BEFORE)==original and _disk(path+Slots.AUTO)==manual
			and Slots.active_slot(base)==3 and _read(path).coins==300,"完整恢复并保留恢复前主档")
	_check(book.bind(_read(path),base,false,false) and book.prepare_restore(3,Slots.BEFORE)
			and book.confirm_restore() and _disk(path)==original and _disk(path+Slots.BEFORE)==manual,"从恢复制档撤回")
	_check(_disk(base)==other and _disk(Slots.path_for(2,base))==other_two,"另两槽完全不变")
	_fixture(path+Slots.MANUAL,"{broken")
	_fixture(path+Slots.MANUAL+Slots.AUTO,manual)
	_check(book.snapshots(3)[0].state=="damaged" and not book.prepare_restore(3,Slots.MANUAL),
			"损坏来源不借用旁边的自动档")
	_fixture(path+Slots.MANUAL,manual)
	_fixture(path,"not-json")
	_check(book.overview(3).state=="fallback" and book.overview(3).coins==300 and not book.prepare_backup(3),"损坏主档显示自动备用且不污染手动档")
	_check(book.prepare_restore(3,Slots.AUTO) and book.confirm_restore() and _disk(path)==manual
			and _disk(path+".damaged")=="not-json" and _disk(path+Slots.AUTO)==manual,"自动档恢复，损坏原件留存")
	_fixture(path,"{")
	_fixture(path+Slots.AUTO,"{")
	var broken := _read(path)
	_check(not broken.loaded and broken.file_path.is_empty() and not book.bind(broken,base,true,false),"双损坏禁在旅途中处理")
	_check(book.bind(broken,base,false,false) and book.overview(3).state=="damaged" and not book.choose(3),
			"双损坏不当空槽，可在选角救档")
	_check(book.prepare_restore(3,Slots.MANUAL) and book.confirm_restore() and _read(path).coins==300
			and _disk(path+".damaged1")=="{" and _disk(path+".damaged")=="not-json","第二次损坏另留原件")
	var missing := base+".missing"
	_fixture(missing+Slots.MANUAL,original)
	_check(book.bind(_read(missing),missing,false,false) and book.prepare_restore(1,Slots.MANUAL)
			and book.confirm_restore() and _disk(missing)==original,"主档缺失可从手动档恢复")


func _write_failures() -> void:
	# 用测试目录占住临时文件名，模拟不可写。核对三处原件和槽位偏好。
	var original := _disk(base)
	var manual := _disk(Slots.path_for(2,base))
	var undo := _disk(Slots.path_for(3,base))
	for suffix: String in [".manual.writing",".writing",".before.writing",".slot.writing"]:
		var file := base+".blocked"+suffix
		var other := Slots.path_for(2,file)
		_fixture(other,original)
		_fixture(other+Slots.MANUAL,manual)
		_fixture(other+Slots.BEFORE,undo)
		var blocked := (file if suffix==".slot.writing" else other)+suffix
		_check(DirAccess.make_dir_absolute(blocked)==OK,"占用临时路径 "+suffix)
		var book := Slots.new()
		_check(book.bind(_read(file),file,false,false),"为不可写环境绑定独立槽")
		if suffix==".manual.writing":
			_check(book.prepare_backup(2) and not book.confirm_backup(),"无法写入时不替换手动备份")
		else:
			_check(book.prepare_restore(2,Slots.MANUAL) and not book.confirm_restore(),"无法写入时不恢复 "+suffix)
		_check(_disk(other)==original and _disk(other+Slots.MANUAL)==manual and _disk(other+Slots.BEFORE)==undo
				and Slots.active_slot(file)==1,"失败后所有副本与当前槽不变 "+suffix)


func _full_collection() -> void:
	var file := base+".collection"
	var path := Slots.path_for(3,file)
	var view := Slots.new()
	var trip := _read(path)
	trip.travel_to("skycity")
	trip.marks.bay_portal = true
	for id in Journey.Species.WILD:
		var unit := Journey.Species.make(id)
		unit.rare = true
		unit.favorite = true
		unit.locked = true
		unit.level = 40
		unit.captured = {"zone":trip.Hunt.Habitats.zone(id),"level":18,"date":"2026-12-28"}
		Journey.Growth.ensure(unit)
		Journey.Growth.auto_spend(unit)
		if id=="sky20": trip.party.push_front(unit)
		else: trip.storage.append(unit)
	_check(trip.save_preset(2) and trip.save() and view.bind(trip,file,true,false) and view.backup(3),"新世界满级收藏存入第三槽")
	var info := view.overview(3)
	_check(info.caught==120 and info.rare==120 and info.level==40 and info.zone=="skycity"
			and info.party==3 and info.storage==119,"满级收藏与槽位概况")
	var back := _read(path+Slots.MANUAL)
	_check(back.loaded and back.hunt.caught.size()==120 and back.party[0].id=="sky20"
			and is_same(back.presets[2][0],back.party[0]),"第三槽手动档可直接读回，保留预设引用")
	for member in back.party+back.storage:
		if not (member.id.begins_with("sky") or member.id.begins_with("bud")): continue
		_check(member.rare and member.locked and member.favorite and member.stage==2 and member.level==40
				and member.captured.zone==trip.Hunt.Habitats.zone(member.id) and back.hunt.caught[member.id]==2,
				"新族珍稀持久化 "+member.id)
	var coins := trip.coins
	trip.travel_to("port")
	_check(trip.save() and trip.coins==coins and view.overview(3).zone=="port"
			and view.snapshots(3)[0].zone=="skycity","跨世界只轮换自动档，不重发收藏奖励")
	_check(not FileAccess.file_exists(file) and not FileAccess.file_exists(Slots.path_for(2,file)),"另外两槽仍空")


func _key(code: Key, echo := false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	e.echo = echo
	panel.handle(e)


func _click(box: Rect2, button := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.position = box.get_center()
	e.button_index = button
	for pressed in [true,false]:
		e.pressed = pressed
		panel.handle(e)


func _snap(label: String) -> void:
	await process_frame
	await process_frame
	if shots.is_empty(): return
	await RenderingServer.frame_post_draw
	var photo := root.get_texture().get_image()
	_check(photo and photo.get_size()==Vector2i(1280,720) and photo.save_png(shots+"/"+label+".png")==OK,"截图 "+label)


func _ui() -> void:
	var path := base+".panel"
	root.set_meta("journey_file",path)
	panel = SlotView.new()
	root.add_child(panel)
	panel.chosen.connect(func(i,p): chosen.append([i,p]))
	panel.closed.connect(func(): closed+=1)
	var first := _read(path)
	first.hero = "c2"
	first.travel_to("sanctum")
	first.marks.bay_portal = true
	for id in ["ex10","ex01","ex03","bay10","reed","ray","oat","spark","ex26","lamp"]:
		var u := Journey.Species.make(id)
		u.level = 27
		u.rare = true
		Journey.Growth.ensure(u)
		if first.party.size()<6: first.party.append(u)
		else: first.storage.append(u)
	_check(first.save(),"演示第一槽旧世界")
	var other := Slots.path_for(2,path)
	var second := _read(other)
	second.travel_to("hangar")
	_check(second.save(),"第二槽有独立进度")
	panel.browse(first)
	_check(panel.enabled and panel.cards.size()==3 and panel.slot==1 and panel.entries.is_empty(),"打开三槽")
	_key(KEY_B)
	_check(_disk(path+Slots.MANUAL)==_disk(path) and panel.entries.size()==1,"首次按 B 备份")
	var old := _disk(path)
	first.travel_to("skytemple")
	first.coins += 665
	_check(first.save(),"更新主档")
	var recent := _disk(path)
	panel.browse(first)
	await _snap("slots")
	_key(KEY_LEFT)
	_check(panel.slot==3 and panel.cards[3].state=="empty","左键循环至空槽")
	_click(panel.slot_box(2))
	_check(panel.slot==2,"鼠标选择")
	_key(KEY_1)
	_key(KEY_E)
	_check(panel.entries[panel.page].suffix==Slots.AUTO,"翻到自动备份")
	_click(SlotView.PREV)
	_check(panel.entries[panel.page].suffix==Slots.MANUAL,"鼠标返回手动备份")
	_key(KEY_R,true)
	_check(panel.dialog.is_empty(),"按键重复不触发")
	_fixture(path+Slots.MANUAL,_disk(other))
	_key(KEY_R)
	_check(panel.dialog.is_empty() and panel.entries[0].zone=="hangar" and _disk(path)==recent,"列表期间备份变更，先刷新概况")
	_fixture(path+Slots.MANUAL,old)
	_key(KEY_R)
	_check(panel.dialog.is_empty() and panel.entries[0].zone=="sanctum","恢复前重新核对来源")
	_click(SlotView.RESTORE)
	_check(panel.dialog=="restore" and not panel.affirmative,"恢复二次确认默认取消")
	await _snap("confirm")
	_key(KEY_LEFT)
	_key(KEY_ENTER)
	_check(panel.dialog.is_empty() and _disk(path)==recent and chosen.is_empty(),"直接回车取消")
	_key(KEY_R)
	_key(KEY_RIGHT)
	_key(KEY_ESCAPE)
	_check(panel.dialog.is_empty() and closed==0 and _disk(path)==recent,"弹窗退出不关闭管理页")
	_key(KEY_R)
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	_check(chosen==[[1,path]] and closed==0 and _disk(path)==old and _disk(path+Slots.BEFORE)==recent,"确认后仅发一次 chosen")
	first = _read(path)
	panel.browse(first)
	_click(SlotView.NEXT)
	_check(panel.entries[panel.page].suffix==Slots.BEFORE,"可见撤回点")
	_click(SlotView.RESTORE)
	_click(SlotView.YES)
	_check(chosen.size()==2 and _disk(path)==recent,"鼠标撤回恢复")
	first = _read(path)
	panel.browse(first,true,false)
	_check(panel.cards.keys()==[1] and panel.entries.size()==1,"走动不展示其他槽")
	await _snap("walk")
	for k in [KEY_RIGHT,KEY_2,KEY_E,KEY_R,KEY_ENTER]: _key(k)
	_click(SlotView.RESTORE)
	_check(panel.slot==1 and chosen.size()==2 and panel.dialog.is_empty(),"走动场景屏蔽切换恢复")
	_click(SlotView.WALK_COPY)
	_check(panel.dialog=="backup" and _disk(path+Slots.MANUAL)==old,"替换前确认")
	await _snap("overwrite")
	_click(SlotView.NO)
	_check(panel.dialog.is_empty() and _disk(path+Slots.MANUAL)==old,"取消替换")
	_key(KEY_B)
	_click(SlotView.YES)
	_check(_disk(path+Slots.MANUAL)==recent and _disk(path)==recent and _disk(path+Slots.AUTO)==old,"走动仅写当前手动备份")
	_click(SlotView.EXIT)
	_key(KEY_ESCAPE)
	_check(closed==1 and chosen.size()==2,"关闭仅一次")
	panel.browse(first,false,true)
	for k in [KEY_B,KEY_R,KEY_2,KEY_ENTER]: _key(k)
	_check(not panel.enabled and panel.cards.is_empty() and chosen.size()==2 and Slots.active_slot(path)==1,"测试副本禁止读写")
	_click(SlotView.EXIT)
	panel.browse(first)
	_key(KEY_3)
	_click(SlotView.USE)
	_check(chosen.back()==[3,Slots.path_for(3,path)] and Slots.active_slot(path)==3 and not FileAccess.file_exists(Slots.active_path(path)),
			"空槽选择回到标题，暂不建主档")
	panel.browse(_read(Slots.active_path(path)))
	_key(KEY_2)
	_key(KEY_ENTER)
	_check(chosen.back()==[2,other] and Slots.active_path(path)==other and _read(other).zone=="hangar","键盘切至已有存档")
	_fixture(other,"{")
	panel.browse(_read(other))
	_check(panel.enabled and panel.cards[2].state=="damaged","损坏仍展示救援入口")
	await _snap("damaged")
	_key(KEY_ENTER)
	_check(chosen.size()==4 and _disk(other)=="{","不能通过选用覆盖坏档")
	_click(SlotView.EXIT,MOUSE_BUTTON_RIGHT)
	_check(closed==3,"右键返回")
	panel.queue_free()
	await process_frame


func _run() -> void:
	_paths()
	_guards()
	_restore()
	_write_failures()
	_full_collection()
	await _ui()
	print("P21_04 checks=%d errors=%d" % [checks,errors])
	if shots: print("shots ",shots)
	quit(1 if errors else 0)
