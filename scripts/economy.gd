class_name Economy
extends RefCounted
## Exact RocketChase economy data and formulas (Chapters 6, 8, 12, 13).
## No number in this file may be changed to "improve" the game.
## The balance test re-derives every table from these values.

const TRACKS := ["engine", "fins", "hull", "warhead", "sensors", "aero"]
const TRACK_NAMES := {
	"engine": "Engine",
	"fins": "Steering Fins",
	"hull": "Hull Plating",
	"warhead": "Warhead",
	"sensors": "Sensors",
	"aero": "Aerodynamics",
}

# Chapter 12.3 - exact price tables, levels 1..10.
const UPGRADE_COSTS := {
	"engine": [300, 480, 770, 1230, 1970, 3150, 5030, 8050, 12880, 20620],
	"fins": [250, 400, 640, 1020, 1640, 2620, 4190, 6710, 10740, 17180],
	"hull": [280, 450, 720, 1150, 1840, 2940, 4700, 7520, 12030, 19240],
	"warhead": [350, 560, 900, 1430, 2290, 3670, 5870, 9400, 15030, 24050],
	"sensors": [200, 320, 510, 820, 1310, 2100, 3360, 5370, 8590, 13740],
	"aero": [320, 510, 820, 1310, 2100, 3360, 5370, 8590, 13740, 21990],
}
const TRACK_TOTALS := {
	"engine": 54480,
	"fins": 45390,
	"hull": 50870,
	"warhead": 63550,
	"sensors": 36320,
	"aero": 58110,
}
const ALL_UPGRADES_TOTAL := 308720

# Chapter 8 - skies.
const SKY_NAMES := ["Green Coast", "Desert Canyon", "Arctic Sea", "Tropical Islands", "Sunset Peaks"]
const SKY_MULT := [1.0, 1.4, 1.9, 2.5, 3.2]
const SKY_UNLOCK_COST := [0, 2500, 7500, 16000, 30000]
const SKY_UNLOCK_TOTAL := 56000
const SKY_POPULATION := [6, 7, 8, 9, 10]
const SKY_MIX := [
	{"prop": 0.75, "cargo": 0.25},
	{"prop": 0.40, "jet": 0.35, "cargo": 0.25},
	{"jet": 0.40, "fighter": 0.30, "cargo": 0.20, "prop": 0.10},
	{"fighter": 0.35, "stealth": 0.25, "jet": 0.25, "cargo": 0.15},
	{"stealth": 0.40, "fighter": 0.40, "jet": 0.20},
]
# The fastest plane type found in each sky (shown on sky cards).
const SKY_FASTEST := ["Prop Plane", "Passenger Jet", "Stealth Jet", "Stealth Jet", "Stealth Jet"]

# Chapter 6.1 / Appendix A - plane roster.
const PLANE_TYPES := ["prop", "cargo", "jet", "fighter", "stealth", "golden"]
const PLANE_NAMES := {
	"prop": "Prop Plane",
	"cargo": "Cargo Plane",
	"jet": "Passenger Jet",
	"fighter": "Fighter Jet",
	"stealth": "Stealth Jet",
	"golden": "Golden Plane",
}
const PLANE_CASH := {"prop": 40, "cargo": 110, "jet": 70, "fighter": 150, "stealth": 260, "golden": 600}
const PLANE_SPEED := {"prop": 38.0, "cargo": 46.0, "jet": 72.0, "fighter": 95.0, "stealth": 108.0, "golden": 88.0}
const PLANE_SHOCK := {"prop": 10, "jet": 14, "cargo": 18, "fighter": 16, "stealth": 20, "golden": 8}
const PLANE_HIT_RADIUS := {"prop": 6.0, "cargo": 10.0, "jet": 7.0, "fighter": 7.5, "stealth": 8.5, "golden": 11.0}
const PLANE_EVADE_RANGE := {"prop": 0.0, "cargo": 0.0, "jet": 120.0, "fighter": 150.0, "stealth": 0.0, "golden": 0.0}
const PLANE_EVADE_TURN_DEG := {"prop": 0.0, "cargo": 0.0, "jet": 22.0, "fighter": 34.0, "stealth": 0.0, "golden": 38.0}

# Chapter 12.2 - income model targets (design targets, printed by the test).
const INCOME_TARGETS := [
	{"sky": 0, "stage": "New player", "per_plane": 78, "planes_per_min": 2.5, "per_min": 195, "run_min": 2.0, "per_run": 390},
	{"sky": 1, "stage": "Early upgrades", "per_plane": 125, "planes_per_min": 3.2, "per_min": 400, "run_min": 2.5, "per_run": 1000},
	{"sky": 2, "stage": "Mid game", "per_plane": 233, "planes_per_min": 4.0, "per_min": 930, "run_min": 3.5, "per_run": 3260},
	{"sky": 3, "stage": "Late game", "per_plane": 447, "planes_per_min": 4.5, "per_min": 2010, "run_min": 4.5, "per_run": 9050},
	{"sky": 4, "stage": "Endgame", "per_plane": 664, "planes_per_min": 5.0, "per_min": 3320, "run_min": 5.0, "per_run": 16600},
]
const PERFECT_RUN_MINUTES := 5.0
const PERFECT_RUN_PLANES_PER_MIN := 5.0
const PERFECT_RUN_CEILING := 25000


# ---------------------------------------------------------------- Upgrades --

static func track_cost(track: String, next_level: int) -> int:
	if next_level < 1 or next_level > Tuning.UPGRADE_MAX_LEVEL:
		return -1
	return UPGRADE_COSTS[track][next_level - 1]


static func track_spent(track: String, level: int) -> int:
	var total := 0
	for i in range(clampi(level, 0, Tuning.UPGRADE_MAX_LEVEL)):
		total += UPGRADE_COSTS[track][i]
	return total


static func all_upgrades_spent(levels: Dictionary) -> int:
	var total := 0
	for track in TRACKS:
		total += track_spent(track, int(levels.get(track, 0)))
	return total


static func any_upgrade_affordable(wallet: int, levels: Dictionary) -> bool:
	for track in TRACKS:
		var lv := int(levels.get(track, 0))
		if lv < Tuning.UPGRADE_MAX_LEVEL and wallet >= track_cost(track, lv + 1):
			return true
	return false


# -------------------------------------------------------- Derived stats (Ch 13) --

static func thrust(engine_level: int) -> float:
	return Tuning.THRUST_BASE + Tuning.THRUST_PER_ENGINE_LEVEL * engine_level


static func drag_k(aero_level: int) -> float:
	return Tuning.DRAG_K_BASE * pow(1.0 - Tuning.DRAG_K_PER_AERO_LEVEL, aero_level)


static func cruise_speed(engine_level: int, aero_level: int) -> float:
	return Tuning.CRUISE_BASE + Tuning.CRUISE_PER_ENGINE_LEVEL * engine_level + Tuning.CRUISE_PER_AERO_LEVEL * aero_level


static func max_turn_deg(fins_level: int) -> float:
	return minf(Tuning.MAX_TURN_DEG_BASE + Tuning.MAX_TURN_DEG_PER_FIN_LEVEL * fins_level, 68.0)


static func align_rate(fins_level: int) -> float:
	return Tuning.ALIGN_BASE + Tuning.ALIGN_PER_FIN_LEVEL * fins_level


static func max_hull(hull_level: int) -> float:
	return Tuning.HULL_BASE + Tuning.HULL_PER_LEVEL * hull_level


static func hit_radius(warhead_level: int) -> float:
	return Tuning.HIT_RADIUS_BASE + Tuning.HIT_RADIUS_PER_LEVEL * warhead_level


static func shock_multiplier(warhead_level: int) -> float:
	return maxf(pow(1.0 - Tuning.SHOCK_REDUCTION_PER_LEVEL, warhead_level), Tuning.SHOCK_REDUCTION_FLOOR)


static func shock_damage(plane_type: String, warhead_level: int) -> float:
	return float(PLANE_SHOCK[plane_type]) * shock_multiplier(warhead_level)


static func sensor_range(sensors_level: int) -> float:
	return Tuning.SENSOR_RANGE_BASE + Tuning.SENSOR_PER_LEVEL * sensors_level


static func stealth_visible(sensors_level: int) -> bool:
	return sensors_level >= Tuning.SENSOR_STEALTH_FULL_LEVEL


static func sky_cost(sky_index: int) -> int:
	return SKY_UNLOCK_COST[clampi(sky_index, 0, SKY_UNLOCK_COST.size() - 1)]


static func paints_for_total(total_planes: int) -> Array:
	var list := ["red"]
	if total_planes >= Tuning.BLUE_PAINT_PLANES:
		list.append("blue")
	if total_planes >= Tuning.GOLD_PAINT_PLANES:
		list.append("gold")
	return list


static func rainbow_unlocked(total_planes: int) -> bool:
	return total_planes >= Tuning.RAINBOW_PLANES


# ------------------------------------------------------------- Cash (Ch 12) --

static func combo_mult(chain: int) -> float:
	if chain <= 1:
		return 1.0
	return minf(1.0 + Tuning.COMBO_STEP * float(chain - 1), Tuning.COMBO_CAP)


static func plane_cash(plane_type: String, sky_index: int, combo: float) -> int:
	return int(round(float(PLANE_CASH[plane_type]) * float(SKY_MULT[sky_index]) * combo))


static func mix_average(sky_index: int) -> float:
	var total := 0.0
	var mix: Dictionary = SKY_MIX[sky_index]
	for plane_type in mix:
		total += float(PLANE_CASH[plane_type]) * float(mix[plane_type])
	return total


## Spawn-mix-weighted average cash per plane at average combo uplift (Ch 12.2).
## Golden planes replace 2.5% of spawns: (1-p) * mix + p * 600.
static func expected_plane_cash(sky_index: int) -> float:
	var with_golden := (1.0 - Tuning.GOLDEN_CHANCE) * mix_average(sky_index) + Tuning.GOLDEN_CHANCE * float(PLANE_CASH["golden"])
	return with_golden * float(SKY_MULT[sky_index]) * Tuning.COMBO_UPLIFT_AVG


static func expected_income_per_min(sky_index: int) -> float:
	return expected_plane_cash(sky_index) * float(INCOME_TARGETS[sky_index]["planes_per_min"])


static func expected_income_per_run(sky_index: int) -> float:
	return expected_income_per_min(sky_index) * float(INCOME_TARGETS[sky_index]["run_min"])


## Perfect endgame run used by the balance test (Ch 17.1): 5 minutes at 5 planes
## per minute from the Sky 5 mix at the maximum combo multiplier, plus one golden
## plane. 25 planes total: 24 regular + 1 golden.
static func perfect_endgame_run() -> int:
	var planes := int(PERFECT_RUN_MINUTES * PERFECT_RUN_PLANES_PER_MIN)
	var mult := float(SKY_MULT[4])
	var regular := (planes - 1) * mix_average(4) * mult * Tuning.COMBO_CAP
	var golden := float(PLANE_CASH["golden"]) * mult * Tuning.COMBO_CAP
	return int(round(regular + golden))


## Expected number of average Sky 1 runs to afford the first upgrade.
static func runs_to_first_upgrade() -> float:
	return float(UPGRADE_COSTS["sensors"][0]) / expected_income_per_run(0)


## Expected Sky 1 runs to afford Desert Canyon.
static func runs_to_desert_canyon() -> float:
	return float(SKY_UNLOCK_COST[1]) / expected_income_per_run(0)


static func pick_plane_type(sky_index: int, rng: RandomNumberGenerator, allow_golden: bool) -> String:
	if allow_golden and rng.randf() < Tuning.GOLDEN_CHANCE:
		return "golden"
	var r := rng.randf()
	var mix: Dictionary = SKY_MIX[sky_index]
	var acc := 0.0
	for plane_type in mix:
		acc += float(mix[plane_type])
		if r <= acc:
			return plane_type
	return mix.keys()[mix.size() - 1]


static func format_coins(value: int) -> String:
	var s := str(absi(value))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if value < 0 else "") + out
