extends SceneTree
## 仅内存里的旅行与伙伴。用真实字体、技能表、演出和装备目录做隔离回归。
const Journey := preload("res://core/journey.gd")
const Gear := preload("res://core/gear.gd")
const Forms := preload("res://core/forms.gd")
const Loadouts := preload("res://core/loadouts.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Relay := preload("res://battle/relay.gd")
const Ultimate := preload("res://battle/ultimate.gd")
const Guide := preload("res://ui/field_guide.gd")
const Advice := preload("res://ui/training_advice.gd")
const Party := preload("res://ui/party_view.gd")
const Roster := preload("res://art/duel/roster.gd")
const SAMPLE := {"ember":"熔炉暴走","tide":"潮汐回响","ex18":"万雷震鼓","ex44":"深海寂静","ex45":"血色花海"}
var checks:=0
var errors:=0
var changes:=0
var shown:=0


class Labels:
	var words:=PackedStringArray()
	var boxes:Array[Rect2]=[]
	var issue:=""
	func record(s:String,at:Vector2,px:int,font:Font,stroke:int) -> void:
		var extent:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
		var box:=Rect2((at-extent/2).round(),extent).grow(stroke)
		if not Rect2(0,0,1280,720).encloses(box): issue=s+" 超出窗口"
		for i in boxes.size():
			if boxes[i].intersects(box): issue=words[i]+" / "+s
		words.append(s)
		boxes.append(box)


class Card extends "res://ui/training_card.gd":
	var labels:=Labels.new()
	func _draw() -> void:
		labels=Labels.new()
		super()
	func caption(s:String,at:Vector2,px:int,color:Color,font:Font=null,stroke:=0,outline:=INK) -> void:
		labels.record(s,at,px,font if font else heavy,stroke)
		super(s,at,px,color,font,stroke,outline)


class Detail extends "res://ui/growth_view.gd":
	var labels:=Labels.new()
	func _draw() -> void:
		labels=Labels.new()
		super()
	func caption(s:String,at:Vector2,px:int,color:Color,font:Font=null,stroke:=0,outline:=INK) -> void:
		labels.record(s,at,px,font if font else heavy,stroke)
		super(s,at,px,color,font,stroke,outline)


class Team extends "res://ui/party_view.gd":
	var labels:=Labels.new()
	func _draw() -> void:
		labels=Labels.new()
		super()
	func caption(s:String,at:Vector2,px:int,color:Color,font:Font=null,stroke:=0,outline:=INK) -> void:
		labels.record(s,at,px,font if font else heavy,stroke)
		super(s,at,px,color,font,stroke,outline)


func _initialize() -> void:
	_run.call_deferred()


func _check(ok:bool,reason:String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=24: push_error("P16_GUIDE "+reason)


func _key(code:Key) -> InputEventKey:
	var k:=InputEventKey.new()
	k.physical_keycode=code
	k.keycode=code
	k.pressed=true
	return k


func _click(box:Rect2) -> InputEventMouseButton:
	var m:=InputEventMouseButton.new()
	m.button_index=MOUSE_BUTTON_LEFT
	m.position=box.get_center()
	m.pressed=true
	return m


func _read(view,label:String) -> String:
	view.queue_redraw()
	await process_frame
	await process_frame
	_check(not view.labels.words.is_empty() and view.labels.issue.is_empty(),label+" "+view.labels.issue)
	return "".join(view.labels.words)


func _member(id:String,level:int) -> Dictionary:
	var u:=Species.make(id)
	u.iv=[1,2,3,1,2,3]
	u["trait"]={"name":"省力"}
	u.level=level
	Growth.ensure(u)
	return u


func _all_plans() -> void:
	_check(Species.WILD.size()==120 and Growth.MAX_LEVEL==40 and Ultimate.LEVEL==15 and Ultimate.MAX_CHARGE==100,"本版范围和解锁条件")
	_check(Growth.SKILL_COUNT==10 and Growth.SIGNATURE_INDEX==8 and Growth.ADVANCED_INDEX==9,"旧招索引不变，高阶招追加到第十格")
	var sets:={}
	var tips:={}
	for id in Species.WILD:
		var u:=_member(id,1)
		_check(not Ultimate.info(id).get("name","").is_empty() and (not SAMPLE.has(id) or Ultimate.info(id).name==SAMPLE[id]),id+" 终极技与原样板一致")
		for level in range(1,Growth.MAX_LEVEL+1):
			u.level=level
			Growth.ensure(u)
			var skills:=Growth.skills(u)
			var before:=u.duplicate(true)
			var plan:=Advice.plan(u)
			var tag:="%s Lv.%d "%[id,level]
			_check(before==u and plan==Advice.plan(u),tag+"稳定只读")
			_check(skills.size()==10 and Growth.valid_moves(u,plan.moves) and skills[plan.moves[0]].cost==0,tag+"四招与 0 EP")
			_check(skills[8].signature and skills[8].level==5 and skills[8].get("upgraded",false)==(level>=35)
					and u.talent.enhanced==(level>=30),tag+"专属与天赋强化边界")
			_check(skills[9].advanced and skills[9].level==25 and skills[9].element==u.element
					and Growth.valid_moves(u,[2,1,3,9])==(level>=25),tag+"高阶招解锁与防御作为唯一免费招")
			_check((Growth.SIGNATURE_INDEX in plan.moves)==(level>=5) and 1 in plan.moves,tag+"匹配当前等级和战术")
			if level>=5 and id in Advice.WITH_TACKLE: _check(0 in plan.moves,tag+"撞击连动")
			if level>=5 and id in Advice.WITH_GUARD: _check(2 in plan.moves,tag+"防御连动")
			_check(plan.gear.size()==2 and plan.gear[0].id!=plan.gear[1].id,tag+"两件备选")
			for item in plan.gear:
				var source:Dictionary=Gear.DATA[item.id]
				_check(source.price>0 and source.source=="装备工坊" and item.price==source.price and item.name==source.name and item.desc==source.desc,tag+"工坊实物")
			if level==15:
				sets[str(plan.moves)]=true
				_check(not plan.focus.is_empty() and not tips.has(plan.focus),tag+"独立操作建议")
				tips[plan.focus]=true
			if level<5: _check(plan.focus.is_empty(),tag+"不推荐未解锁的专属技")
	_check(sets.size()>=5,"按定位、招式条件选择配招")


func _cards() -> void:
	var panel:=Card.new()
	root.add_child(panel)
	for id in Species.WILD:
		var u:=_member(id,1)
		var before:=u.duplicate(true)
		panel.open(u,true)
		var text:=await _read(panel,id+" 图鉴")
		_check(panel.unit.level==15 and panel.unit.stage==Forms.count_for(id)-1 and u==before,id+" 终形参考不改变伙伴")
		_check(text.contains(Growth.role_name(u)) and text.contains("推荐配招") and text.contains("推荐装备"),id+" 定位与推荐")
		_check(text.contains(panel.plan.focus) and text.contains(panel.skills[8].info),id+" 连招与专属技说明")
		for n in panel.plan.moves:
			_check(text.contains(panel.skills[n].name) and text.contains("%d EP"%panel.skills[n].cost),id+" 四招和消耗")
		for item in panel.plan.gear:
			_check(text.contains(item.name) and text.contains(item.desc) and text.contains("%d 金币"%item.price),id+" 装备说明")
		_check(not panel.move.is_empty(),id+" 独立终极技入口")
		var move:=Ultimate.info(id)
		_check(panel.move==move and text.contains(move.name) and text.contains(move.role) and text.contains(move.desc),id+" 完整效果与定位")
		_check(text.contains("100 点") and text.contains("Lv.15 自动解锁") and text.contains("免 EP"),id+" 使用条件")
		for level in [14,15,24,25,34,35,40]:
			u.level=level
			if level>=20: u.stage=Forms.count_for(id)-1
			panel.open(u,false)
			text=await _read(panel,id+" 当前伙伴")
			_check(panel.unit.stage==u.stage and panel.unit.level==level and text.contains("已解锁" if level>=15 else "Lv.15 解锁"),id+" 终极技等级边界")
			var special: Dictionary = panel.skills[8]
			var title: String = special.name + ("+" if level>=35 else "")
			_check(panel.skills.size()==10 and panel.labels.words.has(title) and panel.unit.talent.enhanced==(level>=30),
					"%s Lv.%d 培养页同步专属技与天赋强化"%[id,level])
	panel.free()


func _apply() -> void:
	var panel:=Detail.new()
	root.add_child(panel)
	panel.changed.connect(func(): changes+=1)
	for id in Species.WILD:
		var u:=_member(id,15)
		u.gear="dynamo"
		u.relay=Relay.pool(id).back()
		u.moves.assign([3,2,1,0])
		_check(Loadouts.store(u,0),id+" 原配招组")
		var before:=u.duplicate(true)
		var writes:=changes
		panel.show_unit(u)
		panel.handle(_key(KEY_B))
		var text:=await _read(panel,id+" 队伍推荐")
		_check(writes==changes and u==before and text.contains(Growth.role_name(u)) and text.contains(panel.advice.gear[0].name),id+" 查看不改存档")
		_check(text.contains("终极技") and text.contains(panel.advice.focus),id+" 可见权限与打法")
		panel.handle(_key(KEY_U))
		_check(panel.training_card!=null,id+" 培养详情入口")
		if panel.training_card: panel.handle(_key(KEY_ESCAPE))
		panel.advice.moves=[1,3,5,7]
		panel.handle(_key(KEY_ENTER))
		_check(changes==writes and u==before,id+" 拒绝全耗能方案")
		panel.handle(_key(KEY_B))
		panel.handle(_key(KEY_ENTER))
		var expected:=before.duplicate(true)
		expected.moves=Advice.plan(u).moves
		_check(changes==writes+1 and u==expected,id+" 一次采用只替换四招")
		panel.handle(_click(panel.EQUIP))
		_check(changes==writes+1,id+" 同一配招不重复触发")
		panel.handle(_key(KEY_K))
		panel.handle(_key(KEY_ENTER))
		_check(changes==writes+2 and u==before,id+" 配招组还原")
	panel.free()


func _guide() -> void:
	var t:=Journey.new()
	var guide:=Guide.new()
	root.add_child(guide)
	guide.browse(t)
	guide._select(Species.WILD.find("ex44"))
	guide.handle_input(_key(KEY_U))
	guide.handle_input(_click(guide.TRAINING))
	_check(not guide.training_card and guide.skills.is_empty(),"未见家族不可越过线索")
	for id in SAMPLE: t.discover(id)
	guide.browse(t)
	var party:=t.party.duplicate(true)
	var seen:=t.seen.duplicate(true)
	seed(16029)
	var next:=randi()
	seed(16029)
	var films:={}
	for id in SAMPLE:
		guide._select(Species.WILD.find(id))
		guide.handle_input(_key(KEY_R))
		guide.handle_input(_key(KEY_I))
		var origin:=guide.unit.duplicate(true)
		var notes:=guide.notes
		guide.handle_input(_key(KEY_U) if shown%2==0 else _click(guide.TRAINING))
		var sheet:=guide.training_card
		_check(sheet.catalog and sheet.move.name==SAMPLE[id],id+" 图鉴快捷入口")
		guide.handle_input(_click(sheet.PLAY) if shown%2==0 else _key(KEY_ENTER))
		var view:=sheet.preview
		_check(view.family==id and view.move==Ultimate.info(id) and view.actor==Roster.texture(Forms.art(id,Forms.count_for(id)-1)),id+" 真实终形与招式")
		view.set_process(false)
		_check(view.FX.FILMS.has(id) and not films.has(view.FX.FILMS.get(id)),id+" 独立实机分镜")
		films[view.FX.FILMS.get(id)]=true
		for p in [0.09,0.24,0.56,0.64,0.85]:
			view._process(p*Ultimate.DURATION-view.elapsed)
			await process_frame
			await process_frame
			_check(is_equal_approx(view.elapsed,p*Ultimate.DURATION),id+" 演出时钟")
			if p==0.24:
				guide.handle_input(_click(Rect2(550,300,100,100)))
				await process_frame
				await process_frame
				_check(view.paused and not view.is_processing(),id+" 特写暂停")
				guide.handle_input(_click(view.PAUSE))
				view.set_process(false)
		guide.handle_input(_key(KEY_SPACE))
		view._process(1.0)
		_check(view.paused and is_equal_approx(view.elapsed,.85*Ultimate.DURATION),id+" 暂停")
		guide.handle_input(_click(view.PAUSE))
		view._process(1.0)
		_check(view.elapsed==Ultimate.DURATION and not view.is_processing(),id+" 播完停留")
		guide.handle_input(_key(KEY_R))
		_check(view.elapsed==0 and view.is_processing() and not view.paused,id+" 一键重播")
		guide.handle_input(_key(KEY_ESCAPE))
		_check(guide.training_card==sheet and not sheet.preview,id+" 仅退出演出")
		guide.handle_input(_click(sheet.BACK))
		_check(not guide.training_card and guide.unit==origin and guide.notes==notes and guide.stage==1,id+" 保留图鉴位置")
		shown+=1
	_check(next==randi() and party==t.party and seen==t.seen and shown==5,"预览不修改队伍、图鉴、随机序列")
	guide.handle_input(_key(KEY_TAB))
	guide.handle_input(_key(KEY_U))
	_check(guide.chart and not guide.training_card,"克制表不误开推荐")
	guide.handle_input(_key(KEY_C))
	guide.handle_input(_key(KEY_U))
	_check(guide.progress and not guide.training_card,"里程碑不误开推荐")
	guide.free()


func _party() -> void:
	var j:=Journey.new()
	j.party=[_member("ember",14),_member("ex44",15)]
	j.storage=[_member("ex45",15)]
	var panel:=Team.new()
	root.add_child(panel)
	panel.browse(j)
	panel.changed.connect(func(): changes+=1)
	var before:=changes
	for index in 2:
		panel._select(index)
		var text:=await _read(panel,"队伍入口")
		_check(text.contains(SAMPLE[j.party[index].id]) and text.contains("Lv.15 解锁" if index==0 else "已解锁"),"队伍摘要等级")
		panel.handle_input(_key(KEY_B))
		_check(panel.detail.page==Detail.Page.SUGGEST and is_same(panel.detail.unit,j.party[index]),"快捷推荐匹配伙伴")
		panel.handle_input(_click(panel.detail.ULTIMATE))
		_check(panel.detail.training_card.unit.level==j.party[index].level and not panel.detail.training_card.catalog,"队伍采用当前个体")
		panel.handle_input(_key(KEY_ENTER))
		panel.handle_input(_key(KEY_ESCAPE))
		panel.handle_input(_key(KEY_ESCAPE))
		panel.handle_input(_key(KEY_ESCAPE))
		_check(not panel.detail and changes==before,"只看演出后逐层返回")
	panel.handle_input(_key(KEY_TAB))
	panel.handle_input(_click(panel.ADVICE))
	panel.handle_input(_click(panel.detail.EQUIP))
	panel.handle_input(_key(KEY_ESCAPE))
	_check(j.storage[0].moves==Advice.plan(j.storage[0]).moves and changes==before+1,"仓库鼠标采用推荐")
	panel.handle_input(_key(KEY_U))
	_check(panel.duplicates,"仓库 U 仍筛同族")
	j.dive={"depth":1}
	panel.handle_input(_key(KEY_B))
	panel.handle_input(_click(panel.ADVICE))
	_check(not panel.detail,"远征途中队伍锁定")
	panel.free()
	var battle:=Party.new()
	root.add_child(battle)
	battle.switch_in(j.party,0)
	battle.handle_input(_key(KEY_B))
	battle.handle_input(_click(battle.ADVICE))
	_check(not battle.detail,"战中不允许修改配招")
	battle.free()


func _run() -> void:
	_all_plans()
	await _cards()
	await _apply()
	await _guide()
	await _party()
	print("P16_GUIDE checks=%d errors=%d previews=%d"%[checks,errors,shown])
	quit(int(errors>0))
