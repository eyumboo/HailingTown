extends RefCounted
## 重逢的航线。节点以地图上的脚底为准，实际落点、靠近判断和存盘由旅行层处理。
const Gear := preload("gear.gd")
const IDS := ["ninth", "ranger", "seat", "bell", "empty", "mirror", "address", "bread"]
const STORIES := {
	"ninth":{
		"title":"第九道光", "coins":60, "gear":"lens",
		"steps":[
			{"zone":"shore", "at":Vector2(405,520), "art":3, "speaker":"孩子",
				"hint":"问孩子为什么带来了望远镜",
				"lines":["那天数到八，我就跑回家报喜了。","船长问我，有没有等海那头也亮一下。","我把望远镜扛来了。镜里怎么有两艘船？"]},
			{"zone":"shore", "at":Vector2(898,518), "art":0, "speaker":"老船长",
				"hint":"请船长教你校准望远镜",
				"lines":["先找桅杆。上面那根朝天，下面那根朝海底。","拿真船的桅尖对准铜圈，别让倒影骗了你。"],
				"options":["对准下面的尖","对准上面的尖","让水线穿过圆心"],
				"answer":1, "miss":"浪一来，镜里的船就碎了。再找找朝天的那根。",
				"hit":"船稳稳落在铜圈里。去西南礁边找孩子吧。"},
			{"zone":"shore", "at":Vector2(368,734), "art":3, "speaker":"孩子",
				"hint":"到西南礁边陪孩子数灯",
				"lines":["船长说灯塔每回只扫八下。","那就说好，数到八，谁也别先放下望远镜。"]},
		],
		"visit":"到西南礁边问孩子，今天轮到谁看灯",
		"again":"昨天我数到八就把望远镜递给妹妹了。第九下，她先看见的！",
	},
	"ranger":{
		"title":"青岚的毕业考", "coins":75, "gear":"feather",
		"steps":[
			{"zone":"forest", "at":Vector2(471,446), "art":5, "speaker":"巡林学徒",
				"hint":"陪巡林学徒读青岚的考题",
				"lines":["青岚说，得把落单的月斑绒虫送回去。","她只肯跟在后头，一句也不肯提醒我。","昨夜一场雨，林子里的脚印全乱了。"]},
			{"zone":"forest", "at":Vector2(683,412), "art":5, "speaker":"巡林学徒",
				"hint":"看雨后的泥壳，辨出新足迹",
				"lines":["两串细足印，一串灌满了雨水。","另一串踩碎了雨后才结的泥壳。","它天亮才走丢，咱们跟哪串？"],
				"options":["跟着积水的","跟着泥壳碎的"],
				"answer":1, "miss":"这些脚印底下积满了昨夜的雨。找雨停后踩的。",
				"hit":"碎泥壳间挂着一缕绒毛。小脚印进了听潮花径！"},
			{"zone":"forest", "at":Vector2(1288,474), "art":5, "speaker":"巡林学徒",
				"hint":"在听潮花径看学徒交卷",
				"lines":["它钻进那片叶子底下了！一窝小脑袋都探了出来。","青岚把合格章盖在了自己的本子上。","她说，能忍住不指路，才算教会了第一名学生。"]},
		],
		"visit":"去听潮花径听学徒讲带新人的事",
		"again":"青岚又收了个学生。我也学她，把手背在身后。真难。",
	},
	"seat":{
		"title":"靠窗的那一站", "coins":95, "gear":"pin",
		"steps":[
			{"zone":"train", "at":Vector2(408,582), "art":6, "speaker":"提篮奶奶",
				"hint":"问提篮奶奶为什么带着空罐过海",
				"lines":["我孙子没坐过火车，塞给我一只空罐。","他说，奶奶，装一罐过海的声音回来。","隔着罐子，你想让他先听见什么？"],
				"options":["海浪拍桥墩","车轮过接缝"], "choice":"rec_seat_wheels"},
			{"zone":"train", "at":Vector2(1110,404), "art":6, "speaker":"提篮奶奶",
				"hint":"到东边窗前，把声音装进罐子",
				"lines":["哗啦，哗啦。罐口贴着窗，连我手心都起了浪。","糟糕，一盖上就听不见了。"],
				"alt":["咔嗒，咔嗒。搁在窗沿上，铁盖子跟着车轮跳。","糟糕，一拿起来就不响了。"]},
			{"zone":"train", "at":Vector2(1172,661), "art":6, "speaker":"提篮奶奶",
				"hint":"到东侧过道听奶奶想出的办法",
				"lines":["我把罐子扣在膝上，手掌一抹，哗啦！","回去我抱着他，让他当一回桥墩。"],
				"alt":["我拿勺子敲罐边，咔嗒，咔嗒。像不像？","回去一人一把勺，能开出好长一列车。"]},
		],
		"visit":"去车厢东侧问奶奶，孙子听见了吗",
		"again":"他自己学会了。洗脸的时候，整个院子都在涨潮。",
		"again_alt":"他敲得比我快多了。昨天那列车，半碗粥就开到了。",
	},
	"bell":{
		"title":"听得见的站牌", "coins":110, "gear":"echo",
		"steps":[
			{"zone":"depot", "at":Vector2(617,727), "art":9, "speaker":"修铃匠",
				"hint":"去旧栈桥听修铃匠的烦恼",
				"lines":["站牌亮了，雾一起，船上的人还是看不清。","旧栈桥的铃能响了，可我没记住报站的拍子。","高架铁路还挂着一只老铃，替我听一遍吧。"]},
			{"zone":"rail", "at":Vector2(408,514), "art":0, "speaker":"守桥人",
				"hint":"到高架铁路听守桥人示范报站",
				"lines":["注意我的手。敲两下，停一拍，再敲一下。","桥洞里有声轻的跟着学，别把它算进去。"]},
			{"zone":"depot", "at":Vector2(367,547), "art":9, "speaker":"修铃匠",
				"hint":"在站台西边敲出老铃的拍子",
				"lines":["有个轻轻的尾音，那是桥洞在学。","我扶稳铃架，你把守桥人敲的那几下还给我。"],
				"options":["一响，停，两响","两响，停，两响","两响，停，一响"],
				"answer":2, "miss":"再听一遍。叮叮，歇一拍，叮。最后那小声是回音。",
				"hit":"小船敲回了三声！"},
		],
		"visit":"去站台西边听听小船怎么回铃",
		"again":"现在小船一靠岸，船家就在舷上敲两下，停一拍，再敲一下。",
	},
	"empty":{
		"title":"最后一班空车", "coins":135, "gear":"watch",
		"steps":[
			{"zone":"yard", "at":Vector2(746,462), "art":7, "speaker":"调度员",
				"hint":"向货场调度员要一张空车单",
				"lines":["天牛停下以后，铁轨都运回来了。","可末班车还是空着回站，天天如此。","你瞧，工人们签过的乘车单倒是满的。"]},
			{"zone":"works", "at":Vector2(766,440), "art":9, "speaker":"检修工",
				"hint":"在地下维修区核对换班时间",
				"lines":["末班车第六声钟就开。我们得听完第六声才能交班。","再走到站台，正好要一声钟的工夫。","每回上台阶，只能瞧见尾灯。"]},
			{"zone":"yard", "at":Vector2(1190,446), "art":7, "speaker":"调度员",
				"hint":"在东货场调整末班车的发车钟点",
				"lines":["第六声交班，到站再走一声钟。","车得等大伙儿都站稳了，下一声钟才能开。"],
				"options":["第六声发车","第七声发车","第八声发车"],
				"answer":2, "miss":"第七声他们刚上站台。还得留一声钟让大伙儿上车。",
				"hit":"第八声钟响，车窗里人头攒动。去西站台接车。"},
			{"zone":"yard", "at":Vector2(602,450), "art":9, "speaker":"检修工",
				"hint":"到西站台接最后一班车",
				"lines":["这回在车窗里看见的，是站长的正脸。","你猜他头一句喊什么？往里挪挪，后头还有人！"]},
		],
		"visit":"到转盘西边问问空车单的新用处",
		"again":"那张空车单我还留着。背面轮流写着，明早谁带热茶。",
	},
	"mirror":{
		"title":"从海底仰望天空", "coins":155, "gear":"prism",
		"steps":[
			{"zone":"port", "at":Vector2(435,493), "art":4, "speaker":"潜水画师",
				"hint":"在贝灯港看看画师的空画框",
				"lines":["灯母转过灯后，海底就有了一棵天上的树。","我想画给上不了岸的小家伙。","可它们一游过来，倒影就散了。"]},
			{"zone":"sanctum", "at":Vector2(375,464), "art":4, "speaker":"潜水画师",
				"hint":"去潮汐神殿找不被水波打散的轮廓",
				"lines":["你看，水面平了。树梢在下，根在上。","画框上边有道金线，我先把树根画在金线旁。"]},
			{"zone":"sanctum", "at":Vector2(859,383), "art":4, "speaker":"潜水画师",
				"hint":"替从下方仰望的观众挂好画框",
				"lines":["观众想看的是岸上的树，树梢该朝天。","我把根画在了金线旁。金线该朝哪边？"],
				"options":["朝下","朝上","朝右"],
				"answer":0, "miss":"金线挨着树根。让根朝下，树才像长在地上。",
				"hit":"一群小脑袋仰了起来。"},
		],
		"visit":"到神殿北侧看看谁在树梢边游泳",
		"again":"有个小家伙天天游到树梢，倒过来悬着。它还是爱看倒影。",
	},
	"address":{
		"title":"寄给楼下的海", "coins":165, "gear":"quill",
		"steps":[
			{"zone":"skydock", "at":Vector2(408,412), "art":3, "speaker":"云上的孩子",
				"hint":"读一读星落平台上这封没写完的信",
				"lines":["我在信封上画了楼下的海，风却总把它送回来。","海铃镇那么小，你能帮我画个认得出的地方吗？"],
				"options":["画海边的灯塔","画广场的喷泉"], "choice":"rec_address_fountain"},
			{"zone":"plumetown", "at":Vector2(569,576), "art":1, "speaker":"风邮局职员",
				"hint":"去风羽镇给信封盖一枚落地点印章",
				"lines":["灯塔！那得在背面印一朵浪花。","这封信搭你的便车。去海铃镇交给海边的孩子吧。"],
				"alt":["喷泉！那得在背面印一滴水珠。","这封信搭你的便车。去海铃镇交给海边的孩子吧。"]},
			{"zone":"town", "at":Vector2(968,752), "art":3, "speaker":"海边的孩子",
				"hint":"回海铃镇把信交给海边的孩子",
				"lines":["信上问，住在楼下，天花板漏水吗？","我在灯塔边上画了一把伞。","嘿，楼上的邻居，尽管浇花！"],
				"alt":["信上问，住在楼下，天花板漏水吗？","我画了喷泉，水花一直往天上蹿。","这回，楼上也得打把伞啦。"]},
		],
		"visit":"到木栈桥东边问孩子，楼上回信了吗",
		"again":"又来信了！楼上说浇花前会先寄一朵乌云下来。",
		"again_alt":"楼上寄来一把纸伞，刚好够给喷泉边的小螺遮雨。",
	},
	"bread":{
		"title":"留给你的那块面包", "coins":180, "gear":"pact",
		"steps":[
			{"zone":"plumetown", "at":Vector2(869,570), "art":2, "speaker":"面包师",
				"hint":"在风羽镇看看面包店收到的回执",
				"lines":["禾羽送去雾礁岛的两块风车面包，签收啦。","大的按了爪印，小的在旁边画了两行脚印。","两行都往车站去。它在催谁出门呀？"]},
			{"zone":"depot", "at":Vector2(896,501), "art":1, "speaker":"随车邮差",
				"hint":"到雾礁岛站认一认纸上的脚印",
				"lines":["我把脚印比过了。一行是小爪子，另一行有鞋跟。","鞋底还缺了个小角。来，把你的鞋抬一下。"]},
			{"zone":"depot", "at":Vector2(735,429), "art":1, "speaker":"随车邮差",
				"hint":"跟着小爪印走到站台矮箱边",
				"lines":["正合上。它记得你下车时留下的鞋印。","看那只矮箱。去吧，再晚一会儿，小家伙就坐不住了。"]},
		],
		"visit":"回站台找两位老朋友，看看矮箱上的空位",
		"again":"矮箱上有两枚小爪印，中间空了一大块。你的位子还在呢。",
	},
}


