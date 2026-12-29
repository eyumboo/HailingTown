extends SceneTree
## 用实际报名台与 Runner 完成每一场。测试队伍、旅程与战绩只存于内存。
const Masters := preload("res://core/masters.gd")
const Desk := preload("res://ui/master_desk.gd")
const Journey := preload("res://core/journey.gd")
const Runner := preload("res://battle/runner.gd")
const Growth := Masters.Growth
const Species := Masters.Species
const Forms := Masters.Forms
const SQUADS := [
	["ex10","sky04","sky03"],["ex40","sky18","sky15"],["sky07","sky08","ex18"],
	["sky02","sky01","ex18"],["ex10","ex42","sky13"],["sky05","sky10","sky06"],
	["sky08","sky06","ex18"],["ex18","sky07","sky08","sky13"],["sky10","sky06"],
	["sky10","sky01","ex18","sky16","sky07","sky03"]]
var checks := 0
var errors := 0
var emitted := 0
var closes := 0
var finishes := 0
var victories := 0
var spent := 0
var shots := false
var output := ""
var viewport := SubViewport.new()
var desk := Desk.new()
var t := Journey.new()
var entry := {}


func _initialize() -> void:
	t.file_path=""
	shots="--shots" in OS.get_cmdline_user_args()
	if shots:
		if DisplayServer.get_name()=="headless":
			quit(2)
			return
		output=ProjectSettings.globalize_path("user://p24_03/")
		DirAccess.make_dir_recursive_absolute(output)
		print("SCREENS ",output)
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<20: printerr("FAIL ",label)


func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.pressed=true
	e.keycode=code
	desk.handle(e)


func _click(r: Rect2) -> void:
	var e := InputEventMouseButton.new()
	e.pressed=true
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=r.get_center()
	desk.handle(e)


func _capture(id: String) -> void:
	await process_frame
	await process_frame
	if not shots: return
	RenderingServer.force_draw(false)
	var frame := viewport.get_texture().get_image()
	_check(frame.get_size()==Vector2i(1280,720) and frame.save_png(output+id+".png")==OK,"实渲 "+id)


func _unit(id: String, rare:=false) -> Dictionary:
	var u := Species.make(id)
	u.level=40
	u["trait"]={"name":"灵巧"}
	u.iv=[3,3,3,3,3,3]
	u.gear="sigil"
	u.rare=rare
	u.stage=Forms.count_for(id)-1
	u.moves=[4,1,9,8]
	u.nickname="海风跨越长空归来" if rare else ""
	u.relay=Masters.Relay.selected(u)
	Growth.ensure(u)
	Growth.auto_spend(u)
	u.hp=10
	return u


