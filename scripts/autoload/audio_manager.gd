extends Node

# Global AudioManager autoload providing synthesized gameplay + 5-beat Hero Intro
# stings, with clean optional @export hooks for custom .ogg music/voiceovers and
# automatic SaveManager volume scaling.

signal voice_caption_triggered(text: String)

const SAMPLE_RATE: int = 22050
const MUSIC_SAMPLE_RATE: int = 11025
const VOICE_CAPTIONS_PATH: String = "res://assets/audio/voices/captions.json"
const SFX_POOL_SIZE: int = 12
const SFX_MIN_COOLDOWN_MSEC: int = 75
const NON_HERO_SFX_COOLDOWN_MSEC: int = 650
const VOICE_POOL_SIZE: int = 10
const VOICE_COOLDOWN_MSEC: int = 1200
const NON_HERO_VOICE_GLOBAL_COOLDOWN_MSEC: int = 1800

const BUILTIN_TRACKS: Array[Dictionary] = [
	{"id": "cafe_mischief", "label": "Café Mischief", "is_custom": false, "path": ""},
	{"id": "sneaky_spy", "label": "Sneaky Spy Pigeon", "is_custom": false, "path": ""},
	{"id": "sunny_market", "label": "Sunny Market Hop", "is_custom": false, "path": ""},
	{"id": "cartoon_chaos", "label": "Cartoon Chaos", "is_custom": false, "path": ""},
	{"id": "off", "label": "Off / Ambient Only", "is_custom": false, "path": ""},
]

@export var custom_intro_music: AudioStream = null
@export var custom_plaza_music: AudioStream = null

var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx_idx: int = 0
var _voice_players: Array[AudioStreamPlayer] = []
var _next_voice_idx: int = 0
var _music_player: AudioStreamPlayer = null
var _music_calm_player: AudioStreamPlayer = null
var _music_buzz_player: AudioStreamPlayer = null
var _music_pursuit_player: AudioStreamPlayer = null
var _ambience_calm_player: AudioStreamPlayer = null
var _ambience_panic_player: AudioStreamPlayer = null
var _target_amb_calm: float = 0.0
var _target_amb_panic: float = 0.0
var _cur_amb_calm: float = 0.0
var _cur_amb_panic: float = 0.0
var _last_play_msec: Dictionary = {}
var _web_unlocked: bool = false

var _master_vol: float = 0.85
var _music_vol: float = 0.72
var _sfx_vol: float = 0.90
var _music_muted: bool = false

var _target_calm_gain: float = 0.0
var _target_buzz_gain: float = 0.0
var _target_pursuit_gain: float = 0.0
var _cur_calm_gain: float = 0.0
var _cur_buzz_gain: float = 0.0
var _cur_pursuit_gain: float = 0.0
var _music_duck_mult: float = 1.0

var _sfx_bank: Dictionary = {}
var _wav_timpani: AudioStreamWAV = null
var _wav_brass_swell: AudioStreamWAV = null
var _wav_coo: AudioStreamWAV = null
var _wav_whoosh: AudioStreamWAV = null
var _wav_bloop: AudioStreamWAV = null
var _wav_boing: AudioStreamWAV = null
var _wav_fanfare: AudioStreamWAV = null
var _wav_perfect: AudioStreamWAV = null
var _wav_whistle: AudioStreamWAV = null
var _wav_thwap: AudioStreamWAV = null
var _wav_bonk: AudioStreamWAV = null
var _wav_chirp: AudioStreamWAV = null
var _wav_officer_whistle: AudioStreamWAV = null
var _wav_trip: AudioStreamWAV = null
var _wav_shutter: AudioStreamWAV = null
var _wav_ui_tick: AudioStreamWAV = null
var _wav_ui_paper_flip: AudioStreamWAV = null
var _wav_ui_fabric_pop: AudioStreamWAV = null
var _wav_ui_wood_click: AudioStreamWAV = null
var _wav_demo_check: AudioStreamWAV = null
var _wav_splash: AudioStreamWAV = null
var _wav_stamp: AudioStreamWAV = null
var _wav_spy_iris: AudioStreamWAV = null
var _wav_voice_pigeon: AudioStreamWAV = null
var _wav_voice_pigeon_victory: AudioStreamWAV = null
var _wav_voice_citizen: AudioStreamWAV = null
var _wav_voice_citizen_huddle: AudioStreamWAV = null
var _wav_voice_citizen_slip: AudioStreamWAV = null
var _wav_voice_citizen_rescue: AudioStreamWAV = null
var _wav_voice_officer: AudioStreamWAV = null
var _wav_voice_officer_oof: AudioStreamWAV = null
var _wav_voice_mayor: AudioStreamWAV = null
var _wav_voice_mayor_calm: AudioStreamWAV = null
var _wav_voice_mayor_pond: AudioStreamWAV = null

var _voice_cooldown_msec: Dictionary = {}
var _last_non_hero_sfx_msec: int = -10000
var _last_non_hero_voice_msec: int = -10000
var _active_non_hero_sfx_player: AudioStreamPlayer = null
var _voice_duck_timer: float = 0.0
var _voice_captions: Dictionary = {}
var _active_track_id: String = "cafe_mischief"
var _track_cache: Dictionary = {}
var _active_ambient_level: String = "world_01"
var _amb_beds: Dictionary = {}
var _building_tracks: Dictionary = {}
var _building_amb: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	_music_calm_player = AudioStreamPlayer.new()
	_music_calm_player.volume_db = -80.0
	add_child(_music_calm_player)
	_music_buzz_player = AudioStreamPlayer.new()
	_music_buzz_player.volume_db = -80.0
	add_child(_music_buzz_player)
	_music_pursuit_player = AudioStreamPlayer.new()
	_music_pursuit_player.volume_db = -80.0
	add_child(_music_pursuit_player)
	_ambience_calm_player = AudioStreamPlayer.new()
	_ambience_calm_player.volume_db = -80.0
	add_child(_ambience_calm_player)
	_ambience_panic_player = AudioStreamPlayer.new()
	_ambience_panic_player.volume_db = -80.0
	add_child(_ambience_panic_player)

	_ensure_audio_buses()

	for i: int in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_players.append(p)
	for i: int in range(VOICE_POOL_SIZE):
		var vp := AudioStreamPlayer.new()
		vp.bus = &"SFX"
		add_child(vp)
		_voice_players.append(vp)
	for mp: AudioStreamPlayer in [_music_player, _music_calm_player, _music_buzz_player, _music_pursuit_player, _ambience_calm_player, _ambience_panic_player]:
		if mp != null:
			mp.bus = &"Music"

	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0 and AudioServer.get_bus_effect_count(master_idx) == 0:
		var limiter := AudioEffectLimiter.new()
		limiter.ceiling_db = -1.5
		limiter.threshold_db = -4.0
		AudioServer.add_bus_effect(master_idx, limiter)

	_wav_coo = _build_pigeon_coo()
	_wav_boing = _build_hat_boing()
	_wav_perfect = _build_perfect_chime()
	_wav_thwap = _build_paper_thwap()
	_wav_ui_tick = _build_ui_tick()
	_wav_ui_wood_click = _wav_ui_tick
	_wav_ui_paper_flip = _synth_44k_clip(0.11, 880.0, 420.0, "noise")
	_wav_ui_fabric_pop = _synth_44k_clip(0.10, 320.0, 620.0, "sine")
	_wav_demo_check = _build_demo_check()
	_build_hq_sfx_bank()
	call_deferred("_finish_secondary_sfx_async")

	_load_voice_captions()
	apply_volume_settings()
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		_start_music_loops()


func _finish_secondary_sfx_async() -> void:
	if _wav_timpani == null:
		_wav_timpani = _build_timpani()
	if _wav_brass_swell == null:
		_wav_brass_swell = _build_brass_triad(1.8)
	if _wav_whoosh == null:
		_wav_whoosh = _build_wing_whoosh()
	if _wav_bloop == null:
		_wav_bloop = _build_bubble_bloop()
	if _wav_fanfare == null:
		_wav_fanfare = _build_title_fanfare()
	if DisplayServer.get_name() != "headless" and is_inside_tree():
		await get_tree().process_frame
	if _wav_whistle == null:
		_wav_whistle = _build_slide_whistle()
	if _wav_bonk == null:
		_wav_bonk = _build_bonk_spinout()
	if _wav_chirp == null:
		_wav_chirp = _build_taunt_chirp()
	if _wav_officer_whistle == null:
		_wav_officer_whistle = _build_officer_whistle()
	if _wav_trip == null:
		_wav_trip = _build_officer_trip()
	if _wav_shutter == null:
		_wav_shutter = _build_camera_shutter()
	if DisplayServer.get_name() != "headless" and is_inside_tree():
		await get_tree().process_frame
	if _wav_splash == null:
		_wav_splash = _build_splash_plop()
	if _wav_stamp == null:
		_wav_stamp = _build_stamp_whoosh()
	if _wav_spy_iris == null:
		_wav_spy_iris = _build_spy_iris_sting()
	if _wav_voice_pigeon == null:
		_wav_voice_pigeon = _build_voice_pigeon()
	if _wav_voice_pigeon_victory == null:
		_wav_voice_pigeon_victory = _build_voice_pigeon_victory()
	if _wav_voice_citizen == null:
		_wav_voice_citizen = _build_voice_citizen()
	if DisplayServer.get_name() != "headless" and is_inside_tree():
		await get_tree().process_frame
	if _wav_voice_citizen_huddle == null:
		_wav_voice_citizen_huddle = _build_voice_citizen_huddle()
	if _wav_voice_citizen_slip == null:
		_wav_voice_citizen_slip = _build_voice_citizen_slip()
	if _wav_voice_citizen_rescue == null:
		_wav_voice_citizen_rescue = _build_voice_citizen_rescue()
	if _wav_voice_officer == null:
		_wav_voice_officer = _build_voice_officer()
	if _wav_voice_officer_oof == null:
		_wav_voice_officer_oof = _build_voice_officer_oof()
	if _wav_voice_mayor == null:
		_wav_voice_mayor = _build_voice_mayor()
	if _wav_voice_mayor_calm == null:
		_wav_voice_mayor_calm = _build_voice_mayor_calm()
	if _wav_voice_mayor_pond == null:
		_wav_voice_mayor_pond = _build_voice_mayor_pond()


func _start_music_loops() -> void:
	if _target_calm_gain > 0.005:
		_apply_active_music_stream(true)
	if _ambience_calm_player != null and _target_amb_calm > 0.005:
		_request_ambient_bed_async(_active_ambient_level)


