extends RefCounted
## 世界地图和图鉴共用抵达条件。只读旅行记录，打开地图不写「到访」。
const Habitats := preload("res://core/habitats.gd")
const Jobs := preload("res://core/commissions.gd")
const Cup := preload("res://core/cup.gd")
const Railway := preload("res://core/railway.gd")
const MAINLAND := ["town","meadow","shore","forest","vault"]
const ISLAND := ["depot","magnet","rail","pump","grid","core"]
const HINTS := {
	"meadow":"从镇东的小路前往滨海草原",
	"shore":"穿过滨海草原东侧的沙路",
	"forest":"从退潮石滩向东穿过林道",
	"vault":"击败青岚后，从听潮花径进入",
	"magnet":"从雾礁岛车站出站，前往海岸",
	"rail":"穿过磁砂海岸，登上高架铁路",
	"pump":"扳动高架道岔，进入发电所",
	"grid":"先在泵房排水或接通旁路",
	"core":"接通配电层两端电闸并击败精英",
}
const ISLAND_MARKS := {
	"depot":[["isle_power","站台供电"]],
	"magnet":[["isle_magnet_rival",Railway.TITLES.magnet],["isle_cave","磁晶暗洞"]],
	"rail":[["isle_rail_switch","铁路道岔"],["isle_rail_rival",Railway.TITLES.rail]],
	"pump":[["isle_pump","泵房通路"]],
	"grid":[["isle_grid","配电电闸"],["isle_grounded","接地保护"],["isle_elite","守门精英"]],
	"core":[["isle_boss",Railway.TITLES.boss],["isle_hard","过载挑战"]],
}


static func reached(t,id:String) -> bool:
	return id=="town" or t.zone==id or t.marks.get("visit_"+id,false)


static func blockage(t,id:String) -> String:
	if id in MAINLAND: return "" if reached(t,id) else HINTS[id]
	if not t.vault.boss: return "先击败普通潮钟巨龟，开通列车"
	if id=="train": return "仅可在潮汐站或雾礁岛车站乘车"
	if not t.marks.get("visit_depot",false): return "从潮汐站乘车，首次抵达雾礁岛"
	if not t.marks.get("isle_power",false): return "在雾礁岛车站接通站台电源"
	if not t.marks.get("visit_"+id,false): return HINTS.get(id,"先到访此地，登记旅行站点")
	return ""


static func visited_count(t,zones:Array) -> int:
	var n:=0
	for id in zones:
		if reached(t,id): n+=1
	return n


static func _wild(t,id:String,owned:Dictionary) -> Dictionary:
	var local:=Habitats.members(id)
	var extra:=0
	for room in Habitats.PARENT:
		if Habitats.PARENT[room]!=id: continue
		if not t.marks.get("found_"+room,false): continue
		var branch:=Habitats.members(room)
		extra+=branch.size()
		local.append_array(branch)
	var known:=0
	var caught:=0
	for key in local:
		if owned.has(key): caught+=1
		if owned.has(key) or t.seen.get(key,false): known+=1
	return {"total":local.size(),"seen":known,"owned":caught,"extra":extra}


static func _boxes(t,id:String) -> Array:
	# 只列确实存在的地图宝箱。两处暗门在发现前不会提前泄露。
	var m:Dictionary=t.marks
	var boxes:=[]
	match id:
		"meadow": boxes.append(m.get("field_box",false))
		"shore":
			if m.get("found_grotto",false) or m.get("grotto_box",false): boxes.append(m.get("grotto_box",false))
		"forest":
			boxes.append(m.get("wood_box",false))
			if m.get("found_grove",false) or m.get("grove_box",false): boxes.append(m.get("grove_box",false))
		"vault": boxes.append(t.vault.hidden)
		"magnet","rail": boxes.append(m.get("isle_"+id+"_cache",false))
		"grid":
			if m.get("isle_grid",false) or m.get("isle_chest",false): boxes.append(m.get("isle_chest",false))
	return boxes


