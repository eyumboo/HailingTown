extends SceneTree
## 两个潜点只实例化本层，不加载主流程或真实存档。
const Site := preload("res://world/dive_site.gd")
const TOUR := "spawn west spawn east spawn chest spawn story spawn exit west east west chest west story west exit east chest east story east exit chest story chest exit story exit spawn"
const SOLIDS := [
	[Vector2(223,222),Vector2(1155,218),Vector2(778,398),Vector2(430,662),
	Vector2(1070,670),Vector2(120,926),Vector2(755,22)],
	[Vector2(770,245),Vector2(468,537),Vector2(1071,516),Vector2(534,725),
	Vector2(1030,712),Vector2(648,352),Vector2(850,360)]
]
var checks := 0
var errors := 0
var site: Site
var rewards: Array[Dictionary] = []
var cues: Array[String] = []
var backs := 0
var legs := 0
var frames := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("P15_02 ",what," map=",site.index," feet=",site.feet)


func _key(code: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.echo = echo
	site.handle(event)


func _mouse(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.pressed = true
	event.button_index = button
	site.handle(event)


func _arrive(id: String, hz := 60) -> void:
	_check(site.walk_to(id,hz),"到达 "+id)
	_check(site.nearby() == ("" if id == "spawn" else id),"站位交互 "+id)
	_check(site.can_stand(site.feet),"脚底 "+id)
	_check(Site.VIEW.has_point(site._screen(site.feet)),"脚底可见 "+id)
	_check(Rect2(Vector2.ZERO,Site.MAP_SIZE).encloses(
			Rect2(site.camera_origin,Site.VIEW.size/Site.ZOOM)),"镜头不出界 "+id)


func _tour(index: int) -> void:
	site.open(index,7301,"a1")
	var edges := {}
	var previous := "spawn"
	for id in TOUR.split(" ").slice(1):
		_arrive(id,[30,60,120][legs%3])
		edges[previous+"-"+id] = true
		previous = id
		legs += 1
	_check(edges.size()==30,"全部六点两两通行")
	_check(site.west==0 and site.east==0 and site.picked.chest==-1 and site.picked.story==-1,
		"走过机关不误触")
	_check(not site.walk_to("nowhere"),"无效地点")


func _move(index: int, hero: String) -> void:
	site.open(index,77,hero)
	_check(site.feet==site.sites.spawn and site.size==Vector2(1280,720),"出生与视口")
	_check(site._texture.get_size()==Site.MAP_SIZE and site._texture.resource_path==Site.MAPS[index],"原图范围")
	_check(site._walker._sprite.texture.resource_path=="res://art/"+hero+".png","角色图")
	_check(not site._walker.camera and not site._walker.is_physics_processing(),"不抢场景相机或并行移动")
	for at in SOLIDS[index]:
		_check(not site.can_stand(at),"船身、礁石、深水或星仪 "+str(at))
	for id in site.sites:
		_check(site.can_stand(site.sites[id]),"安全站位 "+id)
		if id not in ["spawn","exit"]:
			_check(not site.can_stand(site._prop(id)),"机关实体 "+id)
	# 由 handle 外的持续按键驱动，松手停止。
	var press := InputEventKey.new()
	press.keycode = KEY_UP
	press.pressed = true
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	site._process(1./30)
	var release := InputEventKey.new()
	release.keycode = KEY_UP
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	var before := site.feet
	site._process(1./30)
	_check(before.y < site.sites.spawn.y and before==site.feet,"持续按键与松手")
	_arrive("west")
	var offset := 0.0
	var valid := true
	for i in 52:
		var start := site.feet
		site.advance(Vector2.UP,1.0/60)
		offset = maxf(offset,absf(site.feet.x-site.sites.west.x))
		frames += 1
		valid = valid and site.can_stand(site.feet) and site.feet.distance_to(start)<=2.81
	_check(valid and offset>14 and site.feet.y < site._prop("west").y-15,"正撞机关滑开且不穿透、不加速")
	site.advance(Vector2.ZERO,1./30)
	var held := site.feet
	site.advance(Vector2.ZERO,1./30)
	_check(held==site.feet,"碰撞后松手不漂移")
	site.open(index,99,hero)
	_arrive("exit")
	_key(KEY_ENTER)
	_check(not site.finished and not site.unlocked(),"出口需要机关")
	_key(KEY_ESCAPE)
	_check(site.finished and not site.is_processing(),"退出停步")


func _choices(index: int, hero: String, option: int) -> void:
	var n := rewards.size()
	site.open(index,8314,hero)
	var first := "west" if option==0 else "east"
	var second := "east" if option==0 else "west"
	_arrive(first)
	_key(KEY_E,true)
	_check(not site.west and not site.east,"按键重复不触发")
	_key(KEY_E)
	_check(not site.unlocked() and not site.reward().coins,"单个机关未完成")
	_arrive(second)
	_mouse(Site.ACTION.get_center())
	if index==1:
		_check(not site.unlocked() and site.west != site.east,"异色不通过")
		_key(KEY_SPACE)
		_check(site.unlocked(),"同色启动")
		_key(KEY_E)
		_check(not site.unlocked() and not site.reward().heal and not site.reward().coins,"重调解除")
		_key(KEY_E)
	_check(site.unlocked() and site.west==1+option,"首钟或镜色决定本图主奖励")
	_check(site.reward().coins==(25 if option==0 else 0) and site.reward().heal==(15 if option==1 else 0),"主奖励")
	for id in ["chest","story"]:
		_arrive(id)
		_key(KEY_ENTER)
		var start := site.feet
		site.advance(Vector2.RIGHT,0.1)
		_check(site.dialog==id and start==site.feet and not site.walk_to("exit"),"选择时停步")
		_key(KEY_ESCAPE)
		_check(not site.finished and site.dialog=="" and site.picked[id]==-1,"取消无损")
		_mouse(site._screen(site._prop(id))-Vector2(0,25))
		_check(site.dialog==id,"点实物")
		await process_frame
		if id == "story":
			if option: _key(KEY_RIGHT)
			_key(KEY_ENTER)
		else:
			_mouse(Site.CHOICES[option].get_center())
		_check(site.picked[id]==option and site.dialog=="","完成取舍")
		var once := site.reward()
		_key(KEY_E)
		site.choose(1-option)
		_check(once==site.reward() and site.dialog=="","单次领取")
		await process_frame
	_check(rewards.size()==n,"出口前不发奖")
	var result := site.reward()
	var event: Array = Site.TALES[index][site.tale]
	_check(result.coins==(25+int(event[4]) if option==0 else 0),"金币分支")
	_check(result.heal==(15+int(event[5]) if option==1 else 0),"治疗分支")
	_check(result.relic==(option==0) and result.potion==2*option,"药水和遗物二选一")
	_arrive("exit")
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	site.interact()
	_check(rewards.size()==n+1 and rewards.back()==result and site.finished,"出口仅发一次")
	_check(not site.auto_complete(),"结束后不能重放")


func _navigation(index: int) -> void:
	site.open(index,851,"c2")
	var bearings := site._bearings()
	_check(bearings.has("west") and bearings.has("east"),"初到可见两组方向")
	if bearings.has("west") and bearings.has("east"):
		_check(not bearings.west.intersects(bearings.east),"方向标不重叠")
		_mouse(bearings.east.get_center())
		_check(site._destination=="east","方向标可寻路")
		site._process(1./60)
		_mouse(Vector2.ZERO,MOUSE_BUTTON_RIGHT)
	_mouse(site._mini(site._prop("west")))
	_check(site._destination=="west","小地图定位")
	_mouse(Vector2.ZERO,MOUSE_BUTTON_RIGHT)
	_check(site._path.is_empty(),"取消导航")
	_mouse(Site.EXTRAS[1].get_center())
	_check(site._destination=="story","支线快捷寻路")
	var valid := true
	for tick in 1200:
		if site._path.is_empty(): break
		var previous := site.feet
		site._process(1./60)
		valid = valid and site.can_stand(site.feet) and previous.distance_to(site.feet)<=2.81
		frames += 1
	_check(valid and site.nearby()=="story" and site.dialog=="","实走至回声不自动选择")
	_key(KEY_ENTER)
	_key(KEY_2)
	var done := rewards.size()
	var backed := backs
	_mouse(Site.RETURN.get_center())
	_key(KEY_ESCAPE)
	_check(backs==backed+1 and rewards.size()==done,"返回无奖励且不重复")
	site.open(index,851,"a1")
	_check(site.reward()=={"coins":0,"heal":0,"potion":0,"relic":false},"重开无残留")
	# 礁石尖角及星仪旁斜边曾触发导航原地打转。
	var targets := [[Vector2(906,748),Vector2(891,676),Vector2(1295,509)],
		[Vector2(883,199),Vector2(1061,399),Vector2(350,227)]]
	for at in targets[index]:
		_check(site._plot(at),"边角寻路 "+str(at))
		for tick in 700:
			if site._path.is_empty(): break
			site._follow_path(1./30)
			frames += 1
		_check(site.feet.distance_to(at)<1.0 and site._path.is_empty(),"边角停靠 "+str(at))


func _random(index: int) -> void:
	var events := {}
	for seed_value in range(1,20):
		site.open(index,seed_value,"a1")
		var entry := site.tale
		events[entry] = true
		site.open(index,seed_value,"c2")
		_check(entry==site.tale,"共同事件与重开一致")
	_check(events.size()==3,"种子可抽到全部事件")
	for item in Site.TALES[index]:
		_check(item[4]+25<=80 and item[5]+15<=50,"分支上限 "+item[0])
		_check(site.regular.get_string_size(item[1],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<709,"正文宽度")
	for i in 2:
		var before := rewards.size()
		site.open(index,2147483646,"c2" if i else "a1")
		_check(site.auto_complete(i==1),"自动走通")
		_check(rewards.size()==before+1 and rewards.back().relic==(i==1),"可跳过全部支线")


func _run() -> void:
	site = Site.new()
	root.add_child(site)
	site.completed.connect(func(r: Dictionary): rewards.append(r))
	site.backed.connect(func(): backs += 1)
	site.cue.connect(func(k: String): cues.append(k))
	for i in 2:
		_tour(i)
		_navigation(i)
		_random(i)
		for hero in ["a1","c2"]:
			_move(i,hero)
			for option in 2:
				await _choices(i,hero,option)
	_check(cues.has("sonar") and cues.has("switch") and cues.has("chest"),"三类提示")
	_check(cues.all(func(key): return key in ["sonar","switch","chest"]),"音效接口")
	_check(backs==6 and rewards.size()==12,"完成与返回相互独立")
	print("P15_02 directed_routes=%d sampled_steps=%d exits=%d backs=%d" % [legs,frames,rewards.size(),backs])
	print("P15_02 checks=%d errors=%d" % [checks,errors])
	site.queue_free()
	quit(1 if errors else 0)
