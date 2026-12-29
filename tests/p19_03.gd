extends SceneTree
## 单独运行，不读写旅行档。--shots 在隔离的可渲染窗口导出部分实战帧。
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Catalog := preload("res://art/rare/catalog.gd")
const Portrait := preload("res://ui/unit_portrait.gd")
const Actor := preload("res://art/rare/field_actor.gd")
const Ultimate := preload("res://battle/ultimate.gd")
const Duel := preload("res://battle/duel.gd")
const Screen := preload("p17_bui.gd").Screen
const SUBJECTS := ["ember","tide","ex26","ex44","ex50","ex18","ex38","ex42","ex23","ex41"]
var c: Screen
var shots := false
var checks := 0
var failures := 0
var forms := 0
var results := []
var saved := 0


class Evolution:
	extends "res://ui/evolution.gd"
	var title_bottom := 0.
	var prompt_top := 0.

	func _draw() -> void:
		title_bottom = 0.
		prompt_top = 0.
		super()

	func caption(value:String, at:Vector2, px:int, color:Color, face:Font=null, stroke:=0, outline:=INK) -> void:
		if value==current: title_bottom=at.y+px*.5+stroke
		if value.contains("进化成了"): prompt_top=at.y-px*.5
		super(value,at,px,color,face,stroke,outline)


func _initialize() -> void:
	root.set_meta("journey_file","")
	shots = "--shots" in OS.get_cmdline_user_args()
	seed(120319)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks+=1
	if ok: return
	failures+=1
	if failures<20: printerr("FAIL ",label)


func _sample(id: String, stage := -1, rare := true, level := 20) -> Dictionary:
	var unit := Species.make(id)
	unit.stage = Growth.Forms.count_for(id)-1 if stage<0 else stage
	unit.level = level
	unit.iv = [2,2,2,2,2,2]
	unit["trait"]={"name":"坚韧"}
	if rare: unit.rare = true
	Growth.ensure(unit)
	Growth.auto_spend(unit)
	Growth.equip(unit,3,Growth.SIGNATURE_INDEX)
	if level>=25: _check(Growth.equip(unit,1,9),id+" 高阶配招")
	unit.hp = unit.max_hp
	return unit


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.pressed=true
	event.keycode=code
	c.handle_input(event)


func _choice() -> void:
	for i in 40:
		if c.runner.phase in ["choice","replace","result"]: break
		c._process(3.)
	_check(c.runner.phase=="choice","可控时停在选招")


func _record(page: String) -> void:
	if not shots: return
	var image := root.get_texture().get_image()
	_check(image!=null and image.save_png("user://p19_03/"+page+".png")==OK,"帧图 "+page)
	saved+=1


func _frame(page: String, words := [], layout := true, record := true) -> void:
	var frames := c.frames
	var frozen := c.runner.snapshot()
	c.queue_redraw()
	await process_frame
	await process_frame
	_check(c.frames>frames and frozen==c.runner.snapshot(),page+" 重绘只读")
	if layout: _check(c.issues.is_empty(),page+" "+", ".join(c.issues))
	for word in words:
		_check(" ".join(c.labels).contains(word),page+" 缺少 "+word)
	if record: _record(page)


