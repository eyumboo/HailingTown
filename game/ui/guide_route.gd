extends RefCounted
## 两本图鉴共用栖息地坐标和跨区路线。隐藏区固定指向父区入口。
const Habitats := preload("res://core/habitats.gd")
const REGIONS := Habitats.ZONES
const Residents := preload("res://world/residents.gd")
const Atlas := preload("atlas_log.gd")
const Ridge := preload("res://core/rust_line.gd")
const Bay := preload("res://world/bay/layout.gd")
const SkyLayout=preload("res://world/sky/layout.gd")
const Desert=preload("res://world/amber/layout.gd")
const NESTS := {
	"flats":Bay.NESTS.flats, "mangrove":Bay.NESTS.mangrove, "coral":Bay.NESTS.coral,
	"belfry":Bay.NESTS.belfry, "arcade":Bay.NESTS.arcade, "sanctum":Bay.NESTS.sanctum,
	"meadow":preload("res://world/meadow.gd").NESTS,
	"shore":preload("res://world/shore.gd").NESTS,
	"forest":preload("res://world/forest.gd").NESTS,
	"magnet":preload("res://world/magnet.gd").NESTS,
	"rail":preload("res://world/rail.gd").NESTS,
}


static func directions(_trip, zone: String, destination: String) -> String:
	if zone == destination: return "已在本区，橙色标记为目的地。"
	if destination in Desert.NAMES:
		if not _trip.marks.has("sky_altar"): return "先在苍穹神殿重启回风祭坛。"
		if not _trip.marks.has("amber_portal"): return "到苍穹神殿，调查回风祭坛。"
		if _trip.marks.has("visit_"+destination): return "按 F4 选琥珀沙海，前往%s。"%Desert.NAMES[destination]
		return "按 F4 前往落金沙丘，沿沙道向东走。"
	if destination in SkyLayout.NAMES:
		if not _trip.marks.has("bay_portal"): return "击败千腕灯母，到她身后定位星界门。"
		if _trip.marks.has("visit_"+destination): return "按 F4 选浮空群岛，前往%s。"%SkyLayout.NAMES[destination]
		return "按 F4 到星落平台，沿风路向东探索。"
	if destination in Bay.NAMES:
		if not _trip.marks.has("rt_hangar_boss"): return "击败普通磁轨天牛后，按 K 开启潮汐遗湾航线。"
		if _trip.marks.has("visit_"+destination): return "按 K 打开遗湾航图，选择%s。"%REGIONS[destination]
		return "按 K 到贝灯港，沿航图中的连线步行探索。"
	if zone in SkyLayout.NAMES or zone in Desert.NAMES: return "按 F4 打开跨界航图，切换至海铃世界。"
	if zone in Bay.NAMES: return "按 G 返回海铃镇，或按 M → T 打开快速旅行。"
	if destination in Atlas.ISLAND:
		var locked:=Atlas.blockage(_trip,destination)
		if locked.is_empty(): return "在室外按 M → T，选择%s快速旅行。"%REGIONS[destination]
		if not _trip.vault.boss: return "先击败普通潮钟巨龟，再从潮汐站乘车。"
		if zone=="train": return "在车厢右端按 Enter 下车，向东出站。"
		if zone=="depot":
			if not _trip.marks.get("isle_power",false): return "先启动站台东侧的供电箱，出站去磁砂海岸。"
			return "从车站向东，穿过磁砂海岸到高架铁路。" if destination=="rail" else "从站台东侧出站，到磁砂海岸。"
		if zone=="magnet": return "从磁砂海岸东边的路口按 Enter 上高架。"
		if zone in ["rail","pump","grid","core"]: return "沿来路返回高架铁路。" if destination=="rail" else "从高架铁路西端按 Enter 返回磁砂海岸。"
		if Atlas.blockage(_trip,"magnet").is_empty(): return "M → T → 0 到磁砂海岸，从东口上高架。"
		if Atlas.blockage(_trip,"depot").is_empty(): return "M → T → 9 到雾礁岛车站，再向东出站。"
		return "M → T → 7 到潮汐站，进门按 T 乘车。"
	if zone in Atlas.ISLAND or zone=="train" or zone in Ridge.IDS:
		if Atlas.reached(_trip,destination): return "在室外按 M → T，选择%s快速旅行。"%REGIONS[destination]
		return "在室外按 M → T → 2 回海铃镇，沿东路出发。"
	if zone == "vault":
		if destination == "forest": return "在遗窟按 L 返回海岸森林。"
		if destination == "shore": return "按 L 回到海岸森林，再从西侧林道前往石滩。"
	if zone == "forest" and destination == "shore": return "从森林西侧的林道返回退潮石滩。"
	if zone == "shore" and destination == "meadow": return "从石滩西侧的沙路返回滨海草原。"
	var keys := []
	if zone != "town" and destination == "meadow": return "在室外按 G 回镇，再按 G 前往滨海草原。"
	if zone == "town": keys.append("G")
	if destination != "meadow" and zone != "shore": keys.append("L")
	if destination == "forest": keys.append("L")
	return "回到室外后按  %s  前往%s。" % [" → ".join(keys),REGIONS[destination]]


static func point(id: String, destination: String) -> Vector2:
	var area := Habitats.zone(id)
	if area in Habitats.PARENT:
		for site in Residents.sites(destination):
			if site.id == area: return site.pos
		return Vector2.INF
	if destination in Desert.NAMES: return Desert.NESTS[destination].get(id,Vector2.INF)
	if destination in SkyLayout.NAMES: return SkyLayout.NESTS[destination].get(id,Vector2.INF)
	if destination in Bay.NAMES: return Bay.NESTS.get(destination,{}).get(id,Vector2.INF)
	return NESTS[destination].get(id,Vector2.INF)


static func sheet(zone:String) -> Texture2D:
	if zone in Desert.NAMES: return load("res://art/amberland/%s.png"%zone)
	if zone in SkyLayout.NAMES:
		return preload("res://world/sky/backdrop.gd").texture(zone,preload("res://world/sky/terrain.gd").new(zone))
	return load(("res://art/bay/%s.png" if zone in Bay.NAMES else "res://world/%s.png") % zone)
