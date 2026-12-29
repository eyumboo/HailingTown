extends SceneTree
## 不建旅行档。无窗口逐帧检查，带显示驱动并传 -- --shots 则另存渲染帧到 user://。
const Film=preload("res://art/story/adopt.gd")
const ScriptBook=preload("res://art/story/script.gd")
const TIMES:=[0.,.38,.80,1.6,2.5,3.8,4.,4.57,5.45,6.84,7.2,7.58,7.8,8.18,8.6,
	9.15,9.78,10.31,10.89,11.3,11.6,12.3,13.4,14.,14.74,15.13,15.56,16.7,17.8]
var checks:=0
var errors:=0


class Stage extends Node2D:
	var film: Film
	var time:=0.
	var hero:="a1"
	var frames:=0

	func _draw():
		film.draw(self,time,hero)
		frames+=1


class Trace:
	var xf:=Transform2D.IDENTITY
	var texture: Dictionary
	var stamps: Array=[]
	var frames: Array=[]
	var bad:=false
	var lead:=-1

	func draw_set_transform_matrix(value: Transform2D):
		xf=value
		bad=bad or not xf.is_finite()

	func draw_texture(tex,p,color): draw_texture_rect(tex,Rect2(p,tex.get_size()),false,color)
	func draw_texture_rect(tex,rect,_tile,color=Color.WHITE):
		draw_texture_rect_region(tex,rect,Rect2(Vector2.ZERO,tex.get_size()),color)

	func draw_texture_rect_region(tex,rect,src,color=Color.WHITE):
		bad=bad or not Rect2(Vector2.ZERO,tex.get_size()).encloses(src) or not rect.has_area()
		frames.append([tex,src,rect,xf,color])
		if tex==texture.family:
			var who:=int(src.position.y>=512)
			# 检查分层角色的头顶与脚底，反打和拉回都应完整留在画框内。
			var screen: Rect2=xf*rect
			if screen.position.y<36. or screen.end.y>=594. or who!=lead: bad=true
		if tex==Film.HEROES[1-lead]: bad=true
		if tex==texture.prints:
			stamps.append(Film.INK.find(src))
			var ink: Vector2=xf*rect.get_center()
			if ink.y>=592 or ink.y<70 or ink.x<30 or ink.x>=1250: bad=true

	func draw_polygon(points,_colors,uv=[],tex=null):
		if tex: bad=bad or uv.size()!=points.size()
		frames.append([points,xf])
	func draw_colored_polygon(_points,_color): pass
	func draw_rect(_rect,_color): pass
	func draw_line(_a,_b,_color,_width): pass
	func draw_arc(_p,_r,_a,_b,_steps,_color,_width): pass
	func draw_circle(_p,_r,_color): pass


func check(ok: bool, what: String) -> void:
	checks+=1
	if ok: return
	if errors<10: push_error("P22_01 "+what)
	errors+=1


func _inspect(d: Film, t: float, hero: String) -> Trace:
	var trace:=Trace.new()
	trace.texture=d._tex
	trace.lead=int(hero=="c2")
	d.draw(trace,t,hero)
	check(not trace.bad and trace.xf==Transform2D.IDENTITY,"取帧和还原 "+str(t))
	var wanted: Array=[] if t<7.8 else ([0] if t<11.3 else [0,1])
	check(trace.stamps==wanted,"脚印顺序 "+str(t))
	return trace


func _initialize():
	_run.call_deferred()


func _run():
	var stage:=Stage.new()
	stage.film=Film.new()
	stage.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var d:=stage.film
	for key in Film.FILES:
		check(d._tex[key]!=null and d._tex[key].get_width()>=1024,"原图 "+key)
	check(ScriptBook.CUES.adopt[1][0]==Film.FIRST and ScriptBook.CUES.adopt[2][0]==Film.SECOND,"签印音画节拍")
	for hero in ["a1","c2"]:
		var first:=_inspect(d,2.5,hero)
		var unique:={}
		for frame in 541:
			var at:=float(frame)/30.
			unique[hash(_inspect(d,at,hero).frames)]=true
		check(unique.size()>510,"动作采样 "+hero)
		check(first.frames==_inspect(d,2.5,hero).frames,"倒放回访 "+hero)
	for t in [1.,2.5,4.2,5.2,6.9,7.48,10.4,11.5,13.,14.,15.2,17.7]:
		var same:=_inspect(d,t,"a1").frames==_inspect(d,t,"c2").frames
		check(same==(t>=7.2 and t<14.),"两主角与纸张独立 "+str(t))
	var shots:="--shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	if shots: print("P22_01 output=",OS.get_user_data_dir())
	root.add_child(stage)
	var n:=0
	for hero in ["a1","c2"]:
		stage.hero=hero
		for t: float in TIMES:
			stage.time=t
			var old:=stage.frames
			stage.queue_redraw()
			if shots:
				await RenderingServer.frame_post_draw
				var img:=root.get_texture().get_image()
				check(img!=null and img.get_size()==Vector2i(1280,720),"实际分辨率")
				var file:="user://adopt_%s_%04d.png"%[hero,roundi(t*100)]
				check(img.save_png(file)==OK,"保存 "+file)
				n+=1
			else:
				await process_frame
				if stage.frames==old: await process_frame
			check(stage.frames>old,"场景重绘 "+str(t))
	stage.free()
	print("P22_01 checks=%d errors=%d heroes=2 shots=%d"%[checks,errors,n])
	quit(1 if errors else 0)
