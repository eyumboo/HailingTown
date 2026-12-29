extends SceneTree
## 真地图、旅程和互动，外部菜单、对战与岸上结算由小宿主代行。默认不读写存档。
const Trip := preload("res://ui/bloom_trip.gd")
const Journey := preload("res://core/journey.gd")
const Call := preload("res://ui/bloom_call.gd")
const Layout := preload("res://world/bloom/layout.gd")
const OUTSIDE := Vector2(406,620)

class Mixer extends RefCounted:
	var audible := true
	var muted := false
	func gain(index: int) -> float:
		return 0.33 if not muted and index == 3 else 0.0


class Host extends "res://ui/station_skin.gd":
	var journey := Journey.new()
	var bloom := Trip.new()
	var saved := 0
	var exits := 0
	var party := 0
	var bag := 0
	var admit := true
	var fights := []
	var cues := []
	var sound
	var invalid := false
	func _cue(name_id: String) -> void:
		cues.append(name_id)
	func _bloom_save() -> void:
		saved += 1
		for k in journey.marks:
			if k.begins_with("bloom_") and not is_same(journey.marks[k],true): invalid = true
		if journey.zone != "coral" or journey.feet != OUTSIDE: invalid = true
	func _bloom_fight(kind: String) -> bool:
		if bloom.pending != "": invalid = true
		fights.append(kind)
		return admit
	func _bloom_exit() -> void:
		exits += 1
		bloom.leave(self)
		_bloom_save()
	func _bloom_party() -> void:
		party += 1
	func _bloom_bag() -> void:
		bag += 1
	func _draw() -> void:
		bloom.draw(self)


var c := Host.new()
var b: Trip = c.bloom
var viewport := SubViewport.new()
var errors := 0
var checks := 0
var frames := 0
var shots := false
var output := ""


func _initialize() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	if shots:
		if DisplayServer.get_name() == "headless":
			quit(2)
			return
		output = ProjectSettings.globalize_path("user://p25_04/")
		DirAccess.make_dir_recursive_absolute(output)
		print("SCREENS ",output)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors <= 30: printerr("FAIL ",label)


func _key(key: Key, down := true, echo := false) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.pressed = down
	e.echo = echo
	_check(b.input(c,e),"按键应被副本消费 "+str(key))


