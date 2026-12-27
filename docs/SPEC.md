# RocketChase — Game Specification v1.0 (reference copy)

The original task attached `rocketchase-game-spec.pdf` as text. The PDF file itself was
not present in the build sandbox, so this file keeps the numbers, copy and structure
that the build follows. The machine-readable source of truth is `scripts/tuning.gd`
(Appendix A) and `scripts/economy.gd` (Chapters 6, 8, 12, 13).

## 1. Concept

3D arcade chase game for a tablet. The player is a missile: after a short launch, drag
with one finger to steer, ram planes to earn coins, do not hit the ground. Runs end in a
crash or when hull reaches 0; the player keeps 100 % of earned coins. Progression:
6 upgrade tracks × 10 levels, 5 unlockable skies, plane types that get faster and
richer. No ads, no IAP, no accounts, no analytics, no fuel gauge, no timer, no weapons.

## 2. Copy deck (Appendix B)

| Where | Text |
| --- | --- |
| Title / tagline | RocketChase — "You are the missile." |
| Primary button | LAUNCH |
| Menu buttons | Upgrades · Skies · How to Play · Settings |
| First-run hint | Tap to fly. Drag to steer. |
| How to Play | "You are the missile. Fuel is infinite." / "Drag your finger to steer. The missile follows with real momentum." / "Ram planes to earn cash. Don't hit the ground." |
| HUD | HULL · BOOST · COMBO ×1.5 · CLOSE! · TURN BACK · SERVICE CEILING |
| Results headlines | CRASHED! · SPLASHDOWN! · HULL GONE! · LEGENDARY RUN! (15+ planes) |
| Results rows | Planes downed · Best combo · Flight time · Distance · Cash earned (+ Wallet total) |
| Results buttons | Fly Again · Upgrades · Menu |
| Upgrade names | Engine · Steering Fins · Hull Plating · Warhead · Sensors · Aerodynamics |
| Sky names | Green Coast · Desert Canyon · Arctic Sea · Tropical Islands · Sunset Peaks |
| Sky unlock banner | "<Sky> unlocked for purchase!" |

## 3. Tuning constants (Appendix A)

| Constant | Value |
| --- | --- |
| Physics tick | 60 Hz |
| Thrust accel (L0) / per Engine level | 26 m/s² / +1.6 m/s² |
| Boost thrust multiplier | 1.45 |
| Drag k (L0) / per Aero level | 0.0036 / −3.5 % |
| Gravity | 7.5 m/s² |
| Cruise speed (L0) / maxed | 85 / 118 m/s (see README deviation 1) |
| Max turn rate (L0) / per Fin level | 42°/s / +2.6°/s (68°/s at L10) |
| Turn rate slow / at boost top | 55°/s / 30°/s |
| Alignment rate (L0) / per Fin level | 1.6 /s / +0.05 /s |
| Sideways decay τ | 0.45 s |
| Max bank / level-out time | 65° / 1.5 s |
| Stall speed / soft ceiling / world radius | 32 m/s / 900 m / 2,400 m |
| TURN BACK warning / auto-bank | 2,200 m / 2,400 m |
| Hull (L0) / per Hull level | 100 HP / +14 HP |
| Hit radius (L0) / per Warhead level | 2.2 m / +0.18 m (4.0 m at L10) |
| Shock reduction per Warhead level | −4 % (multiplicative, floor 55 %) |
| Shock immunity after a hit | 0.6 s |
| Speed kept after plane hit | ×0.82 |
| Sensor range (L0) / per Sensor level | 700 m / +70 m (stealth at full range from L6) |
| Plane cash: Prop/Cargo/Jet/Fighter/Stealth/Golden | 40 / 110 / 70 / 150 / 260 / 600 |
| Plane speed: Prop/Cargo/Jet/Fighter/Stealth/Golden | 38 / 46 / 72 / 95 / 108 / 88 m/s |
| Shock damage: Prop/Jet/Cargo/Fighter/Stealth/Golden | 10 / 14 / 18 / 16 / 20 / 8 |
| Sky multipliers / unlocks | 1.0 free · 1.4 / 2,500 · 1.9 / 7,500 · 2.5 / 16,000 · 3.2 / 30,000 |
| Population per sky | 6 / 7 / 8 / 9 / 10 |
| Golden spawn probability / despawn | 2.5 % / 25 s |
| Combo window / step / cap | 6.0 s / +0.1 / ×1.5 (cap absolute) |
| Near-miss bonus / cooldown / conditions | +15 / 4 s / within 12 m above 90 m/s |
| Respawn delay / distance | 1.5–3.0 s / 700–1,100 m |
| First plane | 250–350 m ahead, crossing the view |
| Plane altitude band | 120–650 m |
| Launch total / control hand-over / climb | 2.5 s / 1.2 s / 20° |
| Drag dead zone / full deflection | 12 px / 140 px |
| Sensitivity options | 0.7× / 1.0× / 1.3× |
| Camera | 14 m back, 4.5 m up, 40 m ahead, τ 0.35 s, FOV 62° → 72° |
| Crash slow motion | 0.35× for 1.2 s |
| Wallet cap | 999,999 |
| Haptics | 40 ms hit · 120 ms crash · 15 ms UI purchase |

