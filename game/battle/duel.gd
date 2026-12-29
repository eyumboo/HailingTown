extends RefCounted
## 练习赛、野外战、首领、训练师与验收厅试战共享行动条和结算流程。

const Showcase = preload("showcase.gd")
const Battle = preload("battle.gd")
const Boss = preload("boss.gd")
const Reactor = preload("reactor.gd")
const Beetle = preload("beetle.gd")
const Medusa = preload("medusa.gd")
const SkyBoss = preload("sky_boss.gd")
const OrchidBoss = preload("orchid_boss.gd")
const HourBoss = preload("hour_boss.gd")
const Whale = preload("whale.gd")
const DiveBoons = preload("dive_boons.gd")
const Trainer = preload("trainer.gd")
const Warden = preload("warden.gd")
const Growth = preload("growth.gd")
const Signature = preload("signature.gd")
const Species = preload("species.gd")
const Tactics = preload("tactics.gd")
const Support = preload("battle_support.gd")
const Ultimate = preload("ultimate.gd")
const AutoBattle = preload("auto_battle.gd")
const STRONG_AGAINST := {
	"火":["木", "冰"], "水":["火", "土"], "木":["水", "土"], "雷":["水", "风"],
	"冰":["风"], "风":["木"], "土":["火", "雷"], "光":["暗"], "暗":["光"], "无":[],
}

enum Mode { PRACTICE, WILD, BOSS, TRIAL, TRAINER }

var _battle := Battle.new()
var _tactics := Tactics.new()
var _gear := Support.new()
var _awakening := Ultimate.new()
var _auto: AutoBattle
var _mode := Mode.PRACTICE
var _boss: Boss
var _dive: DiveBoons
var _vault := ""
var _warden: Warden
var _hard := false
var _manual_replacements := false
var _pending_replacement := false
var _teams: Array = []
var _moves: Array = []
var _used: Array[int] = []
var _turns := 0
var _player_acted := false
var _bell := ""
var _winner := -1
var _ai_switched := false
var _switches_left := 0
var _switch_cooldown := 0
var wild: bool:
	get: return _mode == Mode.WILD
var outcome := ""
var rng := RandomNumberGenerator.new()


func _init() -> void:
	reset()


func reset() -> void:
	_start(Mode.PRACTICE, [Species.make("ember"), Species.make("tide")],
			[Species.make("bud"), Species.make("kiln")])


func start_wild(party: Array, species: String, level := 1, is_rare := false) -> void:
	if species not in Species.DATA or not _valid_team(party): return
	var rival := Species.make(species)
	if is_rare and species in Species.WILD: rival.rare = true
	rival.level = clampi(level, 1, Growth.MAX_LEVEL)
	_start(Mode.WILD, party.duplicate(true), [rival])


func _valid_team(team: Array) -> bool:
	if team.is_empty() or team.size() > Battle.TEAM_LIMIT: return false
	for unit in team:
		if not unit is Dictionary or not Growth.supports(unit): return false
	return true


func start_trainer(party: Array, rivals: Array) -> bool:
	if not _valid_team(party) or not _valid_team(rivals): return false
	_start(Mode.TRAINER, party.duplicate(true), rivals.duplicate(true))
	return true


func start_vault(party: Array, kind: String, hard := false) -> bool:
	if kind not in ["elite", "boss"] or not _valid_team(party): return false
	var rivals := Trainer.elite_team() if kind == "elite" else []
	_start(Mode.TRAINER, party.duplicate(true), rivals, kind, hard)
	return true


func start_boss(party: Array, hard := false) -> void:
	if not _valid_team(party): return
	_start(Mode.BOSS, party.duplicate(true), [], "", hard)


func start_reactor(team: Array, hard := false, grounded := false) -> void:
	if not _valid_team(team): return
	_start(Mode.BOSS, team.duplicate(true), [], "", hard, Reactor.new(hard,grounded))


func start_beetle(team: Array, hard := false, weakened := false) -> void:
	if not _valid_team(team): return
	_start(Mode.BOSS,team.duplicate(true),[],"",hard,Beetle.new(hard,weakened))


func start_medusa(party: Array, hard := false, tide := 1) -> bool:
	if not _valid_team(party) or tide not in [0,1,2]: return false
	_start(Mode.BOSS,party.duplicate(true),[],"",hard,Medusa.new(hard,tide))
	return true


func start_hour_boss(allies: Array, hard := false) -> bool:
	if not _valid_team(allies): return false
	_start(Mode.BOSS,allies.duplicate(true),[],"",hard,HourBoss.new(hard))
	return true


func start_orchid_boss(allies: Array, hard := false) -> bool:
	if not _valid_team(allies): return false
	_start(Mode.BOSS,allies.duplicate(true),[],"",hard,OrchidBoss.new(hard))
	return true


func start_sky_boss(allies: Array, hard := false) -> bool:
	if not _valid_team(allies): return false
	_start(Mode.BOSS,allies.duplicate(true),[],"",hard,SkyBoss.new(hard))
	return true


func start_dive(team: Array, rivals: Array, boons: Array = [], difficulty: int = 0) -> bool:
	if not _valid_team(team) or not _valid_team(rivals) or difficulty not in [0,1,2]: return false
	_start(Mode.TRAINER,team.duplicate(true),rivals.duplicate(true),"",false,null,DiveBoons.new(boons,difficulty))
	return true


func start_whale(team: Array, boons: Array = [], difficulty: int = 0) -> bool:
	if not _valid_team(team) or difficulty not in [0,1,2]: return false
	_start(Mode.BOSS,team.duplicate(true),[],"",false,Whale.new(difficulty),DiveBoons.new(boons,difficulty))
	return true


func select_part(index: int) -> bool:
	return _boss != null and _winner == -1 and not _pending_replacement and _boss.select_part(index)


func enable_replacements(value: bool) -> void:
	_manual_replacements = value


func replace_with(slot: int) -> bool:
	if not _pending_replacement or not _can_enter(slot): return false
	if not _battle.knockout(0, slot): return false
	_pending_replacement = false
	_record_entry(0, slot)
	if _can_interrupt(): _ensure_response()
	return true


func _can_interrupt() -> bool:
	if _boss is OrchidBoss: return _boss.charging or _boss.stored > 0
	return (_boss is Medusa or _boss is SkyBoss or _boss is HourBoss) and _boss.charging


