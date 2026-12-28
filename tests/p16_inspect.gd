extends SceneTree
## 从图鉴、队伍到工坊的键盘与鼠标联测。
const Trip=preload("res://core/test_trip.gd")
const Run=preload("res://core/dive_run.gd")
const DT:=1.0/60
var ui
var checks:=0
var errors:=0
var shots:=false
var movie:=false
var frames:=0
var output:=""
var args:=OS.get_cmdline_user_args()
var path:=""


func _initialize() -> void:
	seed(160016)
	path="user://awakening-%s-%s.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	root.set_meta("journey_file",path)
	root.set_meta("review_file","")
	shots="--shots" in args
	movie="--film" in args
	output=ProjectSettings.globalize_path("res://../build").simplify_path() if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().get_base_dir()
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("awake " + reason)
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


func _shot(label:String) -> void:
	if not shots: return
	await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(output.path_join("awake-"+label+".png"))==OK,label)


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	var j=ui.journey
	j.party=Trip.cast_team(3)
	for unit in j.party: j.discover(unit.id)
	j.grant(5000)
	_check(j.buy_gear("dynamo") and j.buy_gear("ballast") and j.wear(j.party[0],"dynamo"),"新装备")
	_key(KEY_F)
	ui.guide._select(Trip.Species.WILD.find("ex44"))
	_key(KEY_U)
	_check(ui.guide.training_card!=null,"图鉴手记")
	await _shot("notes")
	_key(KEY_ENTER)
	var preview=ui.guide.training_card.preview
	preview.set_process(false)
	preview._process(.85)
	await _shot("notes-film")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK,"退出图鉴")
	_key(KEY_P)
	await _shot("party")
	_key(KEY_B)
	await _shot("advice")
	var old:Dictionary=j.party[0].duplicate(true)
	_key(KEY_ENTER)
	_check(j.party[0].gear==old.gear and Trip.Growth.valid_moves(j.party[0],j.party[0].moves),"合法四招与保留装备")
	if ui.team_panel.detail: _key(KEY_ESCAPE)
	_key(KEY_E)
	var view=ui.team_panel.outfitter
	_check(view!=null and view._id()=="dynamo","当前穿戴")
	view._select(Trip.Journey.Gear.index("ballast"))
	await _shot("compare")
	_key(KEY_ENTER)
	_check(j.party[0].get("gear","")=="ballast" and j.gear_bag.dynamo==1,"更换装备")
	_key(KEY_X)
	_check(not j.party[0].has("gear") and j.gear_bag.ballast==1,"一键卸下")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK,"退出队伍")
	ui.sound.stop_all()
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(200)
		await process_frame
	print("P16_INSPECT checks=",checks," errors=",errors)
	quit(0 if errors==0 else 1)
