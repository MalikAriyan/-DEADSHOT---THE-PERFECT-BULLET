# DEADSHOT — ONE PERFECT BULLET Polish, Validation & WebGL2 Export Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task inline. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Validate, debug, polish, optimize audio, export a single-threaded WebGL2 HTML5 build (`< 18 MB`), and run real-browser mobile portrait QA for **DEADSHOT — ONE PERFECT BULLET** at `/Users/abdulrehman/Desktop/gunshot`.

**Architecture:** Pure Godot 4.7.2 (`GL Compatibility` / WebGL2) 3D low-poly sniper game with zero external 3D assets or Blender dependencies. `Main.gd` orchestrates `MissionSceneBase` (5 procedural dioramas), `SniperController` (one-button tap-reverse / hold-zoom / release-fire state machine), `ScopeOverlay` (2D vector tactical reticle), `BulletSimulation` (deterministic step-raycast + whip-zoom / bullet-follow cam), and three autoloads (`SaveManager`, `AudioManager`, `GameManager`).

**Tech Stack:** Godot 4.7.2 (`gl_compatibility`), GDScript, `ffmpeg` (OGG Vorbis audio compression), Python `http.server`, Chrome DevTools MCP (`chrome-devtools`).

## Global Constraints

- Workspace & Godot project root: `/Users/abdulrehman/Desktop/gunshot` (pure Godot 4.7.2, NO Blender).
- Display: Mobile Portrait `720×1280` (`canvas_items` stretch, `keep` aspect), itch.io embed `450×800`.
- Single-threaded Web export (`variant/thread_support = false`, GL Compatibility / WebGL2) packaged as `/Users/abdulrehman/Desktop/gunshot/deadshot-web.zip` with `index.html` at zip root and size `< 18 MB`.
- One-button mechanics: Quick Tap (`< 0.18s`) reverses sweep; Hold (`>= 0.18s`) zooms `55° → 18°`, slows sweep by 80%, dampens Lissajous sway in `1.2s–2.8s` sweet spot (`> 2.8s` adds lung tremor); Release fires single deterministic step-raycast round; `use_fast_bullet_cam = true` default.
- `Engine.time_scale` MUST always reset to `1.0` on mission retry, failure, bullet-cam end, or menu return.
- Zero parse errors, zero runtime errors, zero missing resources, and zero browser console WebGL/JS/audio errors.

## Review Focus

1. **Touch + synthesized mouse double-firing on mobile browsers:** `pointing/emulate_mouse_from_touch=true` causes `InputEventScreenTouch` and `InputEventMouseButton` to both arrive on touch; `Main.gd` and `SniperController.gd` must deduplicate touch vs. emulated mouse and support `KEY_SPACE` parity without resetting `_hold_time` or double-firing.
2. **Briefing-tap bleed-through into aiming:** Tapping to dismiss Briefing (`InputEventScreenTouch(pressed=true)`) must not leave an active hold or fire a shot on finger lift when transitioning into `AIMING`.
3. **Ballistic zeroing & wind marker accuracy:** Because one-button aiming has no manual vertical pitch, `SniperController` must zero elevation to the mission target plane and `ScopeOverlay` must place the wind hold-off marker at the exact screen-space pixel offset matching `BulletSimulation` drift.
4. **In-flight HUD MENU abort & tween races:** Pressing `MENU` during `BULLET_CAM` or `whip_zoom_to_point` must cancel active bullet simulation/tweens cleanly and guarantee `Engine.time_scale == 1.0`.
5. **OGG Vorbis loop playback on WebGL2:** Converting WAV loops (`menu_synth`, `ambience_*`, `scope_breath`, `slowmo_whoosh`) to `.ogg` requires explicit loop settings (`AudioStreamOggVorbis.loop = true` and `.ogg.import` `loop=true`) so looping ambience and breath cues never stop after one play.

---

### Task 1: Fix Godot 4.7.2 Parse Errors & Project Config

**Files:**
- Modify: `project.godot:11`
- Modify: `scripts/BulletSimulation.gd:256`

**Interfaces:**
- Consumes: `BulletSimulation._handle_impact(hit: Dictionary) -> void`
- Produces: Clean Godot 4.7.2 `--headless --quit` boot with 0 parse/compile/runtime errors.

- [ ] **Step 1: Update `project.godot` feature tag to `4.7`**
  In `project.godot:11`, change `config/features=PackedStringArray("4.4", "GL Compatibility")` to `config/features=PackedStringArray("4.7", "GL Compatibility")`.

- [ ] **Step 2: Fix Variant type inference error in `scripts/BulletSimulation.gd:256`**
  Replace `var is_cover := (collider is Node) and collider.is_in_group("cover")` with `var is_cover: bool = (collider is Node) and (collider as Node).is_in_group("cover")`.

