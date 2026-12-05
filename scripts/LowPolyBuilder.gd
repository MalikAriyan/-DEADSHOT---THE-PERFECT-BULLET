class_name LowPolyBuilder
extends RefCounted

## Pure-Godot stylized low-poly 3D kitbashing & procedural mesh builder.
## Flat-shaded faceted aesthetic (Roughness 0.85, Specular 0.2) tuned for <= 35k tris WebGL2.

static var _mat_cache: Dictionary = {}

static func make_flat_mat(hex: String, metallic: float = 0.0, roughness: float = 0.85, emission_hex: String = "", emission_energy: float = 0.0) -> StandardMaterial3D:
	var key := "%s_%.2f_%.2f_%s_%.2f" % [hex, metallic, roughness, emission_hex, emission_energy]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.metallic = metallic
	mat.roughness = roughness
	mat.metallic_specular = 0.2
	if emission_hex != "":
		mat.emission_enabled = true
		mat.emission = Color(emission_hex)
		mat.emission_energy_multiplier = emission_energy
	_mat_cache[key] = mat
	return mat

static func add_box(parent: Node3D, size: Vector3, pos: Vector3, hex: String, rot_deg: Vector3 = Vector3.ZERO, cast_shadow: bool = true, collision: bool = false, is_cover: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = make_flat_mat(hex)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if collision:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		if is_cover:
			sb.add_to_group("cover")
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

static func add_cylinder(parent: Node3D, top_r: float, bottom_r: float, height: float, pos: Vector3, hex: String, segments: int = 7, rot_deg: Vector3 = Vector3.ZERO, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bottom_r
	cyl.height = height
	cyl.radial_segments = segments
	cyl.rings = 1
	mi.mesh = cyl
	mi.material_override = make_flat_mat(hex)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func create_sniper_rifle(weapon_id: String) -> Node3D:
	var root := Node3D.new()
	var body_hex := "#334155"
	var accent_hex := "#92400E"
	if weapon_id == "m24_valkyrie":
		body_hex = "#1E293B"
		accent_hex = "#D97706"
	elif weapon_id == "csr99_phantom":
		body_hex = "#0F172A"
		accent_hex = "#38BDF8"

	# Receiver & stock
	add_box(root, Vector3(0.08, 0.11, 0.55), Vector3(0.0, -0.02, -0.15), body_hex, Vector3.ZERO, false)
	add_box(root, Vector3(0.075, 0.08, 0.32), Vector3(0.0, -0.03, -0.48), accent_hex, Vector3.ZERO, false)
	# Steel bolt assembly & glowing red tactical bolt knob for close-up action shots
	var bolt_group := Node3D.new()
	bolt_group.name = "BoltHandle"
	bolt_group.position = Vector3(0.04, 0.02, -0.16)
	add_cylinder(bolt_group, 0.009, 0.009, 0.055, Vector3(0.024, -0.008, 0.0), "#94A3B8", 6, Vector3(0.0, 0.0, -72.0), false)
	var bolt_knob := add_cylinder(bolt_group, 0.017, 0.017, 0.028, Vector3(0.048, -0.018, 0.0), "#EF4444", 8, Vector3(0.0, 0.0, -72.0), false)
	bolt_knob.material_override = make_flat_mat("#EF4444", 0.35, 0.25, "#DC2626", 1.35)
	root.add_child(bolt_group)
	# Fluted heavy barrel + muzzle brake
	var barrel := add_cylinder(root, 0.022, 0.026, 0.72, Vector3(0.0, 0.03, -0.72), "#1E293B", 8, Vector3(90, 0, 0), false)
	barrel.material_override = make_flat_mat("#1E293B", 0.65, 0.35)
	add_box(root, Vector3(0.055, 0.045, 0.09), Vector3(0.0, 0.03, -1.07), "#475569", Vector3.ZERO, false)
	# High-power tactical scope housing + rings
	add_box(root, Vector3(0.03, 0.04, 0.04), Vector3(0.0, 0.06, -0.16), "#0F172A", Vector3.ZERO, false)
	add_box(root, Vector3(0.03, 0.04, 0.04), Vector3(0.0, 0.06, -0.34), "#0F172A", Vector3.ZERO, false)
	var scope := add_cylinder(root, 0.038, 0.032, 0.42, Vector3(0.0, 0.095, -0.26), "#0F172A", 10, Vector3(90, 0, 0), false)
	scope.material_override = make_flat_mat("#0F172A", 0.5, 0.3)
	# Objective lens subtle amber glint
	var lens := add_cylinder(root, 0.044, 0.042, 0.08, Vector3(0.0, 0.095, -0.47), accent_hex, 10, Vector3(90, 0, 0), false)
	lens.material_override = make_flat_mat(accent_hex, 0.4, 0.25)
	# Bipod legs
	add_cylinder(root, 0.008, 0.008, 0.22, Vector3(-0.07, -0.12, -0.58), "#475569", 6, Vector3(12, 0, -25), false)
	add_cylinder(root, 0.008, 0.008, 0.22, Vector3(0.07, -0.12, -0.58), "#475569", 6, Vector3(12, 0, 25), false)
	return root

static func create_rocket_launcher() -> Node3D:
	var root := Node3D.new()
	# Heavy matte olive/gunmetal launch tube along -Z
	var tube := add_cylinder(root, 0.068, 0.068, 1.18, Vector3(0.0, 0.02, -0.24), "#3F4A3C", 12, Vector3(90, 0, 0), false)
	tube.material_override = make_flat_mat("#3F4A3C", 0.35, 0.55)
	# Reinforcing gunmetal bands & amber hazard collar
	for bz in [0.16, -0.22, -0.56]:
		var band := add_cylinder(root, 0.075, 0.075, 0.09, Vector3(0.0, 0.02, bz), "#1E293B", 12, Vector3(90, 0, 0), false)
		band.material_override = make_flat_mat("#1E293B", 0.55, 0.35)
	var hazard := add_cylinder(root, 0.076, 0.076, 0.045, Vector3(0.0, 0.02, -0.66), "#F59E0B", 12, Vector3(90, 0, 0), false)
	hazard.material_override = make_flat_mat("#F59E0B", 0.2, 0.3, "#F59E0B", 0.85)
	# Flared front muzzle blast collar (-Z) & flared rear venturi exhaust (+Z)
	add_cylinder(root, 0.088, 0.070, 0.14, Vector3(0.0, 0.02, -0.86), "#475569", 12, Vector3(90, 0, 0), false)
	add_cylinder(root, 0.070, 0.096, 0.18, Vector3(0.0, 0.02, 0.42), "#0F172A", 12, Vector3(90, 0, 0), false)
	# Side-mounted amber/cyan smart targeting optic pod
	add_box(root, Vector3(0.045, 0.04, 0.08), Vector3(-0.068, 0.055, -0.34), "#0F172A", Vector3.ZERO, false)
	var pod := add_box(root, Vector3(0.068, 0.082, 0.26), Vector3(-0.098, 0.065, -0.36), "#1E293B", Vector3.ZERO, false)
	pod.material_override = make_flat_mat("#1E293B", 0.45, 0.30)
	var optic_cyan := add_cylinder(root, 0.026, 0.026, 0.04, Vector3(-0.098, 0.065, -0.49), "#38BDF8", 10, Vector3(90, 0, 0), false)
	optic_cyan.material_override = make_flat_mat("#38BDF8", 0.2, 0.15, "#38BDF8", 2.4)
	# Tactical pistol grip & forward vertical handle
	add_box(root, Vector3(0.045, 0.14, 0.065), Vector3(0.0, -0.09, -0.14), "#0F172A", Vector3(14, 0, 0), false)
	add_box(root, Vector3(0.040, 0.12, 0.055), Vector3(0.0, -0.08, -0.52), "#0F172A", Vector3(-8, 0, 0), false)
	return root

static func create_pine_tree(scale_mult: float = 1.0, snow_capped: bool = false) -> Node3D:
	var root := Node3D.new()
	add_cylinder(root, 0.22, 0.35, 2.2, Vector3(0, 1.1, 0), "#5C3A21", 5, Vector3.ZERO, false)
	var foliage := "#CBD5E1" if snow_capped else "#1E3A2F"
	add_cylinder(root, 0.0, 2.4, 3.8, Vector3(0, 3.6, 0), "#1E3A2F", 6, Vector3.ZERO, false)
	add_cylinder(root, 0.0, 1.85, 3.2, Vector3(0, 5.5, 0), "#163026", 6, Vector3.ZERO, false)
	add_cylinder(root, 0.0, 1.25, 2.6, Vector3(0, 7.2, 0), foliage, 6, Vector3.ZERO, false)
	root.scale = Vector3.ONE * scale_mult
	return root

static func create_mountain_peak(radius: float, height: float, base_hex: String, cap_hex: String = "") -> Node3D:
	var root := Node3D.new()
	add_cylinder(root, 0.0, radius, height, Vector3(0, height * 0.5, 0), base_hex, 6, Vector3.ZERO, false)
	if cap_hex != "":
		add_cylinder(root, 0.0, radius * 0.38, height * 0.36, Vector3(0, height * 0.83, 0), cap_hex, 6, Vector3.ZERO, false)
	return root

static func create_watchtower(wood_hex: String = "#785334", roof_hex: String = "#475569") -> Node3D:
	var root := Node3D.new()
	# Four legs
	for x in [-2.2, 2.2]:
		for z in [-2.2, 2.2]:
			add_box(root, Vector3(0.45, 9.5, 0.45), Vector3(x, 4.75, z), wood_hex, Vector3.ZERO, true, true, true)
	# Platform deck & low railings
	add_box(root, Vector3(5.6, 0.45, 5.6), Vector3(0, 9.5, 0), wood_hex, Vector3.ZERO, true, true, true)
	add_box(root, Vector3(5.6, 1.1, 0.35), Vector3(0, 10.25, 2.65), roof_hex, Vector3.ZERO, true, true, true)
	# Roof canopy
	add_box(root, Vector3(6.2, 0.45, 6.2), Vector3(0, 13.6, 0), roof_hex, Vector3.ZERO, true, false)
	for x in [-2.4, 2.4]:
		for z in [-2.4, 2.4]:
			add_box(root, Vector3(0.3, 4.0, 0.3), Vector3(x, 11.6, z), wood_hex, Vector3.ZERO, false)
	return root

static func create_truck(body_hex: String = "#57534E", tarp_hex: String = "#78716C") -> Node3D:
	var root := Node3D.new()
	add_box(root, Vector3(3.2, 2.2, 7.6), Vector3(0, 1.8, 0), body_hex, Vector3.ZERO, true, true, true)
	add_box(root, Vector3(3.0, 2.4, 2.6), Vector3(0, 2.7, 2.4), body_hex, Vector3.ZERO, true, true, true)
	add_box(root, Vector3(3.1, 2.1, 4.7), Vector3(0, 3.6, -1.3), tarp_hex, Vector3.ZERO, true, true, true)
	# Wheels
	for x in [-1.65, 1.65]:
		for z in [-2.4, 2.2]:
			add_cylinder(root, 0.85, 0.85, 0.55, Vector3(x, 0.85, z), "#1E293B", 8, Vector3(0, 0, 90), false)
	return root

static func create_helicopter() -> Node3D:
	var root := Node3D.new()
	# Fuselage
	add_box(root, Vector3(3.6, 2.6, 8.8), Vector3(0, 2.2, 0), "#1E293B", Vector3.ZERO, true, true, true)
	# Cockpit glass
	var glass := add_box(root, Vector3(3.1, 1.6, 2.2), Vector3(0, 2.5, 4.2), "#38BDF8", Vector3(-18, 0, 0), false)
	glass.material_override = make_flat_mat("#38BDF8", 0.3, 0.2, "#0284C7", 0.6)
	# Tail boom & vertical fin
	add_box(root, Vector3(1.0, 1.1, 7.2), Vector3(0, 2.6, -7.6), "#334155", Vector3.ZERO, true)
	add_box(root, Vector3(0.4, 2.6, 1.6), Vector3(0, 3.8, -10.8), "#DC2626", Vector3(14, 0, 0), true)
	# Skids
	add_box(root, Vector3(0.25, 0.25, 6.2), Vector3(-1.8, 0.25, 0.4), "#475569", Vector3.ZERO, false)
	add_box(root, Vector3(0.25, 0.25, 6.2), Vector3(1.8, 0.25, 0.4), "#475569", Vector3.ZERO, false)
	# Rotor hub (named so mission script spins it!)
	var rotor := Node3D.new()
	rotor.name = "MainRotor"
	rotor.position = Vector3(0, 3.9, 0.2)
	add_cylinder(rotor, 0.35, 0.4, 0.7, Vector3.ZERO, "#475569", 6, Vector3.ZERO, false)
	add_box(rotor, Vector3(13.5, 0.1, 0.45), Vector3(0, 0.25, 0), "#0F172A", Vector3.ZERO, false)
	add_box(rotor, Vector3(0.45, 0.1, 13.5), Vector3(0, 0.25, 0), "#0F172A", Vector3.ZERO, false)
	root.add_child(rotor)
	return root

static func create_wind_flag(wind_mps: float, pole_height: float = 7.5) -> Node3D:
	var root := Node3D.new()
	add_cylinder(root, 0.12, 0.18, pole_height, Vector3(0, pole_height * 0.5, 0), "#CBD5E1", 6, Vector3.ZERO, false)
	var flag := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.6, 1.35)
	plane.subdivide_width = 8
	plane.subdivide_depth = 2
	flag.mesh = plane
	var dir_sign: float = 1.0 if wind_mps >= 0.0 else -1.0
	flag.position = Vector3(1.8 * dir_sign, pole_height - 0.85, 0.0)
	flag.rotation_degrees = Vector3(90, 0, 0)
	flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float wind_strength = 4.0;
uniform float wind_dir = 1.0;
uniform vec3 flag_color : source_color = vec3(0.86, 0.15, 0.15);

void vertex() {
	float pin = clamp((VERTEX.x * wind_dir + 1.8) / 3.6, 0.0, 1.0);
	float speed = 3.0 + abs(wind_strength) * 1.1;
	float amp = (0.12 + abs(wind_strength) * 0.045) * pin;
	VERTEX.y += sin(TIME * speed - VERTEX.x * 2.2 * wind_dir) * amp;
	VERTEX.z += cos(TIME * speed * 0.8 - VERTEX.x * 1.7 * wind_dir) * amp * 0.45;
}

void fragment() {
	ALBEDO = flag_color;
	ROUGHNESS = 0.85;
	EMISSION = flag_color * 0.18;
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = shader
	smat.set_shader_parameter("wind_strength", wind_mps)
	smat.set_shader_parameter("wind_dir", dir_sign)
	flag.material_override = smat
	root.add_child(flag)
	return root

static func create_lattice_tower(height: float = 18.0) -> Node3D:
	var root := Node3D.new()
	var base_spread := 1.45
	var top_spread := 0.38
	var mid_h := height * 0.5
	for sx_v in [-1.0, 1.0]:
		var sx: float = float(sx_v)
		for sz_v in [-1.0, 1.0]:
			var sz: float = float(sz_v)
			var bx: float = sx * ((base_spread + top_spread) * 0.5)
			var bz: float = sz * ((base_spread + top_spread) * 0.5)
			var tilt_z: float = sx * 4.2
			var tilt_x: float = -sz * 4.2
			add_box(root, Vector3(0.22, height, 0.22), Vector3(bx, mid_h, bz), "#64748B", Vector3(tilt_x, 0.0, tilt_z), false)
	for frac_v in [0.22, 0.48, 0.74]:
		var frac: float = float(frac_v)
		var y: float = height * frac
		var span: float = lerpf(base_spread, top_spread, frac) * 2.0
		add_box(root, Vector3(span, 0.18, 0.18), Vector3(0.0, y, span * 0.5), "#94A3B8", Vector3.ZERO, false)
		add_box(root, Vector3(span, 0.18, 0.18), Vector3(0.0, y, -span * 0.5), "#94A3B8", Vector3.ZERO, false)
		add_box(root, Vector3(0.18, 0.18, span), Vector3(span * 0.5, y, 0.0), "#94A3B8", Vector3.ZERO, false)
		add_box(root, Vector3(0.18, 0.18, span), Vector3(-span * 0.5, y, 0.0), "#94A3B8", Vector3.ZERO, false)
	# Cross-arm & mast spire
	add_box(root, Vector3(4.6, 0.22, 0.22), Vector3(0.0, height * 0.88, 0.0), "#DC2626", Vector3.ZERO, false)
	add_cylinder(root, 0.06, 0.14, 3.6, Vector3(0.0, height + 1.6, 0.0), "#CBD5E1", 6, Vector3.ZERO, false)
	var beacon := add_box(root, Vector3(0.32, 0.32, 0.32), Vector3(0.0, height + 3.4, 0.0), "#EF4444", Vector3.ZERO, false)
	beacon.material_override = make_flat_mat("#EF4444", 0.0, 0.2, "#EF4444", 3.0)
	return root

static func create_sandbag_wall(width: float = 6.0) -> Node3D:
	var root := Node3D.new()
	add_box(root, Vector3(width, 1.35, 1.45), Vector3(0.0, 0.68, 0.0), "#8C6843", Vector3.ZERO, true, true, true)
	var count := maxi(3, roundi(width / 1.15))
	var step := width / float(count)
	for i in range(count):
		var bx := -width * 0.5 + step * (float(i) + 0.5)
		add_box(root, Vector3(step * 0.88, 0.42, 1.55), Vector3(bx, 1.48, 0.0), "#A67C52", Vector3(0.0, (i % 2) * 3.0 - 1.5, 0.0), false)
	return root

static func create_shipping_container(hex: String = "#1E3A8A") -> Node3D:
	var root := Node3D.new()
	add_box(root, Vector3(11.0, 5.2, 5.0), Vector3(0.0, 2.6, 0.0), hex, Vector3.ZERO, true, true, true)
	var rib_col := Color(hex).darkened(0.28).to_html(false)
	for rx in [-4.4, -2.2, 0.0, 2.2, 4.4]:
		add_box(root, Vector3(0.35, 4.8, 5.16), Vector3(rx, 2.6, 0.0), rib_col, Vector3.ZERO, false)
	add_box(root, Vector3(11.2, 0.28, 5.18), Vector3(0.0, 5.12, 0.0), "#334155", Vector3.ZERO, false)
	return root

static func create_armored_vehicle(body_hex: String = "#4B5320", accent_hex: String = "#334155") -> Node3D:
	var root := Node3D.new()
	# Faces +Z so atan2(move.x, move.z) aligns front along travel direction
	# Armored chassis & rear hull
	add_box(root, Vector3(2.8, 0.75, 7.6), Vector3(0.0, 1.12, 0.0), accent_hex, Vector3.ZERO, false)
	add_box(root, Vector3(2.75, 1.65, 4.6), Vector3(0.0, 2.25, -1.35), body_hex, Vector3.ZERO, false)
	# Sloped armored cab & windshield
	add_box(root, Vector3(2.65, 1.35, 2.0), Vector3(0.0, 2.15, 1.65), body_hex, Vector3.ZERO, false)
	add_box(root, Vector3(2.2, 0.45, 0.18), Vector3(0.0, 2.35, 2.66), "#0F172A", Vector3(-12.0, 0.0, 0.0), false)
	# Front engine hood & bullbar grille
	add_box(root, Vector3(2.45, 0.95, 1.65), Vector3(0.0, 1.68, 3.05), accent_hex, Vector3.ZERO, false)
	add_box(root, Vector3(2.55, 0.65, 0.28), Vector3(0.0, 1.38, 3.92), "#1E293B", Vector3.ZERO, false)
	# Dual headlights
	for hx in [-0.88, 0.88]:
		var hl := add_box(root, Vector3(0.36, 0.24, 0.16), Vector3(hx, 1.55, 3.96), "#FEF08A", Vector3.ZERO, false)
		hl.material_override = make_flat_mat("#FEF08A", 0.0, 0.2, "#FDE68A", 3.5)
	# Roof hatch & amber convoy beacon
	add_box(root, Vector3(1.1, 0.22, 1.1), Vector3(0.0, 3.12, -0.8), accent_hex, Vector3.ZERO, false)
	var beacon := add_box(root, Vector3(0.28, 0.26, 0.28), Vector3(0.0, 3.02, 1.5), "#F59E0B", Vector3.ZERO, false)
	beacon.material_override = make_flat_mat("#F59E0B", 0.0, 0.2, "#FBBF24", 3.2)
	# Side armor skirts
	for sx in [-1.42, 1.42]:
		add_box(root, Vector3(0.14, 0.72, 4.2), Vector3(sx, 2.05, -1.3), accent_hex, Vector3.ZERO, false)
	# 4 heavy off-road wheels (front axle at z = +2.65, rear axle at z = -2.25)
	for wx in [-1.42, 1.42]:
		for wz in [2.65, -2.25]:
			add_cylinder(root, 0.78, 0.78, 0.54, Vector3(wx, 0.78, wz), "#0F172A", 10, Vector3(0.0, 0.0, 90.0), false)
			add_cylinder(root, 0.42, 0.42, 0.58, Vector3(wx, 0.78, wz), "#475569", 8, Vector3(0.0, 0.0, 90.0), false)
	return root
