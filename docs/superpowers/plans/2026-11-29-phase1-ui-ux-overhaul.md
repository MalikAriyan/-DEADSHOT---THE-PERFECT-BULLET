# DEADSHOT — Phase 1 Complete UI/UX Overhaul Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task inline. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Redesign the viewport (`720×1080`) and all 4 UI screens + Settings drawer in **DEADSHOT — ONE PERFECT BULLET** to match the 6 reference videos in `game dev/` with chamfered glassmorphism geometry, tactical animations, mouse/touch/keyboard (`SPACE`/`ENTER`/`ESC`) parity, and zero 3D combat/export changes.

**Architecture:** Modularize custom-drawn tactical UI widgets into a clean helper script `scripts/TacticalUI.gd` (chamfered buttons with corner brackets, 2-sharp/2-chamfered level cards, topographic map + dotted amber connector + neon-yellow radar lock-on overlay, target recon card with notched edge + per-level glowing silhouettes + scanlines/waveform, score card sheen + golden star sparkles + rifle silhouettes) while keeping `scripts/Main.gd` as the state & signal orchestrator and `scripts/MissionData.gd` updated with the 5 mission titles, durations, bullet counts, and intel hints.

**Tech Stack:** Godot 4.7.2 (`GL Compatibility`), GDScript (`Control._draw()`, `Tween`, `ShaderMaterial` scanline/blur backdrop), pure Godot procedural vectors & 3D menu foreground silhouette.

## Global Constraints

- Resolution: `720×1080` (`viewport_width=720`, `viewport_height=1080`, `window_width_override=480`, `window_height_override=720`, `canvas_items`, `keep`).
- Pure Godot 4.7.2 only — NO Blender, NO external image/font dependencies required, NO 3D gameplay/ballistics changes, NO HTML5 export in Phase 1.
- Clean tactical English copy only (strip all AI-generated gibberish from reference videos).
- Full input parity: Mobile Touch + Desktop Mouse (hover/press states) + Keyboard (`SPACE`, `ENTER`, `ESC`).
- Level Select mashup rule: Topographic map + **ONLY** the vertical glowing amber dotted connector line from `1 level select .mp4`; **2-sharp / 2-chamfered** dark frosted-glass cards from `3 map style sqaure base.mp4`; neon-yellow radar sweep + pulsing lock-on transition from `2 after level select aniamtion map.mp4`.

## Review Focus

1. **Keyboard navigation & accidental double-trigger:** Pressing `SPACE`/`ENTER` on `MENU`, `LEVEL_SELECT`, `BRIEFING`, or `RESULT` must activate the primary action cleanly without bleeding into `AIMING` or firing an unintended shot.
2. **Level Select scrolling & lock states:** Locked missions must remain visibly readable with a lock badge and disabled deploy action, while selecting any unlocked mission highlights with an amber border + outer corner brackets and updates the `DEPLOY SELECTED` state.
3. **720×1080 aspect fit:** Every panel, 5-card vertical level path, Target Recon + Briefing dossier, and Completion tally + Rifle Unlocked banner must fit inside `720×1080` (`480×720` preview) with zero clipping or overflow.
4. **Typewriter & animation cleanup:** Returning to Menu or skipping Briefing early via `TAP / PRESS SPACE TO DEPLOY` must cleanly stop/complete the typewriter tween, radar transition tween, and star sparkle tweens without null-reference errors.
5. **Menu 3D background isolation:** Adding the hovering helicopter headlights and lower-left planted sniper rifle silhouette for the Main Menu background (`is_menu_bg = true`) must not affect Mission 05 gameplay when deployed.

---

### Task 1: Update Viewport (`project.godot`) & Mission Metadata (`scripts/MissionData.gd`)

**Files:**
- Modify: `project.godot:22-25`
- Modify: `scripts/MissionData.gd:33-134`

**Interfaces:**
- `MissionData.MISSIONS` entries add `"duration_label": String` and `"intel_hint": String`, with updated L-01..L-05 titles, bullet counts (`2, 3, 4, 5, 5`), L-02 `RED TIE PROTOCOL`, L-05 `IRON CONVOY` (`385m`, `wind_mps = -11.0`).

- [ ] **Step 1: Update `project.godot` viewport to `720×1080` and window override to `480×720`**
- [ ] **Step 2: Update `MissionData.gd` mission catalog metadata cleanly**
- [ ] **Step 3: Run headless Godot check to verify `MissionData` compiles with 0 errors**

---

### Task 2: Build Chamfered Tactical UI Primitives & Custom Widgets (`scripts/TacticalUI.gd`)

**Files:**
- Create: `scripts/TacticalUI.gd` (`class_name TacticalUI`)

