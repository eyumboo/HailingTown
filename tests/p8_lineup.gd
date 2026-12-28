extends SceneTree
## 实际运行资源。四族初形和沿用的后续形态并列。
const SIZE := Vector2i(1392,1092)

class Album extends "res://ui/station_skin.gd":
	const Forms = preload("res://core/forms.gd")
	const Roster = preload("res://art/duel/roster.gd")
	const Hud = preload("res://ui/coast_hud.gd")
	const IDS := ["ray","spark","reed","crag"]

	func _draw() -> void:
		draw_rect(Rect2(0,0,1392,1092),Hud.IVORY)
		plaque(Rect2(24,22,1344,81),Hud.INK)
		bell(Vector2(74,61),3)
		caption("海铃镇    /    幼年体图鉴",Vector2(315,61),32,Hud.IVORY,title_face)
		caption("初形重绘         ·         中形         ·         终形",Vector2(1096,60),22,Hud.MINT)
		var colors := ["b4e6f5","ffe3a5","b8ecd6","f8cabc"]
		for i in 4:
			var id: String = IDS[i]
			var pos := Vector2(24,121+i*240)
			var tint := Color(colors[i])
			Hud.frame(self,Rect2(pos,Vector2(1344,226)),Color.WHITE,tint,false)
			plaque(Rect2(pos+Vector2(7,6),Vector2(449,214)),tint.lightened(.55),10)
			plaque(Rect2(pos+Vector2(21,21),Vector2(83,32)),Hud.DEEP,6)
			caption("初形",pos+Vector2(62,37),18,Color.WHITE)
			for stage in 3:
				var spot := pos+Vector2(221+stage*439,100)
				var tex := Roster.texture(Forms.art(id,stage))
				var fit := Vector2(232+stage*46,148+stage*10)
				var factor := fit/tex.get_size()
				var dim := (tex.get_size()*minf(factor.x,factor.y)).round()
				draw_texture_rect(tex,Rect2((spot-dim/2).round(),dim),false)
				caption(Forms.title(id,stage),spot+Vector2(0,98),23,Hud.INK if stage==0 else Hud.SUB)
				if stage<2:
					var tip := spot+Vector2(223,10)
					draw_polyline(PackedVector2Array([tip+Vector2(-8,-11),tip+Vector2(3,0),tip+Vector2(-8,11)]),Hud.RIM,5,true)


func _initialize() -> void:
	_render.call_deferred()


func _render() -> void:
	var screen := SubViewport.new()
	screen.size = SIZE
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(screen)
	var page := Album.new()
	page.size = SIZE
	page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	screen.add_child(page)
	await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"): path = OS.get_executable_path().get_base_dir().get_base_dir()
	var ok := screen.get_texture().get_image().save_png(path.path_join("Hailing-v0.2.1-young.png"))
	print("P8 lineup ",ok)
	quit(ok)
