extends RefCounted
## 室外入口及六场独立珍稀挑战。UI 通过 LIFE 收键，短片与小游戏不接管行走逻辑。
const Tales := preload("res://core/legends.gd")
const REACH := 49.
const SEA := Color("073a49")
const FOAM := Color("fff3d0")
const JADE := Color("68ffdf")
const GOLD := Color("ffc15f")
const ROSE := Color("ff9ba5")
var battle:=""
var _owner:=0
var _encounter:=0
var _props:=preload("res://art/legends/props.gd").new()
var _stage:=preload("res://art/legends/stage.gd").new()


func rows(t)->Array:
	var result:=[]
	for id:String in Tales.IDS: result.append(Tales.row(t,id))
	return result


func pin(t)->String:
	return Tales.pin(t)


func objective(c)->String:
	var id:=pin(c.journey)
	if id=="": return ""
	var item:=Tales.row(c.journey,id)
	return "列传  ·  "+item.region+"  /  "+(item.hint if item.open else "先抵达此地，再按 F6 前往")


func _outside(c)->bool:
	return c.life.room=="" and not c.bloom.active


func near(c)->String:
	if not _outside(c): return ""
	var t=c.journey
	var p:Vector2=c.explorer.player.position
	for id:String in Tales.IDS:
		var step:Dictionary=Tales.SECOND[id] if Tales.second(t,id) else Tales.TALES[id]
		if step.zone==t.zone and p.distance_squared_to(step.at)<=REACH*REACH: return id
	return ""


func label(c)->String:
	var id:=near(c)
	if id=="": return ""
	var info:=Tales.row(c.journey,id)
	if info.challenge: return "珍稀挑战 · "+info.skin
	if info.complete: return "回看 · "+info.title
	return ("觉醒 · " if info.awake else "列传 · ")+info.title


func _safe(c)->bool:
	return _outside(c) and c.mode==c.Mode.WALK and c.life.panel==null and c.duel==null


func open(c,id:="")->void:
	if not _safe(c): return
	if id not in Tales.IDS: id=pin(c.journey)
	if id=="": id=near(c)
	if id=="":
		for entry in rows(c.journey):
			if entry.open and not entry.complete:
				id=entry.id
				break
	_page(c,id if id!="" else Tales.IDS[0],false)


func interact(c)->void:
	var id:=near(c)
	if id!="" and _safe(c): _page(c,id,true)


func _page(c,id:String,onsite:bool)->void:
	var page=preload("res://ui/legend_page.gd").new()
	c._switch(c.Mode.LIFE)
	c.life.panel=page
	c.add_child(page)
	page.setup(self,c,id,onsite)


func close(c,page)->void:
	if page==null or c.life.panel!=page: return
	page.hide()
	page.queue_free()
	c.life.panel=null
	c._switch(c.Mode.WALK)
	c.grace=1.5
	c._save()


func travel(c,page,id:String)->bool:
	if c.life.panel!=page or id not in Tales.IDS or not _outside(c): return false
	var t=c.journey
	var info:=Tales.row(t,id)
	if not info.open: return false
	if info.zone!=t.zone:
		if info.zone in Tales.Amber.NAMES and not c.amber.can_visit(t,info.zone): return false
		if info.zone in ["cloudfield","skycity","skytemple"] and not c.sky.can_visit(t,info.zone): return false
	Tales.track(t,id)
	close(c,page)
	c._go(info.zone,info.at)
	c.grace=2.
	c._notice(info.place+"    ·    按 Enter "+label(c))
	return true


func solve(c,page,id:String,clip:String)->String:
	if page==null or c.life.panel!=page or near(c)!=id or not page.board.solved(): return ""
	if page.board.clip!=clip: return ""
	var note:=Tales.resolve(c.journey,id,clip)
	if note=="": return ""
	c._cue("confirm")
	c.explorer.set_companion(c.journey.party[0],c.journey.following,true)
	c._save()
	return note


func fight(c,id:String)->bool:
	if c.duel!=null or id not in Tales.EXCLUSIVE or near(c)!=id: return false
	var t=c.journey
	var info:=Tales.row(t,id)
	if not info.challenge or t.party.is_empty() or not t.party.any(func(u):return u.hp>0): return false
	var rivals:=[]
	for other in info.allies:
		rivals.append(Tales.unit(t,other,maxi(2,info.rank-info.allies.size()+rivals.size()),false,false))
	rivals.append(Tales.unit(t,id,info.rank,true,true))
	if rivals.any(func(u):return u.is_empty()): return false
	_owner=t.get_instance_id()
	battle=id
	var allies:Array=t.party.duplicate()
	c._save()
	c._create_duel()
	_encounter=c.duel.get_instance_id()
	c.duel.contest_id="tale_"+id
	c.duel.contest_title=info.skin+" · 珍稀挑战"
	c.duel.trainer_finished.connect(_settle.bind(c,id,allies,_encounter))
	c.duel.start_trainer(allies,rivals)
	return true


