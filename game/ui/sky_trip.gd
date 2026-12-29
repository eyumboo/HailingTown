extends RefCounted
## 航图只负责选择。门锁、首胜和掉落在旅行对象的同一个存档中结算。
const Layout=preload("res://world/sky/layout.gd")
const Growth=preload("res://battle/growth.gd")
const Species=preload("res://battle/species.gd")
const Forms=preload("res://core/forms.gd")
const Hud=preload("coast_hud.gd")
const Amber=preload("amber_trip.gd")
const BEACONS:=["cloudfield","invertwood","windgorge","boltisle"]
const LEVEL:={"cloudfield":18,"invertwood":21,"windgorge":24,"boltisle":27,"skytemple":32}
const TITLES:={"portal":"星界门 · 返回潮汐神殿","shop":"补给铺 · 全队治疗","board":"风邮局","box":"拾羽宝箱","beacon":"校准风标","elite":"巡风使 · 棠叶","duel":"王城擂台 · 空行赛","door":"开启神殿风门","boss":"吞日神鸟","altar":"回风祭坛"}
const BOSSTITLE:="吞日神鸟"
const TASKS:=["没有回音的风铃","沿云层迁徙","归来的信风"]
const PAY:=[560,850,1300]
const ROUTES:=["skydock","plumetown","cloudfield","invertwood","windgorge","boltisle","skycity","skytemple"]
const TICKET:=Rect2(985,251,272,48)
const PIN:="sky_pin_"
var battle:=""
var _sand_route:=Amber.new()


func active(c)->bool:
	return c.life.room=="" and c.journey.zone in ROUTES


func count(t)->int:
	var n:=0
	for z in BEACONS:
		if Layout.done(z,"beacon",t.marks): n+=1
	return n


func site(t)->Array:
	for z in BEACONS:
		if not Layout.done(z,"beacon",t.marks): return [z,"beacon"]
	for step in [["boltisle","elite"],["skycity","duel"],["skycity","door"],["skytemple","boss"],["skytemple","altar"]]:
		if not t.marks.has("sky_"+step[1]): return step
	return ["plumetown","board"]


func pinned(t)->String:
	for z in ROUTES:
		if t.marks.has(PIN+z): return z
	return ""


func pin(t,z:String)->String:
	var current:=pinned(t)
	for other in ROUTES: t.marks.erase(PIN+other)
	if z==current or not z in ROUTES: return "已取消航标，恢复主线指引。"
	if not t.marks.has("bay_portal"): return "先去潮汐神殿定位星界门。"
	if z==t.zone: return "已经抵达"+Layout.NAMES[z]+"，恢复主线指引。"
	for other in Amber.ROUTES: t.marks.erase(Amber.PIN+other)
	t.marks[PIN+z]=true
	return objective(t)


func objective(t)->String:
	if not t.marks.has("bay_portal"): return "击败普通千腕灯母，在潮汐神殿北侧定位星界门"
	if t.zone in ROUTES and _sand_route.pinned(t)!="": return _sand_route.objective(t)
	var goal:=pinned(t)
	if goal!="" and goal!=t.zone:
		var route:String="航标    ·    "+Layout.NAMES[goal]+"    /    "
		if can_visit(t,goal): return route+"F4 → 浮空群岛 → %d → Enter"%(ROUTES.find(goal)+1)
		if t.zone not in ROUTES: return route+"从 F4 航图的星落平台出发"
		if t.zone=="skycity" and goal=="skytemple" and not t.marks.has("sky_door"):
			return route+"先集齐四座风标、巡风羽印和王城风冠，打开东门"
		var step:=1 if ROUTES.find(t.zone)<ROUTES.find(goal) else -1
		return route+("向东" if step>0 else "向西")+"滑翔，下一站  "+Layout.NAMES[ROUTES[ROUTES.find(t.zone)+step]]
	if not t.marks.has("visit_skydock"): return "星界门已定位    ·    选择星落平台，按 Enter 穿过云层"
	if t.marks.has("sky_altar") and not t.marks.has("amber_portal"):
		return "苍穹神殿    ·    再次调查回风祭坛，定位琥珀沙海"
	if t.marks.has("sky_altar") and t.marks.has("sky_job_2"): return "信风已经回来了    ·    可挑战神殿强敌，或在风邮局交付调查"
	var now:=site(t)
	if t.zone=="skydock": return "沿金羽向东滑翔至风羽镇    ·    进风道后按方向键控制，松开悬停"
	if t.zone=="plumetown" and not t.marks.has("sky_intro"): return "去风邮局问问天上的黑日    ·    北侧补给铺可免费治疗"
	var msg:String=TITLES[now[1]]
	if now[1]=="beacon": msg="点亮风标  %d / 4   ·   点亮后可沿金羽向南滑翔"%count(t)
	if now[1]=="board": msg="前往风邮局交付调查"
	return Layout.NAMES[now[0]]+"    ·    "+msg+"    /    F4  航图"


