extends SceneTree
## 验收页、独立实战和原有冒险档的边界。可选 --shots 或 --frames 记录原生绘制。
const Motion = preload("res://ui/motion_set.gd")
const Room = preload("res://ui/motion_room.gd")
const DuelView = preload("res://ui/duel_view.gd")
const DT := 1.0/60
var ui
var room
var checks := 0
var errors := 0
var frames := 0
var args := OS.get_cmdline_user_args()
var shots := "--shots" in args
var film := "--frames" in args
var output := ""
var path := "user://glass-check-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func _initialize() -> void:
	root.set_meta("journey_file",path)
	root.set_meta("review_file","")
	output = ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"): output = OS.get_executable_path().get_base_dir().get_base_dir()
	if film and DirAccess.make_dir_recursive_absolute(output.path_join("glass-frames"))!=OK:
		quit(1)
		return
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("glass " + reason)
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



const Route := preload("res://world/route.gd")
const Vault := preload("res://world/vault.gd")
const Roster := preload("res://art/duel/roster.gd")
const Wild := preload("res://world/wilderness.gd")
const Habitats := preload("res://core/habitats.gd")
const Companion := preload("res://world/companion.gd")
const Save := preload("res://core/journey.gd")
var ex
var trip
var buddy


func _record(n: int, label := "", direction := Vector2.ZERO) -> void:
	for i in n:
		if ui.mode==ui.Mode.WALK:
			ex._advance(direction,DT)
			ex.camera.force_update_scroll()
		ui._process(DT)
		if ui.motion_room!=null: room._process(DT)
		if ui.duel!=null: ui.duel._process(DT)
		var shot := shots and i==n-1 and not label.is_empty()
		if film or shot:
			await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			if shot: _check(img.save_png(output.path_join("glass-"+label+".png"))==OK,"save "+label)
			if film and img.save_jpg(output.path_join("glass-frames/%05d.jpg"%frames),.97)!=OK: errors+=1
		frames+=1


func _place(at: Vector2) -> void:
	_check(ex._can_stand(at),"land "+str(at))
	ex.player.position = at
	ex._follow_player()
	ex.camera.force_update_scroll()
	ui.grace = 20
	ui.message_time = 0
	ui._process(DT)


func _trace_rest(land, id: String) -> bool:
	# 未现身时只显示静观提示。先在痕迹上停步，再退到活动范围外看真实的停留动作。
	var nest: Vector2 = land.NESTS[id]
	for frame in 61: land.advance(DT,nest,false)
	if not land.is_present(id): return false
	var observer := nest
	for side in 16:
		var pos := nest+Vector2.from_angle(side*TAU/16)*200
		if ex._can_stand(pos):
			observer = pos
			break
	if observer == nest: return false
	for frame in 600:
		land.advance(DT,observer,false)
		var at: Vector2 = land.positions[id]
		if not land.is_present(id) or not ex._can_stand(at) or at.distance_to(nest)>Wild.Habits.RHYTHM[id][0]+.1: return false
		if land.activity(id)==Wild.Habits.RHYTHM[id][3]: return true
	return false


