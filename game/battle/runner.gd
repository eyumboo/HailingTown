extends RefCounted
## 对战时序。规则在 Duel 中一次性结算，画面通过 before 和 event 还原行动过程。

const PLAYER := 0
const COMPUTER := 1
const STEP_SECONDS := 0.075
const THINK_SECONDS := 0.375
const ACTION_SECONDS := 0.8
const KO_SECONDS := 1.1
const FIELD_STEP := 0.048
const FIELD_THINK := 0.225
const EPSILON := 1.0e-9
const Ultimate = preload("ultimate.gd")

var phase: String = "charge"
var event: Dictionary = {}
var before: Dictionary = {}
var progress: float = 0.0
var paused: bool = false

var _duel: RefCounted
var _elapsed := 0.0
var _duration := ACTION_SECONDS
var _field := false
var _seen := {}


func _init() -> void:
	_duel = _make_duel()
	reset()


func _make_duel() -> RefCounted:
	return preload("duel.gd").new()


func reset() -> void:
	_duel.reset()
	_clear()


func start_wild(party: Array, species: String, level := 1, is_rare := false) -> void:
	_duel.start_wild(party, species, level, is_rare)
	_clear(true)


func start_trainer(party: Array, rivals: Array) -> bool:
	if not _duel.start_trainer(party, rivals): return false
	_clear(true)
	return true


func start_vault(party: Array, kind: String, hard := false) -> void:
	if _duel.start_vault(party, kind, hard): _clear(true)


func start_boss(party: Array, hard := false) -> void:
	_duel.start_boss(party, hard)
	_clear(true)


func start_reactor(team: Array, hard := false, grounded := false) -> void:
	_duel.start_reactor(team,hard,grounded)
	_clear(true)


func start_beetle(team: Array, hard := false, weakened := false) -> void:
	if not _duel._valid_team(team): return
	_duel.start_beetle(team,hard,weakened)
	_clear(true)


func start_medusa(party: Array, hard := false, tide := 1) -> bool:
	if not _duel.start_medusa(party,hard,tide): return false
	_clear(true)
	return true


func start_hour_boss(allies: Array, hard := false) -> bool:
	if not _duel.start_hour_boss(allies,hard): return false
	_clear(true)
	return true


func start_orchid_boss(allies: Array, hard := false) -> bool:
	if not _duel.start_orchid_boss(allies,hard): return false
	_clear(true)
	return true


func start_sky_boss(allies: Array, hard := false) -> bool:
	if not _duel.start_sky_boss(allies,hard): return false
	_clear(true)
	return true


func start_dive(team: Array, rivals: Array, boons: Array = [], difficulty: int = 0) -> bool:
	if not _duel.start_dive(team,rivals,boons,difficulty): return false
	_clear(true)
	return true


func start_whale(team: Array, boons: Array = [], difficulty: int = 0) -> bool:
	if not _duel.start_whale(team,boons,difficulty): return false
	_clear(true)
	return true


func set_bell(key: String) -> bool:
	if paused or phase in ["action","replace","result"] or not _duel.has_method("set_bell"): return false
	return _duel.set_bell(key)


func start_trial(unit: Dictionary) -> void:
	_duel.start_trial(unit)
	_clear()


func select_part(index: int) -> bool:
	if paused or phase in ["action", "replace", "result"]:
		return false
	return _duel.select_part(index)


func enable_replacements(value: bool) -> void:
	_duel.enable_replacements(value)


func replace_with(slot: int) -> bool:
	if paused or phase != "replace" or not _duel.replace_with(slot): return false
	_resume_battle()
	return true


func forecast(slot: int = -1) -> Array:
	if slot >= 0 and phase not in ["choice", "replace"]: return []
	return _duel.forecast(slot, phase == "choice")


func _clear(field := false) -> void:
	event = {}
	before = {}
	_field = field
	_seen.clear()
	progress = 0.0
	paused = false
	_duration = ACTION_SECONDS
	_resume_battle()


func set_paused(value: bool) -> void:
	paused = value


func snapshot() -> Dictionary:
	return _duel.snapshot()


func options(slot := -1) -> Array:
	var choices: Array = _duel.options(PLAYER,slot) if slot >= 0 else _duel.options(PLAYER)
	choices = choices.duplicate(true)
	# 双方同时满条时，规则层可能已允许下一次行动，画面仍在播放上一次。
	if paused or phase != "choice":
		for choice: Dictionary in choices:
			choice.enabled = false
	return choices


func submit(index: int, slot := -1) -> bool:
	if paused or phase != "choice":
		return false
	return _begin_action(PLAYER,index,slot)


func ultimate(side: int = 0) -> Dictionary:
	if not _duel.has_method("ultimate"): return {}
	var move: Dictionary = _duel.ultimate(side)
	if move.is_empty(): return {}
	var expected := "choice" if side == PLAYER else "thinking"
	if paused or phase != expected:
		move.enabled = false
		if move.reason.is_empty(): move.reason = "战斗已暂停" if paused else "等待行动"
	return move


func fill_ultimate(side: int = 0) -> bool:
	return _duel.has_method("fill_ultimate") and _duel.fill_ultimate(side)


func submit_ultimate() -> bool:
	if paused or phase != "choice" or not _duel.has_method("resolve_ultimate"): return false
	var previous := snapshot()
	var outcome: Dictionary = _duel.resolve_ultimate()
	return not outcome.is_empty() and _animate(previous,outcome)


## 单步自动选择，不模拟键盘，不消耗背包，不改变下一回合的输入方式。
func submit_auto() -> bool:
	if paused or phase not in ["choice","replace"] or not _duel.has_method("resolve_auto"): return false
	if phase == "replace": return replace_with(_duel.auto_reserve())
	return _auto_action(PLAYER)


