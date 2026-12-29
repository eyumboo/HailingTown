extends SceneTree
## 仅内存构造判定。覆盖所有常规、静观、一次性奇遇的地图和 344 个跟随阶段，不读写旅行档。
const Explorer := preload("res://core/explorer.gd")
const Habitats := preload("res://core/habitats.gd")
const Forms := preload("res://core/forms.gd")
const Hunt := preload("res://core/rare_hunt.gd")
const Presence := preload("res://world/rare_presence.gd")
const Room := preload("res://world/alcove.gd")
const Life := preload("res://world/room_life.gd")
const Survey := preload("res://world/rust_survey.gd")
const Ridge := preload("res://core/rust_line.gd")
const Jobs := preload("res://core/commissions.gd")
const Catalog := preload("res://art/rare/catalog.gd")
const Bay := preload("res://world/bay/land.gd")
const Amber := preload("res://world/amber/land.gd")
const AMBER_FIELDS := ["sands","bonefield","jadepool","sandrift","sunken","hourtemple"]
const SkyWorld := preload("res://world/sky/land.gd")
const Outdoor := ["meadow","shore","forest","rail","magnet","flats","mangrove","coral","belfry","arcade","sanctum"]
const SKY_FIELDS := ["cloudfield","invertwood","windgorge","boltisle","skytemple"]
const SKY_BUDS := ["bud01","bud02","bud04","bud06","bud10","bud12"]
var explorer := Explorer.new()
var checks := 0
var errors := 0
var forms := 0
var sites := 0
var sky_forms := 0
var bloom_forms := 0
var amber_forms := 0
var amber_sites := {}
var sky_sites := {}
var sky_flights := {}
var traces := 0
var secrets := 0
var peaks := 0
var photos := 0
var screen := false
var motifs := {}

class Team:
	var zone: String
	var party := []
	var marks := {}
	var seen := {}
	func discover(id: String) -> void: seen[id] = true


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors<=12: push_error(message)


func _stand(at: Vector2, distance: int) -> Vector2:
	# 测试按真实脚底九点选可走位置，避免隔岸观察的拍摄点落在水面或岩壁上。
	for radius in range(distance,29,-4):
		for i in 32:
			var pos := (at+Vector2.from_angle(i*TAU/32)*radius).round()
			if explorer._can_stand(pos): return pos
	_check(false,"无法接近 "+str(at))
	return at


func _click_frame(at: Vector2, label: String) -> void:
	explorer.camera.position = at.round()
	explorer.camera.force_update_scroll()
	await process_frame
	if not screen: return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image!=null and not image.is_empty() and image.get_width()>=640,"实帧 "+label)
	if image!=null:
		var dir := OS.get_environment("APPDATA")
		_check(not dir.is_empty() and image.save_png(dir.path_join(label+".png"))==OK,"存图 "+label)
		photos += 1


func _leaders() -> void:
	var lead := {"id":"ember","stage":0}
	explorer.set_companion(lead,true)
	var pet = explorer.companion
	_check(Catalog.ids().size()==120 and Habitats.IDS.all(func(id): return id in Catalog.ORDER),"120 族随行")
	for id: String in Catalog.ids():
		for stage in Forms.count_for(id):
			var card := Catalog.get_form(id,stage)
			_check(not card.is_empty(),id+" 跟随图集就绪")
			if card.is_empty(): continue
			lead = {"id":id,"stage":stage}
			explorer.set_companion(lead,true)
			var base: Texture2D = pet.tex
			_check(pet.variant.is_empty() and base==card.normal,"普通首发 "+id)
			lead.rare = true
			explorer.set_companion(lead,true)
			var tag := "%s_%d"%[id,stage]
			_check(pet.tex!=base and pet.tex.get_size()==card.rare.get_size(),"珍稀贴图 "+tag)
			_check(pet.variant.id==id and pet.variant.stage==stage and pet.variant.left==card.left,"阶段与朝向 "+tag)
			if id.begins_with("sky") or id.begins_with("bud") or id.begins_with("sun"):
				if id.begins_with("sky"): sky_forms+=1
				elif id.begins_with("bud"): bloom_forms+=1
				else: amber_forms+=1
				_check(base==SkyWorld.Atlas.texture(id,stage) and card.rare==SkyWorld.Atlas.texture(id,stage,true),tag+" 普通与珍稀切片")
				var raw: Vector2=card.rare.get_size()
				var scale:=minf((43+9*stage)/raw.x,(29+7*stage)/raw.y)
				_check(pet.body_size==(raw*scale).round(),tag+" 珍稀随行等比")
			_check(Presence.mirror(pet.variant,true)==(-1.0 if card.left else 1.0),"右行 "+tag)
			_check(Presence.mirror(pet.variant,false)==(1.0 if card.left else -1.0),"左行 "+tag)
			_check(pet.body_size.x<=43+stage*9 and pet.body_size.y<=51 and pet.spacing<=53,"体型上限 "+tag)
			_check(is_equal_approx(pet.spacing,ceilf(pet.spacing)) and pet.spacing>=36,"步距 "+tag)
			_check(not pet.trail.is_empty() and explorer._can_stand(pet.position),"脚印落点 "+tag)
			motifs[pet.variant.theme] = true
			pet.animate(explorer,.25)
			await process_frame
			lead.rare = false
			explorer.set_companion(lead,true)
			_check(pet.variant.is_empty() and pet.tex==base,"同族同阶切回 "+tag)
			forms += 1
	explorer.set_companion(lead,false)
	_check(not pet.visible and pet.trail.is_empty(),"隐藏跟随")


