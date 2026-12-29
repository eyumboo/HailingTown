extends SceneTree
## 真实玩家入口、首胜回调、地图与存档。使用高等级测试队、预置区域通行条件，战斗正常跑到结算。
const Ridge=preload("res://core/ridge_story.gd")
const Journey=preload("res://core/journey.gd")
const Route=preload("res://world/route.gd")
var ui
var j
var checks:=0
var errors:=0
var battles:=0
var h
var quick:="--quick" in OS.get_cmdline_user_args()
const Log=preload("res://ui/voyage_log.gd")
var steps:=0
var output:=""
var trip:="user://voyage-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]


func _initialize()->void:
	seed(2300415)
	root.set_meta("journey_file",trip)
	root.set_meta("audio_file","")
	root.set_meta("review_file","")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): output=a.trim_prefix("--shots=")
	_test.call_deferred()


func _check(pass_:bool,msg:String)->void:
	checks+=1
	if pass_: return
	errors+=1
	push_error("P24 trip "+msg)


func _key(k:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.pressed=down
		root.push_input(e,true)


func _photo(title:String)->void:
	if output=="": return
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	_check(pic.save_png(output.path_join(title+".png"))==OK,title)


func click(at:Vector2)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=at
		e.pressed=down
		root.push_input(e,true)


func _test()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	ui.sound.audible=false
	ui.sound.stop_all()
	h=ui.homecoming
	_key(KEY_2)
	_key(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	ui._process(.01)
	if ui.film: _key(KEY_ESCAPE)
	j=ui.journey
	_check(j.hero=="c2" and not j.marks.has("view16_prologue"),"opening skipped")
	ui._process(.01)
	click(h.BUTTON.get_center())
	_check(h.panel!=null and not ui.explorer._active,"mouse opens travel")
	await _photo("01-new")
	for i in 6:
		_key(KEY_1+i)
		_check(h.panel.items.size()==[9,24,11,11,43,14][i],"count "+str(i))
		_check(h.panel.per_page==(9 if i==0 else 7),"chapter page and other page capacities "+str(i))
		if i==0:
			_check(h.panel.items[6].detail=="尾声" and h.panel.items[6].kind=="chapter","original epilogue")
			var extra:Dictionary=h.panel.items[7]
			_check(extra.kind=="bloom" and extra.title=="巨兽腹地" and extra.zone=="coral" and not extra.open,"bloom special locked")
		_key(KEY_END)
		if i==0:
			_check(h.panel.index==8 and h.panel.card.title=="琥珀沙海" and not h.panel.card.open,"amber after bloom")
			_key(KEY_UP)
			_check(h.panel.index==7 and h.panel.card.title=="巨兽腹地","special directly after epilogue")
		_key(KEY_HOME)
	_key(KEY_5)
	_key(KEY_END)
	for k in 8: _key(KEY_UP)
	_check(h.panel.card.zone=="skytemple","sky before eight amber zones")
	_key(KEY_ENTER)
	_check(h.panel!=null and j.zone=="town" and h.panel.note!="","sky locked")
	_key(KEY_7)
	_key(KEY_ENTER)
	_check(h.desk!=null and ui.duel==null,"master locked")
	_key(KEY_ESCAPE)
	_key(KEY_M)
	_key(KEY_F1)
	_check(h.panel!=null,"from map")
	_check(h.panel.tab==4 and h.panel.card.zone=="town","M then F1 shows current discoveries")
	_key(KEY_ESCAPE)
	_key(KEY_M)
	click(h.MAP_BUTTON.get_center())
	_check(h.panel.tab==4,"map button")
	_key(KEY_1)
	_key(KEY_HOME)
	_key(KEY_T)
	_check(h.pin.kind=="chapter" and h.pin.id=="0","main pointer")
	_key(KEY_F1)
	_key(KEY_2)
	_key(KEY_HOME)
	h.panel._select(12)
	_key(KEY_T)
	_check(h.pin.kind=="errand" and h.pin.at!=Vector2.ZERO,"adoption goal")
	_key(KEY_M)
	await _photo("00-chart")
	_key(KEY_F1)
	_key(KEY_6)
	_key(KEY_HOME)
	_key(KEY_ENTER)
	_key(KEY_RIGHT)
	ui.film._process(21.)
	_check(not j.marks.has("view16_prologue"),"seek gap excluded")
	_key(KEY_ENTER)
	ui.film._process(30.)
	_check(j.marks.has("view16_prologue") and h.panel.tab==5,"watched recording")
	_key(KEY_ESCAPE)
	j.boss_won=true
	ui._go("shore",Vector2(-100,-100))
	ui._process(.01)
	var mark:Dictionary=h.locate(Log.story(j,"ninth"))
	_key(KEY_F1)
	_key(KEY_3)
	_key(KEY_HOME)
	_key(KEY_T)
	_check(h.pin.id=="ninth","persistent nav")
	_step_to(mark.at)
	_key(KEY_ENTER)
	await _photo("02-child")
	_key(KEY_ENTER)
	_check(Log.story(j,"ninth").step==1 and h.pin.id=="ninth","stage follow")
	var reload:=Journey.new()
	reload.restore(j.file_path)
	_check(reload.loaded and reload.hero=="c2" and reload.marks==j.marks,"save nav and step")
	var funds:int=j.coins
	var snapshot:Dictionary=j.marks.duplicate()
	var start:Vector2=ui.explorer.player.position
	_key(KEY_F2)
	_key(KEY_F1)
	j=ui.journey
	_check(ui.testing.original!=null and h.preview and h.panel.tab==2,"sandbox")
	await _photo("03-reunion")
	for i in 6:
		_key(KEY_1+i)
		_key(KEY_HOME)
		await _photo("04-log"+str(i))
		if i==1:
			for k in 24:
				h.panel._select(k)
				_check(h.panel.card.has("detail") and h.panel.card.hint!="","commission "+str(k))
		if i==4:
			for z in j.ZONES.size():
				h.panel._select(z)
				_check(h.panel.picture!=null and h.panel.card.open,"atlas "+str(z))
	_key(KEY_ESCAPE)
	# 实际穿越世界，再从地图返回庭院。测试旅行允许直达列车，正式旅行保留登车条件。
	_key(KEY_F1)
	_key(KEY_5)
	_key(KEY_END)
	for k in 8: _key(KEY_UP)
	_check(h.panel.card.zone=="skytemple","sky before eight amber zones")
	_key(KEY_ENTER)
	_check(j.zone=="skytemple" and h.panel==null,"fast travel to other world")
	_key(KEY_M)
	await _photo("00-map")
	_key(KEY_F1)
	_key(KEY_HOME)
	_key(KEY_ENTER)
	_check(j.zone=="town" and h.panel==null,"back to town")
	await _play_rooms()
	await _pairs()
	await _adventures()
	await _arena()
	_key(KEY_F2)
	_key(KEY_BACKSPACE)
	_check(ui.testing.original==null and not h.preview and ui.journey.coins==funds and ui.journey.marks==snapshot,"sandbox cleared")
	_check(ui.explorer.player.position==start and h.pin.id=="ninth","restored")
	j=ui.journey
	if not quick:
		_step_to(h.pin.at)
		_key(KEY_ENTER)
		_key(KEY_2)
		_step_to(h.pin.at)
		_key(KEY_ENTER)
		_key(KEY_ENTER)
		_check(ui.film!=null and j.marks.has("rec_done_ninth"),"commit before screening")
		_key(KEY_ESCAPE)
		_check(not j.marks.has("view16_ninth"),"skip not watched")
		_key(KEY_F1)
		_key(KEY_6)
		_key(KEY_END)
		_key(KEY_UP)
		_key(KEY_ENTER)
		ui.film._process(18.1)
		_key(KEY_ESCAPE)
		_check(j.marks.has("view16_ninth") and j.coins>funds,"watch and payment")
		reload.restore(j.file_path)
		_check(reload.loaded and reload.coins==j.coins and reload.marks==j.marks and not reload.marks.has("trial16"),"persistent results")
	await process_frame
	print("P24_TRIP checks=%d errors=%d steps=%d fights=%d"%[checks,errors,steps,battles])
	quit(int(errors!=0))


func _step_to(pos:Vector2)->void:
	_check(ui.explorer._can_stand(pos),"stand "+str(pos))
	ui.explorer.player.position=pos
	ui.explorer._follow_player()
	ui.explorer.camera.force_update_scroll()
	ui._process(.01)
	_check(ui._context()=="return16","interact "+str(pos))


func _play_rooms()->void:
	for z in Log.Doors:
		_key(KEY_F1)
		_key(KEY_3)
		h.panel._select(8+Log.Doors.keys().find(z))
		_key(KEY_ENTER)
		var room=h.panel
		room.set_process(false)
		_check(j.zone==z and room.zone==z,"enter "+z)
		await _photo("05-room-"+z)
		for i in [0,2,1]:
			click(room.TARGET[z][i])
			for n in 300:
				if room.path.is_empty(): break
				room._process(1./30.)
		_check(room.screen_id==1,"device")
		if z=="town": click(room.CENTER+Vector2(63,-63))
		elif z=="yard":
			for k in [KEY_1,KEY_2,KEY_3]: _key(k)
		else:
			for k in [KEY_1,KEY_2,KEY_3,KEY_2,KEY_1,KEY_2]: _key(k)
		_key(KEY_E)
		_check(room._done(),"repair "+z)
		_key(KEY_ESCAPE)
		var point:Dictionary=h.locate(Log.door(j,z))
		print("DOOR ",z," ",point.at)
		_check(ui.explorer._can_stand(point.at) and h.near(ui).id==z and j.marks.has("room16_done_"+z),"door "+z)
		ui._process(.08)
		await _photo("06-outside-"+z)
		await process_frame


func _pairs()->void:
	for id in Log.Pairs.IDS:
		_key(KEY_F1)
		_key(KEY_4)
		h.panel._select(Log.Pairs.IDS.find(id))
		_key(KEY_ENTER)
		var p=h.panel
		p.set_process(false)
		_check(p.board.id==id and not -1 in p.slots,"helpers "+id)
		for tick in 42:
			if p.board.solved(): break
			var cmd:int=p.board.suggestion()
			if cmd<0: break
			_key([KEY_Q,KEY_W,KEY_E][cmd])
		_key(KEY_ENTER)
		_check(p.finished and j.marks.has("pair_done_"+id),"solved "+id)
		p._process(.78)
		if id in ["steam","maple","dew"]: await _photo("07-"+id)
		_key(KEY_ESCAPE)
		_check(h.panel==null and ui.explorer._active and ui.explorer._can_stand(h.near(ui).at),"pair return "+id)
		await process_frame


func _adventures()->void:
	for id in Log.Stories.IDS:
		if quick and id in ["ninth","bread"]: continue
		var row:=Log.story(j,id)
		var money:int=j.coins
		for n in row.total:
			row=Log.story(j,id)
			if row.done: break
			_key(KEY_F1)
			_key(KEY_3)
			h.panel._select(Log.Stories.IDS.find(id))
			_key(KEY_ENTER)
			var party=h.panel
			_check(j.zone==row.zone and party.node.id==id,"node "+id)
			var feet:Vector2=party.node.at
			_check(ui.explorer._can_stand(feet),"point "+id)
			print("STORY ",id," ",row.step," ",feet," ",feet.distance_to(row.at))
			var step:Dictionary=Log.Stories.STORIES[id].steps[row.step]
			if step.has("answer"):
				_key(KEY_1+(step.answer+1)%row.options.size())
				_check(h.panel!=null and h.panel.note!="" and j.coins==money,"retry "+id)
				_key(KEY_1+step.answer)
			else: _key(KEY_ENTER)
			steps+=1
			if ui.film!=null:
				ui.film.set_process(false)
				ui.film._process(10.)
				await _photo("08-"+id)
				ui.film._process(12.)
			_check(h.panel==null and ui.film==null and ui.explorer._active,"continue "+id)
			await process_frame
		_check(j.coins>money and Log.story(j,id).done,"reward "+id)
		var paid:int=j.coins
		click(ui.INVITE.get_center())
		_key(KEY_ENTER)
		_check(paid==j.coins and h.panel==null,"visit "+id)


func _arena()->void:
	var team:Array=j.party.duplicate(true)
	var retried:=false
	var bag:Dictionary=j.bag.duplicate()
	_key(KEY_F1)
	_key(KEY_7)
	await _photo("09-masters")
	for i in 5:
		h.desk._select(i*2)
		_key(KEY_ENTER)
		var d=ui.duel
		_check(d!=null and d.contest_id=="masters","master started")
		if d==null: break
		d.set_process(false)
		for tick in 4000:
			if d.runner.phase=="result": break
			if d.runner.phase=="replace": d._choose_party(d.runner._duel.auto_reserve())
			elif d.runner.phase=="choice" and d.intro_left<=0:
				if not d.runner.submit_auto(): break
				d._sync()
			d._process(.18)
			if tick==7 and i==0: await _photo("10-match")
		_check(d.state.outcome in ["won","lost"] and d.summary!="","real result")
		print("ARENA ",d.state.outcome," ",d.summary)
		if d.state.outcome=="lost" and not retried:
			retried=true
			_key(KEY_R)
			_check(ui.duel!=null and ui.duel!=d and ui.duel.contest_id=="masters" and h.desk.index==i*2,"one-key rematch")
			d=ui.duel
			d.set_process(false)
			for tick in 4000:
				if d.runner.phase=="result": break
				if d.runner.phase=="replace": d._choose_party(d.runner._duel.auto_reserve())
				elif d.runner.phase=="choice" and d.intro_left<=0:
					if not d.runner.submit_auto(): break
					d._sync()
				d._process(.18)
			_check(d.runner.phase=="result" and not d.summary.is_empty(),"rematch settled")
			battles+=1
		_key(KEY_ENTER)
		_check(ui.duel==null and h.panel==h.desk and h.panel.visible and not ui.explorer._active,"resume")
		battles+=1
		if i<4: await process_frame
	_key(KEY_ESCAPE)
	_check(team==j.party and bag==j.bag and h.panel==null and ui.explorer._active,"travel unchanged")
