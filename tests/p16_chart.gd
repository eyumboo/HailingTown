extends SceneTree
## 局内模型均为内存数据，-- --shots 只向独立的 user:// 输出画面。
const Run := preload("res://core/dive_run.gd")
const Forms := preload("res://core/forms.gd")
const Symbols := preload("res://ui/dive_symbols.gd")

class Chart extends "res://ui/dive_chart.gd":
	var segments := {}
	var collisions := []
	var tick := 0

	func _draw() -> void:
		segments.clear()
		collisions.clear()
		tick+=1
		super()

	func caption(s: String,at: Vector2,px: int,tint: Color,font: Font=null,stroke:=0,outline:=INK) -> void:
		var face := font if font else heavy
		var dim := Vector2(face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x,px)
		var box := Rect2((at-dim*0.5).round(),dim)
		if not VIEW.encloses(box) or px<13: collisions.append("越界 "+s)
		for rect in segments:
			if rect.intersects(box): collisions.append(segments[rect]+" / "+s)
		segments[box]=s
		super(s,at,px,tint,font,stroke,outline)


var checks := 0
var errors := 0
var board: Chart
var signals := []
var shots := false


func _initialize() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",label)


func _expect(id: String,label: String) -> void:
	_check(signals==([id] if not id.is_empty() else []),label+" "+str(signals))
	signals.clear()


func _box(id: String,parts: Array) -> Dictionary:
	return {"icon":id,"title":parts[0],"desc":parts[1]}


func _data(page: String,layer:=0,old:=false) -> Dictionary:
	var nodes := Run.route({"seed":4,"chart":0 if old else 1})
	var path := []
	for i in layer: path.append(nodes[i][i%nodes[i].size()])
	var crew := []
	for id in ["tide","ember","ex18","ex44","ex45","ex01"]:
		crew.append({"id":id,"art":Forms.art(id,Forms.count_for(id)-1),"hp":154,"max_hp":254,"level":20})
	var data := {"page":page,"title":"深海远征","subtitle":"航段 %d / 6   ·   选择航向"%(layer+1),
		"body":"选择前往的地点，按航段保存。","difficulty":0 if old else 2,"chart":0 if old else 1,
		"route":nodes,"path":path,"step":layer,"party":crew,"testing":not old,
		"boons":[],"boon_ids":[],"coins":405,"relics":2,"bag":Run.PORTIONS.duplicate(),
		"stats":{"wins":13,"hard_wins":4,"master_wins":2,"best_depth":2},"options":[]}
	match page:
		"port":
			data.subtitle="出航 21 次   ·   通关 13 次   ·   遗物 21 件"
			data.testing=false
			data.erase("difficulty")
			data.body="六段航线，建议 16–20 级。满血出航，携独立药箱。每段可选一次临时强化，血量和药品随航程保留。"
			data.options=[_box("start",["解缆下潜","首次击败涡轮鲸可获鲸歌铜章和额外 200 金币。"])]
		"route":
			for id in nodes[layer]: data.options.append(_box(id,Run.MENU[id]))
		"draft":
			data.title="潜航强化"
			data.body="只在本次航程中生效，可与之前获得的强化同时使用。"
		"result":
			data.extra="强化 +130   ·   难度 +675"
			data.title="鲸歌再起"
			data.subtitle="本航次结算   ·   +1350 金币"
			data.body="完成 6 段，带回遗物 2 / 2 件。网铃、高级回血药各一"
			data.options=[_box("back",["返回岸上","旅行队伍、装备和背包已还原。"])]
	return data


func _cards(data: Dictionary,start: int,n: int) -> void:
	data.boons=[]
	data.boon_ids=[]
	for code in Run.BUFFS.keys().slice(start,start+n):
		data.boons.append(Run.BUFFS[code][0])
		data.boon_ids.append(code)


func _key(key: Key) -> void:
	var event := InputEventKey.new()
	event.pressed=true
	event.keycode=key
	board.handle(event)


func _click(at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position=at
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	board.handle(event)


func _frame(tag: String,snapshot:=false) -> void:
	var stamp := board.tick
	await process_frame
	await process_frame
	_check(stamp!=board.tick and not board.segments.is_empty(),tag+" 绘制")
	_check(board.collisions.is_empty(),tag+" "+str(board.collisions))
	if shots and snapshot:
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png("user://awakening-%s.png"%tag)==OK,tag+" 截图")


