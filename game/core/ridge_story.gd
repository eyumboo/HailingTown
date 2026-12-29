extends RefCounted
## 失落的铁轨。交互只写当前旅程，切图、治疗、开战和存盘统一交给外层。
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Forms := preload("res://core/forms.gd")
const Gear := preload("res://core/gear.gd")
const Supplies := preload("res://core/supplies.gd")
const LINE := ["yard","rust","mine","dock","works","hangar"]
const SIDE := {"rust":"loft","dock":"cold"}
const PARENT := {"loft":"rust","cold":"dock"}
const NAMES := {
	"depot":"雾礁岛站", "yard":"废弃货运站", "rust":"锈轨峡谷", "loft":"风鸣栈桥",
	"mine":"赤铜矿场", "dock":"沉船坞", "cold":"霜晶洞窟", "works":"地下维修区", "hangar":"海底轨道机库"
}
const STOPS := {
	"yard":["chief","cargo","nurse"], "rust":["lever","cart","scout"], "loft":["bell","nest"],
	"mine":["foreman","ore","lift"], "dock":["winch","guard"], "cold":["lens","core"],
	"works":["fuse","relay","power","elite"], "hangar":["log","boss","hard"]
}
# 里程表只列必经步骤。支线、宝箱和野外能力不参与解锁下一站。
const STEPS := [
	["yard","chief","问站长，昨夜谁开走了空车"],
	["yard","cargo","查货单，找出空车的去向"],
	["rust","lever","接通道岔，恢复赤铜线"],
	["rust","cart","驾驶矿车穿过三处断轨"],
	["mine","foreman","向矿工打听失踪的铁轨"],
	["mine","lift","搭两座升降台去矿井上层"],
	["dock","winch","平衡绞盘，吊起水下的旧车厢"],
	["dock","guard","通过守卫的放行试炼"],
	["works","fuse","找回配电盘缺失的保险丝"],
	["works","relay","点亮配电盘，接通机库"],
	["works","elite","战胜检修精英，可先切断装甲电源"],
	["hangar","log","查阅最后一班车的行车档案"],
	["hangar","boss","让磁轨天牛停下，击破双角打断冲锋"]
]
const TITLES := {
	"scout":"巡路员 · 阿岑", "guard":"船坞守卫 · 汐桥", "elite":"检修精英 · 铜青",
	"boss":"磁轨天牛", "hard":"磁轨天牛 · 过载"
}
# 所在站、首胜金币、装备、同行经验。
const BATTLES := {
	"scout":["rust",75,"",80], "guard":["dock",95,"",95], "elite":["works",120,"",110],
	"boss":["hangar",210,"dynamo",140], "hard":["hangar",300,"watch",180]
}
const TEAMS := {
	"scout":[["ex30",13,"灵巧",[0,4,5,8]], ["ex34",13,"坚韧",[0,1,5,8]], ["ex17",14,"强力",[0,4,6,8]]],
	"guard":[["ex31",14,"沉稳",[0,4,5,8]], ["ex23",14,"坚韧",[0,1,5,8]],
		["ex38",15,"专注",[0,4,6,8]], ["ex10",15,"强力",[0,5,7,8]]],
	"elite":[["ex19",15,"灵巧",[0,4,5,8]], ["ex05",15,"强力",[0,1,6,8]],
		["ex26",16,"强力",[0,5,7,8]], ["ex36",16,"专注",[0,4,5,8]], ["ex18",16,"专注",[0,1,5,8]]]
}
const BOXES := {
	"yard":{"tonic":2}, "rust":{"revive":2}, "loft":{"net":2,"lure":2},
	"mine":{"crystal":1}, "dock":{"group":2}, "cold":{"crystal":2},
	"works":{"cleanse":3,"tonic":1}, "hangar":{"group":2,"revive":2}
}
# 委托的发现进度来自站点本身。先捡到物件也能交付。
const JOBS := [
	["第七节尾灯","rt_yard_lamp",100,"coil","站长  ·  把灯挂在站台吧。这回，轮到我等它下班。"],
	["风寄的车票","rt_rust_ticket",85,"kite","阿岑  ·  拿我的车票垫窝？下次给小家伙留张月票。"],
	["不会烫手的灯","rt_mine_light",95,"prism","矿工  ·  看，霜花在铜壳里开了。小家伙再也不怕烫了。"],
	["沿线平安","rt_yard_roll",120,"pact","补给员  ·  八枚铅封，八个班组。一个都不少。"]
]
const GAMES := {
	"lever":["ridge_puzzle","接好断轨，让信号沿铁轨抵达出站灯。","道岔复位。矿车可以开了，侧线露出通往风鸣栈桥的暗道。"],
	"cart":["ridge_cart","空车留下三处断轨。看信号，换到完好的轨道。","矿车停稳。车底全是海盐，铁轨正被运往沉船坞。"],
	"lift":["ridge_lift","搭升降台逐层上行，去最右端的矿井出口。","矿井上层到了。水里有一节倒扣的车厢，去沉船坞看看。"],
	"winch":["ridge_puzzle","给三组配重找平，吊起旧车厢。","车厢里压着半张检修令。去找守卫，侧舱还露出一条冰道。"],
	"lens":["ridge_puzzle","转动冰镜，让光照到霜晶。","霜晶亮起来了！冰壁后露出晶核和宝箱。"],
	"relay":["ridge_puzzle","点亮九盏信号灯，恢复机库供电。","检修线通电。可先断开装甲电源，再找检修精英试车。"]
}


