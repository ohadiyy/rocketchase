# Asset credits

Every asset in RocketChase is CC0, OFL or built procedurally in code.
No copyrighted or ripped assets are used.

## 3D models

| File | Source | Author | License |
| --- | --- | --- | --- |
| `assets/models/building-small-a.glb` | Kenney City Kit (Buildings), kenney.nl/assets/city-kit-buildings | Kenney (kenney.nl) | CC0 1.0 |
| `assets/models/building-small-b.glb` | Kenney City Kit (Buildings), kenney.nl/assets/city-kit-buildings | Kenney (kenney.nl) | CC0 1.0 |
| `assets/models/building-small-c.glb` | Kenney City Kit (Buildings), kenney.nl/assets/city-kit-buildings | Kenney (kenney.nl) | CC0 1.0 |
| `assets/models/building-small-d.glb` | Kenney City Kit (Buildings), kenney.nl/assets/city-kit-buildings | Kenney (kenney.nl) | CC0 1.0 |
| `assets/models/building-garage.glb` | Kenney City Kit (Buildings), kenney.nl/assets/city-kit-buildings | Kenney (kenney.nl) | CC0 1.0 |
| `assets/models/grass-trees.glb` | Kenney Nature Kit, kenney.nl/assets/nature-kit | Kenney (kenney.nl) | CC0 1.0 |
| `assets/models/grass-trees-tall.glb` | Kenney Nature Kit, kenney.nl/assets/nature-kit | Kenney (kenney.nl) | CC0 1.0 |
| `assets/models/pavement-fountain.glb` | Kenney City Kit (Roads/Props), kenney.nl/assets/city-kit-roads | Kenney (kenney.nl) | CC0 1.0 |

The files were copied from the CC0 "Kenney Starter Kit: City Builder"
(GitHub: `mdabees/kenney-starter-kit-city-builder`, folder `models/`), which
redistributes Kenney City Kit and Nature Kit models under CC0.
If a GLB model is missing at runtime, the game falls back to a procedural
primitive with the same footprint.

Everything else is procedural code and has no third-party license:

- Missile, all six plane types, explosion debris, lighthouse, ships, rocks,
  cacti, palms, icebergs, volcano: built from Godot primitive meshes in
  `scripts/missile.gd`, `scripts/plane.gd`, `scripts/explosion.gd`,
  `scripts/world.gd`.
- Terrain heightmap mesh, water, clouds, particles: generated in
  `scripts/world.gd`.
- All sound effects, engine/wind loops and menu music: synthesized at runtime
  in `scripts/audio_manager.gd`.

## Font

| File | Source | Author | License |
| --- | --- | --- | --- |
| `assets/fonts/Fredoka.ttf` | Google Fonts, github.com/google/fonts (ofl/fredoka) | The Fredoka Project Authors | SIL Open Font License 1.1 (`assets/fonts/OFL.txt`) |

## Engine

Godot Engine 4.8-stable (MIT). godotengine.org
