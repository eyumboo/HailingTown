extends SceneTree
## 用第五阶段程序真实写出的青岚首胜存档。第一次进游戏时补进化，第二次不再播放。
const Forms = preload("res://core/forms.gd")
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, why: String) -> void:
	if not ok:
		errors += 1
		push_error(why)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or not args[1].is_valid_int():
		quit(2)
		return
	var first := args[0]=="--migrate"
	var path := "user://coast-test-"+args[1]+".json"
	root.set_meta("journey_file",path)
	root.set_meta("review_file","")
	var prior: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path if first else path+".p5.bak"))
	_check(prior.version==3 and prior.trainer_won and prior.party[0].level>=5,"missing initial team")
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var ui = current_scene.get_node("Interface/Outing")
	var j = ui.journey
	_check(j.loaded and j.hero==prior.hero and j.trainer_won and j.zone=="forest","progress")
	_check(j.party.size()==prior.party.size() and j.bag==j.START_BAG,"one starter kit")
	for i in j.party.size():
		var u: Dictionary = j.party[i]
		var old: Dictionary = prior.party[i]
		_check(u.id==old.id and u.level==old.level and u.xp==old.xp and u.hp==old.hp,"unit "+str(i))
		_check(u.stage==(2 if u.level>=10 else 1 if u.level>=6 else 0) and u.name==Forms.title(u.id,u.stage),"stage "+str(i))
		for key in ["moves","points","iv"]:
			_check(u[key]==old[key].map(func(v):return int(v)),key+str(i))
		_check(u["trait"].name==old["trait"],"trait "+str(i))
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = KEY_ENTER
	root.push_input(event,true)
	_check((ui.comic!=null)==(first and j.party.any(func(u):return u.stage>0)) and j.evolutions.is_empty(),"single playback")
	_check(ui.mode==ui.Mode.WALK and ui.explorer.player.position==Vector2(prior.x,prior.y),"position")
	var updated: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(updated.version == 9 and updated.party[0].stage==j.party[0].stage and updated.trainer_won,"write before playback")
	print("P6-UPGRADE first=",first," errors=",errors)
	quit(1 if errors else 0)
