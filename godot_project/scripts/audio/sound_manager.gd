extends Node

## Upgrade #7: SoundManager Prosedural Lengkap (BGM Dinamis Eksplorasi vs Boss + Slider Volume BGM/SFX)
## - 19 efek suara reaktif (termasuk dialogue_blip ala RPG)
## - 2 track BGM prosedural (Eksplorasi D minor & Boss Battle 140 BPM) dengan cross-fade mulus
## - Kontrol volume BGM & SFX terpisah + tombol Mute [M]

const SAMPLE_RATE: int = 22050

static var _instance: Node = null

var is_muted: bool = false
var bgm_volume_linear: float = 0.75
var sfx_volume_linear: float = 0.85

var _sfx_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _bgm_player: AudioStreamPlayer = null
var _bgm_explore_stream: AudioStreamWAV = null
var _bgm_boss_stream: AudioStreamWAV = null
var _current_bgm_mode: String = "explore"
var _rng := RandomNumberGenerator.new()


static func ensure_started(caller: Node) -> void:
	if _instance != null and is_instance_valid(_instance):
		return
	if caller == null or not caller.is_inside_tree():
		return
	var root := caller.get_tree().root
	var existing: Node = root.get_node_or_null("SoundManager")
	if existing != null:
		_instance = existing
		return
	var script_res := load("res://scripts/audio/sound_manager.gd") as GDScript
	if script_res == null:
		return
	var mgr: Node = script_res.new()
	mgr.name = "SoundManager"
	root.call_deferred("add_child", mgr)
	_instance = mgr


static func play(sfx_name: String, volume_db: float = -6.0, pitch_jitter: float = 0.06) -> void:
	if _instance != null and is_instance_valid(_instance):
		_instance.call("play_sfx", sfx_name, volume_db, pitch_jitter)


static func set_bgm_mode(mode: String) -> void:
	if _instance != null and is_instance_valid(_instance):
		_instance.call("switch_bgm", mode)


static func set_bgm_volume(val: float) -> void:
	if _instance != null and is_instance_valid(_instance):
		_instance.call("apply_bgm_volume", val)


static func set_sfx_volume(val: float) -> void:
	if _instance != null and is_instance_valid(_instance):
		_instance.call("apply_sfx_volume", val)


static func get_bgm_volume() -> float:
	if _instance != null and is_instance_valid(_instance):
		return float(_instance.get("bgm_volume_linear"))
	return 0.75


static func get_sfx_volume() -> float:
	if _instance != null and is_instance_valid(_instance):
		return float(_instance.get("sfx_volume_linear"))
	return 0.85


static func toggle_mute_global() -> bool:
	if _instance != null and is_instance_valid(_instance):
		return bool(_instance.call("toggle_mute"))
	return false


static func is_audio_muted() -> bool:
	if _instance != null and is_instance_valid(_instance):
		return bool(_instance.get("is_muted"))
	return false


func _ready() -> void:
	_instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 4242

	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_sfx_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	add_child(_bgm_player)

	_build_all_sfx()
	_bgm_explore_stream = _build_explore_bgm()
	_bgm_boss_stream = _build_boss_bgm()

	_bgm_player.stream = _bgm_explore_stream
	apply_bgm_volume(bgm_volume_linear)
	_bgm_player.play()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		toggle_mute()


func toggle_mute() -> bool:
	is_muted = not is_muted
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, is_muted)
	return is_muted


func apply_bgm_volume(val: float) -> void:
	bgm_volume_linear = clampf(val, 0.0, 1.0)
	if _bgm_player:
		if bgm_volume_linear <= 0.01:
			_bgm_player.volume_db = -80.0
		else:
			_bgm_player.volume_db = linear_to_db(bgm_volume_linear * 0.28)


func apply_sfx_volume(val: float) -> void:
	sfx_volume_linear = clampf(val, 0.0, 1.0)


func switch_bgm(mode: String) -> void:
	if mode == _current_bgm_mode or _bgm_player == null:
		return
	_current_bgm_mode = mode
	var target_stream: AudioStreamWAV = _bgm_boss_stream if mode == "boss" else _bgm_explore_stream
	var target_db: float = -80.0 if bgm_volume_linear <= 0.01 else linear_to_db(bgm_volume_linear * (0.34 if mode == "boss" else 0.28))

	var tween := create_tween()
	tween.tween_property(_bgm_player, "volume_db", -42.0, 0.35)
	tween.tween_callback(func():
		if is_instance_valid(_bgm_player) and target_stream != null:
			_bgm_player.stream = target_stream
			_bgm_player.play()
	)
	tween.tween_property(_bgm_player, "volume_db", target_db, 0.45)


