extends SceneTree
## 按地图碰撞与探险者脚底验证原路，另以两个主角实际走过藤桥。无需 Journey 或玩家档。
const Sites := preload("res://world/field_sites.gd")
const Detail := preload("res://world/field_detail.gd")
const Explorer := preload("res://core/explorer.gd")
const Route := preload("res://world/route.gd")
const Residents := preload("res://world/residents.gd")
const Powers := preload("res://core/field_power.gd")
const Rivals := preload("res://world/field_rivals.gd")
const Ridge := preload("res://world/ridge_layout.gd")
const Bay := preload("res://world/bay/layout.gd")
const SkyMap := preload("res://world/sky/layout.gd")
const Habitats := preload("res://core/habitats.gd")
const Habits := preload("res://world/habits.gd")
const Traces := preload("res://world/traces.gd")
const KINDS := ["tree","grass","rock","nest","bloom","fish","shell","bell","tablet","vine","camp","trail"]
const REACH := 60
const GRID := 10
var checks := 0
var errors := 0
var paths := 0
var bridges := 0
var totals := {}
var names := {}
var explorer := Explorer.new()
var detail := Detail.new()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",note)


func _map(zone: String):
	if zone in SkyMap.NAMES: return preload("res://world/sky/land.gd").new(zone)
	if zone in Bay.NAMES: return preload("res://world/bay/land.gd").new(zone)
	var land = load(Explorer.WILD_MAPS[zone]).new()
	if zone in Ridge.SITES: land.zone = zone
	return land


func _existing(z: String, land) -> Array:
	# 互动范围相加，确保旧站点、出入口、能力和静观不会抢占新点的交互半径。
	var out := []
	for it in Residents.sites(z): out.append([it.id,it.pos,Residents.REACH])
	for pos in Powers.spots(z).values(): out.append(["power",pos,79])
	for gate in Route.gates(z): out.append([gate.to,gate.pos,48])
	if Rivals.POINTS.has(z): out.append(["rival",Rivals.point(z),Rivals.TALK_DISTANCE])
	if z == "forest":
		out.append(["trainer",Route.TRAINER,93])
		out.append(["garden",Route.GARDEN,89])
	if z in Ridge.SITES:
		out.append(["survey",Ridge.SIGHTINGS[z],79])
	if z in Bay.NAMES:
		for gate in Bay.gates(z): out.append([gate.to,gate.pos,48])
		out.append(["tide",Bay.ANCHOR[z],48])
	if z in SkyMap.NAMES: out.append(["wind",SkyMap.anchor(z),35])
	if "sites" in land:
		var reach := 55 if z in SkyMap.NAMES else (48 if z in Bay.NAMES else 81)
		for id in land.sites: out.append([id,land.sites[id],reach])
	return out


func _verify_point(z: String, land, row: Array, existing: Array) -> void:
	var p: Vector2 = row[1]
	var tag := "%s %s %s" % [z,row[2],p]
	_check(explorer._can_stand(p),tag+" 脚底")
	_check(land.spawn_position().distance_to(p)>REACH,tag+" 出生点")
	var slot: int = Sites.SITES[z].find(row)
	detail.tick(.1,p)
	_check(detail.near_index==slot,tag+" 准确选中")
	for d: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
		_check(detail.find(p+d*REACH)==slot,tag+" 判定边缘")
		_check(detail.find(p+d*(REACH+1))!=slot,tag+" 判定外")
	for item in existing:
		var d := p.distance_to(item[1])
		_check(d>REACH+item[2],tag+" 与 %s 距离 %.1f" % [item[0],d])
	for id in land.positions:
		var d := p.distance_to(land.positions[id])
		var gap: float = Traces.RANGE+REACH if Habitats.trace_in(id,z) else Habits.RHYTHM[id][0]+30
		_check(d>gap,tag+" 与 %s 距离 %.1f 需 > %.1f" % [id,d,gap])
	if z in SkyMap.NAMES:
		_check(not land.gliding(p),tag+" 不在风道")
	if z in Bay.NAMES:
		_check(not land._on_bridge(p),tag+" 不在潮桥")


func _bridge(z: String, ends: Array) -> void:
	_check(ends.size()==2,z+" 藤桥成对")
	if ends.size()!=2: return
	bridges += 1
	var a: Vector2 = ends[0]
	var b: Vector2 = ends[1]
	_check(a.distance_to(b)>REACH*3,z+" 两端分离")
	_check(not explorer._can_stand(a.lerp(b,.5)),z+" 确实跨越断崖")
	var flags := {Detail.key(z,"tree"):true}
	_check(Detail.bridge(z,flags).is_empty(),z+" 未开通")
	flags[Detail.key(z,"vine")] = true
	var deck := Detail.bridge(z,flags)
	_check(deck==PackedVector2Array(ends),z+" 同区两端共享进度")
	_check(Detail.bridge("windgorge" if z=="loft" else "loft",flags).is_empty(),z+" 异区独立")
	var across := a.direction_to(b)
	var side := across.orthogonal()
	var clear := true
	for i in ceili(a.distance_to(b))+1:
		for offset: Vector2 in Explorer.FOOTPRINT:
			if not Detail.on_bridge(deck,a+across*i+offset): clear = false
	_check(clear,z+" 藤桥中心线全脚印通过")
	_check(not Detail.on_bridge(deck,a.lerp(b,.5)+side*(Detail.HALF_WIDTH+1)),z+" 桥外仍有断崖")
	for p in ends:
		for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			_check(explorer._can_stand(p+dir*8),z+" 桥端安全 "+str(p))
	_walk_bridge(z,deck,flags)


