class_name MissionSceneBase
extends Node3D

## Builds all 5 distinct low-poly 3D tactical dioramas directly in Godot 4.x
## with calibrated sightlines (140m–275m), single DirectionalLight3D, WorldEnvironment fog/sky,
## wind flags, and mission-specific props (spotlight, rain, helicopter, trucks, bunkers).

var mission_index: int = 0
var sniper_vantage_pos: Vector3 = Vector3(0.0, 26.0, 0.0)
var theater_look_pos: Vector3 = Vector3(0.0, 4.0, -140.0)
var wind_mps: float = 2.0

var _spotlight_pivot: Node3D = null
var _helicopter_rotor: Node3D = null
var _radar_dish: Node3D = null
var _strobe_lights: Array[MeshInstance3D] = []
var _convoy_units: Array[TargetUnit] = []
var _fx_clock: float = 0.0

func build_mission(p_index: int) -> void:
	mission_index = p_index
	var data := MissionData.get_mission(p_index)
	wind_mps = float(data["wind_mps"])
	_spotlight_pivot = null
	_helicopter_rotor = null
	_radar_dish = null
	_strobe_lights.clear()
	_convoy_units.clear()

	match p_index:
		0:
			_build_mission_01_alpine()
		1:
			_build_mission_02_desert()
		2:
			_build_mission_03_forest()
		3:
			_build_mission_04_night()
		4:
			_build_mission_05_convoy()

func _process(delta: float) -> void:
	_fx_clock += delta
	if _spotlight_pivot:
		# Sweeps across transformer bays every ~5 seconds
		_spotlight_pivot.rotation_degrees.y = sin(_fx_clock * 1.25) * 34.0
	if _helicopter_rotor:
		_helicopter_rotor.rotate_y(delta * 16.0)
	if _radar_dish:
		_radar_dish.rotate_y(delta * 1.35)
	if not _strobe_lights.is_empty():
		var on := fmod(_fx_clock, 0.9) < 0.25
		for s in _strobe_lights:
			s.visible = on

func _setup_sky_and_light(
	top_hex: String,
	horizon_hex: String,
	ground_hex: String,
	sun_hex: String,
	sun_energy: float,
	sun_rot_deg: Vector3,
	fog_hex: String,
	fog_density: float,
	ambient_energy: float = 0.45,
	rim_hex: String = "#93C5FD",
	rim_energy: float = 0.34
) -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(top_hex)
	sky_mat.sky_horizon_color = Color(horizon_hex)
	sky_mat.ground_bottom_color = Color(ground_hex)
	sky_mat.ground_horizon_color = Color(horizon_hex).darkened(0.25)
	sky_mat.sun_angle_max = 18.0
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = ambient_energy
	env.fog_enabled = true
	env.fog_light_color = Color(fog_hex)
	env.fog_density = fog_density
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(sun_hex)
	sun.light_energy = sun_energy
	sun.rotation_degrees = sun_rot_deg
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 320.0
	add_child(sun)

	# Shadow-free rim/back fill light for crisp low-poly silhouette separation at 140m–275m
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(rim_hex)
	rim.light_energy = rim_energy
	rim.rotation_degrees = Vector3(-18.0, sun_rot_deg.y + 155.0, 0.0)
	rim.shadow_enabled = false
	add_child(rim)

func _add_vantage_ledge(hex: String) -> void:
	LowPolyBuilder.add_box(self, Vector3(16.0, 24.0, 14.0), Vector3(0.0, 12.0, 4.0), hex, Vector3.ZERO, false, false)

func _add_target(kind: String, variant: String, pos: Vector3, patrol: Array[Vector3] = [], speed: float = 0.0, pause: float = 0.0, civ_label: String = "a non-target NPC") -> TargetUnit:
	var t := TargetUnit.new()
	t.civilian_label = civ_label
	add_child(t)
	t.setup(kind, variant, pos, patrol, speed, pause)
	return t

