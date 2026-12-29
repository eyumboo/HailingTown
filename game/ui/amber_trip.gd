extends RefCounted
## 琥珀沙海。门、航图与任务提示共用同一份主线顺序。时相按地区保存，不改变其他世界。
const Layout := preload("res://world/amber/layout.gd")
const SkyLayout := preload("res://world/sky/layout.gd")
const Supplies := preload("res://core/supplies.gd")
const ROUTES := ["sands","moonwell","bonefield","jadepool","sandrift","mirage","sunken","hourtemple"]
const LEVEL := {"sands":33,"bonefield":34,"jadepool":35,"sandrift":36,"sunken":37,"hourtemple":38}
const DIALS := ["sands","bonefield","jadepool","sandrift","sunken"]
const PIN := "amber_pin_"
const BOSSTITLE := "噬时沙龙"
const NAMES := {"portal":"返回回风祭坛","shop":"驿站补给","box":"琥珀宝箱","door":"万镜城门",
	"well":"唤醒深泉","bridge":"升起渡桥","altar":"归还最后一刻","boss":BOSSTITLE}
const DEVICES := {"sands":"落日投影","bonefield":"白骨回声","jadepool":"分水渠","sandrift":"流沙渡径","sunken":"倒影石桥"}
const STEPS := [["sands","dial"],["moonwell","board"],["bonefield","dial"],["bonefield","elite"],
	["jadepool","dial"],["jadepool","well"],["sandrift","dial"],["sandrift","elite"],["mirage","door"],
	["sunken","dial"],["sunken","bridge"],["hourtemple","boss"],["hourtemple","altar"]]
const ELITES := {"bonefield":"护骨者 · 砾音","sandrift":"逐沙者 · 岚舟"}
const DECKS := {"bonefield":["sun03","sun02","sun05"],"sandrift":["sun09","sun10","sun04","sun11"]}
const PAST_BOX := ["sands","jadepool","sunken"]
const LOOT := {
	"sands":{"net":5,"tonic":3}, "moonwell":{"group":4,"revive":2},
	"bonefield":{"crystal":2,"cleanse":3}, "jadepool":{"lure":5,"net":4},
	"sandrift":{"revive":4,"tonic":4}, "mirage":{"group":5,"cleanse":5},
	"sunken":{"crystal":3,"net":6}, "hourtemple":{"crystal":4,"lure":8}}
const XP := {"bonefield":430,"sandrift":540,"boss":780,"hard":940}
const PAY := {"bonefield":950,"sandrift":1350,"boss":2300,"hard":3200}
var battle := ""
var _stamp := -100.0
var _surge := ""
var _region := ""


func active(c) -> bool:
	return c.life.room == "" and c.journey.zone in ROUTES


func flag(z: String, id: String) -> String:
	if id in ["dial","elite","box","past"]: return "amber_"+id+"_"+z
	if id == "board": return "amber_intro" if z == "moonwell" else "amber_ledger"
	return "amber_"+id


func past(t, z: String) -> bool:
	return z in DIALS and t.marks.has(flag(z,"past"))


func count(t) -> int:
	var n := 0
	for z in DIALS:
		if t.marks.has(flag(z,"dial")): n += 1
	return n


func _name(t, z: String, id: String) -> String:
	match id:
		"dial":
			if past(t,z): return "回到现世" if t.marks.has(flag(z,id)) else DEVICES[z]
			return "回溯 · "+DEVICES[z]
		"elite": return ELITES[z]
		"board": return "月泉驿信" if z == "moonwell" else "王城水册"
		"box": return "宝箱已开" if t.marks.has(flag(z,id)) else ("往昔宝箱" if z in PAST_BOX else "琥珀宝箱")
		"well": return "深泉补给" if t.marks.has("amber_well") else NAMES.well
		"altar": return "重读归途的信" if t.marks.has("amber_altar") else NAMES.altar
		"door": return "万镜城门已开" if t.marks.has("amber_door") else NAMES.door
		"bridge": return "渡桥已升起" if t.marks.has("amber_bridge") else NAMES.bridge
		"boss": return BOSSTITLE+(" · 挑战" if t.marks.has("amber_altar") else "")
	return NAMES.get(id,"")


