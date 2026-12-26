class_name ProceduralSfx
extends Node

const SAMPLE_RATE: int = 22050

var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var _world_sfx_player: AudioStreamPlayer = null
var _last_world_sfx_msec: int = -10000
const WORLD_SFX_COOLDOWN_MSEC: int = 550

var _wav_chirp: AudioStreamWAV = null
var _wav_pickup: AudioStreamWAV = null
var _wav_drop: AudioStreamWAV = null
var _wav_ding: AudioStreamWAV = null
var _wav_bell_dong: AudioStreamWAV = null
var _wav_car_horn: AudioStreamWAV = null
var _wav_news_pop: AudioStreamWAV = null
var _wav_pa_squawk: AudioStreamWAV = null


func _ready() -> void:
	for i: int in range(6):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_world_sfx_player = AudioStreamPlayer.new()
	_world_sfx_player.volume_db = -6.0
	add_child(_world_sfx_player)

	_wav_chirp = _build_tone_sweep(540.0, 920.0, 0.16, true)
	_wav_pickup = _build_dual_tone(587.33, 880.0, 0.28)
	_wav_drop = _build_dual_tone(392.0, 523.25, 0.34)
	_wav_ding = _build_dual_tone(659.25, 987.77, 0.22)
	_wav_bell_dong = _build_bell_dong()
	_wav_car_horn = _build_car_horn()
	_wav_news_pop = _build_tone_sweep(240.0, 680.0, 0.36, true)
	_wav_pa_squawk = _build_dual_tone(480.0, 740.0, 0.32)


func play_chirp() -> void:
	_play_stream(_wav_chirp, -4.5, 1.0, true)


func play_pickup() -> void:
	_play_stream(_wav_pickup, -4.0, 1.0, true)


func play_rumour_drop(chain_count: int = 1) -> void:
	var pitch: float = clampf(0.95 + float(chain_count - 1) * 0.06, 0.95, 1.48)
	_play_stream(_wav_drop, -4.5, pitch, false)


func play_check_ding(chain_count: int = 1) -> void:
	var pitch: float = clampf(1.0 + float(chain_count - 1) * 0.05, 1.0, 1.42)
	_play_stream(_wav_ding, -8.5, pitch, false)


func play_bell_dong() -> void:
	_play_stream(_wav_bell_dong, -4.0, 1.0, false)


func play_car_horn() -> void:
	_play_stream(_wav_car_horn, -5.0, 1.0, false)


func play_news_bomb() -> void:
	_play_stream(_wav_news_pop, -5.0, 1.0, false)


func play_pa_squawk() -> void:
	_play_stream(_wav_pa_squawk, -5.5, 1.0, false)


func _play_stream(stream: AudioStreamWAV, vol_db: float, pitch_scale: float = 1.0, is_hero: bool = false) -> void:
	if stream == null or _players.is_empty():
		return
	var sfx_scale: float = 0.9
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("get_setting"):
		sfx_scale = clampf(float(save_mgr.call("get_setting", "sfx_volume", 0.9)), 0.0, 1.0)
	var final_db: float = -80.0 if sfx_scale <= 0.005 else (vol_db + linear_to_db(sfx_scale))
	if not is_hero:
		# Strictly ONE non-hero sound at a time with a clean breathing gap
		var now: int = Time.get_ticks_msec()
		if _world_sfx_player != null and _world_sfx_player.playing:
			return
		if (now - _last_world_sfx_msec) < WORLD_SFX_COOLDOWN_MSEC:
			return
		_last_world_sfx_msec = now
		if _world_sfx_player != null:
			_world_sfx_player.stream = stream
			_world_sfx_player.volume_db = final_db
			_world_sfx_player.pitch_scale = pitch_scale
			_world_sfx_player.play()
		return
	var p: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	p.stream = stream
	p.volume_db = final_db
	p.pitch_scale = pitch_scale
	p.play()


func _build_bell_dong() -> AudioStreamWAV:
	var duration: float = 1.45
	var count: int = int(SAMPLE_RATE * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var p1: float = 0.0
	var p2: float = 0.0
	var p3: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		p1 += (TAU * 220.0) / float(SAMPLE_RATE)
		p2 += (TAU * 440.0) / float(SAMPLE_RATE)
		p3 += (TAU * 554.37) / float(SAMPLE_RATE)
		var strike: float = exp(-t * 3.2)
		var val: float = (sin(p1) * 0.55 + sin(p2) * 0.30 + sin(p3) * 0.18) * strike
		var sample: int = clampi(int(val * 18000.0), -32767, 32767)
		data.encode_s16(i * 2, sample)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav


func _build_car_horn() -> AudioStreamWAV:
	var duration: float = 0.56
	var count: int = int(SAMPLE_RATE * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var p1: float = 0.0
	var p2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var beep_on: bool = (t < 0.36) or (t > 0.48)
		var env: float = 1.0 if beep_on else 0.05
		p1 += (TAU * 349.23) / float(SAMPLE_RATE)
		p2 += (TAU * 440.0) / float(SAMPLE_RATE)
		var wave: float = (sin(p1) + 0.35 * sin(p1 * 3.0) + sin(p2) + 0.35 * sin(p2 * 3.0)) * 0.36
		var sample: int = clampi(int(wave * env * 14500.0), -32767, 32767)
		data.encode_s16(i * 2, sample)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav


func _build_tone_sweep(f_start: float, f_end: float, duration: float, warble: bool) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(f_start, f_end, t)
		if warble:
			freq += sin(t * TAU * 4.0) * 65.0
		phase += (TAU * freq) / float(SAMPLE_RATE)
		var env: float = sin(t * PI) * (1.0 - t * 0.35)
		var sample: int = clampi(int(sin(phase) * env * 14000.0), -32767, 32767)
		data.encode_s16(i * 2, sample)

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav


func _build_dual_tone(f1: float, f2: float, duration: float) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	var p1: float = 0.0
	var p2: float = 0.0
	var split: int = int(count * 0.42)
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var val: float = 0.0
		if i < split:
			p1 += (TAU * f1) / float(SAMPLE_RATE)
			val = sin(p1) * (1.0 - float(i) / float(split) * 0.3)
		else:
			p2 += (TAU * f2) / float(SAMPLE_RATE)
			var local_t: float = float(i - split) / float(maxi(1, count - split))
			val = (sin(p2) + 0.35 * sin(p2 * 2.0)) * (1.0 - local_t)
		var env: float = minf(1.0, t * 18.0)
		var sample: int = clampi(int(val * env * 13500.0), -32767, 32767)
		data.encode_s16(i * 2, sample)

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav
