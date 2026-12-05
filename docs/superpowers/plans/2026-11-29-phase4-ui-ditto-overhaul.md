# Phase 4 Visual Overhaul: AAA Glassmorphism & Reference-Matched Tactical UI

> **Constraint:** Zero changes to story, 5-level gameplay logic, bullet limits, controls, or settings logic. Pure UI/visual polish + the 2 spotted gameplay visual fixes (`BulletSimulation.gd` near-camera trail clamp, `Main.gd` telemetry auto-fade).

## Components
1. **`assets/shaders/ui_glass.gdshader` (new, WebGL2-safe):** Single-pass `canvas_item` frosted glass blur (`hint_screen_texture, filter_linear`, 5/9-tap soft blur + dark tint + diagonal specular sheen + optional subtle noise/scanline) used behind Briefing, Level Select cards, Result card, and Settings drawer.
2. **`scripts/TacticalUI.gd`:**
   - Multi-stop gradient chamfer drawing (`draw_chamfer_gradient_box` with per-vertex color interpolation + soft outer glow halo + top inner bevel rim + metallic dark/amber variants + white `BACK` variant).
   - Multi-layer atmospheric `draw_biome_thumb` (sky gradient, sun/moon glow, 3 parallax terrain layers, mist).
   - 10-facet 3D shaded gold stars (`draw_star_3d`) with bright bevel highlights & starburst glow.
   - Shaded glossy 3D brass cartridge drawer (`draw_brass_cartridge`).
   - Upgraded `TargetReconCard` (smoothly shaded dark operative bust + glowing crimson Red Tie + metallic 3D Silver Briefcase + holographic scan ring + upper `"TARGET RECON"` notch + nested `RANGE | WIND | AMMO` gradient tiles).
   - Upgraded `CompletionCardBackdrop` (luminous white-cyan edge glint nodes, diagonal glass sheen, emerald/crimson textured header with golden light sweep, score row divider lines + golden total sweep flash, starburst sparkles).
   - Upgraded `TopographicMapLayer` (denser amber/cyan contour rings, glowing dotted progression line + late-stage neon-yellow radar wedge & pulsing target lock-on).
3. **`scripts/ScopeOverlay.gd`:**
   - Soft inward radial lens edge shadow (`28px` glass depth vignette), textured dark anodized housing bands, upper elevation turret cap, golden bottom-bezel stability arc with warm outer glow, and crisp FLIR Thermal lens (`THERMAL FLIR • 240m`, temperature gradient bar with live pointer arrow, cyan corner/lock brackets).
4. **`scripts/Main.gd` & `scripts/BulletSimulation.gd`:**
   - Wire frosted glass backdrop (`ui_glass.gdshader`) on Briefing, Result, and Settings; upgrade Main Menu 3-step pills with active glowing cyan indicator bar; match Result star layout (3D faceted stars + `OPERATION COMPLETE` + `RIFLE UNLOCKED` cyan card + glossy `NEXT MISSION` / dark metallic `RETRY` / `MAIN MENU`); upgrade HUD `top_bar` glass containers & `draw_brass_cartridge` ammo icons; add telemetry banner auto-fade (~1.1s) and clear on next hold/shot.
   - Fix `BulletSimulation.gd` near-camera yellow triangle flash by skipping trail segments and hiding `_bullet_mesh` within `2.6m` of the active camera.
