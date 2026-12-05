class_name SniperController
extends Node3D

## Hold-to-Scope + Drag-to-Aim + Release-to-Fire Sniper Controller:
## - Released: Overwatch (55 deg FOV), stays steady at last aimed angle with subtle breathing sway.
## - Press & Hold (Touch / Mouse / SPACE): Smoothly zooms to 18 deg FOV, dampens Lissajous sway
##   to 0.08 in the 1.2s–2.8s sweet spot; > 2.8s adds lung fatigue tremor.
## - Drag while Holding (Touch Drag / Mouse Motion): Steers yaw & pitch directly from relative motion.
## - Quick Tap (< 0.18s): Cancels scope cleanly without firing.
## - Release (after >= 0.18s hold): Fires a single ballistic round + recoil/bolt-cycle animation.

signal aim_state_updated(is_holding: bool, hold_time: float, stability: float, in_sweet_spot: bool, fov: float)
signal shot_fired(muzzle_origin: Vector3, shoot_dir: Vector3, sway_at_release: float, target_focus_pos: Vector3)

const FOV_OVERWATCH := 55.0
const FOV_SCOPED := 18.0
const ZOOM_TIME := 0.28
const QUICK_TAP_THRESHOLD := 0.18
const TOUCH_MOUSE_DEDUP_MS := 180

const GRAVITY_SCALE := 9.8
const WIND_FACTOR := 0.55

var yaw_pivot: Node3D
var pitch_pivot: Node3D
var scope_camera: Camera3D
var cutaway_camera: Camera3D
var rifle_model: Node3D
var muzzle_marker: Marker3D
var muzzle_flash_mesh: MeshInstance3D
var muzzle_light: OmniLight3D

var _cutaway_active: bool = false

var _base_yaw: float = 0.0
var _base_pitch: float = 0.0
var _aim_yaw_offset: float = 0.0
var _aim_pitch_offset: float = 0.0
var _aim_yaw_limit_rad: float = deg_to_rad(18.0)
var _aim_pitch_limit_rad: float = deg_to_rad(12.0)
var _drag_distance: float = 0.0
var _last_sway_x: float = 0.0
var _last_sway_y: float = 0.0

var _touch_active: bool = false
var _mouse_active: bool = false
var _key_active: bool = false
var _active_touches: Dictionary = {}
var _last_touch_ms: int = -1000

var _is_holding: bool = false
var _hold_time: float = 0.0
var _sway_clock: float = 0.0
var _current_sway_mult: float = 1.0
var _recoil_pitch: float = 0.0
var _bolt_cycling: bool = false
var _rifle_base_pos := Vector3(0.24, -0.22, -0.58)
var _rifle_recoil_z: float = 0.0
var _muzzle_flash_timer: float = 0.0
var _whip_tween: Tween = null
var _bolt_tween: Tween = null

func _ready() -> void:
	_build_rig()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		clear_input_state()

func _build_rig() -> void:
	yaw_pivot = Node3D.new()
	yaw_pivot.name = "YawPivot"
	add_child(yaw_pivot)

	pitch_pivot = Node3D.new()
	pitch_pivot.name = "PitchPivot"
	yaw_pivot.add_child(pitch_pivot)

	scope_camera = Camera3D.new()
	scope_camera.name = "ScopeCamera"
	scope_camera.fov = FOV_OVERWATCH
	scope_camera.near = 0.15
	scope_camera.far = 900.0
	pitch_pivot.add_child(scope_camera)

	cutaway_camera = Camera3D.new()
	cutaway_camera.name = "CutawayCamera"
	cutaway_camera.fov = 34.0
	cutaway_camera.near = 0.04
	cutaway_camera.far = 400.0
	var cam_pos := Vector3(0.42, -0.09, -0.34)
	var look_pt := Vector3(0.24, -0.18, -0.60)
	cutaway_camera.transform = Transform3D(Basis.looking_at((look_pt - cam_pos).normalized(), Vector3.UP), cam_pos)
	pitch_pivot.add_child(cutaway_camera)

	_rebuild_rifle()

