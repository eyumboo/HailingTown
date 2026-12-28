extends SceneTree
const Stage=preload("res://ui/beetle_stage.gd")
var errors:=0
var checks:=0


class Hangar:
	extends Control
	var frames:=0
	func _draw() -> void:
		frames+=1
		draw_rect(Rect2(0,0,1280,720),Color("143647"))
		Stage.exhibit(self,Rect2(36,35,1208,644),1.5)


func _initialize() -> void:
	call_deferred("_test")


func _check(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		errors+=1
		push_error("P17_BUI_ART "+what)


func _test() -> void:
	var item:=Hangar.new()
	root.add_child(item)
	item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for part in Stage.Body.PATHS:
		var shape=Stage.Body.mesh(part)[0]
		_check(Geometry2D.triangulate_polygon(shape).size()>0,part+" 三角化")
	_check(Stage.Body.texture()!=null,"原画导入")
	await process_frame
	await process_frame
	_check(item.frames>0,"地图展示")
	if "--shots" in OS.get_cmdline_user_args(): _check(root.get_texture().get_image().save_png("user://bui-body.png")==OK,"画面")
	item.queue_free()
	await process_frame
	print("P17_BUI_ART checks=%d errors=%d"%[checks,errors])
	quit(1 if errors else 0)
