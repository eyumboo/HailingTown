extends SceneTree
## 用导入过练习图集的 Godot 工程运行本脚本。只核对取区，不修改资源。

const Roster = preload("res://art/duel/roster.gd")
const IDS := ["ember", "bud", "tide", "kiln"]


func _initialize() -> void:
	var source := Roster.SHEET.get_image()
	assert(source != null and source.get_format() == Image.FORMAT_RGBA8)
	var cell := source.get_size() / 2
	assert(Roster.texture("unknown") == null)
	for i in IDS.size():
		var id: String = IDS[i]
		var cut := Roster.texture(id) as AtlasTexture
		assert(cut != null and cut == Roster.texture(id))
		assert(cut.atlas.get_size() == Vector2(source.get_size()))
		var offset := Vector2i(i % 2, i / 2) * cell
		var bounds := _bounds(source.get_region(Rect2i(offset, cell)))
		bounds.position += offset
		assert(Rect2i(cut.region) == bounds.grow(1), id + " 取区偏离轮廓")
		assert(cut.get_size() == cut.region.size and cut.filter_clip)
		assert(cut.get_width() >= 450 and cut.get_height() >= 450)
		assert(cut.get_image().get_data() == source.get_region(Rect2i(cut.region)).get_data())
		print(id, " ", cut.region)
	print("Duel art: 4/4 OK")
	quit()


func _bounds(cell: Image) -> Rect2i:
	var lo := cell.get_size()
	var hi := Vector2i.ZERO
	for y in cell.get_height():
		for x in cell.get_width():
			if cell.get_pixel(x, y).a8 >= 4:
				var p := Vector2i(x, y)
				lo = lo.min(p)
				hi = hi.max(p)
	return Rect2i(lo, hi + Vector2i.ONE - lo)
