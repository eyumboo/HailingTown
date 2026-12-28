extends SceneTree
## 星砂天井独立场景和键鼠交互，不载入主流程、队伍或存档。
const Site := preload("res://world/dive_site.gd")
const TOUR := "spawn west spawn east spawn dial spawn chest spawn story spawn exit west east west dial west chest west story west exit east dial east chest east story east exit dial chest dial story dial exit chest story chest exit story exit spawn"
# 刻意与制图顺序不同，验证走的是无向线段，而非检查固定密码。
const STROKES := [
	[0,2,1,0,3,5,4,3],
	[0,3,2,1,0,5,4,3],
	[0,5,3,4,2,1,0,2,3]
]
const BLOCKED := [
	Vector2(284,289), Vector2(401,453), Vector2(543,458), Vector2(384,533),
	Vector2(979,698), Vector2(1213,532), Vector2(1152,709), Vector2(855,705),
	Vector2(520,281), Vector2(1040,264), Vector2(761,177), Vector2(635,283),
	Vector2(927,283), Vector2(337,808), Vector2(997,955), Vector2(1370,412)
]
const OPEN := [
	Vector2(773,238), Vector2(850,281), Vector2(721,317), Vector2(771,530),
	Vector2(735,733), Vector2(310,234), Vector2(420,635), Vector2(658,435),
	Vector2(910,486), Vector2(1247,413), Vector2(1146,838), Vector2(1401,661)
]
var checks := 0
var errors := 0
var site: Site
var rewards: Array[Dictionary] = []
var cues: Array[String] = []
var backs := 0
var legs := 0
var sampled := 0
var reached := 0
var seeds := {}


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("P16_02 ",why," at ",site.feet," chart ",site.sky_chart," trail ",site.stroke)


