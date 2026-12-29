extends RefCounted
## 冒险队伍、地图、图鉴与进度。练习和验收厅不写回冒险档。

const Species = preload("../battle/species.gd")
const Growth = preload("../battle/growth.gd")
const Relay = preload("../battle/relay.gd")
const Forms = preload("forms.gd")
const Hunt = preload("rare_hunt.gd")
const Gear = preload("gear.gd")
const Supplies = preload("supplies.gd")
const DiveSave = preload("dive_save.gd")
const Loadouts = preload("loadouts.gd")
const Route = preload("../world/route.gd")
const LIMIT := 6
# 保留 P3 的文件路径。V4 增加背包，V5 将旧箱内的潮晶预先结入背包。
const DEFAULT_FILE := "user://prairie-v1.json"
const VERSION := 17
const AMBER_ZONES := ["sands","moonwell","bonefield","jadepool","sandrift","mirage","sunken","hourtemple"]
const SKY_ZONES := ["skydock","plumetown","cloudfield","invertwood","windgorge","boltisle","skycity","skytemple"]
const BAY_ZONES := ["port","flats","mangrove","coral","belfry","arcade","sanctum"]
const TIDE_SECONDS := 90.0
var tide_phase:=0
var tide_left:=TIDE_SECONDS
var rare_intro:=true
var fast_wild:=false
const PRESET_COUNT := 3
const LOAN_IDS := ["ember", "tide"]
const START_COINS := 120
const NICK_LIMIT := 8
const MAX_COUNT := 9223372036854775807
const JSON_SAFE_INT := 9007199254740991
const ISLAND_ZONES := ["train","depot","magnet","rail","pump","grid","core"]
const RIDGE_ZONES := ["yard","rust","loft","mine","dock","cold","works","hangar"]
const ZONES := ["town","meadow","shore","forest","vault","train","depot","magnet","rail","pump","grid","core",
	"yard","rust","loft","mine","dock","cold","works","hangar",
	"port","flats","mangrove","coral","belfry","arcade","sanctum",
	"skydock","plumetown","cloudfield","invertwood","windgorge","boltisle","skycity","skytemple",
	"sands","moonwell","bonefield","jadepool","sandrift","mirage","sunken","hourtemple"]
const START_BAG := {"potion":3, "revive":1, "crystal":0, "chest":1}
const INITIAL_VAULT := {"bell_a":false, "bell_b":false, "hidden":false, "elite":false, "boss":false}
const WIN_XP := 32
const CATCH_XP := 24
const BOSS_XP := 64
const BOSS_REWARD := "引潮灯芯"
const TRAINER_XP := 48
const TRAINER_REWARD := "青岚叶章"
const MEDALS := {"meadow":"草风徽章", "shore":"浪花徽章", "qinglan":"青岚金叶", "crab":"灯塔金钳", "turtle":"潮钟金印"}
const EXTRA_XP := {"meadow":32, "shore":40, "qinglan":64, "crab":80, "turtle":96}
const EMPTY_RECORDS := {"meadow":0, "shore":0, "qinglan":0, "crab":0, "turtle":0}
var records: Dictionary = EMPTY_RECORDS.duplicate()
# 远征只借用原队的槽位。局内 HP、补给和临时强化与原队分开。
var dive: Dictionary = {}
var dive_stats: Dictionary = {}
var file_path := DEFAULT_FILE
var party := []
var storage: Array = []
# 只保存成员引用与顺序。共享队员的多个预设始终看到同一份成长、装备与血量。
var presets: Array = [[], [], []]
var hero := "a1"
var zone := "town":
	set(value):
		if value in ZONES: zone = value
# 旧界面用 meadow 判断是否在野外。写 true 时保留已选中的野外地图。
var meadow: bool:
	get: return zone != "town"
	set(value):
		if not value: travel_to("town")
		elif zone == "town": travel_to("meadow")
var wide := false
var following := true
var feet := Vector2(764,444)
var positions: Dictionary = {}
var _by_zone := {}
var cooldowns: Dictionary:
	get: return _by_zone[zone]
	set(value):
		if not is_same(value, _by_zone[zone]): _by_zone[zone].assign(value)
var seen := {}
var hunt := Hunt.new()
var bag := START_BAG.duplicate()
var coins: int = START_COINS
var gear_bag: Dictionary = {}
var marks: Dictionary = {}
# 只记录本次在场的能力演出。奖励和地形结果由 marks 保存。
var field_cast: Dictionary = {}
var tracked: String = ""
var vault := INITIAL_VAULT.duplicate()
# 演出队列只在本次旅行内有效。持久化的是每只伙伴已到达的阶段。
var evolutions: Array = []
var loaded := false
var error := ""
var last_report := ""
var unlock_report := ""
var boss_won := false
var souvenir: String:
	get: return BOSS_REWARD if boss_won else ""
var trainer_won := false
var trainer_souvenir: String:
	get: return TRAINER_REWARD if trainer_won else ""
var _last := ""


func _init() -> void:
	for id in ZONES: _by_zone[id] = {}
	for id in LOAN_IDS:
		var unit := Species.make(id)
		Growth.ensure(unit)
		unit.loan = true
		party.append(unit)
		discover(id)


func adopt_pair() -> bool:
	if marks.has("adopted"): return false
	for key in ["adopt_start", "adopt_ember", "adopt_tide"]:
		if not marks.get(key) is bool or not marks[key]: return false
	# 先核对两只借用个体，再原位转正。野生同族不代替任务对象。
	var pair := {}
	for group in [party, storage]:
		for unit in group:
			if not unit.get("loan", false): continue
			if not unit.loan is bool or unit.id not in LOAN_IDS or pair.has(unit.id): return false
			pair[unit.id] = unit
	if not pair.has_all(LOAN_IDS): return false
	for unit in pair.values():
		unit.loan = false
		discover(unit.id)
	marks.adopted = true
	return true


# 货币和随附装备作为同一笔奖励。先检查所有数量，避免只领到其中一项。
func grant(coins_added: int, id: String = "") -> bool:
	if coins_added < 0 or coins < 0 or coins > MAX_COUNT - coins_added: return false
	if id != "":
		if not _can_add_gear(id): return false
		gear_bag[id] = gear_bag.get(id, 0) + 1
	coins += coins_added
	return true


