extends SceneTree
## A real map change at every stop. Run --shots=<dir> [--record] to capture the 24 walks.
const Road=preload("res://ui/road_scene.gd")
const Coast=preload("res://world/route.gd")
const Rail=preload("res://core/railway.gd")
const Ridge=preload("res://world/ridge_layout.gd")
const Bay=preload("res://world/bay/layout.gd")
const SkyRoutes=preload("res://world/sky/layout.gd")
const ORDER:=["meadow","shore","forest","vault","train","magnet","rail","pump","grid","yard","rust","loft","mine","dock","port","flats","mangrove","coral","cloudfield","invertwood","windgorge","boltisle","skycity","skytemple"]
const WEST:={"meadow":Coast.MEADOW_WEST,"shore":Coast.SHORE_WEST,"forest":Coast.FOREST_WEST,"vault":Coast.VAULT_WEST}
var ui
var checks:=0
var errors:=0
var frames:=0
var output:=""
var record:=false
var region:=""
var manifest:=[]
var trip:="user://road-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]


func _initialize()->void:
	seed(230024)
	root.set_meta("journey_file",trip)
	root.set_meta("audio_file","")
	root.set_meta("review_file","")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): output=a.trim_prefix("--shots=")
		if a.begins_with("--zone="): region=a.trim_prefix("--zone=")
		if a=="--record": record=true
	if output!="": DirAccess.make_dir_recursive_absolute(output)
	_test.call_deferred()


func _check(pass_:bool,msg:String)->void:
	checks+=1
	if pass_: return
	errors+=1
	push_error("P23 road "+msg)


func _key(k:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.pressed=down
		root.push_input(e,true)


func _photo(title:String)->void:
	if output=="": return
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if title!="": _check(pic.save_png(output.path_join(title+".png"))==OK,title)
	if record:
		_check(pic.save_jpg(output.path_join("%05d.jpg"%frames),.975)==OK,"frame")
		frames+=1


func _spawn(id:String)->Vector2:
	for table in [WEST,Ridge.SPAWN,Bay.SPAWN,SkyRoutes.SPAWN]:
		if id in table: return table[id]
	return Rail.START


func _test()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	ui.sound.audible=false
	ui.sound.stop_all()
	_key(KEY_ENTER)
	var ex=ui.explorer
	ex.set_physics_process(false)
	var j=ui.journey
	_check(not ui.compact_story and not Road.available("town"),"default")
	_check(ORDER.size()==Road.MEETINGS.size()+Road.ROADS.size()+Road.CLOUDS.size(),"coverage")
	for z in ORDER:
		if region!="" and z not in region.split(","): continue
		_check(Road.available(z),"registered "+z)
		# 录像预置航线通行条件，使各地的指引与所处章节一致。
		if z=="train":
			j.trainer_won=true
			for k in ["bell_a","bell_b","elite","boss"]: j.vault[k]=true
		if z=="yard": j.marks.isle_boss=true
		if z=="port": j.marks.rt_hangar_boss=true
		if z in SkyRoutes.SPAWN:
			for k in ["bay_door","bay_boss","bay_portal","visit_skydock","sky_intro"]: j.marks[k]=true
			if z=="skytemple":
				for k in ["sky_elite","sky_duel","sky_door"]: j.marks[k]=true
		ui._go(z,_spawn(z))
		if not record and z in Road.MEETINGS and ui.message_time>0:
			ui.queue_redraw()
			await _photo("both-"+z)
		if not record: ui.message_time=0.
		ui.show_help=false
		ui.grace=50.
		_check(ui.roadside!=null and ui.roadside.zone==z and ui.roadside.hero=="a1" and ui.roadside.at==ex.player.position,"arrival "+z)
		_check(ex._active and ex.town==ui.roadside.get_parent() and ui.roadside.artist!=null,"layer "+z)
		_check((ui.course.current!="")==(z in Road.MEETINGS),"dialogue "+z)
		manifest.append({"id":z,"seconds":6,"title":ui.ZONE_NAMES.get(z,z),"tracks":ui.sound.THEMES[ui._music()],"cues":Road.CUES[z]})
		if not record and z in Road.MEETINGS:
			ui._notice("抵达"+ui.ZONE_NAMES[z])
			_check(ui._caption_visible(),"notice and opening line "+z)
			ui._process(.015)
			_check(ui.course.clock>0 and ui.message_time>0,"play together "+z)
			ui.message_time=0.
			_key(KEY_F8)
		var layer=ui.roadside
		var heard:=[]
		layer.cue.connect(func(key): heard.append(key))
		var marks:Dictionary=j.marks.duplicate(true)
		for step in 180:
			ui._process(1./30.)
			var label:String="road-"+z if step==85 else ""
			if record or label!="": await _photo(label)
		ui._process(.01)
		_check(heard.size()==Road.CUES[z].size() and heard.all(func(k): return k in ui.sound.CUES),"timed sound "+z)
		_check(ui.mode==ui.Mode.WALK and ui.film==null and ex._active,"never modal "+z)
		_check(not is_instance_valid(layer) or layer.is_queued_for_deletion(),"exit "+z)
		await process_frame
		if z in ui.sky.BEACONS: j.marks["sky_beacon_"+z]=true
		ui._visit(ex.player.position)
		_check(not is_instance_valid(ui.roadside),"single autoplay "+z)
		var old:Dictionary=j.marks.duplicate(true)
		var reward:int=j.coins
		_key(KEY_F8)
		_check(is_instance_valid(ui.roadside) and ui.roadside.zone==z,"F8 "+z)
		_check(j.coins==reward and j.marks==old and old.has_all(marks.keys()),"no new reward "+z)
		ui._process(.3)
		var feet:Vector2=ex.player.position
		for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			ex._advance(dir,.05)
			if feet!=ex.player.position: break
		_check(ex.player.position!=feet and ui.roadside.at==feet,"can walk "+z)
		await process_frame
	ui._go("town",Vector2(760,440))
	await process_frame
	_check(not is_instance_valid(ui.roadside) and ui.film==null,"cancel on departure")
	if output!="":
		var f:=FileAccess.open(output.path_join("takes.json"),FileAccess.WRITE)
		f.store_string(JSON.stringify(manifest,"  "))
		f.close()
	print("P23_ROAD checks=%d errors=%d maps=%d frames=%d"%[checks,errors,manifest.size(),frames])
	quit(1 if errors else 0)
