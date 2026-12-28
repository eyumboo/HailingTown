extends "res://ui/station_skin.gd"
## 深海远征的独立潜点。只在成功离开时把本层收获交回航线。
signal completed(reward: Dictionary)
signal backed()
signal cue(key: String)

const SKY := 2
const MAPS := ["res://art/dive_sites/ruins.png", "res://art/dive_sites/station.png", "res://art/dive_sites/sky.png"]
const NAMES := ["珊瑚沉船", "失落观测站", "星砂天井"]
const MAP_SIZE := Vector2(1536,1024)
const ZOOM := 1.75
const FOAM := Color("9af5dc")
const MIST := Color("bcdeee")
const LILAC := Color("b59dea")
const REEF := Color("103b50")
const NAVY := Color("062037")
const REACH := 68.0
const CELL := 16
const SKY_CELL := 8
const SITES := [
	{"spawn":Vector2(766,875), "west":Vector2(324,460), "east":Vector2(1321,357),
	"chest":Vector2(210,786), "story":Vector2(1250,809), "exit":Vector2(733,181)},
	{"spawn":Vector2(770,874), "west":Vector2(228,702), "east":Vector2(1314,702),
	"chest":Vector2(340,232), "story":Vector2(1189,236), "exit":Vector2(770,318)},
	{"spawn":Vector2(733,894), "west":Vector2(147,380), "east":Vector2(1404,605),
	"chest":Vector2(229,640), "story":Vector2(1341,338), "exit":Vector2(773,277),
	"dial":Vector2(771,570)}
]
# 观测站的两个支路尽头面向通道摆放，预留转弯的净宽。
const SIDE_PROPS := {"chest":Vector2(287,227),"story":Vector2(1236,223)}
const KEYS := ["west","east","chest","story","exit"]
const SKY_KEYS := ["west","east","chest","story","exit","dial"]
const MAP_MARKS := [["锚","帆","匣","?","出"],["西","东","匣","?","出"],["日","月","匣","?","出","盘"]]
const MINIMAP := Rect2(1070,24,186,124)
const RETURN := Rect2(1094,166,167,40)
const ACTION := Rect2(409,629,462,63)
const EXTRAS := [Rect2(981,647,134,48),Rect2(1125,647,134,48)]
const CHOICES := [Rect2(289,372,342,92),Rect2(649,372,342,92)]
const CANCEL := Rect2(540,484,200,44)
const CYAN := Color("75f5ff")
const VIOLET := Color("dfbbff")
const GLASS := Color("092941ec")
const LOOT := [
	["珊瑚舱匣","舱匣一开，潮水就会灌进来。只够取走一件。","珊瑚船印","应急药盒"],
	["密封样本柜","两只样本罐共用一个气阀。先取哪一罐？","初代星图","医疗样本"],
	["流砂匣","提起一边的托盘，另一边就会沉进星砂。","刻月石片","珊瑚药瓶"]
]
# 漂来的来信和旧站的值班日志都由远征种子决定，离开重进不会重抽。
const TALES := [
	[
		["借宿的小客人","一只寄居蟹正拿银币堵壳上的洞，拿小贝壳和它换吗？","换回银币","帮它补壳",45,30],
		["最后一封瓶中信","“要是你捡到这封信，请把它投进往北的洋流。”","取下瓶上的银扣","把信送回洋流",50,25],
		["船长的口哨","鲸歌穿过一枚银哨。哨声停了，远处却还有回音。","收好银哨","再吹一遍",40,35]
	],
	[
		["第十万个夜班","“你好，我是守夜灯。换班的人，终于到啦？”","回收灯芯","替它值一班",55,30],
		["倒着走的钟","观测钟停在最后一次鲸鸣之前，还能再拨一格。","拆下铜齿轮","拨回鲸鸣那一刻",40,35],
		["蓝色雪花","玻璃外的蓝藻像雪一样飘下。采样器只够工作一次。","采下晶粒","为全队净化海水",50,25]
	],
	[
		["落单的星星","“我掉下来这么久，天上还给我留着位置吗？”","收下它的金尾巴","把它送上洋流",50,30],
		["一粒白昼","沙漏里只剩一粒金砂。瓶底刻着“够晒一次太阳”。","把金砂装进口袋","翻转沙漏",45,35],
		["鲸的摇篮曲","月牙里传来低低的哼唱，每唱一句，就落下一颗金珠。","接住金珠","轻轻和上一句",55,25]
	]
]
const REPLIES := [
	[
		["它把最亮的一枚推给你。","新壳里传来一串小呼噜。"],
		["瓶塞下藏着一朵干花。","远处，一个孩子在向你挥手。"],
		["银哨里留着最后一个音。","整片珊瑚都在跟着哼唱。"]
	],
	[
		["守夜灯终于闭上了眼。","“原来天亮要等这么久。”"],
		["时间停在鲸歌响起之前。","它还记得第一声鲸鸣。"],
		["蓝雪在手心结成一颗星。","水里有一丝薄荷味。"]
	],
	[
		["“再见，我轻得能飞了。”","星图上空着的那一点亮了。"],
		["掌心暖得像一块礁石。","队友们排成一排晒肚皮。"],
		["唱到最后，金珠排成了北斗。","深处有个小小的声音打了个哈欠。"]
	]
]

# 同一幅星图只记录一条完整笔画。玩家沿无向边自由连线，起点决定收获。
const SKY_CHARTS := [
	{"name":"双贝", "stroke":[0,1,2,0,3,4,5,3],
	 "points":[Vector2(317,350),Vector2(208,202),Vector2(208,498),
			Vector2(473,350),Vector2(582,202),Vector2(582,498)]},
	{"name":"潮眼", "stroke":[0,1,2,3,0,5,4,3],
	 "points":[Vector2(174,350),Vector2(290,184),Vector2(500,184),
			Vector2(616,350),Vector2(500,516),Vector2(290,516)]},
	{"name":"飞鱼", "stroke":[0,1,2,0,5,3,2,4,3],
	 "points":[Vector2(265,410),Vector2(178,280),Vector2(410,189),
			Vector2(516,412),Vector2(603,269),Vector2(390,528)]}
]
const SKY_UNDO := Rect2(728,483,170,49)
const SKY_RESET := Rect2(914,483,170,49)
const SKY_CLOSE := Rect2(728,548,356,45)
const SKY_STARTS := [Rect2(728,252,170,64),Rect2(914,252,170,64)]

# 沿用野外九点脚底和一像素分步滑移。镜头只移动本控件的画布，不接管主场景相机。
class Walker extends "res://core/explorer.gd":
	func prepare(surface: Node2D, hero: String, at: Vector2) -> void:
		if not player:
			hide()
			_create_player()
			set_physics_process(false)
		town = surface
		player.position = at
		_sprite.texture = _load_sheet(HERO_SHEETS[hero])
		_sprite.frame_coords = Vector2i(0,Facing.NORTH)
		_stand()

	func _follow_player() -> void:
		pass


