class_name ScopeOverlay
extends Control

## Custom 2D Tactical Sniper Scope HUD (720x1080 portrait):
## - Matte-black sculpted scope housing bezel + top turret + tick marks
## - Standard mode: black mil-dot stadia, red center cross, amber wind chevron,
##   cyan rangefinder + elevation curve graphic, golden bottom stability arc
## - Level 3: rain droplets clinging to outer scope bezel rim
## - Level 4 FLIR Thermal mode: THERMAL FLIR header, glowing cyan crosshairs &
##   corner/center auto-lock brackets, right -500..300 temperature bar, cyan arc

var scope_alpha: float = 0.0
var stability: float = 0.0
var in_sweet_spot: bool = false
var is_fatigued: bool = false
var is_holding: bool = false
var is_thermal: bool = false
var has_rain_droplets: bool = false
var wind_mps: float = 0.0
var dist_m: float = 140.0
var muzzle_vel: float = 320.0
var wind_mult: float = 1.0
var current_fov: float = 55.0
var hit_marker_timer: float = 0.0
var hit_marker_headshot: bool = false
var _pulse_clock: float = 0.0
var draw_scope_hud: bool = true

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func update_state(
	p_holding: bool,
	p_hold_time: float,
	p_stability: float,
	p_sweet: bool,
	fov: float,
	p_wind_mps: float,
	p_dist_m: float = 140.0,
	p_muzzle_vel: float = 320.0,
	p_wind_mult: float = 1.0,
	p_thermal: bool = false,
	p_rain: bool = false
) -> void:
	is_holding = p_holding
	stability = p_stability
	in_sweet_spot = p_sweet
	is_fatigued = p_holding and p_hold_time > 2.8
	current_fov = fov
	wind_mps = p_wind_mps
	dist_m = p_dist_m
	muzzle_vel = p_muzzle_vel
	wind_mult = p_wind_mult
	is_thermal = p_thermal
	has_rain_droplets = p_rain
	scope_alpha = clampf((48.0 - fov) / 26.0, 0.0, 1.0)
	queue_redraw()

func trigger_hit_marker(is_headshot: bool) -> void:
	hit_marker_timer = 0.55
	hit_marker_headshot = is_headshot
	queue_redraw()

func _process(delta: float) -> void:
	_pulse_clock += delta
	var dirty := false
	if hit_marker_timer > 0.0:
		hit_marker_timer = maxf(0.0, hit_marker_timer - delta)
		dirty = true
	if (in_sweet_spot or is_thermal) and draw_scope_hud and scope_alpha >= 0.05:
		dirty = true
	if dirty:
		queue_redraw()

func _draw() -> void:
	var sz := size if (size.x > 1.0 and size.y > 1.0) else get_viewport_rect().size
	var center := sz * 0.5
	var radius := minf(sz.x, sz.y) * 0.41

	if draw_scope_hud:
		if scope_alpha < 0.05:
			_draw_overwatch_reticle(center)
		else:
			_draw_scope_housing(sz, center, radius)
			if is_thermal:
				_draw_thermal_optics(sz, center, radius)
			else:
				_draw_standard_optics(sz, center, radius)
			if has_rain_droplets:
				_draw_bezel_droplets(center, radius)

	# Hit-marker X punch (visible in AIMING or BULLET_CAM)
	if hit_marker_timer > 0.0:
		var t_hm := clampf(hit_marker_timer / 0.55, 0.0, 1.0)
		var hm_col := Color("#FBBF24") if hit_marker_headshot else Color("#34D399")
		hm_col.a = t_hm
		var inner := lerpf(16.0, 9.0, t_hm)
		var outer := lerpf(36.0, 24.0, t_hm)
		var w := 4.5 if hit_marker_headshot else 3.2
		for sx_v in [-1.0, 1.0]:
			var sx: float = float(sx_v)
			for sy_v in [-1.0, 1.0]:
				var sy: float = float(sy_v)
				var dir := Vector2(sx, sy)
				draw_line(center + dir * inner, center + dir * outer, hm_col, w)

