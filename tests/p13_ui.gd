extends SceneTree
## 仅使用本次测试构建的队伍、背包与比赛副本，不读取旅行档。
const Species=preload("res://battle/species.gd")
const Growth=preload("res://battle/growth.gd")
const Relay=preload("res://battle/relay.gd")
const Showcase=preload("res://battle/showcase.gd")
const Cup=preload("res://core/cup.gd")
const Journey=preload("res://core/journey.gd")
const HUD=preload("res://ui/deep_sea.gd")

class ScreenText:
	var cells: Array[Rect2]=[]
	var lines:=PackedStringArray()
	var issues:=PackedStringArray()
	func reset() -> void:
		cells.clear()
		lines.clear()
		issues.clear()
	func record(value: String, center: Vector2, px: int, font: Font) -> void:
		if value.is_empty(): return
		var dim:=Vector2(font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x,px)
		var box:=Rect2((center-dim*.5).round(),dim)
		if not Rect2(0,0,1280,720).encloses(box) or px<12:
			issues.append("%s 越界或字号 %d"%[value,px])
		for i in cells.size():
			if cells[i].intersects(box): issues.append(value+" 与 "+lines[i])
		cells.append(box)
		lines.append(value)


class Probe:
	extends "res://ui/duel_view.gd"
	var screen:=ScreenText.new()
	var frames:=0
	func _draw() -> void:
		screen.reset()
		super()
		frames+=1
	func panel(box: Rect2, fill:=BLUE, edge:=GOLD, shadow:=true) -> void:
		if roundi(box.size.x) in [726,1196,954]: screen.reset()
		super(box,fill,edge,shadow)
	func caption(value: String, center: Vector2, px: int, color: Color, face: Font=null, stroke:=0, outline:=INK) -> void:
		screen.record(value,center,px,face if face else heavy)
		super(value,center,px,color,face,stroke,outline)


class PickerProbe:
	extends "res://ui/special_picker.gd"
	var screen:=ScreenText.new()
	func _draw() -> void:
		screen.reset()
		super()
	func caption(value: String, center: Vector2, px: int, color: Color, face: Font=null, stroke:=0, outline:=INK) -> void:
		screen.record(value,center,px,face if face else heavy)
		super(value,center,px,color,face,stroke,outline)


var c: Probe
var checks:=0
var errors:=0
var retries:=0
var returns:=0
var finishes:=0
var portraits:=0
var picker_frames:=0


func _initialize() -> void:
	seed(260013)
	root.set_meta("journey_file","")
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<32: push_error("P13_UI "+label)


func _key(code: Key) -> void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	c.handle_input(e)


func _click(box: Rect2, right:=false) -> void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=box.get_center()
	c.handle_input(e)


func _hover(box: Rect2) -> void:
	var e:=InputEventMouseMotion.new()
	e.position=box.get_center()
	c.handle_input(e)


func _read(label: String, want: Array=[], geometry:=true) -> String:
	var frame:=c.frames
	var frozen:=c.runner.snapshot()
	c.queue_redraw()
	await process_frame
	await process_frame
	var text:=" ".join(c.screen.lines)
	_check(c.frames>frame and text.length()>20,label+" 未绘制")
	if geometry: _check(c.screen.issues.is_empty(),label+" "+", ".join(c.screen.issues))
	_check(frozen==c.runner.snapshot(),label+" 绘制改变了快照")
	for value in want: _check(text.contains(value),label+" 缺少 "+value)
	return text


func _panel(kind: String, want: Array) -> void:
	var panel:=PickerProbe.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.open(c.runner,c.state,c.ELEMENT_COLORS,kind,c.item_bag,c.support)
	await process_frame
	await process_frame
	picker_frames+=1
	var text:=" ".join(panel.screen.lines)
	for value in want: _check(text.contains(value),kind+" 缺少 "+value)
	_check(panel.screen.issues.is_empty(),kind+" 面板 "+", ".join(panel.screen.issues))
	panel.queue_free()


func _unit(id: String, level:=12) -> Dictionary:
	var u:=Species.make(id)
	u.level=level
	u.stage=0
	u.trait={"name":"坚韧"}
	u.iv=[1,1,1,1,1,1]
	Growth.ensure(u)
	u.hp=u.max_hp
	return u


