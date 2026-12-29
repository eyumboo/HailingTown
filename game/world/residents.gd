extends Node2D
## 地图上的位置是脚底中心。标记与交互共用同一个实时位置，进度由外层写回。
const SPRITES := "res://art/life/sprites.gd"
const REACH := 65.0
const STOP := 82.0
const RESUME := 98.0
const ARENA_ARCH := "res://art/arena/entry.png"
# 只从咖啡露台上方的门阶进入，海滨步道与入口之间隔着花墙。
const ARENA_LANDING := Rect2(550,652,130,24)
# 居民依次为老渔夫、邮局职员、咖啡师、小孩、画师、游客、奶奶。
# 每条路径以原站位为中心，左右端点都留在可走地面上。
const STRIDE := [Vector2(13,0),Vector2(18,2),Vector2(13,0),Vector2(20,3),
	Vector2(27,5),Vector2(16,0),Vector2(12,-3)]
const PACE := [0.61,0.85,0.73,1.22,0.52,0.94,0.46]
const HEIGHT := [53,51,52,39,52,51,48]
const RUNES := {"rune1":"叶","rune2":"花","rune3":"果"}

# 顺序为交互 ID、脚底、标题、类型、图集索引、初见与后续文本。
const DATA := {
	"town": [
		["station", Vector2(658,338), "潮汐站", "door", "",
			"钟声刚落，站长往委托板上又钉了一张纸。", "列车还没进站，先瞧瞧今天的委托吧。"],
		["lab", Vector2(1355,362), "精灵研究所", "door", "",
			"两串小爪印从窗台一路爬进了研究员的收养手记。", "贝壳压着纸角。两枚爪印挨在一起，一黑，一蓝。"],
		["smith", Vector2(352,366), "装备工坊", "door", "",
			"叮，叮，咚。锤声停了，正好进门瞧瞧。", "柜台上摆着一排擦得锃亮的装备。"],
		["sailor", Vector2(720,903), "老渔夫", "npc", 0,
			"退潮石滩西北、东北各一枚浮标，第三枚在南边的大潮池。", "浮标才三枚，怎么响了四声？听，北崖的潮池洞穴里也有铃声！"],
		["post", Vector2(928,372), "海边邮局职员", "npc", 1,
			"船长又捎信了！退潮石滩西南角，还有只漂流瓶，能替我捡回来吗？", "想寄信去贝壳浅湾？收信的小家伙会在回信上按一枚贝壳印。"],
		["cafe", Vector2(809,666), "咖啡师", "npc", 2,
			"草原西口的香草凉，北坡的酸，南岸那枝带点咸。各来一枝？", "盐穗田里有一排小沙塔。停步等一秒，瞧瞧是谁在搬沙？"],
		["child", Vector2(1169,510), "喷泉边的小孩", "npc", 3,
			"草原暖石坡有盏会走的灯！让它领队来找我，喷泉里就有两盏啦！", "它要是睡着了，水里那盏灯归谁关呀？"],
		["artist", Vector2(1382,856), "沙滩画师", "npc", 4,
			"画框里最多坐三位。谁想去防波堤，接下灯塔寄居蟹的困难挑战？", "这笔画浪花，这笔画脚印。好险，差点把最小的爪印涂掉了。"],
		["tourist", Vector2(1097,373), "背包游客", "npc", 5,
			"工坊在钟楼西边，办收养去喷泉那头的研究所。别像我走反啦！", "这回我带路！风蚀沙沟那根指针，站定一秒，它就长腿跑啦。"],
		["granny", Vector2(195,546), "树下奶奶", "npc", 6,
			"小时候我们把森林的三块碑当日历。先长叶，再开花，最后才结果。", "依次点亮叶、花、果三块碑，再往北走。冷泉边的冰丝可细了。"],
		["arena", Vector2(570,666), "海铃竞技场", "door", "",
			"门内有人小声练习喊伙伴的名字。", "报名台在正前方，观众给你留了个位置。"],
	],
	"meadow": [
		["herb1", Vector2(141,350), "西口香草", "prop", "herb",
			"叶尖挂着一颗露珠，凉得像薄荷。", "细茎上留着一对新芽。"],
		["herb2", Vector2(733,104), "北坡香草", "prop", "herb",
			"揉开一片叶子，指尖沾上了柠檬香。", "枝梢又朝着太阳伸直了。"],
		["herb3", Vector2(802,792), "南岸香草", "prop", "herb",
			"风把叶子吹得卷起来，里面裹着一粒海盐。", "几片小叶在海风里打着卷。"],
		["field_box", Vector2(1352,271), "风车下的木箱", "prop", "chest",
			"风车每转一圈，箱锁就跟着弹一下。", "空箱子还在跟着风车打拍子。"],
	],
	"shore": [
		["buoy1", Vector2(578,414), "西北池浮标", "prop", "buoy",
			"浮标被海草缠住了，轻轻一拨就松了。", "绳子绷紧了，铃声很清脆。"],
		["buoy2", Vector2(1367,310), "东北池浮标", "prop", "buoy",
			"两枚小贝壳卡住了铃舌，刚好一左一右。", "风一来，浮标就唱起了二重奏。"],
		["buoy3", Vector2(1160,610), "南池浮标", "prop", "buoy",
			"倒扣的浮标里藏了一只小蟹。它自己爬出来了。", "池边留下一串横走的小脚印。"],
		["letter", Vector2(112,788), "漂流信", "prop", "bottle",
			"寄信人画了只小螺，螺壳里藏着五个字，海铃镇邮局。", "沙地上留着一个圆圆的瓶底印。"],
		["grotto", Vector2(784,180), "潮池洞穴", "door", "ore",
			"北崖的缝里吹出咸风。潮水一退，脚下便露出石阶。", "岩缝里传来一阵很远的拍水声。"],
	],
	"forest": [
		["rune1", Vector2(430,553), "叶之碑", "prop", "tablet",
			"石上只有一片叶，叶脉一直伸到碑底。", "叶脉间透出一线青光。"],
		["rune2", Vector2(795,376), "花之碑", "prop", "tablet",
			"石花下刻着两片叶子，花心里有一点光。", "一朵石花开在了手心底下。"],
		["rune3", Vector2(914,782), "果之碑", "prop", "tablet",
			"圆果挂在枝头，果柄上还粘着一片花瓣。", "果实轻晃，北边传来树枝拨开的声音。"],
		["wood_box", Vector2(1248,644), "树根旁的木箱", "prop", "chest",
			"松针铺了厚厚一层，掸开才看见铜锁。", "松鼠把一颗松子放进了空箱。"],
		["grove", Vector2(780,108), "林中秘境", "door", "burrow",
			"根须绕成三道环，依次刻着叶、花、果。", "三道根环已松开，能从树下穿过去了。"],
	],
}


