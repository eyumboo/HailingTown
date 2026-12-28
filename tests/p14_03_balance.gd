extends SceneTree
## 默认逐族配对快测。传 -- --audit 则逐族交换左右场，-- --boss 另跑轰雷巨鹿的成对比较。
## 直接用正式结算，双方都只看招式预览。胜场仅用于发现极端值，不能等同于玩家胜率。
const Species = preload("res://battle/species.gd")
const Growth = preload("res://battle/growth.gd")
const Duel = preload("res://battle/duel.gd")
const Forms = preload("res://core/forms.gd")
const Showcase = preload("res://battle/showcase.gd")
const Gear = preload("res://core/gear.gd")
const Relay = preload("res://battle/relay.gd")
var checks := 0
var errors := 0
var battles := 0
var most := 0
var relay_count := 0
var held := {}
var seen := {}
var audit := false


func _initialize() -> void:
	seed(140327)
	audit = "--audit" in OS.get_cmdline_user_args()
	var cases := [_rounds,_teams]
	if "--boss" in OS.get_cmdline_user_args(): cases.append(_stag)
	for test: Callable in cases:
		if test.call() != true:
			printerr("未执行完毕 ",test.get_method())
			errors += 1
	print("P14_03_BALANCE checks=",checks," errors=",errors," games=",battles," longest=",most," relays=",relay_count)
	quit(1 if errors else 0)


func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok: return
	if errors < 12: printerr("FAIL ",message)
	errors += 1


func _member(i: int, tuned: bool, gear := "", choice := 0) -> Dictionary:
	var id: String = Species.WILD[i % Species.WILD.size()]
	var u := Species.make(id)
	u.level = Growth.MAX_LEVEL
	u.iv = [1,1,1,1,1,1]
	u["trait"] = {"name":"坚韧"}
	u.stage = Forms.count_for(id)-1
	Growth.ensure(u)
	Growth.auto_spend(u)
	u.hp = u.max_hp
	if tuned:
		# 免费攻击优先满足连招前置。需要防御起手的专属保留防御，其他带低费补盲。
		var contact := id in ["ex05","ex17","ex19","ex20","ex28","ex35"]
		var guard := id in ["ex12","ex18","ex21"]
		u.moves.assign([0 if contact or u.stats[1] >= u.stats[3] else 4,1,2 if guard else 5,8])
	if gear != "":
		u.gear = gear
		var pool := Relay.pool(id)
		u.relay = pool[choice%pool.size()]
		seen[id] = true
		held[gear] = true
	return u


func _pick(d: Duel, side: int) -> int:
	var moves := d.options(side)
	var best := -1
	var score := -10000
	var active: Array = d._battle.state().active
	var user: Dictionary = d._teams[side][active[side]]
	var target: Dictionary = d._teams[1-side][active[1-side]]
	for i in 4:
		var m: Dictionary = moves[i]
		if not m.enabled: continue
		if m.kind == "guard":
			if best == -1: best = i
			if user.has("motif") and not user.guard and user.get("last",-1) != 2:
				var setup := 0
				if user.id == "ex18" and not user.get("charged",false): setup = 27
				if user.id == "ex21": setup = 24
				if user.get("buds",0) > 0 and user.hp*3 <= user.max_hp and d._battle.state().ep[side][active[side]] < 2:
					setup = 25
				if setup > score and setup > 0:
					best = i
					score = setup
			continue
		var value: int = m.damage + d._tactics.ai_value(side,m) + m.get("heal",0) + m.get("gear_heal",0)
		value -= m.get("target_heal",0) + m.get("reflected",0)
		value += 4*m.get("ep_gain",0)
		if m.get("shield",false) and not user.guard: value += 12
		if m.get("signature",false): value += Showcase.setup_value(user,target,m.get("bonus",{}))
		if m.damage == target.hp: value = 10000-m.cost
		if value > score or (value == score and m.cost < moves[best].cost):
			score = value
			best = i
	return best