func _rules() -> void:
	var block := Masters.new()
	_check(not block.register(t,0,[0,1,2]),"祭坛前不可进场")
	t.marks.sky_altar=true
	_check(not block.register(t,-1,[0,1,2]) and not block.register(t,10,[0,1,2]),"场次越界")
	_check(not block.register(t,0,[1,1,2]) and not block.register(t,0,[0,1]),"不能重复或缺席")
	_check(not block.register(t,0,[0,1,3]) and not block.register(t,0,[0,1,"2"]),"无效顺序")
	_check(not Masters.eligible(t.party[0],0) and Masters.eligible(t.party[1],0),"水系筛选")
	var duos := Masters.roster(t,0)
	_check(duos.size()==3 and duos[0].slot==1 and duos[1].slot==-1 and duos[2].slot==-1,"真实名额优先")
	var coaches := {}
	for n in Masters.COUNT:
		var card := Masters.card(n)
		coaches[card.rival]=true
		_check(Masters.Gear.DATA.has(card.prize),"首通实物")
		var app := Masters.new()
		_check(app.register(t,n,range(card.size)),"开局队伍补位 "+str(n))
		_check(not app.register(t,n,range(card.size)),"同票不能再报名")
		_check(app.lineup.size()==card.count and app.opponents.size()==card.foes.size(),"人数 "+str(n))
		for u in app.lineup+app.opponents:
			_check(u.level==card.level and u.hp>0 and u.hp<=u.max_hp,"等级与生命 "+u.id)
			_check(Growth.free_points(u)==0 and Growth.valid_moves(u,u.moves),"赛用配招 "+u.id)
			_check(Masters.Relay.selected(u)!="" and u.get("gear","") in [""]+Masters.Gear.IDS,"装备和接力 "+u.id)
			if n in [2,3]: _check(u.stage==0 and u.get("gear","")=="","幼年组")
		for u in app.lineup:
			_check(Masters.eligible(u,n),"补位也遵守限制")
			if n==4: _check(u.hp==ceili(u.max_hp*.7),"退潮逆境")
			if n==6 or n==7: _check(u.gear==("coil" if n==6 else "pact"),"接力借装")
		if n==8: _check(app.lineup[2].id=="bay02" and app.lineup[3].id=="sky15","特邀固定槽")
	_check(coaches.size()==Masters.COUNT,"十位不同的训练师")
	for id: String in Species.WILD:
		var specimen := _unit(id,true)
		specimen.hp=0
		specimen.moves=[2,9,8,7]
		specimen.points=[0,0,0,0,0,117]
		var original := specimen.duplicate(true)
		for n in [2,3,4,6,9]:
			var unit := Masters._project(specimen,n,true)
			_check(unit.rare and unit.nickname==specimen.nickname and unit.iv==specimen.iv,"个体 "+id)
			_check(unit.stage==(0 if n<4 else Forms.count_for(id)-1),"赛用形态 "+id)
			_check(Growth.valid_moves(unit,unit.moves) and unit.moves[0]==2,"唯一防御免费 "+id)
			_check(Growth.free_points(unit)==0 and unit.points[5]==3*(unit.level-1),"按比例调级 "+id)
			_check(specimen==original,"养成保护 "+id)
	for k in 24: Masters._add_record(t,1,false)
	_check(Masters.record(t,1,false)==24 and Masters.record(t,1,true)==0,"计数器进位")
	t.marks={"sky_altar":true,"prior":true}


func _fight(data: Dictionary, index: int, defend:=false, relay:=true) -> Dictionary:
	var runner := Runner.new()
	_check(runner.start_trainer(data.lineup,data.opponents),"启动实战")
	runner.bind_bag(data.bag)
	runner.enable_replacements(true)
	var needed: int = Masters.DATA[index].get("relay",0) if relay else 0
	var given := 0
	var medicine := false
	for step in 2200:
		if runner.phase=="result":
			var final := runner.snapshot()
			_check(final.outcome in ["won","lost"] and final.trainer,"真实胜负")
			_check(final.relay_used[0].count(true)>=given,"接力计次")
			finishes+=1
			return final
		if runner.phase=="choice":
			var handled := false
			var now := runner.snapshot()
			if not defend and given<needed:
				for slot in data.lineup.size():
					if runner.special("relay",slot).enabled and not now.relay_used[0][slot]:
						handled=runner.submit_special("relay",slot)
						if handled: given+=1
						break
			if not handled and not medicine and not defend:
				for key in ["revive","group","tonic","potion"]:
					if data.bag.get(key,0)<=0: continue
					for slot in data.lineup.size():
						if not runner.special(key,slot).enabled: continue
						if runner.submit_special(key,slot):
							handled=true
							medicine=true
							spent+=1
							break
					if handled: break
			if not handled and defend: handled=runner.submit(2)
			if not handled:
				_check(runner.submit_auto(),"玩家自动出招")
		elif runner.phase=="replace":
			_check(runner.submit_auto(),"后备上场")
		else: runner.advance(3.)
	_check(false,"未正常结束 "+str(index))
	return {}


func _receive(info: Dictionary) -> void:
	entry=info
	emitted+=1


