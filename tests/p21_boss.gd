extends SceneTree
## 在内存中检查部位、预告、替补反制与整场战斗，无需正式旅行档。

const Boss := preload("res://battle/sky_boss.gd")
const Duel := preload("res://battle/duel.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Runner := preload("res://battle/runner.gd")
const IDS := ["sky01","sky07","sky11","sky15","sky17","sky20"]
var checks := 0
var failures := 0


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	if failures <= 12: printerr("FAIL ",label)


func _unit(id: String, level: int, advanced:=false) -> Dictionary:
	var u := Species.make(id)
	u.stage = Growth.Forms.count_for(id)-1
	u.level = level
	if not advanced:
		u.iv = [2,2,2,2,2,2]
		u["trait"] = {"name":"坚韧"}
	Growth.ensure(u)
	Growth.auto_spend(u)
	Growth.equip(u,3,Growth.SIGNATURE_INDEX)
	if advanced: Growth.equip(u,1,Growth.ADVANCED_INDEX)
	u.hp = u.max_hp
	return u


func _parts(hard: bool) -> void:
	var b := Boss.new(hard)
	_check(b.body.level==(40 if hard else 35) and b.body.element=="光" and b.body.id=="firmament","朝晖属性等级")
	_check(b.parts.map(func(p): return p.name)==["本体","白昼翼","黑夜翼"],"选靶")
	var life: int = b.body.hp
	_check(b.preview(100,{})==70 and b.preview(1,{})==1 and b.preview(0,{})==0,"护体减伤")
	for i in 3:
		var before := b.move()
		_check(b.move()==before and not b.charging,"预览不执行动作")
		b.finish_action()
	_check(b.charging and b.remaining>0,"蓄力")
	_check(b.select_part(1) and b.preview(100,{})==100,"白昼翼独立")
	b.take_hit(9999)
	_check(b.part==0 and not b.select_part(1) and b.body.hp==life and b.preview(100,{})==100,"白昼翼破坏不溢伤")
	_check(not b.charging and b.staggered and b.remaining==0,"击破打断")
	b.finish_action()
	b.take_hit(ceili(life*.35))
	_check(b.stage==2 and not b.staggered and b.body.element=="暗" and b.move().name=="暮影掠空","暮影转暗")
	for i in 2: b.finish_action()
	_check(b.charging,"二阶段蓄力加快")
	var full: int = b.move().power
	b.take_hit(b.remaining-1)
	_check(b.remaining==1 and b.charging,"未到阈值继续蓄力")
	b.take_hit(1)
	_check(b.remaining==0 and b.staggered and not b.charging,"打满阈值中断")
	b.finish_action()
	_check(b.select_part(2),"黑夜翼")
	b.take_hit(9999)
	for i in 2: b.finish_action()
	_check(b.charging and b.move().power<full,"击破黑夜翼削弱日蚀")
	b.finish_action()
	b.take_hit(ceili(life*.35))
	_check(b.stage==3 and b.body.element=="光","全蚀蓄力前归光")
	b.finish_action()
	_check(b.stage==3 and b.charging and b.body.element=="暗","全蚀蓄力时转暗")
	b.finish_action()
	_check(not b.charging and b.body.element=="光","日蚀结束归光")
	b.finish_action()
	b.take_hit(b.remaining)
	_check(not b.charging and b.staggered and b.body.element=="光","日蚀中断归光")
	b.take_hit(9999)
	_check(b.body.hp==0 and not b.charging and not b.staggered and b.remaining==0,"本体终止")


func _response(replace: bool) -> void:
	var d := Duel.new()
	_check(d.start_sky_boss([_unit("sky01",36),_unit("sky11",38),_unit("sky20",40)],true),"进入战斗")
	d.enable_replacements(true)
	d._boss._beats = 2
	for i in 3: d._battle.set_speed(0,i,1)
	if replace: d._teams[0][0].hp=1
	d._battle.shift_bar(1,100)
	var event := d.resolve_auto(1)
	_check(event.name=="日蚀蓄力" and d.snapshot().charging,"日蚀预告")
	if replace:
		_check(d.snapshot().pending_replacement and d.forecast(2)[0]==0 and d.replace_with(2),"替补反制")
	_check(d.snapshot().ready==0,"慢速反制")
	var unguarded: int = d.options(1)[0].damage
	_check(d.resolve(0,2).kind=="guard","防御")
	_check(d.options(1)[0].damage<=ceili(unguarded*.5),"主动减伤")


func _fight(hard: bool, level: int, lose := false, advanced:=false) -> void:
	var team := []
	for id in IDS: team.append(_unit(id,level,advanced))
	if lose:
		team.resize(1)
		team[0].hp=1
	var start := team.duplicate(true)
	var runner := Runner.new()
	_check(not runner.start_sky_boss([],hard),"拒绝空队")
	_check(runner.start_sky_boss(team,hard),"开战")
	runner.enable_replacements(true)
	var stages := []
	var breaks := []
	for i in 1200:
		var state := runner.snapshot()
		if state.stage not in stages: stages.append(state.stage)
		if runner.phase=="result": break
		if runner.phase in ["choice","replace"]:
			var acted := runner.submit_auto()
			_check(acted,"自动行动")
			if not acted: break
			if runner.event.has("broken_part"): breaks.append(runner.event.broken_part)
		else: runner.advance(3)
	var result := runner.snapshot()
	var alive := 0
	for member in result.teams[0]:
		if member.hp>0: alive+=1
	print("sky boss hard=",hard," lv=",level," ",result.outcome," turns=",result.turns,
		" stages=",stages," broken=",breaks," rival=",result.parts[0].hp," alive=",alive)
	_check(runner.phase=="result" and result.outcome==("lost" if lose else "won"),"完整胜负")
	if not lose:
		_check(stages==[1,2,3] and breaks==[1,2],"三阶段及双翼")
	_check(team==start,"队伍副本")
	_check(runner.start_sky_boss(team,hard) and runner.snapshot().stage==1 and runner.snapshot().parts[1].hp>0,"重赛")
	runner.start_medusa(team)
	_check(runner.snapshot().sky_boss.is_empty() and not runner.snapshot().medusa.is_empty(),"下一战独立")


func _initialize() -> void:
	seed(214)
	for hard in [false,true]:
		_parts(hard)
		_fight(hard,40 if hard else 36)
		_fight(hard,37,false,true)
	_response(false)
	_response(true)
	_fight(true,36,true)
	print("P21_BOSS checks=",checks," errors=",failures)
	quit(1 if failures else 0)