func _ensure_response() -> void:
	# 蓄力当次击倒出战者时，新队员也必须有一次应对机会。
	if _battle.forecast(-1,false,false)[0] == 1: _battle.shift_bar(0,Battle.BAR_SIZE)


func _can_enter(slot: int) -> bool:
	return slot >= 0 and slot < _teams[0].size() and _teams[0][slot].hp > 0 and slot != _battle.state().active[0]


func forecast(slot: int = -1, consume := true) -> Array:
	if _winner != -1 or slot < -1: return []
	if _pending_replacement and slot == -1:
		slot = _reserve(0, _battle.state().active[0])
	if slot >= 0 and not _can_enter(slot): return []
	if slot >= 0 and not _pending_replacement:
		var speed := _dive.entry_speed(slot,_teams[0][slot],_awakening.field.regen(0)) if _dive else 0
		return _battle.forecast_special(slot,Battle.ENTRY_BAR+_gear.entry_bonus(0,slot),0,speed)
	return _battle.forecast(slot, _pending_replacement, consume, _can_interrupt())


func start_trial(unit: Dictionary) -> void:
	var opponent := Species.make("bud")
	opponent.stats = [opponent.max_hp, 24, 24, 24, 24, opponent.speed]
	_start(Mode.TRIAL, [unit.duplicate(true)], [opponent])


func _start(mode: Mode, players: Array, rivals: Array, vault := "", hard := false,
		encounter: Boss = null, dive: DiveBoons = null) -> void:
	if players.is_empty() or players.size() > Battle.TEAM_LIMIT:
		return
	_mode = mode
	_dive = dive
	_vault = vault
	_manual_replacements = false
	_pending_replacement = false
	_tactics = Tactics.new()
	_gear = Support.new()
	_awakening = Ultimate.new()
	_auto = AutoBattle.new(players.size())
	_hard = hard and (mode == Mode.BOSS or vault == "boss")
	_warden = null
	_boss = null
	if vault == "boss":
		_warden = Warden.new(true) if _hard else Warden.new()
		rivals.append(_warden.unit)
	if mode == Mode.BOSS:
		_boss = encounter if encounter != null else Boss.new(_hard)
		rivals.append(_boss.body)
	_teams = [players, rivals]
	_moves = [[], []]
	for side in 2:
		for unit: Dictionary in _teams[side]:
			# 困难首领的开场防御由首领脚本设定。
			if side == 0 or (_boss == null and _warden == null): unit.guard = false
			_moves[side].append(_prepare_moves(side, unit))
			if side == 1 and _dive and mode == Mode.TRAINER: _dive.strengthen(unit)
			if unit.has("stats"):
				unit.speed = clampi(unit.stats[5], 1, Battle.BAR_SIZE)
			_gear.register(side, unit, mode != Mode.TRIAL and mode != Mode.PRACTICE)
	_battle.start(players.map(func(u): return u.speed), rivals.map(func(u): return u.speed))
	if _dive:
		_dive.start(players,_battle)
		if "sparkle" in _dive.keys: _awakening.charge[0] = 30
	_turns = 0
	_player_acted = false
	_bell = ""
	_winner = -1
	_ai_switched = false
	_switches_left = rivals.size() - 1 if mode == Mode.TRAINER else 0
	_switch_cooldown = 1 if vault == "elite" else 0
	outcome = ""
	_used = []
	for side in 2:
		var first := 0
		while first < _teams[side].size() and _teams[side][first].hp <= 0:
			first += 1
		if first == _teams[side].size():
			_winner = 1 - side
			outcome = "lost" if side == 0 else "won"
			break
		if first != 0: _battle.knockout(side, first)
		_record_entry(side, first)


## 一场战斗只读取一次配置。练习队与验收厅不生成个体值或存档数据。
func _prepare_moves(side: int, unit: Dictionary) -> Array:
	if _mode == Mode.TRIAL and side == 0:
		return unit.trial_moves
	if _boss != null and side == 1:
		return []
	if _warden != null and side == 1:
		return _warden.moves()
	if wild or _boss != null or _mode == Mode.TRAINER:
		Growth.ensure(unit)
		if wild and side == 1: unit.hp = unit.max_hp
		if not Growth.valid_moves(unit, unit.moves): unit.moves.assign(Growth.DEFAULT_MOVES)
		var learned := Growth.skills(unit)
		var equipped := []
		for index in unit.moves:
			var skill: Dictionary = learned[index]
			# 配招页列出强化后的基础威力。战斗从原值做条件变招，再对每段威力强化一次。
			if skill.get("upgraded",false): skill.power = skill.base_power
			equipped.append(skill)
		unit.erase("seal")
		unit.erase("bell_bound")
		if unit.id in Growth.FIELD_INFO:
			# 连续再战也从空状态开始，专属未装备时不保留其被动效果。
			for key in ["motif", "last", "ward", "layers", "evade", "ult_evade", "anchor", "rock", "trap", "prick",
					"dew", "rolls", "grain", "charged", "actions", "casts", "last_fire", "heat", "forged",
					"previous_hit", "last_drum", "buds", "drowsy", "pulled", "hatched", "ice", "pieces", "last_hit",
					"squads", "disk", "sunlight", "gate", "shadow"]:
				unit.erase(key)
			if Growth.SIGNATURE_INDEX in unit.moves:
				unit.motif = learned[Growth.SIGNATURE_INDEX].name
				unit.actions = 0
				unit.casts = 0
				if unit.id == "ex22": unit.hatched = false
		return equipped
	var data: Array = Species.DATA[unit.id]
	return [
		{"name":"撞击", "kind":"attack", "element":"无", "cost":0, "power":15, "physical":true},
		{"name":data[4], "kind":"attack", "element":unit.element, "cost":2, "power":26, "physical":false},
		{"name":"防御", "kind":"guard", "element":"无", "cost":0, "power":0, "physical":false},
		{"name":data[5], "kind":"attack", "element":unit.element, "cost":4, "power":42, "physical":false},
	]


func _record_entry(side: int, slot: int, passive := true) -> void:
	_gear.enter(side,slot,_battle,passive)
	if side == 0 and slot not in _used:
		_used.append(slot)


func _record_switch(side: int, slot: int) -> void:
	_record_entry(side,slot,false)
	if side == 1:
		_ai_switched = true
		if _mode == Mode.TRAINER:
			# 接力与普通主动换人共享预算，连续两次之间至少进攻两次。
			_switches_left -= 1
			_switch_cooldown = 2