class FloorPlan extends Node2D:
	const Outline := preload("res://world/town.gd").Outline
	var floor_shape: Outline
	var holes: Array[Outline] = []
	var props: Array[Rect2] = []

	func trace(index: int, objects: Array[Vector2]) -> void:
		holes.clear()
		props.clear()
		for point in objects:
			props.append(Rect2(point-Vector2(14,7),Vector2(28,14)))
		if index == 0:
			# 船尾锚链下的窄道、断船肋与船首右侧的海沟。
			floor_shape = Outline.new([
				50,521,117,507,145,467,229,458,285,442,307,409,302,366,326,351,
				373,395,363,425,386,445,427,437,407,406,393,397,465,374,490,348,
				578,330,604,315,577,298,558,269,521,259,577,253,605,229,635,224,
				598,201,564,189,539,154,649,136,696,116,743,87,795,62,850,62,
				828,102,843,116,908,127,873,161,825,197,798,229,823,244,928,262,
				963,291,1023,301,1033,328,1080,344,1107,372,1165,387,1230,364,
				1274,329,1321,314,1300,264,1269,239,1289,208,1324,209,1403,240,
				1374,299,1386,349,1340,382,1298,421,1304,441,1361,470,1396,506,
				1478,526,1488,580,1449,606,1410,623,1353,643,1296,679,1376,691,
				1429,718,1413,753,1356,820,1404,842,1336,898,1265,919,1180,902,
				1154,872,1076,861,1041,844,971,855,909,886,860,926,949,944,
				902,992,628,992,622,959,578,933,538,884,475,866,392,862,310,916,
				246,910,227,882,126,845,106,776,68,735,151,705,186,678,160,643,
				92,608,50,583
			])
			holes.append(Outline.new([646,443,689,414,718,383,761,357,803,301,
				850,303,866,339,947,350,994,386,1010,443,922,475,825,487,728,467]))
			holes.append(Outline.new([290,664,318,624,389,596,474,562,531,580,
				555,610,603,603,644,686,679,742,554,781,448,768,402,742,372,695]))
			holes.append(Outline.new([839,720,902,684,944,656,1000,634,1046,603,
				1115,581,1149,602,1193,676,1105,714,1003,756,914,746]))
		elif index == SKY:
			_cenote()
		else:
			# 两条下层栈桥只有约四十像素净宽，不能抄近路跨过水井。
			floor_shape = Outline.new([
				657,990,702,714,690,688,670,672,387,672,367,684,367,741,307,800,
				155,800,82,738,82,616,150,552,299,552,361,603,371,632,529,632,
				548,613,548,469,530,445,460,441,432,427,423,401,416,378,393,367,
				350,364,338,347,338,259,311,237,270,237,237,253,222,250,231,236,
				303,205,352,208,376,230,378,314,433,315,461,333,468,349,473,389,
				730,389,730,333,707,321,641,321,615,304,606,275,571,257,572,221,
				600,198,668,186,770,189,944,187,972,216,970,252,934,273,927,303,
				895,322,832,322,811,334,811,389,1067,389,1074,347,1101,321,
				1163,315,1165,237,1190,210,1247,207,1262,232,1302,239,1355,271,
				1327,271,1286,249,1241,238,1210,259,1210,349,1183,368,1145,368,
				1122,386,1115,420,1086,440,1026,444,993,466,993,613,1010,632,
				1167,632,1186,602,1242,552,1395,552,1458,615,1458,741,1395,800,
				1240,800,1178,741,1178,691,1159,672,881,672,854,684,842,709,885,990
			])
			holes.append(Outline.new([668,180,875,180,878,234,867,255,831,273,
				773,280,708,274,674,258,663,230]))

	func _cenote() -> void:
		# 天井北面的两道砂瀑汇入浅池，只有中间的整段石阶可以走上月轮。
		floor_shape = Outline.new([
			73,352,68,326,118,292,145,268,215,249,253,222,314,220,
			349,241,372,263,409,270,442,300,416,310,465,329,501,317,
			530,333,580,338,623,326,662,322,696,221,844,221,881,320,
			921,325,960,340,1013,336,973,357,979,393,954,402,995,418,
			1042,423,1119,407,1139,368,1181,362,1206,345,1261,342,
			1280,316,1318,287,1298,271,1260,250,1234,229,1286,230,
			1354,244,1415,271,1385,321,1413,332,1383,369,1346,392,
			1308,422,1368,436,1432,462,1440,484,1485,515,1483,534,
			1457,558,1457,584,1497,612,1504,643,1464,661,1481,696,
			1412,733,1400,774,1322,811,1295,842,1194,896,1127,913,
			1074,903,1050,883,1018,892,991,869,939,869,887,908,
			819,947,810,980,823,995,602,995,643,958,615,930,660,897,
			620,859,542,840,526,832,514,794,470,766,426,759,
			394,735,347,720,313,705,239,700,190,680,146,655,95,635,
			82,593,60,564,125,530,155,507,126,477,83,450,59,407
		])
		# 沿两座潮池的柱脚、断柱和珊瑚描边，保留池外的环路。
		holes.append(Outline.new([
			152,402,186,370,221,341,224,320,263,306,269,263,293,251,324,250,337,261,337,298,359,304,
			382,329,440,358,473,351,531,372,583,393,630,422,596,448,
			604,478,564,513,525,529,483,546,439,550,417,575,329,576,
			248,554,244,531,273,493,238,478,181,454,172,428,197,414
		]))
		holes.append(Outline.new([
			791,704,843,683,902,647,993,616,1000,576,1046,552,1026,529,
			1045,510,1107,507,1161,534,1178,527,1182,489,1203,478,
			1242,486,1247,566,1324,587,1364,641,1306,662,1324,700,1296,748,1204,796,
			1159,808,1090,788,1057,806,944,799,891,775,879,743
		]))

	func can_walk(at: Vector2) -> bool:
		if not floor_shape.contains(at):
			return false
		for hole in holes:
			if hole.contains(at):
				return false
		for box in props:
			if box.has_point(at):
				return false
		return true


var sites: Dictionary
var feet: Vector2:
	get: return _walker.player.position if _walker.player else Vector2.ZERO
var index := 0
var tale := 0
var west := 0
var east := 0
var sky_chart := 0
var stroke: Array[int] = []
var _marks: Array = KEYS
var _sky_hint := ""
var picked := {"chest":-1, "story":-1}
var dialog := ""
var selection := 0
var finished := true
var camera_origin := Vector2.ZERO
var _walker := Walker.new()
var _floor := FloorPlan.new()
var _texture: Texture2D
var _clock := 0.0
var _grid: AStarGrid2D
var _path := PackedVector2Array()
var _destination := ""
var _note := ""
var _note_left := 0.0
var _pulse_at := Vector2.ZERO
var _pulse_age := 2.0
var _cursor := Vector2(-1,-1)


func _init() -> void:
	add_child(_floor)
	add_child(_walker)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true


func open(site_index: int, seed_value: int, hero: String) -> void:
	index = clampi(site_index,0,MAPS.size()-1)
	_marks = SKY_KEYS if index == SKY else KEYS
	sites = SITES[index].duplicate()
	_texture = load(MAPS[index])
	_floor.trace(index,[_prop("west"),_prop("east"),_prop("chest"),_prop("story")])
	_walker.prepare(_floor,hero if hero == "c2" else "a1",sites.spawn)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 7919*index
	tale = rng.randi_range(0,TALES[index].size()-1)
	sky_chart = rng.randi_range(0,SKY_CHARTS.size()-1) if index == SKY else 0
	stroke.clear()
	_sky_hint = ""
	west = 0
	east = 0
	picked = {"chest":-1,"story":-1}
	_grid = null
	_clear_path()
	finished = false
	dialog = ""
	selection = 0
	_cursor = Vector2(-1,-1)
	_note = ""
	_note_left = 0.0
	_pulse_age = 2.0
	_clock = 0
	_camera()
	show()
	set_process(true)
	queue_redraw()


func can_stand(at: Vector2) -> bool:
	return _walker.player != null and _walker._can_stand(at)


func unlocked() -> bool:
	if index == SKY:
		return west != 0 and east != 0 and stroke.size() == SKY_CHARTS[sky_chart].stroke.size()
	return west != 0 and west == east


func reward() -> Dictionary:
	var result := {"coins":0,"heal":0,"potion":0,"relic":false}
	if unlocked():
		var gold: bool = stroke[0] == 0 if index == SKY else west == 1
		if gold: result.coins = 25
		else: result.heal = 15
	if picked.chest == 0: result.relic = true
	if picked.chest == 1: result.potion = 2
	if picked.story == 0: result.coins += TALES[index][tale][4]
	if picked.story == 1: result.heal += TALES[index][tale][5]
	return result


func _prop(id: String) -> Vector2:
	if index == 1 and SIDE_PROPS.has(id): return SIDE_PROPS[id]
	return sites[id] - Vector2(0,40)


func nearby() -> String:
	for id in _marks:
		if feet.distance_to(_prop(id)) <= REACH: return id
	return ""


func _camera() -> void:
	var span := VIEW.size / ZOOM
	camera_origin = (feet - span*0.5 - Vector2(0,22)).round().clamp(Vector2.ZERO, (MAP_SIZE-span).floor())


func advance(direction: Vector2, delta: float) -> void:
	if finished or not dialog.is_empty() or delta <= 0: return
	_walker._advance(direction,delta)
	_camera()


func _process(delta: float) -> void:
	if finished or not is_visible_in_tree(): return
	_clock += delta
	_note_left = maxf(0,_note_left-delta)
	_pulse_age += delta
	if dialog == "":
		var right := Input.is_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)
		var left := Input.is_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)
		var up := Input.is_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W)
		var down := Input.is_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)
		var direction := Vector2(int(right)-int(left),int(down)-int(up))
		if not direction.is_zero_approx(): _clear_path()
		if _path.is_empty(): advance(direction,minf(delta,0.08))
		else: _follow_path(minf(delta,0.08))
	queue_redraw()


