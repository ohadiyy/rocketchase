# RocketChase

**You are the missile.**

A 3D arcade chase game for tablets, built with **Godot 4.8-stable** and GDScript only.
You are a missile with infinite fuel. Steer with one finger, ram planes to earn coins,
buy upgrades, unlock five skies, and never hit the ground.

![Start screen](docs/screenshots/01_start.png)

More screenshots are in [docs/screenshots/](docs/screenshots/):
`02_skies`, `03_upgrades`, `04_how_to_play`, `05_settings`, `06_launch`, `07_chase`,
`08_explosion`, `09_combo_hit`, `10_crash_splash`, `11_results`.
They are captured on every push by the CI screenshot job (see below).

## What is in the game

- **Flight**: hand-integrated missile physics at 60 Hz (thrust, quadratic drag, gravity,
  alignment/grip, speed-dependent turn rate, stall nose-drop, soft 900 m ceiling,
  2,400 m world disc with TURN BACK warning and auto-bank). Finger drag = virtual stick
  with 12 px dead zone and full deflection at 140 px. Second finger, the BOOST button,
  Shift or right mouse button fires the booster (+45% thrust, no meter, no limit).
  Keyboard for desktop testing: WASD / arrows steer, Shift boosts, Esc pauses.
- **Planes**: six types (Prop, Cargo, Passenger Jet, Fighter, Stealth, Golden) with
  distinct low-poly models, speeds, cash, shock damage, hit radii and AI (wander, mild
  evasion, active evasion, golden flee + 25 s despawn).
- **Economy**: exact Chapter 12 numbers in `scripts/economy.gd` and `scripts/tuning.gd`:
  six upgrade tracks × 10 levels, five skies, combo multiplier, near-miss bonus, wallet
  cap, paint unlocks (Red, Blue at 25 planes, Gold at 150, Rainbow trail at 500).
- **Screens**: splash, Start (live 3D diorama), How to Play, Skies, Upgrades (live 3D
  missile preview), Settings, launch sequence, run + HUD, pause, crash slow-motion,
  results.
- **Skies**: Green Coast, Desert Canyon, Arctic Sea (snowfall), Tropical Islands
  (volcano), Sunset Peaks. Each is an analytic heightmap island diorama with vertex
  colours, water plane, gradient sky, sun, fog, clouds and props.
- **Sound**: all audio is synthesized at runtime in `scripts/audio_manager.gd` (engine
  loop, wind, boost layer, menu music, explosions, dings, whoosh, clank, splash,
  sparkle). Haptics: 40 ms hit / 120 ms crash / 15 ms purchase.
- **No ads, no IAP, no accounts, no analytics, no timers, no fuel gauge, no weapons.**

## Install the APK (Android tablet)

1. Open the [Releases](../../releases) page and download `rocketchase.apk` from the
   latest release (`v1.0.3`), or download the `rocketchase-apk` artifact of the latest
   green workflow run.
2. Allow "Install unknown apps" for your file manager / browser, then open the APK.
3. The APK is debug-signed (fine for sideloading), package `com.ohadapps.rocketchase`,
   `arm64-v8a`, min SDK 24, landscape, immersive mode.

## Controls

| Action | Touch | Keyboard (desktop testing) |
| --- | --- | --- |
| Steer | Drag anywhere (virtual stick) | WASD / arrow keys |
| Boost | Second finger anywhere, or BOOST button | Shift or right mouse button |
| Start / skip launch | Tap | any key / click |
| Pause | Pause button (top corner), Android back | Esc |
| Menus | Tap; Android back returns | Esc |

## Build locally

Requirements: Linux, Godot **4.8-stable** (headless editor is enough for tests) and the
matching 4.8-stable export templates for an APK.

```bash
godot --headless --path . --import                      # import assets
godot --headless --path . --script tests/physics_test.gd   # Chapter 5.3 numbers
godot --headless --path . --script tests/balance_test.gd   # Chapter 12 economy
godot --headless --path . --export-debug "Android" build/rocketchase.apk
```

For the Android export, Godot needs an Android SDK (platform tools, build tools,
platform) and the bundled debug keystore. The CI workflow
`.github/workflows/build.yml` does all of this on `ubuntu-latest`.

Screenshots (uses Xvfb + software OpenGL):

```bash
LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a -s "-screen 0 1280x720x24" \
  godot --path . --rendering-method gl_compatibility --rendering-driver opengl3 \
  --audio-driver Dummy --resolution 1280x720 -- --shots "$PWD/docs/screenshots"
```

The `-- --shots <dir>` tour sets a fixed demo save state in memory, visits every screen,
plays a scripted launch, chase, two hits (with combo), a water crash and the results
panel, and writes `docs/screenshots/*.png`. In CI these PNGs are uploaded as the
`rocketchase-screenshots` artifact and committed back to `main`.

## CI and releases

`.github/workflows/build.yml` runs on every push and on `workflow_dispatch`:

