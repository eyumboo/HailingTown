extends SceneTree
## 以相同的个体、词条和策略比较自动分配与保留空点。只有样本队伍，不能当作玩家胜率。
const Growth = preload("res://battle/growth.gd")
const Species = preload("res://battle/species.gd")
const Duel = preload("res://battle/duel.gd")
const Trainer = preload("res://battle/trainer.gd")
const Journey = preload("res://core/journey.gd")
const CASES := [
	["青岚",5,["ember","tide","oat"]],
	["灯塔",5,["spark","oat","tide"]],
	["精英",7,["tide","oat","ex10"]],
	["巨龟",8,["tide","oat","ex10"]],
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


func _squad(setup: Array, trial: int, assign: bool) -> Array:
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
		if not assign: Growth.refund(u)
		_check(Growth.equip(u,3,8),"signature "+id)
		trip.party.append(u)
	trip.collect_evolutions()
	trip.heal()
	for u in trip.party:
		var expected_stage := int(setup[1]>=10) + int(setup[1]>=20)
		_check(u.stage==expected_stage and u.level==setup[1] and Growth.free_points(u)==(0 if assign else (u.level-1)*3),"natural team")
	return trip.party


func _run_match(setup: Array, trial: int, assign: bool) -> Dictionary:
	var d := Duel.new()
	var units := _squad(setup,trial,assign)
	var backup := units.duplicate(true)
	match setup[0]:
		"灯塔": d.start_boss(units)
		"青岚": d.start_trainer(units,Trainer.team())
		"精英": d.start_vault(units,"elite")
		"巨龟": d.start_vault(units,"boss")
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
			if setup[0]=="灯塔":
				d.select_part(2 if snap.parts[2].hp>0 else (1 if snap.parts[1].hp>0 else 0))
			var moves := d.options(0)
			var best := -1
			for i in 4:
				if not moves[i].enabled: continue
				if setup[0]=="巨龟" and snap.charging and moves[i].kind=="guard":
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
	for setup in CASES:
		for assign in [false,true]:
			var totals := {"won":0,"turns":0,"hp":0,"blocks":0}
			for trial in SAMPLES:
				var row := _run_match(setup,trial,assign)
				for key in totals: totals[key]+=row[key]
			print("FIGHT ",setup[0]," Lv.",setup[1]," points=",assign," wins=",totals.won,"/",SAMPLES,
				" mean_turns=%.2f mean_hp=%.2f blocks=%d"%[totals.turns/float(SAMPLES),totals.hp/float(SAMPLES),totals.blocks])
			if assign:
				_check(totals.won>0,"a legal winning route "+setup[0])
				if setup[0]=="巨龟": _check(totals.blocks>=SAMPLES,"boss telegraph")
	# 保留原 96 场低等级对战，另核对原三段样本队在新门槛前后的自然阶段。
	for level in [9, 10, 19, 20]:
		for assign in [false, true]:
			_squad(["进化",level,CASES[3][2]],0,assign)
	print("P9-BALANCE matches=",matches," checks=",checks," errors=",errors)
	quit(1 if errors else 0)
