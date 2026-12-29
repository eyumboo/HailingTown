extends RefCounted
## 旅行层只查 info。每次打开面板新建一份机关盘，完成后才向 V16 写一个真值。
const Species := preload("res://battle/species.gd")
const Forms := preload("res://core/forms.gd")
const Habitats := preload("res://core/habitats.gd")
const Supplies := preload("res://core/supplies.gd")
const IDS := ["steam","magnetite","prism","canopy","eclipse","maple","burrow","sprout","chime","dew","rotor"]
const SITES := {
	"steam":{"title":"潮汽哨","zone":"shore","at":Vector2(876,808),"roles":["水","火"],
		"reward":["revive",2],"result":"白汽穿过哨孔，岸上的小船有了回港的信号。"},
	"magnetite":{"title":"磁砂罗盘","zone":"magnet","at":Vector2(744,452),"roles":["无","雷"],
		"reward":["net",3],"result":"底座稳稳地嵌入铁砂，三根磁针重新指路。"},
	"prism":{"title":"盐晶折光镜","zone":"flats","at":Vector2(1238,784),"roles":["冰","光"],
		"reward":["lure",4],"result":"盐晶接住第一束光，滩涂上架起了彩虹。"},
	"canopy":{"title":"垂藤风琴","zone":"invertwood","at":Vector2(1210,552),"roles":["木","风"],
		"reward":["group",3],"result":"藤管里有了风，每片垂叶都跟着轻轻摇摆。"},
	"eclipse":{"title":"蚀影星盘","zone":"skytemple","at":Vector2(546,512),"roles":["暗","土"],
		"reward":["coins",200],"result":"月影吻合了日轮，最外圈的星灯又开始巡航。"},
	"maple":{"title":"枫叶邮筒","zone":"forest","at":Vector2(1124,414),"roles":["ex11"],
		"reward":["net",2],"result":"叶脉压进邮戳，一封枫红的信探出投递口。"},
	"burrow":{"title":"地脉听筒","zone":"mine","at":Vector2(438,623),"roles":["ex34"],
		"reward":["coins",120],"result":"铜脉接通了井底，矿工终于能听见对岸的敲击声。"},
	"sprout":{"title":"归根苗床","zone":"mangrove","at":Vector2(259,730),"roles":["bay03"],
		"reward":["tonic",4],"result":"三畦泥土都湿透了，红树幼苗探出了头。"},
	"chime":{"title":"潮声编钟","zone":"belfry","at":Vector2(726,687),"roles":["bay08"],
		"reward":["group",2],"result":"贝壳与古钟相互应答，沉没的钟楼有了回声。"},
	"dew":{"title":"浮泉集露器","zone":"cloudfield","at":Vector2(1102,532),"roles":["sky03"],
		"reward":["lure",5],"result":"露珠顺着须尖滑落，清泉重新向云田滴灌。"},
	"rotor":{"title":"回旋升帆机","zone":"windgorge","at":Vector2(1014,680),"roles":["sky11"],
		"reward":["coins",180],"result":"三片轮盘咬合了，峡口的引航帆重新升起。"},
}
const EXAMPLE := {"水":"tide","火":"ember","土":"crag","雷":"spark","冰":"bay07",
	"光":"bay08","木":"oat","风":"reed","暗":"sky17","无":"ex50"}