func _team() -> Array:
	var team:=[_unit("tide"),_unit("ember"),_unit("reed"),_unit("crag"),_unit("lamp"),_unit("spark")]
	team[0].hp-=7
	team[2].hp=0
	team[4].hp=10
	team[5].nickname="第三只磁砂蚤"
	return team


func _choice() -> void:
	for i in 50:
		if c.runner.phase in ["choice","replace","result"]: break
		c._process(4)
	_check(c.runner.phase=="choice","未到我方决策")


func _entry() -> void:
	var boxes:=[c.ITEMS,c.RELAY,c.CAPTURE,c.ESCAPE,HUD.STATUS,c.PAUSE_BOX,c.SPEED_BOX,HUD.LOG,HUD.OPTIONS]
	for i in 5: boxes.append(c._move_box(i))
	for i in 3: boxes.append(c._target_box(i))
	for i in boxes.size():
		_check(c.VIEW.encloses(boxes[i]),"热区越界")
		for j in i: _check(not boxes[i].intersects(boxes[j]),"热区 %d / %d 重叠"%[i,j])
	for mode in ["practice","trial","motion"]:
		if mode=="trial": c.start_trial(Showcase.sample(0))
		if mode=="motion": c.start_motion(0)
		_choice()
		_key(KEY_I)
		_key(KEY_R)
		var words:=await _read(mode)
		_check(c.switch_panel==null and c.support.is_empty() and not words.contains("道具") and not words.contains("接力"),mode+" 隐藏新操作")
	c.trial_unit={}
	c.start_wild(_team(),"crag")
	_key(KEY_I)
	_check(c.switch_panel==null,"蓄力时不能开包")
	_choice()
	_key(KEY_ESCAPE)
	_key(KEY_R)
	_check(c.runner.paused and c.switch_panel==null,"暂停时不能接力")
	_key(KEY_ESCAPE)
	_key(KEY_I)
	_key(KEY_ENTER)
	_check(c.switch_panel!=null and c.runner.phase=="choice" and c.item_bag.is_empty(),"未注入背包时为空")
	_key(KEY_ESCAPE)
	await _panel("potion",["回血药","复活药","道具不足"])
	_hover(c.CAPTURE)
	await _read("捕获初始",["潮铃捕获","%d%%"%c.state.chance,"捕获失败"])
	var chance: int=c.state.chance
	_key(KEY_1)
	_choice()
	_check(c.state.chance>chance and c.state.chance==c.runner._duel.chance(),"受伤后刷新真实概率")
	await _read("受伤后",["%d%%"%c.state.chance])
	_click(c.CAPTURE)
	_check(c.runner.event.kind=="capture","原捕获点击")