func can_visit(t,z:String)->bool:
	if not z in ROUTES or not t.marks.has("bay_portal"): return false
	if z=="skytemple" and not t.marks.has("sky_door"): return false
	return z=="skydock" or t.marks.has("visit_"+z)


func near(c)->String:
	var p:Vector2=c.explorer.player.position
	for id in Layout.SITES[c.journey.zone]:
		if p.distance_to(Layout.SITES[c.journey.zone][id])<=55: return id
	for gate in c.gates:
		if p.distance_to(gate.pos)<=48: return gate.to
	return ""


func label(c,id:String)->String:
	if id in ROUTES: return "前往"+Layout.NAMES[id]
	if id=="boss": return "挑战"+BOSSTITLE
	if id=="altar" and c.journey.marks.has("sky_altar"):
		return "前往琥珀沙海" if c.journey.marks.has("amber_portal") else "定位琥珀沙海"
	if id in ["box","beacon","door","altar"] and Layout.done(c.journey.zone,id,c.journey.marks):
		return {"box":"宝箱已开","beacon":"风标已点亮","door":"神殿风门已开","altar":"回看归来的信风"}[id]
	return TITLES.get(id,"")


func go(c,gate:Dictionary)->void:
	if gate.to=="skytemple" and not c.journey.marks.has("sky_door"):
		c.grace=1.0
		c._notice("神殿风门还没有打开。"+objective(c.journey))
		return
	c._go(gate.to,gate.arrival)
	if gate.to=="plumetown" and not c.journey.marks.has("sky_intro"): open(c,"intro")


func interact(c,id:String)->void:
	if not active(c) or id=="" or near(c)!=id: return
	var t=c.journey
	var z:String=t.zone
	if id in ROUTES:
		for gate in c.gates:
			if gate.to==id: go(c,gate)
		return
	var key:="sky_"+id+("_"+z if id in ["box","beacon"] else "")
	var msg:=""
	match id:
		"portal":
			c._go("sanctum",Vector2(769,290))
			c._notice("回到潮汐神殿    ·    F4 可再次穿过星界门")
			return
		"shop":
			t.heal()
			c._save()
			c.life.outfit(c,true)
			return
		"beacon":
			if t.marks.has(key): msg="顺着金羽往南，那里有条隐藏风路。"
			else: open(c,id); return
		"box":
			if t.marks.has(key): msg="云层下面只剩下一片空匣。"
			elif not Layout.wind_open(z,t.marks): msg="先点亮这里的风标。"
			elif t._receive({"net":4,"tonic":2,"revive":1}):
				t.marks[key]=true
				msg="拾羽宝箱   ·   网铃 ×4   高级回血药 ×2   复活药 ×1"
			else: msg="先腾出背包余量。"
		"board": open(c,"board" if t.marks.has("sky_intro") else "intro"); return
		"elite","boss": open(c,id); return
		"duel":
			if not t.marks.has("sky_elite"): msg="王城不收报名费。带着雷暴浮岛巡风使的羽印来。"
			else: open(c,id); return
		"door":
			if t.marks.has(key): msg="风门已开，沿东侧风廊前进。"
			elif count(t)<4 or not t.marks.has("sky_duel") or not t.marks.has("sky_elite"): msg=objective(t)
			else:
				t.marks[key]=true
				msg="四枚铜羽合拢，风门向东敞开。云层上方，黑日展开了双翼。"
		"altar":
			if not t.marks.has("sky_boss") and not t.marks.has("sky_altar"): msg="祭坛的羽毛纹丝不动。先去挑战吞日神鸟。"
			else: open(c,id); return
	c._notice(msg)
	_update(c)


