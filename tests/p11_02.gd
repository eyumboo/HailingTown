extends SceneTree
## 用真实九点脚底和野怪移动，从默认出生点沿方向键路线走到交互点。只操作内存旅程。
const Residents := preload("res://world/residents.gd")
const Explorer := preload("res://core/explorer.gd")
const Route := preload("res://world/route.gd")
const Rivals := preload("res://world/field_rivals.gd")
const Habits := preload("res://world/habits.gd")
const Habitats := preload("res://core/habitats.gd")
const Traces := preload("res://world/traces.gd")
const Journey := preload("res://core/journey.gd")
const Jobs := preload("res://core/commissions.gd")
const Room := preload("res://world/alcove.gd")
const Interior := preload("res://world/room_life.gd")
const NPCS := ["sailor","post","cafe","child","artist","tourist","granny"]
const DOORS := ["station","lab","smith","arena","grotto","grove"]
const START := {"town":Vector2(764,444),"meadow":Route.MEADOW_WEST,
	"shore":Route.SHORE_WEST,"forest":Route.FOREST_WEST}
# 从广场按住方向键的完整帧数。与按精确坐标走的往返测试分开。
const KEYS := {
	"station":["A38","W38"],
	"arena":["W24","A142","S135","D138","W31","A68"],
	"lab":["W25","D136","W4","D53","S2","D22","W2"],
	"smith":["W25","A147","W3"],
}
# 交替写目标 x、目标 y。试走的每一段只改变一个轴，四栋楼也反向从门口出生走回广场。
const PATHS := {
	"station":[658,338],
	"arena":[764,376,368,748,751,661,650,666,570],
	"smith":[764,375,352,366],
	"lab":[764,375,1144,364,1292,369,1355,362],
	"post":[928,372],
	"tourist":[764,374,1097,373],
	"child":[764,379,1143,510,1169],
	"artist":[764,379,1143,673,1331,856,1382],
	"granny":[764,376,350,670,164,565,195,546],
	"sailor":[764,376,365,754,756,903,720],
	"cafe":[764,376,365,754,751,666,809],
	"herb1":[141,350],
	"herb2":[130,510,733,104],
	"herb3":[130,510,802,792],
	"field_box":[130,510,988,377,1255,271,1352],
	"buoy1":[184,540,578,414],
	"buoy2":[184,540,578,435,963,515,1367,310],
	"buoy3":[184,540,578,435,963,515,1160,610],
	"letter":[184,710,112,788],
	"grotto":[184,540,578,435,1044,211,784,180],
	"rune1":[430,553],
	"rune2":[795,376],
	"rune3":[618,785,914,782],
	"wood_box":[618,505,1020,615,1134,628,1248,644],
	"grove":[822,145,780,108],
}

var checks := 0
var errors := 0
var frames := 0
var routes := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors < 25: printerr("FAIL ",label)


