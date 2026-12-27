class_name MissileVisual
extends Node3D
## Procedural low-poly missile (Chapter 9.2): white body, coloured nose cone
## and fins, animated orange flame cone, smoke trail. Visually changes with
## upgrade levels (Chapter 3.5) and paint unlocks (Chapter 13).

const PAINTS := {
	"red": {"nose": Color("e8382e"), "body": Color("f7f4ee"), "accent": Color("ffe14d")},
	"blue": {"nose": Color("2478e8"), "body": Color("f2f7ff"), "accent": Color("8fe3ff")},
	"gold": {"nose": Color("f0a51c"), "body": Color("fff3cf"), "accent": Color("fff7d6")},
}

var paint := "red"
var rainbow := false
var levels := {"engine": 0, "fins": 0, "hull": 0, "warhead": 0, "sensors": 0, "aero": 0}

var _model_root: Node3D
var _flame_outer: MeshInstance3D
var _flame_inner: MeshInstance3D
var _smoke: CPUParticles3D
var _rainbow: CPUParticles3D
var _damage_smoke: CPUParticles3D
var _sensor_light: MeshInstance3D
var _power := 0.0
var _boost := 0.0
var _time := 0.0
var _trail_on := true


func _ready() -> void:
	_model_root = Node3D.new()
	_model_root.name = "Model"
	add_child(_model_root)
	_build_smoke()
	rebuild()


func set_loadout(p_levels: Dictionary, p_paint: String, p_rainbow: bool) -> void:
	levels = p_levels.duplicate()
	paint = p_paint if PAINTS.has(p_paint) else "red"
	rainbow = p_rainbow
	if is_inside_tree():
		rebuild()


func rebuild() -> void:
	for c in _model_root.get_children():
		c.queue_free()
	var pal: Dictionary = PAINTS[paint]
	var engine_lv := int(levels.get("engine", 0))
	var fins_lv := int(levels.get("fins", 0))
	var hull_lv := int(levels.get("hull", 0))
	var warhead_lv := int(levels.get("warhead", 0))
	var sensors_lv := int(levels.get("sensors", 0))
	var aero_lv := int(levels.get("aero", 0))

	var nose_scale := 1.0 + 0.035 * warhead_lv
	var parts: Array = [
		# Main body.
		{"type": "cyl", "pos": Vector3(0, 0, 0.3), "r": 0.56, "top": 0.56, "h": 4.3, "color": pal["body"], "segments": 10, "rot": Vector3(PI * 0.5, 0, 0)},
		# Nose cone (grows with Warhead).
		{"type": "cone", "pos": Vector3(0, 0, -2.75), "r": 0.58 * nose_scale, "h": 1.9 * nose_scale, "color": pal["nose"], "segments": 10, "rot": Vector3(-PI * 0.5, 0, 0)},
		# Tail ring.
		{"type": "cyl", "pos": Vector3(0, 0, 2.45), "r": 0.5, "top": 0.56, "h": 0.35, "color": Color("5a6478"), "segments": 10, "rot": Vector3(PI * 0.5, 0, 0)},
	]
	# Hazard stripes on the nose for Warhead levels.
	if warhead_lv > 0:
		var stripes := mini(1 + warhead_lv / 3, 4)
		for i in range(stripes):
			var sz: float = -1.95 - i * 0.26
			parts.append({"type": "cyl", "pos": Vector3(0, 0, sz * nose_scale), "r": (0.5 - i * 0.06) * nose_scale, "top": (0.5 - i * 0.06) * nose_scale, "h": 0.12, "color": pal["accent"], "segments": 10, "rot": Vector3(PI * 0.5, 0, 0)})
	# Fins: base 4, grow into winglets with Steering Fins levels.
	var fin_r := 1.0 + 0.055 * fins_lv
	var fin_len := 1.4 + 0.09 * fins_lv
	for i in range(4):
		var a := PI * 0.25 + TAU * float(i) / 4.0
		parts.append({"type": "box", "pos": Vector3(cos(a) * fin_r * 0.95, sin(a) * fin_r * 0.95, 1.95), "size": Vector3(0.12, fin_r * 1.25, fin_len), "color": pal["nose"], "rot": Vector3(0, 0, a)})
		if fins_lv >= 4:
			# Winglets near the nose.
			parts.append({"type": "box", "pos": Vector3(cos(a) * 0.72, sin(a) * 0.72, -1.25), "size": Vector3(0.1, 0.55, 0.75), "color": pal["accent"], "rot": Vector3(0, 0, a)})
	# Armour bands for Hull Plating.
	if hull_lv > 0:
		var bands := mini(1 + hull_lv / 3, 4)
		for i in range(bands):
			parts.append({"type": "cyl", "pos": Vector3(0, 0, -1.0 + i * 0.0 - i * 0.0 + float(i) * 0.62 - i * 0.0), "r": 0.63, "top": 0.63, "h": 0.28, "color": Color("3d4658"), "segments": 10, "rot": Vector3(PI * 0.5, 0, 0)})
	# Booster rings for Engine levels (one per 3 levels).
	var rings := engine_lv / 3
	for i in range(rings):
		parts.append({"type": "cyl", "pos": Vector3(0, 0, 1.75 + i * 0.2), "r": 0.68, "top": 0.68, "h": 0.16, "color": Color("ff8a1e"), "segments": 10, "rot": Vector3(PI * 0.5, 0, 0)})
	# Smoother tail cone for Aerodynamics.
	if aero_lv > 0:
		parts.append({"type": "cyl", "pos": Vector3(0, 0, 2.72), "r": 0.5, "top": 0.34 - minf(0.06, aero_lv * 0.01), "h": 0.5, "color": Color("cfd6e2"), "segments": 10, "rot": Vector3(PI * 0.5, 0, 0)})
	# Sensor dome and blinking light.
	if sensors_lv > 0:
		parts.append({"type": "sphere", "pos": Vector3(0, 0.66, -0.4), "r": 0.3 + 0.02 * sensors_lv, "h": 0.5, "color": Color("2f6fb5"), "segments": 8, "rings": 4})

	var mi := MeshInstance3D.new()
	mi.mesh = World.build_colored_mesh(parts)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.55
	mat.metallic = 0.15
	mat.metallic_specular = 0.6
	mi.material_override = mat
	_model_root.add_child(mi)

	# Flame cone: outer orange, inner yellow-white, pointing backward (+Z).
	_flame_outer = _make_flame(0.46, 2.8, Color("ff8a1e"))
	_flame_outer.position = Vector3(0, 0, 3.85)
	_model_root.add_child(_flame_outer)
	_flame_inner = _make_flame(0.26, 1.7, Color("ffe66b"))
	_flame_inner.position = Vector3(0, 0, 3.3)
	_model_root.add_child(_flame_inner)
	_flame_outer.rotation = Vector3(PI * 0.5, 0, 0)
	_flame_inner.rotation = Vector3(PI * 0.5, 0, 0)

	# Sensor blinking light.
	if sensors_lv > 0:
		var lmat := StandardMaterial3D.new()
		lmat.albedo_color = Color("ffe14d")
		lmat.emission_enabled = true
		lmat.emission = Color("ffe14d")
		lmat.emission_energy_multiplier = 2.5
		lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		sm.radial_segments = 6
		sm.rings = 3
		_sensor_light = MeshInstance3D.new()
		_sensor_light.mesh = sm
		_sensor_light.material_override = lmat
		_sensor_light.position = Vector3(0, 0.98 + 0.02 * sensors_lv, -0.4)
		_model_root.add_child(_sensor_light)


