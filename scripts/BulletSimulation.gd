class_name BulletSimulation
extends Node3D

## Deterministic step-raycast 7.62mm tracer projectile with gravity drop, wind drift,
## golden vapor trail, and dual camera modes:
## - Default (mobile): Fast Whip-Zoom Cut (use_fast_bullet_cam = true)
## - Optional (Settings): Full 3D Bullet-Follow Camera (use_fast_bullet_cam = false)

signal simulation_finished()

const GRAVITY_SCALE := 9.8
const WIND_FACTOR := 0.55
const MAX_FLIGHT_TIME := 3.2

var _velocity: Vector3 = Vector3.ZERO
var _wind_mps: float = 0.0
var _wind_mult: float = 1.0
var _start_pos: Vector3 = Vector3.ZERO
var _flight_time: float = 0.0
var _active: bool = false
var _slow_mo_triggered: bool = false
var _predicted_hit_pos: Vector3 = Vector3.ZERO
var _will_hit_target: bool = false
var _total_expected_dist: float = 180.0
var _is_rocket: bool = false
var _rocket_smoke: CPUParticles3D

var _bullet_mesh: MeshInstance3D
var _trail_points: Array[Vector3] = []
var _trail_mesh_instance: MeshInstance3D
var _trail_imm: ImmediateMesh
var _bullet_cam: Camera3D
var _sniper_rig: SniperController
var _cam_delay_remaining: float = 0.0
var _pending_cam_started: bool = false

func _ready() -> void:
	_build_visuals()

func _build_visuals() -> void:
	# Sleek brass/copper 7.62mm tracer core at realistic scale
	_bullet_mesh = MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.018
	body.height = 0.16
	body.radial_segments = 8
	body.rings = 2
	_bullet_mesh.mesh = body
	_bullet_mesh.rotation_degrees.x = 90.0
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("#F59E0B")
	bmat.metallic = 0.85
	bmat.roughness = 0.25
	bmat.emission_enabled = true
	bmat.emission = Color("#FBBF24")
	bmat.emission_energy_multiplier = 2.4
	_bullet_mesh.material_override = bmat
	add_child(_bullet_mesh)

	# Slender supersonic vapor streak via ImmediateMesh
	_trail_imm = ImmediateMesh.new()
	_trail_mesh_instance = MeshInstance3D.new()
	_trail_mesh_instance.mesh = _trail_imm
	_trail_mesh_instance.top_level = true
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(1.0, 0.90, 0.55, 0.65)
	tmat.emission_enabled = true
	tmat.emission = Color("#FDE68A")
	tmat.emission_energy_multiplier = 1.6
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_mesh_instance.material_override = tmat
	add_child(_trail_mesh_instance)

func launch(
	origin: Vector3,
	shoot_dir: Vector3,
	wind_mps: float,
	bullet_cam: Camera3D,
	sniper_rig: SniperController,
	cam_delay_sec: float = 0.0
) -> void:
	_start_pos = origin
	global_position = origin
	_wind_mps = wind_mps
	_bullet_cam = bullet_cam
	_sniper_rig = sniper_rig
	_cam_delay_remaining = cam_delay_sec
	_pending_cam_started = false

	var speed: float = float(GameManager.current_weapon.get("muzzle_velocity", 320.0))
	_wind_mult = float(GameManager.current_weapon.get("wind_mult", 1.0))
	_is_rocket = (GameManager.current_weapon.get("id", "") == "at4_launcher")
	if _is_rocket:
		_configure_rocket_visuals()
	_velocity = shoot_dir.normalized() * speed
	_flight_time = 0.0
	_active = true
	_slow_mo_triggered = false
	_bullet_mesh.visible = false
	_trail_points.clear()
	_trail_points.append(origin)

	# Pre-simulate trajectory to detect if shot hits a valid target for cinematic slow-mo
	_predict_trajectory()

	if _cam_delay_remaining <= 0.0:
		_begin_bullet_cam_view()

