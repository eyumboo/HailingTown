extends SceneTree
## 用隔离旅行通过 Enter 和控制台在所有能力点交互，检验站位、队员、标记和一次性奖励。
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
	seed(170017)
	path="user://nature-%s-%s.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	root.set_meta("journey_file",path)
	root.set_meta("review_file","")
	shots="--shots" in args
	movie="--film" in args
	output=ProjectSettings.globalize_path("res://../build").simplify_path() if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().get_base_dir()
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("P17_FIELD " + reason)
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


func _frame(label:="") -> void:
	if movie or (shots and label!=""):
		await process_frame
		if shots and label!="":
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png(output.path_join("rust-"+label+".png"))==OK,label)
	frames+=1


func _hold(n:int,label:="") -> void:
	for i in n:
		ui._process(DT)
		if ui.theater!=null: ui.theater._process(DT)
		await _frame(label if i==n-1 else "")


const Line=preload("res://core/rust_line.gd")
const Journey=preload("res://core/journey.gd")
var t
var entry:=0


func _at(id:String)->bool:
	if not ui.ridge.sites.has(id): return false
	var pt:Vector2=ui.ridge.sites[id]
	var x=ui.explorer
	for n in 8:
		for k in 16:
			var pos:=pt+Vector2.from_angle(TAU*k/16.0)*(n*10)
			if x._can_stand(pos):
				x.player.position=pos
				if ui._context()!=id: continue
				x._follow_player()
				x.camera.force_update_scroll()
				x.set_companion(t.party[0],t.following,true)
				return true
	return false


func _press(id:String)->void:
	_check(ui.mode==ui.Mode.WALK and _at(id),"可接近 "+t.zone+" "+id)
	if errors: return
	_key(KEY_ENTER)


func _command(n:int) -> void:
	_key(KEY_F2)
	_key(KEY_7)
	for i in n: _key(KEY_RIGHT)
	_key(KEY_ENTER)


func _tour()->void:
	_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	var real=ui.journey
	var digest:=FileAccess.get_sha256(path)
	_command(0)
	t=ui.journey
	_check(ui.testing.original==real and t!=real,"隔离旅行")
	var unique:={}
	var count:=0
	for z in Line.Power.POINTS:
		if errors: return
		ui._go(z,Vector2(-1,-1))
		_command(10)
		_check(ui.mode==ui.Mode.WALK and t.zone==z,"回到站点 "+z)
		for id in Line.Power.POINTS[z]:
			var row:Array=Line.Power.POINTS[z][id]
			var item:String=row[1]
			var start:int=t.coins if item=="coins" else t.bag.get(item,0)
			var key:String=Line.flag(z,id)
			_check(Line.Power.can_use(t,id) and not t.marks.has(key),"队伍符合 "+key)
			_press(id)
			if errors: return
			_check(t.marks.has(key) and t.field_cast.get("key","")==key,"地图生效 "+key+" "+ui.message)
			_check((t.coins if item=="coins" else t.bag.get(item,0))==start+row[2],"首次奖励 "+key)
			await _hold(33,"power-"+z+"-"+id)
			var cash:int=t.coins
			var inventory:Dictionary=t.bag.duplicate()
			_press(id)
			_check(t.coins==cash and t.bag==inventory and not Line.Power.can_use(t,id),"不能重复领 "+key)
			if errors: return
			unique[row[0]]=true
			count+=1
			if z=="rail" and id=="skill2":
				_key(KEY_M)
				_key(KEY_T)
				_key(KEY_H)
				await _hold(1,"power-map")
				_key(KEY_ESCAPE)
				_key(KEY_ESCAPE)
	_check(count==20 and unique.size()==10,"十个属性二十次")
	_command(9)
	_check(t.zone=="yard" and t.field_cast.is_empty() and not t.marks.has("rt_hangar_skill"),"重置试用")
	_command(8)
	_check(t.zone=="hangar" and t.party.size()==6 and t.party.all(func(u):return u.level==20),"机库六人队")
	_check(ui.ridge.brief!=null,"直接打开天牛备战")
	_key(KEY_ESCAPE)
	_key(KEY_F2)
	_key(KEY_BACKSPACE)
	_check(ui.journey==real and real.zone=="town" and FileAccess.get_sha256(path)==digest,"恢复原档")


func _run()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	await _tour()
	if ui.sound!=null:
		ui.sound.stop_all()
		if not movie and DisplayServer.get_name()!="headless":
			OS.delay_msec(300)
			await process_frame
	print("P17_FIELD checks=",checks," errors=",errors," frames=",frames)
	quit(0 if errors==0 else 1)