func _items() -> void:
	var bag:={"potion":3,"revive":2,"crystal":8}
	c.item_bag=bag
	c.start_wild(_team(),"crag")
	_choice()
	var before:=c.runner.snapshot()
	_hover(c.ITEMS)
	await _read("背包提示",["战斗道具","回血药 ×3","复活药 ×2"])
	await _panel("potion",["选择道具与伙伴","回复7 HP","行动后预计","第三只磁砂蚤"])
	await _panel("revive",["复活药","行动后预计"])
	_key(KEY_I)
	_check(c.switch_panel.index==0 and c.switch_panel.kind=="potion","默认选首个可治疗目标")
	_key(KEY_2)
	_key(KEY_ENTER)
	_check(c.switch_panel!=null and not c.switch_panel._available(1),"满血不能用")
	_key(KEY_3)
	_key(KEY_ENTER)
	_check(c.switch_panel!=null and not c.switch_panel._available(2),"倒下不能用回血药")
	_key(KEY_RIGHT)
	_check(c.switch_panel.index==2 and c.switch_panel.kind=="revive","切到复活药优先倒下者")
	_key(KEY_KP_1)
	_key(KEY_KP_ENTER)
	_key(KEY_ESCAPE)
	_check(c.switch_panel==null and c.runner.snapshot()==before and bag.revive==2 and bag.potion==3,"无效操作及取消不扣")
	_click(c.ITEMS)
	_click(c.switch_panel._tab(1))
	_click(c.switch_panel._row(2))
	_click(c.switch_panel.PICK)
	var heal:=ceili(before.teams[0][2].max_hp*.5)
	_check(c.runner.phase=="action" and c.runner.event.kind=="item" and c.runner.event.heal==heal,"点击使用复活药")
	_check(c.state.teams[0][2].hp==heal and c.state.active[0]==0 and c.state.used==[0],"复活后备不换人不记参战")
	_check(c.state.bars[0]==50 and c.state.teams[0][0].ep==before.teams[0][0].ep and bag.revive==1,"半条、EP 不变且扣一份")
	_key(KEY_R)
	_click(c.ITEMS)
	_check(c.switch_panel==null and c.state.turns==before.turns+1,"动作中不能连发")
	c._process(.17)
	_check(c._display_hp(0,2)==0,"复活前生命")
	await _read("复活起手",["使用道具 · 复活药","后备伙伴"])
	c._process(.20)
	_check(c._display_hp(0,2)==heal,"复活生效后生命")
	await _read("复活落点",["恢复 %d HP"%heal])
	c._process(1)
	_check(c.tools.entries.back().contains("复活药"),"战报记下用药")
	c.start_boss(_team())
	_choice()
	_key(KEY_E)
	_key(KEY_I)
	_key(KEY_5)
	_key(KEY_SPACE)
	_check(c.state.part==2 and c.runner.event.slot==4 and c.state.teams[0][4].hp==60 and bag.potion==2,"首领战后备用药保留部位")
	c.start_vault(_team(),"boss",true)
	_choice()
	_key(KEY_I)
	_key(KEY_1)
	_key(KEY_ENTER)
	_check(c.runner.event.heal==7 and bag.potion==1 and bag.crystal==8,"遗窟战治疗出战者只回缺少的生命")
	c.start_trainer(_team(),[_unit("crag",1)])
	_choice()
	_click(c.ITEMS)
	_click(c.switch_panel.PICK,true)
	_check(c.switch_panel==null and bag.potion==1,"鼠标右键取消")
	_key(KEY_I)
	bag.potion=0
	_key(KEY_ENTER)
	_check(c.switch_panel!=null and c.runner.phase=="choice" and not c.switch_panel._available(0),"确认前库存失效会重新核对")
	_key(KEY_ESCAPE)
	bag.potion=1
	c.runner._duel._teams[0][0].seal="roots"
	c._sync()
	for key in [KEY_I,KEY_R]:
		_key(key)
		_key(KEY_2)
		_key(KEY_ENTER)
		_check(c.switch_panel!=null and c.runner.phase=="choice" and bag.potion==1,"束缚中禁止道具和接力")
		_key(KEY_ESCAPE)
	var party:=_team()
	party[0].nickname="潮声里的一只小獭"
	party[5].hp=1
	party[5].nickname="长名字的第六伙伴"
	c.item_bag={"potion":Journey.MAX_COUNT,"revive":Journey.MAX_COUNT}
	c.start_wild(party,"crag")
	_choice()
	_hover(c.ITEMS)
	await _read("超大背包",["999+",str(Journey.MAX_COUNT)])
	await _panel("potion",[str(Journey.MAX_COUNT),"长名字的第六伙伴"])
	_key(KEY_I)
	_key(KEY_KP_6)
	_key(KEY_KP_ENTER)
	_check(c.state.teams[0][5].hp==51 and c.item_bag.potion==Journey.MAX_COUNT-1,"第六位与超大背包扣减")
	c._process(.37)
	await _read("长名后备治疗",["长名字的第六伙伴","恢复 50 HP"])
	c.start_wild(party,"crag")
	_choice()
	c.runner._duel._teams[0][0].bell_bound=true
	c._sync()
	_key(KEY_C)
	await _read("钟链封捕获",["钟链束缚"])
	_check(c.runner.phase=="choice","封招时不能捕获")
	c.item_bag={}


