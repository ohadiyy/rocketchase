class_name MissileModel
extends RefCounted
## Pure, deterministic missile flight model (Chapter 5).
## Hand-integrated at 60 Hz by the game and by tests/physics_test.gd.
## No scene tree, no engine physics: forces give the exact feel.

var pos := Vector3.ZERO
var vel := Vector3.ZERO
var fwd := Vector3.FORWARD
var yaw_rate := 0.0          # rad/s, positive = turn right
var pitch_rate := 0.0        # rad/s, positive = nose up
var bank := 0.0              # rad, positive = right wing down
var turn_rate_now := 0.0    # rad/s max available this step
var boosting := false
var stalled := false
var speed := 0.0
var elapsed := 0.0

var engine_level := 0
var fins_level := 0
var aero_level := 0


func set_levels(engine: int, fins: int, aero: int) -> void:
	engine_level = engine
	fins_level = fins
	aero_level = aero


func reset(p_pos: Vector3, p_fwd: Vector3, p_speed: float) -> void:
	pos = p_pos
	fwd = p_fwd.normalized()
	vel = fwd * p_speed
	speed = p_speed
	yaw_rate = 0.0
	pitch_rate = 0.0
	bank = 0.0
	boosting = false
	stalled = false
	elapsed = 0.0


func cruise_speed() -> float:
	return Economy.cruise_speed(engine_level, aero_level)


func max_turn_deg() -> float:
	return Economy.max_turn_deg(fins_level)


## Advance one physics frame. input = Vector2(yaw, pitch) in [-1, 1],
## +yaw turns right, +pitch climbs.
func step(dt: float, input: Vector2, boost: bool) -> void:
	speed = vel.length()
	var cruise := cruise_speed()
	var turn_max := deg_to_rad(max_turn_deg())
	var ratio := speed / maxf(cruise, 1.0)
	var rate: float
	if ratio <= 1.0:
		rate = lerpf(deg_to_rad(Tuning.TURN_DEG_SLOW), turn_max, clampf(ratio, 0.0, 1.0))
	else:
		rate = turn_max - (turn_max - deg_to_rad(Tuning.TURN_DEG_AT_BOOST_TOP)) * clampf((ratio - 1.0) / (Tuning.BOOST_TOP_RATIO - 1.0), 0.0, 1.4)
	rate = maxf(rate, deg_to_rad(12.0))
	turn_rate_now = rate

	stalled = speed < Tuning.STALL_SPEED
	var authority := Tuning.STALL_AUTHORITY_MULT if stalled else 1.0

	var ceil_fade := clampf((pos.y - Tuning.CEILING_FADE_START) / (Tuning.CEILING - Tuning.CEILING_FADE_START), 0.0, 1.0)

	var in_x := clampf(input.x, -1.0, 1.0)
	var in_y := clampf(input.y, -1.0, 1.0)
	var desired_yaw := in_x * rate * authority
	var desired_pitch := in_y * rate * authority
	if stalled:
		# Stall: the nose drops automatically until speed recovers.
		desired_pitch -= deg_to_rad(16.0)
	if ceil_fade > 0.0:
		# Soft ceiling: a gentle force pushes the nose down.
		desired_pitch -= deg_to_rad(Tuning.CEILING_PUSH_RATE) * ceil_fade

	var k := 1.0 - exp(-dt / Tuning.TURN_INERTIA_TAU)
	yaw_rate = lerpf(yaw_rate, desired_yaw, k)
	pitch_rate = lerpf(pitch_rate, desired_pitch, k)

	# Rotate the nose. Yaw around world up, pitch around the local right axis.
	fwd = fwd.rotated(Vector3.UP, -yaw_rate * dt)
	var right := fwd.cross(Vector3.UP)
	if right.length() < 0.001:
		right = Vector3.RIGHT
	right = right.normalized()
	fwd = fwd.rotated(right, pitch_rate * dt).normalized()

	boosting = boost

	# Visual bank: roll into turns, level out over 1.5 s when released.
	if absf(in_x) > 0.05 and not stalled:
		var bank_target := (yaw_rate / turn_max) * deg_to_rad(Tuning.MAX_BANK_DEG)
		bank = lerpf(bank, bank_target, 1.0 - exp(-dt / 0.22))
	else:
		bank = move_toward(bank, 0.0, deg_to_rad(Tuning.MAX_BANK_DEG) / Tuning.BANK_LEVEL_TIME * dt)

	# Forces.
	var thrust := Economy.thrust(engine_level) * (Tuning.BOOST_MULT if boost else 1.0) * (1.0 - ceil_fade)
	var drag_k := Economy.drag_k(aero_level) * (1.0 - Tuning.DIVE_DRAG_RELIEF * clampf(-fwd.y, 0.0, 1.0))
	var accel := fwd * thrust + Vector3.DOWN * Tuning.GRAVITY
	accel += Vector3.UP * Tuning.GRAVITY * Tuning.BANK_TURN_LIFT * clampf(absf(yaw_rate) / turn_max, 0.0, 1.0)
	vel += -vel * (drag_k * speed) * dt

	# Grip: velocity is pulled toward the nose at the alignment rate.
	var speed_now := vel.length()
	vel = vel.lerp(fwd * speed_now, 1.0 - exp(-Economy.align_rate(fins_level) * dt))
	vel += accel * dt

	# Leftover sideways velocity decays with tau = 0.45 s.
	var along := fwd * vel.dot(fwd)
	var side := (vel - along) * exp(-dt / Tuning.SIDEWAYS_TAU)
	vel = along + side

	pos += vel * dt
	speed = vel.length()
	elapsed += dt


## Forward vector pitched up or down by degrees.
static func pitched(deg: float, yaw_deg: float = 0.0) -> Vector3:
	var b := Basis(Vector3.UP, -deg_to_rad(yaw_deg)) * Basis(Vector3.RIGHT, deg_to_rad(deg))
	return (b * Vector3.FORWARD).normalized()


## Visual basis for the missile node: looks along fwd and rolls by bank.
func visual_basis() -> Basis:
	var b := Basis.looking_at(fwd, Vector3.UP)
	return b.rotated(fwd, bank)