func _clear_path() -> void:
	_path.clear()
	_destination = ""


func _notify(message: String) -> void:
	_note = message
	_note_left = 2.6
	queue_redraw()


func _ping(id: String, key: String) -> void:
	_pulse_at = _prop(id)
	_pulse_age = 0
	cue.emit(key)


func _back() -> void:
	finished = true
	set_process(false)
	_clear_path()
	backed.emit()


func _tune(id: String) -> void:
	var left := id == "west"
	if index == SKY:
		if left: west = 1
		else: east = 1
		_ping(id,"switch")
		if unlocked(): _notify("月轮已开，沿北面石阶离开。")
		elif west and east: _notify("两片星图合拢了，去中央星盘连线。")
		else: _notify("日晷显影。另一半藏在东面的月晷。" if left else "月晷显影。另一半藏在西面的日晷。")
		return
	if index == 0:
		if (west if left else east) != 0:
			_notify("钟声还在水里。去北边的水道吧。" if unlocked() else "另一半船身还没有回应。")
			return
		var tone := maxi(west,east)
		if tone == 0: tone = 1 if left else 2
		if left: west = tone
		else: east = tone
	else:
		if left: west = 1 if west != 1 else 2
		else: east = 2 if east != 2 else 1
	_ping(id,"switch")
	if unlocked():
		_notify(("双钟共鸣，北侧水道已开" if index == 0 else "星轨合拢，北侧星仪已启动") +
				("  ·  金币 +25" if west == 1 else "  ·  全队回复 15%"))
	elif index == 0:
		_notify("船首传来一声轻响，去敲帆钟。" if left else "船尾的锚链在晃，去敲锚钟。")
	elif west * east == 0:
		_notify("另一面镜子还没亮。去对岸的圆台。")
	else:
		_notify("两束光错开了。再转一格，或回对岸换色。")


func interact() -> void:
	if finished or dialog != "": return
	_clear_path()
	var id := nearby()
	_walker._stand()
	if id == "":
		_notify("靠近标记再互动，也可以点右上角的小图前往。")
		return
	_note_left = 0
	match id:
		"exit":
			if not unlocked():
				if index == SKY: _notify(_objective())
				else: _notify("风帆和锚上的两座钟还没共鸣。" if index == 0 else "星仪在等两束同色的光。")
				_ping(id,"sonar")
				return
			finished = true
			set_process(false)
			completed.emit(reward())
			return
		"west","east":
			_tune(id)
		"dial":
			_ping(id,"sonar")
			if not west or not east or unlocked():
				_notify(_objective())
			else:
				dialog = id
				_focus_star()
		"chest","story":
			if picked[id] != -1:
				_notify("只剩几粒闪亮的沙。" if id == "chest" else "回声已经散去。")
				return
			dialog = id
			selection = 0
			_ping(id,"sonar")
	queue_redraw()


func choose(option: int) -> void:
	if finished or dialog not in ["story","chest"] or option not in [0,1]: return
	var id := dialog
	dialog = ""
	picked[id] = option
	_ping(id,"chest" if id == "chest" else "sonar")
	var line: String = REPLIES[index][tale][option] if id == "story" else "已收入潜艇，离开本图时领取"
	_notify(line+"  ·  "+_benefit(id,option))


func _benefit(id: String, i: int) -> String:
	if id == "chest": return "遗物 +1" if i == 0 else "药水 +2"
	var entry: Array = TALES[index][tale]
	return "金币 +%d" % entry[4] if i == 0 else "全队回复 %d%%" % entry[5]


func _has_line(points: Array, a: int, b: int) -> bool:
	for i in points.size()-1:
		if (points[i] == a and points[i+1] == b) or (points[i] == b and points[i+1] == a):
			return true
	return false


func star_moves() -> Array:
	if stroke.is_empty(): return [0,3]
	var moves := []
	var last: int = stroke.back()
	for n in 6:
		if _has_line(SKY_CHARTS[sky_chart].stroke,last,n) and not _has_line(stroke,last,n):
			moves.append(n)
	return moves


func _focus_star() -> void:
	var moves := star_moves()
	selection = -1 if moves.is_empty() else moves[0]
	_sky_hint = "无路可走了，退回分岔点再试。" if moves.is_empty() else ""
	queue_redraw()


func trace_star(n: int) -> bool:
	if finished or dialog != "dial": return false
	if n not in star_moves():
		if stroke.is_empty(): _sky_hint = "起笔只能选日或月。"
		elif _has_line(stroke,stroke.back(),n): _sky_hint = "这条线已经亮了。可以先撤回。"
		else: _sky_hint = "沿虚线走，选一颗相连的星。"
		return false
	stroke.append(n)
	if not unlocked():
		_focus_star()
		cue.emit("switch")
	else:
		dialog = ""
		_ping("dial","sonar")
		_notify("星轨接通，北侧月轮开启  ·  "+("金币 +25" if stroke[0] == 0 else "全队回复 15%"))
	return true


func _rewind(all := false) -> void:
	if dialog != "dial" or stroke.is_empty(): return
	if all: stroke.clear()
	else: stroke.pop_back()
	_focus_star()
	cue.emit("switch")


func _star_at(at: Vector2) -> int:
	if stroke.is_empty():
		for side in 2:
			if SKY_STARTS[side].has_point(at): return 3*side
	for n in 6:
		if at.distance_to(SKY_CHARTS[sky_chart].points[n]) <= 38: return n
	return -1


func _dial_input(event: InputEvent) -> bool:
	if event is InputEventMouse:
		_cursor = event.position
		var n := _star_at(_cursor)
		if event is InputEventMouseMotion:
			if n in star_moves(): selection = n
			return false
		if not event is InputEventMouseButton or not event.pressed: return false
		if event.button_index == MOUSE_BUTTON_RIGHT: _rewind()
		elif event.button_index != MOUSE_BUTTON_LEFT: return false
		elif SKY_CLOSE.has_point(_cursor): dialog = ""
		elif SKY_RESET.has_point(_cursor): _rewind(true)
		elif SKY_UNDO.has_point(_cursor): _rewind()
		elif n >= 0: trace_star(n)
		return true
	if not event is InputEventKey or not event.pressed or event.echo: return false
	var key: Key = event.keycode if event.keycode else event.physical_keycode
	if key == KEY_ESCAPE: dialog = ""
	elif key == KEY_BACKSPACE: _rewind()
	elif key == KEY_R: _rewind(true)
	elif key in [KEY_LEFT,KEY_A,KEY_UP,KEY_W,KEY_RIGHT,KEY_D,KEY_DOWN,KEY_S]:
		var moves := star_moves()
		var step := -1 if key in [KEY_LEFT,KEY_A,KEY_UP,KEY_W] else 1
		if not moves.is_empty(): selection = moves[posmod(moves.find(selection)+step,moves.size())]
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE]:
		if selection >= 0: trace_star(selection)
	elif key >= KEY_1 and key <= KEY_6: trace_star(key-KEY_1)
	else: return false
	return true


func handle(event: InputEvent) -> bool:
	if finished: return false
	if dialog == "dial": return _dial_input(event)
	if event is InputEventMouse:
		_cursor = event.position
		if event is InputEventMouseMotion:
			if dialog != "":
				for i in 2:
					if CHOICES[i].has_point(_cursor): selection = i
			return false
		if not event is InputEventMouseButton or not event.pressed: return false
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if dialog != "": dialog = ""
			else: _clear_path()
			return true
		if event.button_index != MOUSE_BUTTON_LEFT: return false
		_click(_cursor)
		return true
	if not event is InputEventKey or not event.pressed or event.echo: return false
	var code: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	if code == KEY_ESCAPE:
		if dialog != "": dialog = ""
		else: _back()
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]:
		if dialog == "": interact()
		else: choose(selection)
	elif dialog != "" and code in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
		selection = 1-selection
	elif dialog != "" and code in [KEY_1,KEY_2]:
		choose(0 if code == KEY_1 else 1)
	else: return false
	return true


func _screen(at: Vector2) -> Vector2:
	return ((at-camera_origin)*ZOOM).round()