func _reserve(side: int, current: int) -> int:
	var pick := -1
	var score := -INF
	var smarter := side == 1 and _mode == Mode.TRAINER
	var player: int = _battle.state().active[0] if smarter else 0
	for i in _teams[side].size():
		if i == current or _teams[side][i].hp <= 0: continue
		if not smarter: return i
		var value := _matchup(i, player)
		if value > score:
			score = value
			pick = i
	return pick


## 轮换同时比较双方已装备的攻击招式。遭到克制时，优先让有反击手段的后备接战。
func _matchup(rival: int, player: int) -> float:
	return _coverage(_moves[1][rival], _teams[0][player].element) \
		- _coverage(_moves[0][player], _teams[1][rival].element)


func _coverage(skills: Array, defense: String) -> float:
	var best := 0.0
	for skill: Dictionary in skills:
		if skill.kind == "attack":
			best = maxf(best, multiplier(skill.element, defense))
	return best


func set_bell(key: String) -> bool:
	if not wild or _winner != -1 or key not in ["","net","lure"]: return false
	_bell = key if key == "" or _gear.in_stock(key) else ""
	return _bell == key


func _selected_bell() -> String:
	return _bell if _bell != "" and _gear.in_stock(_bell) else ""


func chance() -> int:
	var target: Dictionary = _teams[1][0]
	var base := clampi(roundi(25+80*(1.0-float(target.hp)/target.max_hp)),25,95)
	match _selected_bell():
		"net":
			if target.hp*2 <= target.max_hp: return mini(100,base+20)
		"lure":
			if not _player_acted: return mini(100,base+30)
	return base


func tick() -> int:
	return _battle.tick() if _winner == -1 and not _pending_replacement else -1


func snapshot() -> Dictionary:
	var state := _battle.state()
	state.teams = _teams.duplicate(true)
	state.stats = _gear.stats.duplicate(true)
	state.relay_used = _gear.relay_used.duplicate(true)
	state.charge = _awakening.charge.duplicate()
	state.charge_lock = _awakening.locked.duplicate()
	state.team_effects = _awakening.field.effects.duplicate(true)
	state.difficulty = _dive.difficulty if _dive else 0
	state.specials = _mode != Mode.PRACTICE and _mode != Mode.TRIAL
	for side in 2:
		state.bars[side] = mini(state.bars[side], Battle.BAR_SIZE)
		for slot in _teams[side].size():
			state.teams[side][slot].ep = state.ep[side][slot]
			state.teams[side][slot].status_labels = _tactics.labels(side,_teams[side][slot],slot == state.active[side])
			if _teams[side][slot].hp > 0:
				state.teams[side][slot].status_labels.append_array(_awakening.field.labels(side))
			if _awakening.locked[side] and slot == state.active[side] and _teams[side][slot].hp > 0:
				state.teams[side][slot].status_labels.append("寂静%d" % _awakening.locked[side])
	state.erase("ep")
	state.winner = _winner
	state.turns = _turns
	state.outcome = outcome
	state.wild = wild
	state.hard = _hard
	state.pending_replacement = _pending_replacement
	state.boss = _boss != null
	state.dive = _dive != null
	state.boons = _dive.keys.duplicate() if _dive else []
	if _dive:
		state.shell_used = _dive.shell_used.duplicate()
		state.pulse_used = _dive.pulse_used.duplicate()
		state.ram_used = _dive.ram_used.duplicate()
	state.whale = _boss is Whale
	state.whale_hint = _boss.hint() if _boss is Whale and _winner == -1 else ""
	state.pressure = _boss.pressure if _boss is Whale else 0
	state.reactor = _boss is Reactor
	state.grounded = _boss is Reactor and _boss.grounded
	state.reactor_hint = _boss.hint() if _boss is Reactor and _winner == -1 else ""
	state.beetle = _boss.snapshot(_winner != -1) if _boss is Beetle else {}
	state.beetle_hint = state.beetle.get("hint","")
	state.medusa = _boss.snapshot(_winner != -1) if _boss is Medusa else {}
	state.sky_boss = _boss.snapshot(_winner != -1) if _boss is SkyBoss else {}
	state.orchid = _boss.snapshot(_winner != -1) if _boss is OrchidBoss else {}
	state.hour = _boss.snapshot(_winner != -1) if _boss is HourBoss else {}
	state.horns = _boss.horns() if _boss is Reactor or _boss is Beetle else 0
	state.staggered = (_boss is Reactor or _boss is Whale or _boss is Beetle or _boss is Medusa or _boss is SkyBoss or _boss is OrchidBoss or _boss is HourBoss) and _boss.staggered
	state.trial = _mode == Mode.TRIAL
	state.trainer = _mode == Mode.TRAINER
	state.vault = _vault
	state.vault_hint = ""
	state.part = _boss.part if _boss != null else 0
	state.parts = _boss.parts.duplicate(true) if _boss != null else []
	state.stage = _boss.stage if _boss != null else 1
	state.charging = _winner == -1 and _boss != null and _boss.charging
	if _warden != null:
		state.stage = 3 if _warden.undertow() else (2 if _warden.furious() else 1)
		state.charging = _winner == -1 and _warden.next_slot() == 3
		if _winner == -1: state.vault_hint = _warden.hint()
	elif _vault == "elite" and _winner == -1:
		if state.active[1] == 0:
			state.vault_hint = "织岩鲤 · 岩甲 %d/3，水、木克土" % _teams[1][0].get("rock", 0)
		else:
			state.vault_hint = "半帘蛾 · 夜幕封住防御与第四招"
	state.used = _used.duplicate()
	state.bell = _selected_bell()
	state.lure_ready = wild and not _player_acted and _winner == -1
	if wild: state.chance = chance()
	if _winner != -1 or _pending_replacement:
		state.ready = -1
	return state


func options(side: int, chosen_slot := -1) -> Array:
	var choices := _choices(side, chosen_slot)
	if _mode == Mode.PRACTICE:
		for item in choices:
			item.erase("damage")
	return choices


## 开战后绑定，下一场重新创建 Support 并解除旧库存引用。杯赛传入的库存可以是副本。
func bind_bag(bag: Dictionary) -> void:
	_gear.bag = bag