func site(t) -> Array:
	if not t.marks.has("amber_portal"): return ["skytemple","altar"]
	for pair in STEPS:
		var z: String = pair[0]
		if not t.marks.has(flag(z,pair[1])):
			if pair[1] in ["well","bridge"] and past(t,z): return [z,"dial"]
			return pair.duplicate()
	return ["hourtemple","boss"]


func _block(t, z: String, id := "") -> String:
	# 只要求目的地之前的步骤。已经到访不替代任务标记。
	if z not in ROUTES: return "不在沙海航线上。"
	if not t.marks.has("sky_altar"): return "先在苍穹神殿重启回风祭坛。"
	if not t.marks.has("amber_portal"): return "到苍穹神殿的回风祭坛定位沙海航线。"
	for pair in STEPS:
		var here: String = pair[0]
		if here == z and (id == "" or pair[1] == id): return ""
		if not t.marks.has(flag(here,pair[1])):
			return "先到%s完成「%s」。"%[Layout.NAMES[here],_name(t,here,pair[1])]
	return ""


func lock_reason(t, z: String) -> String:
	var need := _block(t,z)
	if need != "": return need
	if z != "sands" and not t.marks.has("visit_"+z):
		return "首次需从%s向东步行，抵达后可直达。"%Layout.NAMES[ROUTES[ROUTES.find(z)-1]]
	return ""


func can_visit(t, z: String) -> bool:
	return lock_reason(t,z).is_empty()


func pinned(t) -> String:
	for z in ROUTES:
		if t.marks.has(PIN+z): return z
	return ""


func pin(t,z: String) -> String:
	var old := pinned(t)
	for other in ROUTES: t.marks.erase(PIN+other)
	if z == old or z not in ROUTES: return "已取消沙海航标。"
	if not t.marks.has("amber_portal"): return "先到回风祭坛定位沙海航线。"
	if t.zone == z: return "已经抵达"+Layout.NAMES[z]+"。"
	for other in SkyLayout.NAMES: t.marks.erase("sky_pin_"+other)
	t.marks[PIN+z] = true
	return objective(t)


func objective(t) -> String:
	var focus := pinned(t)
	if focus != "" and t.zone != focus:
		var nav: String = "航标  ·  "+Layout.NAMES[focus]+"    /    "
		if can_visit(t,focus): return nav+"F4 → 琥珀沙海 → %d → Enter"%[ROUTES.find(focus)+1]
		return nav+lock_reason(t,focus)
	if not t.marks.has("amber_portal"): return _block(t,"sands")
	if t.zone in ROUTES:
		for zone in SkyLayout.NAMES:
			if t.marks.has("sky_pin_"+zone):
				return "航标  ·  %s    /    F4 → 浮空群岛 → %d"%[SkyLayout.NAMES[zone],SkyLayout.NAMES.keys().find(zone)+1]
	if t.marks.has("amber_altar"):
		return "沙海的钟重新走了  ·  神殿可强化再战，F4 切换世界" if not t.marks.has("amber_hard") else "沙海挑战已完成  ·  F6 查看精灵列传"
	var goal := site(t)
	var z: String = goal[0]
	if t.zone == z:
		if goal[1] == "dial":
			if past(t,z) and t.marks.has(flag(z,"dial")): return "过去   ·   在日晷返回现世，再去"+("泉眼" if z == "jadepool" else "渡桥")
			if past(t,z): return "过去   ·   再次调查日晷，修复"+DEVICES[z]
			return "现世   ·   在日晷回到过去，修复"+DEVICES[z]
		return ("过去" if past(t,z) else "现世")+"   ·   "+_name(t,z,goal[1])+"    /    日晷 %d / 5"%count(t)
	if t.zone not in ROUTES:
		# 在第一和第二世界查看旅行簿时，指向实际能落地的最近一站。
		var i := ROUTES.find(z)
		while i>0 and not can_visit(t,ROUTES[i]): i -= 1
		return "F4 → 琥珀沙海 → %d    /    "%(i+1)+Layout.NAMES[ROUTES[i]]+("向东走" if ROUTES[i]!=z else " · "+_name(t,z,goal[1]))
	var direction := "向东走" if ROUTES.find(t.zone) < ROUTES.find(z) else "向西返回"
	if can_visit(t,z): direction = "F4 直达"
	return direction+"   ·   "+Layout.NAMES[z]+"    /    "+_name(t,z,goal[1])


