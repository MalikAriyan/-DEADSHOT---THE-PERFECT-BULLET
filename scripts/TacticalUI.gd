class_name TacticalUI
extends RefCounted

## Custom-drawn tactical UI primitives & animated HUD widgets for DEADSHOT (720x1080).
## Designed for WebGL2 GL Compatibility with GPU vertex-gradient shading,
## glassmorphism rims, 3D faceted stars, and metallic specular highlights.

static func make_chamfer_poly(r: Rect2, cut_tl: float, cut_tr: float, cut_br: float, cut_bl: float) -> PackedVector2Array:
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.position.x + r.size.x
	var y1 := r.position.y + r.size.y
	var pts := PackedVector2Array()
	if cut_tl > 0.0:
		pts.append(Vector2(x0 + cut_tl, y0))
	else:
		pts.append(Vector2(x0, y0))
	if cut_tr > 0.0:
		pts.append(Vector2(x1 - cut_tr, y0))
		pts.append(Vector2(x1, y0 + cut_tr))
	else:
		pts.append(Vector2(x1, y0))
	if cut_br > 0.0:
		pts.append(Vector2(x1, y1 - cut_br))
		pts.append(Vector2(x1 - cut_br, y1))
	else:
		pts.append(Vector2(x1, y1))
	if cut_bl > 0.0:
		pts.append(Vector2(x0 + cut_bl, y1))
		pts.append(Vector2(x0, y1 - cut_bl))
	else:
		pts.append(Vector2(x0, y1))
	if cut_tl > 0.0:
		pts.append(Vector2(x0, y0 + cut_tl))
	return pts

static func draw_chamfer_box(
	canvas: CanvasItem,
	rect: Rect2,
	fill: Color,
	border: Color,
	border_w: float,
	cut_tl: float,
	cut_tr: float,
	cut_br: float,
	cut_bl: float
) -> void:
	if rect.size.x <= 2.0 or rect.size.y <= 2.0:
		return
	var poly := make_chamfer_poly(rect, cut_tl, cut_tr, cut_br, cut_bl)
	canvas.draw_colored_polygon(poly, fill)
	var closed := PackedVector2Array(poly)
	closed.append(poly[0])
	canvas.draw_polyline(closed, border, border_w, true)

static func draw_chamfer_gradient_box(
	canvas: CanvasItem,
	rect: Rect2,
	top_col: Color,
	bot_col: Color,
	border: Color,
	border_w: float,
	cut_tl: float,
	cut_tr: float,
	cut_br: float,
	cut_bl: float,
	glow_col: Color = Color(0, 0, 0, 0),
	glow_pad: float = 5.0
) -> void:
	if rect.size.x <= 2.0 or rect.size.y <= 2.0:
		return
	if glow_col.a > 0.01:
		for g_step in [1.0, 0.55]:
			var g_rect := rect.grow(glow_pad * g_step)
			var g_poly := make_chamfer_poly(g_rect, cut_tl + 2.0, cut_tr + 2.0, cut_br + 2.0, cut_bl + 2.0)
			canvas.draw_colored_polygon(g_poly, Color(glow_col.r, glow_col.g, glow_col.b, glow_col.a * (0.45 if g_step > 0.7 else 0.75)))

	var poly := make_chamfer_poly(rect, cut_tl, cut_tr, cut_br, cut_bl)
	var vcols := PackedColorArray()
	var h := maxf(1.0, rect.size.y)
	for pt in poly:
		var t := clampf((pt.y - rect.position.y) / h, 0.0, 1.0)
		vcols.append(top_col.lerp(bot_col, t))
	canvas.draw_polygon(poly, vcols)

	# Subtle top specular edge highlight
	var x_l := rect.position.x + maxf(4.0, cut_tl + 3.0)
	var x_r := rect.position.x + rect.size.x - maxf(4.0, cut_tr + 3.0)
	if x_r > x_l:
		canvas.draw_line(Vector2(x_l, rect.position.y + 1.8), Vector2(x_r, rect.position.y + 1.8), Color(1.0, 1.0, 1.0, 0.20), 1.4)

	var closed := PackedVector2Array(poly)
	closed.append(poly[0])
	canvas.draw_polyline(closed, border, border_w, true)

static func draw_corner_brackets(canvas: CanvasItem, rect: Rect2, col: Color, arm: float = 16.0, width: float = 2.5) -> void:
	var x0 := rect.position.x
	var y0 := rect.position.y
	var x1 := rect.position.x + rect.size.x
	var y1 := rect.position.y + rect.size.y
	canvas.draw_line(Vector2(x0, y0 + arm), Vector2(x0, y0), col, width)
	canvas.draw_line(Vector2(x0, y0), Vector2(x0 + arm, y0), col, width)
	canvas.draw_line(Vector2(x1 - arm, y0), Vector2(x1, y0), col, width)
	canvas.draw_line(Vector2(x1, y0), Vector2(x1, y0 + arm), col, width)
	canvas.draw_line(Vector2(x1, y1 - arm), Vector2(x1, y1), col, width)
	canvas.draw_line(Vector2(x1, y1), Vector2(x1 - arm, y1), col, width)
	canvas.draw_line(Vector2(x0 + arm, y1), Vector2(x0, y1), col, width)
	canvas.draw_line(Vector2(x0, y1), Vector2(x0, y1 - arm), col, width)

static func draw_lock_icon(canvas: CanvasItem, center: Vector2, sz: float, col: Color) -> void:
	var bw := sz * 0.74
	var bh := sz * 0.56
	var body := Rect2(center.x - bw * 0.5, center.y - bh * 0.15, bw, bh)
	canvas.draw_rect(body, col.darkened(0.25), true)
	canvas.draw_rect(Rect2(body.position, Vector2(bw, bh * 0.45)), col, true)
	canvas.draw_arc(Vector2(center.x, center.y - bh * 0.15), bw * 0.30, PI, TAU, 16, col, maxf(2.2, sz * 0.12), true)
	canvas.draw_circle(Vector2(center.x, center.y + bh * 0.16), maxf(1.8, sz * 0.09), Color("#0B1324"))

