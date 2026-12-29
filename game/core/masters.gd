extends RefCounted
## 重逢的航线 · 大师赛。报名、首胜和赛绩独立于海铃杯与旅行队伍。
const Cup := preload("cup.gd")
const Species := preload("res://battle/species.gd")
const Relay := preload("res://battle/relay.gd")
const Gear := preload("gear.gd")
const Growth := Cup.Growth
const Forms := Cup.Forms
const GROUPS := ["属性限定","幼年组","逆境赛","接力赛","全明星邀请"]
const IDS := ["surf","twilight","first","nest","ebb","outnumbered","baton","chain","harbors","stars"]
const COUNT := 10
const LOCK := "重启苍穹神殿的回风祭坛后，即可报名全部十场。"
const DATA := [
	{"name":"浪尖灭火队","rival":4,"venue":1,"level":32,"type":"水",
	"rule":"只派水属性伙伴。留一只对付压轴的雷系。","line":"炉火正旺，最后一道淬火交给你了。",
	"foes":["ex02","sky09","ex20"],"equipment":["pin","plate","coil"],
	"loans":["ex10","sky04","ray"],"bag":{"potion":2},"coins":180,"prize":"pin"},
	{"name":"明暗两岸","rival":5,"venue":2,"level":36,"type":"光暗",
	"rule":"只派光、暗属性。两系可混编，也可单系。","line":"灯塔的两面，一面迎光，一面守夜。",
	"foes":["ex41","sky16","sky18"],"equipment":["boots","vest","prism"],
	"loans":["sky15","ex45","ex40"],"bag":{"cleanse":1},"coins":220,"prize":"veil"},
	{"name":"第一趟投递","rival":0,"venue":0,"level":4,
	"rule":"双方退回初形，卸下装备，只用 4 级内招式。","line":"小个子也能穿过风口，试试短跑！",
	"foes":["ex47","bay06","sky11"],"equipment":["","",""],
	"loans":["ex17","crag","sky14"],"bag":{},"coins":150,"prize":"glove"},
	{"name":"育苗温室","rival":2,"venue":0,"level":9,
	"rule":"初形无装备，可用专属技。防住木系的续航。","line":"看清每一片新叶，别低估刚发芽的力量。",
	"foes":["sky05","ex27","bay03"],"equipment":["","",""],
	"loans":["sky01","ex25","ex30"],"bag":{"potion":1},"coins":180,"prize":"vest"},
	{"name":"退潮倒计时","rival":9,"venue":2,"level":36,"hp":70,
	"rule":"全队以 70% 生命开场，场内没有药品补给。","line":"潮水还在退。让每一次出手都有分量。",
	"foes":["ex46","ex24","bay09"],"equipment":["quill","coil","fang"],
	"loans":["sky16","ex18","ex11"],"bag":{},"coins":250,"prize":"watch"},
	{"name":"少一双桨","rival":1,"venue":1,"level":40,"size":3,
	"rule":"三对四。何时用掉唯一的复活药，由你决定。","line":"有时只剩三个人，也得守住四道闸门。",
	"foes":["crag","sky07","ex31","sky19"],"equipment":["scale","pin","plate","vest"],
	"loans":["sky05","ex10","sky10"],"bag":{"revive":1},"coins":300,"prize":"ballast"},
	{"name":"逆流传棒","rival":3,"venue":2,"level":32,"relay":1,
	"rule":"取胜且至少接力 1 次。全员借用线圈护符。","line":"海底没有口令，换气时把节奏传给下一个。",
	"foes":["ex08","sky04","ex25"],"equipment":["coil","echo","boots"],
	"loans":["sky08","sky06","ex18"],"bag":{"potion":1},"coins":210,"prize":"coil"},
	{"name":"风向交错","rival":10,"venue":1,"level":40,"relay":2,
	"rule":"取胜且两位伙伴各发起接力。全员借用同心扣。","line":"前帆换后帆，记得把风交给下一位。",
	"foes":["ex30","sky12","ex49","ray"],"equipment":["echo","pact","coil","boots"],
	"loans":["sky13","sky08","ex24","ex18"],"bag":{"group":1},"coins":300,"prize":"echo"},
	{"name":"双港联队","rival":7,"venue":1,"level":40,"size":2,"guests":["bay02","sky15"],
	"rule":"自选两位，另两位特邀伙伴固定在第三、四位。","line":"两座港口共用一片海，今晚咱们并肩出航。",
	"foes":["ex44","ex09","sky07","bay05"],"equipment":["prism","sigil","pin","scale"],
	"loans":["sky06","sky10"],"bag":{"tonic":1},"coins":320,"prize":"sigil"},
	{"name":"航线总决赛","rival":11,"venue":2,"level":40,
	"rule":"六对六迎战历代王牌。留意冠军的终极技能。","line":"从栈桥到云端，带着老朋友再比一次吧！",
	"foes":["spark","sky14","ex45","sky06","ex10","sky01"],
	"equipment":["pact","quill","scale","sigil","fury","prism"],
	"loans":["sky09","ex18","sky15","sky03","ex40","sky07"],
	"bag":{"group":1,"revive":1},"coins":460,"prize":"dynamo"},
]

