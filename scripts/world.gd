class_name World
extends Node3D
## Builds one sky diorama (Chapter 8): terrain mesh from the analytic heightmap,
## water, sky + fog + sun, clouds, CC0 Kenney props (MultiMesh), procedural
## props, and snowfall. Also answers terrain/cloud queries for gameplay.

const TERRAIN_RES := 128
const LOW_TERRAIN_RES := 96

var sky_index := 0
var sky: Dictionary = {}
var terrain: SkyData.Terrain
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var terrain_mesh: MeshInstance3D
var cloud_centers: Array[Vector3] = []
var cloud_radius := 52.0
var colliders: Array = []          # {pos: Vector3, radius: float, height: float}
var quality := "Auto"
var _rng := RandomNumberGenerator.new()
var _snow: CPUParticles3D
var _low_quality := false
var _mobile := false


## True on Android/iOS. A desktop test may set [member force_mobile] to run the
## mobile layout and render paths without a device.
static var force_mobile := false


static func is_mobile() -> bool:
	return force_mobile or OS.has_feature("mobile")


## "Auto" picks the light profile on Android phones/tablets to keep the
## OpenGL driver and memory load low.
static func is_low_quality(q: String) -> bool:
	return q == "Low" or (q == "Auto" and is_mobile())


func build(p_sky_index: int, p_quality: String = "Auto") -> void:
	sky_index = clampi(p_sky_index, 0, Economy.SKY_NAMES.size() - 1)
	sky = SkyData.get_sky(sky_index)
	quality = p_quality
	_mobile = is_mobile()
	_low_quality = is_low_quality(quality)
	terrain = SkyData.Terrain.new(sky)
	_rng.seed = int(sky["seed"]) + 99
	_build_environment()
	_build_sun()
	_build_terrain()
	_build_water()
	_build_clouds()
	_build_props()
	_build_snow()


# ---------------------------------------------------------------- Queries --

func ground_y(x: float, z: float) -> float:
	return maxf(terrain.height_at(x, z), 0.0)


func is_water(x: float, z: float) -> bool:
	return terrain.height_at(x, z) < 0.0


## Lowest distance from point p to terrain or a structure collider.
## Used for the near-miss bonus (Chapter 7.3).
func clearance(p: Vector3) -> float:
	var above_ground := p.y - maxf(terrain.height_at(p.x, p.z), 0.0)
	var best := above_ground
	for c in colliders:
		var cp: Vector3 = c["pos"]
		var rad: float = c["radius"]
		var top: float = cp.y + float(c["height"])
		var dy := 0.0
		if p.y > top:
			dy = p.y - top
		elif p.y < cp.y:
			dy = cp.y - p.y
		var dxz := Vector2(p.x - cp.x, p.z - cp.z).length() - rad
		var d := Vector2(maxf(dxz, 0.0), dy).length()
		best = minf(best, d)
	return best


func hit_structure(p: Vector3, radius: float) -> bool:
	for c in colliders:
		var cp: Vector3 = c["pos"]
		var rad: float = c["radius"] + radius
		if p.y < cp.y + float(c["height"]) + radius and p.y > cp.y - 1.0:
			if Vector2(p.x - cp.x, p.z - cp.z).length() < rad:
				return true
	return false


func cloud_whited_out(p: Vector3) -> bool:
	for c in cloud_centers:
		if p.distance_to(c) < cloud_radius:
			return true
	return false


