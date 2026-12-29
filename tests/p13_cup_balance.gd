extends SceneTree
## 可单跑 -- --families 或 -- --teams。--alt 替换团体赛的分组和出场顺序。
## 家族轮赛双向交换先后手。团体赛对手走正式训练师 AI，挑战方只看当次收益。
const Cup := preload("res://battle/cup_teams.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Forms := preload("res://core/forms.gd")
const Duel := preload("res://battle/duel.gd")
const IDS := Species.WILD
var checks := 0
var errors := 0
var singles := 0
var squads := 0
var probes := 0
var incomplete := 0
var longest := 0
var relay_count := 0
var sample_cache := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var start := Time.get_ticks_msec()
	if "--teams" not in args:
		_round_robin()
		_probe()
	if "--families" not in args: _cup("--alt" in args)
	_check(singles + squads > 0, "缺少有效对照")
	_check(incomplete == 0, "战斗未在行动上限内结束")
	print("P13_CUP_BALANCE singles=%d probes=%d squads=%d incomplete=%d max_actions=%d relays=%d seconds=%.2f checks=%d errors=%d" %
		[singles,probes,squads,incomplete,longest,relay_count,(Time.get_ticks_msec()-start)/1000.0,checks,errors])
	quit(0 if errors == 0 else 1)


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error("P13_CUP_BALANCE " + reason)


func _sample(id: String, level: int) -> Dictionary:
	# 无装备，等个体，自动培养。四招都不超过 3 EP，省力词条不改变消耗。
	var key := id + "/" + str(level)
	if key in sample_cache: return sample_cache[key]
	var u := Species.make(id)
	u.level = level
	u.iv = [1,1,1,1,1,1]
	u["trait"] = {"name":"省力"}
	u.moves = [0,1,2,Growth.SIGNATURE_INDEX]
	u.stage = 0
	for step in Forms.sequence(id):
		if level >= Forms.threshold(id,step.from): u.stage = step.to
	Growth.ensure(u)
	Growth.auto_spend(u)
	u.hp = u.max_hp
	_check(Growth.valid_moves(u,u.moves), "对照配招 " + id)
	sample_cache[key] = u
	return u


func _round_robin() -> void:
	# 同速同条由 0 方先出手。每族两侧各 119 场，避免图鉴排序带来先手偏差。
	var wins := {}
	var first_wins := 0
	for id in IDS: wins[id] = 0
	for a: String in IDS:
		for b: String in IDS:
			if a == b: continue
			var result := _play([_sample(a,20)], [_sample(b,20)], false)
			singles += 1
			if result.winner < 0: continue
			if result.winner == 0: first_wins += 1
			wins[a if result.winner == 0 else b] += 1
	var order := wins.keys()
	order.sort_custom(func(a,b): return wins[a] > wins[b])
	print("1v1 Lv.20 | first_slot_wins=%d/%d" % [first_wins,singles])
	for id in order:
		print("  %s %s %d/%d" % [id, _sample(id,20).name, wins[id], 2*(IDS.size()-1)])
	_check(IDS.size() == 120 and singles == 120 * 119 and wins.size() == 120, "家族轮赛覆盖")


func _probe() -> void:
	# 首轮两端是沉钟水母、绯花剑鳐。对手不变，只把本人第一槽撞击换成气浪。
	for id in ["ex44","ex45"]:
		var unit := _sample(id,20).duplicate(true)
		_check(Growth.equip(unit,0,4), "免费特攻对照")
		var wins := 0
		for other in IDS:
			if id == other: continue
			var rival := _sample(other,20)
			wins += int(_play([unit],[rival],false).winner == 0)
			wins += int(_play([rival],[unit],false).winner == 1)
			probes += 2
		print("  免费招换气浪 %s %d/%d" % [unit.name,wins,2*(IDS.size()-1)])
	_check(probes == 476, "气浪配招对照覆盖")


func _cup(alternate: bool) -> void:
	# 步长与 120 互质。每名对手在两种规模下各遇全图鉴一轮，三人队和六人队均无补位。
	var step := 31 if alternate else 17
	var start := 9 if alternate else 0
	print("Team rotation: step=%d start=%d" % [step,start])
	for free in [false,true]:
		for size in [3,6]:
			var count := ceili(float(IDS.size()) / size)
			var total_wins := 0
			var total_actions := 0
			for index in 12:
				var rivals := Cup.team(index,size,free)
				var wins := 0
				var actions := 0
				var relays_before := relay_count
				var tested := {}
				for i in count:
					var challengers := []
					for slot in size:
						var id: String = IDS[(start+(i*size+slot)*step) % IDS.size()]
						tested[id] = true
						challengers.append(_sample(id,rivals[0].level))
					var result := _play(challengers,rivals,true)
					squads += 1
					wins += int(result.winner == 1)
					actions += result.actions
				_check(tested.size() == 120, "团体赛挑战方覆盖")
				total_wins += wins
				total_actions += actions
				print("  %02d %s Lv.%d AI=%d/%d actions=%.1f relays=%d" %
					[index,Cup.card(index).name,rivals[0].level,wins,count,float(actions)/count,relay_count-relays_before])
			print("free=%s size=%d AI=%d/%d mean_actions=%.1f" %
				[free,size,total_wins,12*count,float(total_actions)/(12*count)])
	_check(squads == 1440, "杯赛覆盖")
	_check(relay_count > 0, "真实 AI 至少成功接力一次")


func _pick(moves: Array) -> int:
	# 两侧同一策略，优先伤害与当前回复总和，同分用更省 EP 的招式。
	var best := -1
	var score := -1
	for i in 4:
		var move: Dictionary = moves[i]
		if not move.enabled: continue
		var value: int = move.get("damage",0) + move.get("heal",0)
		if value > score or (value == score and move.cost < moves[best].cost):
			score = value
			best = i
	return best


func _play(left: Array, right: Array, trainer: bool) -> Dictionary:
	var d := Duel.new()
	var actions := 0
	var cap := 100 * left.size()
	_check(d.start_trainer(left,right), "创建对局")
	for tick in cap * 20:
		if d.outcome != "" or actions >= cap: break
		var side := d.tick()
		if side < 0: continue
		var move := d.choose_ai() if side == 1 and trainer else _pick(d.options(side))
		var event := d.resolve(side, move)
		if event.is_empty():
			_check(false, "行动失败 %s / %s 位置%d 动作%d" % [left[0].id,right[0].id,side,move])
			break
		if event.kind == "relay": relay_count += 1
		actions += 1
	if d.outcome.is_empty():
		incomplete += 1
		var end := d.snapshot()
		var a: Dictionary = end.teams[0][end.active[0]]
		var b: Dictionary = end.teams[1][end.active[1]]
		print("  UNRESOLVED %s(%d) / %s(%d) Lv.%d size=%d actions=%d" %
			[a.id,a.hp,b.id,b.hp,a.level,left.size(),actions])
		return {"winner":-1,"actions":actions}
	longest = maxi(longest,actions)
	return {"winner":int(d.outcome == "lost"),"actions":actions}
