class_name Explosion
extends Node3D
## Low-poly explosion (Chapter 9.4): fireball flash, 12-20 tumbling debris
## chunks with gravity, dark smoke puff, shockwave ring, point light flash.
## Also builds water splash columns and the mid-air hull breakup.

var kind := "plane"
var debris: Array = []       # {node: MeshInstance3D, vel: Vector3, spin: Vector3}
var _age := 0.0
var _life := 2.6
var _fire: MeshInstance3D
var _fire_mat: StandardMaterial3D
var _glow: MeshInstance3D
var _glow_mat: StandardMaterial3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _light: OmniLight3D
var _smoke: CPUParticles3D
var _column: Array = []      # splash columns {node, base_y, max_h, delay}
var _scale := 1.0
var _rng := RandomNumberGenerator.new()


static func spawn(parent: Node, pos: Vector3, p_kind: String, color: Color = Color("e88a2a"), scale_mult: float = 1.0) -> Explosion:
	var e := Explosion.new()
	e.kind = p_kind
	e._scale = scale_mult
	parent.add_child(e)
	e.position = pos
	e._rng.seed = hash(pos) + 17
	e._build(color)
	return e


func _build(color: Color) -> void:
	match kind:
		"plane":
			_build_fireball(9.0 * _scale, color)
			_build_debris(12 + _rng.randi_range(0, 8), 5.5, 20.0, color)
			_build_smoke(1.3, 30.0)
			_build_ring(22.0)
			_build_embers(26.0, 14)
			_build_light(Color("ffb04a"), 7.0, 55.0)
			_life = 2.6
		"crash":
			_build_fireball(22.0, Color("ff7a2a"))
			_build_fireball(14.0, Color("ffe066"))
			_build_debris(18, 11.0, 24.0, Color("f4f1ea"))
			_build_smoke(1.6, 42.0)
			_build_ring(58.0)
			_build_embers(34.0, 22)
			_build_light(Color("ff9a3c"), 10.0, 120.0)
			_life = 2.8
		"splash":
			_build_splash()
			_build_smoke(1.0, 16.0, Color(0.85, 0.93, 1.0, 0.6))
			_life = 2.4
		"hull":
			_build_fireball(6.0, Color("ffb04a"))
			_build_debris(3, 4.0, 6.0, Color("f4f1ea"), Vector3(1.6, 0.6, 2.2))
			_build_smoke(1.2, 18.0)
			_build_embers(18.0, 10)
			_build_light(Color("ffb04a"), 4.0, 40.0)
			_life = 2.6


func _unshaded_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _build_fireball(radius: float, color: Color) -> void:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 10
	sm.rings = 6
	_fire_mat = _unshaded_mat(color)
	_fire_mat.emission_enabled = true
	_fire_mat.emission = color
	_fire_mat.emission_energy_multiplier = 2.0
	_fire = MeshInstance3D.new()
	_fire.mesh = sm
	_fire.material_override = _fire_mat
	_fire.position = Vector3(0, 0.6 * _scale, 0)
	_fire.set_meta("radius", radius)
	_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fire)
	# Additive glow halo around the fireball (fake bloom).
	_glow = Fx.glow_sprite(radius * 1.7, Color(color.r, color.g, color.b, 0.45))
	_glow_mat = _glow.material_override as StandardMaterial3D
	_glow.position = Vector3(0, 0.6 * _scale, 0)
	_glow.set_meta("radius", radius)
	add_child(_glow)


func _build_debris(count: int, speed: float, gravity: float, color: Color, size_override: Vector3 = Vector3.ZERO) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = false
	mat.albedo_color = color
	mat.roughness = 0.8
	mat.metallic = 0.1
	for i in range(count):
		var bm := BoxMesh.new()
		var s := Vector3(_rng.randf_range(0.5, 1.4), _rng.randf_range(0.3, 0.9), _rng.randf_range(0.6, 1.6)) * (1.2 * _scale)
		if size_override != Vector3.ZERO:
			s = size_override
		bm.size = s
		var m := MeshInstance3D.new()
		m.mesh = bm
		m.material_override = mat
		var dir := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.3, 1.0), _rng.randf_range(-1, 1)).normalized()
		add_child(m)
		debris.append({
			"node": m,
			"vel": dir * speed * _rng.randf_range(0.5, 1.3),
			"spin": Vector3(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6), _rng.randf_range(-6, 6)),
			"gravity": gravity,
		})


func _build_smoke(life: float, speed: float, color: Color = Color(0.16, 0.15, 0.17, 0.85)) -> void:
	_smoke = CPUParticles3D.new()
	_smoke.amount = 16
	_smoke.lifetime = life
	_smoke.one_shot = true
	_smoke.explosiveness = 0.92
	_smoke.local_coords = false
	_smoke.direction = Vector3(0, 1, 0)
	_smoke.spread = 180.0
	_smoke.gravity = Vector3(0, 3.0, 0)
	_smoke.initial_velocity_min = speed * 0.25
	_smoke.initial_velocity_max = speed
	_smoke.damping_min = 6.0
	_smoke.damping_max = 12.0
	_smoke.scale_amount_min = 1.2 * _scale
	_smoke.scale_amount_max = 3.2 * _scale
	var puff := Fx.puff_quad(2.6)
	var m := Fx.puff_material()
	puff.material = m
	_smoke.mesh = puff
	var grad := Gradient.new()
	grad.set_color(0, color)
	grad.set_color(1, Color(color.r, color.g, color.b, 0.0))
	_smoke.color_ramp = grad
	add_child(_smoke)
	_smoke.emitting = true


