extends Node

## Root controller for DEADSHOT — ONE PERFECT BULLET (720x1080 Mobile Portrait).
## Orchestrates WorldContainer (Mission 01..05), SniperRig, BulletCamera,
## full-screen one-button touch/mouse/spacebar input, and all 4 tactical UI screens.

const CHAMFER := TacticalUI.ChamferButton

var world_container: Node3D
var current_mission_node: MissionSceneBase = null
var sniper_rig: SniperController
var bullet_camera: Camera3D
var menu_camera: Camera3D
var _menu_rifle_fg: Node3D = null
var _menu_chopper: Node3D = null

var ui_layer: CanvasLayer
var touch_catcher: Control
var thermal_rect: ColorRect
var thermal_mat: ShaderMaterial
var scope_overlay: ScopeOverlay

# 4 Core UI Panels + Settings & Pause Drawers
var main_menu_panel: Control
var level_select_panel: Control
var settings_drawer: Control
var briefing_panel: Control
var hud_panel: Control
var pause_panel: Control
var result_panel: Control

# Main Menu dynamic widgets
var menu_deploy_btn: TacticalUI.ChamferButton
var menu_stars_lbl: Label
var _ctrl_pills: Array[PanelContainer] = []
var _ctrl_pill_labels: Array[Label] = []
var _menu_pulse_clock: float = 0.0

# Level Select dynamic widgets
var topo_map_layer: TacticalUI.TopographicMapLayer
var lvl_stars_lbl: Label
var lvl_rifle_lbl: Label
var lvl_rifle_sil: TacticalUI.RifleSilhouetteControl
var lvl_cards_box: VBoxContainer
var lvl_cards: Array[TacticalUI.LevelCardButton] = []
var lvl_deploy_btn: TacticalUI.ChamferButton
var _selected_mission_idx: int = 0
var _radar_transitioning: bool = false

# Briefing / Target Info dynamic widgets
var brief_banner_title: Label
var brief_level_lbl: Label
var brief_recon_card: TacticalUI.TargetReconCard
var brief_text_lbl: Label
var brief_deploy_btn: TacticalUI.ChamferButton
var _brief_full_text: String = ""
var _brief_typed_chars: float = 0.0
var _brief_typing: bool = false
var _brief_clock: float = 0.0
var _brief_chev_l: Label
var _brief_chev_r: Label

# Gameplay HUD widgets
var hud_mission_lbl: Label
var hud_wind_lbl: Label
var hud_compass_ctrl: Control
var hud_ammo_ctrl: Control
var hud_timer_lbl: Label
var hud_prompt_lbl: Label
var hud_fatigue_badge: TacticalUI.EmojiReactionBadge
var hud_telemetry_box: PanelContainer
var hud_telemetry_badge: TacticalUI.EmojiReactionBadge
var hud_telemetry_lbl: Label
var hud_weapon_lbl: Label
var _hud_yaw_deg: float = 0.0
var _fatigue_stage: int = 0

# Result Screen widgets
var res_backdrop: TacticalUI.CompletionCardBackdrop
var res_header_lbl: Label
var res_rank_lbl: Label
var res_comedy_panel: PanelContainer
var res_comedy_emoji: TacticalUI.EmojiReactionBadge
var res_comedy_lbl: Label
var res_rows_box: VBoxContainer
var res_fail_lbl: Label
var res_star_controls: Array[Control] = []
var res_unlock_panel: Control
var res_unlock_lbl: Label
var res_unlock_rifle_sil: TacticalUI.RifleSilhouetteControl
var res_epilogue_panel: PanelContainer
var res_epilogue_lbl: Label
var res_next_btn: TacticalUI.ChamferButton

# Settings widgets
var btn_audio_toggle: TacticalUI.ChamferButton
var btn_sfx_toggle: TacticalUI.ChamferButton
var btn_cam_toggle: TacticalUI.ChamferButton

var _menu_orbit_angle: float = 0.0
var _active_bullet: BulletSimulation = null
var _telemetry_tween: Tween = null
var _ammo_cur: int = 2
var _ammo_max: int = 2

func _ready() -> void:
	Engine.time_scale = 1.0
	_setup_3d_world()
	_setup_ui()
	_connect_signals()

	_load_mission_world(4, true)
	GameManager.set_state(GameManager.GameState.MENU)

func _setup_3d_world() -> void:
	world_container = Node3D.new()
	world_container.name = "WorldContainer"
	add_child(world_container)

	sniper_rig = SniperController.new()
	sniper_rig.name = "SniperRig"
	add_child(sniper_rig)

	bullet_camera = Camera3D.new()
	bullet_camera.name = "BulletCamera"
	bullet_camera.fov = 42.0
	bullet_camera.near = 0.1
	bullet_camera.far = 900.0
	add_child(bullet_camera)

	menu_camera = Camera3D.new()
	menu_camera.name = "MenuCamera"
	menu_camera.fov = 48.0
	menu_camera.near = 0.12
	menu_camera.far = 900.0
	add_child(menu_camera)

	# Dark sniper rifle silhouette planted vertically in lower-left foreground on Main Menu camera
	_menu_rifle_fg = LowPolyBuilder.create_sniper_rifle("csr99_phantom")
	_menu_rifle_fg.name = "MenuRifleForeground"
	_menu_rifle_fg.position = Vector3(-0.26, -0.36, -1.52)
	_menu_rifle_fg.rotation_degrees = Vector3(84.0, 18.0, -4.0)
	_menu_rifle_fg.scale = Vector3(1.18, 1.18, 1.18)
	_set_node_silhouette_mat(_menu_rifle_fg, "#0B1220")
	menu_camera.add_child(_menu_rifle_fg)

func _set_node_silhouette_mat(node: Node, hex: String) -> void:
	var mat := LowPolyBuilder.make_flat_mat(hex, 0.35, 0.62)
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for c in node.get_children():
		_set_node_silhouette_mat(c, hex)

func _connect_signals() -> void:
	GameManager.state_changed.connect(_on_state_changed)
	GameManager.mission_loaded.connect(_on_mission_loaded)
	GameManager.ammo_changed.connect(_on_ammo_changed)
	GameManager.timer_updated.connect(_on_timer_updated)
	GameManager.telemetry_popup.connect(_on_telemetry_popup)
	GameManager.mission_finished.connect(_on_mission_finished)

	sniper_rig.aim_state_updated.connect(_on_aim_state_updated)
	sniper_rig.shot_fired.connect(_on_shot_fired)

func _process(delta: float) -> void:
	# Live golden-hour sunset helipad background animation on Menu
	if GameManager.current_state == GameManager.GameState.MENU and menu_camera:
		_menu_orbit_angle += delta * 0.18
		var cam_pos := Vector3(-16.0 + sin(_menu_orbit_angle) * 7.5, 13.5 + cos(_menu_orbit_angle * 0.7) * 1.4, -242.0 + cos(_menu_orbit_angle) * 4.5)
		menu_camera.global_position = cam_pos
		menu_camera.look_at(Vector3(6.5, 5.2, -278.0), Vector3.UP)
		if _menu_chopper and is_instance_valid(_menu_chopper):
			_menu_chopper.position.y = 4.2 + sin(_menu_orbit_angle * 4.2) * 0.45

	# Sequential highlight pulse on Main Menu 3 control pills
	if main_menu_panel and main_menu_panel.visible and not _ctrl_pills.is_empty():
		_menu_pulse_clock += delta
		var active_pill := int(floor(_menu_pulse_clock / 1.15)) % 3
		for i in range(_ctrl_pills.size()):
			var pill := _ctrl_pills[i]
			var is_lit := (i == active_pill)
			var sb := pill.get_theme_stylebox("panel") as StyleBoxFlat
			if sb:
				sb.border_color = Color("#38BDF8") if is_lit else Color("#334155")
				sb.bg_color = Color(0.08, 0.16, 0.26, 0.94) if is_lit else Color(0.05, 0.09, 0.16, 0.84)

	# Briefing typewriter reveal + animated chevrons
	if briefing_panel and briefing_panel.visible:
		_brief_clock += delta
		var chev_alpha := 0.45 + 0.55 * absf(sin(_brief_clock * 4.5))
		if _brief_chev_l:
			_brief_chev_l.modulate.a = chev_alpha
		if _brief_chev_r:
			_brief_chev_r.modulate.a = chev_alpha
		if _brief_typing:
			_brief_typed_chars += delta * 58.0
			var n := mini(_brief_full_text.length(), int(_brief_typed_chars))
			var cursor := "_" if fmod(_brief_clock * 2.4, 1.0) < 0.55 else " "
			brief_text_lbl.text = _brief_full_text.substr(0, n) + cursor
			if n >= _brief_full_text.length():
				_brief_typing = false
		else:
			var cursor := "_" if fmod(_brief_clock * 2.0, 1.0) < 0.5 else ""
			brief_text_lbl.text = _brief_full_text + cursor

