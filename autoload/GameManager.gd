extends Node

## Global state machine, mission orchestration, scoring formula, and time_scale control.

enum GameState {
	MENU,
	BRIEFING,
	AIMING,
	BULLET_CAM,
	RESULT,
}

signal state_changed(new_state: GameState)
signal mission_loaded(mission_data: Dictionary)
signal ammo_changed(remaining: int, max_ammo: int)
signal timer_updated(remaining: float)
signal telemetry_popup(text: String, accent_color: Color, emoji_kind: String)
signal mission_finished(result: Dictionary)

var current_state: GameState = GameState.MENU
var current_mission_index: int = 0
var current_mission: Dictionary = {}
var current_weapon: Dictionary = MissionData.WEAPON_STANDARD

var ammo_remaining: int = 3
var max_ammo: int = 3
var shots_fired: int = 0
var cover_hits_this_run: int = 0
var misses_this_run: int = 0
var mission_elapsed: float = 0.0
var hard_timer_remaining: float = 0.0
var last_sway_at_release: float = 0.0
var last_result: Dictionary = {}

var _time_scale_tween: Tween = null

func _ready() -> void:
	Engine.time_scale = 1.0
	current_weapon = MissionData.get_weapon_for_unlocked(SaveManager.highest_completed_mission)

func _process(delta: float) -> void:
	if current_state == GameState.AIMING:
		mission_elapsed += delta
		var hard_limit: float = float(current_mission.get("hard_timer", 0.0))
		if hard_limit > 0.0:
			hard_timer_remaining = maxf(0.0, hard_limit - mission_elapsed)
			timer_updated.emit(hard_timer_remaining)
			if hard_timer_remaining <= 0.0:
				fail_mission("CONVOY ESCAPED — Director Kael's armored convoy cleared the canyon!")

func set_state(new_state: GameState) -> void:
	current_state = new_state
	if new_state != GameState.BULLET_CAM:
		reset_time_scale()
	state_changed.emit(new_state)