var index := -1
var lineup := []
var opponents := []
var bag := {}
var settled := false
var _owner
var _stamp := ""


static func unlocked(t) -> bool:
	return t.marks.get("sky_altar",false)==true


static func cleared(t, n: int) -> bool:
	return n>=0 and n<COUNT and t.marks.get("master_win_"+IDS[n],false)==true


static func total(t) -> int:
	var result := 0
	for i in COUNT:
		if cleared(t,i): result += 1
	return result


static func next_match(t) -> int:
	for i in COUNT:
		if not cleared(t,i): return i
	return 0


static func card(n: int) -> Dictionary:
	if n<0 or n>=COUNT: return {}
	var out: Dictionary = DATA[n].duplicate(true)
	out.id = IDS[n]
	out.group = GROUPS[n/2]
	out.size = out.get("size",out.foes.size())
	out.guests = out.get("guests",[])
	out.count = out.size + out.guests.size()
	out.coach = Cup.Rivals.card(out.rival)
	out.prize_name = Gear.DATA[out.prize].name
	return out


# V16 只持久化布尔真值。计数器写入置位的位，进位时只清除本场自己的低位。
static func _stem(n: int, win: bool) -> String:
	return "master_"+IDS[n]+("_won_" if win else "_miss_")


static func record(t, n: int, win: bool) -> int:
	if n<0 or n>=COUNT: return 0
	var stem := _stem(n,win)
	var value := 0
	for bit in 31:
		if t.marks.has(stem+str(bit)): value |= 1<<bit
	return value


static func _add_record(t, n: int, win: bool) -> void:
	var stem := _stem(n,win)
	for bit in 31:
		var key := stem+str(bit)
		if t.marks.has(key): continue
		for lower in bit: t.marks.erase(stem+str(lower))
		t.marks[key] = true
		return


static func prize_pending(t, n: int) -> bool:
	return cleared(t,n) and not t.marks.has("master_paid_"+IDS[n])


static func eligible(source: Dictionary, n: int) -> bool:
	if n<0 or n>=COUNT or not Growth.supports(source) or source.id not in Species.WILD: return false
	var allowed: String = DATA[n].get("type","")
	return allowed.is_empty() or Species.DATA[source.id][1] in allowed


static func _moves(u: Dictionary, initial: Array) -> Array[int]:
	# 等级下调时只替补无法使用的招式，留下原来的槽位与唯一免费招。
	var pool := Growth.skills(u)
	var available := []
	for j in pool.size():
		if pool[j].level<=u.level: available.append(j)
	var slots: Array[int] = []
	for m in initial:
		if slots.size()==4: break
		slots.append(m if m in available and m not in slots else -1)
	while slots.size()<4: slots.append(-1)
	for i in 4:
		if slots[i]!=-1: continue
		for m in [8,1,5,0,2,3,4]:
			if m in available and m not in slots:
				slots[i]=m
				break
	if not Growth.valid_moves(u,slots):
		if 0 not in slots: slots[0]=0
	return slots


