extends SceneTree
## --audit 逐阶段走完分镜关键帧。--shots 在隔离的可渲染实例中导出检查帧。
const Performer := preload("res://art/rare/performance.gd")
const Theatre := preload("res://art/rare/fx/theatre.gd")
const Catalog := preload("res://art/rare/catalog.gd")
const Growth := preload("res://battle/growth.gd")
const Species := preload("res://battle/species.gd")
const Ultimate := preload("res://battle/ultimate.gd")
const ACTIONS := ["idle","move","attack","hurt","signature","ultimate"]
const BOX := Rect2(32,92,896,504)
const FRAMES := [0.,.086,.132,.185,.309,.41,.42,.489,.583,.64,.675,.73,.792,.944,1.]
var checks := 0
var errors := 0
var frames := 0
var peak := 0
var total := 0
var ready := 0
var all := false


class Board:
	extends Control
	var spec: Dictionary
	var action := "idle"
	var fraction := 0.
	var count := 0
	var tiles := []

	func _draw() -> void:
		count += 1
		draw_rect(Rect2(0,0,1280,720),Color("143955"))
		if not tiles.is_empty():
			for i in tiles.size():
				var cell := Rect2((i%4)*320,(i/4)*180,320,180)
				Performer.draw(self,cell,tiles[i],action,fraction*Performer.duration(action))
			return
		Performer.draw(self,BOX,spec,action,fraction*Performer.duration(action))
		draw_rect(Rect2(31,602,34,7),Color("f77445"))


func _check(ok: bool,label: String) -> void:
	checks += 1
	if ok: return
	errors += 1
	if errors<12: printerr("FAIL "+label)


func _initialize() -> void:
	all = "--audit" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _run() -> void:
	var board := Board.new()
	board.spec = Catalog.get_form("ember",-1)
	root.add_child(board)
	if "--shots" in OS.get_cmdline_user_args():
		await _shots(board)
	else:
		await process_frame
		await process_frame
		_check(board.count>0,"实机调用")
		_check(_sweep(),"全套绘制")
	print("P18_03 checks=",checks," errors=",errors," forms=",total," ready=",ready," frames=",frames," peak_triangles=",peak)
	quit(1 if errors else 0)


