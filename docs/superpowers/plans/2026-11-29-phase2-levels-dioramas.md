# DEADSHOT — Phase 2 Story, Target Hints, Failure Loop & 5-Level 3D Dioramas Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task inline. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement the updated 5-level story, per-level bullet limits (`2, 3, 4, 5, 5`), NPC deduction & weakpoint mechanics, clean failure/retry/reset loops, and upgraded pure-Godot 3D dioramas across Missions 01–05 (including fixing Level 2 desert overexposure and building Level 5's moving Iron Convoy).

**Architecture:** `MissionData.gd` holds per-level stats (`2/3/4/5/5` ammo, `60s` convoy timer on L-05, `385m`, `-11 m/s` wind) and target hints; `SaveManager.gd` adds `reset_progress()`; `GameManager.gd` routes civilian/decoy hits cleanly through `finish_bullet_cam()` and emits `WHEEL BLOWOUT!` telemetry for L-05 weakpoint hits; `LowPolyBuilder.gd` adds lattice radio tower, sandbag walls, shipping containers, and armored tactical vehicles; `TargetUnit.gd` implements distinct L-01..L-04 NPC variants plus moving L-05 armored convoy vehicles with Front Wheel/Engine (`Layer 2`) and Chassis (`Layer 3`) hitboxes; `MissionSceneBase.gd` builds all 5 dioramas plus `build_menu_helipad_diorama()` for the Main Menu.

**Tech Stack:** Godot 4.7.2 (`GL Compatibility`), GDScript, procedural 3D meshes (`BoxMesh`, `CylinderMesh`, `SphereMesh`, `CPUParticles3D`, `Area3D`/`StaticBody3D`).

## Global Constraints

- Pure Godot 4.7.2 3D only — NO Blender.
- Do NOT implement final Scope HUD / FLIR Thermal Shader overhaul (Phase 3) or HTML5 export (Phase 4).
- Exact bullet limits: L-01 = `2`, L-02 = `3`, L-03 = `4`, L-04 = `5`, L-05 = `5` (+ `60.0s` convoy escape timer).
- `Engine.time_scale` MUST always reset to `1.0` on retry, failure, bullet-cam end, or menu return.
- Zero parse errors, zero runtime errors, zero warnings.

## Review Focus

1. **Level 1 sightline unobstructed:** Primary crimson target must stand in an open sweep lane beside the radio mast (`never` occluded by concrete cover on default sweep).
2. **Collateral/decoy fail timing:** Hitting a non-target mechanic, sentry, or cold decoy must trigger knockdown + telemetry and transition to `RESULT` (`MISSION FAILED`) after `finish_bullet_cam()` rather than cutting abruptly mid-bullet-cam.
3. **Level 5 moving convoy sync & halt:** Hitting the lead truck's front wheel weakpoint (`is_head = true`) or chassis must trigger sparks/dust blowout, emit `WHEEL BLOWOUT!`, and halt the entire convoy cleanly.
4. **Menu helipad preservation:** Upgrading Level 5 to the Iron Convoy desert canyon highway must not break the Main Menu's sunset helipad + hovering chopper (`build_menu_helipad_diorama()`).
5. **Save reset safety:** `RESET PROGRESS` in Settings must clear stars/unlocks to Mission 01 while preserving audio/camera toggles and immediately refreshing the Main Menu UI.

---

### Task 1: Mission Data, Save Reset & Failure Flow (`MissionData.gd`, `SaveManager.gd`, `GameManager.gd`, `Main.gd`)

**Files:**
- Modify: `scripts/MissionData.gd`
- Modify: `autoload/SaveManager.gd`
- Modify: `autoload/GameManager.gd`
- Modify: `scripts/BulletSimulation.gd`
- Modify: `scripts/Main.gd`

**Interfaces:**
- `SaveManager.reset_progress() -> void`
- `GameManager.resolve_hit_civilian(reason_label: String = "non-target NPC") -> void`
- `GameManager.resolve_hit_primary(is_headshot: bool, distance_m: float) -> void` (emits `WHEEL BLOWOUT!` when `current_mission_index == 4 and is_headshot`)

