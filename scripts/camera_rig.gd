class_name CameraRig
extends Node3D
## Chase camera (Chapter 9.3): 14 m back, 4.5 m up, looking 40 m ahead of the
## nose. Position and rotation follow with a time-constant lag, FOV widens with
## speed and boost, and the camera never clips terrain.

var cam: Camera3D
var world: World
var mode := "chase"            # "chase" | "crash" | "orbit"
var shake_enabled := true

var _pos := Vector3(0, 100, 0)
var _look := Vector3.ZERO
var _fwd := Vector3.FORWARD
var _fov := Tuning.CAM_FOV_CRUISE
var _trauma := 0.0
var _time := 0.0
var _initialized := false
var _orbit_center := Vector3.ZERO
var _orbit_angle := 0.6
var _orbit_radius := 24.0
var _orbit_height := 9.0
var _crash_blend := 0.0


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = Tuning.CAM_FOV_CRUISE
	cam.near = 0.4
	cam.far = 6500.0
	cam.current = true
	add_child(cam)


func shake(amount: float) -> void:
	if shake_enabled:
		_trauma = minf(_trauma + amount, 1.0)


func enter_crash() -> void:
	mode = "crash"
	_crash_blend = 0.0


func enter_orbit(center: Vector3, radius: float = 24.0, height: float = 9.0, angle: float = 0.6) -> void:
	mode = "orbit"
	_orbit_center = center
	_orbit_radius = radius
	_orbit_height = height
	_orbit_angle = angle
	_initialized = false
	_apply_orbit(0.0)


func snap_to(missile_pos: Vector3, fwd: Vector3) -> void:
	mode = "chase"
	_fwd = fwd.normalized()
	var desired := missile_pos - _fwd * Tuning.CAM_BACK + Vector3.UP * Tuning.CAM_UP
	_pos = desired
	_look = missile_pos + _fwd * Tuning.CAM_AHEAD
	_initialized = true


## Call every frame during a chase. speed = missile speed (m/s).
func update_chase(missile_pos: Vector3, fwd: Vector3, speed: float, boost: float, dt: float) -> void:
	_time += dt
	if not _initialized:
		snap_to(missile_pos, fwd)
	_fwd = _fwd.lerp(fwd.normalized(), 1.0 - exp(-dt / 0.25)).normalized()
	var desired := missile_pos - _fwd * Tuning.CAM_BACK + Vector3.UP * Tuning.CAM_UP
	if mode == "crash":
		_crash_blend = minf(_crash_blend + dt * 1.4, 1.0)
		var e := _crash_blend * _crash_blend
		desired = desired - fwd.normalized() * 16.0 * e + Vector3.UP * 12.0 * e
	var kp := 1.0 - exp(-dt / Tuning.CAM_POS_TAU)
	_pos = _pos.lerp(desired, kp)
	# Never clip terrain.
	if world != null:
		var floor_y: float = world.ground_y(_pos.x, _pos.z) + Tuning.CAM_MIN_TERRAIN_CLEARANCE
		if _pos.y < floor_y:
			_pos.y = floor_y
	var look_target := missile_pos + _fwd * Tuning.CAM_AHEAD
	var kl := 1.0 - exp(-dt / Tuning.CAM_ROT_TAU)
	_look = _look.lerp(look_target, kl)
	# FOV: 62 at cruise, 72 at boost top speed and in dives.
	var fov_target := lerpf(Tuning.CAM_FOV_CRUISE, Tuning.CAM_FOV_BOOST, clampf((speed - Tuning.CAM_FOV_SPEED_LO) / (Tuning.CAM_FOV_SPEED_HI - Tuning.CAM_FOV_SPEED_LO), 0.0, 1.0))
	fov_target = minf(fov_target + boost * 3.0, 76.0)
	if mode == "crash":
		fov_target = Tuning.CAM_FOV_CRUISE - 4.0
	_fov = lerpf(_fov, fov_target, 1.0 - exp(-dt / 0.3))
	_apply(dt)


func _apply_orbit(dt: float) -> void:
	_time += dt
	_orbit_angle += dt * 0.16
	var p := _orbit_center + Vector3(cos(_orbit_angle) * _orbit_radius, _orbit_height, sin(_orbit_angle) * _orbit_radius)
	_pos = p
	_look = _orbit_center + Vector3(0, 3.0, 0)
	_fov = 50.0
	_apply_shake_only()


func _apply(dt: float) -> void:
	cam.fov = _fov
	var shake_off := Vector3.ZERO
	if _trauma > 0.001:
		_trauma = maxf(_trauma - dt * 1.6, 0.0)
		var t2 := _trauma * _trauma
		shake_off = Vector3(sin(_time * 71.0), sin(_time * 89.0 + 1.3), sin(_time * 53.0 + 2.1)) * t2 * 1.1
		var look_off := Vector3(sin(_time * 67.0 + 0.5), sin(_time * 97.0), 0.0) * t2 * 0.035
		cam.look_at_from_position(_pos + shake_off, _look + look_off, Vector3.UP)
	else:
		cam.look_at_from_position(_pos, _look, Vector3.UP)
	# Slight roll with bank for weight.
	if mode != "orbit" and shake_enabled:
		cam.rotate_object_local(Vector3(0, 0, 1), 0.0)


func _apply_shake_only() -> void:
	cam.fov = 50.0
	cam.look_at_from_position(_pos, _look, Vector3.UP)


func _process(delta: float) -> void:
	if mode == "orbit":
		_apply_orbit(delta)
