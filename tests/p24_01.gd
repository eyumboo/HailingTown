extends SceneTree
## 不加载或保存玩家进度。-- --shots 在专项 APPDATA 下输出实机分层画面。
const Scenery := preload("res://world/afterglow.gd")
const Journey := preload("res://core/journey.gd")
const Explorer := preload("res://core/explorer.gd")
const DOORS := {"town":Vector2(1280,670),"yard":Vector2(315,429),"port":Vector2(1300,379)}
const REQUIRED := {"town":"","shore":"","forest":"rec_done_ranger","depot":"isle_boss",
	"yard":"rt_hangar_boss","port":"bay_boss","sanctum":"bay_boss","plumetown":"sky_altar"}
const STORIES := ["ninth","ranger","seat","bell","empty","mirror","address","bread"]
const VIEWS := {
	"town":[[Vector2(1220,574),.1],[Vector2(1220,574),1.36],[Vector2(1280,670),3.7]],
	"shore":[[Vector2(584,774),.31],[Vector2(368,734),8.05],[Vector2(490,694),3.]],
	"forest":[[Vector2(1216,460),.57],[Vector2(1216,460),2.2]],
	"depot":[[Vector2(367,234),.73],[Vector2(367,234),5.3],[Vector2(828,377),5.58],[Vector2(1162,283),5.96]],
	"yard":[[Vector2(344,228),.27],[Vector2(344,228),4.],[Vector2(315,429),9.],[Vector2(1359,244),12.74]],
	"port":[[Vector2(1300,379),.65],[Vector2(422,615),3.2],[Vector2(1153,611),2.61],[Vector2(779,781),2.,0],[Vector2(779,781),2.,1],[Vector2(779,781),2.,2]],
	"sanctum":[[Vector2(1060,357),2.9],[Vector2(319,650),1.2],[Vector2(1214,697),4.1,0],[Vector2(1214,697),4.1,1],[Vector2(1214,697),4.1,2]],
	"plumetown":[[Vector2(356,291),.3],[Vector2(356,291),2.6],[Vector2(896,401),4.],[Vector2(927,512),.3]]
}
var count := 0
var errors := 0
var shots := false


func _initialize() -> void:
	call_deferred("_run")


func _ok(condition: bool, label: String) -> void:
	count += 1
	if not condition:
		errors += 1
		push_error("P24_01 "+label)


func _gates() -> void:
	var t := Journey.new()
	var visual := Scenery.new()
	for zone: String in REQUIRED:
		var door: Vector2 = DOORS.get(zone,Vector2.ZERO)
		t.marks.clear()
		t.boss_won = false
		visual.setup(t,zone,door)
		visual.tick(7.)
		_ok(not visual.visible and visual._clock==0.,zone+" before")
		if REQUIRED[zone] == "": t.boss_won = true
		else: t.marks[REQUIRED[zone]] = true
		var flags := t.marks.duplicate()
		visual.setup(t,zone,door)
		_ok(visual.visible,zone+" after")
		_ok(visual._door==door,zone+" door")
		visual.tick(-1.)
		visual.tick(.33)
		_ok(is_equal_approx(visual._clock,.33),zone+" tick")
		if zone in DOORS:
			visual.setup(t,zone,door+Vector2(16,0))
			_ok(visual._door==door+Vector2(16,0),zone+" adjusted door")
			visual.setup(t,zone,Vector2.ZERO)
			_ok(visual._door==Vector2.ZERO,zone+" absent door")
		_ok(t.marks==flags,zone+" no save changes")
		visual.setup(t,"other",door)
		_ok(not visual.visible and visual._images.is_empty(),zone+" unknown")
	visual.free()
	_ok(Scenery.train_x(.5)>Scenery.train_x(2.3),"arrival")
	_ok(Scenery.train_x(3.)==Scenery.train_x(7.9),"stop")
	_ok(Scenery.train_x(8.4)<Scenery.train_x(10.5),"depart")
	_ok(Scenery.train_x(0.)==Scenery.train_x(19.),"loop")


func _assets() -> void:
	var visual := Scenery.new()
	var checked := {}
	for key: String in Scenery.CUTS:
		var entry: Array = Scenery.CUTS[key]
		var tex := visual._sheet(entry[0])
		var area: Rect2 = entry[1]
		_ok(tex!=null,key+" texture")
		if tex==null: continue
		_ok(Rect2(Vector2.ZERO,tex.get_size()).encloses(area),key+" crop")
		if checked.has(entry[0]): continue
		var img := tex.get_image()
		_ok(img!=null and img.detect_alpha()!=Image.ALPHA_NONE,key+" transparent")
		checked[entry[0]] = true
	for name in ["rail","yardbed","still","platform"]:
		var tex := visual._sheet(name)
		_ok(tex!=null and tex.get_size()==Vector2(1536,1024),name+" patch scale")
	visual.free()


