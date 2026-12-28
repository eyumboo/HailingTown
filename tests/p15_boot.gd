extends SceneTree
## 使用图形模式验证真实启动、声音切换和退出。--close 走系统关窗路径。
var ui
var checks:=0

func _initialize() -> void:
	root.set_meta("journey_file","user://boot-%s.json"%Time.get_ticks_usec())
	_run.call_deferred()


func _verify(ok:bool,description:String) -> void:
	if not ok:
		push_error("boot "+description)
		quit(1)
	checks+=1


func _tap(code:Key) -> void:
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)


func _run() -> void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	ui=current_scene.get_node("Interface/Outing")
	await create_timer(0.55).timeout
	var music=ui.sound
	_verify(music!=null and music.audible,"图形音频")
	_verify(music.current=="town" and music.themes.has("town"),"标题配乐")
	_verify(music.themes.town.player.playing and music.themes.sea.player.playing,"音乐与海浪")
	_tap(KEY_F3)
	_verify(ui.mixer!=null,"标题混音")
	_tap(KEY_E)
	_verify(music.current=="wild","试听野外")
	_tap(KEY_M)
	_verify(music.muted,"静音")
	_tap(KEY_M)
	_tap(KEY_ESCAPE)
	await process_frame
	_verify(ui.mixer==null and not music.muted and music.current=="town","退出还原")
	await create_timer(.33).timeout
	print("P15_BOOT checks=",checks," errors=0")
	if "--close" in OS.get_cmdline_user_args():
		ui.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	else:
		_tap(KEY_ESCAPE)
	# 若退出未响应，由调用方的 --quit-after 限时并检查运行时长。