# ------------------------------------------------------------ Environment --

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_res := Sky.new()
	if _mobile:
		# Android: built-in sky material only (no custom sky shader).
		var pmat := ProceduralSkyMaterial.new()
		pmat.sky_top_color = sky["sky_top"]
		pmat.sky_horizon_color = sky["sky_horizon"]
		pmat.ground_bottom_color = sky["sky_ground"]
		pmat.ground_horizon_color = sky["sky_horizon"]
		pmat.sun_angle_max = 9.0 if sky_index != 4 else 14.0
		pmat.sun_curve = 0.12
		sky_res.sky_material = pmat
	else:
		var smat := ShaderMaterial.new()
		smat.shader = load("res://shaders/sky.gdshader")
		smat.set_shader_parameter("top_color", sky["sky_top"])
		smat.set_shader_parameter("horizon_color", sky["sky_horizon"])
		smat.set_shader_parameter("ground_color", sky["sky_ground"])
		smat.set_shader_parameter("sun_color", sky["sun_color"])
		smat.set_shader_parameter("sun_dir", -(sky["sun_dir"] as Vector3).normalized())
		smat.set_shader_parameter("sun_glow", 1.6 if sky_index == 4 else 1.0)
		var top_luma: float = (sky["sky_top"] as Color).get_luminance()
		smat.set_shader_parameter("star_strength", clampf(0.9 - top_luma * 3.0, 0.0, 0.8))
		sky_res.sky_material = smat
	sky_res.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky = sky_res
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = sky["ambient"]
	env.ambient_light_energy = float(sky["ambient_energy"])
	env.ambient_light_sky_contribution = 0.35
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = sky["fog"]
	env.fog_light_energy = 1.0
	env.fog_density = float(sky["fog_density"])
	env.fog_sun_scatter = 0.25
	env.fog_sky_affect = 0.2
	env.fog_aerial_perspective = 0.35
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 1.15
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)


func _build_sun() -> void:
	sun = DirectionalLight3D.new()
	sun.light_color = sky["sun_color"]
	sun.light_energy = float(sky["sun_energy"])
	# No real-time sun shadows on Android (v1.0.2): the extra shadow pass is the
	# most expensive and most driver-sensitive part of the old look. The fill
	# light and vertex colours keep the scene readable.
	sun.shadow_enabled = not _mobile
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if _low_quality else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 240.0 if _low_quality else 420.0
	sun.directional_shadow_blend_splits = not _low_quality
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 1.4
	var dir: Vector3 = (sky["sun_dir"] as Vector3).normalized()
	sun.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), Vector3.ZERO)
	add_child(sun)
	# Subtle fill light for a soft rim on the missile and planes.
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("bcd8ff")
	fill.light_energy = 0.32
	fill.shadow_enabled = false
	fill.transform = Transform3D(Basis.looking_at(Vector3(0.5, 0.35, 0.6).normalized(), Vector3.UP), Vector3.ZERO)
	add_child(fill)
	if not _mobile:
		RenderingServer.directional_shadow_atlas_set_size(1024 if _low_quality else 2048, true)


# ---------------------------------------------------------------- Terrain --

func _surface_color(h: float, slope: float, x: float, z: float) -> Color:
	var sand: Color = sky["sand"]
	var grass: Color = sky["grass"]
	var grass2: Color = sky["grass2"]
	var rock: Color = sky["rock"]
	var snow: Color = sky["snow"]
	var seabed: Color = sky["seabed"]
	var snowline: float = float(sky["snowline"])
	if h < -2.0:
		return seabed.lerp(sand, clampf((h + 16.0) / 14.0, 0.0, 1.0) * 0.5)
	if h < 4.0:
		return seabed.lerp(sand, clampf((h + 2.0) / 6.0, 0.0, 1.0))
	var col: Color
	if h > snowline:
		col = snow
		if slope > 0.55:
			col = col.lerp(rock, clampf((slope - 0.55) * 2.2, 0.0, 0.75))
		return col
	# Grass/dune tint varies with height and a low-frequency wobble.
	var wobble: float = terrain._detail.get_noise_2d(x * 0.004, z * 0.004) * 0.5 + 0.5
	col = grass.lerp(grass2, clampf(wobble * 0.8 + h / 420.0, 0.0, 1.0))
	if bool(sky["mesa"]) and h < 30.0:
		col = sand.lerp(grass, clampf((h - 6.0) / 20.0, 0.0, 1.0))
	if slope > 0.45:
		col = col.lerp(rock, clampf((slope - 0.45) * 2.6, 0.0, 1.0))
	return col