func _rebuild_rifle() -> void:
	if rifle_model and is_instance_valid(rifle_model):
		pitch_pivot.remove_child(rifle_model)
		rifle_model.queue_free()
	var is_launcher: bool = (str(GameManager.current_weapon.get("id", "")) == "at4_launcher")
	rifle_model = LowPolyBuilder.create_rocket_launcher() if is_launcher else LowPolyBuilder.create_sniper_rifle(GameManager.current_weapon.get("id", "m40_standard"))
	rifle_model.name = "RifleModel"
	rifle_model.position = _rifle_base_pos
	pitch_pivot.add_child(rifle_model)

	muzzle_marker = Marker3D.new()
	muzzle_marker.name = "MuzzleMarker"
	muzzle_marker.position = Vector3(0.0, 0.02, -0.88) if is_launcher else Vector3(0.0, 0.035, -1.08)
	rifle_model.add_child(muzzle_marker)

	# Star-burst muzzle flash + warm light pulse
	muzzle_flash_mesh = MeshInstance3D.new()
	var flash_sphere := SphereMesh.new()
	flash_sphere.radius = 0.14
	flash_sphere.height = 0.28
	flash_sphere.radial_segments = 6
	flash_sphere.rings = 3
	muzzle_flash_mesh.mesh = flash_sphere
	var flash_mat := StandardMaterial3D.new()
	flash_mat.albedo_color = Color("#FEF08A")
	flash_mat.emission_enabled = true
	flash_mat.emission = Color("#F59E0B")
	flash_mat.emission_energy_multiplier = 4.5
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	muzzle_flash_mesh.material_override = flash_mat
	muzzle_flash_mesh.visible = false
	muzzle_marker.add_child(muzzle_flash_mesh)

	muzzle_light = OmniLight3D.new()
	muzzle_light.light_color = Color("#FBBF24")
	muzzle_light.light_energy = 3.5
	muzzle_light.omni_range = 4.5
	muzzle_light.visible = false
	muzzle_marker.add_child(muzzle_light)

func configure_for_mission(vantage_transform: Transform3D, look_target: Vector3, mission: Dictionary) -> void:
	_kill_whip_tween()
	if _bolt_tween and _bolt_tween.is_running():
		_bolt_tween.kill()
	global_transform = vantage_transform
	# Aim straight at mission theater center, then zero scope elevation for mission distance & muzzle velocity
	var to_target := (look_target - global_position).normalized()
	var dist_m: float = maxf(10.0, float(mission.get("distance_m", 140.0)))
	var muzzle_vel: float = maxf(50.0, float(GameManager.current_weapon.get("muzzle_velocity", 320.0)))
	var flight_t: float = dist_m / muzzle_vel
	var grav_drop: float = 0.5 * GRAVITY_SCALE * flight_t * flight_t
	var zero_pitch: float = atan2(grav_drop, dist_m)

	_base_yaw = atan2(-to_target.x, -to_target.z)
	_base_pitch = asin(clampf(to_target.y, -0.85, 0.85)) + zero_pitch
	rotation = Vector3.ZERO

	_aim_yaw_limit_rad = deg_to_rad(float(mission.get("sweep_arc_deg", 18.0)))
	_aim_yaw_offset = 0.0
	_aim_pitch_offset = 0.0
	_drag_distance = 0.0
	_last_sway_x = 0.0
	_last_sway_y = 0.0
	_recoil_pitch = 0.0
	_rifle_recoil_z = 0.0
	_bolt_cycling = false
	clear_input_state()

	_rebuild_rifle()

	scope_camera.fov = FOV_OVERWATCH
	scope_camera.current = true
	_apply_pivots(0.0, 0.0)

func set_camera_active(active: bool) -> void:
	if active:
		_kill_whip_tween()
		_cutaway_active = false
		if cutaway_camera:
			cutaway_camera.current = false
		if scope_camera:
			scope_camera.fov = FOV_OVERWATCH
			_apply_pivots(0.0, 0.0)
	if scope_camera:
		scope_camera.current = active

func end_cutaway() -> void:
	if not _cutaway_active:
		return
	_cutaway_active = false
	if cutaway_camera:
		cutaway_camera.current = false
	if scope_camera:
		scope_camera.current = true

func is_any_hold_active() -> bool:
	return _is_holding or _touch_active or _mouse_active or _key_active

func mark_touch_activity() -> void:
	_last_touch_ms = Time.get_ticks_msec()

func clear_input_state() -> void:
	_touch_active = false
	_mouse_active = false
	_key_active = false
	_active_touches.clear()
	_is_holding = false
	_hold_time = 0.0
	_drag_distance = 0.0
	AudioManager.stop_breath_loop()

