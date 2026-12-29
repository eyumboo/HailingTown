extends RefCounted
## 不替代旧地图或旧任务；只有雾礁线场景使用以下交互。
const Line=preload("res://core/railway.gd")
const Hud=preload("coast_hud.gd")
const NPC=preload("res://art/life/sprites.gd")
const STATION_PASS:=Rect2(977,86,281,49)
const SHOP:=Rect2(983,85,275,50)
var card
var battle:=""
var cave=null
var cave_at:=Vector2.ZERO


func active(c) -> bool:
	return c.journey.zone in c.Journey.ISLAND_ZONES and c.life.room==""


func station(c) -> bool:
	return c.life.room=="station"


func can_buy(c) -> bool:
	return c.life.room=="smith" or c.life.room=="" and c.journey.zone in ["town","depot"]


func special(c,key:int,at:=Vector2(-1,-1)) -> bool:
	if station(c) and (key==KEY_T or STATION_PASS.has_point(at)):
		brief(c,"train")
		return true
	if can_buy(c) and (key==KEY_O or SHOP.has_point(at)):
		var page=load("res://ui/pharmacy.gd").new()
		c._switch(c.Mode.LIFE)
		c.life.panel=page
		c.add_child(page)
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.closed.connect(c.life._after.bind("","",c))
		page.open(c.journey)
		return true
	return false


func brief(c,id:String) -> void:
	if card==null:
		card=preload("rail_pass.gd").new()
		c.add_child(card)
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.open(c.journey,id)
		card.closed.connect(close.bind(c))
		card.manage.connect(c._open_party)
		card.accepted.connect(_accept.bind(c))
	c.life.panel=card
	card.show()
	c._switch(c.Mode.LIFE)


func close(c) -> void:
	card.hide()
	card.queue_free()
	card=null
	c.life.panel=null
	c._switch(c.Mode.WALK)
	c.grace=1.1


func _accept(c) -> void:
	var id:String=card.ticket
	close(c)
	if id=="train":
		if not c.journey.vault.boss: return
		if station(c): c.life.exit_room(c)
		c.journey.marks.isle_pass=true
		c._go("train",Line.START)
		c._set_view(true)
		c._notice("雾礁线开往东岸   ·   往右走，靠近车门按 Enter 下车")
	else: fight(c,id)


func fight(c,id:String) -> void:
	if not Line.ready_for(c.journey,id) or c.duel!=null: return
	battle=id
	var opponents:=Line.team(id)
	for unit in opponents: c.journey.discover(unit.id)
	c._save()
	c._create_duel()
	c.duel.contest_id="isle_"+id
	c.duel.contest_title=Line.TITLES[id]
	var completed:=_settle.bind(c,id,c.journey.party.duplicate())
	if id in ["boss","hard"]:
		c.duel.boss_finished.connect(completed)
		c.duel.start_reactor(c.journey.party,id=="hard",c.journey.marks.has("isle_grounded"))
	else:
		c.duel.trainer_finished.connect(completed)
		c.duel.start_trainer(c.journey.party,opponents)


func _settle(state:Dictionary,c,id:String,lineup:Array) -> void:
	if id!=battle: return
	c.duel.summary=Line.finish(c.journey,id,state)
	c._settlement(lineup)
	if state.outcome=="won" and id=="boss" and c.journey.marks.has("isle_boss"):
		c.duel.route_report="雾礁岛站按 B 去锈潮群山   ·   磁砂海岸开放深海远征"


func refresh(c) -> void:
	battle=""
	if not active(c): return
	var z:String=c.journey.zone
	var map=c.explorer.town
	if not z in ["magnet","rail"]: c.places.clear()
	for id in map.sites:
		if id=="chest" and not c.journey.marks.has("isle_grid"): continue
		var visited:bool=c.journey.marks.has(Line.flag(z,id))
		c.places.append({"pos":map.sites[id],"site":id,"title":Line.title(c,id),"tag":"完成" if visited else "出口" if _exit(z,id) else "互动"})
	if not map.has_node("Signals"):
		var signs=preload("res://world/rail_signs.gd").new()
		signs.name="Signals"
		map.add_child(signs)
	map.get_node("Signals").update_for(z,c.journey.marks,map.sites)


func _exit(z:String,id:String) -> bool:
	return id in ["back","forward"] or z in ["magnet","rail"] and id in ["west","east"]


func closest(c) -> String:
	var best:=""
	var nearest:=81.0
	var map=c.explorer.town
	for id in map.sites:
		if id=="chest" and not c.journey.marks.has("isle_grid"): continue
		var d:float=c.explorer.player.position.distance_to(map.sites[id])
		if d<nearest:
			nearest=d
			best=id
	return best


func _passage(c,id:String) -> void:
	var z:String=c.journey.zone
	var m:Dictionary=c.journey.marks
	var next:int=1 if id in ["east","forward"] else -1
	var destination:String=Line.LINE[Line.LINE.find(z)+next]
	if next==1:
		if z=="depot" and not m.has("isle_power"):
			c._notice("站门没电。启动站台东侧的供电箱。")
			return
		if z=="rail" and not m.has("isle_rail_switch"):
			c._notice("前方是断轨，先回桥面北侧扳动道岔。")
			return
		if z=="pump" and not m.has("isle_pump") or z=="grid" and not (m.has("isle_grid") and m.has("isle_elite")):
			c._notice(Line.objective(c.journey))
			return
	if destination=="town":
		c._go("town",Line.STATION)
		return
	c._go(destination,Line.START)
	if next<0:
		var sites:Dictionary=c.explorer.town.sites
		var at:Vector2=sites.get("east",Line.START) if destination in ["magnet","rail"] else sites.get("forward",Line.START)
		c._visit(at)
		c._enter_map()
	if destination=="train": c._set_view(true)
	c._notice(Line.objective(c.journey))