func play_sfx(sfx_name: String, volume_db: float = -6.0, pitch_jitter: float = 0.06) -> void:
	if is_muted or sfx_volume_linear <= 0.01 or not _sfx_cache.has(sfx_name):
		return
	var stream := _sfx_cache[sfx_name] as AudioStreamWAV
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = volume_db + linear_to_db(sfx_volume_linear)
	player.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	player.play()


# ==============================================================================
# SINTESIS PCM 16-BIT UNTUK SFX & BGM DINAMIS
# ==============================================================================

func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var clamped: float = clampf(samples[i], -1.0, 1.0)
		var val: int = int(round(clamped * 32767.0))
		data.encode_s16(i * 2, val)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _gen_sweep(dur: float, f0: float, f1: float, amp: float = 0.5, noise_mix: float = 0.0, square_mix: float = 0.0) -> AudioStreamWAV:
	var count: int = int(dur * float(SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(count)
	var phase: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		var env: float = (1.0 - t) * (1.0 - t)
		if t < 0.05:
			env *= (t / 0.05)
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var s: float = sin(phase)
		if square_mix > 0.0:
			var sq: float = 1.0 if s >= 0.0 else -1.0
			s = lerpf(s, sq, square_mix)
		if noise_mix > 0.0:
			s = lerpf(s, _rng.randf_range(-1.0, 1.0), noise_mix)
		buf[i] = s * env * amp
	return _make_wav(buf)


func _gen_arpeggio(notes_hz: Array[float], note_dur: float, amp: float = 0.42) -> AudioStreamWAV:
	var samples_per_note: int = int(note_dur * float(SAMPLE_RATE))
	var total: int = samples_per_note * notes_hz.size() + int(0.25 * float(SAMPLE_RATE))
	var buf := PackedFloat32Array()
	buf.resize(total)
	for n_idx in range(notes_hz.size()):
		var freq: float = notes_hz[n_idx]
		var start_i: int = n_idx * samples_per_note
		var ring_len: int = int((note_dur + 0.22) * float(SAMPLE_RATE))
		for k in range(ring_len):
			var idx: int = start_i + k
			if idx >= total:
				break
			var t: float = float(k) / float(ring_len)
			var env: float = pow(1.0 - t, 1.8)
			if k < 120:
				env *= float(k) / 120.0
			var sec: float = float(k) / float(SAMPLE_RATE)
			var sig: float = sin(TAU * freq * sec) * 0.72 + sin(TAU * freq * 2.0 * sec) * 0.28
			buf[idx] += sig * env * amp
	return _make_wav(buf)


func _build_all_sfx() -> void:
	_sfx_cache["transform"] = _gen_arpeggio([440.0, 587.3, 880.0], 0.055, 0.42)
	_sfx_cache["magic"] = _gen_sweep(0.18, 860.0, 420.0, 0.45, 0.12, 0.15)
	_sfx_cache["slam"] = _gen_sweep(0.36, 150.0, 38.0, 0.75, 0.35, 0.25)
	_sfx_cache["dash"] = _gen_sweep(0.22, 620.0, 1280.0, 0.38, 0.42, 0.0)
	_sfx_cache["pickup"] = _gen_sweep(0.11, 340.0, 620.0, 0.38, 0.0, 0.1)
	_sfx_cache["throw"] = _gen_sweep(0.15, 520.0, 260.0, 0.38, 0.25, 0.0)
	_sfx_cache["switch"] = _gen_arpeggio([523.25, 659.25], 0.06, 0.38)
	_sfx_cache["timer"] = _gen_arpeggio([587.33, 880.0], 0.07, 0.4)
	_sfx_cache["fire"] = _gen_sweep(0.35, 280.0, 640.0, 0.5, 0.55, 0.0)
	_sfx_cache["door"] = _gen_sweep(0.55, 110.0, 72.0, 0.55, 0.45, 0.1)
	_sfx_cache["rock_break"] = _gen_sweep(0.32, 220.0, 60.0, 0.65, 0.65, 0.2)
	_sfx_cache["explode"] = _gen_sweep(0.48, 190.0, 32.0, 0.8, 0.6, 0.2)
	_sfx_cache["hit"] = _gen_sweep(0.14, 320.0, 130.0, 0.5, 0.25, 0.25)
	_sfx_cache["shield_break"] = _gen_arpeggio([987.77, 739.99, 523.25], 0.065, 0.48)
	_sfx_cache["hurt"] = _gen_sweep(0.24, 340.0, 140.0, 0.55, 0.15, 0.35)
	_sfx_cache["heal"] = _gen_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.075, 0.38)
	_sfx_cache["victory"] = _gen_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.13, 0.45)
	_sfx_cache["ui_click"] = _gen_sweep(0.06, 680.0, 920.0, 0.3, 0.0, 0.1)
	_sfx_cache["dialogue_blip"] = _gen_sweep(0.045, 540.0, 640.0, 0.22, 0.0, 0.15)


