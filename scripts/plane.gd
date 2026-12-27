class_name TargetPlane
extends Node3D
## One target plane: procedural low-poly model per type (Chapter 6.1/9.2),
## waypoint AI, banked turns, evasion, golden flee and despawn rules.

var type := "prop"
var speed := 38.0
var fwd := Vector3.FORWARD
var pos := Vector3.ZERO
var world: World
var sky_index := 0
var alive := true
var age := 0.0
var despawn_reason := ""
var waypoint := Vector3.ZERO
var bank := 0.0

var _turn_deg := 22.0
var _evade_range := 0.0
var _evade_turn_deg := 0.0
var _evade_dir := 0.0
var _evade_timer := 0.0
var _evade_react := -1.0
var _rng := RandomNumberGenerator.new()
var _model: Node3D
var _rotors: Array[Node3D] = []
var _prop_angle := 0.0
var _golden := false
var _sparkle: CPUParticles3D
var _trail: CPUParticles3D
var _gold_color := Color("ffd23c")


func setup(p_type: String, p_sky_index: int, p_world: World, p_pos: Vector3, p_fwd: Vector3, seed_value: int) -> void:
	type = p_type
	sky_index = p_sky_index
	world = p_world
	pos = p_pos
	fwd = p_fwd.normalized()
	_rng.seed = seed_value
	speed = float(Economy.PLANE_SPEED[type])
	_evade_range = float(Economy.PLANE_EVADE_RANGE[type])
	_evade_turn_deg = float(Economy.PLANE_EVADE_TURN_DEG[type])
	_golden = type == "golden"
	match type:
		"prop": _turn_deg = 26.0
		"cargo": _turn_deg = 16.0
		"jet": _turn_deg = 30.0
		"fighter": _turn_deg = 36.0
		"stealth": _turn_deg = 32.0
		"golden": _turn_deg = 40.0
	_model = Node3D.new()
	add_child(_model)
	_build_model()
	_pick_waypoint()
	_apply_transform()


func hit_radius() -> float:
	return float(Economy.PLANE_HIT_RADIUS[type])


func marker_color() -> Color:
	return TargetPlane.type_color(type)


static func type_color(p_type: String) -> Color:
	match p_type:
		"prop": return Color("ffd23c")
		"cargo": return Color("9fd08a")
		"jet": return Color("6fc3ff")
		"fighter": return Color("c8d4e6")
		"stealth": return Color("a68cff")
		"golden": return Color("ffb31f")
	return Color.WHITE


# ------------------------------------------------------------------ Model --

