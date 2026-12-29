extends RefCounted
## 独立的 1v1 轮换原型。双方编号为 0、1，队内位置从 0 开始。

const TEAM_LIMIT := 6
const BAR_SIZE := 100
const ENTRY_BAR := 50
const MAX_EP := 5
const NO_SIDE := -1

var _speeds: Array[Array] = []
var _ep: Array[Array] = []
var _active: Array[int] = [0, 0]
var _bars: Array[int] = [0, 0]
var _ticks := 0
var _max_ep: int
var _regen_interval: int
var _switch_cost: int


## 每个数组按出场顺序给出速度。试玩中每步最多积满一条，回能按统一时间计算。
func start(
		left: Array, right: Array, initial_ep: int = 2, max_ep: int = MAX_EP,
		regen_interval: int = 4, switch_cost: int = 0
) -> bool:
	if initial_ep < 0 or initial_ep > max_ep or regen_interval < 1:
		return false
	if switch_cost < 0 or switch_cost > max_ep:
		return false
	for team in [left, right]:
		if team.is_empty() or team.size() > TEAM_LIMIT:
			return false
		for speed in team:
			if typeof(speed) != TYPE_INT or speed < 1 or speed > BAR_SIZE:
				return false

	_speeds = [left.duplicate(), right.duplicate()]
	_ep.clear()
	for team in _speeds:
		var energy: Array[int] = []
		energy.resize(team.size())
		energy.fill(initial_ep)
		_ep.append(energy)
	_max_ep = max_ep
	_regen_interval = regen_interval
	_switch_cost = switch_cost
	_active.fill(0)
	_bars.fill(0)
	_ticks = 0
	return true


## 遇到待决行动时暂停时间。双方同一步满条时先处理 0 方，另一方保持就绪。
func ready_side() -> int:
	for side in 2:
		if _bars[side] >= BAR_SIZE:
			return side
	return NO_SIDE


func tick() -> int:
	var ready := ready_side()
	if _speeds.is_empty() or ready != NO_SIDE:
		return ready
	_ticks += 1
	for side in 2:
		var slot := _active[side]
		_bars[side] += _speeds[side][slot]
		if _ticks % _regen_interval == 0:
			_ep[side][slot] = mini(_max_ep, _ep[side][slot] + 1)
	return ready_side()


## 仅结算一次行动的费用和进度，保留超出满条的部分。
func act(side: int, cost: int = 0) -> bool:
	if side < 0 or side != ready_side() or cost < 0:
		return false
	var slot := _active[side]
	if _ep[side][slot] < cost:
		return false
	_ep[side][slot] -= cost
	_bars[side] -= BAR_SIZE
	return true


## 普通换人消耗离场者的一次行动。各自保留 EP，主动换入从半条开始。
func switch_to(side: int, slot: int, extra_cost := 0, entry := ENTRY_BAR) -> bool:
	if side < 0 or side >= _speeds.size():
		return false
	if slot < 0 or slot >= _speeds[side].size() or slot == _active[side]:
		return false
	if extra_cost < 0 or extra_cost > _max_ep or entry < 0 or entry > BAR_SIZE:
		return false
	if not act(side, _switch_cost + extra_cost):
		return false
	_active[side] = slot
	_bars[side] = entry
	return true


## 道具使用者留在场上，进度与普通换人一致，不保留满条溢出。
func use_item(side: int) -> bool:
	if not act(side): return false
	_bars[side] = ENTRY_BAR
	return true


## 已结算的推条和压条最多达到就绪，不凭空产生连续的额外行动。
func shift_bar(side: int, amount: int) -> int:
	var old := _bars[side]
	_bars[side] = clampi(old+amount, 0, maxi(old, BAR_SIZE))
	return _bars[side] - old


func recover_ep(side: int, amount: int) -> int:
	return recover_slot(side,_active[side],amount)


func recover_slot(side: int, slot: int, amount: int) -> int:
	var current: int = _ep[side][slot]
	var gain := clampi(amount, 0, _max_ep-current)
	_ep[side][slot] += gain
	return gain