func _mini(at: Vector2) -> Vector2:
	return (MINIMAP.position+at/MAP_SIZE*MINIMAP.size).round()


# 只提示当前尚需处理的屏外目标。图标与点击共用位置，避开左上说明和海图。
func _bearings() -> Dictionary:
	var goals := ["exit"] if unlocked() else ["west","east"]
	if index == SKY and west and east and not unlocked(): goals = ["dial"]
	var boxes := {}
	for id in goals:
		if not unlocked() and west*east==0 and (west if id=="west" else east): continue
		var pos := _screen(_prop(id))
		if Rect2(52,106,1176,526).has_point(pos) and not (
				(pos.x < 482 and pos.y < 218) or (pos.x > 1024 and pos.y < 275)):
			continue
		var offset := pos-VIEW.get_center()
		var scale_to_edge := minf(538/maxf(absf(offset.x),1),260/maxf(absf(offset.y),1))
		var p := (VIEW.get_center()+offset*scale_to_edge).round()
		if p.x<538: p.y=maxf(205,p.y)
		if p.x>965: p.y=maxf(268,p.y)
		var box := Rect2(p-Vector2(77,22),Vector2(154,44))
		for other: Rect2 in boxes.values():
			if other.grow(6).intersects(box):
				box.position.y += 55 if p.y < 360 else -55
		boxes[id]=box
	return boxes


func _click(at: Vector2) -> void:
	if dialog != "":
		if CANCEL.has_point(at): dialog = ""
		for i in 2:
			if CHOICES[i].has_point(at): choose(i)
		return
	if RETURN.has_point(at):
		_back()
		return
	if ACTION.has_point(at) and nearby() != "":
		interact()
		return
	for i in 2:
		if EXTRAS[i].has_point(at):
			var id := "chest" if i == 0 else "story"
			if nearby() == id: interact()
			else: _go_to(id)
			return
	if MINIMAP.grow(6).has_point(at):
		for id in _marks:
			if _mini(_prop(id)).distance_to(at) <= 13:
				_go_to(id)
				return
		_plot((at-MINIMAP.position)/MINIMAP.size*MAP_SIZE)
		return
	var bearings := _bearings()
	for id in bearings:
		if bearings[id].has_point(at):
			_go_to(id)
			return
	for id in _marks:
		if Rect2(_screen(_prop(id))-Vector2(67,99),Vector2(134,111)).has_point(at):
			if id == nearby(): interact()
			else: _go_to(id)
			return
	_plot(camera_origin+at/ZOOM)


# 导航网格仅用于鼠标和测试，最后每一步仍由 Explorer 沿真实轮廓检测。
func _build_grid() -> void:
	# 天井的两条池背窄道在大网格中会断开，缩小采样间距，仍保留完整脚宽。
	var cell := SKY_CELL if index == SKY else CELL
	var half := cell*0.5
	var margins := [Vector2(6+half,0),Vector2(0,3+half),Vector2(4+half,2+half),Vector2(-4-half,2+half)]
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(Vector2i.ZERO,Vector2i(MAP_SIZE/cell))
	_grid.cell_size = Vector2.ONE * cell
	_grid.offset = Vector2.ONE * half
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for y in _grid.region.size.y:
		for x in _grid.region.size.x:
			var id := Vector2i(x,y)
			var p := _grid.get_point_position(id)
			if not _floor.can_walk(p):
				_grid.set_point_solid(id)
				continue
			# 脚底再加半格余量，避免网格两端都通，中间却藏着礁石的尖角。
			for margin in margins:
				if not _floor.can_walk(p+margin) or not _floor.can_walk(p-margin):
					_grid.set_point_solid(id)
					break


func _line_clear(a: Vector2,b: Vector2) -> bool:
	var samples := maxi(1,ceili(a.distance_to(b)/3.0))
	for i in range(1,samples+1):
		if not can_stand(a.lerp(b,float(i)/samples)): return false
	return true


func _node_near(at: Vector2, origin := Vector2i(-1,-1)) -> Vector2i:
	var center := Vector2i((at/_grid.cell_size).floor())
	var best := Vector2i(-1,-1)
	var length := 80.0
	for y in range(center.y-4,center.y+5):
		for x in range(center.x-4,center.x+5):
			var id := Vector2i(x,y)
			if not _grid.is_in_boundsv(id) or _grid.is_point_solid(id): continue
			var p := _grid.get_point_position(id)
			if p.distance_to(at) < length and _line_clear(at,p):
				if origin.x >= 0 and _grid.get_id_path(origin,id).is_empty(): continue
				best = id
				length = p.distance_to(at)
	return best


func _plot(at: Vector2) -> bool:
	_clear_path()
	if not can_stand(at):
		_notify("这里无法落脚，试试附近的空地。")
		return false
	if not _line_clear(feet,at):
		if not _grid: _build_grid()
		var start := _node_near(feet)
		var end := _node_near(at)
		if start.x < 0 or end.x < 0:
			_notify("没有找到可走的路，试试旁边的空地。")
			return false
		var path := _grid.get_point_path(start,end)
		if path.is_empty():
			# 内凹处最靠近的格子可能与整片甲板隔开一格，改用相邻且可直达的连通格。
			var origin := _node_near(sites.spawn)
			start = _node_near(feet,origin)
			end = _node_near(at,origin)
			if start.x >= 0 and end.x >= 0: path = _grid.get_point_path(start,end)
		if path.is_empty():
			_notify("没有找到可走的路，试试旁边的空地。")
			return false
		var last := feet
		for i in path.size():
			if i+1 < path.size() and _line_clear(last,path[i+1]): continue
			_path.append(path[i])
			last = path[i]
	_path.append(at)
	_note_left = 0
	return true


func _go_to(id: String) -> bool:
	if not sites.has(id) or not _plot(sites[id]): return false
	_destination = id
	return true


func _follow_path(delta: float) -> void:
	while not _path.is_empty() and feet.distance_to(_path[0]) < 0.4:
		_path.remove_at(0)
	if _path.is_empty():
		_clear_path()
		_walker._stand()
		return
	# 鼠标路线预先绕过了障碍。按像素推进，避免手动滑移的提前转向把人推离窄道终点。
	var target := _path[0]
	var distance := feet.distance_to(target)
	var budget := minf(distance,delta*_walker.MOVE_SPEED)
	var steps := maxi(1,ceili(budget))
	for i in steps:
		advance(target-feet,budget/steps/_walker.MOVE_SPEED)
	if feet.distance_to(target) >= distance-0.01:
		_clear_path()
		_notify("前面被挡住了，换个方向试试。")


## 可复测路径。跟随点击路线走到实际落脚点，不调整机关或直接写脚底。
func walk_to(id: String, hz := 60) -> bool:
	if finished or dialog != "" or hz <= 0 or not _go_to(id): return false
	for frame in 24*hz:
		if _path.is_empty(): break
		_follow_path(1.0/hz)
		if not can_stand(feet): return false
	return feet.distance_to(sites[id]) < 1.0


func auto_complete(with_extras := true) -> bool:
	if finished or dialog != "": return false
	if with_extras:
		for id in ["chest","story"]:
			if picked[id] != -1: continue
			if not walk_to(id): return false
			interact()
			choose(0 if id == "chest" else 1)
	for id in ["west","east"]:
		if not walk_to(id): return false
		if (west if id == "west" else east) == 0: interact()
		if index == 1 and id == "east" and not unlocked(): interact()
	if index == SKY and not unlocked():
		if not walk_to("dial"): return false
		interact()
		_rewind(true)
		for n in SKY_CHARTS[sky_chart].stroke:
			if not trace_star(n): return false
	if not unlocked() or not walk_to("exit"): return false
	interact()
	return finished


func _draw() -> void:
	if not _texture: return
	draw_texture_rect(_texture,Rect2(-camera_origin*ZOOM,MAP_SIZE*ZOOM),false)
	_water()
	if index == 1: _beams()
	if index == SKY: _stardust()
	_trail()
	for id in _marks:
		if _prop(id).y <= feet.y: _object(id)
	_diver()
	for id in _marks:
		if _prop(id).y > feet.y: _object(id)
		_nameplate(id)
	_hud()
	if dialog == "dial": _star_panel()
	elif dialog != "": _choices()


