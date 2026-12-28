extends SceneTree
## 30 fps 无声实录。每族 5 秒，依次对照、专属、终极。临时数据不读写验收簿和旅行档。
const Room := preload("res://ui/rare_room.gd")
const Catalog := preload("res://art/rare/catalog.gd")
const PerformanceArt := preload("res://art/rare/performance.gd")
var room: Room
var frames := 0


func _initialize() -> void:
	root.set_meta("rare_review_file","")
	root.set_meta("journey_file","")
	_run.call_deferred()


func _run() -> void:
	room = Room.new()
	root.add_child(room)
	room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room.set_process(false)
	var ids := Catalog.ids()
	for i in ids.size():
		room.select_family(i)
		if not room.form.ready or room.form.id!=ids[i] or room.form.stage!=room.forms.size()-1:
			printerr("未就绪 ",ids[i])
			quit(1)
			return
		print("FAMILY ",i+1," ",ids[i]," ",room.form.title," ",frames)
		for t in 30:
			frames+=1
			await process_frame
		for action in ["signature","ultimate"]:
			room.open_preview(action)
			var steps := 42 if action=="signature" else 78
			for j in steps:
				room.elapsed = minf(j/30.,PerformanceArt.duration(action))
				room._refresh()
				frames+=1
				await process_frame
			room._back()
	print("RARE_REEL families=",ids.size()," frames=",frames)
	quit(0 if frames==8700 else 1)