static func _key(zone: String, id: String) -> String:
	return "rt_"+zone+"_"+id


static func _step(t) -> Array:
	for row in STEPS:
		if not t.marks.has(_key(row[0],row[1])): return row
	return []


static func _route(t, destination: String, id: String, text: String) -> Array:
	var zone: String = t.zone
	if zone==destination: return [id,text]
	var trunk: String = PARENT.get(destination,destination)
	if trunk==zone: return ["extra","从暗道进入"+NAMES[destination]]
	var i := LINE.find(zone)
	if i<0: return ["","从雾礁岛站前往锈潮群山"]
	var ahead := LINE.find(trunk)>i
	var next: String = LINE[i+(1 if ahead else -1)]
	if next!=trunk: return ["next" if ahead else "back","经"+NAMES[next]+"前往"+NAMES[destination]]
	return ["next" if ahead else "back",("前往" if ahead else "返回")+NAMES[next]+"，"+text]


static func _guide(t) -> Array:
	var z: String = t.zone
	var m: Dictionary = t.marks
	if z=="loft":
		if not m.has("rt_loft_bell"): return ["bell","风铃里夹着纸屑，轻敲一下"]
		if not m.has("rt_loft_nest"): return ["nest","顺着铃声去巢穴取回车票"]
		if not m.has("rt_loft_box"): return ["box","栈桥尽头还有一只补给箱"]
		return ["back","返回锈轨峡谷，找巡路员"]
	if z=="cold":
		if not m.has("rt_cold_lens"): return ["lens","转动折射镜，照开霜晶暗室"]
		if not m.has("rt_cold_core"): return ["core","取一片冰晶，带给赤铜矿工"]
		if not m.has("rt_cold_box"): return ["box","检查冰壁后的补给箱"]
		return ["back","沿冰道返回沉船坞"]
	var step := _step(t)
	if not step.is_empty(): return _route(t,step[0],step[1],step[2])
	if z=="hangar" and not m.has("rt_hangar_hard"):
		return ["hard","货运线已通车，可挑战过载或回站交灯"]
	if z=="yard" and not m.has("rt_yard_lamp"): return ["chief","把第七节尾灯交回站长"]
	if z=="rust" and not m.has("rt_rust_ticket"):
		if m.has("rt_rust_scout") and not m.has("rt_loft_nest"): return ["extra","到风鸣栈桥找回车票"]
		return ["scout","去找巡路员阿岑"]
	if z=="mine" and not m.has("rt_mine_light"):
		if not m.has("rt_mine_ore"): return ["ore","取一块赤铜矿样"]
		if m.has("rt_cold_core"): return ["foreman","把铜和冰晶交给矿工"]
	if z=="dock" and not m.has("rt_cold_core"): return ["extra","穿过侧舱冰道，寻找霜晶"]
	if STOPS.has(z) and not m.has(_key(z,"box")): return ["box","收集本区补给箱的铅封"]
	if z=="yard" and _boxes(t)==8 and not m.has("rt_yard_roll"): return ["nurse","把八枚铅封交给补给员"]
	if z=="works" and not m.has("rt_works_power"): return ["power","切断天牛的装甲电源"]
	return ["back","货运线已通车，沿原路返回或查看委托"] if STOPS.has(z) else ["",""]


