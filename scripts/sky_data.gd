class_name SkyData
extends RefCounted
## Look and terrain recipe for every sky (Chapter 8). Each sky scene
## (scenes/skies/skyN_*.tscn) points at one entry of SKIES by index.
## All terrain heights come from Terrain.height_at(), used by the mesh and
## by the analytic collision check, so collision matches the visible mesh.

const SKIES := [
	{
		"name": "Green Coast", "seed": 1101, "freq": 0.00105, "amp": 70.0, "rough": 26.0, "peak": 60.0,
		"mesa": false, "volcano": false, "snowline": 9999.0, "snowfall": false,
		"islands": [[Vector2(0, 0), 2350.0, 1.0]],
		"sand": Color("f3dc9a"), "grass": Color("66c64c"), "grass2": Color("3f9f3d"), "rock": Color("8d8f7c"),
		"snow": Color("ffffff"), "seabed": Color("2f6f8c"), "water": Color("27a2dc"),
		"sky_top": Color("2a76d8"), "sky_horizon": Color("b2e5ff"), "sky_ground": Color("8fd0ee"),
		"fog": Color("c2e7ff"), "fog_density": 0.00038,
		"sun_color": Color("fff2d2"), "sun_energy": 1.45, "sun_dir": Vector3(-0.42, -0.8, -0.34),
		"ambient": Color("a9ccff"), "ambient_energy": 0.55, "cloud": Color("ffffff"),
		"props": {"trees": 300, "trees_tall": 90, "buildings": 26, "rocks": 60, "lighthouse": 2, "ships": 4},
	},
	{
		"name": "Desert Canyon", "seed": 2202, "freq": 0.0010, "amp": 150.0, "rough": 16.0, "peak": 70.0,
		"mesa": true, "volcano": false, "snowline": 9999.0, "snowfall": false,
		"islands": [[Vector2(0, 0), 2350.0, 1.0]],
		"sand": Color("f6c873"), "grass": Color("ee9f4a"), "grass2": Color("d97d33"), "rock": Color("c85f2c"),
		"snow": Color("fff3e0"), "seabed": Color("3c6a80"), "water": Color("3b93a8"),
		"sky_top": Color("2f86e0"), "sky_horizon": Color("ffe0ae"), "sky_ground": Color("f0c58f"),
		"fog": Color("ffdcae"), "fog_density": 0.00042,
		"sun_color": Color("ffe2b4"), "sun_energy": 1.5, "sun_dir": Vector3(-0.5, -0.72, -0.3),
		"ambient": Color("ffd9b0"), "ambient_energy": 0.5, "cloud": Color("fff0dd"),
		"props": {"cacti": 110, "buildings": 10, "rocks": 90, "ships": 3},
	},
	{
		"name": "Arctic Sea", "seed": 3303, "freq": 0.0011, "amp": 62.0, "rough": 24.0, "peak": 100.0,
		"mesa": false, "volcano": false, "snowline": 30.0, "snowfall": true,
		"islands": [[Vector2(0, 0), 1750.0, 1.0], [Vector2(1350, 650), 950.0, 0.8], [Vector2(-1150, -850), 1050.0, 0.9], [Vector2(-150, 1450), 900.0, 0.7]],
		"sand": Color("dcebf5"), "grass": Color("f6fbff"), "grass2": Color("d5e8f4"), "rock": Color("8ea6bd"),
		"snow": Color("ffffff"), "seabed": Color("27557a"), "water": Color("2e86c4"),
		"sky_top": Color("3f80d2"), "sky_horizon": Color("d6efff"), "sky_ground": Color("b9d9ee"),
		"fog": Color("d9edff"), "fog_density": 0.00046,
		"sun_color": Color("eef6ff"), "sun_energy": 1.3, "sun_dir": Vector3(-0.55, -0.62, -0.42),
		"ambient": Color("cfe4ff"), "ambient_energy": 0.6, "cloud": Color("f2f8ff"),
		"props": {"trees": 70, "buildings": 8, "rocks": 50, "icebergs": 70, "lighthouse": 1, "ships": 4},
	},
	{
		"name": "Tropical Islands", "seed": 4404, "freq": 0.00115, "amp": 50.0, "rough": 22.0, "peak": 80.0,
		"mesa": false, "volcano": true, "snowline": 9999.0, "snowfall": false,
		"islands": [[Vector2(0, 0), 1750.0, 1.0], [Vector2(1350, -550), 1000.0, 0.8], [Vector2(-1050, 750), 950.0, 0.8], [Vector2(-350, -1400), 880.0, 0.7]],
		"sand": Color("ffe9ad"), "grass": Color("38cf6e"), "grass2": Color("1fae66"), "rock": Color("7d6c5c"),
		"snow": Color("ffffff"), "seabed": Color("1c8f9e"), "water": Color("20c9cf"),
		"sky_top": Color("1a88ea"), "sky_horizon": Color("bdf4ff"), "sky_ground": Color("8fe4ef"),
		"fog": Color("cbf6ff"), "fog_density": 0.00034,
		"sun_color": Color("fff0c6"), "sun_energy": 1.5, "sun_dir": Vector3(-0.35, -0.85, -0.3),
		"ambient": Color("a8e8ff"), "ambient_energy": 0.55, "cloud": Color("ffffff"),
		"props": {"palms": 150, "buildings": 8, "rocks": 45, "lighthouse": 1, "ships": 5},
	},
	{
		"name": "Sunset Peaks", "seed": 5505, "freq": 0.0012, "amp": 170.0, "rough": 30.0, "peak": 420.0,
		"mesa": false, "volcano": false, "snowline": 330.0, "snowfall": false,
		"islands": [[Vector2(0, 0), 2400.0, 1.0], [Vector2(1050, 800), 1000.0, 0.8]],
		"sand": Color("e9a077"), "grass": Color("c76d68"), "grass2": Color("90558f"), "rock": Color("6d4a80"),
		"snow": Color("fff0f5"), "seabed": Color("3d3270"), "water": Color("5a4ea0"),
		"sky_top": Color("38276e"), "sky_horizon": Color("ff9150"), "sky_ground": Color("f08a5a"),
		"fog": Color("ff9a68"), "fog_density": 0.00044,
		"sun_color": Color("ffb066"), "sun_energy": 1.5, "sun_dir": Vector3(-0.75, -0.32, -0.25),
		"ambient": Color("d0a6ff"), "ambient_energy": 0.5, "cloud": Color("ffd9c4"),
		"props": {"trees_tall": 110, "trees": 40, "buildings": 6, "rocks": 70, "lighthouse": 1, "ships": 3},
	},
]

