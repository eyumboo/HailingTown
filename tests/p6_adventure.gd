extends SceneTree
## 在独立旅行档中，用游戏实际按键完成捕获、进化、道具、训练师与副本。
## --shots / --frames 仅用于记录实机画面，不改变战斗与进化结算。
const Forms = preload("res://core/forms.gd")
const Roster = preload("res://art/duel/roster.gd")
const Species = preload("res://battle/species.gd")
const Vault = preload("res://world/vault.gd")
const Route = preload("res://world/route.gd")
const Growth = preload("res://battle/growth.gd")
const DT := 1.0/30.0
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
	seed(4218)
	tag = str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	if args.size()>=2 and args[0] in ["--write","--read"] and args[1].is_valid_int():
		tag = args[1]
	root.set_meta("journey_file","user://vault-test-"+tag+".json")
	root.set_meta("review_file","")
	shots = "--shots" in args
	film = "--frames" in args
	output = ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"):
		output = OS.get_executable_path().get_base_dir().get_base_dir()
	if film:
		if DirAccess.make_dir_recursive_absolute(output.path_join("vault-frames")) != OK:
			quit(1)
			return
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("vault " + reason)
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



func _record(count: int, label := "", movement := Vector2.ZERO) -> void:
	if film and label: print("SHOT ",frames," ",label)
	for i in count:
		if movement != Vector2.ZERO: ex._advance(movement,DT)
		ui._process(DT)
		if ui.comic != null:
			ui.comic.set_process(false)
			ui.comic._process(DT)
		if ui.duel != null: ui.duel._process(DT)
		var picture := shots and i==count-1 and not label.is_empty()
		if film or picture:
			await process_frame
			await RenderingServer.frame_post_draw
			var rendered := root.get_texture().get_image()
			if picture: _check(rendered.save_png(output.path_join("vault-"+label+".png"))==OK,label)
			if film and rendered.save_jpg(output.path_join("vault-frames/%05d.jpg" % frames),0.97)!=OK:
				errors += 1
		frames += 1
	if movement != Vector2.ZERO: ex._advance(Vector2.ZERO,DT)


func _place(at: Vector2) -> void:
	_check(ex._can_stand(at),"walkable at "+str(at))
	ex.player.position = at
	ex._follow_player()
	ex.camera.force_update_scroll()


func _attack() -> void:
	var moves: Array = ui.duel.moves
	var best := 0
	for i in 4:
		if moves[i].enabled and moves[i].kind=="attack" and moves[i].damage>moves[best].damage:
			best = i
	_key([KEY_1,KEY_2,KEY_3,KEY_4][best])


func _open() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	journey = ui.journey


func _art() -> void:
	var counts := [0,0,0,0]
	var arts := {}
	var families := Forms.NAMES.keys()+Forms.LOCAL.keys()
	for id in families:
		var total := Forms.count_for(id)
		counts[total] += 1
		for i in total:
			var art := Forms.art(id,i)
			var img := Roster.texture(art) as AtlasTexture
			_check(not arts.has(art) and img != null and img.atlas != null,art)
			arts[art] = true
			if img:
				_check(Rect2(Vector2.ZERO,img.atlas.get_size()).encloses(img.region) and img.region.size.x>80,art+" region")
			_check(Forms.title(id,i) != id,art+" name")
			_check(Forms.threshold(id,i) == (0 if i+1==total or id in ["sun15","sun19"] else 10 if i==0 else 20),art+" level")
		if id in Species.DATA:
			_check(Species.DATA[id][0]==Forms.title(id,0),id+" new encounter")
	_check(arts.size()==344 and counts[3]==106 and counts[2]==12 and counts[1]==2,"120 families / 344 forms")
	_check(Species.WILD.size()==120 and Forms.IN_FIELD.size()==112,"all species")
	for id in families:
		_check(Species.WILD.count(id)==1 and Forms.IN_FIELD.count(id)==int(id in Forms.NAMES)
				and id in Species.DATA,id+" in field")


