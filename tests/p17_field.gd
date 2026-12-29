extends SceneTree
## 用隔离旅行通过 Enter 和控制台在所有能力点交互，检验站位、队员、标记和一次性奖励。
const Trip=preload("res://core/test_trip.gd")
const Forms=preload("res://core/forms.gd")
const Growth=preload("res://battle/growth.gd")
const SKY_ELEMENTS:=["火","水","木","雷","土","风","冰","光","暗","无"]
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


func _exercise(site:String, helper_name:="") -> void:
	var key:=Line.flag(t.zone,site)
	var row:Array=Line.Power.POINTS[t.zone][site]
	var item:String=row[1]
	var start:int=t.coins if item=="coins" else t.bag.get(item,0)
	_check(Line.Power.can_use(t,site) and not t.marks.has(key),"队伍符合 "+key)
	_press(site)
	if errors: return
	_check(t.marks.has(key) and t.field_cast.get("key","")==key,"地图生效 "+key+" "+ui.message)
	_check((t.coins if item=="coins" else t.bag.get(item,0))==start+row[2],"首次奖励 "+key)
	if helper_name.is_empty():
		await _hold(33,"power-"+t.zone+"-"+site)
	else:
		_check(ui.message.begins_with(helper_name),helper_name+" 实际参与 "+key)
	var cash:int=t.coins
	var inventory:Dictionary=t.bag.duplicate()
	_press(site)
	_check(t.coins==cash and t.bag==inventory and not Line.Power.can_use(t,site),"不能重复领 "+key)


func _sky_helpers() -> void:
	# 第二次逐点交互。每系两处分别由两位天空伙伴协助，验证跨界后的属性识别。
	var visits:={}
	var families:={}
	for zone: String in Line.Power.POINTS:
		ui._go(zone,Vector2(-1,-1))
		for site: String in Line.Power.POINTS[zone]:
			var element:=Line.Power.element(zone,site)
			var n:int=visits.get(element,0)
			_check(element in SKY_ELEMENTS and n<2,"能力点属性 "+zone+" "+site)
			if errors: return
			var family:="sky%02d"%(1+2*SKY_ELEMENTS.find(element)+n)
			visits[element]=n+1
			families[family]=true
			# 交替用进化前一刻、进化当级和满级队员，不能把野外能力绑到招式或阶段上。
			var level:int=[9,10,19,20,40][(families.size()-1)%5]
			ui.testing.summon(ui,family,level)
			var unit:Dictionary=t.party[0]
			var stage:=int(level>=10)+int(level>=20)
			_check(unit.id==family and unit.level==level and unit.stage==stage and unit.name==Forms.title(family,stage),family+" 成长与首发")
			await _exercise(site,unit.name)
			if errors: return
	_check(visits.size()==10 and families.size()==20,"天空二十族覆盖十系")


func _tour()->void:
	_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	var real=ui.journey
	var digest:=FileAccess.get_sha256(path)
	var saved=JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(Journey.VERSION==17 and saved is Dictionary and saved.get("version")==17 and not digest.is_empty(),"隔离基档 V17")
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
			await _exercise(id)
			if errors: return
			unique[Line.Power.element(z,id)]=true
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
	await _sky_helpers()
	if errors: return
	_command(9)
	_check(t.field_cast.is_empty() and not t.marks.has("rt_hangar_skill"),"重置跨界试用")
	_command(8)
	_check(Growth.MAX_LEVEL==40 and t.zone=="hangar" and t.party.size()==6 and t.party.all(func(u):return u.level==40),"机库满级六人队")
	for member:Dictionary in t.party:
		var moves:=Growth.skills(member)
		_check(member.stage==Forms.count_for(member.id)-1 and member.hp==member.max_hp,member.id+" 终形满血")
		_check(moves.size()==10 and moves[8].signature and moves[8].level==5 and moves[8].upgraded
			and moves[9].advanced and moves[9].level==25 and Growth.valid_moves(member,member.moves),member.id+" 十招与有效配招")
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