func _update(c)->void:
	for row in c.places:
		var key:String=row.get("site","")
		if key!="": row.tag="完成" if Layout.done(c.journey.zone,key,c.journey.marks) else "互动"
	if c.explorer.town: c.explorer.town.queue_redraw()
	c._save()


func task_data(t)->Array:
	var total:=0
	for family in t.collection():
		if family.begins_with("sky"): total+=1
	return [[count(t),4],[total,8],[int(t.marks.has("sky_altar")),1]]


func open(c,tab:="map")->void:
	if c.life.panel!=null: return
	var page=preload("sky_chart.gd").new()
	c._switch(c.Mode.LIFE)
	c.life.panel=page
	c.add_child(page)
	page.open(self,c.journey,tab,c.testing.original!=null)
	page.done.connect(_picked.bind(c,tab))


func _picked(result:String,c,tab:String)->void:
	var t=c.journey
	var p=c.life.panel
	p.hide()
	p.queue_free()
	c.life.panel=null
	c._switch(c.Mode.WALK)
	c.grace=1.25
	c._save()
	if result=="": return
	if tab=="map" and result in Amber.ROUTES:
		c.amber.travel(c,result)
		return
	if tab=="altar" and result=="cross":
		c.amber.cross(c)
		return
	if result in ROUTES and can_visit(t,result):
		c._go(result,Layout.SPAWN[result])
		if result=="skydock" and not t.marks.has("sky_intro"): c._notice("星落平台    ·    沿风道向东滑翔，跟着金羽去风羽镇")
		return
	if result=="old":
		c._switch(c.Mode.MAP)
		c._travel_board()
		return
	if result=="ridge":
		c._switch(c.Mode.MAP)
		c._travel_board()
		c.routes.open_ridge()
		return
	if result=="bay": c.bay.open(c); return
	if result=="town": c._go("town",Vector2(764,444)); return
	if not active(c): return
	if result=="boss" and not t.marks.has("sky_boss") and not t.marks.has("film_eclipse") and t.zone=="skytemple" and t.marks.has("sky_door"):
		t.marks.film_eclipse=true
		c._film("eclipse",fight.bind(c,result))
		return
	if result in ["duel","elite","boss","hard"]: fight(c,result); return
	if result=="heal":
		t.heal()
		c._notice("风邮局   ·   伙伴们已完全恢复。")
	if tab=="intro" and result=="intro":
		t.marks.sky_intro=true
		c._notice("四座风标散落在草原、森林、峡谷和雷岛。先到东方的云牧草原。")
	if tab=="altar" and result=="altar" and t.marks.has("sky_boss"):
		t.marks.sky_altar=true
		c._film("letters")
		c._notice("回风祭坛已重启。再按 Enter 定位琥珀沙海，或去风邮局交付委托。")
	if tab=="beacon" and result=="beacon" and t.zone in BEACONS and near(c)=="beacon":
		t.marks["sky_beacon_"+t.zone]=true
		c._cue("switch")
		c._notice("风标 %d / 4    ·    南侧金羽风路开启，尽头藏着宝箱。"%count(t))
	if tab=="board" and result=="claim":
		var pay:=0
		var tasks:=task_data(t)
		for i in tasks.size():
			var key:="sky_job_%d"%i
			if tasks[i][0]>=tasks[i][1] and not t.marks.has(key) and t.grant(PAY[i]):
				pay+=PAY[i]
				t.marks[key]=true
		c._notice("风邮局   ·   收到 %d 金币"%pay if pay else "还没有新的调查奖励可以领取。")
	_update(c)


func fighter(id:String,rank:int)->Dictionary:
	var u:=Species.make(id)
	u.level=rank
	u.stage=0
	for step in Forms.sequence(id):
		var gate := Forms.threshold(id,step.from)
		if gate>0 and rank>=gate: u.stage=step.to
	Growth.ensure(u)
	Growth.auto_spend(u)
	if rank>=5: Growth.equip(u,3,Growth.SIGNATURE_INDEX)
	if rank>=25: Growth.equip(u,1,Growth.ADVANCED_INDEX)
	u.hp=u.max_hp
	return u