func _reward() -> void:
	var hunt := Hunt.new()
	for i in 19: hunt.record({"id":Catalog.ORDER[i],"rare":true})
	explorer.set_hunt(hunt)
	_check(not explorer._mantle.visible,"未满 20 族")
	hunt.record({"id":Catalog.ORDER[19],"rare":true})
	for hero in ["a1","c2"]:
		explorer.start(hero)
		explorer.set_active(false)
		explorer.set_hunt(hunt)
		_check(explorer._mantle.visible,"星潮旅装 "+hero)
		for facing in 4:
			for step in 4:
				explorer._sprite.frame_coords = Vector2i(step,facing)
				await process_frame
				if screen and step==0: await _click_frame(explorer.player.position,"mantle_%s_%d"%[hero,facing])
				_check(explorer._sprite.frame_coords==Vector2i(step,facing),"不改变角色帧")
	explorer.set_hunt(Hunt.new())
	_check(not explorer._mantle.visible,"换普通存档移除装饰")


func _sky_flight(field: SkyWorld, event: Hunt, id: String) -> void:
	# 异动个体仍在原巢。实走风道时伙伴必须回放先前的脚印，降落后不得改变珍稀阶段或重抽异动。
	var pet = explorer.companion
	var rift := field.terrain.rift
	var offset := SkyWorld.Terrain.WIDTH+48.0
	explorer.player.position=rift-Vector2(offset,0)
	explorer.set_companion({"id":id,"stage":2,"rare":true},true,true)
	var safe:=true
	var both:=false
	var passed:=false
	var tex: Texture2D = pet.tex
	for i in 110:
		explorer._advance(Vector2.RIGHT,1.0/60)
		pet.animate(explorer,1.0/60)
		field.advance(1.0/60,explorer.player.position,false)
		explorer.set_hunt(event)
		var feet:=explorer.player.position
		if not explorer._can_stand(feet) or not explorer._can_stand(pet.position): safe=false
		if pet.position.x>=feet.x or absf(pet.position.y-feet.y)>.01: safe=false
		if explorer._glider.visible and field.gliding(pet.position): both=true
		if feet.x>rift.x+offset+12:
			passed=true
			break
	explorer._advance(Vector2.ZERO,1.0/60)
	_check(safe and both and passed and not explorer._glider.visible and not field.gliding(pet.position),id+" 滑翔脚印与落地")
	_check(pet.visible and pet.variant.id==id and pet.variant.stage==2 and pet.tex==tex,id+" 跟随保持珍稀终形")
	_check(field._rare.visible.has(id) and field._rare.visible[id].event and field._rare.visible[id].stage==0
		and event.is_event(field.zone,id) and field.is_present(id),id+" 异动保持珍稀初形")
	_check(field.advance(.01,field.positions[id],true)==id,id+" 异动接触")
	sky_flights[id]=true