func _click(point: Vector2, down := true, right := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
	e.position = point
	e.pressed = down
	_check(b.input(c,e),"点按应被副本消费")


func _shot(id: String) -> void:
	c.queue_redraw()
	await process_frame
	await process_frame
	frames += 1
	_check(b._view != null and b._view.scenery != null and b._view.scenery.has_method("draw_scene"),"实际背景已加载 "+id)
	if b.room == 2: _check(b._view.orchid != null and b._view.orchid.has_method("draw_fit"),"双生兰已加载 "+id)
	if not shots: return
	RenderingServer.force_draw(false)
	var frame := viewport.get_texture().get_image()
	_check(frame.get_size()==Vector2i(1280,720) and frame.save_png(output+id+".png")==OK,"实渲 "+id)


func _walk(site: String, locked := false) -> void:
	var point: Vector2 = b.sites[site]
	_click(point)
	_finish_walk()
	_check(b.pos.distance_to(point) <= b.REACH and b.nearest()==site,"到达 "+str(b.room)+site)
	_check(b.dialog == ("" if locked else site),"站点 "+site+" 对话 "+b.dialog)


func _finish_walk() -> void:
	var valid := true
	for i in 380:
		if b.path.is_empty(): break
		b.tick(c,1.0/45)
		if not Layout.walkable(b.room,b.pos) or not Layout.walkable(b.room,b.trail.front()): valid = false
	_check(valid and b.path.is_empty(),"鼠标路线与伙伴均在地形内")


func _restart(room: int) -> void:
	if b.active: _key(KEY_ESCAPE)
	_check(not b.active and b.pending == "" and b.path.is_empty() and b.dialog.is_empty(),"外层退出清理")
	b.enter(c)
	b.tick(c,0.45)
	_check(b.room == room and b.pos == Layout.sites(room).start,"最远已开启层入口 "+str(room))


func _chest() -> void:
	var old := c.journey.bag.duplicate()
	var flag := b.flag("chest")
	var saved := c.saved
	_walk("chest")
	var at := b.pos
	_key(KEY_W)
	_key(KEY_I)
	_key(KEY_P)
	_click(Vector2(90,143))
	_click(b.EXIT.get_center())
	b.tick(c,1.0)
	_check(b.pos == at and b.dialog == "chest" and c.party == 1 and c.bag == 1,"互动期间不移动、不开外层菜单")
	_key(KEY_ESCAPE)
	_check(b.active and b.dialog=="" and c.journey.bag == old and not c.journey.marks.has(flag),"取消宝箱")
	_key(KEY_ENTER)
	_click(b.OK.get_center(),false)
	_check(b.dialog == "chest","鼠标松开不确认")
	_click(b.OK.get_center())
	_check(c.journey.marks.has(flag) and c.saved == saved+1,"贝箱一次保存")
	for id in b.LOOT[b.room]:
		_check(c.journey.bag[id] == old.get(id,0)+b.LOOT[b.room][id],"贝箱发放 "+id)
	var once := c.journey.bag.duplicate()
	_key(KEY_ENTER)
	_check(c.journey.bag == once and b.dialog == "" and c.saved == saved+1,"重看空箱不重复发放")


func _fight(kind: String, win: bool) -> void:
	var saved := c.saved
	var n := c.fights.size()
	var mark := "bloom_"+kind
	var rewarded := c.journey.marks.has(mark)
	_key(KEY_ENTER)
	_check(b.pending == kind and c.fights.back() == kind,"发起战斗 "+kind)
	_key(KEY_ESCAPE)
	_click(b.PARTY.get_center())
	_key(KEY_ENTER)
	b.tick(c,0.6)
	_check(b.active and b.pending == kind and c.fights.size() == n+1 and c.party == 1,"战中不重入")
	_check(c.journey.marks.has(mark) == rewarded,"不预发战斗标记")
	if win: c.journey.marks[mark] = true
	b.settle(c,win)
	b.settle(c,not win)
	_check(b.active == win and b.pending == "" and c.saved == saved+1,"结算一次 "+kind)
	_check(c.journey.marks.has(mark) == (win or rewarded),"结算归属 "+kind)


func _routes() -> void:
	for room in 3:
		var places := Layout.sites(room)
		for start in places:
			for end in places:
				if start == end: continue
				b._arrive(room,start)
				_click(b.label_box(end).get_center())
				_finish_walk()
				_check(b.nearest() == end,"站点间寻路 %d %s → %s"%[room,start,end])
				_check(not b.label_box(end).intersects(Rect2(b.pos-Vector2(28,75),Vector2(56,79))),"地标避让主角 "+end)
				_check(not b.label_box(end).intersects(Rect2(b.trail.front()-Vector2(29,61),Vector2(58,64))),"地标避让伙伴 "+end)
	b._arrive(0,"start")


func _edges() -> void:
	# 复现手动贴边后直接点另一站。种子固定，所有起点均由正式滑动函数产生。
	if "--edges" not in OS.get_cmdline_user_args(): return
	var rng := RandomNumberGenerator.new()
	rng.seed = 201704
	for room in 3:
		var places := Layout.sites(room)
		var keys := places.keys()
		for i in 150:
			b._arrive(room,keys[rng.randi_range(0,keys.size()-1)])
			var direction := Vector2.from_angle(rng.randf()*TAU)
			for j in 37: b.pos = Layout.slide(room,b.pos,direction*4.36)
			b._seed_trail()
			var from := b.pos
			var target: String = keys[rng.randi_range(0,keys.size()-1)]
			var e := InputEventMouseButton.new()
			e.pressed = true
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = places[target]
			b.input(c,e)
			var valid := true
			for j in 520:
				if b.path.is_empty(): break
				b.tick(c,1.0/33)
				if not Layout.walkable(room,b.pos) or not Layout.walkable(room,b.trail.front()):
					valid = false
					break
			_check(valid and b.nearest()==target,"贴边寻路 %d %s → %s"%[room,from,target])
	b._arrive(0,"start")


func _mechanics() -> void:
	b.tick(c,0.5)
	await _shot("00_shore")
	_key(KEY_W)
	_key(KEY_LEFT)
	var old := b.pos
	for j in 30: b.tick(c,1.0/40)
	_key(KEY_W,false)
	_key(KEY_LEFT,false)
	_check(b.pos.y < old.y-105 and b.pos.x < old.x and Layout.walkable(0,b.pos),"斜行沿岸滑动")
	_click(b.sites.left)
	_check(b.destination == "left","指定寻路")
	_key(KEY_D)
	b.tick(c,0.08)
	_key(KEY_D,false)
	_check(b.path.is_empty() and b.destination == "" and b.dialog == "","方向键抢回控制")
	_click(Vector2(53,88))
	_finish_walk()
	_check(b.dialog.is_empty() and Layout.walkable(0,b.pos),"点障碍停在近处，不自动互动")
	_click(b.sites.right)
	_click(b.PARTY.get_center())
	_key(KEY_I)
	_check(c.party==1 and c.bag==1 and b.path.is_empty(),"队伍和背包入口停止寻路")
	_walk("next",true)
	_check(b.room == 0 and b.message.contains("水痕"),"未通渠不能上行")
	_walk("left")
	_key(KEY_ENTER)
	_check(not b.feedback.is_empty() and not c.journey.marks.has("bloom_0_left"),"反向试放无进度")
	await _shot("01_dial")
	_click(b.CCW.get_center())
	_check(b.dial == b.flow(),"鼠标转向")
	_key(KEY_ENTER,true,true)
	_check(b.dialog == "left","按键重复不确认")
	_key(KEY_ENTER)
	b.tick(c,0.72)
	await _shot("02_water")
	_restart(0)
	_walk("left",true)
	_walk("right")
	var repeat := InputEventMouseButton.new()
	repeat.position = b.CW.get_center()
	repeat.button_index = MOUSE_BUTTON_LEFT
	repeat.pressed = true
	repeat.double_click = true
	b.input(c,repeat)
	_check(b.dial == 2,"双击第二拍不连转")
	_key(KEY_RIGHT)
	_key(KEY_KP_ENTER)
	_check(b.both(c.journey.marks,0),"两边水痕")
	var old_count: int = c.journey.bag.get("tonic",0)
	c.journey.bag.tonic = Journey.MAX_COUNT
	_walk("chest")
	_key(KEY_ENTER)
	_check(not c.journey.marks.has("bloom_chest_0") and c.journey.bag.revive==1,"背包满不吞奖励")
	c.journey.bag.tonic = old_count
	_key(KEY_ESCAPE)
	_chest()
	_walk("next")
	await _shot("03_gate")
	_key(KEY_ENTER)
	_check(b.room == 1 and b.pos == Layout.sites(1).start,"进入萤菌共生林")
	_walk("start")
	_key(KEY_ENTER)
	_check(b.room == 0 and b.pos == Layout.sites(0).next,"回望上一层")
	_restart(1)
	c.journey.hero = "c2"
	c.journey.following = false
	await _shot("04_forest")
	c.journey.following = true
	_walk("elite",true)
	_walk("next",true)
	_walk("right")
	_key(KEY_ENTER)
	_check(b.dialog == "right" and not c.journey.marks.has("bloom_1_right"),"呼吸过早可重来")
	b.tick(c,1.11)
	await _shot("05_spore")
	_click(b.OK.get_center())
	_restart(1)
	_walk("left")
	b.tick(c,13.0)
	_check(b.gust()>=0.75,"慢读保底")
	_key(KEY_ENTER)
	_check(b.both(c.journey.marks,1),"双叶搭桥")
	b.tick(c,1.18)
	await _shot("06_bridge")
	_walk("next",true)
	_chest()
	_walk("elite")
	c.admit = false
	_key(KEY_ENTER)
	_check(b.active and b.pending == "" and b.dialog == "" and not c.journey.marks.has("bloom_elite"),"拒战清理")
	c.admit = true
	_key(KEY_ENTER)
	_fight("elite",false)
	_restart(1)
	_walk("elite")
	await _shot("07_elite")
	_fight("elite",true)
	_walk("next")
	_click(b.OK.get_center())
	_check(b.room == 2 and b.pos == Layout.sites(2).start,"巢室开放")
	_restart(2)
	var trial: Dictionary = Journey.Species.make("bud06")
	trial.stage = 2
	trial.rare = true
	c.journey.party.push_front(trial)
	await _shot("08_guest")
	c.journey.party.pop_front()
	_chest()
	_walk("net",true)
	b.tick(c,3.9)
	await _shot("08_orchid")
	_walk("boss")
	await _shot("09_boss")
	_fight("boss",false)
	_restart(2)
	_walk("boss")
	_fight("boss",true)
	_check(not c.journey.marks.has("bloom_net"),"首领战后尚未通关")
	_restart(2)
	_walk("boss",true)
	_walk("net")
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	_check(not c.journey.marks.has("bloom_net"),"不完整解网可取消")
	_key(KEY_ENTER)
	c.journey.party[0].hp = 1
	for i in 3:
		_check(b.step == i and not c.journey.marks.has("bloom_net"),"拆网步骤 "+str(i))
		await _shot("10_knot"+str(i))
		_key(KEY_ENTER)
	_check(b.effect == "song" and c.journey.marks.has("bloom_net") and c.journey.party[0].hp == c.journey.party[0].max_hp,"托卵完成")
	var at := b.pos
	_click(b.PARTY.get_center())
	_key(KEY_W)
	_key(KEY_ENTER)
	b.tick(c,3.52)
	_check(b.pos == at and b._voice.next == 3 and b.dialog == "" and c.party == 1,"三声鲸鸣期间锁定")
	await _shot("11_whale")
	b.tick(c,2.1)
	_check(b._voice == null and b.effect == "","鲸歌自动结束")
	_restart(2)
	c.journey.party[0].hp = 2
	_walk("net")
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	_check(c.journey.party[0].hp == 2 and b.effect == "" and b.active,"可复听，不重复领恢复")
	_walk("boss")
	_fight("hard",false)
	_restart(2)
	_walk("boss")
	_fight("hard",true)
	b.tick(c,4.2)
	await _shot("12_after")
	_key(KEY_ENTER)
	_fight("hard",true)
	_click(b.EXIT.get_center())
	_check(not b.active and not b.input(c,InputEventKey.new()),"退出后交还输入")


func _audio() -> void:
	for i in 3:
		var clip := Call.call_sound(i)
		var pcm := clip.data
		var peak := 0
		for j in pcm.size()>>1: peak = maxi(peak,absi(pcm.decode_s16(j*2)))
		_check(peak>3000 and peak<28000 and absf(clip.get_length()-Call.DURATION[i])<0.01,"鲸鸣片段 "+str(i))
	if AudioServer.get_driver_name() != "Dummy": return
	var call_fx := Call.new()
	c.sound = Mixer.new()
	call_fx.advance(c,0.5)
	_check(call_fx.voice != null and is_equal_approx(call_fx.voice.volume_linear,0.33),"鲸歌沿用音效增益")
	c.sound.muted = true
	call_fx.advance(c,1.7)
	_check(call_fx.voice.volume_linear < 0.0001,"静音立即生效")
	call_fx.stop()
	_check(call_fx.voice == null,"跳过时释放独立声道")
	c.sound = null


func _roundtrip() -> void:
	# 可选的 V16 往返只在指定隔离目录运行，绝不读取玩家档。
	if "--roundtrip" not in OS.get_cmdline_user_args(): return
	var folder := OS.get_environment("APPDATA").replace("\\","/")
	if not folder.ends_with("/runtime-p25-04/app"):
		_check(false,"APPDATA 隔离路径")
		return
	var file := folder+"/p25_04_%s.json"%Time.get_ticks_usec()
	c.journey.file_path = file
	_check(c.journey.save(),"写出独立样本")
	var t := Journey.new()
	t.restore(file)
	_check(t.loaded and t.zone == "coral" and t.feet == OUTSIDE and t.marks == c.journey.marks and t.bag == c.journey.bag,"旧格式位置和标记往返")
	c.journey = t
	_restart(2)
	_walk("chest",true)
	b.leave(c)


func _run() -> void:
	viewport.size = Vector2i(1280,720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(c)
	c.size = Vector2(1280,720)
	c.journey.file_path = ""
	c.journey.zone = "coral"
	c.journey.feet = OUTSIDE
	c.journey.marks["other_story"] = true
	# 先测声音，让独立混音线程在寻路与画面测试期间回收停播的缓冲。
	_audio()
	b.enter(c)
	_edges()
	_routes()
	await _mechanics()
	for flag in ["0_left","0_right","1_left","1_right","chest_0","chest_1","chest_2","elite","boss","net","hard"]:
		_check(is_same(c.journey.marks.get("bloom_"+flag),true),"永久标记 "+flag)
	_check(not c.invalid and c.journey.marks.has("other_story") and c.journey.zone == "coral" and c.journey.feet == OUTSIDE,"不污染外层")
	_roundtrip()
	viewport.queue_free()
	await process_frame
	print("P25_04 checks=%d errors=%d frames=%d"%[checks,errors,frames])
	quit(0 if errors == 0 else 1)
