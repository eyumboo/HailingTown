extends SceneTree
## 用隔离存档验证跨系统操作，未把界面快捷键或稀有率做成正式档的开关。
const Trip=preload("res://core/journey.gd")
const Growth=preload("res://battle/growth.gd")
const Ultimate=preload("res://battle/ultimate.gd")
const Habitats=preload("res://core/habitats.gd")
const Forms=preload("res://core/forms.gd")
var ui
var errors:=0
var checks:=0
var path:="user://sky-hooks-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]


func _initialize()->void:
	seed(674211)
	root.set_meta("journey_file",path)
	root.set_meta("review_file","")
	root.set_meta("audio_file","")
	root.set_meta("rare_review_file","")
	_run.call_deferred()


func _check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		push_error("P21 "+label)


func _key(key:int)->void:
	for pressed in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=key
		e.pressed=pressed
		root.push_input(e,true)


func _shot(label:String)->void:
	if "--shots" not in OS.get_cmdline_user_args(): return
	await process_frame
	await RenderingServer.frame_post_draw
	var out:=ProjectSettings.globalize_path("res://../build").simplify_path() if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().get_base_dir()
	_check(root.get_texture().get_image().save_png(out.path_join("Hailing-v0.2.14-"+label+".png"))==OK,label)


func _catalog()->void:
	var family:={}
	var powers:={}
	var count:={}
	for i in range(1,21):
		var id:="sky%02d"%i
		var zone:=Habitats.zone(id)
		_check(Habitats.IDS[67+i]==id and Habitats.zones(id)==[zone] and ui.sky.Layout.NESTS[zone].has(id),"独立巢位 "+id)
		var a:Dictionary=ui.sky.fighter(id,35)
		var move:Dictionary=Growth.skills(a)[8]
		var ultimate:=Ultimate.info(id)
		_check(not family.has(move.name) and not powers.has(ultimate.name),"专属和终极招式 "+id)
		family[move.name]=true
		powers[ultimate.name]=true
		var element:String=move.element
		count[element]=count.get(element,0)+1
		_check(move.upgraded and move.power==Growth.upgraded_power(move.base_power) and a.moves.has(8) and a.moves.has(9),"35级配招 "+id)
		for lv in [9,10,19,20,24,25,34,35,40]:
			var unit:Dictionary=ui.sky.fighter(id,lv)
			_check(unit.stage==int(lv>=10)+int(lv>=20) and unit.name==Forms.title(id,unit.stage),"等级与进化 "+id+" "+str(lv))
			_check(Growth.valid_moves(unit,unit.moves) and unit.moves.has(9)==(lv>=25) and Growth.free_points(unit)==0,"合法自动加点 "+id)
			_check(Growth.skills(unit)[8].get("upgraded",false)==(lv>=35),"专属强化 "+id)
	_check(count.size()==10 and count.values().all(func(n): return n==2),"十系各两族")


func _guide()->void:
	_key(KEY_F)
	var g=ui.guide
	_check(g!=null and g._pages.size()==23,"图鉴全页")
	if g==null: return
	_key(KEY_C)
	_check(g.progress and g._stamp(87).end.y<570 and g._stamp(99).end.y<570 and g._stamp(119).end.y<570,"末行可选")
	await _shot("collection")
	_key(KEY_C)
	for i in 4:
		_key(KEY_G)
		for step in 3: _key(KEY_DOWN)
		_key(KEY_RIGHT)
		if i==1: await _shot("world-filter")
		_check(g.filter_panel.count==[76,28,16,6][i],"世界筛选人数 "+str(i))
		_key(KEY_ENTER)
		var ids:=[]
		for page in g._pages: ids.append_array(page)
		_check(ids==[range(68)+[90,92,94,95,96,98,114,115],range(68,88)+[88,89,91,93,97,99,116,117],range(100,114)+[118,119],range(114,120)][i],"世界筛选序号 "+str(i))
	await _shot("sky-guide")
	_key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK,"关闭图鉴")


func _fight(id:String,mode:String)->void:
	var j=ui.journey
	var key:String=j.zone+"/"+id
	j.hunt._live[key]=mode=="rare"
	var inventory:Dictionary=j.bag.duplicate(true)
	ui._start_match(id)
	var d=ui.duel
	_check(d!=null,"进入野战")
	if d==null: return
	d.set_process(false)
	_check(d.wild_assist==(mode=="known"),"遭遇保护 "+mode)
	for t in 800:
		if d.runner.phase=="choice" and d.intro_left<=0: break
		d._process(.05)
	_check(d.runner.phase=="choice","到达行动回合 "+mode)
	await _shot("wild-"+mode)
	if mode=="rare":
		_key(KEY_F7)
		_check(not d.wild_assist and d.state.teams[1][0].rare,"珍稀禁止自动")
		_key(KEY_F)
	else:
		if mode=="new":
			_key(KEY_F7)
			_check(d.wild_assist,"手动开启单场")
		_key(KEY_RIGHT)
		_check(not d.wild_assist,"方向键接管")
		_key(KEY_F7)
		_key(KEY_F7)
		_check(not d.wild_assist,"手动停止")
		_key(KEY_F7)
	for t in 8000:
		if d.runner.phase=="result": break
		if mode=="rare" and d.runner.phase=="choice": _key(KEY_F)
		d._process(.08)
	_check(d.runner.phase=="result" and (d.state.outcome=="won" if mode!="rare" else d.state.outcome=="escaped"),"自动获胜或手动逃跑 "+mode+" "+str(d.state.outcome))
	if d.state.outcome=="won": inventory.potion+=1
	_check(j.bag==inventory,"只获得对应掉落，不自动用药或投铃")
	if d.runner.phase!="result": return
	_key(KEY_ENTER)
	if ui.comic!=null: _key(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK and j.zone=="cloudfield","战后回到原区域")


func _run()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_catalog()
	_key(KEY_ENTER)
	var j=ui.journey
	_key(KEY_F5)
	_check(ui.slot_view!=null and not ui.explorer._active,"走动中打开备份")
	_key(KEY_ESCAPE)
	_check(ui.slot_view==null and ui.explorer._active,"退出备份")
	await _guide()
	for id in ["sky01","sky04","sky05"]:
		j.storage.append(ui.sky.fighter(id,40))
		j.discover(id)
	j.exchange_units(0,0)
	j.marks.bay_portal=true
	j.marks.bay_boss=true
	_key(KEY_F4)
	_key(KEY_V)
	_key(KEY_3)
	_key(KEY_T)
	_key(KEY_ESCAPE)
	var copy:=Trip.new()
	copy.restore(path)
	_check(copy.loaded and copy.marks.has("wild_assist") and ui.sky.pinned(copy)=="cloudfield","普通自动与航标跨重启")
	ui._go("cloudfield",ui.sky.Layout.SPAWN.cloudfield)
	await _fight("sky02","new")
	if not errors: await _fight("sky01","known")
	if not errors: await _fight("sky04","rare")
	copy=Trip.new()
	copy.restore(path)
	_check(copy.loaded and copy.zone=="cloudfield" and copy.marks.has("wild_assist") and ui.sky.pinned(copy)=="","战斗结算后存档")
	print("P21_00 checks=",checks," errors=",errors)
	quit(1 if errors else 0)
