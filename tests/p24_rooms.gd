extends SceneTree
## 模拟真正的按键、鼠标点击和切换房间。无需读取或写入正式存档。
const Rooms:=preload("res://ui/shore_rooms.gd")
const Sounds:=preload("res://audio/soundscape.gd")
var room: Rooms
var data: Dictionary
var checks:=0
var errors:=0
var closed_count:=0
var wins:=0
var captures:=0
var shots:=false
var output: String


func _initialize() -> void:
	root.set_meta("journey_file","")
	shots="--shots" in OS.get_cmdline_user_args()
	if shots and DisplayServer.get_name()=="headless":
		quit(2)
		return
	output=ProjectSettings.globalize_path("user://rooms/")
	if shots: DirAccess.make_dir_recursive_absolute(output)
	_run.call_deferred()


func _verify(ok: bool,why: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<15: printerr("FAIL ",why," ",room.zone," ",room.feet)


func _cue(key: String) -> void:
	_verify(key in Sounds.CUES,"合法音效")
	if key=="win": wins+=1


func _closed(text: String) -> void:
	closed_count+=1
	_verify(not text.is_empty(),"出门提示")


func _key(k: int,down:=true) -> void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=down
	room.handle(e)


func _click(p: Vector2) -> void:
	var e:=InputEventMouseButton.new()
	e.position=p
	e.pressed=true
	e.button_index=MOUSE_BUTTON_LEFT
	room.handle(e)


func _tick(frames: int) -> void:
	for i in frames:
		room._process(1./30.)
		_verify(room._walkable(room.feet),"鞋底始终可达")


func _go(i: int) -> void:
	_click(Rooms.TARGET[room.zone][i])
	var frames:=0
	while not room.path.is_empty() and frames<240:
		_tick(1)
		frames+=1
	_verify(room.feet.distance_to(Rooms.STAND[room.zone][i])<105.,"走近机关 %s"%i)


func _frame(name: String) -> void:
	room.queue_redraw()
	await process_frame
	if shots:
		await RenderingServer.frame_post_draw
		var pic:=root.get_texture().get_image()
		_verify(pic.get_size()==Vector2i(1280,720),"1280×720")
		_verify(pic.save_png(output+room.zone+"_"+str(data.hero)+"_"+name+".png")==OK,"截图")
		captures+=1


func _open(z: String) -> void:
	room.setup(data,z)
	room.set_process(false)
	_verify(room.backdrop.get_size()==Vector2(1672,941),"室内原图")
	_verify(room.actor==Rooms.PEOPLE[data.hero],"选角一致")
	_verify(room._walkable(room.feet),"进门点")
	for p in Rooms.STAND[z]: _verify(room._walkable(p),"机关可达点")


func _test(z: String,h: String) -> void:
	data={"hero":h,"zone":"outside","marks":{"preserved":true}}
	var count:=closed_count
	var old_wins:=wins
	_open(z)
	await _frame("entry")
	# 顶住柜台后方向键仍能侧移，松键和失焦都不会继续走。
	_key(KEY_W)
	_tick(63)
	_verify(room.feet.y>245. and room.feet.y<314.,"工作台碰撞")
	_key(KEY_D)
	_tick(20)
	_verify(room.feet.x>741.,"对角滑动")
	_key(KEY_W,false)
	_key(KEY_D,false)
	_key(KEY_A)
	_tick(15)
	room._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var stopped:=room.feet
	_tick(10)
	_verify(stopped==room.feet,"失焦清键")
	_key(KEY_E)
	_verify(room.screen_id==-1 and not room.toast.is_empty(),"线索不足提示")
	# 穿过左侧家具旁通道，测试近路和绕行。
	_click(Vector2(254.,492.))
	_tick(101)
	_verify(room.feet.distance_to(Vector2(254.,492.))<1.,"鼠标漫步")
	_go(0)
	_verify(room._seen(0) and not room._done(),"调查左侧")
	await _frame("clue")
	_key(KEY_ESCAPE)
	_verify(closed_count==count+1,"Esc 关一次")
	_open(z)
	_verify(room._seen(0) and not room._seen(2),"记住第一处调查")
	_go(2)
	_go(1)
	_verify(room.screen_id==1,"打开机关")
	_key(KEY_E)
	_verify(not room._done() and not room.message.is_empty(),"错误输入可恢复")
	_click(Rooms.SLOT[0].get_center())
	_tick(18)
	await _frame("puzzle")
	_key(KEY_TAB)
	_verify(room.screen_id<0,"Tab 收起")
	_key(KEY_E)
	_verify(room.screen_id==1,"近身 E")
	_key(KEY_ESCAPE)
	_open(z)
	if z=="town": _verify(room.turned==3,"风轮刻度")
	if z=="yard": _verify(room.points==[1,1,0],"转辙器")
	if z=="port": _verify(room.tank==5 and room.cup==0,"水位")
	_go(1)
	match z:
		"town":
			_key(KEY_A)
			_click(Rooms.CENTER+Vector2(63,-63))
			_verify(room.turned==1,"转东北")
		"yard":
			_key(KEY_2)
			_click(Rooms.SLOT[2].get_center())
			_verify(room.points==Rooms.TRACK,"避开三个红叉")
		"port":
			for k in [KEY_2,KEY_3,KEY_2,KEY_1,KEY_2]:
				_key(k)
				_tick(12)
			_verify(room.tank==4 and room.cup==3,"定量成功")
	_tick(15)
	await _frame("ready")
	if h=="a1": _click(Rooms.TEST.get_center())
	else: _key(KEY_ENTER)
	_tick(29)
	_verify(room.screen_id<0 and room._done() and wins==old_wins+1,"解锁持久变化")
	await _frame("done")
	_go(3)
	_verify(room.screen_id==3 and room._seen(3),"找到信")
	await _frame("letter")
	_key(KEY_SPACE)
	_verify(room.screen_id==-1,"空格收信")
	_go(1)
	_verify(room.screen_id==-1 and wins==old_wins+1,"回访不重复修复")
	_click(Rooms.EXIT.get_center())
	_open(z)
	_tick(20)
	_verify(room._done() and room._seen(3),"跨房间回访")
	_click(Rooms.DOOR.get_center())
	_tick(30)
	_verify(room.is_closed and closed_count==count+4,"点击大门返回")
	_verify(data.zone=="outside" and data.marks.preserved,"外层状态不变")
	for k: String in data.marks:
		if k!="preserved":
			_verify(k.begins_with("room16_") and data.marks[k] is bool and data.marks[k],"存档键 "+k)


func _run() -> void:
	room=Rooms.new()
	root.add_child(room)
	room.closed.connect(_closed)
	room.cue.connect(_cue)
	for h in ["a1","c2"]:
		for z in Rooms.ROOMS: await _test(z,h)
	print("P24_ROOMS checks=",checks," errors=",errors," captures=",captures," solved=",wins," exits=",closed_count)
	room.queue_free()
	await process_frame
	quit(1 if errors else 0)