**Interfaces:**
- `TacticalButton` (chamfered octagonal `Button` with animated cyan/amber glow, hover/press scale & sound, optional pulsing outer corner brackets `⌜ ⌝ ⌞ ⌟`).
- `TitleReticleControl` (`DEADSHOT` with animated rotating amber crosshair reticle integrated as the letter `O`).
- `TopographicMapControl` (navy topographic contour lines + glowing amber vertical dotted connector line + ~1.0s neon-yellow radar sweep & pulsing target lock-on transition).
- `ChamferCardButton` (2 opposite sharp `90°` corners + 2 opposite chamfered corners, procedural biome thumbnail, mission code/title/duration/bullets/stars/lock, amber selection border + outer corner brackets).
- `TargetReconCard` (notched right edge, animated side HUD tick bars, mission-specific glowing target silhouette for L-01..L-05).
- `RifleSilhouetteControl` (vector silhouettes for `m40_standard`, `m24_valkyrie`, `csr99_phantom`).
- `SparkleOverlayControl` (golden star sparkle particles + diagonal glass sheen + scanline overlay).

- [ ] **Step 1: Implement `scripts/TacticalUI.gd` with clean custom-drawn `Control` subclasses and helpers**
- [ ] **Step 2: Verify `TacticalUI.gd` parses cleanly in Godot 4.7.2 `--import --headless --quit`**

---

### Task 3: Redesign Main Menu, Level Select, Briefing, Completion/Fail & Settings (`scripts/Main.gd` + `scripts/MissionSceneBase.gd`)

**Files:**
- Modify: `scripts/Main.gd`
- Modify: `scripts/MissionSceneBase.gd` (menu-only `is_menu_bg` helicopter headlights & planted foreground rifle silhouette in `Main.gd`)

**Interfaces:**
- `Main.gd` adds `UIView` enum (`MAIN_MENU`, `LEVEL_SELECT`, `RADAR_TRANSITION`) or `GameManager` state sync so Main Menu -> `MISSIONS` opens full-screen `level_select_panel`, `DEPLOY MISSION` deploys unlocked mission or runs radar lock-on into `BRIEFING`, and `SPACE` / `ENTER` / `ESC` navigate all UI screens cleanly.

- [ ] **Step 1: Update `Main.gd` Main Menu screen** (top operator badge + gear/menu icons, `SLAPJAM #3 • ONE BUTTON` pill, `DEADSHOT` with crosshair `O`, 3 cyan-numbered sequential-pulse pills, chamfered `DEPLOY MISSION` with corner brackets + `MISSIONS` + `SETTINGS`, planted lower-left sniper rifle + helicopter headlights on menu 3D background).
- [ ] **Step 2: Implement Level Select screen & 1.0s neon-yellow radar transition** (top stars + equipped rifle card, topographic background + vertical dotted amber line linking L-01..L-05 bottom-to-top, 2-sharp/2-chamfered cards, `DEPLOY SELECTED` + `BACK`, radar lock-on animation before `BRIEFING`).
- [ ] **Step 3: Redesign Target Info / Mission Briefing screen** (scanlines + blurred 3D backdrop, cyan `MISSION BRIEFING` / `SPECTRE-9 // ENCRYPTED UPLINK` banner with chevrons & warning triangle, amber level banner, notched `TARGET RECON` card with L-01..L-05 glowing silhouette + `RANGE | WIND | AMMO` + `INTEL HINT:`, `BRIEFING` dossier with typewriter reveal, blinking cursor, green uplink dot & animated audio waveform bars, glowing amber `TAP / PRESS SPACE TO DEPLOY`).
- [ ] **Step 4: Redesign Level Completion / Mission Failed screen & Settings drawer** (diagonal glass sheen card, emerald `OPERATION COMPLETE` + golden sweep / crimson `MISSION FAILED`, 2-column animated score tally, sequential 3 golden stars + sparkles, cyan `RIFLE UNLOCKED` banner with rifle silhouette, chamfered `NEXT MISSION` / `RETRY` / `MAIN MENU`, polished chamfered `SETTINGS` drawer).
- [ ] **Step 5: Wire keyboard (`SPACE` / `ENTER` / `ESC`) & touch/mouse parity across all 4 UI screens**

---

### Task 4: Validate in Godot 4.7.2, Automated UI Check & Launch Live Window

**Files:**
- Scratch test: `test_phase1_ui.gd`

- [ ] **Step 1: Run Godot 4.7.2 `--headless --import --quit` and `--headless --quit-after 10` (`0` errors, `0` warnings)**
- [ ] **Step 2: Run automated UI verification script testing Main Menu, Level Select (5 cards, selection, radar transition), Briefing (typewriter & deploy), Completion/Fail screens, Settings drawer, and `720×1080` layout**
- [ ] **Step 3: Launch live Godot window via `godot` `run_project` and verify `get_debug_output` has `0` errors**
