extends SceneTree
## 独立检查两位主角与两段导演。带显示驱动时可传 -- --shots 由实机播放器输出带字幕帧。
const Puff := preload("res://art/story/prologue.gd")
const Rail := preload("res://art/story/isle.gd")
const Screen := preload("res://ui/story_screen.gd")
const Score := preload("res://art/story/score.gd")
const SAMPLES := {
	"prologue":[0.,.6,1.4,3.7,4.9,5.4,6.5,7.12,7.47,7.92,8.64,9.3,10.2,10.41,11.98,12.61,
		13.41,13.72,14.2,14.61,15.52,16.55,17.06,19.38],
	"isle":[0.,1.1,1.45,1.97,2.53,2.96,3.67,4.4,5.38,6.15,6.4,6.81,7.73,8.15,
		8.5,8.66,9.21,10.2,11.41,12.95,14.55,15.16,15.87,17.55]
}
var checks:=0
var errors:=0
var saved:=0


class Trace:
	var xf:=Transform2D.IDENTITY
	var key: Dictionary
	var calls: Array=[]
	var wrong:=""
	var who:=0
	var faces:=0
	var tickets:=0
	var mice:=0
	var lamps:=0
	var boards:=0
	var halves:=0
	var mill:=0
	var arms:=0
	var main_pos:=Vector2.ZERO
	var focus_prop:=Vector2.ZERO
	var face_y:=0.

	func draw_set_transform_matrix(tr: Transform2D) -> void:
		xf=tr
		if not tr.is_finite(): wrong="非有限变换"

	func draw_texture_rect(tex,rect,_tile,tint=Color.WHITE):
		draw_texture_rect_region(tex,rect,Rect2(Vector2.ZERO,tex.get_size()),tint)

	func draw_texture_rect_region(tex,rect,src,tint=Color.WHITE):
		var file: String=key.get(tex,"gradient")
		if not Rect2(Vector2.ZERO,tex.get_size()).encloses(src) or not rect.has_area():
			wrong="贴图区越界 "+file
		calls.append([file,src,rect,xf,tint])
		var p: Vector2=xf*rect.get_center()
		if file in ["family","stride","look"] or (file=="palms" and src.position.x<1000):
			var cut:=440. if file=="stride" else 512.
			if int(src.position.y>cut)!=who: wrong="主角或袖口错配 "+file
			faces+=1
			var eye:=.324 if file=="stride" else .230
			face_y=(xf*(rect.position+rect.size*Vector2(.51,eye))).y
			if file=="palms": arms+=1
		if file=="tokens": mill+=1
		if file=="station" and src==Rail.TICKET:
			tickets+=1
			main_pos=p
		if file=="station" and src==Rail.LAMP:
			lamps+=1
			focus_prop=p
			if tint.r>.6: wrong="提前通电"
		if file=="station" and src==Rail.BOARD: boards+=1
		if file=="seek": mice+=1
		if file=="drift" and src==Puff.FOLDED: main_pos=p
		if file=="drift" and src==Puff.FLASK: focus_prop=p

	func draw_polygon(points,colors,uv=[],tex=null):
		if tex:
			if uv.size()!=points.size(): wrong="投影顶点"
			for pt: Vector2 in uv:
				if pt.x<0. or pt.y<0. or pt.x>1. or pt.y>1.: wrong="纹理坐标越界"
			if points.size()==4 and key.get(tex)=="leaflet": halves+=1
		calls.append([xf,points,colors,uv])

	func draw_colored_polygon(pts,color): calls.append([xf,pts,color])
	func draw_rect(r,color): calls.append([xf,r,color])
	func draw_line(p,q,color,w): calls.append([xf,p,q,color,w])
	func draw_circle(p,r,color): calls.append([xf,p,r,color])


func check(ok: bool, what: String) -> void:
	checks+=1
	if ok: return
	if errors<12: push_error("P23_01 "+what)
	errors+=1


