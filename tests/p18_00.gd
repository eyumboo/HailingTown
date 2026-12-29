extends SceneTree
## 真实入口、普通版与珍稀版纹理隔离、全阶段映射。--shots 导出验收画面，--film 演示操作。
const Catalog := preload("res://art/rare/catalog.gd")
const Forms := preload("res://core/forms.gd")
const Habitats := preload("res://core/habitats.gd")
const Species := preload("res://battle/species.gd")
const PerformanceArt := preload("res://art/rare/performance.gd")
const Locks := {"ember":"01A","tide":"02A","ex26":"03B","ex44":"04B","ex50":"05B"}
var path := "user://rare-p18-%d-%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
var ui
var checks := 0
var errors := 0
var film := "--film" in OS.get_cmdline_user_args()
var shots := "--shots" in OS.get_cmdline_user_args()
var out := ""


func _initialize() -> void:
	root.set_meta("journey_file",path)
	root.set_meta("review_file","")
	root.set_meta("rare_review_file",path+".cfg")
	root.set_meta("audio_file","")
	out = ProjectSettings.globalize_path("res://../build").simplify_path() if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().get_base_dir()
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks+=1
	if not ok:
		errors+=1
		push_error("p18 " + reason)


func _key(key: Key) -> void:
	for down in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.pressed = down
		root.push_input(ev,true)


func _click(pos: Vector2) -> void:
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = pos
		root.push_input(ev,true)


func _assets() -> void:
	var seen := {}
	var stages := 0
	var middle := 0
	var grades := {"A":0,"S":0,"EX":0}
	var sheets := {}
	var names := {}
	_check(Catalog.ids().size()==120 and Catalog.ids().slice(0,5)==Locks.keys(),"顺序")
	for id in Catalog.ids():
		_check(id in Habitats.IDS and not seen.has(id),id)
		seen[id] = true
		for at in Forms.count_for(id):
			var row := Catalog.get_form(id,at)
			var k := "%s_%d" % [id,at]
			_check(row.ready and row.stage==at and row.name==Forms.title(id,at),k+" 标题")
			_check(row.element==Species.DATA[id][1] and not row.title.is_empty() and not row.story.is_empty(),k+" 属性与成因")
			_check(row.normal is AtlasTexture and row.rare is AtlasTexture and (row.normal.atlas!=row.rare.atlas or not row.normal.region.intersects(row.rare.region)),k+" 分离")
			var tex: AtlasTexture = row.rare
			var file := tex.atlas.resource_path
			var region := tex.region
			_check(((id.begins_with("sun") and file.begins_with("res://art/amberkin/")) or file.begins_with("res://art/rare/sheets/") or file.begins_with("res://art/tidal/") or file.begins_with("res://art/stratus/") or (id.begins_with("bud") and file.begins_with("res://art/bloom/"))) and tex.filter_clip and Rect2(Vector2.ZERO,tex.atlas.get_size()).encloses(region),k+" 取图")
			_check(region.size.x>=115 and region.size.y>=115 and Rect2(0,0,1,1).has_point(row.eye),k+" 大小与焦点")
			if not sheets.has(file): sheets[file]=[]
			for box in sheets[file]: _check(not box.intersects(region),k+" 图集互斥")
			sheets[file].append(region)
			stages+=1
			if at>0 and at<row.count-1: middle+=1
			if at==row.count-1:
				grades[row.grade]+=1
				_check(not names.has(row.title),row.title)
				names[row.title]=true
				if id in Locks: _check(file.get_file()==Locks[id]+".png",id+" 五稿")
				_check(Catalog.get_form(id,-1).rare==tex,id+" 终形")
	_check(stages==344 and middle==106 and sheets.size()==96,"106 三段、12 两段、2 单形态")
	_check(grades=={"A":92,"S":20,"EX":8},"适配档")
	_check(Catalog.get_form("missing",0).is_empty(),"不存在的物种")
	print("rare sheets=",sheets.size()," forms=",stages," grades=",grades)


func _show(seconds: float, label: String = "", phase: float=.36) -> void:
	var samples := maxi(1,roundi(seconds*30))
	var count := samples if film else 1
	for i in count:
		if ui.rare_room and ui.rare_room.mode=="play":
			ui.rare_room.elapsed = i/30.0 if film else phase*seconds
			ui.rare_room._refresh()
		await process_frame
	if shots and label!="":
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(out.path_join("rare-"+label+".png"))==OK,label)


func _demo() -> void:
	await _show(1.1,"title")
	_key(KEY_R)
	var room = ui.rare_room
	if not room:
		_check(false,"R 未进馆")
		return
	room.set_process(false)
	_check(room.form.id=="ember" and room.stage==2 and room.forms.size()==3,"初始")
	await _show(1.65,"compare")
	_key(KEY_TAB)
	await _show(1.15,"index")
	_key(KEY_ESCAPE)
	for entry in [["ember","ultimate"],["tide","signature"],["ex26","ultimate"],["ex44","ultimate"],["ex50","ultimate"],["ex18","signature"],["ex38","ultimate"],["ex42","ultimate"]]:
		room.select_family(room.ids.find(entry[0]))
		if entry[0] in ["tide","ex26","ex44","ex50"]:
			await _show(.9,entry[0]+"-line")
		room.open_preview(entry[1])
		_check(room.form.id==entry[0] and room.mode=="play" and room.action==entry[1],"演出 "+entry[0])
		await _show(PerformanceArt.duration(entry[1]),entry[0],.36)
		_key(KEY_ESCAPE)
	room.select_family(room.ids.find("ex42"),0)
	room.open_preview("map")
	await _show(2.4,"walk",.75)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_check(ui.rare_room==null and ui.mode==ui.Mode.SELECT and not FileAccess.file_exists(path),"选角无写入")


func _trip() -> void:
	_key(KEY_ENTER)
	await process_frame
	_check(ui.mode==ui.Mode.WALK and ui.explorer._active,"出发")
	if ui.mode!=ui.Mode.WALK: return
	var at:Vector2 = ui.explorer.player.position
	var team:Array = ui.journey.party.duplicate(true)
	var before := FileAccess.get_sha256(path)
	_check(before.length()==64,"旅行档已创建")
	_key(KEY_F2)
	_check(ui.console!=null and not ui.explorer._active,"开控制台")
	if ui.console==null: return
	await _show(.85,"console")
	_key(KEY_8)
	_check(ui.rare_room!=null and ui.console==null and not ui.explorer._active,"控制台入口")
	if ui.rare_room==null: return
	_key(KEY_Q)
	_key(KEY_2)
	_key(KEY_V)
	_key(KEY_DOWN)
	_key(KEY_F3)
	_key(KEY_F3)
	_check(not ui.explorer._active and ui.rare_room.mode=="play","声音菜单不恢复探索")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_check(ui.rare_room==null and ui.console!=null and ui.testing.original==null,"回原控制台")
	_click(ui.console.RARE.get_center())
	_check(ui.rare_room!=null and ui.rare_room.review.counts()[2]==1,"单击与重读标记")
	_key(KEY_ESCAPE)
	_key(KEY_F2)
	_check(ui.explorer._active and ui.console==null and ui.explorer.player.position==at,"恢复移动")
	_check(ui.journey.party==team and FileAccess.get_sha256(path)==before,"旅行档与队伍不变")


func _run() -> void:
	if not film: _assets()
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	if ui.sound!=null: ui.sound.audible=false
	await _demo()
	if not film: await _trip()
	print("P18_00 checks=",checks," errors=",errors)
	quit(0 if errors==0 else 1)