static func _lock(t, id: String) -> String:
	match id:
		"ninth": return "" if t.boss_won else "击败普通灯塔寄居蟹"
		"ranger": return "" if t.trainer_won else "在海岸森林战胜青岚"
		"seat": return "" if t.vault.boss else "击败普通潮钟巨龟，搭乘跨海列车"
		"bell": return "" if t.marks.get("isle_boss", false) else "击败普通轰雷巨鹿"
		"empty": return "" if t.marks.get("rt_hangar_boss", false) else "击败普通磁轨天牛"
		"mirror": return "" if t.marks.get("bay_boss", false) else "击败普通千腕灯母"
		"address": return "" if t.marks.get("bay_portal", false) else "在潮汐神殿定位星界门"
		# 首个节点在风羽镇，回镇时原主线先播《风车面包》。旧档不必重看。
		"bread": return "" if t.marks.get("sky_altar", false) else "重启回风祭坛，回到风羽镇"
	return "没有这条支线"


static func _step_key(id: String, step: int) -> String:
	return "rec_step_%s_%d" % [id, step]


static func info(t, id: String) -> Dictionary:
	if not STORIES.has(id): return {}
	var story: Dictionary = STORIES[id]
	var steps: Array = story.steps
	var done: bool = t.marks.get("rec_done_"+id, false)
	var lock := "" if done else _lock(t,id)
	# step 是已完成节点数。结尾保留最后一处人物，回访不再显示选项。
	var step := 0
	while step < steps.size()-1 and t.marks.get(_step_key(id,step),false):
		step += 1
	var row: Dictionary = steps.back() if done else steps[step]
	var other: bool = steps[0].has("choice") and t.marks.get(steps[0].choice,false)
	var lines: Array[String] = []
	var options: Array[String] = []
	if done:
		lines.append(story.again_alt if other else story.again)
	elif lock != "":
		lines.append(lock)
	else:
		lines.assign(row.alt if other and row.has("alt") else row.lines)
		options.assign(row.get("options",[]))
	return {
		"id":id, "title":story.title, "open":lock=="", "done":done,
		"step":steps.size() if done else step, "total":steps.size(),
		"zone":row.zone, "at":row.at, "art":row.art, "speaker":row.speaker,
		"hint":story.visit if done else row.hint, "lock":lock,
		"lines":lines, "options":options, "reward":"%d 金币 · %s" % [story.coins,Gear.name_of(story.gear)],
	}


