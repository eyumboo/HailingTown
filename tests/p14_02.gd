extends SceneTree
## 雾礁岛、五张野图、两个隐藏区与遗湾的分布契约。独立运行，不创建旅程或写入存档。
const Explorer := preload("res://core/explorer.gd")
const Habitats := preload("res://core/habitats.gd")
const Habits := preload("res://world/habits.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Duel := preload("res://battle/duel.gd")
const Forms := preload("res://core/forms.gd")
const Magnet := preload("res://world/magnet.gd")
const Rail := preload("res://world/rail.gd")
const ISLAND := {"magnet":Magnet,"rail":Rail}
const LEVELS := {"meadow":1,"shore":2,"forest":3,"magnet":7,"rail":9}
const COUNTS := {"meadow":17,"shore":13,"forest":15,"magnet":11,"rail":11,"grotto":4,"grove":4,
	"port":0,"flats":6,"mangrove":4,"coral":5,"belfry":4,"arcade":4,"sanctum":3,
	"cloudfield":6,"invertwood":6,"windgorge":6,"boltisle":5,"skytemple":3,
	"sands":2,"moonwell":0,"bonefield":3,"jadepool":3,"sandrift":3,"mirage":0,"sunken":2,"hourtemple":1}
const GRID := Vector2(8,8)
const DT := 1.0/60
var ex := Explorer.new()
var checks := 0
var errors := 0
var caught := 0
var traces := 0
var walks := 0
var steps := 0
var smallest := INF
var encountered := {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, why: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=25: printerr("FAIL ",why)


func _roster() -> void:
	var direct:=0
	var double:=0
	var hidden:=0
	var moved:=0
	var total:=0
	_check(Habitats.IDS.size()==120 and Habitats.DATA.size()==120 and Habits.RHYTHM.has_all(Habitats.IDS),"图鉴与活动")
	for id: String in Habitats.IDS:
		var places:=Habitats.zones(id)
		if id in Habitats.TALES:
			_check(places.size()==1 and id not in Habitats.members(places.front()) and Habitats.spot(id)=="列传·"+Habitats.TALE_TITLES[id],id+" 只属列传")
			continue
		_check(places.size() in [1,2] and places.front()==Habitats.zone(id) and
				places.count(places.front())==1 and places.all(func(z):return COUNTS.has(z)),id+" 主次地区")
		for key in COUNTS:
			var here:=places.has(key)
			_check(Habitats.members(key).count(id)==int(here) and
				(Habitats.spot_in(id,key)!="")==here and
				(here or not Habitats.trace_in(id,key)),id+" 在 "+key)
		_check(Habitats.spot_in(id,places.front())==Habitats.spot(id) and
				Habitats.trace_in(id,places.front())==Habitats.trace(id),id+" 默认查询")
		if places.front() in Habitats.PARENT:
			hidden+=1
			_check(places.size()==1 and Habitats.route(id)==Habitats.PARENT[places.front()],id+" 隐藏入口")
		if id.begins_with("ex"):
			if places.size()==1: direct+=1
			else: double+=1
			if places.front() in ISLAND: moved+=1
		total+=places.size()
	for zone in COUNTS:
		_check(Habitats.members(zone).size()==COUNTS[zone],zone+" 地区计数")
	_check(direct==39 and double==11 and hidden==8 and moved==16 and total==141,"分布总量")
	_check(Habitats.zones("none").is_empty() and Habitats.members("town").is_empty(),"无效区域")
	_check(Habitats.zones("ember")==["meadow"] and Habitats.zones("tide")==["shore"] and
			Habitats.spot("ember")=="暖石坡" and Habitats.spot("tide")=="贝壳浅湾","收养点")
	_check(Habitats.trace_in("ex39","meadow") and not Habitats.trace_in("ex39","magnet") and
			Habitats.trace_in("ex37","meadow") and not Habitats.trace_in("ex37","rail"),"跨区静观差异")
	print("DISTRIBUTION single=",direct," double=",double," moved=",moved," hidden=",hidden," points=",total)


func _reachable(start: Vector2) -> Dictionary:
	var seed_at:=start.snapped(GRID)
	var cells:={seed_at:true}
	var queue: Array[Vector2]=[seed_at]
	var n:=0
	while n<queue.size():
		var p:=queue[n]
		n+=1
		for d: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var q:=p+d*GRID
			if not cells.has(q) and ex._can_stand(q):
				cells[q]=true
				queue.append(q)
	return cells


func _map(zone: String) -> void:
	var land:=ex.town
	var members:=Habitats.members(zone)
	var cells:=_reachable(land.spawn_position())
	var marks: Array=land.landmarks().filter(func(m): return m.has("species"))
	_check(land.positions.size()==members.size() and land.positions.has_all(members) and
			marks.size()==members.size(),zone+" 名录和巢点")
	for id: String in members:
		var at: Vector2=land.NESTS[id]
		_check(ex._can_stand(at) and cells.has(at.snapped(GRID)),zone+"/"+id+" 巢点连通 "+str(at))
		_check(land.area_at(at)==Habitats.spot_in(id,zone),zone+"/"+id+" 地区名 "+land.area_at(at))
		var found:=marks.any(func(m): return m.species==id and m.pos==at and m.title==Forms.title(id,0))
		_check(land.field_texture(id)!=null and found,zone+"/"+id+" 地图初形")
		_check(land.is_present(id)!=Habitats.trace_in(id,zone),zone+"/"+id+" 初始可见性")
	print("MAP ",zone," cells=",cells.size()," nests=",members.size()," traces=",land._traces.spots.size())
	if zone not in ISLAND: return
	_check(land.WILD_LEVEL==LEVELS[zone] and land.ground_texture!=null and
			land.ground_texture.get_size()==Vector2(1536,1024),zone+" 底图与等级")
	for shape in [land._ground]+land._blocks:
		_check(not Geometry2D.triangulate_polygon(shape.points).is_empty(),zone+" 碰撞轮廓有效")
	_check(land.sites.size()==5 and land.sites.has_all(["west","east","cache","rival",
			"cave" if zone=="magnet" else "switch"]),zone+" 互动键")
	for key in land.sites:
		var at: Vector2=land.sites[key]
		_check(ex._can_stand(at) and cells.has(at.snapped(GRID)),zone+" 入口连通 "+key)
		for d: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
			_check(ex._can_stand(at+d*8),zone+" 互动余量 "+key+str(d))
		for id in members:
			var gap:=at.distance_to(land.NESTS[id])
			_check(gap>150 and gap-float(Habits.RHYTHM[id][0])>96,zone+" 靠近互动点 "+key+" "+id+" "+str(gap))
		for other in land.sites:
			if other==key: continue
			_check(at.distance_to(land.sites[other])>182,zone+" 互动区重叠 "+key+" "+other)
	var blocked: Array
	if zone=="magnet":
		blocked=[Vector2(24,900),Vector2(514,198),Vector2(146,352),Vector2(880,309),
			Vector2(1136,285),Vector2(952,758),Vector2(1107,637),Vector2(119,703),
			Vector2(1405,204),Vector2(610,652),Vector2(421,312),Vector2(1300,927)]
	else:
		blocked=[Vector2(133,128),Vector2(429,177),Vector2(270,211),Vector2(830,181),
			Vector2(934,346),Vector2(1412,216),Vector2(1150,193),Vector2(87,728),
			Vector2(1376,735),Vector2(760,779),Vector2(1256,932)]
	for p in blocked: _check(not land.can_walk(p),zone+" 不可穿越 "+str(p))
	for x in range(0,1536,8):
		_check(not land.can_walk(Vector2(x,0)) and not land.can_walk(Vector2(x,1023)),zone+" 边界")


func _battle(id: String, level: int) -> bool:
	var lead:=Species.make("spark")
	lead.level=20
	lead.points=[0,0,0,0,0,35]
	Growth.ensure(lead)
	lead.hp=lead.max_hp
	var duel:=Duel.new()
	duel.start_wild([lead],id,level)
	var snap:=duel.snapshot()
	if not snap.wild or snap.teams[1][0].id!=id or snap.teams[1][0].level!=level: return false
	var side:=-1
	for tick in 120:
		side=duel.tick()
		if side>=0: break
	if side!=0: return false
	# 捕获率不是抽样目标，固定命中种子走一次完整的实际结算。
	for n in 120:
		duel.rng.seed=n
		if duel.rng.randi_range(1,100)>duel.chance(): continue
		duel.rng.seed=n
		for slot in duel.options(0).size():
			if duel.options(0)[slot].kind=="capture":
				return duel.resolve(0,slot).get("caught",false) and duel.outcome=="caught"
	return false


func _refresh() -> void:
	var land:=ex.town
	land.hide()
	land.show()
	land.hidden_for={}
	for id in land.NESTS: land._reset_creature(id)


func _wildlife(zone: String) -> void:
	var land:=ex.town
	for id: String in land.NESTS:
		_refresh()
		var at: Vector2=land.NESTS[id]
		var far:=Vector2(750,480) if at.x<515 else Vector2(184,512)
		var traced:=Habitats.trace_in(id,zone)
		var label:=zone+"/"+id
		if traced:
			traces+=1
			for hz in [30,60,120]:
				var dt:=1.0/float(hz)
				land.advance(dt,far,false)
				var quiet:=true
				for t in hz+2:
					if land.advance(dt,at+Vector2(t%2,0),true)!="" or land.is_present(id): quiet=false
				land.advance(dt,at,false)
				for t in hz-1:
					if land.advance(dt,at,true)!="" or land.is_present(id): quiet=false
				_check(quiet and land._traces.nearest==id,label+" 停步未满一秒 "+str(hz))
				_check(land.advance(dt,at,true)=="" and land.is_present(id) and
					ex._can_stand(land.positions[id]) and at.distance_to(land.positions[id])>25,label+" 现身 "+str(hz))
		ex.player.position=at if traced else land.positions[id]
		var hit:=""
		for tick in 60:
			if traced: ex._advance(land.positions[id]-ex.player.position,DT)
			hit=land.advance(DT,ex.player.position,true)
			if hit!="": break
		_check(hit==id,label+" 实际接触 "+hit)
		var ok:=hit==id and _battle(id,LEVELS[zone])
		_check(ok,label+" 可捕获")
		if ok:
			caught+=1
			encountered[id]=true
		land.hidden_for[id]=.2
		_check(not land.is_present(id) and land.advance(.3,at,true)=="" and
			land.hidden_for.has(id),label+" 脚下等待刷新")
		land.advance(DT,far,false)
		_check(not land.hidden_for.has(id) and land.is_present(id)!=traced,label+" 远离后刷新")


func _idle(zone: String) -> void:
	var land:=ex.town
	for id: String in land.NESTS:
		_refresh()
		var nest: Vector2=land.NESTS[id]
		land.advance(DT,nest,false)
		for tick in 61: land.advance(DT,nest,false)
		var observer:=nest
		for angle in 64:
			var q:=nest+Vector2.from_angle(TAU*angle/64)*203
			if ex._can_stand(q):
				observer=q
				break
		_check(observer!=nest and land.is_present(id),zone+"/"+id+" 远观落点")
		var facing: bool=land._facing_right.get(id,false)
		var last_turn:=-120
		var moved:=false
		var rested:=false
		var legal:=true
		var previous: Vector2=land.positions[id]
		for tick in 610:
			land.advance(DT,observer,true)
			var at: Vector2=land.positions[id]
			var right: bool=land._facing_right.get(id,false)
			if not ex._can_stand(at) or at.distance_to(nest)>Habits.RHYTHM[id][0]+.1 or at.distance_to(previous)>2.51:
				legal=false
			if right!=facing:
				if tick-last_turn<19: legal=false
				last_turn=tick
				facing=right
			if tick>120 and previous.distance_to(at)>.05: moved=true
			if not rested and land.activity(id)==Habits.RHYTHM[id][3]:
				rested=true
				if id in ["ex20","ex46"]: await process_frame
			previous=at
		_check(legal and moved and rested,zone+"/"+id+" 范围、活动、休息 "+str([legal,moved,rested]))


func _walk_to(target: Vector2, hz: int) -> bool:
	var land:=ex.town
	var t:=0
	while ex.player.position.distance_to(target)>.08:
		var old:=ex.player.position
		var step:=minf(Explorer.MOVE_SPEED/hz,old.distance_to(target))
		var dt:=step/Explorer.MOVE_SPEED
		ex._advance(target-old,dt)
		var feet:=ex.player.position
		steps+=1
		t+=1
		if not ex._can_stand(feet) or old.distance_to(feet)>step+.01 or t>hz*10: return false
		ex.companion.animate(ex,dt)
		if not ex._can_stand(ex.companion.position) or feet.distance_to(ex.companion.position)>56: return false
		var hit: String=land.advance(dt,feet,true)
		if hit!="":
			printerr("途中遇敌 ",hit," ",feet)
			return false
		for id in land.positions:
			if land.is_present(id): smallest=minf(smallest,feet.distance_to(land.positions[id]))
	return true


func _pause(at: Vector2, hz: int) -> bool:
	var land:=ex.town
	for frame in hz*2:
		if land.advance(1.0/hz,at,true)!="" or not land._traces.visible.is_empty(): return false
	return true


func _routes(zone: String, hero: String) -> void:
	var land:=ex.town
	var begin:=walks
	for hz in [30,60,120]:
		for key in land.sites:
			_refresh()
			var entry: Vector2=land.spawn_position() if key!="west" else Vector2(1352,512)
			var goal: Vector2=land.sites[key]
			var turn:=Vector2(goal.x,entry.y)
			ex.player.position=entry
			ex.set_companion({"id":"ex20" if zone=="magnet" else "ex46","stage":0},true,true)
			_check(ex._can_stand(entry) and _pause(entry,hz),zone+" 安全进门 "+str(entry))
			var reached:=_walk_to(turn,hz) and _walk_to(goal,hz)
			_check(reached and _pause(goal,hz),zone+" 抵达并停留 "+key+" "+str(ex.player.position))
			var back:=reached and _walk_to(turn,hz) and _walk_to(entry,hz)
			_check(back,zone+" 双向实走 "+hero+" "+key+" "+str(hz))
			if back: walks+=1
	ex.set_companion({},false)
	print("WALK ",zone," ",hero," roundtrips=",walks-begin)


func _arrival(zone: String) -> void:
	ex.visit_zone(zone,Vector2.ZERO,{},false)
	_check(ex.current_zone==zone and ex.player.position==ex.town.spawn_position(),zone+" 默认落脚")


func _timers() -> void:
	var pairs:=0
	for id: String in Habitats.IDS:
		var places:=Habitats.zones(id)
		if places.size()<2: continue
		var first:={}
		first[id]=3.0
		ex.visit_zone(places.front(),Vector2.ZERO,first,false)
		var land:=ex.town
		land.advance(.25,ex.player.position,false)
		_check(not land.is_present(id) and is_equal_approx(first[id],2.75),id+" 主区冷却")
		ex.visit_zone(places.back(),Vector2.ZERO,{},false)
		var at: Vector2=ex.town.positions[id]
		ex.player.position=at
		_check(ex._can_stand(at) and ex.town.advance(DT,at,true)==id,id+" 次区独立接触")
		ex.visit_zone(places.front(),Vector2.ZERO,first,false)
		_check(ex.town==land and not land.is_present(id) and is_equal_approx(first[id],2.75),id+" 重访保留冷却")
		pairs+=1
	_check(pairs==27,"本地六族、跨区十一族及遗湾十族")
	print("TIMERS independent=",pairs)


func _run() -> void:
	seed(1402)
	_roster()
	root.add_child(ex)
	ex.start("a1")
	ex.set_physics_process(false)
	for zone: String in LEVELS:
		_arrival(zone)
		await process_frame
		_map(zone)
		_wildlife(zone)
		if zone in ISLAND:
			await _idle(zone)
			await process_frame
			_routes(zone,"a1")
	ex.start("c2")
	for zone: String in ISLAND:
		_arrival(zone)
		_routes(zone,"c2")
	_check(walks==60 and smallest>25,"所有互动点往返")
	print("PATHS trips=",walks," steps=",steps," nearest=",snappedf(smallest,.1))
	_timers()
	_check(caught==67 and traces==21 and encountered.size()==50,"五张地图全部可捕获")
	print("FIELD caught=",caught," unique=",encountered.size()," traces=",traces)
	ex.free()
	print("P14_02 checks=",checks," errors=",errors)
	quit(1 if errors else 0)
