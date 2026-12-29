extends "p21_trip.gd"
## 临时旅行里分区取景。镜头切换时重设站位，移动、滑翔、风标和战斗均按游戏逻辑推进。
var ticks:=0


func _clip(n:int,label:="")->void:
	ticks+=n
	await _shot(label,n)


func _walk(v:Vector2,n:int)->void:
	var ex=ui.explorer
	var before:Vector2=ex.player.position
	for i in n:
		ex._advance(v,DT)
		await _clip(1)
	_check(before.distance_to(ex.player.position)>n*1.5,"取景路线畅通 "+ui.journey.zone)
	ex._advance(Vector2.ZERO,DT)


func _at(z:String,pos:Vector2)->void:
	ui._go(z,pos)
	_stand(pos)
	ui.grace=15.
	ui.message_time=0.


func _cross(z:String,n:=68)->void:
	var r:float=L.RIFT[z]
	_at(z,Vector2(r-202,512))
	await _walk(Vector2.RIGHT,n)
	_check(ui.explorer.player.position.x>r+92,"滑到对岸 "+z)


func _run()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_key(KEY_2)
	_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	_key(KEY_F2)
	_key(KEY_F4)
	ui.message_time=0
	_key(KEY_F4)
	await _clip(35,"opening")
	_key(KEY_2)
	await _clip(23)
	_key(KEY_ESCAPE)
	await _cross("skydock",73)
	_at("plumetown",Vector2(314,512))
	await _walk(Vector2.RIGHT,75)
	await _clip(12,"town")
	_key(KEY_Z)
	_at("cloudfield",Vector2(246,512))
	await _walk(Vector2.RIGHT,51)
	await _walk(Vector2.UP,19)
	_site("beacon")
	await _clip(18)
	_key(KEY_RIGHT)
	await _clip(12)
	_key(KEY_RIGHT)
	await _clip(24)
	_key(KEY_ENTER)
	_stand(Vector2(L.SITES.cloudfield.box.x,585))
	ui.grace=9.
	await _walk(Vector2.DOWN,45)
	_check(ui.explorer.player.position.y>785,"南侧隐藏风路")
	await _clip(10)
	await _cross("invertwood")
	_key(KEY_Z)
	await _cross("windgorge")
	await _cross("boltisle")
	_at("skycity",Vector2(295,512))
	await _walk(Vector2.RIGHT,74)
	_key(KEY_F2)
	_key(KEY_F4)
	var at:Vector2=L.SITES.skytemple.boss
	_at("skytemple",Vector2(at.x-235,512))
	await _walk(Vector2.RIGHT,42)
	await _walk(Vector2.UP,13)
	await _clip(18,"deity")
	_check(ui._context()=="boss","靠近吞日神鸟")
	_key(KEY_ENTER)
	await _clip(40,"invitation")
	_key(KEY_ENTER)
	var d=ui.duel
	_check(d!=null,"挑战神鸟")
	if d==null:
		quit(1)
		return
	d.set_process(false)
	_check(d.state.teams[1][0].name=="吞日神鸟","首领名称")
	var aimed:=false
	var strike:=false
	for step in 1000:
		if d.runner.phase=="result" or ticks>=1032: break
		if d.runner.phase=="replace":
			d._choose_party(d.runner._duel.auto_reserve())
		elif d.runner.phase=="choice" and d.intro_left<=0:
			if not aimed:
				aimed=true
				_key(KEY_W)
				await _clip(25,"wing")
				_key(KEY_4)
			else:
				d.runner.submit_auto()
				d._sync()
		if d.intro_left<=0 and d.runner.phase=="action" and d.runner.event.side==1:
			strike=true
		if ticks>=966 and strike and d.runner.phase=="choice": break
		await _clip(1)
	_check(aimed and strike,"双方出招")
	await _clip(19)
	print("P21_PREVIEW frames=",frames," ticks=",ticks," errors=",errors)
	quit(1 if errors else 0)