static func target(t) -> String:
	return _guide(t)[0]


static func objective(t) -> String:
	return _guide(t)[1]


static func _boxes(t) -> int:
	var count := 0
	for zone in BOXES: count += int(t.marks.has(_key(zone,"box")))
	return count


static func journal(t) -> Array:
	var m: Dictionary = t.marks
	var tasks := ["去废弃货运站找站长","在锈轨峡谷战胜巡路员","在赤铜矿场找矿工","找货运站补给员登记"]
	if m.has("rt_yard_chief"):
		tasks[0] = "调查机库档案，找回尾灯"
		if m.has("rt_hangar_log"): tasks[0] = "让天牛停下，取回尾灯"
		if m.has("rt_hangar_boss"): tasks[0] = "回废弃货运站把尾灯交给站长"
	if m.has("rt_rust_scout"):
		tasks[1] = "修好道岔，进风鸣栈桥敲风铃"
		if m.has("rt_loft_bell"): tasks[1] = "在风鸣栈桥的巢穴找车票"
		if m.has("rt_loft_nest"): tasks[1] = "回锈轨峡谷交给巡路员"
	if m.has("rt_mine_foreman"):
		tasks[2] = "在赤铜矿场取矿样"
		if m.has("rt_mine_ore"): tasks[2] = "从沉船坞进霜晶洞窟取冰晶"
		if m.has("rt_mine_ore") and m.has("rt_cold_core"): tasks[2] = "回赤铜矿场找矿工装灯"
	if m.has("rt_yard_nurse"): tasks[3] = "回货运站交给补给员" if _boxes(t)==8 else "开启各区补给箱，收集铅封 %d/8" % _boxes(t)
	var rows := []
	for i in JOBS.size():
		var row: Array = JOBS[i]
		var done := m.has(row[1])
		var detail: String = ["尾灯成了站台的迎客灯","巢里的小客人有了月票","矿道里亮起了冷光","八个班组都报了平安"][i] if done else tasks[i]
		rows.append({"title":row[0],"text":detail+" · %d 金币及%s" % [row[2],Gear.name_of(row[3])],"done":done})
	return rows


static func _claim(t, i: int) -> Dictionary:
	var row: Array = JOBS[i]
	if not t.grant(row[2],row[3]): return {"text":"奖励暂时放不下，整理后再来领取。"}
	t.marks[row[1]] = true
	return {"text":row[4]+"  +%d 金币 · %s" % [row[2],Gear.name_of(row[3])]}


static func _box(t) -> Dictionary:
	var key := _key(t.zone,"box")
	if t.marks.has(key): return {"text":"铅封已取下，箱子空了。"}
	if t.zone=="cold" and not t.marks.has("rt_cold_lens"): return {"text":"宝箱还冻在冰里。用折射镜照开冰壁。"}
	var items: Dictionary = BOXES[t.zone]
	if not t._receive(items): return {"text":"背包暂时放不下，补给留在原处。"}
	t.marks[key] = true
	var list := PackedStringArray()
	for id in items: list.append("%s ×%d" % [Supplies.name_of(id),items[id]])
	return {"text":"、".join(list)+"  ·  班组铅封 %d/8" % _boxes(t)}


