extends RefCounted
## 局内进度与远征统计分别校验。只读取约定字段，不能由断点替换原队、装备或旅行库存。
const PATH := ["fight","elite","ruins","station","event","cache","rest","whale","sky"]
const BOONS := ["tide","cell","breaker","nerve","shell","hunter","pulse","edge",
	"sparkle","ram","surge","shelter","gust","focus","medic","salvage",
	"treasure","flask","beacon","bounty","camp","cart","lifeline","tithe"]
const GOODS := ["potion","revive","tonic","group","cleanse"]
const STATS := ["runs","wins","losses","retreats","best","relics","hard_wins","master_wins","best_depth"]
const LIMITS := {"best":6,"best_depth":2}
const SAFE := 9007199254740991


static func _integer(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= low and value <= high and value == floor(value)


static func progress(data: Variant, team: Array) -> Dictionary:
	if not data is Dictionary or data.is_empty(): return {}
	if not _integer(data.get("seed"),1,2147483646) or not _integer(data.get("step"),0,5): return {}
	if not _integer(data.get("difficulty",0),0,2) or not _integer(data.get("chart",0),0,1): return {}
	# 缺字段的 0.2.8 航次继续用原图与原强化池，不能在存取时切换航图。
	var chart := int(data.get("chart",0))
	var pool := BOONS.slice(0,8) if chart==0 else BOONS
	if not _integer(data.get("choice",-1),-1,1) or not _integer(data.get("relics"),0,2): return {}
	if not data.get("pick") is bool or not data.get("bag") is Dictionary: return {}
	var choice := int(data.get("choice",-1))
	var step := int(data.step)
	# 单路线节点不存在第二个入口。待选强化时还没选择下一站。
	var fork := step in [2,4] or (chart==1 and step==3)
	if choice==1 and not fork: return {}
	if not data.get("path") is Array or data.path.size()!=step: return {}
	if not data.get("boons") is Array or data.boons.size() > pool.size(): return {}
	if data.pick and (choice!=-1 or data.boons.size()==pool.size()): return {}
	if not data.get("hp") is Array or data.hp.size() != team.size(): return {}
	var path: Array[String] = []
	for code in data.path:
		if not code is String or code not in PATH or (chart==0 and code=="sky"): return {}
		path.append(code)
	var boons: Array[String] = []
	for key in data.boons:
		if not key is String or key not in pool or key in boons: return {}
		boons.append(key)
	var hp: Array[int] = []
	for i in team.size():
		if not _integer(data.hp[i],0,team[i].max_hp): return {}
		hp.append(int(data.hp[i]))
	if not hp.any(func(n): return n > 0): return {}
	if not _integer(data.get("coins"),0,SAFE): return {}
	var bag := {}
	for id in data.bag:
		if id not in GOODS: return {}
	for id in GOODS:
		var count: Variant = data.bag.get(id,0)
		if not _integer(count,0,SAFE): return {}
		bag[id] = int(count)
	return {"seed":int(data.seed),"difficulty":int(data.get("difficulty",0)),"chart":chart,
			"step":step,"path":path,"boons":boons,"hp":hp,"bag":bag,
			"coins":int(data.coins),"relics":int(data.relics),"pick":data.pick,"choice":choice}


static func stats(data: Variant) -> Dictionary:
	var counters := {}
	if data is Dictionary:
		for key in STATS:
			if _integer(data.get(key),0,LIMITS.get(key,SAFE)): counters[key] = int(data[key])
	return counters