func _diver() -> void:
	var pos := _screen(feet)
	var sprite := _walker._sprite
	draw_set_transform(pos,0,Vector2(1.0,0.31))
	draw_circle(Vector2(0,-2),22,Color("02112d65"))
	draw_circle(Vector2(0,-2),14,Color("06183067"))
	draw_set_transform(Vector2.ZERO)
	var glass := pos-Vector2(0,54)
	draw_circle(glass,29,Color("96fbff23"))
	draw_texture_rect_region(sprite.texture,Rect2(pos-Vector2(24,46)*ZOOM,Vector2(48,48)*ZOOM),
			Rect2(Vector2(sprite.frame_coords)*48,Vector2(48,48)))
	draw_arc(glass,29,0,TAU,24,Color("16446988"),3)
	draw_arc(glass,28,-PI*0.95,0.7,18,Color("adffffbc"),2)
	draw_arc(glass,25,-2.56,-1.99,5,WHITE,3)
	draw_arc(glass,25,0.09,0.92,6,CYAN,2)
	for i in 3:
		var t := fmod(_clock*0.54+i/3.0,1.0)
		_bubble(glass+Vector2(22+sin(8*t)*6,-18-65*t),2+i,1.0-t)


func _bubble(at: Vector2, radius: float, opacity: float) -> void:
	at = at.round()
	draw_arc(at,radius,0,TAU,10,Color(CYAN,opacity*0.66),1.4)
	draw_rect(Rect2(at-Vector2(1,radius),Vector2(2,2)),Color(WHITE,opacity))


func _water() -> void:
	# 气泡随水上升，星砂锚定在海床，移动镜头时不跟随屏幕。
	for i in 128:
		var t := _clock*0.085 + i*0.47
		var at := _screen(Vector2(fmod(i*317.35,1536.0)+8*sin(t*6),fposmod(i*193.22-t*282,1024)))
		if not VIEW.has_point(at): continue
		var fade := 0.48+0.24*sin(t*7)
		if i%5 == 0: _bubble(at,2+i%4,fade)
		else: draw_rect(Rect2(at,Vector2.ONE*(1+i%3)),Color(WHITE,fade))
	for i in 90:
		var a := sin(i*17.0+_clock*(1.1+0.03*(i%19)))
		if a < 0.8: continue
		var point := _screen(Vector2(fmod(53+i*211.6,1536.0),fmod(431+i*107.3,1024.0)))
		if VIEW.has_point(point): star(point,5+3*a,Color(WHITE,(a-0.8)*3.6))
	if _pulse_age < 1.1:
		var p := _screen(_pulse_at)
		for i in 2:
			var t := _pulse_age-i*0.18
			if t >= 0 and t < 0.82:
				draw_arc(p,15+148*t,0,TAU,44,Color(CYAN,0.95-t),3)
				draw_arc(p,12+148*t,0,TAU,44,Color(WHITE,0.84-t),1)


func _beams() -> void:
	for id in ["west","east"]:
		var tint := west if id == "west" else east
		if tint == 0: continue
		var hue := GOLD if tint == 1 else CYAN
		var side := -1 if id == "west" else 1
		var line := PackedVector2Array([
			_screen(_prop(id)),_screen(Vector2(770+side*162,651)),
			_screen(Vector2(770,513)),_screen(Vector2(770,259)),
			_screen(Vector2(770,137))])
		draw_polyline(line,Color(hue,0.17),13)
		draw_polyline(line,Color(hue,0.47),5)
		draw_polyline(line,Color(WHITE,0.72),1.5)
		for i in line.size()-1:
			var t := fmod(_clock*0.65 + 0.3*i,1.0)
			diamond(line[i].lerp(line[i+1],t),5,hue)
	if unlocked():
		var lens := _screen(Vector2(770,137))
		var tone := GOLD if west == 1 else CYAN
		draw_circle(lens,69,Color(tone,0.16))
		for i in 3:
			var start := TAU*i/3+_clock*0.8
			draw_arc(lens,68,start,start+1.34,15,tone,3)
			diamond(lens+Vector2.from_angle(start)*68,6,WHITE)


# 古星盘两半分别回应日晷与月晷。石盘齐地，可从中间穿行。
func _stardust() -> void:
	var dial := _screen(_prop("dial"))
	for side in 2:
		if not (west if side == 0 else east): continue
		var tone := GOLD if side == 0 else CYAN
		var start := PI/2 if side == 0 else -PI/2
		draw_set_transform(dial,0,Vector2(1,0.68))
		draw_arc(Vector2.ZERO,181,start,start+PI,48,Color(tone,0.3),10)
		draw_arc(Vector2.ZERO,181,start,start+PI,48,tone,3)
		for i in 5:
			var angle := start+PI*fmod(i*0.2+0.1*_clock,1.0)
			diamond(Vector2.from_angle(angle)*181,6,WHITE)
		draw_set_transform(Vector2.ZERO)
		var point := _screen(_prop("west" if side == 0 else "east"))
		for i in 24:
			var u := fmod(_clock*0.22+i/24.0,1.0)
			var p := point.lerp(dial,u)+Vector2(0,sin(5*u+side)*42-27*sin(PI*u))
			if VIEW.has_point(p): star(p,2+i%4,Color(tone,0.82))
	if unlocked():
		# 将实际笔画留在石盘上，回到天井仍能看见自己画出的星图。
		var points: Array = SKY_CHARTS[sky_chart].points
		var ink := PackedVector2Array()
		for n in stroke:
			ink.append((dial+(points[n]-Vector2(395,350))*Vector2(0.56,0.4)).round())
		draw_polyline(ink,Color("122c5eb0"),8)
		draw_polyline(ink,FOAM,3)
		for p in ink:
			diamond(p,9,NAVY)
			star(p,7,WHITE)
		var pearl := _screen(Vector2(772,118))
		draw_circle(pearl,57,Color(GOLD,0.15))
		for i in 12:
			var a := _clock*0.48+i*TAU/12
			star(pearl+Vector2.from_angle(a)*(64+9*sin(3*a)),4+i%3,WHITE)
		for i in 42:
			var t := fmod(_clock*0.33+i*0.377,1.0)
			var p := pearl+Vector2((1-t)*105*sin(i*2.4),206*(1-t))
			diamond(p.round(),2+i%4,Color(GOLD,sin(PI*t)))


func _luminary(p: Vector2, sun: bool, r: float) -> void:
	if sun:
		for i in 8:
			var axis := Vector2.from_angle(TAU*i/8.0)
			draw_line(p+axis*0.76*r,p+axis*r,GOLD,3)
		draw_circle(p,r*0.61,GOLD)
		draw_circle(p-Vector2.ONE*0.09*r,r*0.39,WHITE)
	else:
		draw_circle(p,r*0.85,CYAN)
		draw_circle(p+Vector2(0.31,-0.25)*r,r*0.72,NAVY)
		star(p+Vector2(0.26,-0.13)*r,r*0.31,WHITE)


func _astrolabe(id: String, base: Vector2, bob: float) -> void:
	if id == "exit":
		# 封印随一笔连星解除，露出原画的月轮和石阶。
		var tint := FOAM if unlocked() else GOLD
		for side in [-1,1]:
			var pin := base+Vector2(83*side,-12)
			diamond(pin,13,NAVY)
			diamond(pin,10,tint)
			diamond(pin,5,WHITE)
			if unlocked():
				for i in 7:
					var t := fmod(_clock*0.7+i/7.0,1.0)
					star(pin+Vector2(4*sin(9*t),-t*92),5,Color(FOAM,1-t))
		if not unlocked():
			draw_line(base+Vector2(-79,-12),base+Vector2(79,-12),NAVY,5)
			for i in range(-70,71,10): diamond(base+Vector2(i,-12),3,GOLD)
		else:
			for i in 2:
				var tip := base+Vector2(0,-16+bob-i*12)
				draw_polyline(PackedVector2Array([tip+Vector2(-16,9),tip,tip+Vector2(16,9)]),NAVY,7)
				draw_polyline(PackedVector2Array([tip+Vector2(-16,9),tip,tip+Vector2(16,9)]),FOAM,4)
		return
	var sun := id == "west"
	var lit := west if sun else east
	var color := GOLD if sun else CYAN
	var p := base+Vector2(0,-39+bob)
	plaque(Rect2(base-Vector2(25,14),Vector2(50,19)),NAVY,4)
	plaque(Rect2(base-Vector2(22,12),Vector2(44,14)),BRASS,4)
	draw_rect(Rect2(base-Vector2(19,11),Vector2(38,5)),PAPER)
	draw_circle(p,30,NAVY)
	draw_arc(p,27,0,TAU,24,BRASS,4)
	draw_arc(p,23,0,TAU,24,color,2)
	_luminary(p,sun,18)
	for i in 6:
		var angle := TAU*i/6+_clock*(0.62 if lit else 0.12)
		var pin := p+Vector2.from_angle(angle)*(35 if lit else 27)
		diamond(pin,5,NAVY)
		diamond(pin,3,color)
	if lit: star(p+Vector2(19,-23),7,WHITE)