# ---------------------------------------------------------------------------
# UI STYLE HELPERS
# ---------------------------------------------------------------------------
func _make_panel_style(bg_hex: String, alpha: float = 0.88, border_hex: String = "#334155", radius: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	var c := Color(bg_hex)
	c.a = alpha
	sb.bg_color = c
	sb.border_color = Color(border_hex)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb

func _make_label(text: String, font_size: int = 22, hex: String = "#F8FAFC", align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, word_wrap: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if word_wrap else TextServer.AUTOWRAP_OFF
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", Color(hex))
	return lbl

func _make_gradient_scrim(c_top: Color, c_bot: Color) -> TextureRect:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([c_top, c_bot])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	tex.width = 4
	tex.height = 64
	var tex_rect := TextureRect.new()
	tex_rect.texture = tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tex_rect

func _make_glass_backdrop(tint: Color, blur_px: float = 3.8, sheen: float = 0.055) -> ColorRect:
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := load("res://assets/shaders/ui_glass.gdshader") as Shader
	if sh:
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("tint_color", tint)
		mat.set_shader_parameter("blur_px", blur_px)
		mat.set_shader_parameter("sheen_strength", sheen)
		rect.material = mat
	else:
		rect.color = tint
	return rect

func _open_modal_animated(panel: Control) -> void:
	panel.visible = true
	var sz := panel.size if panel.size.x > 1.0 else Vector2(640.0, 820.0)
	panel.pivot_offset = sz * 0.5
	panel.scale = Vector2(0.94, 0.94)
	panel.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(panel, "modulate:a", 1.0, 0.16).set_ease(Tween.EASE_OUT)

func _setup_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "UILayer"
	add_child(ui_layer)

	touch_catcher = Control.new()
	touch_catcher.name = "TouchInputCatcher"
	touch_catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	touch_catcher.gui_input.connect(_on_touch_catcher_input)
	ui_layer.add_child(touch_catcher)

	thermal_rect = ColorRect.new()
	thermal_rect.name = "ThermalScopeLayer"
	thermal_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	thermal_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tshader := load("res://assets/shaders/thermal_scope.gdshader") as Shader
	if tshader:
		thermal_mat = ShaderMaterial.new()
		thermal_mat.shader = tshader
		thermal_rect.material = thermal_mat
	thermal_rect.visible = false
	ui_layer.add_child(thermal_rect)

	scope_overlay = ScopeOverlay.new()
	scope_overlay.name = "ScopeOverlay"
	scope_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(scope_overlay)

	_build_hud_ui()
	_build_pause_ui()
	_build_briefing_ui()
	_build_result_ui()
	_build_main_menu_ui()
	_build_level_select_ui()
	_build_settings_drawer()

# ---------------------------------------------------------------------------
# 1. MAIN SCREEN UI (Matches 1 Main Screen UI.mp4)
# ---------------------------------------------------------------------------
func _build_main_menu_ui() -> void:
	main_menu_panel = Control.new()
	main_menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_menu_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_layer.add_child(main_menu_panel)

	var top_scrim := _make_gradient_scrim(Color(0.03, 0.05, 0.10, 0.88), Color(0.03, 0.05, 0.10, 0.0))
	top_scrim.anchor_left = 0.0
	top_scrim.anchor_right = 1.0
	top_scrim.anchor_top = 0.0
	top_scrim.anchor_bottom = 0.42
	main_menu_panel.add_child(top_scrim)

	var bot_scrim := _make_gradient_scrim(Color(0.03, 0.05, 0.10, 0.0), Color(0.03, 0.05, 0.10, 0.92))
	bot_scrim.anchor_left = 0.0
	bot_scrim.anchor_right = 1.0
	bot_scrim.anchor_top = 0.58
	bot_scrim.anchor_bottom = 1.0
	main_menu_panel.add_child(bot_scrim)

	var vb := VBoxContainer.new()
	vb.anchor_left = 0.055
	vb.anchor_right = 0.945
	vb.anchor_top = 0.025
	vb.anchor_bottom = 0.965
	vb.add_theme_constant_override("separation", 10)
	main_menu_panel.add_child(vb)

	# Top Bar: Operator badge left + Settings gear & Menu icons right
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	vb.add_child(top_bar)

	var op_badge := Control.new()
	op_badge.custom_minimum_size = Vector2(54, 54)
	op_badge.draw.connect(func() -> void:
		TacticalUI.draw_chamfer_box(op_badge, Rect2(Vector2.ZERO, op_badge.size), Color("#1E293B"), Color("#475569"), 1.6, 8, 8, 8, 8)
		op_badge.draw_circle(Vector2(27, 22), 10.0, Color("#CBD5E1"))
		op_badge.draw_colored_polygon(PackedVector2Array([Vector2(14, 44), Vector2(18, 33), Vector2(36, 33), Vector2(40, 44)]), Color("#94A3B8"))
		op_badge.draw_circle(Vector2(45, 45), 5.0, Color("#22C55E"))
	)
	top_bar.add_child(op_badge)

	var op_vb := VBoxContainer.new()
	op_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	op_vb.add_theme_constant_override("separation", 0)
	op_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(op_vb)
	op_vb.add_child(_make_label("DEADSHOT", 19, "#F8FAFC", HORIZONTAL_ALIGNMENT_LEFT))
	menu_stars_lbl = _make_label("★ 0/15  •  M40-A5 Tactical", 14, "#38BDF8", HORIZONTAL_ALIGNMENT_LEFT)
	op_vb.add_child(menu_stars_lbl)

	var gear_btn := CHAMFER.new("", "dark", 50.0, 18, false)
	gear_btn.custom_minimum_size = Vector2(54, 50)
	gear_btn.chamfer_px = 8.0
	gear_btn.icon_kind = "gear"
	gear_btn.pressed.connect(func() -> void:
		AudioManager.unlock_web_audio()
		AudioManager.play_sfx("ui_click")
		_refresh_settings_drawer()
		_open_modal_animated(settings_drawer)
	)
	top_bar.add_child(gear_btn)

	var menu_icon_btn := CHAMFER.new("", "dark", 50.0, 18, false)
	menu_icon_btn.custom_minimum_size = Vector2(54, 50)
	menu_icon_btn.chamfer_px = 8.0
	menu_icon_btn.icon_kind = "menu"
	menu_icon_btn.pressed.connect(func() -> void:
		AudioManager.unlock_web_audio()
		AudioManager.play_sfx("ui_click")
		_open_level_select()
	)
	top_bar.add_child(menu_icon_btn)

	# Pill badge
	var badge_pill := PanelContainer.new()
	badge_pill.custom_minimum_size = Vector2(300, 34)
	badge_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := _make_panel_style("#0F172A", 0.88, "#64748B", 18)
	bsb.set_border_width_all(1)
	bsb.content_margin_left = 18
	bsb.content_margin_right = 18
	bsb.content_margin_top = 5
	bsb.content_margin_bottom = 5
	badge_pill.add_theme_stylebox_override("panel", bsb)
	vb.add_child(badge_pill)
	var badge_lbl := _make_label("SLAPJAM #3  •  ONE BUTTON", 15, "#F8FAFC")
	badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_pill.add_child(badge_lbl)

	# DEADSHOT Title with animated amber crosshair reticle integrated as 'O'
	var title_reticle := TacticalUI.TitleReticleHeader.new()
	vb.add_child(title_reticle)
	vb.add_child(_make_label("——  ONE PERFECT BULLET  ——", 20, "#E2E8F0"))

	# Center window left open so the sunset helipad + hovering chopper + vertical sniper rifle pop!
	var center_spacer := Control.new()
	center_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(center_spacer)

	# 3 Sleek cyan-numbered horizontal pills
	_ctrl_pills.clear()
	_ctrl_pill_labels.clear()
	var pills_row := HBoxContainer.new()
	pills_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pills_row.add_theme_constant_override("separation", 8)
	vb.add_child(pills_row)
	for item in [
		["1", "HOLD TO ZOOM"],
		["2", "DRAG TO AIM"],
		["3", "RELEASE TO FIRE"],
	]:
		var pill := PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var psb := _make_panel_style("#0D1524", 0.86, "#334155", 16)
		psb.set_border_width_all(1)
		psb.content_margin_left = 8
		psb.content_margin_right = 8
		psb.content_margin_top = 7
		psb.content_margin_bottom = 7
		pill.add_theme_stylebox_override("panel", psb)
		pills_row.add_child(pill)
		_ctrl_pills.append(pill)

		var phb := HBoxContainer.new()
		phb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		phb.alignment = BoxContainer.ALIGNMENT_CENTER
		phb.add_theme_constant_override("separation", 6)
		pill.add_child(phb)

		var num_badge := PanelContainer.new()
		num_badge.custom_minimum_size = Vector2(28, 28)
		num_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		num_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		num_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var nsb := _make_panel_style("#06B6D4", 1.0, "#38BDF8", 14)
		nsb.set_border_width_all(0)
		nsb.content_margin_left = 0
		nsb.content_margin_right = 0
		nsb.content_margin_top = 0
		nsb.content_margin_bottom = 0
		num_badge.add_theme_stylebox_override("panel", nsb)
		phb.add_child(num_badge)
		var num_lbl := _make_label(item[0], 14, "#04111D")
		num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num_badge.add_child(num_lbl)

		var plbl := _make_label(item[1], 14, "#F8FAFC")
		plbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		phb.add_child(plbl)
		_ctrl_pill_labels.append(plbl)

	vb.add_child(_make_label("TOUCH & DRAG  •  LEFT CLICK & DRAG  •  SPACEBAR", 14, "#CBD5E1"))

	# Bottom thumb-zone: Oversized chamfered amber DEPLOY MISSION + MISSIONS / SETTINGS
	menu_deploy_btn = CHAMFER.new("DEPLOY MISSION", "amber", 82.0, 26, true)
	menu_deploy_btn.pressed.connect(func() -> void:
		AudioManager.unlock_web_audio()
		AudioManager.play_sfx("ui_click")
		GameManager.start_mission(SaveManager.unlocked_mission_index)
	)
	vb.add_child(menu_deploy_btn)

	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 14)
	vb.add_child(bot_row)

	var missions_btn := CHAMFER.new("MISSIONS", "dark", 68.0, 21, false)
	missions_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	missions_btn.pressed.connect(func() -> void:
		AudioManager.unlock_web_audio()
		AudioManager.play_sfx("ui_click")
		_open_level_select()
	)
	bot_row.add_child(missions_btn)

	var settings_btn := CHAMFER.new("SETTINGS", "dark", 68.0, 21, false)
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.pressed.connect(func() -> void:
		AudioManager.unlock_web_audio()
		AudioManager.play_sfx("ui_click")
		_refresh_settings_drawer()
		_open_modal_animated(settings_drawer)
	)
	bot_row.add_child(settings_btn)

# ---------------------------------------------------------------------------
# 2. LEVEL SELECT & POST-DEPLOY RADAR TRANSITION (3-Video Mashup)
# ---------------------------------------------------------------------------
func _build_level_select_ui() -> void:
	level_select_panel = Control.new()
	level_select_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	level_select_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	level_select_panel.visible = false
	ui_layer.add_child(level_select_panel)

	topo_map_layer = TacticalUI.TopographicMapLayer.new()
	level_select_panel.add_child(topo_map_layer)

	var vb := VBoxContainer.new()
	vb.anchor_left = 0.055
	vb.anchor_right = 0.945
	vb.anchor_top = 0.025
	vb.anchor_bottom = 0.965
	vb.add_theme_constant_override("separation", 12)
	level_select_panel.add_child(vb)

	# Top Bar: Title + Total Stars + Equipped Rifle Silhouette Card
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	vb.add_child(top_bar)

	var star_box := PanelContainer.new()
	star_box.custom_minimum_size = Vector2(124, 48)
	var sbs := _make_panel_style("#0E1728", 0.92, "#334155", 10)
	sbs.content_margin_left = 12
	sbs.content_margin_right = 12
	sbs.content_margin_top = 6
	sbs.content_margin_bottom = 6
	star_box.add_theme_stylebox_override("panel", sbs)
	top_bar.add_child(star_box)
	var shb := HBoxContainer.new()
	shb.alignment = BoxContainer.ALIGNMENT_CENTER
	shb.add_theme_constant_override("separation", 6)
	star_box.add_child(shb)
	var star_icon := _make_label("★", 20, "#FBBF24")
	star_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shb.add_child(star_icon)
	lvl_stars_lbl = _make_label("0 / 15", 19, "#F8FAFC")
	lvl_stars_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shb.add_child(lvl_stars_lbl)

	var rifle_card := PanelContainer.new()
	rifle_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rcsb := _make_panel_style("#0E1728", 0.92, "#475569", 10)
	rcsb.content_margin_top = 6
	rcsb.content_margin_bottom = 6
	rifle_card.add_theme_stylebox_override("panel", rcsb)
	top_bar.add_child(rifle_card)
	var rhb := HBoxContainer.new()
	rhb.add_theme_constant_override("separation", 10)
	rifle_card.add_child(rhb)
	lvl_rifle_sil = TacticalUI.RifleSilhouetteControl.new("m40_standard", Color("#F8FAFC"))
	lvl_rifle_sil.custom_minimum_size = Vector2(126, 36)
	rhb.add_child(lvl_rifle_sil)
	lvl_rifle_lbl = _make_label("M40-A5", 16, "#FDE68A", HORIZONTAL_ALIGNMENT_RIGHT)
	lvl_rifle_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rhb.add_child(lvl_rifle_lbl)

	vb.add_child(_make_label("OPERATION MAP  •  SELECT DEPLOYMENT", 16, "#94A3B8"))

	# 5 Chamfered Level Cards stacked 05 -> 01 bottom-to-top over the dotted amber connector line
	lvl_cards_box = VBoxContainer.new()
	lvl_cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lvl_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	lvl_cards_box.add_theme_constant_override("separation", 16)
	lvl_cards_box.resized.connect(_sync_topo_connector_points)
	vb.add_child(lvl_cards_box)

	# Bottom bar: DEPLOY SELECTED + BACK
	var bot_bar := HBoxContainer.new()
	bot_bar.add_theme_constant_override("separation", 12)
	vb.add_child(bot_bar)

	lvl_deploy_btn = CHAMFER.new("DEPLOY SELECTED", "amber", 74.0, 23, true)
	lvl_deploy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvl_deploy_btn.pressed.connect(_on_level_deploy_pressed)
	bot_bar.add_child(lvl_deploy_btn)

	var back_btn := CHAMFER.new("BACK", "white", 74.0, 21, false)
	back_btn.custom_minimum_size = Vector2(180, 74)
	back_btn.pressed.connect(func() -> void:
		if _radar_transitioning:
			return
		AudioManager.play_sfx("ui_click")
		level_select_panel.visible = false
	)
	bot_bar.add_child(back_btn)

func _open_level_select() -> void:
	_radar_transitioning = false
	topo_map_layer.radar_active = false
	topo_map_layer.radar_progress = 0.0
	_selected_mission_idx = clampi(SaveManager.unlocked_mission_index, 0, MissionData.get_mission_count() - 1)
	_refresh_level_select()
	_open_modal_animated(level_select_panel)
	call_deferred("_sync_topo_connector_points")

func _refresh_level_select() -> void:
	lvl_stars_lbl.text = "%d / 15" % SaveManager.get_total_stars()
	var w := MissionData.get_weapon_for_unlocked(SaveManager.highest_completed_mission)
	lvl_rifle_lbl.text = str(w["name"]).to_upper()
	lvl_rifle_sil.set_weapon(str(w["id"]))

	for c in lvl_cards_box.get_children():
		c.queue_free()
	lvl_cards.clear()
	lvl_cards.resize(MissionData.get_mission_count())

	# Ordered 05 at top down to 01 at bottom (bottom-to-top progression path)
	for i in range(MissionData.get_mission_count() - 1, -1, -1):
		var m := MissionData.get_mission(i)
		var unlocked := i <= SaveManager.unlocked_mission_index
		var stars: int = SaveManager.mission_stars[i] if unlocked else 0
		var card := TacticalUI.LevelCardButton.new(m, unlocked, i == _selected_mission_idx, stars)
		var m_idx := i
		card.pressed.connect(func() -> void:
			if _radar_transitioning:
				return
			if not unlocked:
				AudioManager.play_sfx("scope_click", -8.0, 0.72)
				return
			AudioManager.play_sfx("ui_click")
			_select_level_card(m_idx)
		)
		lvl_cards_box.add_child(card)
		lvl_cards[i] = card
	lvl_deploy_btn.disabled = _selected_mission_idx > SaveManager.unlocked_mission_index

func _select_level_card(idx: int) -> void:
	_selected_mission_idx = clampi(idx, 0, MissionData.get_mission_count() - 1)
	for i in range(lvl_cards.size()):
		if lvl_cards[i]:
			lvl_cards[i].set_selected(i == _selected_mission_idx)
	topo_map_layer.selected_index = _selected_mission_idx
	topo_map_layer.queue_redraw()
	lvl_deploy_btn.disabled = _selected_mission_idx > SaveManager.unlocked_mission_index

func _sync_topo_connector_points() -> void:
	var pts: Array[float] = []
	for i in range(lvl_cards.size()):
		if lvl_cards[i]:
			var r := lvl_cards[i].get_global_rect()
			pts.append(r.position.y + r.size.y * 0.5)
	topo_map_layer.card_centers_y = pts
	topo_map_layer.selected_index = _selected_mission_idx
	topo_map_layer.queue_redraw()

func _on_level_deploy_pressed() -> void:
	if _radar_transitioning or _selected_mission_idx > SaveManager.unlocked_mission_index:
		return
	_radar_transitioning = true
	_sync_topo_connector_points()
	AudioManager.unlock_web_audio()
	AudioManager.play_sfx("scope_click", -2.0, 1.15)
	topo_map_layer.radar_active = true
	topo_map_layer.radar_progress = 0.0
	var tw := create_tween()
	tw.tween_property(topo_map_layer, "radar_progress", 1.0, 0.95).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		topo_map_layer.radar_active = false
		_radar_transitioning = false
		level_select_panel.visible = false
		GameManager.start_mission(_selected_mission_idx)
	)