# 机关状态均为小整数数组，未解时可按同一套转移规则寻找一步提示。
const PUZZLES := {
	"steam":{"start":[1,1],"goal":[4,3],"keys":["注水 +2","加热","排汽 −1"],
		"clue":"加热消耗 1 格水，产生 2 格汽。两槽都只能装 6 格。"},
	"magnetite":{"start":[0,0,0],"goal":[1,0,1],"keys":["拨左针","拨中针","拨右针"],
		"clue":"拨动一根针，相邻的针也会同时反向。"},
	"prism":{"start":[3,1,2],"goal":[1,0,1],"keys":["转左镜","转中镜","转右镜"],
		"clue":"每次顺时针转动本镜和下一镜。右镜会带动左镜。"},
	"canopy":{"start":[0,0,0,0],"goal":[2,3,1,3],"keys":["中管","长管","短管"],
		"clue":"管子越长，音越低。按低、高、中、高吹奏，错音可重吹。"},
	"eclipse":{"start":[1,3,2],"goal":[2,1,3],"keys":["内中互换","中外互换","内外互换"],
		"clue":"从内向外排列。月轮在日轮里面，星灯在最外面。"},
	"maple":{"start":[0,0,0],"goal":[1,3,2],"keys":["刻左缘","对折翻面","压中脉"],
		"clue":"刻痕加一，满三再刻会抹平。对折可交换左右两缘。"},
	"burrow":{"start":[2,0,0,0,0],"goal":[2,1,2,3,2],"keys":["向左探","向前探","向右探"],
		"clue":"从中路沿铜点逐层前进。左右斜探一格，向前保持原路。"},
	"sprout":{"start":[5,1,0],"goal":[2,2,2],"keys":["左畦 → 中","中畦 → 右","右畦 → 左"],
		"clue":"每条水渠一次流过 1 滴水。让三畦幼苗分到一样多。"},
	"chime":{"start":[0,0,0,0,0],"goal":[2,1,3,3,1],"keys":["白贝","金贝","青贝"],
		"clue":"听见白、青、青、白、金。倒过来敲出回声，错音可重敲。"},
	"dew":{"start":[0,0],"goal":[4,3],"keys":["盛满大杯","倒入小杯","清空小杯"],
		"clue":"大杯装 5 滴，小杯装 3 滴。倒到小杯满或大杯空为止。"},
	"rotor":{"start":[1,1,1,0],"goal":[3,3,3,0],"keys":["左轴","中轴","右轴"],
		"clue":"把三轮移到右轴。先选来源再选去处，只能小轮压大轮。"},
}


static func family(role: String) -> String:
	return EXAMPLE.get(role,role)


static func role_name(role: String) -> String:
	return role+"属性" if role in EXAMPLE else Forms.title(role,0)+"家族"


static func matches(unit: Dictionary, role: String) -> bool:
	var id: String = unit.get("id","")
	if id not in Species.WILD: return false
	return Species.DATA[id][1]==role if role in EXAMPLE else id==role


static func find_member(group: Array, role: String) -> int:
	for i in group.size():
		if matches(group[i],role): return i
	return -1


static func location(role: String) -> String:
	var id := family(role)
	# 叮贝也在珊瑚墓园，前往沉没钟楼前就能找到。
	var z := "coral" if id=="bay08" else Habitats.zone(id)
	var trace := " · 静观" if Habitats.trace_in(id,z) else ""
	return "%s · %s%s" % [Habitats.ZONES[z],Habitats.spot_in(id,z),trace]


static func reward_text(id: String) -> String:
	var r: Array = SITES[id].reward
	return "%d 金币"%r[1] if r[0]=="coins" else "%s ×%d"%[Supplies.name_of(r[0]),r[1]]


static func info(t, id: String) -> Dictionary:
	if id not in SITES: return {}
	var row: Dictionary = SITES[id]
	var done: bool = t.marks.get("pair_done_"+id,false)==true
	var visit: String = ("rt_visit_" if row.zone in t.RIDGE_ZONES else "visit_")+row.zone
	var open: bool = done or t.zone==row.zone or t.positions.has(row.zone) or t.marks.has(visit)
	var need := PackedStringArray()
	var missing := ""
	for role in row.roles:
		need.append(role_name(role))
		if missing.is_empty() and find_member(t.party,role)<0: missing = role
	var lock: String = "" if open else "先到访"+Habitats.ZONES.get(row.zone,"赤铜矿场")
	var hint := "两位伙伴都在队中" if row.roles.size()==2 else "家族伙伴在队中"
	if done: hint = row.result
	elif not missing.is_empty():
		if find_member(t.storage,missing)>=0:
			hint = "仓库里有%s伙伴，请先调入队伍"%role_name(missing)
		else:
			hint = "%s可在%s找到"%[Forms.title(family(missing),0),location(missing)]
	return {"id":id,"title":row.title,"zone":row.zone,"at":row.at,"open":open,"done":done,
		"hint":hint,"lock":lock,"need":" ＋ ".join(need),"ready":open and not done and missing.is_empty(),
		"reward":reward_text(id)}