func _fields() -> void:
	for zone: String in Outdoor+SKY_FIELDS+AMBER_FIELDS:
		var hunt := Hunt.new()
		explorer.visit_zone(zone,Vector2.ZERO,{},true)
		var field = explorer.town
		var ids := Habitats.members(zone)
		_check(ids.size()==field.positions.size(),"栖息地数量 "+zone)
		if zone in SKY_FIELDS:
			_check(field is SkyWorld and field.positions.keys()==SkyWorld.Layout.NESTS[zone].keys(),zone+" 浮岛地图与全部投放")
		if zone in AMBER_FIELDS:
			_check(field is Amber and field.positions.keys()==Amber.Layout.NESTS[zone].keys(),zone+" 沙海地图与全部投放")
		for id: String in ids: hunt._live[zone+"/"+id] = true
		explorer.player.position = Vector2(-300,-300)
		explorer.set_hunt(hunt)
		_check(hunt.seen.is_empty(),"不远程发现 "+zone)
		for id: String in ids:
			sites += 1
			var key := zone+"/"+id
			var sleeping := Habitats.trace_in(id,zone)
			var nest: Vector2 = field._nests[id]
			if zone in SKY_FIELDS:
				_check((id.begins_with("sky") or id in SKY_BUDS) and not sky_sites.has(id) and Habitats.zones(id)==[zone] and not sleeping,key+" 单地明雷")
				_check(field.area_at(nest)==Habitats.spot(id) and explorer._can_stand(nest),key+" 可达实巢")
				sky_sites[id]=true
			if zone in AMBER_FIELDS:
				_check(id.begins_with("sun") and id not in Habitats.TALES and not amber_sites.has(id) and Habitats.zones(id)==[zone] and not sleeping,key+" 单地明雷")
				_check(field.area_at(nest)==Habitats.spot(id) and explorer._can_stand(nest),key+" 沙海实巢")
				amber_sites[id]=true
			var feet := _stand(nest,73)
			field._traces.reset(field)
			explorer.player.position = feet
			hunt._noticed.erase(key)
			hunt.seen.erase(id)
			hunt.event = {"zone":zone,"id":id}
			field._rare.visible.erase(id)
			explorer.set_hunt(hunt)
			if sleeping:
				traces += 1
				_check(not field._rare.visible.has(id),"静观前无标识 "+key)
				field.advance(.98,feet,false)
				_check(not hunt.seen.has(id) and not field.is_present(id),"进度未满 "+key)
				field.advance(.03,feet,false)
			_check(hunt.seen.has(id) and field.is_present(id),"发现 "+key)
			_check(field._rare.visible.has(id),"外观 "+key)
			if field._rare.visible.has(id):
				var card: Dictionary = field._rare.visible[id]
				_check(card.stage==0 and card.event and card.spotted>=0,"初形与生态特效 "+key)
			field.queue_redraw()
			await process_frame
			_check(hunt.discovery!="","初次靠近提示 "+key)
			hunt.discovery = ""
			explorer.set_hunt(hunt)
			_check(hunt.discovery=="","发现不重复 "+key)
			field.hidden_for[id] = 1.0
			hunt.resolve(zone,id,"won",true,{},{})
			explorer.set_hunt(hunt)
			_check(not field._rare.visible.has(id) and key not in hunt._live,"击败后冷却期间不生成 "+key)
			field.advance(1.1,feet,false)
			_check(not field.is_present(id) and key not in hunt._live,"站在巢旁不刷新 "+key)
			hunt._live[key] = false
			explorer.player.position = Vector2(-300,-300)
			field.advance(.1,explorer.player.position,false)
			explorer.set_hunt(hunt)
			_check(not field.hidden_for.has(id) and not field._rare.visible.has(id),"刷新成普通个体 "+key)
			if zone in SKY_FIELDS:
				_check(field.is_present(id) and not hunt.is_rare(zone,id) and field.advance(.01,field.positions[id],true)==id,key+" 普通明雷可接触")
		# 事件进场检查使用独立结果集，避免相邻个体也被强制为珍稀。
		var showcase := ["ember","tide","ex26","ex50","ex42","ex03","ex34","ex46"]
		showcase.append_array(Bay.Ecology.PLAN.keys())
		if zone in SKY_FIELDS or zone in AMBER_FIELDS: showcase.append_array(ids)
		for id: String in showcase:
			if Habitats.zone(id)!=zone: continue
			var event := Hunt.new()
			for each in ids: event._live[zone+"/"+each] = false
			event.start_event(id)
			var nest: Vector2 = field._nests[id]
			explorer.player.position = _stand(nest,147)
			field._traces.reset(field)
			explorer.set_hunt(event)
			field.advance(.55,explorer.player.position,false)
			field.advance(.55,explorer.player.position,false)
			explorer.set_hunt(event)
			_check(field._rare.visible.has(id),"事件接入 "+id)
			explorer.set_companion({"id":id,"stage":Forms.count_for(id)-1,"rare":true},true,true)
			explorer.companion.animate(explorer,.6)
			if zone in Bay.Layout.NAMES:
				for level in 3:
					var feet: Vector2 = field.set_tide(level,explorer.player.position)
					_check(feet==explorer.player.position,"常驻陆地 "+zone)
					_check(explorer._can_stand(explorer.companion.position),"跟随落点 "+zone)
					field.advance(.07,feet,false)
					explorer.set_hunt(event)
					_check(field.is_present(id) and field._rare.visible[id].event,"换潮保留异动 "+id)
					_check(field.advance(.01,field.positions[id],true)==id,"异动接触 "+id)
			await _click_frame(nest+Vector2(49,-14),"field_"+id)
			if zone in AMBER_FIELDS: _check(field.advance(.01,field.positions[id],true)==id,"沙海异动接触 "+id)
			if zone in SKY_FIELDS: _sky_flight(field,event,id)
			explorer.set_companion({},false)


