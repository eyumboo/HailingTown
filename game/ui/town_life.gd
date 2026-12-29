extends RefCounted
## 连接室外地图、居民、室内、任务和装备。房间里存档时仍使用门外的坐标。
const Pair = preload("res://core/adoption.gd")
const Habitats = preload("res://core/habitats.gd")
var survey := Pair.new()
const Jobs = preload("res://core/commissions.gd")
const Journal = preload("res://ui/town_journal.gd")
const Foreground = preload("res://world/room_life.gd")
const Hud = preload("res://ui/coast_hud.gd")
const Residents := "res://world/residents.gd"
const Room := "res://world/alcove.gd"
const Outfit := "res://ui/outfitter.gd"
const LOG := Rect2(224,22,175,50)
const GEAR := Rect2(409,22,177,50)
const BACK := Rect2(22,22,190,50)
const CLOSE_BY := {"granny":"树下长椅","cafe":"露天咖啡座","post":"海边邮局","artist":"退潮沙滩"}
const LOOK := {"station":"海铃镇的委托都在这册子里。登记一次，以后路上按 Q 就能接单和领报酬。","lab":"它们跟你出门以后，借出名册就没合上过。想和它们长久作伴吗？我给你们留了一页。","smith":"一只伙伴只能带一件装备。拆下来的还能留给下一位。先看看有没有合适的吧。"}
var panel
var residents
var room := ""
var at_door := Vector2.ZERO
var props
var observed := {}
var focus := ""
var held_at := Vector2.INF
var route_message := ""
var route_time := 0.0
var after_battle := ""
var zone_before := ""
var room_zoom := false


func refresh(c) -> void:
	if not ResourceLoader.exists(Residents): return
	if residents==null:
		residents=load(Residents).new()
		c.explorer.add_child(residents)
		c.explorer.move_child(residents,c.explorer.player.get_index())
	residents.visible=true
	residents.setup(c.journey.zone,c.journey)
	observed.clear()
	survey.reset()
	held_at=Vector2.INF
	if zone_before!=c.journey.zone:
		route_time=0
		route_message=""
		focus=""
		zone_before=c.journey.zone
	map_places(c)


func map_places(c) -> void:
	if residents==null: return
	var land:=String(c.journey.zone)
	for site in residents.sites(land):
		if site.kind=="prop" and c.journey.marks.has(site.id): continue
		if site.kind=="door" and site.id in ["grove","grotto"] and not c.journey.marks.has("found_"+site.id) and site.id!=focus:
			if site.id!="grove" or not c.journey.marks.has("rune3"): continue
		var item:={"title":site.title,"pos":site.pos,"site":site.id,"tag":{"npc":"居民","door":"入口","prop":"调查"}[site.kind]}
		var use:=-1
		for i in c.places.size():
			if c.places[i].title==site.title or (land=="town" and CLOSE_BY.get(site.id,"")==c.places[i].title):
				use=i
				break
		if use!=-1:
			if site.kind=="npc": item.title=site.title if site.id!="post" else "海边邮局"
			c.places[use]=item
		else: c.places.append(item)


func _find(c, key:String) -> Dictionary:
	for place in c.places:
		if place.get("site","")==key or place.get("species","")==key or (key=="rival" and place.has("trainer")):
			return place
	return {}


func _target(c, id:String) -> String:
	var t=c.journey
	if id=="adopt": return Pair.next_stop(t)
	var status:=Jobs.status(t,id)
	if status=="去潮汐站": return "station"
	if status=="待发现":
		var who:String=Jobs.JOBS[id][7]
		return "rune1" if who=="rune" else who
	match id:
		"mail": return "post" if t.marks.has("letter") else "letter"
		"glow": return "child" if t.collection().has("lamp") else "lamp"
		"wave": return "rival" if t.zone=="shore" else ""
		"buoys","wood","leaves":
			for i in range(1,4):
				var tag:String={"buoys":"buoy","leaves":"herb","wood":"rune"}[id]+str(i)
				if not t.marks.has(tag): return tag
			if id=="wood": return "grove"
		"prints","watch":
			for place in c.places:
				if place.has("species") and (id=="prints" or not t.marks.has("watch_"+place.species)) and not t.cooldowns.has(place.species): return place.species
		"dress": return "smith"
	return ""


