extends "p22_trip.gd"
## 从隔离旅行录像。各段开场重设站位，采用地图实际活动计时和按键，不生成剧情镜头。
var frame:=0
var clips:=false


func _frames(n:int,move:=Vector2.ZERO)->void:
	for i in n:
		if ui.field.page!=null:
			var page=ui.field.page
			page.set_process(false)
			page._process(1./30.)
		elif ui.mode==ui.Mode.WALK:
			if move!=Vector2.ZERO: ex._advance(move,1./30.)
			ui._process(1./30.)
		if clips:
			await process_frame
			await RenderingServer.frame_post_draw
			var pic:=root.get_texture().get_image()
			_check(pic.save_jpg(shots.path_join("%05d.jpg"%frame),.96)==OK,"保存实机帧")
		frame+=1


func _at(zone:String,p:Vector2)->void:
	ui._go(zone,p)
	_stand(p)
	_check(ex._can_stand(p),zone+"脚底")
	ui.course.current=""
	ui.show_help=false
	ui.grace=50.


func _reach(zone:String,id:String)->void:
	for i in Sites.SITES[zone].size():
		var row:Array=Sites.SITES[zone][i]
		if row[0]!=id: continue
		_at(zone,row[1])
		for dx in [-45,45,-35,35,0]:
			var pos:Vector2=row[1]+Vector2(dx,0)
			if not ex._can_stand(pos): continue
			_stand(pos)
			if ui._context()=="field" and ui.field.near(ui)==i: return
	_check(false,zone+"靠近"+id)


func _run()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	clips=shots!=""
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	ui.sound.audible=false
	ui.sound.stop_all()
	_key(KEY_ENTER)
	ex=ui.explorer
	ex.set_physics_process(false)
	j=ui.journey
	_at("meadow",Vector2(687,109))
	await _frames(196)
	_reach("meadow","nest")
	await _frames(24)
	_key(KEY_ENTER)
	await _frames(22)
	_key(KEY_1)
	await _frames(23)
	_key(KEY_2)
	await _frames(47)
	_key(KEY_ENTER)
	_check(j.marks.has("field_meadow_nest"),"投喂")
	await _frames(35)
	_at("shore",Vector2(101,622))
	await _frames(207)
	_reach("shore","fish")
	await _frames(18)
	_key(KEY_ENTER)
	await _frames(15)
	_key(KEY_ENTER)
	for i in 120:
		if ui.field.page.phase=="bite": break
		await _frames(1)
	_check(ui.field.page.phase=="bite","起竿")
	await _frames(10)
	_key(KEY_ENTER)
	_check(j.marks.has("field_shore_fish"),"收起网兜")
	await _frames(30)
	for mark in ["sky_intro","sky_door","sky_elite","sky_duel","bay_portal","bay_boss"]: j.marks[mark]=true
	_reach("windgorge","bell")
	await _frames(22)
	_key(KEY_ENTER)
	var p=ui.field.page
	for i in 120:
		if p.phase=="play": break
		await _frames(1)
	var notes:Array=p.order.duplicate()
	for note in notes:
		await _frames(14)
		_key(KEY_1+note)
	_check(j.marks.has("field_windgorge_bell"),"回音")
	await _frames(23)
	var pos:Vector2=Sites.SITES.windgorge[0][1]
	_at("windgorge",pos)
	_key(KEY_ENTER)
	_check(ex.bridge_path.size()==2,"藤桥开启")
	await _frames(20)
	await _frames(57,Vector2.RIGHT)
	_check(ex.player.position.distance_to(Sites.SITES.windgorge[1][1])<6,"走过藤桥")
	await _frames(8)
	# 重新抛竿，核对使用本地个体，现有稀有判定与奖励互不干扰。
	_reach("shore","fish")
	var stock:int=j.bag.net
	var rare:bool=j.hunt.is_rare("shore","ex07")
	_key(KEY_ENTER)
	_key(KEY_ENTER)
	for i in 124:
		if ui.field.page.phase=="bite": break
		ui.field.page._process(1./30.)
	_key(KEY_ENTER)
	_check(ui.duel!=null and j.bag.net==stock,"再次钓鱼只触发野战")
	if ui.duel!=null:
		var rival:Dictionary=ui.duel.state.teams[1][0]
		_check(rival.id=="ex07" and rival.get("rare",false)==rare,"跳浪鱼与本地珍稀身份")
	print("P22_FIELD_WALK checks=%d errors=%d frames=%d"%[checks,errors,frame])
	quit(1 if errors else 0)
