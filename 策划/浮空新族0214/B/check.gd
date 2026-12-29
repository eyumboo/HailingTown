extends SceneTree
## B 组独立核验。读取实际图集接口与透明通道，不运行游戏场景。
const Art = preload("res://art/stratus/atlas.gd")
const Source = preload("res://art/stratus/regions_b.gd")


func _init() -> void:
	var n := 0
	var seen := {}
	for i in range(11, 21):
		var id := "sky%02d" % i
		var start: AtlasTexture = Art.texture(id, 0, false)
		if not start or not start.atlas or not Source.CUTS.has(id) or Source.CUTS[id].size() != 6:
			fail(id, "missing data")
			return
		var source := start.atlas.get_image()
		if not source or source.get_size() != Vector2i(1536, 1024):
			fail(id, "invalid texture")
			return
		var regions: Array[Rect2] = []
		var bounds := Rect2(Vector2.ZERO, source.get_size())
		for slot in range(6):
			var stage := slot % 3
			var rare := slot >= 3
			var cut: AtlasTexture = Art.texture(id, stage, rare)
			if not cut or not cut.atlas or cut.atlas.get_size() != bounds.size or not cut.filter_clip:
				fail(id, "texture %s" % slot)
				return
			if seen.has(cut) or Art.texture(id, stage, rare) != cut:
				fail(id, "texture cache %s" % slot)
				return
			seen[cut] = true
			if cut.region != Source.CUTS[id][slot][0] or not bounds.encloses(cut.region):
				fail(id, "region %s" % slot)
				return
			for previous in regions:
				if previous.intersects(cut.region):
					fail(id, "collision %s" % slot)
					return
			regions.append(cut.region)
			var eye: Vector2 = Art.eye(id, stage, rare)
			var point := (cut.region.position + cut.region.size * eye).round()
			if not Art.left(id, stage, rare) or not cut.region.has_point(point) or source.get_pixelv(Vector2i(point)).a < 0.62:
				fail(id, "eye/facing %s" % slot)
				return
			n += 1
	print("STRATUS_B PASS %d families, %d AtlasTextures, all regions distinct, all facing left, all eyes opaque, cache verified" % [Source.CUTS.size(), n])
	quit(0)


func fail(id: String, reason: String) -> void:
	push_error("STRATUS_B FAIL %s %s" % [id, reason])
	quit(1)