func direction(c, id:String) -> String:
	var t=c.journey
	if id=="adopt": return Pair.directions(t)
	var hint:=Jobs.hint(t,id)
	var state:=Jobs.status(t,id)
	if state in ["已完成","可领取"]: return hint
	var target:=_target(c,id)
	if not _find(c,target).is_empty(): return hint
	var to:=""
	if target in ["cafe","artist","sailor","post","child","smith","station"]: to="town"
	elif target.begins_with("herb") or target=="lamp" or id in ["prints","watch"]: to="meadow"
	elif target.begins_with("buoy") or target=="letter" or id=="wave": to="shore"
	elif target.begins_with("rune") or target=="grove": to="forest"
	if to=="" or to==t.zone: return hint
	if to=="town": return "按 G 返回海铃镇   ·   "+hint.trim_prefix("海铃镇 · ")
	if t.zone=="town": return {"meadow":"G 去草原","shore":"G → L 到石滩","forest":"G → L → L 到森林"}[to]+"   ·   "+hint
	if t.zone in t.ISLAND_ZONES: return "M → T 快旅回去   ·   "+hint
	if t.zone=="vault" or (to=="meadow" and t.zone!="town"): return "G 回镇后再出发   ·   "+hint
	if t.zone=="forest" and to=="shore": return "沿路向西去石滩   ·   "+hint
	return "按 L 向东出发   ·   "+hint


func goal(c) -> Dictionary:
	if room!="": return {}
	var tracked:String=c.journey.tracked
	if focus!="" and not _find(c,focus).is_empty(): return _find(c,focus)
	if c.ridge.active(c):
		var target:String=preload("res://core/rust_line.gd").Story.target(c.journey)
		if target!="": return _find(c,target)
	if c.rail.active(c):
		var id:=preload("res://core/railway.gd").target(c.journey)
		var found:=_find(c,id)
		if not found.is_empty(): return found
	if tracked=="adopt" or (tracked in Jobs.IDS and Jobs.status(c.journey,tracked)=="进行中"):
		var key:=_target(c,tracked)
		if key!="":
			var point:=_find(c,key)
			if not point.is_empty(): return point
	return {}


func open_map(c) -> void:
	if room!="":
		exit_room(c)
		return
	c._switch(c.Mode.MAP)
	var pinned:=goal(c)
	if not pinned.is_empty(): c.chart_index=c.places.find(pinned)
	var active:Dictionary=c.homecoming.pin
	if not active.is_empty() and active.zone==c.journey.zone and active.at!=Vector2.ZERO:
		c.chart_index=c._nearest_place(active.at)


func locate(c, id:String) -> void:
	if room!="": exit_room(c)
	var task:bool=id in Jobs.IDS or id=="adopt"
	var region:=Habitats.zone(id)
	if not task and c.journey.zone in Habitats.zones(id): region=c.journey.zone
	focus=_target(c,id) if task else (region if region in Habitats.PARENT else id)
	if focus in Habitats.PARENT and c.journey.zone==Habitats.route(id): c._enter_map()
	if task and id=="adopt" and c.journey.marks.has("adopt_start"):
		c.journey.tracked="adopt"
		c._save()
	var found:=_find(c,focus)
	c._switch(c.Mode.MAP)
	if not found.is_empty(): c.chart_index=c.places.find(found)
	route_message=direction(c,id) if task else Habitats.ZONES[region]+"   ·   "+Habitats.spot_in(id,region)
	if not task:
		if region=="grove" and not c.journey.marks.has("rune3"): route_message+="   ·   按叶、花、果点亮森林石碑"
		elif region in Habitats.PARENT: route_message+="   ·   从北侧入口进入，靠近按 Enter"
		elif Habitats.trace_in(id,region): route_message+="   ·   在痕迹旁停一秒"
	route_time=9.0


func _attach(c, view) -> void:
	c._switch(c.Mode.LIFE)
	panel=view
	c.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.changed.connect(c._save)


func journal(c, selected:="") -> void:
	_attach(c,Journal.new())
	panel.setup(c.journey,selected)
	panel.finished.connect(_after.bind(c))
	if not c.journey.marks.has("adopted"):
		panel.changed.connect(_signed.bind(c))


func _signed(c)->void:
	if c.journey.marks.has("adopted") and panel!=null:
		panel.changed.disconnect(_signed.bind(c))
		c._film("adopt")


func outfit(c, shop:=false) -> void:
	_attach(c,load(Outfit).new())
	panel.setup(c.journey,shop)
	panel.closed.connect(_after.bind("","",c))


func _after(next:String,target:String,c) -> void:
	panel.hide()
	panel.queue_free()
	panel=null
	c._switch(c.Mode.WALK)
	c.grace=1.2
	c._save()
	if c.journey.tracked=="adopt" or c.journey.tracked in Jobs.IDS:
		focus=""
		route_time=0
	match next:
		"locate": locate(c,target)
		"guide": c._field_guide()
		"shop": outfit(c,true)