func near(c) -> String:
	if not active(c): return ""
	var p: Vector2 = c.explorer.player.position
	var sites: Dictionary = Layout.SITES[c.journey.zone]
	for id in sites:
		if id != "tale" and p.distance_to(sites[id]) <= 56.0: return id
	for gate in c.gates:
		if p.distance_to(gate.pos) <= 48.0: return gate.to
	return ""


func label(c, id: String) -> String:
	if id in ROUTES: return "前往"+Layout.NAMES[id]
	return _name(c.journey,c.journey.zone,id)


func go(c, gate: Dictionary) -> void:
	if not active(c): return
	var t = c.journey
	var z: String = t.zone
	for link in Layout.gates(z):
		if link.to != gate.get("to",""): continue
		if ROUTES.find(link.to) > ROUTES.find(z):
			var need := _block(t,link.to)
			if need != "":
				c.grace = 1.4
				c._notice(need)
				return
		c._go(link.to,link.arrival)
		c._notice(objective(t))
		return


func cross(c) -> void:
	var t = c.journey
	if t.zone != "skytemple" or not t.marks.has("sky_altar") or c.sky.near(c) != "altar": return
	t.marks.amber_portal = true
	c._go("sands",Layout.SPAWN.sands)
	c._notice("风铃里落下一粒金沙。去北边的日晷看看，那里有两道影子。")


func travel(c,z: String) -> void:
	if not can_visit(c.journey,z):
		c._notice(lock_reason(c.journey,z))
		return
	c._go(z,Layout.SPAWN[z])
	c._notice(objective(c.journey))


func _chest(c) -> void:
	var t = c.journey
	var z: String = t.zone
	var mark := flag(z,"box")
	if t.marks.has(mark):
		c._notice("箱底只剩时针划出的一圈细痕。")
		return
	if z in DIALS:
		if (z in PAST_BOX) != past(t,z):
			c._notice("箱子只留下一道影子。去日晷切到%s再来。"%("过去" if z in PAST_BOX else "现世"))
			return
		if not t.marks.has(flag(z,"dial")) and z not in PAST_BOX:
			c._notice("先回到过去修复"+DEVICES[z]+"，再回现世开箱。")
			return
	if z == "hourtemple" and not t.marks.has("amber_boss"):
		c._notice("沙漏的影子压在锁眼上。先战胜"+BOSSTITLE+"。")
		return
	if not t._receive(LOOT[z]):
		c._notice("背包数量已满，腾出位置后可再领。")
		return
	var items := PackedStringArray()
	for key in LOOT[z]: items.append(Supplies.name_of(key)+" ×"+str(LOOT[z][key]))
	t.marks[mark] = true
	_refresh(c,"box","琥珀宝箱   ·   "+"    ".join(items))


func interact(c, id: String) -> void:
	if not active(c) or id == "" or id == "tale" or c.life.panel != null or near(c) != id: return
	var t = c.journey
	var z: String = t.zone
	if id in ROUTES:
		go(c,{"to":id})
		return
	match id:
		"shop":
			t.heal()
			c._save()
			c.life.outfit(c,true)
			return
		"portal":
			c._go("skytemple",SkyLayout.SITES.skytemple.altar)
			c._notice("回风祭坛   ·   F4 航图可往返已开通的沙海地区。")
			return
		"box":
			_chest(c)
			return
		"elite","well","door","bridge","boss","altar":
			var need := _block(t,z,id)
			if need != "":
				c._notice(need)
				return
			if id in ["well","bridge"] and past(t,z):
				c._notice("此处的水还没有流到今天。回日晷切到现世。")
				return
			if id in ["door","bridge"] and t.marks.has(flag(z,id)):
				c._notice("沿主路向东走，通路已打开。")
				return
	_open(c,id)


func _open(c, id: String) -> void:
	var page = load("res://ui/amber_panel.gd").new()
	c._switch(c.Mode.LIFE)
	c.life.panel = page
	c.add_child(page)
	page.open(self,c.journey,id)
	page.done.connect(_picked.bind(c,id,c.journey.zone,page),CONNECT_ONE_SHOT)