func _build_terrain() -> void:
	var res := LOW_TERRAIN_RES if _low_quality else TERRAIN_RES
	var half := SkyData.TERRAIN_EXTENT * 0.5
	var step := SkyData.TERRAIN_EXTENT / float(res)
	var hs := PackedFloat32Array()
	hs.resize((res + 1) * (res + 1))
	for iz in range(res + 1):
		var z := -half + iz * step
		for ix in range(res + 1):
			var x := -half + ix * step
			hs[iz * (res + 1) + ix] = terrain.height_at(x, z)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(res):
		var z0 := -half + iz * step
		var z1 := z0 + step
		for ix in range(res):
			var x0 := -half + ix * step
			var x1 := x0 + step
			var h00: float = hs[iz * (res + 1) + ix]
			var h10: float = hs[iz * (res + 1) + ix + 1]
			var h01: float = hs[(iz + 1) * (res + 1) + ix]
			var h11: float = hs[(iz + 1) * (res + 1) + ix + 1]
			var p00 := Vector3(x0, h00, z0)
			var p10 := Vector3(x1, h10, z0)
			var p01 := Vector3(x0, h01, z1)
			var p11 := Vector3(x1, h11, z1)
			_add_tri(st, p00, p01, p10, x0, z0, step)
			_add_tri(st, p10, p01, p11, x1, z1, step)
	st.index()
	# Flat normals are wanted for the low-poly look, so un-index and recompute.
	st.deindex()
	st.generate_normals()
	var mesh := st.commit()
	terrain_mesh = MeshInstance3D.new()
	terrain_mesh.mesh = mesh
	if _mobile:
		var smat := StandardMaterial3D.new()
		smat.vertex_color_use_as_albedo = true
		smat.roughness = 1.0
		smat.metallic_specular = 0.05
		terrain_mesh.material_override = smat
	else:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/terrain.gdshader")
		terrain_mesh.material_override = mat
	terrain_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (not _low_quality and not _mobile) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain_mesh.extra_cull_margin = 100.0
	add_child(terrain_mesh)


func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, cx: float, cz: float, step: float) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.y < 0.0:
		n = -n
	var h := (a.y + b.y + c.y) / 3.0
	var slope := 1.0 - n.y
	var col := _surface_color(h, slope, cx, cz)
	for p in [a, b, c]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(p)


# ------------------------------------------------------------------ Water --

