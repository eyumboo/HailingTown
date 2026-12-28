extends Node2D
## 锈潮群山。地图只读 Journey.marks。Enter、过图、野外能力和任务状态各归调用方。
const Layout := preload("res://world/ridge_layout.gd")
const Outline := preload("res://world/town.gd").Outline
const Art := preload("res://art/life/sprites.gd")
const Fixture := preload("res://world/ridge_fixture.gd")
const Ambient := preload("res://world/ridge_ambient.gd")
const CAST := {"chief":0, "nurse":1, "scout":2, "foreman":3, "guard":4, "elite":5}
const NAMES := {
	"yard":"废弃货运站", "rust":"锈轨峡谷", "loft":"风鸣栈桥", "mine":"赤铜矿场",
	"dock":"沉船坞", "cold":"霜晶洞窟", "works":"地下维修区", "hangar":"海底轨道机库",
}
const DOORS := {
	"yard":["雾礁岛站","锈轨峡谷"], "rust":["废弃货运站","赤铜矿场","风鸣栈桥"],
	"loft":["锈轨峡谷"], "mine":["锈轨峡谷","沉船坞"],
	"dock":["赤铜矿场","地下维修区","霜晶洞窟"], "cold":["沉船坞"],
	"works":["沉船坞","轨道机库"], "hangar":["地下维修区"],
}
const TITLES := {
	"box":"铅封补给箱", "chief":"站长", "cargo":"货单", "nurse":"补给员",
	"lever":"道岔", "cart":"矿车", "scout":"巡路员阿岑", "bell":"风铃", "nest":"鸟巢",
	"lift":"升降台", "foreman":"矿工", "ore":"赤铜矿样", "winch":"船坞绞盘",
	"guard":"守卫汐桥", "lens":"折射镜", "core":"冰晶", "fuse":"保险丝",
	"relay":"配电盘", "power":"装甲电源", "elite":"检修精英铜青",
	"boss":"磁轨天牛", "hard":"过载试车", "log":"行车档案",
}
const ABILITIES := {
	"yard":["无 · 寻物"], "rust":["风 · 散雾"], "loft":["木 · 生藤","光 · 照明"],
	"mine":["土 · 碎石"], "dock":["水 · 驱动水轮"], "cold":["冰 · 冻水","暗 · 揭开机关"],
	"works":["火 · 烧藤"], "hangar":["雷 · 供电"],
}
const STEP := {"yard":"cargo","rust":"cart","mine":"lift","dock":"guard","works":"elite"}
const DOOR_IDS := ["back","next","extra"]
static var _portraits := {}
var zone: String:
	set(value):
		zone = value
		sites = Layout.SITES[value].duplicate()
		_ground.clear()
		_blocks.clear()
		for outline in Layout.GROUND.get(value,[]): _ground.append(Outline.new(outline))
		for outline in Layout.BLOCKS.get(value,[]): _blocks.append(Outline.new(outline))
		for id: String in CAST:
			if not sites.has(id): continue
			var p: Vector2 = sites[id]-Vector2(0,39)
			_blocks.append(Outline.new([p.x-13,p.y-7, p.x+13,p.y-7, p.x+13,p.y+7, p.x-13,p.y+7]))
var flags: Dictionary = {}:
	set(value):
		flags = value
		if is_node_ready(): _refresh()
var sites: Dictionary = {}
var hidden_for: Dictionary = {}
var positions: Dictionary = {}
var ground_texture: Texture2D
var _clock := 0.0
var _ground: Array[Outline] = []
var _blocks: Array[Outline] = []
var _fixtures: Array[Fixture] = []
var _ambient: Ambient
var _feet := Vector2.ZERO


static func portrait(id: String) -> Texture2D:
	if not CAST.has(id): return null
	if not _portraits.has(id):
		var i: int = CAST[id]
		var piece := AtlasTexture.new()
		piece.atlas = Art._sheet("res://art/ridge/crew.png")
		piece.region = Rect2((i%3)*512,floori(i/3.0)*512,512,512)
		piece.filter_clip = true
		_portraits[id] = piece
	return _portraits[id]


