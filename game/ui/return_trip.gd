extends RefCounted
## 共用一次旅行，只有当前地图保留协作点与支线人物。所有交互共用同一份校正坐标。
const Log=preload("voyage_log.gd")
const Hud=preload("coast_hud.gd")
const People=preload("res://art/life/sprites.gd")
const MAP_BUTTON=Rect2(86,629,223,35)
const BUTTON=Rect2(777,82,166,42)
const DISTANCE=53.
var panel
var desk
var zone_layer:Node2D
var points:=[]
var pin:={}
var bookmark:=[0,0,0,0,0,0]
var section:=0
var identity:=0
var preview:=false
var flag_count:=-1
var local_stats:={}
var wild_labels:=[]


func _spot(c,want:Vector2,building:=false)->Vector2:
	var reserved:=[]
	for place in c.places: reserved.append(place.pos)
	for g in c.gates: reserved.append(g.pos)
	for row in points: reserved.append(row.at)
	if c.amber.active(c): reserved.append_array(c.amber.Layout.SITES[c.journey.zone].values())
	if c.sky.active(c): reserved.append_array(c.sky.Layout.SITES[c.journey.zone].values())
	if c.bay.active(c): reserved.append_array(c.bay.Layout.SITES[c.journey.zone].values())
	for i in 24:
		var sides:=maxi(1,i*6)
		for j in sides:
			var pos:Vector2=(want+Vector2.RIGHT.rotated(TAU*j/sides)*i*16.).round()
			if not Rect2(67,116,1402,836).has_point(pos) or not c.explorer._can_stand(pos): continue
			if building and not c.explorer._can_stand(pos+Vector2(0,16)): continue
			var valid:=true
			for p in reserved:
				if p is Vector2 and pos.distance_to(p)<(94 if building else 88):
					valid=false
					break
			if valid: return pos
	return want


func _add(c,row:Dictionary,tag:String)->void:
	points.append(row)
	c.places.append({"pos":row.at,"title":row.title,"tag":"回访" if row.done else tag,"return16":true})


func _layer(c,path:String,door:Vector2=Vector2.ZERO)->void:
	var art=load(path).new()
	zone_layer.add_child(art)
	if path.ends_with("afterglow.gd"): art.setup(c.journey,c.journey.zone,door)
	else: art.setup(c.journey,c.journey.zone)


func bind(c)->void:
	var t=c.journey
	if t.get_instance_id()!=identity:
		identity=t.get_instance_id()
		section=0
		bookmark.fill(0)
		preview=c.testing.original!=null and t.marks.has("trial16")
	if is_instance_valid(zone_layer):
		zone_layer.hide()
		zone_layer.queue_free()
	zone_layer=Node2D.new()
	zone_layer.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	c.explorer.town.add_child(zone_layer)
	points.clear()
	for i in range(c.places.size()-1,-1,-1):
		if c.places[i].has("return16"): c.places.remove_at(i)
	for id in Log.Pairs.IDS:
		if Log.Pairs.SITES[id].zone==t.zone: _add(c,Log.pair(t,id),"协作")
	var door:=Vector2.ZERO
	if t.zone in Log.Doors:
		var building:=Log.door(t,t.zone)
		if building.open:
			door=_spot(c,building.at,true)
			building.at=door
			_add(c,building,"室内")
	_layer(c,"res://world/afterglow.gd",door)
	_layer(c,"res://world/pair_sites.gd")
	for id in Log.Stories.IDS:
		var row:=Log.story(t,id)
		if row.zone!=t.zone or not row.open: continue
		row.at=_spot(c,row.at)
		_add(c,row,"重逢")
		var actor:=Sprite2D.new()
		actor.texture=People.person(row.art)
		actor.scale=Vector2.ONE*(42. if row.art==3 else 53.)/actor.texture.get_height()
		actor.offset.y=-.5*actor.texture.get_height()
		actor.position=row.at
		zone_layer.add_child(actor)
	if t.zone=="coral" and t.marks.has("sky_altar"):
		var gate:=Log.BloomRoute.entry(t)
		gate.at=_spot(c,gate.at)
		_add(c,gate,"副本")
		var whale=preload("res://world/bloom_gate.gd").new()
		whale.landing=gate.at
		whale.freed=gate.done
		zone_layer.add_child(whale)
	_refresh(c)


func tick(c,dt:float)->void:
	if not is_instance_valid(zone_layer): return
	for kid in zone_layer.get_children():
		if kid.has_method("tick"): kid.tick(dt)
	if flag_count!=c.journey.marks.size(): _refresh(c)