func _build_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(6400, 6400)
	var wcol: Color = sky["water"]
	var mat: Material = null
	if _mobile:
		# Android: flat sea with a plain standard material (no custom shader,
		# no vertex waves), so the sea needs only a few triangles.
		plane.subdivide_width = 8
		plane.subdivide_depth = 8
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color(wcol.darkened(0.08), 0.94)
		wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wmat.roughness = 0.14
		wmat.metallic = 0.0
		wmat.metallic_specular = 0.55
		wmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat = wmat
	else:
		plane.subdivide_width = 48
		plane.subdivide_depth = 48
		var smat := ShaderMaterial.new()
		smat.shader = load("res://shaders/water.gdshader")
		smat.set_shader_parameter("deep_color", wcol.darkened(0.28))
		smat.set_shader_parameter("sky_color", (sky["sky_horizon"] as Color).lerp(wcol, 0.55).darkened(0.06))
		smat.set_shader_parameter("alpha_min", 0.90)
		smat.set_shader_parameter("wave_height", 0.6)
		smat.set_shader_parameter("wave_speed", 0.7)
		mat = smat
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.position = Vector3(0, 0.0, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ----------------------------------------------------------------- Clouds --

func _build_clouds() -> void:
	# Soft billboard puffs read as clouds far better than shaded blobs.
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1.0, 1.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(sky["cloud"], 0.88)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = Fx.soft_texture()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var count := 14 if _low_quality else 30
	var xforms: Array[Transform3D] = []
	for i in range(count):
		var ang := _rng.randf_range(0.0, TAU)
		var dist := _rng.randf_range(150.0, 2500.0)
		var cx := cos(ang) * dist
		var cz := sin(ang) * dist
		var cy := _rng.randf_range(560.0, 780.0) if sky_index != 4 else _rng.randf_range(470.0, 640.0)
		var s := _rng.randf_range(26.0, 62.0)
		# A cloud is a cluster of 3-5 flattened blobs; the center is stored for
		# the fly-through whiteout check.
		var center := Vector3(cx, cy, cz)
		cloud_centers.append(center)
		# A cloud is a row of big overlapping puffs: wide in the middle, small
		# at the ends, so the soft billboards read as one shape.
		var blobs := 4 if _low_quality else 6
		for b in range(blobs):
			var t := -1.0 + 2.0 * float(b) / float(maxi(blobs - 1, 1))
			var off := Vector3(t * s * 1.0 + _rng.randf_range(-0.15, 0.15) * s, _rng.randf_range(-0.1, 0.16) * s + 0.12 * s * (1.0 - absf(t)), _rng.randf_range(-0.35, 0.35) * s)
			var bs := s * _rng.randf_range(1.5, 2.1) * (1.0 - 0.3 * absf(t))
			xforms.append(Transform3D(Basis().scaled(Vector3(bs, bs * 0.85, bs)), center + off))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 200.0
	add_child(mmi)
	cloud_radius = 50.0


# ------------------------------------------------------------------ Props --

func _rand_point_in_disc(max_r: float) -> Vector2:
	var ang := _rng.randf_range(0.0, TAU)
	return Vector2(cos(ang), sin(ang)) * sqrt(_rng.randf()) * max_r


func _place_on_land(count: int, min_h: float, max_h: float, max_slope: float, max_r: float = 1600.0) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var attempts := 0
	while out.size() < count and attempts < count * 14:
		attempts += 1
		var p := _rand_point_in_disc(max_r)
		var h := terrain.height_at(p.x, p.y)
		if h < min_h or h > max_h:
			continue
		if terrain.slope_at(p.x, p.y) > max_slope:
			continue
		out.append(Vector3(p.x, h, p.y))
	return out


func _multimesh(mesh: Mesh, material: Material, items: Array, cast_shadow: bool = true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in range(items.size()):
		mm.set_instance_transform(i, items[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if material != null:
		mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


func _build_props() -> void:
	var props: Dictionary = sky["props"]
	var low_mult := 0.45 if _low_quality else 1.0

	# --- CC0 Kenney GLB models (baked to a single mesh for MultiMesh) ---
	var tree_count := int(float(int(props.get("trees", 0)) + int(props.get("trees_tall", 0))) * low_mult)
	var short_trees := int(tree_count * (float(int(props.get("trees", 0))) / maxf(1.0, float(int(props.get("trees", 0)) + int(props.get("trees_tall", 0))))))
	_prop_glb("res://assets/models/grass-trees.glb", "tree", short_trees, 8.0, float(sky["snowline"]) - 20.0, 0.5, 1.6)
	_prop_glb("res://assets/models/grass-trees-tall.glb", "tree", tree_count - short_trees, 8.0, float(sky["snowline"]) - 10.0, 1.3, 2.6)

	var bld_count := int(float(int(props.get("buildings", 0))) * low_mult)
	var bld_names := ["building-small-a", "building-small-b", "building-small-c", "building-small-d", "building-garage"]
	for i in range(bld_count):
		var name_b: String = bld_names[i % bld_names.size()]
		var mesh_b: ArrayMesh = MeshUtil.bake_scene("res://assets/models/%s.glb" % name_b)
		var placed := _place_on_land(1, 6.0, 46.0, 0.28, 1400.0)
		if mesh_b == null or placed.is_empty():
			continue
		var pos_b: Vector3 = placed[0]
		var yaw := _rng.randf_range(0.0, TAU)
		var sc := _rng.randf_range(2.2, 3.4)
		var inst := MeshInstance3D.new()
		inst.mesh = mesh_b
		inst.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), pos_b + Vector3(0, -1.0, 0))
		add_child(inst)
		colliders.append({"pos": pos_b + Vector3(0, -1.0, 0), "radius": 9.0 * sc, "height": 16.0 * sc})

	# --- Procedural rocks ---
	var rock_count := int(float(int(props.get("rocks", 0))) * low_mult)
	var rock_mesh := _make_rock_mesh()
	var rock_mat := StandardMaterial3D.new()
	rock_mat.vertex_color_use_as_albedo = true
	rock_mat.roughness = 1.0
	rock_mat.metallic_specular = 0.05
	var rock_x: Array[Transform3D] = []
	for p in _place_on_land(rock_count, 4.0, float(sky["snowline"]) + 60.0, 0.65, 1500.0):
		var s := _rng.randf_range(3.0, 9.0)
		var rock_color: Color = (sky["rock"] as Color).lerp(sky["snow"], _rng.randf_range(0.0, 0.35))
		if s > 7.0 and _rng.randf() < 0.35:
			colliders.append({"pos": p, "radius": s * 0.8, "height": s * 1.3})
		rock_x.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * _rng.randf_range(0.7, 1.3), s)), p + Vector3(0, s * 0.2, 0)))
	_multimesh_colored(rock_mesh, rock_mat, rock_x, Color(1, 1, 1, 1))
	# Per-instance colors are applied below through _rock_colors when needed.

	# --- Sky-specific procedural props ---
	if int(props.get("cacti", 0)) > 0:
		var cactus_mesh := _make_cactus_mesh()
		var mat := _flat_mat(Color("3d9a4a"))
		var xs: Array[Transform3D] = []
		for p in _place_on_land(int(float(int(props["cacti"]) * low_mult)), 6.0, 240.0, 0.5, 1500.0):
			var s := _rng.randf_range(2.2, 4.2)
			xs.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * s), p))
		_multimesh(cactus_mesh, mat, xs)

	if int(props.get("palms", 0)) > 0:
		var palm_mesh := _make_palm_mesh()
		var xs: Array[Transform3D] = []
		for p in _place_on_land(int(float(int(props["palms"]) * low_mult)), 4.0, 60.0, 0.35, 1500.0):
			var s := _rng.randf_range(2.4, 3.8)
			xs.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * s), p))
		_multimesh(palm_mesh, _flat_mat(Color("ffffff")), xs)

	if int(props.get("icebergs", 0)) > 0:
		var berg_mesh := _make_iceberg_mesh()
		var xs: Array[Transform3D] = []
		var attempts := 0
		var target := int(float(int(props["icebergs"]) * low_mult))
		while xs.size() < target and attempts < target * 12:
			attempts += 1
			var p := _rand_point_in_disc(2100.0)
			if terrain.height_at(p.x, p.y) > -18.0:
				continue
			var s := _rng.randf_range(14.0, 44.0)
			xs.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * _rng.randf_range(0.7, 1.5), s)), Vector3(p.x, -s * 0.15, p.y)))
		_multimesh(berg_mesh, _flat_mat(Color("e8f6ff")), xs)

	if int(props.get("ships", 0)) > 0:
		var ship_mesh := _make_ship_mesh()
		var xs: Array[Transform3D] = []
		var attempts := 0
		var target := int(props["ships"])
		while xs.size() < target and attempts < 400:
			attempts += 1
			var p := _rand_point_in_disc(2000.0)
			if terrain.height_at(p.x, p.y) > -22.0:
				continue
			var s := _rng.randf_range(3.2, 4.4)
			xs.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * s), Vector3(p.x, 0.0, p.y)))
		_multimesh(ship_mesh, _flat_mat(Color("ffffff")), xs)

	# --- Lighthouses (landmark, with collider) ---
	for i in range(int(props.get("lighthouse", 0))):
		var placed := _place_on_land(1, 5.0, 22.0, 0.2, 1200.0)
		if placed.is_empty():
			continue
		var lh := _make_lighthouse()
		lh.position = placed[0] + Vector3(0, -1.0, 0)
		add_child(lh)
		colliders.append({"pos": lh.position, "radius": 5.0, "height": 46.0})