func _can_add_gear(id: String) -> bool:
	if id not in Gear.DATA: return false
	var count: Variant = gear_bag.get(id, 0)
	return count is int and count >= 0 and count < MAX_COUNT


func buy_gear(id: String) -> bool:
	if not dive.is_empty() or not _can_add_gear(id): return false
	var price: int = Gear.DATA[id].price
	if price <= 0 or coins < price: return false
	gear_bag[id] = gear_bag.get(id, 0) + 1
	coins -= price
	return true


func buy_item(id: String, amount := 1) -> bool:
	if id not in Supplies.SHOP or amount <= 0: return false
	var price: int = Supplies.DATA[id].price
	@warning_ignore("integer_division")
	if price <= 0 or coins < price or amount > coins / price: return false
	if not _receive({id:amount}): return false
	coins -= price * amount
	return true


# 普通战斗用库存副本，确认结算时由外层调用一次。跳过未携带的键，保留战后新掉落。
func settle_supplies(before: Dictionary, after: Dictionary) -> void:
	for id in Supplies.BATTLE:
		var spent := Supplies.count(before,id) - Supplies.count(after,id)
		var stock := Supplies.count(bag,id)
		if spent > 0 and stock > 0: bag[id] = maxi(0,stock-spent)


func wear(unit: Dictionary, id: String) -> bool:
	if not dive.is_empty(): return false
	# 用对象身份区分同族、同数值的伙伴，杜绝战斗副本或外部字典领取装备。
	var belongs := func(member): return is_same(member, unit)
	if not party.any(belongs) and not storage.any(belongs): return false
	var old: Variant = unit.get("gear", "")
	if not old is String or old == id: return false
	if old != "" and not _can_add_gear(old): return false
	if id != "":
		var count: Variant = gear_bag.get(id, 0)
		if id not in Gear.DATA or not count is int or count < 1: return false
		if count == 1: gear_bag.erase(id)
		else: gear_bag[id] = count - 1
	if old != "": gear_bag[old] = gear_bag.get(old, 0) + 1
	if id == "": unit.erase("gear")
	else: unit.gear = id
	return true


func lead(slot: int) -> bool:
	if not dive.is_empty(): return false
	if slot < 0 or slot >= party.size() or party[slot].hp <= 0: return false
	var unit: Dictionary = party.pop_at(slot)
	party.push_front(unit)
	return true


func _fit_leader() -> bool:
	for i in party.size():
		if party[i].hp > 0: return lead(i)
	return false


func move_party(slot: int, target: int) -> bool:
	if not dive.is_empty(): return false
	if slot < 0 or slot >= party.size() or target < 0 or target >= party.size() or slot == target: return false
	if target == 0 and party[slot].hp <= 0: return false
	# 移走首发时先补上可出战的伙伴，再插入目标槽。没有可替换的首发就保持原序。
	var unit: Dictionary = party.pop_at(slot)
	if slot == 0 and not _fit_leader():
		party.push_front(unit)
		return false
	party.insert(target, unit)
	return true


func exchange_units(slot: int, stored: int) -> bool:
	if not dive.is_empty(): return false
	if stored < 0 or stored >= storage.size() or slot < 0 or slot >= party.size(): return false
	if storage[stored].hp <= 0:
		var ready := false
		for i in party.size():
			if i != slot and party[i].hp > 0: ready = true
		if not ready: return false
	var unit: Dictionary = party[slot]
	party[slot] = storage[stored]
	storage[stored] = unit
	return _fit_leader()


static func valid_nickname(value: String) -> bool:
	if value.length() > NICK_LIMIT or value.strip_edges() != value: return false
	for i in value.length():
		var code := value.unicode_at(i)
		if code < 32 or (code >= 127 and code <= 159) or (code >= 0x2028 and code <= 0x202e): return false
	return true


func deposit(slot: int) -> bool:
	if not dive.is_empty(): return false
	if slot < 0 or slot >= party.size(): return false
	if party[slot].hp > 0 and party.filter(func(u): return u.hp > 0).size() < 2: return false
	storage.append(party.pop_at(slot))
	return _fit_leader()


func withdraw(index: int, swap := -1) -> bool:
	if not dive.is_empty(): return false
	if index < 0 or index >= storage.size(): return false
	if party.size() >= LIMIT: return exchange_units(swap, index)
	party.append(storage.pop_at(index))
	return _fit_leader()


# 用对象身份定位，不能用 Array.find 或字典相等来区分同名同数值的精灵。
func _positions(lineup: Array, roster: Array) -> Array:
	if lineup.size() > LIMIT: return []
	var result := []
	for member in lineup:
		var position := -1
		for i in roster.size():
			if is_same(member, roster[i]):
				if position >= 0: return []
				position = i
		if position < 0 or position in result: return []
		result.append(position)
	return result


func save_preset(slot: int) -> bool:
	if slot < 0 or slot >= PRESET_COUNT or party.is_empty() or party[0].hp <= 0: return false
	if _positions(party, party + storage).is_empty(): return false
	presets[slot] = party.duplicate()
	return true


func apply_preset(slot: int) -> bool:
	if not dive.is_empty(): return false
	if slot < 0 or slot >= PRESET_COUNT: return false
	var lineup: Array = presets[slot]
	var chosen := _positions(lineup, party + storage)
	if chosen.is_empty() or not lineup.any(func(u): return u.hp > 0): return false
	# 未入选的原队员放在仓库末尾。原数组仍由探索面板持有，不能替换。
	var box := []
	for i in storage.size():
		if party.size() + i not in chosen: box.append(storage[i])
	for i in party.size():
		if i not in chosen: box.append(party[i])
	party.assign(lineup)
	storage.assign(box)
	return _fit_leader()


func save_loadout(unit: Dictionary, slot: int) -> bool:
	if not dive.is_empty() or _positions([unit],party+storage).is_empty(): return false
	return Loadouts.store(unit,slot)


func apply_loadout(unit: Dictionary, slot: int) -> bool:
	if not dive.is_empty() or _positions([unit],party+storage).is_empty(): return false
	return Loadouts.apply(unit,slot)