func _make_flame(radius: float, height: float, color: Color) -> MeshInstance3D:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = radius
	cone.height = height
	cone.radial_segments = 8
	cone.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.88)
	var mi := MeshInstance3D.new()
	mi.mesh = cone
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _build_smoke() -> void:
	# Grey smoke trail (local coords off, so it trails behind the missile).
	_smoke = CPUParticles3D.new()
	_smoke.amount = 120
	_smoke.lifetime = 1.6
	_smoke.local_coords = false
	_smoke.position = Vector3(0, 0, 2.8)
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_smoke.emission_sphere_radius = 0.35
	_smoke.direction = Vector3(0, 0.15, 1)
	_smoke.spread = 22.0
	_smoke.gravity = Vector3(0, 1.2, 0)
	_smoke.initial_velocity_min = 2.0
	_smoke.initial_velocity_max = 6.0
	_smoke.damping_min = 1.5
	_smoke.damping_max = 3.0
	_smoke.scale_amount_min = 0.7
	_smoke.scale_amount_max = 1.8
	_smoke.angle_min = 0.0
	_smoke.angle_max = 360.0
	var puff := SphereMesh.new()
	puff.radius = 0.55
	puff.height = 1.1
	puff.radial_segments = 6
	puff.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 1, 1, 1)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.95, 0.95, 0.97, 0.75))
	grad.set_color(1, Color(0.8, 0.82, 0.88, 0.0))
	puff.material = mat
	_smoke.mesh = puff
	_smoke.color_ramp = grad
	add_child(_smoke)

	# Rainbow trail (unlocked at 500 total planes).
	_rainbow = CPUParticles3D.new()
	_rainbow.amount = 60
	_rainbow.lifetime = 1.4
	_rainbow.local_coords = false
	_rainbow.position = Vector3(0, 0, 3.2)
	_rainbow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_rainbow.emission_sphere_radius = 0.3
	_rainbow.direction = Vector3(0, 0.2, 1)
	_rainbow.spread = 18.0
	_rainbow.gravity = Vector3(0, 0.8, 0)
	_rainbow.initial_velocity_min = 1.0
	_rainbow.initial_velocity_max = 4.0
	_rainbow.scale_amount_min = 0.5
	_rainbow.scale_amount_max = 1.1
	var puff2 := SphereMesh.new()
	puff2.radius = 0.45
	puff2.height = 0.9
	puff2.radial_segments = 6
	puff2.rings = 3
	var mat2 := StandardMaterial3D.new()
	mat2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat2.vertex_color_use_as_albedo = true
	mat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff2.material = mat2
	_rainbow.mesh = puff2
	var rb := Gradient.new()
	rb.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	rb.offsets = PackedFloat32Array([0.0, 0.16, 0.33, 0.5, 0.66, 0.83])
	rb.colors = PackedColorArray([Color("ff4b4b"), Color("ff9a1f"), Color("ffe14d"), Color("4cd964"), Color("3fa9f5"), Color("b45cff")])
	_rainbow.color_initial_ramp = rb
	_rainbow.emitting = false
	add_child(_rainbow)

	# Dark damage smoke, shown when hull is below 30% (Chapter 7.2).
	_damage_smoke = CPUParticles3D.new()
	_damage_smoke.amount = 40
	_damage_smoke.lifetime = 1.2
	_damage_smoke.local_coords = false
	_damage_smoke.position = Vector3(0, 0.3, 0.8)
	_damage_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_damage_smoke.emission_sphere_radius = 0.3
	_damage_smoke.direction = Vector3(0, 0.6, 0.6)
	_damage_smoke.spread = 30.0
	_damage_smoke.gravity = Vector3(0, 2.5, 0)
	_damage_smoke.initial_velocity_min = 3.0
	_damage_smoke.initial_velocity_max = 7.0
	_damage_smoke.scale_amount_min = 0.8
	_damage_smoke.scale_amount_max = 2.0
	var puff3 := SphereMesh.new()
	puff3.radius = 0.6
	puff3.height = 1.2
	puff3.radial_segments = 6
	puff3.rings = 3
	var mat3 := StandardMaterial3D.new()
	mat3.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat3.vertex_color_use_as_albedo = true
	mat3.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff3.material = mat3
	_damage_smoke.mesh = puff3
	var grad3 := Gradient.new()
	grad3.set_color(0, Color(0.25, 0.25, 0.28, 0.8))
	grad3.set_color(1, Color(0.4, 0.4, 0.45, 0.0))
	_damage_smoke.color_ramp = grad3
	_damage_smoke.emitting = false
	add_child(_damage_smoke)


## power = speed / cruise (0..~1.7), boost = 0..1, active = engine burning.
func set_flame(power: float, boost: float, active: bool = true) -> void:
	_power = power
	_boost = boost
	_time += 0.016
	if _flame_outer == null:
		return
	var eng := int(levels.get("engine", 0))
	var base_len := 1.0 + 0.07 * eng
	var flicker := 0.09 * sin(_time * 47.0) + 0.05 * sin(_time * 83.0)
	var length := (0.55 + power * 0.55 + boost * 0.75) * base_len + flicker
	var width := (0.75 + boost * 0.25) * (1.0 + 0.05 * sin(_time * 61.0))
	_flame_outer.visible = active
	_flame_inner.visible = active
	_flame_outer.scale = Vector3(width, length, width)
	_flame_inner.scale = Vector3(width, length * 0.92, width)
	if _sensor_light != null:
		_sensor_light.visible = fmod(_time, 1.2) < 0.6


func set_trail(on: bool) -> void:
	_trail_on = on
	if _smoke != null:
		_smoke.emitting = on
	if _rainbow != null:
		_rainbow.emitting = on and rainbow
	if on:
		# Resume the normal smoke color ramp.
		if _smoke != null and _smoke.color_ramp != null:
			pass


func set_damage_smoke(on: bool) -> void:
	if _damage_smoke != null:
		_damage_smoke.emitting = on


func set_hidden_trail(hidden: bool) -> void:
	if _smoke != null:
		_smoke.visible = not hidden
	if _rainbow != null:
		_rainbow.visible = not hidden