static func sites(zone: String) -> Array:
	var result: Array[Dictionary] = []
	for row: Array in DATA.get(zone, []):
		result.append({"id":row[0], "pos":row[1], "title":row[2], "kind":row[3],
			"art":row[4], "talk":row[5], "after":row[6]})
	return result


const INK := Color("153446")
const NUT := Color("672f29")
const PAPER := Color("fff6d9")
const GLASS := Color("87e7d3")
const SUN := Color("ffd367")
const SHADOW := Color("12263770")


class Spot extends Node2D:
	var info: Dictionary
	var anchor: Vector2
	var texture: Texture2D
	var time := 0.0
	var stopped := false
	var walking := false
	var left := false
	var close := false
	var covered := false


var _spots: Array[Spot] = []
var _trip
var _elapsed := 0.0
var _zone := ""
var _font := SystemFont.new()


func _init() -> void:
	_font.font_names = ["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC", "SimHei"]
	_font.font_weight = 700
	set_process(false)


func setup(zone: String, trip) -> void:
	_trip = trip
	if _zone != zone:
		_zone = zone
		_elapsed = 0.0
		for spot in _spots: spot.free()
		_spots.clear()
		var atlas = load(SPRITES) if ResourceLoader.exists(SPRITES) else null
		for site: Dictionary in sites(zone):
			var spot := Spot.new()
			spot.name = site.id
			spot.info = site
			spot.anchor = site.pos
			spot.position = site.pos
			if site.id=="arena" and ResourceLoader.exists(ARENA_ARCH):
				spot.texture = load(ARENA_ARCH)
			elif atlas != null:
				if site.kind == "npc": spot.texture = atlas.person(site.art)
				elif not site.art.is_empty(): spot.texture = atlas.prop(site.art)
			spot.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			spot.draw.connect(_paint.bind(spot))
			_spots.append(spot)
			add_child(spot)
	visible = not _spots.is_empty()
	set_process(visible)
	_refresh(0.0, true)