func _settle(state:Dictionary,c,id:String,lineup:Array,token:int)->void:
	var t=c.journey
	if token!=_encounter or c.duel==null or c.duel.get_instance_id()!=token or t.get_instance_id()!=_owner: return
	if id!=battle or state.has("_tale_paid") or not state.get("trainer",false) or not t._valid_party(state): return
	if not is_same(state,c.duel.state) or state.get("outcome") not in ["won","lost"]: return
	var won:bool=state.outcome=="won"
	if state.get("winner",-1)!=(0 if won else 1) or state.teams[1].is_empty(): return
	var final:Dictionary=state.teams[1].back()
	if final.id!=id or not final.get("rare",false) or not Tales.row(t,id).challenge: return
	state._tale_paid=true
	t.last_report=""
	t.unlock_report=""
	var note:="伙伴已恢复，可重试这场珍稀挑战。"
	if won:
		t._grant(state,120+Tales.TALES[id].rank*6)
		note=Tales.recruit(t,id,true)
		battle=""
	t.heal()
	c.duel.summary=note
	c._settlement(lineup)


func _gem(c,point:Vector2,info:Dictionary,tracked:bool,chart:bool)->void:
	var color:=JADE if info.complete else (ROSE if info.challenge else GOLD)
	var radius:=10. if chart else 16.
	if tracked:
		c.draw_arc(point,radius+6.+sin(c.clock*4.),0,TAU,28,FOAM,2.)
		c.diamond(point,radius+3.,GOLD)
	c.diamond(point,radius+1.,SEA)
	c.diamond(point,radius-2.,color)
	if chart: c.diamond(point,3,SEA)
	else: c.caption("✓" if info.complete else ("稀" if info.challenge else "传"),point,14,SEA)


func draw(c)->void:
	if not _outside(c): return
	if c.mode==c.Mode.WALK and c.duel==null: battle=""
	var t=c.journey
	var focus:=pin(t)
	var tr:Transform2D=c.explorer.get_global_transform_with_canvas()
	for id:String in Tales.IDS:
		if Tales.TALES[id].zone!=t.zone and not (id in Tales.SECOND and Tales.SECOND[id].zone==t.zone): continue
		var info:=Tales.row(t,id)
		if info.zone!=t.zone: continue
		var feet:Vector2=tr*info.at
		var selected:=id==focus
		var at:=feet-Vector2(0,43.*c.explorer.camera.zoom.y+12.+3.*sin(c.clock*2.8))
		if not Rect2(30,137,1220,472).has_point(at):
			if selected:
				var edge:=at.clamp(Vector2(60,172),Vector2(1212,483))
				_gem(c,edge,info,true,false)
				var d:=edge.direction_to(at)
				c.draw_colored_polygon(PackedVector2Array([edge+d*34,edge+d*24+d.orthogonal()*5,edge+d*24-d.orthogonal()*5]),GOLD)
			continue
		if info.zone not in Tales.Amber.NAMES:
			var zoom:float=c.explorer.camera.zoom.x
			var spot:=feet-Vector2(37.,1.)*zoom
			if not c._covers_player(spot-Vector2(0,10)*zoom,Vector2(24,22)*zoom):
				_props.landmark(c,_stage,id,spot,.33*zoom,c.clock,info.awake)
		if c._covers_player(at,Vector2(40,38)): at.x+=49
		c.draw_arc(feet,17+2*sin(c.clock*3),.1,PI-.1,20,Color(FOAM,.9),2.)
		_gem(c,at,info,selected,false)
		if selected and feet.distance_to(tr*c.explorer.player.position)>104 and at.y>181:
			c.caption(info.place,at-Vector2(0,35),16,FOAM,c.heavy,4,SEA)


func draw_map(c)->void:
	if not _outside(c): return
	var focus:=pin(c.journey)
	var hero:Vector2=c._on_chart(c.explorer.player.position)
	for info in rows(c.journey):
		if info.zone!=c.journey.zone: continue
		var target:Vector2=c._on_chart(info.at)
		if target.distance_to(hero)<29.:
			var flag:=target+Vector2(0,-34 if target.y<hero.y+3 else 34)
			c.draw_line(target,flag,SEA,5.)
			c.draw_line(target,flag,GOLD,2.)
			target=flag
		_gem(c,target,info,info.id==focus,true)


func sandbox(c,id:="sun15")->void:
	if id not in Tales.EXCLUSIVE: return
	c.testing.begin(c)
	if c.life.room!="": c.life.exit_room(c)
	var t=c.journey
	for key in ["isle_pass","isle_power","isle_boss","rt_hangar_boss","bay_door","bay_boss","bay_portal","sky_door","sky_boss","sky_altar","amber_portal","amber_intro","amber_door","amber_well","amber_bridge"]:
		t.marks[key]=true
	for z in t.ZONES: t.marks["visit_"+z]=true
	for step in c.amber.STEPS:
		if step[0]=="hourtemple": break
		t.marks[c.amber.flag(step[0],step[1])]=true
	if not t.marks.has("tale_trial"):
		t.marks.tale_trial=true
		t.storage.append_array(t.party)
		t.party=[]
		for other in ["bud06","bud01","sky12","sky03","bud07","bud02"]:
			t.party.append(Tales.unit(t,other,40,false,false))
			t.discover(other)
		t.bag.revive=20
		t.bag.tonic=30
	var info:=Tales.row(t,id)
	c._go(info.zone,info.at)
	open(c,id)