func _trail() -> void:
	if _path.is_empty(): return
	var here := _screen(feet)
	for p in _path:
		var end := _screen(p)
		var length := here.distance_to(end)
		for i in range(0,ceili(length),28):
			var dot := (here+here.direction_to(end)*(i+fmod(_clock*34,23))).round()
			if VIEW.has_point(dot):
				diamond(dot,4,Color("133552aa"))
				diamond(dot,2.5,WHITE)
		here = end
	draw_arc(here,12,0,TAU,18,FOAM,3)


func _hue(id: String) -> Color:
	if index == SKY:
		if id == "west": return GOLD
		if id == "east": return CYAN
		if id == "dial": return FOAM if unlocked() else (WHITE if west and east else MIST)
	match id:
		"west","east":
			var n := west if id == "west" else east
			if n != 0: return GOLD if n == 1 else CYAN
			if index == 0:
				if west+east != 0: return GOLD if west+east == 1 else CYAN
				return GOLD if id == "west" else CYAN
			return WHITE
		"chest": return GOLD if picked.chest == -1 else MIST
		"story": return VIOLET if picked.story == -1 else MIST
	return FOAM if unlocked() else MIST


func _label(id: String) -> String:
	if index == SKY:
		if id == "west": return "日晷 · 已拓" if west else "日晷"
		if id == "east": return "月晷 · 已拓" if east else "月晷"
		if id == "dial": return "星盘 · 已连" if unlocked() else "星盘"
		if id == "exit": return "月轮出口" if unlocked() else "月轮 · 未启"
	match id:
		"west","east":
			var n := west if id == "west" else east
			var side := "西" if id == "west" else "东"
			if index == 0:
				return ("锚钟" if id == "west" else "帆钟") + (" · 已响" if n else "")
			return side + "镜" + [""," · 金"," · 蓝"][n]
		"chest": return "宝匣" if picked.chest == -1 else "已取"
		"story": return "回声" if picked.story == -1 else "已听"
	return "出口" if unlocked() else "出口 · 未启"


func _object(id: String) -> void:
	if id == "dial": return
	var base := _screen(_prop(id))
	if not VIEW.grow(120).has_point(base): return
	var color := _hue(id)
	var p := base - Vector2(0,31)
	var bob := roundf(3*sin(_clock*2 + 0.02*base.x))
	draw_set_transform(base,0,Vector2(1,0.35))
	draw_circle(Vector2.ZERO,31,Color("09233b77"))
	draw_arc(Vector2.ZERO,34+bob,0,TAU,23,Color(color,0.86),3)
	draw_set_transform(Vector2.ZERO)
	if index == SKY and id in ["west","east","exit"]:
		_astrolabe(id,base,bob)
	elif id in ["west","east"]:
		# 镶铜底座和随钟声摆动的钟舌。
		for i in 3:
			var bar := Rect2(base+Vector2(-23+3*i,-9-6*i),Vector2(46-6*i,10))
			plaque(bar,NAVY,3)
			plaque(bar.grow(-2),[BRASS,SEA,GOLD][i],2)
		var n := west if id == "west" else east
		draw_circle(p,29,Color(color,0.19 if not n else 0.34))
		if index == 0:
			draw_arc(p,24,PI,TAU,14,INK,8)
			draw_arc(p,24,PI,TAU,14,color,4)
			for x in [-24,24]:
				draw_rect(Rect2(p.x+x-3,p.y,6,21),INK)
				draw_rect(Rect2(p.x+x-2,p.y,3,19),BRASS)
			var swing := 0.0
			if _pulse_at == _prop(id) and _pulse_age < 1.0:
				swing = sin(_pulse_age*19)*(1.0-_pulse_age)*0.6
			draw_set_transform(p+Vector2(0,-17),swing)
			bell(Vector2(0,16),2)
			draw_set_transform(Vector2.ZERO)
			diamond(p+Vector2(0,-24),6,color)
		else:
			draw_circle(p,24,INK)
			draw_circle(p,21,BRASS)
			draw_circle(p,18,WHITE)
			draw_circle(p,16,SEA if n == 0 else color)
			draw_circle(p,12,NAVY if not n else color.darkened(0.22))
			draw_arc(p,12,3.46,4.55,7,WHITE,3)
			var angle := [0.0,PI/4.0,-PI/4.0][n] as float
			var axis := Vector2.from_angle(angle)
			draw_line(p-axis*25,p+axis*25,INK,7)
			draw_line(p-axis*25,p+axis*25,GOLD,3)
			for s in [-1,1]: diamond(p+axis*s*26,6,color)
		if n: star(p+Vector2(15,-11+bob),5,WHITE)
	elif id == "chest":
		_chest(base,picked.chest >= 0)
	elif id == "story":
		_message(base,bob,picked.story >= 0)
	else:
		# 两只浮标夹着上升的水流。关闭时横索可见。
		draw_set_transform(base,0,Vector2(1,0.37))
		for i in 3:
			var t := fmod(_clock*0.56+i/3.0,1.0)
			draw_arc(Vector2.ZERO,28+t*33,0,TAU,36,Color(color,0.84-t*0.83),3)
		draw_set_transform(Vector2.ZERO)
		for side in [-1,1]:
			var at := base+Vector2(38*side,-28)
			plaque(Rect2(at-Vector2(7,0),Vector2(14,34)),INK,3)
			draw_rect(Rect2(at.x-3,at.y,6,32),BRASS)
			diamond(at,13,NAVY)
			diamond(at,10,GOLD)
			diamond(at,7,color if unlocked() else REEF)
		if unlocked():
			for i in 3:
				var tip := p+Vector2(0,bob-i*10+13)
				draw_polyline(PackedVector2Array([tip+Vector2(-12,7),tip,tip+Vector2(12,7)]),FOAM,4)
		else:
			draw_line(p+Vector2(-37,8),p+Vector2(37,8),NAVY,6)
			for i in range(-32,33,8): draw_rect(Rect2(p+Vector2(i-2,6),Vector2(5,4)),GOLD)
			diamond(p+Vector2(0,8),12,NAVY)
			diamond(p+Vector2(0,8),7,GOLD)


func _chest(at: Vector2, empty: bool) -> void:
	var top := at-Vector2(0,29 if not empty else 41)
	plaque(Rect2(top-Vector2(26,13),Vector2(52,26)),NAVY,6)
	plaque(Rect2(top-Vector2(23,10),Vector2(46,20)),GOLD,5)
	plaque(Rect2(top-Vector2(20,7),Vector2(40,14)),REEF if empty else CORAL,3)
	if empty: draw_rect(Rect2(at-Vector2(22,32),Vector2(44,12)),NAVY)
	plaque(Rect2(at-Vector2(26,23),Vector2(52,25)),NAVY,4)
	draw_rect(Rect2(at-Vector2(23,20),Vector2(46,18)),BRASS)
	draw_rect(Rect2(at-Vector2(21,18),Vector2(42,13)),REEF)
	for s in [-1,1]: draw_rect(Rect2(at+Vector2(s*15-2,-19),Vector2(4,14)),GOLD)
	draw_rect(Rect2(at-Vector2(24,22),Vector2(48,4)),GOLD)
	diamond(at-Vector2(0,18),8,GOLD)
	diamond(at-Vector2(0,18),4,CYAN if not empty else INK)
	if not empty: star(at+Vector2(17,-42),5+sin(_clock*4)*3,WHITE)