func _wait() -> void:
	for i in 180:
		if ui.duel.runner.phase=="replace": _key(KEY_ENTER)
		if ui.duel.runner.phase in ["choice","result"]: return
		ui.duel._process(0.12)
	_check(false,"battle stalled")


func _fight(kind: String, preview := false) -> void:
	var d = ui.duel
	d.set_process(false)
	_wait()
	_check(d.state.trainer and d.state.vault==kind and not d.state.wild,"trainer mode "+kind)
	if kind:
		var stock:Dictionary=d.item_bag.duplicate()
		_key(KEY_I)
		_check(ui.bag_panel==null and d.switch_panel!=null and d.runner.phase=="choice","dungeon offers battle medicines only")
		_key(KEY_ESCAPE)
		_check(d.switch_panel==null and stock==d.item_bag,"cancel returns to choice, bag intact")
		_key(KEY_C)
		_key(KEY_F)
		_check(ui.bag_panel==null and d.runner.phase=="choice","dungeon combat has no travel bag / capture / flight")
	var charged := false
	var cast := false
	var enraged := false
	if preview and kind=="elite": await _record(35,"elite")
	for i in 150:
		if d.runner.phase=="result": break
		if kind=="boss":
			enraged = enraged or d.state.stage==2
			if d.state.get("charging",false) and not charged:
				_check(d.state.vault_hint.contains("沉钟地裂"),"boss telegraph")
				if preview: await _record(52,"charge")
				charged = true
		if kind=="boss" and d.state.get("charging",false) and d.moves[2].enabled:
			_key(KEY_3)
		else: _attack()
		if preview and kind=="boss" and charged and not cast:
			for tick in 110:
				if d.runner.phase in ["choice","result"]: break
				if d.runner.event.get("name")=="沉钟地裂":
					cast = true
					await _record(15,"quake")
					await _record(17)
					break
				await _record(1)
		_wait()
	_check(d.state.outcome=="won",kind+" victory")
	if kind=="boss":
		_check(charged and enraged,"giant tortoise charged, enraged")
		if preview:
			_check(cast,"boss strike")
			await _record(52,"victory")
	_key(KEY_ENTER)
	if ui.comic != null: _key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK and ui.comic==null,"back from "+kind)


func _at(id: String) -> void:
	_place(Vault.POINTS[id])
	ui._process(DT)
	_check(ui._context()==id,"within reach "+id)


func _raise_to(unit: Dictionary, level: int) -> void:
	while unit.level<level:
		Growth.award(unit,Growth.needed(unit.level)-unit.xp)


func _gallery() -> void:
	_key(KEY_V)
	_key(KEY_HOME)
	_key(KEY_ENTER)
	var g = ui.gallery
	_check(g.detail and g.shown_art()=="ex01","final display")
	for i in 50:
		var id := "ex%02d" % (i+1)
		_check(g.shown_name()==Forms.NAMES[id][-1] and g.shown_art()==id,id+" final")
		for stage in Forms.count_for(id):
			_key(KEY_TAB)
			_check(g.shown_art()==Forms.art(id,stage) and g.shown_name()==Forms.title(id,stage),id+" form")
		_key(KEY_RIGHT)
	_key(KEY_TAB)
	_key(KEY_TAB)
	await _record(38,"gallery")
	_key(KEY_R)
	_check(ui.comic!=null and ui.comic.events.size()==2,"gallery replay")
	_key(KEY_SPACE)
	_check(ui.comic.index==1,"skip current")
	_key(KEY_ESCAPE)
	_check(ui.comic==null and ui.mode==ui.Mode.GALLERY,"back to gallery")
	_key(KEY_T)
	_check(ui.duel.state.teams[0][0].get("art")=="ex01_1","try displayed stage")
	ui.duel.set_process(false)
	_wait()
	_key(KEY_5)
	_check(ui.mode==ui.Mode.GALLERY,"return to original card")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.SELECT and not journey.loaded and journey.evolutions.is_empty(),"isolated replay")