static func draw_star_shape(canvas: CanvasItem, center: Vector2, outer_r: float, inner_r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var a := -PI * 0.5 + float(i) * (TAU / 10.0)
		var r := outer_r if (i % 2) == 0 else inner_r
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	canvas.draw_colored_polygon(pts, col)

static func draw_star_3d(canvas: CanvasItem, center: Vector2, outer_r: float, lit: bool, glow_pulse: float = 0.0) -> void:
	var inner_r := outer_r * 0.44
	if lit:
		# Soft radial golden aura + subtle rays
		canvas.draw_circle(center, outer_r * (1.28 + 0.08 * glow_pulse), Color(0.98, 0.75, 0.14, 0.14))
		canvas.draw_circle(center, outer_r * 0.92, Color(1.0, 0.88, 0.35, 0.20))
		for ray_i in range(4):
			var ra := float(ray_i) * (PI * 0.25)
			var rlen := outer_r * (1.35 if (ray_i % 2 == 0) else 0.95)
			var rv := Vector2(cos(ra), sin(ra)) * rlen
			canvas.draw_line(center - rv, center + rv, Color(1.0, 0.95, 0.72, 0.28), 2.0)

	var verts: Array[Vector2] = []
	for i in range(10):
		var a := -PI * 0.5 + float(i) * (TAU / 10.0)
		var r := outer_r if (i % 2) == 0 else inner_r
		verts.append(center + Vector2(cos(a), sin(a)) * r)

	# 10 faceted triangles meeting at center for crisp 3D bevel look
	for i in range(10):
		var p1: Vector2 = verts[i]
		var p2: Vector2 = verts[(i + 1) % 10]
		var face_col: Color
		if lit:
			var is_light_face := (i % 2 == 0)
			if i == 0 or i == 1 or i == 8 or i == 9:
				face_col = Color("#FEF9C3") if is_light_face else Color("#FBBF24")
			else:
				face_col = Color("#FBBF24") if is_light_face else Color("#B45309")
		else:
			face_col = Color("#334155") if (i % 2 == 0) else Color("#1E293B")
		canvas.draw_colored_polygon(PackedVector2Array([center, p1, p2]), face_col)

	var outline := PackedVector2Array(verts)
	outline.append(verts[0])
	canvas.draw_polyline(outline, Color("#FEF08A") if lit else Color("#475569"), 1.6, true)

static func draw_brass_cartridge(canvas: CanvasItem, center: Vector2, h: float, live: bool, tilt_deg: float = -8.0) -> void:
	var rot := deg_to_rad(tilt_deg)
	var cos_a := cos(rot)
	var sin_a := sin(rot)
	var xform := func(lx: float, ly: float) -> Vector2:
		return center + Vector2(lx * cos_a - ly * sin_a, lx * sin_a + ly * cos_a)

	var w := h * 0.28
	var y_bot := h * 0.48
	var y_neck := -h * 0.14
	var y_tip := -h * 0.50

	var body_poly := PackedVector2Array([
		xform.call(-w, y_bot),
		xform.call(w, y_bot),
		xform.call(w, y_neck),
		xform.call(w * 0.72, y_neck - h * 0.08),
		xform.call(-w * 0.72, y_neck - h * 0.08),
		xform.call(-w, y_neck),
	])
	var tip_poly := PackedVector2Array([
		xform.call(-w * 0.70, y_neck - h * 0.08),
		xform.call(w * 0.70, y_neck - h * 0.08),
		xform.call(w * 0.40, y_tip + h * 0.14),
		xform.call(0.0, y_tip),
		xform.call(-w * 0.40, y_tip + h * 0.14),
	])

	if live:
		# Soft warm golden drop glow behind live round
		canvas.draw_circle(center, h * 0.36, Color(0.98, 0.75, 0.14, 0.16))
		var body_cols := PackedColorArray([
			Color("#92400E"), Color("#B45309"), Color("#D97706"),
			Color("#FBBF24"), Color("#FDE68A"), Color("#D97706"),
		])
		canvas.draw_polygon(body_poly, body_cols)
		# Specular brass reflection stripe down left-center
		var spec_poly := PackedVector2Array([
			xform.call(-w * 0.48, y_bot - 1.5),
			xform.call(-w * 0.05, y_bot - 1.5),
			xform.call(-w * 0.05, y_neck),
			xform.call(-w * 0.48, y_neck),
		])
		canvas.draw_colored_polygon(spec_poly, Color(1.0, 0.98, 0.82, 0.85))
		# Rim base
		canvas.draw_line(xform.call(-w * 1.12, y_bot + 1.0), xform.call(w * 1.12, y_bot + 1.0), Color("#FDE68A"), 2.4)
		# Copper-gold ogive tip
		var tip_cols := PackedColorArray([
			Color("#B45309"), Color("#D97706"), Color("#F59E0B"), Color("#FEF08A"), Color("#F59E0B"),
		])
		canvas.draw_polygon(tip_poly, tip_cols)
	else:
		var spent_fill := Color(0.18, 0.24, 0.34, 0.42)
		var spent_rim := Color(0.45, 0.55, 0.68, 0.55)
		canvas.draw_colored_polygon(body_poly, spent_fill)
		canvas.draw_colored_polygon(tip_poly, spent_fill)
		var outline := PackedVector2Array(body_poly)
		outline.append(body_poly[0])
		canvas.draw_polyline(outline, spent_rim, 1.1, true)

static func _draw_grad_rect(canvas: CanvasItem, rect: Rect2, top_c: Color, bot_c: Color) -> void:
	var pts := PackedVector2Array([
		rect.position,
		Vector2(rect.position.x + rect.size.x, rect.position.y),
		rect.position + rect.size,
		Vector2(rect.position.x, rect.position.y + rect.size.y),
	])
	canvas.draw_polygon(pts, PackedColorArray([top_c, top_c, bot_c, bot_c]))

static func draw_biome_thumb(canvas: CanvasItem, rect: Rect2, mission_idx: int) -> void:
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	match mission_idx:
		0: # Alpine Peaks + Mist
			_draw_grad_rect(canvas, rect, Color("#0C4A6E"), Color("#7DD3FC"))
			canvas.draw_circle(Vector2(x + w * 0.78, y + h * 0.24), w * 0.14, Color(0.99, 0.96, 0.85, 0.24))
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(x, y + h * 0.80), Vector2(x + w * 0.32, y + h * 0.28), Vector2(x + w * 0.68, y + h * 0.80)
			]), Color("#334155"))
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(x + w * 0.38, y + h * 0.80), Vector2(x + w * 0.72, y + h * 0.20), Vector2(x + w, y + h * 0.80)
			]), Color("#475569"))
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(x + w * 0.60, y + h * 0.42), Vector2(x + w * 0.72, y + h * 0.20), Vector2(x + w * 0.84, y + h * 0.42)
			]), Color("#F8FAFC"))
			_draw_grad_rect(canvas, Rect2(x, y + h * 0.68, w, h * 0.32), Color(0.88, 0.94, 0.98, 0.72), Color("#64748B"))
		1: # Desert Canyon + Satellite Outpost
			_draw_grad_rect(canvas, rect, Color("#7C2D12"), Color("#F59E0B"))
			canvas.draw_circle(Vector2(x + w * 0.76, y + h * 0.26), w * 0.16, Color(1.0, 0.93, 0.68, 0.35))
			canvas.draw_circle(Vector2(x + w * 0.76, y + h * 0.26), w * 0.08, Color("#FEF3C7"))
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(x, y + h * 0.66), Vector2(x + w * 0.14, y + h * 0.32), Vector2(x + w * 0.42, y + h * 0.34), Vector2(x + w * 0.56, y + h * 0.66)
			]), Color("#78350F"))
			_draw_grad_rect(canvas, Rect2(x, y + h * 0.64, w, h * 0.36), Color("#B45309"), Color("#451A03"))
			# Tiny outpost crate & red tie accent
			canvas.draw_rect(Rect2(x + w * 0.62, y + h * 0.56, w * 0.14, h * 0.14), Color("#475569"), true)
			canvas.draw_line(Vector2(x + w * 0.28, y + h * 0.52), Vector2(x + w * 0.28, y + h * 0.68), Color("#EF4444"), 2.4)
		2: # Misty Pine Forest
			_draw_grad_rect(canvas, rect, Color("#0F172A"), Color("#475569"))
			_draw_grad_rect(canvas, Rect2(x, y + h * 0.45, w, h * 0.35), Color(0.65, 0.76, 0.86, 0.05), Color(0.65, 0.76, 0.86, 0.34))
			_draw_grad_rect(canvas, Rect2(x, y + h * 0.72, w, h * 0.28), Color("#14532D"), Color("#052E16"))
			for ti in range(4):
				var tx := x + w * (0.16 + float(ti) * 0.22)
				var th := h * (0.48 if ti % 2 == 0 else 0.56)
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(tx - w * 0.12, y + h * 0.82), Vector2(tx, y + h * 0.82 - th), Vector2(tx + w * 0.12, y + h * 0.82)
				]), Color("#0F291E") if ti % 2 == 0 else Color("#163D2E"))
			canvas.draw_circle(Vector2(x + w * 0.58, y + h * 0.52), 3.2, Color("#EF4444"))
		3: # Night Substation FLIR Thermal
			_draw_grad_rect(canvas, rect, Color("#040B24"), Color("#0F3068"))
			for gx in [0.25, 0.50, 0.75]:
				canvas.draw_line(Vector2(x + w * gx, y), Vector2(x + w * gx, y + h), Color(0.22, 0.74, 0.97, 0.22), 1.0)
			canvas.draw_rect(Rect2(x + w * 0.14, y + h * 0.38, w * 0.24, h * 0.48), Color("#1E40AF"), true)
			canvas.draw_circle(Vector2(x + w * 0.64, y + h * 0.56), w * 0.16, Color(0.98, 0.45, 0.08, 0.45))
			canvas.draw_circle(Vector2(x + w * 0.64, y + h * 0.56), w * 0.10, Color("#FACC15"))
			canvas.draw_circle(Vector2(x + w * 0.64, y + h * 0.56), w * 0.04, Color("#FEF9C3"))
		4: # Iron Convoy Sunset Canyon
			_draw_grad_rect(canvas, rect, Color("#450A0A"), Color("#EA580C"))
			canvas.draw_circle(Vector2(x + w * 0.74, y + h * 0.28), w * 0.15, Color(0.98, 0.75, 0.14, 0.35))
			canvas.draw_circle(Vector2(x + w * 0.74, y + h * 0.28), w * 0.08, Color("#FEF08A"))
			_draw_grad_rect(canvas, Rect2(x, y + h * 0.62, w, h * 0.38), Color("#7C2D12"), Color("#290E05"))
			canvas.draw_rect(Rect2(x, y + h * 0.66, w, h * 0.10), Color("#1E293B"), true)
			canvas.draw_rect(Rect2(x + w * 0.22, y + h * 0.50, w * 0.44, h * 0.20), Color("#1E293B"), true)
			canvas.draw_circle(Vector2(x + w * 0.56, y + h * 0.72), w * 0.07, Color("#F59E0B"))
	canvas.draw_rect(rect, Color(0.58, 0.72, 0.88, 0.45), false, 1.4)

