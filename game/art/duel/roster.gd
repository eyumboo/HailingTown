extends RefCounted
## P2 练习赛。原图中我方朝右、对手朝左，摆放时无需再镜像。

const SHEET: Texture2D = preload("res://art/duel/practice.png")
# 在 1254 × 1254 原图上按 alpha >= 4/255 的轮廓取框，四边各留 1 px。
const REGIONS := {
	"ember": Rect2(18, 107, 561, 477),  # 炭团獾
	"tide": Rect2(11, 692, 554, 530),  # 浪花獭
	"bud": Rect2(721, 8, 487, 570),  # 芽冠鹿
	"kiln": Rect2(643, 723, 599, 491),  # 赤陶犀
}

static var _textures: Dictionary[String, AtlasTexture] = {}


static func texture(id: String) -> Texture2D:
	if not REGIONS.has(id):
		return null
	if not _textures.has(id):
		var cut := AtlasTexture.new()
		cut.atlas = SHEET
		cut.region = REGIONS[id]
		cut.filter_clip = true
		_textures[id] = cut
	return _textures[id]