# ---------------------------------------------------------------------------
# 3. TARGET INFO / MISSION BRIEFING UI (Matches Target info/1 target info.mp4)
# ---------------------------------------------------------------------------
func _build_briefing_ui() -> void:
	briefing_panel = Control.new()
	briefing_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	briefing_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	briefing_panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventScreenTouch and ev.pressed:
			sniper_rig.mark_touch_activity()
			_deploy_from_briefing_ui()
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_deploy_from_briefing_ui()
	)
	ui_layer.add_child(briefing_panel)

	var bg := _make_glass_backdrop(Color(0.03, 0.06, 0.11, 0.64), 4.0, 0.05)
	briefing_panel.add_child(bg)

	var scanlines := TacticalUI.ScanlineOverlay.new()
	briefing_panel.add_child(scanlines)

	var vb := VBoxContainer.new()
	vb.anchor_left = 0.05
	vb.anchor_right = 0.95
	vb.anchor_top = 0.02
	vb.anchor_bottom = 0.975
	vb.add_theme_constant_override("separation", 9)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	briefing_panel.add_child(vb)

	# Top cyan-bordered MISSION BRIEFING banner with animated chevrons & warning triangle
	var banner := PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bn_sb := _make_panel_style("#0B1626", 0.90, "#38BDF8", 6)
	bn_sb.content_margin_top = 8
	bn_sb.content_margin_bottom = 8
	banner.add_theme_stylebox_override("panel", bn_sb)
	vb.add_child(banner)

	var bhb := HBoxContainer.new()
	bhb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bhb.add_theme_constant_override("separation", 10)
	banner.add_child(bhb)

	_brief_chev_l = _make_label(">>", 24, "#38BDF8")
	bhb.add_child(_brief_chev_l)

	var b_mid := VBoxContainer.new()
	b_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_mid.add_theme_constant_override("separation", 0)
	bhb.add_child(b_mid)
	brief_banner_title = _make_label("MISSION BRIEFING", 27, "#67E8F9")
	b_mid.add_child(brief_banner_title)
	b_mid.add_child(_make_label("SPECTRE-9 // ENCRYPTED UPLINK", 13, "#BAE6FD"))

	var tri := Control.new()
	tri.custom_minimum_size = Vector2(36, 32)
	tri.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tri.draw.connect(func() -> void:
		var pts := PackedVector2Array([Vector2(18, 3), Vector2(33, 29), Vector2(3, 29), Vector2(18, 3)])
		tri.draw_polyline(pts, Color("#38BDF8"), 2.4, true)
		tri.draw_line(Vector2(18, 11), Vector2(18, 20), Color("#38BDF8"), 2.4)
		tri.draw_circle(Vector2(18, 24), 1.6, Color("#38BDF8"))
	)
	bhb.add_child(tri)

	_brief_chev_r = _make_label("<<", 24, "#38BDF8")
	bhb.add_child(_brief_chev_r)

	# Amber-gold level banner (full horizontal bar)
	var lvl_bar := PanelContainer.new()
	lvl_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvl_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lsb := _make_panel_style("#18202E", 0.94, "#F59E0B", 4)
	lsb.content_margin_left = 18
	lsb.content_margin_right = 18
	lsb.content_margin_top = 6
	lsb.content_margin_bottom = 6
	lvl_bar.add_theme_stylebox_override("panel", lsb)
	vb.add_child(lvl_bar)
	brief_level_lbl = _make_label("LEVEL 01: COLD ZERO", 22, "#FBBF24")
	lvl_bar.add_child(brief_level_lbl)

	# Center Frosted-Glass TARGET RECON Card
	brief_recon_card = TacticalUI.TargetReconCard.new()
	vb.add_child(brief_recon_card)

	# BRIEFING Dossier Box with typewriter text, green live-uplink dot & animated audio waveform
	var dossier := PanelContainer.new()
	dossier.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dossier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dsb := _make_panel_style("#0D1524", 0.90, "#475569", 6)
	dsb.content_margin_top = 8
	dsb.content_margin_bottom = 8
	dossier.add_theme_stylebox_override("panel", dsb)
	vb.add_child(dossier)

	var dvb := VBoxContainer.new()
	dvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dvb.add_theme_constant_override("separation", 5)
	dossier.add_child(dvb)

	var d_hdr := HBoxContainer.new()
	d_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dvb.add_child(d_hdr)
	d_hdr.add_child(_make_label("BRIEFING", 17, "#E2E8F0", HORIZONTAL_ALIGNMENT_LEFT))
	var d_sp := Control.new()
	d_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d_hdr.add_child(d_sp)
	var live_dot := Control.new()
	live_dot.custom_minimum_size = Vector2(16, 16)
	live_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live_dot.draw.connect(func() -> void:
		live_dot.draw_rect(Rect2(2, 2, 12, 12), Color("#22C55E"), true)
	)
	d_hdr.add_child(live_dot)

	brief_text_lbl = _make_label("", 18, "#E2E8F0", HORIZONTAL_ALIGNMENT_LEFT, true)
	brief_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dvb.add_child(brief_text_lbl)

	var wave_row := HBoxContainer.new()
	wave_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave_row.add_theme_constant_override("separation", 8)
	dvb.add_child(wave_row)
	wave_row.add_child(_make_label("▶", 14, "#38BDF8"))
	wave_row.add_child(TacticalUI.AudioWaveformControl.new())

	# Bottom glowing amber TAP / PRESS SPACE TO DEPLOY button with pulsing brackets
	brief_deploy_btn = CHAMFER.new("TAP / PRESS SPACE TO DEPLOY", "amber", 72.0, 23, true)
	brief_deploy_btn.pulse_brackets = true
	brief_deploy_btn.pressed.connect(_deploy_from_briefing_ui)
	vb.add_child(brief_deploy_btn)