func _flat_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.metallic_specular = 0.05
	return m


func _multimesh_colored(mesh: Mesh, mat: Material, items: Array, _color: Color) -> void:
	_multimesh(mesh, mat, items)


func _prop_glb(path: String, _kind: String, count: int, min_h: float, max_h: float, min_s: float, max_s: float) -> void:
	if count <= 0:
		return
	var mesh := MeshUtil.bake_scene(path)
	var xs: Array[Transform3D] = []
	if mesh == null:
		# Primitive fallback when a GLB is missing.
		var fallback := _make_tree_mesh()
		for p in _place_on_land(count, min_h, max_h, 0.5, 1500.0):
			var s := _rng.randf_range(min_s, max_s)
			xs.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * s), p))
		_multimesh(fallback, _flat_mat(Color("ffffff")), xs)
		return
	for p in _place_on_land(count, min_h, max_h, 0.5, 1500.0):
		var s := _rng.randf_range(min_s, max_s)
		xs.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * s), p))
	if xs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in range(xs.size()):
		mm.set_instance_transform(i, xs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mmi)


# ------------------------------------------------------- Procedural meshes --

## Builds a low-poly colored mesh from boxes/cones using vertex colors.
static func build_colored_mesh(parts: Array) -> ArrayMesh:
	# parts: [{ "type": "box"|"cyl"|"cone"|"sphere", "pos": Vector3, "size"/"r"/"h": float, "color": Color, "rot": Vector3 }]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parts:
		var color: Color = part.get("color", Color.WHITE)
		var pos: Vector3 = part.get("pos", Vector3.ZERO)
		var rot: Vector3 = part.get("rot", Vector3.ZERO)
		var prim: PrimitiveMesh
		match String(part["type"]):
			"box":
				var b := BoxMesh.new()
				b.size = part.get("size", Vector3.ONE)
				prim = b
			"cyl":
				var c := CylinderMesh.new()
				c.top_radius = part.get("top", part.get("r", 1.0))
				c.bottom_radius = part.get("r", 1.0)
				c.height = part.get("h", 1.0)
				c.radial_segments = int(part.get("segments", 8))
				c.rings = 1
				prim = c
			"cone":
				var c2 := CylinderMesh.new()
				c2.top_radius = 0.0
				c2.bottom_radius = part.get("r", 1.0)
				c2.height = part.get("h", 1.0)
				c2.radial_segments = int(part.get("segments", 8))
				c2.rings = 1
				prim = c2
			"sphere":
				var s := SphereMesh.new()
				s.radius = part.get("r", 1.0)
				s.height = part.get("h", part.get("r", 1.0) * 2.0)
				s.radial_segments = int(part.get("segments", 8))
				s.rings = int(part.get("rings", 4))
				prim = s
			_:
				continue
		var xf := Transform3D(Basis.from_euler(rot), pos)
		var arrays := prim.get_mesh_arrays()
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var xf_b := Basis.from_euler(rot)
		if idx.is_empty():
			for i in range(verts.size()):
				st.set_color(color)
				st.set_normal((xf_b * norms[i]).normalized())
				st.add_vertex(xf * verts[i])
		else:
			for i in idx:
				st.set_color(color)
				st.set_normal((xf_b * norms[i]).normalized())
				st.add_vertex(xf * verts[i])
	st.index()
	st.deindex()
	st.generate_normals()
	return st.commit()


