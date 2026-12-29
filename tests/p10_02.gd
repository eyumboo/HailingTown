extends SceneTree
## 用真实地图、成长表、战斗与绘图回调验证。全程在内存中创建新旅程。
const Teams := preload("res://battle/field_teams.gd")
const Rivals := preload("res://world/field_rivals.gd")
const Trainer := preload("res://battle/trainer.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Duel := preload("res://battle/duel.gd")
const Forms := preload("res://core/forms.gd")
const Journey := preload("res://core/journey.gd")
const Explorer := preload("res://core/explorer.gd")
const Route := preload("res://world/route.gd")
const Habits := preload("res://world/habits.gd")
const Habitats := preload("res://core/habitats.gd")
const LEVELS := {"meadow":[2,3], "shore":[4,4,4], "qinglan":[8,9,8,9,10,10]}
var checks := 0
var errors := 0


class AuditCard:
	extends "res://ui/rival_card.gd"
	var captions := []
	var frames := []
	var hp_ratios := []

	func _draw() -> void:
		captions.clear()
		frames.clear()
		hp_ratios.clear()
		super()

	func caption(value: String, center: Vector2, size_px: int, color: Color, face: Font = null, stroke := 0, outline := INK) -> void:
		if not face: face = heavy
		var dims := face.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px)
		captions.append([value, Rect2(center-dims*0.5,dims)])
		super(value,center,size_px,color,face,stroke,outline)

	func _fit(art: Texture2D, frame: Rect2, tint := Color.WHITE) -> void:
		frames.append(frame)
		super(art,frame,tint)

	func bar(box: Rect2, ratio: float, fill := SPRING) -> void:
		hp_ratios.append(ratio)
		super(box,ratio,fill)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(1002)
	_check(Teams.team("forest").is_empty() and Teams.title("town").is_empty(), "普通地图不混入新阵容")
	_check(Trainer.team().map(func(u): return u.level) == [4,4,5], "普通青岚仍用原队伍")
	for id: String in LEVELS:
		_check(_lineup(id), id+" 阵容检查完整执行")
		_check(_duel(id), id+" 轮换和复战完整执行")
	_check(await _world(), "地图检查完整执行")
	_check(await _cards(), "邀战卡检查完整执行")
	print("P10_02 checks=", checks, " errors=", errors)
	quit(1 if errors else 0)


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors < 25: printerr("FAIL ",reason)


func _lineup(id: String) -> bool:
	var team := Teams.team(id)
	_check(team.map(func(u): return u.level) == LEVELS[id], id+" 等级")
	var names := []
	for unit: Dictionary in team:
		var key: String = unit.id
		_check(key in Species.WILD and unit.name not in names, key+" 野外物种不重复")
		names.append(unit.name)
		var stage := 0
		if Forms.count_for(key) == 2: stage = int(unit.level >= 10)
		else: stage = int(unit.level >= 10) + int(unit.level >= 20)
		_check(unit.stage == stage and unit.art == Forms.art(key,stage) and unit.name == Forms.title(key,stage), key+" 进化")
		_check(unit.talent.name == Growth.PROFILES[key][4] and unit["trait"].name in Growth.TRAITS, key+" 天赋")
		_check(unit.hp == unit.max_hp and Growth.free_points(unit) == 0,key+" 满血已加点")
		var auto := unit.duplicate(true)
		Growth.refund(auto)
		Growth.auto_spend(auto)
		_check(unit.points == auto.points and unit.stats == auto.stats,key+" 定位分配")
		_check(Growth.valid_moves(unit,unit.moves),key+" 招式等级和免费槽")
		_check((Growth.SIGNATURE_INDEX in unit.moves) == (unit.level >= Growth.SIGNATURE_LEVEL),key+" 专属技能")
		var art := AuditCard.Roster.texture(unit.art)
		_check(art != null and art.get_width() > 0 and art.get_height() > 0,key+" 形态立绘")
	var fresh := Teams.team(id)
	_check(fresh == team, id+" 复战身份固定")
	team[0].hp = 0
	team[0].moves[0] = 99
	_check(fresh == Teams.team(id) and fresh[0].hp > 0 and fresh[0].moves[0] != 99, id+" 复战实例独立")
	print("TEAM ",Teams.title(id)," ",names)
	return true


