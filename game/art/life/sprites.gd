extends RefCounted
## 海铃镇居民、装备与探索物件。按各自 alpha >= 4/255 的包围盒外扩 3 像素，
## 四张表均保留原始分辨率。居民按鞋底中心锚定，装备和物件等比放入目标框。

const PEOPLE := [
	Rect2(72, 6, 252, 450),  # 0 栈桥老渔夫
	Rect2(399, 4, 244, 452),  # 1 邮局女职员
	Rect2(723, 5, 234, 452),  # 2 咖啡师
	Rect2(1068, 48, 173, 408),  # 3 喷泉旁的小孩
	Rect2(1362, 10, 230, 445),  # 4 画师
	Rect2(57, 477, 233, 458),  # 5 游客
	Rect2(397, 504, 234, 431),  # 6 奶奶
	Rect2(701, 474, 228, 461),  # 7 女站长
	Rect2(1044, 478, 226, 457),  # 8 研究员
	Rect2(1367, 474, 268, 461),  # 9 工匠
]

# 与 core/gear.gd 的 Gear.IDS 同序。前十件位于普通装备图集，后十件位于特殊装备图集。
const ITEMS := [
	Rect2(56, 33, 298, 335),  # 0 赤焰獠牙
	Rect2(448, 59, 318, 283),  # 1 海玻璃棱镜
	Rect2(837, 30, 309, 341),  # 2 疾风羽毛
	Rect2(1240, 24, 285, 344),  # 3 贝甲背心
	Rect2(1597, 27, 354, 346),  # 4 水雾披肩
	Rect2(32, 441, 348, 322),  # 5 磨刃石
	Rect2(430, 419, 331, 349),  # 6 潮纹别针
	Rect2(825, 415, 300, 362),  # 7 蓝钢鳞片
	Rect2(1204, 424, 320, 340),  # 8 晨曦指环
	Rect2(1602, 415, 349, 362),  # 9 破风手套
	Rect2(27, 29, 342, 345),  # 10 岩礁甲片
	Rect2(440, 12, 306, 364),  # 11 潮汐贝壳
	Rect2(819, 35, 344, 326),  # 12 余烬核心
	Rect2(1213, 25, 350, 344),  # 13 回响铃铛
	Rect2(1607, 37, 353, 334),  # 14 荆棘护腕
	Rect2(28, 400, 338, 375),  # 15 深海锚
	Rect2(432, 411, 313, 358),  # 16 破浪尖锥
	Rect2(817, 431, 307, 331),  # 17 春芽种子
	Rect2(1201, 424, 353, 334),  # 18 飞鱼尾鳍
	Rect2(1607, 440, 345, 312),  # 19 月白珍珠
]

const PROPS := {
	"chest": Rect2(50, 48, 369, 348),
	"bottle": Rect2(502, 30, 322, 391),
	"burrow": Rect2(908, 61, 402, 342),
	"ore": Rect2(1393, 32, 330, 384),
	"buoy": Rect2(93, 466, 282, 399),
	"tablet": Rect2(502, 466, 326, 395),
	"herb": Rect2(910, 484, 375, 365),
	"shell": Rect2(1351, 506, 391, 334),
}

static var _sheets: Dictionary[String, Texture2D] = {}
static var _people: Dictionary[int, AtlasTexture] = {}
static var _items: Dictionary[int, AtlasTexture] = {}
static var _props: Dictionary[String, AtlasTexture] = {}


static func person(i: int) -> Texture2D:
	if i < 0 or i >= PEOPLE.size(): return null
	if not _people.has(i):
		_people[i] = _slice("people", PEOPLE[i])
	return _people[i]


static func item(i: int) -> Texture2D:
	if i < 0 or i >= ITEMS.size(): return null
	if not _items.has(i):
		_items[i] = _slice("gear_basic" if i < 10 else "gear_rare", ITEMS[i])
	return _items[i]


static func prop(id: String) -> Texture2D:
	if not PROPS.has(id): return null
	if not _props.has(id):
		_props[id] = _slice("finds", PROPS[id])
	return _props[id]


static func _sheet(path: String) -> Texture2D:
	if OS.has_feature("editor") and FileAccess.file_exists(path):
		# 源码并行开发时可能只有 .import 配置，尚无导入缓存。
		var config := ConfigFile.new()
		var loaded := FileAccess.file_exists(path+".import") and config.load(path+".import") == OK
		if not loaded or not FileAccess.file_exists(config.get_value("remap", "path", "")):
			var image := Image.new()
			if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK: return null
			image.generate_mipmaps()
			return ImageTexture.create_from_image(image)
	return load(path) as Texture2D


static func _slice(sheet: String, region: Rect2) -> AtlasTexture:
	if not _sheets.has(sheet):
		var path := "res://art/life/%s.png" % sheet
		var tex := _sheet(path)
		if tex == null:
			push_error("海铃镇图集不可用 "+path)
			return null
		_sheets[sheet] = tex
	var piece := AtlasTexture.new()
	piece.atlas = _sheets[sheet]
	piece.region = region
	piece.filter_clip = true
	return piece