func _verify_footprints() -> void:
	var tests := 0
	var all_ids := Motion.Forms.LOCAL.keys()+Motion.Forms.IN_FIELD
	for id: String in all_ids:
		var last := 0.0
		for step in Motion.Forms.count_for(id):
			var size := Companion.footprint(id,step)
			_check(size.x<=61 and size.y<=51 and size.x>9 and size.y>9,id+" bounds")
			if step: _check(size.length()>last*.83,id+" shape")
			last = size.length()
			tests+=1
	_check(all_ids.size()==120 and tests==344,"adventure forms")
	for zone: String in ["town","meadow","shore","forest","vault"]:
		ui._go(zone,Vector2.ZERO)
		ui.grace = 80
		var directions := [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP,Vector2(-1,1),Vector2.RIGHT]
		var ok := true
		for step in 390:
			var previous: Vector2 = buddy.position
			ex._advance(directions[floori(step/65.0)],DT)
			buddy.animate(ex,DT)
			if not ex._can_stand(buddy.position) or buddy.position.distance_to(previous)>4.5: ok=false
		_check(ok and not buddy.trail.is_empty() and buddy.distance<56,"walkable trail "+zone)
		_check(ex.player.position.distance_to(buddy.position)<56,"follow "+zone)
		if zone in ["meadow","shore","forest"]:
			var land = ex.town
			var rested := {}
			var bounded := true
			for frame in 600:
				land.advance(DT,Vector2(-300,-300),false)
				for id: String in land.NESTS:
					if land.is_present(id) and land.activity(id)==Wild.Habits.RHYTHM[id][3]: rested[id]=true
					if land.positions[id].distance_to(land.NESTS[id])>Wild.Habits.RHYTHM[id][0]+.1: bounded=false
			for id: String in land.NESTS:
				if Habitats.trace(id) and _trace_rest(land,id): rested[id] = true
				_check(rested.has(id),"rest "+zone+"/"+id)
			_check(bounded and rested.size()==land.NESTS.size(),"territories and stops "+zone)
	_check(ui.hud.cache.size()>=5,"minimap count")
	ui._go("town",Vector2.ZERO)
	_key(KEY_L)
	_check(ui.mode==ui.Mode.MAP and ui.places[ui.chart_index].title=="喷泉","east route")
	_key(KEY_ESCAPE)
	# 走向伙伴，恰好在两者重叠处松手。
	for j in 32:
		if buddy.position.distance_to(ex.player.position)<4: break
		ex._advance(Vector2.LEFT,DT)
		buddy.animate(ex,DT)
	_check(buddy.position.distance_to(ex.player.position)<4,"turn midpoint")
	var clear := true
	for j in 60:
		var pos: Vector2 = buddy.position
		buddy.animate(ex,DT)
		if not ex._can_stand(buddy.position) or buddy.position.distance_to(pos)>2: clear = false
	_check(clear and buddy.position.distance_to(ex.player.position)>32,"idle separation")


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_key(KEY_ENTER)
	ex=ui.explorer
	ex.set_physics_process(false)
	trip=ui.journey
	buddy=ex.companion
	_check(buddy.visible and buddy.art=="ember" and trip.following,"default companion")
	_key(KEY_H)
	await _record(41,"town")
	await _record(47,"step",Vector2.RIGHT)
	await _record(34,"bend",Vector2.DOWN)
	_click(ui.MENU_KEY.get_center())
	_check(ui.mode==ui.Mode.PAUSE,"menu")
	await _record(67,"menu")
	_click(ui.Hud.FOLLOW.get_center())
	_check(not trip.following and not buddy.visible,"disable follow")
	var copy := Save.new()
	copy.restore(path)
	_check(copy.loaded and not copy.following,"preference persisted")
	_key(KEY_Y)
	_check(trip.following and buddy.visible,"enable follow")
	_key(KEY_ESCAPE)
	_click(ui.TEAM_KEY.get_center())
	_check(ui.mode==ui.Mode.PARTY,"team")
	await _record(69,"party")
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	_check(trip.party[0].id=="tide" and buddy.art=="tide","leader refresh")
	await _record(53,"swap",Vector2.LEFT)
	_click(ui.BAG_KEY.get_center())
	_check(ui.mode==ui.Mode.BAG,"bag")
	await _record(61,"bag")
	_key(KEY_ESCAPE)
	_key(KEY_G)
	_check(trip.zone=="meadow" and buddy.visible,"travel")
	_place(Vector2(868,493))
	await _record(88,"spark")
	_place(Vector2(1118,300))
	await _record(80,"reed")
	for id in ["ray","reed","spark","crag"]:
		trip.discover(id)
		_check(Wild.field_texture(id).atlas == Roster.YOUNG[id],"bound "+id)
		_check(Roster.texture(id+"_1").atlas!=Roster.YOUNG[id],"middle "+id)
	_click(ui.MAP_KEY.get_center())
	await _record(61,"map")
	_key(KEY_ESCAPE)
	_click(ui.MENU_KEY.get_center())
	_click(ui.GUIDE_KEY.get_center())
	_check(ui.mode==ui.Mode.GUIDE,"field guide")
	ui.guide._select(4)
	await _record(80,"guide")
	_key(KEY_ESCAPE)
	ui._go("vault",Route.VAULT_WEST)
	_place(Vault.POINTS.bell_a)
	_check(ui._context()=="bell_a" and ui.area=="北钟台","north bell")
	await _record(72,"north")
	_click(ui.INVITE.get_center())
	_check(trip.vault.bell_a,"bell interaction")
	ui._go("forest",Vector2(174,336))
	ui.message_time=0
	ui.grace=20
	await _record(72,"forest")
	_key(KEY_K)
	room=ui.motion_room
	room.set_process(false)
	_click(room.OPEN_FAMILY.get_center())
	_check(room.family_mode and room.family_unit.art=="ray","motion menu")
	for id in ["ray","spark","reed","crag","ex42","ex26"]:
		room._show_family(room.families.find(id))
		await _record(40,id+"-intro")
		await _record(55,id+"-hit")
		await _record(47)
	_key(KEY_ESCAPE)
	_check(not room.family_mode,"back to samples")
	_key(KEY_K)
	_check(ui.mode==ui.Mode.WALK,"resume travel")
	_verify_footprints()
	ui._go("vault",Route.VAULT_WEST)
	_key(KEY_Y)
	_key(KEY_Y)
	_check(buddy.visible and ex._can_stand(buddy.position),"toggle on narrow path")
	await process_frame
	print("P8-TRAVEL checks=",checks," errors=",errors," frames=",frames)
	quit(1 if errors else 0)