func _speak(c, site:Dictionary) -> void:
	var t=c.journey
	var id:String=site.id
	var first:bool=not t.marks.has("met_"+id)
	var job:=Jobs.meet(t,id)
	var copy:String=site.talk
	if not first and ((job=="" and (t.boss_won or t.trainer_won)) or t.marks.has("paid_"+job)): copy=site.get("after",copy)
	if id=="post" and t.marks.has("delivered"): copy="就是这封信！我认得船长在信封上画的那只小螺。谢谢你替我把它捎回来。"
	if id=="child" and t.marks.has("child_lamp"): copy="你看，水里那盏灯也跟着你走！下次我还要带奶奶来看。"
	var ask:bool=job!="" and Jobs.status(t,job)!="已完成"
	var label:String="再见"
	if ask: label="领取报酬" if Jobs.status(t,job)=="可领取" else "查看委托"
	c._save()
	journal(c,job)
	panel.talk(site.art,site.title,copy,label,"task" if ask else "",job)


func enter_room(c, id:String) -> void:
	var t=c.journey
	if id=="grove" and not t.marks.has("rune3"):
		Jobs.meet(t,"rune")
		c._notice("林门紧闭。请按叶、花、果的顺序触碰三块石碑。")
		c._save()
		return
	var world=load(Room).new()
	world.setup(id)
	room=id
	at_door=c.explorer.player.position
	t.marks["found_"+id]=true
	residents.hide()
	c.rivals_node.hide()
	c.explorer.enter_room(world,id)
	props=Foreground.new()
	props.name="RoomLife"
	world.add_child(props)
	props.setup(id,world.points(),t)
	c.explorer.set_companion(t.party[0],t.following,true)
	room_zoom=false
	c.explorer.camera.zoom=Vector2.ONE
	c.explorer.camera.force_update_scroll()
	c.area=Jobs.ROOMS[id]
	c.message_time=0
	c._switch(c.Mode.WALK)
	c._save()


func exit_room(c, return_here:=true) -> void:
	if room=="": return
	var world=c.explorer.town
	if room=="cavern": c.rail.cave=null
	room=""
	props=null
	c._set_view(c.wide_view)
	c._visit(at_door if return_here else c.journey.feet)
	world.queue_free()
	c._enter_map()


func _room_interact(c) -> void:
	var t=c.journey
	var key:String=props.nearby(c.explorer.player.position)
	if room=="arena" and key!="exit":
		if key=="counter": c._cup()
		elif key!="": c._notice(props.chat(key))
		return
	match key:
		"exit": exit_room(c)
		"counter":
			Jobs.meet(t,room)
			c._save()
			journal(c)
			var button:String={"station":"委托登记","lab":"打开图鉴","smith":"选购装备"}[room]
			var next:String={"station":"board","lab":"guide","smith":"shop"}[room]
			var actor:int=Jobs.STAFF[room]
			panel.at_lab=room=="lab"
			if panel.at_lab:
				focus=""
				route_time=0
			var speech:String=LOOK[room]
			if room=="station" and t.vault.boss: speech="雾礁线的列车已经进站。关掉委托簿，在站里按 T 就能上车。"
			if room=="lab":
				if t.marks.has("adopted"): speech="那两枚脚印还留在我桌上。翻到这一页，我就知道你们又一起出发了。"
				elif Pair.ready(t): speech="暖沙上的爪印，湿沙边的贝壳印……两枚都齐了。打开收养手记，签个名吧。"
				elif t.marks.has("adopt_start"): speech=Pair.directions(t)+"。不必惊动野生的伙伴。"
			panel.talk(actor,Jobs.ROLES[actor],speech,button,next)
		"treasure":
			c._notice(Jobs.inspect(t,room+"_box"))
			c._save()
		"secret":
			c._start_match(Jobs.RARE[room])
		_:
			if key.begins_with("wild_") and props.offered(key):
				c._start_match(key.trim_prefix("wild_"))


func nearby(c) -> Dictionary:
	if room!="" or residents==null or c._context()!="": return {}
	var feet:Vector2=c.explorer.player.position
	var result:Dictionary=residents.nearby(feet)
	if not result.is_empty() and c._near_trainer():
		var at:Vector2=c.Route.TRAINER if c.journey.zone=="forest" else c.Rivals.point(c.journey.zone)
		if feet.distance_to(at)<=feet.distance_to(result.pos): return {}
	return result


