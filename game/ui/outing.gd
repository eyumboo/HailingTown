extends "res://ui/station_skin.gd"

const Hud = preload("coast_hud.gd")
const Habitats = preload("res://core/habitats.gd")
var lab_mode := "--lab" in OS.get_cmdline_user_args()
const Jobs = preload("res://core/commissions.gd")
var life := preload("town_life.gd").new()
var hud := Hud.new()
var cursor := preload("bell_pointer.gd").new()
const Explorer = preload("res://core/explorer.gd")
const Journey = preload("res://core/journey.gd")
const Meadow = preload("res://world/meadow.gd")
const Route = preload("res://world/route.gd")
const HARBOR := preload("res://world/harbor.png")
const TRAVELERS := preload("res://ui/travelers.png")
const PORTRAITS := [Rect2(254, 96, 458, 535), Rect2(785, 96, 458, 535)]
const HEROES := ["a1", "c2"]
const START := Rect2(501, 556, 278, 67)
const LEAVE := Rect2(1148, 28, 104, 46)
const Showcase = preload("res://battle/showcase.gd")
const Roster = preload("res://art/duel/roster.gd")
const FolioReview = preload("res://core/folio_review.gd")
const BOSS_KEY := Hud.LEADER
const HALL_KEY := Hud.GALLERY
const FOLIO := Rect2(32,28,243,51)
const MOTION_ROOM := Rect2(32,90,243,51)
const ROAD_KEY := Hud.TRIP
const TEAM_KEY := Hud.PARTY
const EAST := Vector2(1457,521)
const MATCH_KEY := Hud.SPAR
const MAP_KEY := Hud.MINI
const MENU_KEY := Hud.MENU
const MAP_BOX := Rect2(82, 97, 792, 528)
const Line=preload("res://core/railway.gd")
var rail:=preload("rail_trip.gd").new()
const RangeMap:=preload("res://core/rust_line.gd")
var ridge:=preload("rust_trip.gd").new()
var testing:=preload("res://core/test_trip.gd").new()
var console
var theater
var rare_room
var tuning:=false
const SCREENING_KEY:=Rect2(282,28,168,46)
const RARE_KEY:=Rect2(826,28,132,46)
var routes
const ROUTES := Rect2(660,630,208,34)
const CLOSE_MAP := Rect2(907, 553, 266, 66)
const PAUSE_ITEMS := ["继续漫步", "重新选角", "退出游戏"]

const ZONE_NAMES := {"town":"海铃镇", "meadow":"滨海草原", "shore":"退潮石滩", "forest":"海岸森林","vault":"潮钟遗窟",
	"train":"跨海列车","depot":"雾礁岛车站","magnet":"磁砂海岸","rail":"高架铁路","pump":"发电所泵房","grid":"配电层","core":"深海机组",
	"yard":"废弃货运站","rust":"锈轨峡谷","loft":"风鸣栈桥","mine":"赤铜矿场","dock":"沉船坞","cold":"霜晶洞窟","works":"地下维修区","hangar":"海底轨道机库"}
const ZONE_TAGS := {"town":"小镇","meadow":"草原","shore":"石滩","forest":"森林","vault":"遗窟",
	"train":"列车","depot":"车站","magnet":"海岸","rail":"高架","pump":"泵房","grid":"配电层","core":"机组",
	"yard":"货运站","rust":"峡谷","loft":"栈桥","mine":"矿场","dock":"船坞","cold":"洞窟","works":"维修区","hangar":"机库"}
const WILD_LEVEL := {"meadow":1, "shore":2, "forest":3,"magnet":7,"rail":9}
const GUIDE_KEY := Hud.GUIDE
const EAST_KEY := Hud.EAST
const BAG_KEY := Hud.BAG
const INVITE := Hud.CONTEXT
const TALK_DISTANCE := 93.0

enum Mode { SELECT, WALK, MAP, PAUSE, DUEL, PARTY, BRIEF, GALLERY, GUIDE, INVITE, BAG, MOTION, BOOK, LIFE, CUP, DIVE }
const MIX_BUTTON:=Rect2(968,28,158,46)
var dive=preload("dive_trip.gd").new()
var sound
var mixer
var held:=[]
var track:=""
var closing:=false
var practice:=false
var simulator
const Cup=preload("res://core/cup.gd")
var desk
var matchup
var motion_room
var comic
var bag_panel
var previous_mode := Mode.SELECT
var challenge
var gallery
var marks := {}
var folio_at := 0
var portraits_ready := 0
var journey := Journey.new()
var team_panel
var grace := 0.0
var save_time := 0.0
var message := ""
var message_time := 0.0
var mode := Mode.SELECT
var choice := 0
var pause_choice := 0
var explorer: Explorer
var duel
var places: Array = []
var chart_index := 0
var clock := 0.0
var elapsed := 0.0
var pointer := Vector2(-10, -10)
var show_help := false
var wide_view := false
var area := ""
var gates: Array = []
var guide
var trainer_card
var garden_reached := false
const Rivals = preload("res://world/field_rivals.gd")
const Teams = preload("res://battle/field_teams.gd")
const Book = preload("res://ui/challenge_book.gd")
const BOOK_KEY := Rect2(596,22,173,50)
var rivals_node
var book
var book_focus := 0
var encounter := ""
var new_storage := false
var new_slot := -1
var stock_start:Dictionary={}


func _cup() -> void:
	if desk==null:
		desk=preload("cup_desk.gd").new()
		add_child(desk)
		desk.depart.connect(_leave_cup)
		desk.manage.connect(_open_party)
		desk.compete.connect(_cup_start)
		desk.setup(journey)
	else:
		desk.refresh()
	desk.show()
	_switch(Mode.CUP)


func _leave_cup() -> void:
	desk.queue_free()
	desk=null
	matchup=null
	_switch(Mode.WALK)
	_save()


func _cup_start() -> void:
	if not is_instance_valid(desk) or duel!=null: return
	var entry:=Cup.new()
	if not entry.register(journey,desk.index,desk.picks,desk.free): return
	matchup=entry
	desk.hide()
	_save()
	_create_duel()
	var card:=Cup.Rivals.card(entry.entry)
	duel.is_arena=true
	duel.arena_portrait=desk.portrait(entry.entry)
	duel.arena_field=desk.venue
	duel.contest_id="cup"
	duel.contest_title=card.title.trim_prefix("海铃杯")+" "+card.name
	duel.item_bag=entry.bag
	duel.start_trainer(entry.lineup,entry.opponents)
	duel.trainer_finished.connect(_cup_result.bind(entry))


func _cup_result(state:Dictionary,entry) -> void:
	if not is_same(matchup,entry): return
	var report:Dictionary=entry.settle(journey,state)
	if report.is_empty(): return
	duel.summary=report.summary
	duel.prize_report=report.reward
	duel.xp_report=report.xp
	duel.unlock_report=report.unlock
	if not entry.practice:
		var selected:=[]
		for i in entry.slots: selected.append(journey.party[i])
		duel.show_training(selected)
		_save()


func _resume_cup() -> void:
	if matchup!=null and matchup.first_win:
		desk.index=mini(desk.index+1,Cup.COUNT-1)
	matchup=null
	_cup()
	_show_changes()


func _book() -> void:
	if book == null:
		book = Book.new()
		add_child(book)
		book.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		book.closed.connect(_close_book)
		book.selected.connect(_request_contest)
		book.manage.connect(_open_party)
		book.setup(journey,book_focus)
	_switch(Mode.BOOK)
	book.show()
	book.queue_redraw()


func _close_book() -> void:
	book_focus = book.focus
	book.queue_free()
	book = null
	_enter_map()


func _request_contest(id: String) -> void:
	if id not in Book.IDS or not book.available(Book.IDS.find(id)): return
	book.hide()
	if id in ["meadow","shore","qinglan"]: _invite(id)
	else: _hard_boss(id)


func _hard_boss(id: String) -> void:
	if id == "crab" and not journey.boss_won: return
	if id == "turtle" and not journey.vault.boss: return
	_save()
	_create_duel()
	duel.contest_id = id
	duel.via_book = true
	if id == "crab":
		duel.start_boss(journey.party,true)
		duel.boss_finished.connect(_settle_extra.bind(journey.party.duplicate(),id))
	else:
		duel.start_vault(journey.party,"boss",true)
		duel.trainer_finished.connect(_settle_extra.bind(journey.party.duplicate(),id))


func _settle_extra(state: Dictionary, lineup: Array, id: String) -> void:
	state.contest_id = id
	duel.summary = journey.finish_extra(state,id)
	_settlement(lineup)


func _inspect_catch() -> void:
	if new_slot<0 or duel.state.outcome!="caught": return
	_back_to_town()
	_open_party()
	team_panel.inspect_unit(new_storage,new_slot)