# ---------------------------------------------------------------------------
# MISSION 01: COLD ZERO — Alpine Training Base (140m, 2 m/s E, stationary)
# ---------------------------------------------------------------------------
func _build_mission_01_alpine() -> void:
	sniper_vantage_pos = Vector3(0.0, 26.0, 0.0)
	theater_look_pos = Vector3(0.0, 2.25, -140.0)
	_setup_sky_and_light("#38BDF8", "#FDE68A", "#1E3A2F", "#FEF3C7", 0.72, Vector3(-28, 38, 0), "#CBD5E1", 0.0022, 0.30, "#BAE6FD", 0.20)
	_add_vantage_ledge("#475569")

	# Snow-dusted valley floor & concrete firing range pad
	LowPolyBuilder.add_box(self, Vector3(260, 2, 320), Vector3(0, -1, -150), "#7B8FA6", Vector3.ZERO, false, true)
	LowPolyBuilder.add_box(self, Vector3(44, 0.6, 26), Vector3(0, 0.3, -140), "#475569", Vector3.ZERO, false, true)
	# Concrete bunker, flanking sandbag walls & wooden watchtower (center sweep sightline stays open)
	LowPolyBuilder.add_box(self, Vector3(10, 4.2, 6), Vector3(-13.5, 2.1, -143), "#475569", Vector3.ZERO, true, true, true)
	var sb_l := LowPolyBuilder.create_sandbag_wall(6.5)
	sb_l.position = Vector3(-9.5, 0.6, -133.5)
	add_child(sb_l)
	var sb_r := LowPolyBuilder.create_sandbag_wall(6.5)
	sb_r.position = Vector3(9.5, 0.6, -133.5)
	add_child(sb_r)
	var tower := LowPolyBuilder.create_watchtower("#785334", "#334155")
	tower.position = Vector3(13.5, 0, -142)
	add_child(tower)
	# Lattice radio mast beside Command Target
	var mast := LowPolyBuilder.create_lattice_tower(17.0)
	mast.position = Vector3(-3.6, 0.6, -142.5)
	add_child(mast)
	# Wind flags
	var flag1 := LowPolyBuilder.create_wind_flag(wind_mps, 8.5)
	flag1.position = Vector3(7.5, 0, -135)
	add_child(flag1)
	var flag2 := LowPolyBuilder.create_wind_flag(wind_mps, 6.5)
	flag2.position = Vector3(-14.0, 0, -125)
	add_child(flag2)

	# Framing mountains & pine trees
	var peaks := [
		Vector4(-78, 0, -210, 56), Vector4(-22, 0, -245, 74), Vector4(36, 0, -235, 68),
		Vector4(88, 0, -195, 58), Vector4(-92, 0, -135, 42), Vector4(96, 0, -130, 46)
	]
	for p in peaks:
		var m := LowPolyBuilder.create_mountain_peak(p.w * 0.72, p.w, "#475569", "#F1F5F9")
		m.position = Vector3(p.x, p.y, p.z)
		add_child(m)

	var pine_coords := [
		Vector3(-26, 0, -122), Vector3(-34, 0, -138), Vector3(-22, 0, -155),
		Vector3(24, 0, -126), Vector3(32, 0, -148), Vector3(20, 0, -162),
		Vector3(-42, 0, -165), Vector3(44, 0, -162), Vector3(0, 0, -172)
	]
	for pt in pine_coords:
		var tree := LowPolyBuilder.create_pine_tree(1.4, true)
		tree.position = pt
		add_child(tree)

	# Primary stationary Command Target (Crimson Vest) beside the radio mast + 2 non-target perimeter sentries
	_add_target("primary", "crimson_vest", Vector3(0.4, 0.6, -140.0))
	_add_target("civilian", "perimeter_sentry", Vector3(-8.2, 0.6, -139.0), [], 0.0, 0.0, "a perimeter sentry")
	_add_target("civilian", "perimeter_sentry", Vector3(9.0, 0.6, -140.5), [], 0.0, 0.0, "a perimeter sentry")