func interact(c) -> bool:
	if room!="":
		_room_interact(c)
		return true
	var site:=nearby(c)
	if site.is_empty(): return false
	var id:String=site.id
	match site.kind:
		"door": enter_room(c,id)
		"npc": _speak(c,site)
		"prop":
			var first_rune:bool=id.begins_with("rune") and not c.journey.marks.has("met_rune")
			var msg:=Jobs.inspect(c.journey,id)
			if not id.begins_with("rune"): msg=site.talk+"   ·   "+msg
			c._enter_map()
			c._notice(msg)
			if first_rune: journal(c,"wood")
	return true


func key_room(c,code:int,accept:bool) -> bool:
	if room=="": return false
	if code in [KEY_ESCAPE,KEY_G,KEY_M,KEY_TAB]: exit_room(c)
	elif code==KEY_Z:
		room_zoom=not room_zoom
		c.explorer.camera.zoom=Vector2(2,2) if room_zoom else Vector2.ONE
		c.explorer.camera.force_update_scroll()
	elif code==KEY_U: outfit(c)
	elif code==KEY_Q: journal(c)
	elif code==KEY_P: c._open_party()
	elif code==KEY_F: c._field_guide()
	elif code==KEY_I: c._open_bag()
	elif code==KEY_Y: c._toggle_follow()
	elif accept: _room_interact(c)
	return true


func click(c,at:Vector2) -> bool:
	if LOG.has_point(at): journal(c)
	elif GEAR.has_point(at): outfit(c)
	elif room=="":
		return Hud.CONTEXT.has_point(at) and c._context()=="" and interact(c)
	elif BACK.has_point(at): exit_room(c)
	elif Hud.MENU.has_point(at): c._field_guide()
	elif Hud.PARTY.has_point(at): c._open_party()
	elif Hud.BAG.has_point(at): c._open_bag()
	elif Hud.CONTEXT.has_point(at): _room_interact(c)
	return true


func in_room(c,dt:float) -> void:
	if room not in Habitats.PARENT: return
	var t=c.journey
	var feet:Vector2=c.explorer.player.position
	for tag:String in props.pins:
		if not tag.begins_with("wild_"): continue
		var id:=tag.trim_prefix("wild_")
		var distance:=feet.distance_to(props.pins[tag])
		if t.cooldowns.has(id):
			t.cooldowns[id]=maxf(0.0,t.cooldowns[id]-dt)
			if t.cooldowns[id]<=0 and distance>114:
				t.cooldowns.erase(id)
				props.set_hunt(t.hunt,feet)
				props.queue_redraw()
		elif distance<=190 and not t.seen.has(id):
			t.discover(id)


func observe(c,dt:float) -> void:
	var t=c.journey
	survey.survey(c,dt)
	if focus in Habitats.IDS and not _find(c,focus).is_empty() and c.explorer.player.position.distance_to(_find(c,focus).pos)<65: focus=""
	if not t.marks.has("job_watch") or t.marks.has("paid_watch") or Jobs.count(t,"watch")>=3: return
	var land=c.explorer.town
	var feet:Vector2=c.explorer.player.position
	if held_at.distance_to(feet)>6:
		held_at=feet
		observed.clear()
	for id in land.positions:
		if t.marks.has("watch_"+id) or t.cooldowns.has(id) or not land.is_present(id): continue
		var d:=feet.distance_to(land.positions[id])
		if d>212 or d<73:
			observed.erase(id)
			continue
		observed[id]=observed.get(id,0.0)+minf(dt,.1)
		if observed[id]>=1:
			t.marks["watch_"+id]=true
			c._notice("观察到 "+Jobs.Species.DATA[id][0]+"   ·   静观记录 %d / 3"%Jobs.count(t,"watch"))
			c._save()
			return


func _key(c, rect:Rect2, shortcut:String, label:String) -> void:
	Hud.frame(c,rect,Hud.GLASS if rect.has_point(c.pointer) else Hud.IVORY,Hud.DEEP)
	Hud.key(c,shortcut,label,rect.get_center())