# 从原生出生点附近反向找路，最后把找到的走廊逐像素按九个脚底采样点复查。
func _reachable(explorer, goal: Vector2) -> bool:
	var spawn: Vector2 = explorer.town.spawn_position()
	var pending: Array[Vector2] = [goal]
	var previous := {goal:goal}
	var at := 0
	while at < pending.size():
		var p := pending[at]
		at += 1
		if p.distance_to(spawn) < 12.:
			while p != goal:
				var next: Vector2 = previous[p]
				for i in 8:
					if not explorer._can_stand(p.lerp(next,i/8.)): return false
				p = next
			return true
		for d: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var q := p+d*8.
			if previous.has(q): continue
			previous[q] = p
			if explorer._can_stand(q): pending.append(q)
	return false


func _visible_change(a: Image, b: Image) -> bool:
	var n := 0
	for y in range(0,a.get_height(),6):
		for x in range(0,a.get_width(),6):
			if a.get_pixel(x,y) == b.get_pixel(x,y): continue
			n += 1
			if n>=24: return true
	return false


func _run() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	if shots and (DisplayServer.get_name()=="headless" or not OS.get_user_data_dir().replace("\\","/").contains("/runtime-p24-01/")):
		push_error("截图只在 runtime-p24-01 隔离目录中用渲染器运行")
		quit(2)
		return
	_gates()
	_assets()
	var t := Journey.new()
	t.boss_won = true
	t.trainer_won = true
	for key: String in ["sky_altar","isle_boss","isle_power","rt_hangar_boss","bay_boss","story_bread","rt_yard_cargo"]:
		t.marks[key] = true
	for id: String in STORIES: t.marks["rec_done_"+id] = true
	for z: String in DOORS: t.marks["room16_done_"+z] = true
	var explorer := Explorer.new()
	root.add_child(explorer)
	explorer.start("a1")
	explorer.set_active(false)
	for z: String in VIEWS:
		t.zone = z
		var door: Vector2 = DOORS.get(z,Vector2.ZERO)
		explorer.visit_zone(z,door if z in DOORS else VIEWS[z][0][0],{},true,{},t.marks)
		if z in DOORS:
			for y in range(0,17,4):
				_ok(explorer._can_stand(door+Vector2(0,y)),z+" approach "+str(y))
			_ok(explorer.player.position==door,z+" foot")
			_ok(_reachable(explorer,door),z+" path from spawn")
		var visual := Scenery.new()
		var layer := Node2D.new()
		explorer.town.add_child(layer)
		layer.add_child(visual)
		visual.setup(t,z,door)
		_ok(visual.visible and visual.get_parent()==layer,z+" layer")
		_ok(visual._under_signs==(z=="yard"),z+" gate depth")
		var flags := t.marks.duplicate()
		for i in VIEWS[z].size():
			var view: Array = VIEWS[z][i]
			if view.size()>2:
				explorer.town.set_tide(view[2],explorer.player.position)
				var dock: Vector2 = preload("res://world/bay/layout.gd").landing(z,view[2])
				_ok(explorer._can_stand(dock),z+" tide "+str(view[2]))
			if z=="shore" and i==2:
				t.marks.erase("rec_done_ninth")
				t.marks["rec_step_ninth_0"] = true
			visual.setup(t,z,door)
			visual._clock = 0.
			visual.tick(view[1])
			explorer.camera.position = view[0]
			explorer.camera.force_update_scroll()
			if z=="yard": explorer.town.advance(.11,explorer.player.position,false)
			await process_frame
			if shots:
				await RenderingServer.frame_post_draw
				var frame := root.get_texture().get_image()
				_ok(frame!=null and frame.save_png("user://afterglow_%s_%d.png"%[z,i])==OK,z+" frame "+str(i))
				if i==0:
					visual.hide()
					await process_frame
					await RenderingServer.frame_post_draw
					_ok(_visible_change(frame,root.get_texture().get_image()),z+" visible overlay")
					visual.show()
			if z=="shore" and i==2:
				t.marks.erase("rec_step_ninth_0")
				t.marks["rec_done_ninth"] = true
			_ok(t.marks==flags,z+" progress "+str(i))
		layer.free()
	explorer.free()
	await process_frame
	print("P24_01 checks=%d errors=%d"%[count,errors])
	quit(0 if errors==0 else 1)
