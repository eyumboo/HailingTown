extends SceneTree
## 仅在内存中跑野区。加 -- --measure 可在 0.2.5 快照上用同一批路线做基线。
const Explorer := preload("res://core/explorer.gd")
const Habitats := preload("res://core/habitats.gd")
const Route := preload("res://world/route.gd")
const Habits := preload("res://world/habits.gd")
const DT := 1.0/60
# 折点取自三张底图的道路、路肩与地标。直线组额外覆盖不沿图中道路的东西横穿。
const ITINERARIES := {
	"meadow":{
		"direct":[130,440,1350,505],
		"windmill":[130,440,197,442,300,412,359,414,472,435,595,407,730,429,872,396,
			919,364,969,303,1085,278,1143,241,1244,249,1319,252,1352,271],
		"fork":[130,440,297,412,459,432,585,409,733,427,868,397,903,455,1015,483,1062,558,1144,594,1162,665],
		"north":[130,440,281,412,383,404,618,411,850,399,1052,448,1245,468,1350,505],
		"south":[130,440,287,496,576,510,864,528,1070,506,1303,518,1350,505],
	},
	"shore":{
		"direct":[184,512,1420,512],
		"north":[184,512,290,466,535,459,796,458,998,451,1210,453,1350,473,1420,512],
		"south":[184,512,290,568,559,571,736,547,1033,539,1210,564,1410,540,1420,512],
		"cave":[184,512,184,540,578,540,578,435,1044,435,1044,211,784,211,784,180],
	},
	"forest":{
		"direct":[184,474,1390,468],
		"main":[184,474,292,471,386,489,564,468,770,481,922,467,1055,493,1160,471,1280,487,1390,468],
		"north":[184,474,426,466,615,458,694,414,758,327,795,266,836,205,805,142,780,108],
		"south":[184,474,419,483,752,478,967,503,967,560,941,612,922,690,895,751,848,788],
	}
}
var ex := Explorer.new()
var errors := 0
var checks := 0
var frames := 0
var walks := 0
var interrupted := 0
var close_frames := 0
var closest := INF
var measure := false
var island_paths: Dictionary = {}


func _initialize() -> void:
	measure=OS.get_cmdline_user_args().has("--measure")
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=16: printerr("FAIL ",label)


func _fresh(zone: String, at: Vector2, phase: float) -> void:
	ex.visit_zone(zone,at,{},true)
	var land:=ex.town
	for id: String in land.NESTS: land._reset_creature(id)
	land._clock=phase
	if phase>0:
		for tick in 30: land.advance(1.0/30,at,false)


func _path(zone: String, name: String, back: bool) -> Array[Vector2]:
	var path:Array[Vector2]=[]
	if zone in island_paths:
		var route: Dictionary=island_paths[zone]
		var target: Vector2=route[name]
		path.append(route.spawn)
		if name!="east": path.append(Vector2(target.x,route.spawn.y))
		path.append(target)
		if back:
			path.reverse()
			path[-1]=route.west
		return path
	var raw: Array=ITINERARIES[zone][name]
	for i in range(0,raw.size(),2): path.append(Vector2(raw[i],raw[i+1]))
	if back:
		path.reverse()
		if path.front()==Route.gates("meadow")[1].pos: path[0]=Route.gates("shore")[0].arrival
		if path.front()==Route.gates("shore")[1].pos: path[0]=Route.gates("forest")[0].arrival
		path[-1]=Route.gates(zone)[0].pos
	return path


func _walk(zone: String, name: String, back: bool, hz: int, phase: float) -> Dictionary:
	var path:=_path(zone,name,back)
	_fresh(zone,path.front(),phase)
	var land:=ex.town
	var hits:={}
	var ok: bool=ex.player.position==path.front()
	for point in path:
		var offset:=point-ex.player.position
		var length:=offset.length()
		while length>.01:
			var step:=minf(Explorer.MOVE_SPEED/hz,length)
			var dt:=step/Explorer.MOVE_SPEED
			var last:=ex.player.position
			ex._advance(offset,dt)
			var feet:=ex.player.position
			if not ex._can_stand(feet) or last.distance_to(feet)>step+.01: ok=false
			var contact:String=land.advance(dt,feet,true)
			if contact!="" and not hits.has(contact): hits[contact]=feet.round()
			var nearest:=INF
			for id in land.positions:
				if not land.is_present(id): continue
				nearest=minf(nearest,feet.distance_squared_to(land.positions[id]))
			closest=minf(closest,sqrt(nearest))
			if nearest<45*45: close_frames+=1
			frames+=1
			length-=step
		if ex.player.position.distance_to(point)>1.0:
			_check(false,"%s %s %s 实际 %s 目标 %s"%[zone,name,back,ex.player.position,point])
			return hits
	walks+=1
	if not hits.is_empty(): interrupted+=1
	_check(ok and land._traces.visible.is_empty(),zone+" "+name+" 实走且不停步不现身")
	return hits


