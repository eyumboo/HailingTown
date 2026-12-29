extends Node2D
## 跨海列车、雾礁站和发电所。旅行层分发 Enter 和战斗，本层只操作现场机关。
const Layout := preload("res://world/isle_layout.gd")
const Outline := preload("res://world/town.gd").Outline
const Effects := preload("res://world/isle_effects.gd")
const MACHINES := ["power", "intake", "drain", "relay", "west", "east", "grounded"]
const UNLOCK := {"depot":"isle_power", "pump":"isle_pump", "grid":"isle_grid"}

var zone: String:
	set(value):
		zone = value
		sites = Layout.SITES[value].duplicate()
		_ground = Outline.new(Layout.FLOORS[value]) if Layout.FLOORS.has(value) else null
var flags: Dictionary = {}
var sites: Dictionary = {}
var positions: Dictionary = {}
var hidden_for: Dictionary = {}
var ground_texture: Texture2D
var _ground: Outline
var _clock := 0.0
var _effects := Effects.new()


func _ready() -> void:
	ground_texture = load("res://art/isle/%s.png" % zone)


func spawn_position() -> Vector2:
	return Layout.ARRIVALS[zone]


func is_present(_id: String) -> bool:
	return false


func area_at(at: Vector2) -> String:
	return Layout.area(zone,at)


func can_walk(p: Vector2) -> bool:
	match zone:
		"core":
			if Rect2(672,830,192,177).has_point(p): return true
			if ((p-Vector2(768,557))/Vector2(597,311)).length_squared() > 1: return false
			return ((p-Vector2(768,525))/Vector2(42,14)).length_squared() > 1
		"grid":
			# 暗格靠南墙。箱子升起前后占地相同，原地读档不会卡在柜子里。
			if Rect2(278,811,84,45).has_point(p) or Rect2(1175,790,82,65).has_point(p): return false
			if ((p-Vector2(768,561))/Vector2(28,10)).length_squared() < 1: return false
		"pump":
			if Rect2(721,768,94,46).has_point(p): return false
		"depot":
			if Rect2(1238,425,30,68).has_point(p): return false
			if Rect2(1047,401,26,12).has_point(p): return false
		"train":
			if Rect2(751,455,26,12).has_point(p): return false
	return _ground.contains(p)


func _tag(id: String) -> String:
	match id:
		"forward":
			if UNLOCK.has(zone) and not flags.get(UNLOCK[zone],false): return "未通"
			if zone == "grid" and not flags.get("isle_elite",false): return "守卫"
			return "可通"
		"power": return "已供电" if flags.get("isle_power",false) else "断电"
		"intake","drain","relay":
			if flags.get("isle_pump",false): return "已通"
			if id == "relay": return "再转" if flags.get("isle_turn",false) else "备选"
			if id == "intake": return "已关" if flags.get("isle_intake",false) else "先关"
			return "可开" if flags.get("isle_intake",false) else "后开"
		"west","east": return "已接" if flags.get("isle_grid",false) or flags.get("isle_"+id,false) else "朝内"
		"elite": return "已胜" if flags.get("isle_elite",false) else "守梯"
		"chest": return "已取" if flags.get("isle_chest",false) else "可取"
		"grounded": return "已接地" if flags.get("isle_grounded",false) else "可选"
	return ""


func landmarks() -> Array:
	var result := []
	for id: String in sites:
		if id == "chest" and not flags.get("isle_grid",false): continue
		var title: String = Layout.TITLES.get(id,"")
		var pin := {"pos":sites[id]}
		if id in ["back","forward"]:
			title = "往"+Layout.EXITS[zone][int(id == "forward")]
			pin.gate = true
		var tag := _tag(id)
		if tag != "": pin.tag = tag
		pin.title = title
		result.append(pin)
	return result


func advance(delta: float, _feet: Vector2, _allow_encounter: bool) -> String:
	var last := _clock
	_clock += delta
	# 机关操作本身立即反馈，水纹和粒子按固定帧率更新。
	if floori(last*24) != floori(_clock*24): queue_redraw()
	return ""


func operate(id: String) -> String:
	if not sites.has(id) or id not in MACHINES: return ""
	queue_redraw()
	if id == "power":
		flags.isle_power = true
		return "站台信号转绿。沿东边木桥去磁砂海岸。"
	if zone == "pump": return _pump(id)
	return _grid(id)


func _pump(id: String) -> String:
	if flags.get("isle_pump",false): return "水压已稳，东门通往配电层。"
	match id:
		"intake":
			flags.isle_intake = true
			return "进水已关。去右上角开排水阀，把余水放掉。"
		"drain":
			if not flags.get("isle_intake",false):
				return "水压太高。先关左上角进水阀，或转动南边的旁路接线盘。"
			flags.isle_drain = true
		"relay":
			if not flags.get("isle_turn",false):
				flags.isle_turn = true
				return "接线片转了半程。再转一格，让两端对准左右触点。"
			flags.isle_relay = true
	flags.isle_pump = true
	return "旁路接通，东门已开。" if id == "relay" else "余水排尽，东门已开。"


func _grid(id: String) -> String:
	if id == "grounded":
		if flags.get("isle_grounded",false): return "接地线已固定，机组的余电正在导入海床。"
		if not flags.get("isle_grid",false): return "先把北墙的两枚电闸箭头都转向升降梯。"
		flags.isle_grounded = true
		return "接地完成。深海机组的电流减弱了。"
	if flags.get("isle_grid",false):
		if flags.get("isle_grounded",false): return "双闸已锁定，接地正常。"
		return "双闸已锁定。右下角还可以接地，降低机组电流。"
	if id == "east" and not flags.get("isle_east_turn",false):
		flags.isle_east_turn = true
		return "东闸箭头朝下。再转一次，让它朝左指向升降梯。"
	flags["isle_"+id] = true
	if not flags.get("isle_east",false): return "西闸箭头朝右，已锁定。去把东闸转向左边。"
	if not flags.get("isle_west",false): return "东闸箭头朝左，已锁定。去把西闸转向右边。"
	flags.isle_grid = true
	return "双闸接通。西南角传来一声轻响，东南角可以接地。"


func _draw() -> void:
	draw_texture(ground_texture,Vector2.ZERO)
	_effects.paint(self,zone,flags,_clock)
	if zone=="depot": preload("leaf_ticket.gd").platform(self,flags)
