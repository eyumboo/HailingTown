extends SceneTree
## 只构造内存旅行和本专项隔离档，无需进主场景。
const Pair := preload("res://core/pair_work.gd")
const Art := preload("res://world/pair_sites.gd")
const PairPanel := preload("res://ui/pair_panel.gd")
const Journey := preload("res://core/journey.gd")
const Explorer := preload("res://core/explorer.gd")
const Sites := preload("res://world/field_sites.gd")
const Residents := preload("res://world/residents.gd")
const Powers := preload("res://core/field_power.gd")
const Rivals := preload("res://world/field_rivals.gd")
const Ridge := preload("res://world/ridge_layout.gd")
const Bay := preload("res://world/bay/layout.gd")
const SkyMap := preload("res://world/sky/layout.gd")
const Habits := preload("res://world/habits.gd")
const Traces := preload("res://world/traces.gd")
const Route := Journey.Route
const DIRS := [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
const REACH := 60
var errors := 0
var checks := 0
var boards := 0
var paths := 0
var casts := 0
var folder := ""


func _check(ok: bool, note: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors<=30: printerr("FAIL ",note)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	folder = OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var local := OS.get_environment("LOCALAPPDATA").replace("\\","/").simplify_path()
	if local!=folder or not (folder.ends_with("/.tools/runtime") or folder.contains("/.tools/runtime-p24-") or folder.contains("/.tools/runtime-p25-") or folder.contains("/.tools/runtime-p26-")):
		printerr("APPDATA 与 LOCALAPPDATA 应使用项目 .tools 内的独立运行目录")
		quit(1)
		return
	var kinds := []
	var exclusive := []
	_check(Pair.IDS.size()==11 and Pair.SITES.size()==11,"11 个协作点")
	for id in Pair.IDS:
		var row: Dictionary = Pair.SITES[id]
		if row.roles.size()==1: exclusive.append(row.roles[0])
		else: kinds.append_array(row.roles)
		_routes(id)
		_states(id)
		_rewards(id)
	_check(kinds==["水","火","无","雷","冰","光","木","风","暗","土"],"本版五组属性")
	_check(exclusive==["ex11","ex34","bay03","bay08","sky03","sky11"],"六族")
	_save_trip()
	await _sculptures()
	await _ui()
	if "--shots" in OS.get_cmdline_user_args(): await _shots()
	print("P24_04 checks=",checks," errors=",errors," paths=",paths," boards=",boards," casts=",casts)
	quit(1 if errors else 0)


func _routes(id: String) -> void:
	var row: Dictionary = Pair.SITES[id]
	var z: String = row.zone
	var p: Vector2 = row.at
	var ex := Explorer.new()
	var land
	if z in SkyMap.NAMES: land=preload("res://world/sky/land.gd").new(z)
	elif z in Bay.NAMES: land=preload("res://world/bay/land.gd").new(z)
	else:
		land=load(Explorer.WILD_MAPS[z]).new()
		if z in Ridge.SITES: land.zone=z
	ex.town = land
	var old := [["出生",land.spawn_position(),75]]
	for it in Residents.sites(z): old.append([it.id,it.pos,Residents.REACH])
	for pos in Powers.spots(z).values(): old.append(["旧能力",pos,79])
	for gate in Route.gates(z): old.append([gate.to,gate.pos,48])
	for site in Sites.SITES.get(z,[]): old.append([site[2],site[1],60])
	if Rivals.POINTS.has(z): old.append(["训练师",Rivals.point(z),Rivals.TALK_DISTANCE])
	if z=="forest": old.append_array([["青岚",Route.TRAINER,93],["花径",Route.GARDEN,89]])
	if z in Ridge.SITES: old.append(["观察点",Ridge.SIGHTINGS[z],79])
	if z in Bay.NAMES:
		for gate in Bay.gates(z): old.append([gate.to,gate.pos,48])
		old.append(["潮桥",Bay.ANCHOR[z],48])
		_check(not land._on_bridge(p),id+" 不在潮桥")
	if z in SkyMap.NAMES:
		old.append(["风道",SkyMap.anchor(z),35])
		_check(not land.gliding(p),id+" 不在风道")
		_check(not land.terrain.span.grow(REACH).has_point(p) and not land.terrain.branch.grow(REACH).has_point(p),id+" 交互范围避开主风道与支道")
	if "sites" in land:
		for key in land.sites:
			old.append([key,land.sites[key],55 if z in SkyMap.NAMES else (48 if z in Bay.NAMES else 81)])
	for it in old:
		_check(p.distance_to(it[1])>REACH+it[2],id+" 避开 "+str(it[0]))
	for fam in land.positions:
		var gap: float = Traces.RANGE+REACH if Pair.Habitats.trace_in(fam,z) else Habits.RHYTHM[fam][0]+30
		_check(p.distance_to(land.positions[fam])>gap,id+" 避开 "+fam)
	_check(ex._can_stand(p),id+" 机关脚底可站稳")
	for dir in DIRS:
		_check(ex._can_stand(p+dir*20),id+" 交互余量 "+str(dir))
	# 从现有出生点四方向寻路，每个像素都按角色九点脚印检查，不依赖新机关。
	var start: Vector2 = land.spawn_position()
	var queue: Array[Vector2] = [start]
	var parent := {start:start}
	var head := 0
	while head<queue.size() and not parent.has(p):
		var a := queue[head]
		head+=1
		if a.distance_to(p)<20 and _line_walk(ex,a,p):
			parent[p]=a
			break
		for dir: Vector2 in DIRS:
			var b := a+dir*20
			if parent.has(b) or not ex._can_stand(b): continue
			if not _line_walk(ex,a,b): continue
			parent[b]=a
			queue.append(b)
	var ok := parent.has(p)
	_check(ok,id+" 可从旧路直接抵达")
	if ok:
		paths+=1
		if z in Bay.NAMES or z in SkyMap.NAMES:
			for n in ([0,1,2] if z in Bay.NAMES else [1]):
				if z in Bay.NAMES: land.tide=n
				else: land.flags["sky_beacon_"+z]=true
				var tail := p
				while tail!=start:
					ok = ok and _line_walk(ex,parent[tail],tail)
					tail = parent[tail]
				_check(ok,id+" 潮位或风标变更 "+str(n))
				if z in SkyMap.NAMES: _check(not land.gliding(p),id+" 亮灯后仍在陆地")
	land.free()
	ex.free()


func _line_walk(ex, a: Vector2, b: Vector2) -> bool:
	for i in 21:
		if not ex._can_stand(a.lerp(b,i/20.)): return false
	return true


func _states(id: String) -> void:
	var puzzle := Pair.new()
	puzzle.reset(id)
	_check(not puzzle.solved(),id+" 初始没有解开")
	var seen := {puzzle.cells:true}
	var queue := [puzzle.cells]
	var head := 0
	while head<queue.size() and head<500:
		var start: Array = queue[head]
		head+=1
		if start==Pair.PUZZLES[id].goal: continue
		boards+=1
		for i in 3:
			var state := puzzle._next(start,i)
			if seen.has(state): continue
			seen[state]=true
			queue.append(state)
		puzzle.cells=start.duplicate()
		_check(_solve(puzzle),id+" 任意状态可回正 "+str(start))
	_check(seen.has(Pair.PUZZLES[id].goal) and queue.size()<500,id+" 穷举完整")


func _solve(puzzle) -> bool:
	for i in 32:
		if puzzle.solved(): return true
		var action: int = puzzle.suggestion()
		if action<0 or not puzzle.move(action).is_empty(): return false
	return false


func _traveller(id: String):
	var t := Journey.new()
	var row: Dictionary = Pair.SITES[id]
	t.travel_to(row.zone)
	t.feet = row.at
	for role in row.roles:
		var unit := Pair.Species.make(Pair.family(role))
		Journey.Growth.ensure(unit)
		t.party.append(unit)
	return t


func _recruits(t, id: String) -> Array:
	var helpers := []
	for role in Pair.SITES[id].roles: helpers.append(t.party[Pair.find_member(t.party,role)])
	return helpers


func _rewards(id: String) -> void:
	var t = _traveller(id)
	var row: Dictionary = Pair.SITES[id]
	var fresh := Journey.new()
	_check(not Pair.info(fresh,id).open and not Pair.info(fresh,id).lock.is_empty(),id+" 未到访")
	fresh.marks[("rt_visit_" if row.zone in Journey.RIDGE_ZONES else "visit_")+row.zone]=true
	_check(Pair.info(fresh,id).open and Pair.info(fresh,id).lock.is_empty(),id+" 旅行页已到访")
	var puzzle := Pair.new()
	puzzle.reset(id)
	var helpers := _recruits(t,id)
	var snapshot: Array = t.party.duplicate(true)
	var old_bag: Dictionary = t.bag.duplicate()
	var old_coins: int = t.coins
	_check(Pair.info(t,id).ready and Pair.info(t,id).open,id+" 现有伙伴适用")
	_check(not puzzle.settle(t,helpers).is_empty() and not t.marks.size(),id+" 禁止跳题")
	_check(_solve(puzzle),id+" 可解")
	_check(not puzzle.settle(t,helpers.duplicate(true)).is_empty(),id+" 禁止冒充队内个体")
	t.travel_to("town")
	_check(not puzzle.settle(t,helpers).is_empty(),id+" 禁止跨区")
	t.travel_to(row.zone)
	var item: String = row.reward[0]
	if item=="coins": t.coins=Journey.MAX_COUNT
	else: t.bag[item]=Journey.MAX_COUNT
	_check(not puzzle.settle(t,helpers).is_empty() and t.marks.is_empty(),id+" 溢出不领")
	t.coins=old_coins
	t.bag=old_bag.duplicate()
	_check(puzzle.settle(t,helpers).is_empty(),id+" 首次领奖")
	if item=="coins": old_coins+=row.reward[1]
	else: old_bag[item]=old_bag.get(item,0)+row.reward[1]
	_check(not puzzle.settle(t,helpers).is_empty(),id+" 不重复领奖")
	_check(t.coins==old_coins and t.bag==old_bag and t.party==snapshot,id+" 仅发一次，不扣 EP 或改队")
	_check(t.marks=={"pair_done_"+id:true} and Pair.info(t,id).done and not Pair.info(t,id).ready,id+" 唯一完成标记")
	t.marks.clear()
	t.storage=t.party.duplicate()
	t.party=[]
	_check("仓库" in Pair.info(t,id).hint and not Pair.info(t,id).ready,id+" 仓库提示")
	_check(not puzzle.settle(t,helpers).is_empty(),id+" 仓库不可直接出场")
	t.storage=[]
	_check(Pair.location(row.roles[0]) in Pair.info(t,id).hint,id+" 缺员给出栖息地")
	for role in row.roles:
		var fam := Pair.family(role)
		for stage in Pair.Forms.count_for(fam):
			_check(Pair.matches({"id":fam,"stage":stage,"rare":true},role),id+" 珍稀及进化")


func _save_trip() -> void:
	var path := folder.path_join("pair-"+str(Time.get_ticks_usec())+".json")
	var t := Journey.new()
	t.file_path = path
	t.marks["existing"]=true
	_check(t.save(),"独立旧进度")
	for id in Pair.IDS:
		t=_traveller(id)
		t.file_path=path
		var before:=Journey.new()
		before.restore(path)
		_check(before.loaded,id+" 重读前一区进度")
		t.marks=before.marks.duplicate()
		t.bag=before.bag.duplicate()
		t.coins=before.coins
		var puzzle:=Pair.new()
		puzzle.reset(id)
		_check(_solve(puzzle) and puzzle.settle(t,_recruits(t,id)).is_empty(),id+" 真实结算")
		_check(t.save(),id+" V16 隔离保存 "+t.error)
	var last := Journey.new()
	last.restore(path)
	_check(last.loaded and last.marks.size()==12 and last.marks.existing,"旧标记与 11 点共存")
	for id in Pair.IDS: _check(Pair.info(last,id).done,id+" 重读完成态")
	_check(last.bag==t.bag and last.coins==t.coins,"奖励读回")


func _sculptures() -> void:
	var atlas:=Image.create_empty(4*68,6*80,false,Image.FORMAT_RGBA8)
	atlas.fill(Color("d3ede4"))
	var node := Art.new()
	root.add_child(node)
	var hashes := {}
	for i in Pair.IDS.size():
		var id: String = Pair.IDS[i]
		var t = _traveller(id)
		for done in [false,true]:
			var poses := {}
			for phase in Art.FRAMES:
				var img := Art.Brush.new().draw_site(id,done,phase)
				var box := img.get_used_rect()
				var digest := hash(img.get_data())
				_check(box.position.x>0 and box.position.y>0 and box.end.x<68 and box.end.y<80 and box.size.x>=28 and box.size.y>=28,id+" 机关不截边")
				_check(not hashes.has(digest) or hashes[digest]==[id,done],id+" 不同机关与完成态独立")
				hashes[digest]=[id,done]
				poses[digest]=true
				if phase==3:
					var at:=Vector2i(i%2*136+int(done)*68,(i/2)*80)
					if done: atlas.fill_rect(Rect2i(at,Vector2i(68,80)),Color("87baba"))
					atlas.blend_rect(img,Rect2i(0,0,68,80),at)
			_check(poses.size()>=3,id+" 有待机变化")
			if done: t.marks["pair_done_"+id]=true
			node.setup(t,t.zone)
			node.tick(.34)
			await process_frame
			_check(node.site==id and node.complete==done,id+" 地图状态")
	node.setup(Journey.new(),"town")
	_check(node.site=="","无协作点区域清空")
	node.free()
	if "--preview" in OS.get_cmdline_user_args():
		atlas.resize(atlas.get_width()*4,atlas.get_height()*4,Image.INTERPOLATE_NEAREST)
		_check(atlas.save_png(folder.path_join("devices.png"))==OK,"机关对照图")


func _key(panel, key: int, echo:=false) -> void:
	var event := InputEventKey.new()
	event.keycode=key
	event.pressed=true
	event.echo=echo
	panel.handle(event)


func _click(panel, box: Rect2, button:=MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position=box.get_center()
	event.button_index=button
	event.pressed=true
	panel.handle(event)


func _ui() -> void:
	var panel:=PairPanel.new()
	root.add_child(panel)
	panel.set_process(false)
	var messages := []
	var sounds := []
	panel.closed.connect(func(msg: String): messages.append(msg))
	panel.cue.connect(func(key: String): sounds.append(key))
	for id in Pair.IDS:
		var data: Dictionary = Pair.SITES[id]
		for mouse in [false,true]:
			var tag: String=id+(" 鼠标" if mouse else " 键盘")
			var t = _traveller(id)
			t.hero="c2" if mouse else "a1"
			t.party.clear()
			panel.setup(t,id)
			await process_frame
			_check(-1 in panel.slots and panel.scene!=null,tag+" 缺员与当地底图")
			if mouse: _click(panel,panel.GO)
			else: _key(panel,KEY_ESCAPE)
			_check(messages==[""] and t.marks.is_empty(),tag+" 缺员可返回")
			messages.clear()
			t=_traveller(id)
			t.hero="c2" if mouse else "a1"
			var member:=Pair.Species.make(Pair.family(data.roles[0]))
			member.stage=Pair.Forms.count_for(member.id)-1
			member.rare=mouse
			member.nickname="一二三四五六七八"
			member.ep=2
			member.skills=[1,2,3,4]
			while t.party.size()<5: t.party.append(Pair.Species.make("oat"))
			t.party.append(member)
			var saved: Array=t.party.duplicate(true)
			panel.setup(t,id)
			if mouse: _click(panel,panel._team(5))
			else: _key(panel,KEY_6)
			_check(panel.slots[0]==5,tag+" 可替换同属性或同族个体")
			var wrong := Pair.find_member(t.party,"ember" if id!="steam" else "oat")
			if wrong>=0: _click(panel,panel._team(wrong))
			_check(panel.slots[0]==5,tag+" 不匹配不覆盖")
			await process_frame
			_key(panel,KEY_ENTER,true)
			_check(panel.board.steps==0,tag+" 按住不连发")
			_key(panel,KEY_RIGHT)
			_check(panel.focus==1,tag+" 方向键")
			_key(panel,KEY_LEFT)
			_key(panel,[KEY_Q,KEY_W,KEY_E][panel.board.suggestion()])
			_check(panel.board.steps==1,tag+" 单次操作")
			if mouse: _click(panel,panel.RESET)
			else: _key(panel,KEY_R)
			_check(panel.board.steps==0 and panel.slots[0]==5,tag+" 复位保留队员")
			for i in 30:
				if panel.board.solved(): break
				if mouse: _click(panel,panel.HELP)
				else: _key(panel,KEY_H)
				var count:=panel.board.steps
				if mouse: _click(panel,panel._action(panel.focus))
				else: _key(panel,KEY_ENTER)
				_check(panel.board.steps==count+1,tag+" 提示只引导一步")
			_check(panel.board.solved() and t.marks.is_empty(),tag+" 调完待确认")
			await process_frame
			sounds.clear()
			if mouse: _click(panel,panel.GO)
			else: _key(panel,KEY_ENTER)
			_check(panel.finished and panel.cast==0 and Pair.info(t,id).done,tag+" 确认后启动")
			var goods: Array=[t.coins,t.bag.duplicate()]
			var winners: Array=panel.slots.duplicate()
			_key(panel,KEY_1)
			_key(panel,KEY_R)
			_key(panel,KEY_ENTER,true)
			_check(panel.cast==0 and panel.slots==winners and panel.board.solved(),tag+" 演出中不会换人或改题")
			for n in panel.slots.size():
				panel._process(.8 if n==0 else 1.55)
				await process_frame
				await process_frame
				var actor=panel.actors[n]
				var unit: Dictionary=t.party[panel.slots[n]]
				var kind: String=data.roles[n] if data.roles.size()==2 else id
				_check(actor._id==unit.id and actor._stage==unit.get("stage",0) and actor._rare==unit.get("rare",false) and actor._tex!=null,tag+" 动画保留个体形态 "+str(n))
				_check(actor._move==kind and actor._canvas==null,tag+" 动作与回收 "+kind)
				casts+=1
			if mouse: _click(panel,panel.GO)
			else: panel._process(.8)
			await process_frame
			_check(sounds.size()==1+panel.slots.size() and sounds.back()=="chest",tag+" 节拍与奖励声各一次")
			_check(panel.cast<0 and t.party==saved and [t.coins,t.bag]==goods,tag+" 完成后不改个体")
			if mouse: _click(panel,panel.GO)
			else: _key(panel,KEY_SPACE)
			_click(panel,panel.EXIT)
			_check(messages.size()==1 and data.title in messages[0],tag+" 一次性返回")
			t.party=[]
			panel.setup(t,id)
			messages.clear()
			await process_frame
			_check(panel.finished and -1 in panel.slots and panel.cast<0,tag+" 回访不依赖原队伍")
			if mouse: _click(panel,panel.GO,MOUSE_BUTTON_RIGHT)
			else: _key(panel,KEY_ENTER)
			_check(messages==[""] and [t.coins,t.bag]==goods,tag+" 回访不重领")
			messages.clear()
	panel.free()


func _shots() -> void:
	if DisplayServer.get_name()=="headless":
		_check(false,"面板截图需要可渲染的显示驱动")
		return
	var panel:=PairPanel.new()
	root.add_child(panel)
	panel.set_process(false)
	for id in Pair.IDS:
		var t = _traveller(id)
		var slots := _recruits(t,id)
		slots[0].rare=true
		slots[0].stage=Pair.Forms.count_for(slots[0].id)-1
		slots[0].nickname="银月与风的协奏曲"
		while t.party.size()<6: t.party.append(Pair.Species.make("sky03"))
		panel.setup(t,id)
		await _screen(id)
		_solve(panel.board)
		_key(panel,KEY_ENTER)
		for i in slots.size():
			panel._process(.83 if not i else 1.55)
			await _screen(id+"-cast"+str(i))
		if id=="rotor":
			panel._process(1.)
			await _screen(id+"-done")
			t.party=[Pair.Species.make("ember")]
			panel.setup(t,id)
			await _screen(id+"-revisit")
		if id=="eclipse":
			t.marks.clear()
			t.storage=t.party.duplicate()
			t.party=[Pair.Species.make("ember")]
			panel.setup(t,id)
			await _screen(id+"-need")
	panel.free()
	await _landscapes()


func _screen(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	_check(img!=null and img.get_size()==Vector2i(1280,720) and img.save_png(folder.path_join(name+".png"))==OK,"实机画面 "+name)


func _landscapes() -> void:
	var ex:=Explorer.new()
	root.add_child(ex)
	ex.start("c2")
	ex.set_active(false)
	var atlas:=Image.create_empty(4*308,6*194,false,Image.FORMAT_RGBA8)
	atlas.fill(Color("092434"))
	for i in Pair.IDS.size():
		var id: String=Pair.IDS[i]
		var data: Dictionary=Pair.SITES[id]
		var t=_traveller(id)
		var p: Vector2=data.at
		ex.visit_zone(data.zone,p,{},false)
		var standing:=p+Vector2.RIGHT*20
		for dir in DIRS:
			if ex._can_stand(p+dir*53):
				standing=p+dir*53
				break
		ex.visit_zone(data.zone,standing,{},false)
		var art:=Art.new()
		ex.town.add_child(art)
		for done in [false,true]:
			if done: t.marks["pair_done_"+id]=true
			art.setup(t,t.zone)
			art.tick(.52)
			await process_frame
			await RenderingServer.frame_post_draw
			var img:=root.get_texture().get_image()
			var center:=Vector2i(art.get_global_transform_with_canvas()*p)
			var rect:=Rect2i(center-Vector2i(152,136),Vector2i(304,190))
			_check(Rect2i(Vector2i.ZERO,img.get_size()).encloses(rect),id+" 地图取景")
			atlas.blit_rect(img,rect,Vector2i((i%2*2+int(done))*308,(i/2)*194))
		art.free()
	_check(atlas.save_png(folder.path_join("maps.png"))==OK,"实机地图对照")
	ex.free()