func special(kind: String, slot: int, side := 0) -> Dictionary:
	var reason := ""
	if side not in [0,1]:
		return {"name":"","info":"","cost":0,"enabled":false,"reason":"无效阵营"}
	if _mode in [Mode.PRACTICE, Mode.TRIAL]: reason = "本场不可使用"
	elif _winner >= 0: reason = "对战已结束"
	elif _pending_replacement: reason = "请先选择替补"
	elif _battle.ready_side() != side: reason = "等待行动"
	return _gear.preview(kind,slot,side,_teams[side],_battle,_tactics,reason,_dive,_awakening.field.regen(side))


func resolve_special(kind: String, slot: int) -> Dictionary:
	return _commit_special(special(kind,slot))


func _commit_special(move: Dictionary) -> Dictionary:
	if not move.enabled: return {}
	var event := _gear.commit(move,_teams[move.side],_battle,_tactics)
	if event.is_empty(): return {}
	if event.kind == "relay":
		_record_switch(move.side,move.slot)
		_awakening.leave(_teams[move.side][move.from_slot])
	if move.side == 0: _player_acted = true
	_finish_charge(event,move.from_slot)
	_turns += 1
	return event


func _finish_charge(event: Dictionary, slot: int) -> void:
	_auto.record(event)
	if _mode in [Mode.TRIAL,Mode.PRACTICE]: return
	var dynamo := _gear.after_action(event.side,slot,event)
	_awakening.finish(event,dynamo)
	_awakening.field.finish(event,_teams[event.side],_gear.stats[event.side])
	if _dive: _dive.sync_speed(_teams[0],_battle)


func fill_ultimate(side: int = 0) -> bool:
	if side not in [0,1] or _winner != -1 or _mode in [Mode.TRIAL,Mode.PRACTICE]: return false
	_awakening.charge[side] = Ultimate.MAX_CHARGE
	return true


func ultimate(side: int = 0) -> Dictionary:
	if side not in [0,1] or _mode in [Mode.TRIAL,Mode.PRACTICE]: return {}
	var state := _battle.state()
	var slot: int = state.active[side]
	var user: Dictionary = _teams[side][slot]
	var target: Dictionary = _teams[1-side][state.active[1-side]]
	var part: Dictionary = _boss.parts[_boss.part] if _boss and side == 0 else {}
	var move := _awakening.prepare(user,side,_teams[side],state,_tactics,side == 0 and (_boss != null or _warden != null),target,part)
	if move.is_empty(): return {}
	if _winner != -1: move.reason = "对战已结束"
	elif _pending_replacement: move.reason = "请先选择替补"
	elif user.get("level",1) < Ultimate.LEVEL: move.reason = "15级解锁"
	elif _awakening.charge[side] < Ultimate.MAX_CHARGE: move.reason = "觉醒能量不足 100"
	elif user.id != "tide" and (user.get("bell_bound",false) or user.get("seal","") == "roots"):
		move.reason = "受束缚，须先行动解开"
	elif state.ready != side: move.reason = "等待行动"
	move.enabled = move.reason.is_empty()
	if move.kind == "attack":
		move.multiplier = multiplier(move.element,target.element)
		move.damage = _damage(side,move,move.multiplier,user,target,move,state.active,state.ep[side][slot])
		_awakening.preview_hit(move,user,move.damage == target.hp and (part.is_empty() or _boss.part == Boss.BODY))
	var skill := move.duplicate()
	if move.has("tactic"): skill.description = Tactics.TEXT[move.tactic]
	_preview_action(side,state,move,skill,user,target)
	return move


func resolve_ultimate(side: int = 0) -> Dictionary:
	var move := ultimate(side)
	if not move.get("enabled",false): return {}
	return _commit_move(side,move)


## 展厅固定四槽。冒险配招以招式本身区分，不能让其他攻击代替冰棱、风旋、流明或暮刃。
func _motif_action(skill: Dictionary) -> int:
	if skill.get("signature", false): return 3
	if skill.kind == "guard": return 2
	if skill.name == "撞击": return 0
	return 1 if skill.has("tactic") else 4


## 根笼和钟链按招式找槽。没携带对应的基础招式时只借用一回合，不能改写四槽配招。
func _restricted_slot(user: Dictionary, skills: Array) -> int:
	var guard: bool = user.get("seal","") == "roots"
	if not guard and not user.get("bell_bound", false): return -1
	for i in skills.size():
		if guard and skills[i].kind == "guard": return i
		if not guard and skills[i].name == "撞击": return i
	var fallback := 2 if guard else 0
	skills[fallback] = Growth.skills(user)[fallback]
	return fallback


func _special(side: int, state: Dictionary, user: Dictionary, target: Dictionary, candidate: Dictionary) -> Dictionary:
	var foe := 1 - side
	var context := target.merged({"ep":state.ep[foe][state.active[foe]], "bar":mini(100, state.bars[foe])}, true)
	# 收尾、满血与血量比较都看正在攻击的部位。
	if _boss != null and side == 0:
		context.hp = _boss.parts[_boss.part].hp
		context.max_hp = _boss.parts[_boss.part].max_hp
	var skill := Showcase.signature(user, context, candidate)
	# 首领没有常规撞击或防御，保留其蓄力循环，禁招改为一次震退。
	if side == 0 and (_boss != null or _warden != null):
		if skill.get("bind",false) or skill.get("seal","") == "roots":
			skill.erase("bind")
			skill.erase("seal")
			skill.tactic = "震退"
			skill.cue = "首领抗缚"
	return skill