static func _result(ok: bool, text: String, film := "") -> Dictionary:
	return {"ok":ok, "text":text, "film":film}


static func act(t, id: String, pick: int) -> Dictionary:
	var node := info(t,id)
	if node.is_empty(): return _result(false,"没有这条支线")
	if not node.open: return _result(false,node.lock)
	if node.done: return _result(false,node.lines[0])
	if t.zone != node.zone: return _result(false,"请先到目标所在的地图")
	if pick < 0 or pick >= maxi(1,node.options.size()): return _result(false,"请重新选择")
	var story: Dictionary = STORIES[id]
	var row: Dictionary = story.steps[node.step]
	if row.has("answer") and pick != row.answer:
		return _result(false,row.miss)
	if node.step+1 == node.total:
		# grant 先核对两种容量。领不了时不落终标，回到同一节点还能领取。
		if not t.grant(story.coins,story.gear):
			return _result(false,"金币或装备已满，腾出位置后再来。")
		t.marks["rec_done_"+id] = true
		var finish: String = row.get("hit","完成《%s》" % node.title)
		return _result(true,finish+"  +"+node.reward,id if id in ["ninth","bread"] else "")
	if row.has("choice") and pick == 1:
		t.marks[row.choice] = true
	t.marks[_step_key(id,node.step)] = true
	return _result(true,row.get("hit",story.steps[node.step+1].hint))