# ---------------------------------------------------------------------------
# MISSION 02: RED TIE PROTOCOL — Desert Diplomatic Outpost (185m, -5 m/s W)
# ---------------------------------------------------------------------------
func _build_mission_02_desert() -> void:
	sniper_vantage_pos = Vector3(0.0, 30.0, 0.0)
	theater_look_pos = Vector3(0.0, 2.05, -185.0)
	# Muted sandstone & golden dusk palette to prevent Filmic overexposure
	_setup_sky_and_light("#7C3A1D", "#D98A4E", "#4A2814", "#FDE2B8", 0.88, Vector3(-24, -42, 0), "#B88655", 0.0014, 0.34, "#E2A673", 0.22)
	_add_vantage_ledge("#6E3F1E")

	# Grounded sandstone canyon floor & courtyard pad
	LowPolyBuilder.add_box(self, Vector3(300, 2, 360), Vector3(0, -1, -180), "#9A6338", Vector3.ZERO, false, true)
	LowPolyBuilder.add_box(self, Vector3(66, 0.4, 24), Vector3(0, 0.2, -185), "#B07D50", Vector3.ZERO, false, true)

	# Two tactical supply trucks framing the courtyard patrol lane
	var truck_l := LowPolyBuilder.create_truck("#57534E", "#785334")
	truck_l.position = Vector3(-17.5, 0.4, -186.0)
	truck_l.rotation_degrees.y = 78.0
	add_child(truck_l)

	var truck_r := LowPolyBuilder.create_truck("#57534E", "#785334")
	truck_r.position = Vector3(17.5, 0.4, -186.0)
	truck_r.rotation_degrees.y = -82.0
	add_child(truck_r)

	# Sandbag walls & fuel drums
	var sb_l := LowPolyBuilder.create_sandbag_wall(7.0)
	sb_l.position = Vector3(-8.2, 0.4, -176.5)
	add_child(sb_l)
	var sb_r := LowPolyBuilder.create_sandbag_wall(7.0)
	sb_r.position = Vector3(8.8, 0.4, -176.5)
	add_child(sb_r)
	for dx in [-12.5, -11.3, 11.5, 12.7]:
		LowPolyBuilder.add_cylinder(self, 0.55, 0.55, 1.5, Vector3(dx, 1.15, -182.0), "#B91C1C", 8, Vector3.ZERO, false)

	# Wind flag blowing West (-5 m/s)
	var flag := LowPolyBuilder.create_wind_flag(wind_mps, 9.0)
	flag.position = Vector3(0.0, 0.4, -194.0)
	add_child(flag)

	# Sandstone canyon mesas
	var mesas := [
		Vector4(-85, 0, -245, 58), Vector4(-25, 0, -275, 66), Vector4(42, 0, -260, 62),
		Vector4(92, 0, -220, 52), Vector4(-96, 0, -165, 44), Vector4(98, 0, -165, 48)
	]
	for m in mesas:
		var mesa := LowPolyBuilder.create_mountain_peak(m.w * 0.8, m.w, "#6E3F1E", "#854D27")
		mesa.position = Vector3(m.x, m.y, m.z)
		add_child(mesa)

	# Primary Target: Courier in White Shirt, RED TIE & Silver Briefcase
	_add_target("primary", "red_tie_courier", Vector3(-6.0, 0.4, -185.0), [Vector3(-10.5, 0.4, -185.0), Vector3(10.5, 0.4, -185.0)], 2.3, 1.1)
	# Non-Target Fuel Mechanics & Dark-Suited Guards — hitting any fails mission!
	_add_target("civilian", "yellow_mechanic", Vector3(-14.2, 0.4, -181.0), [], 0.0, 0.0, "a fuel mechanic")
	_add_target("civilian", "yellow_mechanic", Vector3(14.0, 0.4, -181.0), [], 0.0, 0.0, "a fuel mechanic")
	_add_target("civilian", "dark_guard", Vector3(-11.5, 0.4, -189.0), [], 0.0, 0.0, "a diplomatic guard")
	_add_target("civilian", "dark_guard", Vector3(11.5, 0.4, -189.0), [], 0.0, 0.0, "a diplomatic guard")