func _draw_overwatch_reticle(center: Vector2) -> void:
	var ov_bg := Color(0.05, 0.09, 0.16, 0.55)
	var ov_col := Color(0.98, 0.98, 0.98, 0.82)
	draw_arc(center, 22.0, 0.0, TAU, 32, ov_bg, 4.0, true)
	draw_arc(center, 22.0, 0.0, TAU, 32, ov_col, 2.0, true)
	var segs := [
		[Vector2(-34, 0), Vector2(-12, 0)],
		[Vector2(12, 0), Vector2(34, 0)],
		[Vector2(0, -34), Vector2(0, -12)],
		[Vector2(0, 12), Vector2(0, 34)],
	]
	for p in segs:
		draw_line(center + p[0], center + p[1], ov_bg, 4.0)
		draw_line(center + p[0], center + p[1], ov_col, 2.0)
	draw_circle(center, 3.2, Color("#38BDF8") if is_thermal else Color("#F59E0B"))

func _draw_scope_housing(sz: Vector2, center: Vector2, radius: float) -> void:
	# Outer darkened surround + sculpted matte-black scope barrel housing
	var mask_col := Color(0.02, 0.03, 0.05, 0.92 * scope_alpha)
	var outer_r := maxf(sz.x, sz.y) * 0.95
	var segs := 56
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var pts := PackedVector2Array([
			center + Vector2(cos(a0), sin(a0)) * radius,
			center + Vector2(cos(a1), sin(a1)) * radius,
			center + Vector2(cos(a1), sin(a1)) * outer_r,
			center + Vector2(cos(a0), sin(a0)) * outer_r,
		])
		draw_colored_polygon(pts, mask_col)

	# Upper elevation turret silhouette & lower picatinny rail clamp
	var turret_top := Color(0.11, 0.14, 0.20, 0.98 * scope_alpha)
	var turret_bot := Color(0.03, 0.04, 0.07, 0.98 * scope_alpha)
	var turret_hi := Color(0.32, 0.40, 0.52, 0.48 * scope_alpha)
	var turret_rect := Rect2(center.x - 90.0, center.y - radius - 68.0, 180.0, 36.0)
	TacticalUI._draw_grad_rect(self, turret_rect, turret_top, turret_bot)
	draw_rect(turret_rect, turret_hi, false, 1.5)
	draw_line(turret_rect.position + Vector2(2.0, 2.0), turret_rect.position + Vector2(turret_rect.size.x - 2.0, 2.0), Color(0.75, 0.85, 0.96, 0.22 * scope_alpha), 1.6)
	for kx in range(-76, 80, 11):
		draw_line(
			Vector2(center.x + float(kx), turret_rect.position.y + 5.0),
			Vector2(center.x + float(kx), turret_rect.position.y + 22.0),
			Color(0.24, 0.30, 0.40, 0.60 * scope_alpha),
			2.2
		)

	# Lower rail clamp silhouette subtly anchoring scope housing
	var rail_r := Rect2(center.x - 56.0, center.y + radius + 38.0, 112.0, 28.0)
	TacticalUI._draw_grad_rect(self, rail_r, Color(0.08, 0.10, 0.15, 0.92 * scope_alpha), Color(0.02, 0.03, 0.05, 0.96 * scope_alpha))
	for rx in range(-42, 48, 12):
		draw_line(Vector2(center.x + float(rx), rail_r.position.y + 6.0), Vector2(center.x + float(rx), rail_r.position.y + 20.0), Color(0.22, 0.28, 0.38, 0.40 * scope_alpha), 2.0)

	# Soft inward lens glass depth vignette (14 fine overlapping rings for zero banding)
	for v_idx in range(14):
		var t := float(v_idx) / 13.0
		var vr := radius - 1.5 - t * 28.0
		var va := pow(1.0 - t, 2.0) * 0.22 * scope_alpha
		draw_arc(center, vr, 0.0, TAU, 72, Color(0.01, 0.02, 0.04, va), 4.5, true)

	# Heavy matte-black scope housing band + brushed metal rim bevels
	draw_arc(center, radius + 24.0, 0.0, TAU, 72, Color(0.035, 0.048, 0.075, 0.98 * scope_alpha), 48.0, true)
	draw_arc(center, radius + 36.0, 0.0, TAU, 72, Color(0.08, 0.11, 0.16, 0.65 * scope_alpha), 4.0, true)
	draw_arc(center, radius + 47.0, 0.0, TAU, 72, Color(0.24, 0.31, 0.42, 0.55 * scope_alpha), 2.5, true)
	draw_arc(center, radius + 3.5, 0.0, TAU, 72, Color(0.11, 0.15, 0.21, 0.96 * scope_alpha), 7.0, true)
	draw_arc(center, radius - 1.5, 0.0, TAU, 72, Color(0.55, 0.68, 0.85, 0.26 * scope_alpha), 1.6, true)

	# Outer bezel tick marks
	for t_idx in range(36):
		var ang := (float(t_idx) / 36.0) * TAU
		var is_major := (t_idx % 3) == 0
		var r_in := radius + 6.0
		var r_out := radius + (18.0 if is_major else 12.0)
		var dir_v := Vector2(cos(ang), sin(ang))
		var t_col := Color(0.55, 0.66, 0.80, (0.42 if is_major else 0.22) * scope_alpha)
		draw_line(center + dir_v * r_in, center + dir_v * r_out, t_col, 1.8 if is_major else 1.0)