func _message(base: Vector2, bob: float, read: bool) -> void:
	var p := base+Vector2(0,-31+bob)
	draw_circle(p,28,Color("422a6bc0"))
	draw_arc(p,26,0,TAU,22,LILAC,3)
	draw_arc(p,23,3.66,4.96,8,WHITE,2)
	draw_set_transform(p,0.42)
	plaque(Rect2(-9,-10,18,27),INK,4)
	plaque(Rect2(-7,-8,14,23),VIOLET,3)
	draw_rect(Rect2(-5,-14,10,8),VIOLET)
	draw_rect(Rect2(-6,-18,12,6),BRASS)
	draw_rect(Rect2(-4,-5,8,16),PAPER)
	for y in [-1,3,7]: draw_rect(Rect2(-2,y,5,1),BRASS)
	draw_set_transform(Vector2.ZERO)
	if not read:
		star(p+Vector2(22,-15),7,WHITE)
		star(p+Vector2(-23,10),4,VIOLET)


func _plate(rect: Rect2, fill := GLASS, edge := Color("52959f")) -> void:
	plaque(Rect2(rect.position+Vector2(0,3),rect.size),Color("05182c70"),8)
	plaque(rect,NAVY,8)
	plaque(rect.grow(-1),edge,7)
	plaque(rect.grow(-3),fill,5)


func _nameplate(id: String) -> void:
	var pos := _screen(_prop(id))-Vector2(0,84)
	if pos.distance_to(_screen(feet)-Vector2(0,50)) < 74: pos.y += 127
	if not VIEW.has_point(pos): return
	var label := _label(id)
	var w := heavy.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+28
	_plate(Rect2(pos-Vector2(w/2,17),Vector2(w,34)),GLASS,_hue(id))
	caption(label,pos,17,_hue(id))


func _text(value: String, center: Vector2, width: float, px: int, color: Color, font: Font = null) -> void:
	if not font: font = heavy
	while px > 14 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > width: px -= 1
	caption(value,center,px,color,font)


func _objective() -> String:
	if index == SKY:
		if unlocked(): return "月轮已开，沿北侧石阶离开或继续探索"
		if west and east: return "回中央星盘，将星轨一笔连完"
		if west: return "去东边的月晷拓下另一半星图"
		if east: return "去西边的日晷拓下另一半星图"
		return "拓下日晷和月晷的星图，再到中央星盘连线"
	if unlocked(): return "前往北侧水道，或寻找宝匣和回声" if not index else "前往北侧星仪，或继续探索"
	if index == 0:
		if west != 0: return "去船首敲响帆钟，让两座钟共鸣"
		if east != 0: return "去船尾敲响锚钟，让两座钟共鸣"
		return "先敲锚钟得 25 金币，先敲帆钟全队回复 15%"
	if west*east != 0: return "光束错开了，再转任意一面镜子"
	return "两镜同色。金得 25 金币，蓝全队回复 15%"


func _action_label(id: String) -> String:
	if id == "exit":
		if not unlocked(): return "查看出口"
		return "从出口离开并领取收获" if not picked.values().has(-1) else "离开并结算 · 还有可选探索"
	if id == "chest": return "开启宝匣" if picked.chest == -1 else "宝匣已空"
	if id == "story": return "倾听回声" if picked.story == -1 else "回声已散"
	if index == SKY:
		if id == "dial":
			if unlocked(): return "星轨已连通"
			if not west or not east: return "查看星盘 · 尚缺星图"
			return "在星盘上连线" if stroke.is_empty() else "继续上次的连线"
		return _label(id) if (west if id == "west" else east) else "拓下"+_label(id)+"上的星图"
	var n := west if id == "west" else east
	if index == 0:
		if n: return _label(id)
		var first := "金币 +25" if id == "west" else "全队回复 15%"
		return "敲响"+_label(id) + ("  ·  "+first if west+east==0 else "  ·  开启出口")
	var next := (1 if n != 1 else 2) if id == "west" else (2 if n != 2 else 1)
	return "转动" + ("西镜" if id == "west" else "东镜") + ("  ·  调成金光" if next == 1 else "  ·  调成蓝光")


