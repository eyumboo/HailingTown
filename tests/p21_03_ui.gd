extends SceneTree
## P16 已有的文字包围盒记录器，叠加本版十招、操作及成长提示检查。
const Inspect := preload("p16_guide.gd")
const Growth := preload("res://battle/growth.gd")
const Species := preload("res://battle/species.gd")
const Journey := preload("res://core/journey.gd")
const Roster := preload("res://art/duel/roster.gd")
var checks := 0
var errors := 0
var changes := 0
var shots := false


class Comparison extends "res://ui/collection_dialog.gd":
	var labels := Inspect.Labels.new()
	func _draw() -> void:
		labels = Inspect.Labels.new()
		super()
	func caption(s:String,at:Vector2,px:int,color:Color,font:Font=null,stroke:=0,outline:=INK) -> void:
		labels.record(s,at,px,font if font else heavy,stroke)
		super(s,at,px,color,font,stroke,outline)


func _initialize() -> void:
	seed(214031)
	root.set_meta("journey_file","")
	shots = "--shots" in OS.get_cmdline_user_args()
	if shots:
		if DisplayServer.get_name()=="headless":
			quit(2)
			return
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://p21_03"))
	_run.call_deferred()


func _check(ok: bool,label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors<=15: printerr("FAIL ",label)


func _frame(view, title: String, words: Array, save := false) -> void:
	view.queue_redraw()
	await process_frame
	await process_frame
	var line := "|".join(view.labels.words)
	_check(not line.is_empty() and view.labels.issue.is_empty(),title+" 版面 "+view.labels.issue)
	for word in words: _check(line.contains(word),title+" 缺少 "+word)
	if shots and save:
		var img := root.get_texture().get_image()
		_check(img!=null and img.save_png("user://p21_03/"+title+".png")==OK,title+" 输出实机帧")


func _key(view,k: Key) -> void:
	var event := InputEventKey.new()
	event.pressed=true
	event.keycode=k
	view.handle(event)


func _tap(view, box: Rect2, twice := false) -> void:
	var event := InputEventMouseButton.new()
	event.pressed=true
	event.button_index=MOUSE_BUTTON_LEFT
	event.double_click=twice
	event.position=box.get_center()
	view.handle(event)


func _unit(id: String,level: int,stage := 2) -> Dictionary:
	var u := Species.make(id)
	u.level=level
	u.stage=stage
	u.iv=[1,2,3,1,2,3]
	u["trait"]={"name":"坚韧"}
	Growth.ensure(u)
	Growth.auto_spend(u)
	u.hp=u.max_hp
	return u


func _controls(view: Inspect.Detail) -> bool:
	var j := Journey.new()
	j.file_path=""
	var u := _unit("ember",24)
	j.party=[u]
	view.show_unit(u,j)
	view.changed.connect(func():changes+=1)
	await _frame(view,"milestones",["Lv.25","高阶本系招","Lv.30","天赋强化","Lv.35","专属威力 +20%"])
	_key(view,KEY_TAB)
	_key(view,KEY_UP)
	_check(view.pick==9 and view.skills.size()==10,"首行向上到第十招")
	_key(view,KEY_ENTER)
	await _frame(view,"locked",["Lv.25 解锁","达到 Lv.25","未解锁"],true)
	_check(changes==0 and u.moves==Growth.DEFAULT_MOVES,"未解锁不修改")
	for i in 10:
		var box := view._skill_box(i)
		_check(box.end.y < view.EQUIP.position.y and box.position.y>view._slot_box(0).end.y,"十招均在可用区")
		if i: _check(not box.intersects(view._skill_box(i-1)),"选择区域不重叠")
		_tap(view,box)
		_check(view.pick==i,"定位第 %d 招"%(i+1))
	Growth.award(u,Growth.needed(24))
	view.show_unit(u,j)
	_tap(view,view._slot_box(3))
	_tap(view,view._skill_box(9),true)
	_check(changes==1 and u.moves==[0,1,2,9],"双击装备高阶")
	_key(view,KEY_2)
	_tap(view,view._skill_box(8))
	_key(view,KEY_ENTER)
	_check(changes==2 and u.moves==[0,8,2,9],"键盘更换专属")
	_key(view,KEY_K)
	_key(view,KEY_3)
	_key(view,KEY_S)
	_check(changes==3 and u.loadouts[2].moves==u.moves,"第三组保存")
	_key(view,KEY_TAB)
	_key(view,KEY_4)
	_tap(view,view._skill_box(3),true)
	_check(changes==4 and u.moves==[0,8,2,3],"第三组独立")
	_key(view,KEY_K)
	_key(view,KEY_ENTER)
	_check(changes==5 and u.moves==[0,8,2,9],"读回高阶")
	Growth.award(u,99999)
	view.show_unit(u,j)
	await _frame(view,"saved",["炭鳞暴冲+","焰冠流星","已强化","已达等级上限"],true)
	_key(view,KEY_TAB)
	_tap(view,view._skill_box(8))
	await _frame(view,"moves",["专属+","高阶","威力 +20%","物攻 +6","焰冠流星"],true)
	_key(view,KEY_TAB)
	_key(view,KEY_R)
	_check(Growth.free_points(u)==117,"返还 117 点")
	await _frame(view,"stats",["117","已强化","专属威力 +20%"],true)
	_key(view,KEY_4)
	for i in 26: _key(view,KEY_ENTER)
	_key(view,KEY_TAB)
	_check(not view.skills[9].physical and view.skills==Growth.skills(u),"洗点后物理切换为特殊")
	_key(view,KEY_B)
	_key(view,KEY_ENTER)
	_check(9 in u.moves and 8 in u.moves and u.moves==view.advice.moves,"一键配招保留专属和高阶")
	await _frame(view,"suggested",["焰冠流星","炭鳞暴冲+","特攻","威力 +20%"],true)
	_key(view,KEY_U)
	_check(view.training_card!=null and view.training_card.skills.size()==10 and view.training_card.unit==u,"按 U 查看当前个体")
	_key(view,KEY_ESCAPE)
	_check(view.training_card==null,"返回培养")
	view.show_unit(_unit("ember",7,0))
	await _frame(view,"early",["10 级","8 级起可用潮晶"])
	view.show_unit(_unit("ember",11,1))
	await _frame(view,"middle",["20 级","18 级起可用潮晶"])
	return true


func _family_pages(view: Inspect.Detail) -> bool:
	var sky_art := 0
	for id: String in Species.WILD:
		var u := _unit(id,40)
		if not Roster.texture(u.art):
			_check(false,id+" 缺终形图")
			continue
		if id.begins_with("sky"): sky_art+=1
		u.moves.assign([2,8,1,9])
		var before := u.duplicate(true)
		view.show_unit(u)
		view._choose_tab(false)
		_tap(view,view._skill_box(8))
		var skill_words := ["专属+","高阶","威力 +20%","已强化"]
		for skill in view.skills: skill_words.append(skill.name)
		await _frame(view,"moves-"+id,skill_words,id=="sky01")
		view.show_advice()
		await _frame(view,"advice-"+id,[Growth.skill_label(view.skills[8]),"推荐配招"])
		_check(u==before,id+" 重绘不改写")
	_check(sky_art==20,"浮空二十族培养页取图")
	return true


func _run() -> void:
	var view := Inspect.Detail.new()
	root.add_child(view)
	_check(await _controls(view),"技能页操作流程")
	_check(await _family_pages(view),"全家族页面")
	view.queue_free()
	await process_frame
	var j := Journey.new()
	j.file_path=""
	var u := _unit("ember",40)
	u.moves.assign([2,8,1,9])
	j.party=[u,_unit("tide",29)]
	var team := Inspect.Team.new()
	root.add_child(team)
	team.browse(j)
	await _frame(team,"team",["Lv.40","炭鳞暴冲+","焰冠流星"],true)
	team.queue_free()
	await process_frame
	var dialog := Comparison.new()
	root.add_child(dialog)
	dialog.compare(u,j.party[1])
	await _frame(dialog,"compare",["天赋+","物攻 +6","Lv.29","+3"],true)
	dialog.queue_free()
	await process_frame
	var card := Inspect.Card.new()
	root.add_child(card)
	card.open(u,false)
	await _frame(card,"card",["炭鳞暴冲+","焰冠流星","Lv.25"],true)
	card.queue_free()
	await process_frame
	print("P21_03_UI checks=",checks," errors=",errors)
	quit(1 if errors else 0)
