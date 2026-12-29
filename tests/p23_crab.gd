extends SceneTree
## 两段各跑双主角完整时间轴，带 -- --shots 时录关键帧并逐像素比较正向和倒放。
const Crab := preload("res://art/story/crab.gd")
const Turtle := preload("res://art/story/turtle.gd")
const Score := preload("res://art/story/score.gd")
const TIMES := {
	"crab":[0.,.72,1.1,1.12,1.43,1.96,2.4,2.78,3.19,3.2,3.61,4.,4.8,5.58,5.6,5.85,6.4,7.2,8.,8.34,8.8,9.6,10.38,10.4,10.76,11.19,11.86,12.58,12.6,13.32,15.4,16.4,17.],
	"turtle":[0.,1.,1.62,2.1,2.7,3.33,4.08,4.2,4.4,5.05,5.64,6.3,7.34,7.59,7.6,8.3,8.46,8.98,9.77,10.49,11.52,11.6,12.65,13.26,14.41,14.5,14.8,15.44,16.28,17.4,18.]
}
const HERO := {"crab":[.72,1.12,3.61,4.8,5.6,6.4,8.],"turtle":[4.4,5.05]}
const COMMON := {"crab":[8.8,10.76,16.4],"turtle":[2.1,9.77,14.8]}
var id: String

class Viewer:
	extends Control
	var film: RefCounted
	var hero := "a1"
	var time := 0.
	var drawn := 0

	func _draw() -> void:
		film.draw(self,time,hero)
		drawn+=1


var screen: Viewer
var errors:=0
var checks:=0
var shots:=false
var count:=0
var directory:="//"


func _initialize() -> void:
	root.set_meta("journey_file","")
	shots="--shots" in OS.get_cmdline_user_args()
	if shots and DisplayServer.get_name()=="headless":
		quit(2)
		return
	directory=ProjectSettings.globalize_path("user://crab/")
	if shots: DirAccess.make_dir_recursive_absolute(directory)
	_run.call_deferred()


func _verify(ok: bool,msg: String) -> void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=12: printerr("FAIL ",msg)


func _paint(t: float,hero: String) -> void:
	screen.time=t
	screen.hero=hero
	var last:=screen.drawn
	screen.queue_redraw()
	await process_frame
	if screen.drawn==last: await process_frame
	_verify(screen.drawn>last,"重绘 %.3f"%t)


func _capture(t: float,hero: String,record:=true) -> int:
	await _paint(t,hero)
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	_verify(pic!=null and pic.get_size()==Vector2i(1280,720),"分辨率")
	var name:="%s_%s_%04d"%[id,hero,roundi(t*100.)]
	if record:
		_verify(pic.save_png(directory+name+".png")==OK,"写帧 "+name)
		count+=1
	return hash(pic.get_data())


func _render() -> void:
	var frames:={}
	for t in TIMES[id]: frames[t]=await _capture(t,"a1")
	for t in HERO[id]:
		_verify(await _capture(t,"c2")!=frames[t],"主角切换 %.2f"%t)
	for t in COMMON[id]:
		_verify(await _capture(t,"c2",false)==frames[t],"共用镜头 %.2f"%t)
	var back: Array=TIMES[id].duplicate()
	back.reverse()
	for j in range(0,back.size(),4):
		var t: float=back[j]
		_verify(await _capture(t,"a1",false)==frames[t],"倒放 %.2f"%t)
	if id=="turtle":
		_verify(frames[17.4]==frames[18.],"17.4 秒保持定格")
		_verify(frames[8.3]!=frames[8.46] and frames[14.5]!=frames[14.8],"转轮与压票")
	else:
		_verify(frames[8.8]!=frames[9.6] and frames[10.38]!=frames[10.76],"踮脚和跳起")


func _run() -> void:
	screen=Viewer.new()
	root.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	_verify(Crab.BEATS.size()==8 and is_equal_approx(Crab.BEATS[7]-Crab.BEATS[6],2.4),"空两拍")
	_verify(Crab.CHILD.get_size()==Vector2(1881,836) and Crab.SEA.get_size()==Vector2(1672,941),"孩子与海")
	_verify(Turtle.PARTS.get_size()==Vector2(1254,1254) and Turtle.COACH.get_width()==2172,"钟甲分层与列车")
	for name in ["crab","turtle"]:
		id=name
		screen.film=Crab.new() if id=="crab" else Turtle.new()
		var duration:=17 if id=="crab" else 18
		_verify(Score.CUES[id].size()==(4 if id=="crab" else 5),"分镜节拍")
		for cue in Score.CUES[id]: _verify(TIMES[id].has(cue[0]),"音效抽检")
		if shots:
			await _render()
		else:
			for hero in ["a1","c2"]:
				for i in duration*24+1: await _paint(i/24.,hero)
				for t in TIMES[id]: await _paint(t,hero)
				for t in [-.3,duration+4.2]: await _paint(t,hero)
	print("P23_CRAB checks=",checks," errors=",errors," draws=",screen.drawn," captures=",count)
	screen.queue_free()
	await process_frame
	quit(1 if errors else 0)