func _hud() -> void:
	var bearings := _bearings()
	for id in bearings:
		var box: Rect2 = bearings[id]
		var color := _hue(id)
		var dir := feet.direction_to(_prop(id))
		var center := box.get_center()
		var tip := center-Vector2(52,0)+dir*11
		var root := center-Vector2(52,0)-dir*8
		_plate(box,BLUE if box.has_point(_cursor) else GLASS,color)
		draw_colored_polygon(PackedVector2Array([tip,root+dir.orthogonal()*8,
				root+dir*5,root-dir.orthogonal()*8]),color)
		_text(_label(id),center+Vector2(16,0),106,18,color)
	var reached := nearby()
	var total := int(west > 0)+int(east > 0)
	var progress := ("钟声  %d / 2" if index == 0 else "光束  %d / 2") % total
	if index == SKY: progress = "星图  %d / 2" % total if total < 2 else "一笔连星"
	if unlocked(): progress = "出口已开"
	_plate(Rect2(20,18,429,99))
	diamond(Vector2(48,48),13,GOLD)
	diamond(Vector2(48,48),9,SEA)
	star(Vector2(48,48),6,WHITE)
	var width := heavy.get_string_size(NAMES[index],HORIZONTAL_ALIGNMENT_LEFT,-1,25).x
	caption(NAMES[index],Vector2(74+width*0.5,47),25,WHITE)
	plaque(Rect2(311,32,120,32),Color("175758") if unlocked() else BLUE,5)
	caption(progress,Vector2(371,48),17,FOAM if unlocked() else GOLD)
	draw_rect(Rect2(38,70,392,1),Color("377186"))
	_text(_objective(),Vector2(234,91),395,18,PAPER,regular)
	var bag := reward()
	var list := PackedStringArray()
	if bag.coins: list.append("金币 +%d" % bag.coins)
	if bag.heal: list.append("回复 %d%%" % bag.heal)
	if bag.relic: list.append("遗物 +1")
	if bag.potion: list.append("药水 +%d" % bag.potion)
	if not list.is_empty():
		var items := "待领    "+"   ·   ".join(list)
		var w := minf(429,heavy.get_string_size(items,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+32)
		_plate(Rect2(20,125,w,39),GLASS,Color("367683"))
		_text(items,Vector2(20+w/2,144),w-20,16,FOAM)
	_map()
	_plate(RETURN,BLUE if RETURN.has_point(_cursor) else GLASS)
	caption("Esc  返回航线",RETURN.get_center(),17,WHITE)
	if RETURN.has_point(_cursor):
		_plate(Rect2(1009,213,252,37))
		caption("返回后本图将重新探索",Vector2(1135,231),16,PAPER)
	for i in 2:
		var id := "chest" if i == 0 else "story"
		var box: Rect2 = EXTRAS[i]
		var tint := _hue(id)
		_plate(box,BLUE if box.has_point(_cursor) else GLASS,tint if picked[id] == -1 else SEA)
		diamond(box.position+Vector2(21,24),7,tint)
		caption(("宝匣" if i == 0 else "回声")+("  0/1" if picked[id] == -1 else "  1/1"),
				box.get_center()+Vector2(10,0),17,tint)
	if reached != "":
		_plate(ACTION,REEF if not ACTION.has_point(_cursor) else BLUE,GOLD)
		plaque(Rect2(428,643,49,34),GOLD,5)
		caption("E",Vector2(453,660),21,INK)
		_text(_action_label(reached),Vector2(668,660),355,21,WHITE)
	else:
		_plate(Rect2(21,647,451,48))
		caption("方向键 / WASD  移动     E  互动     点小图寻路",Vector2(246,671),17,WHITE)
	if _note_left > 0:
		var w := minf(622,heavy.get_string_size(_note,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+48)
		_plate(Rect2(640-w/2,561,w,48),GLASS,FOAM)
		_text(_note,Vector2(640,585),w-28,18,WHITE)


func _map() -> void:
	_plate(MINIMAP.grow(6))
	draw_texture_rect(_texture,MINIMAP,false,Color("8aafc0"))
	var rect := Rect2(_mini(camera_origin),VIEW.size/ZOOM/MAP_SIZE*MINIMAP.size)
	draw_rect(rect,Color("fff5d42e"))
	draw_rect(rect,Color("fff5d4af"),false,1)
	var focus := _destination
	for id in _marks:
		var at := _mini(_prop(id))
		var color := _hue(id)
		var hit := at.distance_to(_cursor) <= 13
		if hit: focus = id
		if hit or _destination == id:
			draw_arc(at,12,0,TAU,20,WHITE,2)
		draw_circle(at,9,NAVY)
		draw_circle(at,8,color)
		draw_circle(at,6,BLUE)
		var mark: String = MAP_MARKS[index][_marks.find(id)]
		if id in picked and picked[id] >= 0: mark = "·"
		caption(mark,at,12,color)
	var point := _mini(feet)
	draw_circle(point,5.5,NAVY)
	draw_circle(point,4,Color("ff6f46"))
	draw_circle(point,2,WHITE)
	if focus != "":
		var value := ("前往  " if _destination != focus else "寻路  ")+_label(focus)
		_plate(Rect2(879,33,175,38))
		_text(value,Vector2(966,52),157,16,_hue(focus))


func _draw_constellation(points: Array, track: Array, moves: Array) -> void:
	for i in track.size()-1:
		var a: Vector2 = points[track[i]]
		var b: Vector2 = points[track[i+1]]
		if _has_line(stroke,track[i],track[i+1]):
			draw_line(a,b,Color("1f606f"),9)
			draw_line(a,b,FOAM,4)
			draw_line(a,b,WHITE,1)
			star(a.lerp(b,fmod(0.56*_clock+i*0.24,1.0)),6,WHITE)
		else:
			var focus: bool = not stroke.is_empty() and (
				(stroke.back()==track[i] and selection==track[i+1]) or
				(stroke.back()==track[i+1] and selection==track[i]))
			draw_dashed_line(a,b,GOLD if focus else Color("91b2d0"),4 if focus else 2,9.0)
	for i in points.size():
		var p: Vector2 = points[i]
		var on := i in stroke
		var tone := GOLD if i == 0 else (CYAN if i == 3 else (FOAM if on else MIST))
		if not stroke.is_empty() and i == stroke.back():
			for j in 8:
				var dir := Vector2.from_angle(TAU*j/8+_clock*0.6)
				diamond(p+dir*38,4,FOAM)
		if i in moves:
			draw_circle(p,37,Color(tone,0.16))
			draw_arc(p,34,0,TAU,28,WHITE if selection == i else Color(tone,0.65),2)
		if selection == i:
			for j in 4:
				var a := TAU*j/4
				draw_arc(p,42+sin(4*_clock)*2,a-0.4,a+0.4,8,GOLD,4)
		draw_circle(p,29,NAVY)
		draw_circle(p,26,tone if on or i in moves else Color("58738e"))
		draw_circle(p,23,NAVY)
		if i==0 or i==3:
			_luminary(p,i==0,20)
		else:
			diamond(p,18,Color("225366") if on else BLUE)
			caption(str(i+1),p,19,WHITE)
		if i==0 or i==3:
			var label := p+Vector2(0,55)
			plaque(Rect2(label-Vector2(31,13),Vector2(62,26)),NAVY,5)
			caption("1  日" if i==0 else "4  月",label,16,tone)


func _star_panel() -> void:
	var chart: Dictionary = SKY_CHARTS[sky_chart]
	var center := Vector2(395,350)
	var moves := star_moves()
	draw_rect(VIEW,Color("031327bb"))
	panel(Rect2(89,46,1102,628),NAVY,Color("bf9954"))
	# 外盘刻度固定，内盘缓转。节点和点击区一直对齐。
	draw_circle(center,271,Color("0e3251"))
	draw_circle(center,256,Color("0c2444"))
	draw_circle(center,185,Color("102949"))
	for i in 112:
		var p := center+Vector2.from_angle(i*2.40)*sqrt(i/112.0)*251
		draw_rect(Rect2(p.round(),Vector2.ONE*(i%3+1)),Color(MIST,0.35+0.14*sin(i+_clock)))
	for r in [183,252,265]:
		draw_arc(center,r,0,TAU,96,Color("35627a") if r == 183 else Color("98714f"),2)
	for i in 72:
		var v := Vector2.from_angle(TAU*i/72)
		draw_line(center+v*255,center+v*(266 if i%3==0 else 260),GOLD if i%3==0 else MIST,2)
	for i in 4:
		var a := i*PI/2+0.07*_clock
		draw_arc(center,183,a-0.52,a+0.37,22,Color("5698ae"),2)
		diamond(center+Vector2.from_angle(a)*183,5,FOAM)
	_draw_constellation(chart.points,chart.stroke,moves)
	draw_rect(Rect2(691,106,2,489),Color("295166"))
	for y in [102,599]: diamond(Vector2(692,y),6,GOLD)
	caption("星砂天井   /   一笔连星",Vector2(906,96),17,GOLD)
	caption(chart.name+"星图",Vector2(906,139),31,WHITE,title_face)
	_text("选日或月起笔，沿虚线连到相邻的星。",Vector2(906,191),399,20,PAPER,regular)
	_text("每条线只走一次，星点可以重复。",Vector2(906,222),399,20,PAPER,regular)
	for side in 2:
		var box: Rect2 = SKY_STARTS[side]
		var tone := GOLD if side == 0 else CYAN
		var start := selection if stroke.is_empty() else stroke[0]
		var active: bool = (0 if side == 0 else 3) == start
		_plate(box,BLUE if active else NAVY,tone if active else REEF)
		_luminary(box.position+Vector2(28,31),side==0,16)
		caption("日  ·  起笔" if side==0 else "月  ·  起笔",box.position+Vector2(99,19),15,tone)
		caption("金币 +25" if side==0 else "全队回复 15%",box.position+Vector2(99,43),16,WHITE)
	var count := maxi(0,stroke.size()-1)
	var total: int = chart.stroke.size()-1
	caption("已连星轨    %d / %d" % [count,total],Vector2(906,348),18,FOAM)
	for i in total:
		var pos := Vector2(906+(i-(total-1)*0.5)*37,378)
		diamond(pos,8,FOAM if i<count else Color("507189"))
		if i>=count: diamond(pos,5,NAVY)
	var line := _sky_hint
	if line == "":
		if stroke.is_empty(): line = "先选起点，决定本图收获"
		else: line = "当前第 %d 星，亮圈内的星可以连接" % (stroke.back()+1)
	_text(line,Vector2(906,425),395,18,GOLD if _sky_hint else WHITE)
	for button in [SKY_UNDO,SKY_RESET,SKY_CLOSE]:
		_plate(button,BLUE if button.has_point(_cursor) else GLASS)
	caption("撤回  退格",SKY_UNDO.get_center(),18,WHITE)
	caption("重来  R",SKY_RESET.get_center(),18,WHITE)
	caption("Esc   暂离星盘，保留连线",SKY_CLOSE.get_center(),17,FOAM)
	caption("点星或按 1 – 6    ·    方向键选择    Enter 连线    ·    右键或退格撤回",Vector2(640,635),17,MIST,regular)


func _choices() -> void:
	var chest := dialog == "chest"
	var info: Array = LOOT[index] if chest else TALES[index][tale]
	var tint := GOLD if chest else VIOLET
	draw_rect(VIEW,Color("05182e98"))
	panel(Rect2(248,161,784,400),NAVY,tint)
	if chest: _chest(Vector2(640,210),false)
	else: _message(Vector2(640,228),0,false)
	caption(info[0],Vector2(640,254),29,WHITE)
	for side in [-1,1]:
		draw_rect(Rect2(640+side*216-46,255,92,2),Color(tint,0.5))
		diamond(Vector2(640+side*154,256),6,tint)
	_text(info[1],Vector2(640,310),709,21,PAPER,regular)
	var prompt := "只能拿一份  ·  遗物在通关时额外结算" if chest else "选择如何回应  ·  离开本图时领取"
	caption(prompt,Vector2(640,346),16,MIST,regular)
	for i in 2:
		var box: Rect2 = CHOICES[i]
		var active := selection == i
		_plate(box,Color("15525f") if active else BLUE,tint if active else Color("377283"))
		plaque(Rect2(box.position+Vector2(15,16),Vector2(28,28)),tint if active else MIST,5)
		caption(str(i+1),box.position+Vector2(29,30),17,NAVY)
		_text(info[2+i],box.get_center()+Vector2(6,-15),232,21,WHITE)
		caption(_benefit(dialog,i),box.get_center()+Vector2(6,17),18,FOAM)
		if active: diamond(box.position+Vector2(box.size.x-21,30),6,tint)
	_plate(CANCEL,BLUE if CANCEL.has_point(_cursor) else NAVY)
	caption("Esc  稍后再说",CANCEL.get_center(),17,WHITE)
	caption("左右选择    Enter 确认",Vector2(855,506),16,MIST,regular)