func _capture() -> void:
	_key(KEY_G)
	var ember: Dictionary = journey.party[0]
	_raise_to(ember,9)
	Growth.award(ember,Growth.needed(9)-1)
	Growth.refund(ember)
	_check(Growth.spend(ember,2),"manual DEF point")
	var points: Array = ember.points.duplicate()
	var moves: Array = ember.moves.duplicate()
	var iv: Array = ember.iv.duplicate()
	_place(ex.town.positions.ex01)
	ui.grace=0
	ui._process(DT)
	ui.duel.set_process(false)
	_wait()
	_check(ui.duel.state.wild and ui.duel.state.teams[1][0].art=="ex01_0","wild first form")
	await _record(36,"wild")
	var probe := RandomNumberGenerator.new()
	for i in 1000:
		probe.seed=i
		if probe.randi_range(1,100)<=ui.duel.state.chance:
			ui.duel.runner._duel.rng.seed = i
			break
	_key(KEY_C)
	_wait()
	_check(ui.duel.state.outcome=="caught" and journey.party[-1].id=="ex01" and journey.bag.chest==2,"catch and loot")
	_check(ember.level==10 and ember.stage==1 and ember.iv==iv and ember.moves==moves,"auto evolve without losing training")
	for i in 6: _check(ember.points[i]>=points[i],"preserve prior stat "+str(i))
	_check(Growth.free_points(ember)==23,"grant 3 new points only, leave saved choices")
	_key(KEY_ENTER)
	_check(ui.comic!=null and not ex._active,"auto comic")
	var saved = ui.Journey.new()
	saved.restore(journey.file_path)
	_check(saved.loaded and saved.party[0].stage==1 and saved.evolutions.is_empty(),"stored before animation")
	await _record(18,"before")
	await _record(24,"closeup")
	await _record(70,"reveal")
	await _record(19)
	_check(ui.comic==null and ui.mode==ui.Mode.WALK and ex._active,"automatic return")
	ex.set_physics_process(false)


func _bag() -> void:
	journey.party[0].hp = 20
	journey.party[1].hp = 0
	_click(ui.BAG_KEY.get_center())
	_check(ui.mode==ui.Mode.BAG,"inventory")
	_key(KEY_4)
	_key(KEY_ENTER)
	_check(journey.bag=={"potion":5,"revive":2,"crystal":0,"chest":1},"starter chest contains no crystal")
	await _record(39,"bag")
	_key(KEY_1)
	_key(KEY_ENTER)
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	_check(journey.bag.potion==5 and journey.party[1].hp==0,"no wasted potion")
	_key(KEY_UP)
	_key(KEY_ENTER)
	_check(journey.bag.potion==4 and journey.party[0].hp==70,"heal living")
	_key(KEY_2)
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_check(journey.party[1].hp==ceili(journey.party[1].max_hp*.5) and journey.bag.revive==1,"revive")
	# 此处专测 18 级用晶进终形，固定来源另有首胜及双钟区实战测试。
	_raise_to(journey.party[0],18)
	journey.bag.crystal = 1
	_key(KEY_3)
	_key(KEY_ENTER)
	await _record(38,"crystal")
	_key(KEY_ENTER)
	_check(ui.comic!=null and journey.party[0].stage==2 and journey.bag.crystal==0,"early terminal evolution")
	await _record(45,"upgrade")
	await _record(64,"final")
	await _record(22)
	_check(ui.comic==null and ui.mode==ui.Mode.BAG and journey.party[0].hp==70,"return to bag")
	_key(KEY_I)
	_check(ui.mode==ui.Mode.WALK,"leave bag")
	_key(KEY_P)
	_key(KEY_2)
	var old_party: Array = journey.party.duplicate(true)
	_key(KEY_R)
	_check(ui.comic != null and ui.comic.events == Forms.sequence("tide"),"borrowed partner preview")
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.PARTY and old_party==journey.party,"unchanged after preview")
	await _record(31,"party")
	_key(KEY_1)
	_key(KEY_I)
	await _record(30,"stats")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)