func _make_tree_mesh() -> ArrayMesh:
	return build_colored_mesh([
		{"type": "cyl", "pos": Vector3(0, 1.2, 0), "r": 0.35, "top": 0.25, "h": 2.4, "color": Color("8a5a33"), "segments": 6},
		{"type": "cone", "pos": Vector3(0, 4.2, 0), "r": 2.2, "h": 4.4, "color": Color("3fa64a"), "segments": 7},
		{"type": "cone", "pos": Vector3(0, 6.6, 0), "r": 1.5, "h": 3.4, "color": Color("57c25a"), "segments": 7},
	])


func _make_rock_mesh() -> ArrayMesh:
	return build_colored_mesh([
		{"type": "sphere", "pos": Vector3(0, 0.6, 0), "r": 1.0, "h": 1.7, "color": Color("9a9a94"), "segments": 6, "rings": 3},
		{"type": "sphere", "pos": Vector3(0.75, 0.2, 0.3), "r": 0.6, "h": 1.0, "color": Color("87877f"), "segments": 5, "rings": 3},
	])


func _make_cactus_mesh() -> ArrayMesh:
	return build_colored_mesh([
		{"type": "cyl", "pos": Vector3(0, 1.6, 0), "r": 0.42, "top": 0.36, "h": 3.2, "color": Color("3f9e4c"), "segments": 7},
		{"type": "cyl", "pos": Vector3(0.62, 1.9, 0), "r": 0.26, "top": 0.22, "h": 1.3, "color": Color("3f9e4c"), "segments": 6},
		{"type": "cyl", "pos": Vector3(-0.58, 1.5, 0), "r": 0.24, "top": 0.2, "h": 1.1, "color": Color("48ad55"), "segments": 6},
		{"type": "sphere", "pos": Vector3(0, 3.25, 0), "r": 0.36, "h": 0.5, "color": Color("5cc066"), "segments": 6, "rings": 3},
	])