static func _tasks(t,owned:Dictionary) -> Dictionary:
	var tasks:={}
	for area in MAINLAND+ISLAND+["station","arena","train"]: tasks[area]=[]
	for key in Jobs.IDS:
		var status:=Jobs.status(t,key)
		if status not in ["可领取","进行中","可接取"]: continue
		var area:="town"
		if status=="可接取":
			if key in Jobs.CLASSIC: area="station"
			elif key=="wood": area="forest"
		else:
			match key:
				"prints","watch","leaves": area="meadow"
				"wave","buoys": area="shore"
				"mail": area="town" if t.marks.has("letter") else "shore"
				"wood": area="forest"
				"glow": area="town" if owned.has("lamp") else "meadow"
		tasks[area].append(Jobs.JOBS[key][0]+" · "+status)
	if t.marks.get("adopt_start",false) and not t.marks.get("adopted",false):
		var ready:=true
		for family in ["ember","tide"]:
			if t.marks.has("adopt_"+family): continue
			tasks[Habitats.zone(family)].append("收养手记 · 记录脚印")
			ready=false
		if ready: tasks.town.append("收养手记 · 回研究所")
	if not t.marks.get("isle_letter",false):
		if t.marks.get("isle_post",false): tasks.depot.append("明信片 · 交给值班员")
		elif reached(t,"train"): tasks.train.append("明信片 · 找乘客小沫")
	if t.marks.has("isle_boss") and not t.marks.has("dive_whale"):
		tasks.magnet.append("深海远征 · 北崖暗洞")
	return tasks


static func _milestones(t,id:String) -> Array:
	var rows:=[]
	match id:
		"arena":
			var wins:=0
			for n in Cup.COUNT:
				if Cup.cleared(t,n): wins+=1
			rows.append(["海铃杯首胜","%d / %d"%[wins,Cup.COUNT]])
			for size in [3,6]:
				var total:=0
				for n in Cup.COUNT:
					if t.marks.get("cup_%d_%d"%[size,n],false): total+=1
				rows.append(["六选三" if size==3 else "六对六","%d / %d"%[total,Cup.COUNT]])
		"town":
			var paid:=0
			for key in Jobs.IDS:
				if t.marks.get("paid_"+key,false): paid+=1
			rows.append(["委托已结清","%d / %d"%[paid,Jobs.IDS.size()]])
			rows.append(["研究所收养",t.marks.get("adopted",false)])
			rows.append(["灯塔寄居蟹",t.boss_won])
		"station":
			rows.append(["登记委托板",t.marks.get("board",false)])
			rows.append(["开通跨海列车",t.vault.boss])
			rows.append(["雾礁岛供电",t.marks.get("isle_power",false)])
		"meadow","shore": rows.append(["野外训练师",t.records.get(id,0)>0])
		"forest": rows.append(["巡林人青岚",t.trainer_won])
		"vault":
			rows.append(["两座潮钟","%d / 2"%(int(t.vault.bell_a)+int(t.vault.bell_b))])
			rows.append(["守桥精英",t.vault.elite])
			rows.append(["潮钟巨龟",t.vault.boss])
		"train":
			rows.append(["列车通车",t.vault.boss])
			rows.append(["接过明信片",t.marks.get("isle_post",false) or t.marks.get("isle_letter",false)])
			rows.append(["交给值班员",t.marks.get("isle_letter",false)])
		_:
			for mark in ISLAND_MARKS.get(id,[]): rows.append([mark[1],t.marks.get(mark[0],false)])
	return rows


static func index_for(t) -> Dictionary:
	var owned:Dictionary=t.collection()
	var tasks:=_tasks(t,owned)
	var result:={}
	for id in tasks:
		var zone:String="town" if id in ["arena","station"] else id
		var boxes:=_boxes(t,id)
		result[id]={"tasks":tasks[id],"wild":_wild(t,id,owned),"rows":_milestones(t,id),
			"boxes":boxes.size(),"opened":boxes.count(true),"arrived":reached(t,zone),
			"locked":blockage(t,zone)}
	return result