func _harbour() -> void:
	var data := _data("port")
	var before := data.duplicate(true)
	board.open(data)
	_check(board.difficulty==0,"默认普通")
	for i in 3:
		await _frame("port"+str(i),true)
		_check(board.difficulty==i,"右键切档")
		_check(board._wins(i)==[7,4,2][i],"档位通关次数")
		for j in 3:
			var token: String = ["前哨","精英","巨鲸"][j]+" %d级"%[[13,16,17],[15,18,19],[17,20,20]][i][j]
			_check(token in board.segments.values(),"档位等级 "+token)
		_key(KEY_RIGHT)
	_check(board.difficulty==0,"右键循环")
	_key(KEY_LEFT)
	_check(board.difficulty==2,"左键循环")
	_expect("","切档不出发")
	for i in 3:
		_click(board.difficulty_box(i).get_center())
		_check(board.difficulty==i,"鼠标切档")
		_expect("","点击难度不出发")
		_key(KEY_ENTER)
		_expect("0","按回车出航")
		_click(board.option_box(0).get_center())
		_expect("0","出航按钮")
	_check(data==before,"不改港口模型")
	_click(board.CREW.get_center())
	_expect("party","队伍")
	data.difficulty=2
	board.open(data)
	_check(board.difficulty==2,"回到港口保留选择")
	data.options=[]
	board.open(data)
	_key(KEY_1)
	_key(KEY_ENTER)
	_expect("","未解锁不出发")


func _forks() -> void:
	for layer in 6:
		var data := _data("route",layer)
		_cards(data,0,layer)
		board.open(data)
		_check(board.route[3]==["station","sky"],"新航线")
		for i in data.options.size():
			_click(board.node_at(layer,i))
			_expect(str(i),"选节点")
			_key(KEY_LEFT)
			_key(KEY_RIGHT)
			_check(board.difficulty==2 and board.selected==i,"出发后只切焦点")
			var p := board._boat_position()
			var boat := Rect2(p-Vector2(46,30),Vector2(92,60))
			var clear := true
			for depth in 6:
				for branch in board.route[depth].size():
					var point := board.node_at(depth,branch)
					if boat.intersects(Rect2(point-Vector2(34,34),Vector2(68,68))): clear=false
					if boat.intersects(Rect2(point+Vector2(-51,41),Vector2(102,29))): clear=false
			_check(clear,"图标分离 "+str(layer)+"/"+str(i))
			await _frame("leg"+str(layer)+"-"+str(i),layer in [2,3,4])
			_click(board.option_box(i).get_center())
			_expect(str(i),"卡片与地图一致")
			if layer==3 and ResourceLoader.exists(board.WINDOWS.sky):
				_check(board._branches.has("sky") and board._branches.has("station"),"两张预览")
	var old := _data("route",3,true)
	old.erase("difficulty")
	board.open(old)
	await _frame("legacy",true)
	_check(board.difficulty==0 and board.route[3]==["station"],"V11 旧线")
	_check("旧线 · 普通" in board.segments.values(),"明确标示旧线")
	_key(KEY_2)
	_expect("","旧线不可进入星砂天井")


func _draft() -> void:
	var textures := []
	_check(Run.BUFFS.size()==24,"强化池")
	for i in range(0,24,3):
		var data := _data("draft",4)
		for code in Run.BUFFS.keys().slice(i,i+3):
			var texture := Symbols.get_icon(code)
			_check(texture and not texture in textures and code in Symbols.ART,code+" 独立图标")
			textures.append(texture)
			data.options.append(_box(code,Run.BUFFS[code]))
		board.open(data)
		await _frame("draft"+str(i),i in [6,12,15,18,21])
		_key(KEY_3)
		_expect("2","新强化")
	var row := _data("route",5)
	_cards(row,14,10)
	board.open(row)
	_check(board.fresh==9,"获得的强化高亮")
	await _frame("deck",true)
	_click(board.BOONS.get_center())
	_check(board.review,"点击查看清单")
	await _frame("list",true)
	for boost in row.boons:
		_check(boost in board.segments.values(),"清单含 "+boost)
	_key(KEY_2)
	_key(KEY_ESCAPE)
	_check(not board.review,"Esc 收起清单")
	_expect("","清单不触发航图")
	_key(KEY_H)
	_check(board.review,"H 展开清单")
	_click(board.CLOSE_BOONS.get_center())
	_check(not board.review,"收起按钮")
	for i in range(1,6):
		_cards(row,i,i)
		board.open(row)
		_key(KEY_H)
		await _frame("guide"+str(i),i==5)
		_key(KEY_H)
		_expect("","键盘查看强化不改变航程")


func _run() -> void:
	board=Chart.new()
	root.add_child(board)
	board.action.connect(func(id: String): signals.append(id))
	await _harbour()
	await _forks()
	await _draft()
	_check(Run.STORIES.size()==12,"事件池")
	for i in Run.STORIES.size():
		var source: Array = Run.STORIES[i]
		var data := _data("event",2)
		data.title=source[0]
		data.body=source[1]
		data.options=[_box("supply",source.slice(2,4)),_box("coin",source.slice(4,6))]
		board.open(data)
		await _frame("event"+str(i),i==9)
		_click(board.option_box(1).get_center())
		_expect("1","事件选择")
	var result := _data("result",6)
	_cards(result,10,5)
	board.open(result)
	await _frame("result",true)
	_check(result.extra in board.segments.values(),"结算分项")
	_check("大师通关 2 次    ·    最高 大师" in board.segments.values(),"档位纪录")
	board.queue_free()
	await process_frame
	print("P16_CHART checks=%d errors=%d"%[checks,errors])
	quit(0 if errors==0 else 1)