static func _gate(t, id: String) -> Dictionary:
	var z: String = t.zone
	var to := ""
	if id=="back":
		to = PARENT.get(z,"")
		if to=="": to = "depot" if z=="yard" else LINE[LINE.find(z)-1]
	elif id=="extra" and SIDE.has(z):
		if not t.marks.has(_key(z,"lever" if z=="rust" else "winch")):
			return {"text":"暗道还被挡住。先接通道岔。" if z=="rust" else "倒扣的车厢挡住了冰道，先操作绞盘。"}
		to = SIDE[z]
	elif id=="next" and z in LINE and z!="hangar":
		var step := _step(t)
		if not step.is_empty() and LINE.find(step[0])<=LINE.find(z): return {"text":objective(t)}
		to = LINE[LINE.find(z)+1]
	if to=="": return {"text":"这里没有通道。"}
	t.marks[_key(z,id)] = true
	return {"text":"前往"+NAMES[to],"go":to}


static func _ready_for(t, id: String) -> bool:
	if not BATTLES.has(id) or t.zone!=BATTLES[id][0]: return false
	if id=="scout": return true
	if id=="hard": return t.marks.has("rt_hangar_boss")
	for row in STEPS:
		if row[1]==id: return true
		if not t.marks.has(_key(row[0],row[1])): return false
	return false


static func interact(t, id: String) -> Dictionary:
	var z: String = t.zone
	var m: Dictionary = t.marks
	if not STOPS.has(z): return {"text":""}
	if id in ["back","next","extra"]: return _gate(t,id)
	if id=="box": return _box(t)
	if id not in STOPS[z]: return {"text":""}
	var key := _key(z,id)
	if id=="nurse":
		m[key] = true
		var result := {"text":"补给员  ·  全队恢复了。八个班组各留了一枚铅封，能替我去补给箱里找找吗？"}
		if m.has("rt_yard_roll"): result.text = "补给员  ·  今天八班人都在。伙伴们也恢复好了。"
		elif _boxes(t)==8: result = _claim(t,3)
		result.heal = true
		return result
	if id=="scout" and m.has(key) and m.has("rt_loft_nest") and not m.has("rt_rust_ticket"): return _claim(t,1)
	if BATTLES.has(id):
		if not _ready_for(t,id): return {"text":"先让普通模式的天牛停下。" if id=="hard" else objective(t)}
		return {"text":TITLES[id]+"  ·  "+{
			"scout":"想追上那辆车？先让我看看你的身手。", "guard":"沉船下面是活轨道。能赢过我，就放行。",
			"elite":"先听轨响再出招。机库里那家伙更快。", "boss":"它还在给最后一班车搬轨。击破双角，让它歇一歇。",
			"hard":"过载试车，双角带电。"}[id],"fight":id}
	if id=="chief" and m.has("rt_hangar_boss") and not m.has("rt_yard_lamp"): return _claim(t,0)
	if id=="foreman" and m.has(key) and m.has("rt_mine_ore") and m.has("rt_cold_core") and not m.has("rt_mine_light"):
		return _claim(t,2)
	if m.has(key) and id not in ["cart","lift"]:
		return {"text":_again(t,id)}
	if id in ["cargo","lever","cart","foreman","lift","winch","fuse","relay","log"]:
		var step := _step(t)
		if not step.is_empty() and step[1]!=id and not m.has(key): return {"text":objective(t)}
	if GAMES.has(id):
		var data: Array = GAMES[id]
		var game: Control = load("res://ui/"+data[0]+".gd").new()
		game.setup(t,id,key,data[2])
		return {"text":data[1],"game":game}
	var text := ""
	match id:
		"chief": text = "站长  ·  空车每跑一趟，就少一截轨。先查货单，留意第七节的尾灯。"
		"cargo": text = "第七节，铁轨二十根，送往海底机库。签收处是个爪印。背面画着上、下、上三支箭。"
		"bell": text = "风铃轻响。巢里探出一张有齿孔的小纸片。"
		"nest":
			if not m.has("rt_loft_bell"): return {"text":"绒毛里藏着东西。试试先敲风铃。"}
			text = "小家伙把车票推给你，又往空巢塞了一张树叶。交给峡谷巡路员吧。"
		"foreman": text = "矿工  ·  天牛拖着钢轨往船坞去了。小家伙怕烫，帮我找块赤铜和一片冰晶做盏灯吧。"
		"ore": text = "取了一块空心赤铜，正好能嵌下霜晶洞窟里的冰晶。"
		"core":
			if not m.has("rt_cold_lens"): return {"text":"冰壁后有一道极细的光。先转动折射镜。"}
			text = "取下冰晶，掌心像盛了一小片月亮。带回赤铜矿场吧。"
		"fuse": text = "找到保险丝。套管上刻着“点一盏，四邻跟着翻转”。"
		"power":
			if not m.has("rt_works_relay"): return {"text":"先修复配电盘，才能分离装甲电源。"}
			text = "装甲线已断开。磁轨天牛的开场装甲减弱，救援灯仍亮着。"
		"log": text = "末班日志  ·  天牛铺轨救回全车人。第七节早已空了，尾灯还在喊“这里有人”。"
		_: return {"text":""}
	m[key] = true
	return {"text":text}


