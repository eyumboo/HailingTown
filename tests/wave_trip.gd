extends SceneTree
## 从标题页进入，连续试战新稿 45 只，再复查首批 5 只和两图滑移。全程禁用玩家存档与验收记录。
## --shots 保存关键帧，--frames 以 60 fps 录制可选的连续实机画面。

const FIRST := [10,11,18,44,45]
# 展厅一基编号，与两批已认可设计图逐项对应。不要用游戏内待测表自动回填。
const NAMES := [
	"抱烬小熊猫","爆籽榴蜥","汽鸣鲀","蜕焰龙蝉","砧牙锻豚","汐弦鹦螺","弹潮飞鱼","鼓礁蛸","钩渊鳗","灯果拳虾",
	"枫斧犀鸟","苗圃貘","根笼鳄","刺果哨獴","绵梦睡鼠","三旋雷燕","疾电跳鼠","雷鼓熊蛙","雷闩招潮蟹","磁吻食蚁兽",
	"霜矢射水鱼","冰心雏企鹅","雪扉麝牛","寒梭蛛","滚绒海豹","折锋竹螳","托风伞蝠","拼羽琴鸟","回岚貂","巡羽蜻",
	"织岩鲤","崩岳蜗","棘轮犰狳","听砂星鼹","阵塔蚁后","分虹翠鸟","日冕鬣蜥","星露海龙","寻隙罗盘甲","游铃鲸",
	"剪影狸","夜幕眼蛾","引灯笼鱼","沉钟水母","绯花剑鳐","四拍啄木鸟","环轨龙猫","逆砂海马","穿隙蜂鸟","满穗仓鼠",
]
const DT := 1.0 / 60.0
var ui
var checks := 0
var errors := 0
var movie := ""
var stills := ""
var frames := 0


func _initialize() -> void:
	root.set_meta("journey_file","")
	root.set_meta("review_file","")
	var args := OS.get_cmdline_user_args()
	var folder := ProjectSettings.globalize_path("res://../build").simplify_path()
	if not OS.has_feature("editor"):
		folder = OS.get_executable_path().get_base_dir().get_base_dir()
	if "--shots" in args: stills = folder
	if "--frames" in args:
		movie = folder.path_join("wave2-frames")
		if DirAccess.make_dir_recursive_absolute(movie) != OK:
			quit(1)
			return
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		push_error("Wave: "+label)
		errors += 1


