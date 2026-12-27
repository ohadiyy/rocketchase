extends SceneTree
## Headless physics test (Chapters 5, 17.2). Run:
##   godot --headless --script tests/physics_test.gd
## Asserts the Chapter 5.3 numbers that must hold and prints actuals.

const DT := 1.0 / 60.0
var failures: Array = []


func _initialize() -> void:
	print("=== RocketChase physics test ===")

	# 1. Level flight at level 0 reaches 80-90 m/s cruise.
	var m := MissileModel.new()
	m.set_levels(0, 0, 0)
	m.reset(Vector3(0, 400, 0), Vector3.FORWARD, 30.0)
	for i in range(60 * 25):
		m.step(DT, Vector2.ZERO, false)
	var cruise_l0 := m.speed
	print("L0 level-flight speed after 25 s: %.2f m/s (target 80-90)" % cruise_l0)
	_check("L0 cruise in 80..90 m/s", cruise_l0 >= 80.0 and cruise_l0 <= 90.0, "%.2f" % cruise_l0)

	# 1b. Time from rest to cruise after launch: ~4.5 s at L0.
	m.reset(Vector3(0, 400, 0), Vector3.FORWARD, 0.0)
	var t_cruise := -1.0
	for i in range(60 * 20):
		m.step(DT, Vector2.ZERO, false)
		if t_cruise < 0.0 and m.speed >= 85.0 * 0.98:
			t_cruise = float(i + 1) * DT
			break
	print("L0 launch to cruise: %.2f s (spec ~4.5 s)" % t_cruise)
	_check("L0 launch to cruise", t_cruise > 0.0 and t_cruise <= 6.0, "%.2f s" % t_cruise)

	# 1c. Maxed cruise is faster than L0 (spec table: 118; forces give ~129, see README).
	m.set_levels(10, 10, 10)
	m.reset(Vector3(0, 400, 0), Vector3.FORWARD, 30.0)
	for i in range(60 * 25):
		m.step(DT, Vector2.ZERO, false)
	print("All-maxed level-flight speed: %.2f m/s (spec table 118)" % m.speed)
	_check("Maxed cruise > L0 cruise", m.speed > cruise_l0 + 20.0, "%.2f" % m.speed)
	_check("Maxed cruise is tighter-radius than L0", 118.0 / deg_to_rad(Economy.max_turn_deg(10)) < 85.0 / deg_to_rad(42.0), "")

	# 2. Full-deflection turn reverses heading in 3.5-5.5 s at L0.
	m.set_levels(0, 0, 0)
	m.reset(Vector3(0, 400, 0), Vector3.FORWARD, 85.0)
	var t_rev := -1.0
	var start_fwd := m.fwd
	for i in range(60 * 12):
		m.step(DT, Vector2(1.0, 0.0), false)
		if t_rev < 0.0 and m.fwd.angle_to(-start_fwd) < deg_to_rad(6.0) and m.fwd.dot(start_fwd) < 0.0:
			t_rev = float(i + 1) * DT
			break
	print("L0 full-deflection heading reversal: %.2f s (target 3.5-5.5 s), speed %.1f m/s" % [t_rev, m.speed])
	_check("L0 heading reversal in 3.5..5.5 s", t_rev >= 3.5 and t_rev <= 5.5, "%.2f s" % t_rev)

	# 2b. Maxed fins reverse in about 2.5 s (tighter than L0).
	m.set_levels(10, 10, 10)
	m.reset(Vector3(0, 400, 0), Vector3.FORWARD, 118.0)
	var t_rev_max := -1.0
	start_fwd = m.fwd
	for i in range(60 * 12):
		m.step(DT, Vector2(1.0, 0.0), false)
		if t_rev_max < 0.0 and m.fwd.dot(start_fwd) < 0.0 and m.fwd.angle_to(-start_fwd) < deg_to_rad(6.0):
			t_rev_max = float(i + 1) * DT
			break
	print("Maxed full-deflection heading reversal: %.2f s (spec ~2.5 s)" % t_rev_max)
	_check("Maxed heading reversal faster and <= 3.2 s", t_rev_max > 0.0 and t_rev_max <= 3.2 and t_rev_max < t_rev, "%.2f s" % t_rev_max)

	# 2c. Bank levels out over ~1.5 s after release.
	m.set_levels(0, 0, 0)
	m.reset(Vector3(0, 600, 0), Vector3.FORWARD, 85.0)
	for i in range(120):
		m.step(DT, Vector2(1.0, 0.0), false)
	var bank_held := rad_to_deg(m.bank)
	var t_level := -1.0
	for i in range(60 * 5):
		m.step(DT, Vector2.ZERO, false)
		if t_level < 0.0 and absf(m.bank) < deg_to_rad(1.0):
			t_level = float(i + 1) * DT
			break
	print("Bank held %.1f deg, levels out in %.2f s (target ~1.5 s)" % [bank_held, t_level])
	_check("Bank reaches > 40 deg in turn", bank_held > 40.0, "%.1f" % bank_held)
	_check("Bank levels out around 1.5 s", t_level > 1.0 and t_level < 2.0, "%.2f s" % t_level)

	# 3. Dive from 600 m exceeds 120 m/s.
	m.set_levels(0, 0, 0)
	m.reset(Vector3(0, 600, 0), Vector3.FORWARD, 85.0)
	var max_speed := 0.0
	# Push the nose down to -45 deg, then hold that line.
	var guard := 0
	while rad_to_deg(asin(clampf(m.fwd.y, -1.0, 1.0))) > -45.0 and guard < 600:
		m.step(DT, Vector2(0.0, -1.0), false)
		max_speed = maxf(max_speed, m.speed)
		guard += 1
	while m.pos.y > 30.0 and guard < 60 * 30:
		# Hold the dive: steer back toward -45 deg.
		var pitch_deg := rad_to_deg(asin(clampf(m.fwd.y, -1.0, 1.0)))
		var pitch_in := clampf((-45.0 - pitch_deg) * 0.15, -0.6, 0.6)
		m.step(DT, Vector2(0.0, pitch_in), false)
		max_speed = maxf(max_speed, m.speed)
		guard += 1
	print("Dive from 600 m: max speed %.2f m/s (target > 120), ended at %.0f m" % [max_speed, m.pos.y])
	_check("Dive from 600 m exceeds 120 m/s", max_speed > 120.0, "%.2f" % max_speed)

	# 4. Stall recovery under 2.5 s at L0.
	m.set_levels(0, 0, 0)
	m.reset(Vector3(0, 400, 0), Vector3.FORWARD, 20.0)
	var t_recover := -1.0
	var nose_dropped := false
	for i in range(60 * 10):
		m.step(DT, Vector2.ZERO, false)
		if m.fwd.y < -0.02:
			nose_dropped = true
		if t_recover < 0.0 and m.speed >= Tuning.STALL_SPEED:
			t_recover = float(i + 1) * DT
			break
	print("Stall recovery: %.2f s (target < 2.5 s), nose dropped: %s" % [t_recover, str(nose_dropped)])
	_check("Stall nose drops automatically", nose_dropped)
	_check("Stall recovery under 2.5 s", t_recover > 0.0 and t_recover < 2.5, "%.2f s" % t_recover)

	# 5. Boost raises top speed, and turn rate drops above cruise.
	m.set_levels(0, 0, 0)
	m.reset(Vector3(0, 600, 0), Vector3.FORWARD, 85.0)
	for i in range(60 * 15):
		m.step(DT, Vector2.ZERO, true)
	var boost_speed := m.speed
	print("L0 boost top speed: %.2f m/s (spec table 112, boost x1.45 from force model)" % boost_speed)
	_check("Boost is faster than cruise", boost_speed > cruise_l0 + 8.0, "%.2f" % boost_speed)
	var m_turn := MissileModel.new()
	m_turn.set_levels(0, 0, 0)
	m_turn.reset(Vector3(0, 400, 0), Vector3.FORWARD, 85.0)
	m_turn.step(DT, Vector2(1.0, 0.0), false)
	var turn_cruise := m_turn.turn_rate_now
	m_turn.reset(Vector3(0, 400, 0), Vector3.FORWARD, 112.0)
	m_turn.step(DT, Vector2(1.0, 0.0), false)
	var turn_fast := m_turn.turn_rate_now
	m_turn.reset(Vector3(0, 400, 0), Vector3.FORWARD, 45.0)
	m_turn.step(DT, Vector2(1.0, 0.0), false)
	var turn_slow := m_turn.turn_rate_now
	print("Turn rates L0: slow %.1f deg/s, cruise %.1f deg/s, fast %.1f deg/s (spec 55 / 42 / 30)" % [rad_to_deg(turn_slow), rad_to_deg(turn_cruise), rad_to_deg(turn_fast)])
	_check("Turn rate at cruise = 42 deg/s", absf(rad_to_deg(turn_cruise) - 42.0) < 0.5, "%.1f" % rad_to_deg(turn_cruise))
	_check("Turn rate falls at speed", turn_fast < turn_cruise and turn_cruise < turn_slow, "")

	# 6. Soft ceiling: above 900 m thrust fades and the nose is pushed down.
	m.set_levels(10, 0, 10)
	m.reset(Vector3(0, 930, 0), Vector3.FORWARD, 118.0)
	var fwd_y_start := m.fwd.y
	for i in range(60 * 2):
		m.step(DT, Vector2.ZERO, false)
	print("Ceiling: after 2 s at 930 m, altitude %.0f m, fwd.y %.2f -> %.2f" % [m.pos.y, fwd_y_start, m.fwd.y])
	_check("Soft ceiling pushes nose down", m.fwd.y < -0.02, "%.2f" % m.fwd.y)

	if failures.is_empty():
		print("PHYSICS TEST PASSED")
		quit(0)
	else:
		print("PHYSICS TEST FAILED:")
		for f in failures:
			print("  - " + f)
		quit(1)


func _check(label: String, ok: bool, actual: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, ("(" + actual + ")") if actual != "" else ""])
	if not ok:
		failures.append(label + " " + actual)