static func _again(t, id: String) -> String:
	match id:
		"chief": return "站长  ·  今早它俩又来买票了。我给剪了一张双人票。" if t.marks.has("rt_yard_lamp") else "站长  ·  尾灯上刻着七，沿铁轨找找。"
		"foreman": return "矿工  ·  小家伙抱着灯睡着了。" if t.marks.has("rt_mine_light") else "矿工  ·  赤铜矿样做壳，霜晶洞窟的冰晶做灯芯。"
		"lever": return "赤铜线已接通。支线暗道通往风鸣栈桥。"
		"winch": return "旧车厢已吊起。侧舱通往霜晶洞窟。"
		"lens": return "冰壁已经打开，可取走冰晶和宝箱。"
		"power": return "装甲供电已断开，救援灯一切正常。"
		"relay": return "机库已通电，可切断装甲电源。"
		"cargo": return "货单背面画了三支箭。上、下、上。"
		"log": return "第七节的求救信号已解除。列车顺利进站。" if t.marks.has("rt_hangar_boss") else "直到今天，那盏求救灯还没熄过。"
		"bell": return "铃声从巢穴那边传来。"
		"nest": return "巢里铺满了柔软的树叶。"
		"core","ore": return "这里的材料已经取过了。"
	return "已经取到保险丝，去配电盘试试。"


static func lineup(t, id: String) -> Array:
	if not TEAMS.has(id) or t.zone!=BATTLES[id][0]: return []
	var team := []
	for row in TEAMS[id]:
		var u := Species.make(row[0])
		u.level = row[1]
		u.iv = [1,1,1,1,1,1]
		u["trait"] = {"name":row[2]}
		u.stage = Forms.count_for(u.id)-1
		Growth.ensure(u)
		Growth.auto_spend(u)
		u.moves.assign(row[3])
		u.hp = u.max_hp
		team.append(u)
	return team


static func settle(t, id: String, won: bool) -> String:
	if not _ready_for(t,id): return ""
	t.last_report = ""
	t.unlock_report = ""
	if not won: return "试炼未过，调整队伍后可原地重试。"
	var key := _key(t.zone,id)
	var row: Array = BATTLES[id]
	var first: bool = not t.marks.has(key)
	if first and not t.grant(row[1],row[2]): return "奖励暂时放不下，整理后可再战。"
	t.marks[key] = true
	# 回调只传胜负。沿用旅程升级与进化规则，全体同行按同额结算。
	t._grant({"used":range(t.party.size())},row[3] if first else int(row[3])>>1)
	if not first: return "复战获胜，同行伙伴已满级。" if t.party.all(func(u): return u.level>=Growth.MAX_LEVEL) else "复战获胜，同行伙伴获得训练经验。"
	var prize := "  +%d 金币" % row[1]
	if row[2]!="": prize += " · "+Gear.name_of(row[2])
	return {
		"scout":"阿岑  ·  我那张车票飞到风鸣栈桥去了，帮忙找找？",
		"guard":"守卫  ·  通往维修区的门开了。那盏红灯一直在求救。",
		"elite":"铜青  ·  机库解锁。读过档案再动手。",
		"boss":"你摘下求救的尾灯。天牛终于坐上了回家的车。过载已开放。",
		"hard":"过载试车成功。山海之间，双轨都已复通。"
	}[id]+prize