- [ ] **Step 3: Run Godot 4.7.2 headless verification**
  Run `/Users/abdulrehman/Desktop/game_Hack/GoDot/Godot.app/Contents/MacOS/Godot --path /Users/abdulrehman/Desktop/gunshot --headless --quit` and confirm exit code 0 with zero `SCRIPT ERROR` or `ERROR:` lines.

---

### Task 2: Bulletproof One-Button Touch/Mouse/Spacebar Input & Time-Scale Safety

**Files:**
- Modify: `scripts/SniperController.gd`
- Modify: `scripts/Main.gd`
- Modify: `scripts/BulletSimulation.gd`
- Modify: `autoload/GameManager.gd`

**Interfaces:**
- `SniperController.set_input_source(source: String, pressed: bool) -> void` (sources: `"touch"`, `"mouse"`, `"key"`) and `SniperController.clear_input_state() -> void`
- `SniperController.configure_for_mission(vantage_transform: Transform3D, look_target: Vector3, mission: Dictionary) -> void`

- [ ] **Step 1: Refactor `SniperController` hold state to deterministic multi-source tracking**
  Track `_touch_active: bool`, `_mouse_active: bool`, `_key_active: bool`, `_active_touch_idx: int = -1`, `_last_touch_ms: int = 0`, and `_aim_entry_guard: float = 0.0`.
  Ignore synthesized `mouse` events when `_touch_active` is true or within `150ms` of a touch event (`Time.get_ticks_msec() - _last_touch_ms < 150`).
  Add `clear_input_state()` called on `NOTIFICATION_APPLICATION_FOCUS_OUT`, `NOTIFICATION_WM_WINDOW_FOCUS_OUT`, `configure_for_mission`, and leaving `AIMING`.
  Fix `in_sweet_spot` threshold to `_hold_time >= 1.2 and _hold_time <= 2.8`.
  Manage `_whip_tween: Tween` cleanly so it kills any prior tween and finishes within `0.26s + 0.50s + 0.22s` or is killed cleanly when `AIMING` resumes.
  Extract `_rebuild_rifle()` helper to avoid duplicating rifle/muzzle/flash creation between `_build_rig()` and `configure_for_mission()`.

- [ ] **Step 2: Harden `Main.gd` input routing & HUD safety**
  In `_on_touch_catcher_input(event)`: route `InputEventScreenTouch` (preserving `event.index`), `InputEventMouseButton` (left button, ignoring `event.device == -1` emulated events if present and delegating deduplication to `SniperController`), and `KEY_SPACE` (`not event.echo`) via `_unhandled_input` or `touch_catcher`.
  Ensure `briefing_panel` stops touch release bleed-through by only deploying on `pressed` and setting a `0.15s` entry guard on `AIMING` in `SniperController`.
  In `_on_state_changed`, when entering `MENU`, `BRIEFING`, or `RESULT`, kill/free any `_active_bullet` and call `sniper_rig.clear_input_state()`.

- [ ] **Step 3: Guard `BulletSimulation._finish_after_hold` and `GameManager.reset_time_scale`**
  In `BulletSimulation._finish_after_hold`, guard `if not is_inside_tree() or GameManager.current_state != GameManager.GameState.BULLET_CAM: queue_free(); return`.
  In `GameManager.gd`, ensure `start_mission`, `fail_mission`, `finish_bullet_cam`, and `return_to_menu` all call `reset_time_scale()` (setting `Engine.time_scale = 1.0`).

---

### Task 3: Ballistic Zeroing, Wind Marker Calibration & Visual Polish

**Files:**
- Modify: `scripts/SniperController.gd`
- Modify: `scripts/ScopeOverlay.gd`
- Modify: `scripts/MissionSceneBase.gd`
- Modify: `scripts/Main.gd`

**Interfaces:**
- `ScopeOverlay.update_state(p_holding: bool, p_hold_time: float, p_stability: float, p_sweet: bool, p_sweep_dir: int, fov: float, p_wind_mps: float, p_dist_m: float, p_muzzle_vel: float, p_wind_mult: float) -> void`
- `ScopeOverlay.trigger_hit_marker(is_headshot: bool) -> void`

- [ ] **Step 1: Calibrate elevation zeroing in `SniperController.configure_for_mission` and `MissionSceneBase.gd`**
  Align `theater_look_pos.y` to target chest/neck level (`start_y + 1.65`) across Missions 1–5 (`M-01: 2.25`, `M-02: 2.05`, `M-03: 7.45`, `M-04: 5.15`, `M-05: 2.45`), and add exact ballistic elevation compensation `asin_drop_angle = atan2(0.5 * GRAVITY_SCALE * t * t, dist_m)` to `_base_pitch` in `SniperController.configure_for_mission` using `mission["distance_m"]` and `GameManager.current_weapon["muzzle_velocity"]`.

