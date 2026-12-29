extends SceneTree
## 同一路径先用 0.2.14 写，再用 0.2.15 的真实选角界面读写。第三进程核对重读结果。
const Journey=preload("res://core/journey.gd")
var file:=""
var checks:=0
var errors:=0
var shot_dir:=""


func _initialize()->void:
	var opts:=OS.get_cmdline_user_args()
	if opts.size()<2 or not opts[1].is_valid_int():
		quit(2)
		return
	file="user://field-check-"+opts[1]+".json"
	root.set_meta("audio_file","")
	root.set_meta("journey_file",file)
	if opts.size()>2: shot_dir=opts[2]
	_run.call_deferred(opts[0])


func _check(ok:bool,label:String)->void:
	checks+=1
	if ok: return
	errors+=1
	push_error("P22 continue "+label)


func _photo(label:String)->void:
	if shot_dir=="": return
	await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(shot_dir.path_join(label+".png"))==OK,label)


func _key(k:int)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	root.push_input(e,true)


func _run(phase:String)->void:
	var t=Journey.new()
	t.restore(file)
	if phase=="--write":
		_check(not t.loaded and not FileAccess.file_exists(file),"独立样本")
		if errors:
			quit(1)
			return
		t.hero="c2"
		t.bag.crystal=3
		t.bag.potion=58
		t.coins=3481
		t.party[1].nickname="小水滴"
		t.boss_won=true
		t.trainer_won=true
		t.vault.bell_a=true
		t.vault.bell_b=true
		t.vault.elite=true
		t.vault.boss=true
		for key in ["adopt_start","adopt_ember","adopt_tide","visit_meadow","isle_power","isle_boss","rt_hangar_boss","visit_port","bay_boss","bay_portal","sky_door","sky_intro","sky_boss","sky_altar","visit_plumetown"]:
			t.marks[key]=true
		_check(t.adopt_pair(),"收养")
		t.travel_to("depot")
		t.feet=Vector2(491,452)
		_check(t.save(),"原版保存")
	elif phase in ["--play","--read"]:
		_check(t.loaded and t.hero=="c2" and t.party.size()==2,"旧档角色")
		_check(t.marks.has_all(["sky_altar","adopted","rt_hangar_boss","bay_boss","isle_boss"]) and t.boss_won and t.vault.boss,"原有首胜和委托")
		_check(t.party[1].nickname=="小水滴" and t.coins==3481 and t.bag.crystal==3,"名称货币和道具")
		if phase=="--play":
			_check(not t.marks.has("story_bread"),"旧档没有尾声标记")
			change_scene_to_file("res://main.tscn")
			await scene_changed
			var c=current_scene.get_node("Interface/Outing")
			c.set_process(false)
			_key(KEY_ENTER)
			c.explorer.set_physics_process(false)
			var j=c.journey
			_check(j.loaded and c.course.current=="" and c.film==null and j.zone=="depot","不强制重播")
			_check(c.explorer.player.position==Vector2(491,452),"站台续行")
			c.message_time=0
			await _photo("passengers")
			c._go("plumetown",Vector2(772,423))
			_check(c.course.current=="epilogue" and j.marks.has("story_bread"),"尾声补完")
			c.message_time=0
			c._process(.02)
			_check(c.film!=null and c.film.IDS[c.film.reel]=="epilogue","原档可触发尾声动画")
			c.film.set_process(false)
			c.film._process(9.08)
			await _photo("bread")
			_key(KEY_ESCAPE)
			_check(c.film==null and c.explorer._active,"跳过后可走动")
			c._go("depot",Vector2(491,452))
			await _photo("homecoming")
			c._go("meadow",Vector2(426,484))
			c.message_time=0
			_check(c._context()=="field","可复访果树")
			_key(KEY_ENTER)
			_check(j.bag.potion==60 and j.marks.has("field_meadow_tree"),"原进度上互动")
			_key(KEY_ENTER)
			_check(j.bag.potion==60,"不能重复领")
			c._save()
			if c.sound.audible:
				c.sound.audible=false
				c.sound.stop_all()
				await create_timer(.25,true,false,true).timeout
		else:
			_check(t.marks.has_all(["field_meadow_tree","story_bread"]) and t.zone=="meadow","新标记重读")
			_check(t.bag.potion==60,"奖励重读")
	else:
		_check(false,"模式")
	print("P22_CONTINUE %s checks=%d errors=%d"%[phase,checks,errors])
	quit(1 if errors else 0)
