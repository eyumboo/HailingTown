extends RefCounted
## 一次报名锁定一个参赛顺序。赛场槽位与旅行队伍槽位一一对应。
const Rivals = preload("res://battle/cup_teams.gd")
const Growth = preload("res://battle/growth.gd")
const Forms = preload("res://core/forms.gd")
const TIERS := ["青铜","白银","黄金","大师"]
const RANGES := ["5 – 7","8 – 10","11 – 14","15 – 20"]
const COINS := [60,90,120,160]
const XP := [40,56,72,96]
const COUNT := 12
var entry := -1
var practice := false
var slots:Array = []
var lineup:Array = []
var opponents:Array = []
var bag:Dictionary = {}
var result := ""
var first_win:=false


static func cleared(t,index:int) -> bool:
	return t.marks.has("cup_win_"+str(index))


static func next_match(t) -> int:
	for i in COUNT:
		if not cleared(t,i): return i
	return COUNT


static func eligible(t,index:int,free:bool) -> bool:
	return index>=0 and index<COUNT and (free or index<=next_match(t))


static func player(source:Dictionary,free:bool) -> Dictionary:
	var unit:=source.duplicate(true)
	Growth.ensure(unit)
	if free:
		var newcomer:bool=unit.level<Growth.SIGNATURE_LEVEL
		Growth.award(unit,100000)
		unit.stage=Forms.count_for(unit.id)-1
		Growth.ensure(unit)
		# 还没有机会配上专属技的伙伴，在临时副本上体验这一招。
		if newcomer:
			for i in [3,2,1,0]:
				if Growth.equip(unit,i,Growth.SIGNATURE_INDEX): break
	unit.hp=unit.max_hp
	return unit


func register(t,index:int,order:Array,free:bool) -> bool:
	if entry>=0 or order.size() not in [3,6] or not eligible(t,index,free): return false
	var team:=[]
	var seen:={}
	for i in order:
		if not i is int or i<0 or i>=t.party.size() or seen.has(i): return false
		seen[i]=true
		team.append(player(t.party[i],free))
	var foes:=Rivals.team(index,order.size(),free)
	if foes.size()!=order.size(): return false
	entry=index
	slots=order.duplicate()
	practice=free
	lineup=team
	opponents=foes
	bag={"potion":2,"revive":1} if free else t.bag.duplicate()
	return true


func _valid(t,s:Dictionary) -> bool:
	if entry<0 or not result.is_empty() or not s.get("trainer",false): return false
	if s.get("outcome") not in ["won","lost"] or s.get("teams",[]).size()!=2: return false
	var won:bool=s.outcome=="won"
	if s.get("winner")!=(0 if won else 1): return false
	for side in 2:
		var team:Array=s.teams[side]
		if team.size()!=slots.size(): return false
		var expected:Array=lineup if side==0 else opponents
		var living:=false
		for i in team.size():
			if team[i].id!=expected[i].id or team[i].level!=expected[i].level: return false
			if side==0 and (slots[i]>=t.party.size() or team[i].id!=t.party[slots[i]].id): return false
			if team[i].hp>0: living=true
		if living!=(won==(side==0)): return false
	for i in s.get("used",[]):
		if not i is int or i<0 or i>=slots.size(): return false
	return true


func settle(t,state:Dictionary) -> Dictionary:
	if not _valid(t,state): return {}
	result=state.outcome
	var won:=result=="won"
	var card:=Rivals.card(entry)
	var report:={"summary":card.win if won else card.lose, "reward":"", "xp":"","unlock":""}
	if practice:
		report.reward="自由赛结束  ·  伙伴与背包已还原"
		report.xp="模拟对战不计经验和闯关成绩"
		return report
	for key in preload("supplies.gd").BATTLE:
		if key in t.bag and key in bag: t.bag[key]=mini(t.bag[key],bag[key])
	t.last_report=""
	t.unlock_report=""
	if won:
		var used:=[]
		for i in state.get("used",[0]): used.append(slots[i])
		t._grant({"used":used},XP[entry/3])
		report.xp=t.last_report
		report.unlock=t.unlock_report
		# 首胜由两种规模共享，胜场印记分别保留。复赛补助只发给完成过该规模的队伍。
		var mark:="cup_%d_%d"%[slots.size(),entry]
		var repeat:bool=t.marks.has(mark)
		t.marks[mark]=true
		if not cleared(t,entry):
			first_win=true
			var amount:int=COINS[entry/3]
			t.marks["cup_win_"+str(entry)]=true
			if t.grant(amount):
				report.reward="首胜  +%d 金币"%amount
			if entry%3==2: report.reward+="   ·   获得"+TIERS[entry/3]+"铃章"
			else: report.reward+="   ·   下一位对手已解锁"
		elif repeat and t.grant(12+entry/3*6):
			report.reward="复赛获胜   +%d 金币"%(12+entry/3*6)
		else: report.reward="复赛获胜  ·  已记录赛制成绩"
	else:
		report.reward="队伍已恢复  ·  可回到报名台调整战术"
	for u in t.party: u.hp=u.max_hp
	return report