func _deploy_from_briefing_ui() -> void:
	if GameManager.current_state != GameManager.GameState.BRIEFING:
		return
	AudioManager.unlock_web_audio()
	AudioManager.play_sfx("ui_click")
	GameManager.deploy_from_briefing()

# ---------------------------------------------------------------------------
# 4. GAMEPLAY HUD (Preserved cleanly with Brass Cartridges & ScopeOverlay)
# ---------------------------------------------------------------------------
func _build_hud_ui() -> void:
	hud_panel = Control.new()
	hud_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud_panel)

	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 18
	top_bar.offset_right = -18
	top_bar.offset_top = 18
	top_bar.offset_bottom = 104
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_stylebox_override("panel", _make_panel_style("#0F172A", 0.84, "#475569", 12))
	hud_panel.add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 8)
	top_bar.add_child(hbox)

	hud_mission_lbl = _make_label("L-01", 21, "#FBBF24", HORIZONTAL_ALIGNMENT_LEFT)
	hud_mission_lbl.custom_minimum_size = Vector2(56, 0)
	hbox.add_child(hud_mission_lbl)

	hud_wind_lbl = _make_label("WIND >> 2 m/s", 17, "#38BDF8", HORIZONTAL_ALIGNMENT_LEFT)
	hud_wind_lbl.custom_minimum_size = Vector2(138, 0)
	hbox.add_child(hud_wind_lbl)

	hud_compass_ctrl = Control.new()
	hud_compass_ctrl.custom_minimum_size = Vector2(118, 44)
	hud_compass_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_compass_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_compass_ctrl.draw.connect(_draw_compass_strip)
	hbox.add_child(hud_compass_ctrl)

	hud_ammo_ctrl = Control.new()
	hud_ammo_ctrl.custom_minimum_size = Vector2(118, 44)
	hud_ammo_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_ammo_ctrl.draw.connect(_draw_ammo_cartridges)
	hbox.add_child(hud_ammo_ctrl)

	var pause_btn := CHAMFER.new("II", "dark", 52.0, 20, false)
	pause_btn.custom_minimum_size = Vector2(54, 52)
	pause_btn.chamfer_px = 8.0
	pause_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_btn.pressed.connect(_open_pause_menu)
	hbox.add_child(pause_btn)

	hud_weapon_lbl = _make_label("M40-A5 Tactical", 17, "#94A3B8", HORIZONTAL_ALIGNMENT_LEFT)
	hud_weapon_lbl.anchor_left = 0.0
	hud_weapon_lbl.anchor_right = 0.5
	hud_weapon_lbl.offset_left = 26
	hud_weapon_lbl.offset_top = 112
	hud_weapon_lbl.offset_bottom = 142
	hud_panel.add_child(hud_weapon_lbl)

	hud_timer_lbl = _make_label("", 26, "#EF4444", HORIZONTAL_ALIGNMENT_RIGHT)
	hud_timer_lbl.anchor_left = 0.5
	hud_timer_lbl.anchor_right = 1.0
	hud_timer_lbl.offset_right = -26
	hud_timer_lbl.offset_top = 108
	hud_timer_lbl.offset_bottom = 148
	hud_panel.add_child(hud_timer_lbl)

	hud_telemetry_box = PanelContainer.new()
	hud_telemetry_box.anchor_left = 0.06
	hud_telemetry_box.anchor_right = 0.94
	hud_telemetry_box.offset_top = 172
	hud_telemetry_box.offset_bottom = 248
	hud_telemetry_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_telemetry_box.add_theme_stylebox_override("panel", _make_panel_style("#0B1324", 0.94, "#FBBF24", 16))
	hud_telemetry_box.visible = false
	hud_panel.add_child(hud_telemetry_box)

	var tel_hb := HBoxContainer.new()
	tel_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tel_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	tel_hb.add_theme_constant_override("separation", 12)
	hud_telemetry_box.add_child(tel_hb)

	hud_telemetry_badge = TacticalUI.EmojiReactionBadge.new(50.0, "COOL_SHADES")
	hud_telemetry_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tel_hb.add_child(hud_telemetry_badge)

	hud_telemetry_lbl = _make_label("", 22, "#FBBF24", HORIZONTAL_ALIGNMENT_CENTER, true)
	hud_telemetry_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_telemetry_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tel_hb.add_child(hud_telemetry_lbl)

	var bot_panel := PanelContainer.new()
	bot_panel.anchor_left = 0.05
	bot_panel.anchor_right = 0.95
	bot_panel.anchor_top = 1.0
	bot_panel.anchor_bottom = 1.0
	bot_panel.offset_top = -110
	bot_panel.offset_bottom = -26
	bot_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_panel.add_theme_stylebox_override("panel", _make_panel_style("#0F172A", 0.80, "#F59E0B", 14))
	hud_panel.add_child(bot_panel)

	var prompt_hb := HBoxContainer.new()
	prompt_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_hb.add_theme_constant_override("separation", 10)
	bot_panel.add_child(prompt_hb)

	hud_fatigue_badge = TacticalUI.EmojiReactionBadge.new(40.0, "SWEAT_PANIC")
	hud_fatigue_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud_fatigue_badge.visible = false
	prompt_hb.add_child(hud_fatigue_badge)

	hud_prompt_lbl = _make_label("HOLD & DRAG ANYWHERE TO AIM", 20, "#F8FAFC", HORIZONTAL_ALIGNMENT_CENTER)
	hud_prompt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_hb.add_child(hud_prompt_lbl)

func _draw_ammo_cartridges() -> void:
	if not hud_ammo_ctrl:
		return
	var sz := hud_ammo_ctrl.size
	var count := maxi(1, _ammo_max)
	var spacing := minf(22.0, (sz.x - 14.0) / float(maxi(1, count)))
	var total_w := float(count - 1) * spacing
	var start_x := sz.x - 14.0 - total_w
	var cy := sz.y * 0.5
	for i in range(count):
		var live := i < _ammo_cur
		var cx := start_x + float(i) * spacing
		TacticalUI.draw_brass_cartridge(hud_ammo_ctrl, Vector2(cx, cy), 30.0, live, -8.0)

