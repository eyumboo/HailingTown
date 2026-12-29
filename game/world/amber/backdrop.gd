extends RefCounted
## 图鉴和旅行地图共用同一底图。重返过去由景观层重建，不替换预览图。
const Art := preload("res://art/life/sprites.gd")
static var _cache: Dictionary[String,Texture2D] = {}


static func path(zone: String) -> String:
	return "res://art/amberland/%s.png"%zone


static func texture(zone: String) -> Texture2D:
	if _cache.has(zone): return _cache[zone]
	var asset := path(zone)
	if not (ResourceLoader.exists(asset) or FileAccess.file_exists(asset)): return null
	var tex := Art._sheet(asset)
	if tex != null: _cache[zone] = tex
	return tex
