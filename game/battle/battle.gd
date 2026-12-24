extends RefCounted
## 独立的 1v1 轮换原型。双方编号为 0、1，队内位置从 0 开始。

const TEAM_LIMIT := 6
const BAR_SIZE := 100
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
		left: Array, right: Array, initial_ep: int = 2, max_ep: int = 5,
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


## 普通换人消耗离场者的一次行动。各自保留 EP，新上场者从空条开始。
func switch_to(side: int, slot: int) -> bool:
	if side < 0 or side >= _speeds.size():
		return false
	if slot < 0 or slot >= _speeds[side].size() or slot == _active[side]:
		return false
	if not act(side, _switch_cost):
		return false
	_active[side] = slot
	_bars[side] = 0
	return true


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
