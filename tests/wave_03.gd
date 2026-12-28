extends SceneTree
## 验收厅只读核对。无场景、存档和验收标记写入。

const Showcase = preload("res://battle/showcase.gd")
const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
const EXPECTED := {
	"ex18": ["雷鼓熊蛙", "雷", "蹼掌惊雷"],
	"ex11": ["枫斧犀鸟", "木", "枫喙钩斩"],
	"ex10": ["灯果拳虾", "水", "灯果双拳"],
	"ex44": ["沉钟水母", "暗", "钟链幽牢"],
	"ex45": ["绯花剑鳐", "暗", "绯花回锋"],
}
const GROUPS := ["火", "水", "木", "雷", "冰", "风", "土", "光", "暗", "无"]

var checks := 0
var failures := 0


func _initialize() -> void:
	for test: Callable in [_catalog, _frog, _bird, _shrimp, _jelly, _ray]:
		if test.call() != true:
			printerr("未执行完毕 ", test.get_method())
			failures += 1
	print("WAVE_03 checks=", checks, " failures=", failures)
	quit(0 if failures == 0 else 1)


func _check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ", title)
		failures += 1


func _catalog() -> bool:
	var entries := Showcase.entries()
	_check(entries.size() == 50 and Showcase.FEATURED == EXPECTED.keys(), "50 格与首批顺序")
	var runner := Runner.new()
	for i in 50:
		var id := "ex%02d" % (i + 1)
		var entry: Dictionary = entries[i]
		var sample := Showcase.sample(i)
		_check(entry.id == id and sample.id == id and entry.element == GROUPS[floori(i / 5.0)], id + " 编号与属性")
		_check(entry.featured is bool and entry.featured == (not EXPECTED.has(id)) and not entry.has("mark"), id + " 仅标续稿")
		_check(entry.name == sample.name and entry.skill == sample.trial_moves[3].name and entry.skill == sample.motif, id + " 试战映射")
		_check(not entry.theme.is_empty() and not entry.lore.is_empty() and not entry.effect.is_empty(), id + " 文案")
		_check(sample.stats[0] == sample.hp and sample.stats[5] == sample.speed, id + " 六维")
		if EXPECTED.has(id):
			_check([entry.name, entry.element, entry.skill] == EXPECTED[id], id + " 角色配对")
		runner.start_trial(sample)
		var fresh := runner.snapshot()
		for step in 75:
			if runner.phase == "result": break
			if runner.phase != "choice":
				runner.advance(3.0)
				continue
			var menu := runner.options()
			var first: bool = runner.snapshot().teams[0][0].actions == 0
			if first:
				_check(menu[3].enabled and menu[3].name == entry.skill, id + " 第一次行动可用专属招式")
			var index := 3 if menu[3].enabled else 0
			var ok := runner.submit(index)
			_check(ok and runner.event.damage == menu[index].damage, id + " 实际伤害与预估一致")
			if not ok: return false
			if not EXPECTED.has(id): break
		if EXPECTED.has(id):
			var end := runner.snapshot()
			_check(runner.phase == "result" and end.outcome == "won" and end.teams[0][0].casts >= 2, id + " 可多次出招并取胜")
			if id == "ex11":
				_check(end.teams[0][0].actions >= 5 and runner.event.name == entry.skill, "自然进攻也能见到满五羽")
			print(id, " ", entry.skill, " casts=", end.teams[0][0].casts, " result=", end.outcome)
			runner.start_trial(sample)
			_check(runner.snapshot() == fresh and sample == Showcase.sample(i), id + " 再战无残留")
	return true


func _next(d: Duel) -> int:
	for step in 16:
		var ready := d.tick()
		if ready >= 0: return ready
	return -1


func _player(d: Duel) -> bool:
	for i in 3:
		var side := _next(d)
		if side == 0: return true
		if side != 1 or d.resolve(1, d.choose_ai()).is_empty(): return false
	return false