func _walk_bridge(z: String, deck: PackedVector2Array, flags: Dictionary) -> void:
	var ex := Explorer.new()
	root.add_child(ex)
	var mid := deck[0].lerp(deck[1],.5)
	for hero in ["a1","c2"]:
		ex.start(hero)
		ex.set_active(false)
		var label: String = z+" "+hero
		ex.visit_zone(z,mid,{},false)
		_check(ex.player.position==ex.town.spawn_position(),label+" 未开桥不能恢复在半空")
		ex.visit_zone(z,mid,{},false,{},flags)
		_check(ex.player.position==mid,label+" 已开桥可恢复桥中")
		var dt := 1.0/(60 if hero=="a1" else 30)
		for i in 2:
			var a := deck[i]
			var b := deck[1-i]
			ex.visit_zone(z,a,{},false,{},flags)
			var steps := roundi(a.distance_to(b)/(Explorer.MOVE_SPEED*dt))
			var safe := true
			for j in steps:
				ex._advance(a.direction_to(b),dt)
				if not ex._can_stand(ex.player.position): safe = false
			_check(safe and ex.player.position.distance_to(b)<3,label+" 双向过桥 "+str(i))
			_check(detail.find(ex.player.position)==1-i,label+" 抵达对岸标记")
		ex.visit_zone("town",ex.home.spawn_position(),{},false,{},flags)
		_check(ex.bridge_path.is_empty(),label+" 换图不保留桥面碰撞")
	ex.free()


func _run() -> void:
	var quick := "--points" in OS.get_cmdline_user_args()
	for z: String in Sites.SITES:
		var land = _map(z)
		explorer.town = land
		detail.prepare(z,{})
		var claimed := []
		var ends := []
		var existing := _existing(z,land)
		for row in Sites.SITES[z]:
			_check(row.size()==3 and row[0] in KINDS and row[1] is Vector2 and row[2] is String,z+" 格式")
			var k: String = row[0]
			_check(not row[2].is_empty() and not names.has(row[2]),z+" 唯一名称")
			names[row[2]] = true
			_check(k=="vine" or k not in claimed,z+" 每类唯一 "+k)
			claimed.append(k)
			if k=="vine": ends.append(row[1])
			totals[k] = totals.get(k,0)+1
			_verify_point(z,land,row,existing)
			existing.append([row[2],row[1],REACH])
		if not ends.is_empty(): _bridge(z,ends)
		if z=="meadow": _check(claimed.has("tree") and claimed.has("grass") and claimed.has("nest"),"草原开局")
		if z=="shore": _check(claimed.has("fish") and claimed.has("shell"),"石滩开局")
		if not quick: _paths(z,land)
		land.free()
	explorer.free()
	detail.free()
	_check(names.size()==60 and Sites.SITES.size()==22,"60 处 22 区")
	if not quick: _check(paths==names.size(),"每处都从原路抵达")
	_check(bridges==2,"两对藤桥")
	for k in KINDS: _check(totals.get(k,0)>=3,"每种至少三处 "+k)
	print("P22_04 zones=",Sites.SITES.size()," points=",names.size()," routes=",paths," bridges=",bridges," totals=",totals)
	print("P22_04 checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _paths(z: String, land) -> void:
	# 以真实出生点为原点按四方向找路，回放时每像素用 Explorer 的九点脚印检查。
	var start: Vector2 = land.spawn_position()
	var queue: Array[Vector2] = [start]
	var parent := {start:start}
	var head := 0
	while head<queue.size():
		var p := queue[head]
		head += 1
		for dir: Vector2 in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
			var q := p+dir*GRID
			if parent.has(q): continue
			if not explorer._can_stand(q):
				parent[q] = Vector2.INF
				continue
			var passes := true
			for step in range(1,GRID):
				if not explorer._can_stand(p+dir*step):
					passes = false
					break
			if not passes: continue
			parent[q] = p
			queue.append(q)
	for row in Sites.SITES[z]:
		var target: Vector2 = row[1]
		var last := start + (target-start).snapped(Vector2.ONE*GRID)
		var tag := z+" "+str(row[2])
		_check(parent.get(last,Vector2.INF)!=Vector2.INF and last.distance_to(target)<=35,tag+" 连通")
		if parent.get(last,Vector2.INF)==Vector2.INF: continue
		var path: Array[Vector2] = [target,last]
		while last!=start:
			last = parent[last]
			path.append(last)
		_check(_replay(path),tag+" 全程可达")
		if z in Bay.NAMES:
			for tide in [0,2]:
				land.tide = tide
				_check(_replay(path),tag+" 潮位 "+str(tide))
			land.tide = 1
		elif z in SkyMap.NAMES and "beacon" in land.sites:
			land.flags["sky_beacon_"+z] = true
			_check(_replay(path),tag+" 点亮风标后")
			land.flags.clear()
		paths += 1


func _replay(path: Array[Vector2]) -> bool:
	for i in range(path.size()-1,0,-1):
		var a := path[i]
		var b := path[i-1]
		var n := ceili(a.distance_to(b))
		for j in n:
			var p := a.lerp(b,float(j)/n)
			if not explorer._can_stand(p):
				printerr("    blocked ",p)
				return false
	return explorer._can_stand(path[0])