func _ready() -> void:
	ground_texture = Art._sheet("res://art/ridge/%s.png" % zone)
	_feet = spawn_position()
	_ambient = Ambient.new()
	_ambient.setup(zone)
	add_child(_ambient)
	for id: String in sites:
		if id in ["skill","skill2"]: continue
		var fixture := Fixture.new()
		fixture.position = sites[id]
		fixture.id = id
		fixture.zone = zone
		fixture.title = title(id)
		if CAST.has(id): fixture.person = portrait(id)
		if id == "box": fixture.prop = Art.prop("chest")
		if id == "ore": fixture.prop = Art.prop("ore")
		fixture.name = id
		_fixtures.append(fixture)
		add_child(fixture)
	_refresh()


func spawn_position() -> Vector2:
	return Layout.SPAWN[zone]


func is_present(_id: String) -> bool:
	return false


func can_walk(p: Vector2) -> bool:
	# 两侧原有步道始终开放，升降台抵达后新增一条可实走的过井桥。
	if zone == "mine" and flags.has("rt_mine_lift") and Layout.LIFT.has_point(p): return true
	if zone == "dock" and flags.has("rt_dock_winch") and Layout.WRECK.has_point(p): return true
	if zone == "cold" and flags.has("rt_cold_lens") and (Layout.ICE_STEPS.has_point(p) or Layout.ICE_LEDGE.has_point(p)): return true
	if zone == "hangar" and ((p-sites.boss+Vector2(0,76))/Vector2(106,17)).length_squared() < 1: return false
	for block in _blocks:
		if block.contains(p): return false
	for floor_area in _ground:
		if floor_area.contains(p): return true
	return false


func area_at(p: Vector2) -> String:
	match zone:
		"yard":
			if p.y < 276: return "旧月台"
			if p.y > 738: return "装卸码头"
		"rust":
			if p.y < 196: return "风化崖顶"
			if p.x > 508 and p.x < 971: return "峡谷吊桥" if p.y > 600 else "跨谷铁桥"
		"loft":
			if p.y < 345: return "风车丘" if p.x < 524 else ("樱花瞭台" if p.x > 1015 else "云中索桥")
		"mine":
			if flags.has("rt_mine_lift") and Layout.LIFT.has_point(p): return "过井桥"
			if p.y > 727: return "下层矿道"
		"dock":
			if flags.has("rt_dock_winch") and Layout.WRECK.has_point(p): return "沉车栈道"
			if p.y > 736: return "潮汐浮桥"
		"cold":
			if flags.has("rt_cold_lens") and Layout.ICE_STEPS.has_point(p): return "霜晶冰阶"
			if p.y < 410: return "霜晶暗室"
		"works":
			if p.x > 994: return "装甲检修台"
		"hangar":
			if p.distance_to(sites.boss) < 310: return "天牛转辙台"
	return NAMES[zone]


func title(id: String) -> String:
	if id in DOOR_IDS: return DOORS[zone][DOOR_IDS.find(id)]
	if id in ["skill","skill2"]: return ABILITIES[zone][int(id == "skill2")]
	return TITLES.get(id,"")


func _done(id: String) -> bool:
	if id == "back": return true
	if id == "next": id = STEP[zone]
	if id == "extra": id = "lever" if zone == "rust" else "winch"
	return flags.get("rt_"+zone+"_"+id,false)


func _sealed(id: String) -> bool:
	if id in ["box","core"] and zone == "cold": return not flags.has("rt_cold_lens")
	if id == "nest": return not flags.has("rt_loft_bell")
	if id == "hard": return not flags.has("rt_hangar_boss")
	if id in ["extra","next"]: return not _done(id)
	return false


func landmarks() -> Array:
	var pins := []
	for id: String in sites:
		var tag := "完成" if _done(id) else "互动"
		var pin := {"pos":sites[id],"site":id,"title":title(id)}
		if id in DOOR_IDS:
			pin.gate = true
			pin.title = "往"+title(id)
			tag = "通行"
		if _sealed(id): tag = "未开"
		pin.tag = tag
		pins.append(pin)
	return pins


func advance(delta: float, feet: Vector2, _allow_encounter: bool) -> String:
	var last := _clock
	_feet = feet
	_clock += delta
	if floori(last*24) != floori(_clock*24): _refresh()
	return ""


func _refresh() -> void:
	_ambient.update_state(flags,_clock)
	for fixture in _fixtures:
		fixture.update_state(_clock,_feet,_done(fixture.id),_sealed(fixture.id))


func _draw() -> void:
	draw_texture_rect(ground_texture,Rect2(0,0,1536,1024),false)