func interact(c,id:String) -> void:
	var z:String=c.journey.zone
	var t=c.journey
	var m:Dictionary=t.marks
	if _exit(z,id):
		_passage(c,id)
		return
	if id in ["boss","hard","elite","rival"]:
		brief(c,z if id=="rival" else id)
		return
	if id=="cave":
		enter_cave(c)
		return
	var msg:=""
	var key:=Line.flag(z,id)
	match id:
		"guest":
			if m.has("isle_letter"): msg="乘客小沫   ·   他还记得那趟车！谢谢你替我带去这张明信片。"
			else:
				m.isle_post=true
				msg="小沫   ·   照片上是雾礁岛的第一班车。能替我捎给站里的值班员吗？"
		"keeper":
			t.heal()
			if m.has("isle_post") and not m.has("isle_letter") and t.grant(90):
				m.isle_letter=true
				msg="值班员   ·   靠窗挥手的就是我！收下这 90 金币吧，伙伴们也都恢复了。"
			elif m.has("story_bread"): msg="值班员　·　那两个面包收到了！它们只肯吃一个，另一个给你留着。全队已恢复。"
			elif m.has("rt_hangar_boss"): msg="值班员　·　两张叶子票拼好了。现在它们每天都一起等车。全队已恢复。"
			elif m.has("isle_boss"): msg="值班员   ·   锈潮专线通车了！按 B 进山，也可去磁砂海岸登潜艇。伙伴已恢复。"
			else: msg="值班员   ·   电流正从铁路倒灌进海底。顺着东边的检修线去看看吧。全队已恢复。"
		"switch":
			m.isle_rail_switch=true
			msg="道岔锁定在检修线，东口通往深海发电所。"
		"cache","chest":
			if m.has(key): msg="箱子已经打开过了。"
			elif id=="chest" and m.has("isle_grid") and t.grant(0,"valve"):
				m[key]=true
				msg="从暗格里取出特殊装备「调压阀」。"
			elif id=="cache" and t._receive({"tonic":2,"lure":1} if z=="magnet" else {"revive":2,"group":1}):
				m[key]=true
				msg="获得高级回血药 ×2、诱铃 ×1" if z=="magnet" else "获得复活药 ×2、群体回血药 ×1"
		_:
			msg=c.explorer.town.operate(id)
	c._cue("chest" if id in ["cache","chest"] else "switch")
	c._enter_map()
	c._notice(msg)


func enter_cave(c) -> void:
	cave_at=c.explorer.player.position
	cave=preload("res://world/reef_cavern.gd").new()
	cave.flags=c.journey.marks
	c.life.room="cavern"
	c.life.at_door=cave_at
	c.life.room_zoom=false
	c.life.residents.hide()
	c.rivals_node.hide()
	c.explorer.enter_room(cave,"cavern")
	c.explorer.set_companion(c.journey.party[0],c.journey.following,true)
	c.explorer.camera.zoom=Vector2.ONE
	c.explorer.camera.force_update_scroll()
	c.area="磁晶暗洞"
	c._switch(c.Mode.WALK)
	c._notice("潜艇收到鲸歌。走到东北船舱旁，按 Enter 查看远征航图。" if c.journey.marks.has("isle_cave") else "半截船舷上刻着三道划痕。找到两片共鸣的磁晶，再调查船舱。")


func leave_cave(c) -> void:
	cave=null
	c.life.exit_room(c)


func cave_input(c,key:int,accept:bool) -> void:
	if key in [KEY_ESCAPE,KEY_M,KEY_G,KEY_TAB]: leave_cave(c)
	elif key==KEY_P: c._open_party()
	elif key==KEY_I: c._open_bag()
	elif key==KEY_Z:
		c.life.room_zoom=not c.life.room_zoom
		c.explorer.camera.zoom=Vector2(2,2) if c.life.room_zoom else Vector2.ONE
	elif accept:
		var id:String=cave.nearby(c.explorer.player.position)
		if id=="exit": leave_cave(c)
		elif id=="hull" and c.journey.marks.has("isle_cave"):
			c.dive.enter(c)
		elif id!="":
			c._cue("sonar" if id=="hull" else "switch")
			c._notice(cave.activate(id,c.journey))
			c._save()


func draw(c) -> void:
	if c.life.room=="cavern":
		Hud.info(c,Rect2(30,22,227,52),"磁晶暗洞  ·  Esc 返回",19)
		var id:String=cave.nearby(c.explorer.player.position)
		var repaired:bool=c.journey.marks.has("isle_cave")
		if id!="": Hud.prompt(c,"深海远征" if repaired and id=="hull" else cave.LABELS[id])
		var tip:="两片磁晶   %d / 2    ·    让船舱里的仪表重新转动"%cave.count_active()
		if repaired: tip="深海远征   ·   到东北侧的潜艇登船" if c.journey.marks.has("isle_boss") else "潜艇已修复   ·   等待深海机组复电"
		Hud.notice(c,c.message if c.message_time>0 else tip)
	if station(c): c.life._key(c,STATION_PASS,"T","跨海列车 · 雾礁岛" if c.journey.vault.boss else "雾礁线 · 查开放条件")
	elif can_buy(c): c.life._key(c,SHOP,"O","海铃药店")
	if c.testing.original!=null:
		var badge:=Rect2(545,83,190,36) if c.life.room=="" else Rect2(27,215,181,38)
		c.plaque(badge,Color("863317e8"),9)
		c.caption("F2  测试中 · 不保存",badge.get_center(),16,Hud.LIGHT)