static func draw_rifle_vector(canvas: CanvasItem, rect: Rect2, weapon_id: String, col: Color) -> void:
	var cx := rect.position.x + rect.size.x * 0.5
	var cy := rect.position.y + rect.size.y * 0.52
	var w := rect.size.x * 0.88
	var left := cx - w * 0.5
	var accent := Color("#FBBF24") if weapon_id == "m24_valkyrie" else (Color("#38BDF8") if weapon_id == "csr99_phantom" else Color("#94A3B8"))
	var body_dark := col.darkened(0.28)
	# Stock + Receiver with two-tone metallic bevel
	var stock := PackedVector2Array([
		Vector2(left, cy + 7.0),
		Vector2(left + w * 0.05, cy - 3.5),
		Vector2(left + w * 0.30, cy - 5.5),
		Vector2(left + w * 0.52, cy - 5.5),
		Vector2(left + w * 0.52, cy + 5.5),
		Vector2(left + w * 0.24, cy + 7.5),
		Vector2(left + w * 0.14, cy + 12.5),
		Vector2(left, cy + 12.5),
	])
	canvas.draw_colored_polygon(stock, col)
	canvas.draw_line(Vector2(left + w * 0.06, cy - 3.5), Vector2(left + w * 0.51, cy - 3.5), Color(1, 1, 1, 0.45), 1.4)
	canvas.draw_rect(Rect2(left + w * 0.36, cy + 4.0, w * 0.075, 9.5), body_dark, true)
	# Fluted heavy barrel + muzzle brake
	canvas.draw_rect(Rect2(left + w * 0.52, cy - 3.0, w * 0.42, 4.2), col, true)
	canvas.draw_rect(Rect2(left + w * 0.93, cy - 4.8, w * 0.06, 7.6), accent, true)
	# Scope housing & illuminated lens
	canvas.draw_rect(Rect2(left + w * 0.32, cy - 9.5, 3.2, 5.0), body_dark, true)
	canvas.draw_rect(Rect2(left + w * 0.44, cy - 9.5, 3.2, 5.0), body_dark, true)
	canvas.draw_rect(Rect2(left + w * 0.26, cy - 15.0, w * 0.27, 6.2), accent, true)
	canvas.draw_line(Vector2(left + w * 0.27, cy - 14.2), Vector2(left + w * 0.52, cy - 14.2), Color(1, 1, 1, 0.65), 1.3)
	# Bipod legs
	canvas.draw_line(Vector2(left + w * 0.64, cy + 1.0), Vector2(left + w * 0.71, cy + 13.5), body_dark, 2.4)
	canvas.draw_line(Vector2(left + w * 0.64, cy + 1.0), Vector2(left + w * 0.58, cy + 13.5), col, 2.2)


class ChamferButton extends Button:
	var style_kind: String = "amber" # "amber" | "dark" | "ghost" | "white"
	var icon_kind: String = "" # "" | "gear" | "menu"
	var show_brackets: bool = false
	var pulse_brackets: bool = false
	var chamfer_px: float = 12.0
	var _hover_t: float = 0.0
	var _press_t: float = 0.0
	var _pulse_clock: float = 0.0
	var _hovered: bool = false

	func _init(p_text: String = "", p_kind: String = "amber", p_min_h: float = 76.0, p_font_sz: int = 24, p_brackets: bool = false) -> void:
		text = p_text
		style_kind = p_kind
		show_brackets = p_brackets
		custom_minimum_size = Vector2(0, p_min_h)
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_ALL
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)
		add_theme_stylebox_override("disabled", empty)
		add_theme_font_size_override("font_size", p_font_sz)
		var invis := Color(0, 0, 0, 0)
		add_theme_color_override("font_color", invis)
		add_theme_color_override("font_hover_color", invis)
		add_theme_color_override("font_pressed_color", invis)
		add_theme_color_override("font_focus_color", invis)
		add_theme_color_override("font_disabled_color", invis)
		mouse_entered.connect(func() -> void: _hovered = true)
		mouse_exited.connect(func() -> void: _hovered = false)

	func _process(delta: float) -> void:
		_pulse_clock += delta
		var target_h := 1.0 if (_hovered or has_focus()) and not disabled else 0.0
		var target_p := 1.0 if (is_pressed() and not disabled) else 0.0
		var changed := false
		if absf(_hover_t - target_h) > 0.005:
			_hover_t = lerpf(_hover_t, target_h, minf(1.0, delta * 14.0))
			changed = true
		if absf(_press_t - target_p) > 0.005:
			_press_t = lerpf(_press_t, target_p, minf(1.0, delta * 18.0))
			changed = true
		if pulse_brackets or (show_brackets and _hover_t > 0.05):
			changed = true
		if changed:
			pivot_offset = size * 0.5
			var sc := 1.0 + _hover_t * 0.018 - _press_t * 0.032
			scale = Vector2(sc, sc)
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var top_col: Color
		var bot_col: Color
		var border: Color
		var glow := Color(0, 0, 0, 0)
		var bw := 2.0

		if disabled:
			top_col = Color(0.09, 0.13, 0.21, 0.72)
			bot_col = Color(0.05, 0.08, 0.14, 0.76)
			border = Color("#334155")
		elif style_kind == "amber":
			top_col = Color("#FFD166").lerp(Color("#FEF08A"), _hover_t * 0.45).darkened(_press_t * 0.14)
			bot_col = Color("#D97706").lerp(Color("#F59E0B"), _hover_t * 0.45).darkened(_press_t * 0.18)
			border = Color("#FEF9C3") if _hover_t > 0.2 else Color("#FDE68A")
			glow = Color(0.98, 0.72, 0.14, 0.24 + 0.14 * _hover_t)
			bw = 2.4
		elif style_kind == "white":
			top_col = Color("#F8FAFC").darkened(_press_t * 0.10)
			bot_col = Color("#CBD5E1").darkened(_press_t * 0.12)
			border = Color("#FFFFFF")
			bw = 2.0
		elif style_kind == "ghost":
			top_col = Color(0.11, 0.16, 0.25, 0.85).lightened(_hover_t * 0.08)
			bot_col = Color(0.05, 0.08, 0.14, 0.90).lightened(_hover_t * 0.06)
			border = Color("#38BDF8") if _hover_t > 0.2 else Color("#94A3B8")
		else:
			top_col = Color(0.12, 0.18, 0.28, 0.92).lightened(_hover_t * 0.12).darkened(_press_t * 0.10)
			bot_col = Color(0.04, 0.07, 0.13, 0.96).lightened(_hover_t * 0.08).darkened(_press_t * 0.12)
			border = Color("#38BDF8") if _hover_t > 0.2 else Color("#475569")
			bw = 2.2 if _hover_t > 0.2 else 1.7

		TacticalUI.draw_chamfer_gradient_box(
			self, r, top_col, bot_col, border, bw,
			chamfer_px, chamfer_px, chamfer_px, chamfer_px, glow, 6.0
		)

		# Diagonal subtle glass sheen across amber or dark buttons
		if not disabled:
			var sheen := PackedVector2Array([
				Vector2(size.x * 0.22, 2.0), Vector2(size.x * 0.42, 2.0),
				Vector2(size.x * 0.28, size.y - 2.0), Vector2(size.x * 0.08, size.y - 2.0),
			])
			draw_colored_polygon(sheen, Color(1.0, 1.0, 1.0, 0.14 if style_kind == "amber" else 0.05))
			if style_kind == "amber":
				draw_line(Vector2(chamfer_px + 6.0, size.y - 3.0), Vector2(size.x - chamfer_px - 6.0, size.y - 3.0), Color(1.0, 0.95, 0.72, 0.35), 2.5)
			elif style_kind != "white":
				var cy_glow := Color(0.22, 0.74, 0.97, 0.25 + 0.55 * _hover_t)
				draw_line(Vector2(chamfer_px + 8.0, size.y - 2.5), Vector2(size.x - chamfer_px - 8.0, size.y - 2.5), cy_glow, 2.6)

		if show_brackets and not disabled:
			var alpha := 1.0 if pulse_brackets else maxf(0.50, _hover_t)
			var spread := (4.0 + 3.0 * sin(_pulse_clock * 4.5)) if pulse_brackets else (6.0 - 3.0 * _hover_t)
			var bcol := Color(0.98, 0.75, 0.14, alpha) if style_kind == "amber" else Color(0.22, 0.74, 0.97, alpha)
			var br := Rect2(Vector2(-spread, -spread), size + Vector2(spread * 2.0, spread * 2.0))
			TacticalUI.draw_corner_brackets(self, br, bcol, 16.0, 2.5)

		if text != "":
			var font := ThemeDB.fallback_font
			if font:
				var fsz := get_theme_font_size("font_size")
				var dark_txt := (style_kind == "amber" or style_kind == "white")
				var txt_col := Color("#64748B") if disabled else (Color("#0F172A") if dark_txt else Color("#F8FAFC"))
				var t_sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
				var ascent := font.get_ascent(fsz)
				var descent := font.get_descent(fsz)
				var pos := Vector2((size.x - t_sz.x) * 0.5, (size.y + ascent - descent) * 0.5)
				if not dark_txt and not disabled:
					draw_string(font, pos + Vector2(0, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0, 0, 0, 0.65))
				draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, txt_col)
		if icon_kind == "gear":
			var c := size * 0.5
			var ic := Color("#F8FAFC") if not disabled else Color("#64748B")
			draw_arc(c, 9.5, 0.0, TAU, 24, ic, 3.0, true)
			for i in range(8):
				var a := float(i) * (TAU / 8.0)
				draw_line(c + Vector2(cos(a), sin(a)) * 9.5, c + Vector2(cos(a), sin(a)) * 14.0, ic, 3.0)
		elif icon_kind == "menu":
			var cx := size.x * 0.5
			var cy := size.y * 0.5
			var ic := Color("#F8FAFC") if not disabled else Color("#64748B")
			for dy in [-7.5, 0.0, 7.5]:
				draw_line(Vector2(cx - 12.0, cy + dy), Vector2(cx + 12.0, cy + dy), ic, 2.8)
			draw_circle(Vector2(size.x - 10.0, 10.0), 4.0, Color("#EF4444"))


class TitleReticleHeader extends Control:
	var _clock: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(0, 108)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_clock += delta
		queue_redraw()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		if not font:
			return
		var fsize := 64
		var pre := "DEADSH"
		var post := "T"
		var o_w := 58.0
		var gap := 4.0
		var pre_sz := font.get_string_size(pre, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
		var post_sz := font.get_string_size(post, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
		var total_w := pre_sz.x + gap + o_w + gap + post_sz.x
		var start_x := (size.x - total_w) * 0.5
		var base_y := size.y * 0.5 + pre_sz.y * 0.28

		draw_string(font, Vector2(start_x + 2.5, base_y + 2.5), pre, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0, 0, 0, 0.65))
		draw_string(font, Vector2(start_x, base_y), pre, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color("#F8FAFC"))

		var post_x := start_x + pre_sz.x + gap + o_w + gap
		draw_string(font, Vector2(post_x + 2.5, base_y + 2.5), post, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0, 0, 0, 0.65))
		draw_string(font, Vector2(post_x, base_y), post, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color("#F8FAFC"))

		var o_center := Vector2(start_x + pre_sz.x + gap + o_w * 0.5, size.y * 0.50)
		var pulse := 1.0 + 0.04 * sin(_clock * 3.2)
		var r_outer := 27.0 * pulse
		var gold := Color("#FBBF24")
		var gold_glow := Color(0.98, 0.72, 0.14, 0.18)
		draw_circle(o_center, r_outer + 8.0, gold_glow)
		draw_arc(o_center, r_outer, 0.0, TAU, 48, gold, 4.5, true)
		draw_arc(o_center, r_outer - 5.0, 0.0, TAU, 36, Color(1.0, 0.96, 0.78, 0.35), 1.2, true)
		draw_arc(o_center, r_outer + 5.5, _clock * 0.8, _clock * 0.8 + PI * 0.65, 24, Color(0.98, 0.75, 0.14, 0.55), 1.8, true)
		draw_arc(o_center, r_outer + 5.5, _clock * 0.8 + PI, _clock * 0.8 + PI * 1.65, 24, Color(0.98, 0.75, 0.14, 0.55), 1.8, true)
		for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_line(o_center + dir * 9.0, o_center + dir * (r_outer + 8.0), gold, 2.4)
		draw_circle(o_center, 3.8, Color("#FEF08A"))


class TopographicMapLayer extends Control:
	var card_centers_y: Array[float] = []
	var selected_index: int = 0
	var radar_active: bool = false
	var radar_progress: float = 0.0
	var _clock: float = 0.0

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_clock += delta
		if radar_active:
			queue_redraw()

	func _draw() -> void:
		# Deep navy topographic backdrop with radial vignette
		TacticalUI._draw_grad_rect(self, Rect2(Vector2.ZERO, size), Color("#070D19"), Color("#0B1424"))

		# Procedural glowing topographic contour rings (richer dual-ring density)
		var foci := [
			Vector2(size.x * 0.18, size.y * 0.22),
			Vector2(size.x * 0.84, size.y * 0.38),
			Vector2(size.x * 0.16, size.y * 0.68),
			Vector2(size.x * 0.80, size.y * 0.84),
			Vector2(size.x * 0.50, size.y * 0.50),
		]
		for f_idx in range(foci.size()):
			var fc: Vector2 = foci[f_idx]
			for ring in range(1, 8):
				var pts := PackedVector2Array()
				var base_r := float(ring) * 38.0
				for s in range(49):
					var ang := (float(s) / 48.0) * TAU
					var wobble := sin(ang * 3.0 + float(f_idx)) * 11.0 + cos(ang * 2.0 + float(ring)) * 7.5
					var rr := base_r + wobble
					pts.append(fc + Vector2(cos(ang) * rr * 1.15, sin(ang) * rr * 0.78))
				var col := Color(0.96, 0.62, 0.04, 0.15) if ring % 2 == 0 else Color(0.22, 0.74, 0.97, 0.08)
				draw_polyline(pts, col, 1.3, true)

		# Vertical glowing amber dotted connector line linking Levels 01..05 bottom-to-top
		if card_centers_y.size() >= 2:
			var cx: float = size.x * 0.5
			var y_a: float = float(card_centers_y[card_centers_y.size() - 1])
			var y_b: float = float(card_centers_y[0])
			var y: float = minf(y_a, y_b)
			var y_end: float = maxf(y_a, y_b)
			draw_line(Vector2(cx, y), Vector2(cx, y_end), Color(0.96, 0.62, 0.04, 0.22), 3.0)
			while y <= y_end:
				draw_circle(Vector2(cx, y), 7.5, Color(0.96, 0.62, 0.04, 0.18))
				draw_circle(Vector2(cx, y), 3.2, Color(0.99, 0.82, 0.25, 0.92))
				y += 14.0

		# Post-deploy neon-yellow/amber radar sweep + pulsing target circle lock-on
		if radar_active and selected_index >= 0 and selected_index < card_centers_y.size():
			var target_pt := Vector2(size.x * 0.5, card_centers_y[selected_index])
			var neon := Color("#FACC15")
			for r_i in range(3):
				var phase := fmod(radar_progress * 1.8 + float(r_i) * 0.33, 1.0)
				var rr := lerpf(24.0, 290.0, phase)
				var alpha := (1.0 - phase) * 0.90
				draw_arc(target_pt, rr, 0.0, TAU, 56, Color(neon.r, neon.g, neon.b, alpha), 3.2, true)
			var sweep_a := -PI * 0.5 + radar_progress * TAU * 2.2
			var wedge := PackedVector2Array([target_pt])
			for k in range(15):
				var wa := sweep_a - float(k) * 0.045
				wedge.append(target_pt + Vector2(cos(wa), sin(wa)) * 340.0)
			draw_colored_polygon(wedge, Color(0.98, 0.90, 0.18, 0.26))
			draw_line(target_pt, target_pt + Vector2(cos(sweep_a), sin(sweep_a)) * 340.0, neon, 3.2)
			var lock_r := lerpf(68.0, 26.0, minf(1.0, radar_progress * 1.4))
			draw_arc(target_pt, lock_r, 0.0, TAU, 40, Color("#FEF08A"), 3.8, true)
			draw_circle(target_pt, 11.0, Color(1.0, 0.96, 0.65, 0.92))


class LevelCardButton extends Button:
	var mission_data: Dictionary = {}
	var is_unlocked: bool = true
	var is_selected: bool = false
	var stars: int = 0
	var _hovered: bool = false

	func _init(p_data: Dictionary, p_unlocked: bool, p_selected: bool, p_stars: int) -> void:
		mission_data = p_data
		is_unlocked = p_unlocked
		is_selected = p_selected
		stars = p_stars
		custom_minimum_size = Vector2(0, 114)
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_ALL
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("focus", empty)
		add_theme_stylebox_override("disabled", empty)
		mouse_entered.connect(func() -> void:
			_hovered = true
			queue_redraw()
		)
		mouse_exited.connect(func() -> void:
			_hovered = false
			queue_redraw()
		)

	func set_selected(sel: bool) -> void:
		is_selected = sel
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		# 2 opposite corners sharp (TR, BL = 0), 2 opposite corners chamfered (TL, BR = 16)
		var top_fill := Color(0.11, 0.16, 0.26, 0.96) if is_unlocked else Color(0.06, 0.10, 0.17, 0.94)
		var bot_fill := Color(0.05, 0.08, 0.15, 0.98) if is_unlocked else Color(0.03, 0.05, 0.10, 0.97)
		if _hovered and is_unlocked:
			top_fill = top_fill.lightened(0.08)
		var border := Color("#FBBF24") if is_selected else (Color("#38BDF8") if (_hovered and is_unlocked) else Color("#334155"))
		var glow := Color(0.98, 0.72, 0.14, 0.20) if is_selected else Color(0, 0, 0, 0)
		var bw := 2.6 if is_selected else 1.5
		TacticalUI.draw_chamfer_gradient_box(self, r, top_fill, bot_fill, border, bw, 16.0, 0.0, 16.0, 0.0, glow, 5.0)

		# Diagonal top-right corner accent tag matching Video 2/3 cards
		var tag_col := Color("#F59E0B") if is_selected else (Color("#22C55E") if is_unlocked else Color("#334155"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(size.x - 38.0, 1.0), Vector2(size.x - 1.0, 1.0), Vector2(size.x - 1.0, 38.0)
		]), Color(tag_col.r, tag_col.g, tag_col.b, 0.88))

		if is_selected:
			var br := Rect2(Vector2(-5.0, -5.0), size + Vector2(10.0, 10.0))
			TacticalUI.draw_corner_brackets(self, br, Color("#FDE68A"), 16.0, 2.5)

		var idx := int(mission_data.get("index", 0))
		var thumb := Rect2(14.0, (size.y - 78.0) * 0.5, 86.0, 78.0)
		TacticalUI.draw_biome_thumb(self, thumb, idx)
		if not is_unlocked:
			draw_rect(thumb, Color(0.03, 0.05, 0.10, 0.58), true)
			TacticalUI.draw_lock_icon(self, thumb.get_center(), 24.0, Color("#F8FAFC"))

		var font := ThemeDB.fallback_font
		if not font:
			return

		var num_str := str(mission_data.get("num", "01"))
		draw_rect(Rect2(thumb.position.x + 4.0, thumb.position.y + 4.0, 28.0, 20.0), Color(0.04, 0.07, 0.14, 0.88), true)
		draw_string(font, Vector2(thumb.position.x + 8.0, thumb.position.y + 19.0), num_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#FBBF24") if is_selected else Color("#F8FAFC"))

		var tx := thumb.position.x + thumb.size.x + 14.0
		var title_col := Color("#F8FAFC") if is_unlocked else Color("#64748B")
		draw_string(font, Vector2(tx, 34.0), "%s  %s" % [num_str, str(mission_data.get("title", ""))], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, title_col)

		var meta := "%s  •  %s  •  %d Bullets" % [
			str(mission_data.get("location", "")),
			str(mission_data.get("duration_label", "5m")),
			int(mission_data.get("ammo", 2)),
		]
		draw_string(font, Vector2(tx, 58.0), meta, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#94A3B8") if is_unlocked else Color("#475569"))

		for s_i in range(3):
			TacticalUI.draw_star_3d(self, Vector2(tx + 10.0 + float(s_i) * 24.0, 82.0), 9.5, s_i < stars)

		var unlock_id := str(mission_data.get("unlock_weapon", ""))
		if unlock_id != "":
			var w_tag := "UNLOCK: M24" if unlock_id == "m24_valkyrie" else "UNLOCK: CSR-99"
			draw_string(font, Vector2(tx + 88.0, 87.0), w_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#34D399") if is_unlocked else Color("#475569"))

		var rx := size.x - 36.0
		if not is_unlocked:
			TacticalUI.draw_lock_icon(self, Vector2(rx, size.y * 0.5), 24.0, Color("#F59E0B"))
		else:
			var status_col := Color("#FBBF24") if is_selected else Color("#38BDF8")
			draw_circle(Vector2(rx, size.y * 0.5), 14.0, Color(status_col.r, status_col.g, status_col.b, 0.18))
			draw_arc(Vector2(rx, size.y * 0.5), 14.0, 0.0, TAU, 24, status_col, 2.0, true)
			draw_circle(Vector2(rx, size.y * 0.5), 5.0, status_col)


class TargetReconCard extends Control:
	var mission_index: int = 0
	var range_text: String = "140m"
	var wind_text: String = "2 m/s E"
	var ammo_text: String = "2"
	var intel_text: String = ""
	var _clock: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(0, 344)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_mission_info(p_idx: int, p_range: String, p_wind: String, p_ammo: String, p_intel: String) -> void:
		mission_index = p_idx
		range_text = p_range
		wind_text = p_wind
		ammo_text = p_ammo
		intel_text = p_intel
		queue_redraw()

	func _process(delta: float) -> void:
		_clock += delta
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(24.0, 0.0), Vector2(size.x - 48.0, size.y))
		TacticalUI.draw_chamfer_gradient_box(
			self, r,
			Color(0.09, 0.15, 0.24, 0.90), Color(0.04, 0.08, 0.14, 0.95),
			Color("#64748B"), 2.0, 10.0, 28.0, 10.0, 10.0,
			Color(0.22, 0.74, 0.97, 0.08), 4.0
		)
		TacticalUI.draw_corner_brackets(self, Rect2(r.position - Vector2(4, 4), r.size + Vector2(8, 8)), Color("#94A3B8"), 14.0, 2.0)

		for side in [-1.0, 1.0]:
			var bx := (r.position.x - 14.0) if side < 0.0 else (r.position.x + r.size.x + 6.0)
			for i in range(12):
				var ty := 28.0 + float(i) * 24.0
				var pulse := 0.35 + 0.65 * absf(sin(_clock * 2.2 + float(i) * 0.45 + side))
				var w := 6.0 + 4.0 * pulse
				draw_line(Vector2(bx, ty), Vector2(bx + w * (1.0 if side > 0.0 else -1.0), ty), Color(0.58, 0.72, 0.88, 0.55 * pulse), 2.0)

		var font := ThemeDB.fallback_font
		if not font:
			return

		draw_string(font, Vector2(r.position.x + 20.0, 30.0), "TARGET RECON", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#E2E8F0"))
		draw_line(Vector2(r.position.x + 20.0, 39.0), Vector2(r.position.x + r.size.x - 36.0, 39.0), Color("#334155"), 1.5)

		var view := Rect2(r.position.x + 20.0, 46.0, r.size.x - 40.0, 174.0)
		var bg_top := Color("#042F2E") if mission_index == 3 else Color("#0D1B2E")
		var bg_bot := Color("#022C22") if mission_index == 3 else Color("#070F1B")
		TacticalUI._draw_grad_rect(self, view, bg_top, bg_bot)

		for gx in range(1, 8):
			var px := view.position.x + (view.size.x / 8.0) * float(gx)
			draw_line(Vector2(px, view.position.y), Vector2(px, view.position.y + view.size.y), Color(0.35, 0.55, 0.75, 0.14), 1.0)
		for gy in range(1, 5):
			var py := view.position.y + (view.size.y / 5.0) * float(gy)
			draw_line(Vector2(view.position.x, py), Vector2(view.position.x + view.size.x, py), Color(0.35, 0.55, 0.75, 0.14), 1.0)

		_draw_mission_target_bust(view)
		draw_rect(view, Color(0.45, 0.62, 0.78, 0.55), false, 1.5)

		# 3 Gradient Telemetry Tiles (RANGE | WIND | AMMO)
		var box_y := 228.0
		var box_h := 52.0
		var gap := 10.0
		var box_w := (r.size.x - 40.0 - gap * 2.0) / 3.0
		var specs := [
			["RANGE", range_text, Color("#F8FAFC")],
			["WIND", wind_text, Color("#38BDF8")],
			["AMMO", ammo_text, Color("#FDE68A")],
		]
		for i in range(3):
			var bx := r.position.x + 20.0 + float(i) * (box_w + gap)
			var br := Rect2(bx, box_y, box_w, box_h)
			TacticalUI._draw_grad_rect(self, br, Color(0.11, 0.20, 0.32, 0.92), Color(0.05, 0.10, 0.18, 0.95))
			draw_rect(br, Color("#475569"), false, 1.4)
			var lbl: String = specs[i][0]
			var val: String = specs[i][1]
			var vc: Color = specs[i][2]
			var lsz := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, 12)
			var vsz := font.get_string_size(val, HORIZONTAL_ALIGNMENT_CENTER, -1, 20)
			draw_string(font, Vector2(bx + (box_w - lsz.x) * 0.5, box_y + 18.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#94A3B8"))
			draw_string(font, Vector2(bx + (box_w - vsz.x) * 0.5, box_y + 42.0), val, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, vc)

		var hint_r := Rect2(r.position.x + 20.0, 288.0, r.size.x - 40.0, 40.0)
		TacticalUI._draw_grad_rect(self, hint_r, Color("#0A1220"), Color("#060A12"))
		draw_rect(hint_r, Color("#334155"), false, 1.2)
		var h_full := "INTEL HINT: " + intel_text
		var h_sz := font.get_string_size(h_full, HORIZONTAL_ALIGNMENT_CENTER, -1, 14)
		var hx := hint_r.position.x + maxf(10.0, (hint_r.size.x - h_sz.x) * 0.5)
		draw_string(font, Vector2(hx, hint_r.position.y + 25.0), h_full, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#FDE68A"))

	func _draw_mission_target_bust(view: Rect2) -> void:
		var cx := view.position.x + view.size.x * 0.5
		var bot := view.position.y + view.size.y
		if mission_index == 4:
			var body := Rect2(cx - 110.0, bot - 118.0, 210.0, 74.0)
			TacticalUI._draw_grad_rect(self, body, Color("#334155"), Color("#0F172A"))
			TacticalUI._draw_grad_rect(self, Rect2(cx + 42.0, bot - 148.0, 62.0, 48.0), Color("#475569"), Color("#1E293B"))
			draw_rect(Rect2(cx + 68.0, bot - 138.0, 28.0, 20.0), Color("#38BDF8"), true)
			draw_circle(Vector2(cx - 72.0, bot - 42.0), 22.0, Color("#0F172A"))
			draw_circle(Vector2(cx - 24.0, bot - 42.0), 22.0, Color("#0F172A"))
			var fw := Vector2(cx + 76.0, bot - 42.0)
			draw_circle(fw, 22.0, Color("#0F172A"))
			draw_arc(fw, 25.0 + 3.0 * sin(_clock * 5.0), 0.0, TAU, 32, Color("#F59E0B"), 3.2, true)
			draw_circle(fw, 9.0, Color("#FBBF24"))
			return

		# Shaded 3D-lit dark operative bust silhouette
		var sil_hi := Color("#334155") if mission_index != 3 else Color("#FB923C")
		var sil_lo := Color("#0B111E") if mission_index != 3 else Color("#C2410C")
		var head_c := Vector2(cx, view.position.y + 48.0)
		draw_circle(head_c, 22.0, sil_lo)
		draw_circle(head_c + Vector2(-4.0, -4.0), 14.0, sil_hi)
		var torso := PackedVector2Array([
			Vector2(cx - 66.0, bot),
			Vector2(cx - 58.0, view.position.y + 88.0),
			Vector2(cx - 22.0, view.position.y + 74.0),
			Vector2(cx + 22.0, view.position.y + 74.0),
			Vector2(cx + 58.0, view.position.y + 88.0),
			Vector2(cx + 66.0, bot),
		])
		draw_polygon(torso, PackedColorArray([sil_lo, sil_hi, sil_hi, sil_hi, sil_lo, sil_lo]))

		match mission_index:
			0: # L-01: Shaded Crimson Armored Vest
				var vest := PackedVector2Array([
					Vector2(cx - 38.0, bot), Vector2(cx - 36.0, view.position.y + 86.0),
					Vector2(cx + 36.0, view.position.y + 86.0), Vector2(cx + 38.0, bot)
				])
				draw_polygon(vest, PackedColorArray([Color("#991B1B"), Color("#EF4444"), Color("#DC2626"), Color("#7F1D1D")]))
				draw_rect(Rect2(cx - 24.0, view.position.y + 100.0, 48.0, 44.0), Color("#FCA5A5"), false, 1.8)
			1: # L-02: Glowing Crimson Red Tie + Shaded Metallic Silver Briefcase
				var tie := PackedVector2Array([
					Vector2(cx - 5.5, view.position.y + 78.0), Vector2(cx + 5.5, view.position.y + 78.0),
					Vector2(cx + 9.0, bot - 26.0), Vector2(cx, bot - 8.0), Vector2(cx - 9.0, bot - 26.0)
				])
				draw_circle(Vector2(cx, view.position.y + 122.0), 22.0, Color(0.94, 0.22, 0.22, 0.22))
				draw_polygon(tie, PackedColorArray([Color("#FCA5A5"), Color("#EF4444"), Color("#DC2626"), Color("#FEF2F2"), Color("#B91C1C")]))
				# Metallic silver briefcase with shaded bevel + latches + handle
				var case_r := Rect2(cx + 40.0, bot - 72.0, 82.0, 58.0)
				TacticalUI._draw_grad_rect(self, case_r, Color("#E2E8F0"), Color("#64748B"))
				draw_rect(Rect2(cx + 65.0, bot - 84.0, 32.0, 12.0), Color("#CBD5E1"), false, 3.5)
				draw_line(Vector2(case_r.position.x + 2.0, case_r.position.y + 20.0), Vector2(case_r.position.x + case_r.size.x - 2.0, case_r.position.y + 20.0), Color("#475569"), 2.0)
				draw_rect(Rect2(cx + 52.0, bot - 56.0, 10.0, 7.0), Color("#F8FAFC"), true)
				draw_rect(Rect2(cx + 100.0, bot - 56.0, 10.0, 7.0), Color("#F8FAFC"), true)
				draw_rect(case_r, Color("#F8FAFC"), false, 1.8)
			2: # L-03: Backpack + Blinking Red Beacon
				TacticalUI._draw_grad_rect(self, Rect2(cx + 32.0, view.position.y + 88.0, 32.0, 68.0), Color("#475569"), Color("#1E293B"))
				if fmod(_clock, 1.0) < 0.62:
					draw_circle(Vector2(cx + 48.0, view.position.y + 78.0), 15.0, Color(0.94, 0.27, 0.27, 0.35))
					draw_circle(Vector2(cx + 48.0, view.position.y + 78.0), 7.0, Color("#EF4444"))
			3: # L-04: FLIR Molten Yellow-Orange Thermal Heat Signature
				draw_circle(head_c, 15.0, Color("#FACC15"))
				draw_circle(Vector2(cx, view.position.y + 124.0), 34.0, Color(0.98, 0.45, 0.08, 0.35))
				draw_circle(Vector2(cx, view.position.y + 124.0), 26.0, Color("#FACC15"))
				draw_circle(Vector2(cx, view.position.y + 124.0), 13.0, Color("#FEF9C3"))

		# Elliptical holographic scan rings around lower chest
		draw_arc(Vector2(cx - 42.0, bot - 36.0), 30.0, _clock * 1.4, _clock * 1.4 + PI * 1.35, 24, Color(0.22, 0.74, 0.97, 0.50), 2.0, true)


class AudioWaveformControl extends Control:
	var _clock: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(220, 18)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_clock += delta
		queue_redraw()

	func _draw() -> void:
		var bars := 28
		var cy := size.y * 0.5
		for i in range(bars):
			var bx := 4.0 + float(i) * 7.5
			var h := 3.0 + 10.0 * absf(sin(_clock * 6.5 + float(i) * 0.55))
			draw_line(Vector2(bx, cy - h * 0.5), Vector2(bx, cy + h * 0.5), Color(0.58, 0.72, 0.88, 0.65), 2.5)


class ScanlineOverlay extends Control:
	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := 0.0
		while y < size.y:
			draw_line(Vector2(0.0, y), Vector2(size.x, y), Color(0.0, 0.0, 0.0, 0.08), 1.0)
			y += 4.0


class RifleSilhouetteControl extends Control:
	var weapon_id: String = "m40_standard"
	var rifle_color: Color = Color("#F8FAFC")

	func _init(p_id: String = "m40_standard", p_col: Color = Color("#F8FAFC")) -> void:
		weapon_id = p_id
		rifle_color = p_col
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_weapon(p_id: String) -> void:
		weapon_id = p_id
		queue_redraw()

	func _draw() -> void:
		TacticalUI.draw_rifle_vector(self, Rect2(Vector2.ZERO, size), weapon_id, rifle_color)


class CompletionCardBackdrop extends Control:
	var is_success: bool = true
	var _clock: float = 0.0
	var _sparkles: Array[Dictionary] = []

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func clear_sparkles() -> void:
		_sparkles.clear()
		queue_redraw()

	func trigger_sparkles(center_pos: Vector2) -> void:
		_sparkles.clear()
		for i in range(26):
			var ang := (float(i) / 26.0) * TAU + randf_range(-0.2, 0.2)
			var spd := randf_range(55.0, 175.0)
			_sparkles.append({
				"pos": center_pos + Vector2(randf_range(-125.0, 125.0), randf_range(-16.0, 16.0)),
				"vel": Vector2(cos(ang), sin(ang)) * spd,
				"life": 1.0,
				"sz": randf_range(2.8, 5.5),
			})
		queue_redraw()

	func _process(delta: float) -> void:
		_clock += delta
		var active := false
		for sp in _sparkles:
			if float(sp["life"]) > 0.0:
				sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * delta
				sp["life"] = maxf(0.0, float(sp["life"]) - delta * 1.1)
				active = true
		if is_success or active:
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		# Translucent dark glass vertical panel with subtle gradient & luminous rim
		TacticalUI.draw_chamfer_gradient_box(
			self, r,
			Color(0.09, 0.14, 0.22, 0.86), Color(0.03, 0.06, 0.11, 0.94),
			Color(0.45, 0.60, 0.76, 0.72), 2.0,
			14.0, 14.0, 14.0, 14.0,
			Color(0.20, 0.65, 0.90, 0.10), 6.0
		)
		# Diagonal specular glass sheen
		var sheen := PackedVector2Array([
			Vector2(size.x * 0.50, 0.0), Vector2(size.x * 0.86, 0.0),
			Vector2(size.x * 0.36, size.y), Vector2(size.x * 0.02, size.y),
		])
		draw_colored_polygon(sheen, Color(1.0, 1.0, 1.0, 0.055))

		# Emerald/Crimson header banner with animated golden light sweep
		var hdr := Rect2(0.0, 0.0, size.x, 76.0)
		var hdr_top := Color("#0D695B") if is_success else Color("#991B1B")
		var hdr_bot := Color("#063D37") if is_success else Color("#450A0A")
		var hdr_border := Color("#5EEAD4") if is_success else Color("#F87171")
		TacticalUI.draw_chamfer_gradient_box(self, hdr, hdr_top, hdr_bot, hdr_border, 2.2, 14.0, 14.0, 0.0, 0.0)
		if is_success:
			var sweep_x := fmod(_clock * 140.0, size.x + 160.0) - 80.0
			var sw := PackedVector2Array([
				Vector2(sweep_x, 2.0), Vector2(sweep_x + 56.0, 2.0),
				Vector2(sweep_x + 22.0, 74.0), Vector2(sweep_x - 34.0, 74.0),
			])
			draw_colored_polygon(sw, Color(0.99, 0.88, 0.42, 0.22))

		# Luminous horizontal specular rim glint streaks (top & bottom glass edges)
		for gy in [1.5, size.y - 1.5]:
			draw_line(Vector2(size.x * 0.5 - 42.0, gy), Vector2(size.x * 0.5 + 42.0, gy), Color(0.75, 0.96, 1.0, 0.35), 2.5)
			draw_line(Vector2(size.x * 0.5 - 16.0, gy), Vector2(size.x * 0.5 + 16.0, gy), Color(1.0, 1.0, 1.0, 0.85), 2.2)

		# Golden star sparkle bursts
		for sp in _sparkles:
			var life: float = float(sp["life"])
			if life > 0.0:
				var p: Vector2 = sp["pos"]
				var s: float = float(sp["sz"]) * life
				draw_circle(p, s, Color(0.99, 0.88, 0.42, life))
				draw_line(p - Vector2(s * 2.0, 0.0), p + Vector2(s * 2.0, 0.0), Color(1.0, 0.96, 0.72, life * 0.7), 1.4)
				draw_line(p - Vector2(0.0, s * 2.0), p + Vector2(0.0, s * 2.0), Color(1.0, 0.96, 0.72, life * 0.7), 1.4)


class EmojiReactionBadge extends Control:
	var emoji_kind: String = "COOL_SHADES"
	var _pop_tw: Tween = null

	func _init(p_size: float = 52.0, p_kind: String = "COOL_SHADES") -> void:
		emoji_kind = p_kind
		custom_minimum_size = Vector2(p_size, p_size)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func pop(p_kind: String) -> void:
		emoji_kind = p_kind
		pivot_offset = (size if size.x > 1.0 else custom_minimum_size) * 0.5
		scale = Vector2(0.32, 0.32)
		rotation = -0.18
		modulate.a = 0.0
		queue_redraw()
		if _pop_tw and _pop_tw.is_running():
			_pop_tw.kill()
		_pop_tw = create_tween()
		_pop_tw.set_ignore_time_scale(true)
		_pop_tw.set_parallel(true)
		_pop_tw.tween_property(self, "scale", Vector2(1.08, 1.08), 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		_pop_tw.tween_property(self, "modulate:a", 1.0, 0.10)
		_pop_tw.tween_property(self, "rotation", 0.12, 0.14).set_ease(Tween.EASE_OUT)
		_pop_tw.chain().set_parallel(true)
		_pop_tw.tween_property(self, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_OUT)
		_pop_tw.tween_property(self, "rotation", -0.06, 0.10)
		_pop_tw.chain().tween_property(self, "rotation", 0.0, 0.12).set_ease(Tween.EASE_OUT)

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		if r <= 2.0:
			return
		match emoji_kind:
			"LAUGH_CRY":
				draw_circle(c, r, Color("#FBBF24"))
				draw_arc(c, r, 0.0, TAU, 28, Color("#FDE68A"), 2.0, true)
				# Squinting laughing eyes > <
				draw_polyline(PackedVector2Array([
					c + Vector2(-r * 0.52, -r * 0.34), c + Vector2(-r * 0.20, -r * 0.22), c + Vector2(-r * 0.52, -r * 0.08)
				]), Color("#1E293B"), maxf(2.0, r * 0.12), true)
				draw_polyline(PackedVector2Array([
					c + Vector2(r * 0.52, -r * 0.34), c + Vector2(r * 0.20, -r * 0.22), c + Vector2(r * 0.52, -r * 0.08)
				]), Color("#1E293B"), maxf(2.0, r * 0.12), true)
				# Wide grin + teeth + tongue
				var mouth := PackedVector2Array([
					c + Vector2(-r * 0.56, r * 0.06), c + Vector2(r * 0.56, r * 0.06),
					c + Vector2(r * 0.38, r * 0.56), c + Vector2(-r * 0.38, r * 0.56),
				])
				draw_colored_polygon(mouth, Color("#7F1D1D"))
				draw_rect(Rect2(c + Vector2(-r * 0.44, r * 0.06), Vector2(r * 0.88, r * 0.18)), Color("#F8FAFC"), true)
				draw_circle(c + Vector2(0.0, r * 0.44), r * 0.20, Color("#F43F5E"))
				# Joy teardrops
				for sx in [-1.0, 1.0]:
					var td := PackedVector2Array([
						c + Vector2(sx * r * 0.56, -r * 0.06),
						c + Vector2(sx * r * 1.05, r * 0.10),
						c + Vector2(sx * r * 0.82, r * 0.36),
					])
					draw_colored_polygon(td, Color("#38BDF8"))
					draw_circle(c + Vector2(sx * r * 0.90, r * 0.22), r * 0.16, Color("#38BDF8"))
			"SKULL":
				# Crossed bones behind
				for rot in [-1.0, 1.0]:
					var d := Vector2(r * 0.72, rot * r * 0.62)
					draw_line(c - d, c + d, Color("#CBD5E1"), maxf(2.6, r * 0.22))
					draw_circle(c + d, r * 0.15, Color("#E2E8F0"))
					draw_circle(c - d, r * 0.15, Color("#E2E8F0"))
				# Skull dome + jaw
				draw_circle(c + Vector2(0, -r * 0.10), r * 0.72, Color("#F8FAFC"))
				draw_rect(Rect2(c + Vector2(-r * 0.40, r * 0.22), Vector2(r * 0.80, r * 0.46)), Color("#F8FAFC"), true)
				draw_circle(c + Vector2(-r * 0.28, -r * 0.06), r * 0.21, Color("#0F172A"))
				draw_circle(c + Vector2(r * 0.28, -r * 0.06), r * 0.21, Color("#0F172A"))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, r * 0.10), c + Vector2(-r * 0.11, r * 0.30), c + Vector2(r * 0.11, r * 0.30)
				]), Color("#0F172A"))
				for tx in [-0.20, 0.0, 0.20]:
					draw_line(c + Vector2(r * tx, r * 0.42), c + Vector2(r * tx, r * 0.66), Color("#334155"), 1.6)
			"BRICK_BONK":
				var br := Rect2(c + Vector2(-r * 0.88, -r * 0.44), Vector2(r * 1.76, r * 1.04))
				draw_rect(br, Color("#B91C1C"), true)
				draw_rect(br, Color("#FCA5A5"), false, 2.0)
				draw_line(Vector2(br.position.x, c.y + r * 0.08), Vector2(br.end.x, c.y + r * 0.08), Color("#FDE68A"), 1.8)
				draw_line(Vector2(c.x, br.position.y), Vector2(c.x, c.y + r * 0.08), Color("#FDE68A"), 1.8)
				draw_line(Vector2(c.x - r * 0.42, c.y + r * 0.08), Vector2(c.x - r * 0.42, br.end.y), Color("#FDE68A"), 1.8)
				draw_line(Vector2(c.x + r * 0.42, c.y + r * 0.08), Vector2(c.x + r * 0.42, br.end.y), Color("#FDE68A"), 1.8)
				# Cartoon BONK starburst on corner
				var sc := c + Vector2(r * 0.42, -r * 0.50)
				var sp_pts := PackedVector2Array()
				for i in range(12):
					var a := (float(i) / 12.0) * TAU
					var rr := r * (0.48 if i % 2 == 0 else 0.22)
					sp_pts.append(sc + Vector2(cos(a), sin(a)) * rr)
				draw_colored_polygon(sp_pts, Color("#FDE047"))
				draw_circle(sc, r * 0.16, Color("#FFFFFF"))
			"SHOCKED":
				draw_circle(c, r, Color("#FBBF24"))
				draw_arc(c, r, PI * 1.08, PI * 1.92, 16, Color("#3B82F6"), r * 0.44, true)
				draw_arc(c, r, 0.0, TAU, 28, Color("#FDE68A"), 2.0, true)
				for sx in [-1.0, 1.0]:
					var ec := c + Vector2(sx * r * 0.34, -r * 0.14)
					draw_circle(ec, r * 0.24, Color("#FFFFFF"))
					draw_circle(ec, r * 0.09, Color("#0F172A"))
				draw_circle(c + Vector2(0, r * 0.36), r * 0.22, Color("#450A0A"))
				draw_arc(c + Vector2(0, r * 0.36), r * 0.22, 0.0, TAU, 16, Color("#FDE68A"), 1.6, true)
				# Dread sweat drop
				draw_circle(c + Vector2(r * 0.72, -r * 0.42), r * 0.16, Color("#38BDF8"))
			"COOL_SHADES":
				draw_circle(c, r, Color("#FBBF24"))
				draw_arc(c, r, 0.0, TAU, 28, Color("#FDE68A"), 2.0, true)
				# Sleek shades bridge + two angular dark lenses
				draw_line(c + Vector2(-r * 0.85, -r * 0.20), c + Vector2(r * 0.85, -r * 0.20), Color("#020617"), maxf(2.4, r * 0.16))
				for sx in [-1.0, 1.0]:
					var lens := PackedVector2Array([
						c + Vector2(sx * r * 0.10, -r * 0.24),
						c + Vector2(sx * r * 0.82, -r * 0.24),
						c + Vector2(sx * r * 0.72, r * 0.14),
						c + Vector2(sx * r * 0.18, r * 0.10),
					])
					draw_colored_polygon(lens, Color("#020617"))
					draw_line(c + Vector2(sx * r * 0.34, -r * 0.18), c + Vector2(sx * r * 0.22, r * 0.02), Color("#F8FAFC"), 2.0)
				# Confident smirk
				draw_arc(c + Vector2(r * 0.04, r * 0.24), r * 0.34, 0.25, PI * 0.78, 12, Color("#0F172A"), maxf(2.0, r * 0.13), true)
			"BULLSEYE_FIRE":
				# Flame glow behind bullseye
				for fl in [[-0.36, 1.05, "#F97316"], [0.36, 1.02, "#F97316"], [0.0, 1.18, "#FACC15"]]:
					var fx: float = float(fl[0]) * r
					var fh: float = float(fl[1]) * r
					draw_colored_polygon(PackedVector2Array([
						c + Vector2(fx - r * 0.36, -r * 0.10),
						c + Vector2(fx, -fh),
						c + Vector2(fx + r * 0.36, -r * 0.10),
					]), Color(str(fl[2])))
				draw_circle(c + Vector2(0, r * 0.10), r * 0.76, Color("#DC2626"))
				draw_circle(c + Vector2(0, r * 0.10), r * 0.50, Color("#F8FAFC"))
				draw_circle(c + Vector2(0, r * 0.10), r * 0.24, Color("#F59E0B"))
			"SWEAT_PANIC":
				draw_circle(c, r, Color("#C084FC"))
				draw_arc(c, r, 0.0, TAU, 24, Color("#FDE047"), 2.0, true)
				for sx in [-1.0, 1.0]:
					draw_line(c + Vector2(sx * r * 0.45, -r * 0.38), c + Vector2(sx * r * 0.14, -r * 0.22), Color("#0F172A"), 2.2)
					draw_circle(c + Vector2(sx * r * 0.30, -r * 0.12), r * 0.16, Color("#FFFFFF"))
					draw_circle(c + Vector2(sx * r * 0.30, -r * 0.12), r * 0.07, Color("#0F172A"))
				# Gritted wavy mouth
				var gm := Rect2(c + Vector2(-r * 0.44, r * 0.22), Vector2(r * 0.88, r * 0.26))
				draw_rect(gm, Color("#FFFFFF"), true)
				draw_rect(gm, Color("#0F172A"), false, 1.8)
				draw_line(Vector2(gm.position.x, gm.get_center().y), Vector2(gm.end.x, gm.get_center().y), Color("#0F172A"), 1.2)
				# Big blue sweat drop
				draw_circle(c + Vector2(r * 0.72, -r * 0.26), r * 0.20, Color("#38BDF8"))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(r * 0.72, -r * 0.68),
					c + Vector2(r * 0.55, -r * 0.28),
					c + Vector2(r * 0.89, -r * 0.28),
				]), Color("#38BDF8"))
