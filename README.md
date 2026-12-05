# DEADSHOT — ONE PERFECT BULLET

A one-button tactical 3D low-poly sniper game built in **Godot 4.7.2** (`GL Compatibility` / WebGL2) for **Slapjam #3**, designed for mobile portrait (`720×1080`, `480×720` embed) and desktop browsers.

---

## Controls (Touch / Mouse / `SPACE`)

1. **HOLD TO ZOOM** — Press and hold anywhere on screen (or hold `SPACE`) to raise your optic (`55° → 18°` FOV) and steady your breath into the golden stability window (`1.2s–2.8s`; holding past `2.8s` introduces lung fatigue tremor).
2. **DRAG TO AIM** — Slide your finger or move your mouse while holding to steer the reticle onto your target. A quick tap (`< 0.18s`) cancels scope zoom without firing.
3. **RELEASE TO FIRE** — Release to send a single ballistic round downrange with gravity drop, crosswind drift, golden vapor trail, and slow-motion impact camera (`ESC` or the HUD pause button pauses anytime).

---

## Missions & Arsenal

| Mission | Operation | Biome | Range | Crosswind | Ammo | Notes & Target |
| :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| **M-01** | **COLD ZERO** | Alpine | `140m` | `2 m/s E` | 2 | Command Target (crimson armored vest) beside the radio mast |
| **M-02** | **RED TIE PROTOCOL** | Desert | `185m` | `5 m/s W` | 3 | Syndicate Courier (red tie + silver briefcase); avoid yellow fuel mechanics *(Unlocks **M24-Valkyrie**)* |
| **M-03** | **MISTWATCH** | Forest | `210m` | `4 m/s E` | 4 | Recon Specialist (blinking red beacon) patrolling behind wooden cover in heavy rain |
| **M-04** | **DARK CIRCUIT** | Thermal Night | `240m` | `7 m/s W` | 5 | Chief Saboteur tracked via **FLIR Thermal Scope** across substation searchlights *(Unlocks **CSR-99 Phantom**)* |
| **M-05** | **IRON CONVOY** | Desert Sunset | `385m` | `11 m/s W` | 5 | `60s` extraction timer — engage the center VIP armored truck with the **AT-4 Phantom Launcher** |

### Weapon Progression
- **M40-A5 Tactical** — Standard issue bolt-action rifle (`320` muzzle velocity)
- **M24-Valkyrie** *(Unlocked after M-02)* — `-22%` breathing sway, `-8%` wind drift
- **CSR-99 Phantom** *(Unlocked after M-04)* — `385` muzzle velocity, `-28%` sway, `-24%` wind drift
- **AT-4 Phantom Launcher** *(M-05 Finale)* — Anti-armor rocket launcher

---

## Repository Structure

```text
.
├── .gitignore
├── README.md
├── README_ITCH_EXPORT.md               # itch.io Slapjam #3 upload checklist
├── deadshot-web.zip                    # Ready-to-upload single-threaded HTML5/WebGL2 build
├── project.godot                       # Godot 4.7.2 project root (720×1080 portrait, GL Compatibility)
├── export_presets.cfg                  # Web export preset (thread_support = false)
├── icon.svg / icon.svg.import          # Project icon
├── assets/
│   ├── audio/                          # 25 WAV SFX/ambience files + .import configs
│   └── shaders/                        # thermal_scope.gdshader, ui_glass.gdshader
├── autoload/                           # AudioManager.gd, GameManager.gd, SaveManager.gd
├── builds/                             # Contains .gdignore for local Web exports (builds/web/)
├── docs/superpowers/plans/             # Phase 1–4 & export planning docs
├── itch_submission/                    # cover_630x500.png + 720×1080 submission screenshots
├── scenes/main/Main.tscn               # Entry scene
├── screenshots/                        # QA & Phase 4 UI comparison captures
└── scripts/                            # Main.gd, TacticalUI.gd, SniperController.gd, etc.
```

---

## Running & Exporting (Godot 4.7.2)

1. **Run in Editor:**
   - Open **Godot 4.7.2**, click **Import**, and select [`project.godot`](project.godot).
   - Press **Play (`F5`)** to run the `720×1080` portrait viewport (`480×720` preview window).
2. **Export HTML5 / WebGL2 Build:**
   - Use **Project → Export… → Web** (configured in [`export_presets.cfg`](export_presets.cfg) with `variant/thread_support = false` and `progressive_web_app/ensure_cross_origin_isolation_headers = false` for mobile browser & itch.io compatibility without `SharedArrayBuffer`).
   - Output writes to `builds/web/index.html` (gitignored via `builds/*`); package the contents of `builds/web/` with `index.html` at the zip root (matching [`deadshot-web.zip`](deadshot-web.zip)).
3. **itch.io Embed Settings:**
   - Kind of project: **HTML** (`deadshot-web.zip` set to play in browser)
   - Viewport: **`480 × 720`**, **Mobile friendly** ON, **Fullscreen button** ON, **SharedArrayBuffer** OFF.
