extends RefCounted
## 读取现有进度。所有权仍属于原来的任务、章节和地图。
const Stories=preload("res://core/reunions.gd")
const BloomRoute=preload("res://ui/bloom_route.gd")
const Pairs=preload("res://core/pair_work.gd")
const Details=preload("res://world/field_detail.gd")
const SandSites=preload("res://world/amber/layout.gd")
const SkySites=preload("res://world/sky/layout.gd")
const Bay=preload("res://world/bay/layout.gd")
const Locals=preload("res://world/residents.gd")
const Power=preload("res://core/field_power.gd")
const Atlas=preload("atlas_log.gd")
const Cinema=preload("story_screen.gd")
const Doors={
	"town":["海风工坊",Vector2(1280,670),"战胜灯塔寄居蟹","沿东街去找海风工坊，试试里面的装置。"],
	"yard":["旧轨调度室",Vector2(315,429),"战胜磁轨天牛","走到车站西侧的旧轨调度室，看看货运线。"],
	"port":["潮光温室",Vector2(1300,379),"战胜千腕灯母","走进港口东侧的温室，照料从海底带回的珊瑚。"]}
const PREFIX="nav16_"
const GROUPS=["海铃海岸","雾礁岛","锈潮群山","潮汐遗湾","浮空群岛","琥珀沙海"]
const TABS=["主线","委托","重逢","协作","地区","回看","大师"]
const FILMS=[3,0,4,5,6,7,8,9,10,1,2,11,12,13]


static func door(t,z:String)->Dictionary:
	var opened:bool={"town":t.boss_won,"yard":t.marks.has("rt_hangar_boss"),"port":t.marks.has("bay_boss")}[z]
	var finished:bool=t.marks.has("room16_done_"+z)
	return {"kind":"door","id":z,"zone":z,"at":Doors[z][1],"title":Doors[z][0],"open":opened,
		"lock":Doors[z][2],"hint":Doors[z][3],"done":finished,"state":"已修复" if finished else "可进入" if opened else "待开放",
		"detail":"走动探索   /   室内机关","bottom":"离开时保留修复进度，随时可以回来。"}


static func story(t,id:String)->Dictionary:
	var q:=Stories.info(t,id)
	q.kind="story"
	q.state="可回访" if q.done else "%d / %d"%[q.step,q.total] if q.open else "待相遇"
	q.detail=q.speaker+"   ·   "+("尾声" if q.done else "第 %d 段"%(q.step+1))
	q.bottom="首通  "+q.reward
	if id in ["ninth","bread"]: q.bottom+="    /    解锁短片"
	return q


static func pair(t,id:String)->Dictionary:
	var p:=Pairs.info(t,id)
	p.kind="pair"
	p.state="已协作" if p.done else "未开放" if not p.open else "可协作" if p.ready else "待组队"
	p.detail=p.need
	p.bottom="首通  "+Pairs.reward_text(id)+"   ·   不消耗 EP"
	return p


static func known(t,z:String)->bool:
	return z=="town" or t.zone==z or t.positions.has(z) or t.marks.has(("rt_visit_" if z in t.RIDGE_ZONES else "visit_")+z)


static func restriction(c,z:String)->String:
	var t=c.journey
	if z==t.zone: return ""
	if z=="train": return "列车只在海铃镇潮汐站和雾礁岛车站停靠。"
	if not known(t,z): return "初次抵达后登记站点。"
	if z in t.AMBER_ZONES: return c.amber.lock_reason(t,z)
	if z in t.SKY_ZONES: return "" if c.sky.can_visit(t,z) else "先开启星界门与当地通路。"
	if z in t.BAY_ZONES: return "" if c.bay.can_visit(t,z) else "先开通遗湾航线与当地通路。"
	if z in t.RIDGE_ZONES: return "" if c.RangeMap.allowed(t,z) else "先登记矿车站点。"
	if z in t.ISLAND_ZONES: return Atlas.blockage(t,z)
	return ""


