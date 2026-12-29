extends SceneTree
## 绝对秒抽检，两主角逐帧跑 19 秒。带渲染器加 -- --shots 另验画面和倒放。

const Film := preload("res://art/story/eclipse.gd")
const ScriptData := preload("res://art/story/script.gd")
const TIMES := [0.,1.42,2.98,3.6,3.91,4.58,5.13,5.5,6.34,6.8,8.03,9.27,9.6,10.49,10.50,
	10.89,10.97,11.69,12.8,13.39,13.4,13.86,14.27,14.9,15.2,15.72,16.15,17.64,18.99]

class Viewer:
	extends Control
	var film := Film.new()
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
	directory=ProjectSettings.globalize_path("user://eclipse/")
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
	var name:="%s_%04d"%[hero,roundi(t*100.)]
	if record:
		_verify(pic.save_png(directory+name+".png")==OK,"写帧 "+name)
		count+=1
	return hash(pic.get_data())


func _render() -> void:
	var frames:={}
	for t in TIMES: frames[t]=await _capture(t,"a1")
	for t in [1.42,2.98,5.5,6.34]:
		var other:=await _capture(t,"c2")
		_verify(other!=frames[t],"主角切换 %.2f"%t)
	for t in [3.91,9.27,12.8,15.2,17.64]:
		var shared:=await _capture(t,"c2",false)
		_verify(shared==frames[t],"共用镜头 %.2f"%t)
	for t in [14.9,10.97,8.03,5.13,2.98]:
		var repeated:=await _capture(t,"a1",false)
		_verify(repeated==frames[t],"绝对秒倒放 %.2f"%t)
	_verify(frames[9.6]==frames[10.49] and frames[12.8]==frames[13.39],"静默与定格")
	_verify(frames[10.50]!=frames[10.97] and frames[14.27]!=frames[15.2],"睁眼与展翼")


func _run() -> void:
	screen=Viewer.new()
	root.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	_verify(ScriptData.LINES.eclipse.size()==4 and ScriptData.CUES.eclipse.size()==5,"脚本节拍")
	_verify(Film.CLOUDS.get_size()==Vector2(1536,1024) and Film.EYE.get_size()==Vector2(1672,941),"新素材")
	if shots:
		await _render()
	else:
		for hero in ["a1","c2"]:
			for i in 571: await _paint(i/30.,hero)
			for t in [19.,15.20,10.9,3.61,0.,-1.,22.4]: await _paint(t,hero)
	print("P22_ECLIPSE checks=",checks," errors=",errors," draws=",screen.drawn," captures=",count)
	screen.queue_free()
	await process_frame
	quit(1 if errors else 0)