func family_counts() -> Dictionary:
	var counts := {}
	for group in [party,storage]:
		for unit in group: counts[unit.id] = counts.get(unit.id,0)+1
	return counts


# order[目标仓位] 是原仓位。只有完整、不重复的排列才允许写回，保留数组和成员引用。
func organize_storage(order: Array) -> bool:
	if not dive.is_empty() or order.size()!=storage.size(): return false
	var reordered := []
	var taken := {}
	var moved := false
	for i in order.size():
		var slot: Variant = order[i]
		if not slot is int or slot<0 or slot>=storage.size() or taken.has(slot): return false
		taken[slot] = true
		reordered.append(storage[slot])
		if slot!=i: moved = true
	if not moved: return false
	storage.assign(reordered)
	return true


func _pack_presets() -> Array:
	# 每次存盘按当次全员快照重新编码位置。读入即恢复为引用，不长期绑定槽位。
	var roster := party + storage
	var rows := []
	for lineup in presets:
		var positions := _positions(lineup, roster)
		if positions.size() != lineup.size(): return []
		rows.append(positions)
	return rows


func _unpack_presets(rows: Variant, roster: Array) -> Array:
	if not rows is Array or rows.size() != PRESET_COUNT: return []
	var result := []
	for row in rows:
		if not row is Array or row.size() > LIMIT: return []
		var lineup := []
		var used := {}
		for position in row:
			if not _whole(position, 0, roster.size()-1): return []
			var i := int(position)
			if used.has(i): return []
			used[i] = true
			lineup.append(roster[i])
		result.append(lineup)
	return result


func heal() -> void:
	for group in [party,storage]:
		for unit in group: unit.hp = unit.max_hp


func travel_to(id: String) -> void:
	if id not in ZONES: return
	if id != zone:
		positions[zone] = feet
		field_cast.clear()
	zone = id
	if id == "town":
		heal()
		for timers in _by_zone.values(): timers.clear()


func discover(id: String) -> void:
	if id in Species.WILD: seen[id] = true


func collection() -> Dictionary:
	return _roster_ids(false)


func _roster_ids(include_loans: bool) -> Dictionary:
	var ids := {}
	for group in [party,storage]:
		for unit in group:
			if not include_loans and unit.get("loan", false): continue
			if unit.id in Species.WILD: ids[unit.id] = true
	return ids


func _evolve(unit: Dictionary) -> void:
	var previous: int = unit.get("stage", 0)
	unit.stage = previous + 1
	Growth.ensure(unit)
	var change := {"id":unit.id, "from":previous, "to":unit.stage}
	if unit.get("rare",false):
		change.rare = true
		hunt.record(unit)
	evolutions.append(change)


func _catch_up(unit: Dictionary) -> void:
	if not unit.has("level"): Growth.ensure(unit)
	var required := Forms.threshold(unit.id, unit.get("stage", 0))
	while required > 0 and unit.level >= required:
		_evolve(unit)
		required = Forms.threshold(unit.id, unit.stage)


func collect_evolutions() -> void:
	for group in [party, storage]:
		for unit in group: _catch_up(unit)


# 先检查整份掉落，防止极端堆叠在相加时回绕为负数。
func _receive(items: Dictionary) -> bool:
	for key in items:
		var owned: Variant = bag.get(key,0)
		if not owned is int or owned < 0 or not items[key] is int or items[key] <= 0: return false
		if owned > MAX_COUNT - items[key]: return false
	for key in items:
		bag[key] = bag.get(key,0) + items[key]
	return true


# 由旅行界面的非战斗背包调用。先检查物品和目标，只有实际生效才扣除。
func use_item(key: String, slot: int = -1) -> String:
	if key not in Supplies.DATA or Supplies.count(bag,key) == 0: return "背包里没有这件物品。"
	if key in Supplies.BATTLE_ONLY: return "这件物品只能在战斗中使用。"
	if key == "group":
		var healed := 0
		var total := 0
		for member in party:
			if member.hp <= 0 or member.hp >= member.max_hp: continue
			var gain := mini(40,member.max_hp-member.hp)
			member.hp += gain
			total += gain
			healed += 1
		if not healed: return "队里没有需要治疗的伙伴。"
		bag[key] -= 1
		return "%d 位伙伴共恢复了 %d HP。" % [healed,total]
	if key == "chest":
		if not _receive({"potion":2, "revive":1}): return "药品数量超限，宝箱已保留。"
		bag.chest -= 1
		return "打开宝箱，获得回血药 ×2、复活药 ×1。"
	if slot < 0 or slot >= party.size(): return "请选择一名队伍伙伴。"
	var unit: Dictionary = party[slot]
	var note := ""
	match key:
		"potion","tonic":
			if unit.hp <= 0: return "伙伴已倒下，请使用复活药。"
			var amount := mini(150 if key == "tonic" else 50, unit.max_hp - unit.hp)
			if amount <= 0: return "伙伴的生命已满。"
			unit.hp += amount
			note = "%s恢复了 %d HP。" % [unit.name, amount]
		"revive":
			if unit.hp != 0: return "只有倒下的伙伴需要复活药。"
			unit.hp = ceili(unit.max_hp * 0.5)
			note = "%s重新站了起来，恢复 %d HP。" % [unit.name, unit.hp]
		"crystal":
			if unit.id in Forms.AWAKEN and unit.stage==0: return "随精灵列传觉醒，无需潮晶。"
			var earliest := Forms.crystal_level(unit.id, unit.get("stage", 0))
			if earliest == 0: return "已达最终形态，无需使用潮晶。"
			if unit.level < earliest: return "达到 Lv.%d 才能使用潮晶进化。" % earliest
			var previous: String = unit.name
			_evolve(unit)
			note = "%s进化成了%s！" % [previous, unit.name]
	bag[key] -= 1
	return note


