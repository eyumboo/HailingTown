extends RefCounted
## 与现有漫步、返回、旧档联动。临时队伍、正式队伍经同一结算路径，发奖只在 Journey 内。
const Line=preload("res://core/rust_line.gd")
const Hud=preload("coast_hud.gd")
const Survey=preload("res://world/rust_survey.gd")
const TICKET:=Rect2(983,145,275,46)
const REGION:=Rect2(983,86,275,47)
var survey
var battle:=""
var brief
var sites:={}
var sights:={}


func active(c)->bool:
	return c.life.room=="" and c.journey.zone in Line.IDS


func _secret(t,id:String)->bool:
	if id!="extra": return false
	return not t.marks.has(Line.flag(t.zone,"lever" if t.zone=="rust" else "winch"))


func refresh(c)->void:
	var t=c.journey
	var z:String=t.zone
	battle=""
	survey=null
	sites.clear()
	sights.clear()
	if c.life.room!="": return
	var map=c.explorer.town
	var in_ridge:=active(c)
	if not in_ridge and Line.Power.spots(z).is_empty(): return
	survey=map.get_node_or_null("RustSurvey")
	if survey==null:
		survey=Survey.new()
		survey.name="RustSurvey"
		map.add_child(survey)
	survey.prepare(t,map,c.explorer.player)
	if in_ridge: c.places.clear()
	sites=survey.sites.duplicate()
	if survey.wild!="": sites.wild=survey.at
	for id in sites:
		var done:bool=t.marks.has(Line.flag(z,id))
		var title:=Line.title(z,id)
		var tag:="已完成" if done else "互动"
		if id in ["skill","skill2"]:
			var elem:=Line.Power.element(z,id)
			title=elem+" · "+Line.Power.ACTIONS[elem]
			if not done: tag="可用" if Line.Power.can_use(t,id) else "缺伙伴"
		elif id=="wild":
			title="沿线足迹"
			tag="奇遇"
		elif id in ["back","next","extra"]:
			if _secret(t,id): title="封闭暗道"
			tag="通路"
		elif id=="box":
			title="班组补给箱"
			tag="已开" if done else "宝箱"
		elif id in Line.FOES:
			title=Line.Story.TITLES[id]
			tag="已胜" if done else "挑战"
		sights[id]=title
		c.places.append({"pos":sites[id],"title":title,"tag":tag,"site":id})
	survey.tick(0,c.clock)


func near(c)->String:
	if survey==null or c.life.room!="": return ""
	var best:=""
	var radius:=79.0
	var p:Vector2=c.explorer.player.position
	for id in sites:
		var d:=p.distance_to(sites[id])
		if d<radius:
			best=id
			radius=d
	if best!="" and not active(c):
		var regular:String=c.rail.closest(c) if c.rail.active(c) else ""
		if regular!="" and p.distance_to(c.explorer.town.sites[regular])<radius: return ""
		var resident:Dictionary=c.life.residents.nearby(p) if c.life.residents else {}
		if resident.has("pos") and p.distance_to(resident.pos)<radius: return ""
	return best


func label(c,id:String)->String:
	if id.begins_with("skill"): return Line.Power.prompt(c.journey,id)
	if id=="wild": return "相遇 · Lv.%d"%Line.LEVEL[c.journey.zone]
	if id=="box" and c.journey.marks.has(Line.flag(c.journey.zone,id)): return "检查空箱"
	return sights.get(id,"")


func enter(c,z:String)->void:
	var from:String=c.journey.zone
	c._go(z,Vector2(-100,-100))
	if z not in Line.IDS: return
	var door:=Line.doorway(z,from)
	if door!="" and door!="back" and sites.has(door):
		var p:Vector2=sites[door]
		for axis in [(Vector2(768,512)-p).normalized(),Vector2.DOWN,Vector2.UP,Vector2.RIGHT,Vector2.LEFT]:
			var q:Vector2=p+axis*48
			if c.explorer._can_stand(q) and c.explorer._can_stand((q+p)/2):
				c.explorer.player.position=q
				c.explorer._follow_player()
				c.explorer.camera.force_update_scroll()
				c.explorer.set_companion(c.journey.party[0],c.journey.following,true)
				c._save()
				break
	c._notice(Line.named(z)+"   ·   "+Line.Story.objective(c.journey))


