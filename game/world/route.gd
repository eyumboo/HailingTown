extends RefCounted
## 坐标均以 1536 × 1024 的地图像素和脚底为准。落脚点留出反向走回门的距离。

const TRAINER := Vector2(964, 451)
const GARDEN := Vector2(1390, 468)
const MEADOW_WEST := Vector2(130, 440)
const SHORE_WEST := Vector2(184, 512)
const FOREST_WEST := Vector2(184, 474)
const VAULT_WEST := Vector2(172, 485)


static func gates(zone: String) -> Array:
	const SkyMap := preload("res://world/sky/layout.gd")
	const Desert := preload("res://world/amber/layout.gd")
	if zone in Desert.NAMES: return Desert.gates(zone)
	if zone in SkyMap.NAMES: return SkyMap.gates(zone)
	match zone:
		"town":
			return [{"to": "meadow", "pos": Vector2(1457, 521), "arrival": MEADOW_WEST}]
		"meadow":
			return [
				# 原回镇落脚点的右脚踩到东街花墙。门位不动，落脚点挪到墙前的石路。
				{"to": "town", "pos": Vector2(51, 437), "arrival": Vector2(1340, 510)},
				{"to": "shore", "pos": Vector2(1350, 505), "arrival": SHORE_WEST},
			]
		"shore":
			return [
				{"to": "meadow", "pos": Vector2(100, 512), "arrival": Vector2(1260, 505)},
				{"to": "forest", "pos": Vector2(1420, 512), "arrival": FOREST_WEST},
			]
		"forest":
			return [{"to": "shore", "pos": Vector2(100, 474), "arrival": Vector2(1330, 512)}]
		"vault":
			return [{"to": "forest", "pos": Vector2(68, 485), "arrival": Vector2(1260, 478)}]
	return []