func _make_palm_mesh() -> ArrayMesh:
	var parts: Array = [
		{"type": "cyl", "pos": Vector3(0.2, 2.4, 0), "r": 0.34, "top": 0.22, "h": 4.8, "color": Color("a3764b"), "segments": 6, "rot": Vector3(0, 0, -0.1)},
		{"type": "cyl", "pos": Vector3(0.45, 4.9, 0), "r": 0.22, "top": 0.16, "h": 1.0, "color": Color("8d6238"), "segments": 6, "rot": Vector3(0, 0, -0.2)},
	]
	for i in range(6):
		var a := TAU * float(i) / 6.0
		parts.append({"type": "box", "pos": Vector3(0.45 + cos(a) * 1.7, 5.0, sin(a) * 1.7), "size": Vector3(3.2, 0.16, 0.9), "color": Color("3fc25e") if i % 2 == 0 else Color("2fae52"), "rot": Vector3(0.35 * sin(a), -a, 0.4 * cos(a))})
	parts.append({"type": "sphere", "pos": Vector3(0.45, 4.8, 0), "r": 0.42, "h": 0.6, "color": Color("c98a42"), "segments": 6, "rings": 3})
	return build_colored_mesh(parts)


func _make_iceberg_mesh() -> ArrayMesh:
	return build_colored_mesh([
		{"type": "sphere", "pos": Vector3(0, 0.5, 0), "r": 1.0, "h": 2.0, "color": Color("dff2ff"), "segments": 6, "rings": 3},
		{"type": "cone", "pos": Vector3(0.3, 1.3, 0.1), "r": 0.7, "h": 1.8, "color": Color("f4fbff"), "segments": 5},
		{"type": "cone", "pos": Vector3(-0.6, 0.8, -0.2), "r": 0.5, "h": 1.2, "color": Color("c9e6f7"), "segments": 5},
	])


func _make_ship_mesh() -> ArrayMesh:
	return build_colored_mesh([
		{"type": "box", "pos": Vector3(0, 0.5, 0), "size": Vector3(4.2, 1.2, 11.0), "color": Color("b8483a")},
		{"type": "box", "pos": Vector3(0, 1.25, -0.6), "size": Vector3(3.6, 0.5, 9.4), "color": Color("e9e2d0")},
		{"type": "box", "pos": Vector3(0, 2.4, 2.0), "size": Vector3(2.2, 1.8, 2.6), "color": Color("ffffff")},
		{"type": "box", "pos": Vector3(0, 2.4, 3.36), "size": Vector3(2.3, 0.5, 0.12), "color": Color("2f6fb5")},
		{"type": "cyl", "pos": Vector3(0, 5.2, -1.2), "r": 0.16, "top": 0.14, "h": 5.4, "color": Color("7a5a3a"), "segments": 6},
		{"type": "box", "pos": Vector3(0, 5.6, -2.9), "size": Vector3(0.12, 3.6, 3.2), "color": Color("fff3e0")},
	])


func _make_lighthouse() -> Node3D:
	var mesh := build_colored_mesh([
		{"type": "cyl", "pos": Vector3(0, 9.0, 0), "r": 4.2, "top": 3.2, "h": 18.0, "color": Color("f7f3ea"), "segments": 10},
		{"type": "cyl", "pos": Vector3(0, 6.0, 0), "r": 4.15, "top": 4.0, "h": 3.0, "color": Color("e4473c"), "segments": 10},
		{"type": "cyl", "pos": Vector3(0, 14.0, 0), "r": 3.45, "top": 3.2, "h": 2.6, "color": Color("e4473c"), "segments": 10},
		{"type": "cyl", "pos": Vector3(0, 18.6, 0), "r": 4.0, "top": 4.0, "h": 1.0, "color": Color("3a4a68"), "segments": 10},
		{"type": "cyl", "pos": Vector3(0, 21.0, 0), "r": 2.3, "top": 2.3, "h": 3.6, "color": Color("ffe27a"), "segments": 8},
		{"type": "cone", "pos": Vector3(0, 24.6, 0), "r": 3.0, "h": 3.4, "color": Color("e4473c"), "segments": 10},
		{"type": "box", "pos": Vector3(0, 6.0, 0), "size": Vector3(26.0, 0.12, 26.0), "color": Color("c9b998")},
		{"type": "box", "pos": Vector3(0, 0.6, 0), "size": Vector3(26.6, 1.4, 26.6), "color": Color("b7b2a4")},
	])
	var node := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _flat_mat(Color("ffffff"))
	node.add_child(mi)
	# Warm lamp glow (fake bloom: works without post-processing).
	var lamp := Fx.glow_sprite(26.0, Color(1.0, 0.9, 0.55, 0.85))
	lamp.position = Vector3(0, 21.0, 0)
	node.add_child(lamp)
	return node