func interact(c,id:String)->void:
	var t=c.journey
	if id.begins_with("skill"):
		var usable:=Line.Power.can_use(t,id)
		var text:=Line.Power.use(t,id)
		if usable:
			c._cue("chest")
			c._enter_map()
		c._notice(text)
		return
	if not active(c): return
	if id=="wild":
		if survey.wild!="": c._start_match(survey.wild)
		return
	var out:=Line.Story.interact(t,id)
	if out.has("go"):
		c._cue("switch")
		enter(c,out.go)
		return
	if out.has("fight"):
		preview(c,out.fight,out.get("text",""))
		return
	if out.has("game"):
		c._switch(c.Mode.LIFE)
		c.life.panel=out.game
		out.game.finished.connect(_finish.bind(c),CONNECT_ONE_SHOT)
		c.add_child(out.game)
		out.game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	if out.get("heal",false): t.heal()
	c._cue("chest" if id=="box" else "switch")
	c._enter_map()
	c._notice(out.get("text",""))


func _finish(text:String,c)->void:
	var panel=c.life.panel
	panel.hide()
	panel.queue_free()
	c.life.panel=null
	c._enter_map()
	c._notice(text)


func preview(c,id:String,text:String="")->void:
	if brief==null:
		brief=preload("rust_ticket.gd").new()
		c.add_child(brief)
		brief.open(c.journey,id,text)
		brief.manage.connect(c._open_party)
		brief.start.connect(_accept.bind(c,id))
		brief.close.connect(_leave.bind(c))
	c.life.panel=brief
	brief.show()
	brief.queue_redraw()
	c._switch(c.Mode.LIFE)


func _leave(c)->void:
	brief.hide()
	brief.queue_free()
	brief=null
	c.life.panel=null
	c._switch(c.Mode.WALK)
	c.grace=1.5


func _accept(c,id:String)->void:
	_leave(c)
	fight(c,id)


func fight(c,id:String)->void:
	if c.duel!=null or not active(c) or not Line.Story._ready_for(c.journey,id): return
	var party:Array=c.journey.party.duplicate()
	var rivals:=Line.Story.lineup(c.journey,id)
	battle=id
	for u in rivals: c.journey.discover(u.id)
	c._save()
	c._create_duel()
	c.duel.contest_id="ridge_"+id
	c.duel.contest_title=Line.Story.TITLES[id]
	var finish:=_settle.bind(c,id,party)
	if id in ["boss","hard"]:
		c.duel.boss_finished.connect(finish)
		c.duel.start_beetle(party,id=="hard",c.journey.marks.has("rt_works_power"))
	else:
		c.duel.trainer_finished.connect(finish)
		c.duel.start_trainer(party,rivals)


func _settle(state:Dictionary,c,id:String,party:Array)->void:
	if id!=battle or state.has("_rt_paid") or not c.journey._valid_party(state): return
	if not state.outcome in ["won","lost"] or state.winner!=(0 if state.outcome=="won" else 1): return
	if not Line.Story._ready_for(c.journey,id): return
	state._rt_paid=true
	c.journey.heal()
	c.duel.summary=Line.Story.settle(c.journey,id,state.outcome=="won")
	c.journey.heal()
	c._settlement(party)
	if id=="boss" and state.outcome=="won":
		c.duel.route_report="过载挑战已开放   ·   将尾灯带回货运站"


func shortcut(c,key:int,point:=Vector2(-1,-1))->bool:
	if c.life.room!="": return false
	if c.journey.zone=="depot" and (key==KEY_B or TICKET.has_point(point)):
		if not c.journey.marks.has("isle_boss"):
			c._notice("锈潮专线停驶中。先击败普通轰雷巨鹿，恢复供电。")
		else: enter(c,"yard")
		return true
	if active(c) and (key==KEY_B or REGION.has_point(point)):
		c._switch(c.Mode.MAP)
		c._travel_board()
		c.routes.open_ridge()
		return true
	return false


func draw(c)->void:
	if c.life.room!="": return
	if c.journey.zone=="depot": c.life._key(c,TICKET,"B","专线 · 锈潮群山")
	if active(c): c.life._key(c,REGION,"B","群山地图与委托")
