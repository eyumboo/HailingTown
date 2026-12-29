extends SceneTree
## 真实地图和碰撞、明雷接触及潮铃结算。全程内存，不创建旅程或读写存档。
const Explorer := preload("res://core/explorer.gd")
const Habitats := preload("res://core/habitats.gd")
const Forms := preload("res://core/forms.gd")
const Habits := preload("res://world/habits.gd")
const Traces := preload("res://world/traces.gd")
const Route := preload("res://world/route.gd")
const Residents := preload("res://world/residents.gd")
const Duel := preload("res://battle/duel.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const LEVELS := {"meadow":1,"shore":2,"forest":3,"magnet":7,"rail":9}
const DT := 1.0/60.0
var ex := Explorer.new()
var checks := 0
var errors := 0
var catches := 0
var traces := 0
var seen := {}
var roads := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, why: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors <= 24: printerr("FAIL ",why)


func _run() -> void:
	seed(1202)
	root.add_child(ex)
	ex.start("a1")
	ex.set_physics_process(false)
	_check(Habits.RHYTHM.size()==120 and Habits.RHYTHM.has_all(Habitats.IDS),"含隐藏区、遗湾与浮空群岛、沙海与列传完整节律")
	for id in Habitats.IDS:
		var beat: Array = Habits.RHYTHM[id]
		_check(beat.size()==4 and beat[0]>0 and beat[1]>0 and beat[2]>0 and beat[3]!="",id+" 活动参数")
	for zone in LEVELS:
		ex.visit_zone(zone,Vector2.ZERO,{},false)
		_check(_distribution(zone)==true,zone+" 分布校验完毕")
		_check(await _wildlife(zone)==true,zone+" 全部巢点实测完毕")
		_check(_turns(zone)==true,zone+" 巡游及转向校验完毕")
		for hero in ["a1","c2"]:
			ex.start(hero)
			_check(_walk_roads(zone)==true,zone+" 双向实走 "+hero)
	_check(seen.size()==50 and traces==21 and catches==67 and roads==20,"完整覆盖五张野图")
	for zone in ["grotto","grove"]:
		for id in Habitats.members(zone): _check(not seen.has(id),id+" 保留隐藏区")
	print("HABITATS unique=",seen.size()," traces=",traces," captures=",catches," roads=",roads)
	ex.free()
	print("P12_02 checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _reachable(start: Vector2) -> Dictionary:
	var origin := start.snapped(Vector2(8,8))
	var cells := {origin:true}
	var queue := [origin]
	var index := 0
	while index<queue.size():
		var at: Vector2 = queue[index]
		index += 1
		for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			var next: Vector2 = at+dir*8
			if cells.has(next) or not ex._can_stand(next): continue
			cells[next] = true
			queue.append(next)
	return cells


func _distribution(zone: String) -> bool:
	var world := ex.town
	var expected: Array = Habitats.members(zone)
	var cells := _reachable(world.spawn_position())
	var points: Array = world.landmarks().filter(func(s): return s.has("species"))
	_check(world.positions.has_all(expected) and world.positions.size()==expected.size(),zone+" 主次栖息地")
	_check(not world.is_present("missing") and points.size()==expected.size(),zone+" 标记数量")
	var doors := []
	for gate in Route.gates(zone): doors.append(gate.pos)
	for other in ["town","meadow","shore","forest","vault"]:
		for gate in Route.gates(other):
			if gate.to==zone: doors.append(gate.arrival)
	if zone in ["magnet","rail"]:
		doors.append_array([world.sites.west,world.sites.east,world.spawn_position()])
	_check(doors.size()>=3,zone+" 覆盖进出口和落脚点")
	var smallest := INF
	for item: Dictionary in points:
		var id: String = item.species
		var nest: Vector2 = item.pos
		seen[id]=true
		_check(world.NESTS[id]==nest and world.positions[id]==nest,id+" 图鉴定位")
		_check(cells.has(nest.snapped(Vector2(8,8))) and ex._can_stand(nest),id+" 首胜前从西门可达")
		_check(item.title==Forms.title(id,0) and world.field_texture(id)!=null,id+" 初形初名")
		_check(world.behavior(id)!="" and world.activity(id)!="",id+" 活动文案")
		var traced:=Habitats.trace_in(id,zone)
		_check(world.is_present(id)!=traced and world._traces.spots.has(id)==traced,id+" 入图可见性")
		_check(zone in Habitats.zones(id) and world.area_at(nest)==Habitats.spot_in(id,zone),id+" 当地地名")
		if Habitats.zone(id)==zone:
			_check(world.area_at(nest)==Habitats.spot(id),id+" 主区地名")
		for site in Residents.sites(zone):
			var gap: float = nest.distance_to(site.pos)-Habits.RHYTHM[id][0]
			_check(gap>Residents.REACH+25,id+" 任务交互区 "+site.id)
		for door in doors:
			var gap := nest.distance_to(door)
			if traced: smallest=minf(smallest,gap)
			_check(gap>(150 if traced else 135),id+" 门与转图落点")
	for door in doors:
		world.advance(0,door,false)
		_check(world.advance(1.15,door,true)=="" and world._traces.visible.is_empty(),zone+" 门口等候")
	print("MAP ",zone," cells=",cells.size()," anchors=",points.size()," nearest_trace_to_gate=",snappedf(smallest,.1))
	return true


func _wildlife(zone: String) -> bool:
	var world := ex.town
	var timers: Dictionary = world.hidden_for
	for id: String in world.NESTS:
		var nest: Vector2 = world.NESTS[id]
		var origin: Vector2 = world.spawn_position()
		var traced:=Habitats.trace_in(id,zone)
		# 森林西门在两处痕迹的回看范围内。走至主路中段才算远离。
		if origin.distance_to(nest)<=Traces.LEAVE: origin=Vector2(750,480)
		_check(ex._can_stand(origin) and origin.distance_to(nest)>Traces.LEAVE,id+" 远离位置")
		if traced:
			traces += 1
			for hz: int in [30,60,120]:
				var dt := 1.0/hz
				world.advance(dt,origin,false)
				_check(not world.is_present(id),id+" 离开后回到痕迹状态")
				# 踩到痕迹后持续小步挪动，即使累计超过一秒也不能发现或碰撞。
				var safe := true
				for tick in hz+2:
					var q := nest+Vector2(1 if tick%2 else 0,0)
					if world.advance(dt,q,true)!="" or world.is_present(id): safe=false
				_check(safe,id+" 挪步不能积累 "+str(hz))
				world.advance(dt,nest,false)
				for tick in hz-1:
					if world.advance(dt,nest,true)!="" or world.is_present(id): safe=false
					if hz==60 and tick==30:
						_check(world._traces.nearest==id and world._traces.elapsed[id]>.48,id+" 进度及最近提示")
						await process_frame
				_check(safe,id+" 静观未满一秒 "+str(hz))
				_check(world.advance(dt,nest,true)=="" and world.is_present(id),id+" 一秒现身且不撞脚 "+str(hz))
				var revealed: Vector2=world.positions[id]
				_check(ex._can_stand(revealed) and revealed.distance_to(nest)>25,id+" 有余地继续靠近")
			await process_frame
			ex.player.position=nest
		else:
			ex.player.position=world.positions[id]
		_check(world.is_present(id) and world.advance(DT,ex.player.position,false)=="",id+" 保护时间")
		var hit := ""
		for frame in 45:
			if traced: ex._advance(world.positions[id]-ex.player.position,DT)
			hit=world.advance(DT,ex.player.position,true)
			if hit!="": break
		_check(hit==id and ex._can_stand(ex.player.position),id+" 靠近接触 "+hit)
		if hit==id: _check(_catch(hit,zone)==true,id+" 潮铃实战捕获")
		timers[id]=.1
		_check(not world.is_present(id),id+" 立即隐藏")
		_check(world.advance(.2,nest,true)=="" and timers.has(id),id+" 不在脚下刷新")
		world.advance(DT,origin,false)
		_check(not timers.has(id) and world.is_present(id)!=traced,id+" 离开后恢复原状态")
		if traced:
			world.advance(DT,nest,false)
			world.advance(.51,nest,false)
			_check(not world.is_present(id),id+" 冷却后的半程")
			ex.visit_zone("town",Vector2.ZERO,{},false)
			ex.visit_zone(zone,nest,timers,false)
			world.advance(.52,nest,false)
			_check(not world.is_present(id),id+" 跨区丢弃半程")
			world.advance(.5,nest,false)
			_check(world.is_present(id),id+" 回来可重试")
			world.advance(DT,origin,false)
	_check(_range(world)==true,zone+" 静观距离")
	return true


func _range(world) -> bool:
	for id in world._traces.spots:
		var at: Vector2=world.NESTS[id]
		for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			var edge: Vector2=at+dir*150
			if not ex._can_stand(edge) or not ex._can_stand(edge+dir): continue
			world.advance(0,edge+dir,false)
			world.advance(1.1,edge+dir,false)
			_check(not world.is_present(id),id+" 151 像素不触发")
			world.advance(0,edge,false)
			world.advance(1,edge,false)
			_check(world.is_present(id),id+" 150 像素含边界")
			world.advance(0,world.spawn_position(),false)
			return true
	return false


func _catch(id: String, zone: String) -> bool:
	var lead := Species.make("spark")
	lead.level=12
	lead.points=[0,0,0,0,0,15]
	Growth.ensure(lead)
	lead.hp=lead.max_hp
	var duel := Duel.new()
	duel.start_wild([lead],id,LEVELS[zone])
	var state := duel.snapshot()
	if not state.wild or state.teams[1][0].id!=id or state.teams[1][0].stage!=0 or state.teams[1][0].level!=LEVELS[zone]: return false
	var side := -1
	for step in 100:
		side=duel.tick()
		if side>=0: break
	if side!=0: return false
	# 固定一次成功判定，验证接触返回的 id 可走通捕获分支，不对捕获率作统计。
	for n in 100:
		duel.rng.seed=n
		if duel.rng.randi_range(1,100)>duel.chance(): continue
		duel.rng.seed=n
		for option in duel.options(0).size():
			if duel.options(0)[option].kind!="capture": continue
			if duel.resolve(0,option).get("caught",false) and duel.outcome=="caught":
				catches+=1
				return true
	return false


func _turns(zone: String) -> bool:
	var land := ex.town
	var shortest := INF
	var min_span := INF
	for id in land.NESTS:
		var nest: Vector2 = land.NESTS[id]
		var observer := Vector2.INF
		for j in 128:
			var dir := Vector2.from_angle(j*TAU/128)
			# 普通护巢者可能追出百余像素，需完全离开其警戒圈才能看到休息。
			var distant := nest+dir*(201 if Habitats.trace_in(id,zone) else 280)
			if ex._can_stand(distant):
				observer=distant
				land.advance(0,nest,false)
				land.advance(1.01,nest,false)
				break
		_check(observer!=Vector2.INF and land.is_present(id),id+" 观察位置")
		if observer==Vector2.INF: continue
		var last_turn := -INF
		var facing: bool = land._facing_right.get(id,false)
		var span := 0.0
		var rest := false
		var fits := true
		# 单独推进本个体的真实巡游与脚底碰撞，覆盖休息、靠近、原地小幅左右摆动。
		for tick in 540:
			var dt := 1.0/30 if tick<330 else DT
			var feet := observer if tick<330 else nest+Vector2(sin(tick)*.9,0)
			land._clock+=dt
			land._roam(id,feet,dt)
			var q: Vector2=land.positions[id]
			if not ex._can_stand(q) or q.distance_to(nest)>Habits.RHYTHM[id][0]+.01: fits=false
			if tick<330: span=maxf(span,q.distance_to(nest))
			if land.activity(id)==Habits.RHYTHM[id][3]: rest=true
			var next: bool = land._facing_right.get(id,false)
			if facing!=next:
				shortest=minf(shortest,land._clock-last_turn)
				last_turn=land._clock
				facing=next
		_check(fits and span>12,id+" 可活动且脚底不越界 "+str(span))
		_check(rest,id+" 执行栖息动作")
		min_span=minf(min_span,span)
		land.advance(DT,land.spawn_position(),false)
	_check(shortest!=INF and shortest>=.319,zone+" 实际转向间隔")
	print("ROAM ",zone," min_turn=",snappedf(shortest,.001)," min_span=",snappedf(min_span,.1))
	return true


func _walk_roads(zone: String) -> bool:
	ex.visit_zone(zone,Vector2.ZERO,{},true)
	var west: Vector2=ex.town.spawn_position()
	var gates:=Route.gates(zone)
	var left: Vector2=ex.town.sites.west if gates.is_empty() else gates[0].pos
	var right: Vector2
	if gates.is_empty(): right=ex.town.sites.east
	elif zone=="forest": right=Route.GARDEN
	else: right=gates[1].pos
	var east:=right
	if zone in ["meadow","shore"]:
		for gate in Route.gates(gates[1].to):
			if gate.to==zone: east=gate.arrival
	for back in [false,true]:
		var start:=east if back else west
		var end:=left if back else right
		ex.visit_zone(zone,start,{},true)
		var ok := ex.player.position==start
		var hit := ""
		for frame in 600:
			var delta:=end-ex.player.position
			if delta.length()<.1: break
			ex._advance(delta,minf(DT,delta.length()/Explorer.MOVE_SPEED))
			hit=ex.town.advance(DT,ex.player.position,true)
			if hit!="" or not ex._can_stand(ex.player.position):
				ok=false
				break
		_check(ok and ex.player.position.distance_to(end)<.1,zone+" 入口主路无拦截 "+hit)
		roads+=1
	return true
