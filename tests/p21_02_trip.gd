extends SceneTree
## 仅内存接通旅行界面。用进度标记代替战斗结算，风向仪、移动、门锁和宝箱走真实输入。
const Layout := preload("res://world/sky/layout.gd")
const STEP := 1.0/30.0
var ui
var ex
var checks := 0
var errors := 0
var frames := 0


func _initialize() -> void:
	for key in ["journey_file","review_file","rare_review_file","audio_file"]: root.set_meta(key,"")
	seed(2102)
	call_deferred("_run")


func _check(ok: bool, note: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=12: printerr("FAIL ",note)


func _key(code: Key) -> void:
	for pressed in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode=code
		ev.pressed=pressed
		root.push_input(ev,true)


func _walk_to(point: Vector2) -> void:
	var zone: String = ex.current_zone
	for i in 300:
		var at: Vector2 = ex.player.position
		if at.distance_to(point)<.2 or zone!=ex.current_zone: break
		var dir := at.direction_to(point)
		var dt := minf(STEP,at.distance_to(point)/(ex.MOVE_SPEED*ex.town.wind_speed(at,dir)))
		ex._advance(dir,dt)
		ui._process(dt)
		frames+=1
		if ex.player.position==at or ui.duel: break
	_check(zone==ex.current_zone and ex.player.position.distance_to(point)<.2,zone+" walk "+str(point))
	_check(ui.duel==null,zone+" no forced encounters")


func _through(to: String,sign_x: int,locked := false) -> void:
	var zone: String = ex.current_zone
	ui.grace=0
	for i in 330:
		ex._advance(Vector2(sign_x,0),STEP)
		ui._process(STEP)
		frames+=1
		if zone!=ex.current_zone or ui.duel or (locked and ui.grace>0): break
	if locked:
		_check(ex.current_zone==zone and ui.grace>0 and ui.sky.near(ui)==to,zone+" lock "+to)
		return
	_check(ex.current_zone==to and ui.journey.zone==to,zone+" gate "+to)
	_check(ex.player.position==Layout.GATES[to][zone][1],zone+" arrival "+to)


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_key(KEY_2)
	_key(KEY_ENTER)
	ex=ui.explorer
	ex.set_physics_process(false)
	var marks: Dictionary = ui.journey.marks
	marks.bay_portal=true
	ui._go("skydock",Layout.SPAWN.skydock)
	_check(ui.sky.active(ui) and ui.journey.file_path=="","memory journey")
	var zones := Layout.NAMES.keys()
	for i in zones.size():
		var zone: String = zones[i]
		if i>0: _through(zone,1)
		if ex.current_zone!=zone: break
		if zone=="plumetown" and ui.life.panel:
			_key(KEY_ENTER)
			_check(marks.has("sky_intro"),"arrival letter")
		var sites: Dictionary = Layout.SITES[zone]
		var crossroads := Vector2(sites.box.x,512)
		_walk_to(crossroads)
		if sites.has("beacon"):
			_walk_to(sites.beacon)
			_check(ui.sky.near(ui)=="beacon",zone+" mapped vane")
			_key(KEY_ENTER)
			_check(ui.life.panel!=null,zone+" panel")
			_key(KEY_ENTER)
			_check(not ex.town.wind_open() and ui.life.panel!=null,zone+" wrong answer")
			_key(KEY_RIGHT)
			_key(KEY_RIGHT)
			_key(KEY_ENTER)
			_check(ex.town.wind_open() and ui.life.panel==null,zone+" unlock in place")
		_walk_to(sites.box)
		_check(ui.sky.near(ui)=="box",zone+" chest")
		_key(KEY_ENTER)
		_check(Layout.done(zone,"box",marks),zone+" opened")
		var bag: Dictionary = ui.journey.bag.duplicate()
		_key(KEY_ENTER)
		_check(ui.journey.bag==bag,zone+" no duplicate")
		_walk_to(crossroads)
		if zone=="skycity":
			_through("skytemple",1,true)
			_walk_to(Vector2(sites.door.x,512))
			_walk_to(sites.door)
			_key(KEY_ENTER)
			_check(not marks.has("sky_door"),"wins required")
			marks.sky_elite=true
			marks.sky_duel=true
			_key(KEY_ENTER)
			_check(marks.has("sky_door"),"door armed")
			_walk_to(Vector2(sites.door.x,512))
		await process_frame
	_check(ui.sky.count(ui.journey)==4,"4 beacons")
	if ex.current_zone=="skytemple":
		for i in range(6,-1,-1):
			_through(zones[i],-1)
			_check(ex.town.wind_open() and Layout.done(zones[i],"box",marks),zones[i]+" return")
			await process_frame
		_walk_to(Layout.SITES.skydock.portal)
		_key(KEY_ENTER)
		_check(ex.current_zone=="sanctum" and not ex._glider.visible,"return through portal")
	print("P21-02-TRIP ",checks," checks ",errors," failed ",frames," movement frames")
	quit(1 if errors else 0)