func _draw_compass_strip() -> void:
	if not hud_compass_ctrl:
		return
	var sz := hud_compass_ctrl.size
	var cx := sz.x * 0.5
	var cy := sz.y * 0.5
	var w := maxf(80.0, sz.x - 16.0)
	hud_compass_ctrl.draw_rect(Rect2(cx - w * 0.5, cy - 15.0, w, 30.0), Color(0.03, 0.06, 0.12, 0.72), true)
	hud_compass_ctrl.draw_rect(Rect2(cx - w * 0.5, cy - 15.0, w, 30.0), Color(0.28, 0.38, 0.52, 0.65), false, 1.0)
	var offset_px := clampf(-_hud_yaw_deg * 2.2, -w * 0.36, w * 0.36)
	for i in range(-4, 5):
		var tx := cx + float(i) * (w * 0.095) + offset_px * 0.25
		if tx > cx - w * 0.45 and tx < cx + w * 0.45:
			var th := 7.0 if (i % 2 == 0) else 4.0
			hud_compass_ctrl.draw_line(Vector2(tx, cy - 14.0), Vector2(tx, cy - 14.0 + th), Color("#94A3B8"), 1.3)
	var font := ThemeDB.fallback_font
	if font:
		hud_compass_ctrl.draw_string(font, Vector2(cx - w * 0.36, cy + 9.0), "W", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#CBD5E1"))
		hud_compass_ctrl.draw_string(font, Vector2(cx + w * 0.28, cy + 9.0), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#CBD5E1"))
	var px := cx + offset_px
	var tri := PackedVector2Array([Vector2(px, cy - 2.0), Vector2(px - 5.0, cy + 7.0), Vector2(px + 5.0, cy + 7.0)])
	hud_compass_ctrl.draw_colored_polygon(tri, Color("#38BDF8"))

func _build_pause_ui() -> void:
	pause_panel = Control.new()
	pause_panel.name = "PauseOverlay"
	pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_panel.visible = false
	ui_layer.add_child(pause_panel)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.08, 0.78)
	pause_panel.add_child(dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.14
	card.anchor_right = 0.86
	card.anchor_top = 0.30
	card.anchor_bottom = 0.70
	card.add_theme_stylebox_override("panel", _make_panel_style("#0F172A", 0.96, "#F59E0B", 18))
	pause_panel.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)
	vb.add_child(_make_label("MISSION PAUSED", 28, "#FBBF24"))

	var resume_btn := CHAMFER.new("RESUME", "amber", 68.0, 22, true)
	resume_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_close_pause_menu()
	)
	vb.add_child(resume_btn)

	var restart_btn := CHAMFER.new("RESTART MISSION", "dark", 60.0, 19, false)
	restart_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_close_pause_menu()
		GameManager.start_mission(GameManager.current_mission_index)
	)
	vb.add_child(restart_btn)

	var menu_btn := CHAMFER.new("MAIN MENU", "dark", 60.0, 19, false)
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_close_pause_menu()
		GameManager.return_to_menu()
	)
	vb.add_child(menu_btn)

func _open_pause_menu() -> void:
	if GameManager.current_state != GameManager.GameState.AIMING:
		return
	sniper_rig.clear_input_state()
	AudioManager.play_sfx("ui_click")
	get_tree().paused = true
	_open_modal_animated(pause_panel)

func _close_pause_menu() -> void:
	if pause_panel:
		pause_panel.visible = false
	get_tree().paused = false
	sniper_rig.clear_input_state()

# ---------------------------------------------------------------------------
# 5. LEVEL COMPLETION & MISSION FAILED UI (Matches Level Completion/1 level completion.mp4)
# ---------------------------------------------------------------------------
func _build_result_ui() -> void:
	result_panel = Control.new()
	result_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	result_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_layer.add_child(result_panel)

	var bg := _make_glass_backdrop(Color(0.02, 0.04, 0.08, 0.62), 4.2, 0.04)
	result_panel.add_child(bg)

	var card_holder := Control.new()
	card_holder.anchor_left = 0.06
	card_holder.anchor_right = 0.94
	card_holder.anchor_top = 0.06
	card_holder.anchor_bottom = 0.73
	result_panel.add_child(card_holder)

	res_backdrop = TacticalUI.CompletionCardBackdrop.new()
	card_holder.add_child(res_backdrop)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 24
	vb.offset_right = -24
	vb.offset_top = 10
	vb.offset_bottom = -16
	vb.add_theme_constant_override("separation", 9)
	card_holder.add_child(vb)

	res_header_lbl = _make_label("OPERATION COMPLETE", 33, "#FDE68A")
	res_header_lbl.custom_minimum_size = Vector2(0, 62)
	res_header_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vb.add_child(res_header_lbl)

	var rank_band := PanelContainer.new()
	var rbs := StyleBoxFlat.new()
	rbs.bg_color = Color(0.22, 0.27, 0.34, 0.45)
	rbs.content_margin_top = 4
	rbs.content_margin_bottom = 4
	rank_band.add_theme_stylebox_override("panel", rbs)
	vb.add_child(rank_band)
	res_rank_lbl = _make_label("RANK: CERTIFIED MENACE", 23, "#F8FAFC")
	rank_band.add_child(res_rank_lbl)

	# Compact comedic achievement badge pill
	res_comedy_panel = PanelContainer.new()
	res_comedy_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var cbs := _make_panel_style("#0F172A", 0.92, "#FBBF24", 14)
	cbs.content_margin_left = 14
	cbs.content_margin_right = 16
	cbs.content_margin_top = 4
	cbs.content_margin_bottom = 4
	res_comedy_panel.add_theme_stylebox_override("panel", cbs)
	vb.add_child(res_comedy_panel)
	var chb := HBoxContainer.new()
	chb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chb.alignment = BoxContainer.ALIGNMENT_CENTER
	chb.add_theme_constant_override("separation", 8)
	res_comedy_panel.add_child(chb)
	res_comedy_emoji = TacticalUI.EmojiReactionBadge.new(30.0, "COOL_SHADES")
	res_comedy_emoji.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chb.add_child(res_comedy_emoji)
	res_comedy_lbl = _make_label("ONE-BULLET MENACE", 15, "#FDE68A")
	res_comedy_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chb.add_child(res_comedy_lbl)

	# 3 Glossy Faceted 3D Golden Stars Row (above score breakdown, matching reference)
	var stars_hb := HBoxContainer.new()
	stars_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_hb.add_theme_constant_override("separation", 20)
	vb.add_child(stars_hb)
	res_star_controls.clear()
	for s_i in range(3):
		var sc := Control.new()
		sc.custom_minimum_size = Vector2(72, 72)
		sc.set_meta("lit", false)
		sc.draw.connect(func() -> void:
			var lit := bool(sc.get_meta("lit"))
			TacticalUI.draw_star_3d(sc, sc.size * 0.5, 32.0, lit, 0.5)
		)
		stars_hb.add_child(sc)
		res_star_controls.append(sc)

	res_rows_box = VBoxContainer.new()
	res_rows_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	res_rows_box.alignment = BoxContainer.ALIGNMENT_CENTER
	res_rows_box.add_theme_constant_override("separation", 7)
	vb.add_child(res_rows_box)

	res_fail_lbl = _make_label("", 20, "#F8FAFC", HORIZONTAL_ALIGNMENT_CENTER, true)
	res_fail_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	res_fail_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	res_fail_lbl.visible = false
	vb.add_child(res_fail_lbl)

	# Electric cyan RIFLE UNLOCKED banner
	res_unlock_panel = Control.new()
	res_unlock_panel.custom_minimum_size = Vector2(0, 82)
	res_unlock_panel.visible = false
	res_unlock_panel.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, res_unlock_panel.size)
		TacticalUI.draw_chamfer_gradient_box(
			res_unlock_panel, r,
			Color(0.06, 0.24, 0.34, 0.94), Color(0.03, 0.12, 0.18, 0.96),
			Color("#22D3EE"), 2.4, 12, 12, 12, 12,
			Color(0.13, 0.83, 0.93, 0.25), 5.0
		)
		TacticalUI.draw_corner_brackets(res_unlock_panel, Rect2(Vector2(-4, -4), res_unlock_panel.size + Vector2(8, 8)), Color("#67E8F9"), 12, 2.0)
	)
	vb.add_child(res_unlock_panel)
	var uhb := HBoxContainer.new()
	uhb.set_anchors_preset(Control.PRESET_FULL_RECT)
	uhb.offset_left = 14
	uhb.offset_right = -14
	uhb.add_theme_constant_override("separation", 12)
	res_unlock_panel.add_child(uhb)
	res_unlock_rifle_sil = TacticalUI.RifleSilhouetteControl.new("m24_valkyrie", Color("#67E8F9"))
	res_unlock_rifle_sil.custom_minimum_size = Vector2(150, 56)
	uhb.add_child(res_unlock_rifle_sil)
	res_unlock_lbl = _make_label("RIFLE UNLOCKED:\nCSR-99 PHANTOM", 19, "#F8FAFC", HORIZONTAL_ALIGNMENT_LEFT)
	res_unlock_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_unlock_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	uhb.add_child(res_unlock_lbl)

	res_epilogue_panel = PanelContainer.new()
	res_epilogue_panel.visible = false
	res_epilogue_panel.add_theme_stylebox_override("panel", _make_panel_style("#451A03", 0.94, "#FBBF24", 10))
	vb.add_child(res_epilogue_panel)
	res_epilogue_lbl = _make_label("", 16, "#FDE68A", HORIZONTAL_ALIGNMENT_CENTER, true)
	res_epilogue_panel.add_child(res_epilogue_lbl)

	# Bottom buttons anchored below card
	var bot_vb := VBoxContainer.new()
	bot_vb.anchor_left = 0.08
	bot_vb.anchor_right = 0.92
	bot_vb.anchor_top = 0.745
	bot_vb.anchor_bottom = 0.96
	bot_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_vb.add_theme_constant_override("separation", 12)
	result_panel.add_child(bot_vb)

	res_next_btn = CHAMFER.new("NEXT MISSION", "amber", 80.0, 25, true)
	res_next_btn.pressed.connect(_on_result_primary_pressed)
	bot_vb.add_child(res_next_btn)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	bot_vb.add_child(row)

	var retry_btn := CHAMFER.new("RETRY", "dark", 68.0, 21, false)
	retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		GameManager.start_mission(GameManager.current_mission_index)
	)
	row.add_child(retry_btn)

	var menu_btn := CHAMFER.new("MAIN MENU", "dark", 68.0, 21, false)
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		GameManager.return_to_menu()
	)
	row.add_child(menu_btn)

# ---------------------------------------------------------------------------
# 6. SETTINGS DRAWER (Chamfered Dark Glass + Cyan/Amber Theme)
# ---------------------------------------------------------------------------
func _build_settings_drawer() -> void:
	settings_drawer = Control.new()
	settings_drawer.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_drawer.visible = false
	ui_layer.add_child(settings_drawer)

	var dim := _make_glass_backdrop(Color(0.02, 0.04, 0.08, 0.72), 4.0, 0.04)
	settings_drawer.add_child(dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.06
	card.anchor_right = 0.94
	card.anchor_top = 0.11
	card.anchor_bottom = 0.89
	card.add_theme_stylebox_override("panel", _make_panel_style("#0D1524", 0.96, "#38BDF8", 16))
	settings_drawer.add_child(card)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 14)
	card.add_child(svb)
	svb.add_child(_make_label("SETTINGS & CONTROLS", 28, "#38BDF8"))

	btn_audio_toggle = CHAMFER.new("MASTER AUDIO: ON", "dark", 72.0, 21, false)
	btn_audio_toggle.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		SaveManager.master_audio_enabled = not SaveManager.master_audio_enabled
		SaveManager.save_data()
		AudioManager.apply_settings()
		_refresh_settings_drawer()
	)
	svb.add_child(btn_audio_toggle)

	btn_sfx_toggle = CHAMFER.new("SFX: ON", "dark", 72.0, 21, false)
	btn_sfx_toggle.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		SaveManager.sfx_enabled = not SaveManager.sfx_enabled
		SaveManager.save_data()
		_refresh_settings_drawer()
	)
	svb.add_child(btn_sfx_toggle)

	btn_cam_toggle = CHAMFER.new("BULLET CAM: FAST WHIP-ZOOM (MOBILE)", "dark", 72.0, 19, false)
	btn_cam_toggle.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		SaveManager.use_fast_bullet_cam = not SaveManager.use_fast_bullet_cam
		SaveManager.save_data()
		_refresh_settings_drawer()
	)
	svb.add_child(btn_cam_toggle)

	var legend_panel := PanelContainer.new()
	legend_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	legend_panel.add_theme_stylebox_override("panel", _make_panel_style("#080E1A", 0.90, "#F59E0B", 12))
	svb.add_child(legend_panel)
	var lvb := VBoxContainer.new()
	lvb.alignment = BoxContainer.ALIGNMENT_CENTER
	lvb.add_theme_constant_override("separation", 8)
	legend_panel.add_child(lvb)
	lvb.add_child(_make_label("ONE-BUTTON CONTROLS (TOUCH / MOUSE / SPACE)", 17, "#FBBF24"))
	lvb.add_child(_make_label(
		"• HOLD (Screen / Left Click / SPACE): Zoom 55° -> 18° & steady lungs (1.2s–2.8s)\n• DRAG (Touch Slide / Mouse Move): Aim scope freely while holding\n• QUICK TAP (<0.18s): Cancel scope without firing\n• RELEASE: Fire ballistic round with wind & gravity\n• MENU NAVIGATION: Tap, Click, or SPACE / ENTER / ESC",
		16,
		"#CBD5E1",
		HORIZONTAL_ALIGNMENT_LEFT,
		true
	))

	var btn_reset_progress := CHAMFER.new("RESET PROGRESS", "dark", 64.0, 20, false)
	btn_reset_progress.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		SaveManager.reset_progress()
		GameManager.current_weapon = MissionData.get_weapon_for_unlocked(SaveManager.highest_completed_mission)
		_refresh_menu_header()
		_refresh_level_select()
		btn_reset_progress.text = "PROGRESS RESET ✓"
		get_tree().create_timer(1.5).timeout.connect(func() -> void:
			if is_instance_valid(btn_reset_progress):
				btn_reset_progress.text = "RESET PROGRESS"
		)
	)
	svb.add_child(btn_reset_progress)

	var close_s := CHAMFER.new("CLOSE", "amber", 72.0, 22, false)
	close_s.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		settings_drawer.visible = false
	)
	svb.add_child(close_s)

func _refresh_menu_header() -> void:
	var idx := SaveManager.unlocked_mission_index
	var m := MissionData.get_mission(idx)
	menu_deploy_btn.text = "DEPLOY MISSION  •  %s" % m["num"]
	var w := MissionData.get_weapon_for_unlocked(SaveManager.highest_completed_mission)
	menu_stars_lbl.text = "★ %d/15  •  %s" % [SaveManager.get_total_stars(), w["name"]]

func _refresh_settings_drawer() -> void:
	btn_audio_toggle.text = "MASTER AUDIO: %s" % ("ON" if SaveManager.master_audio_enabled else "OFF")
	btn_sfx_toggle.text = "SFX: %s" % ("ON" if SaveManager.sfx_enabled else "OFF")
	btn_cam_toggle.text = "BULLET CAM: %s" % ("FAST WHIP-ZOOM (MOBILE)" if SaveManager.use_fast_bullet_cam else "FULL 3D FOLLOW CAM")

# ---------------------------------------------------------------------------
# WORLD & SIGNAL HANDLERS
# ---------------------------------------------------------------------------
func _load_mission_world(mission_idx: int, is_menu_bg: bool = false) -> void:
	_menu_chopper = null
	if _active_bullet and is_instance_valid(_active_bullet):
		_active_bullet.queue_free()
		_active_bullet = null
	if current_mission_node and is_instance_valid(current_mission_node):
		current_mission_node.queue_free()
		current_mission_node = null

	current_mission_node = MissionSceneBase.new()
	current_mission_node.name = "Mission_%02d" % (mission_idx + 1)
	world_container.add_child(current_mission_node)

	if is_menu_bg:
		current_mission_node.build_menu_helipad_diorama()
		var chopper := current_mission_node.get_node_or_null("ExtractionChopper")
		if chopper and chopper is Node3D:
			_menu_chopper = chopper
			_menu_chopper.position = Vector3(6.5, 4.2, -278.0)
			# Add illuminated headlights on hovering menu chopper
			for hx in [-0.85, 0.85]:
				var lamp := LowPolyBuilder.add_box(_menu_chopper, Vector3(0.45, 0.35, 0.25), Vector3(hx, 1.35, 4.35), "#FEF08A", Vector3.ZERO, false)
				lamp.material_override = LowPolyBuilder.make_flat_mat("#FEF08A", 0.0, 0.2, "#FDE68A", 5.5)
			var spot := SpotLight3D.new()
			spot.position = Vector3(0.0, 1.35, 4.4)
			spot.rotation_degrees = Vector3(-24.0, 180.0, 0.0)
			spot.light_color = Color("#FEF08A")
			spot.light_energy = 12.0
			spot.spot_range = 32.0
			spot.spot_angle = 26.0
			spot.shadow_enabled = false
			_menu_chopper.add_child(spot)
	else:
		current_mission_node.build_mission(mission_idx)
		var m := MissionData.get_mission(mission_idx)
		var xform := Transform3D(Basis.IDENTITY, current_mission_node.sniper_vantage_pos)
		sniper_rig.configure_for_mission(xform, current_mission_node.theater_look_pos, m)

func _on_mission_loaded(mission: Dictionary) -> void:
	var idx := int(mission["index"])
	_load_mission_world(idx, false)
	AudioManager.play_ambience(str(mission["ambience"]))

	hud_mission_lbl.text = "L-%s" % str(mission.get("num", "01"))
	var wind: float = float(mission["wind_mps"])
	var wdir := ">>" if wind >= 0.0 else "<<"
	var wcard := "E" if wind >= 0.0 else "W"
	hud_wind_lbl.text = "WIND %s %.0f m/s" % [wdir, absf(wind)]
	hud_weapon_lbl.text = str(GameManager.current_weapon["name"])
	hud_timer_lbl.text = ""
	if hud_telemetry_box:
		hud_telemetry_box.visible = false

	brief_level_lbl.text = "LEVEL %s: %s" % [str(mission.get("num", "01")), mission["title"]]
	brief_recon_card.set_mission_info(
		idx,
		"%dm" % int(mission["distance_m"]),
		"%.0f m/s %s" % [absf(wind), wcard],
		"%d" % int(mission["ammo"]),
		str(mission.get("intel_hint", ""))
	)
	_brief_full_text = "%s\nDIRECTIVE: %s" % [mission["briefing"], mission["directive"]]
	_brief_typed_chars = 0.0
	_brief_typing = true
	brief_text_lbl.text = "_"