func _run() -> void:
	seed(1102)
	var trip := Journey.new()
	var ex := Explorer.new()
	root.add_child(ex)
	ex.start("a1")
	ex.set_physics_process(false)
	var life := Residents.new()
	ex.add_child(life)
	ex.move_child(life,ex.player.get_index())
	var ids := {}
	for zone: String in START:
		ex.visit_zone(zone,START[zone],{},false)
		life.setup(zone,trip)
		_check(_sites(zone,ids,ex,life),zone+" 登记完整")
		_check(await _draw_check(life,ex),zone+" 图层绘制")
		if zone == "town": _check(_walkers(ex,life),"居民巡游与停步")
		else: _check(_marks(zone,trip,life),zone+" 隐藏与恢复")
	_check(ids.size()==25 and ids.size()==PATHS.size(),"共 25 个独立点")
	for zone in ["vault","station","lab","smith","arena","grove","grotto","","magnet","rail"]:
		life.setup(zone,trip)
		_check(not life.visible and life.get_child_count()==0 and life.nearby(Vector2.ZERO).is_empty(),"其他地区不残留 "+zone)
		if zone in ["magnet","rail"]:
			ex.visit_zone(zone,Vector2.ZERO,{},false)
			for key: String in ex.town.sites:
				var pos: Vector2=ex.town.sites[key]
				_check(ex._can_stand(pos) and life.nearby(pos).is_empty(),zone+" 旧任务不抢岛上交互 "+key)
				# 海岛按 Enter 的判定距离是 81 像素。
				_clearance(ex,zone,key,pos,81)
	for hero in ["a1","c2"]:
		ex.start(hero)
		life.setup("town",trip)
		for id in KEYS:
			_check(_held_keys(id,ex,life,ids[id]),hero+" 纯按键到 "+id)
	ex.free()
	for hero in ["a1","c2"]:
		for zone: String in START:
			for site in Residents.sites(zone):
				_check(_route(hero,zone,site),hero+" "+site.id+" 走到交互点")
	print("ROUTES ",routes," frames=",frames)
	print("P11_02 checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _clearance(ex: Explorer, zone: String, key: String, pos: Vector2, reach: float) -> float:
	var nearest:=INF
	var checked:={}
	for mark: Dictionary in ex.town.landmarks():
		if not mark.has("species"): continue
		var id: String=mark.species
		var gap: float=pos.distance_to(mark.pos)-Habits.RHYTHM[id][0]
		nearest=minf(nearest,gap)
		_check(gap>reach+25,key+" 避开 "+id+" "+str(gap))
		_check(not checked.has(id) and ex.town.NESTS.get(id)==mark.pos and zone in Habitats.zones(id),key+" 实际巢点 "+id)
		if Habitats.trace_in(id,zone):
			# 北坡香草能看见盐穗田的沙丘蚁。保持静观机会，出现时不得抢走交互或引战。
			var within:=pos.distance_to(mark.pos)<=Traces.RANGE
			if within:
				ex.town.advance(0,pos,false)
				for tick in 61:
					_check(ex.town.advance(1.0/60,pos,true)=="",key+" 静观不抢战 "+id)
				_check(ex.town.is_present(id),key+" 可以同时观察 "+id)
			if zone in ["magnet","rail"]: _check(not within,key+" 岛上交互无痕迹重叠 "+id)
		checked[id]=true
	var members:=Habitats.members(zone)
	_check(not members.is_empty() and checked.size()==members.size() and checked.has_all(members),key+" 主次巢点无遗漏")
	return nearest


func _sites(zone: String, ids: Dictionary, ex: Explorer, life: Residents) -> bool:
	var list := Residents.sites(zone)
	_check(list.size()==life.get_child_count() and life.visible,zone+" 点位数量")
	_check(life.nearby(START[zone]).is_empty(),zone+" 出生无误触")
	for source: String in START:
		for gate in Route.gates(source):
			if gate.to==zone:
				_check(life.nearby(gate.arrival).is_empty(),zone+" 过门无误触")
	var min_gap := INF
	for site: Dictionary in list:
		var id: String = site.id
		_check(id not in ids and id in PATHS,id+" 唯一 ID")
		ids[id] = site.pos
		_check(ex._can_stand(site.pos),id+" 九点可站")
		_check(site.kind==("npc" if id in NPCS else ("door" if id in DOORS else "prop")),id+" 类别")
		for key in ["title","talk","after"]:
			_check(site[key] is String and not site[key].is_empty(),id+" "+key)
		_check(site.talk!=site.after,id+" 前后文本有区别")
		var spot = life.get_node(id)
		if site.kind!="door" or zone!="town":
			_check(spot.texture!=null and spot.texture.get_width()>0,id+" 图集")
		if id in NPCS:
			_check(site.art==NPCS.find(id),id+" 居民外观")
			for line: String in [site.talk,site.after]:
				var width := life._font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
				_check(width<=717,id+" 对话一行放得下")
		elif id in DOORS:
			_check(site.title==Jobs.ROOMS[id],id+" 入口名称")
		elif id in Residents.RUNES:
			_check(site.title.contains(Residents.RUNES[id]),id+" 石碑标识")
		if id=="station":
			_check(site.pos==ex.town.landmarks()[0].pos,"沿用潮汐站")
		var hit := life.nearby(site.pos)
		_check(hit.get("id")==id,id+" 精确交互")
		hit.pos = Vector2.ZERO
		_check(life.nearby(site.pos).pos==site.pos,id+" 外部不改动坐标")
		for gate in Route.gates(zone):
			_check(gate.pos.distance_to(site.pos)>Residents.REACH+25,id+" 无出口重叠")
		for other in list:
			if id!=other.id: _check(other.pos.distance_to(site.pos)>2*Residents.REACH,id+" 交互区分开")
		if zone=="town": continue
		var trainer := Route.TRAINER if zone=="forest" else Rivals.point(zone)
		_check(site.pos.distance_to(trainer)>Residents.REACH+93,id+" 无训练师重叠")
		min_gap=minf(min_gap,_clearance(ex,zone,id,site.pos,Residents.REACH))
		_check(life.nearby(site.pos).get("id")==id,id+" 静观后仍可交互")
	if zone!="town": print("CLEAR ",zone," ",snappedf(min_gap,0.1))
	var first: String = list.front().id
	list.front().pos = Vector2.ZERO
	return Residents.sites(zone).front().pos==ids[first]


func _draw_check(life: Residents, ex: Explorer) -> bool:
	var drawn := []
	var first = life.get_child(0)
	ex.player.position = first.position
	life._process(0)
	for child in life.get_children():
		child.draw.connect(func(): drawn.append(child.name),CONNECT_ONE_SHOT)
		child.queue_redraw()
	await process_frame
	await process_frame
	_check(first.close and (first.info.kind!="prop" or first.covered),"脚下交互标记")
	ex.player.position = START[ex.current_zone]
	return drawn.size()==life.get_child_count()


func _held_keys(id: String, ex: Explorer, life: Residents, at: Vector2) -> bool:
	var axes := {"W":Vector2.UP,"S":Vector2.DOWN,"A":Vector2.LEFT,"D":Vector2.RIGHT}
	ex.visit_zone("town",START.town,{},false)
	for command: String in KEYS[id]:
		for frame in int(command.substr(1)):
			ex._advance(axes[command[0]],1.0/60)
			if not ex._can_stand(ex.player.position): return false
	print("KEYS ",id," ",KEYS[id]," ",ex.player.position)
	return ex.player.position.distance_to(at)<1 and life.nearby(ex.player.position).get("id")==id


func _walkers(ex: Explorer, life: Residents) -> bool:
	var limits := {}
	for key: String in NPCS:
		limits[key]=Vector2.ZERO
	for frame in 1000:
		life._process(1.0/60)
		for key: String in NPCS:
			var spot = life.get_node(key)
			var p: Vector2 = spot.position
			var dx: float = p.x-spot.anchor.x
			limits[key] = Vector2(minf(limits[key].x,dx),maxf(limits[key].y,dx))
			_check(ex._can_stand(p),key+" 巡游脚底 "+str(p))
			var info := life.nearby(p)
			_check(info.get("id")==key and info.pos==p,key+" 实时坐标")
	for key: String in NPCS:
		_check(limits[key].x<=-10 and limits[key].y>=10,key+" 有往返")
		var spot = life.get_node(key)
		var before: Vector2 = spot.position
		ex.player.position = before
		for frame in 60: life._process(1.0/30)
		_check(spot.stopped and not spot.walking and spot.position==before,key+" 靠近停步")
		ex.player.position = before+Vector2(90,0)
		life._process(1.0/60)
		_check(spot.position==before and spot.stopped,key+" 边缘不反复起步")
		ex.player.position = START.town
		for frame in 180: life._process(1.0/60)
		_check(not spot.stopped and spot.position!=before,key+" 离开复走")
	print("WALKERS ",limits)
	return true


func _marks(zone: String, trip: Journey, life: Residents) -> bool:
	for site in Residents.sites(zone):
		if site.kind!="prop": continue
		if site.id=="rune2":
			Jobs.inspect(trip,"rune3")
			life._process(0.01)
			var leaf = life.get_node("rune1")
			_check(leaf.visible and life.nearby(leaf.position).id=="rune1","点错后叶碑重现")
			Jobs.inspect(trip,"rune1")
		Jobs.inspect(trip,site.id)
		_check(trip.marks.has(site.id) and life.nearby(site.pos).is_empty(),site.id+" 领取后不能重复拾取")
		life._process(0.01)
		_check(not life.get_node(site.id).visible,site.id+" 拾取后消失")
	life.setup("town",trip)
	life.setup(zone,trip)
	for site in Residents.sites(zone):
		_check(life.get_node(site.id).visible==(site.kind=="door"),site.id+" 重返地图状态")
	return true


func _route(hero: String, zone: String, site: Dictionary) -> bool:
	var ex := Explorer.new()
	root.add_child(ex)
	ex.start(hero)
	ex.set_physics_process(false)
	ex.visit_zone(zone,START[zone],{},false)
	var life := Residents.new()
	ex.add_child(life)
	life.setup(zone,Journey.new())
	var path: Array[Vector2] = [START[zone]]
	var points: Array = PATHS[site.id]
	for i in points.size():
		var pos: Vector2 = path.back()
		pos[i%2] = points[i]
		if pos!=path.back(): path.append(pos)
	var ok: bool = path.back()==site.pos and _traverse(ex,life,path,site.id)
	ok = ok and life.nearby(ex.player.position).get("id")==site.id
	if ok:
		routes += 1
		if site.kind=="door":
			if zone=="town":
				_check(_inside(ex,life,site.id),site.id+" 进门到柜台，再走回出口")
			# 出门坐标应被 visit_zone 接受，不被回退到默认出生点。
			ex.visit_zone(zone,site.pos,{},false)
			life.show()
			life.setup(zone,life._trip)
			path.reverse()
			ok = ex.player.position==site.pos and _traverse(ex,life,path,site.id)
			ok = ok and ex.player.position.distance_to(START[zone])<0.1
			if ok:
				routes += 1
				print("RETURN ",hero," ",site.id," ",path)
	ex.free()
	return ok


func _inside(ex: Explorer, life: Residents, id: String) -> bool:
	var room := Room.new()
	room.setup(id)
	life.hide()
	ex.enter_room(room,id)
	var inside := Interior.new()
	room.add_child(inside)
	var pins := room.points()
	inside.setup(id,pins,life._trip)
	var from := ex.player.position
	if not ex._can_stand(from) or inside.nearby(from)!="": return false
	# 站在柜台前 60 像素，停在出口内侧 24 像素，两次均走到真实交互范围。
	var counter: Vector2 = pins.counter+Vector2(0,60)
	var door: Vector2 = pins.exit-Vector2(0,24)
	if not _traverse(ex,life,[from,counter],id) or inside.nearby(ex.player.position)!="counter": return false
	if not _traverse(ex,life,[counter,door],id) or inside.nearby(ex.player.position)!="exit": return false
	print("ROOM ",id," ",[from,counter,door])
	return true


func _traverse(ex: Explorer, life: Residents, path: Array[Vector2], id: String) -> bool:
	for to in path:
		var delta := to-ex.player.position
		var dir := delta.sign()
		if absf(delta.x)<0.1: dir.x=0
		if absf(delta.y)<0.1: dir.y=0
		var length := delta.length()
		while length>0.01:
			var step := minf(Explorer.MOVE_SPEED/60,length)
			var dt := step/Explorer.MOVE_SPEED
			ex._advance(dir,dt)
			life._process(dt)
			frames += 1
			if not ex._can_stand(ex.player.position): return false
			if ex.current_zone in ["meadow","shore","forest"]:
				var contact: String = ex.town.advance(dt,ex.player.position,true)
				if contact!="":
					printerr("WILD ",id," ",contact," ",ex.player.position)
					return false
			length -= step
		if ex.player.position.distance_to(to)>0.1:
			printerr("BLOCK ",id," ",ex.player.position," target=",to)
			return false
	return true