func _relay() -> void:
	for action in Relay.DATA:
		var id: String=""
		for species in Relay.POOLS:
			if action in Relay.pool(species):
				id=species
				break
		var hero:=_unit(id)
		hero.relay=action
		hero.hp-=15
		var bench:=_unit("tide")
		bench.hp-=22
		c.start_trainer([hero,bench],[_unit("crag",1)])
		_choice()
		var before:=c.runner.snapshot()
		var preview:=c.runner.special("relay",1)
		_check(preview.enabled and preview.relay==action,"真实接力槽 "+action)
		_hover(c.RELAY)
		await _read(action,["接力 · "+preview.name,"2 EP"])
		await _panel("relay",[preview.name,"行动后预计"])
		_key(KEY_R)
		_key(KEY_1)
		_key(KEY_ENTER)
		_check(c.switch_panel!=null and c.runner.snapshot()==before,"不能接给自己 "+action)
		if action=="flow":
			_key(KEY_ESCAPE)
			_click(c.RELAY)
			_click(c.switch_panel._row(1))
			_click(c.switch_panel.PICK)
		else:
			_key(KEY_2)
			_key(KEY_ENTER)
		_check(c.switch_panel==null and c.runner.event.kind=="relay" and c.state.active[0]==1,"接力执行 "+action)
		_check(c.state.teams[0][0].ep==before.teams[0][0].ep-preview.cost and c.state.bars[0]==preview.bar,"接力代价和行动条 "+action)
		_check(c.state.teams[0][1].hp==before.teams[0][1].hp+preview.heal and c.state.teams[0][1].ep==before.teams[0][1].ep+preview.ep_gain,"实际受益 "+action)
		c._process(.16)
		_check(c._visible_slot(0)==0,"接力交棒前")
		await _read(action+" 起手",["我方接力","准备接棒"])
		c._process(.21)
		_check(c._visible_slot(0)==1,"接力交棒后")
		await _read(action+" 接棒",["行动条 %d%%"%preview.bar])
		c._process(2)
		_check(c.tools.entries.back().contains(preview.name),"战报 "+action)
		if action=="gust":
			_choice()
			_key(KEY_5)
			_key(KEY_1)
			_choice()
			_key(KEY_R)
			_key(KEY_2)
			_key(KEY_ENTER)
			_check(c.switch_panel!=null and c.switch_panel.options.relay[1].reason.contains("本场已接力"),"回场不能重复发动")
			_key(KEY_ESCAPE)


func _knockout() -> void:
	var weak:=_unit("crag",1)
	weak.hp=1
	c.start_trainer([weak,_unit("tide"),_unit("ember")],[_unit("spark",20)])
	for i in 8:
		if c.runner.phase=="action": break
		if c.runner.phase=="choice": _key(KEY_1)
		else: c._process(2)
	_check(c.runner.event.ko and c.runner.event.side==1,"敌方击倒")
	c._process(.25)
	var words:=await _read("命中前",[],false)
	_check(not words.contains("倒下了") and c._display_hp(0,0)==1,"命中前不泄露击倒")
	c._process(.46)
	await _read("击倒后",[weak.name+" 倒下了"])
	_check(c._display_hp(0,0)==0 and c._visible_slot(0)==0,"倒下者先退场")
	c._process(1)
	_check(c.runner.phase=="replace" and c.switch_panel.forced,"强制补位暂停")
	_key(KEY_R)
	_key(KEY_I)
	_key(KEY_ESCAPE)
	_check(c.runner.phase=="replace" and c.switch_panel.forced,"不能从补位切换至用药或接力")
	_key(KEY_2)
	_check(c.switch_panel==null and c.state.active[0]==1 and c.state.bars[0]==0,"保留数字键补位")


func _fight() -> void:
	for i in 1000:
		if c.runner.phase=="result": break
		if c.switch_panel: _key(KEY_ENTER)
		elif c.runner.phase=="choice":
			var best:=-1
			for n in 4:
				if not c.moves[n].enabled: continue
				if best<0 or c.moves[n].get("damage",0)>c.moves[best].get("damage",0): best=n
			if best<0: break
			_key(c.NUMBERS[best])
		else: c._process(4)
	_check(c.runner.phase=="result","赛事完整结束")


const Venues=preload("res://ui/cup_venues.gd")