func _retry() -> void:
	# 使用已经结算、恢复并保存的真实队伍。野外遭遇和遗窟入口的惩罚照旧。
	if duel.runner.phase!="result" or duel.state.outcome!="lost": return
	if desk!=null:
		duel.hide()
		duel.queue_free()
		duel=null
		_cup_start()
		return
	if ridge.battle!="":
		var challenge_id:=ridge.battle
		duel.hide()
		duel.queue_free()
		duel=null
		ridge.fight(self,challenge_id)
		return
	if rail.battle!="":
		var retry_id:String=rail.battle
		duel.hide()
		duel.queue_free()
		duel=null
		rail.fight(self,retry_id)
		return
	var id: String = duel.contest_id
	var at_tower: bool = duel.state.boss
	var invitation: bool = trainer_card!=null
	if not at_tower and not invitation and id!="turtle": return
	duel.hide()
	duel.queue_free()
	duel = null
	if id in ["crab","turtle"]: _hard_boss(id)
	elif at_tower: _challenge_boss()
	else: _fight_trainer()


func _refresh_rivals() -> void:
	if rivals_node == null:
		rivals_node = Rivals.new()
		explorer.add_child(rivals_node)
		explorer.move_child(rivals_node,explorer.player.get_index())
	rivals_node.setup(journey.zone,journey.records.get(journey.zone,0)>0)


func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	get_window().title = "海铃镇  ·  珍稀形态展览馆  0.2.11"
	if ResourceLoader.exists("res://audio/soundscape.gd"):
		sound=load("res://audio/soundscape.gd").new()
		add_child(sound)
		if sound.audible: get_tree().auto_accept_quit=false
	cursor.fit_window(get_window())
	get_window().size_changed.connect(cursor.fit_window.bind(get_window()))
	journey.restore(get_tree().root.get_meta("journey_file",Journey.DEFAULT_FILE))
	choice = HEROES.find(journey.hero)
	wide_view = journey.wide
	if "--rare" in OS.get_cmdline_user_args(): _open_rare()


func _save() -> void:
	if rare_room != null or motion_room != null or explorer == null or mode == Mode.SELECT or (gallery != null and previous_mode == Mode.SELECT): return
	journey.feet = explorer.player.position if life.room=="" else life.at_door
	journey.hero = HEROES[choice]
	journey.wide = wide_view
	if testing.original==null: journey.save()
	save_time = 0


func _request_quit() -> void:
	if closing: return
	closing=true
	_save()
	if sound!=null and sound.audible:
		# 等混音线程释放上一批播放对象，再让引擎销毁音频服务。
		sound.audible=false
		sound.flush()
		sound.stop_all()
		get_tree().paused=true
		await get_tree().create_timer(0.18,true,false,true).timeout
	get_tree().quit()


