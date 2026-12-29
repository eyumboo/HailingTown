extends RefCounted
## 每片栖息地的同族只有一个活动个体。结果在首次生成时确定，直到捕获或击败。
const Habitats = preload("habitats.gd")
const Forms = preload("forms.gd")
const Ridge = preload("rust_line.gd")
const Jobs = preload("commissions.gd")
const RATES := [2, 5, 10, 20, 100]
const AWARDS := {1:"珍稀发现者", 5:"网铃和诱铃各 5 枚", 10:"星潮指针", 20:"星潮旅装",
	30:"星潮战斗主题", 50:"珍稀收藏大师", 58:"群星共鸣 · 纪念场景",
	68:"云海寻踪者 · 1360 金币",88:"星界收藏家 · 1760 金币",100:"百族观测家 · 2000 金币",120:"三界寻星者 · 2400 金币"}
var target := ""
var progress := {}
var seen := {}
var caught := {}
var event := {}
var left: int
var _seed: int
var _cycles := {}
var _live := {}
var _noticed := {}
# 瞬时反馈独立于旅行档，读档、开启图鉴或切换地图时不会重放。
var discovery := ""
var bulletin := ""
var reward := ""


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	_seed = rng.randi()
	left = rng.randi_range(15,25)


static func valid_site(zone:String, id:String) -> bool:
	return id not in Habitats.TALES and id in Habitats.DATA and (zone in Habitats.zones(id) or Ridge.PICKS.get(zone)==id or Jobs.RARE.get(zone)==id)


func select(id:String) -> void:
	if id=="" or (id in Habitats.DATA and id not in Habitats.TALES): target = id


func rate(id:String) -> int:
	if id in Habitats.TALES: return 0
	if target=="" or id!=target: return 1
	return RATES[mini(4,int(progress.get(id,0)) / 5)]


func is_event(zone:String, id:String) -> bool:
	return not event.is_empty() and event.zone==zone and event.id==id


func is_rare(zone:String, id:String) -> bool:
	var key := zone+"/"+id
	if not _live.has(key):
		if not valid_site(zone,id): return false
		# 同一份存档即使在自动保存前重启，也得到同一栖息地同一代个体的判定。
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([_seed,key,int(_cycles.get(key,0))])
		_live[key] = rng.randi_range(1,100) <= rate(id)
	return _live[key]


func observe(zone:String, id:String) -> void:
	var key := zone+"/"+id
	if _noticed.has(key) or not is_rare(zone,id): return
	_noticed[key] = true
	seen[id] = true
	discovery = id


func record(unit:Dictionary) -> void:
	if not unit.get("rare",false) or unit.get("loan",false): return
	var id:String = unit.id
	if not id in Habitats.DATA: return
	seen[id] = true
	var first := not caught.has(id)
	caught[id] = maxi(caught.get(id,0),unit.get("stage",0))
	if first and caught.size() in AWARDS: reward = AWARDS[caught.size()]


func title() -> String:
	if caught.size()>=120: return "三界寻星者"
	if caught.size()>=100: return "百族观测家"
	if caught.size()>=88: return "星界收藏家"
	if caught.size()>=68: return "云海寻踪者"
	if caught.size()>=58: return "群星共鸣"
	if caught.size()>=50: return "珍稀收藏大师"
	return "珍稀发现者" if not caught.is_empty() else ""


func _next(key:String) -> void:
	_live.erase(key)
	_noticed.erase(key)
	_cycles[key] = int(_cycles.get(key,0))+1


func start_event(id:String) -> void:
	if id in Habitats.TALES or id not in Habitats.DATA or not event.is_empty(): return
	var zone := Habitats.zone(id)
	var key := zone+"/"+id
	# 事件引来一只新的野生个体。已存在的珍稀个体不被替换。
	if _live.has(key) and not _live[key]: _next(key)
	_live[key] = true
	event = {"zone":zone,"id":id}
	bulletin = "生态异动  ·  %s  %s  ·  R 查看" % [Habitats.ZONES[zone],Habitats.spot(id)]


