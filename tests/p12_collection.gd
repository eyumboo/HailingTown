extends SceneTree
## 给定可复现的捕获随机种子。传送到各栖息地后，用真实地图、接触判定、战斗输入和存读档。
const Regions = preload("res://core/habitats.gd")
const Journey = preload("res://core/journey.gd")
const Growth = preload("res://battle/growth.gd")
const Jobs = preload("res://core/commissions.gd")
const Forms = preload("res://core/forms.gd")
const SkyMap = preload("res://world/sky/layout.gd")
const Bay = preload("res://world/bay/layout.gd")
const SandMap = preload("res://world/amber/layout.gd")
const Legends = preload("res://core/legends.gd")
const BANK := {
	"ex40":Vector2(768,489), "ex43":Vector2(388,482), "ex44":Vector2(1169,494), "ex45":Vector2(1018,623),
	"ex23":Vector2(525,663), "ex24":Vector2(432,448), "ex27":Vector2(1048,719), "ex36":Vector2(831,475),
}
var ui
var t
var ex
var checks:=0
var errors:=0
var caught:=0


func _initialize() -> void:
	seed(251209)
	root.set_meta("journey_file","user://collect-%s-%s.json"%[OS.get_process_id(),Time.get_ticks_usec()])
	root.set_meta("review_file","")
	_run.call_deferred()


func _check(ok:bool,note:String) -> bool:
	checks+=1
	if not ok:
		push_error(note)
		errors+=1
	return ok


func _key(code:Key) -> void:
	for pressed in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.pressed=pressed
		root.push_input(event,true)


func _wait() -> void:
	for tick in 500:
		if ui.duel.runner.phase in ["choice","result"]: return
		if ui.duel.runner.phase=="replace": _key(KEY_ENTER)
		ui.duel._process(.1)
	_check(false,"行动超时")