func _choices(side: int, chosen_slot := -1) -> Array:
	if side != 0 and side != 1:
		return []
	var state := _battle.state()
	var slot: int = state.active[side]
	var user: Dictionary = _teams[side][slot]
	var other := _reserve(side,slot) if chosen_slot == -1 else chosen_slot
	if other < 0 or other >= _teams[side].size() or other == slot or _teams[side][other].hp <= 0:
		other = -1
	var bench: Dictionary = _teams[side][other] if other >= 0 else user
	var target: Dictionary = _teams[1 - side][state.active[1 - side]]
	var boss_move := _boss != null and side == 1
	var skills: Array = [_boss.move()] if boss_move else _moves[side][slot]
	var restricted := -1
	if user.get("bell_bound", false) or user.get("seal","") == "roots":
		skills = skills.duplicate()
		restricted = _restricted_slot(user, skills)
	var choices := []
	var motif := user.has("motif")
	var wave2: bool = motif and user.id in Showcase.WAVE2
	for candidate: Dictionary in skills:
		var skill := candidate
		var role := _motif_action(candidate) if motif and _mode != Mode.TRIAL else choices.size()
		if motif and role == 3:
			skill = _special(side, state, user, target, candidate)
		elif wave2:
			skill = Showcase.follow_up(user, role, candidate)
		elif candidate.get("signature", false):
			skill = Signature.prepare(candidate, user, target, state.ep[side][slot], state.bars[1 - side])
		elif not motif and user.get("forged",false) and candidate.name == "撞击":
			skill = Showcase.follow_up(user,0,candidate)
		var move := _option(skill.name, skill.element, skill.cost, skill.kind)
		if candidate.get("upgraded",false):
			# 两类专属预览均返回独立副本。收尾与固定伤害不依赖威力，仍按原条件结算。
			skill.power = Growth.upgraded_power(skill.power)
			move.upgraded = true
		if candidate.get("advanced",false):
			move.advanced = true
			move.power = skill.power
		# 先计算浪纱掠影等动态费用，再处理远征折扣。调压阀、蓄势均看实付费用。
		if _dive and side == 0 and candidate.get("signature",false):
			_dive.discount(slot,move)
			if move.has("pulse"):
				skill = skill.duplicate()
				skill.cost = move.cost
		if motif:
			move.motif_action = role
			move.bonus = skill
		if skill.kind == "attack":
			move.physical = skill.get("physical", false)
			if candidate.get("signature",false): move.signature = true
			move.multiplier = multiplier(move.element, target.element)
			move.damage = _damage(side, skill, move.multiplier, user, target, move, state.active,state.ep[side][slot])
			if side == 1 and _boss is Whale: _boss.preview(skill,move,state,target)
			if _mode != Mode.TRIAL and move.damage == 0 and (skill.has("seal") or skill.has("bind")):
				skill.erase("seal")
				skill.erase("bind")
				skill.cue = "未能束缚"
			move.description = "威力 %d · 预计伤害 %d" % [skill.power, move.damage]
			if _mode == Mode.TRIAL and not wave2 and skill.has("cue"):
				move.description = "%s 威力%d · 预计伤害%d" % [skill.cue, skill.power, move.damage]
			if not motif and skill.get("signature", false):
				var part: String = _boss.parts[_boss.part].name + " " if _boss != null else ""
				Signature.preview(move, skill, user, part)
			elif _boss != null and side == 0:
				move.description = "%s 威力%d · 预计伤害%d" % [_boss.parts[_boss.part].name, skill.power, move.damage]
		else:
			move.description = skill.get("description","下次受击伤害减半，换人解除")
		if wave2 or (motif and _mode != Mode.TRIAL):
			Showcase.finish_preview(user, move, skill)
		if motif and _mode != Mode.TRIAL:
			move.heal = skill.get("heal", 0)
			move.shield = skill.get("shield", false)
			if skill.has("cue"): move.cue = skill.cue
			if role == 3:
				move.signature = true
				move.info = skill.info
				move.hits = skill.get("hits", 1)
				move.power = skill.power
			if _boss != null and skill.has("cue"):
				move.description = _boss.parts[_boss.part].name + " " + move.description
		_preview_action(side,state,move,skill,user,target)
		if move.get("upgraded",false): move.description = "强化 · " + move.description
		if move.get("advanced",false): move.description = "高阶 · " + move.description
		choices.append(move)
	if not boss_move:
		var reserve := "选择一只健康队员"
		if _mode == Mode.PRACTICE and other >= 0:
			reserve = "%s %d/%dHP %dEP" % [bench.name, bench.hp, bench.max_hp, state.ep[side][other]]
		var change := _option("换人", bench.element, 0, "switch", reserve)
		change.slot = other
		if other >= 0 and not _pending_replacement:
			_gear.preview_switch(side, other, state.ep[side][other], change)
			if _dive and side == 0:
				change.boon_heal = _dive.entry_heal(bench)
				if change.boon_heal > 0: change.description += " · 入场回%d HP" % change.boon_heal
		choices.append(change)
	if wild and side == 0:
		var bell := _selected_bell()
		var capture := _option(_gear.bell_name(bell),"无",0,"capture","生命越低越易捕获")
		capture.bell = bell
		capture.chance = chance()
		choices.append(capture)
		choices.append(_option("逃跑","无",0,"escape","保留当前生命返回原地"))
	var seal: String = user.get("seal", "")
	# 夜幕优先封防御和第四招。前三槽都付不起时保留可用的第四招，
	# 连第四招也付不起时保留防御，避免行动条停在无招可用的选择阶段。
	var first_attack := -1
	if seal == "night":
		for i in skills.size():
			if choices[i].kind == "attack" and choices[i].cost <= state.ep[side][slot]:
				first_attack = i
				break
	for index in choices.size():
		var item: Dictionary = choices[index]
		if _winner != -1:
			item.reason = "对战已结束"
		elif _pending_replacement:
			item.reason = "请选择替补"
		elif restricted >= 0 and index != restricted:
			item.reason = "根笼束缚，只能防御" if seal == "roots" else "钟链束缚，只能撞击"
		elif first_attack >= 0 and (item.kind == "guard" or (index == 3 and first_attack != 3)):
			item.reason = "夜幕封招"
		elif _warden != null and side == 1 and index != _warden.next_slot():
			item.reason = "潮钟未响"
		elif item.kind == "switch" and other < 0:
			item.reason = "没有替补" if _teams[side].size() == 1 else "替补已倒下"
		elif item.cost > state.ep[side][slot]:
			item.reason = "EP 不足"
		elif state.ready != side:
			item.reason = "等待行动"
		item.enabled = item.reason.is_empty()
	return choices


## 普通招式与终极技只用一条预览链，实际结算前重新计算，不能通过预览消耗触发次数。
func _preview_action(side: int, state: Dictionary, move: Dictionary, skill: Dictionary,
		user: Dictionary, target: Dictionary) -> void:
	var slot: int = state.active[side]
	var lethal := false
	if move.kind == "attack":
		var body_hit := side == 1 or _boss == null or _boss.part == Boss.BODY
		lethal = body_hit and move.damage == target.hp
		if move.damage > 0 and not lethal and skill.has("tactic"):
			_gear.prevent(side,state.active,move,skill.tactic)
		_tactics.preview(side,move,skill,state.bars,lethal)
		_gear.preview_attack(side,state,move,user,target,lethal)
		_gear.preview_cost(side,slot,move,user)
	elif move.kind == "guard":
		_gear.preview_guard(side,slot,user,move,side == 0 and _dive != null and "shelter" in _dive.keys)
	if move.get("ultimate",false): _awakening.preview_gains(move,state,_teams[side])
	if side != 0: return
	var speed := _dive.preview_action(slot,user,move,lethal,_awakening.field.regen(side,move)) if _dive else 0
	var speed_changed: bool = speed > 0 and speed != user.speed
	if state.ready == 0 and (lethal or speed_changed or move.has("foe_speed") or move.has("shift") or move.has("bar_gain") or move.has("ultimate")):
		var replacement := _reserve(1,state.active[1]) if lethal else -1
		if lethal and replacement < 0:
			move.forecast = []
		else:
			var shift: int = move.get("shift",0)
			var push: int = maxi(0,shift)+move.get("bar_gain",0)
			move.forecast = _battle.forecast_attack(push,maxi(0,-shift),replacement,speed,move.get("foe_speed",0))