## 4. Plane roster (Chapter 6)

| Plane | Speed | Cash (×1.0) | Shock | Behavior |
| --- | --- | --- | --- | --- |
| Prop Plane | 38 m/s | 40 | 10 | Gentle sine wander, never evades |
| Cargo Plane | 46 m/s | 110 | 18 | Big, slow turns, long straight legs |
| Passenger Jet | 72 m/s | 70 | 14 | Mild evasion within 120 m behind |
| Fighter Jet | 95 m/s | 150 | 16 | Active evasion within 150 m |
| Stealth Jet | 108 m/s | 260 | 20 | Fast, dark, hard to see |
| Golden Plane | 88 m/s | 600 | 8 | Rare (2.5 %, never twice in a row), flees, despawns after 25 s |

Evasion reaction delay 0.35 s; evasion turn rate stays below the missile's.

## 5. Skies (Chapter 8)

| # | Sky | Cash × | Unlock | Mix |
| --- | --- | --- | --- | --- |
| 1 | Green Coast | 1.0 | Free | Prop 75 %, Cargo 25 % |
| 2 | Desert Canyon | 1.4 | 2,500 | Prop 40 %, Jet 35 %, Cargo 25 % |
| 3 | Arctic Sea | 1.9 | 7,500 | Jet 40 %, Fighter 30 %, Cargo 20 %, Prop 10 % |
| 4 | Tropical Islands | 2.5 | 16,000 | Fighter 35 %, Stealth 25 %, Jet 25 %, Cargo 15 % |
| 5 | Sunset Peaks | 3.2 | 30,000 | Stealth 40 %, Fighter 40 %, Jet 20 % |

Golden plane: 2.5 % of spawns on top of every mix. Clouds at 500–800 m with no
collision (fly-through whites out the screen); only Arctic Sea has snowfall.

## 6. Economy (Chapter 12)

One currency: coins. Earned only from plane hits (base × sky × combo, rounded) and
near-miss (+15, flat). Spent only on the six upgrade tracks and sky unlocks. Total
purchasable content: 308,720 (upgrades) + 56,000 (skies) = 364,720 coins.

### Upgrade prices (levels 1..10), round10(base × 1.6^(L−1))

| Track (base) | L1 | L2 | L3 | L4 | L5 | L6 | L7 | L8 | L9 | L10 | Total |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Engine (300) | 300 | 480 | 770 | 1,230 | 1,970 | 3,150 | 5,030 | 8,050 | 12,880 | 20,620 | 54,480 |
| Steering Fins (250) | 250 | 400 | 640 | 1,020 | 1,640 | 2,620 | 4,190 | 6,710 | 10,740 | 17,180 | 45,390 |
| Hull Plating (280) | 280 | 450 | 720 | 1,150 | 1,840 | 2,940 | 4,700 | 7,520 | 12,030 | 19,240 | 50,870 |
| Warhead (350) | 350 | 560 | 900 | 1,430 | 2,290 | 3,670 | 5,870 | 9,400 | 15,030 | 24,050 | 63,550 |
| Sensors (200) | 200 | 320 | 510 | 820 | 1,310 | 2,100 | 3,360 | 5,370 | 8,590 | 13,740 | 36,320 |
| Aerodynamics (320) | 320 | 510 | 820 | 1,310 | 2,100 | 3,360 | 5,370 | 8,590 | 13,740 | 21,990 | 58,110 |

### Effects per level (Chapter 13)

| Track | Effect per level | Visual change |
| --- | --- | --- |
| Engine | +1.6 m/s² thrust; cruise +2.2 m/s | Longer flame, booster ring every 3 levels |
| Steering Fins | +2.6°/s max turn rate; alignment +0.05 /s | Fins grow, winglets from L4 |
| Hull Plating | +14 HP | Armour bands |
| Warhead | +0.18 m blast radius; shock −4 % (floor 55 %, multiplicative) | Bigger nose cone, hazard stripes |
| Sensors | +70 m marker range; L6 reveals stealth at full range | Sensor dome + blinking light |
| Aerodynamics | Drag k −3.5 %; cruise +1.1 m/s | Smoother tail cone |

### Income targets (Chapter 12.2)

Average cash per plane = ((1 − 0.025) × mix average + 0.025 × 600) × sky × 1.10.

| Stage | Sky | Avg cash/plane | Planes/min | Income/min | Run (min) | Income/run |
| --- | --- | --- | --- | --- | --- | --- |
| New player | Green Coast | ≈78 | 2.5 | ≈195 | 2.0 | ≈390 |
| Early upgrades | Desert Canyon | ≈125 | 3.2 | ≈400 | 2.5 | ≈1,000 |
| Mid game | Arctic Sea | ≈233 | 4.0 | ≈930 | 3.5 | ≈3,260 |
| Late game | Tropical Islands | ≈447 | 4.5 | ≈2,010 | 4.5 | ≈9,050 |
| Endgame | Sunset Peaks | ≈664 | 5.0 | ≈3,320 | 5.0 | ≈16,600 |

Pacing: first upgrade after run 1–2; Desert Canyon after ≈7–9 runs; Arctic Sea ≈2 h;
Tropical ≈4 h; Sunset Peaks ≈6 h; everything maxed ≈6–8 h. Perfect endgame run ceiling
≈25,000 coins (test definition in README deviation 4).

### Paint unlocks (free, cosmetic)

Red (start) · Blue at 25 total planes · Gold at 150 total planes · Rainbow trail at 500
total planes. Records: best planes in a run, best cash in a run, best combo, total
planes, total flight time.

## 7. Milestones (Chapter 19)

| Milestone | Deliverable |
| --- | --- |
| M0 | Skeleton: repo, Godot project, CI building an APK |
| M1 | Flight: missile physics, finger steering, chase camera, one grey island; physics test passes |
| M2 | Chase: prop + cargo planes, spawner, hits, explosion, cash popup, hull, crash, results |
| M3 | Menus & economy: Start, Upgrades, Skies, wallet, save, exact Ch. 12 numbers, balance test in CI |
| M4 | Content: all 6 plane types, 5 skies, combo, near-miss, golden plane, paint unlocks |
| M5 | Polish: juice, sound, haptics, settings, screenshots, README, v1.0 release APK |

## 8. Acceptance criteria (Chapter 18)

1. Public repo `rocketchase`; push to `main` builds an installable APK; milestone APKs on
   Releases.
2. Full loop works on the tablet: Start → Launch → chase → hit → earn → crash → results
   → buy upgrade → fly again, progress saved between sessions.
3. Infinite fuel: no fuel gauge, meter, pickup or timer anywhere.
4. Finger steering with momentum physics per Chapters 4–5; physics test passes.
5. Economy numbers match Chapter 12 exactly; balance test passes in CI and prints its
   table in the log.
6. All five skies, six plane types, six upgrade tracks × 10 levels, combo, near-miss,
   golden plane.
7. Low-poly colourful look per Chapter 9 with CC0 credits file; screenshots committed.
8. Sound, haptics, settings, pause, reset-progress all functional.
9. No ads, no IAP, no accounts, no analytics, no copyrighted assets.
