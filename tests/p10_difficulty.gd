extends SceneTree
## 以可复现的同个体阵容对比拆部位、应对地裂与全力输出，非玩家胜率。
const Growth = preload("res://battle/growth.gd")
const Species = preload("res://battle/species.gd")
const Duel = preload("res://battle/duel.gd")
const Teams = preload("res://battle/field_teams.gd")
const Journey = preload("res://core/journey.gd")
const CASES := [
	["qinglan",7,["ember","tide","oat","spark","crag","ray"]],
	["qinglan",10,["ember","tide","oat","spark","crag","ray"]],
	["crab",8,["spark","oat","tide"]],
	["crab",11,["spark","oat","tide"]],
	["turtle",8,["tide","oat","ex10"]],
	["turtle",14,["tide","oat","ex10"]],
	["turtle",12,["tide","oat","ex10","crag","ray","ember"]],
	["turtle",14,["tide","oat","ex10","crag","ray","ember"]],
]
const FIELD_CASES := [
	["meadow",2,["ember","tide"]],
	["meadow",3,["ember","tide"]],
	["meadow",2,["ember","tide","lamp"]],
	["shore",4,["ember","tide","lamp"]],
	["shore",5,["ember","tide","lamp"]],
	["shore",4,["ember","tide","lamp","spark"]],
]
const SAMPLES := 12
var checks := 0
var errors := 0
var matches := 0


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		push_error("balance "+reason)
		errors += 1


func _squad(setup: Array, trial: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20221226+trial
	var trip := Journey.new()
	trip.party.clear()
	for id: String in setup[2]:
		var u := Species.make(id)
		u.iv = []
		for i in 6: u.iv.append(rng.randi_range(0,3))
		u["trait"] = {"name":Growth.TRAITS.keys()[rng.randi_range(0,5)]}
		Growth.ensure(u)
		while u.level < setup[1]: Growth.award(u,Growth.needed(u.level))
		if u.level>=5: _check(Growth.equip(u,3,8),"signature "+id)
		trip.party.append(u)
	trip.collect_evolutions()
	trip.heal()
	for u in trip.party:
		_check(u.stage==int(setup[1]>=10)+int(setup[1]>=20 and Growth.Forms.count_for(u.id)==3) and u.level==setup[1] and Growth.free_points(u)==0,"natural team")
	return trip.party


func _run_match(setup: Array, trial: int, strategy: bool) -> Dictionary:
	var d := Duel.new()
	var units := _squad(setup,trial)
	var backup := units.duplicate(true)
	match setup[0]:
		"crab": d.start_boss(units,true)
		"qinglan","meadow","shore": d.start_trainer(units,Teams.team(setup[0]))
		"turtle": d.start_vault(units,"boss",true)
	var turns := 0
	var blocks := 0
	for frame in 5000:
		if not d.outcome.is_empty(): break
		var side := d.tick()
		if side<0: continue
		var pick := -1
		if side==1:
			pick=d.choose_ai()
		else:
			var snap := d.snapshot()
			if strategy and setup[0]=="crab":
				d.select_part(2 if snap.parts[2].hp>0 else (1 if snap.parts[1].hp>0 else 0))
			var moves := d.options(0)
			var best := -1
			for i in 4:
				if not moves[i].enabled: continue
				if strategy and setup[0]=="turtle" and snap.charging and moves[i].kind=="guard" and not snap.teams[0][snap.active[0]].guard and d.forecast()[0]==1:
					pick=i
					blocks+=1
					break
				var amount: int = moves[i].get("damage",0)
				if amount>best:
					pick=i
					best=amount
		if pick<0 or d.resolve(side,pick).is_empty():
			_check(false,"stalled "+setup[0])
			break
		turns+=1
	var end := d.snapshot()
	var hp := 0
	for u in end.teams[0]: hp+=u.hp
	_check(not d.outcome.is_empty() and units==backup,"ended + isolated")
	matches+=1
	return {"won":int(d.outcome=="won"),"turns":turns,"hp":hp,"blocks":blocks}



func _initialize() -> void:
	var field := "--field" in OS.get_cmdline_user_args()
	for setup in (FIELD_CASES if field else CASES):
		for strategy in ([false,true] if setup[0] in ["crab","turtle"] else [false]):
			var wins := 0
			var actions := 0
			var left := 0
			for i in SAMPLES:
				var r := _run_match(setup,i,strategy)
				wins += r.won
				actions += r.turns
				left += r.hp
			print("%s Lv.%d x%d tactical=%s wins=%d/%d actions=%.1f hp=%.1f"%[setup[0],setup[1],setup[2].size(),strategy,wins,SAMPLES,actions/float(SAMPLES),left/float(SAMPLES)])
	_check(matches==(FIELD_CASES.size()*SAMPLES if field else 168),"complete")
	print("P10-DIFFICULTY matches=",matches," checks=",checks," errors=",errors)
	quit(0 if errors==0 else 1)