var id := ""
var cells: Array = []
var steps := 0


func reset(key: String) -> void:
	id = key
	steps = 0
	cells = PUZZLES[key].start.duplicate()


func solved() -> bool:
	return id in PUZZLES and cells==PUZZLES[id].goal


func _next(src: Array, action: int) -> Array:
	var a := src.duplicate()
	var other := (action+1)%3
	match id:
		"steam":
			if action==0 and a[0]<=4: a[0]+=2
			elif action==1 and a[0]>0 and a[1]<=4:
				a[0]-=1
				a[1]+=2
			elif action==2 and a[1]>0: a[1]-=1
		"magnetite":
			for i in 3:
				if absi(i-action)<=1: a[i]=1-a[i]
		"prism":
			a[action]=(a[action]+1)%4
			a[other]=(a[other]+1)%4
		"eclipse":
			a[action]=src[other]
			a[other]=src[action]
		"maple":
			if action==1:
				a[0]=src[2]
				a[2]=src[0]
			else:
				var leaf := 0 if action==0 else 1
				a[leaf]=(src[leaf]+1)%4
		"canopy","chime","burrow":
			var index := src.find(0)
			if index>=0:
				var value: int = src[index-1]+action-1 if id=="burrow" else action+1
				if PUZZLES[id].goal[index]==value: a[index]=value
		"sprout":
			if a[action]>0:
				a[action]-=1
				a[other]+=1
		"dew":
			if action==0: a[0]=5
			elif action==2: a[1]=0
			else:
				var drops := mini(a[0],3-a[1])
				a[0]-=drops
				a[1]+=drops
		"rotor":
			# 每个轮盘记所在轴，数组从小到大。末项为已选轴，0 表示还未拿起。
			var held: int = a[3]
			var to := action+1
			var top := src.slice(0,3).find(to)
			if held==0 and top>=0: a[3]=to
			elif held==to: a[3]=0
			elif held>0:
				var disk := src.find(held)
				if top<0 or disk<top:
					a[disk]=to
					a[3]=0
	return a


func move(action: int) -> String:
	if action<0 or action>2 or solved(): return ""
	var after := _next(cells,action)
	if after==cells:
		match id:
			"burrow": return "这边没有振动，沿下一个铜点再探一次。"
			"canopy","chime": return "声音没对上，再试当前这一拍。"
			"rotor": return "不能取空轴或大轮压小轮。再选原轴可放回。"
			"maple": return "两缘刻痕相同，翻面后不会改变。"
			_: return "通路已满或没有余量，换个操作试试。"
	cells = after
	steps += 1
	return ""


func suggestion() -> int:
	# 从当前局面找最短路径的第一步，不写盘面，失败也无需重开。
	if solved(): return -1
	var seen := {cells:true}
	var queue := [[cells,-1]]
	var head := 0
	while head<queue.size():
		var current: Array = queue[head]
		head+=1
		for i in 3:
			var state := _next(current[0],i)
			if seen.has(state): continue
			var first: int = i if current[1]<0 else current[1]
			if state==PUZZLES[id].goal: return first
			seen[state]=true
			queue.append([state,first])
	return -1


func settle(t, helpers: Array) -> String:
	if not solved() or t.zone!=SITES[id].zone: return "请在机关旁完成调试。"
	var key := "pair_done_"+id
	if t.marks.has(key): return "这里已经完成协作。"
	var row: Dictionary = SITES[id]
	if helpers.size()!=row.roles.size(): return "请选齐协作伙伴。"
	for i in helpers.size():
		var unit: Dictionary = helpers[i]
		if not matches(unit,row.roles[i]) or not t.party.any(func(u): return is_same(u,unit)):
			return "队伍有变化，请重新选伙伴。"
	var item: String = row.reward[0]
	var n: int = row.reward[1]
	var ok: bool = t.grant(n) if item=="coins" else t._receive({item:n})
	if not ok: return "奖励放不下，请整理后再试。"
	t.marks[key] = true
	return ""