func _arena() -> void:
	for i in Cup.COUNT:
		var card:=Cup.Rivals.card(i)
		var path:="res://art/arena/rival%02d.png"%i
		c.is_arena=true
		c.contest_title=card.title+" "+card.name
		c.arena_field=Venues.ART[Venues.active(i/3)]
		_check(c.arena_field.resource_path.ends_with(["venue_A.png","venue_A.png","venue_B.png","venue_C.png"][i/3]),"组别场地")
		c.arena_portrait=load(path) if ResourceLoader.exists(path) else null
		_check(c.arena_portrait!=null,"比赛有对手立绘")
		if c.arena_portrait:
			portraits+=1
			_check(c.arena_portrait.get_size().x>0,card.name+" 立绘")
		c.start_trainer(_team(),Cup.Rivals.team(i,6,false))
		await _read("身份栏 "+card.name,["海铃杯",c.contest_title])
		_key(KEY_ESCAPE)
		await _read("暂停 "+card.name,["6 对 6",c.contest_title,"继续比赛"])
	for mode in ["first","free","lose"]:
		var t:=Journey.new()
		t.file_path=""
		t.party=_team()
		if mode=="lose":
			for i in t.party.size(): t.party[i]=_unit("oat",1)
		var n:=6 if mode=="free" else 3
		var entry:=Cup.new()
		var index:=8 if mode=="free" else 0
		var card:=Cup.Rivals.card(index)
		var stock:=t.bag.duplicate()
		_check(entry.register(t,index,range(n),mode=="free"),"报名 "+mode)
		c.is_arena=true
		c.contest_title=card.title+" "+card.name
		c.contest_id="cup"
		c.arena_field=Venues.ART[Venues.active(index/3)]
		var portrait:="res://art/arena/rival%02d.png"%index
		c.arena_portrait=load(portrait) if ResourceLoader.exists(portrait) else null
		c.item_bag=entry.bag
		c.start_trainer(entry.lineup,entry.opponents)
		_check(c.arena=="arena" and c.state.teams[0].size()==n and c.state.teams[1].size()==n,"场地及人数")
		var words:=await _read("赛事标题",["海铃杯",c.contest_title])
		_check(not words.contains("青岚") and not words.contains("潮铃捕获"),"杯赛不借用野外或其他训练师身份")
		_key(KEY_ESCAPE)
		await _read("赛事暂停",["比赛暂停",c.contest_title,"%d 对 %d"%[n,n],"继续比赛","R 接力","I 使用道具"])
		_key(KEY_ENTER)
		if mode!="lose":
			_choice()
			_key(KEY_R)
			_key(KEY_ENTER)
			_check(c.runner.event.kind=="relay" and c.runner.event.side==0,"杯赛可接力")
			_choice()
			for i in 8:
				if c.SpecialPicker.first(c.support.potion)>=0: break
				_key(KEY_1)
				_choice()
			var supply: int=entry.bag.potion
			_key(KEY_I)
			_key(KEY_ENTER)
			_check(c.runner.event.kind=="item" and entry.bag.potion==supply-1 and t.bag==stock,"杯赛先扣副本")
		var settled:=finishes
		_fight()
		_check(finishes==settled+1,"trainer_finished 一次")
		var report:=entry.settle(t,c.state)
		_check(not report.is_empty(),mode+" 赛事结算")
		c.summary=report.summary
		c.xp_report=report.xp
		c.prize_report=report.reward
		var title: String="比赛胜利" if c.state.winner==0 else "本场惜败"
		words=await _read("赛事结算",[title,"返回赛事",report.summary,report.xp if report.xp else "重赛",report.reward])
		_check(not words.contains("返回森林") and not words.contains("青岚"),"赛事结算无错用文案")
		if mode=="first": _check(words.contains("首胜") and words.contains("金币"),"首胜金币")
		if mode=="free": _check(words.contains("自由赛") and t.bag==stock,"自由赛背包还原")
		_key(KEY_B)
		await _read("赛后统计",["治疗","战斗统计"])
		_key(KEY_ENTER)
		var end:=c.runner.snapshot()
		var retried:=retries
		if mode=="lose": _click(c.RETRY_BOX)
		else: _key(KEY_R)
		_check(retries==retried+int(c.state.outcome=="lost") and c.runner.snapshot()==end,"重试交给总控")
		if mode=="lose": _check(c.state.outcome=="lost","败场信号已覆盖")
		var left:=returns
		if mode=="free": _click(c.EXIT_WILD)
		else: _key(KEY_ENTER)
		_check(returns==left+1 and c.runner.snapshot()==end,"返回交给总控")


func _run() -> void:
	c=Probe.new()
	root.add_child(c)
	c.set_process(false)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.return_requested.connect(func(): returns+=1)
	c.retry_requested.connect(func(): retries+=1)
	c.trainer_finished.connect(func(_s): finishes+=1)
	await _entry()
	await _items()
	await _relay()
	await _knockout()
	await _arena()
	print("P13_UI checks=%d errors=%d frames=%d pickers=%d portraits=%d arena_field=%s"%[checks,errors,c.frames,picker_frames,portraits,c.arena_field!=null])
	c.queue_free()
	await process_frame
	quit(1 if errors else 0)