func _option(title: String, element: String, cost: int, kind: String, info := "") -> Dictionary:
	return {
		"name": title, "element": element, "cost": cost, "description": info,
		"enabled": false, "reason": "", "kind": kind, "multiplier": 1.0,
	}


## 光暗双向克制，先查正向。其余单向克制的反向为抵抗。
static func multiplier(attack: String, defense: String) -> float:
	if defense in STRONG_AGAINST.get(attack, []):
		return 1.5
	if attack in STRONG_AGAINST.get(defense, []):
		return 0.75
	return 1.0


func _damage(side: int, skill: Dictionary, factor: float, user: Dictionary, target: Dictionary,
		move: Dictionary, active: Array, ep := 0) -> int:
	var part_hit := side == 0 and _boss != null and _boss.part != Boss.BODY
	var hp: int = _boss.parts[_boss.part].hp if part_hit else target.hp
	var maximum: int = _boss.parts[_boss.part].max_hp if part_hit else target.max_hp
	var damage: int
	if skill.has("fixed"):
		if _mode == Mode.TRIAL: return mini(hp, skill.fixed)
		# 固定基伤跳过属性、面板及防御姿态，仍结算装备和屏障。
		move.multiplier = 1.0
		damage = skill.fixed
	else:
		var amount: float = skill.power * factor * _tactics.factor(side,move)
		if _mode != Mode.PRACTICE:
			var offense := 1 if skill.physical else 3
			var armor: float = target.stats[offense+1]
			if skill.get("pierce",false) or skill.get("half_armor", false): armor *= 0.5
			if skill.get("use_defense", false): offense = 2
			amount *= (20.0 + user.stats[offense]) / (20.0 + armor)
		if target.guard and not skill.get("pierce",false) and not skill.get("ignore_guard", false):
			amount *= 0.5
		damage = maxi(1, roundi(amount)) * skill.get("hits", 1)
		damage += skill.get("extra", 0)
	if not target.get("evade",false):
		var protected_target: bool = target.guard or target.get("ward",0) > 0 or _tactics.effects[1-side].has("护盾")
		damage = _gear.adjust(side,active,move,user,damage,protected_target,target.speed,hp,maximum,part_hit)
		if _dive:
			damage = _dive.adjust(side,active[0],move,damage,part_hit,ep == Battle.MAX_EP)
		damage = _awakening.field.adjust(side,damage,move)
	if skill.has("fixed") and side == 0 and (_boss != null or _warden != null):
		damage = mini(damage, 80)
	if (target.has("motif") and target.id in Showcase.WAVE2) or target.get("evade",false):
		if target.get("evade",false): move.evaded = true
		damage = Showcase.incoming(target, damage)
	damage = _tactics.absorb(side,damage,move)
	if side == 0 and (_boss is Beetle or _boss is Medusa or _boss is SkyBoss or _boss is OrchidBoss): damage = _boss.preview(damage,move)
	damage = mini(hp,damage)
	return _gear.survive(1-side,active[1-side],move,target,damage)


## 完整自动行动包括独立终极技槽。choose_ai 仍返回原有 options 中可用的普通招式或换人下标。
func resolve_auto(side: int = 0) -> Dictionary:
	if side not in [0,1] or _winner != -1 or _pending_replacement or _battle.ready_side() != side: return {}
	return _auto.act(self,side)


func auto_reserve() -> int:
	return _auto.reserve(self,0) if _pending_replacement else -1


func choose_ai() -> int:
	if _winner != -1 or _pending_replacement or _battle.ready_side() != 1:
		return -1
	if _boss != null:
		return 0
	if _warden != null:
		return _warden.next_slot()
	if _mode == Mode.TRIAL:
		if _teams[1][0].get("bell_bound", false):
			return 0
		var seal: String = _teams[1][0].get("seal", "")
		if seal == "roots": return 2
		if seal != "night" and _turns%6 in [2,3] and not _teams[1][0].guard:
			return 2
	var choices := _choices(1)
	var actor: Dictionary = _teams[1][_battle.state().active[1]]
	if actor.get("bell_bound",false) or actor.get("seal","") == "roots":
		for i in 4:
			if choices[i].enabled: return i
	if _mode == Mode.TRAINER: return _trainer_action(choices)
	if wild:
		if _turns%5 == 4 and choices[3].enabled: return 3
		return 1 if choices[1].enabled else 0
	var active: Array = _battle.state().active
	var target: Dictionary = _teams[0][active[0]]
	var user: Dictionary = _teams[1][active[1]]
	# 优先击倒，同样能击倒时选花费最低的一招。
	var best := 0
	var best_damage := 0
	for index in [0, 1, 3]:
		if choices[index].enabled:
			var damage: int = choices[index].damage
			if damage > best_damage:
				best = index
				best_damage = damage
	# 无法击倒且残血受克时，最多主动退场一次。
	if not _ai_switched and choices[4].enabled and best_damage < target.hp:
		if user.hp * 4 <= user.max_hp and choices[1].multiplier < 1.0:
			return 4
	return best


