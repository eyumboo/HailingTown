extends RefCounted
## 练习队员保留图集朝向，滨海草原六只默认朝左。

const SHEET: Texture2D = preload("res://art/duel/practice.png")
const COAST: Texture2D = preload("res://art/duel/coast.png")
# 幼年体单独取图，仍用原家族 ID。中形与终形由 evolution/atlas.gd 负责。
const YOUNG := {
	"ray": preload("../young/ray.png"), "crag": preload("../young/crag.png"),
	"reed": preload("../young/reed.png"), "spark": preload("../young/spark.png"),
}
const WILD := {
	"reed": Rect2(161,55,935,1125),
	"crag": Rect2(179,63,1144,866),
	"lamp": Rect2(1043,96,487,368),
	"oat": Rect2(4,557,494,402),
	"ray": Rect2(219,65,1103,804),
	"spark": Rect2(144,235,971,763),
}
# 在 1254 × 1254 原图上按 alpha >= 4/255 的轮廓取框，四边各留 1 px。
const REGIONS := {
	"ember": Rect2(18, 107, 561, 477),  # 炭团獾
	"tide": Rect2(11, 692, 554, 530),  # 浪花獭
	"bud": Rect2(721, 8, 487, 570),  # 芽冠鹿
	"kiln": Rect2(643, 723, 599, 491),  # 赤陶犀
}

static var _textures: Dictionary[String, AtlasTexture] = {}


static func texture(id: String) -> Texture2D:
	if (id.begins_with("bay") or id.begins_with("sky") or (id.length() >= 5 and (id.begins_with("bud") or id.begins_with("sun")))):
		return preload("res://art/tidal/atlas.gd").texture(id.left(5),int(id.get_slice("_",1)) if id.contains("_") else 2)
	if id.contains("_") or id == "warden":
		if not _textures.has(id):
			var piece := preload("../evolution/atlas.gd").piece(id)
			if piece == null: return null
			_textures[id] = piece
		return _textures[id]
	if id.begins_with("ex") and id.length() == 4:
		if not _textures.has(id):
			var entry: AtlasTexture = load("res://art/duel/cases.gd").get_art(id)
			if entry == null: return null
			_textures[id] = entry
		return _textures[id]
	if not REGIONS.has(id) and not WILD.has(id):
		return null
	if not _textures.has(id):
		var cut := AtlasTexture.new()
		cut.atlas = YOUNG.get(id, COAST) if id in WILD else SHEET
		cut.region = WILD[id] if id in WILD else REGIONS[id]
		cut.filter_clip = true
		_textures[id] = cut
	return _textures[id]