func _roads() -> bool:
	for zone in ITINERARIES.keys()+island_paths.keys():
		var names: Array=ITINERARIES[zone].keys() if zone in ITINERARIES else ["east","cave" if zone=="magnet" else "switch"]
		for name in names:
			var stopped:=0
			var samples:={}
			var before:=close_frames
			var start:=frames
			for back in [false,true]:
				ex.start("c2" if back else "a1")
				for sample in [[30,0.0],[60,2.1],[120,5.35]]:
					var hits:=_walk(zone,name,back,sample[0],sample[1])
					if hits.is_empty(): continue
					stopped+=1
					samples.merge(hits)
			print("ROAD ",zone," ",name," hits=",stopped,"/6 within45=",close_frames-before,"/",frames-start," ",samples)
	print("PATHS total=",walks," interrupted=",interrupted," frames=",frames," within45=",close_frames," nearest=",snappedf(closest,.1))
	return true


# 从该区真实明雷中挑活动圈间距最小的普通个体和护巢者，覆盖次栖地。
func _closest_guard(land) -> Array:
	var pair:=[]
	var best:=INF
	for id in land.NESTS:
		if not land.is_present(id) or land.behavior(id)=="护巢": continue
		var at: Vector2=land.NESTS[id]
		for other in land.NESTS:
			if not land.is_present(other) or land.behavior(other)!="护巢": continue
			var gap: float=at.distance_to(land.NESTS[other])-Habits.RHYTHM[id][0]-Habits.RHYTHM[other][0]
			if gap<best:
				best=gap
				pair=[id,other]
	_check(best<25,"两圈间距仍在一次接触距离内 "+str(best))
	return pair


# 只设定第一场对手在活动圈内的位置，随后全程使用地图 AI、脚底碰撞和真实冷却表。
func _recover() -> bool:
	var repeats:=0
	var cases:=0
	for zone in ITINERARIES:
		_fresh(zone,Route.gates(zone)[0].pos,0.0)
		var pair:=_closest_guard(ex.town)
		if pair.size()!=2: return false
		var first:String=pair[0]
		var other:String=pair[1]
		for hz: int in [30,60,120]:
			_fresh(zone,Route.gates(zone)[0].pos,0.0)
			var land:=ex.town
			var nest:Vector2=land.NESTS[first]
			var toward:=nest.direction_to(land.NESTS[other])
			var radius:float=Habits.RHYTHM[first][0]-.5
			var at:Vector2=land._move(nest,nest+toward*radius,nest,radius)
			land.positions[first]=at
			var feet:=at+toward*18
			ex.player.position=feet
			var dt:=1.0/hz
			_check(ex._can_stand(feet) and ex._can_stand(at),first+" 接触位置")
			_check(land.advance(dt,feet,true)==first,first+" 战前主动靠近")
			land.hidden_for[first]=7.0
			var quiet:=true
			for i in hz:
				if land.advance(dt,feet,false)!="": quiet=false
			_check(quiet and is_equal_approx(land.hidden_for[first],6.0),first+" 保护期与逃跑冷却")
			var hit:=""
			for i in hz/2:
				ex._advance(-toward,dt)
				var contact:String=land.advance(dt,ex.player.position,true)
				if hit=="": hit=contact
			_check(ex._can_stand(ex.player.position) and feet.distance_to(ex.player.position)>75,first+" 移开")
			if hit!="": repeats+=1
			cases+=1
			if hz==60: print("LEAVE ",zone," ",first," guard=",other," at=",feet," second=",hit)
	print("RETURN repeats=",repeats,"/",cases)
	if not measure: _check(repeats==0,"战后撤走不贴脸再战")
	return cases==9


func _entries() -> bool:
	var n:=0
	var collisions:=0
	var arrivals:=[]
	for origin in ["town","meadow","shore","forest","vault"]:
		for gate: Dictionary in Route.gates(origin):
			if gate.to not in ITINERARIES: continue
			arrivals.append(gate)
	# 旧版本没有海岛，--measure 维持原 78 条基线样本。
	if not measure:
		for zone in ["magnet","rail"]:
			ex.visit_zone(zone,Vector2.ZERO,{},true)
			var data: Dictionary=ex.town.sites.duplicate()
			data.spawn=ex.town.spawn_position()
			island_paths[zone]=data
			for at in [data.spawn,data.east]:
				arrivals.append({"to":zone,"arrival":at})
	for gate: Dictionary in arrivals:
		for hz: int in [30,60,120]:
			_fresh(gate.to,gate.arrival,0.0)
			_check(ex.player.position==gate.arrival,gate.to+" 转图落点")
			var land:=ex.town
			var safe:=true
			for tick in 3*hz:
				if land.advance(1.0/hz,gate.arrival,tick>=1.5*hz)!="": safe=false
			if not safe: collisions+=1
			_check(land._traces.visible.is_empty(),gate.to+" 原地不触发痕迹")
			n+=1
	print("GATE collisions=",collisions,"/",n)
	return collisions==0 and n==(18 if measure else 30)

