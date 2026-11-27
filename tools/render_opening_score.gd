extends SceneTree
## Renderiza a composição original e determinística. Execute com Godot --headless --script.

const RATE := 22050
const BPM := 96.0
const BEAT := 60.0 / BPM
const SECONDS := 80
const OUT := "res://assets/audio/opening.wav"
const CHORDS := [[38, 53, 57, 62], [34, 53, 58, 62], [41, 53, 56, 60], [33, 52, 55, 61]]
const MELODY := [69, 65, 64, 62, 65, 67, 70, 69, 68, 65, 60, 65, 64, 61, 67, 64]
var left := PackedFloat32Array()
var right := PackedFloat32Array()

func _initialize() -> void:
	render.call_deferred()

func render() -> void:
	left.resize(RATE * SECONDS)
	right.resize(RATE * SECONDS)
	for bar in 32:
		var chord: Array = CHORDS[bar % CHORDS.size()]
		var opening := bar < 4 or bar >= 25
		var force := bar >= 8 and bar < 29
		var quiet := bar >= 12 and bar < 16
		var chorus := bar >= 4
		var arpeggio := [chord[0] + 12, chord[1], chord[2], chord[3], chord[2], chord[1], chord[3], chord[2]]
		for eighth in 8:
			if eighth in [0, 2, 5, 7] or opening or quiet:
				mix_note("piano", arpeggio[eighth], bar * 4.0 + eighth * 0.5, 1.32, 0.14 if opening or quiet else 0.081, -0.20)
		if bar < 30:
			for i in 4:
				var note: int = MELODY[(bar * 4 + i) % MELODY.size()]
				if bar % 4 == 3 and i == 3: continue
				mix_note("piano" if opening or quiet else "strings", note, bar * 4.0 + i, 1.15, 0.105, 0.22)
		if chorus:
			mix_note("strings", chord[0], bar * 4.0, 4.15, 0.11 if quiet else 0.145, -0.10)
			for voice in range(1, 4):
				mix_note("choir", chord[voice], bar * 4.0 + voice * 0.17, 3.9, 0.096 if quiet else 0.115, -0.37 + (voice - 1) * 0.37)
		if force and not quiet:
			for i in [0, 1, 1.5, 2, 3, 3.5]:
				var length := 0.82 if i == 0 or i == 2 else 0.34
				mix_note("guitar", chord[0], bar * 4.0 + i, length, 0.16, -0.64)
				mix_note("guitar", chord[0] + 7, bar * 4.0 + i + 0.025, length, 0.14, 0.64)
			for i in [0, 2, 2.75]:
				mix_note("drum", 28, bar * 4.0 + i, 0.68, 0.20, 0.0)
			mix_note("drum", 42, bar * 4.0 + 3.0, 0.58, 0.11, 0.24)
	for timestamp in [0.0, 10.0, 20.0, 30.0, 40.0, 52.5, 62.5, 71.25]:
		mix_note("drum", 24, timestamp / BEAT, 1.80, 0.14, 0.0)
	var bytes := PackedByteArray()
	bytes.resize(left.size() * 4)
	for i in left.size():
		var t := float(i) / RATE
		var ramp := smoothstep(0.0, 0.48, t) * (1.0 - smoothstep(76.2, SECONDS, t))
		bytes.encode_s16(i * 4, int(tanh(left[i] * 1.82) * ramp * 30000))
		bytes.encode_s16(i * 4 + 2, int(tanh(right[i] * 1.82) * ramp * 30000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.stereo = true
	stream.mix_rate = RATE
	stream.data = bytes
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/audio"))
	var result := stream.save_to_wav(OUT)
	if result == OK: print("OPENING_SCORE_OK 80s")
	else: printerr(error_string(result))
	quit(0 if result == OK else 1)

func mix_note(instrument: String, midi: int, beat: float, duration: float, volume: float, pan: float) -> void:
	var start := roundi(beat * BEAT * RATE)
	var length := mini(roundi(duration * BEAT * RATE), left.size() - start)
	var frequency := 440.0 * pow(2.0, (midi - 69.0) / 12.0)
	var angular := TAU * frequency
	var l := sqrt((1.0 - pan) * 0.5) * volume
	var r := sqrt((1.0 + pan) * 0.5) * volume
	var echo := roundi(0.19 * RATE)
	for i in length:
		var t := float(i) / RATE
		var p := t * angular
		var end := float(length - i) / RATE
		var value := 0.0
		match instrument:
			"piano":
				var env := minf(t * 350.0, 1.0) * exp(-t * 4.1) * minf(end * 21.0, 1.0)
				value = (sin(p) + 0.34 * sin(p * 2.001) + 0.17 * sin(p * 3.01) * exp(-6.0 * t) + 0.11 * sin(p * 5.04) * exp(-11.0 * t)) * env * 0.74
			"strings":
				var phase := p + sin(TAU * 5.1 * t) * 0.14
				value = (sin(phase) * 0.62 + sin(phase * 2.0) * 0.26 + sin(phase * 3.01) * 0.13 + sin(phase * 4.0) * 0.09) * minf(t * 5.5, 1.0) * minf(end * 5.2, 1.0)
			"choir":
				var phase := p + sin(TAU * 4.6 * t + pan) * 0.22
				var formant := sin(phase) * 0.42 + sin(phase * 2.004) * 0.32 + sin(phase * 3.0) * 0.17 + sin(phase * 5.002) * 0.21 + sin(phase * 6.0) * 0.08
				value = formant * minf(t * 2.9, 1.0) * minf(end * 3.5, 1.0) * (0.82 + sin(t * 5.0 + pan) * 0.14)
			"guitar":
				var wave := sin(p) + 0.39 * sin(p * 2.01) + 0.21 * sin(p * 3.0) + 0.18 * sin(p * 5.99)
				var env := minf(t * 170.0, 1.0) * minf(end * 15.0, 1.0) * exp(-t * 2.8)
				value = tanh(wave * 2.8) * env * 0.69
			"drum":
				var grit := sin(float(i * 17 % 263) * 32.91) * sin(float(i * 341 % 937) * 14.92)
				value = (sin(p + 8.0 * (1.0 - exp(-24.0 * t))) * 0.79 + grit * 0.27 * exp(-t * 17.0)) * exp(-t * 7.2) * minf(end * 17.0, 1.0)
		var position := start + i
		left[position] += value * l
		right[position] += value * r
		if position + echo < left.size() and instrument in ["piano", "choir", "strings"]:
			left[position + echo] += value * r * 0.21
			right[position + echo] += value * l * 0.18
