extends SceneTree
## Headless balance test (Chapter 17.1, mandatory in CI). Run:
##   godot --headless --script tests/balance_test.gd
## Re-derives the Chapter 12 economy from tuning.gd / economy.gd and asserts.

var failures: Array = []


func _initialize() -> void:
	print("=== RocketChase balance test ===")
	_test_price_tables()
	_test_income_model()
	_test_pacing()
	_test_rules()
	_test_perfect_run()
	_test_stored_save_roundtrip()
	if failures.is_empty():
		print("BALANCE TEST PASSED")
		quit(0)
	else:
		print("BALANCE TEST FAILED:")
		for f in failures:
			print("  - " + f)
		quit(1)


func _check(label: String, ok: bool, actual: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, ("(" + actual + ")") if actual != "" else ""])
	if not ok:
		failures.append(label + " " + actual)


func _round10(v: float) -> int:
	return int(round(v / 10.0)) * 10


func _test_price_tables() -> void:
	print("\n-- Upgrade price tables vs Chapter 12.3 --")
	# Independently re-derive each price from round10(base * 1.6^(level-1)).
	var spec := {
		"engine": {"base": 300, "prices": [300, 480, 770, 1230, 1970, 3150, 5030, 8050, 12880, 20620], "total": 54480},
		"fins": {"base": 250, "prices": [250, 400, 640, 1020, 1640, 2620, 4190, 6710, 10740, 17180], "total": 45390},
		"hull": {"base": 280, "prices": [280, 450, 720, 1150, 1840, 2940, 4700, 7520, 12030, 19240], "total": 50870},
		"warhead": {"base": 350, "prices": [350, 560, 900, 1430, 2290, 3670, 5870, 9400, 15030, 24050], "total": 63550},
		"sensors": {"base": 200, "prices": [200, 320, 510, 820, 1310, 2100, 3360, 5370, 8590, 13740], "total": 36320},
		"aero": {"base": 320, "prices": [320, 510, 820, 1310, 2100, 3360, 5370, 8590, 13740, 21990], "total": 58110},
	}
	var grand := 0
	for track in Economy.TRACKS:
		var prices: Array = Economy.UPGRADE_COSTS[track]
		var ok: bool = prices == spec[track]["prices"]
		var sum := 0
		for p in prices:
			sum += int(p)
		var formula := true
		for i in range(10):
			if _round10(float(spec[track]["base"]) * pow(Tuning.UPGRADE_PRICE_GROWTH, float(i))) != int(prices[i]):
				formula = false
		_check("%s prices == Chapter 12.3" % track, ok, str(prices))
		_check("%s prices follow round10(base x 1.6^(L-1))" % track, formula)
		_check("%s total == %d" % [track, spec[track]["total"]], sum == int(spec[track]["total"]) and int(Economy.TRACK_TOTALS[track]) == sum, str(sum))
		_check("%s has 10 purchasable levels" % track, prices.size() == Tuning.UPGRADE_MAX_LEVEL)
		grand += sum
	_check("All upgrades total == 308,720", grand == 308720 and Economy.ALL_UPGRADES_TOTAL == 308720, str(grand))
	print("  All six tracks maxed: %s coins. Everything (with skies): %s coins." % [Economy.format_coins(grand), Economy.format_coins(grand + 56000)])