func _cast(d: Duel, index := 3) -> Dictionary:
	var before := d.snapshot()
	var choice: Dictionary = d.options(0)[index]
	_check(d.options(0)[index] == choice and d.snapshot() == before, "反复预览不结算")
	var event := d.resolve(0, index)
	var after := d.snapshot()
	_check(not event.is_empty() and after.teams[0][0].ep == before.teams[0][0].ep - choice.cost, "只扣一次 EP")
	if index == 3:
		_check(choice.description.contains(choice.bonus.cue) and choice.description.ends_with(str(event.damage)), "说明含状态及伤害")
		_check(choice.damage == event.damage and event.damage == before.teams[1][0].hp - after.teams[1][0].hp, "实际扣血")
	return event


func _frog() -> bool:
	var d := Duel.new()
	d.start_trial(Showcase.sample(17))
	_check(_player(d) and d.options(0)[3].bonus.power == 30, "拍水基础威力")
	_cast(d, 2)
	_check(_player(d) and not d.snapshot().teams[0][0].guard, "受击后护身解除")
	_check(d.options(0)[3].bonus.power == 54, "鼓囊仍有蓄雷")
	_cast(d, 2)
	_check(_player(d) and d.options(0)[3].bonus.power == 54, "反复防御不叠加")
	_cast(d)
	_check(d.options(0)[3].bonus.power == 30, "放雷一次后复位")
	return true


func _bird() -> bool:
	var d := Duel.new()
	d.start_trial(Showcase.sample(10))
	for n in range(1, 6):
		if not _player(d): return false
		var bonus: Dictionary = d.options(0)[3].bonus
		_check(bonus.power == 19 + n * 4 and bonus.pierce == (n == 5), "枫尾转红 %d" % n)
		if n < 5: _cast(d, 2)
	_check(d.snapshot().teams[1][0].guard, "芽冠鹿有防御姿态")
	_check(_cast(d).damage == 66, "五羽钩斩穿透姿态及一半物防")
	_check(d.options(0)[3].bonus.power == 39, "五羽封顶")
	return true


func _shrimp() -> bool:
	var d := Duel.new()
	d.start_trial(Showcase.sample(9))
	_check(_player(d) and _cast(d).damage == 23 and d.snapshot().teams[0][0].guard, "轻拳附带防御")
	_check(_player(d) and d.snapshot().teams[0][0].hp == 105, "轻拳后抵挡一半伤害")
	_check(_cast(d).damage == 47 and not d.snapshot().teams[0][0].guard, "重拳双倍威力")
	if not _player(d): return false
	var before := d.snapshot()
	_check(d.resolve(0, 3).is_empty() and d.snapshot() == before, "EP 不足不改变轻重顺序")
	_cast(d, 2)
	_check(_player(d) and d.options(0)[3].bonus.cue == "轻拳", "其他招式不改变交替")
	return true


func _jelly() -> bool:
	var d := Duel.new()
	d.start_trial(Showcase.sample(43))
	if not _player(d): return false
	_cast(d)
	_check(_next(d) == 1 and d.choose_ai() == 0, "钟链覆盖电脑防御选择")
	var moves := d.options(1)
	_check(moves[0].enabled and moves[0].name == "撞击" and moves.slice(1).all(func(m):return not m.enabled), "只允许撞击")
	var bound := d.snapshot()
	_check(d.resolve(1, 2).is_empty() and d.snapshot() == bound, "非法选择不解除束缚")
	_check(d.resolve(1, 0).name == "撞击" and _player(d), "受限行动已执行")
	_cast(d, 2)
	_check(_next(d) == 1 and d.choose_ai() == 3 and d.options(1)[3].enabled, "下一次电脑行动正常")
	return true


func _ray() -> bool:
	var d := Duel.new()
	d.start_trial(Showcase.sample(44))
	_check(_player(d) and d.options(0)[3].bonus.heal == 0, "满生命不溢出")
	_cast(d)
	if not _player(d): return false
	_cast(d, 2)
	_check(_player(d) and d.snapshot().teams[1][0].guard, "剑吻面对防御姿态")
	var unit: Dictionary = d.snapshot().teams[0][0]
	_check(unit.max_hp - unit.hp == 41 and d.options(0)[3].bonus.heal == 21, "预估修复缺损一半向上取整")
	var hit := _cast(d)
	_check(hit.damage == 46 and hit.text.contains("回复 21 HP") and d.snapshot().teams[0][0].hp == unit.hp + 21, "剑吻穿防和修鳍结算")
	return true