static func region(t,z:String)->int:
	if z in t.AMBER_ZONES: return 5
	if z in t.SKY_ZONES: return 4
	if z in t.BAY_ZONES: return 3
	if z in t.RIDGE_ZONES: return 2
	if z in t.ISLAND_ZONES: return 1
	return 0


static func local_checks(t,z:String)->Array:
	var seen:={}
	var list:=[]
	for row in Details.Sites.SITES.get(z,[]):
		var key:=Details.key(z,row[0])
		if not seen.has(key): list.append([row[2],t.marks.has(key),row[1],key])
		seen[key]=true
	for id in Power.POINTS.get(z,{}):
		var row:Array=Power.POINTS[z][id]
		var key:=Power._key(z,id)
		list.append([Power.ACTIONS[row[0]],t.marks.has(key),row[3] if row.size()>3 else Vector2.ZERO,key])
	for id in Pairs.IDS:
		if Pairs.SITES[id].zone!=z: continue
		var row:=Pairs.info(t,id)
		list.append([row.title,row.done,row.at,"pair_"+id])
	var boxes:Array=[]
	if z in t.AMBER_ZONES:
		for k in ["box","dial","elite"]:
			if not SandSites.SITES[z].has(k): continue
			var key:String="amber_"+k+"_"+z
			list.append([{"box":"琥珀宝箱","dial":"回溯刻盘","elite":"地区首领"}[k],t.marks.has(key),SandSites.SITES[z][k],key,k])
	if z in t.RIDGE_ZONES: boxes.append(["班组补给箱","rt_"+z+"_box","box"])
	if z in t.SKY_ZONES and SkySites.SITES[z].has("box"): boxes.append(["拾羽宝箱","sky_box_"+z,"box"])
	if z in t.BAY_ZONES and Bay.SITES[z].has("box"): boxes.append(["潮汐宝箱","bay_box_"+z,"box"])
	if z in ["magnet","rail"]: boxes.append(["沿线宝箱","isle_"+z+"_cache","cache"])
	if z=="grid" and t.marks.has("isle_grid"): boxes.append(["配电层宝箱","isle_chest","chest"])
	if z=="vault": list.append(["石阶宝箱",t.vault.hidden,preload("res://world/vault.gd").POINTS.hidden,"vault_hidden"])
	if z=="meadow": boxes.append(["风车下的木箱","field_box","field_box"])
	if z=="forest": boxes.append(["树根旁的木箱","wood_box","wood_box"])
	for id in ["grove","grotto"]:
		if z==("forest" if id=="grove" else "shore") and (t.marks.has("found_"+id) or t.marks.has(id+"_box")):
			boxes.append(["秘境宝箱" if id=="grove" else "洞穴宝箱",id+"_box",id])
	for box in boxes:
		var pos:=Vector2.ZERO
		for site in Locals.sites(z):
			if site.id==box[2]: pos=site.pos
		list.append([box[0],t.marks.has(box[1]),pos,box[1],box[2]])
	if Doors.has(z):
		var row:=door(t,z)
		list.append([row.title,row.done,row.at,"door_"+z])
	return list


static func area(c,z:String)->Dictionary:
	var t=c.journey
	var visited:=known(t,z)
	var list:=local_checks(t,z)
	var total:int=1+list.size()
	var done:=int(visited)
	var missing:=[]
	for item in list:
		if item[1]: done+=1
		else: missing.append(item[0])
	var d:=restriction(c,z)
	var head:="全部发现已记录。" if missing.is_empty() else "还可探索   "+"、".join(missing)
	if not visited: head="先抵达此地，再查看尚未探索的地点。"
	elif list.is_empty(): head="站点已登记，这一带没有额外的探索装置。"
	return {"kind":"area","id":z,"zone":z,"title":c.ZONE_NAMES[z],"open":visited,"lock":d,"done":done==total,
		"state":"%d / %d"%[done,total] if visited else "未到访","hint":head,
		"detail":GROUPS[region(t,z)]+"   ·   探索 %d%%"%roundi(100.*done/total),
		"bottom":d if d!="" else "计入到访、野外交互、协作、建筑与已发现的宝箱。","pending":missing}


