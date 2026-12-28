extends SceneTree
## 用实际游戏的图集取区和字体，在独立视口并排核查八条本地路线。
const SIZE := Vector2i(1712,1312)

class Album extends "res://ui/station_skin.gd":
	const Forms = preload("res://core/forms.gd")
	const Roster = preload("res://art/duel/roster.gd")
	const Species = preload("res://battle/species.gd")
	const TONES := {"火":"ff966a","水":"83d9ff","风":"72e4cb","土":"f7b37a","木":"b2d878","雷":"ffdb6c"}

	func _draw() -> void:
		draw_rect(Rect2(0,0,1712,1312),Color("081d30"))
		bell(Vector2(62,60),3)
		caption("海铃镇  /  伙伴进化图鉴",Vector2(311,56),37,PAPER,title_face)
		caption("初形     →     Lv.4 中形     →     Lv.8 终形",Vector2(1392,58),24,TEAL)
		var ids := Forms.LOCAL.keys()
		for i in ids.size():
			var id: String = ids[i]
			var pos := Vector2(28+(i%2)*836,113+floori(i/2.0)*296)
			var element: String = Species.DATA[id][1]
			var color := Color(TONES[element])
			panel(Rect2(pos,Vector2(820,278)),Color("11344e"),color.darkened(.28),false)
			plaque(Rect2(pos+Vector2(11,10),Vector2(48,32)),color,5)
			caption(element,pos+Vector2(35,26),19,INK)
			for stage in 3:
				var spot := pos+Vector2(140+stage*270,125)
				var tex := Roster.texture(Forms.art(id,stage))
				var fit := Vector2(199,151) if stage==0 else (Vector2(218,179) if stage==1 else Vector2(242,206))
				var factor := fit/tex.get_size()
				var dim := (tex.get_size()*minf(factor.x,factor.y)).round()
				draw_texture_rect(tex,Rect2((spot-dim/2).round(),dim),false)
				caption(Forms.title(id,stage),spot+Vector2(0,121),24,color if stage==2 else WHITE)
				if stage<2:
					var tip := spot+Vector2(141,0)
					draw_polyline(PackedVector2Array([tip+Vector2(-10,-10),tip,tip+Vector2(-10,10)]),color,4,true)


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
	var ok := screen.get_texture().get_image().save_png(path.path_join("Hailing-v0.1.9-lineup.png"))
	print("P6 lineup ",ok)
	quit(ok)