func _roll_event(region:String, marks:Dictionary, places:Dictionary) -> void:
	var options := []
	var distant := []
	for id in Habitats.IDS:
		if id in Habitats.TALES: continue
		var zone := Habitats.zone(id)
		if zone in Habitats.PARENT:
			if not marks.has("found_"+zone) and zone!=region: continue
		elif zone!="meadow" and zone!=region and zone not in places and not marks.has("visit_"+zone):
			continue
		if _live.get(zone+"/"+id,false): continue
		options.append(id)
		if zone!=region: distant.append(id)
	if not distant.is_empty(): options = distant
	if not options.is_empty(): start_event(options.pick_random())


func resolve(zone:String, id:String, outcome:String, rare:bool, marks:Dictionary, places:Dictionary) -> void:
	if not valid_site(zone,id): return
	if rare: seen[id] = true
	discovery = ""
	# 逃跑及全队战败遵循普通野战规则。同一个体不重抽、不累加进度。
	if outcome not in ["won","caught"]: return
	_next(zone+"/"+id)
	if rare and outcome=="caught":
		progress.erase(id)
	elif id==target:
		progress[id] = mini(20,int(progress.get(id,0))+1)
	if is_event(zone,id):
		event.clear()
		bulletin = ""
		left = randi_range(15,25)
	elif event.is_empty():
		left = maxi(0,left-1)
		if left==0: _roll_event(zone,marks,places)


func pack() -> Dictionary:
	return {"target":target, "progress":progress, "seen":seen, "caught":caught, "event":event,
		"left":left, "seed":_seed, "cycles":_cycles, "live":_live, "noticed":_noticed}.duplicate(true)


static func _whole(value:Variant, high:int) -> bool:
	return (value is int or value is float) and value>=0 and value<=high and value==int(value)


func unpack(raw:Variant) -> bool:
	if not raw is Dictionary or not raw.get("target") is String: return false
	if raw.target in Habitats.TALES or (raw.target!="" and raw.target not in Habitats.DATA): return false
	if not _whole(raw.get("seed"),4294967295) or not _whole(raw.get("left"),25): return false
	for section in ["progress","seen","caught","event","cycles","live","noticed"]:
		if not raw.get(section) is Dictionary: return false
	for part in ["progress","seen","caught"]:
		for id in raw[part]:
			if id not in Habitats.DATA: return false
			if part=="seen" and not is_same(raw.seen[id],true): return false
			if part=="progress" and (id in Habitats.TALES or not _whole(raw.progress[id],20)): return false
			if part=="caught" and (not raw.seen.has(id) or not _whole(raw.caught[id],Forms.count_for(id)-1)): return false
	for part in ["cycles","live","noticed"]:
		for key in raw[part]:
			if not key is String: return false
			var site:PackedStringArray = key.split("/")
			if site.size()!=2 or not valid_site(site[0],site[1]): return false
			if part=="cycles" and not _whole(raw.cycles[key],9007199254740991): return false
			if part=="live" and not raw.live[key] is bool: return false
			if part=="noticed" and (not is_same(raw.noticed[key],true) or not raw.live.get(key,false) or not raw.seen.has(site[1])): return false
	if not raw.event.is_empty():
		if raw.event.get("id") not in Habitats.DATA or raw.event.get("zone")!=Habitats.zone(raw.event.id): return false
		if not raw.live.get(raw.event.zone+"/"+raw.event.id,false): return false
	target = raw.target
	_seed = int(raw.seed)
	left = int(raw.left)
	seen = raw.seen.duplicate()
	caught = raw.caught.duplicate()
	progress = raw.progress.duplicate()
	event = raw.event.duplicate()
	_live = raw.live.duplicate()
	_noticed = raw.noticed.duplicate()
	_cycles = raw.cycles.duplicate()
	for dict in [progress,caught,_cycles]:
		for key in dict: dict[key] = int(dict[key])
	return true
