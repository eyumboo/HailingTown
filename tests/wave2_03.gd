extends SceneTree
## 0.1.7 只用真实试战接口，按游戏键位复现。不会写入验收标记或冒险存档。

const Showcase = preload("res://battle/showcase.gd")
const Duel = preload("res://battle/duel.gd")
const Runner = preload("res://battle/runner.gd")
# 展厅一基编号、暂名、属性、专属招式、触发组合。
const CASES := {
	1: ["抱烬小熊猫", "火", "炉尾护果", "4433"],
	2: ["爆籽榴蜥", "火", "榴鳞连爆", "24"],
	3: ["汽鸣鲀", "火", "沸腹汽柱", "334"],
	4: ["蜕焰龙蝉", "火", "蜕翼龙焰", "44"],
	5: ["砧牙锻豚", "火", "砧牙淬锋", "41"],
	6: ["汐弦鹦螺", "水", "潮弦珠泡", "44"],
	7: ["弹潮飞鱼", "水", "弹尾越浪", "434"],
	8: ["鼓礁蛸", "水", "双腕礁鼓", "44"],
	9: ["钩渊鳗", "水", "沉锚反钩", "4434"],
	12: ["苗圃貘", "木", "莲蓬育苗", "4333"],
	13: ["根笼鳄", "木", "支根合笼", "44"],
	14: ["刺果哨獴", "木", "苍耳伏刺", "44"],
	15: ["绵梦睡鼠", "木", "合欢垂梦", "44"],
	16: ["三旋雷燕", "雷", "三旋针雷", "434"],
	17: ["疾电跳鼠", "雷", "疾蹬放电", "14"],
	19: ["雷闩招潮蟹", "雷", "雷闩开合", "44"],
	20: ["磁吻食蚁兽", "雷", "磁舌回卷", "414"],
	21: ["霜矢射水鱼", "冰", "环瞳冰矢", "34"],
	22: ["冰心雏企鹅", "冰", "雪莲破卵", "1114"],
	23: ["雪扉麝牛", "冰", "合角雪门", "4111"],
	24: ["寒梭蛛", "冰", "六棱霜茧", "412"],
	25: ["滚绒海豹", "冰", "卷绒雪球", "1114"],
	26: ["折锋竹螳", "风", "折竹扇刃", "44"],
	27: ["托风伞蝠", "风", "蒲绒托风", "434"],
	28: ["拼羽琴鸟", "风", "榫羽合锋", "124"],
	29: ["回岚貂", "风", "回岚归影", "44"],
	30: ["巡羽蜻", "风", "测风掠袭", "434"],
	31: ["织岩鲤", "土", "梭鳞石浪", "4434"],
	32: ["崩岳蜗", "土", "山壳坠锤", "4"],
	33: ["棘轮犰狳", "土", "棘轮弹甲", "14"],
	34: ["听砂星鼹", "土", "音叉伏砂", "44"],
	35: ["阵塔蚁后", "土", "沙模列阵", "441"],
	36: ["分虹翠鸟", "光", "棱喙聚光", "434"],
	37: ["日冕鬣蜥", "光", "日盘蓄照", "44"],
	38: ["星露海龙", "光", "星花滴露", "1433"],
	39: ["寻隙罗盘甲", "光", "罗盘隙跃", "42"],
	40: ["游铃鲸", "光", "三铃洄歌", "444"],
	41: ["剪影狸", "暗", "月剪扑影", "1434"],
	42: ["夜幕眼蛾", "暗", "假眼垂幕", "443"],
	43: ["引灯笼鱼", "暗", "幽灯收链", "44"],
	46: ["四拍啄木鸟", "无", "槌冠四拍", "1114"],
	47: ["环轨龙猫", "无", "环珠离心", "3334"],
	48: ["逆砂海马", "无", "逆砂回流", "44"],
	49: ["穿隙蜂鸟", "无", "针吻穿隙", "134"],
	50: ["满穗仓鼠", "无", "满颊穗压", "1134"],
}

var checks := 0
var failures := 0
var current := 0