func drain_ep(side: int, amount: int) -> int:
	var slot := _active[side]
	var drained := clampi(amount,0,_ep[side][slot])
	_ep[side][slot] -= drained
	return drained


## 按原槽位处理开场回能与战中变速，切换速度不改已积累的进度。
func boost_initial_ep(side: int, amount: int) -> void:
	for slot in _ep[side].size():
		_ep[side][slot] = clampi(_ep[side][slot]+amount,0,_max_ep)


func set_speed(side: int, slot: int, speed: int) -> void:
	_speeds[side][slot] = clampi(speed,1,BAR_SIZE)


## 从真实进度（包括越过满条的余量）推算四次出手，不调用 AI 或推进战斗时间。
func forecast(slot := -1, forced := false, consume := true, ensure_response := false) -> Array:
	if _speeds.is_empty(): return []
	var bars := _bars.duplicate()
	var active := _active.duplicate()
	if slot >= 0:
		if slot >= _speeds[0].size() or slot == active[0]: return []
		if not forced and ready_side() != 0: return []
		active[0] = slot
		bars[0] = 0 if forced else ENTRY_BAR
	elif consume and ready_side() == 0:
		bars[0] -= BAR_SIZE
	if forced and ensure_response and _predict(bars.duplicate(),active)[0] == 1:
		bars[0] = BAR_SIZE
	return _predict(bars, active)


## 按当前选中的攻击推演。对手倒下时取消其就绪状态，按真实替补的速度从零起步。
func forecast_attack(push: int, retreat: int, replacement := -1, speed_after := 0, foe_speed := 0) -> Array:
	if ready_side() != 0 or replacement >= _speeds[1].size(): return []
	var bars := _bars.duplicate()
	var active := _active.duplicate()
	bars[0] = mini(BAR_SIZE, bars[0] - BAR_SIZE + push)
	bars[1] = maxi(0, bars[1] - retreat)
	if replacement >= 0:
		active[1] = replacement
		bars[1] = 0
	return _predict(bars, active, speed_after,foe_speed)


## 用药传当前出战槽，接力传接手槽。读真实进度，不能截掉对方的就绪溢出。
func forecast_special(slot: int, entry: int, retreat: int, speed_after := 0) -> Array:
	if ready_side() != 0 or slot < 0 or slot >= _speeds[0].size(): return []
	var bars := _bars.duplicate()
	var active := _active.duplicate()
	active[0] = slot
	bars[0] = entry
	bars[1] = maxi(0, bars[1]-retreat)
	return _predict(bars, active, speed_after)


func _predict(bars: Array, active: Array, speed_after := 0, foe_speed := 0) -> Array:
	var result := []
	var left: int = speed_after if speed_after > 0 else _speeds[0][active[0]]
	var right: int = foe_speed if foe_speed > 0 else _speeds[1][active[1]]
	for i in 4:
		var ticks := maxi(0, mini(ceili(float(BAR_SIZE-bars[0])/left), ceili(float(BAR_SIZE-bars[1])/right)))
		bars[0] += left*ticks
		bars[1] += right*ticks
		var side := 0 if bars[0] >= BAR_SIZE else 1
		bars[side] -= BAR_SIZE
		result.append(side)
	return result


## 击倒会取消该方已就绪的行动。无替补时保留倒下者的位置供结算展示。
func knockout(side: int, replacement: int = -1) -> bool:
	if side < 0 or side >= _speeds.size():
		return false
	if replacement < -1 or replacement >= _speeds[side].size() or replacement == _active[side]:
		return false
	_bars[side] = 0
	if replacement >= 0:
		_active[side] = replacement
	return true


## 返回副本，ep[方][队内位置] 包含替补。
func state() -> Dictionary:
	return {
		"ticks": _ticks,
		"ready": ready_side(),
		"active": _active.duplicate(),
		"bars": _bars.duplicate(),
		"ep": _ep.duplicate(true),
	}