func _draw_standard_optics(sz: Vector2, center: Vector2, radius: float) -> void:
	# Outer thick black stadia posts + crisp thin inner hairlines + red center cross
	var post_col := Color(0.02, 0.03, 0.05, 0.96 * scope_alpha)
	var hair_col := Color(0.03, 0.04, 0.07, 0.94 * scope_alpha)
	var post_in := radius * 0.44
	for dir_v in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(center + dir_v * radius, center + dir_v * post_in, post_col, 5.5)
		draw_line(center + dir_v * post_in, center + dir_v * 10.0, hair_col, 1.5)

	# Mil-dot ticks along horizontal & vertical hairlines
	var mil_px := 28.0
	for m in range(1, 7):
		var d := float(m) * mil_px
		if d < post_in - 6.0:
			var tlen := 7.0 if (m % 2 == 0) else 4.5
			draw_line(center + Vector2(d, -tlen), center + Vector2(d, tlen), hair_col, 1.4)
			draw_line(center + Vector2(-d, -tlen), center + Vector2(-d, tlen), hair_col, 1.4)
			draw_line(center + Vector2(-tlen, d), center + Vector2(tlen, d), hair_col, 1.4)
			draw_line(center + Vector2(-tlen, -d), center + Vector2(tlen, -d), hair_col, 1.4)

	# Crisp red center precision cross (+)
	var red_col := Color(0.95, 0.18, 0.18, 0.98 * scope_alpha)
	draw_line(center + Vector2(-9.0, 0.0), center + Vector2(9.0, 0.0), red_col, 2.2)
	draw_line(center + Vector2(0.0, -9.0), center + Vector2(0.0, 9.0), red_col, 2.2)

	# Glowing amber directional wind-compensation chevron (> or <)
	if absf(wind_mps) > 0.5:
		var wind_px := _calc_wind_px(sz, radius)
		var wpos := center + Vector2(-wind_px, 0.0)
		var wdir := 1.0 if wind_px <= 0.0 else -1.0
		var glow_col := Color(0.98, 0.58, 0.12, 0.38 * scope_alpha)
		var chev_col := Color(1.0, 0.86, 0.28, 0.98 * scope_alpha)
		var pts := PackedVector2Array([
			wpos + Vector2(-10.0 * wdir, -13.0),
			wpos + Vector2(6.0 * wdir, 0.0),
			wpos + Vector2(-10.0 * wdir, 13.0),
		])
		draw_polyline(pts, glow_col, 7.5, true)
		draw_polyline(pts, chev_col, 3.2, true)

	# Cyan rangefinder pill + miniature elevation curve graphic (lower-left lens quadrant)
	var font := ThemeDB.fallback_font
	if font:
		var max_mag := 12.0 if dist_m >= 300.0 else 8.0
		var mag := lerpf(1.0, max_mag, clampf((55.0 - current_fov) / (55.0 - 18.0), 0.0, 1.0))
		var rf_text := "%dm • %.1fx" % [roundi(dist_m), mag]
		var pill_origin := center + Vector2(-radius * 0.72, radius * 0.18)
		var pill_rect := Rect2(pill_origin, Vector2(132.0, 26.0))
		draw_rect(pill_rect, Color(0.04, 0.14, 0.22, 0.72 * scope_alpha), true)
		draw_rect(pill_rect, Color(0.22, 0.74, 0.97, 0.78 * scope_alpha), false, 1.2)
		draw_string(font, pill_origin + Vector2(10.0, 18.0), rf_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.68, 0.93, 1.0, 0.98 * scope_alpha))

		# Ballistic elevation curve diagram beneath rangefinder (12px clear below pill)
		var base_pt := pill_origin + Vector2(4.0, 74.0)
		var curve_col := Color(0.05, 0.08, 0.12, 0.85 * scope_alpha)
		draw_line(base_pt, base_pt + Vector2(118.0, 0.0), curve_col, 1.5)
		var curve_pts := PackedVector2Array([
			base_pt + Vector2(0.0, 0.0),
			base_pt + Vector2(36.0, -2.0),
			base_pt + Vector2(72.0, -8.0),
			base_pt + Vector2(104.0, -20.0),
			base_pt + Vector2(124.0, -34.0),
		])
		draw_polyline(curve_pts, curve_col, 1.8, true)
		var labels := ["0", "1", "3", "4", "5"] if dist_m < 300.0 else ["10", "8", "6", "4", "2"]
		for li in range(5):
			var lx := base_pt.x + float(li) * 29.0
			var ly := curve_pts[li].y
			draw_line(Vector2(lx, ly - 3.0), Vector2(lx, ly + 3.0), curve_col, 1.3)
			draw_string(font, Vector2(lx - 4.0, ly - 8.0), labels[li], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, curve_col)

	# Glowing golden semicircular stability arc embedded into bottom bezel rim
	_draw_bottom_stability_arc(center, radius, false)