func set_input_source(source: String, pressed: bool, touch_idx: int = 0) -> void:
	if source == "touch":
		_last_touch_ms = Time.get_ticks_msec()
		if pressed:
			# Real touch supersedes any emulated mouse press from emulate_mouse_from_touch
			_mouse_active = false
			_active_touches[touch_idx] = true
			_touch_active = true
		else:
			if _active_touches.has(touch_idx):
				_active_touches.erase(touch_idx)
			elif _active_touches.size() <= 1:
				_active_touches.clear()
			_touch_active = not _active_touches.is_empty()
	elif source == "mouse":
		# Only deduplicate synthetic PRESS events; NEVER drop a release event
		if pressed and (_touch_active or (Time.get_ticks_msec() - _last_touch_ms) < TOUCH_MOUSE_DEDUP_MS):
			return
		_mouse_active = pressed
	elif source == "key":
		_key_active = pressed

	var should_hold: bool = _touch_active or _mouse_active or _key_active
	if should_hold and not _is_holding:
		on_primary_press()
	elif not should_hold and _is_holding:
		on_primary_release()

func on_primary_press() -> void:
	AudioManager.unlock_web_audio()
	if GameManager.current_state != GameManager.GameState.AIMING or _bolt_cycling:
		_touch_active = false
		_mouse_active = false
		_key_active = false
		_active_touches.clear()
		return
	_is_holding = true
	_hold_time = 0.0
	_drag_distance = 0.0
	AudioManager.play_sfx("scope_click", -5.0, 1.05)
	AudioManager.start_breath_loop()

func apply_drag_delta(rel: Vector2) -> void:
	if not _is_holding or _bolt_cycling:
		return
	if GameManager.current_state != GameManager.GameState.AIMING:
		return
	if rel.length_squared() <= 0.0:
		return
	_drag_distance += rel.length()
	var fov_scale := (scope_camera.fov / FOV_OVERWATCH) if scope_camera else 1.0
	var sens := 0.0024 * fov_scale
	_aim_yaw_offset = clampf(_aim_yaw_offset - rel.x * sens, -_aim_yaw_limit_rad, _aim_yaw_limit_rad)
	_aim_pitch_offset = clampf(_aim_pitch_offset - rel.y * sens, -_aim_pitch_limit_rad, _aim_pitch_limit_rad)
	_apply_pivots(_last_sway_x, _last_sway_y)

func on_primary_release() -> void:
	if not _is_holding:
		return
	var held_duration := _hold_time
	_is_holding = false
	_hold_time = 0.0
	AudioManager.stop_breath_loop()

	if GameManager.current_state != GameManager.GameState.AIMING:
		return

	# Quick accidental tap (< 0.18s) cancels scope cleanly without wasting a bullet
	if held_duration < QUICK_TAP_THRESHOLD:
		return

	# Fire single round!
	_fire_shot()

func _compute_sway_multiplier(t_hold: float) -> float:
	var weapon_sway: float = float(GameManager.current_weapon.get("sway_mult", 1.0))
	var base_mult: float
	if t_hold < 1.2:
		base_mult = lerpf(1.0, 0.08, t_hold / 1.2)
	elif t_hold <= 2.8:
		base_mult = 0.08
	else:
		base_mult = minf(1.25, 0.08 + (t_hold - 2.8) * 0.35)
	return clampf(base_mult * weapon_sway, 0.04, 1.25)