func _feet() -> Vector2:
	var parent := get_parent()
	var player = parent.get("player") if parent else null
	if player is Node2D: return player.position
	var feet = _trip.get("feet") if _trip != null else null
	return feet if feet is Vector2 else Vector2.INF


func _collected(spot: Spot) -> bool:
	if spot.info.kind != "prop" or _trip == null: return false
	var marks = _trip.get("marks")
	return marks is Dictionary and marks.get(spot.info.id, false)


func _approachable(spot: Spot, feet: Vector2) -> bool:
	return spot.info.id!="arena" or ARENA_LANDING.has_point(feet)


func nearby(at: Vector2) -> Dictionary:
	var found := {}
	var best := REACH * REACH
	for spot in _spots:
		if _collected(spot) or not _approachable(spot,at): continue
		var d := at.distance_squared_to(spot.position)
		if d <= best:
			best = d
			found = spot.info
	return found.duplicate()


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	var tick := floori(_elapsed*12)
	_elapsed += delta
	_refresh(delta, tick != floori(_elapsed*12))


func _refresh(delta: float, redraw: bool) -> void:
	var feet := _feet()
	for spot in _spots:
		spot.visible = not _collected(spot)
		if not spot.visible: continue
		if spot.info.kind == "npc": _stroll(spot, feet, delta)
		var offset := feet-spot.position
		var close := offset.length_squared() <= REACH * REACH and _approachable(spot,feet)
		var covered: bool = spot.info.kind=="prop" and absf(offset.x)<23 and offset.y>=-5 and offset.y<33
		if close!=spot.close or covered!=spot.covered or redraw: spot.queue_redraw()
		spot.close = close
		spot.covered = covered


func _stroll(spot: Spot, feet: Vector2, delta: float) -> void:
	var i: int = spot.info.art
	var distance := spot.position.distance_to(feet)
	# 两档距离避免玩家在对话边缘微调时，居民反复起步。暂停自己的时钟，离开后原地续步。
	spot.stopped = distance <= (RESUME if spot.stopped else STOP)
	if spot.stopped:
		spot.walking = false
		if absf(feet.x-spot.position.x) > 10: spot.left = feet.x < spot.position.x
	else:
		spot.time += delta
		var phase: float = spot.time * PACE[i] * (-1 if i%2 else 1)
		var t := sin(phase)*1.23
		var offset: Vector2 = STRIDE[i]*clampf(t,-1,1)
		spot.walking = absf(t) < 1.0
		if spot.walking: spot.left = (cos(phase) < 0) != (i%2 == 1)
		spot.position = spot.anchor+offset.round()
		spot.info.pos = spot.position
	# 只在玩家从背后走过时遮挡脚部，不引入任何物理碰撞。
	spot.z_index = 1 if feet.y < spot.position.y else 0


func _paint(spot: Spot) -> void:
	match spot.info.kind:
		"npc": _person(spot)
		"door": _entrance(spot)
		"prop": _object(spot)


func _shadow(spot: Spot, width: int) -> void:
	spot.draw_rect(Rect2(-width,-2,width*2,4),SHADOW)
	spot.draw_rect(Rect2(3-width,-3,width*2-6,1),SHADOW)
	spot.draw_rect(Rect2(3-width,2,width*2-6,1),SHADOW)


func _sprite(spot: Spot, width: int, height: int, lift := 0) -> void:
	var tex := spot.texture
	if tex == null: return
	var size := (tex.get_size()*minf(float(width)/tex.get_width(),float(height)/tex.get_height())).round()
	spot.draw_texture_rect(tex, Rect2(Vector2(-roundf(size.x*0.5),-size.y-lift),size), false)


func _person(spot: Spot) -> void:
	var i: int = spot.info.art
	var h: int = HEIGHT[i]
	var lift := int(sin(spot.time*12) > 0) if spot.walking else 0
	_shadow(spot, 10)
	spot.draw_set_transform(Vector2.ZERO, 0, Vector2(-1 if spot.left else 1, 1))
	_sprite(spot, 49, h, lift)
	spot.draw_set_transform_matrix(Transform2D.IDENTITY)
	# 说话气泡在近处停稳。远处三点依次跳动，和训练师的菱形邀战标区分。
	var y := -h-13 if spot.close else -h-12+roundi(sin(_elapsed*2.5+i))
	var tone := SUN if spot.close else PAPER
	spot.draw_rect(Rect2(-10,y-4,20,9),INK)
	spot.draw_rect(Rect2(-8,y-6,16,13),INK)
	spot.draw_rect(Rect2(-5,y+6,5,3),INK)
	spot.draw_rect(Rect2(-9,y-3,18,7),tone)
	spot.draw_rect(Rect2(-7,y-5,14,11),tone)
	spot.draw_rect(Rect2(-4,y+5,3,3),tone)
	for dot in 3:
		var raised := not spot.close and int(_elapsed*3+i)%8 == dot
		spot.draw_rect(Rect2(-5+4*dot,y-1-int(raised),2,2),INK)