func _build_model() -> void:
	var parts: Array = []
	var body := Color("ffffff")
	var accent := Color("e8382e")
	var wing := Color("ffffff")
	match type:
		"prop":
			body = Color("ffd23c")
			accent = Color("e8382e")
			wing = Color("ffbf1f")
			parts = [
				{"type": "cyl", "pos": Vector3(0, 0, 0), "r": 0.95, "top": 0.75, "h": 6.4, "color": body, "segments": 8, "rot": Vector3(PI * 0.5, 0, 0)},
				{"type": "cone", "pos": Vector3(0, 0, -3.9), "r": 0.95, "h": 1.6, "color": accent, "segments": 8, "rot": Vector3(-PI * 0.5, 0, 0)},
				{"type": "box", "pos": Vector3(0, 0.15, -0.3), "size": Vector3(11.0, 0.22, 1.9), "color": wing},
				{"type": "box", "pos": Vector3(0, 0.15, 2.2), "size": Vector3(4.2, 0.18, 1.1), "color": wing},
				{"type": "box", "pos": Vector3(0, 1.2, 2.7), "size": Vector3(0.22, 2.0, 1.5), "color": accent},
				{"type": "box", "pos": Vector3(-2.2, 0.5, -1.6), "size": Vector3(0.18, 1.1, 1.0), "color": accent},
				{"type": "box", "pos": Vector3(2.2, 0.5, -1.6), "size": Vector3(0.18, 1.1, 1.0), "color": accent},
			]
		"cargo":
			body = Color("9fbf8a")
			accent = Color("4f7a4a")
			wing = Color("b4cf9f")
			parts = [
				{"type": "cyl", "pos": Vector3(0, 0, 0), "r": 1.7, "top": 1.2, "h": 12.0, "color": body, "segments": 8, "rot": Vector3(PI * 0.5, 0, 0)},
				{"type": "cone", "pos": Vector3(0, 0, -7.0), "r": 1.25, "h": 2.0, "color": Color("e9e2d0"), "segments": 8, "rot": Vector3(-PI * 0.5, 0, 0)},
				{"type": "box", "pos": Vector3(0, 1.9, 0.4), "size": Vector3(17.0, 0.42, 3.0), "color": wing},
				{"type": "box", "pos": Vector3(0, 0.6, 4.0), "size": Vector3(6.4, 0.34, 1.8), "color": wing},
				{"type": "box", "pos": Vector3(0, 3.0, 4.9), "size": Vector3(0.34, 3.4, 2.2), "color": accent},
				{"type": "box", "pos": Vector3(0, 3.9, 4.7), "size": Vector3(6.2, 0.32, 1.5), "color": wing},
				{"type": "cyl", "pos": Vector3(-4.6, 1.4, -1.4), "r": 0.62, "top": 0.55, "h": 2.8, "color": Color("6b6f78"), "segments": 7, "rot": Vector3(PI * 0.5, 0, 0)},
				{"type": "cyl", "pos": Vector3(4.6, 1.4, -1.4), "r": 0.62, "top": 0.55, "h": 2.8, "color": Color("6b6f78"), "segments": 7, "rot": Vector3(PI * 0.5, 0, 0)},
			]
		"jet":
			body = Color("f5f7fb")
			accent = Color("2478e8")
			wing = Color("e8eef7")
			parts = [
				{"type": "cyl", "pos": Vector3(0, 0, 0), "r": 1.15, "top": 0.9, "h": 12.5, "color": body, "segments": 9, "rot": Vector3(PI * 0.5, 0, 0)},
				{"type": "cone", "pos": Vector3(0, 0, -7.2), "r": 0.92, "h": 2.2, "color": accent, "segments": 9, "rot": Vector3(-PI * 0.5, 0, 0)},
				{"type": "box", "pos": Vector3(0, -0.1, 0.3), "size": Vector3(13.0, 0.28, 2.4), "color": wing},
				{"type": "box", "pos": Vector3(0, -0.1, 4.2), "size": Vector3(5.2, 0.24, 1.5), "color": wing},
				{"type": "box", "pos": Vector3(0, 2.0, 4.0), "size": Vector3(0.3, 3.6, 1.8), "color": accent},
				{"type": "box", "pos": Vector3(0, 3.0, 4.9), "size": Vector3(4.6, 0.28, 1.2), "color": wing},
				{"type": "cyl", "pos": Vector3(-2.4, 0.5, 3.4), "r": 0.7, "top": 0.6, "h": 2.6, "color": Color("8d98ab"), "segments": 7, "rot": Vector3(PI * 0.5, 0, 0)},
				{"type": "cyl", "pos": Vector3(2.4, 0.5, 3.4), "r": 0.7, "top": 0.6, "h": 2.6, "color": Color("8d98ab"), "segments": 7, "rot": Vector3(PI * 0.5, 0, 0)},
				{"type": "box", "pos": Vector3(0, 0.75, -1.6), "size": Vector3(0.9, 0.5, 3.2), "color": Color("2f4f7a")},
			]
		"fighter":
			body = Color("5a6b82")
			accent = Color("e8382e")
			wing = Color("6f829c")
			parts = [
				{"type": "cyl", "pos": Vector3(0, 0, 0), "r": 1.0, "top": 0.8, "h": 11.5, "color": body, "segments": 8, "rot": Vector3(PI * 0.5, 0, 0)},
				{"type": "cone", "pos": Vector3(0, 0, -6.6), "r": 0.82, "h": 1.8, "color": Color("2f3a4c"), "segments": 8, "rot": Vector3(-PI * 0.5, 0, 0)},
				{"type": "box", "pos": Vector3(0, 0, 1.0), "size": Vector3(11.5, 0.26, 4.2), "color": wing, "rot": Vector3(0, 0.0, 0)},
				{"type": "box", "pos": Vector3(0, 0, 1.0), "size": Vector3(7.2, 0.3, 5.6), "color": body},
				{"type": "box", "pos": Vector3(0, 0.5, -1.4), "size": Vector3(1.9, 1.0, 3.6), "color": Color("cfe0f5")},
				{"type": "box", "pos": Vector3(-2.0, 1.9, 4.0), "size": Vector3(0.26, 2.6, 2.2), "color": accent, "rot": Vector3(0, 0, -0.28)},
				{"type": "box", "pos": Vector3(2.0, 1.9, 4.0), "size": Vector3(0.26, 2.6, 2.2), "color": accent, "rot": Vector3(0, 0, 0.28)},
				{"type": "cyl", "pos": Vector3(0, 0, 5.4), "r": 0.75, "top": 0.55, "h": 2.2, "color": Color("2f3a4c"), "segments": 8, "rot": Vector3(PI * 0.5, 0, 0)},
				{"type": "box", "pos": Vector3(0, 1.0, 5.4), "size": Vector3(0.24, 2.0, 1.6), "color": accent},
			]
		"stealth":
			body = Color("23252e")
			accent = Color("7a4fd6")
			wing = Color("2d303c")
			parts = [
				{"type": "box", "pos": Vector3(0, 0, 0.4), "size": Vector3(2.6, 0.7, 11.0), "color": body},
				{"type": "cone", "pos": Vector3(0, 0, -6.4), "r": 0.95, "h": 3.2, "color": body, "segments": 4, "rot": Vector3(-PI * 0.5, 0, PI * 0.25)},
				{"type": "box", "pos": Vector3(0, 0, 1.2), "size": Vector3(15.0, 0.24, 5.2), "color": wing, "rot": Vector3(0, 0.0, 0)},
				{"type": "box", "pos": Vector3(0, 0, -0.4), "size": Vector3(9.0, 0.26, 5.6), "color": body},
				{"type": "box", "pos": Vector3(0, 0.45, -1.6), "size": Vector3(1.5, 0.6, 3.4), "color": Color("4b3a8a")},
				{"type": "box", "pos": Vector3(-2.3, 1.3, 4.2), "size": Vector3(0.22, 2.2, 2.6), "color": accent, "rot": Vector3(0, 0, -0.35)},
				{"type": "box", "pos": Vector3(2.3, 1.3, 4.2), "size": Vector3(0.22, 2.2, 2.6), "color": accent, "rot": Vector3(0, 0, 0.35)},
				{"type": "box", "pos": Vector3(0, 0.0, 5.8), "size": Vector3(3.4, 0.5, 1.0), "color": Color("17181e")},
			]
		"golden":
			body = Color("ffcf3a")
			accent = Color("fff0a8")
			wing = Color("ffb81f")
			parts = [
				{"type": "cyl", "pos": Vector3(0, 0, 0), "r": 1.35, "top": 1.0, "h": 13.0, "color": body, "segments": 10, "rot": Vector3(PI * 0.5, 0, 0)},
				{"type": "cone", "pos": Vector3(0, 0, -7.6), "r": 1.05, "h": 2.6, "color": accent, "segments": 10, "rot": Vector3(-PI * 0.5, 0, 0)},
				{"type": "box", "pos": Vector3(0, 0.2, 0.2), "size": Vector3(14.0, 0.3, 2.8), "color": wing},
				{"type": "box", "pos": Vector3(0, 0.2, 4.4), "size": Vector3(6.0, 0.26, 1.8), "color": wing},
				{"type": "box", "pos": Vector3(0, 2.2, 4.2), "size": Vector3(0.32, 4.0, 2.0), "color": accent},
				{"type": "box", "pos": Vector3(0, 3.3, 5.1), "size": Vector3(5.2, 0.3, 1.4), "color": wing},
				{"type": "sphere", "pos": Vector3(0, 1.1, -2.8), "r": 0.8, "h": 1.0, "color": accent, "segments": 8, "rings": 4},
				{"type": "cone", "pos": Vector3(0, 1.9, 4.2), "r": 0.5, "h": 2.2, "color": accent, "segments": 6},
			]
	var mesh := World.build_colored_mesh(parts)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.45 if type == "golden" else 0.6
	mat.metallic = 0.55 if type == "golden" else 0.15
	mat.metallic_specular = 0.7 if type == "golden" else 0.45
	if _golden:
		mat.emission_enabled = true
		mat.emission = Color("7a5200")
		mat.emission_energy_multiplier = 0.5
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	_model.add_child(mi)

	# Spinning propellers / rotors for prop and cargo planes.
	if type == "prop" or type == "cargo":
		var offsets: Array[Vector3] = [Vector3(0, 0, -4.9)]
		if type == "cargo":
			offsets = [Vector3(-4.6, 1.4, -3.0), Vector3(4.6, 1.4, -3.0)]
		for off in offsets:
			_rotors.append(_make_prop(off, 1.5 if type == "prop" else 1.7))

	# Golden sparkle and jet contrails.
	if _golden:
		_sparkle = CPUParticles3D.new()
		_sparkle.amount = 28
		_sparkle.lifetime = 0.9
		_sparkle.local_coords = false
		_sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_sparkle.emission_sphere_radius = 5.5
		_sparkle.direction = Vector3(0, 0.4, 1)
		_sparkle.spread = 40.0
		_sparkle.gravity = Vector3(0, -2.0, 0)
		_sparkle.initial_velocity_min = 1.0
		_sparkle.initial_velocity_max = 3.0
		_sparkle.scale_amount_min = 0.25
		_sparkle.scale_amount_max = 0.6
		var star := SphereMesh.new()
		star.radius = 0.5
		star.height = 1.0
		star.radial_segments = 4
		star.rings = 2
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.vertex_color_use_as_albedo = true
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		star.material = smat
		_sparkle.mesh = star
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 0.95, 0.55, 1.0))
		grad.set_color(1, Color(1.0, 0.7, 0.2, 0.0))
		_sparkle.color_ramp = grad
		add_child(_sparkle)
	elif type in ["jet", "fighter", "stealth"]:
		_trail = CPUParticles3D.new()
		_trail.amount = 24
		_trail.lifetime = 1.0
		_trail.local_coords = false
		_trail.position = Vector3(0, 0, 6.2)
		_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_trail.emission_sphere_radius = 0.4
		_trail.direction = Vector3(0, 0.05, 1)
		_trail.spread = 4.0
		_trail.gravity = Vector3.ZERO
		_trail.initial_velocity_min = 0.5
		_trail.initial_velocity_max = 1.5
		_trail.scale_amount_min = 0.45
		_trail.scale_amount_max = 0.9
		var puff := SphereMesh.new()
		puff.radius = 0.5
		puff.height = 1.0
		puff.radial_segments = 5
		puff.rings = 2
		var tmat := StandardMaterial3D.new()
		tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tmat.vertex_color_use_as_albedo = true
		tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff.material = tmat
		_trail.mesh = puff
		var tgrad := Gradient.new()
		tgrad.set_color(0, Color(0.95, 0.97, 1.0, 0.5))
		tgrad.set_color(1, Color(0.95, 0.97, 1.0, 0.0))
		_trail.color_ramp = tgrad
		add_child(_trail)