func _process(delta: float) -> void:
	if _muzzle_flash_timer > 0.0:
		_muzzle_flash_timer -= delta
		if _muzzle_flash_timer <= 0.0:
			muzzle_flash_mesh.visible = false
			muzzle_light.visible = false

	if GameManager.current_state != GameManager.GameState.AIMING:
		_recoil_pitch = lerpf(_recoil_pitch, 0.0, minf(1.0, delta * 8.0))
		_rifle_recoil_z = lerpf(_rifle_recoil_z, 0.0, minf(1.0, delta * 10.0))
		if rifle_model:
			rifle_model.position = _rifle_base_pos + Vector3(0.0, 0.0, _rifle_recoil_z)
		return

	_sway_clock += delta

	var target_fov := FOV_OVERWATCH
	var in_sweet_spot := false
	if _is_holding:
		_hold_time += delta
		_current_sway_mult = _compute_sway_multiplier(_hold_time)
		in_sweet_spot = _hold_time >= 1.2 and _hold_time <= 2.8
		target_fov = FOV_SCOPED
		AudioManager.update_breath_pitch(1.0 - clampf(_current_sway_mult, 0.0, 1.0))
	else:
		_hold_time = 0.0
		_current_sway_mult = lerpf(_current_sway_mult, 1.0, minf(1.0, delta * 6.0))

	# Smooth FOV zoom
	var zoom_rate := (FOV_OVERWATCH - FOV_SCOPED) / ZOOM_TIME
	scope_camera.fov = move_toward(scope_camera.fov, target_fov, zoom_rate * delta)

	# Keep foreground rifle mesh visible during overwatch & Level 3 bolt cutaway
	if rifle_model:
		rifle_model.visible = _cutaway_active or (scope_camera.fov > 27.0)
		var idle_bob := sin(_sway_clock * 2.1) * 0.004
		_rifle_recoil_z = lerpf(_rifle_recoil_z, 0.0, minf(1.0, delta * 10.0))
		rifle_model.position = _rifle_base_pos + Vector3(0.0, idle_bob, _rifle_recoil_z)

	# Dual-frequency Lissajous breathing sway
	var sway_amp_x := deg_to_rad(1.15) * _current_sway_mult
	var sway_amp_y := deg_to_rad(0.85) * _current_sway_mult
	var sx := sin(_sway_clock * 1.45) * sway_amp_x + sin(_sway_clock * 3.1) * sway_amp_x * 0.25
	var sy := cos(_sway_clock * 1.95) * sway_amp_y + sin(_sway_clock * 4.3) * sway_amp_y * 0.20
	_last_sway_x = sx
	_last_sway_y = sy

	_recoil_pitch = lerpf(_recoil_pitch, 0.0, minf(1.0, delta * 8.0))
	_apply_pivots(sx, sy)

	var stability := clampf(1.0 - (_current_sway_mult / 1.0), 0.0, 1.0)
	aim_state_updated.emit(_is_holding, _hold_time, stability, in_sweet_spot, scope_camera.fov)

func _apply_pivots(sway_x: float, sway_y: float) -> void:
	yaw_pivot.rotation.y = _base_yaw + _aim_yaw_offset + sway_x
	pitch_pivot.rotation.x = _base_pitch + _aim_pitch_offset + sway_y + _recoil_pitch

func _fire_shot() -> void:
	var sway_at_release := clampf(_current_sway_mult, 0.0, 1.0)
	if not GameManager.consume_shot(sway_at_release):
		return

	# Launch ray from ScopeCamera center for pixel-accurate crosshair alignment
	var cam_origin := scope_camera.global_position
	var shoot_dir := -scope_camera.global_transform.basis.z.normalized()
	var muzzle_origin := muzzle_marker.global_position if muzzle_marker else cam_origin
	var is_launcher: bool = (str(GameManager.current_weapon.get("id", "")) == "at4_launcher")

	# Firing impulse: heavier kick + exhaust smoke for rocket launcher; brass casing for sniper
	_recoil_pitch = deg_to_rad(3.4 if is_launcher else 1.5)
	_rifle_recoil_z = 0.16 if is_launcher else 0.08
	muzzle_flash_mesh.visible = true
	muzzle_light.visible = true
	_muzzle_flash_timer = 0.11 if is_launcher else 0.055
	if is_launcher:
		_spawn_launcher_exhaust_puff()
		AudioManager.play_sfx("sfx_rocket_launch", -0.5, randf_range(0.97, 1.03))
	else:
		_eject_shell_casing()
		AudioManager.play_sfx("rifle_crack", -1.0, randf_range(0.97, 1.03))

	shot_fired.emit(cam_origin, shoot_dir, sway_at_release, muzzle_origin)