func near(c)->Dictionary:
	if c.life.room!="": return {}
	var best:={}
	var reach:=DISTANCE
	for row in points:
		var d:float=c.explorer.player.position.distance_to(row.at)
		if d<=reach:
			reach=d
			best=row
	return best


func locate(row:Dictionary)->Dictionary:
	for local in points:
		if local.id==row.id and local.kind==row.kind: return local
	return row


func _clear(t)->void:
	for key in t.marks.keys():
		if key.begins_with(Log.PREFIX): t.marks.erase(key)


func _refresh(c)->void:
	var t=c.journey
	local_stats=Log.area(c,t.zone)
	pin={}
	for key in t.marks:
		if not key.begins_with(Log.PREFIX): continue
		var parts:String=key.trim_prefix(Log.PREFIX)
		var id:=parts.get_slice("_",1)
		match parts.get_slice("_",0):
			"chapter","errand":
				var rows:Array=Log.chapters(c) if parts.begins_with("chapter") else Log.commissions(c)
				for row in rows:
					if row.id==id:
						pin=row
						pin.at=Log.destination(c,pin)
						break
			"bloom": pin=Log.BloomRoute.entry(t)
			"story":
				if id in Log.Stories.IDS: pin=Log.story(t,id)
			"door":
				if id in Log.Doors: pin=Log.door(t,id)
			"pair":
				if id in Log.Pairs.IDS: pin=Log.pair(t,id)
			"area":
				if id not in t.ZONES: break
				for item in Log.local_checks(t,id):
					if item[1]: continue
					var pt:Vector2=item[2]
					if pt==Vector2.ZERO and id==t.zone:
						if item.size()>4: pt=Log.destination(c,{"zone":id,"site":item[4]})
						else: pt=c.ridge.sites.get(item[3].get_slice("_",2),Vector2.ZERO)
					if item[3].begins_with("door_"):
						var door:=Log.door(t,id)
						if not door.open: continue
						pin=locate(door)
					elif item[3].begins_with("pair_"): pin=Log.pair(t,item[3].trim_prefix("pair_"))
					else: pin={"kind":"area","id":id,"title":item[0],"zone":id,"at":pt,"done":false,"flag":item[3]}
					break
		break
	if not pin.is_empty(): pin=locate(pin)
	if pin.is_empty() or pin.done:
		_clear(t)
		pin={}
	flag_count=t.marks.size()


func track(c,row:Dictionary,toggle:=false)->void:
	var key:String=Log.PREFIX+row.kind+"_"+row.id
	var remove:bool=c.journey.marks.has(key) and toggle
	_clear(c.journey)
	if not remove and not row.done:
		c.journey.marks[key]=true
		c.life.focus=""
		c.life.route_time=0.
	_refresh(c)
	c._save()


func draw(c)->void:
	var xform:Transform2D=c.explorer.get_global_transform_with_canvas()
	for row in points:
		var focus:bool=not pin.is_empty() and pin.kind==row.kind and pin.id==row.id
		var pos:Vector2=xform*row.at
		if not c.VIEW.has_point(pos): continue
		var at:=pos-Vector2(0,60*c.explorer.camera.zoom.y+13+3*sin(c.clock*3.))
		if at.y<124 or c._covers_player(at,Vector2(42,40)): continue
		var color:Color=Hud.MINT if row.kind=="pair" else c.GOLD if row.kind=="story" else c.PAPER
		c.diamond(at,20 if focus else 16,Hud.INK)
		c.diamond(at,17 if focus else 13,Hud.MINT if row.done else color)
		c.caption("✓" if row.done else {"story":"!","pair":"✦","door":"门","bloom":"鳃"}[row.kind],at,15 if row.kind!="door" else 13,Hud.INK)
		if focus: c.draw_arc(at,24,0,TAU,32,Color(c.GOLD,.8),2)
	Hud.frame(c,BUTTON,Hud.SAND if BUTTON.has_point(c.pointer) else Hud.GLASS,Hud.DEEP)
	Hud.key(c,"F1","旅行簿",BUTTON.get_center(),false,18)
	if pin.is_empty() or c.hunt_notice>0: return
	var label:String=c.ZONE_NAMES[pin.zone]
	if pin.kind=="chapter" and pin.id=="0": label="J 挑战"
	if c.journey.zone==pin.zone and pin.at!=Vector2.ZERO:
		var vector:Vector2=pin.at-c.explorer.player.position
		var direction:int=posmod(roundi(vector.angle()/(PI/4.)),8)
		label="已抵达" if vector.length()<=DISTANCE else ["→","↘","↓","↙","←","↖","↑","↗"][direction]+" %d 步"%ceili(vector.length()/24.)
	var caption:String=pin.title+"  ·  "+label
	var w:=maxf(220,c.heavy.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+46)
	c.plaque(Rect2(225,124,w,37),Color("103952f2"),8)
	c.diamond(Vector2(244,142),7,c.GOLD)
	c.caption(caption,Vector2(235+w/2.,142),17,c.WHITE)


