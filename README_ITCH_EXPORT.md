# DEADSHOT — ONE PERFECT BULLET (Slapjam #3)

## Quick Run & HTML5 Export for itch.io

1. **Open in Godot 4.7.2:**
   - Launch Godot (`/Users/abdulrehman/Desktop/game_Hack/GoDot/Godot.app`).
   - Click **Import** and select `/Users/abdulrehman/Desktop/gunshot/project.godot`.
   - Press **Play (F5)** to test all 5 missions in the `720×1080` portrait viewport (`480×720` preview).

2. **Single-Threaded HTML5 Build (`deadshot-web.zip`):**
   - Preset **Web** in `export_presets.cfg` uses `variant/thread_support = false` and `progressive_web_app/ensure_cross_origin_isolation_headers = false` for instant iOS Safari, Android Chrome, and itch.io embed compatibility.
   - Exported files live in `builds/web/` and are packaged at **`/Users/abdulrehman/Desktop/gunshot/deadshot-web.zip`** with `index.html` at the zip root.

3. **Upload to itch.io (Slapjam #3):**
   - **Kind of project:** `HTML`
   - **Upload:** `deadshot-web.zip` → check **"This file will be played in the browser"**
   - **Cover Image:** `itch_submission/cover_630x500.png` (`630 × 500`)
   - **Screenshots:** `itch_submission/screenshots/01_main_menu.png` through `05_iron_convoy_l5.png`
   - **Embed options:** Viewport dimensions **`480 × 720`**, **Mobile friendly** ON, **Fullscreen button** ON
   - **Frame options:** **SharedArrayBuffer** OFF (not needed since Thread Support is disabled)
   - **Submit** to Slapjam #3 before **November 30, 2026 at 15:00 UTC**.

## Ready-to-Paste itch.io Description

> **One Button. One Breath. One Perfect Bullet.**
>
> Step into the boots of elite sniper **Vesper** in **DEADSHOT — ONE PERFECT BULLET**, a low-poly 3D tactical sniper game crafted in Godot 4.7.2 for **Slapjam #3** around a pure **ONE BUTTON** control scheme.
>
> ### Controls (Touch / Mouse / `SPACE`)
> 1. **HOLD TO ZOOM** — Press & hold anywhere on screen (or hold `SPACE`) to zoom into your optic (`55° → 18°`) and steady your breathing into the golden sweet spot (`1.2s–2.8s`).
> 2. **DRAG TO AIM** — Slide your finger or move your mouse while holding to smoothly steer the reticle onto the target (quick tap `< 0.18s` cancels without firing).
> 3. **RELEASE TO FIRE** — Lift your finger/mouse/key to send a single 7.62mm tracer round downrange with wind drift, gravity drop, and slow-motion impact cam (`ESC` / `II` pauses anytime).
>
> ### 5 Escalating Operations
> - **01 · COLD ZERO (Alpine Range — 140m, 2 Bullets):** Recalibrate optics and eliminate the crimson-armored commander beside the radio mast without hitting perimeter sentries.
> - **02 · RED TIE PROTOCOL (Desert Outpost — 185m, 3 Bullets):** Deduce and eliminate the courier in the white shirt, **red tie**, and silver briefcase walking among fuel mechanics and guards.
> - **03 · MISTWATCH (Forest Radar Tower — 210m, 4 Bullets):** Time your shot through heavy rain as the recon specialist crosses between solid wooden cover panels.
> - **04 · DARK CIRCUIT (Night Substation — 240m, 5 Bullets):** Track the **molten thermal saboteur** through your circular **FLIR Thermal Scope** amid cold-signature substation guards and sweeping searchlights.
> - **05 · IRON CONVOY (Desert Canyon — 385m, 5 Bullets, 60s Countdown):** Lead against a gale-force `11 m/s W` crosswind and blow out the **lead armored truck's front wheel/engine** before the convoy escapes!
>
> ### AI Usage Disclosure
> Built for Slapjam #3 using Godot Engine 4.7.2 (WebGL2 Compatibility renderer) with AI assistance (Google Antigravity / Gemini) for game design planning, GDScript architecture, procedural low-poly 3D geometry, GLSL thermal scope shader, and synthesized audio assets.