func _trainer_action(choices: Array) -> int:
	var active: Array = _battle.state().active
	var player: Dictionary = _teams[0][active[0]]
	var rival: Dictionary = _teams[1][active[1]]
	var best := -1
	var best_score := -1
	var finisher := -1
	var guard := -1
	var can_aim := false
	# 防御、专属、免费攻击都可能换槽。优先用能击倒对手的最低消耗招式。
	for i in 4:
		var choice: Dictionary = choices[i]
		if choice.enabled and choice.kind == "guard": guard = i
		if not choice.enabled or choice.kind != "attack": continue
		if choice.damage == player.hp:
			if finisher == -1 or choice.cost < choices[finisher].cost:
				finisher = i
			elif choice.cost == choices[finisher].cost and choice.get("reflected", 0) < choices[finisher].get("reflected", 0):
				finisher = i
			continue
		# 比较实际净失血及行动收益，避免为被免疫的控制或敌方跨半血的回复高估招式。
		var score: int = choice.damage + choice.get("heal", 0) + _tactics.ai_value(1,choice)
		score += choice.get("gear_heal", 0) - choice.get("target_heal", 0) - choice.get("reflected", 0) - choice.get("hp_cost",0)
		score += choice.get("ep_gain", 0) * 4 + roundi(choice.get("bar_gain", 0) * 0.5)
		if choice.get("shield", false) and not rival.guard: score += 12
		var bonus: Dictionary = choice.get("bonus", {})
		if bonus.get("rock", 0) > rival.get("rock", 0): score += 12
		if choice.get("signature",false):
			score += Showcase.setup_value(rival, player, bonus)
			if rival.id == "ex21" and not bonus.has("fixed"): can_aim = true
		if best == -1 or score > best_score or (score == best_score and choice.cost < choices[best].cost):
			best_score = score
			best = i
	if finisher >= 0: return finisher
	if _switches_left > 0 and _switch_cooldown == 0 and choices[4].enabled:
		var current := _matchup(active[1], active[0])
		var reserve := _reserve(1, active[1])
		var next := _matchup(reserve, active[0])
		if current < 0.0 and next > current: return 4
		var partner: Dictionary = _teams[1][reserve]
		if rival.hp*3 <= rival.max_hp and next >= current and partner.hp*2 > partner.max_hp:
			if _ai_relay(reserve).enabled: return 4
	# 已有能量但攻击难以穿透时先瞄准。下一回合必定尝试出招，不连续空防。
	if can_aim and guard >= 0 and best_score < 27 and not rival.guard: return guard
	if guard >= 0 and rival.has("motif") and not rival.guard and rival.get("last",-1) != 2:
		# 没有高收益攻击才准备下一击，不能靠反复防御拖住对手。
		if rival.id == "ex18" and not rival.get("charged",false) and best_score < 27: return guard
		if rival.get("buds",0) > 0 and rival.hp*3 <= rival.max_hp and best_score < 25:
			# 只在低能量时用幼苗回防。镜像对战满能量互相防御会抵消双方进攻。
			if _battle.state().ep[1][active[1]] < 2: return guard
	if best < 0:
		# 防御可能是唯一的 0 EP 技能，位置也由配招决定。
		return guard
	return best


## 仍以 4 表示 AI 的轮换决策。优先在已配备接力的队伍或残血退场时用接力。
## 对手免疫或队友满血满能且没有实际增益时，保留 EP 直接换人。
func _ai_relay(slot: int) -> Dictionary:
	var no := {"enabled":false}
	if _mode != Mode.TRAINER or _switches_left <= 0 or _switch_cooldown > 0: return no
	var user: Dictionary = _teams[1][_battle.state().active[1]]
	if user.get("relay","") == "" and user.hp*2 > user.max_hp: return no
	var move := special("relay",slot,1)
	if not move.enabled: return no
	if move.guard or not move.buffs.is_empty() or move.debuff != "": return move
	# 普通换人同样触发潮汐贝壳和磁砂靴，只比较接力额外带来的收益。
	var extra_ep := maxi(0,move.ep_gain - (1 if move.has("conch") else 0))
	var extra_bar: int = move.bar-Battle.ENTRY_BAR-move.get("bar_gain",0)
	if move.heal + move.self_heal + extra_ep + move.retreat + extra_bar > 0: return move
	return no


func resolve(side: int, index: int, chosen_slot := -1) -> Dictionary:
	if _winner != -1 or _pending_replacement or side < 0 or side != _battle.ready_side():
		return {}
	var choices := _choices(side, chosen_slot)
	if index < 0 or index >= choices.size() or not choices[index].enabled:
		return {}
	return _commit_move(side,choices[index],chosen_slot)