static func chapters(c)->Array:
	var t=c.journey
	var m:Dictionary=t.marks
	var table:=[
		["灯塔的回音","town",t.boss_won,"在滨海草原结识伙伴，准备好后按 J 到防波堤挑战灯塔寄居蟹。","灯塔又照亮了退潮石滩。"],
		["海峡那头的汽笛","vault" if t.trainer_won else "forest",t.vault.boss,"敲响两座潮钟，穿过遗窟，挑战潮钟巨龟。" if t.trainer_won else "沿石滩往东，在海岸森林的林间空地找到青岚。","跨海列车已开通，潮汐站有了新旅客。"],
		["亮起的站台","depot" if known(t,"depot") else "town",m.has("isle_boss"),c.Line.objective(t) if known(t,"depot") else "在海铃镇潮汐站搭上开往雾礁岛的列车。","站台恢复供电，沿旧轨前往锈潮群山。"],
		["最后一位乘客","yard",m.has("rt_hangar_boss"),c.RangeMap.Story.objective(t),"矿车恢复运行，贝灯港的航线已开放。"],
		["门后的倒影","sanctum" if m.has("bay_boss") else "port",m.has("bay_portal"),c.bay.objective(t),"星界门已定位，按 F4 查看跨界航图。"],
		["风羽镇的回信","skytemple" if m.has("sky_door") else "skydock",m.has("sky_altar"),c.sky.objective(t),"风帆重新鼓起，大师赛已开放。"],
		["风车面包","plumetown",m.has("story_bread"),"回风羽镇的风邮局，看看那封长途跋涉的信。","去重逢页找找分散在两地的老朋友。"]]
	var results:=[]
	var prior:=true
	for i in table.size():
		var row:Array=table[i]
		var guide:=route(c,i)
		if not row[2]:
			row[1]=guide[0]
			if i>=2 and i<=5: row[3]=guide[2]
		results.append({"kind":"chapter","site":guide[1],"at":Vector2.ZERO,"id":str(i),"zone":row[1],"title":row[0],"open":prior or row[2],"done":row[2],
			"state":"已完成" if row[2] else "进行中" if prior else "待开启","hint":row[4] if row[2] else row[3],"lock":"完成上一章，沿途会出现新的线索。",
			"detail":"第 %d 章"%(i+1) if i<6 else "尾声","bottom":"已到访的地点可从地区页直接前往。"})
		prior=row[2]
	results.append(BloomRoute.entry(t))
	var dest:Array=c.amber.site(t)
	var complete:bool=m.has("amber_altar")
	var unlocked:bool=m.has("sky_altar")
	results.append({"kind":"chapter","site":dest[1],"at":Vector2.ZERO,"id":"amber","zone":dest[0],"title":"琥珀沙海","open":unlocked,"done":complete,
		"state":"已完成" if complete else "进行中" if unlocked else "待开启","hint":c.amber.objective(t),"lock":"在苍穹神殿重启回风祭坛，再次调查祭坛。",
		"detail":"第三世界    /    琥珀沙海","bottom":"F4 查看跨界航图。F6 打开三界精灵列传。"})
	return results


