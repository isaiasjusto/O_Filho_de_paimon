extends Node

var tracks := {}
var ambience: AudioStreamPlayer
var ambience_fade: Tween
var draining := false

func set_cinematic(active: bool) -> void:
	if draining or not is_instance_valid(ambience): return
	if ambience_fade and ambience_fade.is_valid(): ambience_fade.kill()
	ambience_fade = create_tween()
	ambience_fade.tween_property(ambience, "volume_db", -70.0 if active else -11.0, 0.32)

func _ready() -> void:
	for bus_name in ["Música", "Efeitos", "Vozes"]:
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")
	if DisplayServer.get_name() == "headless":
		return
	for key in ["focus", "click", "chain", "release", "wind", "voice", "impact", "step_stone", "step_lane"]:
		tracks[key] = synth(key)
	ambience = AudioStreamPlayer.new()
	ambience.bus = "Música"
	ambience.stream = tracks.wind
	ambience.volume_db = -11
	add_child(ambience)
	ambience.play()

func _exit_tree() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()

func drain() -> void:
	if draining: return
	draining = true
	if ambience_fade and ambience_fade.is_valid(): ambience_fade.kill()
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null
	if DisplayServer.get_name() != "headless":
		await get_tree().create_timer(0.24, true, false, true).timeout

func play(key: String) -> void:
	if draining or not tracks.has(key):
		return
	var player := AudioStreamPlayer.new()
	player.bus = "Vozes" if key == "voice" else "Efeitos"
	player.stream = tracks[key]
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()

func synth(key: String) -> AudioStreamWAV:
	const RATE := 22050
	var durations := {"focus": 0.12, "click": 0.24, "chain": 1.12, "release": 2.3, "wind": 12.0, "voice": 0.22, "impact": 0.26, "step_stone": 0.14, "step_lane": 0.11}
	var count := int(durations[key] * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2602
	var noise := 0.0
	for i in range(count):
		var t := float(i) / RATE
		var env := minf(t * 75.0, 1.0) * (1.0 - float(i) / count)
		noise = lerpf(noise, rng.randf_range(-1, 1), 0.16)
		var v := 0.0
		match key:
			"wind":
				var lfo := 0.7 + 0.3 * cos(TAU * t / 12.0)
				v = (sin(TAU * 55.0 * t) * 0.09 + sin(TAU * 82.5 * t) * 0.04 + sin(TAU * 110.0 * t) * 0.014 + noise * 0.11) * lfo
			"chain":
				v = (sin(TAU * 703.0 * t) * 0.19 + sin(TAU * 1214.0 * t) * 0.09 + noise * 0.44) * pow(maxf(0, sin(TAU * 7.0 * t)), 3.0) * env
			"release":
				v = (sin(TAU * (54.0 - 6.0 * t) * t) * 0.35 + noise * 0.48) * env
			"voice":
				v = (sin(TAU * 126.0 * t) * 0.14 + sin(TAU * 258.0 * t) * 0.05 + noise * 0.10) * env
			"impact":
				v = (sin(TAU * 740.0 * t) * 0.21 + noise * 0.63) * env * env
			"step_stone", "step_lane":
				var stone := key == "step_stone"
				v = (noise * 0.31 + sin(TAU * (133.0 if stone else 89.0) * t) * 0.23) * env * env * (1.0 if stone else 0.72)
			_:
				var pitch := 400.0 if key == "focus" else 295.0
				v = (sin(TAU * pitch * t) + sin(TAU * pitch * 2.51 * t) * 0.32) * 0.14 * env
		data.encode_s16(i * 2, int(clampf(v, -1, 1) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	if key == "wind":
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = count
	return stream
