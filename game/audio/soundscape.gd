extends Node
## 只控制当前游戏实例中的播放器。切图保留同一首乐曲的进度，环境音独立交接。
const THEMES := {
	"town": ["town", "sea"], "wild": ["wild", "wood"],
	"coast": ["wild", "sea"], "forest": ["wild", "wood"],
	"train": ["town", "train"], "dive": ["dive", "abyss"],
	"battle": ["battle", ""], "boss": ["boss", ""],
}
const TITLES := {"town":"风铃街的早晨","wild":"沿风车小径","dive":"深蓝回声","battle":"跃浪交锋","boss":"逆潮巨影"}
const BEDS := {"sea":"潮水拍岸","wood":"林间鸟鸣","abyss":"海底暗流","train":"车轮节拍","":"静音"}
const CUES := ["click","confirm","cancel","hit","skill","break","capture","evolve","switch","win","lose","sonar","chest","water","fire","thunder"]
const CHANNELS := ["main","music","ambience","effects"]
const DEFAULTS := [85,70,62,82]
const DEFAULT_FILE := "user://hailing-audio.cfg"
const TRACK_FADE := 0.74
const BED_FADE := 1.10
const MAX_CUES := 7
var settings_path := DEFAULT_FILE
var levels := DEFAULTS.duplicate()
var muted := false
var current := ""
var themes := {}
var effects: Array[AudioStreamPlayer] = []
var bank := {}
var cooldowns := {}
var play_count := 0
var pending_save := false
var error := false
var _wait := 0.0
var _next := 0
var audible := false


func _ready() -> void:
	audible = DisplayServer.get_name() != "headless"
	if get_tree().root.has_meta("audio_file"):
		settings_path = get_tree().root.get_meta("audio_file")
	_read()
	for i in MAX_CUES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		effects.append(player)
	_apply()


func _read() -> void:
	if settings_path.is_empty() or not FileAccess.file_exists(settings_path):
		return
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) != OK:
		return
	for i in CHANNELS.size():
		var v = cfg.get_value("mix", CHANNELS[i], DEFAULTS[i])
		if v is int:
			levels[i] = clampi(v, 0, 100)
	var saved_mute = cfg.get_value("mix", "muted", false)
	muted = saved_mute if saved_mute is bool else false


func flush() -> void:
	if not pending_save:
		return
	pending_save = false
	if settings_path.is_empty():
		return
	var cfg := ConfigFile.new()
	for i in CHANNELS.size():
		cfg.set_value("mix", CHANNELS[i], levels[i])
	cfg.set_value("mix", "muted", muted)
	error = cfg.save(settings_path) != OK


func _exit_tree() -> void:
	flush()
	stop_all()


func stop_all() -> void:
	for player in effects:
		player.stop()
		player.stream = null
	for row in themes.values():
		row.player.stop()
		row.player.stream = null
		row.player.queue_free()
	themes.clear()
	bank.clear()
	cooldowns.clear()
	current = ""


func _changed() -> void:
	pending_save = true
	_wait = 0.25
	_apply()


func set_level(channel: int, value: int) -> void:
	if channel < 0 or channel >= CHANNELS.size():
		return
	levels[channel] = clampi(value, 0, 100)
	_changed()


func toggle() -> void:
	muted = not muted
	_changed()


func reset() -> void:
	levels = DEFAULTS.duplicate()
	muted = false
	_changed()


func gain(channel: int) -> float:
	if muted:
		return 0.0
	return pow(levels[0] * levels[channel] / 10000.0, 1.16)


func _load_track(key: String, loop: bool) -> AudioStream:
	if bank.has(key):
		return bank[key]
	var path := "res://audio/" + key + (".ogg" if loop else ".wav")
	var clip: AudioStream = load(path)
	if clip is AudioStreamOggVorbis:
		clip.loop = true
	if clip:
		bank[key] = clip
	return clip


func scene(key: String) -> void:
	if not THEMES.has(key) or key == current:
		return
	current = key
	var pair: Array = THEMES[key]
	for name_id in themes:
		themes[name_id].target = 1.0 if name_id in pair else 0.0
	for i in 2:
		var name_id: String = pair[i]
		if name_id.is_empty() or themes.has(name_id):
			continue
		var stream := _load_track(name_id, true)
		if stream:
			var player := AudioStreamPlayer.new()
			player.stream = stream
			player.volume_linear = 0.0
			add_child(player)
			themes[name_id] = {"player":player, "channel":1+i, "mix":0.0, "target":1.0}
			if audible:
				player.play()


func _apply() -> void:
	for row in themes.values():
		row.player.volume_linear = row.mix * gain(row.channel)
	for player in effects:
		player.volume_linear = gain(3)


func play_cue(key: String) -> void:
	if not key in CUES or effects.is_empty() or gain(3) <= 0.0 or cooldowns.has(key):
		return
	var clip := _load_track(key, false)
	if clip == null:
		return
	# 只占空闲声道。连击打满所有声道时，替换最早的声音。
	var slot := _next
	for i in MAX_CUES:
		var candidate := (_next + i) % MAX_CUES
		if not effects[candidate].playing:
			slot = candidate
			break
	var player := effects[slot]
	player.stream = clip
	if audible:
		player.play()
	cooldowns[key] = 0.055 if key in ["click","hit","skill"] else 0.10
	_next = (slot + 1) % MAX_CUES
	play_count += 1


func _process(delta: float) -> void:
	if pending_save:
		_wait -= delta
		if _wait <= 0.0:
			flush()
	for k in cooldowns.keys():
		cooldowns[k] -= delta
		if cooldowns[k] <= 0.0:
			cooldowns.erase(k)
	for k in themes.keys():
		var row: Dictionary = themes[k]
		if row.mix == row.target and row.target > 0.0:
			continue
		var duration := TRACK_FADE if row.channel == 1 else BED_FADE
		row.mix = move_toward(row.mix, row.target, delta / duration)
		row.player.volume_linear = row.mix * gain(row.channel)
		if row.mix == 0.0:
			row.player.stop()
			row.player.stream = null
			row.player.queue_free()
			themes.erase(k)