1. **build** job: installs Godot 4.8-stable + export templates, configures the Android
   SDK/debug keystore, imports the project, runs the physics and balance tests (the build
   fails if either fails), exports the debug-signed APK, uploads it as the
   `rocketchase-apk` artifact, and attaches it to a GitHub Release for tags `v*`.
2. **screenshots** job: captures the scripted screenshot tour, uploads the
   `rocketchase-screenshots` artifact and commits the PNGs to `docs/screenshots/`.

Milestone tags: `v0.1` = M0 skeleton, `v0.2`–`v0.5` = M1–M4 content milestones,
`v1.0` = M5 final. The APK attached to each tag builds that tag's commit.

## Save data

Single JSON file `user://save.json` (on Android: the app's private `files/` folder) with
`schema version` = 1. Fields: `wallet`, `levels` (six tracks), `unlocked_skies`,
`selected_sky`, `paint`, `records` (best planes, best cash, best combo, total planes,
total flight time, total distance, runs) and `settings` (music, sfx, vibration, shake,
sensitivity, HUD flip, quality). Every purchase, run end and settings change writes
atomically (temp file + rename). A corrupt or older file is copied to `save.bak.json`,
a fresh save starts, and a one-line notice is shown on the Start screen. Uninstalling
the app deletes progress.

## Project layout

```
project.godot / export_presets.cfg / README.md / LICENSE / icon.svg
assets/            CREDITS.md, models/*.glb (Kenney CC0), fonts/Fredoka.ttf (OFL)
scenes/            main, menu_*, game, missile, plane, explosion, hud, skies/sky1..sky5
scripts/           tuning.gd (all Appendix A constants), economy.gd, save_game.gd,
                   audio_manager.gd, missile_model.gd, missile.gd, plane.gd, spawner.gd,
                   explosion.gd, world.gd, sky_data.gd, camera_rig.gd, hud.gd, game.gd,
                   main.gd, ui_kit.gd, vibrate.gd, mesh_util.gd, sky_def.gd, menus/*.gd,
                   ui/*.gd
tests/             physics_test.gd, balance_test.gd (both run headless in CI)
tools/             dev helpers (not exported)
docs/              SPEC.md, screenshots/
.github/workflows/ build.yml
```

Runtime node trees are built in code from small hand-written `.tscn` files: a `.tscn`
holds a root node and its script; the script builds the children. Every gameplay number
lives in `scripts/tuning.gd` (Appendix A mirror) or `scripts/economy.gd` (Chapter 12
tables).

## Spec deviations and choices (things the spec left open or that contradict each other)

All Chapter 12 prices, cash values, sky unlocks, multipliers, populations, combo, golden
and near-miss numbers are used **exactly**. Where the spec's physics table contradicts its
own force model, the force model (and the mandatory physics test ranges) won:

1. **Top speed from the force model.** Cruise at L0 comes out at ≈86 m/s (target 80–90,
   ok). With thrust 26 + 1.6/level and drag k = 0.0036 × 0.965^level, all-maxed top speed
   is ≈130 m/s (thrust 42 vs drag), not the 118 m/s printed in Ch. 5.3, and boost top
   speed is ≈102 m/s at L0 (boost ×1.45), not 112. The printed constants (26 / 1.45 /
   0.0036 / 7.5 / 42°) are untouched; the cruise/+1.1 aero bonuses are used for the
   turn-rate curve and the HUD/audio speed reference. The physics test asserts what the
   spec requires to hold (80–90 m/s L0 cruise, 3.5–5.5 s reversal, > 120 m/s dive,
   < 2.5 s stall recovery).
2. **Dive speed.** With k = 0.0036, thrust 26 and gravity 7.5, an aligned dive terminal
   speed is only ≈96 m/s, so "dive from 600 m exceeds 120 m/s / up to ~140 m/s" cannot
   happen. Drag is relieved in proportion to how steeply the nose points down
   (`Tuning.DIVE_DRAG_RELIEF = 0.65`). Level cruise and climbs are unaffected; a 45° dive
   from 600 m reaches ≈125 m/s and a vertical dive ≈140 m/s.
3. **Maxed turn rate at cruise** is 68°/s as specified, and turn rate falls linearly
   with speed above cruise to 30°/s at 1.32 × cruise.
4. **Perfect endgame run ceiling** (Ch. 17.1). The literal "5 min × 5 planes/min × the
   single best plane cash × ×1.5 combo + golden" is 32,832 coins, which contradicts the
   spec's own 25,000 ceiling. The balance test uses the spawn mix for the 24 regular
   planes (Sky 5 mix at ×1.5) plus one golden plane = 23,386 coins ≤ 25,000.
5. **Golden plane "never twice in a row"** is implemented as a flag on the spawner.
6. **Stealth markers**: stealth jets show a marker within 260 m; with Sensors L6 they
   show at full sensor range. All markers are limited to the sensor range (700 m + 70 m
   per Sensors level).
7. **Spec document.** The original PDF was only available as attached text in the build
   environment, not as a file in the repository sandbox, so `docs/SPEC.md` holds the
   reference copy of the numbers, copy deck and structure used for the build instead of
   `docs/SPEC.pdf`.
8. **Plane models** are built from primitives in code (distinct low-poly silhouettes per
   type, under 1.5k triangles each). Trees, houses, the fountain and the colormap
   texture are CC0 Kenney GLBs (see `assets/CREDITS.md`); if a GLB is missing the game
   falls back to a primitive tree.
9. **Menu music** is synthesized in code (no external audio assets at all).
10. **Screenshot job** also runs in the same workflow and commits PNGs back to `main`
    with `[skip ci]` (a push made with `GITHUB_TOKEN` does not re-trigger workflows).
11. **Min SDK 24 on the non-Gradle export.** The prebuilt-APK Android export does not
    allow overriding the min SDK, so the preset leaves it empty and uses the template
    default. The exported APK manifest declares `minSdkVersion 24`, `targetSdkVersion 36`
    (checked in CI and read from the built APK); it is debug-signed, `arm64-v8a` only,
    package `com.ohadapps.rocketchase`.
12. **Android uses the Compatibility (OpenGL ES 3) renderer (v1.0.1).** The project
    keeps `rendering_method = mobile` for desktop, but `rendering_method.mobile` is set
    to `gl_compatibility` because the Vulkan mobile renderer has open random-crash bugs
    on Adreno GPUs (Samsung tablets/phones included). 3D MSAA is off, snowfall uses CPU
    particles, and the transition between screens frees the old 3D scene before building
    the next one. The look is the same as the CI screenshots (which already render with
    OpenGL).
13. **Safe-area layout (v1.0.1).** Menus and the HUD keep a margin from the Android
    safe area (`DisplayServer.get_display_safe_area()`), so titles and buttons stay
    clear of the camera cutout and rounded corners on 16:10 tablets. Popups, distance
    labels and the results panel are clamped/grown to fit the screen; markers draw under
    the HUD panels; upgrade rows show their "Next" text under the effect line so it
    never wraps or clips.
14. **Graphics pass (v1.0.2).** Custom lightweight shaders add a gradient sky with sun
    disc, halo and stars on dark skies (`shaders/sky.gdshader`), a stylised sea with
    rolling waves and fresnel sky blend (`shaders/water.gdshader`), and terrain grain
    plus valley shading (`shaders/terrain.gdshader`). Glow is faked with additive
    billboard sprites (`scripts/fx.gd`) on the engine flame, fireballs, embers, the
    golden plane and the lighthouse lamp, because the Compatibility (OpenGL) renderer
    used on Android has no bloom. Clouds, smoke, contrails, snow and sparkles use soft
    procedural puff textures, FXAA is on (`screen_space_aa=1`), and the missile/plane
    materials are less flat. No new image or audio assets were added; all textures are
    generated at runtime.
15. **Crash hardening and diagnostics (v1.0.2).** On Android the "Auto" quality now
    uses the light profile, the real-time sun shadow pass is off (terrain never casts
    shadows there), the sea mesh is coarser, and the upgrades preview SubViewport is
    smaller and renders no shadow map. `scripts/diag.gd` writes one small log per run to
    `user://rocketchase.log` (device, renderer, window/safe area, screen changes) and
    marks whether the run ended cleanly, so a remaining crash can be traced.

16. **Right-to-left system languages (v1.0.3).** On a tablet whose system language
    is right-to-left (for example Hebrew), Godot mirrors every container and anchor
    to right-to-left. The game UI is English and left-to-right, so menus were
    mirrored and pushed off the left edge. Every screen root now forces the
    left-to-right layout direction (`UiKit.full_rect`), and the project sets
    `internationalization/rendering/root_node_layout_direction=1`.
17. **Android crash hardening, part 2 (v1.0.3).** Public Godot bug reports show the
    Compatibility (OpenGL ES 3) renderer on Android can crash when a 3D scene is
    freed and another one is loaded, especially a `SubViewport` with its own 3D
    scene. On Android the Upgrades screen now shows a drawn 2D missile card instead
    of the 3D preview SubViewport, the 3D world is kept in a small cache (two
    worlds) and handed between the menu and a run instead of being freed and
    rebuilt, and Android uses only built-in materials: `ProceduralSkyMaterial`,
    `StandardMaterial3D` terrain and a flat standard-material sea. The custom sky,
    terrain and water shaders from the v1.0.2 graphics pass remain on desktop.

## Credits

- Models: Kenney (kenney.nl) City Kit & Nature Kit, CC0 — see `assets/CREDITS.md`.
- Font: Fredoka (The Fredoka Project Authors), SIL OFL 1.1 — `assets/fonts/OFL.txt`.
- Everything else (missile, planes, terrain, water, clouds, effects, sound, music) is
  generated by code in this repository.
- Engine: Godot Engine 4.8-stable (MIT).

Code license: MIT (`LICENSE`).