func _draw_thermal_optics(sz: Vector2, center: Vector2, radius: float) -> void:
	var font := ThemeDB.fallback_font
	var cyan_core := Color(0.75, 0.95, 1.0, 0.98 * scope_alpha)
	var cyan_glow := Color(0.22, 0.74, 0.97, 0.45 * scope_alpha)

	# Upper bezel label: THERMAL FLIR • 240m
	if font:
		var hdr := "THERMAL FLIR • %dm" % roundi(dist_m)
		var hsz := font.get_string_size(hdr, HORIZONTAL_ALIGNMENT_CENTER, -1, 18)
		draw_string(font, center + Vector2(-hsz.x * 0.5, -radius - 12.0), hdr, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, cyan_core)

	# Upper lens curved degree arc ticks
	for ti in range(15):
		var a := lerpf(-PI * 0.76, -PI * 0.24, float(ti) / 14.0)
		var dir_v := Vector2(cos(a), sin(a))
		var major := (ti % 3) == 0
		draw_line(center + dir_v * (radius - 26.0), center + dir_v * (radius - (12.0 if major else 18.0)), cyan_core, 2.2 if major else 1.4)

	# 4 corner outer lock brackets
	var corner_off := radius * 0.56
	for sx_v in [-1.0, 1.0]:
		var sx: float = float(sx_v)
		for sy_v in [-1.0, 1.0]:
			var sy: float = float(sy_v)
			var cp := center + Vector2(sx * corner_off, sy * corner_off)
			draw_line(cp, cp + Vector2(-sx * 24.0, 0.0), cyan_core, 2.4)
			draw_line(cp, cp + Vector2(0.0, -sy * 24.0), cyan_core, 2.4)

	# Center auto-lock brackets pulsing into sweet spot
	var lock_r := lerpf(44.0, 26.0, clampf(stability, 0.0, 1.0))
	var lock_col := Color("#FBBF24") if in_sweet_spot else cyan_core
	lock_col.a = (0.85 + 0.15 * sin(_pulse_clock * 10.0)) * scope_alpha
	for sx_v in [-1.0, 1.0]:
		var sx: float = float(sx_v)
		for sy_v in [-1.0, 1.0]:
			var sy: float = float(sy_v)
			var lp := center + Vector2(sx * lock_r, sy * lock_r)
			draw_line(lp, lp + Vector2(-sx * 11.0, 0.0), lock_col, 2.2)
			draw_line(lp, lp + Vector2(0.0, -sy * 11.0), lock_col, 2.2)

	# Glowing ice-cyan digital crosshairs + mil ticks
	for dir_v in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(center + dir_v * (radius - 16.0), center + dir_v * 14.0, cyan_glow, 5.0)
		draw_line(center + dir_v * (radius - 16.0), center + dir_v * 14.0, cyan_core, 2.0)
	for m in range(1, 7):
		var d := float(m) * 26.0
		if d < radius - 26.0:
			var tl := 7.0 if (m % 2 == 0) else 4.5
			draw_line(center + Vector2(d, -tl), center + Vector2(d, tl), cyan_core, 1.6)
			draw_line(center + Vector2(-d, -tl), center + Vector2(-d, tl), cyan_core, 1.6)
			draw_line(center + Vector2(-tl, d), center + Vector2(tl, d), cyan_core, 1.6)
			draw_line(center + Vector2(-tl, -d), center + Vector2(tl, -d), cyan_core, 1.6)

	# Wind chevron if active
	if absf(wind_mps) > 0.5:
		var wind_px := _calc_wind_px(sz, radius)
		var wpos := center + Vector2(-wind_px, 0.0)
		var wdir := 1.0 if wind_px <= 0.0 else -1.0
		var w_pts := PackedVector2Array([
			wpos + Vector2(-8.0 * wdir, -10.0),
			wpos + Vector2(5.0 * wdir, 0.0),
			wpos + Vector2(-8.0 * wdir, 10.0),
		])
		draw_polyline(w_pts, Color(1.0, 0.82, 0.25, 0.95 * scope_alpha), 2.6, true)

	# Right-side vertical temperature scale bar (-500 to 300) with smooth thermal gradient & arrow
	var bar_x := minf(sz.x - 24.0, center.x + radius + 16.0)
	var bar_top := center.y - 95.0
	var bar_h := 190.0
	var bar_rect := Rect2(bar_x, bar_top, 10.0, bar_h)
	draw_rect(bar_rect, Color(0.04, 0.08, 0.16, 0.88 * scope_alpha), true)
	TacticalUI._draw_grad_rect(self, Rect2(bar_x + 1.5, bar_top + bar_h * 0.42, 7.0, bar_h * 0.30), Color(1.0, 0.92, 0.35, 0.96 * scope_alpha), Color(0.98, 0.48, 0.16, 0.92 * scope_alpha))
	TacticalUI._draw_grad_rect(self, Rect2(bar_x + 1.5, bar_top + bar_h * 0.72, 7.0, bar_h * 0.26), Color(0.98, 0.48, 0.16, 0.92 * scope_alpha), Color(0.55, 0.22, 0.45, 0.88 * scope_alpha))
	draw_rect(bar_rect, cyan_core, false, 1.4)
	# Live temperature marker triangle next to scale bar
	var ptr_y := bar_top + bar_h * (0.44 - clampf(stability, 0.0, 1.0) * 0.12)
	draw_colored_polygon(PackedVector2Array([
		Vector2(bar_x + 14.0, ptr_y), Vector2(bar_x + 21.0, ptr_y - 5.0), Vector2(bar_x + 21.0, ptr_y + 5.0)
	]), Color(0.88, 0.96, 1.0, 0.92 * scope_alpha))
	if font:
		draw_string(font, Vector2(bar_x - 36.0, bar_top + 10.0), "300", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cyan_core)
		draw_string(font, Vector2(bar_x - 42.0, bar_top + bar_h), "-500", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cyan_core)
		draw_string(font, Vector2(bar_x - 2.0, bar_top - 8.0), "1P", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, cyan_core)
		draw_string(font, Vector2(bar_x + 1.0, bar_top + bar_h + 15.0), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, cyan_core)

	# Bottom bezel cyan stability arc
	_draw_bottom_stability_arc(center, radius, true)

func _draw_bottom_stability_arc(center: Vector2, radius: float, thermal_style: bool) -> void:
	var gauge_r := radius + 22.0
	var start_a := PI * 0.22
	var end_a := PI * 0.78
	var fill_a := lerpf(end_a, start_a, clampf(stability, 0.0, 1.0))

	if thermal_style:
		draw_arc(center, gauge_r, start_a, end_a, 32, Color(0.45, 0.85, 1.0, 0.35 * scope_alpha), 10.0, true)
		var tcol := Color("#FBBF24") if in_sweet_spot else (Color("#EF4444") if is_fatigued else Color("#7DD3FC"))
		tcol.a = 0.96 * scope_alpha
		draw_arc(center, gauge_r, fill_a, end_a, 32, tcol, 5.5, true)
	else:
		draw_arc(center, gauge_r, start_a, end_a, 32, Color(0.14, 0.17, 0.24, 0.85 * scope_alpha), 9.0, true)
		var gcol := Color("#FBBF24") if in_sweet_spot else (Color("#EF4444") if is_fatigued else Color("#FDE68A"))
		var glow := Color(gcol.r, gcol.g, gcol.b, 0.35 * scope_alpha)
		gcol.a = 0.96 * scope_alpha
		draw_arc(center, gauge_r, fill_a, end_a, 32, glow, 13.0, true)
		draw_arc(center, gauge_r, fill_a, end_a, 32, gcol, 7.0, true)

