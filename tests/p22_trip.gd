extends SceneTree
## 用两位主角、原版野战和正式按键逐个核对每个点位。自动找近处的合法脚底，避免跳过交互提示。
const Sites=preload("res://world/field_sites.gd")
const Details=preload("res://world/field_detail.gd")
const Journey=preload("res://core/journey.gd")
var path:="user://p22-field-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
var ui
var j
var errors:=0
var checks:=0
var visited:=0
var shots:=""
var recorded:={}
var ex
var steps:=0


func _initialize()->void:
	seed(15022)
	root.set_meta("journey_file",path)
	root.set_meta("audio_file","")
	root.set_meta("review_file","")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots=arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	_run.call_deferred()


func _key(k:int)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	ui._input(e)


func _check(ok:bool,reason:String)->void:
	checks+=1
	if ok: return
	errors+=1
	push_error("P22 field "+reason)


func _capture(label:String)->void:
	if shots=="" or recorded.has(label): return
	recorded[label]=true
	ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(shots.path_join(label+".png"))==OK,label)


func _stand(p:Vector2)->void:
	ex.player.position=p
	ex._follow_player()
	ex.camera.force_update_scroll()
	ui.grace=20.
	ui.message_time=0
	ui.field.tick(ui,0.03)


func _place(n:int)->bool:
	var pos:Vector2=Sites.SITES[j.zone][n][1]
	for d in range(0,60,4):
		for h in (1 if d==0 else 20):
			var xy:Vector2=(pos+d*Vector2.from_angle(h*PI/10.)).round()
			if not ex._can_stand(xy): continue
			_stand(xy)
			if ui._context()=="field" and ui.field.near(ui)==n: return true
	return false


func _play(kind:String,label:String)->void:
	var p=ui.field.page
	_check(p!=null and ui.mode==ui.Mode.LIFE,label+"打开小界面")
	if p==null: return
	p.set_process(false)
	match kind:
		"bell":
			_key(KEY_SPACE)
			_key(KEY_H)
			await _capture("windchimes")
			for h in p.order: _key(KEY_1+h)
		"fish":
			_key(KEY_H)
			_key(KEY_ENTER)
			for i in 210:
				if p.phase=="bite": break
				p._process(1./60.)
			_check(p.phase=="bite",label+"起竿")
			await _capture("fish")
			_key(KEY_ENTER)
		"nest":
			_check(p.species!="" and ex.town.is_present(p.species),label+"同区有巢主")
			_key(KEY_1)
			_key(KEY_2)
			await _capture("nest")
			_key(KEY_ENTER)
	_check(ui.field.page==null and ui.mode==ui.Mode.WALK,label+"结算")


func _bridge(z:String,n:int)->void:
	var ends:PackedVector2Array=ex.bridge_path
	_check(ends.size()==2,z+"藤桥开启")
	if ends.size()<2: return
	var a:Vector2=Sites.SITES[z][n][1]
	var b:Vector2=ends[1] if ends[0]==a else ends[0]
	_stand(a)
	var heading:=a.direction_to(b)
	var mid:=a.lerp(b,.5)
	var beyond:=false
	for i in 200:
		ex._advance(heading,1./60.)
		steps+=1
		if ex.player.position.distance_to(mid)<4.:
			if not beyond:
				_check(j.marks.has(Details.key(z,"vine")),z+"桥身可站")
				ui._save()
				var copy=Journey.new()
				copy.restore(path)
				_check(copy.loaded and copy.zone==z and Details.on_bridge(Details.bridge(z,copy.marks),copy.feet),z+"桥中读档")
				await _capture("bridge-"+z)
				beyond=true
		if ex.player.position.distance_to(b)<4.: break
	_check(beyond and ex.player.position.distance_to(b)<5.,z+"双向过桥 "+str(a))


func _run()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_key(KEY_ENTER)
	j=ui.journey
	ex=ui.explorer
	ex.set_physics_process(false)
	_check(j.party.size()==2,"两只伙伴")
	var kinds:={}
	for hero in ["a1","c2"]:
		ex.start(hero)
		ui.choice=ui.HEROES.find(hero)
		for z in Sites.SITES:
			ui._go(z,Sites.SITES[z][0][1])
			ui.course.current=""
			var order:=range(Sites.SITES[z].size())
			if z=="windgorge":
				if hero=="a1":
					_check(_place(0),"风铃前的藤桥")
					_key(KEY_ENTER)
					_check(ex.bridge_path.is_empty() and ui.message.contains("木系"),"无木系要先奏响风铃")
				order.reverse()
			for i in order:
				var row:Array=Sites.SITES[z][i]
				var k:String=row[0]
				var label:String=z+"/"+k+" "+hero
				var mark:=Details.key(z,k)
				kinds[k]=true
				if not _place(i):
					_check(false,label+"无法触发")
					continue
				visited+=1
				_check(ui.field.prompt(ui,i)!="",label+"有提示")
				_check(ui.places.any(func(x): return x.get("field","")==mark),label+"地图标识")
				if hero=="c2":
					_check(j.marks.has(mark),label+"保留结果")
					if k=="vine": await _bridge(z,i)
					continue
				await _capture("map-"+k)
				if k in ["nest","fish","grass","bloom"]:
					var id:String=ui.field._species(ui,k)
					_check(id=="" or (ex.town.positions.has(id) and ex.town.is_present(id)),label+"现有个体")
					if k=="fish" and z!="dock": _check(id!="",label+"有鱼")
				if k in ["bell","fish","nest"]:
					_key(KEY_ENTER)
					_key(KEY_ESCAPE)
					_check(not j.marks.has(mark) and ui.mode==ui.Mode.WALK,label+"取消无奖励")
				_key(KEY_ENTER)
				if k in ["bell","fish","nest"]: await _play(k,label)
				elif k=="rock" and not j.marks.has(mark):
					_key(KEY_ENTER)
					_key(KEY_ENTER)
				elif k=="vine": await _bridge(z,i)
				elif k=="trail":
					_check(ui.field.layer.track!="",label+"启动足迹")
					await _capture("following")
					_stand(ui.field.layer.destination)
				_check(j.marks.has(mark),label+"完成 "+ui.message)
				var bag:Dictionary=j.bag.duplicate()
				if k!="vine": ui.field._award(ui,k)
				_check(j.bag==bag,label+"首次奖励只领一次")
				if ui.mode!=ui.Mode.WALK:
					_check(false,label+"异常跳转")
					print("STOP ",label)
					quit(1)
					return
			await process_frame
	var backup:=Journey.new()
	ui._save()
	backup.restore(path)
	_check(backup.loaded and backup.bag==j.bag and backup.marks==j.marks,"跨区域读档")
	_check(visited==120 and kinds.size()==12,"两名主角各60个")
	ui._go("meadow",Vector2(922,449))
	_check(_place(2),"巢穴复访")
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_check(ui.duel!=null and ui.duel.state.teams[1][0].id=="ex50","投喂后进入本地野战")
	if ui.sound.audible:
		ui.sound.audible=false
		ui.sound.stop_all()
		await create_timer(.2,true,false,true).timeout
	print("P22_TRIP checks=%d errors=%d sites=%d bridge_steps=%d"%[checks,errors,visited,steps])
	quit(1 if errors else 0)
