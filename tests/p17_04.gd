extends SceneTree
## 失落的铁轨。真实旧成品的跨进程迁移另见 p17_04_transfer.gd。
const Journey := preload("res://core/journey.gd")
const Power := preload("res://core/field_power.gd")
const Run := preload("res://core/dive_run.gd")
const Species := preload("res://battle/species.gd")
const Habitats := preload("res://core/habitats.gd")
const Explorer := preload("res://core/explorer.gd")
const Layout := preload("res://world/ridge_layout.gd")
const Outline := preload("res://world/town.gd").Outline
const Route := preload("res://world/route.gd")
const Residents := preload("res://world/residents.gd")
const Rivals := preload("res://world/field_rivals.gd")
const OLD := ["meadow","shore","forest","magnet","rail"]
const NEW := ["yard","rust","loft","mine","dock","cold","works","hangar"]
const SKY := ["skydock","plumetown","cloudfield","invertwood","windgorge","boltisle","skycity","skytemple"]
const AMBER := ["sands","moonwell","bonefield","jadepool","sandrift","mirage","sunken","hourtemple"]
const KINDS := ["火","水","木","雷","冰","风","土","光","暗","无"]
const PLAN := {"meadow":"火无","shore":"水冰","forest":"木暗","magnet":"土光","rail":"雷风",
	"yard":"无","rust":"风","loft":"木光","mine":"土","dock":"水","cold":"冰暗","works":"火","hangar":"雷"}
