extends SceneTree
## 隔离运行，不启动主场景。--shots 额外保存十族一页的飞行、命中帧至 user://。
const Layer := preload("res://ui/deep_sea_tidal.gd")
const Fx := preload("res://battle/fx.gd")
const Species := preload("res://battle/species.gd")
const Growth := preload("res://battle/growth.gd")
const Signature := preload("res://battle/signature.gd")
const Atlas := preload("res://art/tidal/atlas.gd")
const SRC := Vector2(344,338)
const DST := Vector2(970,305)
var checks := 0
var errors := 0


# 不依赖显卡的绘图记录。把颜色和几何分开，避免把同一动作换色误判为不同动作。
class Trace:
	var geometry: Array = []
	var visible := 0
	var bounds := Rect2()
	var invalid := false

	func save(kind: String, points: PackedVector2Array, color: Color, width: float) -> void:
		if not is_finite(color.a) or color.a < 0. or color.a > 1. or width<=0.:
			invalid = true
		if color.a>=.02: visible+=1
		if geometry.is_empty(): bounds.position = points[0]
		for p in points:
			if not p.is_finite(): invalid = true
			bounds = bounds.expand(p)
		geometry.append([kind,points,width])

	func draw_polyline(points, color, width): save("line",points,color,width)
	func draw_line(a,b,color,width): save("line",PackedVector2Array([a,b]),color,width)
	func draw_circle(p,r,color,_filled=true,_width=-1.): save("circle",PackedVector2Array([p]),color,r)
	func draw_arc(p,r,_a,_b,_steps,color,_w): save("arc",PackedVector2Array([p]),color,r)
	func draw_colored_polygon(points,color): save("polygon",points,color,1.)
	func star(p,r,color): save("star",PackedVector2Array([p]),color,r)
	func diamond(p,r,color): save("diamond",PackedVector2Array([p]),color,r)


class Board:
	extends "res://ui/station_skin.gd"
	var cases: Array[Dictionary] = []
	var t := .24
	var first := 0
	var serial := 0
	var shots := false
	var scenery: Texture2D

	func _draw() -> void:
		serial += 1
		for i in 10:
			var e := cases[i+first]
			var center := Vector2(320+640*(i%2),72+144*floori(i/2.))
			var factor := .4
			draw_set_transform(center-Vector2(640,320)*factor,0.,Vector2.ONE*factor)
			if shots:
				var tex_size := scenery.get_size()
				draw_texture_rect_region(scenery,Rect2(0,140,1280,360),Rect2(0,tex_size.y*176./720.,tex_size.x,tex_size.y*.5))
				var actor := Atlas.texture(e.family,2)
				var other := Atlas.texture("bay04" if e.family!="bay04" else "bay08",2)
				for tex: Texture2D in [actor,other]:
					var dim := tex.get_size()
					dim *= minf(263./dim.x,226./dim.y)
					var anchor := SRC if tex==actor else DST
					var area := Rect2(anchor-dim*.5,dim)
					if tex==actor: area.size.x *= -1.
					draw_texture_rect(tex,area,false)
			Fx.action(self,e,t,SRC,DST)
			Layer.paint(self,e.family,e,t,SRC,DST)
			draw_set_transform_matrix(Transform2D.IDENTITY)
			if shots:
				draw_rect(Rect2(center.x-319,center.y-71,638,142),Color("1d3048"),false,2.)
				caption(e.name,center+Vector2(-245.,-47.),15,WHITE,null,4)


func check(ok: bool, what: String) -> void:
	checks+=1
	if not ok:
		errors+=1
		if errors<16: push_error("P21_01 "+what)


func _event(id: String) -> Dictionary:
	var user := {"id":id,"hp":40,"max_hp":100,"speed":22,"guard":true,"stage":2}
	var rival := {"hp":29,"max_hp":100,"speed":14}
	var spec: Array = Growth.SIGNATURES[id]
	var move := Signature.prepare({"power":spec[1],"cost":2,"info":spec[3]},user,rival,5,60)
	var e := {"name":spec[0],"damage":48,"signature":true,"side":0,"kind":"attack","ko":false,
		"element":Species.DATA[id][1],"family":id}
	Signature.preview(e,move,user,"")
	return e


