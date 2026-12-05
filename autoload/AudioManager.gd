extends Node

## Pooled AudioManager with WebGL/Safari first-pointer audio unlock and slow-mo pitch shift.

var _sfx_cache: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _breath_player: AudioStreamPlayer
var _whoosh_player: AudioStreamPlayer
var _pitch_effect: AudioEffectPitchShift
var _audio_unlocked: bool = false

const SFX_FILES := {
	"rifle_crack": "res://assets/audio/rifle_crack.wav",
	"scope_click": "res://assets/audio/scope_click.wav",
	"scope_breath": "res://assets/audio/scope_breath.wav",
	"slowmo_whoosh": "res://assets/audio/slowmo_whoosh.wav",
	"impact_hit": "res://assets/audio/impact_hit.wav",
	"impact_headshot": "res://assets/audio/impact_headshot.wav",
	"impact_miss": "res://assets/audio/impact_miss.wav",
	"bolt_cycle": "res://assets/audio/bolt_cycle.wav",
	"sweep_reverse": "res://assets/audio/sweep_reverse.wav",
	"victory_chord": "res://assets/audio/victory_chord.wav",
	"fail_siren": "res://assets/audio/fail_siren.wav",
	"ui_click": "res://assets/audio/ui_click.wav",
	"sfx_miss_funny": "res://assets/audio/sfx_miss_funny.wav",
	"sfx_cover_bonk": "res://assets/audio/sfx_cover_bonk.wav",
	"sfx_hit_meme": "res://assets/audio/sfx_hit_meme.wav",
	"sfx_oops_civilian": "res://assets/audio/sfx_oops_civilian.wav",
	"sfx_fail_funny": "res://assets/audio/sfx_fail_funny.wav",
	"sfx_rocket_launch": "res://assets/audio/sfx_rocket_launch.wav",
	"sfx_rocket_boom": "res://assets/audio/sfx_rocket_boom.wav",
}

const LOOP_FILES := {
	"menu_synth": "res://assets/audio/menu_synth.wav",
	"ambience_alpine": "res://assets/audio/ambience_alpine.wav",
	"ambience_desert": "res://assets/audio/ambience_desert.wav",
	"ambience_forest": "res://assets/audio/ambience_forest.wav",
	"ambience_night": "res://assets/audio/ambience_night.wav",
	"ambience_summit": "res://assets/audio/ambience_summit.wav",
}

func _ready() -> void:
	# Add pitch-shift effect to Master bus for cinematic slow-motion time dilation
	_pitch_effect = AudioEffectPitchShift.new()
	_pitch_effect.pitch_scale = 1.0
	AudioServer.add_bus_effect(0, _pitch_effect)

	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -10.0
	add_child(_music_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.volume_db = -12.0
	add_child(_ambience_player)

	_breath_player = AudioStreamPlayer.new()
	_breath_player.volume_db = -8.0
	add_child(_breath_player)

	_whoosh_player = AudioStreamPlayer.new()
	_whoosh_player.volume_db = -6.0
	add_child(_whoosh_player)

	_preload_streams()
	apply_settings()

func _preload_streams() -> void:
	for key in SFX_FILES:
		var path: String = SFX_FILES[key]
		if ResourceLoader.exists(path):
			_sfx_cache[key] = load(path)
	for key in LOOP_FILES:
		var path: String = LOOP_FILES[key]
		if ResourceLoader.exists(path):
			var st := load(path)
			if st is AudioStreamWAV:
				st.loop_mode = AudioStreamWAV.LOOP_FORWARD
			_sfx_cache[key] = st
	for loop_sfx in ["scope_breath", "slowmo_whoosh"]:
		if _sfx_cache.has(loop_sfx) and _sfx_cache[loop_sfx] is AudioStreamWAV:
			_sfx_cache[loop_sfx].loop_mode = AudioStreamWAV.LOOP_FORWARD

func unlock_web_audio() -> void:
	if _audio_unlocked:
		return
	_audio_unlocked = true
	apply_settings()
	if not _music_player.playing and GameManager.current_state == GameManager.GameState.MENU:
		play_menu_music()

func apply_settings() -> void:
	AudioServer.set_bus_mute(0, not SaveManager.master_audio_enabled)

func set_slow_mo_pitch(enabled: bool) -> void:
	if _pitch_effect:
		_pitch_effect.pitch_scale = 0.62 if enabled else 1.0

func play_sfx(name_key: String, volume_db: float = -3.0, pitch: float = 1.0) -> void:
	if not SaveManager.master_audio_enabled or not SaveManager.sfx_enabled:
		return
	if not _sfx_cache.has(name_key):
		return
	for p in _sfx_pool:
		if not p.playing:
			p.stream = _sfx_cache[name_key]
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return
	# Fallback: reuse first player
	var first := _sfx_pool[0]
	first.stream = _sfx_cache[name_key]
	first.volume_db = volume_db
	first.pitch_scale = pitch
	first.play()

func play_menu_music() -> void:
	if not SaveManager.master_audio_enabled:
		return
	stop_ambience()
	if _sfx_cache.has("menu_synth"):
		if _music_player.stream != _sfx_cache["menu_synth"] or not _music_player.playing:
			_music_player.stream = _sfx_cache["menu_synth"]
			_music_player.play()

func stop_menu_music() -> void:
	if _music_player.playing:
		_music_player.stop()

func play_ambience(env_key: String) -> void:
	if not SaveManager.master_audio_enabled:
		return
	stop_menu_music()
	var full_key := "ambience_" + env_key
	if _sfx_cache.has(full_key):
		if _ambience_player.stream != _sfx_cache[full_key] or not _ambience_player.playing:
			_ambience_player.stream = _sfx_cache[full_key]
			_ambience_player.play()

func stop_ambience() -> void:
	if _ambience_player.playing:
		_ambience_player.stop()

func start_breath_loop() -> void:
	if not SaveManager.master_audio_enabled or not SaveManager.sfx_enabled:
		return
	if _sfx_cache.has("scope_breath"):
		_breath_player.stream = _sfx_cache["scope_breath"]
		_breath_player.pitch_scale = 0.95
		_breath_player.play()

func update_breath_pitch(stability: float) -> void:
	if _breath_player.playing:
		_breath_player.pitch_scale = lerpf(0.92, 1.18, clampf(stability, 0.0, 1.0))

func stop_breath_loop() -> void:
	if _breath_player.playing:
		_breath_player.stop()

func start_whoosh() -> void:
	if not SaveManager.master_audio_enabled or not SaveManager.sfx_enabled:
		return
	if _sfx_cache.has("slowmo_whoosh"):
		_whoosh_player.stream = _sfx_cache["slowmo_whoosh"]
		_whoosh_player.play()

func stop_whoosh() -> void:
	if _whoosh_player.playing:
		_whoosh_player.stop()