- [ ] **Step 2: Calibrate `ScopeOverlay` wind hold-off marker & add hit-marker punch**
  Compute exact pixel hold-off from `wind_mps`, `dist_m`, `muzzle_vel`, `wind_mult`, and current `fov`: `drift_x = 0.5 * wind_mps * 0.55 * wind_mult * t * t`, `wind_px = (drift_x / dist_m) * (sz.y * 0.5 / tan(deg_to_rad(fov * 0.5)))`. Draw wind chevron with crisp tick + label, plus subtle hit-marker X punch (`trigger_hit_marker`) and smooth telemetry fade-in/out in `Main.gd`.

- [ ] **Step 3: Polish lighting, rim contrast, and environment details across Missions 1–5 in `MissionSceneBase.gd`**
  Add subtle warm/cool rim `DirectionalLight3D` (shadow-free fill light, energy `0.28–0.42`) per mission for crisp silhouette separation at 140m–275m, refine Mission 4 volumetric searchlight + transformer glow, and Mission 5 sunset rim + strobe beacons + helipad rotor polish, staying lightweight for WebGL2.

---

### Task 4: Automated Ballistic & State-Machine Self-Check + Audio OGG Optimization

**Files:**
- Create: `assets/audio/*.ogg` (and remove replaced `.wav` only after verifying `.ogg` imports and playback)
- Modify: `autoload/AudioManager.gd`

**Interfaces:**
- `AudioManager.SFX_FILES`, `AudioManager.LOOP_FILES`, `AudioManager._preload_streams()`

- [ ] **Step 1: Convert 18 WAV files to OGG Vorbis via `ffmpeg`**
  Convert SFX (`rifle_crack`, `scope_click`, `bolt_cycle`, `impact_*`, `sweep_reverse`, `ui_click`, `victory_chord`, `fail_siren`) to mono `22050 Hz` OGG Vorbis (`-q:a 3`), and loops (`menu_synth`, `ambience_*`, `scope_breath`, `slowmo_whoosh`) to `44100 Hz` / `22050 Hz` ~`96kbps` OGG Vorbis (`-b:a 96k`), verifying audible quality and file size savings.

- [ ] **Step 2: Update `AudioManager.gd` for `.ogg` streams & loop flags**
  Update `SFX_FILES` and `LOOP_FILES` paths to `.ogg` and handle `AudioStreamOggVorbis` (`st.loop = true` for `LOOP_FILES`, `scope_breath`, and `slowmo_whoosh`) alongside `AudioStreamWAV`. Remove old `.wav` and `.wav.import` files once `.ogg` imports cleanly in Godot `--import`.

- [ ] **Step 3: Run Godot headless import + GDScript self-check**
  Write and run a quick headless verification script via Godot CLI (`--headless -s ...`) that exercises `MissionData`, `SaveManager`, `GameManager` state transitions (`start_mission`, `deploy_from_briefing`, `consume_shot`, `finish_bullet_cam`, `fail_mission`, `return_to_menu`), verifies `Engine.time_scale == 1.0` after every terminal path, verifies all 18 audio streams load (`_sfx_cache.size() == 18`), and verifies zero parse/runtime errors.

---

### Task 5: Export Single-Threaded WebGL2 Build, Package Zip & Mobile Browser QA

**Files:**
- Modify: `export_presets.cfg` (`html/head_include` for mobile-native viewport/touch CSS)
- Create: `builds/web/index.html` (+ `.js`, `.wasm`, `.pck`, etc.)
- Create: `deadshot-web.zip`
- Create: `screenshots/01_menu.png`, `02_briefing.png`, `03_scope_aim.png`, `04_mission_action.png`

- [ ] **Step 1: Add mobile-native meta/CSS to `export_presets.cfg` `html/head_include`**
  Include `viewport-fit=cover`, `-webkit-tap-highlight-color: transparent`, `overscroll-behavior: none`, `touch-action: manipulation`, and `user-select: none` on the canvas/body so mobile Safari/Chrome feels native.

- [ ] **Step 2: Export Web preset via Godot 4.7.2 & package `deadshot-web.zip`**
  Run Godot `--headless --export-release "Web" builds/web/index.html`, zip `builds/web/*` into `deadshot-web.zip` with `index.html` at zip root, verify `unzip -l deadshot-web.zip` and verify zip size `< 18 MB`.

- [ ] **Step 3: Real-browser Mobile Portrait QA (`450×800` / `720×1280`) via Chrome DevTools MCP**
  Serve `builds/web/` on `127.0.0.1` via Python `http.server`.
  Open in Chrome DevTools emulated at `450×800` (touch enabled), monitor console & network for **0 errors**, test menu -> settings -> mission select -> briefing -> aiming (quick tap reverse, hold-to-zoom, release-to-fire, pause/menu safety during aiming/bullet-cam) -> Mission 1–5 transitions, and save 4 clean screenshots into `/Users/abdulrehman/Desktop/gunshot/screenshots/`.