func _load_voice_captions() -> void:
	_voice_captions.clear()
	if not FileAccess.file_exists(VOICE_CAPTIONS_PATH):
		return
	var f: FileAccess = FileAccess.open(VOICE_CAPTIONS_PATH, FileAccess.READ)
	if f == null:
		return
	var json := JSON.new()
	if json.parse(f.get_as_text()) == OK and typeof(json.data) == TYPE_DICTIONARY:
		var entries: Variant = (json.data as Dictionary).get("entries", {})
		if typeof(entries) == TYPE_DICTIONARY:
			_voice_captions = entries as Dictionary
	f.close()


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _voice_duck_timer > 0.0:
		_voice_duck_timer = maxf(0.0, _voice_duck_timer - delta)
	var track_off: bool = (_active_track_id == "off")
	var voice_duck: float = 0.45 if _voice_duck_timer > 0.0 else 1.0
	var eff_vol: float = 0.0 if (_music_muted or track_off) else (_music_vol * _music_duck_mult * voice_duck)
	var rate: float = minf(1.0, delta * 3.5)
	_cur_calm_gain = lerpf(_cur_calm_gain, _target_calm_gain * eff_vol, rate)
	_cur_buzz_gain = lerpf(_cur_buzz_gain, _target_buzz_gain * eff_vol, rate)
	_cur_pursuit_gain = lerpf(_cur_pursuit_gain, _target_pursuit_gain * eff_vol, rate)

	if _music_calm_player != null:
		if _target_calm_gain > 0.005 and not track_off and not _music_muted and (not OS.has_feature("web") or _web_unlocked):
			if _music_calm_player.stream == null or not _music_calm_player.playing:
				_apply_active_music_stream(false)
		_music_calm_player.volume_db = -80.0 if _cur_calm_gain <= 0.004 else (-12.0 + linear_to_db(_cur_calm_gain))
	if _music_buzz_player != null:
		if _target_buzz_gain > 0.005 and not track_off and not _music_muted and _music_buzz_player.stream == null and (not OS.has_feature("web") or _web_unlocked):
			_request_track_async("buzz")
		_music_buzz_player.volume_db = -80.0 if _cur_buzz_gain <= 0.004 else (-12.0 + linear_to_db(_cur_buzz_gain))
	if _music_pursuit_player != null:
		if _target_pursuit_gain > 0.005 and not track_off and not _music_muted and _music_pursuit_player.stream == null and (not OS.has_feature("web") or _web_unlocked):
			_request_track_async("pursuit")
		_music_pursuit_player.volume_db = -80.0 if _cur_pursuit_gain <= 0.004 else (-10.0 + linear_to_db(_cur_pursuit_gain))

	var amb_eff: float = 0.0 if _sfx_vol <= 0.005 else (_sfx_vol * _music_duck_mult)
	_cur_amb_calm = lerpf(_cur_amb_calm, _target_amb_calm * amb_eff, rate)
	_cur_amb_panic = lerpf(_cur_amb_panic, _target_amb_panic * amb_eff, rate)
	if _ambience_calm_player != null:
		if _target_amb_calm > 0.005 and _ambience_calm_player.stream == null and (not OS.has_feature("web") or _web_unlocked):
			_request_ambient_bed_async(_active_ambient_level)
		_ambience_calm_player.volume_db = -80.0 if _cur_amb_calm <= 0.004 else (-18.0 + linear_to_db(_cur_amb_calm))
	if _ambience_panic_player != null:
		_ambience_panic_player.volume_db = -80.0


func set_music_context(state_name: String, panic_pct: int, pursuit_active: bool, is_modal: bool) -> void:
	_music_duck_mult = 0.42 if (state_name == "PAUSED" or is_modal) else 1.0
	# Keep background music & ambience minimal and non-disturbing (no stacked murmur hiss!)
	_target_amb_panic = 0.0
	if state_name == "HERO_INTRO":
		_target_calm_gain = 0.18
		_target_buzz_gain = 0.0
		_target_pursuit_gain = 0.0
		_target_amb_calm = 0.12
	elif state_name == "VICTORY":
		_target_calm_gain = 0.62
		_target_buzz_gain = 0.0
		_target_pursuit_gain = 0.0
		_target_amb_calm = 0.08
	elif pursuit_active:
		_target_calm_gain = 0.40
		_target_buzz_gain = 0.0
		_target_pursuit_gain = 0.45
		_target_amb_calm = 0.0
	elif panic_pct >= 50:
		_target_calm_gain = 0.56
		_target_buzz_gain = 0.28
		_target_pursuit_gain = 0.0
		_target_amb_calm = 0.0
	elif state_name == "TITLE":
		# Pure silence on the Title screen page (zero hum, drone, or ambient noise)
		_target_calm_gain = 0.0
		_target_buzz_gain = 0.0
		_target_pursuit_gain = 0.0
		_target_amb_calm = 0.0
	else:
		_target_calm_gain = 0.62
		_target_buzz_gain = 0.0
		_target_pursuit_gain = 0.0
		_target_amb_calm = 0.0 if _active_track_id == "off" else 0.14


func toggle_music_mute() -> bool:
	_music_muted = not _music_muted
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("set_setting"):
		save_mgr.call("set_setting", "music_muted", _music_muted)
	return _music_muted


func apply_volume_settings() -> void:
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null and save_mgr.has_method("get_setting"):
		_master_vol = clampf(float(save_mgr.call("get_setting", "master_volume", 0.85)), 0.0, 1.0)
		_music_vol = clampf(float(save_mgr.call("get_setting", "music_volume", 0.72)), 0.0, 1.0)
		_sfx_vol = clampf(float(save_mgr.call("get_setting", "sfx_volume", 0.90)), 0.0, 1.0)
		_music_muted = bool(save_mgr.call("get_setting", "music_muted", false))
		var saved_track: String = String(save_mgr.call("get_setting", "music_track", "cafe_mischief"))
		if saved_track != "" and saved_track != _active_track_id:
			_active_track_id = saved_track
			_apply_active_music_stream(true)
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(0.0001, _master_vol)))
		AudioServer.set_bus_mute(master_idx, _master_vol <= 0.005)
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	if sfx_idx >= 0:
		AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(maxf(0.0001, _sfx_vol)))
		AudioServer.set_bus_mute(sfx_idx, _sfx_vol <= 0.005)
	var mus_idx: int = AudioServer.get_bus_index("Music")
	if mus_idx >= 0:
		var m_off: bool = _music_muted or _active_track_id == "off"
		AudioServer.set_bus_volume_db(mus_idx, -80.0 if m_off else linear_to_db(maxf(0.0001, _music_vol)))
		AudioServer.set_bus_mute(mus_idx, m_off)


func _ensure_audio_buses() -> void:
	if AudioServer.get_bus_index("SFX") < 0:
		AudioServer.add_bus()
		var idx: int = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")
	if AudioServer.get_bus_index("Music") < 0:
		AudioServer.add_bus()
		var midx: int = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(midx, "Music")
		AudioServer.set_bus_send(midx, "Master")
	var s_idx: int = AudioServer.get_bus_index("SFX")
	if s_idx >= 0:
		AudioServer.set_bus_volume_db(s_idx, 0.0)
		AudioServer.set_bus_mute(s_idx, false)
	var m_idx: int = AudioServer.get_bus_index("Master")
	if m_idx >= 0:
		AudioServer.set_bus_volume_db(m_idx, 0.0)
		AudioServer.set_bus_mute(m_idx, false)


func stop_all_cinematic_audio() -> void:
	if _music_player != null and _music_player.playing:
		_music_player.stop()
	for p: AudioStreamPlayer in _sfx_players:
		if p.playing:
			p.stop()


func cut_for_comedy_beat() -> void:
	if _music_player != null and _music_player.playing:
		_music_player.stop()
	for p: AudioStreamPlayer in _sfx_players:
		if p.stream == _wav_brass_swell and p.playing:
			p.stop()


func play_intro_timpani() -> void:
	if custom_intro_music != null and _music_player != null:
		_music_player.stream = custom_intro_music
		_music_player.volume_db = -5.0
		_music_player.play()
		return
	if _wav_timpani == null:
		_wav_timpani = _build_timpani()
	_play_sfx(_wav_timpani, -3.0, 1.0)


func play_intro_brass_swell() -> void:
	if custom_intro_music != null:
		return
	if _wav_brass_swell == null:
		_wav_brass_swell = _build_brass_triad(1.8)
	_play_sfx(_wav_brass_swell, -4.0, 1.0)


func play_intro_coo() -> void:
	_play_sfx(_wav_coo, -1.5, 1.0)


func play_intro_whoosh() -> void:
	if _wav_whoosh == null:
		_wav_whoosh = _build_wing_whoosh()
	_play_sfx(_wav_whoosh, -3.5, 1.0)


func play_intro_bloop() -> void:
	if _wav_bloop == null:
		_wav_bloop = _build_bubble_bloop()
	_play_sfx(_wav_bloop, -2.5, 1.0)


func play_intro_boing() -> void:
	_play_sfx(_wav_boing, -2.5, 1.0)


func play_intro_fanfare() -> void:
	if _wav_fanfare == null:
		_wav_fanfare = _build_title_fanfare()
	_play_sfx(_wav_fanfare, -2.5, 1.0)


func play_perfect_drop() -> void:
	_play_sfx(_wav_perfect, -1.5, 1.0)


func play_slide_whistle() -> void:
	if _wav_whistle == null:
		_wav_whistle = _build_slide_whistle()
	_play_sfx(_wav_whistle, -2.0, 1.0)


func play_newspaper_thwap() -> void:
	_play_sfx(_wav_thwap, -1.5, 1.0)


func play_bonk_spinout() -> void:
	if _wav_bonk == null:
		_wav_bonk = _build_bonk_spinout()
	_play_sfx(_wav_bonk, -1.5, 1.0)


func play_taunt_chirp() -> void:
	if _wav_chirp == null:
		_wav_chirp = _build_taunt_chirp()
	_play_sfx(_wav_chirp, -2.0, randf_range(0.96, 1.06))


func play_officer_whistle() -> void:
	if _wav_officer_whistle == null:
		_wav_officer_whistle = _build_officer_whistle()
	_play_sfx(_wav_officer_whistle, -2.5, 1.0)


func play_officer_trip() -> void:
	if _wav_trip == null:
		_wav_trip = _build_officer_trip()
	_play_sfx(_wav_trip, -2.0, 1.0)


func play_camera_shutter() -> void:
	if _wav_shutter == null:
		_wav_shutter = _build_camera_shutter()
	_play_sfx(_wav_shutter, -2.0, 1.0)


func play_ui_tick() -> void:
	if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_SHIFT):
		return
	_play_sfx(_wav_ui_wood_click if _wav_ui_wood_click != null else _wav_ui_tick, -5.0, 1.0)


func play_ui_wood_click() -> void:
	if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_SHIFT):
		return
	_play_sfx(_wav_ui_wood_click if _wav_ui_wood_click != null else _wav_ui_tick, -4.5, 1.0)


func play_ui_paper_flip() -> void:
	_play_sfx(_wav_ui_paper_flip, -5.5, randf_range(0.95, 1.05))