func _sign(spot: Spot, value: String, y: int, edge: Color, fill: Color, ink: Color) -> void:
	var width := ceili(_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x*0.5)+6
	spot.draw_rect(Rect2(-width-1,y-8,2*width+2,18),edge)
	spot.draw_rect(Rect2(-width,y-9,2*width,18),edge)
	spot.draw_rect(Rect2(-width,y-7,2*width,15),fill)
	spot.draw_rect(Rect2(1-width,y-8,2*width-2,17),fill)
	var baseline := roundf((_font.get_ascent(12)-_font.get_descent(12))*0.5)
	spot.draw_string(_font,Vector2(-width,y+baseline),value,HORIZONTAL_ALIGNMENT_CENTER,width*2,12,ink)


func _entrance(spot: Spot) -> void:
	var id: String = spot.info.id
	var y := -58
	if _zone == "town":
		if id=="arena": _sprite(spot,112,84,8)
		# 出生时钟楼门楣在工具栏后，先把店名标在台阶上，靠近后露出门口。
		var transform_on_map := spot.get_global_transform_with_canvas()
		var low := not spot.close and (transform_on_map*Vector2(0,-79)).y < 138
		var height := -3 if low else -79
		_sign(spot,spot.info.title,height,NUT,PAPER if spot.close else INK,NUT if spot.close else PAPER)
		for x in [-8,8]:
			spot.draw_rect(Rect2(x-1,height+10,3,2),SUN)
		y = 12 if low else -24
	else:
		_shadow(spot, 18)
		if id == "grotto":
			# 北崖凹口，露出三级向下的浅色石阶。
			for i in 4:
				var w := 10+i*3
				spot.draw_rect(Rect2(-w,-37+i*4,2*w,32-i*4),INK)
				spot.draw_rect(Rect2(2-w,-35+i*4,2*w-4,29-i*4),Color("102337"))
			for i in 3:
				spot.draw_rect(Rect2(-11-i*2,-11+i*4,22+i*4,3),Color("8fb2aa").lightened(i*0.14))
			spot.draw_set_transform(Vector2(-16,0))
			_sprite(spot,24,22)
			spot.draw_set_transform_matrix(Transform2D.IDENTITY)
		else:
			_sprite(spot,57,49)
	if not spot.close: y += roundi(2*sin(_elapsed*3))
	for layer: int in [1,0]:
		var color := INK if layer else (SUN if spot.close else GLASS)
		for i in 6:
			var w := 6-i+layer
			spot.draw_rect(Rect2(-w,y+i-layer,w*2,1+2*layer),color)


func _object(spot: Spot) -> void:
	var key: String = spot.info.art
	var w := 35 if key == "chest" else 28
	var h := 35 if key == "tablet" else 28
	var phase := _elapsed*2.8 + spot.anchor.x
	var lift := roundi(1.5+1.5*sin(phase)) if key in ["buoy","bottle"] else 0
	_shadow(spot, 12 if key in ["tablet","chest"] else 8)
	_sprite(spot,w,h,lift)
	if key == "tablet":
		_sign(spot,RUNES[spot.info.id],-64 if spot.close else -h-10,INK,SUN if spot.close else GLASS,INK)
	elif spot.covered:
		# 脚底压住物件时仍能在头顶认出它，不遮住主角。
		spot.draw_circle(Vector2(0,-65),15,INK)
		spot.draw_circle(Vector2(0,-65),13,PAPER)
		_sprite(spot,19,19,56)
	else:
		var center := Vector2(0,-h-7-lift)
		var ray := 3+roundi(1.5*sin(phase))
		for layer: int in [1,0]:
			var color := INK if layer else (SUN if spot.close else PAPER)
			var half := ray+layer
			spot.draw_rect(Rect2(center-Vector2(layer,half), Vector2(1+2*layer,1+2*half)),color)
			spot.draw_rect(Rect2(center-Vector2(half,layer), Vector2(1+2*half,1+2*layer)),color)
