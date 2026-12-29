extends RefCounted
## 第一世界的可选同步挑战。由入口按当前存档解锁，仅在战斗初始化结束、首个计时步之前调用。
const Runner = preload("../battle/runner.gd")
const Duel = preload("../battle/duel.gd")
const Growth = preload("../battle/growth.gd")
const Beetle = preload("../battle/beetle.gd")
const BOSSES := ["beacon", "warden", "reactor", "beetle", "medusa"]
# 普通寄居蟹原始面板没有 level，采用防波堤挑战说明中的推荐等级。
const BEACON_LEVEL := 5


static func unlocked(marks: Dictionary) -> bool:
	return marks.get("bay_boss", false) == true or marks.get("bay_portal", false) == true


## 返回实际提升后的首领等级。开关关闭、已开始战斗、无需上调、其他玩法均返回 0。
static func apply(runner: Runner, enabled: bool) -> int:
	if not enabled or runner == null: return 0
	var duel := runner._duel as Duel
	if not duel or (not duel._boss and not duel._warden) or duel._dive: return 0
	if duel._winner != -1 or duel._turns != 0 or duel._battle.state().ticks != 0: return 0
	# Duel 中敌方槽位和首领本体引用同一份临时数据。只读玩家队伍，不碰旅行档。
	var enemy: Dictionary = duel._teams[1][0]
	if enemy.id not in BOSSES: return 0
	if enemy.has("sync_level"): return enemy.sync_level
	var base: int = enemy.get("level", BEACON_LEVEL)
	var level := base
	for unit: Dictionary in duel._teams[0]:
		if unit.hp > 0:
			level = maxi(level, mini(Growth.MAX_LEVEL, unit.level))
	if level <= base: return 0

	var gap := level - base
	var hp_gain := gap * (55 if duel._hard else 45)
	var power_gain := gap * (5 if duel._hard else 4)
	var ratio := 1.0 + float(hp_gain) / float(enemy.max_hp)
	enemy.sync_level = level
	enemy.level = level
	enemy.max_hp += hp_gain
	enemy.hp = enemy.max_hp
	enemy.stats[0] = enemy.max_hp
	enemy.stats[1] += power_gain
	enemy.stats[3] += power_gain

	# 巨龟只有本体。其余首领在部位结算后回写本体血量，须同步两边的分母。
	if duel._boss:
		for part: Dictionary in duel._boss.parts:
			part.hp = roundi(part.hp * ratio)
			part.max_hp = roundi(part.max_hp * ratio)
	# 断角仍按原值削甲，磁甲取本体增幅的一半，保留断电只带 35% 磁甲的收益。
	var beetle := duel._boss as Beetle
	if beetle:
		beetle.max_armor = roundi(beetle.max_armor * (1.0 + ratio) * 0.5)
		beetle.armor = roundi(beetle.max_armor * 0.35) if beetle.weakened else beetle.max_armor
	return level
