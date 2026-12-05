# Phase 3: Tactical Scope HUD, FLIR Thermal Mode & Ballistic Polish

> **Goal:** Match the reference scope HUDs (`1 sjniper.mp4`, `2 thermal shot.mp4`, Level 3 rain droplets & bolt cutaway, Level 5 realistic scale & brass shell ejection) while preserving WebGL2 compatibility and bullet-proof mobile touch/mouse/`SPACE` release.

## Scope & Files
1. **`assets/shaders/thermal_scope.gdshader` (new):** Screen-space circular FLIR thermal shader (`hint_screen_texture, filter_linear`) mapping cold substation steel/sky to deep indigo/cobalt and warm emitters (`thermal_saboteur`, coils, sparks, muzzle flash) to molten orange/yellow/white-hot inside the inner scope radius.
2. **`scripts/LowPolyBuilder.gd` & `scripts/TargetUnit.gd`:**
   - Add tactical crimson bolt-handle detail on `create_sniper_rifle()` for Level 3 bolt-action close-up readability.
   - Brighten `thermal_saboteur` materials to white-hot emission on `trigger_hit_knockdown()`.
3. **`scripts/ScopeOverlay.gd`:**
   - Standard mode (`is_thermal = false`): Matte-black bevel housing + top turret cap + subtle rim shading/ticks, optional Level 3 bezel water droplets (`has_rain_droplets`), sharp dark mil-dot crosshair with red center cross (`+`), glowing amber wind-compensation chevron (`>` / `<`), cyan rangefinder pill (`140m • 8.0x`..`385m • 12.0x`) + miniature elevation curve graphic, and golden bottom-bezel stability arc.
   - Thermal FLIR mode (`is_thermal = true` on Level 4): `THERMAL FLIR • 240m` bezel header, inner degree arc ticks, corner & center cyan lock-on brackets, glowing ice-cyan stadia reticle, right-side vertical `-500..300` temperature bar, and cyan bottom-bezel stability arc.
4. **`scripts/BulletSimulation.gd`:**
   - Slim tracer bullet (`radius 0.018`, `height 0.16`) and slender supersonic vapor trail (`width 0.004..0.022`) so projectiles never look oversized.
   - Support deferred camera handoff (`cam_delay_sec: float = 0.0`) so Level 3 plays its `0.28s` receiver/bolt close-up cleanly before cutting downrange to impact.
5. **`scripts/SniperController.gd` & `scripts/Main.gd`:**
   - Add spinning brass shell casing ejection (`_eject_shell_casing()`) and Level 3 `0.28s` side-angle `cutaway_camera` close-up on shot release.
   - Upgrade top HUD bar in `Main.gd` with compact `W — E` compass strip, glowing brass cartridges, chamfered `PAUSE` (`II`) button + lightweight Pause overlay (`RESUME`, `RESTART`, `MAIN MENU`), and wire `thermal_rect` before `ScopeOverlay`.
   - Harden global `_input` release handling for `InputEventScreenTouch`, `InputEventMouseButton`, and `KEY_SPACE` whenever `sniper_rig.is_any_hold_active()` so touch-end never sticks.

## Verification
- `Godot --headless --import --quit` + `--quit-after 8` (`0` errors, `0` shader compile errors).
- Headless Phase 3 unit test + `720×1080` live viewport screenshot captures of Level 2 Standard Scope, Level 4 FLIR Thermal Scope, and Level 5 Convoy Scope (`385m • 12.0x`).
- Launch live Godot via `godot` `run_project` and confirm `get_debug_output` has `"errors": []`.
