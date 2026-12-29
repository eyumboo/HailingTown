extends SceneTree
## Tests the real T menu and the timeline used during play. --shots=<dir> --record
## captures 30 fps with the in-game timing sheet, for tools/story_preview.py.
const ORDER := ["prologue","adopt","crab","turtle","isle","deer","beetle","mother","skydock","eclipse","letters","epilogue"]
const NEW := ["prologue","crab","turtle","isle","deer","beetle","mother","skydock","epilogue"]
var ui
var movie
var checks:=0
var errors:=0
var frames:=0
var shots:=0
var output:=""
var record:=false
var capture:=""
var manifest:=[]
var cues:=[]
var trip:="user://reels-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]


func _initialize()->void:
	seed(230015)
	root.set_meta("journey_file",trip)
	root.set_meta("audio_file","")
	root.set_meta("review_file","")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): output=a.trim_prefix("--shots=")
		if a.begins_with("--clip="): capture=a.trim_prefix("--clip=")
		if a=="--record": record=true
	if output!="": DirAccess.make_dir_recursive_absolute(output)
	_test.call_deferred()


func _check(pass_:bool,msg:String)->void:
	checks+=1
	if pass_: return
	errors+=1
	push_error("P23 "+msg)


func _key(k:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.pressed=down
		root.push_input(e,true)


func _click(point:Vector2)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=point
		e.pressed=down
		root.push_input(e,true)


func _photo(title:String,frame:=false)->void:
	if output=="": return
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	_check(pic.get_size()==Vector2i(1280,720),"1280 x 720")
	if title!="":
		_check(pic.save_png(output.path_join(title+".png"))==OK,title)
		shots+=1
	if frame:
		_check(pic.save_jpg(output.path_join("%05d.jpg"%frames),.98)==OK,"frame")
		frames+=1


func _id()->String:
	return movie.IDS[movie.reel] if movie.reel>=0 else ""


func _test()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	ui.sound.audible=false
	ui.sound.stop_all()
	_key(KEY_T)
	movie=ui.film
	movie.set_process(false)
	movie.cue.connect(func(key): cues.append(key))
	_check(movie.preview and movie.choice==0 and movie.page==0 and movie.hero=="a1","opening menu")
	for i in 4:
		_check(movie.page==i,"page")
		await _photo("")
		await _photo("program-%d"%i)
		for j in 3:
			_key(KEY_1+j)
			_check(_id()==ORDER[i*3+j],"number")
			_key(KEY_SPACE)
			movie._process(1.)
			_check(movie.paused and movie.sec==0,"pause")
			_click(movie.BAR.get_center())
			_check(absf(movie.sec-movie.LENGTH[movie.reel]*.5)<.02,"seek")
			_key(KEY_LEFT)
			_check(absf(movie.sec-movie.LENGTH[movie.reel]*.5+3)<.02,"step")
			await _photo("a1-"+_id())
			_key(KEY_R)
			_check(movie.sec==0. and not movie.paused,"replay")
			_key(KEY_ESCAPE)
			_check(movie.reel==-1 and movie.page==i,"back to page")
		_key(KEY_E)
	_check(movie.page==0,"cycle")
	_click(movie._page_tab(3).get_center())
	_click(movie._box(2).get_center())
	_check(_id()=="epilogue","mouse selection")
	_click(movie.CLOSE.get_center())
	_key(KEY_RIGHT)
	_check(movie.choice==0 and movie.page==0,"wrap")
	_key(KEY_TAB)
	_check(movie.hero=="c2" and ui.choice==0,"preview independent")
	_key(KEY_N)
	for id in NEW:
		_check(_id()==id,"only new "+id)
		movie._process(movie.LENGTH[movie.reel]+.001)
	_check(movie.reel==-1,"end of new playlist")
	_key(KEY_P)
	for id in ORDER:
		_check(_id()==id,"order "+id)
		var i:int=movie.reel
		var duration:float=movie.LENGTH[i]
		var timeline=movie._book(i)
		var expected:=[]
		var prev:=0.
		for hit in timeline.CUES[id]:
			_check(hit[1] in ui.sound.CUES and hit[0]>prev and hit[0]<duration,"cue "+id)
			prev=hit[0]
			expected.append(hit[1])
		prev=0.
		for line in timeline.LINES[id]:
			_check(line[0]>=prev and line[1]-line[0]>=1.79 and line[1]<duration,"subtitle "+id)
			prev=line[1]
			var w:float=movie.heavy.get_string_size(line[3],0,-1,27).x + movie.heavy.get_string_size(line[2],0,-1,21).x
			_check(w+99<1168,"caption safe area "+id)
		_check(ui._music()==movie.MUSIC[i],"music "+id)
		manifest.append({"id":id,"seconds":duration,"title":movie.TITLES[i],"tracks":ui.sound.THEMES[ui._music()],"cues":timeline.CUES[id]})
		cues.clear()
		var count:=roundi(duration*30)
		var take:bool=capture=="" or capture==id
		for j in count:
			if j>0: movie._process(1./30.)
			var stamp:=""
			if j in [36,roundi(count*.31),roundi(count*.51),roundi(count*.71),count-46]:
				stamp="%s-%03d"%[id,j]
			if take and (record or stamp!=""): await _photo(stamp,record)
		movie._process(.034)
		_check(cues==expected,id+" fired cue sequence")
	_check(movie.reel==-1 and movie.playlist.is_empty(),"full playlist completed")
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.SELECT and ui.film==null and not FileAccess.file_exists(trip),"no write")
	if output!="":
		var f:=FileAccess.open(output.path_join("takes.json"),FileAccess.WRITE)
		f.store_string(JSON.stringify(manifest,"  "))
		f.close()
	await process_frame
	print("P23_REELS checks=%d errors=%d full=%d new=%d frames=%d shots=%d"%[checks,errors,ORDER.size(),NEW.size(),frames,shots])
	quit(1 if errors else 0)