func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree() and not get_tree().auto_accept_quit:
		_request_quit()
		return
	if what in [NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_save()
		if is_instance_valid(gallery) and gallery.is_inside_tree(): _store_review()


func _exit_tree() -> void:
	cursor.release()
	if is_instance_valid(explorer) and is_instance_valid(explorer.player): _save()


func _notice(text: String) -> void:
	message = text
	message_time = 3.8
	queue_redraw()


func _cue(key:String) -> void:
	if sound!=null: sound.play_cue(key)


func _music() -> String:
	if theater!=null: return "battle" if theater.screen!=null else "town"
	if mode==Mode.DUEL and duel!=null:
		return "boss" if duel.state.get("boss",false) or duel.state.get("vault","")=="boss" else "battle"
	if dive.chart!=null: return "dive"
	if mode==Mode.SELECT: return "town"
	if life.room in ["cavern","grotto"]: return "dive"
	if life.room=="grove": return "forest"
	match journey.zone:
		"town","depot","yard": return "town"
		"forest","loft": return "forest"
		"magnet","shore","dock": return "coast"
		"train","rail","rust": return "train"
		"pump","grid","core","vault","mine","works","hangar","cold": return "dive"
	return "wild"


func _open_mixer() -> void:
	if sound==null or mixer!=null or console!=null: return
	track=_music()
	sound.scene(track)
	if mode==Mode.WALK: explorer.set_active(false)
	for item in [duel,comic,dive.site,theater,rare_room]:
		if item!=null:
			held.append([item,item.process_mode])
			item.process_mode=Node.PROCESS_MODE_DISABLED
	mixer=load("res://audio/mixer.gd").new()
	add_child(mixer)
	mixer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mixer.closed.connect(_close_mixer)
	mixer.open(sound)


func _close_mixer() -> void:
	if mixer==null: return
	mixer.hide()
	mixer.queue_free()
	mixer=null
	for pair in held:
		if is_instance_valid(pair[0]): pair[0].process_mode=pair[1]
	held.clear()
	if mode==Mode.WALK and comic==null and rare_room==null: explorer.set_active(true)
	queue_redraw()


func _sound_input(event:InputEvent) -> bool:
	var keydown:bool=event is InputEventKey and event.pressed and not event.echo
	if keydown and event.keycode==KEY_F3:
		if mixer==null: _open_mixer()
		else: _close_mixer()
		return true
	if mixer!=null:
		mixer.handle(event)
		return true
	if keydown:
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: _cue("confirm")
		elif event.keycode in [KEY_ESCAPE,KEY_BACKSPACE]: _cue("cancel")
		elif event.keycode not in [KEY_W,KEY_S,KEY_A,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT] or mode!=Mode.WALK: _cue("click")
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		_cue("click" if event.button_index==MOUSE_BUTTON_LEFT else "cancel")
		if rare_room==null and theater==null and event.button_index==MOUSE_BUTTON_LEFT and mode in [Mode.SELECT,Mode.PAUSE] and MIX_BUTTON.has_point(event.position):
			_open_mixer()
			return true
	return false


func _sound_key() -> void:
	if sound==null: return
	panel(MIX_BUTTON,SEA if MIX_BUTTON.has_point(pointer) else BLUE,GOLD,false)
	caption("F3   声音",MIX_BUTTON.get_center(),18,PAPER)


func _process(delta: float) -> void:
	if sound!=null and mixer==null:
		var next:=_music()
		if next!=track:
			track=next
			sound.scene(track)
	if mixer!=null: return
	if comic != null or console!=null or simulator!=null or theater!=null or rare_room!=null: return
	clock += delta
	life.route_time = maxf(0,life.route_time-delta)
	elapsed += delta
	# 在选角页逐帧填充展厅缓存，创建纹理始终在主线程。提前进厅时照常补齐剩余项。
	if lab_mode and mode == Mode.SELECT and elapsed > 0.1 and portraits_ready < Showcase.LIST.size():
		Roster.texture(Showcase.id_for(portraits_ready))
		portraits_ready += 1
	if mode == Mode.WALK:
		explorer.companion.animate(explorer,delta)
		queue_redraw()
		grace = maxf(0,grace-delta)
		save_time += delta
		if save_time >= 2: _save()
		if message_time > 0:
			message_time -= delta
			if message_time <= 0: queue_redraw()
		if life.room!="":
			life.in_room(self,delta)
			return
		if ridge.survey!=null: ridge.survey.tick(delta,clock)
		if _walk_world(delta): return
		var location: String = explorer.town.area_at(explorer.player.position)
		if area != location or (show_help and elapsed > 9.0):
			area = location
			show_help = show_help and elapsed <= 9.0
			queue_redraw()
	elif mode == Mode.SELECT or mode == Mode.MAP:
		queue_redraw()


func _nearest_place(point: Vector2 = explorer.player.position) -> int:
	var index := 0
	var nearest := INF
	for i in places.size():
		var distance := point.distance_squared_to(places[i].pos)
		if distance < nearest:
			nearest = distance
			index = i
	return index


func _switch(next: Mode) -> void:
	elapsed = 0.0
	mode = next
	show_help = false
	if explorer != null:
		explorer.set_active(mode == Mode.WALK and comic == null)
		explorer.visible = mode in [Mode.WALK,Mode.MAP,Mode.PAUSE,Mode.PARTY,Mode.BAG,Mode.BOOK,Mode.LIFE]
	if mode == Mode.WALK:
		explorer.set_companion(journey.party[0],journey.following)
		if life.room=="": hud.prepare(self)
	if mode == Mode.MAP:
		chart_index = _nearest_place()
	elif mode == Mode.PAUSE:
		pause_choice = 0
	queue_redraw()


func _embark() -> void:
	var resume: bool = journey.loaded and explorer == null and (HEROES[choice] == journey.hero or not journey.dive.is_empty())
	if explorer == null:
		explorer = Explorer.new()
		explorer.name = "Explorer"
		get_tree().current_scene.add_child(explorer)
	explorer.start(HEROES[choice])
	if not resume:
		journey.travel_to("town")
		journey.feet = explorer.home.spawn_position()
	var extras:=Jobs.sync_rewards(journey)
	_visit(journey.feet)
	_set_view(wide_view)
	_enter_map()
	show_help = true
	if not journey.error.is_empty(): _notice(journey.error)
	elif extras!="": _notice(extras)
	elif resume: _notice("已继续上次旅行")
	if not journey.dive.is_empty():
		dive.enter(self)
		return
	_show_changes()


func _enter_map() -> void:
	area = explorer.town.area_at(explorer.player.position)
	_refresh_rivals()
	places = explorer.town.landmarks().duplicate()
	if journey.zone in ["meadow","shore"]:
		places.append({"pos":Rivals.point(journey.zone),"title":Teams.title(journey.zone),"tag":"已胜" if journey.records.get(journey.zone,0)>0 else "邀战","trainer":true})
	for gate in gates:
		if gate.to == "town" or journey.zone == "town": continue
		places.append({"pos":gate.pos, "title":"往" + ZONE_NAMES[gate.to], "gate":true})
	life.refresh(self)
	rail.refresh(self)
	ridge.refresh(self)
	if journey.zone == "forest":
		places.append({"pos": Route.TRAINER,"title":"巡林人青岚", "tag":"已胜" if journey.trainer_won else "邀战"})
		places.append({"pos": Route.GARDEN,"title":"听潮花径", "tag":"遗窟" if journey.trainer_won else "未开"})
	grace = 1.5
	_switch(Mode.WALK)
	_save()


func _walk_world(delta: float) -> bool:
	var feet: Vector2 = explorer.player.position
	if journey.meadow:
		var land := explorer.town
		var contact: String = land.advance(delta,feet,grace <= 0)
		for id in land.positions:
			if not journey.cooldowns.has(id) and not journey.seen.has(id) and land.is_present(id) and feet.distance_to(land.positions[id]) <= 225:
				journey.discover(id)
		if not contact.is_empty():
			_start_match(contact)
			return true
		life.observe(self,delta)
		if journey.zone == "forest" and journey.trainer_won and not garden_reached and feet.distance_to(Route.GARDEN) < 89:
			garden_reached = true
			_notice("听潮花径   ·   深处传来两声钟鸣")
	for gate in gates:
		if feet.distance_to(gate.pos) < 25 and grace <= 0:
			_go(gate.to, gate.arrival)
			return true
	if journey.meadow or feet.distance_to(EAST) < 740: queue_redraw()
	return false


func _zone_name() -> String:
	return ZONE_NAMES[journey.zone]


func _travel_board() -> void:
	if routes!=null or mode!=Mode.MAP: return
	routes=preload("waypoints.gd").new()
	add_child(routes)
	routes.open(journey)
	routes.close_map.connect(_close_routes)
	routes.chosen.connect(_ride)


func _close_routes() -> void:
	routes.queue_free()
	routes=null


func _ride(zone:String,at:Vector2) -> void:
	var pin:String=routes.pinned if routes!=null else ""
	_close_routes()
	if zone in RangeMap.IDS:
		if not RangeMap.allowed(journey,zone): return
		ridge.enter(self,zone)
		if pin!="": life.focus=pin
		return
	_go(zone,at)
	if not pin.is_empty():
		if pin!="hidden": life.focus=pin
		_notice("北崖暗洞   ·   敲响磁晶，登上潜艇" if pin=="cave" else "循着方向标找到宝箱" if pin!="hidden" else "敲响两座钟，再到南侧水面找宝箱")
	if zone=="town" and at.y>620:
		_notice("抵达海铃竞技场   ·   按 Enter 进场，向北走到报名台")


func _visit(at: Vector2) -> void:
	if journey.zone in RangeMap.IDS: journey.marks["rt_visit_"+journey.zone]=true
	elif journey.meadow:
		journey.marks["visit_"+journey.zone]=true
	explorer.visit_zone(journey.zone,at,journey.cooldowns,journey.trainer_won,journey.vault,journey.marks)
	explorer.set_companion(journey.party[0],journey.following,true)
	gates = Route.gates(journey.zone)


func _go(zone: String, arrival: Vector2) -> void:
	journey.feet=explorer.player.position
	journey.travel_to(zone)
	_visit(arrival)
	_enter_map()
	match zone:
		"town": _notice("回到海铃镇，所有伙伴已恢复 HP")
		"meadow": _notice("走近精灵，图鉴就会记下它。看到足迹，停一秒试试。")
		"shore": _notice("沿潮池东行能到森林。北面的崖壁下，隐约传来铃声。")
		"vault": _notice("潮钟遗窟   ·   靠近机关按 Enter，按 M 查看路线")
		"forest": _notice("海岸森林   ·   " + ("听潮花径已开放" if journey.trainer_won else "在林间空地找到青岚，向她发起挑战"))


func _travel() -> void:
	if journey.meadow:
		_go("town", Route.gates("meadow")[0].arrival)
	else:
		_go("meadow",gates[0].arrival)


func _east() -> void:
	if ridge.active(self):
		life.focus=""
		life.open_map(self)
		return
	if rail.active(self):
		_switch(Mode.MAP)
		var pin:=Line.target(journey)
		for i in places.size():
			if places[i].get("site","")==pin: chart_index=i
		return
	if journey.zone == "town":
		_switch(Mode.MAP)
		for i in places.size():
			if places[i].title=="喷泉": chart_index=i
	elif journey.zone == "vault":
		_go(gates[0].to,gates[0].arrival)
	elif journey.zone == "forest":
		_switch(Mode.MAP)
		chart_index = places.size() - (1 if journey.trainer_won else 2)
	elif journey.zone != "town":
		_go(gates[-1].to,gates[-1].arrival)


func _near_trainer() -> bool:
	if journey.zone=="forest": return explorer.player.position.distance_to(Route.TRAINER)<=TALK_DISTANCE
	return journey.zone in ["meadow","shore"] and Rivals.nearby(journey.zone,explorer.player.position)


func _invite(from_book := "") -> void:
	if trainer_card == null:
		if from_book.is_empty() and not _near_trainer(): return
		encounter = from_book
		if encounter.is_empty() and journey.zone in ["meadow","shore"]: encounter = journey.zone
		if encounter.is_empty():
			trainer_card = preload("res://ui/trainer_card.gd").new()
		else:
			trainer_card = preload("res://ui/rival_card.gd").new()
		trainer_card.journey = journey
		add_child(trainer_card)
		if not encounter.is_empty():
			trainer_card.setup(encounter,Teams.team(encounter),journey.records.get(encounter,0))
		trainer_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		trainer_card.enter.connect(_fight_trainer)
		trainer_card.closed.connect(_leave_trainer)
		trainer_card.manage.connect(_open_party)
	_switch(Mode.INVITE)
	trainer_card.show()
	trainer_card.queue_redraw()


func _leave_trainer() -> void:
	trainer_card.queue_free()
	trainer_card = null
	encounter = ""
	if book!=null: _book()
	else: _enter_map()


func _fight_trainer() -> void:
	trainer_card.hide()
	var opponents: Array = trainer_card.rivals
	for rival in opponents: journey.discover(rival.id)
	_save()
	_create_duel()
	duel.contest_id = encounter
	duel.contest_title = Teams.title(encounter)
	duel.via_book = book!=null
	duel.start_trainer(journey.party,opponents)
	if encounter.is_empty():
		duel.trainer_finished.connect(_settle_trainer.bind(journey.party.duplicate()))
	else:
		duel.trainer_finished.connect(_settle_extra.bind(journey.party.duplicate(),encounter))


func _settle_trainer(state: Dictionary, lineup: Array) -> void:
	var first := not journey.trainer_won
	duel.summary = journey.finish_trainer(state)
	if first and journey.trainer_won:
		_visit(explorer.player.position)
	_settlement(lineup)


func _settlement(lineup: Array) -> void:
	# 开战时只复制队列顺序，结算后仍能逐槽配对原实例。首发倒下或同种伙伴不影响比对。
	if not duel.summary.is_empty():
		# 未结算的比赛只消耗临时库存，返回或关闭时保留开战前的进度。
		for key in Journey.Supplies.BATTLE:
			var spent:int=stock_start.get(key,0)-duel.item_bag.get(key,0)
			if spent>0: journey.bag[key]=maxi(0,journey.bag.get(key,0)-spent)
		life.after_battle=Jobs.settlement(journey,duel.state)
		if not life.after_battle.is_empty(): duel.prize_report=life.after_battle
	duel.show_training(lineup)
	duel.xp_report = journey.last_report
	duel.unlock_report = journey.unlock_report
	_save()


func _open_bag() -> void:
	_switch(Mode.BAG)
	bag_panel = preload("satchel.gd").new()
	bag_panel.journey = journey
	add_child(bag_panel)
	bag_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bag_panel.closed.connect(_close_bag)
	bag_panel.used.connect(_after_item)


func _close_bag() -> void:
	bag_panel.queue_free()
	bag_panel = null
	grace = 1.0
	_switch(Mode.WALK)


func _after_item() -> void:
	_save()
	_show_changes()


func _show_changes() -> void:
	if journey.evolutions.is_empty(): return
	var events := journey.evolutions.duplicate(true)
	journey.evolutions.clear()
	_play_evolution(events)


func _play_evolution(events: Array) -> void:
	if events.is_empty() or comic != null: return
	# 展厅回放和已存盘的进化共用同一演出，只改变当前页面的输入焦点。
	if explorer != null: explorer.set_active(false)
	comic = preload("evolution.gd").new()
	add_child(comic)
	comic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	comic.finished.connect(_end_comic)
	_cue("evolve")
	comic.play(events)


func _end_comic() -> void:
	comic.queue_free()
	comic = null
	if mode == Mode.WALK:
		grace = 1.4
		explorer.set_active(true)
	if bag_panel != null: bag_panel.queue_redraw()
	queue_redraw()


func _context() -> String:
	var site:=ridge.near(self)
	if site!="": return site
	if rail.active(self): return rail.closest(self)
	var feet := explorer.player.position
	if journey.zone == "vault": return explorer.town.interaction(feet)
	if journey.zone == "forest" and journey.trainer_won and feet.distance_to(Route.GARDEN) <= 89: return "entry"
	return ""


func _interact() -> void:
	var which := _context()
	if which!="" and ridge.sites.has(which):
		ridge.interact(self,which)
		return
	if rail.active(self):
		rail.interact(self,which)
		return
	match which:
		"entry": _go("vault",Route.VAULT_WEST)
		"bell_a","bell_b","hidden":
			var result := journey.vault_action(which)
			_enter_map()
			_notice(result)
		"elite","boss":
			_save()
			_create_duel()
			duel.start_vault(journey.party,which)
			duel.trainer_finished.connect(_settle_vault.bind(journey.party.duplicate()))


func _settle_vault(state: Dictionary, lineup: Array) -> void:
	duel.summary = journey.finish_vault(state)
	if state.outcome == "lost":
		_visit(journey.feet)
	_settlement(lineup)


func _objective() -> String:
	var v := journey.vault
	if not v.bell_a or not v.bell_b:
		return "敲响南北潮钟    %d / 2" % (int(v.bell_a)+int(v.bell_b))
	if not v.elite: return "双钟齐鸣    ·    击败守桥精英"
	if not v.boss: return "封印解除    ·    前往东侧祭坛"
	return "遗窟已通关    ·    可重战巨龟"


func _field_guide() -> void:
	_switch(Mode.GUIDE)
	guide = preload("res://ui/field_guide.gd").new()
	add_child(guide)
	guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	guide.closed.connect(_close_guide)
	if guide.has_signal("locate"): guide.connect("locate",_guide_route)
	guide.browse(journey)


func _guide_route(id:String) -> void:
	_close_guide()
	life.locate(self,id)


func _close_guide() -> void:
	guide.queue_free()
	guide = null
	_switch(Mode.WALK)


func _review_file() -> String:
	var root := get_tree().root
	return root.get_meta("review_file", "" if root.has_meta("journey_file") else "user://folio-review.cfg")


func _store_review() -> void:
	folio_at = gallery.selected
	if not FolioReview.store(_review_file(), marks, folio_at):
		push_warning("精灵展厅验收标记保存失败")


func _open_motion() -> void:
	if mode not in [Mode.SELECT,Mode.WALK]: return
	if mode==Mode.WALK: _save()
	previous_mode = mode
	_switch(Mode.MOTION)
	motion_room = preload("motion_room.gd").new()
	add_child(motion_room)
	motion_room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	motion_room.closed.connect(_close_motion)
	motion_room.practice.connect(_try_motion)


func _close_motion() -> void:
	motion_room.queue_free()
	motion_room = null
	grace = 1
	_switch(previous_mode)


func _try_motion(index: int) -> void:
	motion_room.hide()
	_create_duel()
	duel.start_motion(index)


func _enter_gallery() -> void:
	previous_mode = mode
	var path := _review_file()
	if not path.is_empty():
		folio_at = FolioReview.restore(path, marks)
	_switch(Mode.GALLERY)
	gallery = preload("gallery.gd").new()
	add_child(gallery)
	gallery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gallery.closed.connect(_close_gallery)
	gallery.changed.connect(_store_review)
	gallery.trial_requested.connect(_try_sample)
	gallery.replay_requested.connect(_play_evolution)
	gallery.setup(Showcase.entries(),marks,folio_at)
	portraits_ready = Showcase.LIST.size()


func _close_gallery() -> void:
	_store_review()
	gallery.queue_free()
	gallery = null
	grace = 1.0
	_switch(previous_mode)


func _try_sample(index: int) -> void:
	_store_review()
	gallery.hide()
	_create_duel()
	var unit := Showcase.sample(index)
	if gallery.detail:
		unit.art = gallery.shown_art()
		unit.name = gallery.shown_name()
	duel.start_trial(unit)


func _challenge() -> void:
	if challenge == null:
		challenge = preload("challenge.gd").new()
		challenge.journey = journey
		add_child(challenge)
		challenge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		challenge.enter.connect(_challenge_boss)
		challenge.closed.connect(_leave_challenge)
		challenge.manage.connect(_open_party)
	challenge.show()
	challenge.queue_redraw()
	_switch(Mode.BRIEF)


func _leave_challenge() -> void:
	challenge.queue_free()
	challenge = null
	_enter_map()


func _challenge_boss() -> void:
	challenge.hide()
	_save()
	_create_duel()
	duel.start_boss(journey.party)
	duel.boss_finished.connect(_settle_boss.bind(journey.party.duplicate()))


func _settle_boss(state: Dictionary, lineup: Array) -> void:
	duel.summary = journey.finish_boss(state)
	_settlement(lineup)


func _create_duel() -> void:
	life.after_battle=""
	_switch(Mode.DUEL)
	duel = load("res://ui/duel_view.gd").new()
	duel.arena = journey.zone
	duel.region=journey.zone
	stock_start=journey.bag.duplicate()
	duel.item_bag=stock_start.duplicate()
	add_child(duel)
	duel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	duel.return_requested.connect(_back_to_town)
	duel.retry_requested.connect(_retry)
	duel.inspect_requested.connect(_inspect_catch)
	duel.cue.connect(_cue)


func _open_party() -> void:
	if ridge.brief!=null: ridge.brief.hide()
	if rail.card!=null: rail.card.hide()
	if desk!=null: desk.hide()
	if book!=null: book.hide()
	if challenge != null: challenge.hide()
	if trainer_card != null: trainer_card.hide()
	_switch(Mode.PARTY)
	team_panel = preload("party_view.gd").new()
	add_child(team_panel)
	team_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	team_panel.browse(journey)
	team_panel.changed.connect(_save)
	team_panel.replay_requested.connect(_play_evolution)
	team_panel.closed.connect(_close_party)


func _close_party() -> void:
	team_panel.queue_free()
	team_panel = null
	if dive.chart!=null: dive.port(self)
	elif rail.card!=null: rail.brief(self,rail.card.ticket)
	elif ridge.brief!=null: ridge.preview(self,ridge.brief.ticket)
	elif desk!=null: _cup()
	elif challenge != null: _challenge()
	elif trainer_card != null: _invite()
	elif book!=null: _book()
	else: _switch(Mode.WALK)


func _start_match(species := "") -> void:
	if mode != Mode.WALK:
		return
	if not species.is_empty(): journey.discover(species)
	_save()
	_create_duel()
	if not species.is_empty():
		var wild_level:int=WILD_LEVEL.get(journey.zone,1)
		if journey.zone in RangeMap.IDS: wild_level=RangeMap.LEVEL[journey.zone]
		if life.room!="": wild_level=4 if life.room=="grotto" else 5
		duel.start_wild(journey.party,species,wild_level,journey.zone)
		duel.wild_finished.connect(_settle.bind(journey.party.duplicate()))


func _settle(state: Dictionary, lineup: Array) -> void:
	var party_size := journey.party.size()
	var stored := journey.storage.size()
	duel.summary = journey.finish(state)
	if journey.zone in RangeMap.IDS and duel.summary!="" and state.outcome in ["won","caught"] and state.teams[1][0].id==RangeMap.PICKS[journey.zone]:
		journey.marks[RangeMap.flag(journey.zone,"wild")]=true
		journey.cooldowns.erase(state.teams[1][0].id)
	if life.room!="" and state.teams[1][0].id==Jobs.RARE.get(life.room,"") and state.outcome in ["won","caught"] and duel.summary!="":
		journey.marks[life.room+"_wild"]=true
	new_slot = -1
	if state.outcome=="caught":
		new_storage = journey.storage.size()>stored
		if new_storage: new_slot = stored
		elif journey.party.size()>party_size: new_slot = party_size
	if state.outcome == "lost":
		journey.travel_to("town")
		if life.room!="": life.exit_room(self,false)
		else: _visit(journey.feet)
	_settlement(lineup)


func _back_to_town() -> void:
	var note: String = duel.summary
	if life.after_battle!="": note = (note+"    ·    " if note.length()<24 else "")+life.after_battle
	duel.hide()
	duel.queue_free()
	duel = null
	if dive.chart!=null:
		dive.after_battle(self)
		return
	if practice:
		practice=false
		_switch(Mode.WALK)
		if tuning: _open_tuning()
		else: _open_simulator()
		return
	if desk!=null:
		_resume_cup()
		return
	if motion_room != null:
		_switch(Mode.MOTION)
		motion_room.show()
		motion_room.queue_redraw()
		return
	_show_changes()
	if gallery != null:
		_switch(Mode.GALLERY)
		gallery.show()
		gallery.queue_redraw()
		return
	if challenge != null:
		_challenge()
		return
	if trainer_card != null:
		trainer_card.queue_free()
		trainer_card = null
		encounter = ""
	if book!=null:
		_book()
		return
	if life.room!="": _switch(Mode.WALK)
	else: _enter_map()
	if not note.is_empty(): _notice(note)


func _set_view(wide: bool) -> void:
	# 两档均为整数倍，避免缩放过程中角色的像素忽粗忽细。
	wide_view = wide
	explorer.camera.zoom = Vector2.ONE if wide else Vector2(2,2)
	explorer.camera.force_update_scroll()


func _toggle_follow() -> void:
	journey.following = not journey.following
	explorer.set_companion(journey.party[0],journey.following)
	_save()
	if mode==Mode.WALK: _notice("首发跟随已开启" if journey.following else "首发跟随已关闭")
	queue_redraw()


func _shortcut(i: int) -> void:
	if lab_mode and i in [5,6,7]:
		_switch(Mode.WALK)
		match i:
			5: _start_match()
			6: _enter_gallery()
			7: _open_motion()
		return
	if i==1:
		_toggle_follow()
		return
	_switch(Mode.WALK)
	match i:
		0: _field_guide()
		2: _travel()
		3: _east()
		4: _challenge()
		5: _book()
		6: life.journal(self)
		7: life.outfit(self)
		8: _set_view(not wide_view)
		9: _switch(Mode.MAP)


func _navigate_pause(key: Key) -> void:
	var down := key in [KEY_DOWN,KEY_S]
	var up := key in [KEY_UP,KEY_W]
	var left := key in [KEY_LEFT,KEY_A]
	var right := key in [KEY_RIGHT,KEY_D]
	if key==KEY_TAB:
		pause_choice = posmod(pause_choice+1,3+Hud.TOOLS.size())
	elif pause_choice<3:
		if up or down: pause_choice = posmod(pause_choice+(1 if down else -1),3)
		elif left or right: pause_choice = 3+pause_choice*2+int(left)
	else:
		var n := pause_choice-3
		if up or down: pause_choice = 3+posmod(n+(2 if down else -2),Hud.TOOLS.size())
		elif (left and n%2==0) or (right and n%2==1): pause_choice = mini(2,floori(n/2.0))
		elif left or right: pause_choice += 1 if right else -1


func _pause_action() -> void:
	if pause_choice>=3:
		_shortcut(pause_choice-3)
		return
	match pause_choice:
		0: _switch(Mode.WALK)
		1:
			_save()
			_switch(Mode.SELECT)
		2: _request_quit()


func _card(i: int) -> Rect2:
	return Rect2(368 + 284*i, 181 - (10 if i == choice else 0), 260, 345)


func _menu_item(i: int) -> Rect2:
	return Hud.CHOICES[i]


func _map_line(i: int) -> Rect2:
	if i<0 or i>=places.size() or floori(i/10.0)!=floori(chart_index/10.0): return Rect2(-1000,-1000,0,0)
	return Rect2(902, 177 + (i%10)*30, 278, 29)


const PAGE_BACK := Rect2(899,480,77,32)
const PAGE_NEXT := Rect2(1104,480,77,32)


func _map_page(step:int) -> void:
	var pages:=ceili(places.size()/10.0)
	if pages<=1: return
	chart_index=posmod(floori(chart_index/10.0)+step,pages)*10
	queue_redraw()


func _on_chart(pos: Vector2) -> Vector2:
	return MAP_BOX.position + pos * MAP_BOX.size / HARBOR.get_size()


func _point(event: InputEventMouse, click: bool) -> void:
	if mode == Mode.PAUSE or (mode == Mode.WALK and (event.position.y < 148 or pointer.y < 148)):
		queue_redraw()
	pointer = event.position
	match mode:
		Mode.SELECT:
			for i in 2:
				if _card(i).has_point(pointer):
					choice = i
					if click:
						_embark()
					return
			if lab_mode and click and MOTION_ROOM.has_point(pointer): _open_motion()
			elif lab_mode and click and FOLIO.has_point(pointer): _enter_gallery()
			elif click and START.has_point(pointer):
				_embark()
			elif click and LEAVE.has_point(pointer):
				_request_quit()
		Mode.WALK:
			if click:
				if life.room=="cavern":
					if Rect2(30,22,227,52).has_point(pointer): rail.leave_cave(self)
					elif INVITE.has_point(pointer): rail.cave_input(self,0,true)
					return
				if ridge.shortcut(self,0,pointer): return
				if rail.special(self,0,pointer): return
				if life.click(self,pointer): return
				if BOOK_KEY.has_point(pointer): _book()
				elif BAG_KEY.has_point(pointer): _open_bag()
				elif not _context().is_empty() and INVITE.has_point(pointer): _interact()
				elif _near_trainer() and INVITE.has_point(pointer): _invite()
				elif MENU_KEY.has_point(pointer): _switch(Mode.PAUSE)

				elif TEAM_KEY.has_point(pointer): _open_party()
				elif MAP_KEY.has_point(pointer): life.open_map(self)

		Mode.MAP:
			for i in places.size():
				if _map_line(i).has_point(pointer) or pointer.distance_to(_on_chart(places[i].pos)) < 19:
					chart_index = i
			if click and ROUTES.has_point(pointer): _travel_board()
			elif click and CLOSE_MAP.has_point(pointer): _switch(Mode.WALK)
			elif click and PAGE_BACK.has_point(pointer): _map_page(-1)
			elif click and PAGE_NEXT.has_point(pointer): _map_page(1)
		Mode.PAUSE:
			for j in Hud.TOOLS.size():
				if Hud.TOOLS[j].has_point(pointer):
					pause_choice = j+3
					if click: _shortcut(j)
					return
			for i in PAUSE_ITEMS.size():
				if _menu_item(i).has_point(pointer):
					pause_choice = i
					if click:
						_pause_action()
					return


func _open_console() -> void:
	if console!=null or mode!=Mode.WALK or comic!=null: return
	console=preload("test_console.gd").new()
	add_child(console)
	console.open(self)
	console.closed.connect(_close_console)
	console.chosen.connect(_execute_test)
	explorer.set_active(false)


func _close_console() -> void:
	console.hide()
	console.queue_free()
	console=null
	explorer.set_active(true)
	queue_redraw()


func _execute_test(tab:int,i:int,level:int) -> void:
	_close_console()
	match tab:
		0: testing.jump(self,testing.REGIONS[i])
		1: testing.tool(self,i)
		2: testing.summon(self,Habitats.IDS[i],level)
		3: _open_simulator()
		4: _screening()
		5: _open_tuning()
		6: testing.mountain(self,i)
		7: _open_rare()


func _open_rare() -> void:
	if rare_room!=null: return
	if explorer!=null: explorer.set_active(false)
	rare_room=load("res://ui/rare_room.gd").new()
	add_child(rare_room)
	rare_room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rare_room.closed.connect(_end_rare)


func _end_rare() -> void:
	rare_room.hide()
	rare_room.queue_free()
	rare_room=null
	if mode==Mode.WALK: _open_console()
	queue_redraw()


func _screening() -> void:
	if theater!=null: return
	if explorer!=null: explorer.set_active(false)
	theater=load("res://ui/ultimate_room.gd").new()
	add_child(theater)
	theater.cue.connect(_cue)
	theater.closed.connect(_end_screening)


func _end_screening() -> void:
	theater.hide()
	theater.queue_free()
	theater=null
	if mode==Mode.WALK: _open_console()
	queue_redraw()


func _open_tuning() -> void:
	simulator=load("res://ui/dive_lab.gd").new()
	add_child(simulator)
	simulator.open(testing)
	simulator.closed.connect(_leave_simulator)
	simulator.begin.connect(_tune_battle)
	explorer.set_active(false)


func _tune_battle(single:bool) -> void:
	simulator.hide()
	simulator.queue_free()
	simulator=null
	if not single:
		testing.prepare_dive(self)
		return
	testing.begin(self)
	tuning=true
	practice=true
	_create_duel()
	duel.contest_id="sandbox"
	duel.contest_title="单场试战"
	duel.item_bag={"revive":3,"potion":6,"group":3,"tonic":3,"cleanse":3}
	var fighters:Array=testing.cast_team() if testing.sample_team else journey.party.duplicate(true)
	for u in fighters: u.hp=u.max_hp
	var hard:=testing.depth>0
	match testing.boss:
		0: duel.start_boss(fighters,hard)
		1: duel.start_vault(fighters,"boss",hard)
		2: duel.start_reactor(fighters,hard)
		3: duel.start_whale(fighters,testing.presets,testing.depth)
		4: duel.start_beetle(fighters,hard)
	if testing.charged: duel.fill_ultimate()


func _open_simulator() -> void:
	tuning=false
	testing.begin(self)
	simulator=load("res://ui/test_arena.gd").new()
	add_child(simulator)
	simulator.open(testing,journey.party)
	simulator.closed.connect(_leave_simulator)
	simulator.fight.connect(_simulate)
	explorer.set_active(false)


func _leave_simulator() -> void:
	tuning=false
	simulator.hide()
	simulator.queue_free()
	simulator=null
	_open_console()


func _simulate(whale:bool) -> void:
	simulator.hide()
	simulator.queue_free()
	simulator=null
	practice=true
	_create_duel()
	duel.contest_id="sandbox"
	duel.contest_title="模拟对战"
	duel.item_bag={"revive":3,"potion":6,"group":3,"tonic":3,"cleanse":3}
	if whale: duel.start_whale(testing.lineups[0],[])
	else: duel.start_dive(testing.lineups[0],testing.lineups[1],[])


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if simulator!=null:
		simulator.handle(event)
		return
	if _sound_input(event): return
	if rare_room!=null:
		rare_room.handle(event)
		return
	if theater!=null:
		theater.handle(event)
		return
	if mode==Mode.SELECT and not lab_mode:
		var rare_key:bool=event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R
		var rare_click:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and RARE_KEY.has_point(event.position)
		if rare_key or rare_click:
			_open_rare()
			return
		var hot:bool=event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_U
		var icon:bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and SCREENING_KEY.has_point(event.position)
		if hot or icon:
			_screening()
			return
	if mode==Mode.DIVE:
		dive.handle(event)
		return
	if console!=null:
		console.handle(event)
		return
	if comic != null:
		comic.handle(event)
		return
	if routes!=null:
		routes.handle(event)
		return
	if mode==Mode.CUP:
		desk.handle(event)
		return
	if mode==Mode.LIFE:
		life.panel.handle(event)
		return
	if mode == Mode.MOTION:
		motion_room.handle(event)
		return
	if mode == Mode.BAG:
		bag_panel.handle(event)
		return
	if mode == Mode.GUIDE:
		guide.handle_input(event)
		return
	if mode == Mode.BOOK:
		book.handle(event)
		return
	if mode == Mode.INVITE:
		trainer_card.handle(event)
		return
	if mode == Mode.BRIEF:
		challenge.handle(event)
		return
	if mode == Mode.GALLERY:
		gallery.handle(event)
		return
	if mode == Mode.DUEL:
		if testing.original!=null and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F6 and duel.runner.phase!="result":
			duel.fill_ultimate()
			return
		duel.handle_input(event)
		return
	if mode == Mode.PARTY:
		team_panel.handle_input(event)
		return
	if event is InputEventMouseMotion:
		_point(event, false)
		return
	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_LEFT:
			_point(event, true)
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	pointer = Vector2(-10, -10)
	queue_redraw()
	var key: int = event.keycode
	if lab_mode and key==KEY_K and mode in [Mode.SELECT,Mode.WALK] and life.room=="":
		_open_motion()
		return
	var accept := key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	var backward := key in [KEY_LEFT, KEY_UP, KEY_A, KEY_W]
	var forward := key in [KEY_RIGHT, KEY_DOWN, KEY_D, KEY_TAB]
	match mode:
		Mode.SELECT:
			if backward or forward: choice = 1-choice
			if key in [KEY_1, KEY_2]: choice = key-KEY_1
			if lab_mode and key == KEY_V: _enter_gallery()
			elif accept: _embark()
			elif key == KEY_ESCAPE: _request_quit()
		Mode.WALK:
			if key==KEY_F2:
				_open_console()
				return
			if life.room=="cavern":
				rail.cave_input(self,key,accept)
				return
			if ridge.shortcut(self,key): return
			if rail.special(self,key): return
			if life.key_room(self,key,accept): return
			if key == KEY_Q: life.journal(self)
			elif key == KEY_U: life.outfit(self)
			elif key == KEY_ESCAPE: _switch(Mode.PAUSE)
			elif key == KEY_Y: _toggle_follow()
			elif key == KEY_J: _challenge()
			elif key == KEY_N: _book()
			elif lab_mode and key == KEY_V: _enter_gallery()
			elif key == KEY_G: _travel()
			elif key == KEY_F: _field_guide()
			elif key == KEY_I: _open_bag()
			elif accept and not _context().is_empty(): _interact()
			elif accept and life.interact(self): return
			elif key == KEY_L: _east()
			elif _near_trainer() and (accept or key == KEY_T): _invite()
			elif key == KEY_P: _open_party()
			elif lab_mode and key == KEY_B: _start_match()
			elif key in [KEY_M, KEY_TAB]: life.open_map(self)
			elif key == KEY_Z: _set_view(not wide_view)
			elif key == KEY_H:
				show_help = not show_help
				elapsed = 0
		Mode.MAP:
			if key in [KEY_ESCAPE, KEY_M, KEY_TAB] or accept: _switch(Mode.WALK)
			elif key==KEY_T: _travel_board()
			elif key==KEY_B:
				_travel_board()
				routes.open_ridge()
			elif key in [KEY_Q,KEY_E]: _map_page(-1 if key==KEY_Q else 1)
			elif (forward or backward) and not places.is_empty():
				chart_index = posmod(chart_index + (1 if forward else -1), places.size())
		Mode.PAUSE:
			if key == KEY_ESCAPE: _switch(Mode.WALK)
			elif lab_mode and key in [KEY_B,KEY_V,KEY_K]: _shortcut(5+[KEY_B,KEY_V,KEY_K].find(key))
			elif key in Hud.KEYS_CODE and (not lab_mode or key not in [KEY_N,KEY_Q,KEY_U]): _shortcut(Hud.KEYS_CODE.find(key))
			elif key in [KEY_P,KEY_I]:
				_switch(Mode.WALK)
				if key==KEY_P: _open_party()
				else: _open_bag()
			elif accept: _pause_action()
			else: _navigate_pause(key)


func _draw() -> void:
	if mode==Mode.DIVE: return
	if mode in [Mode.CUP,Mode.LIFE,Mode.DUEL,Mode.PARTY,Mode.GALLERY,Mode.BRIEF,Mode.GUIDE,Mode.INVITE,Mode.BAG,Mode.MOTION]:
		return
	if mode == Mode.SELECT:
		_draw_station()
		_sound_key()
		return
	if mode == Mode.WALK:
		_draw_walk()
	else:
		draw_rect(VIEW, Color("081d37a8"))
		match mode:
			Mode.MAP: _draw_chart()
			Mode.PAUSE:
				_draw_pause()
				_sound_key()


func _button(box: Rect2, label: String, active: bool, size_px := 23) -> void:
	var fill := GOLD if active else BLUE
	panel(box, fill, WHITE if active else Color("739699"))
	caption(label, box.get_center(), size_px, INK if active else PAPER)
	if active:
		for side in [-1, 1]:
			diamond(box.get_center()+Vector2(side*(box.size.x/2-28), 0), 5, BRASS)


func _draw_station() -> void:
	var scroll := 86 + roundi(20*sin(clock*0.17))
	draw_texture_rect_region(HARBOR, VIEW, Rect2(0, scroll, 1536, 864))
	draw_rect(VIEW, Color("0b27475d"))
	draw_primitive(PackedVector2Array([Vector2.ZERO, Vector2(1280,0), Vector2(1280,720), Vector2(0,720)]),
		PackedColorArray([Color("071c423f"), Color("071c423f"), Color("071c42a5"), Color("071c42a5")]),
		PackedVector2Array())
	for i in 29:
		var p := Vector2(fposmod(173*i + clock*7,1280), fposmod(i*i*59 - clock*13,720))
		star(p, 3 + i%4, Color(1,0.93,0.62,0.55+0.38*sin(clock*2+i*31)))
	# 两张试稿仅取人物区域，保留选角与职业无关的规则。
	panel(Rect2(466, 29, 348, 89), BLUE)
	for side in [-1, 1]:
		var x: int = 640+side*139
		star(Vector2(x,72), 11, GOLD)
		diamond(Vector2(x+side*15,72), 3, PAPER)
	caption("海 铃 镇", Vector2(640,73), 56, PAPER, title_face, 4)
	caption("选择主角", Vector2(640,140), 23, WHITE, heavy, 6)
	for i in 2:
		var box := _card(i)
		var pos := box.get_center()
		var active := i == choice
		var color := GOLD if active else Color("9faeae")
		var stripe := SEA if active else BLUE
		if active:
			plaque(box.grow(5), Color("ffe39a"), 17)
		panel(box, PAPER, color)
		var portrait := Rect2(box.position + Vector2(13,8), Vector2(234,273))
		draw_texture_rect_region(TRAVELERS, portrait, PORTRAITS[i])
		plaque(Rect2(box.position + Vector2(6,275), Vector2(box.size.x-12,64)), stripe, 8)
		draw_rect(Rect2(box.position + Vector2(5,275), Vector2(box.size.x-10,3)), INK)
		caption(["男主", "女主"][i], pos + Vector2(0,134), 25, WHITE)
		for sign_dir in [-1,1]:
			diamond(pos+Vector2(sign_dir*79,134), 5, color)
		if active:
			var emblem := box.position + Vector2(20,23)
			diamond(emblem, 31, INK)
			diamond(emblem, 27, GOLD)
			diamond(emblem, 24, BLUE)
			bell(emblem + Vector2(0,roundf(2*sin(4*clock))), 2)
		else:
			plaque(box.grow(-4), Color("112b452a"))
	var resume: bool = journey.loaded and explorer == null and HEROES[choice] == journey.hero
	_button(START, "继续远征" if not journey.dive.is_empty() else "继续旅行" if resume else "出 发", true, 28)
	if not journey.loaded:
		caption("和炭团獾、浪花獭一起，去海边找寻精灵的足迹",Vector2(640,534),18,PAPER,heavy,5)
	elif explorer == null:
		var info := _zone_name()+"   ·   收集 %d / %d" % [journey.collection().size(),Meadow.Species.WILD.size()]
		caption(info if resume else "共用队伍，从海铃镇出发",Vector2(640,535),18,WHITE,heavy,5)
	if START.has_point(pointer):
		draw_rect(START.grow(-10), Color("fff5ce60"), 2)
	if not lab_mode:
		panel(Rect2(27,28,235,46),BLUE,GOLD,false)
		caption("珍稀形态   ·   0.2.11",Vector2(145,51),18,PAPER)
		panel(SCREENING_KEY,SEA if SCREENING_KEY.has_point(pointer) else BLUE,TEAL,false)
		key_hint("U","终极技试映",SCREENING_KEY.get_center(),PAPER)
		panel(RARE_KEY,SEA if RARE_KEY.has_point(pointer) else BLUE,GOLD,false)
		key_hint("R","珍稀馆",RARE_KEY.get_center(),GOLD)
	if lab_mode:
		panel(FOLIO, SEA if FOLIO.has_point(pointer) else BLUE, TEAL, false)
		key_hint("V", "精灵展厅   ·   50 族", FOLIO.get_center(), TEAL)
		panel(MOTION_ROOM,SEA if MOTION_ROOM.has_point(pointer) else BLUE,GOLD,false)
		key_hint("K", "动作验收   ·   5 只", MOTION_ROOM.get_center(), GOLD)
	panel(LEAVE, BLUE, Color("bbcfbd"), false)
	caption("退出", LEAVE.get_center(), 18, GOLD if LEAVE.has_point(pointer) else PAPER)
	key_hint("← →", "选择", Vector2(497,666))
	key_hint("Enter", "确认", Vector2(639,666))
	key_hint("F11", "全屏", Vector2(786,666))


func _draw_walk() -> void:
	if life.room!="":
		if life.room!="cavern": life.draw(self)
		rail.draw(self)
		return
	if journey.meadow and journey.zone!="vault":
		_draw_nearby()
	_road_signs()
	hud.top(self)
	life.draw(self)
	rail.draw(self)
	ridge.draw(self)
	Hud.frame(self,BOOK_KEY,Hud.GLASS if BOOK_KEY.has_point(pointer) else Hud.IVORY,Hud.DEEP)
	Hud.key(self,"N","挑战手册",BOOK_KEY.get_center())
	var action := _context()
	var prompt:=life.action_label(self)
	if not journey.error.is_empty():
		Hud.notice(self,journey.error)
	elif ridge.active(self) or action in ridge.sites:
		if not action.is_empty(): Hud.prompt(self,ridge.label(self,action))
		if message_time>0: Hud.notice(self,message)
		elif show_help: Hud.hint_strip(self)
		elif ridge.active(self): Hud.notice(self,RangeMap.Story.objective(journey))
	elif rail.active(self):
		if not action.is_empty(): Hud.prompt(self,Line.title(self,action))
		if message_time>0: Hud.notice(self,message)
		elif show_help: Hud.hint_strip(self)
		else: Hud.notice(self,Line.objective(journey))
	elif not action.is_empty():
		var label: String = {"entry":"进入潮钟遗窟","bell_a":"敲响北潮钟","bell_b":"敲响南潮钟","hidden":"拾取隐藏宝箱","elite":"迎战守桥精英","boss":"再战潮钟巨龟" if journey.vault.boss else "挑战潮钟巨龟"}[action]
		Hud.prompt(self,label)
	elif prompt!="":
		Hud.prompt(self,prompt)
		if message_time>0: Hud.notice(self,message)
	elif _near_trainer():
		if journey.zone=="forest": Hud.prompt(self,"再战青岚" if journey.trainer_won else "接受青岚的挑战")
		else: Hud.prompt(self,"邀战 · "+Teams.title(journey.zone))
	elif message_time > 0: Hud.notice(self,message)
	elif show_help: Hud.hint_strip(self)


func _covers_player(center: Vector2, size_px: Vector2) -> bool:
	var screen := explorer.get_global_transform_with_canvas()
	var feet := screen * explorer.player.position
	var scale_px := explorer.camera.zoom.x
	var hero_box := Rect2(feet-Vector2(21,47)*scale_px,Vector2(42,50)*scale_px)
	return hero_box.intersects(Rect2(center-size_px*0.5,size_px).grow(4))


func _road_signs() -> void:
	if journey.zone=="vault" and _context().is_empty() and not _covers_player(Vector2(1080,110),Vector2(352,44)):
		Hud.info(self,Rect2(904,88,352,44),_objective())
	var screen := explorer.get_global_transform_with_canvas()
	for gate in gates:
		var pt: Vector2 = screen*gate.pos
		if not VIEW.has_point(pt): continue
		var west: bool = gate.pos.x < 768
		var label: String = "← " + ZONE_NAMES[gate.to] if west else ZONE_NAMES[gate.to] + " →"
		var at := Vector2(clampf(pt.x,95,1185),clampf(pt.y-57,170,620))
		if at.x<295 and at.y<220: at.y=222
		if not _covers_player(at,Vector2(162,40)):
			Hud.info(self,Rect2(at-Vector2(81,20),Vector2(162,40)),label)
		diamond(pt,10,INK)
		diamond(pt,7,GOLD)
	if journey.zone != "forest": return
	var person: Vector2 = screen * Route.TRAINER
	if VIEW.has_point(person):
		var label_at := Vector2(clampf(person.x,96,1184),maxf(169,person.y-63*explorer.camera.zoom.x-17))
		if _covers_player(label_at-Vector2(0,16),Vector2(168,72)):
			label_at.y = minf(person.y+51,590)
		Hud.info(self,Rect2(label_at-Vector2(84,19),Vector2(168,38)),"青岚   ·   可再战" if journey.trainer_won else "巡林人   ·   青岚")
		if not journey.trainer_won:
			diamond(label_at-Vector2(0,35+sin(clock*4)*3),15,GOLD)
			caption("!",label_at-Vector2(0,35+sin(clock*4)*3),18,INK)
	var garden: Vector2 = screen * Route.GARDEN
	if VIEW.has_point(garden) and area != "听潮花径":
		var at := Vector2(clampf(garden.x,114,1166),clampf(garden.y-52,162,608))
		if _covers_player(at,Vector2(216,40)): return
		Hud.info(self,Rect2(at-Vector2(108,20),Vector2(216,40)),"潮钟遗窟入口" if journey.trainer_won else "击败青岚后开放")


func _draw_nearby() -> void:
	var feet: Vector2 = explorer.player.position
	var screen := explorer.get_global_transform_with_canvas()
	for id in explorer.town.positions:
		if journey.cooldowns.has(id) or not explorer.town.is_present(id): continue
		var pos: Vector2 = explorer.town.positions[id]
		if feet.distance_to(pos) > 245: continue
		var label: Vector2 = screen*(pos-Vector2(0,float(Meadow.SIZES.get(id,44))+(22 if id in ["ray","spark"] else 5)))
		label.y -= 20
		if label.y < 100 or label.x < 70 or label.x > 1210: continue
		if (label.x < 550 and label.y < 150) or (label.x < 270 and label.y < 215): continue
		if _covers_player(label,Vector2(112,34)): continue
		if life.observed.has(id) and not journey.marks.has("watch_"+id) and Jobs.count(journey,"watch")<3:
			var origin:=label+Vector2(-47,16)
			draw_rect(Rect2(origin,Vector2(94,6)),INK)
			draw_rect(Rect2(origin+Vector2.ONE,Vector2(92*minf(1,life.observed[id]),4)),Hud.MINT)
		var data: Array = Meadow.Species.DATA[id]
		var tint: Color = preload("duel_view.gd").ELEMENT_COLORS[data[1]]
		Hud.frame(self,Rect2(label-Vector2(56,17),Vector2(112,34)),Hud.IVORY,Hud.RIM,false)
		diamond(label+Vector2(-34,0),15,tint)
		caption(data[1],label+Vector2(-34,0),14,INK)
		caption(data[0],label+Vector2(12,0),mini(17,floori(78.0/data[0].length())),Hud.INK)


func _draw_chart() -> void:
	Hud.frame(self,Rect2(57,50,1166,620))
	Hud.frame(self,MAP_BOX.grow(8),Hud.GLASS,Hud.RIM,false)
	var ground: Texture2D = HARBOR
	if journey.zone == "meadow": ground = Meadow.GROUND
	elif journey.meadow: ground = explorer.town.ground_texture
	draw_texture_rect(ground, MAP_BOX, false)
	var known := journey.collection()
	for i in places.size():
		var at := _on_chart(places[i].pos)
		var active := i == chart_index
		var color := Hud.ACCENT if active else (Hud.MINT if places[i].has("gate") or places[i].has("site") else Hud.IVORY)
		if active: diamond(at, 28, WHITE)
		diamond(at, 22, INK)
		diamond(at, 18, color)
		caption(str(i+1), at, 17, INK)
		var line := _map_line(i)
		if not line.has_area(): continue
		if active: plaque(line,Hud.MINT,6)
		caption("%02d" % (i+1),line.get_center()+Vector2(-108,0),18,Hud.RUST)
		var id: String = places[i].get("species","")
		var name_text:String=places[i].title
		if id!="" and not journey.seen.has(id) and not known.has(id):
			name_text="未知痕迹" if Habitats.trace_in(id,journey.zone) else "未见精灵"
		caption(name_text,line.get_center(),mini(18 if places.size()>=10 else 21,floori(line.size.y)-1),Hud.INK)
		if Meadow.Species.is_scarce(journey.zone,id):
			star(line.get_center()+Vector2(-71,0),7,GOLD)
		if id in known:
			caption("已获",line.get_center()+Vector2(99,0),15,Hud.DEEP)
		elif id in journey.seen:
			caption("借用" if id in ["ember","tide"] and not journey.marks.has("adopted") else "见过",line.get_center()+Vector2(99,0),15,Hud.SUB)
		elif id in Habitats.DATA:
			caption("静观" if Habitats.trace_in(id,journey.zone) else "接触",line.get_center()+Vector2(99,0),15,Hud.DEEP)
		elif places[i].has("tag"):
			caption(places[i].tag,line.get_center()+Vector2(99,0),15,Hud.DEEP)
	if places.size()>10:
		for pair in [[PAGE_BACK,"Q  ‹"],[PAGE_NEXT,"›  E"]]:
			plaque(pair[0],Hud.MINT if pair[0].has_point(pointer) else Hud.GLASS,6)
			caption(pair[1],pair[0].get_center(),18,Hud.INK)
		caption("%d / %d"%[1+floori(chart_index/10.0),ceili(places.size()/10.0)],Vector2(1040,496),17,Hud.SUB)
	if journey.zone in RangeMap.IDS:
		var tip:String=RangeMap.TIPS[journey.zone] if places[chart_index].get("site","")=="wild" else "B   区域进度与委托"
		caption(tip,Vector2(1040,525),16,Hud.RUST)
	if journey.zone=="vault":
		caption(_objective(),Vector2(1040,517),16,Hud.RUST)
	if journey.zone in WILD_LEVEL:
		var focus: String = places[chart_index].get("species","")
		var hint := "沿沙路向东前往海岸森林" if journey.zone=="shore" else "向东可达退潮石滩"
		if journey.zone in ["magnet","rail"]: hint="沿路靠近标记，按 Enter 互动"
		if journey.zone=="forest":
			hint = "花径尽头按 Enter 入遗窟" if journey.trainer_won else "靠近青岚，按 Enter 邀战"
		if places[chart_index].has("trainer"): hint = "靠近后按 Enter 邀战"
		if not focus.is_empty():
			var temper: String = explorer.town.behavior(focus)
			var act: String = explorer.town.activity(focus)
			var extra := "稀有   ·   " if Meadow.Species.is_scarce(journey.zone,focus) else ""
			hint = extra + temper + "   ·   " + act
			if temper=="胆小": hint += "   ·   从侧面靠近"
			elif temper=="护巢": hint += "   ·   小心追赶"
		if Habitats.trace_in(focus,journey.zone) and not explorer.town.is_present(focus):
			hint=Habitats.spot_in(focus,journey.zone)+" · 在痕迹旁停一秒"
		if journey.cooldowns.has(focus):
			var seconds := ceili(journey.cooldowns[focus])
			hint = "约 %d 秒后再出现" % seconds if seconds>0 else "离开栖息地后再回来看看"
		caption(hint,Vector2(1040,531),mini(16,floori(284.0/maxi(hint.length(),1))),Hud.RUST)
	if journey.zone == "town":
		var east := _on_chart(EAST)
		Hud.frame(self,Rect2(east-Vector2(94,19),Vector2(115,38)),Hud.MINT,Hud.DEEP,false)
		caption("草原 →",east-Vector2(37,0),18,Hud.INK)
		caption("从喷泉向东可达滨海草原",Vector2(1040,531),16,Hud.RUST)
	var instruction:=life.route_message if life.route_time>0 else ""
	if instruction=="" and ridge.active(self): instruction=RangeMap.Story.objective(journey)
	if instruction=="" and rail.active(self): instruction=Line.objective(journey)
	if instruction=="" and (journey.tracked=="adopt" or journey.tracked in Jobs.IDS): instruction=life.direction(self,journey.tracked)
	if instruction!="":
		var w:float=clampf(heavy.get_string_size(instruction,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+40,342,753)
		Hud.info(self,Rect2(478-w*.5,568,w,45),instruction,16)
	var here := _on_chart(explorer.player.position)
	draw_circle(here, 14+2*sin(clock*4), Color("fff5dbb0"))
	draw_circle(here, 9, INK)
	draw_circle(here, 6, CORAL)
	caption(_zone_name(), Vector2(1040,107), 36, Hud.INK, title_face)
	var district: String = explorer.town.area_at(explorer.player.position)
	if district == _zone_name() and journey.zone in WILD_LEVEL:
		district = "野生精灵   ·   Lv.%d" % WILD_LEVEL[journey.zone]
	caption(district, Vector2(1040,155),19,Hud.DEEP)
	Hud.frame(self,CLOSE_MAP,Hud.MINT)
	Hud.key(self,"Esc","返回"+ZONE_TAGS[journey.zone],CLOSE_MAP.get_center(),true)
	var path_title:="潮汐站  →  跨海列车  →  雾礁岛  →  磁砂海岸  →  高架铁路  →  深海发电所" if rail.active(self) else "海铃镇   →   滨海草原   →   退潮石滩   →   海岸森林   →   潮钟遗窟"
	if ridge.active(self): path_title="锈潮群山    ·    货运站   →   峡谷   →   矿场   →   船坞   →   维修区   →   机库"
	caption(path_title,Vector2(477,75),17,Hud.DEEP)
	draw_circle(Vector2(348,647),7,WHITE)
	draw_circle(Vector2(348,647),5,CORAL)
	caption("你的位置",Vector2(399,647),16,Hud.INK)
	diamond(Vector2(501,647),7,Hud.ACCENT)
	caption("所选地点",Vector2(553,647),16,Hud.INK)
	plaque(ROUTES,Hud.MINT if ROUTES.has_point(pointer) else Hud.GLASS,6)
	caption("T   世界地图  ·  快旅",ROUTES.get_center(),17,Hud.DEEP)


func _draw_pause() -> void:
	Hud.more(self)