func _key(key: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	event.echo = echo
	site.handle(event)


func _click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.pressed = true
	event.button_index = button
	site.handle(event)


func _arrive(id: String, hz := 60) -> void:
	_check(site.walk_to(id,hz),"走到 "+id)
	_check(site.can_stand(site.feet),"合法落脚 "+id)
	_check(site.nearby()==("" if id=="spawn" else id),"无歧义交互 "+id)
	_check(Site.VIEW.has_point(site._screen(site.feet)) and
			Rect2(Vector2.ZERO,Site.MAP_SIZE).encloses(Rect2(site.camera_origin,Site.VIEW.size/Site.ZOOM)),"镜头范围 "+id)


func _terrain() -> void:
	site.open(2,19,"a1")
	_check(site.index==2 and site.size==Vector2(1280,720) and site.NAMES[2]=="星砂天井","第三张图")
	_check(site._texture.get_size()==Site.MAP_SIZE and site._texture.resource_path=="res://art/dive_sites/sky.png","新底图")
	_check(site.sites.size()==7 and site._marks==Site.SKY_KEYS,"七处可达站位")
	for p in BLOCKED: _check(not site.can_stand(p),"深水、石柱、井沿、砂瀑 "+str(p))
	for p in OPEN: _check(site.can_stand(p),"台阶、星盘、池外侧环路 "+str(p))
	for id in site._marks:
		if id not in ["exit","dial"]: _check(not site.can_stand(site._prop(id)),"物件碰撞 "+id)
		for other in site._marks:
			if id==other: continue
			_check(site._mini(site._prop(id)).distance_to(site._mini(site._prop(other)))>26,"小图触点分离")
	var pending := {}
	for y in range(0,1024,4):
		for x in range(0,1536,4):
			if site.can_stand(Vector2(x,y)): pending[Vector2i(x,y)] = true
	var frontier := [Vector2i(site.feet.snapped(Vector2(4,4)))]
	_check(pending.erase(frontier[0]),"出生点邻域")
	var steps := [Vector2i(-4,0),Vector2i(4,0),Vector2i(0,-4),Vector2i(0,4)]
	while reached < frontier.size():
		for step in steps:
			var next: Vector2i = frontier[reached]+step
			if pending.erase(next): frontier.append(next)
		reached += 1
	_check(pending.is_empty() and reached>28000,"四像素网格洪泛无孤岛")
	var pairs := {}
	var prev := "spawn"
	for id in TOUR.split(" ").slice(1):
		_arrive(id,[30,60,120][legs%3])
		pairs[prev+"-"+id] = true
		prev = id
		legs += 1
	_check(pairs.size()==42 and not site.west and not site.east and site.dialog=="","沿两端实走不误触")
	# 原 16 像素寻路网格把西池后侧和月晷北面的通路误判成孤岛。
	for p in [Vector2(427,301),Vector2(406,314),Vector2(1281,251),Vector2(1349,269),Vector2(1336,281)]:
		_check(site._plot(p),"窄道可寻路 "+str(p))
		for tick in 600:
			if site._path.is_empty(): break
			site._follow_path(1./30)
		_check(site.feet.distance_to(p)<1 and site._path.is_empty(),"窄道实走 "+str(p))


func _movement(hero: String) -> void:
	site.open(2,902,hero)
	_check(site._walker._sprite.texture.resource_path=="res://art/"+hero+".png","主角 "+hero)
	var arrows := site._bearings()
	_check(arrows.has("west") and arrows.has("east"),"初到提示两侧日月晷")
	if arrows.has("west"):
		_click(arrows.west.get_center())
		_check(site._destination=="west","屏外方向指路")
		_click(Vector2.ZERO,MOUSE_BUTTON_RIGHT)
		_check(site._path.is_empty(),"手动取消")
	_click(site._mini(site._prop("west")))
	_check(site._destination=="west","小地图指路")
	var valid := true
	for i in 900:
		if site._path.is_empty(): break
		var previous := site.feet
		site._process(1./60)
		sampled += 1
		valid = valid and site.can_stand(site.feet) and site.feet.distance_to(previous)<=2.81
	_check(valid and site.nearby()=="west" and not site.west,"鼠标走到日晷，无越界或自动交互")
	var drift := 0.0
	valid = true
	for i in 48:
		var previous := site.feet
		site.advance(Vector2.UP,1./60)
		sampled += 1
		drift = maxf(drift,absf(site.feet.x-site.sites.west.x))
		valid = valid and site.can_stand(site.feet) and site.feet.distance_to(previous)<=2.81
	_check(valid and drift>14 and site.feet.y<site._prop("west").y-12,"手动正撞滑移")
	var before := site.feet
	site.advance(Vector2.ZERO,1./60)
	_check(before==site.feet,"停步")
	_arrive("dial")
	_key(KEY_E)
	_check(site.dialog=="" and not site.unlocked(),"缺星图不能连线")
	_arrive("exit")
	_key(KEY_ENTER)
	_check(not site.finished and rewards.is_empty(),"缺星图不能结算")
	var returned := backs
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_check(backs==returned+1 and rewards.is_empty(),"未结算返回仅一次")


func _seeds() -> void:
	var stories := {}
	var combinations := {}
	for n in range(1,65):
		site.open(2,n,"a1")
		var pair := Vector2i(site.sky_chart,site.tale)
		if not seeds.has(pair.x): seeds[pair.x] = n
		stories[pair.y] = true
		combinations[pair] = true
		site.open(2,n,"c2")
		_check(pair==Vector2i(site.sky_chart,site.tale),"相同种子换角色不重抽")
	_check(seeds.size()==3 and stories.size()==3 and combinations.size()==9,"三张星图、三种回声独立组合")
	for i in Site.SKY_CHARTS.size():
		var diagram: Dictionary = Site.SKY_CHARTS[i]
		var links := {}
		for pos in diagram.points:
			_check(Rect2(135,137,519,423).has_point(pos),"星点在盘面内")
			for other in diagram.points:
				if pos!=other: _check(pos.distance_to(other)>90,"选星热区分离")
		for j in diagram.stroke.size()-1:
			var a: int = diagram.stroke[j]
			var b: int = diagram.stroke[j+1]
			links[Vector2i(mini(a,b),maxi(a,b))] = true
		_check(links.size()==diagram.stroke.size()-1,"星轨不重边")
	for story in Site.TALES[2]:
		_check(story[4]<=55 and story[5]<=35 and story[4]>0 and story[5]>0,"奖励上限 "+story[0])
		_check(site.regular.get_string_size(story[1],HORIZONTAL_ALIGNMENT_LEFT,-1,19).x<=709,"回声原句不越界")


func _fragments(reverse: bool) -> void:
	var first := "east" if reverse else "west"
	var other := "west" if reverse else "east"
	_arrive(first)
	_key(KEY_E,true)
	_check(not site.west and not site.east,"忽略键盘重复")
	_key(KEY_ENTER)
	_key(KEY_E)
	_check(site.west+site.east==1 and not site.unlocked(),"重复拓片不计第二片")
	_arrive(other)
	_click(Site.ACTION.get_center())
	_check(site.west and site.east and not site.unlocked(),"双晷未解星盘")
	_check(site._bearings().has("dial"),"给中央星盘指路")
	_arrive("dial")
	_key(KEY_SPACE)
	_check(site.dialog=="dial" and site.star_moves()==[0,3],"日月可起笔")
	var start := site.feet
	site.advance(Vector2.UP,0.1)
	_key(KEY_2)
	_check(site.stroke.is_empty() and site.feet==start and not site.walk_to("chest"),"起点限制与弹窗停步")
	site.choose(0)
	_check(site.dialog=="dial" and not site.reward().relic,"星盘不复用宝匣选项")


func _undo() -> void:
	# 双贝图先过中间的桥就会走入死路。
	_key(KEY_RIGHT)
	_check(site.selection==3,"方向键选月")
	_key(KEY_LEFT)
	_key(KEY_ENTER)
	_key(KEY_4)
	_key(KEY_5)
	_key(KEY_6)
	_key(KEY_4)
	_check(site.star_moves().is_empty() and not site.unlocked() and site._sky_hint!="","走入死路可撤回")
	_key(KEY_BACKSPACE)
	_click(Vector2.ZERO,MOUSE_BUTTON_RIGHT)
	_click(Site.SKY_UNDO.get_center())
	_check(site.stroke==[0,3],"退格、右键、撤回按钮")
	_key(KEY_1)
	_check(site.stroke==[0,3],"已经点亮的边不能反向重复使用")
	_click(Site.SKY_CLOSE.get_center())
	_check(site.dialog=="" and site.stroke==[0,3] and not site.finished,"暂离保留连线")
	_arrive("exit")
	_key(KEY_ENTER)
	_check(not site.finished and not site.unlocked(),"笔画不完整不能领奖")
	_arrive("dial")
	_key(KEY_E)
	_check(site.dialog=="dial" and site.stroke==[0,3],"继续上次连线")
	_click(Site.SKY_RESET.get_center())
	_check(site.stroke.is_empty() and site.selection==0,"重来按钮")
	_click(Site.SKY_STARTS[1].get_center())
	_check(site.stroke==[3],"奖励框可选月起笔")
	_key(KEY_R)
	_check(site.stroke.is_empty(),"R 重置")


func _solve(chart: int, reverse: bool) -> void:
	var before := rewards.size()
	site.open(2,seeds[chart],"c2" if reverse else "a1")
	_fragments(reverse)
	await process_frame
	if chart==0 and not reverse: _undo()
	var path: Array = STROKES[chart].duplicate()
	if reverse: path.reverse()
	var points: Array = Site.SKY_CHARTS[chart].points
	for n in path:
		_check(n in site.star_moves(),"可选下一颗星 "+str(n))
		if reverse: _click(points[n])
		else: _key((KEY_1+n) as Key)
		await process_frame
	_check(site.stroke==path and site.dialog=="" and site.unlocked(),"不同笔画均可完整点亮")
	_check(site.reward().coins==(0 if reverse else 25) and site.reward().heal==(15 if reverse else 0),"日月决定收益")
	_key(KEY_ENTER)
	_check(site.dialog=="" and site.unlocked(),"完成不能重复取奖励")
	for id in ["chest","story"]:
		_arrive(id)
		_click(site._screen(site._prop(id))-Vector2(0,15))
		_check(site.dialog==id,"实物点击 "+id)
		_key(KEY_ESCAPE)
		_check(site.picked[id]==-1 and not site.finished,"先取消选择")
		_key(KEY_E)
		await process_frame
		if reverse: _click(Site.CHOICES[1].get_center())
		else: _key(KEY_1)
		var once := site.reward()
		_key(KEY_E)
		site.choose(1 if not reverse else 0)
		_check(site.reward()==once and site.dialog=="","单次领取 "+id)
	var take := site.reward()
	var event: Array = Site.TALES[2][site.tale]
	_check(take.potion==(2 if reverse else 0) and take.relic!=reverse,"药水与遗物")
	_check(take.coins==(0 if reverse else 25+int(event[4])) and take.heal==(15+int(event[5]) if reverse else 0),"回声与机关奖励")
	_check(rewards.size()==before,"出口前不发奖")
	_arrive("exit")
	_key(KEY_ENTER)
	site.interact()
	_key(KEY_ESCAPE)
	_check(rewards.size()==before+1 and rewards.back()==take and site.finished,"出口发一次完整奖励")
	_check(not site.auto_complete() and not site.trace_star(0),"结束后不再响应")


func _run() -> void:
	site = Site.new()
	root.add_child(site)
	site.completed.connect(func(r: Dictionary): rewards.append(r))
	site.backed.connect(func(): backs += 1)
	site.cue.connect(func(k: String): cues.append(k))
	_terrain()
	for hero in ["a1","c2"]: _movement(hero)
	_seeds()
	for chart in seeds:
		for reverse in [false,true]:
			await _solve(chart,reverse)
	for extras in [false,true]:
		var before := rewards.size()
		site.open(2,2147483646,"c2" if extras else "a1")
		_check(site.stroke.is_empty() and not site.unlocked() and not site.reward().relic,"再入清空局部探索")
		_check(site.auto_complete(extras),"自动走通")
		_check(rewards.size()==before+1 and rewards.back().relic==extras and (rewards.back().heal>0)==extras,"可跳过支线")
	for index in [0,1]:
		site.open(index,1,"a1")
		_check(site._marks==Site.KEYS and not site.sites.has("dial") and site.stroke.is_empty(),"旧图无新机关残留")
	_check(cues.has("sonar") and cues.has("switch") and cues.has("chest") and
		cues.all(func(k): return k in ["sonar","switch","chest"]),"只使用约定音效")
	_check(rewards.size()==8 and backs==2,"返回与结算互斥")
	print("P16_02 connected_samples=%d directed_routes=%d sampled_steps=%d charts=%d exits=%d backs=%d" %
			[reached,legs,sampled,seeds.size(),rewards.size(),backs])
	print("P16_02 checks=%d errors=%d" % [checks,errors])
	site.queue_free()
	quit(1 if errors else 0)