func _match(index: int) -> void:
	t.party.clear()
	for id: String in SQUADS[index]: t.party.append(_unit(id,t.party.is_empty()))
	t.presets[0]=t.party.duplicate()
	var origin := t.party.duplicate(true)
	var items := t.bag.duplicate(true)
	var supply := t.gear_bag.duplicate(true)
	var coins := t.coins
	desk._select(index)
	await _capture("race"+str(index))
	var before := emitted
	_key(KEY_ENTER)
	_click(Desk.GO)
	_check(emitted==before+1,"每次确认只发一张票")
	if emitted!=before+1: return
	_check(entry.portrait is Texture2D and entry.venue is Texture2D and entry.title.contains(desk.card.name),"对战外观")
	_check(not is_same(t.bag,entry.bag) and not is_same(t.party[0],entry.lineup[0]),"全队副本")
	desk.hide()
	var state := _fight(entry,index)
	if state.is_empty(): return
	var wrong := state.duplicate(true)
	wrong.teams[0][0].master_ticket="stale"
	_check(desk.settle(wrong).is_empty() and not Masters.cleared(t,index),"旧票与伪结果")
	var report := desk.settle(state)
	_check(report.has_all(["summary","reward"]) and desk.settle(state).is_empty(),"只结算一次")
	_check(t.party==origin and t.bag==items and t.presets[0]==origin,"原队、预设与背包不变")
	var ok := Masters.cleared(t,index)
	if ok:
		victories+=1
		var prize: String = desk.card.prize
		_check(t.coins==coins+desk.card.coins and t.gear_bag[prize]==supply.get(prize,0)+1,"首通到账")
	else: _check(t.coins==coins and t.gear_bag==supply,"未过不发奖")
	print("MATCH ",index," ",state.outcome," turns=",state.turns," passes=",state.relay_used[0].count(true)," cleared=",ok)
	desk.show()
	desk.resume()
	_check(desk.index==index,"同场重试")
	_check(ok,"可实际通过 "+str(index))


func _again() -> void:
	var before := t.coins
	var equipment := t.gear_bag.duplicate(true)
	_check(Masters.total(t)==10,"十场通过")
	for id in t.marks:
		_check((id.begins_with("master_") or id in ["sky_altar","prior"]) and t.marks[id]==true,"V16 成绩标志")
	var flags: Dictionary = JSON.parse_string(JSON.stringify(t.marks))
	_check(flags==t.marks,"真值标志可往返")
	t.party.clear()
	for id: String in SQUADS[0]: t.party.append(_unit(id,true))
	desk._select(0)
	_click(Desk.GO)
	var state := _fight(entry,0)
	var report := desk.settle(state)
	_check(state.outcome=="won" and report.reward.contains("重赛") and Masters.record(t,0,true)==2,"重赛")
	_check(before==t.coins and equipment==t.gear_bag,"不重复发奖")
	desk.resume()
	t.party.clear()
	for i in 3:
		var u := _unit("ex47")
		u.moves=[0,1,2,3]
		t.party.append(u)
	desk._select(5)
	_key(KEY_ENTER)
	var lost := _fight(entry,5,true)
	_check(lost.outcome=="lost","实战败北")
	_check(not desk.settle(lost).is_empty() and Masters.record(t,5,false)==1,"记未通过")
	_check(before==t.coins and equipment==t.gear_bag,"败北不改库存")
	desk.resume()
	t.party.clear()
	for id: String in ["sky05","ex24","sky07"]: t.party.append(_unit(id))
	desk._select(6)
	_key(KEY_ENTER)
	var missed := _fight(entry,6,false,false)
	_check(missed.outcome=="won" and not missed.relay_used[0].has(true),"赢得对战但未交棒")
	var result := desk.settle(missed)
	_check(result.summary.contains("未达标") and Masters.record(t,6,false)==1,"未满足条件不算通过")
	_check(Masters.record(t,6,true)==1 and t.coins==before and equipment==t.gear_bag,"不抹除过去的接力成绩")
	desk.resume()
	_key(KEY_TAB)
	await _capture("records")
	_key(KEY_ESCAPE)