static func _project(source: Dictionary, n: int, allied: bool) -> Dictionary:
	var rule: Dictionary = DATA[n]
	var u := source.duplicate(true)
	# 即便传入尚未生成培养数据的裸单位，重复预览也不抽取新性格或个体值。
	if not u.has("iv"): u.iv=[1,1,1,1,1,1]
	if not Growth.TRAITS.has(u.get("trait",{}).get("name","")): u["trait"]={"name":"专注"}
	u.element=Species.DATA[u.id][1]
	u.stage=0 if n in [2,3] else Forms.count_for(u.id)-1
	var original_level: int = u.get("level",1)
	u.level=rule.level
	u.xp=0
	if n in [2,3]: u.erase("gear")
	elif allied and n in [6,7]: u.gear="coil" if n==6 else "pact"
	Growth.ensure(u)
	# 低等级赛按原分配比例取整，余数按小数部分补齐，不让满级点数流入幼年组。
	var budget: int = (u.level-1)*Growth.POINTS_PER_LEVEL
	var invested := budget-Growth.free_points(u)
	if invested>budget:
		var remainder := []
		var used := 0
		for j in 6:
			var weighted: int = u.points[j]*budget
			u.points[j]=weighted/invested
			remainder.append(weighted%invested)
			used+=u.points[j]
		for j in budget-used:
			var k := remainder.find(remainder.max())
			u.points[k]+=1
			remainder[k]=-1
	Growth.auto_spend(u)
	Growth.ensure(u)
	u.moves=_moves(u,u.moves)
	if original_level<Growth.SIGNATURE_LEVEL and u.level>=Growth.SIGNATURE_LEVEL and 8 not in u.moves:
		for j in [3,2,1,0]:
			if Growth.equip(u,j,Growth.SIGNATURE_INDEX): break
	u.hp=ceili(u.max_hp*rule.get("hp",100)/100.) if allied else u.max_hp
	return u


static func _entrant(id: String, n: int, allied: bool, gear: String, i: int) -> Dictionary:
	var u := Species.make(id)
	var profile: Array = Growth.PROFILES[id]
	var physical: bool = profile[0]>profile[2]
	var level: int = DATA[n].level
	u.level = level
	u.iv = [2,2,2,2,2,2] if allied or n<8 else [3,3,3,3,3,3]
	u["trait"] = {"name":("强力" if physical else "专注") if i%2==0 else "灵巧"}
	u.gear = gear
	u.relay = Relay.pool(id)[i%Relay.pool(id).size()]
	u.moves = [0 if physical else 4,1,5 if level<25 else 9,8 if level>=5 else 3]
	return _project(u,n,allied)


static func team(n: int) -> Array:
	if n<0 or n>=COUNT: return []
	var rule: Dictionary = DATA[n]
	var rivals := []
	for i in rule.foes.size():
		rivals.append(_entrant(rule.foes[i],n,false,rule.equipment[i],i))
	return rivals


static func guests(n: int) -> Array:
	if n<0 or n>=COUNT: return []
	var invited := []
	for id: String in DATA[n].get("guests",[]):
		invited.append(_entrant(id,n,true,"sigil",invited.size()))
	return invited


static func roster(t, n: int) -> Array:
	if n<0 or n>=COUNT: return []
	var rule: Dictionary = DATA[n]
	var candidates := []
	var taken := {}
	for i in t.party.size():
		var source: Dictionary = t.party[i]
		if not eligible(source,n): continue
		candidates.append({"slot":i,"unit":_project(source,n,true)})
		taken[source.id]=true
	var target: int = rule.get("size",rule.foes.size())
	# 只补当前队伍真正短缺的名额，不会因取消勾选而额外借出。
	for id: String in rule.loans:
		if candidates.size()>=target: break
		if taken.has(id): continue
		candidates.append({"slot":-1,"unit":_entrant(id,n,true,"pin",candidates.size())})
		taken[id]=true
	return candidates