func _configure_rocket_visuals() -> void:
	# Replace sleek 7.62mm projectile with stylized tactical rocket warhead + fiery exhaust smoke
	var rbody := CylinderMesh.new()
	rbody.top_radius = 0.032
	rbody.bottom_radius = 0.056
	rbody.height = 0.44
	rbody.radial_segments = 10
	_bullet_mesh.mesh = rbody
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("#4B5320")
	rmat.metallic = 0.45
	rmat.roughness = 0.35
	rmat.emission_enabled = true
	rmat.emission = Color("#F97316")
	rmat.emission_energy_multiplier = 0.65
	_bullet_mesh.material_override = rmat

	# Glowing orange thruster nozzle cone + tail fin cross
	var nozzle := MeshInstance3D.new()
	var nm := SphereMesh.new()
	nm.radius = 0.068
	nm.height = 0.14
	nm.radial_segments = 8
	nm.rings = 3
	nozzle.mesh = nm
	nozzle.position = Vector3(0.0, -0.24, 0.0)
	var nmat := StandardMaterial3D.new()
	nmat.albedo_color = Color("#FEF08A")
	nmat.emission_enabled = true
	nmat.emission = Color("#F97316")
	nmat.emission_energy_multiplier = 4.5
	nmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nozzle.material_override = nmat
	_bullet_mesh.add_child(nozzle)

	if _trail_mesh_instance and _trail_mesh_instance.material_override is StandardMaterial3D:
		var tm := _trail_mesh_instance.material_override as StandardMaterial3D
		tm.albedo_color = Color(1.0, 0.56, 0.18, 0.78)
		tm.emission = Color("#F97316")
		tm.emission_energy_multiplier = 2.6

	_rocket_smoke = CPUParticles3D.new()
	_rocket_smoke.emitting = false
	_rocket_smoke.local_coords = false
	_rocket_smoke.amount = 34
	_rocket_smoke.lifetime = 0.75
	_rocket_smoke.direction = Vector3(0.0, 0.15, 1.0)
	_rocket_smoke.spread = 22.0
	_rocket_smoke.initial_velocity_min = 0.8
	_rocket_smoke.initial_velocity_max = 2.4
	_rocket_smoke.gravity = Vector3(0.0, 1.4, 0.0)
	var smesh := SphereMesh.new()
	smesh.radius = 0.18
	smesh.height = 0.36
	smesh.radial_segments = 6
	smesh.rings = 3
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.75, 0.75, 0.78, 0.55)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smesh.material = smat
	_rocket_smoke.mesh = smesh
	_bullet_mesh.add_child(_rocket_smoke)

func _begin_bullet_cam_view() -> void:
	if _pending_cam_started:
		return
	_pending_cam_started = true
	if _sniper_rig:
		_sniper_rig.end_cutaway()
	if SaveManager.use_fast_bullet_cam:
		if _will_hit_target:
			if not _is_rocket:
				GameManager.set_time_scale_smooth(0.25, 0.14)
			AudioManager.start_whoosh()
			if _sniper_rig:
				_sniper_rig.whip_zoom_to_point(_predicted_hit_pos, 0.85 if _is_rocket else 0.55)
	else:
		if _bullet_cam:
			_bullet_cam.fov = 42.0
			_bullet_cam.current = true
			AudioManager.start_whoosh()

func _predict_trajectory() -> void:
	_will_hit_target = false
	_predicted_hit_pos = _start_pos + _velocity.normalized() * 180.0
	_total_expected_dist = 180.0
	var space := get_world_3d().direct_space_state
	if not space:
		return
	var sim_pos := _start_pos
	var sim_vel := _velocity
	var step_dt := 1.0 / 60.0
	for _i in range(190):
		var next_pos := sim_pos + sim_vel * step_dt
		sim_vel.y -= GRAVITY_SCALE * step_dt
		sim_vel.x += _wind_mps * WIND_FACTOR * _wind_mult * step_dt
		var query := PhysicsRayQueryParameters3D.create(sim_pos, next_pos, 0b111)
		query.collide_with_areas = true
		query.collide_with_bodies = true
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			_predicted_hit_pos = hit["position"]
			_total_expected_dist = _start_pos.distance_to(_predicted_hit_pos)
			var col: Object = hit["collider"]
			if col is Area3D and col.has_meta("target_ref"):
				_will_hit_target = true
			return
		sim_pos = next_pos

func _physics_process(delta: float) -> void:
	if not _active:
		return

	if _cam_delay_remaining > 0.0:
		_cam_delay_remaining -= delta
		if _cam_delay_remaining <= 0.0:
			_begin_bullet_cam_view()

	_flight_time += delta
	var prev_pos := global_position
	var next_pos := prev_pos + _velocity * delta
	_velocity.y -= GRAVITY_SCALE * delta
	_velocity.x += _wind_mps * WIND_FACTOR * _wind_mult * delta

	# Anti-tunneling segment raycast against Layer 1 (Env), Layer 2 (Head), Layer 3 (Body)
	var space := get_world_3d().direct_space_state
	var hit := {}
	if space:
		var query := PhysicsRayQueryParameters3D.create(prev_pos, next_pos, 0b111)
		query.collide_with_areas = true
		query.collide_with_bodies = true
		hit = space.intersect_ray(query)

	if not hit.is_empty():
		global_position = hit["position"]
		_append_trail_point(global_position)
		_handle_impact(hit)
		return

	global_position = next_pos
	_bullet_mesh.visible = global_position.distance_to(_start_pos) > 2.6
	if _rocket_smoke:
		_rocket_smoke.emitting = _bullet_mesh.visible
	if _velocity.length_squared() > 0.01:
		look_at(global_position + _velocity.normalized(), Vector3.UP)
	if not _is_rocket:
		_bullet_mesh.rotate_z(delta * 42.0)
	_append_trail_point(global_position)

	# Dramatic near-impact slow-mo for Level 5 Rocket in fast whip-zoom mode
	if _is_rocket and _will_hit_target and not _slow_mo_triggered and SaveManager.use_fast_bullet_cam:
		if global_position.distance_to(_predicted_hit_pos) < 35.0:
			_slow_mo_triggered = true
			GameManager.set_time_scale_smooth(0.32, 0.12)

	# Full 3D Bullet-Follow Camera tracking
	if _pending_cam_started and not SaveManager.use_fast_bullet_cam and _bullet_cam:
		var dist_to_impact := global_position.distance_to(_predicted_hit_pos)
		var dir := _velocity.normalized()
		var right := dir.cross(Vector3.UP).normalized()
		if dist_to_impact < 18.0 and _will_hit_target:
			# Shift to dramatic 3/4 side-angle close-up
			_bullet_cam.global_position = global_position - dir * 1.15 + right * 0.75 + Vector3.UP * 0.22
			if not _slow_mo_triggered:
				_slow_mo_triggered = true
				GameManager.set_time_scale_smooth(0.18, 0.16)
		else:
			_bullet_cam.global_position = global_position - dir * 1.65 + right * 0.35 + Vector3.UP * 0.16
		_bullet_cam.look_at(global_position + dir * 2.5, Vector3.UP)

	if _flight_time >= MAX_FLIGHT_TIME:
		_active = false
		AudioManager.stop_whoosh()
		GameManager.resolve_hit_cover_or_miss(false)
		_finish_after_hold(0.55)

func _append_trail_point(pt: Vector3) -> void:
	_trail_points.append(pt)
	if _trail_points.size() > 28:
		_trail_points.pop_front()
	_rebuild_trail_ribbon()

func _rebuild_trail_ribbon() -> void:
	_trail_imm.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	var cam_pos := cam.global_position if cam else _start_pos
	var far_pts: Array[Vector3] = []
	for pt in _trail_points:
		if pt.distance_to(cam_pos) > 2.6 and pt.distance_to(_start_pos) > 2.4:
			far_pts.append(pt)
	if far_pts.size() < 2:
		return
	_trail_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var count := far_pts.size()
	for i in range(count):
		var t := float(i) / float(count - 1)
		var width := lerpf(0.014, 0.052, t) if _is_rocket else lerpf(0.004, 0.020, t)
		var p := far_pts[i]
		# Slim supersonic vapor wake offset
		var spiral_angle := float(i) * 0.85
		var spiral := Vector3(cos(spiral_angle), sin(spiral_angle), 0.0) * (0.010 * (1.0 - t))
		_trail_imm.surface_add_vertex(p + spiral + Vector3(0.0, width, 0.0))
		_trail_imm.surface_add_vertex(p + spiral - Vector3(0.0, width, 0.0))
	_trail_imm.surface_end()