func vault_action(key: String) -> String:
	if zone != "vault" or key not in ["bell_a", "bell_b", "hidden"]: return ""
	if key == "hidden":
		if vault.hidden: return "这里的宝箱已取走。"
		if not _receive({"chest":1, "crystal":1}): return "物品数量超限，宝箱已保留。"
		vault.hidden = true
		return "找到了隐藏宝箱！获得宝箱 ×1、潮晶 ×1。"
	if vault[key]: return "这座潮钟已经鸣响。"
	vault[key] = true
	if not vault.bell_a or not vault.bell_b: return "钟声传入洞窟深处，还差一座潮钟。"
	if vault.elite: return "双钟齐鸣，通往潮钟巨龟的路已开启。"
	return "双钟齐鸣！击败守门精英后即可继续前进。"


func _valid_party(state: Dictionary) -> bool:
	if not state.get("teams") is Array or state.teams.size() != 2: return false
	if not state.teams[0] is Array or state.teams[0].size() != party.size(): return false
	var used: Variant = state.get("used", [0])
	if not used is Array or used.is_empty(): return false
	for slot in used:
		if not slot is int or slot < 0 or slot >= party.size(): return false
	for i in party.size():
		var row: Variant = state.teams[0][i]
		if not row is Dictionary or row.get("id") != party[i].id: return false
		if not _whole(row.get("hp"), 0, party[i].max_hp): return false
	return true


func _copy_hp(state: Dictionary) -> void:
	for i in party.size():
		party[i].hp = int(state.teams[0][i].hp)


func _grant(state: Dictionary, amount: int) -> void:
	# used 是开战时的槽位。先记录实际参战者等级，含已倒下或满级的伙伴。
	var used: Array = state.get("used", [0])
	var levels: Array[int] = []
	var highest := 0
	for i in party.size():
		var unit: Dictionary = party[i]
		if not unit.has("stats"): Growth.ensure(unit)
		levels.append(unit.level)
		if i in used: highest = maxi(highest, unit.level)
	var reserve := false
	var catching := false
	var active := false
	var half := amount >> 1
	var catch_up_xp := (amount * 3) >> 2
	# 高等级队伍带新人时，未上场且落后五级以上的伙伴获得完整经验。
	var mentored := false
	for i in party.size():
		if levels[i] >= Growth.MAX_LEVEL: continue
		if i in used:
			Growth.award(party[i], amount)
			active = true
		elif highest >= 20 and highest - levels[i] >= 5:
			Growth.award(party[i], amount)
			mentored = true
		elif highest - levels[i] >= 2:
			Growth.award(party[i], catch_up_xp)
			catching = true
		else:
			Growth.award(party[i], half)
			reserve = true
	# 同一场战斗可能同时跨过进化与专属解锁等级，提示采用入队后的名字。
	collect_evolutions()
	if not active and not reserve and not catching and not mentored:
		last_report = "全队已达等级上限"
		return
	var upgraded := 0
	var detail := ""
	var unlocked := []
	for i in party.size():
		var unit: Dictionary = party[i]
		if unit.level <= levels[i]: continue
		upgraded += 1
		detail = "%s升至 Lv.%d" % [unit.name, unit.level]
		for move in Growth.skills(unit):
			if move.get("signature", false) and levels[i] < move.level and move.level <= unit.level:
				unlocked.append("%s「%s」" % [unit.name, move.name])
		if levels[i] < 25 and unit.level >= 25: unlocked.append(unit.name+" · 高阶技能")
		if levels[i] < 30 and unit.level >= 30: unlocked.append(unit.name+" · 天赋强化")
		if levels[i] < 35 and unit.level >= 35: unlocked.append(unit.name+" · 专属强化")
	if not unlocked.is_empty():
		var prefix := "成长突破 · " if upgraded and levels.max()>=20 else "解锁专属技能 · "
		unlock_report = prefix + "、".join(unlocked)
	var shares := PackedStringArray()
	if active: shares.append("参战+%d" % amount)
	if reserve: shares.append("后备+%d" % half)
	if catching: shares.append("追赶+%d" % catch_up_xp)
	if mentored: shares.append("带练+%d" % amount)
	last_report = "经验 " + " ".join(shares)
	if upgraded > 1: detail = "%d 只升级" % upgraded
	if upgraded > 0: last_report += " · " + detail + "，自动加点"


func finish(state: Dictionary, habitat := "") -> String:
	if state.has("contest_id") or state.get("hard", false): return ""
	unlock_report = ""
	if state.get("trainer", false) or state.get("vault", "") != "": return ""
	if not state.get("wild", true) or state.get("boss", false) or state.get("trial", false): return ""
	if state.get("outcome") not in ["won", "caught", "escaped", "lost"]: return ""
	if not state.get("teams") is Array or state.teams.size() != 2: return ""
	if not state.teams[1] is Array or state.teams[1].is_empty(): return ""
	if not state.teams[1][0] is Dictionary: return ""
	var rival: Dictionary = state.teams[1][0]
	if rival.get("id") not in Species.WILD or not _valid_party(state): return ""
	_copy_hp(state)
	last_report = ""
	discover(rival.id)
	var origin := zone if habitat.is_empty() else habitat
	var rare:bool = rival.get("rare",false)
	var defeated := not party.any(func(u): return u.hp > 0)
	hunt.resolve(origin,rival.id,"lost" if defeated else state.outcome,rare,marks,positions)
	if state.outcome == "lost" or defeated:
		travel_to("town")
		feet = Vector2(764,444)
		return "全队已在海铃镇恢复，伙伴都在。"
	var bonus:int = 4 * int(rival.get("level",1)) if origin in SKY_ZONES or origin in AMBER_ZONES else 0
	if state.outcome == "won": _grant(state, WIN_XP+bonus)
	if state.outcome == "caught": _grant(state, CATCH_XP+bonus)
	_fit_leader()
	# 一次性隐室奇遇以独立标记结算，不应隐藏父地图同族的另一个个体。
	if Hunt.Jobs.RARE.get(origin)!=rival.id:
		cooldowns[rival.id] = 7.0 if state.outcome == "escaped" else Species.respawn_seconds(zone,rival.id)
	if state.outcome == "caught":
		var recruit := rival.duplicate(true)
		for key in ["ep", "status_labels", "seal", "bell_bound", "gear", "relay"]:
			recruit.erase(key)
		recruit.loan = false
		recruit.captured={"zone":origin,"level":recruit.get("level",1),"date":Time.get_date_string_from_system()}
		if rare:
			recruit.favorite=true
			recruit.locked=true
		recruit.guard = false
		Growth.ensure(recruit)
		var assigned := Growth.auto_spend(recruit) if recruit.level > 1 else 0
		hunt.record(recruit)
		_catch_up(recruit)
		_hunt_rewards()
		var captured_name:String = ("珍稀 · " if rare else "") + rival.name
		var note := "，已自动加点" if assigned > 0 else ""
		note += "，获得宝箱 ×1。" if _receive({"chest":1}) else "，宝箱数量超限。"
		if party.size() < LIMIT:
			party.append(recruit)
			return "%s加入队伍%s" % [captured_name, note]
		storage.append(recruit)
		return "%s已送入仓库%s" % [captured_name, note]
	if state.outcome == "escaped": return "已脱离战斗，保留当前 HP。"
	if not _receive({"potion":1}): return "击退了%s，回血药数量超限。" % rival.name
	return "击退了%s，获得回血药 ×1。" % rival.name