func fight(c,id:String)->void:
	if c.duel or not active(c): return
	var t=c.journey
	var group:=[]
	if id=="elite" and t.zone=="boltisle":
		group=[fighter("sky08",26),fighter("sky13",27),fighter("sky15",28)]
	elif id=="duel" and t.zone=="skycity" and t.marks.has("sky_elite"):
		for family in ["sky11","sky17","sky05","sky07","sky16","sky19"]:
			group.append(fighter(family,32 if family=="sky19" else 30))
	elif t.zone!="skytemple" or not t.marks.has("sky_door") or id not in ["boss","hard"] or (id=="hard" and not t.marks.has("sky_boss")): return
	battle=id
	var allies:Array=t.party.duplicate()
	c._save()
	c._create_duel()
	c.duel.contest_id="sky_"+id
	c.duel.contest_title=TITLES[id] if group.size() else BOSSTITLE+(" · 天穹" if id=="hard" else "")
	var finish:=_settle.bind(c,id,allies)
	if not group.is_empty():
		c.duel.trainer_finished.connect(finish)
		c.duel.start_trainer(allies,group)
	else:
		c.duel.boss_finished.connect(finish)
		c.duel.start_sky_boss(allies,id=="hard")


func _settle(state:Dictionary,c,id:String,lineup:Array)->void:
	var t=c.journey
	if id!=battle or state.has("_sky_paid") or not t._valid_party(state): return
	if state.outcome not in ["won","lost"] or state.winner!=(0 if state.outcome=="won" else 1): return
	state._sky_paid=true
	t.last_report=""
	t.unlock_report=""
	var note:="风邮局送来了补给。队伍已经恢复。"
	var flag:="sky_"+id
	if state.outcome=="won":
		var first:bool=not t.marks.has(flag)
		t._grant(state,({"elite":360,"duel":480,"boss":620,"hard":820}[id] if first else 180))
		note="再战获胜   ·   所有伙伴已恢复"
		if first:
			var pay:int={"elite":700,"duel":1000,"boss":1800,"hard":2600}[id]
			if t.grant(pay):
				t.marks[flag]=true
				note={"elite":"取得巡风羽印","duel":"夺得王城风冠","boss":"唤醒沉睡的信风","hard":"获得天穹勋章"}[id]+"    ·    %d 金币"%pay
			else: note="金币已满，腾出余量后可再来。"
	t.heal()
	c.duel.summary=note
	c._settlement(lineup)
	if state.outcome=="won": c.duel.route_report=objective(t)


func sandbox(c)->void:
	c.testing.begin(c)
	if c.life.room!="": c.life.exit_room(c)
	var t=c.journey
	var direct:bool=t.marks.has("sky_trial")
	for flag in ["rt_hangar_boss","bay_door","bay_boss","bay_portal","sky_trial"]: t.marks[flag]=true
	for z in ROUTES: t.marks["visit_"+z]=true
	if not direct:
		t.storage.append_array(t.party)
		t.party=[]
		for id in ["sky01","sky07","sky11","sky15","sky17","sky20"]:
			t.party.append(fighter(id,36))
			t.discover(id)
		t.bag.tonic=18
		t.bag.revive=12
		t.bag.net=36
	else:
		for z in BEACONS: t.marks["sky_beacon_"+z]=true
		for flag in ["sky_elite","sky_duel","sky_door","sky_intro"]: t.marks[flag]=true
	var dest:="skytemple" if direct else "skydock"
	c._go(dest,Layout.SPAWN[dest])
	c._set_view(true)
	c._notice("临时旅行   ·   F4 选区    /    F2 → F4 直达神殿    /    F2 → 退格还原")


func ticket(c)->Rect2:
	return Rect2(985,83,272,46) if active(c) or c.journey.zone in Amber.ROUTES else TICKET


func draw(c)->void:
	var t=c.journey
	if not t.marks.has("bay_portal") and not active(c) and t.zone not in Amber.ROUTES: return
	var box:=ticket(c)
	Hud.frame(c,box,Hud.GLASS if box.has_point(c.pointer) else Hud.IVORY,Hud.DEEP)
	var title:="群岛  ·  风标 %d / 4"%count(t) if active(c) else "星界门  ·  跨界航图"
	if t.zone in Amber.ROUTES:
		title=("过去" if c.amber.past(t,t.zone) else "现世")+"  ·  日晷 %d / 5"%c.amber.count(t)
	Hud.key(c,"F4",title,box.get_center())