func _on_state_changed(new_state: GameManager.GameState) -> void:
	main_menu_panel.visible = (new_state == GameManager.GameState.MENU)
	if new_state != GameManager.GameState.MENU:
		level_select_panel.visible = false
		settings_drawer.visible = false
	if pause_panel and pause_panel.visible:
		_close_pause_menu()
	briefing_panel.visible = (new_state == GameManager.GameState.BRIEFING)
	hud_panel.visible = (new_state == GameManager.GameState.AIMING or new_state == GameManager.GameState.BULLET_CAM)
	var keep_thermal_whip: bool = (
		new_state == GameManager.GameState.BULLET_CAM
		and GameManager.current_mission_index == 3
		and SaveManager.use_fast_bullet_cam
	)
	scope_overlay.draw_scope_hud = (new_state == GameManager.GameState.AIMING) or keep_thermal_whip
	scope_overlay.visible = (new_state == GameManager.GameState.AIMING or new_state == GameManager.GameState.BULLET_CAM)
	scope_overlay.queue_redraw()
	_update_thermal_layer(
		(new_state == GameManager.GameState.AIMING or keep_thermal_whip) and GameManager.current_mission_index == 3,
		scope_overlay.scope_alpha
	)
	result_panel.visible = (new_state == GameManager.GameState.RESULT)

	if new_state != GameManager.GameState.AIMING:
		sniper_rig.clear_input_state()

	if new_state == GameManager.GameState.MENU or new_state == GameManager.GameState.BRIEFING:
		AudioManager.stop_whoosh()
		if _active_bullet and is_instance_valid(_active_bullet):
			_active_bullet.queue_free()
			_active_bullet = null

	if new_state == GameManager.GameState.MENU:
		_refresh_menu_header()
		menu_camera.current = true
		AudioManager.play_menu_music()
	elif new_state == GameManager.GameState.AIMING:
		_fatigue_stage = 0
		if hud_fatigue_badge:
			hud_fatigue_badge.visible = false
		hud_prompt_lbl.text = "HOLD & DRAG ANYWHERE TO AIM"
		hud_prompt_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
		sniper_rig.set_camera_active(true)
		if GameManager.shots_fired > 0:
			sniper_rig.play_bolt_cycle()
	elif new_state == GameManager.GameState.BULLET_CAM:
		if hud_fatigue_badge:
			hud_fatigue_badge.visible = false
		hud_prompt_lbl.text = "TRACKING ROUND..."
		hud_prompt_lbl.add_theme_color_override("font_color", Color("#FBBF24"))

func _input(event: InputEvent) -> void:
	# Global drag & release safety so dragging across HUD/viewport edges aims smoothly and never leaves a hold stuck
	if GameManager.current_state != GameManager.GameState.AIMING:
		return
	if pause_panel and pause_panel.visible:
		return
	if not sniper_rig or not sniper_rig.is_any_hold_active():
		return
	if event is InputEventScreenDrag:
		sniper_rig.apply_drag_delta(event.relative)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		sniper_rig.apply_drag_delta(event.relative)
	elif event is InputEventScreenTouch and not event.pressed:
		sniper_rig.set_input_source("touch", false, event.index)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		sniper_rig.set_input_source("mouse", false)
	elif event is InputEventKey and not event.pressed and not event.echo and event.keycode == KEY_SPACE:
		sniper_rig.set_input_source("key", false)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var kev := event as InputEventKey
	if kev.echo:
		return

	if pause_panel and pause_panel.visible:
		if kev.pressed and kev.keycode == KEY_ESCAPE:
			AudioManager.play_sfx("ui_click")
			_close_pause_menu()
			get_viewport().set_input_as_handled()
		return

	if GameManager.current_state == GameManager.GameState.AIMING:
		if kev.keycode == KEY_SPACE:
			sniper_rig.set_input_source("key", kev.pressed)
			get_viewport().set_input_as_handled()
		elif kev.keycode == KEY_ESCAPE and kev.pressed:
			_open_pause_menu()
			get_viewport().set_input_as_handled()
		return

	if not kev.pressed:
		return

	# UI keyboard parity (SPACE / ENTER / ESC / UP / DOWN)
	if settings_drawer.visible:
		if kev.keycode == KEY_ESCAPE:
			AudioManager.play_sfx("ui_click")
			settings_drawer.visible = false
			get_viewport().set_input_as_handled()
		return

	if level_select_panel.visible:
		if kev.keycode == KEY_ESCAPE:
			if not _radar_transitioning:
				AudioManager.play_sfx("ui_click")
				level_select_panel.visible = false
			get_viewport().set_input_as_handled()
		elif kev.keycode == KEY_UP or kev.keycode == KEY_W:
			var next_up := mini(SaveManager.unlocked_mission_index, _selected_mission_idx + 1)
			_select_level_card(next_up)
			AudioManager.play_sfx("ui_click")
			get_viewport().set_input_as_handled()
		elif kev.keycode == KEY_DOWN or kev.keycode == KEY_S:
			var next_dn := maxi(0, _selected_mission_idx - 1)
			_select_level_card(next_dn)
			AudioManager.play_sfx("ui_click")
			get_viewport().set_input_as_handled()
		elif kev.keycode == KEY_SPACE or kev.keycode == KEY_ENTER:
			_on_level_deploy_pressed()
			get_viewport().set_input_as_handled()
		return

	if GameManager.current_state == GameManager.GameState.MENU:
		if kev.keycode == KEY_SPACE or kev.keycode == KEY_ENTER:
			AudioManager.unlock_web_audio()
			AudioManager.play_sfx("ui_click")
			GameManager.start_mission(SaveManager.unlocked_mission_index)
			get_viewport().set_input_as_handled()
	elif GameManager.current_state == GameManager.GameState.BRIEFING:
		if kev.keycode == KEY_SPACE or kev.keycode == KEY_ENTER:
			_deploy_from_briefing_ui()
			get_viewport().set_input_as_handled()
		elif kev.keycode == KEY_ESCAPE:
			AudioManager.play_sfx("ui_click")
			GameManager.return_to_menu()
			get_viewport().set_input_as_handled()
	elif GameManager.current_state == GameManager.GameState.RESULT:
		if kev.keycode == KEY_SPACE or kev.keycode == KEY_ENTER:
			_on_result_primary_pressed()
			get_viewport().set_input_as_handled()
		elif kev.keycode == KEY_ESCAPE:
			AudioManager.play_sfx("ui_click")
			GameManager.return_to_menu()
			get_viewport().set_input_as_handled()

func _on_touch_catcher_input(event: InputEvent) -> void:
	if GameManager.current_state != GameManager.GameState.AIMING:
		return
	if event is InputEventScreenTouch:
		sniper_rig.set_input_source("touch", event.pressed, event.index)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		sniper_rig.set_input_source("mouse", event.pressed)

func _update_thermal_layer(is_therm: bool, alpha: float) -> void:
	if not thermal_rect:
		return
	var show_therm := is_therm and (alpha >= 0.05)
	thermal_rect.visible = show_therm
	if show_therm and thermal_mat:
		var sz := get_viewport().get_visible_rect().size
		thermal_mat.set_shader_parameter("screen_size", sz)
		thermal_mat.set_shader_parameter("scope_alpha", alpha)
		thermal_mat.set_shader_parameter("lens_radius_px", minf(sz.x, sz.y) * 0.41)

func _on_aim_state_updated(is_holding: bool, hold_time: float, stability: float, in_sweet_spot: bool, fov: float) -> void:
	if GameManager.current_state != GameManager.GameState.AIMING:
		return
	var wind: float = float(GameManager.current_mission.get("wind_mps", 0.0))
	var dist_m: float = float(GameManager.current_mission.get("distance_m", 140.0))
	var muzzle_vel: float = float(GameManager.current_weapon.get("muzzle_velocity", 320.0))
	var wind_mult: float = float(GameManager.current_weapon.get("wind_mult", 1.0))
	var is_therm := (GameManager.current_mission_index == 3)
	var is_rain := (GameManager.current_mission_index == 2)
	scope_overlay.update_state(is_holding, hold_time, stability, in_sweet_spot, fov, wind, dist_m, muzzle_vel, wind_mult, is_therm, is_rain)
	_update_thermal_layer(is_therm, scope_overlay.scope_alpha)
	if sniper_rig and sniper_rig.yaw_pivot:
		_hud_yaw_deg = rad_to_deg(sniper_rig.yaw_pivot.rotation.y - sniper_rig._base_yaw)
		if hud_compass_ctrl:
			hud_compass_ctrl.queue_redraw()
	if is_holding and hud_telemetry_box and hud_telemetry_box.visible:
		hud_telemetry_box.visible = false
	if not is_holding:
		_fatigue_stage = 0
		if hud_fatigue_badge:
			hud_fatigue_badge.visible = false
		hud_prompt_lbl.text = "HOLD & DRAG ANYWHERE TO AIM"
		hud_prompt_lbl.add_theme_color_override("font_color", Color("#F8FAFC"))
	elif hold_time > 4.1:
		if hud_fatigue_badge:
			hud_fatigue_badge.visible = true
			if _fatigue_stage != 2:
				_fatigue_stage = 2
				hud_fatigue_badge.pop("SWEAT_PANIC")
		hud_prompt_lbl.text = "BREATHE, BRO! RELEASE TO FIRE!"
		hud_prompt_lbl.add_theme_color_override("font_color", Color("#EF4444"))
	elif hold_time > 2.8:
		if hud_fatigue_badge:
			hud_fatigue_badge.visible = true
			if _fatigue_stage != 1:
				_fatigue_stage = 1
				hud_fatigue_badge.pop("SWEAT_PANIC")
		hud_prompt_lbl.text = "FACE TURNING PURPLE! RELEASE!"
		hud_prompt_lbl.add_theme_color_override("font_color", Color("#EF4444"))
	elif in_sweet_spot:
		_fatigue_stage = 0
		if hud_fatigue_badge:
			hud_fatigue_badge.visible = false
		hud_prompt_lbl.text = "STABILITY %d%% OPTIMAL  —  RELEASE TO FIRE" % roundi(stability * 100.0)
		hud_prompt_lbl.add_theme_color_override("font_color", Color("#FBBF24"))
	else:
		_fatigue_stage = 0
		if hud_fatigue_badge:
			hud_fatigue_badge.visible = false
		hud_prompt_lbl.text = "DRAG TO AIM  •  STEADYING BREATH... %d%%" % roundi(stability * 100.0)
		hud_prompt_lbl.add_theme_color_override("font_color", Color("#38BDF8"))