var checks := 0
var errors := 0
var path := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(1704)
	for test: Callable in [_placement,_helpers,_collect,_capacity,_migration,_damaged,_paint]:
		path = "user://p17-04-%d-%d-%s.json" % [OS.get_process_id(),Time.get_ticks_usec(),test.get_method()]
		for suffix in ["",".tmp",".bak",".p15.bak",".p16.bak"]:
			if FileAccess.file_exists(path+suffix):
				quit(2)
				return
		_check(await test.call()==true,"执行至末尾 "+test.get_method())
	print("P17_04 checks=%d errors=%d" % [checks,errors])
	quit(0 if errors==0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",label)


func _load_trip() -> Journey:
	var j := Journey.new()
	j.restore(path)
	return j


func _write(text: String, suffix := "") -> bool:
	var file := FileAccess.open(path+suffix,FileAccess.WRITE)
	if not file: return false
	file.store_string(text)
	file.close()
	return FileAccess.get_file_as_string(path+suffix)==text


func _companion(kind: String) -> Dictionary:
	for family in Species.WILD:
		if Species.DATA[family][1]==kind:
			var unit := Species.make(family)
			Journey.Growth.ensure(unit)
			unit.loan = false
			unit.nickname = "小舟"
			return unit
	return {}


# 老图从出生点找路到每个互动点，按 Explorer 的九点脚印验证每段路。
func _clear(player: Explorer, a: Vector2, b: Vector2) -> bool:
	var n := maxi(1,ceili(a.distance_to(b)/5.0))
	for i in n:
		if not player._can_stand(a.lerp(b,float(i+1)/n)): return false
	return true


func _reachable(player: Explorer, at: Vector2) -> bool:
	var start: Vector2 = player.town.spawn_position()
	var queue := [start]
	var visited := {start:true}
	var cursor := 0
	while cursor<queue.size():
		var pos: Vector2 = queue[cursor]
		cursor += 1
		if pos.distance_to(at)<42 and _clear(player,pos,at): return true
		for dir: Vector2 in [Vector2.RIGHT,Vector2.DOWN,Vector2.UP,Vector2.LEFT]:
			var point := pos+dir*30
			if visited.has(point) or not _clear(player,pos,point): continue
			visited[point] = true
			queue.append(point)
	return false


# 新区的剧本和动态机关另有专项，这里核对初始地面可容纳整只脚印。
func _on_ground(z: String, at: Vector2) -> bool:
	for offset: Vector2 in Explorer.FOOTPRINT:
		var safe := false
		for polygon in Layout.GROUND[z]:
			if Outline.new(polygon).contains(at+offset):
				safe = true
				break
		if not safe: return false
		for polygon in Layout.BLOCKS.get(z,[]):
			if Outline.new(polygon).contains(at+offset): return false
	return true


func _placement() -> bool:
	_check(Journey.VERSION==17 and Journey.ZONES.size()==43 and Journey.ZONES.slice(12,20)==NEW
			and Journey.ZONES.slice(20,27)==Journey.BAY_ZONES and Journey.ZONES.slice(27,35)==SKY
			and Journey.SKY_ZONES==SKY and Journey.AMBER_ZONES==AMBER and Journey.ZONES.slice(35)==AMBER,"保留群山八区和遗湾七区顺序，保留浮空八区并追加沙海八区")
	_check(Power.POINTS.size()==13 and Power.ACTIONS.size()==10 and Power.ACTIONS.has_all(KINDS),"十三张图和十种能力")
	for group in [OLD,NEW]:
		var used := {}
		for z in group:
			var old: bool = z in OLD
			var player := Explorer.new()
			var avoid := []
			var points := Power.spots(z)
			if old:
				player.town = load(Explorer.WILD_MAPS[z]).new()
				_check(points.size()==2 and points.has_all(["skill","skill2"]),"旧图双点 "+z)
				for s in Residents.sites(z)+Route.gates(z): avoid.append(s.pos)
				if z in Rivals.POINTS: avoid.append(Rivals.POINTS[z])
				if z=="forest": avoid.append(Route.TRAINER)
				if z in ["magnet","rail"]: avoid.append_array(player.town.sites.values())
			else:
				_check(points.is_empty(),"新区坐标仅由地图提供 "+z)
				_check(_on_ground(z,Layout.SPAWN[z]),"新区读档落脚点 "+z)
				points = Layout.SITES[z].duplicate()
				avoid.append(Layout.SIGHTINGS[z])
				for key in points:
					if not key.begins_with("skill"): avoid.append(points[key])
			for i in 2:
				var id := "skill" if i==0 else "skill2"
				var label: String = z+"/"+id
				var kind := Power.element(z,id)
				if i>=PLAN[z].length():
					_check(kind=="" and not points.has(id),"无多余能力 "+label)
					continue
				_check(kind==PLAN[z][i] and points.has(id) and not kind in used,"属性与站点 "+label)
				used[kind] = true
				var at: Vector2 = points[id]
				_check(at.is_finite() and Rect2(40,85,1456,916).has_point(at),"站点坐标 "+label)
				for other: Vector2 in avoid:
					_check(at.distance_to(other)>=(158 if old else 94),"避让原交互 "+label+" "+str(other))
				avoid.append(at)
				if old:
					_check(player._can_stand(at) and _reachable(player,at),"沿可走地形到达 "+label)
					for family in player.town.NESTS:
						var limit := 150 if Habitats.trace_in(family,z) else 120
						_check(at.distance_to(player.town.NESTS[family])>=limit,"避让栖息地 "+label+" "+family)
				else:
					_check(_on_ground(z,at),"新区互动点地面 "+label)
			if old:
				points.clear()
				_check(Power.spots(z).size()==2,"坐标独立 "+z)
				player.town.free()
			player.free()
		_check(used.size()==10 and used.has_all(KINDS),"各十种能力无重复")
	return true


func _helpers() -> bool:
	var j := Journey.new()
	_check(Species.WILD.size()==120 and Power.spots("town").is_empty() and Power.use(j,"skill")==""
			and not Power.can_use(j,"skill") and Power.prompt(j,"skill").is_empty(),"无站点地区")
	for z in NEW:
		j.travel_to(z)
		for id in Power.POINTS[z]:
			var kind := Power.element(z,id)
			var helper := _companion(kind)
			j.party.clear()
			j.storage = [helper]
			var label: String = z+id
			_check(not Power.can_use(j,id) and Power.use(j,id).contains(kind) and Power.prompt(j,id).contains("需要"),
					"只在仓库无效 "+label)
			for i in Journey.LIMIT-1: j.party.append(_companion("火" if kind!="火" else "水"))
			for family in Species.WILD:
				var member := Species.make(family)
				var expected: bool = member.element==kind
				member.element = "错" if expected else kind
				member.hp = 0
				j.party.append(member)
				_check(Power.can_use(j,id)==expected,"按末位成员物种基础属性 "+label+" "+family)
				j.party.pop_back()
			_check(not Power.can_use(j,"skill3") and Power.use(j,"skill3")=="" and Power.use(j,id).contains(kind)
					and j.marks.is_empty() and j.field_cast.is_empty(),"无伙伴或无效目标不触发 "+label)
	_check(j.bag==Journey.START_BAG and j.coins==Journey.START_COINS,"未满足条件时奖励不变")
	return true


func _collect() -> bool:
	var j := _load_trip()
	if j.loaded or not j.save(): return false
	var expected_bag := Journey.START_BAG.duplicate()
	var expected_coins := Journey.START_COINS
	var flags := {"isle_boss":true,"rt_works_power":true,"rt_hangar_hard":true}
	j.marks = flags.duplicate()
	for z in PLAN:
		j.travel_to(z)
		var sites: Dictionary = Layout.SITES[z] if z in NEW else Power.spots(z)
		if z in NEW:
			flags["rt_visit_"+z] = true
			j.marks["rt_visit_"+z] = true
		for id in Power.POINTS[z]:
			var row: Array = Power.POINTS[z][id]
			var key := "rt_%s_%s" % [z,id]
			j.feet = sites[id]
			j.party.resize(2)
			j.party.append(_companion(row[0]))
			var original := j.party.duplicate(true)
			_check(Power.can_use(j,id) and Power.prompt(j,id).contains(Power.ACTIONS[row[0]]),"可用提示 "+key)
			var msg := Power.use(j,id)
			_check(msg.contains("获得") and msg.contains(Power.RESULTS[row[0]]) and msg.length()<=42
					and (row[0] in ["水","火"] or msg.contains("小舟")),"动作和领取说明 "+key)
			_check(j.party==original and j.field_cast.get("key")==key,"无伤无耗无配招变化 "+key)
			if row[1]=="coins": expected_coins += row[2]
			else: expected_bag[row[1]] = expected_bag.get(row[1],0)+row[2]
			flags[key] = true
			_check(j.marks==flags and j.coins==expected_coins and j.bag==expected_bag,"奖励准确 "+key)
			_check(not Power.can_use(j,id) and Power.use(j,id).contains("探索") and j.party==original
					and j.coins==expected_coins and j.bag==expected_bag,"同帧连按只发一次 "+key)
			if not j.save(): return false
			var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
			_check(data.version==17 and data.cooldowns.size()==43 and not data.has("field_cast"),"只保存完成状态 "+key)
			j = _load_trip()
			_check(j.loaded and j.error=="" and j.zone==z and j.feet==sites[id] and j.field_cast.is_empty()
					and j.marks==flags and j.party[2].nickname=="小舟","逐点重读 "+key)
			_check(not Power.can_use(j,id) and Power.prompt(j,id).contains("已探索") and Power.use(j,id).contains("探索")
					and j.coins==expected_coins and j.bag==expected_bag and j.field_cast.is_empty(),"重启不重领 "+key)
	_check(expected_coins==745 and j.bag=={"potion":5,"revive":4,"crystal":0,"chest":1,"net":5,
			"cleanse":5,"lure":6,"tonic":4,"group":3},"二十处奖励合计，不增潮晶或装备")
	_check(j.gear_bag.is_empty() and not j.boss_won and not j.trainer_won and j.dive.is_empty(),"不代替剧情或远征")
	j.travel_to("town")
	_check(j.save() and _load_trip().marks==flags and not FileAccess.file_exists(path+".p16.bak"),"回镇保留，纯新档不伪造旧版")
	return true


func _capacity() -> bool:
	var j := _load_trip()
	j.travel_to("meadow")
	j.bag.potion = Journey.MAX_COUNT-1
	_check(Power.use(j,"skill").contains("上限") and j.bag.potion==Journey.MAX_COUNT-1
			and j.marks.is_empty() and j.field_cast.is_empty(),"只空一件不能部分领取两件")
	j.bag.potion -= 1
	_check(Power.use(j,"skill").contains("获得") and j.bag.potion==Journey.MAX_COUNT,"有余量后完整重试")
	j.travel_to("yard")
	_check(j.field_cast.is_empty(),"换图取消演出")
	j.party.append(_companion("无"))
	j.coins = Journey.MAX_COUNT-79
	_check(Power.use(j,"skill").contains("放不下") and j.coins==Journey.MAX_COUNT-79
			and not j.marks.has("rt_yard_skill") and j.field_cast.is_empty(),"金币溢出不确认探索")
	j.coins -= 1
	_check(Power.use(j,"skill").contains("获得") and j.coins==Journey.MAX_COUNT and j.save(),"金币余量恢复后重试")
	j.restore(path)
	_check(j.loaded and j.field_cast.is_empty() and j.marks=={"rt_meadow_skill":true,"rt_yard_skill":true}
			and j.bag.potion==Journey.MAX_COUNT and j.coins==Journey.MAX_COUNT,"两个上限精确读回")
	return true


func _old_sample() -> Dictionary:
	var j := _load_trip()
	j.travel_to("rail")
	j.feet = Vector2(350,512)
	j.cooldowns.ex37 = 1.5
	j.marks.isle_boss = true
	if not j.save(): return {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	data.version = 12
	for key in ["hunt","tide_phase","tide_left","rare_intro","fast_wild"]: data.erase(key)
	for z in NEW+Journey.BAY_ZONES+SKY+AMBER: data.cooldowns.erase(z)
	_check(data.cooldowns.size()==12,"V12 样本保留旧地图集合")
	# V12 也可持有 0.2.8 原航图的未完航次。
	data.dive = {"seed":784,"step":3,"path":["fight","ruins",Run.route({"seed":784})[2][0]],"boons":["cell"],
			"hp":[12,3],"choice":0,"coins":38,"relics":1,"bag":{"potion":2},"pick":false,"chart":0,"difficulty":0}
	return data


func _migration() -> bool:
	var data := _old_sample()
	var v12 := JSON.stringify(data)
	if not _write("{") or not _write(v12,".bak") or not _write("保留原件",".p15.bak"): return false
	var j := _load_trip()
	_check(j.loaded and j.error.contains("备用") and j.zone=="rail" and j.cooldowns.ex37==1.5
			and j.marks==data.marks and j.positions.size()==2,"主档损坏时回退 V12 备用")
	_check(Run.current(j.dive)=="station" and j.dive.chart==0 and Run.route(j.dive)[3]==["station"]
			and not FileAccess.file_exists(path+".p16.bak"),"旧航线只读不改写")
	for z in NEW+Journey.BAY_ZONES+SKY+AMBER:
		j.zone = z
		_check(j.cooldowns.is_empty() and not j.positions.has(z) and not j.marks.has("rt_visit_"+z)
				and not j.marks.has("visit_"+z),"不虚构到访 "+z)
		j.cooldowns.ray = 3
	j.zone = "rail"
	_check(j.save() and FileAccess.get_file_as_string(path+".bak")==v12
			and FileAccess.get_file_as_string(path+".p16.bak")==v12,"从备用迁移也归档真实旧版")
	j = _load_trip()
	_check(j.loaded and j.error=="" and j.dive.chart==0 and j.dive.hp==[12,3] and j.dive.boons==["cell"]
			and j.dive.coins==38 and Run.current(j.dive)=="station","V17 重读 0.2.8 航线")
	j.travel_to("town")
	for z in Journey.ZONES:
		j.zone = z
		_check(j.cooldowns.is_empty(),"回镇清全区冷却 "+z)
	# 模拟回退后旧版又写入不同的健康 V12 档，首迁副本不能被覆盖。
	data.coins = 560
	if not _write(JSON.stringify(data)): return false
	j = _load_trip()
	_check(j.loaded and j.coins==560 and j.save() and FileAccess.get_file_as_string(path+".p16.bak")==v12
			and FileAccess.get_file_as_string(path+".p15.bak")=="保留原件","历史副本写一次")
	return true


func _damaged() -> bool:
	var old := _old_sample()
	var current: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for key in ["version","zone","unknown","point","missing","type","numeric","false","control","v12_zone","v12_point",
			"sky_missing","sky_point","v15_sky_zone","v15_sky_point","amber_missing","amber_point","v16_amber_zone","v16_amber_point"]:
		var data: Dictionary = (old if key.begins_with("v12") else current).duplicate(true)
		if key.begins_with("v15"):
			data.version = 15
			for z in SKY+AMBER: data.cooldowns.erase(z)
		if key.begins_with("v16"):
			data.version = 16
			for z in AMBER: data.cooldowns.erase(z)
		match key:
			"version": data.version = Journey.VERSION + 1
			"zone": data.zone = "unbuilt"
			"unknown": data.positions["unbuilt"] = [100,100]
			"point": data.positions.yard = [33,"x"]
			"missing": data.cooldowns.erase("works")
			"type": data.cooldowns.cold = []
			"numeric": data.marks.rt_visit_yard = 1
			"false": data.marks.rt_yard_skill = false
			"control": data.marks["rt_hangar_\nboss"] = true
			"v12_zone": data.zone = "hangar"
			"v12_point": data.positions.yard = [33,99]
			"sky_missing": data.cooldowns.erase("skycity")
			"sky_point": data.positions.skydock = [33,false]
			"v15_sky_zone": data.zone = "skydock"
			"v15_sky_point": data.positions.skytemple = [120,121]
			"amber_missing": data.cooldowns.erase("sands")
			"amber_point": data.positions.bonefield = [12,true]
			"v16_amber_zone": data.zone = "sands"
			"v16_amber_point": data.positions.mirage = [120,121]
		var bad := JSON.stringify(data)
		if not _write(bad): return false
		var j := _load_trip()
		_check(not j.loaded and not j.error.is_empty() and not j.save()
				and FileAccess.get_file_as_string(path)==bad,"异常文件原样留存 "+key)
	if not _write(JSON.stringify(current),".bak"): return false
	var recovered := _load_trip()
	_check(recovered.loaded and recovered.error.contains("备用") and recovered.zone=="rail"
			and recovered.marks==current.marks and recovered.save(),"无效主档可用 V17 备用")
	return true


# 渲染回调真实调用 CanvasItem 绘图。手动给世界时间，测试不依赖显示器刷新率。
class Layer extends Node2D:
	var started := false
	var samples := 0
	var done := 0
	var crew := {}

	func _draw() -> void:
		if started: return
		started = true
		for z in PLAN:
			var sites: Dictionary = Layout.SITES[z] if z in NEW else Power.spots(z)
			for id in Power.POINTS[z]:
				var t := Journey.new()
				t.travel_to(z)
				t.party.clear()
				Power.draw(self,t,sites,50.0)
				t.party.append(crew[Power.element(z,id)])
				Power.draw(self,t,sites,51.0)
				if not Power.use(t,id).contains("获得"): return
				var bag := t.bag.duplicate()
				var coins := t.coins
				var marks := t.marks.duplicate()
				for i in 41:
					Power.draw(self,t,sites,52.0+i*.04)
					if i<=38 and t.field_cast.get("start")!=52.0: return
					if i>=39 and not t.field_cast.is_empty(): return
					samples += 1
				Power.draw(self,t,sites,84.0)
				if t.bag!=bag or t.coins!=coins or t.marks!=marks or not t.field_cast.is_empty(): return
				done += 1


# 单独记录每帧图元，排除浮标后仍须有十种不同的初态、动作与完成态。
class Shape extends "res://world/power_scene.gd":
	var ops := []

	func _rect(x: float,y: float,w: float,h: float,tone: Color) -> void:
		if w>=.5 and h>=.5: ops.append([0,Vector2(x,y).round(),Vector2(w,h).round(),tone])

	func _line(a: Vector2,b: Vector2,tone: Color,width := 2.0) -> void:
		ops.append([1,a.round(),b.round(),tone,width])

	func _disc(pos: Vector2,radius: float,tone: Color) -> void:
		if radius>0: ops.append([2,pos.round(),radius,tone])

	func _badge(_kind: String,_ready: bool) -> void:
		pass


func _paint() -> bool:
	var layer := Layer.new()
	for kind in KINDS: layer.crew[kind] = _companion(kind)
	root.add_child(layer)
	await process_frame
	await process_frame
	_check(layer.done==20 and layer.samples==820,"二十处图层在连续时间内完成，不重发奖励")
	layer.free()
	var poses := []
	for kind in KINDS:
		var shapes := []
		for phase: float in [-1.0,.23,.42,.65,1.0]:
			var shape := Shape.new()
			shape.paint(null,Vector2.ZERO,kind,5.0,phase,true)
			_check(shape.ops.size()>=10 and not shape.ops in poses and not shape.ops in shapes,"图元差异 "+kind+str(phase))
			shapes.append(shape.ops)
		poses.append_array(shapes)
	if "--sheet" in OS.get_cmdline_user_args(): _check(_sheet(poses),"绘制交互物分镜")
	return true


# 可选无窗口验看。只把自绘图元平铺到测试目录，不加载游戏贴图。
func _sheet(poses: Array) -> bool:
	var folder := OS.get_environment("APPDATA").replace("\\","/").trim_suffix("/")
	if not folder.ends_with("/.tools/runtime-p17-04"): return false
	var sheet := Image.create(700,840,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("75aa9b"))
	for i in poses.size():
		var base := Vector2i(70+i%5*140,67+floori(i/5.0)*84)
		if i%2==1: sheet.fill_rect(Rect2i(base-Vector2i(70,67),Vector2i(140,84)),Color("67958e"))
		for op in poses[i]:
			var a: Vector2 = op[1]
			var color: Color = op[3]
			var b: Vector2 = op[2] if op[0]==1 else a
			var r: float = op[4]*.5 if op[0]==1 else (op[2] if op[0]==2 else 0)
			var low := Vector2i((a.min(b)-Vector2.ONE*r).floor())
			var high := Vector2i(a+op[2]) if op[0]==0 else Vector2i((a.max(b)+Vector2.ONE*r).ceil())
			for y in range(low.y,high.y):
				for x in range(low.x,high.x):
					var p := Vector2(x+.5,y+.5)
					var near := a if a==b else Geometry2D.get_closest_point_to_segment(p,a,b)
					if op[0]!=0 and p.distance_to(near)>r: continue
					var dst := base+Vector2i(x,y)
					sheet.set_pixelv(dst,sheet.get_pixelv(dst).blend(color))
	return sheet.save_png(folder+"/field-preview.png")==OK
