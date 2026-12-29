extends SceneTree
## 不读取玩家进度。两档完整行动、慢速补位、防御和吸取均用实际 Duel 行动验证。
const Boss := preload("res://battle/orchid_boss.gd")
const Duel := preload("res://battle/duel.gd")
const Runner := preload("res://battle/runner.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const SKY := ["sky01","sky07","sky11","sky15","sky17","sky20"]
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
	_check(b.body.level==(40 if hard else 38) and b.body.element=="木" and b.body.id=="orchid","等级与属性")
	_check(b.parts.map(func(p): return p.name)==["本体","悬花","护叶"],"三部位")
	var life: int = b.body.hp
	_check(b.preview(100,{})==80 and b.preview(1,{})==1 and b.preview(0,{})==0,"护叶仅对本体减伤")
	var strike := b.move()
	_check(b.move()==strike and not b.charging,"预览不执行")
	b.finish_action()
	_check(b.charging and b.move().name=="悬花汲蜜","首次预告")
	_check(b.select_part(2) and b.preview(100,{})==100,"护叶独立")
	b.take_hit(9999)
	_check(b.part==0 and not b.select_part(2) and b.body.hp==life and b.preview(100,{})==100,"护叶破坏不溢伤")
	_check(b.charging and not b.staggered,"击破护叶不打断吸取")
	b.take_hit(ceili(life*.35))
	_check(b.stage==2 and b.snapshot(false).limit==(4 if hard else 3),"中段")
	b.take_hit(ceili(life*.35))
	_check(b.stage==3 and b.snapshot(false).limit==(5 if hard else 4),"终段")
	b.select_part(1)
	b.take_hit(9999)
	_check(not b.charging and b.staggered and b.stored==0 and not b.select_part(1),"击破悬花打断吸取")
	for i in 5:
		b.finish_action()
		_check(not b.staggered and not b.charging and b.move().name=="垂蔓横扫","花落后永不吸取")
	b.take_hit(9999)
	_check(b.body.hp==0 and not b.charging and not b.staggered and b.stored==0,"本体终止")


func _response(hard: bool, guard: bool, stock: int, replace := false, break_it:=false) -> void:
	var d := Duel.new()
	_check(d.start_orchid_boss([_unit("sky01",39),_unit("sky11",38),_unit("sky20",40)],hard),"进入战斗")
	d.enable_replacements(true)
	for i in 3: d._battle.set_speed(0,i,1)
	if replace: d._teams[0][0].hp = 1
	d._battle.shift_bar(1,100)
	var strike := d.resolve_auto(1)
	_check(strike.name=="垂蔓横扫" and d.snapshot().charging,"吸能预告")
	if replace:
		_check(d.snapshot().pending_replacement and d.forecast(2)[0]==0 and d.replace_with(2),"替补反制")
	_check(d.snapshot().ready==0,"慢速必有回应")
	var unguarded: int = d.options(1)[0].damage
	if guard:
		_check(d.resolve(0,2).kind=="guard","主动防御")
		_check(d.options(1)[0].damage<=ceili(unguarded*.5),"主动减伤")
	else:
		_check(d.resolve(0,0).kind=="attack","抢攻")
	d._battle.shift_bar(1,100)
	d._battle.drain_ep(0,5)
	d._battle.recover_ep(0,stock)
	var state := d.snapshot()
	var slot: int = state.active[0]
	for i in 7:
		d.options(1)
		d.options(0)
		d.forecast()
	_check(state==d.snapshot(),"吸能只读预览")
	var drain := d.resolve_auto(1)
	var count := 0 if guard else mini(stock,state.orchid.limit)
	_check(drain.orchid_blocked==guard and drain.orchid_drain==count,"只吸实际余量")
	_check(d.snapshot().orchid.stored==count and d.snapshot().teams[0][slot].ep==stock-count,"储能与实扣一致")
	for i in 3:
		if i!=slot: _check(state.teams[0][i].ep==d.snapshot().teams[0][i].ep,"替补 EP 不变")
	if count>0:
		_check(d.snapshot().ready==0 and d._boss.move().power==43+19*count,"储能按量增伤且有反制")
		if break_it:
			d._boss.parts[1].hp=1
			d.select_part(1)
			var hit := d.resolve(0,0)
			_check(hit.interrupted and hit.broken_part==1 and d.snapshot().orchid.stored==0,"击破清空储能")
			_check(d.snapshot().part==0 and not d.select_part(1),"自动回到本体")
			return
		d.resolve(0,2)
	d._battle.shift_bar(1,100)
	var swing := d.resolve_auto(1)
	_check(swing.orchid_spent==count and d.snapshot().orchid.stored==0 and d.snapshot().charging,"挥藤消费并重新预告")


func _fight(ids: Array, hard: bool, level: int, lose := false) -> void:
	var team := []
	for id in ids: team.append(_unit(id,level))
	if lose:
		team.resize(1)
		team[0].hp=1
	var start := team.duplicate(true)
	var runner := Runner.new()
	_check(not runner.start_orchid_boss([],hard),"拒绝空队")
	_check(runner.start_orchid_boss(team,hard),"开战")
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
	print("orchid ",ids[0]," hard=",hard," lv=",level," ",result.outcome," turns=",result.turns,
		" stages=",stages," broken=",breaks," rival=",result.parts[0].hp," alive=",alive)
	_check(runner.phase=="result" and result.outcome==("lost" if lose else "won"),"胜负")
	if not lose: _check(stages==[1,2,3] and breaks==[1,2],"三阶段及双部位")
	_check(team==start,"队伍副本")
	_check(runner.start_orchid_boss(team,hard) and runner.snapshot().stage==1 and runner.snapshot().parts[1].hp>0,"重赛")
	runner.start_sky_boss(team)
	_check(runner.snapshot().orchid.is_empty() and not runner.snapshot().sky_boss.is_empty(),"神鸟独立")
	runner.start_medusa(team)
	_check(runner.snapshot().orchid.is_empty() and not runner.snapshot().medusa.is_empty(),"灯母独立")


func _initialize() -> void:
	seed(217)
	for hard in [false,true]:
		_parts(hard)
		_response(hard,true,5)
		_response(hard,true,3,true)
		_response(hard,false,0)
		_response(hard,false,1)
		_response(hard,false,5)
		_response(hard,false,5,true,true)
		_fight(SKY,hard,40 if hard else 38)
		_fight(BLOOM,hard,40 if hard else 38)
	_fight(SKY,true,38,true)
	print("P25_BOSS checks=",checks," errors=",errors)
	quit(1 if errors else 0)