# ---------------------------------------------------------------------------
# MISSION 03: MISTWATCH — Forest Observation Point (210m, 4 m/s E, cover + rain)
# ---------------------------------------------------------------------------
func _build_mission_03_forest() -> void:
	sniper_vantage_pos = Vector3(0.0, 32.0, 0.0)
	theater_look_pos = Vector3(0.0, 7.45, -210.0)
	_setup_sky_and_light("#334155", "#64748B", "#0F172A", "#94A3B8", 0.95, Vector3(-35, 25, 0), "#64748B", 0.0034, 0.55, "#CBD5E1", 0.32)
	_add_vantage_ledge("#1E3A2F")

	# Coniferous forest floor
	LowPolyBuilder.add_box(self, Vector3(320, 2, 380), Vector3(0, -1, -200), "#1E3A2F", Vector3.ZERO, false, true)

	# Elevated wooden radar catwalk at 210m
	LowPolyBuilder.add_box(self, Vector3(26.0, 0.6, 4.4), Vector3(0, 5.5, -210), "#785334", Vector3.ZERO, true, true, true)
	for px in [-11.5, -4.0, 4.0, 11.5]:
		LowPolyBuilder.add_box(self, Vector3(0.55, 5.5, 0.55), Vector3(px, 2.75, -210), "#5C3A21", Vector3.ZERO, true, true, true)
	# Solid wooden cover panels on left & right of catwalk (blocks bullets!)
	LowPolyBuilder.add_box(self, Vector3(7.2, 3.4, 0.6), Vector3(-8.8, 7.5, -207.8), "#5C3A21", Vector3.ZERO, true, true, true)
	LowPolyBuilder.add_box(self, Vector3(7.2, 3.4, 0.6), Vector3(8.8, 7.5, -207.8), "#5C3A21", Vector3.ZERO, true, true, true)
	# Open center glowing radar console & spinning radar dish
	LowPolyBuilder.add_box(self, Vector3(2.4, 1.4, 1.4), Vector3(0, 6.5, -211.2), "#334155", Vector3.ZERO, true, true, true)
	var screen := LowPolyBuilder.add_box(self, Vector3(1.6, 0.75, 0.16), Vector3(0, 7.35, -210.55), "#10B981", Vector3(-18.0, 0.0, 0.0), false)
	screen.material_override = LowPolyBuilder.make_flat_mat("#10B981", 0.0, 0.2, "#10B981", 2.4)
	_radar_dish = Node3D.new()
	_radar_dish.position = Vector3(0.0, 9.6, -212.5)
	LowPolyBuilder.add_cylinder(_radar_dish, 0.25, 0.25, 2.4, Vector3(0.0, -1.2, 0.0), "#475569", 6, Vector3.ZERO, false)
	LowPolyBuilder.add_cylinder(_radar_dish, 2.2, 0.35, 1.2, Vector3(0.0, 0.0, 0.0), "#CBD5E1", 10, Vector3(52.0, 0.0, 0.0), false)
	add_child(_radar_dish)

	var flag := LowPolyBuilder.create_wind_flag(wind_mps, 9.5)
	flag.position = Vector3(14.5, 0, -206)
	add_child(flag)

	# Dense pine framing
	for x in range(-58, 62, 14):
		if abs(x) < 16:
			continue
		var t1 := LowPolyBuilder.create_pine_tree(2.2, false)
		t1.position = Vector3(float(x), 0, -195.0 - fmod(abs(float(x)) * 3.7, 35.0))
		add_child(t1)
		var t2 := LowPolyBuilder.create_pine_tree(2.5, false)
		t2.position = Vector3(float(x) * 1.15, 0, -238.0)
		add_child(t2)

	# Lightweight rain streaks near camera
	var rain := CPUParticles3D.new()
	rain.amount = 65
	rain.lifetime = 0.75
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(12.0, 2.0, 12.0)
	rain.direction = Vector3(0.25, -1.0, 0.0)
	rain.spread = 4.0
	rain.initial_velocity_min = 26.0
	rain.initial_velocity_max = 32.0
	var rmesh := BoxMesh.new()
	rmesh.size = Vector3(0.03, 0.85, 0.03)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.75, 0.85, 0.95, 0.45)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmesh.material = rmat
	rain.mesh = rmesh
	rain.position = sniper_vantage_pos + Vector3(0, 8, -14)
	add_child(rain)

	# Recon Specialist patrols behind cover panels, pausing briefly at ends and crossing open center window
	_add_target("primary", "recon_beacon", Vector3(-1.5, 5.8, -210.0), [Vector3(-10.5, 5.8, -210.0), Vector3(10.5, 5.8, -210.0)], 3.4, 1.4)

# ---------------------------------------------------------------------------
# MISSION 04: DARK CIRCUIT — Night Substation (240m, -7 m/s W, thermal decoys)
# ---------------------------------------------------------------------------
func _build_mission_04_night() -> void:
	sniper_vantage_pos = Vector3(0.0, 34.0, 0.0)
	theater_look_pos = Vector3(0.0, 5.15, -240.0)
	_setup_sky_and_light("#020617", "#1E1B4B", "#020617", "#6366F1", 0.55, Vector3(-40, 30, 0), "#0F172A", 0.0020, 0.28, "#38BDF8", 0.42)
	_add_vantage_ledge("#0F172A")

	# Industrial yard floor
	LowPolyBuilder.add_box(self, Vector3(340, 2, 420), Vector3(0, -1, -220), "#0F172A", Vector3.ZERO, false, true)
	LowPolyBuilder.add_box(self, Vector3(64, 0.5, 32), Vector3(0, 0.25, -240), "#1E293B", Vector3.ZERO, false, true)

	# Transformer bays & corrugated shipping containers
	var cont_l := LowPolyBuilder.create_shipping_container("#1E3A8A")
	cont_l.position = Vector3(-18.5, 0.0, -243.0)
	add_child(cont_l)
	var cont_r := LowPolyBuilder.create_shipping_container("#7F1D1D")
	cont_r.position = Vector3(18.5, 0.0, -243.0)
	add_child(cont_r)
	for tx in [-11.0, 11.0]:
		LowPolyBuilder.add_cylinder(self, 1.6, 1.8, 7.5, Vector3(tx, 3.75, -246), "#334155", 8, Vector3.ZERO, true)
		var coil := LowPolyBuilder.add_cylinder(self, 2.1, 2.1, 0.6, Vector3(tx, 6.2, -246), "#38BDF8", 8, Vector3.ZERO, false)
		coil.material_override = LowPolyBuilder.make_flat_mat("#38BDF8", 0.3, 0.2, "#38BDF8", 2.4)

	# Elevated steel catwalk
	LowPolyBuilder.add_box(self, Vector3(28, 0.6, 3.8), Vector3(0, 3.2, -240), "#334155", Vector3.ZERO, true, true, true)

	# Rotating security searchlight tower with translucent beam cone
	LowPolyBuilder.add_box(self, Vector3(2.2, 16.0, 2.2), Vector3(0, 8.0, -254), "#1E293B", Vector3.ZERO, false)
	_spotlight_pivot = Node3D.new()
	_spotlight_pivot.position = Vector3(0, 15.5, -253)
	add_child(_spotlight_pivot)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.4
	cm.bottom_radius = 7.5
	cm.height = 24.0
	cm.radial_segments = 12
	cone.mesh = cm
	cone.position = Vector3(0, -6.5, 10.5)
	cone.rotation_degrees = Vector3(-56, 0, 0)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.95, 0.96, 0.72, 0.22)
	cmat.emission_enabled = true
	cmat.emission = Color("#FEF08A")
	cmat.emission_energy_multiplier = 1.4
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cone.material_override = cmat
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spotlight_pivot.add_child(cone)
	var spot := SpotLight3D.new()
	spot.light_color = Color("#FEF08A")
	spot.light_energy = 8.0
	spot.spot_range = 34.0
	spot.spot_angle = 22.0
	spot.rotation_degrees = Vector3(-56, 0, 0)
	spot.shadow_enabled = false
	_spotlight_pivot.add_child(spot)

	var flag := LowPolyBuilder.create_wind_flag(wind_mps, 9.5)
	flag.position = Vector3(-16.0, 0.5, -232.0)
	add_child(flag)

	# Primary: Thermal Saboteur (bright yellow-orange silhouette) on upper catwalk
	_add_target("primary", "thermal_saboteur", Vector3(-6.0, 3.5, -240.0), [Vector3(-12.0, 3.5, -240.0), Vector3(12.0, 3.5, -240.0)], 3.8, 0.5)
	# Two cold dark guard decoys patrolling ground yard (hitting fails!)
	_add_target("civilian", "cold_decoy", Vector3(-7.0, 0.5, -233.5), [Vector3(-12.0, 0.5, -233.5), Vector3(-2.5, 0.5, -233.5)], 2.0, 0.5, "a substation guard")
	_add_target("civilian", "cold_decoy", Vector3(7.0, 0.5, -233.5), [Vector3(2.5, 0.5, -233.5), Vector3(12.0, 0.5, -233.5)], 2.0, 0.5, "a substation guard")