func _build_explore_bgm() -> AudioStreamWAV:
	var step_dur: float = 0.5
	var melody_notes: Array[float] = [
		293.66, 349.23, 440.00, 349.23,
		233.08, 293.66, 349.23, 293.66,
		196.00, 293.66, 392.00, 349.23,
		220.00, 277.18, 329.63, 440.00,
	]
	var bass_notes: Array[float] = [
		146.83, 146.83, 146.83, 146.83,
		116.54, 116.54, 116.54, 116.54,
		98.00,  98.00,  98.00,  98.00,
		110.00, 110.00, 110.00, 110.00,
	]

	var samples_per_step: int = int(step_dur * float(SAMPLE_RATE))
	var total: int = samples_per_step * melody_notes.size()
	var buf := PackedFloat32Array()
	buf.resize(total)

	for step in range(melody_notes.size()):
		var m_freq: float = melody_notes[step]
		var b_freq: float = bass_notes[step]
		var base_i: int = step * samples_per_step
		for k in range(samples_per_step):
			var idx: int = base_i + k
			var t: float = float(k) / float(samples_per_step)
			var sec: float = float(idx) / float(SAMPLE_RATE)

			var m_env: float = pow(1.0 - t, 2.2)
			if k < 180:
				m_env *= float(k) / 180.0
			var pluck: float = (sin(TAU * m_freq * sec) * 0.7 + sin(TAU * m_freq * 2.0 * sec) * 0.2) * m_env * 0.26

			var b_env: float = sin(t * PI) * 0.5 + 0.5
			var bass: float = sin(TAU * b_freq * sec) * b_env * 0.16

			buf[idx] = pluck + bass
	return _make_wav(buf, true)


func _build_boss_bgm() -> AudioStreamWAV:
	# Musik Boss Battle tegang (tempo cepat ~145 BPM, bass ostinato + lead dramatis D minor!)
	var step_dur: float = 0.21
	var lead_notes: Array[float] = [
		587.33, 0.0,    659.25, 698.46, 880.00, 698.46, 659.25, 587.33,
		523.25, 0.0,    587.33, 659.25, 698.46, 587.33, 523.25, 440.00,
		466.16, 587.33, 698.46, 880.00, 932.33, 880.00, 698.46, 587.33,
		554.37, 659.25, 880.00, 0.0,    880.00, 783.99, 698.46, 659.25,
	]
	var bass_notes: Array[float] = [
		146.83, 146.83, 293.66, 146.83, 146.83, 146.83, 293.66, 146.83,
		130.81, 130.81, 261.63, 130.81, 130.81, 130.81, 261.63, 130.81,
		116.54, 116.54, 233.08, 116.54, 116.54, 116.54, 233.08, 116.54,
		110.00, 110.00, 220.00, 110.00, 110.00, 138.59, 164.81, 220.00,
	]

	var samples_per_step: int = int(step_dur * float(SAMPLE_RATE))
	var total: int = samples_per_step * lead_notes.size()
	var buf := PackedFloat32Array()
	buf.resize(total)

	for step in range(lead_notes.size()):
		var l_freq: float = lead_notes[step]
		var b_freq: float = bass_notes[step]
		var base_i: int = step * samples_per_step
		var is_kick: bool = (step % 4 == 0)
		for k in range(samples_per_step):
			var idx: int = base_i + k
			var t: float = float(k) / float(samples_per_step)
			var sec: float = float(idx) / float(SAMPLE_RATE)

			# Bass ostinato menghentak
			var b_env: float = pow(1.0 - t, 1.5)
			var b_sin: float = sin(TAU * b_freq * sec)
			var b_sq: float = 1.0 if b_sin >= 0.0 else -1.0
			var bass: float = lerpf(b_sin, b_sq, 0.35) * b_env * 0.22

			# Lead staccato RPG Boss
			var lead: float = 0.0
			if l_freq > 1.0:
				var l_env: float = pow(1.0 - t, 1.4)
				if k < 90:
					l_env *= float(k) / 90.0
				var l_sin: float = sin(TAU * l_freq * sec)
				var l_sq: float = 1.0 if l_sin >= 0.0 else -1.0
				lead = lerpf(l_sin, l_sq, 0.28) * l_env * 0.20

			# Drum kick sintetis di tiap ketukan
			var kick: float = 0.0
			if is_kick and t < 0.38:
				var kt: float = t / 0.38
				var k_freq: float = lerpf(115.0, 38.0, kt)
				kick = sin(TAU * k_freq * (kt * 0.08)) * (1.0 - kt) * (1.0 - kt) * 0.24

			buf[idx] = bass + lead + kick
	return _make_wav(buf, true)