func _auto_action(side: int) -> bool:
	if not _duel.has_method("resolve_auto") or not _field:
		return _begin_action(side,_duel.choose_ai()) if side == COMPUTER else _begin_action(side,0)
	var previous := snapshot()
	var outcome: Dictionary = _duel.resolve_auto(side)
	if outcome.is_empty(): return false
	if side == PLAYER and outcome.kind == "attack" and outcome.has("part"): previous.part = outcome.part
	return _show_action(previous,outcome)


func bind_bag(bag: Dictionary) -> void:
	if _duel.has_method("bind_bag"): _duel.bind_bag(bag)


func special(kind: String, slot: int) -> Dictionary:
	if not _duel.has_method("special"):
		return {"name":"","info":"","cost":0,"enabled":false,"reason":"本场不可使用",
			"slot":slot,"heal":0,"ep_gain":0,"forecast":[],"heals":[],"total_heal":0,"cleared":[]}
	var move: Dictionary = _duel.special(kind,slot)
	if paused or phase != "choice":
		move.enabled = false
		if move.reason.is_empty(): move.reason = "战斗已暂停" if paused else "等待行动"
	return move


func submit_special(kind: String, slot: int) -> bool:
	if paused or phase != "choice" or not _duel.has_method("resolve_special"): return false
	var previous := snapshot()
	if previous.ready != PLAYER or previous.winner != -1: return false
	var outcome: Dictionary = _duel.resolve_special(kind,slot)
	if outcome.is_empty(): return false
	return _animate(previous,outcome)


func advance(delta: float) -> void:
	if paused or not is_finite(delta) or delta <= 0.0:
		return
	# 每次只推进当前阶段。跨阶段丢弃多余时间，避免长帧跳过提示、动画或选择。
	match phase:
		"charge":
			_elapsed += delta
			var step := FIELD_STEP if _field else STEP_SECONDS
			while _elapsed + EPSILON >= step:
				_elapsed = maxf(0.0, _elapsed - step)
				var ready: int = _duel.tick()
				if ready != -1:
					_wait_for(ready)
					break
		"thinking":
			_elapsed += delta
			if _elapsed + EPSILON >= (FIELD_THINK if _field else THINK_SECONDS):
				if not _auto_action(COMPUTER):
					push_error("电脑未能执行就绪行动")
					_resume_battle()
		"action":
			_elapsed += delta
			if _elapsed + EPSILON >= _duration:
				progress = 1.0
				_resume_battle()
			else:
				progress = _elapsed / _duration


func _wait_for(ready: int) -> void:
	_elapsed = 0.0
	match ready:
		PLAYER:
			phase = "choice"
		COMPUTER:
			phase = "thinking"
		_:
			phase = "charge"


func _resume_battle() -> void:
	# 动画后按最新快照处理同一步的另一方、连续行动或击倒后的替补。
	var state := snapshot()
	if state.winner != -1:
		_elapsed = 0.0
		phase = "result"
	elif state.get("pending_replacement", false):
		_elapsed = 0.0
		phase = "replace"
	else:
		_wait_for(state.ready)


func _begin_action(side: int, index: int, slot := -1) -> bool:
	var choices: Array = _duel.options(side)
	if index < 0 or index >= choices.size() or not choices[index].enabled:
		return false
	var previous := snapshot()
	if previous.ready != side or previous.winner != -1:
		return false
	var outcome: Dictionary = _duel.resolve(side,index,slot) if slot != -1 else _duel.resolve(side,index)
	if outcome.is_empty():
		return false
	return _show_action(previous,outcome,index,choices)


func _show_action(previous: Dictionary, outcome: Dictionary, index := -1, choices: Array = []) -> bool:
	var side: int = outcome.side
	# 展厅和冒险专属技复用家族演出编号，保留实际出手一方与段数。
	if side == PLAYER and index == 3 and previous.get("trial", false):
		outcome.trial_number = int(previous.teams[PLAYER][previous.active[PLAYER]].id.substr(2))
		outcome.trial_hits = choices[index].get("bonus", {}).get("hits", 1)
	elif outcome.get("signature",false):
		var family: String = previous.teams[side][previous.active[side]].id
		if family.begins_with("ex"):
			outcome.trial_number = int(family.substr(2))
			outcome.trial_hits = outcome.get("hits",1)
	return _animate(previous,outcome)


func _animate(previous: Dictionary, outcome: Dictionary) -> bool:
	before = previous
	event = outcome
	var ending: bool = event.replaced or event.ko or snapshot().winner != -1
	_duration = KO_SECONDS if ending else ACTION_SECONDS
	if event.get("ultimate",false):
		_duration = Ultimate.DURATION
	elif _field:
		_duration = _field_duration(ending)
	_elapsed = 0.0
	progress = 0.0
	phase = "action"
	return true


## 只压缩画面时间，保留命中进度、同刻顺序、EP 时钟及 UI 倍速、跳过入口。
func _field_duration(ending: bool) -> float:
	if ending: return 0.96
	match event.kind:
		"guard": return 0.36
		"switch","item","relay": return 0.50
		"attack":
			# 首领的引雷、重击和断角保留阅读时间。同族双人按原队列槽位分别记录首演。
			if (event.side == COMPUTER and (before.boss or before.vault == "boss")) or event.has("broken_part"):
				return ACTION_SECONDS
			var key := "%d/%d/%s" % [event.side,before.active[event.side],event.name]
			event.repeat = _seen.has(key)
			_seen[key] = true
			if event.repeat: return 0.50 if event.get("signature",false) else 0.44
			return 0.72 if event.get("signature",false) else 0.66
	return 0.65