func _picked(result: String, c, id: String, zone: String, page) -> void:
	if c.life.panel != page: return
	page.hide()
	page.queue_free()
	c.life.panel = null
	c._switch(c.Mode.WALK)
	c.grace = 1.2
	var t = c.journey
	if result == "" or not active(c) or t.zone != zone or near(c) != id: return
	if id in ["elite","boss"]:
		if result == id or (id == "boss" and result == "hard"): fight(c,result)
		return
	if id == "dial" and result == "turn":
		var epoch := flag(zone,"past")
		if past(t,zone): t.marks.erase(epoch)
		else: t.marks[epoch] = true
		var text: String = "过去   ·   再次调查日晷，修复"+DEVICES[zone] if past(t,zone) and not t.marks.has(flag(zone,id)) else objective(t)
		if past(t,zone) and t.marks.has(flag(zone,id)): text = "过去   ·   旧日的痕迹仍在。可再次调查日晷返回现世。"
		_refresh(c,id,text,true)
		return
	if result != id or (id == "dial" and not past(t,zone)): return
	var key := flag(zone,id)
	var first: bool = not t.marks.has(key)
	t.marks[key] = true
	var note := ""
	match id:
		"dial":
			note = "修复了"+DEVICES[zone]+"。再次调查日晷可回现世。"
			if zone in PAST_BOX and not t.marks.has(flag(zone,"box")): note = "日晷已修复。可先拿往昔宝箱，再到日晷回现世。"
			if zone in ELITES: note = "过去与现世的守卫战法不同。任选一边取胜，印记共用。"
		"board":
			note = "驿信提到白骨荒原。沿东路去找第一枚水印。" if zone == "moonwell" else "两枚水印合在一起，正好嵌进北边城门的凹槽。"
			if not first: note = objective(t)
		"well":
			t.heal()
			note = "井底的水回来了。队伍已恢复，流沙峡谷在东边。" if first else "伙伴们喝过泉水，体力全都恢复了。"
		"door": note = "镜门向两旁折开，水面映出了沉没古都。"
		"bridge": note = "石桥重新升起。向东，去沙漏停止的地方。"
		"altar": note = "最后一刻还给了沙海。神殿守护者的强化挑战已开放。" if first else "月泉镇的钟又响了一遍。"
	_refresh(c,id,note,id in ["well","door","bridge","altar"])


func _refresh(c, id: String, note: String, rebuild := false) -> void:
	_stamp = c.clock
	_surge = id
	_region = c.journey.zone
	c._cue({"dial":"switch","box":"chest"}.get(id,"confirm"))
	if rebuild:
		c._visit(c.explorer.player.position)
		c._enter_map()
	else:
		for row in c.places:
			if row.get("site","") == id and id != "dial":
				row.tag = "完成" if Layout.done(c.journey.zone,id,c.journey.marks) else "互动"
		if c.explorer.town: c.explorer.town.queue_redraw()
		c._save()
	c._notice(note)


func elite_team(c,z: String) -> Array:
	if z not in ELITES: return []
	var older := past(c.journey,z)
	var gear := ("watch" if older else "ballast") if z == "bonefield" else ("pact" if older else "fury")
	var group := []
	for i in DECKS[z].size():
		var rank: int = (34 if z == "bonefield" else 36)+i
		var fighter: Dictionary = c.sky.fighter(DECKS[z][i],rank)
		fighter.gear = gear
		group.append(fighter)
	return group


func fight(c,id: String) -> void:
	if c.duel != null or not active(c): return
	var t = c.journey
	var z: String = t.zone
	if id == "elite":
		if z not in ELITES or _block(t,z,"elite") != "": return
	elif id in ["boss","hard"] and z == "hourtemple":
		if _block(t,z,"boss") != "" or (id == "hard" and not t.marks.has_all(["amber_boss","amber_altar"])): return
	else: return
	var allies: Array = t.party.duplicate()
	if allies.is_empty(): return
	battle = id
	c._save()
	c._create_duel()
	var view = c.duel
	view.contest_id = flag(z,id)
	view.contest_title = ELITES[z] if id == "elite" else BOSSTITLE+(" · 强化" if id == "hard" else "")
	var finish := _settle.bind(c,id,z,allies,view.get_instance_id())
	if id == "elite":
		view.trainer_finished.connect(finish,CONNECT_ONE_SHOT)
		view.start_trainer(allies,elite_team(c,z))
		view.arena = z
	else:
		view.boss_finished.connect(finish,CONNECT_ONE_SHOT)
		if not view.start_hour_boss(allies,id == "hard"):
			view.hide()
			view.queue_free()
			c.duel = null
			battle = ""
			c._switch(c.Mode.WALK)
			c._notice("未能出战，请先检查队伍。")