# ---------------------------------------------------------------------------
# MISSION 05: IRON CONVOY — Desert Sunset Canyon Highway (385m, -11 m/s W)
# ---------------------------------------------------------------------------
func _build_mission_05_convoy() -> void:
	sniper_vantage_pos = Vector3(0.0, 44.0, 0.0)
	theater_look_pos = Vector3(0.0, 2.2, -385.0)
	_setup_sky_and_light("#0F172A", "#EA580C", "#451A03", "#FBBF24", 1.15, Vector3(-14, 155, 0), "#9A3412", 0.0011, 0.36, "#FB7185", 0.34)
	_add_vantage_ledge("#451A03")

	# Desert canyon valley floor & elevated highway asphalt at 385m
	LowPolyBuilder.add_box(self, Vector3(420, 2, 520), Vector3(0, -1, -260), "#7C4A26", Vector3.ZERO, false, true)
	LowPolyBuilder.add_box(self, Vector3(240, 0.8, 18), Vector3(0, 0.0, -385), "#1E293B", Vector3.ZERO, false, true)
	for lx in range(-105, 110, 14):
		var dash := LowPolyBuilder.add_box(self, Vector3(6.5, 0.08, 0.45), Vector3(float(lx), 0.44, -385.0), "#F59E0B", Vector3.ZERO, false)
		dash.material_override = LowPolyBuilder.make_flat_mat("#F59E0B", 0.1, 0.5, "#F59E0B", 0.35)
	# Low front road curb (keeps wheels unobstructed) & far rear jersey barrier
	LowPolyBuilder.add_box(self, Vector3(240, 0.45, 0.6), Vector3(0, 0.25, -376.2), "#64748B", Vector3.ZERO, false, true)
	LowPolyBuilder.add_box(self, Vector3(240, 1.35, 0.8), Vector3(0, 0.85, -393.8), "#475569", Vector3.ZERO, true, true, true)

	# Heavy west-whipping (-11 m/s W) wind flags framing highway
	var flag1 := LowPolyBuilder.create_wind_flag(wind_mps, 11.5)
	flag1.position = Vector3(-28.0, 0.4, -374.5)
	add_child(flag1)
	var flag2 := LowPolyBuilder.create_wind_flag(wind_mps, 11.5)
	flag2.position = Vector3(28.0, 0.4, -374.5)
	add_child(flag2)

	# Towering silhouetted sunset canyon mesas behind the highway
	var peaks := [
		Vector4(-125, -10, -430, 86), Vector4(-45, -10, -455, 102), Vector4(42, -10, -445, 96), Vector4(122, -10, -425, 82)
	]
	for p in peaks:
		var m := LowPolyBuilder.create_mountain_peak(p.w * 0.78, p.w, "#451A03", "#7C2D12")
		m.position = Vector3(p.x, p.y, p.z)
		add_child(m)

	# 3-vehicle armored convoy racing across canyon highway (CENTER VIP truck is the rocket target!)
	var escort_back := _add_target(
		"bodyguard",
		"armored_escort_vehicle",
		Vector3(-20.0, 0.4, -387.0),
		[Vector3(-48.0, 0.4, -387.0), Vector3(16.0, 0.4, -387.0)],
		5.6,
		0.2
	)
	var vip_center := _add_target(
		"primary",
		"armored_lead_vehicle",
		Vector3(-4.0, 0.4, -385.0),
		[Vector3(-32.0, 0.4, -385.0), Vector3(32.0, 0.4, -385.0)],
		5.6,
		0.2
	)
	var escort_front := _add_target(
		"bodyguard",
		"armored_escort_vehicle",
		Vector3(12.0, 0.4, -383.0),
		[Vector3(-16.0, 0.4, -383.0), Vector3(48.0, 0.4, -383.0)],
		5.6,
		0.2
	)
	_convoy_units = [escort_back, vip_center, escort_front]