func _show(c,script:String)->void:
	panel=load("res://ui/"+script+".gd").new()
	c.explorer.set_active(false)
	c.add_child(panel)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if panel.has_signal("cue"): panel.cue.connect(c._cue)
	c.queue_redraw()


func close(c)->void:
	if panel==null: return
	panel.hide()
	panel.queue_free()
	panel=null
	c.explorer.set_active(true)
	c.grace=1.35
	c.queue_redraw()


func open(c,tab:=-1)->void:
	if panel!=null: return
	if tab>=0: section=tab
	if section==6:
		_masters(c)
		return
	_show(c,"travel_book")
	panel.setup(c,section)
	panel.closed.connect(close.bind(c))
	panel.action.connect(_choose.bind(c))


func _jump(c,z:String)->void:
	var t=c.journey
	if z=="" or t.zone==z: return
	if Log.restriction(c,z)!="" and not (preview and z=="train"): return
	if z in t.RIDGE_ZONES: c.ridge.enter(c,z)
	elif z in t.AMBER_ZONES: c._go(z,c.amber.Layout.SPAWN[z])
	elif z in t.SKY_ZONES: c._go(z,c.sky.Layout.SPAWN[z])
	elif z in t.BAY_ZONES: c._go(z,c.bay.Layout.SPAWN[z])
	else: c._go(z,Vector2(-100,-100))


func _choose(action:String,row:Dictionary,c)->void:
	var t=c.journey
	close(c)
	match action:
		"legends": c.legend.open(c)
		"masters": _masters(c)
		"movie":
			if row.open: c._film(row.id,open.bind(c,5))
		"journal": c.life.journal(c,row.id)
		"job":
			var message:String=c.Jobs.act(t,row.id)
			c._save()
			open(c,1)
			panel.note=message
		"pin":
			track(c,row,true)
			c._notice("已取消追踪" if pin.is_empty() else "正在追踪   ·   "+pin.title)
		"jump":
			_jump(c,row.zone)
			if row.kind in ["bloom","door","story","pair","area","chapter","errand"] and not row.done:
				track(c,row)
			if row.kind in ["bloom","door","story","pair"] and t.zone==row.zone:
				var target:=locate(row)
				if preview:
					# 测试旅行有单独的可达落点，正式档始终从该区入口走过去。
					c.explorer.player.position=target.at+Vector2(0,25) if c.explorer._can_stand(target.at+Vector2(0,25)) else target.at
					c.explorer._follow_player()
					c.explorer.camera.force_update_scroll()
					c.grace=3.
				if c.explorer.player.position.distance_to(target.at)<=DISTANCE: interact(c)
				else: c._notice(target.hint)
			elif t.zone!=row.zone: c._notice(Log.restriction(c,row.zone))
			elif row.kind in ["errand","chapter"]: c._notice(row.hint)
			elif row.kind=="area": c._notice("抵达"+row.title+"   ·   "+local_stats.detail)
		"pair_test":
			_equip(c,row.id)
			_choose("jump",row,c)
		"party": c._open_party()


func interact(c)->void:
	var point:=near(c)
	if point.is_empty() or panel!=null: return
	match point.kind:
		"bloom": c._bloom_enter()
		"story":
			_show(c,"reunion_talk")
			panel.setup(point,c.ZONE_NAMES[point.zone])
			panel.closed.connect(close.bind(c))
			panel.answer.connect(_answer.bind(point,c))
		"door","pair":
			_show(c,"shore_rooms" if point.kind=="door" else "pair_panel")
			panel.closed.connect(_leave.bind(c))
			panel.setup(c.journey,point.id)


func _leave(message:String,c)->void:
	close(c)
	bind(c)
	c._save()
	if message!="": c._notice(message)


