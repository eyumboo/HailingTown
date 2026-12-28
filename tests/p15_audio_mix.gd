extends SceneTree
## 独立的图形版音频检查。运行时用 --audio-driver Dummy，采样此测试进程内的混音。
const Music := preload("res://audio/soundscape.gd")
var music
var tap := AudioEffectCapture.new()
var checks := 0
var errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, tag: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",tag)


func _wait(ms: int) -> void:
	var at := Time.get_ticks_msec()+ms
	while Time.get_ticks_msec()<at:
		await process_frame


func _check_signal(label: String, cue := "", quiet := false) -> void:
	await _wait(180)
	tap.clear_buffer()
	if not cue.is_empty():
		music.play_cue(cue)
	await _wait(480)
	var n := tap.get_frames_available()
	_expect(n > 5000, label+" 混音帧数")
	if n == 0: return
	var samples := tap.get_buffer(n)
	var peak := 0.0
	var energy := 0.0
	for v in samples:
		peak = maxf(peak,maxf(absf(v.x),absf(v.y)))
		energy += v.length_squared()
	var rms := sqrt(energy/(2.0*n))
	print("AUDIO %s frames=%d peak=%.6f rms=%.6f" % [label,n,peak,rms])
	_expect(peak<0.99,label+" 无削波")
	_expect(peak < 0.0001 if quiet else rms > 0.00003,label+" 输出电平")


func _run() -> void:
	if DisplayServer.get_name()=="headless":
		printerr("图形版运行此专项，headless 仅执行 p15_audio.gd")
		quit(2)
		return
	root.set_meta("audio_file","")
	music = Music.new()
	root.add_child(music)
	tap.buffer_length = 2.0
	var at := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,tap)
	music.scene("town")
	await _wait(1200)
	await _check_signal("town")
	music.set_level(1,0)
	await _check_signal("sea")
	music.set_level(2,0)
	await _check_signal("quiet","",true)
	await _check_signal("hit","hit")
	music.toggle()
	await _check_signal("muted","chest",true)
	music.reset()
	music.scene("dive")
	await _wait(1200)
	await _check_signal("dive","sonar")
	music.scene("boss")
	await _wait(1200)
	await _check_signal("boss","break")
	music.stop_all()
	await _wait(180)
	AudioServer.remove_bus_effect(0,at)
	music.queue_free()
	await process_frame
	print("P15_AUDIO_MIX checks=%d errors=%d" % [checks,errors])
	quit(0 if errors==0 else 1)