func _duel(id: String) -> bool:
	# 雷克风、水，火克木。实测首回合能主动换到克制我方的土或水。
	var counter := Species.make("kiln" if id == "qinglan" else "ex18")
	counter.iv = [1,1,1,1,1,1]
	counter["trait"] = {"name":"坚韧"}
	Growth.ensure(counter)
	var duel := Duel.new()
	var team := Teams.team(id)
	_check(duel.start_trainer([counter],team),id+" 进入对战")
	_check(_next(duel) == 1 and duel.choose_ai() == 4,id+" 对手选择轮换")
	var event := duel.resolve(1,duel.choose_ai())
	var state := duel.snapshot()
	_check(event.get("kind") == "switch" and state.active[1] == 1,id+" 换入克制队员")
	_check(Duel.multiplier(team[1].element,counter.element) > 1, id+" 换人克制关系")
	print("SWITCH ",id," vs ",counter.element," -> ",team[state.active[1]].name)
	# 满级队只作流程验证，连续两战使用同一份预览，不操作存档。
	var journey := Journey.new()
	journey.trainer_won = id == "qinglan"
	journey.party = Teams.team("qinglan")
	for unit in journey.party:
		unit.level = Growth.MAX_LEVEL
		unit.stage = Forms.count_for(unit.id)-1
		Growth.auto_spend(unit)
		unit.hp = unit.max_hp
	for win in [1,2]:
		_check(duel.start_trainer(journey.party,team),id+" 复用预览")
		for turn in 240:
			if not duel.outcome.is_empty(): break
			var side := _next(duel)
			if side < 0: return false
			var action := duel.choose_ai() if side == 1 else 0
			if side == 0:
				var choices := duel.options(0)
				for i in 4:
					if choices[i].enabled and choices[i].get("damage",0) > choices[action].get("damage",0): action = i
			if duel.resolve(side,action).is_empty(): return false
		state = duel.snapshot()
		state.contest_id = id
		var notice := journey.finish_extra(state,id)
		_check(state.outcome == "won" and journey.records[id] == win,id+" 战绩")
		_check(notice.contains(Journey.MEDALS[id]) == (win==1),id+" 纪念品仅首胜")
		_check(team == Teams.team(id),id+" 对战不污染预览")
		print("RESULT ",id," ",notice," turns=",state.turns)
	return true


func _next(duel: Duel) -> int:
	for i in 100:
		var side := duel.tick()
		if side != -1: return side
	return -1


