class_name Tuning
extends RefCounted
## Every tuning constant from Appendix A of the RocketChase specification.
## Gameplay code reads these constants; no gameplay magic numbers elsewhere.

# --- Simulation -------------------------------------------------------------
const PHYSICS_TICK := 60.0
const DT := 1.0 / 60.0

# --- Missile physics (Chapter 5, Appendix A) --------------------------------
const THRUST_BASE := 26.0
const THRUST_PER_ENGINE_LEVEL := 1.6
const BOOST_MULT := 1.45
const DRAG_K_BASE := 0.0036
const DRAG_K_PER_AERO_LEVEL := 0.035
const GRAVITY := 7.5
const CRUISE_BASE := 85.0
const CRUISE_PER_ENGINE_LEVEL := 2.2
const CRUISE_PER_AERO_LEVEL := 1.1
const CRUISE_MAX := 118.0
const BOOST_TOP_RATIO := 1.32          # boost top speed / cruise (Ch. 5.3: 112/85, 152/118)
const MAX_TURN_DEG_BASE := 42.0
const MAX_TURN_DEG_PER_FIN_LEVEL := 2.6
const TURN_DEG_AT_BOOST_TOP := 30.0    # Ch. 5.1: 30 deg/s at boost top speed
const TURN_DEG_SLOW := 55.0            # Ch. 5.1: 55 deg/s when slow
const ALIGN_BASE := 1.6
const ALIGN_PER_FIN_LEVEL := 0.05
const SIDEWAYS_TAU := 0.45
const TURN_INERTIA_TAU := 0.15         # time constant for angular velocity inertia
const MAX_BANK_DEG := 65.0
const BANK_TURN_LIFT := 0.25           # fraction of gravity added as lift in hard banks
const BANK_LEVEL_TIME := 1.5
const STALL_SPEED := 32.0
const STALL_AUTHORITY_MULT := 0.5
const CEILING := 900.0
const CEILING_FADE_START := 860.0
const CEILING_PUSH_RATE := 8.0         # deg/s of extra nose-down push above ceiling
# Deviation from the printed dive numbers (see README "Spec deviations"):
# with k=0.0036, thrust=26 and gravity=7.5 the aligned terminal speed is only
# ~96 m/s. Drag is relieved in proportion to how steeply the nose points down,
# which gives the spec's "up to ~140 m/s" dive without touching any printed
# cruise, thrust or drag constant.
const DIVE_DRAG_RELIEF := 0.65
const WORLD_RADIUS := 2400.0
const TURN_BACK_RADIUS := 2200.0
const TERRAIN_CRASH_CLEARANCE := 1.2

# --- Hull, hits, damage (Chapter 7, Appendix A) ------------------------------
const HULL_BASE := 100.0
const HULL_PER_LEVEL := 14.0
const HIT_RADIUS_BASE := 2.2
const HIT_RADIUS_PER_LEVEL := 0.18
const SENSOR_RANGE_BASE := 700.0
const SENSOR_PER_LEVEL := 70.0
const SENSOR_STEALTH_FULL_LEVEL := 6
const SHOCK_REDUCTION_PER_LEVEL := 0.04
const SHOCK_REDUCTION_FLOOR := 0.55
const SHOCK_IMMUNITY_TIME := 0.6
const HIT_SPEED_KEEP := 0.82

# --- Combo and near miss (Chapters 7.3, 12.4) --------------------------------
const COMBO_WINDOW := 6.0
const COMBO_STEP := 0.1
const COMBO_CAP := 1.5
const NEAR_MISS_BONUS := 15
const NEAR_MISS_COOLDOWN := 4.0
const NEAR_MISS_RADIUS := 12.0
const NEAR_MISS_MIN_SPEED := 90.0

# --- Spawning (Chapter 6.3) --------------------------------------------------
const GOLDEN_CHANCE := 0.025
const GOLDEN_DESPAWN := 25.0
const RESPAWN_DELAY_MIN := 1.5
const RESPAWN_DELAY_MAX := 3.0
const RESPAWN_DIST_MIN := 700.0
const RESPAWN_DIST_MAX := 1100.0
const FIRST_PLANE_DIST_MIN := 250.0
const FIRST_PLANE_DIST_MAX := 350.0
const PLANE_ALT_MIN := 120.0
const PLANE_ALT_MAX := 650.0
const PLANE_NEAR_PLAYER := 600.0
const EVADE_REACTION := 0.35
const OUT_OF_DISC_MARGIN := 120.0

# --- Progression / economy (Chapters 8, 12, 13) ------------------------------
const WALLET_CAP := 999999
const UPGRADE_MAX_LEVEL := 10
const UPGRADE_PRICE_GROWTH := 1.6
const COMBO_UPLIFT_AVG := 1.10
const BLUE_PAINT_PLANES := 25
const GOLD_PAINT_PLANES := 150
const RAINBOW_PLANES := 500
const LEGENDARY_PLANES := 15

# --- Launch (Chapter 3.7) ----------------------------------------------------
const LAUNCH_TOTAL := 2.5
const LAUNCH_CONTROL_TIME := 1.2
const LAUNCH_CLIMB_DEG := 20.0
const LAUNCH_RAIL_LENGTH := 90.0
const HINT_RUNS := 3

# --- Controls (Chapter 4) ----------------------------------------------------
const DRAG_DEADZONE_PX := 12.0
const DRAG_FULL_PX := 140.0
const SENSITIVITY_OPTIONS := [0.7, 1.0, 1.3]
const BANK_LEVEL_TAU := 0.5

# --- Camera (Chapter 9.3) ----------------------------------------------------
const CAM_BACK := 14.0
const CAM_UP := 4.5
const CAM_AHEAD := 40.0
const CAM_POS_TAU := 0.35
const CAM_ROT_TAU := 0.22
const CAM_FOV_CRUISE := 62.0
const CAM_FOV_BOOST := 72.0
const CAM_FOV_SPEED_LO := 85.0
const CAM_FOV_SPEED_HI := 140.0
const CAM_FLIP_BACK := 14.0
const CAM_MIN_TERRAIN_CLEARANCE := 2.0

# --- Crash / results (Chapters 3.10, 3.11) -----------------------------------
const CRASH_SLOWMO_SCALE := 0.35
const CRASH_SLOWMO_TIME := 1.2
const RESULT_HEADLINE_PLANES := 15
const SAFE_AREA_MARGIN := 24.0

# --- Haptics (Chapter 11) ----------------------------------------------------
const HAPTIC_HIT_MS := 40
const HAPTIC_CRASH_MS := 120
const HAPTIC_UI_MS := 15

# --- Quality (Chapter 3.6 / 15.3) --------------------------------------------
const QUALITY_OPTIONS := ["Auto", "High", "Low"]
