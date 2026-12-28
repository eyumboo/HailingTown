extends SceneTree
## 在独立树中核对远征 UI，支持 -- --shots 在隔离 user:// 留帧。
const Run := preload("res://core/dive_run.gd")
const Symbols := preload("res://ui/dive_symbols.gd")
var checks := 0
var errors := 0
var calls := []
var shots := false
var chart: Screen


class Screen extends "res://ui/dive_chart.gd":
	var issues := []
	var boxes: Array[Rect2] = []
	var names := []
	var frames := 0

	func _draw() -> void:
		issues.clear()
		boxes.clear()
		names.clear()
		frames+=1
		super()

	func caption(s: String,center: Vector2,px: int,tone: Color,face: Font=null,stroke:=0,outline:=INK) -> void:
		if s.is_empty(): return
		var font := face if face else heavy
		var dims := Vector2(font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x,px)
		var bounds := Rect2((center-dims/2).round(),dims)
		if px<13 or not VIEW.encloses(bounds): issues.append("超出屏幕 "+s)
		for idx in boxes.size():
			if boxes[idx].intersects(bounds): issues.append("文字重叠 "+names[idx]+" / "+s)
		names.append(s)
		boxes.append(bounds)
		super(s,center,px,tone,face,stroke,outline)


func _initialize() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",label)


func _card(title: String,desc: String,icon: String) -> Dictionary:
	return {"title":title,"desc":desc,"icon":icon}


func _model(page: String,step: int,seed_number := 5) -> Dictionary:
	var forms := preload("res://core/forms.gd")
	var group := []
	for id in ["ember","tide","ex08","ex10","ex24","ex33"]:
		var hp: int = [163,114,65,0,89,207][group.size()]
		group.append({"id":id,"art":forms.art(id,forms.count_for(id)-1),"level":20,"hp":hp,"max_hp":207})
	var route := Run.route({"seed":seed_number})
	var path := []
	var boons := []
	for i in step:
		path.append(route[i][i%route[i].size()])
		if i<5: boons.append(Run.BUFFS[Run.BUFFS.keys()[i]][0])
	var model := {"page":page,"title":"深海远征","subtitle":"航段 %d / 6   ·   选择航向"%(step+1),
		"body":"每段自动保存。撤离或落败时保留一半打捞金币。","step":step,
		"route":route,"path":path,"options":[],"boons":boons,"coins":step*45,
		"relics":mini(2,step/2),"party":group,"bag":Run.PORTIONS.duplicate(),"seed":seed_number}
	match page:
		"port":
			model.subtitle="出航 6 次   ·   通关 3 次   ·   遗物 4 件"
			model.body="六段航线，建议 16–20 级。满血出航，携独立药箱。每段可选一次临时强化，血量和药品随航程保留。"
			model.options=[_card("解缆下潜","首次击败涡轮鲸可获鲸歌铜章和额外 200 金币。","start")]
		"route":
			for id in route[step]:
				model.options.append(_card(Run.MENU[id][0],Run.MENU[id][1],id))
		"draft":
			model.title="潜航强化"
			model.subtitle="第 %d 段完成   ·   三选一"%step
			model.body="只在本次航程中生效，可与之前获得的强化同时使用。"
			for key in ["cell","breaker","shell"]:
				model.options.append(_card(Run.BUFFS[key][0],Run.BUFFS[key][1],key))
		"event":
			var story: Array = Run.STORIES[0]
			model.title=story[0]
			model.subtitle="第 %d 段   ·   陌生的讯号"%(step+1)
			model.body=story[1]
			model.options=[_card(story[2],story[3],"heal"),_card(story[4],story[5],"event")]
		"leave":
			model.title="结束远征"
			model.subtitle="尚未抵达海沟底部"
			model.body="现在返航可带回 75 金币，放弃遗物和本次强化。关闭游戏则保留航程，下次可以继续。"
			model.options=[_card("继续航行","回到当前航段。","back"),_card("确认返航","立即结束本次远征。","quit")]
		"result":
			model.title="鲸歌再起"
			model.subtitle="本航次结算   ·   +510 金币"
			model.body="完成 6 段，带回遗物 2 / 2 件。首航纪念 · 鲸歌铜章   网铃、高级回血药各一"
			model.options=[_card("返回岸上","旅行队伍、装备和背包已还原。","back")]
	return model


func _key(code: Key,pressed:=true,echo:=false) -> void:
	var event := InputEventKey.new()
	event.keycode=code
	event.pressed=pressed
	event.echo=echo
	chart.handle(event)


