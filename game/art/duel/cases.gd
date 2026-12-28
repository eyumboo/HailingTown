extends RefCounted
## 展厅、对战共用相同朝向。续稿已离线烘焙透明遮罩和留边，复用 Roster 的贴图缓存。

const FIRST_REGIONS := {
	"ex10": Rect2(39, 29, 1176, 1188),
	"ex11": Rect2(0, 10, 1238, 1224),
	"ex18": Rect2(17, 37, 1221, 1166),
	"ex44": Rect2(0, 9, 1254, 1226),
	"ex45": Rect2(21, 40, 1210, 1177),
}


# 每次只在主线程加载当前编号，方便选角期间逐帧预载。
static func get_art(id: String) -> AtlasTexture:
	if id.length() != 4 or not id.begins_with("ex"):
		return null
	var number := id.substr(2).to_int()
	if number < 1 or number > 50 or id != "ex%02d" % number:
		return null
	var batch := "wave1" if id in FIRST_REGIONS else "wave2"
	var sheet := load("res://art/duel/%s/%s.png" % [batch, id]) as Texture2D
	if sheet == null:
		return null
	var cut := AtlasTexture.new()
	cut.atlas = sheet
	cut.region = FIRST_REGIONS.get(id, Rect2(Vector2.ZERO, sheet.get_size()))
	cut.filter_clip = true
	return cut
