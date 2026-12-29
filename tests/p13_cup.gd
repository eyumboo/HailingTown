extends SceneTree
## 快速回归走 12 人 × 两种赛制 × 两种规模。全族互打见 p13_cup_balance.gd。
const Cup := preload("res://battle/cup_teams.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Forms := preload("res://core/forms.gd")
const Duel := preload("res://battle/duel.gd")
const Relay := preload("res://battle/relay.gd")
const LIMITS := [[5,7], [8,10], [11,14], [15,20]]
var checks := 0
var errors := 0
var matches := 0
var families := {}
var relays := {}


func _initialize() -> void:
	var names := {}
	var styles := {}
	var previous := 0
	for index in 12:
		var card := Cup.card(index)
		for key in ["name","title","style","line","win","lose"]:
			_check(card.get(key,"").length() > 0, str(index) + " " + key)
		names[card.name] = true
		styles[card.style] = true
		card.name = "测试"
		_check(Cup.card(index).name != card.name, "卡片独立")
		var normal := Cup.team(index, 6, false)
		var level: int = normal[0].level
		var range_by_tier: Array = LIMITS[index / 3]
		_check(level > previous and level >= range_by_tier[0] and level <= range_by_tier[1], "闯关顺序")
		previous = level
		for free in [false,true]:
			var full := Cup.team(index, 6, free)
			var triple := Cup.team(index, 3, free)
			_check(full.size() == 6 and triple.size() == 3 and full.slice(0,3) == triple, "名单与预览")
			var seen := {}
			for slot in 6:
				var u: Dictionary = full[slot]
				_check(u.id not in seen and u.id == normal[slot].id and u.moves == normal[slot].moves, "固定名单")
				seen[u.id] = true
				_member(u, Growth.MAX_LEVEL if free else level)
			_fight(triple, Cup.team((index + 1) % 12, 3, free))
			_fight(full, Cup.team((index + 1) % 12, 6, free))
			triple[0].moves[0] = -1
			triple[0].iv[0] = -1
			triple[0].hp = 0
			_check(Cup.team(index, 3, free) == full.slice(0,3), "配招、个体与生命独立")
	_check(previous == 20 and names.size() == 12 and styles.size() == 12, "十二位训练师与冠军等级")
	_check(families.size() == 58 and Species.WILD.slice(0,58).all(func(id): return id in families), "海铃杯原有固定阵容不变")
	_check(relays.size() == 15, "接力池覆盖")
	for bad in [-1,12]:
		_check(Cup.card(bad).is_empty() and Cup.team(bad, 3, true).is_empty(), "越界编号")
	for bad in [-1,0,2,4,5,7]:
		_check(Cup.team(1, bad, false).is_empty(), "非法规模")
	_check(matches == 48, "四十八场正常完赛")
	print("P13_CUP matches=", matches, " families=", families.size(), " relays=", relays.size(),
		" checks=", checks, " errors=", errors)
	quit(0 if errors == 0 else 1)


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error("P13_CUP " + reason)


func _member(u: Dictionary, level: int) -> void:
	families[u.id] = true
	relays[u.relay] = true
	var stage := int(level >= 10) if Forms.count_for(u.id) == 2 else int(level >= 10) + int(level >= 20)
	_check(u.id in Species.WILD and u.level == level and u.stage == stage, "等级和形态 " + u.id)
	_check(u.name == Forms.title(u.id, stage) and u.art == Forms.art(u.id, stage), "名称和素材 " + u.id)
	_check(u.hp == u.max_hp and Growth.free_points(u) == 0 and u["trait"].name in Growth.TRAITS, "培养 " + u.id)
	_check(Growth.valid_moves(u, u.moves) and Growth.SIGNATURE_INDEX in u.moves, "专属配招 " + u.id)
	_check(u.relay in Relay.pool(u.id) and Relay.info(u.relay).cost == 2, "接力 " + u.id)
	if u.id in ["ex05","ex17","ex19","ex20","ex28","ex35"]:
		_check(0 in u.moves, "专属需要撞击 " + u.id)
	if u.id in ["ex12","ex18","ex21"]:
		_check(2 in u.moves, "专属需要防御 " + u.id)


func _fight(foes: Array, challengers: Array) -> void:
	var d := Duel.new()
	var initial := [foes,challengers].duplicate(true)
	_check(d.start_trainer(challengers, foes), "可开战")
	for tick in 2400:
		if not d.outcome.is_empty(): break
		var side := d.tick()
		if side < 0: continue
		var pick := -1
		if side == 1:
			pick = d.choose_ai()
		else:
			var options := d.options(0)
			for i in 4:
				if not options[i].enabled: continue
				if pick < 0 or options[i].get("damage",0) > options[pick].get("damage",0): pick = i
		if pick < 0 or d.resolve(side,pick).is_empty():
			_check(false, "无有效行动 " + foes[0].id)
			return
	_check([foes,challengers] == initial, "对战不改原队")
	_check(d.outcome in ["won","lost"], "未决出胜负 " + foes[0].id)
	if not d.outcome.is_empty(): matches += 1