func _world() -> bool:
	var npc := Rivals.new()
	root.add_child(npc)
	var draws := [0]
	npc.draw.connect(func(): draws[0] += 1)
	for zone: String in ["meadow","shore"]:
		var center := Rivals.point(zone)
		var art := Rivals.portrait(zone)
		_check(art != null and art.atlas != null and Rect2(Vector2.ZERO,art.atlas.get_size()).encloses(art.region),zone+" 图集取框")
		_check(Rivals.nearby(zone,center+Vector2(93,0)) and not Rivals.nearby(zone,center+Vector2(94,0)),zone+" 邀战半径")
		for gate in Route.gates(zone):
			_check(center.distance_to(gate.pos) > 300,zone+" 远离出口")
		for won in [false,true]:
			var before: int = draws[0]
			npc.setup(zone,won)
			_check(npc.visible and npc.position == center and npc.is_processing() and npc._won == won,zone+" 标识状态")
			var clock := npc._time
			npc._process(1.75)
			await process_frame
			await process_frame
			_check(draws[0] > before and npc._time > clock,zone+" 站立动画与绘制")
		for hero in ["a1","c2"]:
			for side in [0,1]:
				_check(_walk(hero,zone,side),hero+" "+zone+" 两侧入口")
	_check(not Rivals.portrait("meadow").region.intersects(Rivals.portrait("shore").region),"两套造型独立")
	for zone in ["forest","town","vault","qinglan","","magnet","rail"]:
		npc.setup(zone,false)
		_check(not npc.visible and not npc.is_processing() and not Rivals.nearby(zone,Vector2.ZERO),zone+" 不生成人物")
	# 岛上训练师由列车旅行层接管。旧人物不能残留，主、次栖地都要让开邀战区。
	var ex:=Explorer.new()
	root.add_child(ex)
	ex.start("a1")
	ex.set_physics_process(false)
	for zone in ["magnet","rail"]:
		ex.visit_zone(zone,Vector2.ZERO,{},false)
		var center: Vector2=ex.town.sites.rival
		_check(ex._can_stand(center) and not Rivals.nearby(zone,center),zone+" 本地训练师独立接管")
		for key in ["west","east"]:
			_check(center.distance_to(ex.town.sites[key])>300,zone+" 岛上训练师远离出入口")
		var clearance:=_clearance(ex,zone,center)
		_check(clearance>Rivals.TALK_DISTANCE+25,zone+" 岛上训练师避开野战圈 "+str(clearance))
	ex.free()
	npc.free()
	return true


func _clearance(ex: Explorer, zone: String, center: Vector2) -> float:
	var nearest:=INF
	var ids:={}
	for mark: Dictionary in ex.town.landmarks():
		if not mark.has("species"): continue
		var id: String=mark.species
		_check(not ids.has(id) and zone in Habitats.zones(id) and ex.town.NESTS.get(id)==mark.pos,zone+" 实际栖息地 "+id)
		ids[id]=true
		nearest=minf(nearest,center.distance_to(mark.pos)-Habits.RHYTHM[id][0])
	var expected:=Habitats.members(zone)
	_check(not ids.is_empty() and ids.size()==expected.size() and ids.has_all(expected),zone+" 邀战净距覆盖全部栖息地")
	return nearest


func _walk(hero: String, zone: String, side: int) -> bool:
	var ex := Explorer.new()
	root.add_child(ex)
	ex.start(hero)
	ex.set_physics_process(false)
	var source: String = Route.gates(zone)[side].to
	var gate: Dictionary = Route.gates(source).filter(func(g): return g.to == zone).front()
	ex.visit_zone(zone,gate.arrival,{},false)
	var center := Rivals.point(zone)
	_check(ex.player.position == gate.arrival and ex._can_stand(center),zone+" 入口与中心可站")
	var clearance := _clearance(ex,zone,center)
	_check(clearance > Rivals.TALK_DISTANCE + 25,zone+" 邀战范围避开漫游与接触圈")
	# 草原西口先向下绕过灯囊螺，东口偏上绕过麦芽仓鼠。石滩西来避开砾堡蟹。
	var axis := Vector2.RIGHT if side == 0 else Vector2.LEFT
	var steps: Array = [[axis, 250]]
	if zone == "meadow":
		if side == 0: steps = [[axis+Vector2.DOWN,31],[axis,190]]
		else: steps = [[axis+Vector2.UP,20],[axis,99],[axis+Vector2.DOWN,21],[axis,180]]
	elif side == 0: steps = [[axis+Vector2.DOWN,15],[axis,225]]
	var encounter := ""
	for step in steps:
		for frame in step[1]:
			if Rivals.nearby(zone,ex.player.position): break
			ex._advance(step[0],1.0/60)
			_check(ex._can_stand(ex.player.position),zone+" 通行检查")
			var contact: String = ex.town.advance(1.0/60,ex.player.position,true)
			if not contact.is_empty(): encounter = contact
	for frame in 90:
		var contact: String = ex.town.advance(1.0/60,ex.player.position,true)
		if not contact.is_empty(): encounter = contact
	var reached := Rivals.nearby(zone,ex.player.position)
	print("WALK ",hero," ",source," -> ",zone," ",ex.player.position," clear=",snappedf(clearance,0.1)," encounter=",encounter)
	ex.free()
	return reached and encounter.is_empty()