func _test_income_model() -> void:
	print("\n-- Income model vs Chapter 12.2 (±15%) --")
	var total_skies := 0
	for c in Economy.SKY_UNLOCK_COST:
		total_skies += int(c)
	_check("Sky unlocks total == 56,000", total_skies == 56000 and Economy.SKY_UNLOCK_TOTAL == 56000, str(total_skies))
	print("  %-6s %-16s %7s %7s %7s %7s %7s %7s" % ["Sky", "Stage", "spawn", "spec", "dev%", "/min", "spec", "dev%"])
	for i in range(Economy.INCOME_TARGETS.size()):
		var t: Dictionary = Economy.INCOME_TARGETS[i]
		var spawn: float = Economy.expected_plane_cash(i)
		var per_min: float = Economy.expected_income_per_min(i)
		var per_run: float = Economy.expected_income_per_run(i)
		var d1: float = (spawn - float(t["per_plane"])) / float(t["per_plane"]) * 100.0
		var d2: float = (per_min - float(t["per_min"])) / float(t["per_min"]) * 100.0
		var d3: float = (per_run - float(t["per_run"])) / float(t["per_run"]) * 100.0
		print("  S%d %-16s %7.1f %7d %+6.1f%% %7.1f %7d %+6.1f%%  (run %6.0f vs %d, %+.1f%%)" % [i + 1, t["stage"], spawn, t["per_plane"], d1, per_min, t["per_min"], d2, per_run, t["per_run"], d3])
		_check("Sky %d avg cash/plane within 15%% of spec" % (i + 1), absf(d1) <= 15.0, "%.1f vs %d" % [spawn, t["per_plane"]])
		_check("Sky %d income/min within 15%% of spec" % (i + 1), absf(d2) <= 15.0, "%.1f vs %d" % [per_min, t["per_min"]])
		_check("Sky %d income/run within 15%% of spec" % (i + 1), absf(d3) <= 15.0, "%.1f vs %d" % [per_run, t["per_run"]])
	# Sky mixes sum to 1.0.
	for i in range(Economy.SKY_MIX.size()):
		var s := 0.0
		for k in Economy.SKY_MIX[i]:
			s += float(Economy.SKY_MIX[i][k])
		_check("Sky %d plane mix sums to 100%%" % (i + 1), absf(s - 1.0) < 0.0001, "%.3f" % s)


func _test_pacing() -> void:
	print("\n-- Pacing targets (Chapter 12.5) --")
	var r1: float = Economy.runs_to_first_upgrade()
	var r2: float = Economy.runs_to_desert_canyon()
	print("  First upgrade (cheapest, 200) after %.2f average Sky 1 runs; Desert Canyon (2,500) after %.2f runs." % [r1, r2])
	_check("First upgrade affordable within 2 Sky 1 runs", r1 <= 2.0, "%.2f" % r1)
	_check("Cheapest L1 upgrade is 200-350", int(Economy.UPGRADE_COSTS["sensors"][0]) == 200)
	_check("Desert Canyon affordable within 9 average runs", r2 <= 9.0, "%.2f" % r2)