func _build_embers(speed: float, count: int) -> void:
	# Bright sparks that fly out and fall (additive soft dots).
	var p := CPUParticles3D.new()
	p.amount = count
	p.lifetime = 1.1
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.gravity = Vector3(0, -14.0, 0)
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.damping_min = 4.0
	p.damping_max = 9.0
	p.scale_amount_min = 0.5 * _scale
	p.scale_amount_max = 1.2 * _scale
	p.mesh = Fx.additive_particle_quad(1.1 * _scale)
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.92, 0.6, 1.0))
	grad.set_color(1, Color(1.0, 0.35, 0.1, 0.0))
	p.color_ramp = grad
	add_child(p)
	p.emitting = true


func _build_ring(radius: float) -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.86
	tm.outer_radius = 1.0
	tm.rings = 20
	tm.ring_segments = 6
	_ring_mat = _unshaded_mat(Color(1.0, 0.95, 0.75, 0.85))
	_ring = MeshInstance3D.new()
	_ring.mesh = tm
	_ring.material_override = _ring_mat
	_ring.rotation = Vector3(PI * 0.5, 0, 0)
	_ring.position = Vector3(0, 0.4, 0)
	_ring.set_meta("radius", radius)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


func _build_light(color: Color, energy: float, range_m: float) -> void:
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.light_energy = energy
	_light.omni_range = range_m
	_light.position = Vector3(0, 1.5, 0)
	add_child(_light)


func _build_splash() -> void:
	# Water crash: a column of blue-white prisms plus mist (Chapter 3.10).
	var mat := _unshaded_mat(Color(0.85, 0.95, 1.0, 0.85))
	for i in range(9):
		var cm := CylinderMesh.new()
		cm.top_radius = _rng.randf_range(0.3, 1.2)
		cm.bottom_radius = _rng.randf_range(1.2, 2.6) * _scale
		cm.height = _rng.randf_range(10.0, 26.0) * _scale
		cm.radial_segments = 6
		cm.rings = 1
		var m := MeshInstance3D.new()
		m.mesh = cm
		m.material_override = mat
		var a := TAU * float(i) / 9.0 + _rng.randf_range(-0.2, 0.2)
		var r := _rng.randf_range(1.5, 6.0) * _scale
		m.position = Vector3(cos(a) * r, 1.0, sin(a) * r)
		add_child(m)
		_column.append({"node": m, "max_h": 1.6 + _rng.randf_range(0.0, 1.6), "delay": _rng.randf_range(0.0, 0.12)})
	var rmat := _unshaded_mat(Color(1, 1, 1, 0.7))
	var rm := TorusMesh.new()
	rm.inner_radius = 0.84
	rm.outer_radius = 1.0
	rm.rings = 24
	rm.ring_segments = 6
	_ring = MeshInstance3D.new()
	_ring.mesh = rm
	_ring.material_override = rmat
	_ring_mat = rmat
	_ring.rotation = Vector3(PI * 0.5, 0, 0)
	_ring.position = Vector3(0, 0.5, 0)
	_ring.set_meta("radius", 46.0 * _scale)
	add_child(_ring)
	_fire = null


func _process(delta: float) -> void:
	_age += delta
	# Fireball: flash 0.25 s then fade.
	if _fire != null:
		var r: float = float(_fire.get_meta("radius"))
		var grow := clampf(_age / 0.25, 0.0, 1.0)
		var fade := clampf(1.0 - (_age - 0.22) / 0.3, 0.0, 1.0)
		var s := r * (0.35 + 0.65 * grow) * (0.65 + 0.35 * fade if _age < 0.25 else 1.0)
		_fire.scale = Vector3.ONE * maxf(s, 0.01)
		_fire_mat.albedo_color.a = 0.92 * fade
		_fire.visible = fade > 0.01
		if _glow != null:
			var gr: float = float(_glow.get_meta("radius"))
			var gs: float = gr * (0.9 + 0.6 * clampf(_age / 0.28, 0.0, 1.0)) * (0.3 + 0.7 * fade)
			_glow.scale = Vector3(gs, gs, gs)
			_glow_mat.albedo_color.a = 0.45 * fade
			_glow.visible = fade > 0.01
	if _ring != null:
		var rr: float = float(_ring.get_meta("radius"))
		var t := clampf(_age / 0.5, 0.0, 1.0)
		var s2 := rr * (0.12 + 0.88 * (1.0 - pow(1.0 - t, 2.0)))
		_ring.scale = Vector3(s2, s2, s2)
		_ring_mat.albedo_color.a = 0.85 * (1.0 - t)
		_ring.visible = t < 1.0
	if _light != null:
		var lf := clampf(1.0 - _age / 0.32, 0.0, 1.0)
		_light.light_energy = 7.0 * lf * _scale
		_light.visible = lf > 0.01
	# Debris chunks tumble with gravity.
	for d in debris:
		var n: MeshInstance3D = d["node"]
		var v: Vector3 = d["vel"]
		v.y -= float(d["gravity"]) * delta
		d["vel"] = v
		n.position += v * delta
		var spin: Vector3 = d["spin"]
		n.rotate(Vector3.RIGHT, spin.x * delta)
		n.rotate(Vector3.UP, spin.y * delta)
		if n.position.y < -2.0:
			n.position.y = -2.0
			d["vel"] = Vector3(v.x * 0.6, -v.y * 0.25, v.z * 0.6)
		if _age > 2.2:
			n.visible = _age < 2.5
	for c in _column:
		var n2: MeshInstance3D = c["node"]
		var t2 := clampf((_age - float(c["delay"])) / 0.9, 0.0, 1.0)
		var h := float(c["max_h"]) * (1.0 - pow(1.0 - t2, 2.0))
		n2.scale = Vector3(1.0 + 0.25 * t2, maxf(h, 0.01), 1.0 + 0.25 * t2)
		n2.position.y = 0.5 + 13.0 * _scale * h * 0.5
	if _age > _life:
		queue_free()
