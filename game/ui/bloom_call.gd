extends RefCounted
## 水下鲸鸣。音高随一口气连续下潜、回升，第三次长鸣才完整传出水面。
## 使用宿主的主音量与音效增益。每次演出只占自己的一路播放器。
const START := [0.18, 1.48, 2.85]
const DURATION := [1.13, 1.21, 2.32]
const RATE := 16000
var next := 0
var voice: AudioStreamPlayer


static func call_sound(index: int) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var seconds: float = DURATION[index]
	var n := roundi(seconds * RATE)
	var pcm := PackedByteArray()
	pcm.resize(2*n)
	var phase := 0.0
	var echo := roundi(RATE*0.132)
	for i in n:
		var t := float(i)/RATE
		var p := t/seconds
		var slide := smoothstep(0.08,0.61,p)
		var lift := smoothstep(0.47,0.93,p) * (112.0 if index == 2 else 24.0)
		var hz := 213.0-105.0*slide+lift+6*sin(13*t+sin(4*t))+4*sin(t*22)
		phase += TAU*hz/RATE
		var body := sin(phase) + 0.38*sin(2.013*phase+sin(4*t)) + 0.13*sin(3.04*phase)
		var tail := smoothstep(0.54,1.0,p)
		var envelope := smoothstep(0.0,0.22,p)*(1.0-tail)
		var sample := body*envelope*(8500.0 if index == 2 else 5900.0)
		if i >= echo: sample += pcm.decode_s16((i-echo)*2)*0.28*(1.0-tail)
		pcm.encode_s16(2*i,roundi(sample))
	clip.data = pcm
	return clip


func advance(c, age: float) -> void:
	var sound = c.get("sound")
	if voice != null: voice.volume_linear = sound.gain(3) if sound != null else 0.0
	while next < START.size() and age >= START[next]:
		var i := next
		next += 1
		if sound == null or not sound.audible or age >= START[i]+DURATION[i]: continue
		if voice == null:
			voice = AudioStreamPlayer.new()
			c.add_child(voice)
		voice.volume_linear = sound.gain(3)
		voice.stream = call_sound(i)
		voice.play(age-START[i])


func stop() -> void:
	if voice != null:
		voice.stop()
		voice.stream = null
		voice.queue_free()
		voice = null
