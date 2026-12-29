extends SceneTree
## 隔离存档内走完报名、比赛、道具、接力与战后结算。包含预置队伍与位置跳转。
## --shots / --frames 仅用于记录实机画面，不改变战斗与进化结算。
const Journey = preload("res://core/journey.gd")
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const NPC = preload("res://world/residents.gd")
const Jobs = preload("res://core/commissions.gd")
const Gear = preload("res://core/gear.gd")
const Places = preload("res://core/cup.gd")
const Cup = preload("res://core/cup.gd")
const Pointer = preload("res://ui/bell_pointer.gd")
var life
const DT := 1.0/60.0
var ui
var ex
var journey
var errors := 0
var checks := 0
var shots := false
var film := false
var output := ""
var frames := 0
var tag := ""
var args := OS.get_cmdline_user_args()


func _initialize() -> void:
	seed(131313)
	tag = str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	root.set_meta("journey_file","user://cup-test-"+tag+".json")
	root.set_meta("review_file","")
	shots = "--shots" in args
	film = "--frames" in args
	output = ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"):
		output = OS.get_executable_path().get_base_dir().get_base_dir()
	if film:
		if DirAccess.make_dir_recursive_absolute(output.path_join("cup-frames")) != OK:
			quit(1)
			return
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("cup " + reason)
		errors += 1


func _key(key: Key) -> void:
	for down in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.pressed = down
		root.push_input(ev,true)


func _click(at: Vector2) -> void:
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.pressed = down
		root.push_input(ev,true)


func _record(count: int, label := "") -> void:
	if film and label: print("SHOT ",frames," ",label)
	for i in count:
		ui._process(DT)
		if ui.comic != null:
			ui.comic.set_process(false)
			ui.comic._process(DT)
		if ui.duel != null: ui.duel._process(DT)
		if ui.bag_panel!=null: ui.bag_panel._process(DT)
		if life.props!=null: life.props._process(DT)
		var picture := shots and i==count-1 and not label.is_empty()
		if film or picture:
			await process_frame
			await RenderingServer.frame_post_draw
			var rendered := root.get_texture().get_image()
			if picture: _check(rendered.save_png(output.path_join("cup-"+label+".png"))==OK,label)
			if film and rendered.save_jpg(output.path_join("cup-frames/%05d.jpg" % frames),0.97)!=OK:
				errors += 1
		frames += 1


func _choice() -> void:
	for i in 950:
		if ui.duel.runner.phase=="replace": _key(KEY_ENTER)
		if ui.duel.runner.phase in ["choice","result"]: return
		ui.duel._process(0.09)
	_check(false,"行动超时")


func _press_best() -> void:
	var options:Array=ui.duel.runner.options()
	var pick:=-1
	for i in 4:
		if not options[i].enabled: continue
		if pick<0 or options[i].get("damage",0)>options[pick].get("damage",0): pick=i
	if pick<0: return
	_key(KEY_1+pick as Key)


func _play() -> void:
	for i in 150:
		_choice()
		if ui.duel.runner.phase=="result": return
		_press_best()
	_check(false,"无法结束对战")


func _skip_comic() -> void:
	for i in 180:
		if ui.comic==null: return
		_key(KEY_ENTER)
		if ui.comic: ui.comic._process(0.5)