func play_ui_fabric_pop() -> void:
	_play_sfx(_wav_ui_fabric_pop, -4.5, randf_range(0.95, 1.08))


func set_ambient_level(level_id: String) -> void:
	var norm: String = level_id if level_id in ["world_01", "world_02", "world_03", "world_04"] else "world_01"
	if _target_calm_gain <= 0.01:
		set_music_context("PLAYING", 0, false, false)
	if norm == _active_ambient_level and _ambience_calm_player != null and _ambience_calm_player.playing:
		return
	_active_ambient_level = norm
	if DisplayServer.get_name() != "headless" and (not OS.has_feature("web") or _web_unlocked):
		if _ambience_calm_player != null:
			_request_ambient_bed_async(norm)
		if _music_calm_player != null and _active_track_id != "off" and not _music_calm_player.playing:
			_apply_active_music_stream(false)


func _request_ambient_bed_async(level_id: String) -> void:
	if _ambience_calm_player == null:
		return
	if _amb_beds.has(level_id):
		var cached: AudioStreamWAV = _amb_beds[level_id] as AudioStreamWAV
		if _ambience_calm_player.stream != cached:
			_ambience_calm_player.stream = cached
		if not _ambience_calm_player.playing and _target_amb_calm > 0.005:
			_ambience_calm_player.play()
		return
	if bool(_building_amb.get(level_id, false)):
		return
	_building_amb[level_id] = true
	var wav: AudioStreamWAV = await _build_ambient_bed_async(level_id)
	_building_amb.erase(level_id)
	if wav != null and _ambience_calm_player != null and is_instance_valid(_ambience_calm_player) and _active_ambient_level == level_id:
		_ambience_calm_player.stream = wav
		if not _ambience_calm_player.playing and _target_amb_calm > 0.005:
			_ambience_calm_player.play()