func _hunt_rewards() -> void:
	if hunt.caught.size()>=5 and not marks.has("rare_bells") and _receive({"net":5,"lure":5}):
		marks.rare_bells = true
		hunt.reward = Hunt.AWARDS[5]
	for count in [68,88,100,120]:
		var key:="rare_gift_%d"%count
		if hunt.caught.size()>=count and not marks.has(key) and grant(count*20):
			marks[key]=true
			hunt.reward=Hunt.AWARDS[count]


func finish_boss(state: Dictionary) -> String:
	if state.has("contest_id") or state.get("hard", false): return ""
	unlock_report = ""
	if state.get("trainer", false) or state.get("vault", "") != "": return ""
	if not state.get("boss") is bool or not state.boss: return ""
	if state.get("trial", false) or state.get("wild", false): return ""
	if state.get("outcome") not in ["won", "lost"] or not _valid_party(state): return ""
	if state.has("winner") and state.winner != (0 if state.outcome == "won" else 1): return ""
	if state.outcome == "won" and not state.teams[0].any(func(u): return u.hp > 0): return ""
	_copy_hp(state)
	last_report = ""
	if state.outcome == "lost":
		heal()
		return "伙伴已全部恢复，调整队伍后可以再次挑战。"
	_grant(state, BOSS_XP)
	_fit_leader()
	if boss_won:
		return "再次击败灯塔寄居蟹！"
	boss_won = true
	var loot := "潮晶 ×1" if _receive({"crystal":1}) else "潮晶数量超限"
	return "首次击败灯塔寄居蟹！获得「%s」、%s。" % [souvenir, loot]


func _valid_contest(state: Dictionary, kind: String) -> bool:
	var crab := kind == "crab"
	if state.get("vault", "") != ("" if crab else kind): return false
	if not state.get("trainer", false) is bool or state.get("trainer", false) == crab: return false
	if not state.get("boss", false) is bool or state.get("boss", false) != crab: return false
	if state.get("wild", false) or state.get("trial", false): return false
	if state.get("outcome") not in ["won", "lost"]: return false
	var won: bool = state.outcome == "won"
	if state.has("winner") and state.winner != (0 if won else 1): return false
	if not _valid_party(state) or state.teams[0].any(func(u): return u.hp > 0) != won: return false
	var rivals: Variant = state.teams[1]
	if not rivals is Array or rivals.is_empty() or rivals.size() > LIMIT: return false
	var enemy_alive := false
	for rival in rivals:
		if not rival is Dictionary: return false
		if crab or kind == "boss":
			if rivals.size() != 1 or rival.get("id") != ("beacon" if crab else "warden"): return false
		elif rival.get("id") not in Species.DATA or rival.id == "warden": return false
		if not _numeric(rival.get("hp")) or rival.hp < 0 or rival.hp != floor(rival.hp): return false
		if rival.has("max_hp") and (not _numeric(rival.max_hp) or rival.hp > rival.max_hp): return false
		if rival.hp > 0: enemy_alive = true
	if enemy_alive == won: return false
	return true


func finish_trainer(state: Dictionary) -> String:
	if state.has("contest_id") or state.get("hard", false): return ""
	unlock_report = ""
	if not _valid_contest(state, ""): return ""
	last_report = ""
	var won: bool = state.outcome == "won"
	if won: _grant(state, TRAINER_XP)
	for unit in party: unit.hp = unit.max_hp
	if not won: return "伙伴已全部恢复，调整队伍后可以再次挑战。"
	if trainer_won: return "再次战胜训练师！伙伴已全部恢复。"
	trainer_won = true
	return "获得纪念品「%s」，森林东侧的听潮花径已开放！" % trainer_souvenir


func finish_vault(state: Dictionary) -> String:
	if state.has("contest_id") or state.get("hard", false): return ""
	unlock_report = ""
	if zone != "vault" or state.get("vault") not in ["elite", "boss"]: return ""
	var kind: String = state.vault
	if kind == "elite" and vault.elite: return ""
	if kind == "boss" and not (vault.bell_a and vault.bell_b and vault.elite): return ""
	if not _valid_contest(state, kind): return ""
	last_report = ""
	if kind == "elite":
		# 战败时仅登记已经出场的对手，不提前点亮未上场的后备。
		var active: Variant = state.get("active")
		for i in state.teams[1].size():
			var rival: Dictionary = state.teams[1][i]
			if i == 0 or rival.hp < rival.get("max_hp", 1) or (active is Array and active.size() == 2 and i == active[1]):
				discover(rival.id)
	if state.outcome == "lost":
		heal()
		feet = Route.VAULT_WEST
		return "伙伴已全部恢复，回到遗窟入口。"
	_copy_hp(state)
	_grant(state, BOSS_XP)
	_fit_leader()
	if vault[kind]: return "再次击败潮钟巨龟！"
	vault[kind] = true
	if kind == "elite":
		if not _receive({"chest":1}): return "击败守门精英，宝箱数量超限。"
		return "击败守门精英，获得宝箱 ×1！"
	var boxes := "宝箱 ×2" if _receive({"chest":2}) else "宝箱数量超限"
	var crystal := "潮晶 ×1" if _receive({"crystal":1}) else "潮晶数量超限"
	return "首次击败潮钟巨龟，%s、%s！" % [boxes, crystal]