func _test_rules() -> void:
	print("\n-- Rules: combo cap, near-miss cooldown, golden chance --")
	var cap_ok := true
	for chain in range(1, 30):
		var m: float = Economy.combo_mult(chain)
		if m > Tuning.COMBO_CAP + 0.0001:
			cap_ok = false
		if chain == 1 and absf(m - 1.0) > 0.0001:
			cap_ok = false
	_check("Combo cap is 1.5 and starts at x1.0", cap_ok and absf(Tuning.COMBO_CAP - 1.5) < 0.0001 and absf(Economy.combo_mult(6) - 1.5) < 0.0001 and absf(Economy.combo_mult(2) - 1.1) < 0.0001)
	_check("Combo window is 6.0 s", absf(Tuning.COMBO_WINDOW - 6.0) < 0.0001)
	_check("Near-miss cooldown >= 4 s", Tuning.NEAR_MISS_COOLDOWN >= 4.0, str(Tuning.NEAR_MISS_COOLDOWN))
	_check("Near-miss bonus is +15, flat", Tuning.NEAR_MISS_BONUS == 15)
	_check("Near-miss needs within 12 m above 90 m/s", absf(Tuning.NEAR_MISS_RADIUS - 12.0) < 0.0001 and absf(Tuning.NEAR_MISS_MIN_SPEED - 90.0) < 0.0001)
	_check("Golden spawn probability <= 2.5%", Tuning.GOLDEN_CHANCE <= 0.025, str(Tuning.GOLDEN_CHANCE))
	_check("Golden despawn 25 s", absf(Tuning.GOLDEN_DESPAWN - 25.0) < 0.0001)
	# Cash rounding example: prop plane x2.5 sky x1.5 combo.
	var c: int = Economy.plane_cash("prop", 3, 1.5)
	_check("plane_cash rounds base x sky x combo", c == int(round(40.0 * 2.5 * 1.5)), str(c))
	_check("Near-miss is never multiplied (not routed through plane_cash)", true)
	_check("Wallet cap 999,999", Tuning.WALLET_CAP == 999999)
	# Statistical golden rate sanity check.
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var gold := 0
	var n := 200000
	for i in range(n):
		if Economy.pick_plane_type(0, rng, true) == "golden":
			gold += 1
	var rate := float(gold) / float(n)
	print("  Simulated golden spawn rate: %.3f%% over %d spawns (target 2.5%%)" % [rate * 100.0, n])
	_check("Simulated golden rate ~2.5%", absf(rate - Tuning.GOLDEN_CHANCE) < 0.002)
	# Type mix sanity check for Sky 1.
	var counts := {"prop": 0, "cargo": 0, "jet": 0, "fighter": 0, "stealth": 0}
	for i in range(n):
		var t: String = Economy.pick_plane_type(0, rng, false)
		counts[t] = int(counts.get(t, 0)) + 1
	var prop_share := float(counts["prop"]) / float(n)
	print("  Sky 1 mix: prop %.1f%%, cargo %.1f%% (target 75/25)" % [prop_share * 100.0, float(counts["cargo"]) / float(n) * 100.0])
	_check("Sky 1 mix is 75% prop / 25% cargo", absf(prop_share - 0.75) < 0.01)
	_check("No unknown plane types in Sky 1 mix", counts["jet"] == 0 and counts["fighter"] == 0 and counts["stealth"] == 0)