func _fight(a: Array, b: Array) -> int:
	var d := Duel.new()
	if not d.start_trainer(a,b): return -1
	var squad := a.size() > 1
	for i in (280 if squad else 96):
		var side := _ready(d)
		if side < 0: return -1
		var event := {}
		if squad and side == 0:
			var slot: int = d._battle.state().active[0]
			if d._teams[0][slot].hp*2 <= d._teams[0][slot].max_hp:
				for k in range(1,a.size()):
					var reserve := (slot+k)%a.size()
					if d.special("relay",reserve).enabled:
						event = d.resolve_special("relay",reserve)
						break
		if event.is_empty():
			event = d.resolve(side,d.choose_ai() if squad and side == 1 else _pick(d,side))
		if event.is_empty(): return -1
		if event.kind == "relay": relay_count += 1
		if d._winner != -1:
			battles += 1
			most = maxi(most,i+1)
			return d._winner
	return -1


func _rounds() -> bool:
	var n := Species.WILD.size()
	for tuned in [false,true]:
		var members := []
		var wins := []
		for i in n:
			var u := _member(i,tuned)
			_check(Growth.valid_moves(u,u.moves),"配招 "+u.id)
			members.append(u)
			wins.append(0)
		for i in n:
			for shift in range(1,n if audit else 2):
				var j := (i+shift)%n
				var winner := _fight([members[i]],[members[j]])
				_check(winner >= 0,"单打 "+members[i].id+" "+members[j].id)
				if winner >= 0: wins[i if winner == 0 else j] += 1
		if audit:
			for i in n:
				print("ROUND ",int(tuned)," ",members[i].id," ",wins[i]," ",members[i].speed," ",members[i].name)
			wins.sort()
			print("RANGE ",int(tuned)," min=",wins[0]," max=",wins[-1]," starts=",2*(n-1))
	return true


func _teams() -> bool:
	var n := Species.WILD.size()
	for size in [3,6]:
		for i in n:
			var a := []
			var b := []
			for j in size:
				a.append(_member(i+j*9,true,Gear.IDS[(i+3*j)%Gear.IDS.size()],i+j))
				b.append(_member(i+7+j*11,true,Gear.IDS[(i+7+5*j)%Gear.IDS.size()],i+2*j))
			var original := [a,b].duplicate(true)
			_check(_fight(a,b) >= 0,"组队 "+str(size)+" "+str(i))
			_check([a,b] == original,"赛后队伍不被改写")
	_check(held.size() == Gear.IDS.size() and seen.size() == n,"全部装备和家族入队")
	_check(relay_count > 0,"组队实际接力")
	return true


## 每族各领一队。两种策略都在即将落雷、这一击无法击破目标时防御。全场不用药。
func _stag() -> bool:
	var n := Species.WILD.size()
	for hard in [false,true]:
		for grounded in [false,true]:
			for cut in [true,false]:
				var wins := 0
				var actions := 0
				var breaks := 0
				for i in n:
					var team := []
					for j in 6:
						var equipment: String = Gear.IDS[(i+3*j)%Gear.IDS.size()]
						# 首胜前不使用本场掉落。困难已可持有普通首胜的轮机轴承。
						if equipment == "surge": equipment = "scale"
						if equipment == "axle" and not hard: equipment = "ring"
						var u := _member(i+j*9,true,equipment,i+j)
						u.level = 20 if hard else 15
						u.points.fill(0)
						Growth.ensure(u)
						Growth.auto_spend(u)
						u.hp = u.max_hp
						u.moves.assign([0 if u.stats[1] > u.stats[3] else 4,1,2,8])
						team.append(u)
					var d := Duel.new()
					d.start_reactor(team,hard,grounded)
					for step in 350:
						if d._winner >= 0: break
						var side := _ready(d)
						if side < 0: break
						var index := 0
						if side == 0:
							if cut: d.select_part(1 if d._boss.parts[1].hp > 0 else (2 if d._boss.parts[2].hp > 0 else 0))
							index = _pick(d,0)
							if d._boss.charging and d.options(0)[index].get("damage",0) < d._boss.parts[d._boss.part].hp:
								index = 2
						var e := d.resolve(side,index)
						if e.is_empty(): break
						if e.get("interrupted",false): breaks += 1
					_check(d._winner != -1,"首领收束 "+team[0].id)
					if d._winner == -1: continue
					battles += 1
					most = maxi(most,d._turns)
					actions += d._turns
					if d._winner == 0: wins += 1
				print("STAG hard=",hard," grounded=",grounded," cut=",cut," wins=",wins,"/",n,
						" avg_turns=",snappedf(float(actions)/n,0.1)," interrupts=",breaks)
	return true


func _ready(d: Duel) -> int:
	for step in 100:
		var side := d.tick()
		if side >= 0: return side
	return -1