func finish_extra(state: Dictionary, id: String) -> String:
	if id not in EXTRA_XP or state.get("contest_id") != id or state.has("_settled"): return ""
	if id == "qinglan" and not trainer_won: return ""
	if id == "crab" and not boss_won: return ""
	if id == "turtle" and not vault.boss: return ""
	var hard := id in ["crab", "turtle"]
	if not state.get("hard", false) is bool or state.get("hard", false) != hard: return ""
	var kind := "boss" if id == "turtle" else ("crab" if id == "crab" else "")
	if not _valid_contest(state, kind): return ""
	# 只消费本次结算快照。新开一场会生成新快照，战绩与纪念品不依赖普通首胜。
	state["_settled"] = true
	unlock_report = ""
	last_report = ""
	var won: bool = state.outcome == "won"
	if won:
		_grant(state, EXTRA_XP[id])
		records[id] = mini(records[id] + 1, JSON_SAFE_INT)
	for unit in party: unit.hp = unit.max_hp
	if not won: return "伙伴已全部恢复，可以再次挑战。"
	if records[id] == 1: return "首胜获得「%s」，伙伴已全部恢复。" % MEDALS[id]
	return "累计胜利 %d 场，伙伴已全部恢复。" % records[id]


func _pack(team: Array) -> Array:
	var rows := []
	for u in team:
		if not u.has("level"): Growth.ensure(u)
		# 外部直接加入的普通成员也使用明确的布尔值，读回后身份一致。
		if not u.has("loan"): u.loan = false
		var row := {"id": u.id, "loan": u.loan, "stage": u.get("stage", 0), "hp": u.hp, "level": u.level, "xp": u.xp,
			"iv": u.iv, "points": u.points, "trait": u["trait"].name, "moves": u.moves}
		for key in ["favorite","nickname","gear","relay","loadouts","rare","captured","locked"]:
			if u.has(key): row[key] = u[key]
		rows.append(row)
	return rows


func _unpack(rows: Variant, version: int) -> Array:
	var team := []
	if not rows is Array: return []
	for row in rows:
		if version == 1:
			if not row is Array or row.size() != 2 or not row[0] is String: return []
			if row[0] == "warden" or not Species.DATA.has(row[0]) or not _whole(row[1], 0, Species.DATA[row[0]][2]): return []
			var legacy := Species.make(row[0], int(row[1]))
			Growth.ensure(legacy)
			team.append(legacy)
		else:
			if not row is Dictionary: return []
			var unit := _unpack_unit(row, version)
			if unit.is_empty(): return []
			team.append(unit)
	return team


func _unpack_unit(row: Dictionary, version: int) -> Dictionary:
	if not row.get("id") is String or not Species.DATA.has(row.id) or row.id == "warden": return {}
	if not _whole(row.get("level"), 1, Growth.MAX_LEVEL): return {}
	var unit := Species.make(row.id)
	if version >= 9 and row.has("relay"):
		if not row.relay is String or row.relay not in Relay.pool(row.id): return {}
		unit.relay = row.relay
	if version >= 8:
		if not row.get("loan") is bool: return {}
		unit.loan = row.loan
	if version >= 14 and row.has("rare"):
		if not row.rare is bool or (row.rare and unit.loan): return {}
		if row.rare: unit.rare = true
	if version>=15 and row.has("captured"):
		var origin:Variant=row.captured
		if not origin is Dictionary or not (origin.get("zone") in ZONES or origin.get("zone") in ["grove","grotto"]): return {}
		if not _whole(origin.get("level"),1,Growth.MAX_LEVEL) or not origin.get("date") is String or origin.date.length()!=10: return {}
		unit.captured={"zone":origin.zone,"level":int(origin.level),"date":origin.date}
	if version>=15 and row.has("locked"):
		if not row.locked is bool: return {}
		unit.locked=row.locked
	if version >= 7 and row.has("gear"):
		if not row.gear is String or (row.gear != "" and row.gear not in Gear.DATA): return {}
		unit.gear = row.gear
	if version >= 6:
		if row.has("favorite"):
			if not row.favorite is bool: return {}
			unit.favorite = row.favorite
		if version<15 and unit.get("rare",false):
			unit.favorite=true
			unit.locked=true
		if row.has("nickname"):
			if not row.nickname is String or not valid_nickname(row.nickname): return {}
			unit.nickname = row.nickname
	if version >= 4:
		if not _whole(row.get("stage"), 0, Forms.count_for(row.id) - 1): return {}
		unit.stage = int(row.stage)
	unit.level = int(row.level)
	if not _whole(row.get("xp"), 0, maxi(0, Growth.needed(unit.level) - 1)): return {}
	unit.xp = int(row.xp)
	if not row.get("trait") is String or not Growth.TRAITS.has(row["trait"]): return {}
	unit["trait"] = {"name": row["trait"]}
	unit.iv = _integers(row.get("iv"), 6, Growth.IV_MAX)
	unit.points = _integers(row.get("points"), 6, (unit.level - 1) * Growth.POINTS_PER_LEVEL)
	if unit.iv.is_empty() or unit.points.is_empty(): return {}
	if Growth.free_points(unit) < 0: return {}
	# 面板、天赋和技能效果由当前规则重建，存档不提供最终战斗数值。
	Growth.ensure(unit)
	unit.moves = _integers(row.get("moves"), 4, Growth.skills(unit).size() - 1)
	if not Growth.valid_moves(unit, unit.moves) or not _whole(row.get("hp"), 0, unit.max_hp): return {}
	if version >= 11 and row.has("loadouts"):
		var saved := Loadouts.decode(unit,row.loadouts,true)
		if saved.is_empty(): return {}
		unit.loadouts = saved
	unit.hp = int(row.hp)
	return unit