func _commit_move(side: int, move: Dictionary, chosen_slot := -1) -> Dictionary:
	var active: Array = _battle.state().active
	var user: Dictionary = _teams[side][active[side]]
	var target: Dictionary = _teams[1-side][active[1-side]]
	var initial_hp: int = user.hp
	var event := {
		"side": side, "kind": move.kind, "name": move.name, "element": move.element,
		"damage": 0, "multiplier": move.multiplier, "ko": false, "replaced": false, "text": "",
	}
	if move.kind == "attack": event.physical = move.get("physical", false)
	if _boss != null:
		event.part = _boss.part if side == 0 and move.kind == "attack" else 0
	if move.kind == "switch":
		var reserve: int = move.slot
		if side == 1 and chosen_slot == -1:
			var relay := _ai_relay(reserve)
			if relay.enabled: return _commit_special(relay)
		if not _battle.switch_to(side, reserve, 0, Battle.ENTRY_BAR + move.get("bar_gain",0)):
			return {}
		_record_switch(side, reserve)
		event.element = _teams[side][reserve].element
		user.guard = false
		_awakening.leave(user)
		_tactics.clear(side)
		event.text = "%s退场，%s上场。" % [user.name, _teams[side][reserve].name]
	else:
		if not _battle.act(side, move.cost):
			return {}
		if move.kind == "capture":
			event.bell = move.bell
			event.chance = move.chance
			event.caught = rng.randi_range(1,100) <= event.chance
			if event.bell != "":
				_gear.bag[event.bell] -= 1
				if not _gear.in_stock(event.bell): _bell = ""
			if event.caught:
				_teams[1][0].erase("seal")
				_teams[1][0].erase("bell_bound")
				outcome = "caught"
				_winner = 0
				event.text = "%s回应了%s的心跳。" % [event.name,_teams[1][0].name]
			else:
				event.text = "%s挣脱了%s！" % [_teams[1][0].name,event.name]
		elif move.kind == "escape":
			event.text = "成功离开了战斗。"
			outcome = "escaped"
			_winner = 0
		elif move.kind == "guard":
			user.guard = true
			event.text = "%s进入防御，下次受击伤害减半。" % user.name
		elif move.kind == "attack":
			for key in ["wall_block","stars_boost","mirrored","solar_absorbed","leaf_absorbed","advanced","upgraded"]:
				if move.has(key): event[key] = move[key]
			event.damage = move.damage
			if move.has("magnet_absorbed"):
				event.magnet_absorbed = move.magnet_absorbed
				_boss.armor -= move.magnet_absorbed
			if _mode == Mode.TRAINER and side == 1:
				_switch_cooldown = maxi(0, _switch_cooldown - 1)
			if _boss is OrchidBoss and side == 1: _boss.siphon(target,event,_battle)
			_hit(event, user, active[1 - side])
			_tactics.settle(side, move, event, _battle)
			if move.get("signature", false) and not user.has("motif"):
				Signature.apply(move, user, event)
			if _boss != null and side == 1:
				if _boss is OrchidBoss: event.text += _boss.report(event)
				if _boss is Whale: _boss.settle(move,event,_battle)
				elif _boss is HourBoss: _boss.settle(event)
				else: _boss.finish_action()
				if _can_interrupt() and _winner == -1:
					# 慢速队员也获得一次反制机会，不消耗 EP 或替玩家选择指令。
					if not _pending_replacement: _ensure_response()
					if _boss is OrchidBoss or _boss is HourBoss:
						event.text += "  " + _boss.hint()
					elif _boss is SkyBoss:
						event.text += "  再伤本体%d点或击破任一翼可打断日蚀。" % _boss.remaining
					else:
						event.text += "  蓄雷！对本体造成%d伤害或击破部位可打断。" % _boss.remaining
				elif _boss is Reactor or _boss is Whale or _boss is Beetle:
					if _boss.charging and _winner == -1: event.text += "  " + _boss.hint()
				elif _boss.charging and _winner == -1:
					# 速度 13 时三次行动最短仅回 5 EP，补足固定循环所需的第 6 点。
					if _hard and _battle.recover_ep(side,1) > 0:
						event.text += "  引潮回复1 EP。"
					event.text += "灯塔蓄力，下次将释放怒潮！"
			if _warden != null and side == 1:
				_warden.finish_action(event)
	if move.get("ultimate",false):
		_awakening.settle(move,event,_teams[side],_gear.stats[side],_battle,_tactics,active[side],target)
	if _mode not in [Mode.TRIAL,Mode.PRACTICE]: _awakening.track(user,move,event)
	if move.has("motif_action"):
		if _mode != Mode.TRIAL:
			event.heal = move.heal
			event.shield = move.shield
			if move.has("cue"):
				event.cue = move.cue
				event.text += "  " + move.cue
			if move.get("signature", false):
				event.signature = true
				event.hits = move.hits
		Showcase.after_action(user, move.motif_action, event, move.bonus)
	_gear.settle(active, move, event, user, target, initial_hp, _battle, _boss)
	if _boss is Beetle: _battle.set_speed(1,0,_boss.body.speed)
	if _dive: _dive.settle(_teams[0],_gear.stats[0],active[0],move,event,_battle)
	# 只在行动结算成功后更新限制。封招针对实际出战者，击倒后不会转移到替补。
	if user.erase("bell_bound"): event.text += "  钟链松开"
	if user.erase("seal"): event.text += "  束缚解除"
	if not event.ko and move.has("bonus"):
		if move.bonus.get("bind", false):
			target.erase("seal")
			target.bell_bound = true
			event.text += "  对手下次只能撞击"
		elif move.bonus.has("seal"):
			target.erase("bell_bound")
			target.seal = move.bonus.seal
			event.text += "  对手下次只能防御" if move.bonus.seal == "roots" else "  封住防御与第四招"
	if side == 0: _player_acted = true
	_finish_charge(event,active[side])
	_turns += 1
	return event


func _hit(event: Dictionary, user: Dictionary, target_slot: int) -> void:
	var side: int = 1 - event.side
	var target: Dictionary = _teams[side][target_slot]
	target.guard = false
	event.text = "%s使出%s，造成 %d 点伤害。" % [user.name, event.name, event.damage]
	if _boss != null and side == 1:
		var was_charging: bool = _boss.charging or (_boss is OrchidBoss and _boss.stored > 0)
		var notice := _boss.take_hit(event.damage)
		if (_boss is Reactor or _boss is Whale or _boss is Beetle or _boss is Medusa or _boss is SkyBoss or _boss is OrchidBoss or _boss is HourBoss) and event.part != Boss.BODY and _boss.parts[event.part].hp == 0:
			event.broken_part = event.part
			event.interrupted = was_charging and not _can_interrupt() and not _boss.charging
		if (_boss is Medusa or _boss is SkyBoss or _boss is OrchidBoss or _boss is HourBoss) and was_charging and _boss.staggered: event.interrupted = true
		if not notice.is_empty():
			event.text = notice
		if event.has("mirrored"): event.text += "  幻象抵消%d。" % event.mirrored
		if event.get("solar_absorbed",0)>0: event.text += "  白昼翼抵消%d。" % event.solar_absorbed
		if event.get("leaf_absorbed",0)>0: event.text += "  护叶抵消%d。" % event.leaf_absorbed
		if event.has("magnet_absorbed"): event.text += "  磁甲吸附%d。" % event.magnet_absorbed
	else:
		var changing := _warden != null and side == 1 and not _warden.furious()
		target.hp -= event.damage
		if changing and target.hp > 0 and _warden.furious():
			event.text += "  巨龟改用水系回潮连撞！"
		if (target.has("motif") and target.id in Showcase.WAVE2) or target.get("evade",false) or target.get("trap",false) or target.get("disk",false):
			Showcase.after_hit(target, event)
			target.erase("ult_evade")
	if target.hp > 0:
		return
	# 复活后不继承倒下前的束缚，整场限次仍按原槽位保留。
	target.erase("seal")
	target.erase("bell_bound")
	event.ko = true
	var replacement := _reserve(side,target_slot)
	event.text = "%s用%s击倒%s" % [user.name, event.name, target.name]
	if side == 0 and _manual_replacements and replacement >= 0:
		# 只有两个以上的健康候选才停表。倒下者保持在原槽，方便 UI 先播完整动画。
		for i in _teams[0].size():
			if i != replacement and _teams[0][i].hp > 0:
				_battle.knockout(0)
				_pending_replacement = true
				event.text += "，请选择替补。"
				return
	event.replaced = replacement >= 0
	_battle.knockout(side,replacement)
	if event.replaced:
		_record_entry(side, replacement)
		event.text += "，%s上场。" % _teams[side][replacement].name
	else:
		event.text += "。"
		_winner = event.side
		outcome = "won" if _winner == 0 else "lost"