func _on_shot_fired(cam_origin: Vector3, shoot_dir: Vector3, _sway: float, _muzzle_origin: Vector3) -> void:
	_fatigue_stage = 0
	if hud_fatigue_badge:
		hud_fatigue_badge.visible = false
	if hud_telemetry_box:
		hud_telemetry_box.visible = false
	var bullet := BulletSimulation.new()
	add_child(bullet)
	_active_bullet = bullet
	var wind: float = float(GameManager.current_mission.get("wind_mps", 0.0))
	bullet.launch(cam_origin, shoot_dir, wind, bullet_camera, sniper_rig, 0.0)

func _on_ammo_changed(remaining: int, max_ammo_val: int) -> void:
	_ammo_cur = maxi(0, remaining)
	_ammo_max = maxi(1, max_ammo_val)
	if hud_ammo_ctrl:
		hud_ammo_ctrl.queue_redraw()

func _on_timer_updated(remaining: float) -> void:
	hud_timer_lbl.text = "EXTRACT: %.1fs" % remaining

func _on_telemetry_popup(text: String, accent_color: Color, emoji_kind: String = "COOL_SHADES") -> void:
	hud_telemetry_lbl.text = text
	hud_telemetry_lbl.add_theme_color_override("font_color", accent_color)
	if hud_telemetry_box:
		var sb := hud_telemetry_box.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			sb.border_color = accent_color
		hud_telemetry_box.visible = true
		hud_telemetry_box.pivot_offset = hud_telemetry_box.size * 0.5
		hud_telemetry_box.scale = Vector2(0.88, 0.88)
		hud_telemetry_box.modulate.a = 0.0
	if hud_telemetry_badge and emoji_kind != "":
		hud_telemetry_badge.visible = true
		hud_telemetry_badge.pop(emoji_kind)
	if _telemetry_tween and _telemetry_tween.is_running():
		_telemetry_tween.kill()
	_telemetry_tween = create_tween()
	_telemetry_tween.set_ignore_time_scale(true)
	_telemetry_tween.set_parallel(true)
	_telemetry_tween.tween_property(hud_telemetry_box, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_telemetry_tween.tween_property(hud_telemetry_box, "modulate:a", 1.0, 0.14).set_ease(Tween.EASE_OUT)
	# Auto-fade telemetry banner after 1.10s so missed/cover popups never linger
	_telemetry_tween.chain().tween_interval(1.10)
	_telemetry_tween.chain().tween_property(hud_telemetry_box, "modulate:a", 0.0, 0.28).set_ease(Tween.EASE_OUT)
	_telemetry_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(hud_telemetry_box):
			hud_telemetry_box.visible = false
	)
	if text.contains("HEADSHOT") or text.contains("KABOOM") or text.contains("TIRE DELETED") or text.contains("LIGHTS OUT") or text.contains("WHEEL"):
		scope_overlay.trigger_hit_marker(true)
	elif text.contains("TARGET HIT") or text.contains("CENTER TRUCK") or text.contains("TOO CLEAN") or text.contains("DIRECT HIT") or text.contains("ARMOR HIT"):
		scope_overlay.trigger_hit_marker(false)

func _add_score_row(label_txt: String, val_txt: String, val_hex: String = "#FBBF24", font_sz: int = 20, is_bold_total: bool = false) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _make_label(label_txt, font_sz, "#FBBF24" if is_bold_total else "#E2E8F0", HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := _make_label(val_txt, font_sz, val_hex, HORIZONTAL_ALIGNMENT_RIGHT)
	row.add_child(l)
	row.add_child(v)
	res_rows_box.add_child(row)
	if not is_bold_total:
		var div := ColorRect.new()
		div.custom_minimum_size = Vector2(0, 1)
		div.color = Color(1.0, 1.0, 1.0, 0.10)
		div.mouse_filter = Control.MOUSE_FILTER_IGNORE
		res_rows_box.add_child(div)

func _format_commas(n: int) -> String:
	var s := str(abs(n))
	var out := ""
	for i in range(s.length()):
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return ("-" if n < 0 else "") + out

func _on_mission_finished(res: Dictionary) -> void:
	var ok: bool = bool(res["success"])
	res_backdrop.is_success = ok
	res_backdrop.clear_sparkles()
	res_backdrop.queue_redraw()
	res_unlock_panel.visible = false
	res_epilogue_panel.visible = false
	for c in res_rows_box.get_children():
		c.queue_free()

	if ok:
		res_header_lbl.text = "OPERATION COMPLETE"
		res_header_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
		res_rank_lbl.text = "RANK: %s" % str(res.get("rank", "CERTIFIED MENACE"))
		res_rows_box.visible = true
		res_fail_lbl.visible = false
		if res_comedy_panel:
			var badge_txt := str(res.get("comedy_badge", "CLEAN ASSASSIN"))
			res_comedy_lbl.text = badge_txt
			res_comedy_lbl.add_theme_color_override("font_color", Color("#FDE68A"))
			res_comedy_panel.visible = true
			var emoji_k := "BULLSEYE_FIRE" if badge_txt.contains("MENACE") else ("BRICK_BONK" if badge_txt.contains("COVER") else ("LAUGH_CRY" if badge_txt.contains("ROCK") else "COOL_SHADES"))
			res_comedy_emoji.pop(emoji_k)

		var hit_lbl := "HEADSHOT" if bool(res["is_headshot"]) else "TARGET HIT"
		_add_score_row(hit_lbl, "+%s" % _format_commas(int(res["base_hit"])), "#FBBF24")
		_add_score_row("PRECISION BONUS", "+%s" % _format_commas(int(res["precision_bonus"])), "#FBBF24")
		_add_score_row("TARGET ID BONUS", "+%s" % _format_commas(int(res["target_id_bonus"])), "#FBBF24")
		_add_score_row("SPEED BONUS", "+%s" % _format_commas(int(res["time_bonus"])), "#FBBF24")
		_add_score_row("AMMO MULTIPLIER", "%.1fx" % float(res["ammo_mult"]), "#FBBF24")
		var sep := HSeparator.new()
		res_rows_box.add_child(sep)
		_add_score_row("TOTAL SCORE:", _format_commas(int(res["total_score"])), "#FBBF24", 26, true)

		# Sequential 3 golden star pop-ins + golden sparkles
		var stars := int(res["stars"])
		for s_i in range(res_star_controls.size()):
			var sc := res_star_controls[s_i]
			var lit := s_i < stars
			sc.set_meta("lit", lit)
			sc.pivot_offset = sc.custom_minimum_size * 0.5
			sc.scale = Vector2(0.55, 0.55)
			sc.modulate.a = 0.0
			sc.queue_redraw()
			var tw := create_tween()
			tw.tween_interval(0.10 + float(s_i) * 0.14)
			tw.set_parallel(true)
			tw.tween_property(sc, "scale", Vector2.ONE, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			tw.tween_property(sc, "modulate:a", 1.0, 0.18).set_ease(Tween.EASE_OUT)
			if lit and s_i == stars - 1:
				tw.chain().tween_callback(func() -> void:
					res_backdrop.trigger_sparkles(Vector2(res_backdrop.size.x * 0.5, 165.0))
				)

		var unlocked_w := str(res["newly_unlocked_weapon"])
		if unlocked_w != "":
			res_unlock_lbl.text = "RIFLE UNLOCKED:\n%s" % unlocked_w.to_upper()
			var wid := "m24_valkyrie" if unlocked_w.contains("Valkyrie") else "csr99_phantom"
			res_unlock_rifle_sil.set_weapon(wid)
			res_unlock_panel.visible = true
		if bool(res["is_final_mission"]):
			if bool(res["ghost_protocol"]):
				res_epilogue_lbl.text = "GHOST PROTOCOL ACHIEVED — 100% First-Shot Accuracy!"
			else:
				res_epilogue_lbl.text = "SYNDICATE NEUTRALIZED — Extraction inbound at dusk."
			res_epilogue_panel.visible = true
			res_next_btn.text = "PLAY AGAIN (01)"
		else:
			res_next_btn.text = "NEXT MISSION"
	else:
		res_header_lbl.text = "MISSION FAILED"
		res_header_lbl.add_theme_color_override("font_color", Color("#FECACA"))
		res_rank_lbl.text = "RANK: %s" % str(res.get("rank", "STORMTROOPER"))
		if res_comedy_panel:
			var badge_txt := str(res.get("comedy_badge", "STORMTROOPER ACADEMY"))
			res_comedy_lbl.text = badge_txt
			res_comedy_lbl.add_theme_color_override("font_color", Color("#FCA5A5"))
			res_comedy_panel.visible = true
			var emoji_k := "SHOCKED" if badge_txt.contains("WRONG") else ("BRICK_BONK" if badge_txt.contains("COVER") else "SKULL")
			res_comedy_emoji.pop(emoji_k)
		res_rows_box.visible = false
		res_fail_lbl.visible = true
		res_fail_lbl.text = "%s\n\nAdjust for wind & target lead, then hold for the 1.2s–2.8s golden stability window." % str(res["fail_reason"])
		for sc in res_star_controls:
			sc.set_meta("lit", false)
			sc.scale = Vector2.ONE
			sc.modulate.a = 1.0
			sc.queue_redraw()
		res_next_btn.text = "RETRY MISSION"

func _on_result_primary_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	if bool(GameManager.last_result.get("success", false)):
		var next_idx := GameManager.current_mission_index + 1
		if next_idx >= MissionData.get_mission_count():
			next_idx = 0
		GameManager.start_mission(next_idx)
	else:
		GameManager.start_mission(GameManager.current_mission_index)