func _rooms() -> void:
	for zone: String in ["grotto","grove"]:
		var world := Room.new()
		world.setup(zone)
		explorer.enter_room(world,zone)
		var props := Life.new()
		props.name = "RoomLife"
		world.add_child(props)
		var trip := {"cooldowns":{},"marks":{}}
		props.setup(zone,world.points(),trip)
		props.set_process(false)
		var hunt := Hunt.new()
		for id in Habitats.members(zone): hunt._live[zone+"/"+id] = true
		hunt._live[zone+"/"+Jobs.RARE[zone]] = true
		for key: String in props.pins:
			if key!="secret" and not key.begins_with("wild_"): continue
			var id: String = Jobs.RARE[zone] if key=="secret" else key.trim_prefix("wild_")
			if key=="secret": secrets += 1
			else: sites += 1
			var at: Vector2 = props.pins[key]
			explorer.player.position = _stand(at,145)
			hunt.event = {"zone":zone,"id":id}
			explorer.set_hunt(hunt)
			_check(hunt.seen.has(id) and props._rare.visible.has(id),"隐区观测 "+id)
			_check(props.label(key).begins_with("珍稀"),"隐区交互提示 "+id)
			_check(props._rare.visible[id].event and props._rare.visible[id].stage==0,"隐区特效 "+id)
			props.clock += .56
			props._update_positions()
			props.queue_redraw()
			await _click_frame(at,"hidden_"+id)
			if key=="secret": trip.marks[zone+"_wild"] = true
			else: trip.cooldowns[id] = 20.0
			hunt.resolve(zone,id,"caught",true,trip.marks,{})
			explorer.set_hunt(hunt)
			_check(not props.offered(key) and not props._rare.visible.has(id) and not hunt._live.has(zone+"/"+id),"隐区捕获消失 "+id)
		explorer.visit_zone("town",Vector2.ZERO,{},false)
		world.queue_free()


func _ridges() -> void:
	for zone: String in Ridge.IDS:
		var hunt := Hunt.new()
		var id: String = Ridge.PICKS[zone]
		hunt._live[zone+"/"+id] = true
		var team := Team.new()
		team.zone = zone
		explorer.visit_zone(zone,Vector2.ZERO,{},true)
		var survey := Survey.new()
		survey.name = "RustSurvey"
		explorer.town.add_child(survey)
		survey.prepare(team,explorer.town,explorer.player)
		explorer.set_hunt(hunt)
		explorer.player.position = Vector2(-500,-500)
		survey.tick(.35,1.0)
		_check(survey._rare.visible.is_empty() and hunt.seen.is_empty(),"山脊足迹未近身 "+zone)
		explorer.player.position = _stand(survey.at,119)
		survey.tick(.12,1.12)
		_check(not hunt.seen.has(id),"山脊足迹未完全现身 "+zone)
		survey.tick(.3,1.42)
		_check(hunt.seen.has(id) and survey._rare.visible[id].stage==0,"群山发现 "+zone)
		await _click_frame(survey.at,"ridge_"+zone)
		team.marks[Ridge.flag(zone,"wild")] = true
		hunt.resolve(zone,id,"won",true,team.marks,{})
		survey.prepare(team,explorer.town,explorer.player)
		explorer.set_hunt(hunt)
		survey.tick(.5,1.92)
		_check(survey.wild=="" and not hunt._live.has(zone+"/"+id),"群山不会二次生成 "+zone)
		peaks += 1


func _run() -> void:
	screen = "--screen" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	root.add_child(explorer)
	explorer.start("a1")
	explorer.set_active(false)
	await _leaders()
	await _reward()
	await _fields()
	await _rooms()
	await _ridges()
	_check(forms==344 and amber_forms==54 and sky_forms==60 and bloom_forms==36 and forms-sky_forms-bloom_forms-amber_forms==194 and motifs.size()==10,"阶段与主题")
	_check(sky_sites.size()==26 and sky_sites.has_all(SKY_BUDS) and sky_flights.size()==26 and sky_flights.has_all(sky_sites.keys()),"天空 26 族异动与跟随")
	_check(sites==141 and amber_sites.size()==14 and sites-amber_sites.size()-sky_sites.size()==101 and traces==21 and secrets==2 and peaks==8,"全部地图入口")
	explorer.free()
	await process_frame
	print("P19_02 checks=%d errors=%d stages=%d themes=%d sites=%d traces=%d secrets=%d peaks=%d screens=%d"%[
		checks,errors,forms,motifs.size(),sites,traces,secrets,peaks,photos])
	quit(1 if errors else 0)