func _initialize() -> void:
	if not _catalog(): _check(false, "图册核对未执行完毕")
	var runner := Runner.new()
	for n in CASES:
		current = n
		var route: String = CASES[n][3]
		var history := _play(n, route)
		if history.size() != route.length():
			_check(false, "组合未走完 " + route)
		elif not _effect(n, history):
			_check(false, "未触发预期机制 " + route)
		if not _repeat(runner, n): _check(false, "整场试战或切换失败")
	print("WAVE2_03 samples=", CASES.size(), " checks=", checks, " failures=", failures)
	quit(0 if failures == 0 else 1)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ex%02d " % current, label)


func _catalog() -> bool:
	var rows := Showcase.entries()
	var names := {}
	var skills := {}
	var ids := []
	_check(rows.size() == 50 and Showcase.LIST.size() == 50 and Showcase.EFFECTS.size() == 50, "格数")
	for i in 50:
		current = i + 1
		var entry: Dictionary = rows[i]
		var row: Array = Showcase.LIST[i]
		_check(entry.id == "ex%02d" % current and row.size() == 6, "编号和六列")
		_check(not names.has(entry.name) and not skills.has(entry.skill), "唯一名字与专属招式")
		names[entry.name] = true
		skills[entry.skill] = true
		_check(entry.featured == CASES.has(current) and not entry.has("mark"), "本批标志")
		if current not in CASES: continue
		ids.append(entry.id)
		_check([entry.name, entry.element, entry.skill] == CASES[current].slice(0, 3), "图册映射")
		_check(entry.effect == Showcase.EFFECTS[entry.skill] and entry.effect.length() <= 42, "说明")
		_check(entry.name.length() <= 5 and entry.skill.length() <= 5 and entry.lore.length() <= 52, "短文案")
	_check(ids == Showcase.WAVE2 and ids.size() == 45, "续稿顺序")
	_check(Showcase.FEATURED == ["ex18","ex11","ex10","ex44","ex45"], "首批顺序")
	return true


func _play(n: int, keys: String) -> Array:
	var d := Duel.new()
	d.start_trial(Showcase.sample(n - 1))
	var history := []
	for key in keys:
		var enemy := []
		for step in 40:
			var side := d.tick()
			if side == 0: break
			if side != 1: continue
			var action := d.choose_ai()
			if action < 0: return history
			var preview: Dictionary = d.options(1)[action]
			var prior := d.snapshot()
			if prior.teams[1][0].has("seal"):
				var blocked := 3 if prior.teams[1][0].seal == "night" else 0
				_check(d.resolve(1, blocked).is_empty() and d.snapshot() == prior, "封招不可绕过")
			var event := d.resolve(1, action)
			if event.is_empty(): return history
			var damage: int = prior.teams[0][0].hp - d.snapshot().teams[0][0].hp
			_check(preview.enabled and preview.get("damage", 0) == damage and event.damage == damage, "敌方实伤")
			enemy.append(event)
		var before := d.snapshot()
		if before.ready != 0: return history
		var index := int(key) - 1
		var menu := d.options(0)
		var move: Dictionary = menu[index]
		if history.is_empty(): _check(menu[3].cost == 3 and menu[3].enabled, "首回合可试")
		_check(d.tick() == 0 and d.options(0) == menu and before == d.snapshot(), "预览不耗状态")
		for slot in menu.size():
			if not menu[slot].enabled:
				_check(d.resolve(0, slot).is_empty() and before == d.snapshot(), "拒绝操作不消耗")
		if not move.enabled: return history
		var result := d.resolve(0, index)
		if result.is_empty(): return history
		var state := d.snapshot()
		var hp: int = before.teams[1][0].hp - state.teams[1][0].hp
		var hero: Dictionary = before.teams[0][0]
		var after: Dictionary = state.teams[0][0]
		_check(move.get("damage", 0) == hp and result.damage == hp, "预估与实际扣血")
		_check(after.ep == hero.ep - move.cost and after.hp - hero.hp == move.bonus.get("heal", 0), "消耗与恢复")
		_check(after.actions == hero.actions + 1 and after.casts == hero.casts + int(index == 3), "计数")
		if index == 3:
			_check(move.description.contains(move.bonus.cue) and move.description.contains(str(hp)), "预览")
			_check(result.name == CASES[n][2] and result.text.contains(result.name) and result.text.contains(move.bonus.cue), "战报")
		history.append({"b":move.bonus, "hp":hp, "hero":hero, "after":after, "foe":before.teams[1][0],
			"bar":before.bars[1], "menu":menu, "enemy":enemy, "next":d.options(0), "event":result})
	return history