func _settle(state: Dictionary, c, id: String, z: String, lineup: Array, view_id: int) -> void:
	var t = c.journey
	if c.duel == null or c.duel.get_instance_id() != view_id or battle != id or t.zone != z: return
	if state.has("_amber_paid") or not t._valid_party(state): return
	if state.outcome not in ["won","lost"] or state.winner != (0 if state.outcome=="won" else 1): return
	state._amber_paid = true
	t.last_report = ""
	t.unlock_report = ""
	var note := "守泉人送来了水。队伍已恢复，可以重试。"
	if state.outcome == "won":
		var key := flag(z,id)
		var prize := z if id == "elite" else id
		var first: bool = not t.marks.has(key)
		t._grant(state,XP[prize] if first else 180)
		note = "再战获胜   ·   伙伴已恢复"
		if first:
			t.marks[key] = true
			var coins := mini(PAY[prize],t.MAX_COUNT-t.coins)
			t.grant(coins)
			note = {"bonefield":"取得白骨水印","sandrift":"取得流沙水印","boss":"找回停住的一刻","hard":"通过强化挑战"}[prize]
			note += "    ·    %d 金币"%coins if coins > 0 else "    ·    金币已满"
	t.heal()
	c.duel.summary = note
	c._settlement(lineup)
	if state.outcome == "won": c.duel.route_report = objective(t)


func sandbox(c) -> void:
	c.testing.begin(c)
	if c.life.room != "": c.life.exit_room(c)
	var t = c.journey
	var skip: bool = t.marks.has("amber_trial")
	for key in ["rt_hangar_boss","bay_door","bay_boss","bay_portal","sky_door","sky_boss","sky_altar",
			"visit_skytemple","amber_portal","amber_trial"]:
		t.marks[key] = true
	if not skip:
		t.storage.append_array(t.party)
		t.party = []
		for family in ["sun01","sun06","sun07","sun09","sun10","sun12"]:
			t.party.append(c.sky.fighter(family,40))
			t.discover(family)
		for item in ["tonic","revive","net"]: t.bag[item] = maxi(12,t.bag.get(item,0))
	else:
		for pair in STEPS:
			if pair[0] != "hourtemple": t.marks[flag(pair[0],pair[1])] = true
		for zone in ROUTES: t.marks["visit_"+zone] = true
	travel(c,"hourtemple" if skip else "sands")
	c._notice("临时旅行   ·   再按 F2 → F9 可到神殿，F2 → 退格还原。")


func draw(c) -> void:
	if not active(c): return
	var t = c.journey
	var z: String = t.zone
	var screen: Transform2D = c.explorer.get_canvas_transform()
	var span: float = c.clock-_stamp
	# 地标和远处的铭牌由场景绘制。这里只在交互后给出回响，不在地标上重叠提示。
	if z == _region and span >= 0.0 and span < 1.2:
		var p: Vector2 = screen*Layout.SITES[z][_surge]
		for i in 16:
			var d := Vector2.from_angle(i*TAU/16+span)
			var point := p+Vector2(d.x,d.y*0.55)*(19+74*span)-Vector2(0,47*span)
			c.star(point,5-3*span,Color("ffeca5",1.0-span/1.2))
	var reverse := past(t,z)
	var ended: bool = z == "hourtemple" and t.marks.has("amber_altar")
	if not reverse and not ended: return
	# 昨日的砂向上倒流，归时后落回祭坛。饰粒留在步行区，不遮住提示和交互键。
	for i in (34 if reverse else 48):
		var u := fposmod(0.618*i+c.clock*(0.14+0.017*(i%4)),1.0)
		var p := Vector2(0,0)
		if reverse:
			p = Vector2(19+i*229%1240+12*sin(7*u+i),594-451*u)
		else:
			var origin: Vector2 = screen*Layout.SITES[z].altar
			p = origin+Vector2(198*sin(0.75*i+2.5*u)*(1.0-u),-288+255*u)
		if not Rect2(8,137,1264,465).has_point(p): continue
		var glow := Color("a2ffff" if reverse else "ffda72",0.8*sin(PI*u))
		c.diamond(p,2.0+i%3,glow)
		if i%3==0: c.star(p,4.0,Color("fff5cf",glow.a))