func set_time_scale_smooth(target_scale: float, duration: float = 0.18) -> void:
	if _time_scale_tween and _time_scale_tween.is_running():
		_time_scale_tween.kill()
	_time_scale_tween = create_tween()
	_time_scale_tween.set_ignore_time_scale(true)
	_time_scale_tween.tween_property(Engine, "time_scale", target_scale, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	AudioManager.set_slow_mo_pitch(target_scale < 0.7)

func reset_time_scale() -> void:
	if _time_scale_tween and _time_scale_tween.is_running():
		_time_scale_tween.kill()
	Engine.time_scale = 1.0
	AudioManager.set_slow_mo_pitch(false)

func start_mission(mission_index: int) -> void:
	reset_time_scale()
	current_mission_index = clampi(mission_index, 0, MissionData.get_mission_count() - 1)
	current_mission = MissionData.get_mission(current_mission_index)
	current_weapon = MissionData.WEAPON_LAUNCHER if current_mission_index == 4 else MissionData.get_weapon_for_unlocked(SaveManager.highest_completed_mission)
	max_ammo = int(current_mission["ammo"])
	ammo_remaining = max_ammo
	shots_fired = 0
	cover_hits_this_run = 0
	misses_this_run = 0
	mission_elapsed = 0.0
	hard_timer_remaining = float(current_mission.get("hard_timer", 0.0))
	last_sway_at_release = 0.0
	last_result = {}

	mission_loaded.emit(current_mission)
	ammo_changed.emit(ammo_remaining, max_ammo)
	set_state(GameState.BRIEFING)

func deploy_from_briefing() -> void:
	if current_state != GameState.BRIEFING:
		return
	mission_elapsed = 0.0
	set_state(GameState.AIMING)

func consume_shot(sway_at_release: float) -> bool:
	if current_state != GameState.AIMING or ammo_remaining <= 0:
		return false
	ammo_remaining -= 1
	shots_fired += 1
	last_sway_at_release = clampf(sway_at_release, 0.0, 1.0)
	ammo_changed.emit(ammo_remaining, max_ammo)
	set_state(GameState.BULLET_CAM)
	return true

func resolve_hit_primary(is_headshot: bool, distance_m: float) -> void:
	var base_hit: int = 2000 if is_headshot else 1000
	var precision_bonus: int = roundi((1.0 - last_sway_at_release) * 500.0)
	var target_id_bonus: int = 500
	var par_time: float = float(current_mission.get("par_time", 25.0))
	var time_bonus: int = maxi(0, roundi((par_time - mission_elapsed) * 25.0))
	var ammo_mult: float = 1.5 if shots_fired == 1 else (1.1 if shots_fired == 2 else 1.0)
	var total_score: int = roundi(float(base_hit + precision_bonus + target_id_bonus + time_bonus) * ammo_mult)

	var stars: int = 1
	if total_score >= 3400:
		stars = 3
	elif total_score >= 2100:
		stars = 2

	var rank := "BARELY PASSED"
	if stars == 3:
		rank = "CERTIFIED MENACE"
	elif stars == 2:
		rank = "ACCIDENTAL LEGEND"

	var comedy_badge := "ACCIDENTAL SNIPER"
	if shots_fired == 1 and is_headshot:
		comedy_badge = "ONE-BULLET MENACE"
	elif shots_fired == 1:
		comedy_badge = "CLEAN ASSASSIN"
	elif cover_hits_this_run >= 1:
		comedy_badge = "CERTIFIED COVER HATER"
	elif misses_this_run >= 1:
		comedy_badge = "PROFESSIONAL ROCK SHOOTER"

	var newly_unlocked_weapon := SaveManager.record_mission_clear(
		current_mission_index,
		total_score,
		stars,
		shots_fired == 1
	)
	current_weapon = MissionData.get_weapon_for_unlocked(SaveManager.highest_completed_mission)

	var base_str := "2,000" if is_headshot else "1,000"
	var hit_label := ""
	var emoji_kind := "BULLSEYE_FIRE" if is_headshot else "COOL_SHADES"
	if current_mission_index == 4:
		hit_label = "KABOOM! CENTER TRUCK VAPORIZED! +%s" % base_str if is_headshot else "CENTER TRUCK BLOWN UP! +%s" % base_str
		emoji_kind = "BULLSEYE_FIRE"
	elif is_headshot:
		hit_label = "BONK! HEADSHOT +%s | %dm" % [base_str, roundi(distance_m)]
	else:
		hit_label = "TOO CLEAN! TARGET HIT +%s | %dm" % [base_str, roundi(distance_m)]
	AudioManager.play_sfx("sfx_hit_meme", -2.0)
	telemetry_popup.emit(hit_label, Color("#FBBF24") if is_headshot else Color("#34D399"), emoji_kind)

	last_result = {
		"success": true,
		"mission_index": current_mission_index,
		"mission_title": current_mission["title"],
		"is_headshot": is_headshot,
		"distance_m": roundi(distance_m),
		"base_hit": base_hit,
		"precision_bonus": precision_bonus,
		"target_id_bonus": target_id_bonus,
		"time_bonus": time_bonus,
		"ammo_mult": ammo_mult,
		"total_score": total_score,
		"stars": stars,
		"rank": rank,
		"comedy_badge": comedy_badge,
		"shots_fired": shots_fired,
		"newly_unlocked_weapon": newly_unlocked_weapon,
		"is_final_mission": current_mission_index == MissionData.get_mission_count() - 1,
		"ghost_protocol": SaveManager.is_ghost_protocol_achieved(),
		"fail_reason": "",
	}

func resolve_hit_civilian(reason_detail: String = "a non-target technician") -> void:
	var lines: Array[String] = [
		"OOPS! WRONG GUY — MISSION ABORTED!",
		"HE HAD 2 DAYS UNTIL RETIREMENT!",
	]
	AudioManager.play_sfx("sfx_oops_civilian", -1.0)
	telemetry_popup.emit(lines[randi() % lines.size()], Color("#EF4444"), "SHOCKED")
	last_result = {
		"success": false,
		"mission_index": current_mission_index,
		"mission_title": current_mission.get("title", ""),
		"fail_reason": "COLLATERAL HIT — You struck %s." % reason_detail,
		"total_score": 0,
		"stars": 0,
		"rank": "STORMTROOPER",
		"comedy_badge": "WRONG GUY ENERGY",
		"headshot": false,
		"first_shot": false,
		"wind_bonus": 0,
		"elapsed": mission_elapsed,
		"distance_m": float(current_mission.get("distance_m", 140)),
		"is_final_mission": false,
		"newly_unlocked_weapon": "",
		"ghost_protocol": false,
	}

func resolve_hit_cover_or_miss(hit_cover: bool, custom_text: String = "") -> void:
	if hit_cover:
		cover_hits_this_run += 1
		AudioManager.play_sfx("sfx_cover_bonk", -1.0)
		if custom_text != "":
			telemetry_popup.emit(custom_text, Color("#F97316"), "BRICK_BONK")
			return
		var cover_lines: Array[String] = [
			"BONK! SANDBAG NEUTRALIZED (0 PTS)",
			"COVER TAKES ZERO DAMAGE!",
			"WOODEN PLANK SAVED HIM!",
		]
		telemetry_popup.emit(cover_lines[randi() % cover_lines.size()], Color("#F97316"), "BRICK_BONK")
	else:
		misses_this_run += 1
		AudioManager.play_sfx("sfx_miss_funny", -1.5)
		var miss_lines: Array[String] = [
			"SHOT MISSED — AIR MOLECULE ELIMINATED!",
			"NICE SHOT... IF YOU AIMED AT THAT ROCK!",
			"WHOA! COMPLETELY MISSED!",
		]
		var miss_emoji := "LAUGH_CRY" if (misses_this_run % 2 == 1) else "SKULL"
		telemetry_popup.emit(miss_lines[randi() % miss_lines.size()], Color("#F8FAFC"), miss_emoji)

func finish_bullet_cam() -> void:
	reset_time_scale()
	if not last_result.is_empty():
		if not bool(last_result.get("success", true)):
			AudioManager.play_sfx("sfx_fail_funny", -1.5)
		set_state(GameState.RESULT)
		mission_finished.emit(last_result)
		return
	if ammo_remaining <= 0:
		fail_mission("OUT OF AMMUNITION — Target alerted and fled.")
	else:
		set_state(GameState.AIMING)

func fail_mission(reason: String) -> void:
	reset_time_scale()
	AudioManager.play_sfx("sfx_fail_funny", -1.5)
	var comedy_badge := "STORMTROOPER ACADEMY"
	if cover_hits_this_run >= 2:
		comedy_badge = "CERTIFIED COVER HATER"
	elif misses_this_run >= 1:
		comedy_badge = "PROFESSIONAL ROCK SHOOTER"
	last_result = {
		"success": false,
		"mission_index": current_mission_index,
		"mission_title": current_mission.get("title", ""),
		"fail_reason": reason,
		"total_score": 0,
		"stars": 0,
		"rank": "STORMTROOPER",
		"comedy_badge": comedy_badge,
		"is_final_mission": false,
		"ghost_protocol": false,
		"newly_unlocked_weapon": "",
	}
	set_state(GameState.RESULT)
	mission_finished.emit(last_result)

func return_to_menu() -> void:
	reset_time_scale()
	set_state(GameState.MENU)
