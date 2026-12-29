extends SceneTree
## 不读取玩家进度。两档完整行动、慢速补位、防御和回溯均用实际 Duel 行动验证。
const Boss := preload("res://battle/hour_boss.gd")
const Duel := preload("res://battle/duel.gd")
const Runner := preload("res://battle/runner.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const SKY := ["sky01","sky07","sky11","sky15","sky17","sky20"]
const SAND := ["sun04","sun06","sun07","sun08","sun12","sun13"]
const BLOOM := ["bud01","bud02","bud04","bud06","bud08","bud11"]
var checks := 0
var errors := 0


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors <= 15: printerr("FAIL ",label)


func _unit(id: String, level: int) -> Dictionary:
	var u := Species.make(id)
	u.stage = Growth.Forms.count_for(id)-1
	u.level = level
	u.iv = [2,2,2,2,2,2]
	u["trait"] = {"name":"坚韧"}
	Growth.ensure(u)
	Growth.auto_spend(u)
	Growth.equip(u,3,Growth.SIGNATURE_INDEX)
	u.hp = u.max_hp
	return u


func _parts(hard: bool) -> void:
	var b := Boss.new(hard)
	_check(b.body.level==40 and b.body.element=="土" and b.body.id=="hour","等级和属性")
	_check(b.parts.map(func(p): return p.name)==["本体","沙漏","镰尾"],"部位")
	var full: int = b.body.hp
	var uses := 3 if hard else 2
	_check(b.reversals==uses,"回溯上限")
	b.take_hit(52)
	b.take_hit(0)
	b.take_hit(47)
	b.take_hit(121)
	b.select_part(1)
	b.take_hit(10)
	b.select_part(2)
	b.take_hit(12)
	var state := b.snapshot(false)
	state.hits.clear()
	_check(b.snapshot(false).hits==[47,121] and b.snapshot(false).heal==168,"最新两击，不含部位与零伤")
	_check(b.move().name=="沙海噬咬" and not b.charging,"仅试算")
	b.settle({"text":""})
	_check(b.charging and b.move().name=="逆刻回砂","回溯预告")
	var e := {"text":""}
	b.settle(e)
	_check(e.rewound==168 and b.parts[0].hp==full-52 and b.body.hp==full-52,"仅本体按实回复")
	_check(b.parts[1].hp==b.parts[1].max_hp-10 and b.parts[2].hp==b.parts[2].max_hp-12,"零件不随回溯修复")
	_check(b.snapshot(false).hits.is_empty() and b.reversals==uses-1,"已回溯记录不可重用")
	_check(b.charging and b.auto_target()==2 and b.move().name=="镰尾追斩","追斩预告与选靶")
	b.take_hit(9999)
	_check(not b.select_part(2) and b.part==0 and b.staggered and not b.charging and b.move().power==9,"断尾打断")
	b.settle({"text":""})
	b.take_hit(ceili(full*.36))
	_check(b.stage==2,"阶段二")
	b.settle({"text":""})
	b.settle({"text":""})
	_check(b.body.hp==full-52 and b.stage==2,"回溯不回退阶段")
	for i in 12: b.settle({"text":""})
	_check(b.reversals==0 and b.move().name!="逆刻回砂" and not b.charging,"回溯耗尽，断尾后不再追斩")
	b.take_hit(ceili(full*.72))
	_check(b.stage==3 and b.snapshot(false).hits.is_empty(),"终刻可稳定输出")
	b.take_hit(9999)
	_check(b.body.hp==0 and not b.charging and b.snapshot(true).next.is_empty(),"本体归零终止")


func _response(hard: bool, replace: bool, break_part: int) -> void:
	var d := Duel.new()
	_check(d.start_hour_boss([_unit("sky01",40),_unit("sky11",40),_unit("sky20",40)],hard),"进入")
	d.enable_replacements(true)
	for i in 3: d._battle.set_speed(0,i,1)
	if replace: d._teams[0][0].hp = 1
	d._battle.shift_bar(0,100)
	var attack := d.resolve(0,0)
	var amount: int=attack.damage
	_check(amount>0 and d.snapshot().hour.heal==amount,"实际记录伤害")
	d._battle.shift_bar(1,100)
	d.resolve_auto(1)
	_check(d.snapshot().hour.step==1 and d.snapshot().charging,"预告回砂")
	if replace:
		_check(d.snapshot().pending_replacement and d.forecast(2)[0]==0 and d.replace_with(2),"慢速替补")
	_check(d.snapshot().ready==0,"预告后必有回应")
	var snap := d.snapshot()
	for i in 6:
		d.options(1)
		d.options(0)
		d.forecast()
	_check(d.snapshot()==snap,"预览不修改快照")
	if break_part==1:
		d._boss.parts[1].hp=1
		d.select_part(1)
		var hit := d.resolve(0,0)
		_check(hit.broken_part==1 and hit.interrupted and d.snapshot().staggered,"打断当前回溯")
		_check(d.snapshot().part==0 and d.snapshot().hour.heal==0 and d.snapshot().hour.shots==0,"清除记录")
		d._battle.shift_bar(1,100)
		_check(not d.resolve_auto(1).has("rewound") and d.snapshot().parts[0].hp==snap.parts[0].hp,"永久停用")
		return
	var block := d.resolve(0,2)
	_check(block.kind=="guard","防御")
	d._battle.shift_bar(1,100)
	var rewind := d.resolve_auto(1)
	_check(rewind.rewound==amount and d.snapshot().parts[0].hp==snap.parts[0].max_hp,"实战回溯量")
	_check(d.snapshot().hour.step==2 and d.snapshot().ready==0,"追斩反制")
	if break_part==2:
		d._boss.parts[2].hp=1
		d.select_part(2)
		var hit := d.resolve(0,0)
		_check(hit.broken_part==2 and hit.interrupted and d.snapshot().staggered,"打断当前追斩")
	else:
		var unguarded: int = d.options(1)[0].damage
		d.resolve(0,2)
		d._battle.shift_bar(1,100)
		var cut := d.resolve_auto(1)
		_check(cut.scythe and cut.damage<=ceili(unguarded*.5),"防御追斩")


func _fight(ids: Array, hard: bool, level: int, lose := false) -> void:
	var team := []
	for id in ids: team.append(_unit(id,level))
	if lose:
		team.resize(1)
		team[0].hp=1
	var start := team.duplicate(true)
	var runner := Runner.new()
	_check(not runner.start_hour_boss([],hard),"拒绝空队")
	_check(runner.start_hour_boss(team,hard),"开战")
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
	print("hour ",ids[0]," hard=",hard," lv=",level," ",result.outcome," turns=",result.turns,
		" stages=",stages," broken=",breaks," rival=",result.parts[0].hp," alive=",alive)
	_check(runner.phase=="result" and result.outcome==("lost" if lose else "won"),"胜负")
	if not lose: _check(stages==[1,2,3] and 1 in breaks and 2 in breaks,"三阶段及双部位")
	_check(team==start,"队伍副本")
	_check(runner.start_hour_boss(team,hard) and runner.snapshot().stage==1 and runner.snapshot().parts[1].hp>0,"重赛")
	runner.start_sky_boss(team)
	_check(runner.snapshot().hour.is_empty() and not runner.snapshot().sky_boss.is_empty(),"神鸟独立")
	runner.start_medusa(team)
	_check(runner.snapshot().hour.is_empty() and not runner.snapshot().medusa.is_empty(),"灯母独立")


func _initialize() -> void:
	seed(218)
	for hard in [false,true]:
		_parts(hard)
		for part in 3:
			_response(hard,false,part)
			_response(hard,true,part)
		_fight(SKY,hard,40 if hard else 38)
		_fight(BLOOM,hard,40)
		_fight(SAND,hard,40 if hard else 38)
	_fight(SKY,true,38,true)
	print("P26_BOSS checks=",checks," errors=",errors)
	quit(1 if errors else 0)
