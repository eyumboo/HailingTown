extends RefCounted
## 探索、图鉴与展馆读取同一份霞光云阁原画，站点只在探索层绘制。
const Art := preload("res://art/life/sprites.gd")
static var _cache: Dictionary[String,Texture2D] = {}


static func path(zone: String) -> String:
	return "res://art/sky_world/%s.png"%zone


static func texture(zone: String, _terrain) -> Texture2D:
	if not _cache.has(zone):
		_cache[zone]=Art._sheet(path(zone))
	return _cache[zone]
