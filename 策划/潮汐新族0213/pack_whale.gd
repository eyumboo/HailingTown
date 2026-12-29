extends SceneTree
## 原图右下格的角尖比中下格的尾尖向左多出两像素。仅移动图集内的整格位置。
func _init() -> void:
	var root := OS.get_cmdline_user_args()[0]
	var src := Image.load_from_file(root.path_join("策划/潮汐新族0213/原图/bay07.png"))
	assert(src.get_size() == Vector2i(1536, 1024))
	var packed := src.duplicate() as Image
	var rect := Rect2i(438, 576, 480, 390)
	packed.fill_rect(rect, Color.TRANSPARENT)
	packed.blit_rect(src, rect, rect.position - Vector2i(24, 0))
	var result := packed.save_png(root.path_join("game/art/tidal/bay07.png"))
	assert(result == OK)
	quit(result)