func _build_ambient_bed_async(level_id: String) -> AudioStreamWAV:
	if _amb_beds.has(level_id):
		return _amb_beds[level_id] as AudioStreamWAV
	var sr: int = MUSIC_SAMPLE_RATE
	var dur: float = 4.0
	var count: int = int(sr * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = level_id.hash()
	var lp: float = 0.0
	var p1: float = 0.0
	var p2: float = 0.0
	for i: int in range(count):
		if i > 0 and (i % 8192) == 0 and DisplayServer.get_name() != "headless" and is_inside_tree():
			await get_tree().process_frame
		var t: float = float(i) / float(sr)
		var wn: float = rng.randf_range(-1.0, 1.0)
		var s: float = 0.0
		match level_id:
			"world_02":
				p1 += (TAU * 98.0) / float(sr)
				p2 += (TAU * 147.0) / float(sr)
				lp = lp * 0.94 + wn * 0.06
				var jet_swell: float = pow(0.5 + 0.5 * sin(TAU * (1.0 / dur) * t), 4.0)
				s = lp * 0.16 + (sin(p1) * 0.12 + sin(p2) * 0.06) * (0.35 + 0.65 * jet_swell)
			"world_03":
				lp = lp * 0.88 + wn * 0.12
				var wind_s: float = 0.45 + 0.55 * sin(TAU * (1.0 / dur) * t)
				p1 += (TAU * (740.0 + sin(TAU * 2.0 * t) * 140.0)) / float(sr)
				s = lp * 0.20 * wind_s + sin(p1) * 0.025 * (0.5 + 0.5 * sin(TAU * 5.0 * t))
			"world_04":
				lp = lp * 0.91 + wn * 0.09
				var wave: float = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TAU * (2.0 / dur) * t), 2.0)
				var gull_win: float = exp(-pow((fmod(t, dur) - 3.2) * 3.5, 2.0))
				p1 += (TAU * (880.0 - 220.0 * gull_win)) / float(sr)
				s = lp * 0.22 * wave + sin(p1) * 0.03 * gull_win
			_:
				lp = lp * 0.87 + wn * 0.13
				var trickle: float = 0.55 + 0.45 * sin(TAU * (1.0 / dur) * t + 0.8)
				var drop_g: float = 0.5 + 0.5 * sin(TAU * 7.0 * t)
				s = lp * (0.14 * trickle + 0.08 * drop_g)
		data.encode_s16(i * 2, clampi(int(s * 14000.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	_amb_beds[level_id] = wav
	return wav


func _get_ambient_bed(level_id: String) -> AudioStreamWAV:
	if _amb_beds.has(level_id):
		return _amb_beds[level_id] as AudioStreamWAV
	var sr: int = MUSIC_SAMPLE_RATE
	var dur: float = 4.0
	var count: int = int(sr * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = level_id.hash()
	var lp: float = 0.0
	var p1: float = 0.0
	var p2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(sr)
		var wn: float = rng.randf_range(-1.0, 1.0)
		var s: float = 0.0
		match level_id:
			"world_02":
				p1 += (TAU * 98.0) / float(sr)
				p2 += (TAU * 147.0) / float(sr)
				lp = lp * 0.94 + wn * 0.06
				var jet_swell: float = pow(0.5 + 0.5 * sin(TAU * (1.0 / dur) * t), 4.0)
				s = lp * 0.16 + (sin(p1) * 0.12 + sin(p2) * 0.06) * (0.35 + 0.65 * jet_swell)
			"world_03":
				lp = lp * 0.88 + wn * 0.12
				var wind_s: float = 0.45 + 0.55 * sin(TAU * (1.0 / dur) * t)
				p1 += (TAU * (740.0 + sin(TAU * 2.0 * t) * 140.0)) / float(sr)
				s = lp * 0.20 * wind_s + sin(p1) * 0.025 * (0.5 + 0.5 * sin(TAU * 5.0 * t))
			"world_04":
				lp = lp * 0.91 + wn * 0.09
				var wave: float = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TAU * (2.0 / dur) * t), 2.0)
				var gull_win: float = exp(-pow((fmod(t, dur) - 3.2) * 3.5, 2.0))
				p1 += (TAU * (880.0 - 220.0 * gull_win)) / float(sr)
				s = lp * 0.22 * wave + sin(p1) * 0.03 * gull_win
			_:
				lp = lp * 0.87 + wn * 0.13
				var trickle: float = 0.55 + 0.45 * sin(TAU * (1.0 / dur) * t + 0.8)
				var drop_g: float = 0.5 + 0.5 * sin(TAU * 7.0 * t)
				s = lp * (0.14 * trickle + 0.08 * drop_g)
		data.encode_s16(i * 2, clampi(int(s * 14000.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	_amb_beds[level_id] = wav
	return wav


func play_demo_check() -> void:
	_play_sfx(_wav_demo_check, -3.0, 1.0)


func play_splash_plop() -> void:
	_play_sfx(_wav_splash, -2.5, randf_range(0.92, 1.08))


func play_stamp_whoosh() -> void:
	_play_sfx(_wav_stamp, -2.0, 1.0)


func play_spy_iris_sting() -> void:
	if _music_muted:
		return
	_play_sfx(_wav_spy_iris, -3.5, 1.0)


func get_voice_pool_size() -> int:
	return _voice_players.size()


func play_voice_babble(role: String) -> void:
	var key: String = role.to_lower()
	var is_hero: bool = (key == "pigeon" or key == "pigeon_victory")
	var now: int = Time.get_ticks_msec()
	if _voice_cooldown_msec.has(key) and (now - int(_voice_cooldown_msec[key])) < VOICE_COOLDOWN_MSEC:
		return
	# Strictly serialize ALL non-hero voices: one at a time, generous quiet gap!
	if not is_hero:
		if (now - _last_non_hero_voice_msec) < NON_HERO_VOICE_GLOBAL_COOLDOWN_MSEC:
			return
		for vp: AudioStreamPlayer in _voice_players:
			if vp.playing:
				return
		if _active_non_hero_sfx_player != null and is_instance_valid(_active_non_hero_sfx_player) and _active_non_hero_sfx_player.playing:
			return
		_last_non_hero_voice_msec = now
	_voice_cooldown_msec[key] = now
	_emit_voice_caption(key)
	match key:
		"pigeon":
			if _wav_voice_pigeon == null:
				_wav_voice_pigeon = _build_voice_pigeon()
			_play_voice_sfx(_wav_voice_pigeon, -2.0, randf_range(0.95, 1.08))
		"pigeon_victory":
			if _wav_voice_pigeon_victory == null:
				_wav_voice_pigeon_victory = _build_voice_pigeon_victory()
			_play_voice_sfx(_wav_voice_pigeon_victory, -1.5, 1.0)
		"officer", "officer_hey":
			if _wav_voice_officer == null:
				_wav_voice_officer = _build_voice_officer()
			_play_voice_sfx(_wav_voice_officer, -2.0, randf_range(0.94, 1.04))
		"officer_oof":
			if _wav_voice_officer_oof == null:
				_wav_voice_officer_oof = _build_voice_officer_oof()
			_play_voice_sfx(_wav_voice_officer_oof, -1.5, 1.0)
		"mayor_calm":
			if _wav_voice_mayor_calm == null:
				_wav_voice_mayor_calm = _build_voice_mayor_calm()
			_play_voice_sfx(_wav_voice_mayor_calm, -2.5, 1.0)
		"mayor", "mayor_exposed":
			if _wav_voice_mayor == null:
				_wav_voice_mayor = _build_voice_mayor()
			_play_voice_sfx(_wav_voice_mayor, -1.5, randf_range(0.96, 1.05))
		"mayor_pond":
			if _wav_voice_mayor_pond == null:
				_wav_voice_mayor_pond = _build_voice_mayor_pond()
			_play_voice_sfx(_wav_voice_mayor_pond, -1.5, 1.0)
		"citizen_huddle":
			if _wav_voice_citizen_huddle == null:
				_wav_voice_citizen_huddle = _build_voice_citizen_huddle()
			_play_voice_sfx(_wav_voice_citizen_huddle, -4.0, randf_range(0.92, 1.12))
		"citizen_slip":
			if _wav_voice_citizen_slip == null:
				_wav_voice_citizen_slip = _build_voice_citizen_slip()
			_play_voice_sfx(_wav_voice_citizen_slip, -2.0, randf_range(0.95, 1.08))
		"citizen_rescue":
			if _wav_voice_citizen_rescue == null:
				_wav_voice_citizen_rescue = _build_voice_citizen_rescue()
			_play_voice_sfx(_wav_voice_citizen_rescue, -2.5, randf_range(0.96, 1.06))
		"baker":
			if _wav_voice_citizen == null:
				_wav_voice_citizen = _build_voice_citizen()
			_play_voice_sfx(_wav_voice_citizen, -2.0, randf_range(0.80, 0.90))
		"grandma":
			if _wav_voice_citizen_huddle == null:
				_wav_voice_citizen_huddle = _build_voice_citizen_huddle()
			_play_voice_sfx(_wav_voice_citizen_huddle, -2.0, randf_range(1.24, 1.38))
		"florist":
			if _wav_voice_citizen == null:
				_wav_voice_citizen = _build_voice_citizen()
			_play_voice_sfx(_wav_voice_citizen, -2.5, randf_range(1.12, 1.24))
		"tourist":
			if _wav_voice_citizen_rescue == null:
				_wav_voice_citizen_rescue = _build_voice_citizen_rescue()
			_play_voice_sfx(_wav_voice_citizen_rescue, -2.2, randf_range(1.08, 1.22))
		"journalist":
			if _wav_voice_citizen_huddle == null:
				_wav_voice_citizen_huddle = _build_voice_citizen_huddle()
			_play_voice_sfx(_wav_voice_citizen_huddle, -2.0, randf_range(1.02, 1.15))
		"waiter":
			if _wav_voice_citizen == null:
				_wav_voice_citizen = _build_voice_citizen()
			_play_voice_sfx(_wav_voice_citizen, -2.4, randf_range(0.92, 1.04))
		_:
			if _wav_voice_citizen == null:
				_wav_voice_citizen = _build_voice_citizen()
			_play_voice_sfx(_wav_voice_citizen, -2.5, randf_range(0.92, 1.12))


func _build_loop_ambience_calm() -> AudioStreamWAV:
	var sr: int = MUSIC_SAMPLE_RATE
	var dur: float = 4.0
	var count: int = int(sr * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var f1: float = 174.61 # F3
	var f2: float = 220.00 # A3
	var f3: float = 261.63 # C4
	var f4: float = 329.63 # E4
	for i: int in range(count):
		var t: float = float(i) / float(sr)
		var swell_a: float = 0.55 + 0.45 * sin(TAU * (1.0 / dur) * t)
		var swell_b: float = 0.55 + 0.45 * sin(TAU * (2.0 / dur) * t + 1.4)
		var pad: float = (
			sin(TAU * f1 * t) * 0.24 * swell_a
			+ sin(TAU * f2 * t) * 0.16 * swell_b
			+ sin(TAU * f3 * t) * 0.15 * swell_a
			+ sin(TAU * f4 * t) * 0.10 * swell_b
		)
		var val: float = clampf(pad * 0.42, -0.7, 0.7)
		data.encode_s16(i * 2, int(val * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	return wav


func _build_loop_ambience_panic() -> AudioStreamWAV:
	# Bustling plaza gossip murmur + hurried chatter pulses
	var dur: float = 3.0
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var lp: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var wn: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.86 + wn * 0.14
		var env1: float = 0.5 + 0.5 * sin(TAU * 3.1 * t + 0.4)
		var env2: float = 0.5 + 0.5 * sin(TAU * 4.7 * t + 1.8)
		var murmur: float = lp * (0.24 * env1 + 0.18 * env2)
		var chatter: float = sin(TAU * (260.0 + 70.0 * sin(TAU * 5.2 * t)) * t) * 0.03 * env1
		var chatter2: float = sin(TAU * (420.0 + 95.0 * sin(TAU * 6.8 * t)) * t) * 0.025 * env2
		var val: float = clampf(murmur + chatter + chatter2, -0.9, 0.9)
		var s: int = int(val * 32767.0)
		data.encode_s16(i * 2, s)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	return wav


func _emit_voice_caption(role_key: String) -> void:
	var lookup: String = role_key
	if lookup == "officer":
		lookup = "officer_hey"
	elif lookup == "mayor":
		lookup = "mayor_exposed"
	elif lookup == "citizen":
		lookup = "citizen_drop"
	if _voice_captions.has(lookup) and typeof(_voice_captions[lookup]) == TYPE_DICTIONARY:
		var txt: String = String((_voice_captions[lookup] as Dictionary).get("text", ""))
		if not txt.is_empty():
			voice_caption_triggered.emit(txt)


func play_coo_chime() -> void:
	play_intro_coo()
	play_perfect_drop()


func play_gasp() -> void:
	play_intro_bloop()


func play_test_audio() -> void:
	play_voice_babble("pigeon")
	_play_sfx(_wav_perfect, -2.0, 1.0)


func _play_voice_sfx(stream: AudioStreamWAV, base_db: float, pitch_scale: float) -> void:
	if stream == null or _voice_players.is_empty():
		return
	if OS.has_feature("web") and not _web_unlocked:
		return
	# Enforce one voice line at a time so barks never overlap
	for vp: AudioStreamPlayer in _voice_players:
		if vp.playing:
			vp.stop()
	var sfx_db: float = linear_to_db(maxf(0.0001, _sfx_vol))
	var p: AudioStreamPlayer = _voice_players[_next_voice_idx]
	_next_voice_idx = (_next_voice_idx + 1) % _voice_players.size()
	p.stream = stream
	p.volume_db = -80.0 if _sfx_vol <= 0.005 else (base_db + sfx_db)
	p.pitch_scale = pitch_scale
	p.play()
	_voice_duck_timer = maxf(_voice_duck_timer, clampf(stream.get_length(), 0.35, 2.5) + 0.15)


func get_available_music_tracks() -> Array[Dictionary]:
	var tracks: Array[Dictionary] = []
	for item: Dictionary in BUILTIN_TRACKS:
		tracks.append(item.duplicate())
	for dir_path: String in ["user://custom_music", "res://assets/audio/music"]:
		var d: DirAccess = DirAccess.open(dir_path)
		if d == null:
			continue
		d.list_dir_begin()
		var fname: String = d.get_next()
		while fname != "":
			if not d.current_is_dir():
				var low: String = fname.to_lower()
				if low.ends_with(".ogg") or low.ends_with(".wav"):
					var full_path: String = "%s/%s" % [dir_path, fname]
					var nice: String = "Custom: %s" % fname.get_basename().replace("_", " ").capitalize()
					tracks.append({
						"id": "custom:%s" % full_path,
						"label": nice,
						"is_custom": true,
						"path": full_path,
					})
			fname = d.get_next()
		d.list_dir_end()
	return tracks


func get_current_music_track_id() -> String:
	return _active_track_id


func get_current_music_track() -> Dictionary:
	for tr: Dictionary in get_available_music_tracks():
		if String(tr.get("id", "")) == _active_track_id:
			return tr
	return BUILTIN_TRACKS[0]


func set_music_track(track_id: String, persist: bool = true) -> void:
	_active_track_id = track_id if track_id != "" else "cafe_mischief"
	if persist:
		var save_mgr: Node = get_node_or_null("/root/SaveManager")
		if save_mgr != null and save_mgr.has_method("set_setting"):
			save_mgr.call("set_setting", "music_track", _active_track_id)
	_apply_active_music_stream(true)


func cycle_music_track(step: int = 1) -> Dictionary:
	var all_tracks: Array[Dictionary] = get_available_music_tracks()
	if all_tracks.is_empty():
		return BUILTIN_TRACKS[0]
	var cur_idx: int = 0
	for i: int in range(all_tracks.size()):
		if String(all_tracks[i].get("id", "")) == _active_track_id:
			cur_idx = i
			break
	var next_idx: int = (cur_idx + step + all_tracks.size()) % all_tracks.size()
	var next_track: Dictionary = all_tracks[next_idx]
	set_music_track(String(next_track.get("id", "cafe_mischief")), true)
	return next_track


func _apply_active_music_stream(restart_if_changed: bool = true) -> void:
	if DisplayServer.get_name() == "headless" or _music_calm_player == null:
		return
	if _active_track_id == "off":
		_music_calm_player.stop()
		return
	if _track_cache.has(_active_track_id):
		var stream: AudioStream = _track_cache[_active_track_id] as AudioStream
		if restart_if_changed or _music_calm_player.stream != stream:
			_music_calm_player.stream = stream
			_music_calm_player.play()
		elif not _music_calm_player.playing:
			_music_calm_player.play()
		return
	_request_track_async(_active_track_id, restart_if_changed)


func _request_track_async(track_id: String, restart_if_changed: bool = true) -> void:
	if bool(_building_tracks.get(track_id, false)):
		return
	_building_tracks[track_id] = true
	var built: AudioStream = null
	if track_id == "buzz":
		built = _build_loop_music_buzz()
		_building_tracks.erase(track_id)
		if _music_buzz_player != null and is_instance_valid(_music_buzz_player):
			_music_buzz_player.stream = built
			if _target_buzz_gain > 0.005 and not _music_muted and _active_track_id != "off":
				_music_buzz_player.play()
		return
	if track_id == "pursuit":
		built = _build_loop_music_pursuit()
		_building_tracks.erase(track_id)
		if _music_pursuit_player != null and is_instance_valid(_music_pursuit_player):
			_music_pursuit_player.stream = built
			if _target_pursuit_gain > 0.005 and not _music_muted and _active_track_id != "off":
				_music_pursuit_player.play()
		return
	if _track_cache.has(track_id):
		built = _track_cache[track_id] as AudioStream
	elif track_id == "cafe_mischief":
		built = custom_plaza_music if custom_plaza_music != null else await _build_loop_music_calm_async()
	elif track_id == "sneaky_spy":
		built = await _build_track_spy_caper_async()
	elif track_id == "sunny_market":
		built = await _build_track_market_hop_async()
	elif track_id == "cartoon_chaos":
		built = await _build_track_cartoon_chaos_async()
	elif track_id.begins_with("custom:"):
		built = _load_custom_music_file(track_id.substr(7))
	if built == null:
		built = await _build_loop_music_calm_async()
	_track_cache[track_id] = built
	_building_tracks.erase(track_id)
	if _music_calm_player != null and is_instance_valid(_music_calm_player) and _active_track_id == track_id and _active_track_id != "off":
		if restart_if_changed or _music_calm_player.stream != built:
			_music_calm_player.stream = built
			if _target_calm_gain > 0.005 and not _music_muted:
				_music_calm_player.play()
		elif not _music_calm_player.playing and _target_calm_gain > 0.005 and not _music_muted:
			_music_calm_player.play()


func _get_or_build_track_stream(track_id: String) -> AudioStream:
	if _track_cache.has(track_id):
		return _track_cache[track_id] as AudioStream
	var built: AudioStream = null
	if track_id == "cafe_mischief":
		built = custom_plaza_music if custom_plaza_music != null else _build_loop_music_calm()
	elif track_id == "sneaky_spy":
		built = _build_track_spy_caper()
	elif track_id == "sunny_market":
		built = _build_track_market_hop()
	elif track_id == "cartoon_chaos":
		built = _build_track_cartoon_chaos()
	elif track_id.begins_with("custom:"):
		var custom_path: String = track_id.substr(7)
		built = _load_custom_music_file(custom_path)
	if built == null:
		built = _build_loop_music_calm()
	_track_cache[track_id] = built
	return built


func _load_custom_music_file(path: String) -> AudioStream:
	if not FileAccess.file_exists(path):
		return null
	if path.begins_with("res://") and ResourceLoader.exists(path):
		return ResourceLoader.load(path) as AudioStream
	var low: String = path.to_lower()
	if low.ends_with(".ogg") and ClassDB.class_exists("AudioStreamOggVorbis"):
		return AudioStreamOggVorbis.load_from_file(path)
	return null


func _build_track_spy_caper_async() -> AudioStreamWAV:
	return await _build_track_spy_core(true)


func _build_track_spy_caper() -> AudioStreamWAV:
	var sr: int = MUSIC_SAMPLE_RATE
	var dur: float = 6.4
	var count: int = int(sr * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var melody: PackedFloat32Array = [293.66, 349.23, 440.0, 415.30, 392.0, 349.23, 329.63, 293.66, 293.66, 349.23, 466.16, 440.0, 392.0, 349.23, 277.18, 293.66]
	var bass: PackedFloat32Array = [146.83, 146.83, 174.61, 164.81, 146.83, 130.81, 116.54, 110.00]
	var pm: float = 0.0
	var pb: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 107
	for i: int in range(count):
		var sec: float = float(i) / float(sr)
		var step: int = int(floor(sec / 0.4)) % melody.size()
		var loc_m: float = fmod(sec, 0.4) / 0.4
		var b_step: int = int(floor(sec / 0.8)) % bass.size()
		var loc_b: float = fmod(sec, 0.8) / 0.8
		var tick_loc: float = fmod(sec, 0.2) / 0.2
		pm += (TAU * melody[step]) / float(sr)
		pb += (TAU * bass[b_step]) / float(sr)
		var env_m: float = minf(1.0, loc_m * 24.0) * exp(-loc_m * 7.5)
		var env_b: float = minf(1.0, loc_b * 20.0) * exp(-loc_b * 4.5)
		var tick: float = rng.randf_range(-1.0, 1.0) * exp(-tick_loc * 26.0) * 0.14
		var s: float = (sin(pm) * 0.5 + sin(pm * 2.0) * 0.16) * env_m * 0.36 + (sin(pb) * 0.72 + sin(pb * 1.5) * 0.18) * env_b * 0.48 + tick
		data.encode_s16(i * 2, clampi(int(s * 14500.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	return wav


func _build_track_spy_core(_use_async: bool) -> AudioStreamWAV:
	var sr: int = MUSIC_SAMPLE_RATE
	var dur: float = 6.4
	var count: int = int(sr * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var melody: PackedFloat32Array = [293.66, 349.23, 440.0, 415.30, 392.0, 349.23, 329.63, 293.66, 293.66, 349.23, 466.16, 440.0, 392.0, 349.23, 277.18, 293.66]
	var bass: PackedFloat32Array = [146.83, 146.83, 174.61, 164.81, 146.83, 130.81, 116.54, 110.00]
	var pm: float = 0.0
	var pb: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 107
	for i: int in range(count):
		if i > 0 and (i % 8192) == 0 and DisplayServer.get_name() != "headless" and is_inside_tree():
			await get_tree().process_frame
		var sec: float = float(i) / float(sr)
		var step: int = int(floor(sec / 0.4)) % melody.size()
		var loc_m: float = fmod(sec, 0.4) / 0.4
		var b_step: int = int(floor(sec / 0.8)) % bass.size()
		var loc_b: float = fmod(sec, 0.8) / 0.8
		var tick_loc: float = fmod(sec, 0.2) / 0.2
		pm += (TAU * melody[step]) / float(sr)
		pb += (TAU * bass[b_step]) / float(sr)
		var env_m: float = minf(1.0, loc_m * 24.0) * exp(-loc_m * 7.5)
		var env_b: float = minf(1.0, loc_b * 20.0) * exp(-loc_b * 4.5)
		var tick: float = rng.randf_range(-1.0, 1.0) * exp(-tick_loc * 26.0) * 0.14
		var s: float = (sin(pm) * 0.5 + sin(pm * 2.0) * 0.16) * env_m * 0.36 + (sin(pb) * 0.72 + sin(pb * 1.5) * 0.18) * env_b * 0.48 + tick
		data.encode_s16(i * 2, clampi(int(s * 14500.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	return wav


func _build_track_market_hop_async() -> AudioStreamWAV:
	return await _build_track_market_hop_core(true)


func _build_track_market_hop() -> AudioStreamWAV:
	var sr: int = MUSIC_SAMPLE_RATE
	var dur: float = 6.4
	var count: int = int(sr * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var melody: PackedFloat32Array = [392.0, 493.88, 587.33, 659.25, 587.33, 493.88, 440.0, 392.0, 523.25, 587.33, 659.25, 783.99, 659.25, 587.33, 523.25, 440.0]
	var bass: PackedFloat32Array = [196.0, 246.94, 293.66, 246.94, 261.63, 293.66, 220.0, 196.0]
	var pm: float = 0.0
	var pb: float = 0.0
	for i: int in range(count):
		var sec: float = float(i) / float(sr)
		var step: int = int(floor(sec / 0.4)) % melody.size()
		var loc_m: float = fmod(sec, 0.4) / 0.4
		var b_step: int = int(floor(sec / 0.8)) % bass.size()
		var loc_b: float = fmod(sec, 0.8) / 0.8
		pm += (TAU * melody[step]) / float(sr)
		pb += (TAU * bass[b_step]) / float(sr)
		var env_m: float = sin(minf(1.0, loc_m * 4.0) * PI * 0.5) * exp(-loc_m * 3.4)
		var env_b: float = minf(1.0, loc_b * 18.0) * exp(-loc_b * 4.0)
		var s: float = (sin(pm) * 0.58 + sin(pm * 3.0) * 0.14) * env_m * 0.42 + sin(pb) * env_b * 0.44
		data.encode_s16(i * 2, clampi(int(s * 14200.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	return wav


func _build_track_market_hop_core(_use_async: bool) -> AudioStreamWAV:
	var sr: int = MUSIC_SAMPLE_RATE
	var dur: float = 6.4
	var count: int = int(sr * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var melody: PackedFloat32Array = [392.0, 493.88, 587.33, 659.25, 587.33, 493.88, 440.0, 392.0, 523.25, 587.33, 659.25, 783.99, 659.25, 587.33, 523.25, 440.0]
	var bass: PackedFloat32Array = [196.0, 246.94, 293.66, 246.94, 261.63, 293.66, 220.0, 196.0]
	var pm: float = 0.0
	var pb: float = 0.0
	for i: int in range(count):
		if i > 0 and (i % 8192) == 0 and DisplayServer.get_name() != "headless" and is_inside_tree():
			await get_tree().process_frame
		var sec: float = float(i) / float(sr)
		var step: int = int(floor(sec / 0.4)) % melody.size()
		var loc_m: float = fmod(sec, 0.4) / 0.4
		var b_step: int = int(floor(sec / 0.8)) % bass.size()
		var loc_b: float = fmod(sec, 0.8) / 0.8
		pm += (TAU * melody[step]) / float(sr)
		pb += (TAU * bass[b_step]) / float(sr)
		var env_m: float = sin(minf(1.0, loc_m * 4.0) * PI * 0.5) * exp(-loc_m * 3.4)
		var env_b: float = minf(1.0, loc_b * 18.0) * exp(-loc_b * 4.0)
		var s: float = (sin(pm) * 0.58 + sin(pm * 3.0) * 0.14) * env_m * 0.42 + sin(pb) * env_b * 0.44
		data.encode_s16(i * 2, clampi(int(s * 14200.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	return wav


func _build_track_cartoon_chaos_async() -> AudioStreamWAV:
	return await _build_track_cartoon_chaos_core(true)


func _build_track_cartoon_chaos() -> AudioStreamWAV:
	var sr: int = MUSIC_SAMPLE_RATE
	var dur: float = 3.2
	var count: int = int(sr * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var melody: PackedFloat32Array = [523.25, 659.25, 783.99, 880.0, 987.77, 880.0, 783.99, 659.25, 587.33, 698.46, 880.0, 783.99, 659.25, 587.33, 523.25, 783.99]
	var bass: PackedFloat32Array = [130.81, 261.63, 146.83, 293.66, 164.81, 329.63, 196.0, 146.83]
	var pm: float = 0.0
	var pb: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	for i: int in range(count):
		var sec: float = float(i) / float(sr)
		var step: int = int(floor(sec / 0.2)) % melody.size()
		var loc_m: float = fmod(sec, 0.2) / 0.2
		var b_step: int = int(floor(sec / 0.4)) % bass.size()
		var loc_b: float = fmod(sec, 0.4) / 0.4
		pm += (TAU * melody[step]) / float(sr)
		pb += (TAU * bass[b_step]) / float(sr)
		var env_m: float = minf(1.0, loc_m * 20.0) * exp(-loc_m * 5.2)
		var env_b: float = minf(1.0, loc_b * 22.0) * exp(-loc_b * 5.5)
		var snap: float = rng.randf_range(-1.0, 1.0) * exp(-loc_m * 22.0) * (0.20 if (step % 2 == 1) else 0.05)
		var s: float = (sin(pm) * 0.55 + sin(pm * 2.0) * 0.24) * env_m * 0.40 + sin(pb) * env_b * 0.46 + snap
		data.encode_s16(i * 2, clampi(int(s * 14500.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	return wav


func _build_track_cartoon_chaos_core(_use_async: bool) -> AudioStreamWAV:
	var sr: int = MUSIC_SAMPLE_RATE
	var dur: float = 3.2
	var count: int = int(sr * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var melody: PackedFloat32Array = [523.25, 659.25, 783.99, 880.0, 987.77, 880.0, 783.99, 659.25, 587.33, 698.46, 880.0, 783.99, 659.25, 587.33, 523.25, 783.99]
	var bass: PackedFloat32Array = [130.81, 261.63, 146.83, 293.66, 164.81, 329.63, 196.0, 146.83]
	var pm: float = 0.0
	var pb: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	for i: int in range(count):
		if i > 0 and (i % 8192) == 0 and DisplayServer.get_name() != "headless" and is_inside_tree():
			await get_tree().process_frame
		var sec: float = float(i) / float(sr)
		var step: int = int(floor(sec / 0.2)) % melody.size()
		var loc_m: float = fmod(sec, 0.2) / 0.2
		var b_step: int = int(floor(sec / 0.4)) % bass.size()
		var loc_b: float = fmod(sec, 0.4) / 0.4
		pm += (TAU * melody[step]) / float(sr)
		pb += (TAU * bass[b_step]) / float(sr)
		var env_m: float = minf(1.0, loc_m * 20.0) * exp(-loc_m * 5.2)
		var env_b: float = minf(1.0, loc_b * 22.0) * exp(-loc_b * 5.5)
		var snap: float = rng.randf_range(-1.0, 1.0) * exp(-loc_m * 22.0) * (0.20 if (step % 2 == 1) else 0.05)
		var s: float = (sin(pm) * 0.55 + sin(pm * 2.0) * 0.24) * env_m * 0.40 + sin(pb) * env_b * 0.46 + snap
		data.encode_s16(i * 2, clampi(int(s * 14500.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	return wav


func _build_voice_pigeon() -> AudioStreamWAV:
	var dur: float = 0.34
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var trills: float = sin(t * TAU * 18.0) * 65.0
		var base: float = lerpf(620.0, 980.0, t) if t < 0.45 else lerpf(880.0, 1240.0, (t - 0.45) / 0.55)
		phase += (TAU * (base + trills)) / float(SAMPLE_RATE)
		var syl: float = sin(clampf(fmod(t * 2.0, 1.0), 0.0, 1.0) * PI)
		data.encode_s16(i * 2, clampi(int((sin(phase) * 0.78 + sin(phase * 2.0) * 0.18) * syl * 14000.0), -32767, 32767))
	return _wrap_wav(data)


func _build_voice_citizen() -> AudioStreamWAV:
	var dur: float = 0.30
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var pitch: float = 340.0 + sin(t * TAU * 3.5) * 120.0 + t * 90.0
		phase += (TAU * pitch) / float(SAMPLE_RATE)
		var syl: float = absf(sin(t * PI * 3.0)) * (1.0 - t * 0.35)
		data.encode_s16(i * 2, clampi(int((sin(phase) * 0.65 + sin(phase * 2.0) * 0.25) * syl * 13500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_voice_officer() -> AudioStreamWAV:
	var dur: float = 0.36
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var pitch: float = 165.0 + sin(t * TAU * 4.5) * 42.0 - t * 28.0
		phase += (TAU * pitch) / float(SAMPLE_RATE)
		var syl: float = absf(sin(t * PI * 2.5)) * minf(1.0, t * 18.0) * (1.0 - t * 0.4)
		data.encode_s16(i * 2, clampi(int((sin(phase) * 0.6 + sin(phase * 2.0) * 0.3 + sin(phase * 3.0) * 0.14) * syl * 15000.0), -32767, 32767))
	return _wrap_wav(data)


func _build_voice_mayor() -> AudioStreamWAV:
	var dur: float = 0.42
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var pitch: float = 240.0 + sin(t * TAU * 9.0) * 95.0 - t * 40.0
		phase += (TAU * pitch) / float(SAMPLE_RATE)
		var syl: float = minf(1.0, t * 16.0) * (1.0 - t * 0.3) * (0.6 + 0.4 * absf(sin(t * PI * 4.0)))
		data.encode_s16(i * 2, clampi(int((sin(phase) * 0.62 + sin(phase * 2.0) * 0.28) * syl * 14500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_voice_pigeon_victory() -> AudioStreamWAV:
	var dur: float = 0.56
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var f: float = lerpf(720.0, 1080.0, minf(1.0, t * 2.4)) if t < 0.45 else (1280.0 + sin(t * TAU * 22.0) * 85.0)
		phase += (TAU * f) / float(SAMPLE_RATE)
		var env: float = sin(t * PI) * (0.7 + 0.3 * absf(sin(t * PI * 3.0)))
		data.encode_s16(i * 2, clampi(int((sin(phase) * 0.72 + sin(phase * 2.0) * 0.22) * env * 14500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_voice_citizen_huddle() -> AudioStreamWAV:
	var dur: float = 0.32
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var f: float = 310.0 + sin(t * TAU * 11.0) * 65.0
		phase += (TAU * f) / float(SAMPLE_RATE)
		var syl: float = absf(sin(t * PI * 4.5)) * (1.0 - t * 0.25)
		data.encode_s16(i * 2, clampi(int((sin(phase) * 0.7 + sin(phase * 2.0) * 0.2) * syl * 12500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_voice_citizen_slip() -> AudioStreamWAV:
	var dur: float = 0.46
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var f: float = lerpf(380.0, 860.0, sin(minf(1.0, t * 1.4) * PI * 0.5)) - t * 320.0
		phase += (TAU * f) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t * 20.0) * (1.0 - t * 0.4)
		data.encode_s16(i * 2, clampi(int((sin(phase) * 0.66 + sin(phase * 2.0) * 0.28) * env * 14500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_voice_citizen_rescue() -> AudioStreamWAV:
	var dur: float = 0.30
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var f: float = lerpf(560.0, 320.0, t)
		phase += (TAU * f) / float(SAMPLE_RATE)
		var env: float = sin(t * PI) * 0.9
		data.encode_s16(i * 2, clampi(int((sin(phase) * 0.72 + sin(phase * 1.5) * 0.20) * env * 13500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_voice_officer_oof() -> AudioStreamWAV:
	var dur: float = 0.28
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var f: float = lerpf(210.0, 88.0, t)
		phase += (TAU * f) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t * 25.0) * exp(-t * 4.8)
		data.encode_s16(i * 2, clampi(int((sin(phase) * 0.75 + sin(phase * 2.0) * 0.24) * env * 15500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_voice_mayor_calm() -> AudioStreamWAV:
	var dur: float = 0.34
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var f: float = 175.0 if t < 0.45 else lerpf(195.0, 240.0, (t - 0.45) / 0.55)
		phase += (TAU * f) / float(SAMPLE_RATE)
		var syl: float = absf(sin(t * PI * 2.2)) * (1.0 - t * 0.25)
		data.encode_s16(i * 2, clampi(int((sin(phase) * 0.65 + sin(phase * 2.0) * 0.28) * syl * 14000.0), -32767, 32767))
	return _wrap_wav(data)


func _build_voice_mayor_pond() -> AudioStreamWAV:
	var dur: float = 0.50
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var bubble: float = 150.0 + absf(sin(t * TAU * 7.5)) * 290.0
		phase += (TAU * bubble) / float(SAMPLE_RATE)
		var env: float = sin(t * PI) * (0.65 + 0.35 * sin(t * TAU * 10.0))
		data.encode_s16(i * 2, clampi(int(sin(phase) * env * 14500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_splash_plop() -> AudioStreamWAV:
	var dur: float = 0.24
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(220.0, 740.0, t * t)
		phase += (TAU * freq) / float(SAMPLE_RATE)
		var env: float = sin(t * PI) * exp(-t * 3.5)
		data.encode_s16(i * 2, clampi(int(sin(phase) * env * 14500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_stamp_whoosh() -> AudioStreamWAV:
	# Soft warm wooden stamp thud (zero harsh white-noise 'shush' hiss!)
	var dur: float = 0.16
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		phase += (TAU * lerpf(165.0, 72.0, t)) / float(SAMPLE_RATE)
		var env: float = sin(minf(1.0, t * 8.0) * PI * 0.5) * exp(-t * 14.0)
		var s: float = (sin(phase) * 0.85 + sin(phase * 2.0) * 0.15) * env
		data.encode_s16(i * 2, clampi(int(s * 12000.0), -32767, 32767))
	return _wrap_wav(data)


func _build_taunt_chirp() -> AudioStreamWAV:
	var dur: float = 0.24
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var f: float = lerpf(580.0, 820.0, sin(t * PI))
		phase += (TAU * f) / float(SAMPLE_RATE)
		var env: float = sin(t * PI) * (1.0 - t * 0.25)
		data.encode_s16(i * 2, clampi(int(sin(phase) * env * 14500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_officer_whistle() -> AudioStreamWAV:
	var dur: float = 0.34
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var p1: float = 0.0
	var p2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var mod: float = sin(t * TAU * 22.0) * 60.0
		p1 += (TAU * (2380.0 + mod)) / float(SAMPLE_RATE)
		p2 += (TAU * (2520.0 + mod)) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t * 30.0) * (1.0 - t * 0.6)
		data.encode_s16(i * 2, clampi(int((sin(p1) * 0.5 + sin(p2) * 0.5) * env * 13000.0), -32767, 32767))
	return _wrap_wav(data)


func _build_officer_trip() -> AudioStreamWAV:
	var dur: float = 0.38
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var f: float = lerpf(420.0, 120.0, t) + sin(t * TAU * 6.0) * 45.0
		phase += (TAU * f) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t * 24.0) * exp(-t * 4.5)
		data.encode_s16(i * 2, clampi(int(sin(phase) * env * 16000.0), -32767, 32767))
	return _wrap_wav(data)


func _build_camera_shutter() -> AudioStreamWAV:
	var dur: float = 0.14
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var click1: float = exp(-t * 45.0)
		var click2: float = exp(-maxf(0.0, t - 0.38) * 55.0) if t > 0.38 else 0.0
		var s: float = rng.randf_range(-1.0, 1.0) * (click1 + click2 * 0.8)
		data.encode_s16(i * 2, clampi(int(s * 16000.0), -32767, 32767))
	return _wrap_wav(data)


func _build_ui_tick() -> AudioStreamWAV:
	# Warm wooden marimba tap
	var dur: float = 0.065
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(620.0, 480.0, t)
		phase += (TAU * freq) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t * 18.0) * exp(-t * 16.0)
		var s: float = (sin(phase) * 0.78 + sin(phase * 2.0) * 0.14) * env
		data.encode_s16(i * 2, clampi(int(s * 11500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_demo_check() -> AudioStreamWAV:
	var dur: float = 0.22
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var f: float = 659.25 if t < 0.38 else 987.77
		phase += (TAU * f) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t * 28.0) * (1.0 - t * 0.85)
		data.encode_s16(i * 2, clampi(int(sin(phase) * env * 13500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_loop_music_calm_async() -> AudioStreamWAV:
	return await _build_music_calm_core(true)


func _build_loop_music_calm() -> AudioStreamWAV:
	return _build_music_calm_core_sync()


func _build_music_calm_core_sync() -> AudioStreamWAV:
	var sr: int = MUSIC_SAMPLE_RATE
	var dur: float = 6.4
	var bar_dur: float = 1.6
	var note_dur: float = 0.8
	var count: int = int(sr * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var chords: Array = [
		[174.61, 220.00, 261.63, 329.63],
		[146.83, 220.00, 261.63, 329.63],
		[116.54, 174.61, 220.00, 293.66],
		[130.81, 196.00, 220.00, 293.66],
	]
	var melody: PackedFloat32Array = [523.25, 440.00, 392.00, 523.25, 440.00, 349.23, 392.00, 440.00]
	var pm: float = 0.0
	for i: int in range(count):
		var sec: float = float(i) / float(sr)
		var c_idx: int = int(floor(sec / bar_dur)) % 4
		var c_loc: float = fmod(sec, bar_dur) / bar_dur
		var c_env: float = sin(c_loc * PI)
		c_env = c_env * c_env * 0.65 + 0.18
		var ch: Array = chords[c_idx]
		var pad: float = (
			sin(TAU * float(ch[0]) * sec) * 0.24
			+ sin(TAU * float(ch[1]) * sec) * 0.16
			+ sin(TAU * float(ch[2]) * sec) * 0.14
			+ sin(TAU * float(ch[3]) * sec) * 0.10
		) * c_env
		var m_idx: int = int(floor(sec / note_dur)) % melody.size()
		var m_loc: float = fmod(sec, note_dur) / note_dur
		pm += (TAU * melody[m_idx]) / float(sr)
		var m_env: float = minf(1.0, m_loc * 10.0) * exp(-m_loc * 3.0)
		var kalimba: float = (sin(pm) * 0.85 + sin(pm * 2.0) * 0.10) * m_env * 0.28
		var s: float = clampf((pad * 0.62 + kalimba) * 0.88, -0.85, 0.85)
		data.encode_s16(i * 2, clampi(int(s * 14500.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	return wav


func _build_music_calm_core(_use_async: bool) -> AudioStreamWAV:
	var sr: int = MUSIC_SAMPLE_RATE
	var dur: float = 6.4
	var bar_dur: float = 1.6
	var note_dur: float = 0.8
	var count: int = int(sr * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var chords: Array = [
		[174.61, 220.00, 261.63, 329.63],
		[146.83, 220.00, 261.63, 329.63],
		[116.54, 174.61, 220.00, 293.66],
		[130.81, 196.00, 220.00, 293.66],
	]
	var melody: PackedFloat32Array = [523.25, 440.00, 392.00, 523.25, 440.00, 349.23, 392.00, 440.00]
	var pm: float = 0.0
	for i: int in range(count):
		if i > 0 and (i % 8192) == 0 and DisplayServer.get_name() != "headless" and is_inside_tree():
			await get_tree().process_frame
		var sec: float = float(i) / float(sr)
		var c_idx: int = int(floor(sec / bar_dur)) % 4
		var c_loc: float = fmod(sec, bar_dur) / bar_dur
		var c_env: float = sin(c_loc * PI)
		c_env = c_env * c_env * 0.65 + 0.18
		var ch: Array = chords[c_idx]
		var pad: float = (
			sin(TAU * float(ch[0]) * sec) * 0.24
			+ sin(TAU * float(ch[1]) * sec) * 0.16
			+ sin(TAU * float(ch[2]) * sec) * 0.14
			+ sin(TAU * float(ch[3]) * sec) * 0.10
		) * c_env
		var m_idx: int = int(floor(sec / note_dur)) % melody.size()
		var m_loc: float = fmod(sec, note_dur) / note_dur
		pm += (TAU * melody[m_idx]) / float(sr)
		var m_env: float = minf(1.0, m_loc * 10.0) * exp(-m_loc * 3.0)
		var kalimba: float = (sin(pm) * 0.85 + sin(pm * 2.0) * 0.10) * m_env * 0.28
		var s: float = clampf((pad * 0.62 + kalimba) * 0.88, -0.85, 0.85)
		data.encode_s16(i * 2, clampi(int(s * 14500.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	return wav


func _build_loop_music_buzz() -> AudioStreamWAV:
	# 3.2s peppy woodblock & harmony pulse when panic >= 35%
	var sr: int = MUSIC_SAMPLE_RATE
	var dur: float = 3.2
	var count: int = int(sr * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var notes: PackedFloat32Array = [783.99, 880.0, 783.99, 659.25, 698.46, 783.99, 880.0, 1046.5]
	var pm: float = 0.0
	var pw: float = 0.0
	for i: int in range(count):
		var sec: float = float(i) / float(sr)
		var step: int = int(floor(sec / 0.2)) % notes.size()
		var loc: float = fmod(sec, 0.2) / 0.2
		pm += (TAU * notes[step]) / float(sr)
		pw += (TAU * 480.0) / float(sr)
		var env: float = exp(-loc * 7.5)
		var wb: float = sin(pw) * exp(-loc * 22.0) * 0.35
		var s: float = sin(pm) * env * 0.38 + wb
		data.encode_s16(i * 2, clampi(int(s * 13000.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	return wav


func _build_loop_music_pursuit() -> AudioStreamWAV:
	# 1.6s comedic tip-toe caper motif during Officer Pursuit
	var sr: int = MUSIC_SAMPLE_RATE
	var dur: float = 1.6
	var count: int = int(sr * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var notes: PackedFloat32Array = [329.63, 392.0, 440.0, 466.16, 440.0, 392.0, 329.63, 293.66]
	var pm: float = 0.0
	for i: int in range(count):
		var sec: float = float(i) / float(sr)
		var step: int = int(floor(sec / 0.2)) % notes.size()
		var loc: float = fmod(sec, 0.2) / 0.2
		pm += (TAU * notes[step]) / float(sr)
		var env: float = minf(1.0, loc * 20.0) * exp(-loc * 6.5)
		var s: float = (sin(pm) * 0.65 + sin(pm * 2.0) * 0.25) * env
		data.encode_s16(i * 2, clampi(int(s * 14500.0), -32767, 32767))
	var wav: AudioStreamWAV = _wrap_wav(data, false)
	wav.mix_rate = sr
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	return wav


func _build_perfect_chime() -> AudioStreamWAV:
	var dur: float = 0.36
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var p1: float = 0.0
	var p2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var f: float = 880.0 if t < 0.32 else 1318.5
		p1 += (TAU * f) / float(SAMPLE_RATE)
		p2 += (TAU * f * 1.5) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t * 28.0) * (1.0 - t)
		data.encode_s16(i * 2, clampi(int((sin(p1) * 0.65 + sin(p2) * 0.35) * env * 15000.0), -32767, 32767))
	return _wrap_wav(data)


func _build_slide_whistle() -> AudioStreamWAV:
	var dur: float = 0.65
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(480.0, 1520.0, t * t)
		phase += (TAU * freq) / float(SAMPLE_RATE)
		var env: float = sin(t * PI)
		data.encode_s16(i * 2, clampi(int(sin(phase) * env * 14500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_paper_thwap() -> AudioStreamWAV:
	var dur: float = 0.16
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		phase += (TAU * lerpf(210.0, 75.0, t)) / float(SAMPLE_RATE)
		var env: float = exp(-t * 14.0)
		var s: float = (sin(phase) * 0.55 + rng.randf_range(-1.0, 1.0) * 0.45) * env
		data.encode_s16(i * 2, clampi(int(s * 17500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_bonk_spinout() -> AudioStreamWAV:
	var dur: float = 0.48
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = 190.0 + absf(sin(t * TAU * 4.5)) * 420.0
		phase += (TAU * freq) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t * 25.0) * (1.0 - t * 0.85)
		data.encode_s16(i * 2, clampi(int(sin(phase) * env * 15500.0), -32767, 32767))
	return _wrap_wav(data)


func _input(event: InputEvent) -> void:
	if _web_unlocked or not OS.has_feature("web"):
		return
	if (event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton or event is InputEventScreenTouch) and event.is_pressed():
		_web_unlocked = true
		apply_volume_settings()
		if DisplayServer.get_name() != "headless":
			_start_music_loops()


func _play_sfx(stream: AudioStreamWAV, base_db: float, pitch_scale: float) -> void:
	if stream == null or _sfx_players.is_empty():
		return
	var sid: int = stream.get_instance_id()
	var now: int = Time.get_ticks_msec()
	if _last_play_msec.has(sid) and (now - int(_last_play_msec[sid])) < 80:
		return
	_last_play_msec[sid] = now
	var sfx_db: float = linear_to_db(maxf(0.0001, _sfx_vol))
	var p: AudioStreamPlayer = _sfx_players[_next_sfx_idx]
	_next_sfx_idx = (_next_sfx_idx + 1) % _sfx_players.size()
	p.stream = stream
	p.volume_db = -80.0 if _sfx_vol <= 0.005 else (base_db + sfx_db)
	p.pitch_scale = pitch_scale * randf_range(0.95, 1.05)
	p.play()


func _synth_44k_clip(dur: float, f0: float, f1: float, wave_kind: String = "sine", vib_hz: float = 0.0) -> AudioStreamWAV:
	var sr: int = SAMPLE_RATE
	var count: int = maxi(600, int(float(sr) * dur))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	var lp: float = 0.0
	var fade_in_n: int = maxi(1, int(float(sr) * 0.007))
	var fade_out_n: int = maxi(1, int(float(sr) * 0.010))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f0 * 17.0 + f1 * 31.0)
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(f0, f1, t)
		if vib_hz > 0.0:
			freq += sin(t * TAU * vib_hz) * 38.0
		phase += (TAU * freq) / float(sr)
		var fin: float = minf(1.0, float(i) / float(fade_in_n))
		var fout: float = minf(1.0, float(count - 1 - i) / float(fade_out_n))
		var env: float = fin * fout * exp(-t * 3.0)
		var raw: float = 0.0
		if wave_kind == "noise":
			raw = rng.randf_range(-0.75, 0.75) * exp(-t * 4.2)
		elif wave_kind == "brass":
			raw = (sin(phase) * 0.6 + sin(phase * 2.0) * 0.25 + sin(phase * 3.0) * 0.12)
		elif wave_kind == "bell":
			raw = (sin(phase) * 0.62 + sin(phase * 2.0) * 0.22 + sin(phase * 2.52) * 0.12)
		else:
			raw = sin(phase) * 0.82 + sin(phase * 1.5) * 0.14
		lp = lp * 0.42 + raw * 0.58
		var s: int = clampi(int(lp * env * 18500.0), -32767, 32767)
		data.encode_s16(i * 2, s)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	return wav


func _build_hq_sfx_bank() -> void:
	_sfx_bank = {
		"wing_flap": _synth_44k_clip(0.16, 220.0, 120.0, "noise"),
		"dive_rush": _synth_44k_clip(0.28, 360.0, 160.0, "noise"),
		"pigeon_coo": _wav_coo if _wav_coo != null else _synth_44k_clip(0.24, 620.0, 940.0, "sine", 6.0),
		"letter_drop": _synth_44k_clip(0.15, 720.0, 340.0, "sine"),
		"mail_refill": _wav_perfect if _wav_perfect != null else _synth_44k_clip(0.32, 520.0, 1040.0, "bell"),
		"boing": _wav_boing if _wav_boing != null else _synth_44k_clip(0.28, 220.0, 560.0, "sine", 14.0),
		"slide_whistle": _wav_whistle if _wav_whistle != null else _synth_44k_clip(0.30, 380.0, 1250.0, "sine"),
		"comic_gasp": _synth_44k_clip(0.18, 420.0, 880.0, "sine"),
		"whisper_chatter": _synth_44k_clip(0.24, 480.0, 620.0, "sine", 18.0),
		"combo_ding": _synth_44k_clip(0.24, 660.0, 990.0, "bell"),
		"sneeze": _synth_44k_clip(0.26, 950.0, 260.0, "noise"),
		"shutter_snap": _wav_shutter if _wav_shutter != null else _synth_44k_clip(0.12, 1200.0, 420.0, "noise"),
		"brass_fanfare": _wav_fanfare if _wav_fanfare != null else _synth_44k_clip(0.55, 330.0, 660.0, "brass"),
		"town_bell": _synth_44k_clip(0.75, 220.0, 218.0, "bell"),
		"sprinkler_tick": _synth_44k_clip(0.12, 1100.0, 720.0, "noise"),
		"cup_rattle": _synth_44k_clip(0.16, 1320.0, 1480.0, "bell"),
		"koi_kerplunk": _wav_splash if _wav_splash != null else _synth_44k_clip(0.24, 340.0, 140.0, "sine"),
		"airport_pa_chime": _synth_44k_clip(0.40, 523.0, 784.0, "bell"),
		"split_flap_clack": _synth_44k_clip(0.14, 980.0, 420.0, "noise"),
		"officer_whistle": _wav_officer_whistle if _wav_officer_whistle != null else _synth_44k_clip(0.25, 1850.0, 2100.0, "sine", 24.0),
		"suitcase_pop": _synth_44k_clip(0.20, 280.0, 680.0, "sine"),
		"jet_whoosh": _synth_44k_clip(0.36, 440.0, 190.0, "noise"),
		"alpine_echo_horn": _synth_44k_clip(0.68, 174.0, 261.0, "brass"),
		"cheese_rumble": _synth_44k_clip(0.38, 110.0, 75.0, "brass"),
		"thermal_whoosh": _synth_44k_clip(0.28, 320.0, 640.0, "noise"),
		"harbor_foghorn": _synth_44k_clip(0.72, 110.0, 104.0, "brass"),
		"seagull_cry": _synth_44k_clip(0.30, 1180.0, 860.0, "sine", 10.0),
		"pearl_chime": _synth_44k_clip(0.42, 880.0, 1320.0, "bell"),
		"parrot_squawk": _synth_44k_clip(0.22, 920.0, 1460.0, "brass", 16.0),
		"duck_squeak_splash": _synth_44k_clip(0.26, 780.0, 520.0, "sine", 12.0),
	}


func get_sfx_bank() -> Dictionary:
	return _sfx_bank


func get_sfx_clip_peak(wav: AudioStreamWAV) -> int:
	if wav == null or wav.data.size() < 2:
		return 0
	var peak: int = 0
	var step: int = maxi(2, (wav.data.size() / 200) & ~1)
	for i: int in range(0, wav.data.size() - 1, step):
		var v: int = absi(wav.data.decode_s16(i))
		if v > peak:
			peak = v
	return peak


func play_wing_flap() -> void:
	pass


func play_dive_rush() -> void:
	pass


func play_letter_drop() -> void:
	_play_sfx(_sfx_bank.get("letter_drop") as AudioStreamWAV, -3.5, 1.0)


func play_combo_ding(hop: int = 1) -> void:
	var pentatonic: Array[float] = [1.0, 1.122, 1.26, 1.498, 1.682, 2.0]
	var p: float = pentatonic[clampi(hop - 1, 0, pentatonic.size() - 1)]
	_play_sfx(_sfx_bank.get("combo_ding") as AudioStreamWAV, -2.5, p)


func play_sneeze() -> void:
	_play_sfx(_sfx_bank.get("sneeze") as AudioStreamWAV, -2.5, 1.0)


func play_whisper_chatter() -> void:
	_play_sfx(_sfx_bank.get("whisper_chatter") as AudioStreamWAV, -4.5, 1.0)


func play_town_bell() -> void:
	_play_sfx(_sfx_bank.get("town_bell") as AudioStreamWAV, -2.0, 1.0)


func play_airport_pa_chime() -> void:
	_play_sfx(_sfx_bank.get("airport_pa_chime") as AudioStreamWAV, -2.5, 1.0)


func play_split_flap_clack() -> void:
	_play_sfx(_sfx_bank.get("split_flap_clack") as AudioStreamWAV, -3.5, 1.0)


func play_suitcase_pop() -> void:
	_play_sfx(_sfx_bank.get("suitcase_pop") as AudioStreamWAV, -3.0, 1.0)


func play_alpine_echo_horn() -> void:
	_play_sfx(_sfx_bank.get("alpine_echo_horn") as AudioStreamWAV, -2.0, 1.0)


func play_cheese_rumble() -> void:
	_play_sfx(_sfx_bank.get("cheese_rumble") as AudioStreamWAV, -3.0, 1.0)


func play_thermal_whoosh() -> void:
	_play_sfx(_sfx_bank.get("thermal_whoosh") as AudioStreamWAV, -4.0, 1.0)


func play_harbor_foghorn() -> void:
	_play_sfx(_sfx_bank.get("harbor_foghorn") as AudioStreamWAV, -1.5, 1.0)


func play_pearl_chime() -> void:
	_play_sfx(_sfx_bank.get("pearl_chime") as AudioStreamWAV, -3.0, 1.0)


func play_parrot_squawk() -> void:
	_play_sfx(_sfx_bank.get("parrot_squawk") as AudioStreamWAV, -2.5, 1.0)


func play_duck_splash() -> void:
	_play_sfx(_sfx_bank.get("duck_squeak_splash") as AudioStreamWAV, -2.5, 1.0)


func _build_timpani() -> AudioStreamWAV:
	var dur: float = 1.15
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(118.0, 62.0, minf(1.0, t * 2.2))
		phase += (TAU * freq) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t * 24.0) * exp(-t * 3.1)
		var val: float = (sin(phase) * 0.72 + sin(phase * 1.98) * 0.25) * env
		data.encode_s16(i * 2, clampi(int(val * 16500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_brass_triad(dur: float) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var p1: float = 0.0
	var p2: float = 0.0
	var p3: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var glide: float = lerpf(0.96, 1.0, minf(1.0, t * 3.0))
		p1 += (TAU * 220.0 * glide) / float(SAMPLE_RATE)
		p2 += (TAU * 277.18 * glide) / float(SAMPLE_RATE)
		p3 += (TAU * 329.63 * glide) / float(SAMPLE_RATE)
		var swell: float = clampf(t * 1.8, 0.05, 1.0) * (1.0 - maxf(0.0, (t - 0.85) * 6.0))
		var s: float = (sin(p1) + 0.35 * sin(p1 * 2.0) + sin(p2) * 0.8 + sin(p3) * 0.85) * 0.28 * swell
		data.encode_s16(i * 2, clampi(int(s * 14500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_pigeon_coo() -> AudioStreamWAV:
	var dur: float = 0.24
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(640.0, 960.0, sin(t * PI)) + sin(t * TAU * 5.0) * 55.0
		phase += (TAU * freq) / float(SAMPLE_RATE)
		var env: float = sin(t * PI)
		var s: float = (sin(phase) + 0.2 * sin(phase * 2.0)) * env
		data.encode_s16(i * 2, clampi(int(s * 14500.0), -32767, 32767))
	return _wrap_wav(data)


func _build_wing_whoosh() -> AudioStreamWAV:
	var dur: float = 0.32
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(320.0, 140.0, t)
		phase += (TAU * freq) / float(SAMPLE_RATE)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.14)
		var env: float = sin(t * PI)
		var s: float = (sin(phase) * 0.3 + lp * 0.7) * env
		data.encode_s16(i * 2, clampi(int(s * 14000.0), -32767, 32767))
	return _wrap_wav(data)


func _build_bubble_bloop() -> AudioStreamWAV:
	var dur: float = 0.18
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(410.0, 980.0, t * t)
		phase += (TAU * freq) / float(SAMPLE_RATE)
		var env: float = sin(t * PI)
		data.encode_s16(i * 2, clampi(int(sin(phase) * env * 15000.0), -32767, 32767))
	return _wrap_wav(data)


func _build_hat_boing() -> AudioStreamWAV:
	var dur: float = 0.34
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = 280.0 + sin(t * TAU * 8.0) * 140.0 * (1.0 - t) + t * 220.0
		phase += (TAU * freq) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t * 25.0) * exp(-t * 4.0)
		data.encode_s16(i * 2, clampi(int(sin(phase) * env * 15000.0), -32767, 32767))
	return _wrap_wav(data)


func _build_title_fanfare() -> AudioStreamWAV:
	var dur: float = 0.78
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var p1: float = 0.0
	var p2: float = 0.0
	var p3: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var step: int = 0 if t < 0.2 else (1 if t < 0.4 else 2)
		var root_f: float = 392.0 if step == 0 else (493.88 if step == 1 else 587.33)
		p1 += (TAU * root_f) / float(SAMPLE_RATE)
		p2 += (TAU * (root_f * 1.25)) / float(SAMPLE_RATE)
		p3 += (TAU * (root_f * 1.5)) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t * 20.0) * (1.0 - maxf(0.0, (t - 0.55) * 2.1))
		var val: float = (sin(p1) * 0.45 + sin(p2) * 0.30 + sin(p3) * 0.35 + 0.15 * sin(p1 * 2.0)) * env
		data.encode_s16(i * 2, clampi(int(val * 15000.0), -32767, 32767))
	return _wrap_wav(data)


func _build_spy_iris_sting() -> AudioStreamWAV:
	# Original short low-brass/pizzicato suspense chord + crisp brass iris click-whoosh (zero copyrighted riffs)
	var dur: float = 0.72
	var count: int = int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var p1: float = 0.0
	var p2: float = 0.0
	var p3: float = 0.0
	var lp: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		# Warm soft D-minor-add9 chord (no white-noise click/whoosh shush!)
		p1 += (TAU * 146.83) / float(SAMPLE_RATE) # D3
		p2 += (TAU * 220.00) / float(SAMPLE_RATE) # A3
		p3 += (TAU * 261.63) / float(SAMPLE_RATE) # C4
		var env_c: float = minf(1.0, maxf(0.0, t - 0.02) * 18.0) * exp(-maxf(0.0, t - 0.02) * 3.8)
		var chord: float = (sin(p1) * 0.55 + sin(p1 * 2.0) * 0.12 + sin(p2) * 0.35 + sin(p3) * 0.25) * env_c * 0.46
		var s: float = clampf(chord, -0.85, 0.85)
		data.encode_s16(i * 2, clampi(int(s * 15500.0), -32767, 32767))
	return _wrap_wav(data)


func _wrap_wav(pcm_data: PackedByteArray, warm_sfx: bool = true) -> AudioStreamWAV:
	if warm_sfx and pcm_data.size() >= 400:
		var count: int = pcm_data.size() / 2
		var fin_n: int = mini(count / 3, int(float(SAMPLE_RATE) * 0.006))
		var fout_n: int = mini(count / 3, int(float(SAMPLE_RATE) * 0.009))
		var lp: float = 0.0
		for i: int in range(count):
			var raw_s: float = float(pcm_data.decode_s16(i * 2))
			lp = lp * 0.34 + raw_s * 0.66
			var gain: float = 1.0
			if i < fin_n:
				gain *= float(i) / float(maxi(1, fin_n))
			if i > count - fout_n:
				gain *= float(count - 1 - i) / float(maxi(1, fout_n))
			pcm_data.encode_s16(i * 2, clampi(int(lp * gain), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = pcm_data
	return wav
