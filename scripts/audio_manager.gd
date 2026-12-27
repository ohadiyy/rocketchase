extends Node
## Autoload "Audio": every sound in RocketChase is synthesized at runtime.
## No sampled, ripped or copyrighted audio. Buses: Music, SFX (Chapter 11).

const SR := 22050

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx := 0
var _music: AudioStreamPlayer
var _engine: AudioStreamPlayer
var _boost: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _flight := false
var _music_tween: Tween
var _paused_duck := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	_rng.seed = 20261227
	_build_streams()
	_music = _make_player("music", "Music")
	_engine = _make_player("engine", "SFX")
	_boost = _make_player("boost", "SFX")
	_wind = _make_player("wind", "SFX")
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	apply_settings()
	_music.play()


func _setup_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


func _make_player(stream_name: String, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _streams.get(stream_name)
	p.bus = bus
	add_child(p)
	return p


# ------------------------------------------------------------- Public API --

func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not _streams.has(sound):
		return
	var p := _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = _streams[sound]
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()


func play_ui() -> void:
	play("tap", 1.0, -4.0)


func apply_settings() -> void:
	var music_vol := float(Save.data["settings"]["music"])
	var sfx_vol := float(Save.data["settings"]["sfx"])
	_set_bus("Music", music_vol)
	_set_bus("SFX", sfx_vol)


func _set_bus(bus: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(linear, 0.001, 1.0)))


## Flight mode: engine and wind loops take over, menu music is ducked to silence.
func set_flight(on: bool) -> void:
	_flight = on
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	var music_idx := AudioServer.get_bus_index("Music")
	_music_tween = create_tween()
	if on:
		_music_tween.tween_method(func(v: float): AudioServer.set_bus_volume_db(music_idx, v), 0.0, -60.0, 0.4)
		_music_tween.tween_callback(func(): _music.stop())
		_engine.volume_db = -80.0
		_wind.volume_db = -80.0
		_boost.volume_db = -80.0
		_engine.play()
		_wind.play()
		_boost.play()
		_engine.volume_db = -12.0
	else:
		_engine.stop()
		_wind.stop()
		_boost.stop()
		if not _music.playing:
			_music.play()
		apply_settings()
		var target := 0.0 if not _paused_duck else -18.0
		music_idx = AudioServer.get_bus_index("Music")
		_music_tween.tween_method(func(v: float): AudioServer.set_bus_volume_db(music_idx, v), -60.0, target, 0.4)


## Call every physics frame while flying. speed_ratio = speed / cruise (0..~1.7).
func update_engine(speed_ratio: float, boosting: bool, active: bool = true) -> void:
	if not _flight:
		return
	var r := clampf(speed_ratio, 0.0, 1.8)
	_engine.pitch_scale = 0.65 + r * 0.75
	_engine.volume_db = -16.0 + clampf(r, 0.0, 1.0) * 5.0 if active else -40.0
	_wind.volume_db = -26.0 + clampf(r, 0.0, 1.6) * 14.0 if active else -60.0
	_wind.pitch_scale = 0.8 + r * 0.3
	_boost.volume_db = (-9.0 if boosting else -60.0) if active else -60.0
	_boost.pitch_scale = 0.9 + r * 0.25


func set_paused(on: bool) -> void:
	_paused_duck = on
	var idx := AudioServer.get_bus_index("SFX")
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clampf(float(Save.data["settings"]["sfx"]), 0.001, 1.0)) + (-8.0 if on else 0.0))
	if not _flight:
		var m_idx := AudioServer.get_bus_index("Music")
		if m_idx != -1:
			AudioServer.set_bus_volume_db(m_idx, linear_to_db(clampf(float(Save.data["settings"]["music"]), 0.001, 1.0)) + (-14.0 if on else 0.0))


# ------------------------------------------------------------ Synthesis --

func _build_streams() -> void:
	_streams["tap"] = _synth(0.07, func(t: float, d: float) -> float:
		return sin(TAU * 720.0 * t) * exp(-t * 45.0) * 0.6)
	_streams["ding"] = _synth(0.38, func(t: float, d: float) -> float:
		var a := sin(TAU * 1180.0 * t) * exp(-t * 11.0)
		var b := sin(TAU * 1770.0 * t) * exp(-t * 16.0) * 0.5
		return (a + b) * 0.55)
	_streams["coin"] = _synth(0.28, func(t: float, d: float) -> float:
		var f := 1318.0 if t > 0.07 else 988.0
		return sin(TAU * f * t) * exp(-t * 12.0) * 0.5)
	_streams["combo"] = _synth(0.32, func(t: float, d: float) -> float:
		var f := 784.0 * pow(1.26, floor(t / 0.07))
		return sin(TAU * f * t) * exp(-fmod(t, 0.07) * 14.0) * 0.5)
	_streams["sparkle"] = _synth(0.8, func(t: float, d: float) -> float:
		var idx := int(t / 0.075)
		var lt := fmod(t, 0.075)
		var notes := [1046.5, 1318.5, 1568.0, 2093.0, 1568.0, 2093.0, 2637.0]
		var f: float = notes[clampi(idx, 0, notes.size() - 1)]
		return (sin(TAU * f * lt) + 0.4 * sin(TAU * f * 2.0 * lt)) * exp(-lt * 22.0) * 0.42 * (1.0 - t / d * 0.6))
	_streams["whoosh"] = _synth(0.36, func(t: float, d: float) -> float:
		var env := sin(PI * clampf(t / d, 0.0, 1.0))
		var n := _rng.randf_range(-1.0, 1.0)
		return n * env * (0.35 + 0.35 * sin(TAU * (8.0 + 20.0 * t) * t)) + sin(TAU * (900.0 - 1200.0 * t) * t) * env * 0.18)
	_streams["clank"] = _synth(0.34, func(t: float, d: float) -> float:
		var a := sin(TAU * 430.0 * t) * exp(-t * 20.0)
		var b := sin(TAU * 655.0 * t) * exp(-t * 28.0) * 0.6
		var c := sin(TAU * 1010.0 * t) * exp(-t * 38.0) * 0.4
		var n := _rng.randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.5
		return (a + b + c + n) * 0.5)
	_streams["boom"] = _synth(0.75, func(t: float, d: float) -> float:
		var env: float = exp(-t * 6.5)
		var n: float = _rng.randf_range(-1.0, 1.0) * 0.6 + sin(TAU * 64.0 * t) * 0.7 + sin(TAU * 110.0 * t) * 0.3 * exp(-t * 14.0)
		return clampf(n * env * 0.95, -1.0, 1.0))
	_streams["crash"] = _synth(1.3, func(t: float, d: float) -> float:
		var env: float = exp(-t * 3.4)
		var n: float = _rng.randf_range(-1.0, 1.0) * 0.55 + sin(TAU * (70.0 - 30.0 * t) * t) * 0.8
		return clampf(n * env * 0.95, -1.0, 1.0))
	_streams["splash"] = _synth(0.95, func(t: float, d: float) -> float:
		var env := sin(PI * clampf(t / d, 0.0, 1.0)) * exp(-t * 2.2)
		return _rng.randf_range(-1.0, 1.0) * env * 0.6)
	_streams["ignition"] = _synth(1.3, func(t: float, d: float) -> float:
		var env := clampf(t / 0.15, 0.0, 1.0) * (1.0 - t / d)
		var sweep := 70.0 + 240.0 * (t / d) * (t / d)
		return (sin(TAU * sweep * t) * 0.45 + _rng.randf_range(-1.0, 1.0) * 0.35 * (t / d)) * env)
	_streams["engine"] = _synth_loop(1.0, func(t: float, d: float) -> float:
		var n := _rng.randf_range(-1.0, 1.0) * 0.16
		return (sin(TAU * 60.0 * t) * 0.42 + sin(TAU * 120.0 * t + 0.4) * 0.24 + sin(TAU * 180.0 * t + 1.3) * 0.14 + sin(TAU * 240.0 * t + 2.0) * 0.08 + n) * 0.8)
	_streams["wind"] = _synth_loop(1.6, func(t: float, d: float) -> float:
		var n1 := _rng.randf_range(-1.0, 1.0)
		var n2 := _rng.randf_range(-1.0, 1.0)
		var mod := 0.6 + 0.4 * sin(TAU * 0.625 * t)
		return (n1 * 0.6 + n2 * 0.4) * mod * 0.38)
	_streams["boost"] = _synth_loop(0.8, func(t: float, d: float) -> float:
		var n := _rng.randf_range(-1.0, 1.0)
		return (n * 0.42 + sin(TAU * 220.0 * t) * 0.22 + sin(TAU * 440.0 * t) * 0.1) * 0.8)
	_streams["music"] = _synth_music()


func _synth(duration: float, fn: Callable) -> AudioStreamWAV:
	var frames := int(duration * SR)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in range(frames):
		var t := float(i) / float(SR)
		var v := clampf(float(fn.call(t, duration)), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SR
	s.stereo = false
	s.data = data
	return s


func _synth_loop(duration: float, fn: Callable) -> AudioStreamWAV:
	var frames := int(duration * SR)
	var raw := PackedFloat32Array()
	raw.resize(frames)
	for i in range(frames):
		raw[i] = float(fn.call(float(i) / float(SR), duration))
	# Crossfade the tail into the head so the loop is seamless.
	var fade := int(frames * 0.12)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in range(frames):
		var v := raw[i]
		if i < fade:
			var a := float(i) / float(fade)
			v = raw[i] * a + raw[frames - fade + i] * (1.0 - a)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SR
	s.stereo = false
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = frames
	return s


## One cheerful instrumental loop (8 s, 120 bpm) for menus (Chapter 11).
func _synth_music() -> AudioStreamWAV:
	var duration := 8.0
	var frames := int(duration * SR)
	var melody := [
		523.25, 659.25, 783.99, 659.25, 880.0, 783.99, 659.25, 587.33,
		523.25, 659.25, 783.99, 1046.5, 880.0, 783.99, 659.25, 783.99,
		440.0, 523.25, 659.25, 523.25, 880.0, 659.25, 523.25, 493.88,
		349.23, 440.0, 523.25, 659.25, 587.33, 523.25, 440.0, 392.0,
	]
	var bass := [130.81, 98.0, 110.0, 87.31]   # C, G, Am, F (one per 2 s)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var eighth := 0.25
	for i in range(frames):
		var t := float(i) / float(SR)
		var beat := int(t / eighth) % melody.size()
		var lt := fmod(t, eighth)
		var f: float = melody[beat]
		var mel := (sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.0 * t) * 0.12) * exp(-lt * 7.0) * 0.26
		var bar := int(t / 2.0) % bass.size()
		var bf: float = bass[bar]
		var blt := fmod(t, 0.5)
		var bs := (sin(TAU * bf * t) * 0.6 + sin(TAU * bf * 2.0 * t) * 0.15) * (0.5 + 0.5 * exp(-blt * 4.0)) * 0.22
		var chord_f: float = bass[bar] * 2.0
		var pad := (sin(TAU * chord_f * t) + sin(TAU * chord_f * 1.25 * t) * 0.7 + sin(TAU * chord_f * 1.5 * t) * 0.7) * 0.045
		data.encode_s16(i * 2, int(clampf(mel + bs + pad, -1.0, 1.0) * 28000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SR
	s.stereo = false
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = frames
	return s
