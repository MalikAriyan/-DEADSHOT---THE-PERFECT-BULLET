extends Node

## Persistent save storage using ConfigFile (HTML5 IndexedDB-safe via user://).

const SAVE_PATH := "user://deadshot_save.cfg"

var unlocked_mission_index: int = 0
var highest_completed_mission: int = -1
var mission_scores: Array[int] = [0, 0, 0, 0, 0]
var mission_stars: Array[int] = [0, 0, 0, 0, 0]
var mission_first_shot_clear: Array[bool] = [false, false, false, false, false]

# User settings
var master_audio_enabled: bool = true
var sfx_enabled: bool = true
var use_fast_bullet_cam: bool = true # Default: Fast Whip-Zoom on mobile/WebGL2

func _ready() -> void:
	load_data()

func load_data() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(SAVE_PATH)
	if err != OK:
		return
	unlocked_mission_index = clampi(int(cfg.get_value("progress", "unlocked_mission_index", 0)), 0, 4)
	highest_completed_mission = clampi(int(cfg.get_value("progress", "highest_completed_mission", -1)), -1, 4)
	for i in range(5):
		mission_scores[i] = int(cfg.get_value("scores", "m_%d" % i, 0))
		mission_stars[i] = clampi(int(cfg.get_value("stars", "m_%d" % i, 0)), 0, 3)
		mission_first_shot_clear[i] = bool(cfg.get_value("perfect", "m_%d" % i, false))
	master_audio_enabled = bool(cfg.get_value("settings", "master_audio_enabled", true))
	sfx_enabled = bool(cfg.get_value("settings", "sfx_enabled", true))
	use_fast_bullet_cam = bool(cfg.get_value("settings", "use_fast_bullet_cam", true))

func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked_mission_index", unlocked_mission_index)
	cfg.set_value("progress", "highest_completed_mission", highest_completed_mission)
	for i in range(5):
		cfg.set_value("scores", "m_%d" % i, mission_scores[i])
		cfg.set_value("stars", "m_%d" % i, mission_stars[i])
		cfg.set_value("perfect", "m_%d" % i, mission_first_shot_clear[i])
	cfg.set_value("settings", "master_audio_enabled", master_audio_enabled)
	cfg.set_value("settings", "sfx_enabled", sfx_enabled)
	cfg.set_value("settings", "use_fast_bullet_cam", use_fast_bullet_cam)
	cfg.save(SAVE_PATH)

func record_mission_clear(mission_idx: int, score: int, stars: int, first_shot: bool) -> String:
	var prev_highest := highest_completed_mission
	if mission_idx > highest_completed_mission:
		highest_completed_mission = mission_idx
	if mission_idx + 1 > unlocked_mission_index and mission_idx + 1 < 5:
		unlocked_mission_index = mission_idx + 1
	if score > mission_scores[mission_idx]:
		mission_scores[mission_idx] = score
	if stars > mission_stars[mission_idx]:
		mission_stars[mission_idx] = stars
	if first_shot:
		mission_first_shot_clear[mission_idx] = true
	save_data()

	# Return newly unlocked weapon name if threshold crossed
	if prev_highest < 1 and highest_completed_mission >= 1:
		return MissionData.WEAPON_VALKYRIE["name"]
	if prev_highest < 3 and highest_completed_mission >= 3:
		return MissionData.WEAPON_PHANTOM["name"]
	return ""

func is_ghost_protocol_achieved() -> bool:
	for cleared in mission_first_shot_clear:
		if not cleared:
			return false
	return true

func get_total_stars() -> int:
	var total := 0
	for s in mission_stars:
		total += s
	return total

func reset_progress() -> void:
	unlocked_mission_index = 0
	highest_completed_mission = -1
	mission_scores = [0, 0, 0, 0, 0]
	mission_stars = [0, 0, 0, 0, 0]
	mission_first_shot_clear = [false, false, false, false, false]
	save_data()