static func movies(t)->Array:
	var m:Dictionary=t.marks
	var reached:=[m.has("adopted"),m.has("sky_boss") or m.has("sky_altar"),m.has("sky_altar"),true,t.boss_won,t.vault.boss,known(t,"depot"),m.has("isle_boss"),m.has("rt_hangar_boss"),m.has("bay_boss"),known(t,"skydock"),m.has("story_bread"),m.has("rec_done_ninth"),m.has("rec_done_bread")]
	var results:=[]
	for i in FILMS:
		var id:String=Cinema.IDS[i]
		var watched:bool=m.has("view16_"+id)
		var unlocked:bool=reached[i] or watched
		results.append({"kind":"movie","id":id,"zone":"","title":Cinema.TITLES[i],"open":unlocked,"done":watched,
			"state":"已看完" if watched else "可回看" if unlocked else "未解锁","hint":Cinema.PLACES[i]+"    ·    %d 秒"%Cinema.LENGTH[i],
			"lock":"完成同名重逢支线。" if i>=12 else "在旅途中经历这一幕后可回看。",
			"detail":"重逢短片" if i>=12 else "旅途放映","bottom":"空格暂停，Esc 跳过。只记录完整观看。","index":i})
	return results


static func rows(c,tab:int)->Array:
	var t=c.journey
	var items:=[]
	match tab:
		0: return chapters(c)
		1:
			for id in c.Jobs.IDS:
				var j:Array=c.Jobs.JOBS[id]
				var status:String=c.Jobs.status(t,id)
				var who:String=c.Jobs.OWNERS.get(j[7],"潮汐站")
				items.append({"kind":"job","id":id,"zone":"","title":j[0],"state":"追踪中" if t.tracked==id and status=="进行中" else status,
					"open":true,"done":status=="已完成","hint":c.Jobs.hint(t,id) if t.marks.has("job_"+id) else who+"   ·   "+j[2],
					"lock":"","detail":"委托人   /   "+who,"bottom":"报酬   "+c.Jobs.reward(id),"status":status})
			items.append_array(commissions(c))
		2:
			for id in Stories.IDS: items.append(story(t,id))
			for z in Doors: items.append(door(t,z))
		3:
			for id in Pairs.IDS: items.append(pair(t,id))
		4:
			for z in t.ZONES: items.append(area(c,z))
		5: return movies(t)
	return items

static func _errand(t,id:String,title:String,z:String,site:String,explanation:String,who:String,done:bool,extra:="")->Dictionary:
	var opened:=known(t,z)
	return {"kind":"errand","id":id,"zone":z,"site":site,"title":title,"hint":explanation,"detail":who,"state":"已完成" if done else "可追踪" if opened else "待抵达",
		"done":done,"open":opened,"lock":"先抵达此处，再找"+who+"了解情况。","bottom":extra if extra!="" else "在当地完成委托并交付。","at":Vector2.ZERO}


static func commissions(c)->Array:
	var t=c.journey
	var m:Dictionary=t.marks
	var data:=[]
	var goal:String=c.life.Pair.next_stop(t)
	data.append(_errand(t,"family","一起回家",{"lab":"town","ember":"meadow","tide":"shore"}[goal],goal,c.life.Pair.directions(t),"精灵研究所",m.has("adopted")))
	var posted:=m.has("isle_post")
	data.append(_errand(t,"postcard","车上的明信片","depot" if posted else "train","keeper" if posted else "guest",
		"把明信片交给站台值班员。" if posted else "去车厢里问问乘客的心愿。","跨海列车",m.has("isle_letter")))
	var sites:=[["yard","chief"],["rust","scout"],["mine","foreman"],["yard","nurse"]]
	if m.has("rt_yard_chief") and not m.has("rt_hangar_boss"): sites[0]=["hangar","boss" if m.has("rt_hangar_log") else "log"]
	if m.has("rt_rust_scout") and not m.has("rt_loft_nest"): sites[1]=["loft","nest" if m.has("rt_loft_bell") else "bell"]
	if m.has("rt_mine_foreman"):
		if not m.has("rt_mine_ore"): sites[2]=["mine","ore"]
		elif not m.has("rt_cold_core"): sites[2]=["cold","core"]
	var jobs:Array=c.RangeMap.Story.journal(t)
	for i in jobs.size():
		var row:Dictionary=jobs[i]
		var d:=_errand(t,"ridge"+str(i),row.title,sites[i][0],sites[i][1],row.text,"锈潮群山",row.done)
		d.open=known(t,"yard")
		if d.open and not d.done: d.state="可追踪"
		data.append(d)
	for sea in [true,false]:
		var driver=c.bay if sea else c.sky
		var tasks:Array=driver.task_data(t)
		var goals:=["点亮盐镜与红树两枚潮印","捕获五个不同的遗湾家族","击败灯母，记录星界门坐标"] if sea else ["点亮四座风标","捕获八个浮空家族","重启回风祭坛"]
		for i in 3:
			var status:Array=tasks[i]
			var finished:=m.has(("bay_job_" if sea else "sky_job_")+str(i))
			var title:String=driver.TASKS[i]
			var row:=_errand(t,("bay" if sea else "sky")+str(i),title,"port" if sea else "plumetown","board",
				goals[i]+"    %d / %d"%[mini(status[0],status[1]),status[1]],"潮汐调查站" if sea else "风邮局",finished,"交付可得 %d 金币"%driver.PAY[i])
			if not finished and status[0]>=status[1]: row.state="待交付"
			data.append(row)
	return data