func _paint(e: Dictionary, t: float, src:=SRC, dst:=DST) -> Trace:
	var trace := Trace.new()
	Layer.paint(trace,e.family,e,t,src,dst)
	return trace


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var board := Board.new()
	board.shots="--shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	var shapes := {}
	for i in 30:
		var sky := i<20
		var id := ("sky%02d"%(i+1)) if sky else ("bay%02d"%(i-19))
		var e := _event(id)
		var snapshot := e.duplicate(true)
		board.cases.append(e)
		var frames: Array = []
		for side in 2:
			var a := SRC if not side else DST
			var b := DST if not side else SRC
			var last: Array = []
			for t: float in [.06,.13,.235,.307,.389,Fx.HIT,.51,.61,.69]:
				var sample := _paint(e,t,a,b)
				check(not sample.invalid and sample.visible>0,id+" 可见几何 "+str(t))
				if sky: check(Rect2(0,124,1280,397).encloses(sample.bounds),id+" 战场边界 "+str(t)+" "+str(sample.bounds))
				if sky or t<=Fx.HIT: check(sample.geometry!=last,id+" 帧变化 "+str(t))
				if sky and t==Fx.HIT: check(sample.bounds.grow(68.).has_point(b),id+" 命中")
				if not side and sky: frames.append(sample.geometry)
				last=sample.geometry
		for t: float in [-.01,0.,1.,1.1]:
			check(_paint(e,t).geometry.is_empty(),id+" 区间以外")
		check(_paint(e,.31).geometry==_paint(e,.31).geometry,id+" 相同进度重复绘制")
		check(e==snapshot,id+" 快照不改写")
		var blocked := e.duplicate()
		blocked.damage=0
		check(_paint(blocked,.39).visible>0 and _paint(blocked,Fx.HIT).geometry.is_empty() and _paint(blocked,.55).geometry.is_empty(),id+" 零伤害")
		if not sky: continue
		var shape := hash(frames)
		check(not shapes.has(shape),id+" 动作重复")
		shapes[shape]=id
		var ko := e.duplicate()
		ko.ko=true
		check(_paint(ko,.7).geometry.is_empty() and _paint(e,.79).geometry.is_empty(),id+" 退场")
		check(_paint(e,.333,SRC,SRC).geometry.is_empty(),id+" 重合坐标")
		var part := Vector2(1044,226)
		var point := _paint(e,Fx.HIT,SRC,part)
		check(not point.invalid and point.bounds.grow(68.).has_point(part),id+" 高处部位")
		if e.heal>0:
			var full := e.duplicate()
			full.heal=0
			check(_paint(full,.54).visible<_paint(e,.54).visible,id+" 真实汲取")
		if e.hits>1:
			var single := e.duplicate()
			single.hits=1
			check(_paint(single,.23).geometry!=_paint(e,.23).geometry,id+" 命中段数")
	check(shapes.size()==20,"20 个独立动势")
	if board.shots: board.scenery=load("res://ui/hills.png")
	root.add_child(board)
	board.size=Vector2(1280,720)
	for group in 3:
		board.first=group*10
		for p: float in [.062,.245,.376,.42,.529,.621]:
			board.t=p
			var old := board.serial
			board.queue_redraw()
			if board.shots:
				await RenderingServer.frame_post_draw
				var image := root.get_texture().get_image()
				var path := "user://p21_%d_%03d.png"%[group,roundi(p*1000)]
				check(image.save_png(path)==OK,"保存 "+path)
			else:
				await process_frame
				if old==board.serial: await process_frame
			check(board.serial>old,"实际绘制")
	board.free()
	print("P21_01 checks=%d errors=%d sky=%d bay=10"%[checks,errors,shapes.size()])
	quit(1 if errors else 0)