static func reason(t, n: int, available: Array, picks: Array) -> String:
	if not unlocked(t): return LOCK
	if n<0 or n>=COUNT: return "请选择赛程中的一场。"
	if t.party.is_empty(): return "请先携带旅行伙伴。"
	var target: int = DATA[n].get("size",DATA[n].foes.size())
	if picks.size()<target: return "请再选入 %d 位伙伴，按 R 可恢复推荐阵容。"%(target-picks.size())
	if picks.size()>target: return "本场最多自选 %d 位。"%target
	var seen := {}
	for j in picks:
		if not j is int or j<0 or j>=available.size() or seen.has(j): return "报名顺序有误，请重置。"
		seen[j]=true
		var unit: Dictionary = available[j].unit
		if not eligible(unit,n) or not Growth.valid_moves(unit,unit.moves): return "参赛条件已变化，请重选伙伴。"
	return ""


func register(t, n: int, picks: Array) -> bool:
	if index>=0 or not unlocked(t) or n<0 or n>=COUNT: return false
	var available := roster(t,n)
	if not reason(t,n,available,picks).is_empty(): return false
	_owner=t
	index=n
	_stamp=IDS[n]+"_"+str(get_instance_id())
	for j in picks: lineup.append(available[j].unit)
	lineup.append_array(guests(n))
	opponents=team(n)
	for side in 2:
		var group: Array = lineup if side==0 else opponents
		for i in group.size(): group[i].master_ticket=_stamp+"_%d_%d"%[side,i]
	bag=DATA[n].bag.duplicate()
	return true


func _valid(state: Dictionary) -> bool:
	if index<0 or settled or not unlocked(_owner) or state.get("trainer")!=true: return false
	if state.get("outcome") not in ["won","lost"]: return false
	if state.get("vault","")!="" or state.get("dive",false): return false
	var winner := 0 if state.outcome=="won" else 1
	if state.get("winner")!=winner: return false
	if not state.get("teams") is Array or state.teams.size()!=2: return false
	for side in 2:
		var expected: Array = lineup if side==0 else opponents
		var team_now: Variant = state.teams[side]
		if not team_now is Array or team_now.size()!=expected.size(): return false
		var living := false
		for slot in expected.size():
			var u: Variant = team_now[slot]
			if not u is Dictionary: return false
			for key in ["id","level","stage","master_ticket"]:
				if u.get(key)!=expected[slot][key]: return false
			if not u.get("hp") is int or u.hp<0 or u.hp>expected[slot].max_hp: return false
			if u.hp>0: living=true
		if living!=(winner==side): return false
	if not state.get("relay_used") is Array or state.relay_used.size()!=2: return false
	var relays: Variant = state.relay_used[0]
	if not relays is Array or relays.size()!=lineup.size(): return false
	for flag in relays:
		if not flag is bool: return false
	return true


func settle(state: Dictionary) -> Dictionary:
	if not _valid(state): return {}
	settled=true
	var t = _owner
	var info := card(index)
	var passes: int = state.relay_used[0].count(true)
	var target: int = info.get("relay",0)
	var success: bool = state.outcome=="won" and passes>=target
	_add_record(t,index,success)
	var report := {"summary":"","reward":""}
	if not success:
		report.summary = info.coach.lose if state.outcome=="lost" else "对战取胜，接力未达标  ·  %d / %d"%[passes,target]
		report.reward = "未通过  ·  回报名台可直接重试，旅行队伍与背包不变"
		return report
	var first := not cleared(t,index)
	t.marks["master_win_"+info.id]=true
	report.summary = "接力达标  ·  %d / %d  ·  挑战通过"%[passes,target] if target>0 else info.coach.win
	if prize_pending(t,index):
		if t.grant(info.coins,info.prize):
			t.marks["master_paid_"+info.id]=true
			report.reward="首胜  +%d 金币  ·  %s ×1"%[info.coins,info.prize_name]
		else:
			report.reward="首胜已记  ·  金币或装备已满，腾出空间再胜即可补领"
	else:
		report.reward="重赛通过  ·  已更新战绩，首胜奖励已领取"
	if first and total(t)==COUNT: report.summary="十场全部通过  ·  航线大师"
	return report