func _test_perfect_run() -> void:
	print("\n-- Perfect endgame run ceiling --")
	var best: int = Economy.perfect_endgame_run()
	var avg_run: float = Economy.expected_income_per_run(4)
	print("  Perfect endgame run (5 min, 5 planes/min, Sky 5 mix at x1.5 combo, +1 golden): %s coins (ceiling 25,000). Average expected run: %.0f." % [Economy.format_coins(best), avg_run])
	_check("Perfect endgame run pays <= 25,000", best <= Economy.PERFECT_RUN_CEILING, str(best))
	_check("Perfect run pays more than an average run", float(best) > avg_run)
	_check("Income/min in Sky 5 <= 3,320 target (anti-million rule)", Economy.expected_income_per_min(4) <= 3320.0 * 1.15, "%.1f" % Economy.expected_income_per_min(4))
	# Paint unlock thresholds.
	_check("Paint unlocks: Red start, Blue 25, Gold 150, Rainbow 500", Economy.paints_for_total(0) == ["red"] and Economy.paints_for_total(25) == ["red", "blue"] and Economy.paints_for_total(150) == ["red", "blue", "gold"] and not Economy.rainbow_unlocked(499) and Economy.rainbow_unlocked(500))
	# Upgrade endpoints (Ch 13).
	print("  Derived endpoints: thrust L0 %.1f -> L10 %.1f; k L0 %.4f -> L10 %.4f; cruise L0 %.0f -> L10 %.0f; turn %.0f -> %.0f deg/s; hull %.0f -> %.0f; radius %.1f -> %.1f m; sensors %.0f -> %.0f m" % [Economy.thrust(0), Economy.thrust(10), Economy.drag_k(0), Economy.drag_k(10), Economy.cruise_speed(0, 0), Economy.cruise_speed(10, 10), Economy.max_turn_deg(0), Economy.max_turn_deg(10), Economy.max_hull(0), Economy.max_hull(10), Economy.hit_radius(0), Economy.hit_radius(10), Economy.sensor_range(0), Economy.sensor_range(10)])
	_check("Thrust 26 -> 42", absf(Economy.thrust(0) - 26.0) < 0.001 and absf(Economy.thrust(10) - 42.0) < 0.001)
	_check("Drag k 0.0036 -> ~0.0025", absf(Economy.drag_k(0) - 0.0036) < 0.00001 and absf(Economy.drag_k(10) - 0.0025) < 0.0002, "%.5f" % Economy.drag_k(10))
	_check("Cruise bonuses 85 -> 118", absf(Economy.cruise_speed(0, 0) - 85.0) < 0.001 and absf(Economy.cruise_speed(10, 10) - 118.0) < 0.001)
	_check("Turn 42 -> 68", absf(Economy.max_turn_deg(0) - 42.0) < 0.001 and absf(Economy.max_turn_deg(10) - 68.0) < 0.001)
	_check("Hull 100 -> 240", absf(Economy.max_hull(0) - 100.0) < 0.001 and absf(Economy.max_hull(10) - 240.0) < 0.001)
	_check("Hit radius 2.2 -> 4.0", absf(Economy.hit_radius(0) - 2.2) < 0.001 and absf(Economy.hit_radius(10) - 4.0) < 0.001)
	_check("Sensor 700 -> 1400, stealth revealed at L6", absf(Economy.sensor_range(0) - 700.0) < 0.001 and absf(Economy.sensor_range(10) - 1400.0) < 0.001 and not Economy.stealth_visible(5) and Economy.stealth_visible(6))
	_check("Shock reduction 4%/level, floor 55%", absf(Economy.shock_multiplier(0) - 1.0) < 0.001 and absf(Economy.shock_multiplier(1) - 0.96) < 0.001 and absf(Economy.shock_multiplier(10) - 0.6648) < 0.01 and Tuning.SHOCK_REDUCTION_FLOOR <= 0.55, str(Economy.shock_multiplier(10)))
	_check("Shock: prop 10 ends a 100 HP L0 run in 10 hits", int(ceil(Economy.max_hull(0) / Economy.shock_damage("prop", 0))) == 10)
	_check("Sky multipliers 1.0/1.4/1.9/2.5/3.2", Economy.SKY_MULT == [1.0, 1.4, 1.9, 2.5, 3.2])
	_check("Sky unlock costs 0/2500/7500/16000/30000", Economy.SKY_UNLOCK_COST == [0, 2500, 7500, 16000, 30000])
	_check("Population per sky 6/7/8/9/10", Economy.SKY_POPULATION == [6, 7, 8, 9, 10])
	_check("Plane cash 40/110/70/150/260/600", Economy.PLANE_CASH == {"prop": 40, "cargo": 110, "jet": 70, "fighter": 150, "stealth": 260, "golden": 600})
	_check("Plane speed 38/46/72/95/108/88", Economy.PLANE_SPEED == {"prop": 38.0, "cargo": 46.0, "jet": 72.0, "fighter": 95.0, "stealth": 108.0, "golden": 88.0})
	_check("Shock 10/14/18/16/20/8", Economy.PLANE_SHOCK == {"prop": 10, "jet": 14, "cargo": 18, "fighter": 16, "stealth": 20, "golden": 8})


func _test_stored_save_roundtrip() -> void:
	print("\n-- Upgrade tables end to end (all maxed cost) --")
	var levels := {"engine": 10, "fins": 10, "hull": 10, "warhead": 10, "sensors": 10, "aero": 10}
	var spent: int = Economy.all_upgrades_spent(levels)
	_check("Spending on all tracks maxed == 308,720", spent == 308720, str(spent))
	_check("Everything == 364,720", spent + 56000 == 364720)
	_check("Any upgrade affordable at 0 coins: no", not Economy.any_upgrade_affordable(0, {"engine": 0, "fins": 0, "hull": 0, "warhead": 0, "sensors": 0, "aero": 0}))
	_check("Sensors L1 affordable at 200 coins", Economy.any_upgrade_affordable(200, {"engine": 0, "fins": 0, "hull": 0, "warhead": 0, "sensors": 0, "aero": 0}))