func _cards() -> bool:
	var card := AuditCard.new()
	var journey := Journey.new()
	card.journey = journey
	root.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for id: String in LEVELS:
		var team := Teams.team(id)
		for wins in [0,2,Journey.JSON_SAFE_INT]:
			journey.party = Teams.team("meadow" if wins == 0 else "qinglan")
			journey.party.back().hp = 0
			card.setup(id,team,wins)
			await process_frame
			await process_frame
			_check(card.ready_to_fight and is_same(card.rivals,team),id+" 保持预览队伍")
			_check(card.frames.size() == 1+team.size()+journey.party.size(),id+" 头像齐全")
			_check(card.hp_ratios.size() == journey.party.size() and card.hp_ratios.back() == 0,id+" 倒下成员血条")
			var texts := card.captions.map(func(row): return row[0])
			_check(Teams.title(id) in texts and "累计 %d 胜" % wins in texts,id+" 名称胜场")
			_check((("已获得" if wins else "首胜纪念")+"  ·  "+Journey.MEDALS[id]) in texts,id+" 奖励")
			_check(("再战一场" if wins else "接受挑战") in texts,id+" 主操作")
			for unit in team:
				_check(unit.name in texts and unit.element in texts and ("Lv.%d" % unit.level) in texts,id+" 名称等级属性")
			var boxes := card.frames.duplicate()
			for row in card.captions:
				var rect: Rect2 = row[1]
				for other: Rect2 in boxes:
					if other.intersects(rect.grow(-1)):
						_check(false,id+" "+row[0]+" "+str(rect)+" 重叠 "+str(other))
				boxes.append(rect)
			for box: Rect2 in boxes:
				_check(AuditCard.VIEW.encloses(box),id+" 1280×720 画面内")
			print("CARD ",id," wins=",wins," labels=",texts.size()," art=",card.frames.size())
		var previous := team.duplicate(true)
		card.hide()
		journey.party.resize(1)
		card.show()
		card.queue_redraw()
		await process_frame
		await process_frame
		_check(card.hp_ratios == [1.0] and team == previous,id+" 整队返回刷新")
	_check(_controls(card), "键鼠检查完整执行")
	card.free()
	return true


func _controls(card: AuditCard) -> bool:
	var calls := []
	card.enter.connect(func(): calls.append("enter"))
	card.manage.connect(func(): calls.append("manage"))
	card.closed.connect(func(): calls.append("closed"))
	for key in [KEY_ENTER,KEY_LEFT,KEY_SPACE,KEY_D,KEY_KP_ENTER,KEY_P,KEY_J,KEY_ESCAPE,KEY_RIGHT,KEY_A]:
		var event := InputEventKey.new()
		event.keycode = key
		card.handle(event)
		event.pressed = true
		event.echo = true
		card.handle(event)
		event.echo = false
		card.handle(event)
	_check(calls == ["enter","manage","enter","manage","closed","closed"] and card.ready_to_fight,"键盘与长按过滤")
	calls.clear()
	for box: Rect2 in [card.FIGHT,card.PARTY,card.BACK,Rect2()]:
		var hover := InputEventMouseMotion.new()
		hover.position = box.get_center()
		card.handle(hover)
		_check(card._hover == box, "悬停反馈")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = hover.position
		card.handle(click)
		click.pressed = true
		card.handle(click)
	_check(calls == ["enter","manage","closed"],"点击三个按钮及空白区")
	return true
