extends SceneTree
## 轻量测试只依赖 battle/family_crest.gd、show_fx_ink.gd 和 trial_fx.gd。
## --headless 可检查所有像素指令。使用图形渲染并传 -- --shots 可另存三张样表。

const FX = preload("res://battle/family_crest.gd")
const START := Vector2(306, 336)
const END := Vector2(957, 319)
const TILES := 7

class Probe:
	extends "res://battle/show_fx_ink.gd"
	var count := 0
	var valid := true
	var fingerprint := 321
	var bounds := Rect2i()
	var alpha := 0.0
	var target_light := false
	var bright := 0
	var shape := 321
	var touch := Vector2.ZERO

	func _emit(x: int, y: int, w: int, h: int, color: Color) -> void:
		if w < 1 or h < 1 or x < 0 or x+w > COLS or y < 0 or y+h > ROWS: valid = false
		if not (color.a > 0.0 and color.a <= 1.0): valid = false
		var px := COLS-x-w if flip else x
		var rect := Rect2i(LEFT+STEP*px, TOP+STEP*y, w*STEP, h*STEP)
		bounds = rect if count == 0 else bounds.merge(rect)
		if color.a > 0.25 and rect.intersects(Rect2i(Vector2i(touch)-Vector2i(23,21),Vector2i(46,42))):
			target_light = true
		if color.r >= 0.77 and color.g >= 0.77 and color.b >= 0.59 and color.a >= 0.75:
			bright += w*h
		alpha = maxf(color.a,alpha)
		var pos := px + y*512 + w*65536 + h*33554432
		shape = (shape*31 + pos) & 0x7fffffff
		fingerprint = ((fingerprint*31 + pos)*31 + color.to_rgba32()) & 0x7fffffff
		count += 1


class ContactSheet:
	extends Node2D
	var when := 0.42
	var canvas_size := Vector2(1280,960)

	func _draw() -> void:
		var tile := Vector2(180,134)
		var scale_xy := canvas_size / Vector2(1280,960)
		var screen := Transform2D.IDENTITY.scaled_local(scale_xy)
		draw_set_transform_matrix(screen)
		draw_rect(Rect2(0,0,1280,960), Color("061723"))
		var n := 0
		for id in range(1,51):
			if id == 18: continue
			var tl := Vector2(10,11) + tile * Vector2(n%TILES, n/TILES)
			draw_set_transform_matrix(screen)
			draw_rect(Rect2(tl,tile-Vector2(2,2)),Color("142e41") if n%2 else Color("122739"))
			draw_string(ThemeDB.fallback_font,tl+Vector2(8,19),"%02d"%id,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("ade5d9"))
			var a := Vector2(390,320)
			var b := Vector2(539,320)
			var probe := Probe.new(null,0)
			FX.compose(probe,id,when,a,b,48)
			var at := Vector2(probe.bounds.get_center())
			var shift := tl+tile*0.5-at
			draw_set_transform_matrix(screen * Transform2D(0,shift))
			FX.paint(self,id,when,a,b,0,48)
			n += 1
		draw_set_transform_matrix(Transform2D.IDENTITY)


var calls := 0
var failures := 0
var checks := 0
var peak := 0
var brightest := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 14: push_error("p8_crest " + message)


func _try(id: int, p: float, damage := 48, side := 0, a := START, b := END) -> Probe:
	var probe := Probe.new(null,side)
	probe.touch = b
	if side == 1:
		a.x = 1280 - a.x
		b.x = 1280 - b.x
	FX.compose(probe, id, p, a, b, damage)
	_check(probe.valid,"illegal span, id=%d p=%.3f"%[id,p])
	calls += 1
	peak = maxi(peak,probe.count)
	brightest = maxi(brightest,probe.bright)
	if probe.bright>360 and side==0: print("P8_CREST_BRIGHT ",id," ",p," ",probe.bright)
	return probe


func _test(id: int) -> int:
	var impact := _try(id,0.42)
	_check(impact.target_light,"no contact at .42 for %d"%id)
	for bad_p in [-0.01,0.0,1.0,1.03,NAN,INF]:
		_check(_try(id,bad_p).count == 0,"endpoint residue %d"%id)
	_check(_try(id,0.45,-1).count == 0,"negative damage %d"%id)
	_check(_try(id,0.4,48,0,Vector2(NAN,10)).count == 0,"nonfinite position %d"%id)
	var frames := {}
	for i in 101:
		var p := float(i)/100.0
		var left := _try(id,p)
		var right := _try(id,p,48,1)
		_check(left.count == right.count and left.fingerprint == right.fingerprint,"mirror id=%d p=%.2f"%[id,p])
		if i >= 5 and i <= 80:
			_check(left.count > 0,"empty frame %d / %d"%[id,i])
			frames[left.fingerprint] = true
		if i % 5 == 0 or i in [41,42,43]:
			var miss := _try(id,p,0)
			_check(miss.alpha <= 0.651 and not miss.target_light,"strong miss %d / %d"%[id,i])
			if i>=42: _check(miss.count == 0,"miss contact %d / %d"%[id,i])
			if i==25: _check(miss.count>0,"miss lost charge %d"%id)
	_check(frames.size()>=28,"insufficient motion %d"%id)
	_check(_try(id,0.42).fingerprint == impact.fingerprint,"replay changed %d"%id)
	for p in [0.08,0.24,0.39,0.42,0.6,0.78]:
		var at := START.lerp(Vector2(752,296),smoothstep(0.125,0.42,p))
		var moving := _try(id,p,65,0,at,END)
		if p==0.42: _check(moving.target_light,"moved contact %d"%id)
		_try(id,p,12,1,Vector2(120,450),Vector2(1232,128))
		_try(id,p,12,0,END,END)
	return impact.shape


func _shots() -> void:
	var sheet := ContactSheet.new()
	root.add_child(sheet)
	sheet.canvas_size = root.get_visible_rect().size
	var output := ProjectSettings.globalize_path("res://../build").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): output = arg.trim_prefix("--out=")
	_check(DirAccess.make_dir_recursive_absolute(output)==OK,"output directory")
	for frame in [[0.18,"charge"],[0.42,"impact"],[0.64,"release"]]:
		sheet.when = frame[0]
		sheet.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var file := output.path_join("p8-crest-%s.png"%frame[1])
		var img := root.get_texture().get_image()
		_check(img.save_png(file)==OK, "save "+file)
		print("P8_CREST_SAMPLE ",file)
	sheet.queue_free()


func _run() -> void:
	var shapes := {}
	for bad_id in [-1,0,18,51,100]:
		for p in [0.16,0.42,0.70]:
			_check(_try(bad_id,p).count==0,"unassigned id %d"%bad_id)
	for id in range(1,51):
		if id==18: continue
		var shape := _test(id)
		_check(not shapes.has(shape),"repeated geometry %d"%id)
		shapes[shape] = id
	_check(shapes.size()==49,"family count")
	_check(peak<=950,"too many pixel spans")
	_check(brightest<=360,"bright overlay")
	if "--shots" in OS.get_cmdline_user_args():
		await _shots()
	print("P8_CREST ", "PASS" if failures==0 else "FAIL", " families=",shapes.size()," frames=",calls," checks=",checks," failures=",failures," peak_spans=",peak," bright_cells=",brightest)
	quit(0 if failures==0 else 1)