func _enter() -> void:
	_key(KEY_ENTER)
	ex=ui.explorer
	ex.set_physics_process(false)
	_key(KEY_M)
	_key(KEY_T)
	_check(ui.routes!=null,"快速移动")
	await _record(49,"map")
	_key(KEY_6)
	_key(KEY_ENTER)
	_check(ui.routes!=null,"未探索的副本不通行")
	_key(KEY_1)
	_key(KEY_ENTER)
	_check(ui.mode==ui.Mode.WALK and ex._can_stand(ex.player.position) and life.nearby(ui).get("id")=="arena","到竞技场门口")
	await _record(44,"arrival")
	_key(KEY_ENTER)
	_check(life.room=="arena" and ui.area=="海铃竞技场","室内")
	if life.room!="arena": return
	await _record(68,"lobby")
	ex.player.position=Vector2(768,536)
	_key(KEY_ENTER)
	_check(ui.mode==ui.Mode.CUP and ui.desk!=null,"打开报名")
	_key(KEY_ENTER)
	_check(ui.duel==null and not ui.desk.hint_text.is_empty(),"未满员")
	# 为本次试玩准备六位来自不同区域的伙伴。
	var others:=Cup.Rivals.team(10,6,true)
	for i in [0,1,2,3]: journey.party.append(others[i])
	for u in journey.party:
		journey.discover(u.id)
		Growth.award(u,1200)
		Growth.equip(u,3,Growth.SIGNATURE_INDEX)
	journey.collect_evolutions()
	journey.evolutions.clear()
	journey.heal()
	_key(KEY_P)
	_check(ui.mode==ui.Mode.PARTY,"报名中整队")
	await _record(35,"party")
	_key(KEY_H)
	await _record(69,"analysis")
	_key(KEY_ESCAPE)
	_key(KEY_T)
	_key(KEY_S)
	await _record(45,"preset")
	_key(KEY_ESCAPE)
	_key(KEY_I)
	_key(KEY_J)
	await _record(56,"relay-setup")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.CUP,"整队返回")
	if ui.mode!=ui.Mode.CUP: return
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	_check(ui.duel==null and ui.desk.index==1,"不能跨关")
	_key(KEY_UP)
	_key(KEY_1)
	_key(KEY_5)
	_check(ui.desk.picks==[1,2,4],"三人出战顺序")
	_key(KEY_R)
	await _record(89,"desk")


func _first() -> void:
	var balance:int=journey.coins
	_key(KEY_V)
	_check(ui.desk.venue_picker!=null and ui.duel==null,"浏览场馆")
	await _record(63,"venue-a")
	_key(KEY_RIGHT)
	await _record(62,"venue-b")
	_key(KEY_RIGHT)
	await _record(64,"venue-c")
	_key(KEY_Z)
	_check(ui.desk.venue_picker.zoomed,"放大赛场")
	_key(KEY_ESCAPE)
	_key(KEY_ENTER)
	_check(ui.desk.venue==ui.desk.Venues.ART[0],"浏览不改变青铜场地")
	_click(ui.desk.GO.get_center())
	_check(ui.mode==ui.Mode.DUEL and ui.duel.is_arena,"闯关开赛")
	if ui.duel==null: return
	ui.duel.set_process(false)
	var battle=ui.duel
	_choice()
	_check(battle.state.trainer and battle.state.teams[0].size()==3 and battle.state.teams[1].size()==3,"六选三")
	_check(battle.state.teams[0][0].level==journey.party[0].level,"闯关保持等级")
	await _record(58,"match")
	_key(KEY_I)
	_check(battle.switch_panel!=null,"物品面板")
	await _record(51,"item")
	_key(KEY_ESCAPE)
	_check(battle.switch_panel==null and battle.runner.phase=="choice","取消用药")
	_key(KEY_R)
	await _record(61,"relay")
	_key(KEY_ENTER)
	_check(battle.runner.phase=="action" and battle.runner.event.kind=="relay" and battle.state.active[0]!=0,"接力成功")
	await _record(30,"baton")
	_choice()
	_press_best()
	await _record(32,"strike")
	_play()
	_check(battle.state.outcome=="won" and Cup.cleared(journey,0) and journey.coins==balance+60,"首胜")
	_check(ui.matchup.settle(journey,battle.state).is_empty() and journey.coins==balance+60,"结算仅一次")
	_check(not battle.prize_report.is_empty() and battle.summary!="","奖励文字")
	await _record(82,"victory")
	_key(KEY_ENTER)
	_skip_comic()
	_check(ui.mode==ui.Mode.CUP and ui.desk.index==1,"返回赛程")
	var read:=Journey.new()
	read.restore(journey.file_path)
	_check(read.loaded and Cup.next_match(read)==1 and read.coins==journey.coins,"记录重开")
	_key(KEY_UP)
	_key(KEY_F)
	_key(KEY_4)
	_check(ui.desk.picks.front()==3,"改首发")
	_key(KEY_ENTER)
	ui.duel.set_process(false)
	_choice()
	_check(ui.duel.arena_field==ui.desk.Venues.ART[0],"切换规模仍在花庭")
	_check(ui.duel.state.teams[0].size()==6 and ui.duel.state.teams[0][0].id==journey.party[3].id,"六人闯关")
	_play()
	_check(journey.coins==balance+60 and journey.marks.has("cup_6_0"),"跨赛制不重复首胜奖励")
	_key(KEY_ENTER)
	_skip_comic()