func _tap(code: Key) -> void:
	for down in [true,false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.pressed = down
		root.push_input(ev,true)


func _record(count: int, label := "") -> void:
	for n in count:
		ui._process(DT)
		if ui.duel != null: ui.duel._process(DT)
		var shot := n == count-1 and not label.is_empty() and not stills.is_empty()
		if shot or not movie.is_empty():
			await process_frame
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			if shot:
				_check(image.save_png(stills.path_join("wave2-"+label+".png"))==OK,label)
			if not movie.is_empty():
				if image.save_jpg(movie.path_join("%04d.jpg" % frames),0.97)!=OK: errors += 1
		frames += 1


func _choice() -> bool:
	for step in 100:
		if ui.duel.runner.phase == "choice": return true
		ui.duel._process(0.16)
	return false


func _walk(start: Vector2, dir: Vector2, ticks: int, finish: float, label: String) -> void:
	var ex = ui.explorer
	ex.visit(ui.journey.meadow,start,ui.journey.cooldowns)
	_check(ex.player.position.is_equal_approx(start),label+" spawn")
	ui.show_help = false
	ui.message_time = 0
	ui.grace = 3.0
	await _record(12)
	var stalled := 0
	var furthest_side := 0.0
	var legal := true
	for n in ticks:
		var before: Vector2 = ex.player.position
		ex._advance(dir,DT)
		ex.camera.force_update_scroll()
		var step: Vector2 = ex.player.position - before
		if step.is_zero_approx(): stalled += 1
		legal = legal and ex._can_stand(ex.player.position) and step.length() <= 2.802 and step.dot(dir) >= -0.001
		furthest_side = maxf(furthest_side,absf(dir.cross(ex.player.position-start)))
		await _record(1,label if n==ticks/2 else "")
	var end: Vector2 = ex.player.position
	_check(legal,label+" bounds and speed")
	_check(stalled==0 and furthest_side>5.0 and end.dot(dir)>finish,label+" clears obstacle")
	ex._advance(Vector2.ZERO,DT)
	_check(ex.player.position == end,label+" release")
	print(label," ",start," -> ",end," stopped=",stalled," side=",furthest_side)
	await _record(10)


func _trial(number: int) -> bool:
	var card: Dictionary = ui.gallery._entries[ui.gallery.selected]
	var expected := "ex%02d" % number
	_check(ui.gallery.detail and card.id==expected and card.name==NAMES[number-1],expected+" card")
	var art: AtlasTexture = card.texture
	var wave := "/wave1/" if number in FIRST else "/wave2/"
	_check(wave in art.atlas.resource_path and expected in art.atlas.resource_path,expected+" source "+art.atlas.resource_path)
	_check(art.get_width()>=160 and art.get_height()>=150,expected+" dimensions")
	await _record(60,"detail-"+expected)
	_tap(KEY_T)
	ui.duel.set_process(false)
	if not _choice():
		_check(false,expected+" missing input")
		return false
	_check(ui.duel.state.trial and ui.duel.state.teams[0][0].id==expected,expected+" trial")
	_check(ui.duel.moves[3].enabled and ui.duel.moves[3].name==card.skill,expected+" fourth move")
	var damage: int = ui.duel.moves[3].damage
	_check(ui.duel.selected==3,expected+" default selection")
	await _record(30,"trial-"+expected)
	_tap(KEY_4)
	var ev: Dictionary = ui.duel.runner.event
	_check(ev.get("trial_number")==number and ev.name==card.skill and ev.damage==damage,expected+" move and prediction")
	await _record(14,"launch-"+expected)
	await _record(10,"hit-"+expected)
	await _record(24)
	_tap(KEY_5)
	_check(ui.mode==ui.Mode.GALLERY and ui.gallery.detail and ui.gallery.selected==number-1,expected+" return")
	await process_frame
	return true


func _run() -> void:
	seed(8407)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui = current_scene.get_node("Interface/Outing")
	ui.set_process(false)
	_tap(KEY_V)
	_check(ui.mode==ui.Mode.GALLERY and ui.gallery._entries.size()==50,"50 cards")
	var entries: Array = ui.gallery._entries
	var skills := {}
	for i in 50:
		var entry: Dictionary = entries[i]
		_check(entry.featured==(i+1 not in FIRST) and not entry.effect.is_empty(),"wave and effect "+entry.id)
		_check(not entry.skill.is_empty() and not skills.has(entry.skill),"unique skill "+entry.id)
		skills[entry.skill]=true
	_check(ui.gallery.selected==0 and ui.marks.is_empty(),"no marks on open")
	await _record(90,"gallery")
	_tap(KEY_ENTER)
	var inspected := 0
	for number in range(1,51):
		if number in FIRST: continue
		if not await _trial(number):
			quit(1)
			return
		inspected += 1
		_tap(KEY_N)
	_check(inspected==45 and ui.gallery.selected==0 and ui.marks.is_empty(),"N loop and preserve")
	_tap(KEY_ESCAPE)
	await _record(60)
	movie = ""
	_tap(KEY_ENTER)
	for number in FIRST:
		for step in 50:
			if ui.gallery.selected==number-1: break
			_tap(KEY_RIGHT)
		if not await _trial(number):
			quit(1)
			return
	_check(ui.marks.is_empty(),"trials must not set marks")
	_tap(KEY_HOME)
	_tap(KEY_1)
	_tap(KEY_U)
	_check(ui.gallery.selected==1 and ui.gallery.detail,"U in detail")
	_tap(KEY_2)
	_tap(KEY_ESCAPE)
	_tap(KEY_END)
	_tap(KEY_U)
	_check(ui.gallery.selected==2 and not ui.gallery.detail,"U wraps and skips two statuses")
	_tap(KEY_ESCAPE)
	_check(ui.mode == ui.Mode.SELECT,"back to title")
	_tap(KEY_ENTER)
	ui.explorer.set_physics_process(false)
	await _walk(Vector2(476,470.5),Vector2.RIGHT,42,560,"town")
	_tap(KEY_G)
	_check(ui.journey.meadow,"meadow")
	await _walk(Vector2(970,782),Vector2.RIGHT,90,1154,"coast")
	_tap(KEY_V)
	_check(ui.mode==ui.Mode.GALLERY,"open on map")
	_tap(KEY_ESCAPE)
	_check(ui.mode==ui.Mode.WALK and ui.journey.meadow,"return to same map")
	print("WAVE checks=",checks," errors=",errors," frames=",frames)
	quit(1 if errors else 0)
