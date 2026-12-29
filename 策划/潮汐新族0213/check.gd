extends SceneTree
const Art := preload("res://art/tidal/atlas.gd")
func _init() -> void:
	var seen := {}
	for n in range(1,11):
		var id := "bay%02d" % n
		for rare in [false,true]:
			for stage in 3:
				var piece := Art.texture(id,stage,rare)
				if not piece or not piece.atlas or not piece.filter_clip or piece.get_size().x < 100 or seen.has(piece):
					push_error("%s/%d/%s: missing or duplicated texture" % [id,stage,rare])
					quit(1)
					return
				seen[piece] = true
				var v := Art.eye(id,stage,rare)
				if not (Art.left(id,stage,rare) and Rect2(Vector2.ZERO,Vector2.ONE).has_point(v)):
					quit(1)
					return
	print("PASS: %d tidal atlas textures and anchors." % seen.size())
	quit()