static func route(c,index:int)->Array:
	var t=c.journey
	var m:Dictionary=t.marks
	match index:
		0: return ["town","tower","按 J 直接前往防波堤。"]
		1:
			if not t.trainer_won: return ["forest","qinglan","在海岸森林的林间空地找到青岚。"]
			for k in ["bell_a","bell_b","elite","boss"]:
				if not t.vault.get(k,false): return ["vault",k,"敲响两座潮钟，穿过遗窟，挑战潮钟巨龟。"]
		2:
			if not known(t,"depot"): return ["town","station","从海铃镇潮汐站乘跨海列车。"]
			for step in [["isle_power","depot","power","接通雾礁岛站的站台电源。"],["isle_rail_switch","rail","switch","穿过磁砂海岸，扳动高架铁路的道岔。"],
					["isle_pump","pump","drain" if m.has("isle_intake") else "intake","在泵房排水，或使用旁路接线。"],["isle_grid","grid","east" if m.has("isle_west") else "west","接通配电层的两侧电路。"],
					["isle_elite","grid","elite","向守闸精英发起挑战。"],["isle_boss","core","boss","在深海机组挑战轰雷巨鹿。"]]:
				if not m.has(step[0]): return step.slice(1)
		3:
			var step:Array=c.RangeMap.Story._step(t)
			if not step.is_empty(): return step
		4:
			var z:String=c.bay.needs(t)
			if z!="": return [z,"seal",c.bay.objective(t)]
			if not m.has("bay_elite"): return ["coral","elite",c.bay.objective(t)]
			if not m.has("bay_door"): return ["arcade","door",c.bay.objective(t)]
			return ["sanctum","portal" if m.has("bay_boss") else "boss",c.bay.objective(t)]
		5:
			var s:Array=c.sky.site(t)
			if not m.has("sky_intro"): return ["plumetown","board","在风羽镇的风邮局询问黑日的来历。"]
			return [s[0],s[1],c.sky.objective(t)]
		6: return ["plumetown","board","再去风羽镇。"]
	return ["town","",""]


static func destination(c,row:Dictionary)->Vector2:
	if row.zone!=c.journey.zone: return Vector2.ZERO
	var id:String=row.get("site","")
	if row.zone=="vault": return c.explorer.town.POINTS.get(id,Vector2.ZERO)
	if id=="qinglan": return c.Route.TRAINER
	if id=="tower": return Vector2.ZERO
	if c.amber.active(c): return SandSites.SITES[row.zone].get(id,Vector2.ZERO)
	if c.sky.active(c): return c.sky.Layout.SITES[row.zone].get(id,Vector2.ZERO)
	if c.bay.active(c): return c.bay.Layout.SITES[row.zone].get(id,Vector2.ZERO)
	if c.ridge.active(c): return c.ridge.sites.get(id,Vector2.ZERO)
	for item in c.places:
		if item.get("site","")==id or item.get("species","")==id: return item.pos
	return Vector2.ZERO