func _repeat(r: Runner, n: int) -> bool:
	var sample := Showcase.sample(n - 1)
	r.start_trial(sample)
	var initial := r.snapshot()
	_check(initial.trial and not initial.wild and not initial.boss and initial.turns == 0, "切换")
	var casts := 0
	for step in 120:
		if r.phase == "result": break
		if r.phase != "choice":
			r.advance(4.0)
			continue
		var menu := r.options()
		var index := 3 if menu[3].enabled else 0
		if index == 3: casts += 1
		if not r.submit(index) or r.event.damage != menu[index].damage: return false
		if index == 3:
			_check(r.event.get("trial_number") == n and r.event.get("trial_hits") == menu[index].bonus.get("hits", 1), "演出编号和段数")
		else:
			_check(not r.event.has("trial_number"), "普通招式不触发专属演出")
	var end := r.snapshot()
	_check(r.phase == "result" and casts >= 1 and end.outcome == "won", "常规进攻可胜 " + str(end.outcome))
	r.set_paused(true)
	r.start_trial(sample)
	_check(r.snapshot() == initial and not r.paused and r.event.is_empty() and sample == Showcase.sample(n - 1), "再战清空")
	return true


func _effect(n: int, path: Array) -> bool:
	var a: Dictionary = path.front()
	var z: Dictionary = path.back()
	var b: Dictionary = z.b
	match n:
		1:
			return a.after.guard and path[1].b.heal > 0 and path[1].after.ward == 10 and z.after.ward == 0
		2:
			return not a.menu[3].bonus.ignore_guard and b.ignore_guard and b.power == 33
		3:
			return path[1].after.heat == 2 and b.ignore_guard and b.power == 38 and z.after.heat == 0
		4:
			return a.b.physical and a.after.guard and not b.physical and b.power == a.b.power + 10
		5:
			return z.event.element == "火" and b.pierce and b.power == 32 and z.next[0].element == "无"
		6:
			return a.after.ward == roundi(a.hp * 0.5) and z.hero.ward == 0 and b.heal == roundi(z.hp * 0.5)
		7:
			return path[1].enemy[0].damage == 0 and not z.hero.has("evade") and b.power == a.b.power + 11
		8:
			return a.b.extra == 0 and b.extra == floori(a.hp * 0.5) and z.hp == a.hp + b.extra
		9:
			return not a.b.has("fixed") and z.foe.hp <= 50 and z.hp == z.foe.hp and z.event.ko
		12:
			return a.after.buds == 2 and path[1].b.heal > 0 and path[2].after.buds == 0 and not b.has("heal")
		13:
			return a.b.seal == "roots" and z.enemy[0].kind == "guard" and b.pierce and z.foe.guard
		14:
			return a.b.extra == 0 and b.extra == 18 and z.hp == a.hp + 18 and z.after.trap
		15:
			return z.enemy[0].damage == 10 and b.heal == 8 and z.after.drowsy
		16:
			return a.b.hits == 1 and b.hits == 3 and z.foe.guard and z.hp == 3 * 14
		17:
			return a.menu[3].bonus.extra == 0 and b.extra == (z.hero.speed - z.foe.speed) * 4 and b.extra > 0
		19:
			return a.after.guard and a.b.physical and not b.physical and b.ignore_guard
		20:
			return path[1].b.extra == 14 and z.foe.guard and z.after.guard and b.ignore_guard
		21:
			return not a.menu[3].bonus.has("fixed") and b.fixed == 55 and z.hp == 55
		22:
			return not a.menu[3].bonus.hatch and z.after.hatched and z.after.guard and b.heal == 48 and not z.next[3].bonus.hatch
		23:
			return a.after.layers == 2 and path[1].hero.layers == 1 and path[2].hero.layers == 0 and z.enemy[0].damage > path[1].enemy[0].damage
		24:
			return a.after.ice == 2 and path[1].b.extra == 12 and b.extra == 12 and z.after.ice == 0
		25:
			var reset := _play(n, "113")
			return b.power == 49 and z.after.rolls == 3 and reset.back().next[3].bonus.power == 22
		26:
			return a.b.half_armor and not a.after.guard and z.after.guard and not b.half_armor
		27:
			return a.after.guard and b.heal == mini(z.hero.speed, z.hero.max_hp - z.hero.hp) and b.heal > 0 and not b.shield
		28:
			return not a.menu[3].bonus.physical and path[1].after.pieces == 3 and b.physical and b.ignore_guard and b.power == 36
		29:
			return a.after.anchor == a.hero.hp and b.heal > 0 and z.after.hp == a.hero.hp and not z.after.has("anchor")
		30:
			return a.bar > 50 and a.b.extra == 14 and z.bar <= 50 and z.after.guard
		31:
			# P5 木克土。翠枝突刺按 1.5 倍结算，再减一层岩甲的 5 点。
			var strike: Dictionary = path[1].enemy[0]
			return a.after.rock == 1 and path[1].after.rock == 2 and z.after.rock == 3 and strike.multiplier == 1.5 and strike.damage == 54
		32:
			return b.use_defense and z.event.multiplier == 0.75 and z.hp == 27 and z.after.guard
		33:
			return a.menu[3].bonus.extra == 0 and b.extra > 0 and b.extra == floori(z.enemy[0].damage / 2.0) and not z.after.has("last_hit")
		34:
			return a.foe.ep > 2 and not a.b.ignore_guard and z.foe.ep <= 2 and b.ignore_guard and b.power == 23 + (5 - z.foe.ep) * 5
		35:
			var full := _play(n, "4441")
			return path[1].after.squads == 2 and b.extra == 18 and z.after.squads == 1 and full.size() == 4 and full.back().b.extra == 27
		36:
			return a.b.hits == 3 and a.hp == 45 and b.pierce and z.foe.guard
		37:
			return a.after.guard and z.enemy[0].damage == b.extra and b.extra > 0 and not z.after.has("sunlight")
		38:
			return path[1].b.heal == 10 and path[2].b.heal == 10 and z.b.heal == 10 and z.after.dew == 0
		39:
			return a.after.gate and b.cost == 0 and b.pierce and z.next[1].cost == 2 and not z.after.has("gate")
		40:
			return a.after.guard and path[1].b.heal > 0 and b.power == 47 and z.next[3].bonus.shield
		41:
			return path[1].b.extra == a.hp and path[1].b.extra > 0 and b.extra == 0
		42:
			return path[1].enemy[0].kind == "attack" and z.enemy[0].kind == "attack" and z.enemy[0].name == "飞叶斩" and not z.foe.has("seal")
		43:
			return a.foe.ep < 3 and a.b.heal == 6 * a.foe.ep and z.foe.ep >= 3 and z.after.guard and b.heal > 0
		46:
			return a.menu[3].bonus.power == 19 and b.power == 57 and b.ignore_guard and z.event.ko
		47:
			var defense := _play(n, "4")
			return defense.front().after.guard and not b.shield and b.ignore_guard and b.heal == roundi(z.hp / 3.0)
		48:
			return a.b.heal == 0 and b.heal == z.enemy[0].damage and z.after.hp == a.hero.hp and z.next[3].bonus.heal == 0
		49:
			return a.menu[3].bonus.half_armor and z.foe.guard and z.hp == 45
		50:
			return path[2].after.grain == 3 and b.power == 47 and b.heal == 18 and z.after.grain == 0
	return false
