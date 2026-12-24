extends RefCounted
## 练习队员保留图集朝向，滨海草原六只默认朝左。

const SHEET: Texture2D = preload("res://art/duel/practice.png")
const COAST: Texture2D = preload("res://art/duel/coast.png")
const WILD := {
	"reed": Rect2(24,9,451,486),
	"crag": Rect2(516,14,493,464),
	"lamp": Rect2(1043,96,487,368),
	"oat": Rect2(4,557,494,402),
	"ray": Rect2(500,500,519,424),
	"spark": Rect2(1019,579,517,381),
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
		cut.atlas = COAST if id in WILD else SHEET
		cut.region = WILD[id] if id in WILD else REGIONS[id]
		cut.filter_clip = true
		_textures[id] = cut
	return _textures[id]