func _overflow() -> void:
	var sample := Journey.new()
	sample.file_path=""
	sample.marks.sky_altar=true
	sample.coins=Journey.MAX_COUNT
	sample.party.clear()
	for id in SQUADS[0]: sample.party.append(_unit(id))
	for i in 2:
		var ticket := Masters.new()
		_check(ticket.register(sample,0,[0,1,2]),"满额报名")
		var state := _fight({"lineup":ticket.lineup,"opponents":ticket.opponents,"bag":ticket.bag},0)
		_check(not ticket.settle(state).is_empty() and Masters.cleared(sample,0),"满额不丢胜绩")
		if i==0:
			_check(Masters.prize_pending(sample,0) and sample.gear_bag.get("pin",0)==0,"奖励原子保留")
			sample.coins=0
		else:
			_check(not Masters.prize_pending(sample,0) and sample.coins==Masters.DATA[0].coins
				and sample.gear_bag.pin==1,"容量足够后仅补发一次")


func _audit() -> void:
	# 抽查借将与不同首发的实战，不篡改对手战力或结算结果。
	t.marks.sky_altar=true
	for n in Masters.COUNT:
		t.party=[_unit("ex47")]
		var ticket := Masters.new()
		_check(ticket.register(t,n,range(Masters.card(n).size)),"借将报名")
		var out := _fight({"lineup":ticket.lineup,"opponents":ticket.opponents,"bag":ticket.bag},n)
		print("LOAN ",n," ",out.outcome," ",out.turns)
	for n in [4,6]:
		var pool := ["sky05","ex40","sky01","sky16","sky09","sky06","ex10","sky15","ex24","ex18","sky03",
			"sky14","ex45","sky20","ex42","ex44","sky07","ex31","sky04","sky02","ex47","ex30","sky13"]
		var good := 0
		for i in pool.size():
			var ids := [pool[i],pool[(i+8)%pool.size()],pool[(i+16)%pool.size()]]
			t.party=[]
			for id: String in ids: t.party.append(_unit(id))
			var ticket := Masters.new()
			_check(ticket.register(t,n,[0,1,2]),"审计报名")
			var out := _fight({"lineup":ticket.lineup,"opponents":ticket.opponents,"bag":ticket.bag},n,false,false)
			if out.outcome=="won" and (n==4 or out.relay_used[0].count(true)==0):
				print("WIN ",n," ",ids," ",out.turns)
				good+=1
			if good>=4: break
	print("AUDIT ",finishes," ",errors)


func _run() -> void:
	if "--audit" in OS.get_cmdline_user_args():
		viewport.add_child(desk)
		root.add_child(viewport)
		_audit()
		quit(int(errors>0))
		return
	viewport.size=Vector2i(1280,720)
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(desk)
	desk.closed.connect(func(): closes+=1)
	desk.compete.connect(_receive)
	desk.setup(t)
	_key(KEY_ENTER)
	_click(Desk.GO)
	_check(emitted==0,"锁定拦截")
	await _capture("locked")
	_key(KEY_TAB)
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	_check(not desk._book and desk.index==2,"战绩册键盘定位")
	_key(KEY_RIGHT)
	_key(KEY_UP)
	_check(desk.index==5,"键盘切场")
	_click(desk._tab(3))
	_click(desk._race(1))
	_check(desk.index==7,"鼠标切场")
	_click(Desk.RECORD)
	_click(desk._record_row(0))
	_check(desk.index==0 and not desk._book,"鼠标查战绩")
	_rules()
	desk.setup(t)
	_click(desk._row(0))
	_key(KEY_ENTER)
	_check(emitted==0 and desk.picks.size()==2,"未选满")
	_key(KEY_1)
	_check(desk.picks==[1,2,0],"勾选顺序")
	_click(Desk.ROTATE)
	_check(desk.picks==[2,0,1],"首发轮换")
	_click(Desk.RESET)
	_check(desk.picks==[0,1,2],"恢复顺序")
	await _capture("loans")
	for n in Masters.COUNT: await _match(n)
	await _again()
	_overflow()
	_click(Desk.BACK)
	_key(KEY_ESCAPE)
	_check(closes==2 and spent>0,"返回与临时药品")
	print("P24_03 checks=",checks," errors=",errors," battles=",finishes," cleared=",victories," items=",spent)
	quit(int(errors>0))