func _catalog() -> void:
	var bay_forms := 0
	var sky_forms := 0
	var bloom_forms := 0
	var amber_forms := 0
	var ids := Catalog.ids()
	_check(ids.size()==120 and Species.WILD.size()==120 and Species.WILD.all(func(id): return ids.count(id)==1),"普通及珍稀图册和冒险名单一致")
	for id in ids:
		var normal := Duel.new()
		var rare := Duel.new()
		var party := [_sample(id)]
		seed(42)
		normal.start_wild(party,id,8)
		seed(42)
		rare.start_wild(party,id,8,true)
		var a := normal.snapshot()
		var b := rare.snapshot()
		_check(b.teams[1][0].erase("rare") and b==a,id+" 野战仅标签不同")
		_check(normal.chance()==rare.chance() and rare.chance()==25,id+" 同捕获率")
		for stage in Growth.Forms.count_for(id):
			forms+=1
			if id.begins_with("bay"): bay_forms+=1
			if id.begins_with("sky"): sky_forms+=1
			if id.begins_with("bud"): bloom_forms+=1
			if id.begins_with("sun"): amber_forms+=1
			var threshold := 0 if id in ["sun15","sun19"] or stage==Growth.Forms.count_for(id)-1 else (stage+1)*10
			_check(Growth.Forms.threshold(id,stage)==threshold and Growth.Forms.crystal_level(id,stage)==maxi(0,threshold-2),id+" 进化与潮晶门槛")
			var sample := _sample(id,stage)
			var plain := _sample(id,stage,false)
			var spec := Actor.appearance(sample)
			var name := "%s/%d"%[id,stage]
			_check(plain.stats==sample.stats and plain.moves==sample.moves,name+" 养成一致")
			_check(Actor.appearance(plain).is_empty() and Portrait.texture(sample)==spec.rare and spec.rare!=Portrait.texture(plain),name+" 个体贴图")
			_check(Rect2(Vector2.ZERO,spec.rare.get_size()).encloses(Actor.portrait(spec)),name+" 头像在贴图内")
			for side in 2:
				var dim := Actor.dimensions(spec)
				_check(dim.is_finite() and dim.x>0 and dim.y>0 and dim.x<=286 and dim.y<=228 and Actor.facing(spec,side)==(spec.left==(side==0)),name+" 战场朝向和大小")
				for kind in ["idle","switch","attack","hurt","signature","ultimate"]:
					var event := {"kind":"switch" if kind=="switch" else "attack","side":(1-side if kind=="hurt" else side),"damage":1,"ko":false,
						"signature":kind=="signature","ultimate":kind=="ultimate","hits":3}
					var rig := Actor.new()
					rig.prepare(spec,side,{} if kind=="idle" else event,.42,.64,.7,true)
					_check(rig.act==("move" if kind=="switch" else kind) and rig.sprite.size()==289 and rig.atlas==spec.rare.atlas,name+kind+" 骨架")
					if rig.skill: _check(rig.hits==3 and rig.p==rig.hit and rig.connected,name+kind+" 真实段数与命中时间")
	_check(forms==344 and forms-bay_forms-sky_forms-bloom_forms-amber_forms==164 and amber_forms==54 and bloom_forms==36 and bay_forms==30 and sky_forms==60,"原 164 阶段、遗湾 30 阶段、浮岛 60 阶段、腹地 36 阶段、沙海与列传 54 阶段")


func _wild() -> void:
	c.item_bag={"net":2,"lure":1,"potion":2}
	var team := [_sample("ex26"),_sample("ex26",0,false),_sample("ex44"),_sample("ex50"),_sample("ember"),_sample("tide")]
	c.start_wild(team,"ember",2,"meadow",true)
	var opening := c.state.duplicate(true)
	_check(opening.teams[1][0].rare and is_equal_approx(c.intro_left,1.5),"珍稀开场")
	c._process(.69)
	await _frame("01-encounter",["珍 稀 形 态","炭团獾","黑曜熔核"])
	_key(KEY_C)
	_key(KEY_1)
	_key(KEY_ESCAPE)
	c._process(4)
	_check(c.runner.paused and c.intro_left>0 and c.runner.snapshot()==opening,"不会误触")
	_key(KEY_ESCAPE)
	_key(KEY_SPACE)
	_check(c.intro_left==0 and c.runner.snapshot()==opening,"可跳过入场")
	_choice()
	await _frame("02-field",["珍稀 · 黑曜熔核","潮铃捕获","25%"])
	c.rare_skin=true
	await _frame("03-skin",["珍稀 · 黑曜熔核","潮铃捕获","25%"])
	_key(KEY_5)
	_check(c.switch_panel!=null,"换人栏")
	await _frame("04-reserve")
	_key(KEY_ESCAPE)
	_key(KEY_I)
	await _frame("05-medicine")
	_key(KEY_ESCAPE)
	_key(KEY_H)
	await _frame("06-status",["出战状态"])
	_key(KEY_ESCAPE)
	var foe: Dictionary = c.runner._duel._teams[1][0]
	foe.hp=1
	c._sync()
	_check(c.moves[5].chance==95,"潮铃一血无必捕")
	await _frame("06-warning",["珍稀个体将消失"])
	_key(KEY_B)
	_check(c.moves[5].chance==100,"网铃普通加成")
	_key(KEY_C)
	c._process(.44)
	await _frame("07-capture",["网铃"])
	c._process(2.)
	_check(results.size()==1 and results[0].outcome=="caught" and results[0].teams[1][0].rare,"捕获返回珍稀个体")
	await _frame("08-caught",["珍稀捕获","黑曜熔核","查看新伙伴"])
	_key(KEY_B)
	await _frame("09-stats",["战斗统计"])
	_key(KEY_ESCAPE)
	c.rare_skin=false
	c.tools.prefs.simple=true
	c.start_wild(team,"ex50",1,"meadow",true)
	_check(c.intro_left==0 and c.state.teams[1][0].rare,"简化入口保留珍稀身份")
	_choice()
	c.runner._duel._teams[1][0].hp=1
	c._sync()
	var slot := -1
	for i in 4:
		if c.moves[i].enabled and c.moves[i].get("damage",0)>0:
			slot=i
			break
	_check(slot>=0,"可击败")
	c._submit(slot)
	c._process(3.)
	_check(c.runner.phase=="result" and c.state.outcome=="won" and c.state.teams[1][0].hp==0,"击败无保护")
	_check(results.size()==2 and not c._can_retry(),"击败不重试")
	c.tools.prefs.simple=false
	c.start_wild(team,"reed",1,"meadow")
	_check(c.intro_left==0 and not c.state.teams[1][0].get("rare",false),"旧接口仍为普通")
	_choice()
	_key(KEY_5)
	_key(KEY_2)
	c._process(.13)
	_check(c._visible_unit(0).get("rare",false),"同族换人前")
	c._process(.18)
	_check(not c._visible_unit(0).get("rare",false),"同族换人后")
	await _frame("10-switch")
	c._process(2.)
	_choice()
	_key(KEY_F)
	c._process(3.)
	_check(c.state.outcome=="escaped","逃跑")