- [ ] **Step 1: Update `MissionData.gd` L-05 `hard_timer = 60.0`, `par_time = 45.0`, `sweep_arc_deg = 16.0`, and refined L-01..L-05 briefings**
- [ ] **Step 2: Add `SaveManager.reset_progress()` and wire `RESET PROGRESS` button in `Main.gd` Settings drawer**
- [ ] **Step 3: Fix `GameManager.resolve_hit_civilian` to defer `RESULT` state until `finish_bullet_cam()`, add L-05 `WHEEL BLOWOUT!` / `CONVOY ESCAPED` messages, and pass target-specific decoy reason from `BulletSimulation.gd`**

---

### Task 2: 3D Prop & Operative Builders (`LowPolyBuilder.gd`, `TargetUnit.gd`)

**Files:**
- Modify: `scripts/LowPolyBuilder.gd`
- Modify: `scripts/TargetUnit.gd`

**Interfaces:**
- `LowPolyBuilder.create_lattice_tower(height: float = 18.0) -> Node3D`
- `LowPolyBuilder.create_sandbag_wall(width: float = 6.0) -> Node3D`
- `LowPolyBuilder.create_shipping_container(hex: String) -> Node3D`
- `LowPolyBuilder.create_armored_vehicle(body_hex: String, accent_hex: String) -> Node3D`
- `TargetUnit.halt_motion() -> void` and vehicle variants `"armored_lead_vehicle"` / `"armored_escort_vehicle"` with dust particles, front-wheel weakpoint (`Area3D` Layer 2 `is_head = true`), and chassis hitbox (`Area3D` Layer 3 `is_head = false`)

- [ ] **Step 1: Add lattice tower, sandbag wall, shipping container, and armored tactical vehicle builders to `LowPolyBuilder.gd`**
- [ ] **Step 2: Add L-01 `perimeter_sentry`, L-02 `red_tie_courier` (white shirt, glowing red tie, silver briefcase, watch-check pause) & `dark_guard`, L-04 `thermal_saboteur` & `cold_decoy`, and L-05 convoy vehicle weakpoint/chassis modes to `TargetUnit.gd`**

---

### Task 3: 5-Level Diorama Upgrades & Menu Helipad Isolation (`MissionSceneBase.gd`, `Main.gd`)

**Files:**
- Modify: `scripts/MissionSceneBase.gd`
- Modify: `scripts/Main.gd`

**Interfaces:**
- `MissionSceneBase.build_menu_helipad_diorama() -> void`
- `MissionSceneBase.halt_convoy() -> void`
- Updated `_build_mission_01_alpine`, `_build_mission_02_desert` (fixed warm terracotta lighting, no overexposure), `_build_mission_03_forest` (glowing green console + spinning radar dish + diagonal rain), `_build_mission_04_night` (shipping containers + glowing cyan coils + thermal target vs cold decoys), and `_build_mission_05_convoy` (desert sunset canyon highway + moving armored lead & escort vehicles).

- [ ] **Step 1: Extract `build_menu_helipad_diorama()` in `MissionSceneBase.gd` and call it from `Main._load_mission_world(..., true)`**
- [ ] **Step 2: Upgrade Missions 01–04 dioramas and fix Level 2 desert lighting/albedo**
- [ ] **Step 3: Build Level 5 Iron Convoy moving armored convoy canyon highway + `halt_convoy()` hook on primary hit**

---

### Task 4: Headless Gameplay Verification & Live Godot Launch

**Files:**
- Scratch test: `test_phase2_gameplay.gd`

- [ ] **Step 1: Run Godot 4.7.2 `--headless --import --quit` and `--headless --quit-after 30` (`0` errors, `0` warnings)**
- [ ] **Step 2: Run `test_phase2_gameplay.gd` verifying all 5 missions (`2, 3, 4, 5, 5` bullets), out-of-ammo failure, non-target/civilian failure, L-05 60s timer failure, L-05 moving convoy front-wheel weakpoint hit + convoy halt, `SaveManager.reset_progress()`, and `Engine.time_scale == 1.0`**
- [ ] **Step 3: Launch live Godot window via `godot` `run_project` and confirm `get_debug_output` has `0` errors**