const SKY_SCENES := [
	"res://scenes/skies/sky1_green_coast.tscn",
	"res://scenes/skies/sky2_desert_canyon.tscn",
	"res://scenes/skies/sky3_arctic_sea.tscn",
	"res://scenes/skies/sky4_tropical_islands.tscn",
	"res://scenes/skies/sky5_sunset_peaks.tscn",
]

const TERRAIN_EXTENT := 4800.0


static func get_sky(index: int) -> Dictionary:
	return SKIES[clampi(index, 0, SKIES.size() - 1)]


static func find_sky_index(name_text: String) -> int:
	for i in range(SKIES.size()):
		if SKIES[i]["name"] == name_text:
			return i
	return 0


## Analytic height sampler for one sky. Deterministic and cheap.
class Terrain extends RefCounted:
	var sky: Dictionary
	var _hill: FastNoiseLite
	var _detail: FastNoiseLite

	func _init(p_sky: Dictionary) -> void:
		sky = p_sky
		_hill = FastNoiseLite.new()
		_hill.seed = int(sky["seed"])
		_hill.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_hill.frequency = 1.0
		_hill.fractal_type = FastNoiseLite.FRACTAL_FBM
		_hill.fractal_octaves = 3
		_detail = FastNoiseLite.new()
		_detail.seed = int(sky["seed"]) + 17
		_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_detail.frequency = 1.0
		_detail.fractal_type = FastNoiseLite.FRACTAL_FBM
		_detail.fractal_octaves = 2

	func height_at(x: float, z: float) -> float:
		var f_base := float(sky["freq"])
		var hill: float = _hill.get_noise_2d(x * f_base, z * f_base) * 0.5 + 0.5
		var det: float = _detail.get_noise_2d(x * f_base * 3.1, z * f_base * 3.1)
		var best := -1.0e9
		var islands: Array = sky["islands"]
		for i in range(islands.size()):
			var isl: Array = islands[i]
			var c: Vector2 = isl[0]
			var r: float = isl[1]
			var hm: float = isl[2]
			var dist: float = Vector2(x, z).distance_to(c) / r
			var f: float = 1.0 - smoothstep(0.5, 1.0, dist)
			if f <= 0.0:
				continue
			var q: float = clampf(hill + det * 0.1, 0.0, 1.0)
			var hill_h: float
			if bool(sky["mesa"]):
				var m: float = q * 3.4
				hill_h = (floor(m) + smoothstep(0.3, 0.7, m - floor(m))) / 3.4
			else:
				hill_h = q
			var h: float = -40.0 + f * (48.0 + float(sky["amp"]) * hm * hill_h + float(sky["rough"]) * det * 0.5)
			h += float(sky["peak"]) * hm * pow(f, 2.0) * (0.35 + 0.65 * clampf(det * 0.5 + 0.5, 0.0, 1.0))
			if bool(sky["volcano"]) and i == 0:
				var dv: float = Vector2(x, z).distance_to(c) / r
				var cone: float = clampf(1.0 - dv * 3.2, 0.0, 1.0)
				h += 430.0 * pow(cone, 1.5)
			best = maxf(best, h)
		return best

	func normal_at(x: float, z: float) -> Vector3:
		var e := 4.0
		var hl: float = height_at(x - e, z)
		var hr: float = height_at(x + e, z)
		var hd: float = height_at(x, z - e)
		var hu: float = height_at(x, z + e)
		return Vector3(hl - hr, 2.0 * e, hd - hu).normalized()

	func slope_at(x: float, z: float) -> float:
		return 1.0 - normal_at(x, z).y

	func volcano_top() -> Vector3:
		var isl: Array = sky["islands"][0]
		var c: Vector2 = isl[0]
		var h: float = height_at(c.x, c.y)
		return Vector3(c.x, h, c.y)