func _vault() -> void:
	# 用定级队伍缩短练级时间。青岚、两场遗窟战及复战均走正常入口和战斗规则。
	for id in ["ex07","ex18","ex31"]:
		var u := Species.make(id)
		Growth.ensure(u)
		journey.party.append(u)
		journey.discover(id)
	for unit in journey.party:
		_raise_to(unit,20)
		Growth.equip(unit,3,8)
	journey.collect_evolutions()
	ui._show_changes()
	_check(ui.comic!=null and ui.comic.events.size()>=7,"batch evolutions")
	_key(KEY_ESCAPE)
	journey.heal()
	_key(KEY_L)
	_key(KEY_L)
	_check(journey.zone=="forest" and not journey.trainer_won and not ex._can_stand(Route.GARDEN),"locked before ranger")
	_key(KEY_M)
	await _record(23,"forest-map")
	_key(KEY_M)
	_place(Route.TRAINER+Vector2(-60,27))
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	await _fight("")
	_check(journey.trainer_won and ex._can_stand(Route.GARDEN),"unlocked")
	_place(Route.GARDEN)
	await _record(36,"gate")
	_key(KEY_ENTER)
	_check(journey.zone=="vault" and ex.player.position==Route.VAULT_WEST,"enter")
	_check(ex.town.interaction(Vault.POINTS.boss)=="" and ex.town.interaction(Vault.POINTS.hidden)=="","lock")
	await _record(33,"arrival",Vector2.RIGHT)
	_at("bell_a")
	await _record(36,"north")
	_key(KEY_ENTER)
	_check(journey.vault.bell_a and not journey.vault.bell_b,"north bell")
	_at("bell_b")
	_key(KEY_ENTER)
	_check(journey.vault.bell_b and ex.town.interaction(Vault.POINTS.boss)=="","still sealed before elite")
	await _record(23,"south")
	_key(KEY_M)
	await _record(38,"map")
	_key(KEY_M)
	_at("hidden")
	await _record(38,"treasure")
	var loot: int = journey.bag.chest
	_click(ui.INVITE.get_center())
	_check(journey.vault.hidden and journey.bag.chest==loot+1 and journey.bag.crystal==1 and ui._context()=="","one hidden chest")
	_at("elite")
	_key(KEY_ENTER)
	await _fight("elite",true)
	_check(journey.vault.elite and journey.bag.chest==loot+2 and journey.bag.crystal==1 and ui._context()=="","one elite chest")
	_at("boss")
	await _record(36,"shrine")
	_key(KEY_ENTER)
	await _fight("boss",true)
	_check(journey.vault.boss and journey.bag.chest==loot+4 and journey.bag.crystal==2,"two victory chests")
	_check(journey.error.is_empty(),"saved in vault")
	print("Cleared vault ",journey.bag)


func _resume() -> void:
	_check(journey.loaded and journey.zone=="vault" and journey.vault.values().count(true)==5,"restore checks")
	_key(KEY_ENTER)
	ex = ui.explorer
	ex.set_physics_process(false)
	_check(ui.comic==null and journey.party.size()==6 and journey.party.all(func(u): return u.stage==Forms.count_for(u.id)-1),"no replay on load")
	_check(journey.bag.chest==5 and journey.bag.crystal==2,"load inventory")
	_check(ui._context()=="boss" and not ex.town.interaction(Vault.POINTS.hidden),"resume on site")
	journey.heal()
	_key(KEY_ENTER)
	await _fight("boss")
	_check(journey.bag.chest==5 and journey.bag.crystal==2,"repeat boss has no first reward")
	_key(KEY_L)
	_check(journey.zone=="forest" and journey.vault.boss,"return to forest")


func _run() -> void:
	await _open()
	if "--read" not in args:
		_art()
		await _gallery()
		_key(KEY_ENTER)
		ex=ui.explorer
		ex.set_physics_process(false)
		await _capture()
		await _bag()
		await _vault()
		if "--write" not in args: await _open()
	if "--write" not in args: await _resume()
	await process_frame
	print("P6-UI checks=",checks," errors=",errors," frames=",frames)
	quit(1 if errors else 0)