func halt_convoy() -> void:
	for u in _convoy_units:
		if is_instance_valid(u):
			u.halt_motion()

# ---------------------------------------------------------------------------
# MAIN MENU BACKDROP: Golden-Hour Sunset Helipad & Hovering Extraction Chopper
# ---------------------------------------------------------------------------
func build_menu_helipad_diorama() -> void:
	wind_mps = 9.0
	_spotlight_pivot = null
	_radar_dish = null
	_convoy_units.clear()
	sniper_vantage_pos = Vector3(0.0, 38.0, 0.0)
	theater_look_pos = Vector3(0.0, 2.45, -275.0)
	_setup_sky_and_light("#0F172A", "#DC2626", "#1E1B4B", "#FBBF24", 1.6, Vector3(-12, 165, 0), "#7C2D12", 0.0016, 0.42, "#FB7185", 0.44)
	_add_vantage_ledge("#1E293B")

	LowPolyBuilder.add_box(self, Vector3(58, 34, 40), Vector3(0, -17, -275), "#1E293B", Vector3.ZERO, false, true)
	LowPolyBuilder.add_box(self, Vector3(46, 0.8, 30), Vector3(0, 0.4, -275), "#334155", Vector3.ZERO, false, true)
	var pad := LowPolyBuilder.add_cylinder(self, 11.5, 11.5, 0.25, Vector3(10.0, 0.9, -277.0), "#F59E0B", 16, Vector3.ZERO, false)
	pad.material_override = LowPolyBuilder.make_flat_mat("#F59E0B", 0.2, 0.6, "#F59E0B", 0.45)
	for hx in [6.8, 13.2]:
		var hbar := LowPolyBuilder.add_box(self, Vector3(1.1, 0.12, 8.5), Vector3(hx, 1.05, -277.0), "#FEF08A", Vector3.ZERO, false)
		hbar.material_override = LowPolyBuilder.make_flat_mat("#FEF08A", 0.0, 0.4, "#FBBF24", 1.2)
	var hcross := LowPolyBuilder.add_box(self, Vector3(6.4, 0.12, 1.1), Vector3(10.0, 1.05, -277.0), "#FEF08A", Vector3.ZERO, false)
	hcross.material_override = LowPolyBuilder.make_flat_mat("#FEF08A", 0.0, 0.4, "#FBBF24", 1.2)

	_strobe_lights.clear()
	for sx in [-18.0, 22.0]:
		for sz in [-263.0, -287.0]:
			var st := LowPolyBuilder.add_box(self, Vector3(0.8, 0.8, 0.8), Vector3(sx, 1.3, sz), "#DC2626", Vector3.ZERO, false)
			st.material_override = LowPolyBuilder.make_flat_mat("#DC2626", 0.0, 0.2, "#EF4444", 4.0)
			_strobe_lights.append(st)

	var chopper := LowPolyBuilder.create_helicopter()
	chopper.name = "ExtractionChopper"
	chopper.position = Vector3(12.5, 1.0, -278.0)
	chopper.rotation_degrees.y = -40.0
	add_child(chopper)
	_helicopter_rotor = chopper.get_node_or_null("MainRotor")

	var flag1 := LowPolyBuilder.create_wind_flag(wind_mps, 10.5)
	flag1.position = Vector3(-19.0, 0.8, -267.0)
	add_child(flag1)
	var flag2 := LowPolyBuilder.create_wind_flag(wind_mps, 10.5)
	flag2.position = Vector3(4.0, 0.8, -264.0)
	add_child(flag2)

	var peaks := [
		Vector4(-95, -20, -330, 88), Vector4(-28, -20, -355, 105), Vector4(48, -20, -345, 96), Vector4(108, -20, -315, 82)
	]
	for p in peaks:
		var m := LowPolyBuilder.create_mountain_peak(p.w * 0.72, p.w, "#0F172A", "#450A0A")
		m.position = Vector3(p.x, p.y, p.z)
		add_child(m)