func _make_prop(offset: Vector3, radius: float) -> Node3D:
	var node := Node3D.new()
	node.position = offset
	var parts: Array = []
	for i in range(3):
		var a := TAU * float(i) / 3.0
		parts.append({"type": "box", "pos": Vector3(cos(a) * radius * 0.5, sin(a) * radius * 0.5, 0), "size": Vector3(radius, 0.28, 0.1), "color": Color("3a3f4a"), "rot": Vector3(0, 0, a)})
	var mi := MeshInstance3D.new()
	mi.mesh = World.build_colored_mesh(parts)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.6
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	_model.add_child(node)
	return node


# --------------------------------------------------------------------- AI --

func _pick_waypoint() -> void:
	var flat_fwd := Vector3(fwd.x, 0.0, fwd.z)
	if flat_fwd.length() < 0.01:
		flat_fwd = Vector3.FORWARD
	flat_fwd = flat_fwd.normalized()
	for attempt in range(10):
		var ang := _rng.randf_range(-1.1, 1.1)
		var dist := _rng.randf_range(500.0, 1000.0)
		var dir := flat_fwd.rotated(Vector3.UP, ang)
		var cand := pos + dir * dist
		if Vector2(cand.x, cand.z).length() > 1750.0:
			continue
		var ground: float = world.ground_y(cand.x, cand.z)
		var mid: Vector3 = (pos + cand) * 0.5
		var mid_ground: float = world.ground_y(mid.x, mid.z)
		var min_alt: float = maxf(ground, mid_ground) + 90.0
		var alt := maxf(_rng.randf_range(Tuning.PLANE_ALT_MIN, Tuning.PLANE_ALT_MAX), min_alt)
		cand.y = minf(alt, 820.0)
		waypoint = cand
		return
	# Drift back toward the play area.
	waypoint = Vector3(_rng.randf_range(-400, 400), 380.0, _rng.randf_range(-400, 400))