func _handle_impact(hit: Dictionary) -> void:
	_active = false
	_bullet_mesh.visible = false
	if _rocket_smoke:
		_rocket_smoke.emitting = false
	if not _pending_cam_started:
		_cam_delay_remaining = 0.0
		_begin_bullet_cam_view()
	AudioManager.stop_whoosh()

	var hit_pos: Vector3 = hit["position"]
	var hit_normal: Vector3 = hit.get("normal", Vector3.UP)
	var collider: Object = hit["collider"]
	var dist_m := _start_pos.distance_to(hit_pos)

	_spawn_impact_sparks(hit_pos, hit_normal)

	var hold_duration := 0.90
	if collider is Area3D and collider.has_meta("target_ref"):
		var target_node: Node = collider.get_meta("target_ref")
		var is_head: bool = bool(collider.get_meta("is_head", false))
		var target_kind: String = str(target_node.get("target_kind"))

		if target_kind == "civilian":
			AudioManager.play_sfx("impact_miss", -1.0)
			if target_node.has_method("trigger_hit_knockdown"):
				target_node.trigger_hit_knockdown()
			var civ_lbl: String = str(target_node.get("civilian_label"))
			if civ_lbl.is_empty() or civ_lbl == "<null>":
				civ_lbl = "a non-target NPC"
			GameManager.resolve_hit_civilian(civ_lbl)
			hold_duration = 1.05
		elif target_kind == "primary":
			if _is_rocket:
				AudioManager.play_sfx("sfx_rocket_boom", 1.0)
				_spawn_rocket_explosion(hit_pos, true)
				_shake_active_camera(0.45, 0.48)
			elif is_head:
				AudioManager.play_sfx("impact_headshot", 0.0)
			else:
				AudioManager.play_sfx("impact_hit", 0.0)
			if target_node.has_method("trigger_hit_knockdown"):
				target_node.trigger_hit_knockdown()
			if GameManager.current_mission_index == 4:
				if target_node.get_parent() and target_node.get_parent().has_method("halt_convoy"):
					target_node.get_parent().halt_convoy()
			GameManager.resolve_hit_primary(is_head, dist_m)
			AudioManager.play_sfx("victory_chord", -4.0)
			hold_duration = 1.55 if _is_rocket else (1.25 if GameManager.current_mission_index == 4 else 1.05)
		else:
			# Escort truck / bodyguard hit -> funny warning on Level 5 without stopping convoy
			if _is_rocket:
				AudioManager.play_sfx("sfx_rocket_boom", -3.0)
				_spawn_rocket_explosion(hit_pos, false)
				_shake_active_camera(0.26, 0.25)
			else:
				AudioManager.play_sfx("impact_hit", -2.0)
			if target_node.has_method("trigger_hit_knockdown"):
				target_node.trigger_hit_knockdown()
			var warn_txt := "WRONG TRUCK! BLOW UP THE CENTER ONE!" if _is_rocket else ""
			GameManager.resolve_hit_cover_or_miss(true, warn_txt)
			hold_duration = 0.95
	else:
		if _is_rocket:
			AudioManager.play_sfx("sfx_rocket_boom", -4.0)
			_spawn_rocket_explosion(hit_pos, false)
			_shake_active_camera(0.22, 0.20)
		else:
			AudioManager.play_sfx("impact_miss", -2.0)
		var is_cover: bool = (collider is Node) and (collider as Node).is_in_group("cover")
		GameManager.resolve_hit_cover_or_miss(is_cover)
		hold_duration = 0.85 if _is_rocket else 0.65

	_finish_after_hold(hold_duration)