func _sweep() -> bool:
	var canvas := Control.new()
	var grades := {"A":0,"S":0,"EX":0}
	var ids := Catalog.ids()
	var tidal := ids.filter(func(id): return id.begins_with("bay"))
	var sky := ids.filter(func(id): return id.begins_with("sky"))
	var bloom := ids.filter(func(id): return id.begins_with("bud"))
	var amber := ids.filter(func(id): return id.begins_with("sun"))
	_check(ids.size()-tidal.size()-sky.size()-bloom.size()-amber.size()==58 and amber.size()==20 and tidal.size()==10 and sky.size()==20 and bloom.size()==12,"原 58 族、遗湾 10 族与浮岛 20 族及腹地 12 族、沙海版本 20 族")
	_check(Theatre.CARDS.size()==120 and Theatre.CARDS.has_all(ids) and Species.WILD.all(func(id):return ids.count(id)==1),"演出与冒险家族一一对应")
	var bay_forms := 0
	var sky_forms := 0
	var bloom_forms := 0
	var amber_forms := 0
	for id in ids:
		var final := Catalog.get_form(id,-1)
		if final.is_empty():
			_check(false,"图册无条目 "+id)
			continue
		grades[final.grade]+=1
		if id in tidal:
			_check(final.grade=="A" and final.count==3,id+" 三阶段 A 级")
			bay_forms+=final.count
		if id in sky:
			_check(final.grade=="A" and final.count==3,id+" 浮岛三阶段 A 级")
			sky_forms+=final.count
		if id in bloom:
			_check(final.grade=="A" and final.count==3,id+" 腹地三阶段 A 级")
			bloom_forms+=final.count
		if id in amber:
			_check(final.grade=="A" and final.count==(1 if id in ["sun16","sun18"] else (2 if id in ["sun15","sun19"] else 3)),id+" 沙海与列传分档")
			amber_forms+=final.count
		var skill: String = Growth.skills(Species.make(id))[8].name
		var cuts := []
		for stage in final.count:
			var form := Catalog.get_form(id,stage)
			if form.is_empty():
				_check(false,"图册缺阶段 "+str([id,stage]))
				continue
			ready += int(form.ready)
			total += 1
			var label := "%s/%d " % [id,stage]
			if id in sky:
				_check(form.normal==Catalog.Roster.texture(Growth.Forms.art(id,stage)) and form.normal!=form.rare,label+" 普通珍稀分别取图")
				for texture: AtlasTexture in [form.normal,form.rare]:
					_check(texture.region.has_area() and texture.region not in cuts and Rect2(Vector2.ZERO,texture.atlas.get_size()).encloses(texture.region),label+" 六格独立且在图集内")
					cuts.append(texture.region)
			_check(Performer.title(form,"signature")==skill and Performer.title(form,"ultimate")==Ultimate.info(id).name,label+"真实技能")
			var before := form.duplicate(true)
			for action in ACTIONS:
				_check(Performer.duration(action)>0 and Performer.title(form,action)!="",label+action+" 标题和时长")
				var list := FRAMES if all else ([.132,.36,.64] if action=="ultimate" else [.42])
				for t in list:
					var f := Theatre.new()
					RenderingServer.canvas_item_clear(canvas.get_canvas_item())
					f.perform(canvas,BOX,form,action,t)
					frames+=1
					peak=maxi(peak,f.faces)
					_check(f.pictures>0 and f.faces>160 and f.faces<20000,label+action+" 分层")
					_check(f.lo.x>=-.001 and f.lo.y>=33.*f.cut-.001 and f.hi.x<=960.001 and f.hi.y<=540.001-33.*f.cut,label+action+" 本体与特写不越框")
					_check(f.coords.size()==f.sprite.size() and f.sprite.size()==289 and f.body.is_finite(),label+action+" 骨架有效")
					var original: Texture2D = form.rare
					while original is AtlasTexture: original=original.atlas
					_check(f.atlas==original and f.left==form.left,label+"珍稀原图")
					var eye: Vector2 = form.eye
					if form.left: eye.x=1.-eye.x
					_check(f.eye.is_equal_approx(eye) and f.face_pos.is_equal_approx(f.attach(f.sight())),label+"镜像眼位")
					_check(f.coords[0].x>f.coords[16].x if form.left else f.coords[0].x<f.coords[16].x,label+"贴图方向")
					var actual_eye := f.eye_uv*f.atlas.get_size()
					var expect: Vector2 = f.region.position+form.eye*f.region.size
					_check(actual_eye.distance_to(expect)<.1 and f.sight().distance_to(eye)<.081,label+"眼部原图坐标")
					if action=="ultimate":
						_check(f.support==(Ultimate.DATA[id].kind=="support") and f.hits==Ultimate.DATA[id].get("hits",1),label+"施放方向与段数")
						if t==.132: _check(f.pictures>=2,label+"眼部特写")
					if action not in ["idle","move"] and is_equal_approx(f.hit,t): _check(f.shock>.99,label+"命中时点")
				RenderingServer.canvas_item_clear(canvas.get_canvas_item())
				Performer.draw(canvas,Rect2(23,51,879,448),form,action,Performer.duration(action)*.621)
			_check(before==form,label+"图册只读")
	_check(grades=={"A":92,"S":20,"EX":8} and total-bay_forms-sky_forms-bloom_forms-amber_forms==164 and amber_forms==54 and bloom_forms==36 and bay_forms==30 and sky_forms==60,"阶段及演出分档")
	_check(total==344 and ready==344,"正式纹理齐备")
	canvas.free()
	return true


func _shots(board: Board) -> void:
	if DisplayServer.get_name()=="headless":
		_check(false,"需要可渲染的隔离视口")
		return
	var dest := ProjectSettings.globalize_path("user://p18_frames")
	DirAccess.make_dir_recursive_absolute(dest)
	for id in ["ember","tide","ex26","ex44","ex50","ex18","ex38","ex42","reed","ex23","ex45","ex34"]:
		board.spec=Catalog.get_form(id,-1)
		for key in [["idle",.24],["move",.32],["signature",.42],["ultimate",.132],["ultimate",.349],["ultimate",.654]]:
			board.action=key[0]
			board.fraction=key[1]
			board.queue_redraw()
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			_check(img!=null,"实际帧 "+id)
			if img:
				_check(img.save_png(dest+"/%s_%s_%03d.png" % [id,key[0],roundi(key[1]*1000)])==OK,"截图输出")
				frames+=1
	var list := []
	for id in Catalog.ids():
		for s in Catalog.get_form(id,-1).count: list.append([id,s])
	for start in range(0,list.size(),16):
		board.tiles.clear()
		for i in range(start,mini(start+16,list.size())):
			var form := Catalog.get_form(list[i][0],list[i][1])
			board.tiles.append(form)
			total+=1
			if form.ready: ready+=1
		for t in [.132,.341,.655]:
			board.action="ultimate"
			board.fraction=t
			board.queue_redraw()
			await RenderingServer.frame_post_draw
			var sheet := root.get_texture().get_image()
			_check(sheet.save_png(dest+"/stages_%03d_%03d.png" % [start,roundi(t*1000)])==OK,"分镜拼页")
			frames+=1
	_check(total==344 and ready==344,"全图实绘")
	print(dest)