# ------------------------------------------------------------- Snowfall --

func _build_snow() -> void:
	if not bool(sky["snowfall"]):
		return
	# CPU particles: works the same on the Android OpenGL renderer and desktop.
	_snow = CPUParticles3D.new()
	_snow.amount = 90 if _low_quality else 220
	_snow.lifetime = 5.0
	_snow.preprocess = 4.0
	_snow.local_coords = false
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(140, 45, 140)
	_snow.direction = Vector3(0.1, -1.0, 0.05)
	_snow.spread = 12.0
	_snow.initial_velocity_min = 9.0
	_snow.initial_velocity_max = 16.0
	_snow.gravity = Vector3(0, -2.5, 0)
	_snow.scale_amount_min = 0.25
	_snow.scale_amount_max = 0.55
	var quad := QuadMesh.new()
	quad.size = Vector2(0.8, 0.8)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = Fx.soft_texture()
	mat.albedo_color = Color(1, 1, 1, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = mat
	_snow.mesh = quad
	_snow.position = Vector3(0, 300, 0)
	add_child(_snow)


## Called by the game every frame to keep the snow volume around the camera.
func update_snow(cam_pos: Vector3) -> void:
	if _snow != null:
		_snow.global_position = cam_pos + Vector3(0, 25, 0)


## Builds the launch pad on flat land near the island center and returns
## {node, pos, dir, start}. Used by the live Start-screen diorama.
static func add_launch_pad(parent: Node3D, w: World) -> Dictionary:
	var pad_pos := Vector3(0, maxf(w.terrain.height_at(0.0, 0.0), 12.0), 0)
	var found := false
	for radius: float in [430.0, 360.0, 500.0, 280.0, 580.0, 200.0]:
		for i in range(24):
			var a := TAU * float(i) / 24.0 + radius * 0.01
			var x := cos(a) * radius
			var z := sin(a) * radius
			var h := w.terrain.height_at(x, z)
			if h > 8.0 and h < 70.0 and w.terrain.slope_at(x, z) < 0.13:
				pad_pos = Vector3(x, h, z)
				found = true
				break
		if found:
			break
	var to_center := Vector3(-pad_pos.x, 0.0, -pad_pos.z)
	if to_center.length() < 120.0:
		to_center = Vector3.FORWARD
	var dir := to_center.normalized()
	var parts: Array = [
		{"type": "box", "pos": Vector3(0, 0.6, 0), "size": Vector3(30.0, 2.4, 62.0), "color": Color("cfc3a6")},
		{"type": "box", "pos": Vector3(0, 0.0, 0), "size": Vector3(32.0, 1.4, 64.0), "color": Color("aaa193")},
		{"type": "box", "pos": Vector3(-4.6, 2.6, 0), "size": Vector3(1.3, 1.6, 52.0), "color": Color("56607a")},
		{"type": "box", "pos": Vector3(4.6, 2.6, 0), "size": Vector3(1.3, 1.6, 52.0), "color": Color("56607a")},
		{"type": "box", "pos": Vector3(-6.4, 2.0, -22), "size": Vector3(0.8, 3.4, 0.8), "color": Color("ff8a1e")},
		{"type": "box", "pos": Vector3(6.4, 2.0, -22), "size": Vector3(0.8, 3.4, 0.8), "color": Color("ff8a1e")},
		{"type": "box", "pos": Vector3(-6.4, 2.0, 20), "size": Vector3(0.8, 3.4, 0.8), "color": Color("ff8a1e")},
		{"type": "box", "pos": Vector3(6.4, 2.0, 20), "size": Vector3(0.8, 3.4, 0.8), "color": Color("ff8a1e")},
		{"type": "box", "pos": Vector3(0, 1.2, 28), "size": Vector3(20.0, 0.6, 6.0), "color": Color("3a3f4e")},
	]
	var node := Node3D.new()
	node.name = "LaunchPad"
	parent.add_child(node)
	var mi := MeshInstance3D.new()
	mi.mesh = build_colored_mesh(parts)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	mat.metallic_specular = 0.1
	mi.material_override = mat
	node.add_child(mi)
	node.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), pad_pos)
	var start: Vector3 = node.transform * Vector3(0, 4.0, 22.0)
	return {"node": node, "pos": pad_pos, "dir": dir, "start": start}
