extends RefCounted
## 遗湾、群岛、腹地和沙海。每族一张图集，上排普通，下排珍稀，列数为阶段数。
const Source = preload("res://art/tidal/regions.gd")
static var _cache: Dictionary[String, AtlasTexture] = {}


static var _sheets:Dictionary={}


static func _cuts(id:String)->Array:
	var dir := _folder(id)
	if dir == "tidal": return Source.CUTS.get(id,[])
	var last := 6 if dir == "bloom" else 10
	var group := "a" if int(id.right(2)) <= last else "b"
	var path := "res://art/%s/regions_%s.gd" % [dir,group]
	if not _sheets.has(path):
		if not ResourceLoader.exists(path): return []
		_sheets[path] = load(path).CUTS
	return _sheets[path].get(id,[])


static func _folder(id: String) -> String:
	if id.begins_with("sun") and id.length()==5: return "amberkin"
	if id.begins_with("sky"): return "stratus"
	if id.begins_with("bud") and id.length()==5: return "bloom"
	return "tidal"


static func _slot(cuts:Array,stage: int, rare: bool) -> int:
	var count:=cuts.size() >> 1
	return clampi(stage,0,count-1)+(count if rare else 0)


static func texture(id: String, stage: int, rare: bool = false) -> AtlasTexture:
	var cuts:=_cuts(id)
	if cuts.is_empty():
		return null
	var slot := _slot(cuts,stage, rare)
	var key := "%s_%d" % [id, slot]
	if _cache.has(key):
		return _cache[key]
	var path := "res://art/%s/%s.png" % [_folder(id),id]
	var sheet: Texture2D
	if ResourceLoader.exists(path):
		sheet = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		# 首次打开工作目录时也能取图。导出包使用引擎导入的纹理。
		var raw := Image.load_from_file(path)
		if raw:
			sheet = ImageTexture.create_from_image(raw)
	if not sheet:
		return null
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = cuts[slot][0]
	cut.filter_clip = true
	_cache[key] = cut
	return cut


static func left(id: String, stage: int, rare: bool = false) -> bool:
	var cuts:=_cuts(id)
	return cuts[_slot(cuts,stage, rare)][1] if not cuts.is_empty() else true


static func eye(id: String, stage: int, rare: bool = false) -> Vector2:
	var cuts:=_cuts(id)
	return cuts[_slot(cuts,stage, rare)][2] if not cuts.is_empty() else Vector2(0.35, 0.45)