func _restore_loans(group: Array, box: Array, version: int, adopted: bool) -> bool:
	# V1–V7 没有野生的炭团獾和浪花獭。仅迁移时按物种各认一次，V8 只读个体标记。
	var found := {}
	for team in [group, box]:
		for unit in team:
			if version < 8:
				unit.loan = not adopted and unit.id in LOAN_IDS and not found.has(unit.id)
			if not unit.loan: continue
			if adopted or unit.id not in LOAN_IDS or found.has(unit.id): return false
			found[unit.id] = true
	return true


func _integers(values: Variant, count: int, maximum: int) -> Array[int]:
	var result: Array[int] = []
	if not values is Array or values.size() != count: return []
	for value in values:
		if not _whole(value, 0, maximum): return []
		result.append(int(value))
	return result


func _whole(n: Variant, minimum: int, maximum: int) -> bool:
	return _numeric(n) and n >= minimum and n <= maximum and n == floor(n)


func _numeric(n: Variant) -> bool:
	return (n is float or n is int) and is_finite(float(n))


func _pack_count(value: int) -> Variant:
	# JSON 读数会转成浮点数，超出精确整数区间的堆叠用十进制文本保存。
	return str(value) if value > JSON_SAFE_INT else value


func _pack_bag(source: Dictionary) -> Dictionary:
	var result := source.duplicate()
	for key in result:
		if result[key] is int: result[key] = _pack_count(result[key])
	return result


func _unpack_count(value: Variant) -> int:
	if value is String:
		# 超界文本不能先转 int，转换本身可能溢出。
		if value.length() > 19 or (value.length() == 19 and value > str(MAX_COUNT)): return -1
		if not value.is_valid_int() or str(int(value)) != value or int(value) <= JSON_SAFE_INT: return -1
	elif not _whole(value, 0, JSON_SAFE_INT): return -1
	return int(value)