func _click(at: Vector2,button:=MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position=at
	event.pressed=true
	event.button_index=button
	chart.handle(event)


func _expect(id: String,label: String) -> void:
	_check(calls==([] if id.is_empty() else [id]),label+" "+str(calls))
	calls.clear()


func _screen(tag: String,snap:=false) -> void:
	var frames := chart.frames
	await process_frame
	await process_frame
	_check(chart.frames>frames and chart.names.size()>10,tag+" 绘制")
	_check(chart.issues.is_empty(),tag+" "+str(chart.issues))
	if shots and snap:
		await RenderingServer.frame_post_draw
		var pic := root.get_texture().get_image()
		_check(pic.save_png("user://chart-"+tag+".png")==OK,tag+" 截图")


func _exercise(model: Dictionary,snap: bool) -> void:
	var source := model.duplicate(true)
	var page: String = model.page
	var label := page+str(model.step)
	chart.open(model)
	await _screen(label,snap)
	var n: int = model.options.size()
	_key(KEY_ENTER)
	_expect("0" if n else "",label+" 默认")
	_key(KEY_ENTER,false)
	_key(KEY_ENTER,true,true)
	_key(KEY_3,false)
	_expect("",label+" 持续按键")
	_key(KEY_P)
	_expect("party" if page=="port" else "",label+" 队伍")
	if page=="port":
		_click(chart.CREW.get_center())
		_expect("party",label+" 编队按钮")
	var back := "" if page=="draft" else ("quit" if page=="route" else "back")
	_key(KEY_ESCAPE)
	_expect(back,label+" Esc")
	_click(Vector2(7,17),MOUSE_BUTTON_RIGHT)
	_expect(back,label+" 右键")
	_click(chart.STERN.get_center())
	_expect(back,label+" 返回按钮")
	_click(Vector2(640,700))
	_expect("",label+" 空白处")
	for i in 3:
		_key([KEY_1,KEY_2,KEY_3][i])
		_expect(str(i) if i<n else "",label+" 数字键")
		if i>=n: continue
		_click(chart.option_box(i).get_center())
		_expect(str(i),label+" 选项")
		_key(KEY_DOWN)
		_key(KEY_KP_ENTER)
		_expect(str((i+1)%n),label+" 下一个")
		_key(KEY_LEFT)
		_key(KEY_SPACE)
		_expect(str(i),label+" 上一个")
		if page=="route":
			_click(chart.node_at(model.step,i))
			_expect(str(i),label+" 航点")
			var boat := Rect2(chart._boat_position()-Vector2(46,30),Vector2(92,60))
			var clear := true
			for depth in model.route.size():
				for branch in model.route[depth].size():
					var point := chart.node_at(depth,branch)
					if boat.intersects(Rect2(point+Vector2(-51,41),Vector2(102,29))): clear=false
					if boat.intersects(Rect2(point-Vector2(34,34),Vector2(68,68))): clear=false
			_check(clear,label+" 潜艇与航点不得重叠")
		if not chart._map_page():
			_click(chart.ACCEPT.get_center())
			_expect(str(i),label+" 确认")
		await _screen(label+"-"+str(i),snap and page=="route" and i==1)
	_check(model==source,label+" 未改原数据")


func _run() -> void:
	chart=Screen.new()
	root.add_child(chart)
	chart.action.connect(func(id: String): calls.append(id))
	for key in Symbols.ART:
		var tex := Symbols.get_icon(key)
		_check(tex!=null and tex.get_width()>=12 and tex.get_height()>=12,key+" 像素图")
	await _exercise(_model("port",0),true)
	var closed := _model("port",0)
	closed.options=[]
	closed.party.resize(2)
	await _exercise(closed,false)
	for depth in 6:
		await _exercise(_model("route",depth),true)
	for page in ["draft","event","leave","result"]:
		await _exercise(_model(page,6 if page=="result" else 3),true)
	for number in range(1,21):
		chart.open(_model("route",2+2*(number%2),number))
		_key(KEY_DOWN)
		await _screen("岔路"+str(number))
		_expect("","只切换焦点")
	for codes in [["tide","nerve","edge"],["hunter","pulse","shell"]]:
		var extra_draft := _model("draft",1)
		extra_draft.options.clear()
		for code in codes:
			extra_draft.options.append(_card(Run.BUFFS[code][0],Run.BUFFS[code][1],code))
		chart.open(extra_draft)
		await _screen("buff-"+codes[0],true)
	var long_title := "远".repeat(10)
	for page in ["event","route","draft"]:
		var extra := _model(page,2)
		extra.title=long_title
		extra.subtitle="声".repeat(30)
		extra.body="潜".repeat(65)
		for option in extra.options:
			option.title=long_title
			option.desc="晶".repeat(40)
		chart.open(extra)
		await _screen("长文"+page)
	chart.hide()
	_key(KEY_ENTER)
	_expect("","隐藏面板")
	chart.queue_free()
	await process_frame
	print("P15_CHART checks=%d errors=%d"%[checks,errors])
	quit(0 if errors==0 else 1)
