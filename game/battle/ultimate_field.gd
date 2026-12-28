extends RefCounted
## 队伍效果按行动或命中计数。换人不清除，重开新战时由 Ultimate 重新创建。
const NAMES := {"regen":"复苏","wall":"壁垒","stars":"星河"}
var effects: Array[Dictionary] = [{},{}]


func labels(side: int) -> Array[String]:
	var result: Array[String] = []
	for key in NAMES:
		if effects[side].has(key): result.append(NAMES[key]+str(effects[side][key]))
	return result


func adjust(side: int, damage: int, move: Dictionary) -> int:
	if damage <= 0: return damage
	var rate := 1.0
	if effects[side].has("stars"):
		move.stars_boost = effects[side].star_rate
		rate *= 1.0 + move.stars_boost/100.0
	if effects[1-side].has("wall"):
		move.wall_block = effects[1-side].wall_rate
		rate *= 1.0 - move.wall_block/100.0
	return maxi(1,roundi(damage*rate))


func _consume(side: int, key: String) -> void:
	if not effects[side].has(key): return
	effects[side][key] -= 1
	if effects[side][key] == 0:
		effects[side].erase(key)
		if key == "wall": effects[side].erase("wall_rate")
		if key == "stars": effects[side].erase("star_rate")


func apply(side: int, move: Dictionary, event: Dictionary) -> void:
	for key in NAMES:
		if not move.has(key): continue
		effects[side][key] = maxi(effects[side].get(key,0),move[key])
		event[key] = effects[side][key]
		event.text += "  %s%d次。" % [NAMES[key],event[key]]
		for rate in ["wall_rate","star_rate"]:
			if move.has(rate): effects[side][rate] = maxi(move[rate],effects[side].get(rate,0))


func regen(side: int, move: Dictionary = {}) -> bool:
	return effects[side].has("regen") and not move.has("regen")


func finish(event: Dictionary, team: Array, stats: Array) -> void:
	var side: int = event.side
	if event.kind == "attack":
		_consume(side,"stars")
		if event.has("wall_block"): _consume(1-side,"wall")
	if not regen(side,event): return
	_consume(side,"regen")
	var total := 0
	event.regen_heals = []
	for i in team.size():
		var u: Dictionary = team[i]
		var heal := mini(u.max_hp-u.hp,roundi(u.max_hp*0.08)) if u.hp > 0 else 0
		event.regen_heals.append(heal)
		u.hp += heal
		stats[i].healing += heal
		total += heal
	event.regen_total = total
	if total > 0: event.text += "  复苏共回复%d HP。" % total
