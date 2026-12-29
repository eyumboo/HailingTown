extends SceneTree
## 只读完整图册。默认验证轨迹与绘制，隐藏窗口下可另加 -- --screen 核对展览馆实际帧。
const Walk := preload("res://world/rare_walk.gd")
const Trail := preload("res://world/rare_trail.gd")
const Catalog := preload("res://art/rare/catalog.gd")
const Fixtures := preload("res://world/alcove.gd")
const Explorer := preload("res://core/explorer.gd")
const Habitats := preload("res://core/habitats.gd")
const Forms := preload("res://core/forms.gd")
const Bay := preload("res://world/bay/land.gd")
const SkyWorld := preload("res://world/sky/land.gd")
const Amber := preload("res://world/amber/land.gd")
const FAMILIES := 120
const STAGES := 344
const STAGE := Rect2(32,92,896,504)
const STEPS := 192

var maps := {}
var cameras := {}
var styles := {}
var heroes := {}
var habitats := {}
var forms := 0
var ready_count := 0
var poses := 0
var errors := 0
var checks := 0
var draws := 0
var deck := []
var panel := Control.new()
var portraits := []
var rare_pixels: Image


func _initialize() -> void:
	call_deferred("_run")


func _expect(ok: bool, what: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors<20: push_error("P18_02 "+what)


func _map(zone: String):
	if maps.has(zone): return maps[zone]
	var world
	if zone in ["grotto","grove"]:
		world = Fixtures.new()
		world.setup(zone)
	elif zone in Bay.Layout.NAMES:
		world = Bay.new(zone)
	elif zone in SkyWorld.Layout.NAMES:
		world = SkyWorld.new(zone)
	elif zone in Amber.Layout.NAMES:
		world = Amber.new(zone)
	else:
		world = load("res://world/"+zone+".gd").new()
	maps[zone] = world
	return world


func _clear(world, p: Vector2) -> bool:
	for step in Explorer.FOOTPRINT:
		if not world.can_walk(p+step): return false
	return true


func _bounds(at: Vector2, tilt: float, extent: Vector2) -> Rect2:
	return Transform2D(tilt,at.round())*Rect2(-extent*Vector2(.5,1),extent)


func _standing_clear(q: Dictionary, form: Dictionary, hero: Rect2, pet: Rect2) -> bool:
	# 48 像素主角帧包含透明边。只在两个包围框相交时按两倍镜头逐像素核对实际轮廓。
	var overlap := hero.intersection(pet)
	if not overlap.has_area(): return true
	var sprite: Image = portraits[q.hero]
	if rare_pixels==null: rare_pixels = form.rare.get_image()
	var corner := Vector2i(q.pair.frame,q.pair.facing)*48
	var foot: Vector2 = (q.pair.pet-Vector2(0,q.pair.lift)).round()
	var flip := -1. if q.pair.right==form.left else 1.
	for y in range(floori(overlap.position.y*2),ceili(overlap.end.y*2)):
		for x in range(floori(overlap.position.x*2),ceili(overlap.end.x*2)):
			var p := Vector2(x+.5,y+.5)*.5
			if not hero.has_point(p) or sprite.get_pixelv(corner+Vector2i(p-hero.position)).a<.1: continue
			var local: Vector2 = (p-foot).rotated(-q.pair.tilt)
			var uv: Vector2 = local*Vector2(flip,1)/q.pet_size+Vector2(.5,1.)
			if not Rect2(0,0,1,1).has_point(uv): continue
			if rare_pixels.get_pixelv(Vector2i(uv*Vector2(rare_pixels.get_size()))).a>.1: return false
	return true


func _layout(q: Dictionary, form: Dictionary) -> bool:
	var view := Walk._view(q,STAGE.size)
	if not Rect2(Vector2.ZERO,Walk.MAP).encloses(view): return false
	cameras[view.size] = true
	var area := view.grow_individual(0,0,0,-23*view.size.y/252.)
	var hero := Rect2(q.pair.leader.round()-Vector2(24,46),Vector2(48,48))
	var pet := _bounds(q.pair.pet-Vector2(0,q.pair.lift),q.pair.tilt,q.pet_size)
	var field := _bounds(q.wild.feet-Vector2(0,q.wild.lift),q.wild.tilt,q.wild_size)
	if not area.encloses(hero) or not area.encloses(pet) or not area.encloses(field): return false
	if not area.has_point(q.pair.pet-Vector2(0,q.pair.lift+q.pet_size.y+13)): return false
	if field.intersects(hero) or field.intersects(pet): return false
	if q.pair.pace<.001 and not _standing_clear(q,form,hero,pet): return false
	return true


func _inspect(form: Dictionary) -> void:
	rare_pixels = null
	var k := "%s_%s"%[form.id,form.stage]
	var zone := Habitats.zone(form.id)
	var world = _map(zone)
	var q0 := Trail.sample(form,0)
	var texture: Texture2D = form.rare
	var size := texture.get_size()
	var h := minf(51,Trail.Companion.SIZES.get(form.id,29)+7*form.stage)
	var w: float = 43+form.stage*9
	if zone in Bay.Layout.NAMES or zone in SkyWorld.Layout.NAMES or form.id.begins_with("sun"):
		_expect(q0.wild_size==(size*minf(40.0/size.y,53.0/size.x)).round(),k+" 遗湾、浮岛与沙海版本野外尺寸")
	else:
		var wild_h: int = Trail.Hidden.SITES[form.id][1] if form.id in Trail.Hidden.SITES else Trail.Field.SIZES[form.id]
		_expect(q0.wild_size==(size*wild_h/size.y).round(),k+" 野外尺寸")
	_expect(q0.wild.activity==Trail.Habits.RHYTHM[form.id][3],k+" 停留习性")
	_expect(q0.pet_size==(size*minf(w/size.x,h/size.y)).round(),k+" 同行尺寸")
	_expect(q0.zone==zone and q0.spot==Habitats.spot(form.id),k+" 栖息环境")
	if zone in SkyWorld.Layout.NAMES or form.id.begins_with("sun"):
		if form.id in Habitats.TALES:
			_expect(q0.origin.is_finite() and form.id not in Habitats.members(zone),k+" 仅列传演示")
		else:
			_expect(q0.origin==world.positions.get(form.id) and Habitats.zones(form.id)==[zone],k+" 唯一真实巢位")
		var normal: AtlasTexture = SkyWorld.Atlas.texture(form.id,form.stage)
		var rare: AtlasTexture = SkyWorld.Atlas.texture(form.id,form.stage,true)
		_expect(normal!=null and rare!=null and form.normal==normal and texture==rare
			and normal.region.has_area() and rare.region.has_area() and not normal.region.intersects(rare.region)
			and form.left==SkyWorld.Atlas.left(form.id,form.stage,true),k+" 普通与珍稀独立切片及朝向")
	_expect(q0==Trail.sample(form,Walk.CYCLE) and q0==Trail.sample(form,-Walk.CYCLE),k+" 复播一致")
	_expect(Trail.sample(form,1.371)==Trail.sample(form,1.371),k+" 暂停保持")
	if form.id=="ex42": _expect(q0.mode==("crawl" if form.stage==0 else "fly"),"绒虫羽化")
	var clear_path := true
	var clear_wild := true
	var in_bounds := true
	var valid_gap := true
	var speed_limit := true
	var follower_turns := 0
	var wild_turns := 0
	var facings := {}
	var reach := 0.
	var pet_reach := 0.
	var prev := q0
	for i in range(1,STEPS+1):
		var t := Walk.CYCLE*i/STEPS
		var q := Trail.sample(form,t)
		var lead: Vector2 = q.pair.leader
		var pet: Vector2 = q.pair.pet
		var at: Vector2 = q.wild.feet
		poses += 1
		facings[q.pair.facing] = true
		if not _clear(world,lead) or not _clear(world,pet): clear_path = false
		if world.can_walk(at)==(zone=="grotto"): clear_wild = false
		if zone in SkyWorld.Layout.NAMES:
			if not _clear(world,at) or world.gliding(at): clear_wild=false
			if world.gliding(lead) or world.gliding(pet): clear_path=false
		if not _layout(q,form): in_bounds = false
		var dist := lead.distance_to(pet)
		if dist<32 or dist>q.gap+.01 or pet.distance_to(q.base+Trail._track(q.pair.distance-q.gap))>.01: valid_gap = false
		var max_step := Explorer.MOVE_SPEED*Walk.CYCLE/STEPS+.02
		if lead.distance_to(prev.pair.leader)>max_step or pet.distance_to(prev.pair.pet)>max_step: speed_limit = false
		if at.distance_to(prev.wild.feet)>max_step: speed_limit = false
		if q.pair.right!=prev.pair.right: follower_turns += 1
		if q.wild.right!=prev.wild.right: wild_turns += 1
		reach = maxf(reach,at.distance_to(q0.wild.feet))
		pet_reach = maxf(pet_reach,pet.distance_to(q0.pair.pet))
		prev = q
	_expect(clear_path,k+" 脚底九点碰撞")
	_expect(clear_wild,k+" 栖息地边界或洞穴水域")
	_expect(in_bounds,k+" 镜头、标牌或静站遮挡")
	_expect(valid_gap,k+" 保持实际跟随距离")
	_expect(speed_limit,k+" 折返或循环跳帧")
	_expect(follower_turns==2 and facings.size()==4 and pet_reach>80,k+" 主角四向与随行转身")
	_expect(reach>8 and wild_turns==(0 if q0.mode=="bell" else 2),k+" 野外转身")
	var end := Trail.sample(form,Walk.CYCLE-.0001)
	_expect(end.pair.right==q0.pair.right and end.wild.right==q0.wild.right and end.wild.feet.distance_to(q0.wild.feet)<.02,k+" 接缝")
	heroes[q0.hero] = true
	styles[q0.mode] = true
	habitats[q0.spot] = true


func _paint() -> void:
	for form in deck:
		var before: Dictionary = form.duplicate()
		var old := [panel.position,panel.size,panel.scale,panel.rotation,panel.modulate,panel.texture_filter,panel.get_child_count()]
		for t in [0.,1.29,2.75,3.2,5.09,Walk.CYCLE]:
			Walk.draw(panel,STAGE,form,t)
			draws += 1
		Walk.draw(panel,Rect2(78,91,480,270),form,173.3)
		draws += 1
		_expect(form==before,"只读形态 "+form.id)
		_expect(old==[panel.position,panel.size,panel.scale,panel.rotation,panel.modulate,panel.texture_filter,panel.get_child_count()],"不改画布 "+form.id)
	deck.clear()


func _run() -> void:
	if "--screen" in OS.get_cmdline_user_args():
		panel.free()
		if DisplayServer.get_name()=="headless":
			push_error("展览馆帧比对需要隐藏图形窗口")
			quit(1)
			return
		await _screen()
		return
	for sheet in Walk.HEROES: portraits.append(sheet.get_image())
	panel.size = Vector2(1280,720)
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	panel.draw.connect(_paint)
	root.add_child(panel)
	var families := Catalog.ids()
	_expect(families.size()==FAMILIES and Habitats.IDS.size()==FAMILIES and Habitats.IDS.all(func(key): return key in families),"全家族")
	var sky_forms:=0
	var bloom_forms:=0
	var amber_forms:=0
	for id in families:
		var n := Forms.count_for(id)
		if id.begins_with("sky"):
			_expect(n==3 and Habitats.zone(id) in SkyWorld.Layout.NAMES,id+" 三阶段浮岛家族")
			sky_forms+=n
		if id.begins_with("bud"):
			_expect(n==3 and Habitats.zones(id).size()==1,id+" 腹地新族")
			bloom_forms+=n
		if id.begins_with("sun"): amber_forms+=n
		if id in ["sun15","sun16","sun18","sun19"]:
			_expect(n==(1 if id in ["sun16","sun18"] else 2) and Forms.threshold(id,0)==0 and Forms.crystal_level(id,0)==0,id+" 无等级进化")
		else:
			_expect(n in [2,3] and Forms.threshold(id,0)==10 and Forms.crystal_level(id,0)==8,id+" 首次进化")
		_expect(Forms.threshold(id,1)==(20 if n==3 else 0) and Forms.crystal_level(id,1)==(18 if n==3 else 0),id+" 后续进化")
		for i in n:
			var form := Catalog.get_form(id,i)
			if form.is_empty() or not form.get("rare") is Texture2D:
				_expect(false,"%s_%d 缺少图册数据"%[id,i])
				continue
			_expect(form.id==id and form.stage==i and form.count==n,"图册阶段 "+id)
			forms += 1
			ready_count += int(form.ready)
			_inspect(form)
			deck.append(form)
		panel.queue_redraw()
		await process_frame
		await process_frame
		_expect(deck.is_empty(),"实际 draw "+id)
	_expect(maps.size()==27 and maps.has_all(Habitats.ZONES.keys()) and heroes.size()==2 and styles.size()>=8,"地区、主角、行为覆盖")
	_expect(forms==STAGES and sky_forms==60 and bloom_forms==36 and amber_forms==54 and forms-sky_forms-bloom_forms-amber_forms==194 and draws==STAGES*7,"全阶段渲染")
	_expect(ready_count==STAGES and poses==STAGES*STEPS,"正式图和所有采样帧就绪")
	_expect(cameras.size()==1 and cameras.has(Vector2(448,252)),"所有阶段使用实际两倍镜头")
	for m in maps.values(): m.free()
	panel.queue_free()
	await process_frame
	print("families=",families.size()," forms=",forms," ready=",ready_count," maps=",maps.size()," sites=",habitats.size()," modes=",styles.size()," heroes=",heroes.size())
	print("views=",cameras.keys()," samples=",poses," draws=",draws)
	print("P18_02 checks=",checks," errors=",errors)
	quit(1 if errors else 0)


func _press(room, code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	room.handle(e)


func _frame() -> PackedByteArray:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_region(Rect2i(STAGE)).get_data()


func _screen() -> void:
	root.set_meta("rare_review_file","")
	var room = load("res://ui/rare_room.gd").new()
	root.add_child(room)
	room.set_process(false)
	room.open_preview("map")
	var prev := PackedByteArray()
	var families := Catalog.ids()
	for i in families.size():
		var id: String = families[i]
		room.select_family(i,0)
		for stage in Forms.count_for(id):
			var key := "%s_%d"%[id,stage]
			if stage>0: _press(room,KEY_RIGHT)
			_expect(room.form.id==id and room.form.stage==stage and room.form.ready and room.action=="map",key+" 阶段")
			var pose := await _frame()
			_expect(not pose.is_empty() and pose!=prev,key+" 换图")
			prev = pose
			room._process(1.28)
			var moving := await _frame()
			_expect(pose!=moving,key+" 移动")
			_press(room,KEY_SPACE)
			room._process(.15)
			_expect(moving==await _frame() and not room.playing,key+" 暂停")
			_press(room,KEY_R)
			_expect(pose==await _frame() and room.playing,key+" 重播")
			room._process(Walk.CYCLE)
			_expect(pose==await _frame(),key+" 完整循环")
			forms += 1
	_press(room,KEY_ESCAPE)
	_expect(room.mode=="compare" and not room.playing,"返回")
	_expect(families.size()==FAMILIES and forms==STAGES,"实帧全家族全阶段")
	print("P18_02_GPU families=",families.size()," forms=",forms," checks=",checks," errors=",errors)
	quit(1 if errors or forms!=STAGES else 0)