## Advance the plane. Returns false when it despawned.
func update_plane(delta: float, missile_pos: Vector3, missile_fwd: Vector3, missile_speed: float) -> bool:
	if not alive:
		return false
	age += delta
	var to_missile := missile_pos - pos
	var dist := to_missile.length()
	var rate := deg_to_rad(_turn_deg)
	var desired := (waypoint - pos)
	var desired_dir := desired.normalized() if desired.length() > 1.0 else fwd

	# --- Evasion (Chapter 6.1) ---
	if _golden:
		# Golden plane flees directly away and despawns after 25 s.
		if dist < 520.0:
			var away := Vector3(pos.x - missile_pos.x, 0.0, pos.z - missile_pos.z)
			if away.length() > 1.0:
				away = away.normalized()
				desired_dir = (away + Vector3(0, clampf(fwd.y, -0.1, 0.25), 0)).normalized()
		if age >= Tuning.GOLDEN_DESPAWN:
			alive = false
			despawn_reason = "golden_timeout"
	elif _evade_range > 0.0:
		var behind := dist < _evade_range and (pos - missile_pos).normalized().dot(missile_fwd) > 0.15 and missile_speed > 25.0
		if behind and _evade_timer <= 0.0 and _evade_react < 0.0:
			_evade_react = Tuning.EVADE_REACTION
		if _evade_react >= 0.0:
			_evade_react -= delta
			if _evade_react <= 0.0:
				_evade_react = -1.0
				_evade_timer = 1.7
				_evade_dir = 1.0 if _rng.randf() < 0.5 else -1.0
		if _evade_timer > 0.0:
			_evade_timer -= delta
			var flat := Vector3(fwd.x, 0.0, fwd.z)
			if flat.length() > 0.01:
				desired_dir = (flat.normalized().rotated(Vector3.UP, _evade_dir * 1.25) + Vector3(0, 0.05, 0)).normalized()
				rate = deg_to_rad(_evade_turn_deg)

	# --- Steer toward the target direction with a finite turn rate ---
	var flat_f := Vector3(fwd.x, 0.0, fwd.z)
	var flat_d := Vector3(desired_dir.x, 0.0, desired_dir.z)
	var yaw_frac := 0.0
	var max_step := rate * delta
	if flat_f.length() > 0.01 and flat_d.length() > 0.01:
		flat_f = flat_f.normalized()
		flat_d = flat_d.normalized()
		var yaw_err := atan2(flat_f.cross(flat_d).y, flat_f.dot(flat_d))
		var yaw_step := clampf(yaw_err, -max_step, max_step)
		fwd = fwd.rotated(Vector3.UP, yaw_step)
		yaw_frac = yaw_step / maxf(max_step, 0.0001)
	# Pitch toward the target altitude.
	var cur_pitch := atan2(fwd.y, maxf(Vector2(fwd.x, fwd.z).length(), 0.001))
	var want_pitch := atan2(desired_dir.y, maxf(Vector2(desired_dir.x, desired_dir.z).length(), 0.001))
	if world != null:
		var above := pos.y - world.ground_y(pos.x, pos.z)
		if above < 70.0:
			want_pitch = maxf(want_pitch, 0.42)
			_evade_timer = 0.0
		elif pos.y > 800.0:
			want_pitch = minf(want_pitch, -0.2)
	var pitch_step := clampf(want_pitch - cur_pitch, -max_step, max_step)
	var right := fwd.cross(Vector3.UP)
	if right.length() > 0.001:
		fwd = fwd.rotated(right.normalized(), pitch_step).normalized()

	# Bank into the turn.
	bank = lerpf(bank, -yaw_frac * 0.9, 1.0 - exp(-delta / 0.3))

	pos += fwd * speed * delta

	if Vector2(pos.x, pos.z).length() > Tuning.WORLD_RADIUS + Tuning.OUT_OF_DISC_MARGIN:
		alive = false
		despawn_reason = "disc"
		return false
	if pos.distance_to(waypoint) < 90.0:
		_pick_waypoint()

	# Propellers spin.
	_prop_angle += delta * 38.0
	for r in _rotors:
		r.rotation.z = _prop_angle
	_apply_transform()
	return true


func _apply_transform() -> void:
	var b := Basis.looking_at(fwd, Vector3.UP).rotated(fwd, bank)
	global_transform = Transform3D(b, pos)


func force_toward(point: Vector3) -> void:
	waypoint = point