func _answer(pick:int,point:Dictionary,c)->void:
	var t=c.journey
	if point.done:
		close(c)
		return
	var result:=Log.Stories.act(t,point.id,pick)
	if not result.ok:
		panel.note=result.text
		panel.queue_redraw()
		return
	close(c)
	bind(c)
	track(c,Log.story(t,point.id))
	c._notice(result.text)
	c._cue("chest" if t.marks.has("rec_done_"+point.id) else "confirm")
	if result.film!="": c._film(result.film)


func _masters(c)->void:
	_show(c,"master_desk")
	desk=panel
	desk.closed.connect(_desk_close.bind(c))
	desk.compete.connect(_start.bind(c))
	desk.setup(c.journey)


func _desk_close(c)->void:
	desk=null
	close(c)


func _start(entry:Dictionary,c)->void:
	if desk==null or panel!=desk or c.duel!=null: return
	desk.hide()
	panel=null
	c._save()
	c._create_duel()
	c.duel.is_arena=true
	c.duel.arena_portrait=entry.portrait
	c.duel.arena_field=entry.venue
	c.duel.contest_id="masters"
	c.duel.contest_title=entry.title
	c.duel.item_bag=entry.bag
	c.duel.start_trainer(entry.lineup,entry.opponents)
	c.duel.trainer_finished.connect(_settle.bind(c),CONNECT_ONE_SHOT)


func _settle(state:Dictionary,c)->void:
	var report:Dictionary=desk.settle(state)
	c.duel.summary=report.summary
	c.duel.prize_report=report.reward
	c._save()


func resume(c)->void:
	c._switch(c.Mode.WALK)
	c.explorer.set_active(false)
	panel=desk
	desk.show()
	desk.resume()


func _equip(c,id:String)->void:
	if not preview or c.testing.original==null: return
	var t=c.journey
	var crew:=[]
	for role in Log.Pairs.SITES[id].roles: crew.append(Log.Pairs.family(role))
	for key in ["sky03","ex11","ex34","bay08","sky11","bay03"]:
		if crew.size()<6 and key not in crew: crew.append(key)
	t.storage.append_array(t.party)
	t.party=[]
	for key in crew:
		var at:=Log.Pairs.find_member(t.storage,key)
		if at>=0: t.party.append(t.storage.pop_at(at))
		else: t.party.append(c.sky.fighter(key,40))
	c.explorer.set_companion(t.party[0],t.following,true)


func sandbox(c)->void:
	c.testing.begin(c)
	if c.life.room!="": c.life.exit_room(c)
	var t=c.journey
	t.boss_won=true
	t.trainer_won=true
	t.vault.boss=true
	for key in ["trial16","adopted","isle_pass","isle_power","isle_boss","rt_hangar_boss","bay_door","bay_boss","bay_portal","sky_intro","sky_elite","sky_duel","sky_door","sky_boss","sky_altar","story_bread"]:
		t.marks[key]=true
	for z in t.ZONES: t.marks[("rt_visit_" if z in t.RIDGE_ZONES else "visit_")+z]=true
	preview=true
	_equip(c,"steam")
	c._go("shore",Vector2(-100,-100))
	c._set_view(true)
	open(c,2)

# 野生名牌排在主角、任务、交互提示和沿途路牌之后。过密时只省略重叠的名牌。
func wild_position(c,pos:Vector2)->Vector2:
	var reserved:=[Rect2(0,0,1280,124),Rect2(0,0,217,337),Rect2(974,74,306,232),Rect2(343,595,594,125)]
	if not pin.is_empty(): reserved.append(Rect2(220,118,440,49))
	if c._context()!="" or c.life.action_label(c)!="" or c._near_trainer(): reserved.append(Hud.CONTEXT.grow(15))
	var matrix:Transform2D=c.explorer.get_global_transform_with_canvas()
	for item in points:
		var p:Vector2=matrix*item.at
		reserved.append(Rect2(p-Vector2(28,60*c.explorer.camera.zoom.y+39),Vector2(56,57)))
	for gate in c.gates:
		var p:Vector2=matrix*gate.pos
		reserved.append(Rect2(p-Vector2(89,84),Vector2(178,60)))
	for offset in [Vector2.ZERO,Vector2(0,-40),Vector2(62,-23),Vector2(-62,-23)]:
		var candidate:Vector2=pos+offset
		var rect:=Rect2(candidate-Vector2(59,19),Vector2(118,38))
		if not c.VIEW.encloses(rect) or c._covers_player(candidate,rect.size): continue
		var valid:=true
		for box in reserved+wild_labels:
			if rect.intersects(box):
				valid=false
				break
		if valid:
			wild_labels.append(rect)
			return candidate
	return Vector2.ZERO