func _free_play() -> void:
	journey.party[0].hp-=15
	var data:Array=journey.party.duplicate(true)
	var stash:Dictionary=journey.bag.duplicate()
	var badges:Dictionary=journey.marks.duplicate()
	_click(ui.desk.MODE.get_center())
	_key(KEY_RIGHT)
	_check(ui.desk.venue==ui.desk.Venues.ART[0],"白银仍在花庭")
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	ui.duel.set_process(false)
	_choice()
	await _record(63,"deck")
	_check(ui.duel.arena_field==ui.desk.Venues.ART[1],"黄金换帆船")
	_play()
	_key(KEY_ENTER)
	for i in 5: _key(KEY_DOWN)
	_check(ui.desk.free and ui.desk.index==11,"自由挑战冠军")
	await _record(80,"champion")
	_key(KEY_ENTER)
	var d=ui.duel
	d.set_process(false)
	_choice()
	await _record(78,"dome")
	_check(d.arena_field==ui.desk.Venues.ART[2],"大师赛轮换")
	_check(d.state.teams[0].all(func(u): return u.level==Growth.MAX_LEVEL) and d.state.teams[1].all(func(u):return u.level==Growth.MAX_LEVEL),"双方统一等级")
	_check(d.item_bag=={"potion":2,"revive":1},"比赛临时库存")
	var used:=false
	for i in 90:
		_choice()
		if d.runner.phase=="result": break
		if d.runner.special("potion",d.state.active[0]).enabled:
			_key(KEY_I)
			_key(KEY_ENTER)
			used=d.runner.phase=="action" and d.item_bag.potion==1
			break
		_press_best()
	_check(used,"自由赛用药扣临时库存")
	await _record(36,"medicine")
	_play()
	_check(data==journey.party and stash==journey.bag and badges==journey.marks,"自由赛完全隔离")
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK and life.room=="arena","返回大厅")
	_key(KEY_ESCAPE)
	_check(life.room=="" and ui.mode==ui.Mode.WALK,"离场")


func _real_items() -> void:
	_key(KEY_G)
	journey.party[1].hp=0
	var qty:int=journey.bag.revive
	ui._start_match("oat")
	ui.duel.set_process(false)
	_choice()
	_key(KEY_I)
	_key(KEY_RIGHT)
	_key(KEY_2)
	await _record(54,"revive")
	_key(KEY_ENTER)
	_check(ui.duel.runner.event.kind=="item" and ui.duel.state.teams[0][1].hp==ceili(journey.party[1].max_hp*0.5),"复活半血")
	_check(journey.bag.revive==qty,"战斗前存档不变")
	_choice()
	_key(KEY_F)
	_choice()
	_check(journey.bag.revive==qty-1 and journey.party[1].hp>0,"野外复活结算")
	_key(KEY_ENTER)
	ui._start_match("lamp")
	var duel=ui.duel
	duel.set_process(false)
	_choice()
	var random:=RandomNumberGenerator.new()
	for i in 256:
		random.seed=i
		if random.randi_range(1,100)<=duel.state.chance:
			duel.runner._duel.rng.seed=i
			break
	_key(KEY_C)
	await _record(50,"catch")
	_choice()
	_check(duel.state.outcome=="caught","显示概率并完成捕获")
	_key(KEY_ENTER)
	_skip_comic()
	_key(KEY_F)
	_key(KEY_G)
	await _record(56,"filters")
	_key(KEY_ESCAPE)
	_key(KEY_V)
	await _record(61,"chain")
	_key(KEY_V)
	_key(KEY_ESCAPE)


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	journey=ui.journey
	life=ui.life
	var cursor:=Pointer.pixels()
	_check(cursor.get_size()==Vector2i(46,56) and cursor.get_pixel(2,2).a==1.0,"光标与点击尖端")
	if shots:
		cursor.save_png(output.path_join("cup-pointer.png"))
		Pointer.pixels(8).save_png(output.path_join("cup-pointer-detail.png"))
	await _enter()
	if errors==0: await _first()
	if errors==0: await _free_play()
	if errors==0: await _real_items()
	print("P13_TOUR checks=",checks," errors=",errors," frames=",frames)
	quit(0 if errors==0 else 1)
