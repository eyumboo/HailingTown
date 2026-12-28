extends RefCounted
## 每个个体只记录招式编号和接力。换装、进化、培养后仍用当前技能表重新核对。
const Growth := preload("../battle/growth.gd")
const Relay := preload("../battle/relay.gd")
const COUNT := 3


static func _copy(unit: Dictionary, row: Dictionary, from_json: bool) -> Dictionary:
	if row.size() != 2 or not row.get("relay") is String or row.relay not in Relay.pool(unit.id): return {}
	if not row.get("moves") is Array or row.moves.size()!=4: return {}
	var moves: Array[int] = []
	for n in row.moves:
		if n is int: moves.append(n)
		elif from_json and n is float and is_finite(n) and n>=0 and n<=Growth.SIGNATURE_INDEX and n==floor(n):
			moves.append(int(n))
		else: return {}
	if not Growth.valid_moves(unit,moves): return {}
	return {"moves":moves,"relay":row.relay}


static func decode(unit: Dictionary, rows: Variant, from_json := false) -> Array:
	if not rows is Array or rows.size()!=COUNT: return []
	var result := []
	for row in rows:
		if not row is Dictionary: return []
		var parsed := _copy(unit,row,from_json)
		if parsed.is_empty() and not row.is_empty(): return []
		result.append(parsed)
	return result


static func get_slot(unit: Dictionary, index: int) -> Dictionary:
	var rows: Variant = unit.get("loadouts")
	if index<0 or index>=COUNT or not rows is Array or rows.size()!=COUNT or not rows[index] is Dictionary: return {}
	return _copy(unit,rows[index],false)


static func store(unit: Dictionary, index: int) -> bool:
	if index<0 or index>=COUNT: return false
	var current := _copy(unit,{"moves":unit.moves,"relay":unit.get("relay",Relay.selected(unit))},false)
	if current.is_empty(): return false
	var rows := decode(unit,unit.get("loadouts",[{}, {}, {}]))
	if rows.is_empty(): return false
	rows[index] = current
	unit.loadouts = rows
	return true


static func apply(unit: Dictionary, index: int) -> bool:
	var row := get_slot(unit,index)
	if row.is_empty(): return false
	unit.moves = row.moves
	unit.relay = row.relay
	return true
