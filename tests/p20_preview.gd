extends "p20_trip.gd"
## 演示按站点切镜，实际位移、战斗动作与潮路变化均由游戏渲染。
func _run()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_key(KEY_2)
	_key(KEY_ENTER)
	var ex=ui.explorer
	ex.set_physics_process(false)
	_key(KEY_F2)
	_key(KEY_0)
	ui.message_time=0
	_key(KEY_K)
	await _shot("sail",40)
	_key(KEY_2)
	await _shot("",26)
	_key(KEY_ESCAPE)
	ui.grace=6
	await _walk(Vector2.RIGHT,73)
	_key(KEY_Z)
	await _walk(Vector2.RIGHT,33)
	_key(KEY_Z)
	ui.journey.tide_phase=3
	_at("flats",L.SITES.flats.valve)
	await _shot("",20)
	_key(KEY_ENTER)
	await _shot("",32)
	_stand(L.ANCHOR.flats)
	ui.grace=4
	await _walk(Vector2.DOWN,45)
	_key(KEY_ENTER)
	await _shot("",29)
	_at("mangrove",L.SPAWN.mangrove)
	await _walk(Vector2.RIGHT,56)
	_at("coral",L.SPAWN.coral)
	await _walk(Vector2.RIGHT,51)
	_at("belfry",L.SITES.belfry.seal)
	_key(KEY_ENTER)
	await _walk(Vector2.RIGHT,46)
	_at("arcade",L.SPAWN.arcade)
	await _walk(Vector2(1,-1),51)
	_key(KEY_F2)
	_key(KEY_0)
	_at("sanctum",L.SITES.sanctum.boss+Vector2(0,96))
	await _walk(Vector2.UP,17)
	await _shot("temple",32)
	_key(KEY_ENTER)
	await _shot("card",47)
	_key(KEY_ENTER)
	var d=ui.duel
	_check(d!=null,"挑战灯母")
	if d==null:
		quit(1)
		return
	d.set_process(false)
	await _shot("",62)
	var intro:=false
	var drama:=false
	for i in 1800:
		if d.runner.phase=="result": break
		if d.runner.phase=="replace":
			d._choose_party(d.runner._duel.auto_reserve())
		if d.runner.phase=="choice" and d.intro_left<=0:
			if not intro:
				intro=true
				_key(KEY_W)
				await _shot("",23)
				_key(KEY_4)
			else:
				d.runner.submit_auto()
				d._sync()
		if d.runner.phase=="action" and d.runner.event.side==1 and not drama:
			drama=true
			await _shot("",39)
		if frames<814: await _shot("")
		else:
			if d.runner.phase=="choice": break
			d._process(.08)
	await _shot("",22)
	print("P20_PREVIEW frames=",frames," errors=",errors)
	quit(1 if errors else 0)


func _walk(dir:Vector2,ticks:int)->void:
	ui.grace=7
	for i in ticks:
		ui.explorer._advance(dir,DT)
		await _shot("")
	ui.explorer._advance(Vector2.ZERO,DT)


func _at(zone:String,pos:Vector2)->void:
	ui._go(zone,pos)
	ui.grace=7
	ui.message_time=0