func _more_modes() -> void:
	# 单侧回合固定为敌方。实际施招和扣血由对战层执行。
	var team := [_sample("ember"),_sample("ex44")]
	var rival := _sample("ex26")
	c.start_trainer(team,[rival])
	c.runner._duel._battle._bars[1]=100
	c.runner._resume_battle()
	c.fill_ultimate(1)
	var prior := c.runner.snapshot()
	var move: Dictionary = c.runner._duel.resolve_ultimate(1)
	_check(not move.is_empty() and move.side==1,"右方终极技")
	if not move.is_empty():
		c.runner._animate(prior,move)
		c._sync()
		c._process(.34)
		await _frame("11-right-eye",["跳过演出"],false)
		c._process(1.36)
		await _frame("12-right-cast")
		var rig := c._rare_caster
		_check(rig.to_field.x.x<0 and (rig.to_field*rig.point).x<400,"右方镜像投向左方")
	c.start_boss(team)
	_choice()
	c._choose_target(1)
	c.fill_ultimate()
	_key(KEY_U)
	c._process(1.76)
	await _frame("13-boss")
	var caster := c._rare_caster
	_check(caster!=null and c.runner.event.part==1 and
		(caster.to_field*caster.point).is_equal_approx(c._target_point(c.runner.event)),"部位由出手快照定位")
	c.start_trainer(team,[rival])
	_choice()
	_key(KEY_R)
	await _frame("14-relay")
	_key(KEY_ENTER)
	_check(c.runner.phase=="action" and c.runner.event.kind=="relay","接力成功")
	c._process(.33)
	await _frame("15-receive")
	_check(c._visible_unit(0).id=="ex44" and c._visible_unit(0).rare,"珍稀接棒")
	team[0].hp-=36
	team[1].hp-=26
	c.item_bag={"group":1}
	c.start_trainer(team,[rival])
	_choice()
	_check(c.runner.submit_special("group",0),"全队药")
	c._sync()
	c._process(.35)
	await _frame("16-group",["全队共恢复"])


