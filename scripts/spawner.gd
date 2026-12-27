class_name Spawner
extends Node3D
## TargetPlane population manager (Chapter 6.3): keeps the target population per sky,
## replaces destroyed or despawned planes after 1.5-3.0 s at 700-1,100 m, never
## in the view center, golden planes at 2.5% and never twice in a row, and
## steers the nearest plane toward the player when all targets drift away.

signal golden_spawned(plane: TargetPlane)

var world: World
var sky_index := 0
var planes: Array[TargetPlane] = []
var active := true

var _rng := RandomNumberGenerator.new()
var _timers: Array[float] = []
var _last_golden := false
var _counter := 1
var _assist_cd := 0.0
var _first_spawned := false


func setup(p_world: World, p_sky_index: int, seed_value: int = 20261227) -> void:
	world = p_world
	sky_index = p_sky_index
	_rng.seed = seed_value + p_sky_index * 31


func target_population() -> int:
	return int(Economy.SKY_POPULATION[sky_index])


## Spawn the first plane 250-350 m ahead, crossing the player's view, then
## stagger the rest of the population in.
func populate_initial(missile_pos: Vector3, missile_fwd: Vector3, type_override: String = "") -> void:
	var flat_fwd := Vector3(missile_fwd.x, 0.0, missile_fwd.z).normalized()
	var right := flat_fwd.cross(Vector3.UP).normalized()
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var dist := _rng.randf_range(Tuning.FIRST_PLANE_DIST_MIN, Tuning.FIRST_PLANE_DIST_MAX)
	var ppos := missile_pos + flat_fwd * dist + right * side * _rng.randf_range(28.0, 62.0)
	ppos.y = _safe_alt(clampf(missile_pos.y + 8.0, Tuning.PLANE_ALT_MIN, Tuning.PLANE_ALT_MAX), ppos)
	var pfwd := (right * (-side) * 0.9 + flat_fwd * 0.42).normalized()
	pfwd.y = 0.0
	pfwd = pfwd.normalized()
	var first_type := type_override
	if first_type == "":
		first_type = "prop" if sky_index == 0 else Economy.pick_plane_type(sky_index, _rng, false)
	_spawn(first_type, ppos, pfwd)
	_first_spawned = true
	var missing := target_population() - planes.size()
	for i in range(missing):
		_timers.append(_rng.randf_range(0.15, 1.8))


func _safe_alt(alt: float, p: Vector3) -> float:
	var ground := world.ground_y(p.x, p.z) + 95.0
	return minf(maxf(alt, ground), 800.0)


func _spawn(type: String, p: Vector3, f: Vector3) -> TargetPlane:
	var pl := TargetPlane.new()
	pl.name = "TargetPlane%d" % _counter
	add_child(pl)
	pl.setup(type, sky_index, world, p, f, _counter * 7919 + sky_index * 131)
	planes.append(pl)
	_counter += 1
	if type == "golden":
		_last_golden = true
		golden_spawned.emit(pl)
	else:
		_last_golden = false
	return pl


## Spawn a plane at 700-1,100 m from the missile, outside the view center.
func _spawn_replacement(missile_pos: Vector3, missile_fwd: Vector3, type_override: String = "") -> bool:
	var flat_fwd := Vector3(missile_fwd.x, 0.0, missile_fwd.z)
	if flat_fwd.length() < 0.01:
		flat_fwd = Vector3.FORWARD
	flat_fwd = flat_fwd.normalized()
	var base_ang := atan2(flat_fwd.z, flat_fwd.x)
	var offset := _rng.randf_range(0.95, TAU - 0.95)
	var ang := base_ang + offset
	var dist := _rng.randf_range(Tuning.RESPAWN_DIST_MIN, Tuning.RESPAWN_DIST_MAX)
	var dir := Vector3(cos(ang), 0.0, sin(ang))
	var ppos := missile_pos + dir * dist
	var alt := _rng.randf_range(Tuning.PLANE_ALT_MIN, Tuning.PLANE_ALT_MAX)
	ppos.y = _safe_alt(alt, ppos)
	if Vector2(ppos.x, ppos.z).length() > 2250.0:
		ppos = ppos * (2250.0 / Vector2(ppos.x, ppos.z).length())
		ppos.y = _safe_alt(alt, ppos)
	# Head across or toward the play area, never straight away from the player.
	var target := Vector3(_rng.randf_range(-600.0, 600.0), ppos.y, _rng.randf_range(-600.0, 600.0))
	var f := (target - ppos)
	f.y *= 0.25
	if f.length() < 50.0:
		f = flat_fwd.rotated(Vector3.UP, PI * 0.5)
	f = f.normalized()
	var type := type_override
	if type == "":
		type = Economy.pick_plane_type(sky_index, _rng, not _last_golden)
	_spawn(type, ppos, f)
	return true


## Update every plane and the respawn timers. Call from the game loop.
func update_spawner(delta: float, missile_pos: Vector3, missile_fwd: Vector3, missile_speed: float) -> void:
	if not active or world == null:
		return
	# Update planes; collect planes that despawned on their own.
	for i in range(planes.size() - 1, -1, -1):
		var pl := planes[i]
		if not pl.update_plane(delta, missile_pos, missile_fwd, missile_speed):
			planes.remove_at(i)
			pl.queue_free()
			# Golden timeout is not replaced; a normal despawn gets a new plane.
			if pl.despawn_reason != "golden_timeout":
				_timers.append(_rng.randf_range(Tuning.RESPAWN_DELAY_MIN, Tuning.RESPAWN_DELAY_MAX))
	# Count missing planes into timers.
	while planes.size() + _timers.size() < target_population() and _first_spawned:
		_timers.append(_rng.randf_range(0.4, 1.2))
	for i in range(_timers.size() - 1, -1, -1):
		_timers[i] -= delta
		if _timers[i] <= 0.0:
			_timers.remove_at(i)
			if not _spawn_replacement(missile_pos, missile_fwd):
				_timers.append(0.5)
	# At least one plane should always be within 600 m: steer the nearest one in.
	_assist_cd -= delta
	if _assist_cd <= 0.0 and not planes.is_empty():
		var nearest: TargetPlane = null
		var best := 1.0e12
		for pl in planes:
			if pl.type == "golden":
				continue
			var d := pl.pos.distance_to(missile_pos)
			if d < best:
				best = d
				nearest = pl
		if nearest != null and best > Tuning.PLANE_NEAR_PLAYER:
			var flat_fwd := Vector3(missile_fwd.x, 0.0, missile_fwd.z).normalized()
			var wp := missile_pos + flat_fwd * 260.0
			wp.y = _safe_alt(nearest.pos.y, wp)
			nearest.force_toward(wp)
			_assist_cd = 1.2
		else:
			_assist_cd = 0.4


func nearest_to(p: Vector3, include_golden: bool = true) -> TargetPlane:
	var best: TargetPlane = null
	var best_d := 1.0e12
	for pl in planes:
		if not include_golden and pl.type == "golden":
			continue
		var d := pl.pos.distance_to(p)
		if d < best_d:
			best_d = d
			best = pl
	return best


func remove_plane(pl: TargetPlane) -> void:
	var idx := planes.find(pl)
	if idx >= 0:
		planes.remove_at(idx)
	pl.queue_free()
	_timers.append(_rng.randf_range(Tuning.RESPAWN_DELAY_MIN, Tuning.RESPAWN_DELAY_MAX))


func clear() -> void:
	for pl in planes:
		pl.queue_free()
	planes.clear()
	_timers.clear()