func _catch(id:String) -> void:
	t.heal()
	if ui.life.room=="":
		var land=ex.town
		if not _check(land.positions.has(id),id+" 无栖息地"): return
		var origin:Vector2
		if t.zone in SkyMap.NESTS: origin=SkyMap.NESTS[t.zone][id]
		elif t.zone in Bay.NESTS: origin=Bay.NESTS[t.zone][id]
		elif t.zone in SandMap.NESTS: origin=SandMap.NESTS[t.zone][id]
		else: origin=land.NESTS[id]
		_check(ex._can_stand(origin),id+" 不可达")
		if Regions.trace_in(id,t.zone):
			ex.player.position=origin
			for i in 70: land.advance(1.0/60,origin,false)
		if not _check(land.is_present(id),id+" 未现身"): return
		ex.player.position=land.positions[id]
		ui.grace=0
		ui._process(.001)
	else:
		ex.player.position=BANK[id]
		_check(ex._can_stand(ex.player.position),id+" 岸边")
		ui._process(.1)
		_check(t.seen.has(id),id+" 在隐藏区见过")
		_key(KEY_ENTER)
	if not _check(ui.duel!=null and ui.mode==ui.Mode.DUEL,id+" 未遇敌"): return
	ui.duel.set_process(false)
	_wait()
	var before:int=t.party.size()+t.storage.size()
	var foe:Dictionary=ui.duel.state.teams[1][0]
	_check(foe.id==id and foe.get("stage",0)==0 and foe.name==Forms.title(id,0),id+" 初形")
	_check(ui.duel.state.wild and ui.duel.runner.phase=="choice",id+" 野生回合")
	var probe:=RandomNumberGenerator.new()
	for n in 100:
		probe.seed=n
		if probe.randi_range(1,100)<=ui.duel.state.chance:
			ui.duel.runner._duel.rng.seed=n
			break
	_key(KEY_C)
	_wait()
	ui.duel._process(2.0)
	_check(ui.duel.state.outcome=="caught",id+" 捕获")
	_check(t.party.size()+t.storage.size()==before+1 and t.party.size()<=6,id+" 入队或入仓")
	var member:Dictionary=t.storage.back() if not t.storage.is_empty() else t.party.back()
	_check(member.id==id and not member.get("loan",false) and t.collection().has(id),id+" 正式成员")
	_check(Growth.valid_moves(member,member.moves) and t.cooldowns.has(id),id+" 配招与刷新")
	if not ui.life.room.is_empty():
		_check(not t.marks.has(ui.life.room+"_wild") and not ui.life.props.offered("wild_"+id),id+" 不消耗旧奇遇")
	_key(KEY_ENTER)
	for step in 12:
		if ui.comic==null: break
		_key(KEY_ENTER)
		if ui.comic!=null: ui.comic._process(.5)
	_check(ui.mode==ui.Mode.WALK,id+" 返回")
	caught+=1


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_key(KEY_2)
	_key(KEY_ENTER)
	ex=ui.explorer
	ex.set_physics_process(false)
	t=ui.journey
	_check(t.collection().is_empty() and t.party.size()==2,"借用与野生分开")
	var arrivals := {"meadow":Vector2(130,440),"shore":Vector2(184,512),"forest":Vector2(184,474),"magnet":Vector2(184,512),"rail":Vector2(184,512)}
	arrivals.merge(Bay.SPAWN)
	arrivals.merge(SkyMap.SPAWN)
	arrivals.merge(SandMap.SPAWN)
	# 114 族在实际栖息点接触，6 族走列传结算。
	var regions := Regions.ZONES.keys().filter(func(z): return z not in SandMap.NAMES and not Regions.members(z).is_empty() and z not in Bay.NAMES and z not in SkyMap.NAMES)
	regions.append_array(Regions.ZONES.keys().filter(func(z): return z in Bay.NAMES))
	regions.append_array(Regions.ZONES.keys().filter(func(z): return z in SkyMap.NAMES))
	regions.append_array(Regions.ZONES.keys().filter(func(z): return z in SandMap.NAMES))
	for region in regions:
		var parent:String=Regions.PARENT.get(region,region)
		ui._go(parent,arrivals[parent])
		if region in Regions.PARENT:
			t.marks.rune3=true
			ui.life.enter_room(ui,region)
		for id in Regions.members(region):
			if region!=Regions.zone(id): continue
			_catch(id)
			await process_frame
			if errors>0: break
		print("P12 ",region," caught=",caught)
		if errors>0: break
		if region in Regions.PARENT:
			ui.life.in_room(ui,33.0)
			ex.player.position=Vector2(768,880)
			ui.life.in_room(ui,.1)
			for id in Regions.members(region):
				_check(ui.life.props.offered("wild_"+id),id+" 隐藏区可再遇")
			_key(KEY_ESCAPE)
	_check(caught==114 and t.collection().size()==114 and t.storage.size()==110 and not t.marks.has("catalog_120"),"全野生图鉴及自动入仓")
	for id in Regions.TALES:
		_check(not t.collection().has(id) and id not in Regions.members(Regions.zone(id)),id+" 未在野外获得")
		t.travel_to(Legends.row(t,id).zone)
		_check(not Legends.resolve(t,id,id).is_empty() and Legends.joined(t,id) and t.storage.back().id==id,id+" 列传结伴入仓")
	_check(t.collection().size()==120 and t.storage.size()==116 and not Jobs.sync_rewards(t).is_empty(),"全图鉴与最后一档奖励")
	_check(t.party[0].loan and t.party[1].loan and not t.marks.has("adopted"),"野捕未替代借用")
	for k in Jobs.MILESTONES: _check(t.marks.has("catalog_"+str(k)),"里程碑 "+str(k))
	_check(Jobs.sync_rewards(t).is_empty(),"不重复发奖")
	ui._save()
	var read:=Journey.new()
	read.restore(t.file_path)
	_check(read.loaded and read.collection().size()==120 and read.seen.size()==120,"全图鉴重读")
	_check(read.coins==t.coins,"货币重读")
	_check(read.marks==t.marks,"委托重读")
	_check(read.cooldowns.size()==t.cooldowns.size(),"刷新数量 %s vs %s"%[read.cooldowns,t.cooldowns])
	for id in t.cooldowns:
		_check(is_equal_approx(read.cooldowns.get(id,-1.0),t.cooldowns[id]),"刷新时间 %s %s %s"%[id,read.cooldowns,t.cooldowns])
	print("P12_COLLECTION checks=",checks," errors=",errors," caught=",caught)
	quit(1 if errors else 0)