func _draw_bezel_droplets(center: Vector2, radius: float) -> void:
	var drop_angles: Array[float] = [-2.55, -2.10, -1.72, -1.28, -0.78, -0.35, 0.42, 0.95, 2.25, 2.68]
	for idx in range(drop_angles.size()):
		var ang: float = drop_angles[idx]
		var r_off := radius + (18.0 if idx % 2 == 0 else 28.0)
		var p := center + Vector2(cos(ang), sin(ang)) * r_off
		var drop_r := 5.5 + float(idx % 3) * 1.8
		draw_circle(p, drop_r, Color(0.55, 0.72, 0.86, 0.42 * scope_alpha))
		draw_circle(p + Vector2(-drop_r * 0.28, -drop_r * 0.28), drop_r * 0.34, Color(0.88, 0.96, 1.0, 0.72 * scope_alpha))

func _calc_wind_px(sz: Vector2, radius: float) -> float:
	var flight_t: float = dist_m / maxf(1.0, muzzle_vel)
	var drift_x: float = 0.5 * wind_mps * 0.55 * wind_mult * flight_t * flight_t
	var focal_px: float = (sz.y * 0.5) / maxf(0.01, tan(deg_to_rad(current_fov * 0.5)))
	return clampf((drift_x / maxf(1.0, dist_m)) * focal_px, -radius + 28.0, radius - 28.0)