func _actions() -> void:
	c.tools.ultimate_mode=0
	for id in Catalog.ids():
		var high_level: bool = id.begins_with("sky") or id.begins_with("bud")
		var team := [_sample(id,-1,true,40 if high_level else 20),_sample("ex50")]
		team[0].hp-=32
		team[1].hp-=19
		c.start_trainer(team,[_sample("crag",0,false)])
		_choice()
		c.fill_ultimate()
		var move := c.ultimate_move
		_check(move.enabled and move.name==Ultimate.DATA[id].name,id+" 可释放")
		_key(KEY_U)
		c._process(.34)
		await _frame(id+"-eye",["跳过演出"],false,id in SUBJECTS)
		var rig := c._rare_caster
		_check(c._in_cutin() and rig!=null and rig.id==id and rig.ult,id+" 稀有终极演出")
		c._process(.56)
		await _frame(id+"-cast",[move.name],false,id in SUBJECTS)
		c._process(.829)
		await _frame(id+"-hit",[],true,id in SUBJECTS)
		rig=c._rare_caster
		_check(rig.hits==move.hits and rig.support==(move.kind=="support") and rig.hit==.64,id+" 真实终极命中")
		if rig.support: _check(rig.point==rig.body and c.runner.event.total_heal==move.total_heal,id+" 支援")
		else: _check(rig.point==rig.target and c.runner.event.damage==move.damage,id+" 伤害")
		c._process(3.)
		c.start_trainer(team,[_sample("crag",0,false)])
		_choice()
		c.runner._duel._battle._ep[0][0]=5
		c._sync()
		_check(c.moves[3].enabled and c.moves[3].signature,id+" 真专属")
		if high_level:
			var plain := _sample(id,-1,false,40)
			_check(team[0].stats==plain.stats and Growth.skills(team[0])==Growth.skills(plain),id+" 满级普通与珍稀同养成")
			_check(c.moves[3].get("upgraded",false) and c.moves[1].get("advanced",false),id+" 强化招与高阶招共存")
		var preview: Dictionary=c.moves[3]
		_key(KEY_4)
		_check(c.runner.event.damage==preview.damage and c.runner.event.get("upgraded",false)==high_level,id+" 实伤和强化标记")
		c._process(.42)
		await _frame(id+"-signature",[],false,id in SUBJECTS)
		c._process(.95)
		await _frame(id+"-attack",[],true,id in SUBJECTS)
		rig=c._rare_caster
		_check(rig!=null and rig.act=="signature" and rig.hits==c.runner.event.get("hits",1),id+" 真实专属段数")
		c._process(4.)


func _evolution() -> void:
	var evo := Evolution.new()
	root.add_child(evo)
	evo.set_process(false)
	c.hide()
	for id in Catalog.ids():
		for dst in range(1,Growth.Forms.count_for(id)):
			var first := Catalog.get_form(id,dst-1)
			var second := Catalog.get_form(id,dst)
			evo.play([{"id":id,"rare":true,"from":dst-1,"to":dst},{"id":id,"from":dst-1,"to":dst}])
			_check(evo.before==first.rare and evo.after==second.rare and evo.detail==[first.eye,second.eye,second.title],id+" 珍稀进化")
			if id=="ember" and dst==1:
				for at in [2.245,2.26,2.30,2.34,2.39,2.44,2.49,3.45]:
					evo.time=at
					evo.queue_redraw()
					await process_frame
					await process_frame
					_check(evo.title_bottom>0 and evo.prompt_top-evo.title_bottom>20.,"横幅与说明间距 "+str(at))
					_record(id+"-arrival-"+str(at))
			if id in SUBJECTS and dst==second.count-1:
				for at in [1.32,3.65]:
					evo.time=at
					evo.queue_redraw()
					await process_frame
					await process_frame
					_record(id+"-evo-"+str(at))
			evo.index=1
			evo._show_event()
			_check(evo.before==first.normal and evo.after==second.normal and evo.rare_title.is_empty(),id+" 连续进化恢复普通版")
	evo.queue_free()


func _run() -> void:
	if shots:
		if DisplayServer.get_name()=="headless":
			quit(2)
			return
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://p19_03"))
	c=Screen.new()
	root.add_child(c)
	c.set_process(false)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.battle_speed=1
	c.wild_finished.connect(func(s): results.append(s))
	_catalog()
	await _wild()
	await _more_modes()
	await _actions()
	await _evolution()
	print("P19_03 checks=%d failures=%d forms=%d frames=%d screenshots=%d"%[checks,failures,forms,c.frames,saved])
	quit(1 if failures else 0)
