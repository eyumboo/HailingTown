extends RefCounted
## 对战时序。规则在 Duel 中一次性结算，画面通过 before 和 event 还原行动过程。

const PLAYER := 0
const COMPUTER := 1
const STEP_SECONDS := 0.075
const THINK_SECONDS := 0.375
const ACTION_SECONDS := 0.8
const KO_SECONDS := 1.1
const EPSILON := 1.0e-9

var phase: String = "charge"
var event: Dictionary = {}
var before: Dictionary = {}
var progress: float = 0.0
var paused: bool = false

var _duel: RefCounted
var _elapsed := 0.0
var _duration := ACTION_SECONDS


func _init() -> void:
	_duel = _make_duel()
	reset()


func _make_duel() -> RefCounted:
	return preload("duel.gd").new()


func reset() -> void:
	_duel.reset()
	_clear()


func start_wild(party: Array, species: String) -> void:
	_duel.start_wild(party,species)
	_clear()


func start_boss(party: Array) -> void:
	_duel.start_boss(party)
	_clear()


func start_trial(unit: Dictionary) -> void:
	_duel.start_trial(unit)
	_clear()


func select_part(index: int) -> bool:
	if paused or phase in ["action", "result"]:
		return false
	return _duel.select_part(index)


func _clear() -> void:
	event = {}
	before = {}
	progress = 0.0
	paused = false
	_duration = ACTION_SECONDS
	_resume_battle()


func set_paused(value: bool) -> void:
	paused = value


func snapshot() -> Dictionary:
	return _duel.snapshot()


func options() -> Array:
	var choices: Array = _duel.options(PLAYER).duplicate(true)
	# 双方同时满条时，规则层可能已允许下一次行动，画面仍在播放上一次。
	if paused or phase != "choice":
		for choice: Dictionary in choices:
			choice.enabled = false
	return choices


func submit(index: int, slot := -1) -> bool:
	if paused or phase != "choice":
		return false
	return _begin_action(PLAYER,index,slot)


func advance(delta: float) -> void:
	if paused or not is_finite(delta) or delta <= 0.0:
		return
	# 每次只推进当前阶段。跨阶段丢弃多余时间，避免长帧跳过提示、动画或选择。
	match phase:
		"charge":
			_elapsed += delta
			while _elapsed + EPSILON >= STEP_SECONDS:
				_elapsed = maxf(0.0, _elapsed - STEP_SECONDS)
				var ready: int = _duel.tick()
				if ready != -1:
					_wait_for(ready)
					break
		"thinking":
			_elapsed += delta
			if _elapsed + EPSILON >= THINK_SECONDS:
				if not _begin_action(COMPUTER, _duel.choose_ai()):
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
	before = previous
	event = outcome
	_duration = KO_SECONDS if event.replaced or event.ko or snapshot().winner != -1 else ACTION_SECONDS
	_elapsed = 0.0
	progress = 0.0
	phase = "action"
	return true