func _inspect(film,id: String,hero: String,t: float) -> int:
	var rec:=Trace.new()
	rec.who=int(hero=="c2")
	for name in film.g.tex: rec.key[film.g.tex[name]]=name
	film.draw(rec,t,hero)
	var label:="%s %s %.3f "%[id,hero,t]
	check(rec.wrong.is_empty() and rec.xf==Transform2D.IDENTITY and film.g.c==null,label+rec.wrong)
	if id=="isle":
		var mirror:=t>=7.8 and t<10.
		var end:=int(t>=14.2)
		check(rec.mice==(2 if mirror else 1) and rec.tickets==1,label+"单鼠、倒影与左半票")
		check(rec.boards==end and rec.lamps==end,label+"停电与缺格")
		if t<1.1 or (t>=4.61 and t<10.): check(rec.faces==0,label+"空车窗")
		else: check(rec.faces==1,label+"下车和拉灯")
		# 14.2 秒切拉绳特写，推回全景后同时核验灯和叶票。
		if t>=14.2: check(Rect2(50,49,1180,521).has_point(rec.focus_prop),label+"灯绳可见")
		if t>=14.7: check(rec.face_y>40 and rec.face_y<560,label+"拉绳后面部避开字幕")
		if t<14.2 or t>=16.2:
			check(Rect2(42,30,1196,574).has_point(rec.main_pos),label+"叶票可见 "+str(rec.main_pos))
	else:
		var opened:=t>=13.4
		check(rec.faces==(2 if t>=12.38 else 1),label+"手与主角")
		check(rec.halves==(2 if opened else 0) and rec.mill== (4 if opened else 0),label+"信纸风车")
		if t>=9.48 and t<11.32:
			check(Rect2(110,74,1060,460).has_point(rec.focus_prop),label+"漂流瓶特写")
		elif t>=4.8 and not opened:
			check(rec.main_pos.y<594. and rec.main_pos.y>70. and rec.main_pos.x>45. and rec.main_pos.x<1235.,
				label+"信纸可见 "+str(rec.main_pos))
	return hash(rec.calls)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var shots:="--shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	for id: String in ["prologue","isle"]:
		var hero_hash:={}
		var length:=20 if id=="prologue" else 18
		var film=(Puff if id=="prologue" else Rail).new()
		var hit_times: Array=[1.4,7.4,10.2,14.2] if id=="prologue" else [1.1,4.4,6.4,8.4,14.5]
		check(Score.CUES[id].map(func(hit): return hit[0])==hit_times,id+" 节拍")
		check(Screen.LENGTH[Screen.IDS.find(id)]==length,id+" 片长")
		for file in film.g.tex:
			var tex: Texture2D=film.g.tex[file]
			check(tex!=null and tex.get_width()>=1024,id+" "+file)
		for hero: String in ["a1","c2"]:
			var samples:=[]
			var hashes:={}
			for frame in length*30+1:
				var h:=_inspect(film,id,hero,float(frame)/30.)
				samples.append(h)
				hashes[h]=true
			check(hashes.size()>(length-1)*30,id+" 动作密度")
			for frame in range(length*30,0,-17):
				check(samples[frame]==_inspect(film,id,hero,float(frame)/30.),id+" 回退重播")
			var hold:=19.2 if id=="prologue" else 17.4
			check(samples[-1]==_inspect(film,id,hero,hold),id+" 末帧收住")
			hero_hash[hero]=samples
		check(hero_hash.a1[80]!=hero_hash.c2[80],id+" 切换主角")
		if id=="isle":
			check(hero_hash.a1[261]==hero_hash.c2[261],"倒影中没有主角")
		else:
			check(hero_hash.a1[552]!=hero_hash.c2[552],"手套跟随主角")
		film=null
		var screen:=Screen.new()
		root.add_child(screen)
		screen.set_process(false)
		for hero in ["a1","c2"]:
			screen.setup(hero,id)
			for t: float in SAMPLES[id]:
				screen.sec=t
				screen.queue_redraw()
				if shots:
					await RenderingServer.frame_post_draw
					var image:=root.get_texture().get_image()
					check(image!=null and image.get_size()==Vector2i(1280,720),id+" 画幅")
					var dest:="user://%s_%s_%04d.png"%[id,hero,roundi(t*100)]
					check(image.save_png(dest)==OK,dest)
					saved+=1
				else:
					await process_frame
				check(screen.directors.has(screen.reel) and screen.hero==hero and screen.sec==t,id+" 播放器")
		screen.free()
	if shots: print("P23_01 output=",OS.get_user_data_dir())
	print("P23_01 checks=%d errors=%d shots=%d heroes=2 films=2"%[checks,errors,saved])
	quit(1 if errors>0 else 0)