func _unpack_bag(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not raw.has_all(START_BAG.keys()): return {}
	var result := {}
	for key in raw:
		var count := _unpack_count(raw[key])
		if count < 0: return {}
		result[key] = count
	return result


func _valid_flag(key: Variant) -> bool:
	if not key is String or key.length() > 128 or key.strip_edges().is_empty(): return false
	for i in key.length():
		if key.unicode_at(i) < 32: return false
	return true


func _load_file(path: String) -> bool:
	if not FileAccess.file_exists(path): return false
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary: return false
	var data: Dictionary = json.data
	if not _whole(data.get("version"), 1, VERSION) or not data.get("hero") in ["a1","c2"]: return false
	var version := int(data.version)
	var places := {}
	if version >= 10:
		if not data.get("positions") is Dictionary: return false
		for id in data.positions:
			var point: Variant = data.positions[id]
			if id not in ZONES or not point is Array or point.size() != 2: return false
			if version < 17 and id in AMBER_ZONES: return false
			if version < 16 and id in SKY_ZONES: return false
			if version < 15 and id in BAY_ZONES: return false
			if version < 13 and id in RIDGE_ZONES: return false
			if not _numeric(point[0]) or not _numeric(point[1]): return false
			places[id] = Vector2(point[0],point[1])
			if not places[id].is_finite(): return false
	if version >= 2 and not data.get("boss_won") is bool: return false
	if not data.get("meadow") is bool or not data.get("wide") is bool: return false
	if not _numeric(data.get("x")) or not _numeric(data.get("y")): return false
	if not Vector2(data.x, data.y).is_finite(): return false
	if not data.get("storage") is Array or not data.get("cooldowns") is Dictionary: return false
	var region := "meadow" if data.meadow else "town"
	var timers := {}
	var sightings := {}
	var items := START_BAG.duplicate()
	var dungeon := INITIAL_VAULT.duplicate()
	var wins := EMPTY_RECORDS.duplicate()
	var funds := START_COINS
	var equipment := {}
	var flags := {}
	var tracking := ""
	if version >= 7:
		funds = _unpack_count(data.get("coins"))
		if funds < 0 or not data.get("gear_bag") is Dictionary: return false
		for id in data.gear_bag:
			if id not in Gear.DATA: return false
			var count := _unpack_count(data.gear_bag[id])
			if count < 0: return false
			equipment[id] = count
		if not data.get("marks") is Dictionary: return false
		for key in data.marks:
			if not _valid_flag(key) or not data.marks[key] is bool or not data.marks[key]: return false
			flags[key] = true
		if not data.get("tracked") is String or (data.tracked != "" and not _valid_flag(data.tracked)): return false
		tracking = data.tracked
	if version >= 6:
		if not data.get("records") is Dictionary or data.records.size() != wins.size(): return false
		for id in wins:
			if not _whole(data.records.get(id), 0, JSON_SAFE_INT): return false
			wins[id] = int(data.records[id])
	if version >= 4:
		items = _unpack_bag(data.get("bag"))
		if items.is_empty() or not data.get("vault") is Dictionary: return false
		if version == 4:
			# 每只未开旧箱原有一块潮晶。保留箱子，V5 开箱只给药品。
			# V1–V3 的初次补给和之后新获得的箱子均不参与折算。
			if items.crystal > MAX_COUNT - items.chest: return false
			items.crystal += items.chest
		for key in dungeon:
			if not data.vault.get(key) is bool: return false
			dungeon[key] = data.vault[key]
		if dungeon.boss and not (dungeon.bell_a and dungeon.bell_b and dungeon.elite): return false
	if version >= 3:
		if data.get("zone") not in ZONES or data.meadow != (data.zone != "town"): return false
		if version < 17 and data.zone in AMBER_ZONES: return false
		if version < 16 and data.zone in SKY_ZONES: return false
		if version < 15 and data.zone in BAY_ZONES: return false
		if version < 13 and data.zone in RIDGE_ZONES: return false
		if version < 10 and data.zone in ISLAND_ZONES: return false
		if version < 4 and data.zone == "vault": return false
		if not data.get("trainer_won") is bool or not data.get("seen") is Dictionary: return false
		region = data.zone
		for id in Species.WILD:
			if data.seen.get(id) is bool and data.seen[id]: sightings[id] = true
	for key in ZONES:
		var source: Variant = {}
		# 迁移时只为旧版本没有的分区补空冷却，不伪造到访标记和落脚点。
		if (version < 17 and key in AMBER_ZONES) or (version < 16 and key in SKY_ZONES) or (version < 15 and key in BAY_ZONES) or (version < 13 and key in RIDGE_ZONES) or (version < 10 and key in ISLAND_ZONES):
			timers[key] = {}
			continue
		if version >= 4 or (version == 3 and key != "vault"):
			source = data.cooldowns.get(key)
		elif version < 3 and key == region:
			source = data.cooldowns
		if not source is Dictionary: return false
		timers[key] = {}
		for id in Species.WILD:
			var seconds: Variant = source.get(id)
			if _numeric(seconds) and seconds > 0: timers[key][id] = minf(seconds, Species.respawn_seconds(key,id))
	var group := _unpack(data.get("party"), version)
	var box := _unpack(data.storage, version)
	if group.is_empty() or group.size() > LIMIT or group[0].hp <= 0 or box.size() != data.storage.size(): return false
	if not _restore_loans(group, box, version, flags.has("adopted")): return false
	var lineups := _unpack_presets(data.get("presets"), group + box) if version >= 9 else [[], [], []]
	if lineups.is_empty(): return false
	var tracker := Hunt.new()
	if version>=14:
		if not tracker.unpack(data.get("hunt")): return false
		if tracker.target!="" and tracker.target not in sightings: return false
		for unit in group+box:
			if unit.get("rare",false):
				if tracker.caught.get(unit.id,-1)<unit.get("stage",0): return false
		sightings.merge(tracker.seen)
	if version>=15:
		if not _whole(data.get("tide_phase"),0,3): return false
		if not _numeric(data.get("tide_left")) or data.tide_left<=0 or data.tide_left>TIDE_SECONDS: return false
		if not data.get("rare_intro") is bool or not data.get("fast_wild") is bool: return false
	tide_phase=int(data.tide_phase) if version>=15 else 0
	tide_left=float(data.tide_left) if version>=15 else TIDE_SECONDS
	rare_intro=bool(data.rare_intro) if version>=15 else true
	fast_wild=bool(data.fast_wild) if version>=15 else false
	hunt = tracker
	party = group
	storage = box
	presets = lineups
	dive = DiveSave.progress(data.get("dive"),party) if version >= 11 else {}
	dive_stats = DiveSave.stats(data.get("dive_stats")) if version >= 11 else {}
	bag = items
	coins = funds
	gear_bag = equipment
	marks = flags
	tracked = tracking
	vault = dungeon
	records = wins
	boss_won = version >= 2 and data.boss_won
	trainer_won = version >= 3 and data.trainer_won
	feet = Vector2(data.x,data.y)
	positions = places
	positions[region] = feet
	hero = data.hero
	zone = region
	wide = data.wide
	following = data.get("following",true) if data.get("following",true) is bool else true
	_by_zone = timers
	seen = sightings
	seen.merge(_roster_ids(true))
	loaded = true
	return true


func restore(path: String) -> void:
	file_path = path
	field_cast.clear()
	loaded = false
	error = ""
	_last = ""
	last_report = ""
	unlock_report = ""
	evolutions.clear()
	if path.is_empty(): return
	if not _load_file(path):
		if _load_file(path+".bak"):
			error = "已从备用存档恢复"
		elif FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"):
			error = "存档无法读取，已保留原文件"
			file_path = ""
	if loaded: collect_evolutions()


func save() -> bool:
	if file_path.is_empty(): return false
	var lineups := _pack_presets()
	if lineups.size() != PRESET_COUNT:
		error = "队伍预设中有无效成员，存档已保留"
		return false
	collect_evolutions()
	for unit in party+storage: hunt.record(unit)
	_hunt_rewards()
	seen.merge(_roster_ids(true), true)
	seen.merge(hunt.seen)
	positions[zone] = feet
	var places := {}
	for id in positions:
		if id not in ZONES or not positions[id] is Vector2 or not positions[id].is_finite():
			error = "地图位置无效，存档已保留"
			return false
		places[id] = [positions[id].x,positions[id].y]
	var text := JSON.stringify({"version":VERSION,"boss_won":boss_won,"hero":hero,"meadow":meadow,"wide":wide,"following":following,
		"x":feet.x,"y":feet.y,"positions":places,"party":_pack(party),"storage":_pack(storage),"cooldowns":_by_zone,
		"zone":zone,"trainer_won":trainer_won,"seen":seen,"bag":_pack_bag(bag),"vault":vault,"records":records,
		"coins":_pack_count(coins),"gear_bag":_pack_bag(gear_bag),"marks":marks,"tracked":tracked,"presets":lineups,
		"tide_phase":tide_phase,"tide_left":tide_left,"rare_intro":rare_intro,"fast_wild":fast_wild,
		"dive":DiveSave.progress(dive,party),"dive_stats":DiveSave.stats(dive_stats),"hunt":hunt.pack()})
	if _last == text and FileAccess.file_exists(file_path):
		error = ""
		return true
	var temp := file_path+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	error = "自动保存失败"
	if file == null: return false
	file.store_string(text)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok or FileAccess.get_file_as_string(temp) != text or not _valid_save(temp): return false
	# 写入完整临时文件后再轮换。若上次从备份恢复，保留健康的备份。
	var healthy := _valid_save(file_path)
	var source := file_path if healthy else file_path + ".bak"
	if healthy or _valid_save(source):
		# 从主档或备用档迁移时，各保留一份只写一次的旧版本原件。
		var previous: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source))
		if previous.version < VERSION:
			# V13 在 0.2.10 和 0.2.11 共用，迁移前存一份 .p18.bak。
			var origin: int = [0,3,4,5,6,9,10,11,12,13,14,15,16,18,19,20,25][int(previous.version)]
			var archive := file_path + ".p%d.bak" % origin
			if not FileAccess.file_exists(archive) and DirAccess.copy_absolute(source,archive) != OK: return false
	if healthy:
		if DirAccess.rename_absolute(file_path,file_path+".bak") != OK: return false
	if DirAccess.rename_absolute(temp,file_path) != OK: return false
	error = ""
	loaded = true
	_last = text
	return true


func _valid_save(path: String) -> bool:
	var previous = get_script().new()
	return previous._load_file(path)