func _spawn_launcher_exhaust_puff() -> void:
	if not rifle_model or not rifle_model.is_inside_tree():
		return
	var host: Node = get_tree().current_scene if get_tree().current_scene else get_parent()
	if not host:
		return
	var puff := CPUParticles3D.new()
	puff.emitting = true
	puff.one_shot = true
	puff.explosiveness = 0.92
	puff.amount = 18
	puff.lifetime = 0.55
	var forward_dir := -rifle_model.global_transform.basis.z.normalized()
	puff.direction = forward_dir
	puff.spread = 38.0
	puff.initial_velocity_min = 3.5
	puff.initial_velocity_max = 8.5
	puff.gravity = Vector3(0.0, 1.2, 0.0)
	var smesh := SphereMesh.new()
	smesh.radius = 0.09
	smesh.height = 0.18
	smesh.radial_segments = 6
	smesh.rings = 3
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.95, 0.62, 0.25, 0.65)
	smat.emission_enabled = true
	smat.emission = Color("#F97316")
	smat.emission_energy_multiplier = 1.4
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smesh.material = smat
	puff.mesh = smesh
	host.add_child(puff)
	puff.global_position = rifle_model.to_global(Vector3(0.0, 0.02, -0.92))
	get_tree().create_timer(0.8, true, false, true).timeout.connect(puff.queue_free)

func _eject_shell_casing() -> void:
	if not rifle_model or not rifle_model.is_inside_tree():
		return
	var host: Node = get_tree().current_scene if get_tree().current_scene else get_parent()
	if not host:
		return
	var casing := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.009
	cm.bottom_radius = 0.011
	cm.height = 0.054
	cm.radial_segments = 6
	casing.mesh = cm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color("#F59E0B")
	cmat.metallic = 0.90
	cmat.roughness = 0.22
	casing.material_override = cmat
	host.add_child(casing)
	var start_pos := rifle_model.to_global(Vector3(0.05, 0.025, -0.16))
	casing.global_position = start_pos
	casing.global_rotation = rifle_model.global_rotation + Vector3(0.4, 0.2, 1.2)
	var right_dir := rifle_model.global_transform.basis.x.normalized()
	var up_dir := rifle_model.global_transform.basis.y.normalized()
	var back_dir := rifle_model.global_transform.basis.z.normalized()
	var apex := start_pos + right_dir * 0.42 + up_dir * 0.26 + back_dir * 0.10
	var end_pos := apex + right_dir * 0.45 - up_dir * 0.95 + back_dir * 0.18
	var tw := casing.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(casing, "global_position", apex, 0.18).set_ease(Tween.EASE_OUT)
	tw.tween_property(casing, "global_position", end_pos, 0.42).set_ease(Tween.EASE_IN)
	tw.tween_callback(casing.queue_free)
	var tw_rot := casing.create_tween()
	tw_rot.set_ignore_time_scale(true)
	tw_rot.tween_property(casing, "rotation_degrees", casing.rotation_degrees + Vector3(420.0, 260.0, 540.0), 0.60)

func play_bolt_cycle() -> void:
	if GameManager.current_weapon.get("id", "") == "at4_launcher":
		return
	if _bolt_cycling:
		return
	_bolt_cycling = true
	AudioManager.play_sfx("bolt_cycle", -5.0, 1.0)
	if _bolt_tween and _bolt_tween.is_running():
		_bolt_tween.kill()
	_bolt_tween = create_tween()
	_bolt_tween.tween_property(self, "_rifle_recoil_z", 0.05, 0.14)
	_bolt_tween.tween_property(self, "_rifle_recoil_z", 0.0, 0.28)
	_bolt_tween.tween_callback(func() -> void: _bolt_cycling = false)

func _kill_whip_tween() -> void:
	if _whip_tween and _whip_tween.is_running():
		_whip_tween.kill()
	_whip_tween = null

func whip_zoom_to_point(world_point: Vector3, hold_sec: float = 0.55) -> void:
	# Simulated Whip-Zoom Cut for silky 60 FPS mobile WebGL2
	_kill_whip_tween()
	var to_pt := (world_point - scope_camera.global_position).normalized()
	var target_yaw := atan2(-to_pt.x, -to_pt.z)
	var target_pitch := asin(clampf(to_pt.y, -0.85, 0.85))
	_whip_tween = create_tween()
	_whip_tween.set_ignore_time_scale(true)
	_whip_tween.set_parallel(true)
	_whip_tween.tween_property(yaw_pivot, "rotation:y", target_yaw, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	_whip_tween.tween_property(pitch_pivot, "rotation:x", target_pitch, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	_whip_tween.tween_property(scope_camera, "fov", 9.5, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	_whip_tween.chain().tween_interval(hold_sec)
	_whip_tween.chain().tween_property(scope_camera, "fov", FOV_OVERWATCH, 0.22).set_ease(Tween.EASE_IN_OUT)