func _status(c) -> void:
	var t=c.journey
	var name:String=t.tracked
	var text:=""
	if name=="adopt":
		var target:=Pair.next_stop(t)
		text="收养   ·   "+({"lab":"回研究所按 A","ember":"草原的暖石坡","tide":"石滩的贝壳浅湾"}[target])
		if target!="lab" and not Pair.traveling(t,target): text="收养   ·   从仓库带上借用伙伴"
	elif name in Jobs.IDS:
		var row:Array=Jobs.JOBS[name]
		text=row[0]+"   ·   "+("可领奖" if Jobs.status(t,name)=="可领取" else "%d / %d"%[Jobs.count(t,name),row[4]])
	elif room=="" and t.zone=="town" and t.marks.has("isle_boss") and not t.marks.has("rt_visit_yard"):
		text="锈潮专线已通车    M → T → B 查看"
	elif t.zone=="town" and t.vault.boss and not t.marks.has("isle_pass") and room=="":
		text="雾礁线已开通，去潮汐站按 T 乘车"
	elif t.zone=="town" and room=="" and not t.marks.has("visit_meadow"):
		text="按 G 去滨海草原，靠近野生精灵开始冒险"
	elif not t.marks.has("board") and t.zone=="town" and room=="":
		text="到钟楼接委托，去研究所收养伙伴"
	elif t.zone=="town" and room=="" and not t.marks.has("adopt_start"):
		text="从喷泉往北走，找研究员按 A 接收养委托"
	else:
		for id in Jobs.IDS:
			if Jobs.status(t,id)=="可领取":
				text=Jobs.JOBS[id][0]+"   ·   可领奖"
				break
	if text!="":
		var w:=maxf(242,c.heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+53)
		c.plaque(Rect2(225,81,w,37),Color("0b384bed"),8)
		c.star(Vector2(246,100),9,Color("ffd27f"))
		c.caption(text,Vector2(240+w*.5,100),16,Hud.LIGHT)
	var y:=93 if room!="" else 177
	var amount:String="%d 金币"%t.coins
	c.plaque(Rect2(27,y-17,181,35),Color("093a4de3"),9)
	var at:=Vector2(49,y)
	c.draw_circle(at,10,Color("e28a32"))
	c.draw_circle(at-Vector2(0,1),9,Color("ffdc75"))
	c.diamond(at,5,Color("e28a32"))
	c.caption(amount,Vector2(128,y),mini(18,floori(135.0/maxf(1,amount.length()*.61))),Color("fff3c9"))


func draw(c) -> void:
	_key(c,LOG,"Q","委托簿")
	_key(c,GEAR,"U","装备")
	_status(c)
	if room!="":
		_key(c,BACK,"Esc","离开")
		_key(c,Hud.PARTY,"P","队伍")
		_key(c,Hud.BAG,"I","背包")
		_key(c,Hud.MENU,"F","图鉴")
		Hud.info(c,Rect2(596,22,173,50),Jobs.ROOMS[room],21)
		var key:String=props.nearby(c.explorer.player.position)
		if key!="": Hud.prompt(c,props.label(key))
		if c.message_time>0: Hud.notice(c,c.message)
		elif room=="lab": Hud.notice(c,"R  珍稀寻踪    ·    走近柜台按 Enter 交谈    ·    Z 调整视角")
		elif key=="" and room=="arena": Hud.notice(c,"向北走到报名台，按 Enter 选对手    ·    P 整理队伍")
		elif key=="": Hud.notice(c,"向前走近柜台，按 Enter 交谈    ·    Z 调整视角" if room in Jobs.STAFF else "看一看四周的动静，靠近精灵按 Enter 相遇")
		return
	if survey.watching!="":
		var bar_at:=Vector2(508,488)
		Hud.frame(c,Rect2(bar_at,Vector2(264,55)),Hud.IVORY,Hud.RIM,false)
		c.caption("停一停，等它留下脚印",bar_at+Vector2(132,21),18,Hud.INK)
		c.plaque(Rect2(bar_at+Vector2(14,38),Vector2(236,6)),Hud.GLASS,3)
		c.plaque(Rect2(bar_at+Vector2(14,38),Vector2(maxf(6,236*survey.elapsed),6)),Hud.DEEP,3)
	var selected:=goal(c)
	if selected.is_empty(): return
	var world:Vector2=selected.pos
	var mini:=Vector2(50,26)+world/Vector2(1536,1024)*Vector2(134,89)
	if c.explorer.player.position.distance_to(world)>55:
		c.star(mini,7,Color("ffd35c"))
		var pos:Vector2=c.explorer.get_global_transform_with_canvas()*world
		if not Rect2(46,120,1188,510).has_point(pos):
			var center:=Vector2(640,360)
			var dir:Vector2=(pos-center).normalized()
			var spot:=center+dir*minf(580/maxf(.01,absf(dir.x)),218/maxf(.01,absf(dir.y)))
			c.draw_circle(spot,19,Hud.INK)
			c.draw_circle(spot,16,Hud.ACCENT)
			c.draw_colored_polygon(PackedVector2Array([spot+dir*11,spot-dir*7+dir.orthogonal()*8,spot-dir*7-dir.orthogonal()*8]),Hud.IVORY)


func action_label(c) -> String:
	var site:=nearby(c)
	if site.is_empty(): return ""
	var verb:String={"door":"进入","npc":"交谈","prop":"调查"}[site.kind]
	return verb+" · "+site.title