# 落脚前后都不做碰撞免疫。每个常驻点分别验证 20 像素、重合和从远处主动追近。
func _intent() -> bool:
	var active:=0
	var pursuit:=0
	for zone in ITINERARIES.keys()+island_paths.keys():
		var west:Vector2=Route.gates(zone)[0].pos if zone in ITINERARIES else island_paths[zone].west
		_fresh(zone,west,0)
		var land:=ex.town
		for id: String in land.NESTS:
			if land._traces.spots.has(id): continue
			var nest:Vector2=land.NESTS[id]
			active+=1
			var touch:=false
			var caught:=false
			for dir: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				if not ex._can_stand(nest+dir*20): continue
				if not touch:
					_fresh(zone,nest+dir*20,0)
					_check(land.advance(DT,nest+dir*20,true)==id,zone+"/"+id+" 20 像素接触")
					_check(land.advance(DT,land.positions[id],false)=="",id+" 入图保护")
					_check(land.advance(DT,land.positions[id],true)==id,id+" 保护结束后原地接触")
					touch=true
				if not ex._can_stand(nest+dir*72): continue
				_fresh(zone,nest+dir*72,0)
				for step in 95:
					var delta:Vector2=land.positions[id]-ex.player.position
					ex._advance(delta,DT)
					var hit:String=land.advance(DT,ex.player.position,true)
					if hit!="":
						caught=hit==id
						break
				if caught: break
			_check(touch and caught,id+" 有主动追近路径")
			if caught: pursuit+=1
	print("CONTACT direct=",active," approached=",pursuit)
	return active==(35 if measure else 46) and pursuit==active


func _contact_edges() -> void:
	# 在同一段行走中固定下一帧的相对位置，区分擦肩、迎面、实碰和撤离。
	var zone:=Habitats.zone("lamp")
	ex.visit_zone(zone,Vector2.ZERO,{},true)
	_fresh(zone,ex.town.NESTS.lamp+Vector2(-31,22),0)
	var land:=ex.town
	for tick in 10:
		ex._advance(Vector2.RIGHT,DT)
		land.advance(DT,ex.player.position,true)
	var feet:=ex.player.position
	for gap: Vector2 in [Vector2(0,-22),Vector2(0,-20),Vector2(22,0),Vector2.ZERO]:
		land.positions.lamp=feet+gap
		var expected:="" if gap==Vector2(0,-22) else "lamp"
		_check(land.advance(1.0/120,feet,true)==expected,"赶路接触 "+str(gap))
	land.advance(DT,feet,false)
	for distance in [22,20,0]:
		land.positions.lamp=feet+Vector2.RIGHT*distance
		var expected:="" if distance==22 else "lamp"
		_check(land.advance(DT,feet,true)==expected,"刚结束保护 "+str(distance))
	for tick in 42: land.advance(DT,feet,true)
	land.positions.lamp=feet+Vector2.RIGHT*22
	_check(land.advance(DT,feet,true)=="lamp","停步后恢复原接触范围")


class Observer:
	var explorer: Explorer
	var journey := {"marks":{"adopt_start":true},"zone":"meadow",
		"party":[{"id":"ember","loan":true},{"id":"tide","loan":true}],"storage":[]}
	var saves := 0

	func _notice(_msg: String) -> void:
		pass

	func _save() -> void:
		saves+=1


func _adopt() -> bool:
	var registered:=0
	for hero: String in ["a1","c2"]:
		var observer:=Observer.new()
		observer.explorer=ex
		var pair:=preload("res://core/adoption.gd").new()
		ex.start(hero)
		for id in ["ember","tide"]:
			var zone: String=Habitats.zone(id)
			ex.visit_zone(zone,Vector2.ZERO,{},true)
			var west: Vector2=ex.town.spawn_position()
			var post: Vector2=ex.town.NESTS[id]+(Vector2(96,-1) if id=="ember" else Vector2(0,-91))
			var path: Array=[Vector2(post.x,west.y),post]
			observer.journey.zone=zone
			_fresh(zone,west,0.0)
			var quiet:=true
			for point: Vector2 in path:
				for tick in 300:
					var delta:=point-ex.player.position
					if delta.length()<.01: break
					var dt:=minf(DT,delta.length()/Explorer.MOVE_SPEED)
					ex._advance(delta,dt)
					if ex.town.advance(dt,ex.player.position,true)!="": quiet=false
					pair.survey(observer,dt)
				_check(ex.player.position.distance_to(point)<.1,id+" 走到观察位置")
			for tick in 70:
				if ex.town.advance(DT,ex.player.position,true)!="": quiet=false
				pair.survey(observer,DT)
			_check(quiet and ex.town.is_present(id) and observer.journey.marks.has("adopt_"+id),hero+" 登记 "+id)
		registered+=observer.saves
	print("ADOPTION marks=",registered)
	return registered==4

func _run() -> void:
	root.add_child(ex)
	ex.start("a1")
	ex.set_physics_process(false)
	_check(_entries(),"全入口")
	_check(_recover(),"战后离开")
	_check(_roads() and walks==(78 if measure else 102),"完整通行数据")
	if not measure: _check(interrupted==0,"连续过路无意外战斗")
	_check(_intent(),"主动接触")
	if not measure: _contact_edges()
	_check(_adopt(),"收养观察")
	ex.free()
	print("P13_PATHS checks=",checks," errors=",errors)
	quit(1 if errors else 0)