func _spawn_rocket_explosion(pos: Vector3, massive: bool) -> void:
	var host: Node = get_tree().current_scene if get_tree().current_scene else get_parent()
	if not host:
		return

	# 1. Expanding bright fireball flash sphere
	var fireball := MeshInstance3D.new()
	var fmesh := SphereMesh.new()
	fmesh.radius = 1.0
	fmesh.height = 2.0
	fmesh.radial_segments = 10
	fmesh.rings = 5
	fireball.mesh = fmesh
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color("#FEF08A")
	fmat.emission_enabled = true
	fmat.emission = Color("#F97316")
	fmat.emission_energy_multiplier = 4.5
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fireball.material_override = fmat
	host.add_child(fireball)
	fireball.global_position = pos + Vector3(0.0, 0.8, 0.0)
	fireball.scale = Vector3.ONE * (0.8 if massive else 0.5)
	var peak_sc := 9.5 if massive else 4.2
	var ftw := fireball.create_tween()
	ftw.set_ignore_time_scale(true)
	ftw.set_parallel(true)
	ftw.tween_property(fireball, "scale", Vector3.ONE * peak_sc, 0.36).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	ftw.tween_property(fmat, "albedo_color:a", 0.0, 0.42).set_ease(Tween.EASE_IN)
	ftw.chain().tween_callback(fireball.queue_free)

	# 2. Flash light pulse
	var flash_l := OmniLight3D.new()
	flash_l.light_color = Color("#F97316")
	flash_l.light_energy = 14.0 if massive else 6.0
	flash_l.omni_range = 38.0 if massive else 18.0
	host.add_child(flash_l)
	flash_l.global_position = pos + Vector3(0.0, 2.2, 0.0)
	var ltw := flash_l.create_tween()
	ltw.set_ignore_time_scale(true)
	ltw.tween_property(flash_l, "light_energy", 0.0, 0.45)
	ltw.tween_callback(flash_l.queue_free)

	# 3. Thick dark smoke burst
	var smoke := CPUParticles3D.new()
	smoke.emitting = true
	smoke.one_shot = true
	smoke.explosiveness = 0.88
	smoke.amount = 36 if massive else 18
	smoke.lifetime = 1.45
	smoke.direction = Vector3(0.0, 1.0, 0.0)
	smoke.spread = 72.0
	smoke.initial_velocity_min = 4.5
	smoke.initial_velocity_max = 13.5 if massive else 7.5
	smoke.gravity = Vector3(0.0, 1.8, 0.0)
	var smesh := SphereMesh.new()
	smesh.radius = 1.35 if massive else 0.75
	smesh.height = 2.7 if massive else 1.5
	smesh.radial_segments = 6
	smesh.rings = 3
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.12, 0.13, 0.16, 0.82)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smesh.material = smat
	smoke.mesh = smesh
	host.add_child(smoke)
	smoke.global_position = pos + Vector3(0.0, 1.0, 0.0)
	get_tree().create_timer(2.0, true, false, true).timeout.connect(smoke.queue_free)

	# 4. Flying low-poly burning debris chunks
	var debris := CPUParticles3D.new()
	debris.emitting = true
	debris.one_shot = true
	debris.explosiveness = 0.94
	debris.amount = 28 if massive else 12
	debris.lifetime = 1.25
	debris.direction = Vector3(0.0, 1.0, 0.0)
	debris.spread = 68.0
	debris.initial_velocity_min = 9.0
	debris.initial_velocity_max = 24.0 if massive else 13.0
	debris.gravity = Vector3(0.0, -18.0, 0.0)
	var dmesh := BoxMesh.new()
	dmesh.size = Vector3(0.55, 0.38, 0.65)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color("#1E293B")
	dmat.emission_enabled = true
	dmat.emission = Color("#EA580C")
	dmat.emission_energy_multiplier = 2.2
	dmesh.material = dmat
	debris.mesh = dmesh
	host.add_child(debris)
	debris.global_position = pos + Vector3(0.0, 1.2, 0.0)
	get_tree().create_timer(1.8, true, false, true).timeout.connect(debris.queue_free)

func _shake_active_camera(duration: float, amp: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if not cam:
		return
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	var steps := 8
	for i in range(steps):
		var decay := 1.0 - (float(i) / float(steps))
		var rx := randf_range(-amp, amp) * decay
		var ry := randf_range(-amp, amp) * decay
		tw.tween_property(cam, "h_offset", rx, duration / float(steps))
		tw.parallel().tween_property(cam, "v_offset", ry, duration / float(steps))
	tw.tween_property(cam, "h_offset", 0.0, 0.04)
	tw.parallel().tween_property(cam, "v_offset", 0.0, 0.04)

func _spawn_impact_sparks(pos: Vector3, normal: Vector3) -> void:
	var burst := CPUParticles3D.new()
	burst.emitting = true
	burst.one_shot = true
	burst.explosiveness = 0.92
	burst.amount = 18
	burst.lifetime = 0.55
	burst.direction = normal
	burst.spread = 58.0
	burst.initial_velocity_min = 4.0
	burst.initial_velocity_max = 11.5
	burst.gravity = Vector3(0.0, -14.0, 0.0)
	var smesh := BoxMesh.new()
	smesh.size = Vector3(0.14, 0.14, 0.14)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color("#FEF08A")
	smat.emission_enabled = true
	smat.emission = Color("#F59E0B")
	smat.emission_energy_multiplier = 3.5
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smesh.material = smat
	burst.mesh = smesh
	var host: Node = get_tree().current_scene if get_tree().current_scene else get_parent()
	if host:
		host.add_child(burst)
		burst.global_position = pos
		get_tree().create_timer(1.2, true, false, true).timeout.connect(burst.queue_free)
	else:
		burst.queue_free()

func _finish_after_hold(real_seconds: float) -> void:
	await get_tree().create_timer(real_seconds, true, false, true).timeout
	if _bullet_cam:
		_bullet_cam.h_offset = 0.0
		_bullet_cam.v_offset = 0.0
	if _sniper_rig and _sniper_rig.scope_camera:
		_sniper_rig.scope_camera.h_offset = 0.0
		_sniper_rig.scope_camera.v_offset = 0.0
	if not is_inside_tree() or GameManager.current_state != GameManager.GameState.BULLET_CAM:
		queue_free()
		return
	GameManager.reset_time_scale()
	if _sniper_rig:
		_sniper_rig.set_camera_active(true)
	simulation_finished.emit()
	GameManager.finish_bullet_cam()
	queue_free()
